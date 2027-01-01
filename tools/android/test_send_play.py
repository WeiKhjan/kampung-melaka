#!/usr/bin/env python3
"""send_play.py against a pretended Google: python3 tools/android/test_send_play.py"""
import http.server, json, os, pathlib, subprocess, sys, tempfile, threading

HERE = pathlib.Path(__file__).resolve().parent
LOGIN = "123456/kampung-upload@kampung-play-1.iam.gserviceaccount.com"
seen, mood = [], {}


class Google(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def out(self, code, body):
        b = json.dumps(body).encode()
        self.send_response(code); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)

    def no(self, code, text): self.out(code, {"error": {"code": code, "message": text}})

    def any(self):
        raw = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        p, m, who = self.path, self.command, self.headers.get("Authorization", "")
        seen.append((m, p, raw, who))
        if p.startswith("/oidc"): return self.out(200, {"value": "CARD"})
        if p == "/v1/token": return self.out(200, {"access_token": "PASS1"}) if json.loads(raw)["subjectToken"] == "CARD" else self.no(400, "bad card")
        if "generateAccessToken" in p: return self.out(200, {"accessToken": "PASS2"}) if who == "Bearer PASS1" and LOGIN.split("/")[1] in p else self.no(403, "no")
        if who != "Bearer PASS2": return self.no(401, "who are you")
        if mood.get("stranger"): return self.no(403, "The caller does not have permission")
        if p.endswith("/edits"): return self.out(200, {"id": "E1"})
        if m == "DELETE": return self.out(200, {})
        if "/upload/" in p: return self.no(403, "Version code 17 has already been used.") if mood.get("used") else self.out(200, {"versionCode": 17})
        if "/countryAvailability/" in p: return self.out(200, {"countries": [{"countryCode": "SG"}, {"countryCode": "MY"}]})
        if "/generatedApks/" in p:
            if mood.get("secret"): return self.no(403, "not for you")
            if mood.get("unmade"): return self.out(200, {})
            return self.out(200, {"generatedApks": [{"certificateSha256Hash": "AA:BB:CC:DD:EE:FF:00", "generatedUniversalApk": {"downloadId": "u"}, "generatedSplitApks": [
                {"moduleName": "base", "variantId": 1, "downloadId": "a"}, {"moduleName": "base", "splitId": "config.arm64_v8a", "variantId": 1, "downloadId": "b"}]}]})
        if m == "GET": return self.out(200, {"tracks": [{"track": "alpha", "releases": [{"name": "1.0.1 (16)", "versionCodes": ["16"], "status": "completed"}]}, {"track": "production"}]})
        if m == "PUT":
            mood["status"] = json.loads(raw)["releases"][0]["status"]
            return self.out(200, {})
        if mood.get("draft") and mood["status"] != "draft": return self.no(400, "Only releases with status draft may be created on draft app.")
        if mood.get("held") and "changesNotSentForReview=true" not in p: return self.no(400, "Changes cannot be sent for review automatically. Please set the query parameter changesNotSentForReview to true.")
        return self.out(200, {"id": "E1"})
    do_GET = do_POST = do_PUT = do_DELETE = any


srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Google)
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{srv.server_port}"
aab = pathlib.Path(tempfile.mkdtemp()) / "x.aab"
aab.write_bytes(b"bundle" * 1000)
bad = 0


def play(name, args, want_code, want, never=(), login=LOGIN, **moods):
    global bad
    seen.clear(); mood.clear(); mood.update(moods)
    env = {**os.environ, "PLAY_API": url, "PLAY_STS": url, "PLAY_IAM": url, "GOOGLE_PLAY_LOGIN": login, "NO_PROXY": "*", "no_proxy": "*",
           "ACTIONS_ID_TOKEN_REQUEST_URL": url + "/oidc?v=1", "ACTIONS_ID_TOKEN_REQUEST_TOKEN": "T"}
    r = subprocess.run([sys.executable, "-B", str(HERE / "send_play.py"), *args], env=env, capture_output=True, text=True)
    text = r.stdout + r.stderr
    ok = (r.returncode == 0) == want_code and all(w in text for w in want) and not any(n in text for n in never)
    print("ok  " if ok else "FAIL", name, "" if ok else "\n" + text)
    bad += not ok


def calls(m, part): return [s for s in seen if s[0] == m and part in s[1]]


def check(name, ok):
    global bad
    print("ok  " if ok else "FAIL", name)
    bad += not ok


S = ["send", str(aab), "--track=alpha", "--name=1.0.2"]
play("looking tells the tracks", ["look"], True, ['track "alpha": 1.0.1 (16) codes 16 completed', 'track "production": nothing yet'])
check("...and changes nothing", not calls("PUT", "") and not calls("POST", ":commit") and not calls("POST", "/upload/") and calls("DELETE", "/edits/E1"))
play("...the countries, and the files made for the phones", ["look"], True, ['countries of "alpha": 2; Malaysia is in', "files made from 16: signed AA:BB", "2 pieces in 1 kinds of phone (base/config.arm64_v8a, base/master)"])
play("...a bundle Google has made nothing of", ["look"], True, ["files made from 16: NONE"], unmade=True)
play("...what Google does not tell stops nothing", ["look"], True, ["files made from 16: Google does not say (403", 'track "production": nothing yet'], secret=True)
play("a bundle goes to the closed test", S, True, ["uploaded: version code 17", "1.0.2 (17) is on its way"])
put = json.loads(calls("PUT", "/tracks/alpha")[0][2])["releases"][0]
check("...whole, with its name and its notes in three languages", calls("POST", "/upload/")[0][2] == aab.read_bytes() and put["name"] == "1.0.2 (17)"
      and put["versionCodes"] == ["17"] and [n["language"] for n in put["releaseNotes"]] == ["en-US", "ms", "zh-CN"] and put["status"] == "completed")
play("an app Google has not let out yet: left as a draft", S, True, ["waits there as a draft"], draft=True)
play("Google wants the button pressed", S, True, ["Send for review"], held=True)
play("the same number twice", S, False, ["already been used"], used=True)
check("...nothing is committed then", not calls("POST", ":commit"))
play("not invited yet", ["look"], False, ["Users and permissions"], stranger=True)
play("never to everybody", ["send", str(aab), "--track=production", "--name=1"], False, ["is public"])
check("...it does not even open an edit", not calls("POST", "/edits"))
play("no login set", ["look"], False, ["GOOGLE_PLAY_LOGIN is missing"], login="")
print("SEND_PLAY", "all well" if not bad else f"failed: {bad}")
sys.exit(1 if bad else 0)

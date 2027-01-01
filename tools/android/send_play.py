#!/usr/bin/env python3
"""Sends the app bundle to a test track of Google Play, or only looks whether the login works. Run by google-play.yml.

  send_play.py look                                  the tracks there are, what each holds, for which countries, and the files
                                                     that Google has made of it for the phones; changes nothing
  send_play.py send FILE.aab --track=alpha --name=1.0.1

"alpha" is Google's own name for the first closed test. Public tracks are refused: going public stays a button in the Play Console.
No key: GitHub vouches for this run, Google changes that into a pass for an hour (tools/android/play_login.sh sets it up).
"""
import json, os, pathlib, sys, urllib.error, urllib.parse, urllib.request

APP = "my.kampung.malaysia"
API = os.environ.get("PLAY_API", "https://androidpublisher.googleapis.com")
STS = os.environ.get("PLAY_STS", "https://sts.googleapis.com")
IAM = os.environ.get("PLAY_IAM", "https://iamcredentials.googleapis.com")
NOTES = pathlib.Path(__file__).resolve().parents[2] / "store/google-play/whats-new"
PUBLIC = ("production", "beta")
HELP = {
    401: "Google does not accept the pass.",
    403: "The helper account may not do this. Play Console > Users and permissions: is it invited, with this app and \"Release apps to testing tracks\"? (New rights can take a while.)",
    404: "Google Play does not know this app for this account, or the track has another name (run \"only test the login\" to see the names).",
}


class Refused(Exception):
    def __init__(self, code, text):
        super().__init__(text)
        self.code = code


def ask(method, url, body=None, head=None, raw=None, wait=60):
    head = dict(head or {})
    data = raw
    if body is not None:
        data = json.dumps(body).encode()
        head["Content-Type"] = "application/json"
    if data is None and method != "GET":
        data = b""
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data=data, headers=head, method=method), timeout=wait) as r:
            text = r.read()
            return json.loads(text) if text else {}
    except urllib.error.HTTPError as e:
        text = e.read().decode(errors="replace")
        try:
            err = json.loads(text)
            text = err["error"]["message"] if isinstance(err.get("error"), dict) else err.get("error_description", text)
        except (ValueError, KeyError):
            pass
        raise Refused(e.code, text[:600]) from None


def login():
    who = os.environ.get("GOOGLE_PLAY_LOGIN", "").strip()
    number, _, mail = who.partition("/")
    if not number.isdigit() or not mail.endswith(".iam.gserviceaccount.com"):
        sys.exit("GOOGLE_PLAY_LOGIN is missing or incomplete: see store/google-play/README.md, part 7.")
    door = f"//iam.googleapis.com/projects/{number}/locations/global/workloadIdentityPools/github/providers/kampung"
    url = os.environ["ACTIONS_ID_TOKEN_REQUEST_URL"] + "&audience=" + urllib.parse.quote("https:" + door, safe="")
    card = ask("GET", url, head={"Authorization": "Bearer " + os.environ["ACTIONS_ID_TOKEN_REQUEST_TOKEN"]})["value"]
    pass1 = ask("POST", STS + "/v1/token", {
        "grantType": "urn:ietf:params:oauth:grant-type:token-exchange", "audience": door, "scope": "https://www.googleapis.com/auth/cloud-platform",
        "requestedTokenType": "urn:ietf:params:oauth:token-type:access_token", "subjectTokenType": "urn:ietf:params:oauth:token-type:jwt", "subjectToken": card,
    })["access_token"]
    pass2 = ask("POST", f"{IAM}/v1/projects/-/serviceAccounts/{mail}:generateAccessToken", {"scope": ["https://www.googleapis.com/auth/androidpublisher"]},
                {"Authorization": "Bearer " + pass1})["accessToken"]
    for secret in (card, pass1, pass2):
        print("::add-mask::" + secret)
    print("login: Google lets this workflow in as", mail)
    return {"Authorization": "Bearer " + pass2}


def notes():
    out = []
    for f in sorted(NOTES.glob("*.txt")):
        text = f.read_text(encoding="utf-8").strip()
        if len(text) > 500:
            sys.exit(f"{f.name}: Google Play takes 500 letters at most, this has {len(text)}")
        if text:
            out.append({"language": f.stem, "text": text})
    return out


def tell(what, find):
    """One more line for look: what Google does not want to tell stops nothing."""
    try:
        print(f"{what}: {find()}")
    except Refused as e:
        print(f"{what}: Google does not say ({e.code}: {e})")


def lands(a):
    codes = sorted(c["countryCode"] for c in a.get("countries", []))
    rest = ", and the rest of the world" if a.get("restOfWorld") else ""
    return f"{len(codes)}{rest}; Malaysia is {'in' if 'MY' in codes else 'NOT named'}" + ("; the same as for the public" if a.get("syncWithProduction") else "")


def made(code, head):
    """What Google has made of a bundle for the phones. Without these files the store shows the game and "Can't download"."""
    url = f"{API}/androidpublisher/v3/applications/{APP}/generatedApks/{code}"
    out = []
    for g in ask("GET", url, head=head).get("generatedApks", []):
        splits = g.get("generatedSplitApks", [])
        kinds = sorted({f"{x.get('moduleName', '?')}/{x.get('splitId') or 'master'}" for x in splits})
        out.append(f"signed {g.get('certificateSha256Hash', '?')[:17]}..., {len(splits)} pieces in {len({x.get('variantId') for x in splits})} kinds of phone "
                   f"({', '.join(kinds)}), {len(g.get('generatedStandaloneApks', []))} whole, {len(g.get('generatedAssetPackSlices', []))} asset packs"
                   + (", one for every phone" if g.get("generatedUniversalApk") else ""))
    return " | ".join(out) or "NONE"


def look(head):
    base = f"{API}/androidpublisher/v3/applications/{APP}/edits"
    edit = ask("POST", base, {}, head)["id"]
    try:
        for t in ask("GET", f"{base}/{edit}/tracks", head=head).get("tracks", []):
            held = "; ".join(f"{r.get('name', '?')} codes {','.join(r.get('versionCodes', [])) or '-'} {r.get('status')}" for r in t.get("releases", []))
            print(f"track \"{t['track']}\": {held or 'nothing yet'}")
            codes = [c for r in t.get("releases", []) for c in r.get("versionCodes", [])]
            if codes:
                tell(f"  countries of \"{t['track']}\"", lambda: lands(ask("GET", f"{base}/{edit}/countryAvailability/{urllib.parse.quote(t['track'], safe='')}", head=head)))
            for code in codes:
                tell(f"  files made from {code}", lambda: made(code, head))
    finally:
        ask("DELETE", f"{base}/{edit}", head=head)   # (nothing was changed)


def send(head, bundle, track, name):
    if track in PUBLIC or track.endswith((":production", ":beta")):
        sys.exit(f"\"{track}\" is public. This only sends to tests: promote the release in the Play Console.")
    base = f"{API}/androidpublisher/v3/applications/{APP}/edits"
    words = notes()
    edit = ask("POST", base, {}, head)["id"]
    code = ask("POST", f"{API}/upload/androidpublisher/v3/applications/{APP}/edits/{edit}/bundles?uploadType=media", raw=pathlib.Path(bundle).read_bytes(),
               head={**head, "Content-Type": "application/octet-stream"}, wait=600)["versionCode"]
    print("uploaded: version code", code)

    def put(status):
        ask("PUT", f"{base}/{edit}/tracks/{urllib.parse.quote(track, safe='')}", {"track": track, "releases": [
            {"name": f"{name} ({code})", "versionCodes": [str(code)], "status": status, "releaseNotes": words}]}, head)

    status, held = "completed", False
    put(status)
    while True:
        try:
            ask("POST", f"{base}/{edit}:commit" + ("?changesNotSentForReview=true" if held else ""), head=head)
            break
        except Refused as e:
            if "draft app" in str(e) and status != "draft":        # an app that Google has not let out yet takes drafts only
                status = "draft"
                put(status)
            elif "changesNotSentForReview" in str(e) and not held:  # Google wants a person to press the button this time
                held = True
            else:
                raise
    if status == "draft":
        print(f"::warning title=One more step in the Play Console::{name} ({code}) waits there as a draft: open the closed test, check it, and roll it out.")
    elif held:
        print(f"::warning title=One more step in the Play Console::{name} ({code}) is there: Publishing overview > Send for review.")
    else:
        print(f"::notice title=Google Play::{name} ({code}) is on its way to the testers of \"{track}\"; Google looks at it first.")


def main(args):
    opts = dict(a[2:].split("=", 1) for a in args if a.startswith("--"))
    rest = [a for a in args if not a.startswith("--")]
    try:
        if rest[:1] == ["look"]:
            look(login())
        elif rest[:1] == ["send"] and len(rest) == 2:
            send(login(), rest[1], opts.get("track", "alpha"), opts["name"])
        else:
            sys.exit(__doc__)
    except Refused as e:
        print(f"::error title=Google said no ({e.code})::{e}")
        sys.exit(HELP.get(e.code, "Nothing was sent."))


if __name__ == "__main__":
    main(sys.argv[1:])

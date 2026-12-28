#!/usr/bin/env python3
# Collects PR / build / deploy state. Usage: snap.py OUT.json ; prints a stable one-line-per-fact state for diffing.
import json,subprocess,sys,datetime,os
R="repos/weikhjan/kampung-melaka"; G=subprocess.run(["git","rev-parse","--show-toplevel"],cwd=os.path.dirname(os.path.abspath(__file__)),capture_output=True,text=True).stdout.strip(); STATE=os.environ.get("TEAM_STATE",".")
def api(p):
    return json.loads(subprocess.run(["gh","api",p],check=True,capture_output=True,text=True,timeout=60).stdout)
def git(*a): return subprocess.run(["git","-C",G,*a],capture_output=True,text=True,timeout=120)
if git("fetch","-q","--prune","origin").returncode: sys.exit("git fetch failed")
prs=[];pg=1
while True:
    b=api(f"{R}/pulls?state=all&per_page=100&page={pg}"); prs+=b
    if len(b)<100: break
    pg+=1
runs=api(f"{R}/actions/workflows/build.yml/runs?branch=main&per_page=100")["workflow_runs"]
deps=api(f"{R}/actions/workflows/deploy-cloudflare.yml/runs?branch=main&per_page=30")["workflow_runs"]
bysha={}
for r in runs: bysha.setdefault(r["head_sha"],r)
def res(r): return r["conclusion"] if r["status"]=="completed" else "running"
T=lambda x:datetime.datetime.fromisoformat(x.replace("Z","+00:00"))
line=git("rev-list","--first-parent","--reverse","origin/main").stdout.split(); pos={c:i for i,c in enumerate(line)}
def steps(r):
    """What a build is doing: the step it is at or failed at, how far, how long."""
    if not r: return None
    js=[j for j in api(f"{R}/actions/runs/{r['id']}/jobs?per_page=50")["jobs"] if j["name"]!="pages"]
    st=[(j["name"],x) for j in js for x in j.get("steps",[])]
    now=next((x["name"] for _,x in st if x["status"]=="in_progress"),None)
    bad=next((x["name"] for _,x in st if x["conclusion"]=="failure"),None)
    names={"check":"tests","export":"packaging","publish":"downloads"}
    return dict(result=res(r),started=r["run_started_at"],ended=r["updated_at"] if r["status"]=="completed" else None,url=r["html_url"],step=now,failed=bad,
        jobs=[dict(n=names.get(j["name"],j["name"]),r=j["conclusion"] if j["status"]=="completed" else "running" if j["status"]=="in_progress" else "waiting") for j in js])
rows=[]
for p in prs:
    n=p["number"]; row=dict(n=n,title=p["title"],url=p["html_url"],branch=p["head"]["ref"],opened=p["created_at"],merged=p["merged_at"],closed=p["closed_at"],draft=p["draft"])
    if p["merged_at"]:
        ok=all(git("merge-base","--is-ancestor",s,"origin/main").returncode==0 for s in (p["merge_commit_sha"],p["head"]["sha"]))
        r=bysha.get(p["merge_commit_sha"])
        row.update(state="merged",merge="in main" if ok else "check",build=res(r) if r else "none",buildUrl=r["html_url"] if r else None)
    elif p["state"]=="closed": row.update(state="closed",merge="not merged",build="none")
    else:
        d=api(f"{R}/pulls/{n}")
        c=api(f"{R}/commits/{p['head']['sha']}/check-runs?per_page=100")["check_runs"]
        bad=[x for x in c if x["conclusion"] in("failure","timed_out")]; run=[x for x in c if x["status"]!="completed"]
        m={True:"no conflicts",False:"conflict",None:"checking"}[d["mergeable"]]
        row.update(state="open",merge=m,mergeState=d["mergeable_state"],build="failure" if bad else "running" if run else "cancelled" if any(x["conclusion"]=="cancelled" for x in c) else "success" if c else "none",headSha=p["head"]["sha"][:7])
        tr=api(f"{R}/actions/workflows/build.yml/runs?head_sha={p['head']['sha']}&per_page=1")["workflow_runs"]
        if tr: row["test"]=steps(tr[0])
    rows.append(row)
op=[p for p in prs if p["state"]=="open"]
for r in rows:   # an open pull request whose work is already inside another open one goes in with it
    if r["state"]=="open":
        me=next(p for p in op if p["number"]==r["n"])
        r["within"]=next((q["number"] for q in op if q is not me and q["head"]["sha"]!=me["head"]["sha"] and git("merge-base","--is-ancestor",me["head"]["sha"],q["head"]["sha"]).returncode==0),None)
rows.sort(key=lambda r:r["merged"] or r["closed"] or "9",reverse=True)
real=[r for r in deps if r["conclusion"]!="skipped"]
L=lambda r:dict(started=r["run_started_at"],result=res(r),sha=r["head_sha"][:7],at=r["updated_at"],url=r["html_url"]) if r else None
out=dict(checkedAt=datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),main=git("rev-parse","--short=7","origin/main").stdout.strip(),build=L(runs[0] if runs else None),deploy=L(real[0] if real else None),prs=rows)
dg=next((r for r in real if r["conclusion"]=="success"),None)
if dg:
    out["liveSha"]=dg["head_sha"][:7]
    for r in rows:
        if r["state"]=="merged":
            sha=next(p["merge_commit_sha"] for p in prs if p["number"]==r["n"])
            i=pos.get(sha)
            if i is not None:   # the first good build and the first good deploy that carried it
                b=next((x for x in reversed(runs) if x["conclusion"]=="success" and pos.get(x["head_sha"],-1)>=i),None)
                d=next((x for x in reversed(real) if x["conclusion"]=="success" and pos.get(x["head_sha"],-1)>=i),None)
                if b: r["mins"]=round((T(b["updated_at"])-T(b["run_started_at"])).total_seconds()/60)
                if d and pos.get(real[-1]["head_sha"],0)<i: r["liveAt"]=d["updated_at"]
            r["live"]=git("merge-base","--is-ancestor",sha,dg["head_sha"]).returncode==0
    for r in rows:   # merged inside another pull request, so without a build of its own: it shares main's
        if r["state"]=="merged" and r["build"]=="none" and not r["live"] and runs:
            sha=next(p["merge_commit_sha"] for p in prs if p["number"]==r["n"])
            if git("diff","--name-only",dg["head_sha"],sha,"--","game",".github/workflows/build.yml").stdout: r["build"]=res(runs[0]); r["buildUrl"]=runs[0]["html_url"]
good=next((r for r in runs if r["conclusion"]=="success"),None)
if good:
    d=git("diff","--name-only",good["head_sha"],"origin/main","--","game","tools/test_sound.gd","tools/test_cabaran.gd","tools/test_saves.gd",".github/workflows/build.yml")
    if d.returncode==0: out["match"]=dict(built=good["head_sha"][:7],gameFiles=len(d.stdout.split("\n"))-1)
if out["build"] and out["build"]["result"] in("running","failure"): out["build"].update(steps(runs[0]))
t=os.path.join(STATE,'tasks.json')
out["tasks"]=json.load(open(t)) if os.path.exists(t) else []
json.dump(out,open(sys.argv[1],"w"),ensure_ascii=False)
for r in rows: print(f"PR #{r['n']} {r['state']} | {r['merge']} | build {r['build']} | {r.get('headSha','')}")
print("main",out["main"],"| build",out["build"] and (out["build"]["result"],out["build"]["sha"]),"| deploy",out["deploy"] and (out["deploy"]["result"],out["deploy"]["sha"]))

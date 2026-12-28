#!/usr/bin/env python3
"""The team's job list, shown in the village. The page is public: write titles and notes for anybody to read.
job.py add ID "Title" --kind build|fix|improve|check --who "Fable builder" [--note ..]
job.py set ID [--stage queued|working|checking|ready|stuck|done] [--note ..] [--pr N] [--who ..] [--title ..]
job.py list"""
import json,sys,os,datetime,argparse
F=os.path.join(os.environ.get("TEAM_STATE","."),"tasks.json")
L=json.load(open(F)) if os.path.exists(F) else []
now=datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
a=argparse.ArgumentParser(); a.add_argument("do"); a.add_argument("id",nargs="?"); a.add_argument("title0",nargs="?")
for k in("kind","who","note","stage","title"): a.add_argument("--"+k)
a.add_argument("--pr",type=int); a=a.parse_args()
j=next((x for x in L if x["id"]==a.id),None)
if a.do=="add":
    assert not j,"there already"; j=dict(id=a.id,title=a.title0,kind=a.kind or "build",stage=a.stage or "working",started=now,log=[]); L.append(j)
elif a.do=="set": assert j,"no such job"
if a.do!="list":
    for k in("kind","who","stage","title","pr"):
        v=getattr(a,k)
        if v is not None: j[k]=v
    if a.note: j["note"]=a.note; j["log"]=(j["log"]+[dict(at=now,t=a.note)])[-5:]
    j["updated"]=now; json.dump(L,open(F,"w"),ensure_ascii=False,indent=1)
for x in L: print(x["id"],x["stage"],x.get("who"),x.get("pr"),x["title"],"|",x.get("note"))

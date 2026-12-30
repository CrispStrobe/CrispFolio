"""Write passage counts only from a complete, successful real Dart pack log."""
import argparse,json,re
from pathlib import Path

def checked_counts(rows,log):
    expected={r["id"]:r for r in rows}
    if len(expected)!=len(rows):raise ValueError("duplicate expected edition")
    counts={}
    for line in log.splitlines():
        if line.startswith("PASS "):
            m=re.fullmatch(r"PASS ([a-z0-9][a-z0-9-]*) ([1-9][0-9]*)",line)
            if not m:raise ValueError("invalid PASS log")
            edition,n=m.group(1),int(m.group(2))
            if edition not in expected or edition in counts:raise ValueError("unexpected or repeated PASS")
            r=expected[edition]
            if r.get("reader_passages") is not None and r["reader_passages"]!=n:raise ValueError("previous passage count differs")
            if n>r["nonempty_segments"]:raise ValueError("pack count exceeds checked source segments")
            counts[edition]=n
    if set(counts)!=set(expected):raise ValueError("incomplete pack evidence")
    return counts

def write_registry(path,data):
    # One edition per line: readable Git diffs without repeating indentation
    # for thousands of revision-pinned verse selections.
    raw='{"schema":'+json.dumps(data["schema"])+',"works":[\n'+',\n'.join(json.dumps(r,ensure_ascii=False,separators=(',',':')) for r in data["works"])+'\n]}\n'
    path.write_text(raw,encoding="utf-8")

def update(path,log):
    data=json.loads(path.read_bytes());counts=checked_counts(data["works"],log.read_text())
    for r in data["works"]:r["reader_passages"]=counts[r["id"]]
    write_registry(path,data)
    return sum(counts.values())

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("registry",type=Path);p.add_argument("log",type=Path);a=p.parse_args()
    print("Verified reader passages",update(a.registry,a.log))

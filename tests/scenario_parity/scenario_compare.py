import json, sys

def load_trace(path):
    rows=[]
    with open(path, encoding='utf-8-sig') as f:
        for line in f:
            line=line.strip()
            if line:
                rows.append(json.loads(line))
    return rows

def main():
    if len(sys.argv)<3:
        print('usage: scenario_compare.py old.jsonl new.jsonl [maxdiffs]')
        return 1
    old=load_trace(sys.argv[1]); new=load_trace(sys.argv[2])
    maxdiffs=int(sys.argv[3]) if len(sys.argv)>3 else 20
    print(f'rows old={len(old)} new={len(new)}')
    fields=['step','action','index','label','path','scene','choices','tasks','nums','res_exists','res_size']
    diffs=0
    n=min(len(old),len(new))
    for i in range(n):
        a,b=old[i],new[i]
        for f in fields:
            av,bv=a.get(f),b.get(f)
            if av!=bv:
                print(f'DIFF line={i} step={a.get("step")} action={a.get("action")} label={a.get("label")} field={f}')
                if f=='nums':
                    ao=a.get(f) or []; bo=b.get(f) or []
                    m=max(len(ao),len(bo)); shown=0
                    for k in range(m):
                        x=ao[k] if k<len(ao) else '<missing>'
                        y=bo[k] if k<len(bo) else '<missing>'
                        if x!=y:
                            print(f'  nums[{k}] old={x} new={y}')
                            shown+=1
                            if shown>=12: break
                else:
                    print('  old:',repr(av)[:500])
                    print('  new:',repr(bv)[:500])
                diffs+=1
                if diffs>=maxdiffs:
                    print('stopping at maxdiffs'); return 2
        if diffs>=maxdiffs:
            break
    if diffs==0 and len(old)==len(new):
        print('PARITY_OK all rows and fields identical')
        return 0
    if diffs==0:
        print('common prefix identical; row counts differ')
        return 3
    print('diffs=',diffs)
    return 2

if __name__=='__main__':
    sys.exit(main())
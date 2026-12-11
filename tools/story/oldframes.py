import sys,re,json
sys.path.insert(0,'/home/claude/tools')
from anims import extract,rects,floats
def vecs(s): return [(float(a),float(b)) for a,b in re.findall(r'Vector2\(([-\d\.e]+), ([-\d\.e]+)\)',s)]
def bools(s):
    m=re.search(r'"values": \[([^\]]*)\]',s); return [x.strip()=='true' for x in m.group(1).split(',')] if m else []
def at(times,vals,t):
    v=vals[0] if vals else None
    for tt,vv in zip(times,vals):
        if tt<=t+1e-4: v=vv
    return v
def frames(tscn,sprite):
    anims,sprites=extract(tscn)
    base=sprites.get(sprite,{})
    out={}
    for n,a in anims.items():
        tr=a['tracks']
        rt=tr.get(sprite+':region_rect')
        if not rt: continue
        rs=rects(rt['raw']); ts=rt['times']
        pt=tr.get(sprite+':position'); ps=vecs(pt['raw']) if pt else []
        ft=tr.get(sprite+':flip_h'); fs=bools(ft['raw']) if ft else []
        fr=[]
        for t,r in zip(ts,rs):
            p=at(pt['times'],ps,t) if pt else base.get('pos')
            f=at(ft['times'],fs,t) if ft else None
            fr.append({'t':t,'rect':r,'pos':p,'flip':f})
        out[n]={'length':a['length'],'loop':a['loop'],'frames':fr}
    return base,out
if __name__=='__main__':
    base,out=frames(sys.argv[1],sys.argv[2])
    print('BASE',base)
    for n,a in sorted(out.items()):
        print(n,a['length'],a['loop'],[ (f['t'],f['pos'],f['flip']) for f in a['frames']])

import sys,re,json
sys.path.insert(0,'/home/claude/tools')
from tscn import parse,vec
def rects(s):
    return [tuple(float(x) for x in m) for m in re.findall(r'Rect2\(([-\d\.e]+), ([-\d\.e]+), ([-\d\.e]+), ([-\d\.e]+)\)',s)]
def floats(s):
    m=re.search(r'PackedFloat32Array\(([^)]*)\)',s)
    return [float(x) for x in m.group(1).split(',')] if m and m.group(1).strip() else []
def extract(path):
    B=parse(path)
    ext={a['id']:a.get('path') for k,a,p in B if k=='ext_resource'}
    subs={a['id']:(k,a,p) for k,a,p in B if k=='sub_resource'}
    nodes=[(a,p) for k,a,p in B if k=='node']
    anims={}
    for sid,(k,a,p) in subs.items():
        if a.get('type')!='Animation': continue
        name=p.get('resource_name','').strip('"')
        length=float(p.get('length','1'))
        loop=p.get('loop_mode','0')
        tracks={}
        i=0
        while f'tracks/{i}/path' in p:
            path_=re.search(r'NodePath\("(.+)"\)',p[f'tracks/{i}/path']).group(1)
            keys=p.get(f'tracks/{i}/keys','')
            tracks[path_]={'times':floats(keys),'raw':keys[:20000]}
            i+=1
        anims[name]={'length':length,'loop':loop,'tracks':tracks}
    sprites={}
    for a,p in nodes:
        if a.get('type')=='Sprite2D':
            par=a.get('parent','')
            full=(a['name'] if par=='.' else (par+'/'+a['name'])) if par else a['name']
            tex=re.search(r'"(.+)"',p.get('texture','')) 
            sprites[full]={'tex':ext.get(tex.group(1)) if tex else None,'pos':vec(p.get('position')),'scale':vec(p.get('scale')),'offset':vec(p.get('offset')),'flip_h':p.get('flip_h'),'region':rects(p.get('region_rect',''))}
    return anims,sprites
if __name__=='__main__':
    anims,sprites=extract(sys.argv[1])
    print('SPRITES'); [print(' ',k,v) for k,v in sprites.items()]
    for n,a in sorted(anims.items()):
        print(n,a['length'],a['loop'])
        for tp,t in a['tracks'].items():
            r=rects(t['raw'])
            extra='' if r else t['raw'][:150].replace('\n',' ')
            print('    ',tp,len(t['times']),'rects',len(r), r[:2], extra)

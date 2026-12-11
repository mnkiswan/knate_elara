import sys,re,os,json
sys.path.insert(0,'/home/claude/tools')
from tscn import parse,vec
from tiles import props_for,pts
def rot(s):
    try: return float(s)
    except: return 0.0
def extract_level(path):
    B=parse(path)
    ext={a['id']:a.get('path') for k,a,p in B if k=='ext_resource'}
    nodes=[(a,p) for k,a,p in B if k=='node']
    xf={}  # path -> (pos, scale)
    out={'bgs':[],'polys':[],'portals':[],'inst':[]}
    root=None
    for a,p in nodes:
        name=a['name']; par=a.get('parent')
        if par is None: path_='.'; root=name
        elif par=='.': path_=name
        else: path_=par+'/'+name
        ppos,psc=xf.get(par if par else '',((0,0),(1,1))) if par not in (None,'.') else ((0,0),(1,1))
        lp=vec(p.get('position')) or (0,0); ls=vec(p.get('scale')) or (1,1)
        gp=(ppos[0]+lp[0]*psc[0], ppos[1]+lp[1]*psc[1]); gs=(psc[0]*ls[0],psc[1]*ls[1])
        xf[path_]=(gp,gs)
        t=a.get('type','')
        inst=a.get('instance')
        if inst:
            ip=ext.get(re.search(r'"(.+)"',inst).group(1))
            if ip and ip.endswith('portal.tscn'):
                out['portals'].append({'name':name,'pos':gp,'scale':gs,'towards':p.get('towards','').strip('"')})
            else:
                out['inst'].append({'name':name,'scene':ip,'pos':gp,'scale':gs})
        if t=='Sprite2D' and 'texture' in p:
            tex=ext.get(re.search(r'"(.+)"',p['texture']).group(1))
            out['bgs'].append({'name':name,'tex':tex,'pos':gp,'scale':gs,'centered':p.get('centered','true')!='false','offset':vec(p.get('offset')) or (0,0),'z':int(p.get('z_index','0'))})
        if t=='CollisionPolygon2D' and 'polygon' in p:
            out['polys'].append([(gp[0]+x*gs[0],gp[1]+y*gs[1]) for x,y in pts(p['polygon'])])
    out['props']=props_for(path)
    return out

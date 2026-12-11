import sys,re,os
sys.path.insert(0,'/home/claude/tools')
from tscn import parse,vec
OLD='/home/claude/old'; UP='/mnt/user-data/uploads/KnateElaraGame'
def vi(s,d=(16,16)):
    m=re.search(r'Vector2i?\(([-\d\.e]+), ([-\d\.e]+)\)',s or '')
    return (float(m.group(1)),float(m.group(2))) if m else d
def pts(s):
    m=re.search(r'PackedVector2Array\(([^)]*)\)',s or '')
    if not m or not m.group(1).strip(): return []
    v=[float(x) for x in m.group(1).split(',')]; return list(zip(v[::2],v[1::2]))
def load_tileset(path=OLD+'/Tilemaps/objects.tscn', tsid=None):
    B=parse(path)
    ext={a['id']:a.get('path') for k,a,p in B if k=='ext_resource'}
    subs={a['id']:(a,p) for k,a,p in B if k=='sub_resource'}
    ts=[(a,p) for a,p in subs.values() if a.get('type')=='TileSet']
    if tsid: ts=[subs[tsid]]
    a,p=ts[0]
    tile_size=vi(p.get('tile_size'))
    sources={}
    for k,v in p.items():
        m=re.match(r'sources/(\d+)$',k)
        if not m: continue
        sid=int(m.group(1)); ref=re.search(r'"(.+)"',v).group(1)
        sa,sp=subs[ref]
        if sa['type']=='TileSetAtlasSource':
            tex=ext[re.search(r'"(.+)"',sp['texture']).group(1)]
            rs=vi(sp.get('texture_region_size'))
            tiles={}
            for kk,vv in sp.items():
                mm=re.match(r'(\d+):(\d+)/(.*)$',kk)
                if not mm: continue
                c=(int(mm.group(1)),int(mm.group(2))); rest=mm.group(3)
                t=tiles.setdefault(c,{'size':(1,1),'origin':(0,0),'ysort':0,'z':0,'polys':[]})
                if rest=='size_in_atlas': t['size']=vi(vv)
                elif rest=='0/texture_origin': t['origin']=vi(vv,(0,0))
                elif rest=='0/y_sort_origin': t['ysort']=int(vv)
                elif rest=='0/z_index': t['z']=int(vv)
                elif re.match(r'0/physics_layer_0/polygon_\d+/points',rest): t['polys'].append(pts(vv))
            sources[sid]={'type':'atlas','tex':tex,'rs':rs,'tiles':tiles}
        else:
            scenes={}
            for kk,vv in sp.items():
                mm=re.match(r'scenes/(\d+)/scene',kk)
                if mm: scenes[int(mm.group(1))]=ext[re.search(r'"(.+)"',vv).group(1)]
            sources[sid]={'type':'scenes','scenes':scenes}
    return tile_size,sources
def decode(data):
    v=[int(x) for x in re.search(r'PackedInt32Array\(([^)]*)\)',data).group(1).split(',') if x.strip()]
    cells=[]
    for i in range(0,len(v),3):
        a,b,c=v[i],v[i+1],v[i+2]
        x=a&0xFFFF; y=(a>>16)&0xFFFF
        if x>=0x8000: x-=0x10000
        if y>=0x8000: y-=0x10000
        sid=b&0xFFFF; ax=(b>>16)&0xFFFF; ay=c&0xFFFF; alt=(c>>16)&0xFFFF
        cells.append(((x,y),sid,(ax,ay),alt))
    return cells
def props_for(scene_path):
    """returns list of props: dict(kind, tex, region, pos(center), ysort_y, z, polys(world)) and scene instances"""
    B=parse(scene_path)
    out=[]
    for k,a,p in B:
        if k!='node' or 'layer_0/tile_data' not in p: continue
        ts,sources=load_tileset()
        off=vec(p.get('position')) or (0,0)
        for (cx,cy),sid,ac,alt in decode(p['layer_0/tile_data']):
            src=sources.get(sid)
            if not src: continue
            center=(off[0]+cx*ts[0]+ts[0]/2, off[1]+cy*ts[1]+ts[1]/2)
            if src['type']=='scenes':
                out.append({'kind':'scene','scene':src['scenes'].get(alt),'pos':center}); continue
            t=src['tiles'].get(ac)
            if not t: continue
            rs=src['rs']; w=t['size'][0]*rs[0]; h=t['size'][1]*rs[1]
            region=(ac[0]*rs[0],ac[1]*rs[1],w,h)
            pos=(center[0]-t['origin'][0], center[1]-t['origin'][1])  # texture center
            polys=[[(center[0]+x,center[1]+y) for x,y in poly] for poly in t['polys']]
            out.append({'kind':'tile','tex':src['tex'],'region':region,'pos':pos,'ysort':center[1]+t['ysort'],'z':t['z'],'polys':polys,'node':a.get('name')})
    return out

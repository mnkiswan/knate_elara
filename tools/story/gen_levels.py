import sys,os,json,math
sys.path.insert(0,'/home/claude/tools')
from level import extract_level
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
OLD='/home/claude/old/'; UP='/mnt/user-data/uploads/KnateElaraGame/'; S2='/home/claude/src2/'
K='/home/claude/knate/'
def srcp(res):
    p=res.replace('res://','')
    for b in (UP,S2):
        if os.path.exists(b+p): return b+p
    raise FileNotFoundError(res)
_imgs={}
def img(res):
    if res not in _imgs: _imgs[res]=Image.open(srcp(res)).convert('RGBA')
    return _imgs[res]

def pack(sizes,maxw=4096,pad=4):
    order=sorted(range(len(sizes)),key=lambda i:-sizes[i][1]); x=y=0; rowh=0; pos=[None]*len(sizes); W=0
    for i in order:
        w,h=sizes[i]
        if x+w+pad>maxw: x=0; y+=rowh+pad; rowh=0
        pos[i]=(x,y); x+=w+pad; rowh=max(rowh,h); W=max(W,x)
    return pos,(W,y+rowh)

class Scene:
    def __init__(s): s.ext=[]; s.sub=[]; s.nodes=[]; s.extmap={}
    def ext_res(s,typ,path):
        if path in s.extmap: return s.extmap[path]
        i=f'{len(s.ext)+1}_r'; s.ext.append(f'[ext_resource type="{typ}" path="{path}" id="{i}"]'); s.extmap[path]=i; return i
    def sub_res(s,typ,body):
        i=f'{typ}_{len(s.sub)+1}'; s.sub.append(f'[sub_resource type="{typ}" id="{i}"]\n{body}'); return i
    def node(s,name,typ=None,parent=None,inst=None,props=None):
        h=f'[node name="{name}"'
        if typ: h+=f' type="{typ}"'
        if parent is not None: h+=f' parent="{parent}"'
        if inst: h+=f' instance=ExtResource("{inst}")'
        h+=']'
        body='\n'.join(f'{k} = {v}' for k,v in (props or {}).items())
        s.nodes.append(h+('\n'+body if body else ''))
    def text(s):
        return f'[gd_scene load_steps={len(s.ext)+len(s.sub)+1} format=3]\n\n'+'\n'.join(s.ext)+'\n\n'+'\n\n'.join(s.sub)+'\n\n'+'\n\n'.join(s.nodes)+'\n'
V=lambda x,y: f'Vector2({round(x,2)}, {round(y,2)})'
def PV(pts): return 'PackedVector2Array(' + ', '.join(f'{round(x,1)}, {round(y,1)}' for x,y in pts) + ')'
def gdv(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return str(v)
    if isinstance(v,str): return v[4:] if v.startswith('RAW:') else '"'+v+'"'
    if isinstance(v,tuple) and len(v)==2: return V(*v)
    if isinstance(v,tuple) and len(v)==4: return f'Rect2({v[0]}, {v[1]}, {v[2]}, {v[3]})'
    if isinstance(v,tuple) and len(v)==3: return f'Color({v[0]}, {v[1]}, {v[2]}, 1)'
    raise Exception(repr(v))

def build(cfg):
    lid=cfg['id']; ws=cfg.get('ws',1.0)
    outdir=f'{K}assets/levels/{lid}/'; os.makedirs(outdir,exist_ok=True)
    L=extract_level(OLD+cfg['src']) if cfg.get('src') else {'bgs':[],'polys':[],'props':[],'portals':[],'inst':[]}
    sc=Scene()
    sc.ext_res('Script',cfg['script'])
    props={'level_id':'"'+lid+'"'}
    props.update({k:gdv(v) for k,v in cfg.get('exports',{}).items()})
    sc.node(cfg['name'],'Node2D',None,props={'script':'ExtResource("1_r")',**props})
    # ---- background tiles
    sc.node('Ground','Node2D','.',props={'z_index':'-100'})
    bgi=0
    for (res,x0,y0,scale) in cfg['bgs']:
        im=img(res)
        if cfg.get('bg_resize'):
            im=im.resize(cfg['bg_resize'],Image.LANCZOS); 
        W,H=im.size
        tw=math.ceil(W/4096); th=math.ceil(H/4096)
        stepx=math.ceil(W/tw); stepy=math.ceil(H/th)
        for ty in range(th):
            for tx in range(tw):
                box=(tx*stepx,ty*stepy,min(W,(tx+1)*stepx),min(H,(ty+1)*stepy))
                tile=im.crop(box)
                fn=f'bg_{bgi}_{tx}_{ty}.webp'
                if not os.path.exists(outdir+fn): tile.save(outdir+fn,'WEBP',quality=92,method=5)
                rid=sc.ext_res('Texture2D',f'res://assets/levels/{lid}/{fn}')
                sc.node(f'Bg{bgi}_{tx}_{ty}','Sprite2D','Ground',props={'texture':f'ExtResource("{rid}")','centered':'false','position':V(x0*ws+box[0]*scale*ws,y0*ws+box[1]*scale*ws),'scale':V(scale*ws,scale*ws)})
        bgi+=1
    # ---- overlays (animated / glow layers)
    for ov in cfg.get('overlays',[]):
        im=img(ov['tex'])
        if ov.get('crop_tight'): im=im.crop(im.getbbox())
        fn=ov['name']+'.webp'
        if not os.path.exists(outdir+fn): im.save(outdir+fn,'WEBP',quality=92,method=5)
        rid=sc.ext_res('Texture2D',f'res://assets/levels/{lid}/{fn}')
        p={'texture':f'ExtResource("{rid}")','position':V(ov['pos'][0]*ws,ov['pos'][1]*ws),'scale':V(ov.get('scale',(1,1))[0]*ws,ov.get('scale',(1,1))[1]*ws),'z_index':str(ov.get('z',-90))}
        if ov.get('modulate'): p['modulate']=f'Color{ov["modulate"]}'
        if ov.get('shader'):
            sh=sc.ext_res('Shader',ov['shader']); mid=sc.sub_res('ShaderMaterial',f'shader = ExtResource("{sh}")'); p['material']=f'SubResource("{mid}")'
        if ov.get('additive'):
            mid=sc.sub_res('CanvasItemMaterial','blend_mode = 1'); p['material']=f'SubResource("{mid}")'
        sc.node(ov['name'],'Sprite2D','Ground' if ov.get('ground',True) else '.',props=p)
    # ---- world + props
    sc.node('World','Node2D','.',props={'y_sort_enabled':'true'})
    tiles=[p for p in L['props'] if p['kind']=='tile']
    if tiles and not cfg.get('no_props'):
        uniq={}; order=[]
        for p in tiles:
            key=(p['tex'],tuple(int(v) for v in p['region']))
            if key not in uniq:
                rx,ry,rw,rh=key[1]; cr=img(p['tex']).crop((rx,ry,rx+rw,ry+rh)); bb=cr.getbbox() or (0,0,rw,rh)
                uniq[key]={'img':cr.crop(bb),'bb':bb,'rw':rw,'rh':rh}; order.append(key)
            p['key']=key
        pos,(AW,AH)=pack([uniq[k]['img'].size for k in order])
        atlas=Image.new('RGBA',(AW,AH)); 
        for k,pp in zip(order,pos): atlas.paste(uniq[k]['img'],pp); uniq[k]['ap']=pp
        atlas.save(outdir+'props.png',optimize=True)
        aid=sc.ext_res('Texture2D',f'res://assets/levels/{lid}/props.png')
        sc.node('GroundDecor','Node2D','.',props={'z_index':'-60'})
        for i,p in enumerate(tiles):
            u=uniq[p['key']]; iw,ih=u['img'].size; ax,ay=u['ap']; bb=u['bb']
            # texture center in world (old coords): p['pos']; tight box center offset
            cx=p['pos'][0]-u['rw']/2+bb[0]+iw/2; cy=p['pos'][1]-u['rh']/2+bb[1]+ih/2
            ysy=p['ysort']
            parent='GroundDecor' if p['z']<0 else 'World'
            sc.node(f'Prop{i}','Sprite2D',parent,props={'texture':f'ExtResource("{aid}")','region_enabled':'true','region_rect':f'Rect2({ax}, {ay}, {iw}, {ih})','position':V(cx*ws,ysy*ws),'offset':V(0,(cy-ysy)),'scale':V(ws,ws)})
        polys=[q for p in tiles if 'Plants.png' not in p['tex'] for q in p['polys'] if len(q)>2]
        if polys:
            sc.node('PropCollision','StaticBody2D','.',props={'collision_layer':'1','collision_mask':'0'})
            for i,q in enumerate(polys):
                sc.node(f'P{i}','CollisionPolygon2D','PropCollision',props={'polygon':PV([(x*ws,y*ws) for x,y in q])})
    # ---- walls
    sc.node('Walls','StaticBody2D','.',props={'collision_layer':'1','collision_mask':'0'})
    allp=[] if cfg.get('no_old_polys') else L['polys']
    for i,q in enumerate(allp+cfg.get('extra_polys',[])):
        sc.node(f'Wall{i}','CollisionPolygon2D','Walls',props={'build_mode':'1','polygon':PV([(x*ws,y*ws) for x,y in q])})
    for i,(c,sz) in enumerate(cfg.get('wall_rects',[])):
        rid=sc.sub_res('RectangleShape2D',f'size = {V(*sz)}')
        sc.node(f'Rect{i}','CollisionShape2D','Walls',props={'position':V(c[0],c[1]),'shape':f'SubResource("{rid}")'})
    # ---- markers
    sc.node('Markers','Node2D','.')
    for n,(x,y) in cfg.get('markers',{}).items():
        sc.node(n,'Marker2D','Markers',props={'position':V(x,y)})
    # ---- exits
    sc.node('Exits','Node2D','.')
    if cfg.get('exits'):
        ex=sc.ext_res('Script','res://src/world/exit.gd')
        for e in cfg['exits']:
            n,(x,y),(w,h),tgt,spawn,en,msg=e
            sc.node(n,'Area2D','Exits',props={'position':V(x,y),'script':f'ExtResource("{ex}")','target_level':f'"{tgt}"','target_spawn':f'"{spawn}"','enabled':gdv(en),'locked_message':gdv(msg),'size':V(w,h)})
    # ---- entities
    for i,ent in enumerate(cfg.get('entities',[])):
        kind,(x,y)=ent[0],ent[1]; pr=ent[2] if len(ent)>2 else {}
        name=pr.pop('_name',f'{kind.title().replace("_","")}{i}')
        if kind.endswith('.gd'):
            typ=pr.pop('_type','Node2D')
            sid=sc.ext_res('Script',kind)
            props={'position':V(x,y),'script':f'ExtResource("{sid}")'}
            for k,v in pr.items():
                if isinstance(v,str) and v.startswith('TEX:'):
                    tid=sc.ext_res('Texture2D',v[4:]); props[k]=f'ExtResource("{tid}")'
                else: props[k]=gdv(v)
            sc.node(name,typ,'World',props=props)
        else:
            path=f'res://scenes/actors/{kind}.tscn' if os.path.exists(f'{K}scenes/actors/{kind}.tscn') else f'res://scenes/world/{kind}.tscn'
            iid=sc.ext_res('PackedScene',path)
            props={'position':V(x,y)}; props.update({k:gdv(v) for k,v in pr.items()})
            sc.node(name,None,'World',inst=iid,props=props)
    os.makedirs(K+'scenes/levels',exist_ok=True)
    open(f'{K}scenes/levels/{cfg["scene"]}.tscn','w').write(sc.text())
    print('built',lid,'tiles' ,len(tiles),'polys',len(L['polys']))
    return L

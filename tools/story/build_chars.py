import sys,json,os,math
sys.path.insert(0,'/home/claude/tools')
from oldframes import frames as oldframes
from PIL import Image
import numpy as np
Image.MAX_IMAGE_PIXELS=None
UP='/mnt/user-data/uploads/KnateElaraGame/'
OLD='/home/claude/old/'
OUT='/home/claude/knate/assets/characters/'
SL='/home/claude/slices/'
DIRS=['down','up','left','right']
NUDGE={'knate':(0,-4),'elara':(0,-6)}
def old(tscn,sprite,mapping,scale):
    base,an=oldframes(OLD+tscn,sprite)
    res={}
    for newname,(oldname,fps,loop,pingpong) in mapping.items():
        a=an[oldname]; fr=a['frames']
        out=[]
        for i,f in enumerate(fr):
            nt=fr[i+1]['t'] if i+1<len(fr) else a['length']
            dur=max(0.05,nt-f['t'])
            pos=f['pos'] or base.get('pos') or (0,-80)
            out.append({'rect':f['rect'],'pos':pos,'dur':dur})
        if a['loop']=='2' or pingpong: out=out+out[-2:0:-1]
        res[newname]={'frames':out,'loop':loop,'fps':fps}
    return res
def slices(name,mapping,anchor_y=None):
    rows=json.load(open(SL+name+'.jpg.json'))
    res={}
    for newname,(refs,fps,loop) in mapping.items():
        out=[]
        for r in refs:
            ri,ci=map(int,r.split('.')); b=rows[ri][ci]
            w=b[2]-b[0]; h=b[3]-b[1]
            out.append({'rect':(b[0],b[1],w,h),'pos':None,'dur':1.0/fps})
        res[newname]={'frames':out,'loop':loop,'fps':fps}
    return res
def pack(sizes,maxw=4096,pad=2):
    order=sorted(range(len(sizes)),key=lambda i:-sizes[i][1])
    x=y=0; rowh=0; pos=[None]*len(sizes); W=0
    for i in order:
        w,h=sizes[i]
        if x+w+pad>maxw: x=0; y+=rowh+pad; rowh=0
        pos[i]=(x,y); x+=w+pad; rowh=max(rowh,h); W=max(W,x)
    return pos,(W,y+rowh)
def build(cid,sheet,anims,scale=1.0,feet_bottom=False,normalize=True):
    sp=UP+sheet
    if not os.path.exists(sp): sp='/home/claude/src2/'+sheet
    src=Image.open(sp).convert('RGBA')
    # collect unique frames
    uniq={}; flist=[]
    for an in anims.values():
        for f in an['frames']:
            key=tuple(int(v) for v in f['rect'])
            if key not in uniq:
                x,y,w,h=key
                crop=src.crop((x,y,x+w,y+h))
                bb=crop.getbbox() or (0,0,w,h)
                tight=crop.crop(bb)
                if scale!=1.0:
                    tight=tight.resize((max(1,round(tight.width*scale)),max(1,round(tight.height*scale))),Image.LANCZOS)
                uniq[key]={'img':tight,'bb':bb,'w':w,'h':h}
                flist.append(key)
            f['key']=key
    # feet anchoring for frames without pos: bottom-center of tight box at origin
    for an in anims.values():
        for f in an['frames']:
            u=uniq[f['key']]
            if f['pos'] is None:
                # place so bottom of opaque box sits at y=0 and center x at 0 (in original px)
                bb=u['bb']; f['pos']=(-( (bb[0]+bb[2])/2 - u['w']/2 ), -(bb[3]-u['h']/2))
    # compute each frame's tight box top-left relative to origin (scaled)
    minx=miny=1e9; maxx=maxy=-1e9
    for an in anims.values():
        for f in an['frames']:
            u=uniq[f['key']]; bb=u['bb']; w,h=u['w'],u['h']
            # region center at pos; tight box offset within region
            x0=(f['pos'][0]-w/2+bb[0])*scale; y0=(f['pos'][1]-h/2+bb[1])*scale
            f['tl']=(x0,y0); iw,ih=u['img'].size
            minx=min(minx,x0); miny=min(miny,y0); maxx=max(maxx,x0+iw); maxy=max(maxy,y0+ih)
    # normalize: reference = first anim's first frame; its opaque bottom-center -> origin
    ref=list(anims.values())[0]['frames'][0]; ru=uniq[ref['key']]; rw,rh=ru['img'].size
    dx=-(ref['tl'][0]+rw/2) + NUDGE.get(cid,(0,0))[0]; dy=-(ref['tl'][1]+rh) + NUDGE.get(cid,(0,0))[1]
    if not normalize: dx=dy=0
    minx=miny=1e9; maxx=maxy=-1e9
    for an in anims.values():
        for f in an['frames']:
            iw,ih=uniq[f['key']]['img'].size
            f['tl']=(f['tl'][0]+dx,f['tl'][1]+dy)
            x0,y0=f['tl']; minx=min(minx,x0); miny=min(miny,y0); maxx=max(maxx,x0+iw); maxy=max(maxy,y0+ih)
    half=math.ceil(max(-minx,maxx)); top=math.ceil(-miny); bot=math.ceil(max(0,maxy))
    W=2*half; H=top+bot; ox=half; oy=top
    sizes=[uniq[k]['img'].size for k in flist]
    pos,(AW,AH)=pack(sizes)
    atlas=Image.new('RGBA',(AW,AH),(0,0,0,0))
    for k,p in zip(flist,pos):
        atlas.paste(uniq[k]['img'],p); uniq[k]['ap']=p
    d=OUT+cid; os.makedirs(d,exist_ok=True)
    atlas.save(f'{d}/{cid}_atlas.png',optimize=True)
    # write SpriteFrames
    subs=[]; sid={}; lines=[]
    def sub_for(f):
        u=uniq[f['key']]; ax,ay=u['ap']; iw,ih=u['img'].size
        l=round(f['tl'][0]+ox); t=round(f['tl'][1]+oy)
        l=max(0,min(l,W-iw)); t=max(0,min(t,H-ih))
        key=(f['key'],l,t)
        if key not in sid:
            n=len(sid)+1; sid[key]=f'AtlasTexture_{n}'
            subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{n}"]\natlas = ExtResource("1_atlas")\nregion = Rect2({ax}, {ay}, {iw}, {ih})\nmargin = Rect2({l}, {t}, {W-iw}, {H-ih})\nfilter_clip = true\n')
        return sid[key]
    anim_txt=[]
    for name,an in anims.items():
        fps=an['fps']
        fr=[]
        for f in an['frames']:
            s=sub_for(f); rel=round(f['dur']*fps,3)
            fr.append(f'{{\n"duration": {rel},\n"texture": SubResource("{s}")\n}}')
        anim_txt.append('{\n"frames": [' + ', '.join(fr) + f'],\n"loop": {"true" if an["loop"] else "false"},\n"name": &"{name}",\n"speed": {float(fps)}\n}}')
    txt=f'[gd_resource type="SpriteFrames" load_steps={len(subs)+2} format=3]\n\n[ext_resource type="Texture2D" path="res://assets/characters/{cid}/{cid}_atlas.png" id="1_atlas"]\n\n' + '\n'.join(subs) + '\n[resource]\nanimations = [' + ', '.join(anim_txt) + ']\n'
    open(f'{d}/{cid}_frames.tres','w').write(txt)
    meta={'cell':[W,H],'origin':[ox,oy],'anims':list(anims.keys()),'atlas':[AW,AH]}
    json.dump(meta,open(f'{d}/{cid}.json','w'))
    # sprite scene
    open(f'{d}/{cid}_sprite.tscn','w').write(f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="SpriteFrames" path="res://assets/characters/{cid}/{cid}_frames.tres" id="1_frames"]\n\n[node name="Sprite" type="AnimatedSprite2D"]\nsprite_frames = ExtResource("1_frames")\nanimation = &"{list(anims.keys())[0]}"\ncentered = false\noffset = Vector2({-ox}, {-oy})\n')
    from PIL import ImageDraw
    cs=0.6; cw,ch=int(W*cs),int(H*cs); n=max(len(a['frames']) for a in anims.values())
    pv=Image.new('RGBA',(min(n,14)*cw+120,len(anims)*ch),(50,50,60,255)); d=ImageDraw.Draw(pv)
    for r,(name,an) in enumerate(anims.items()):
        d.text((2,r*ch+4),name,fill=(255,255,0,255))
        for c,f in enumerate(an['frames'][:14]):
            u=uniq[f['key']]; im=u['img']; im2=im.resize((max(1,int(im.width*cs)),max(1,int(im.height*cs))))
            bx=120+c*cw; by=r*ch
            pv.alpha_composite(im2,(bx+int((f['tl'][0]+ox)*cs),by+int((f['tl'][1]+oy)*cs)))
            d.line((bx,by+oy*cs,bx+cw,by+oy*cs),fill=(255,0,0,120)); d.line((bx+ox*cs,by,bx+ox*cs,by+ch),fill=(255,0,0,120))
    pv.convert('RGB').save(f'/home/claude/slices/pv_{cid}.jpg',quality=80)
    print(cid,'atlas',AW,AH,'cell',W,H,'origin',ox,oy,'frames',len(flist),'anims',len(anims))
    return meta

def dmap(prefix_old,fps,loop,ping=False,dirs=('Down','Up','Left','Right'),sep='-',new=None):
    new=new or prefix_old.lower()
    return {f'{new}_{d.lower()}':(f'{prefix_old}{sep}{d}',fps,loop,ping) for d in dirs}
if __name__=='__main__':
    which=sys.argv[1:] or ['all']
    def want(c): return 'all' in which or c in which
    if want('knate'):
        m={}; m.update(dmap('Idle',8,True,new='idle')); m.update(dmap('Run',12,True,new='run'))
        m.update(dmap('Attack1',14,False,new='attack1'))
        for d in ('Down','Up','Left','Right'):
            m[f'attack2_{d.lower()}']=(f'Attack1-{d}_2',14,False,False); m[f'attack3_{d.lower()}']=(f'Attack1-{d}_3',14,False,False)
        build('knate','Actors/Character/Knate/KnateSprite.png',old('Actors/Player/Knate/Knate.tscn','KnateSprite',m,1.0))
    if want('elara'):
        m={}; m.update(dmap('Idle',8,True,new='idle')); m.update(dmap('Run',12,True,new='run')); m.update(dmap('Attack1',10,False,new='attack1'))
        for d in ('Down','Up','Left','Right'):
            m[f'attack2_{d.lower()}']=(f'Attack1-{d}_2',10,False,False)
        build('elara','Actors/Player/Elara/ElaraSprite.png',old('Actors/Player/Elara/Elara.tscn','ElaraSprite',m,1.0))
    if want('knight'):
        m={}; m.update(dmap('Idle',4,True,new='idle')); m.update(dmap('Move',11,True,new='run')); m.update(dmap('Attack',11,False,new='attack')); m.update(dmap('Death',12,False,new='death'))
        build('knight','Actors/Character/Enemy/squire/SquireNew.png',old('Actors/Character/Enemy/squire/Squire.tscn','SquireNew',m,1.0),scale=0.95)
    if want('forest_guard'):
        m={}; m.update(dmap('Idle',4,True,new='idle')); m.update(dmap('Move',10,True,new='run')); m.update(dmap('Attack',11,False,new='attack'))
        build('forest_guard','Actors/Character/Enemy/ForestSoldier/ForestSoldier.png',old('Actors/Character/Enemy/ForestSoldier/ForestSoldier.tscn','ForestSoldier',m,1.0),scale=0.55)
    if want('draegon'):
        m={}; m.update(dmap('Idle',10,True,sep='_',new='idle')); m.update(dmap('Walk',10,True,sep='_',new='run')); m['slam']=('Ground_Slam',5,False,False)
        build('draegon','Actors/Character/Boss/Dragon.png',old('Actors/Character/Boss/Dragon.tscn','Sprite2D',m,1.0),scale=1.0)
    if want('dead_swordsman'):
        m={}; m.update(dmap('Idle',6,True,new='idle')); m.update(dmap('Run',10,True,new='run')); m.update(dmap('Attack',12,False,new='attack'))
        build('dead_swordsman','Actors/NPC/Follower/DeadSoldier/DeadSwordman.png',old('Actors/NPC/Follower/DeadSoldier/Swordman.tscn','Sprite2D',m,1.0),scale=0.55)
    if want('snake'):
        m={'idle_right':('Idle-Right',6,True,False),'run_right':('Move-Right',10,True,False),'attack_right':('Attack-Right',12,False,False),'death_right':('Death-Right',12,False,False)}
        build('snake','Actors/Character/Snake_enemy/SnakeUpdated-colored.png',old('Actors/Character/Snake_enemy/GreenSnake.tscn','SnakeUpdated-colored',m,1.0),scale=0.22)
    if want('thorn'):
        m={'idle_down':('Idle-Down',8,True,False),'run_down':('Run-Down',10,True,False),'run_left':('Run-Left',10,True,False),'run_right':('Run-Right',10,True,False),'run_up':('Run-Up',10,True,False),'idle_up':('Idle-Up',8,True,False)}
        build('thorn','Actors/NPC/Thronn/Thronn.png',old('Actors/NPC/Thronn/Thronn.tscn','Sprite2D',m,1.0),scale=0.36)
    if want('king'):
        m={'idle_down':(['0.0','0.1','0.2','0.3','0.4','0.5','0.6'],7,True),'idle_up':(['1.0','1.1','1.2','1.3','1.4','1.5','1.6'],7,True),
           'run_left':(['2.0','2.1','2.2','2.3','2.4'],9,True),'run_right':(['3.0','3.1','3.2','3.3','3.4'],9,True),
           'run_down':(['4.0','4.1','4.2','4.3','4.4','4.5'],9,True),'run_up':(['2.5','2.6','2.7','3.5','3.6','3.7'],9,True)}
        build('king','Actors/King/KingNew.png',slices('kingnew',m),scale=0.85)

    if want('elder'):
        m={'idle_down':(['3.7','3.8','3.9','3.10','3.11','3.12','3.13'],6,True)}
        build('elder','Actors/King/KingSpriteSheet.png',slices('king',m),scale=0.62)
    if want('dead_spearman'):
        m={}; m.update(dmap('Idle',6,True,new='idle')); m.update(dmap('Run',10,True,new='run')); m.update(dmap('Attack',8,False,new='attack'))
        build('dead_spearman','Actors/NPC/Follower/DeadSoldier/DeadSpearman.png',old('Actors/NPC/Follower/DeadSoldier/Spearman.tscn','Sprite2D',m,1.0),scale=0.55)
    if want('dead_archer'):
        m={}; m.update(dmap('Idle',6,True,new='idle')); m.update(dmap('Run',10,True,new='run'))
        build('dead_archer','Actors/NPC/Follower/DeadSoldier/DeadArcher.png',old('Actors/NPC/Follower/DeadSoldier/Archer.tscn','Sprite2D',m,1.0),scale=0.55)

    if want('elara_fishing'):
        m={'fish_wait':(['0.0','0.1','0.3','0.5','0.7'],6,True),'fish_bite':(['1.0','1.2','1.4','1.6','1.8'],10,True),'fish_reel':(['2.0','2.2','2.3','2.6'],8,True)}
        an=slices('fishing',m)
        for a in an.values():
            for f in a['frames']:
                x,y,w,h=f['rect']; f['pos']=(w/2-70,-h/2)
        build('elara_fishing','Actors/Player/Elara/ElaraFishing.png',an,scale=0.78,normalize=False)

import os,json,shutil
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
Image.MAX_IMAGE_PIXELS=None
UP='/mnt/user-data/uploads/KnateElaraGame/'
S2='/home/claude/src2/'
A='/home/claude/knate/assets/'
def src(p):
    return UP+p if os.path.exists(UP+p) else S2+p
def save(im,path):
    os.makedirs(os.path.dirname(A+path),exist_ok=True); im.save(A+path,optimize=True)
def tight(im):
    bb=im.getbbox(); return im.crop(bb) if bb else im
def fit_h(im,h):
    if im.height==h: return im
    w=round(im.width*h/im.height); return im.resize((w,h),Image.LANCZOS)
# ---------------- portraits
EL={2:'default',3:'happy',4:'laugh',5:'bliss',6:'shock',8:'cry',9:'excited',10:'worried',11:'angry',12:'annoyed',13:'flustered',14:'thinking'}
KN={2:'default',3:'happy',4:'laugh',5:'grin',6:'shock',7:'cry',8:'excited',9:'worried',10:'angry',11:'determined',12:'annoyed',13:'thinking'}
for who,mp,folder in [('elara',EL,'Elara'),('knate',KN,'Knate')]:
    for n,emo in mp.items():
        im=Image.open(S2+f'DialogicData/Potraits/{folder}/Layer {n}.png').convert('RGBA')
        im=fit_h(tight(im),600)
        save(im,f'portraits/{who}/{emo}.png')
# sprite-derived portraits (crop upper body of a frame, upscale)
def frame_portrait(sheet,box,h=520,dark=False,name=''):
    im=Image.open(src(sheet)).convert('RGBA').crop(box)
    im=tight(im)
    im=fit_h(im,h)
    if dark:
        r,g,b,a=im.split()
        im=Image.merge('RGBA',(r.point(lambda v:v*0.35),g.point(lambda v:v*0.4),b.point(lambda v:v*0.55),a))
    return im
kp=Image.open(src('Actors/King/KingProfile.png')).convert('RGBA'); save(fit_h(tight(kp),300),'portraits/elder/default.png')
import json as _j
rows=_j.load(open('/home/claude/slices/kingnew.jpg.json'))
b=rows[0][0]; save(frame_portrait('Actors/King/KingNew.png',(b[0],b[1],b[2],b[3]),420),'portraits/king/default.png')
rows=_j.load(open('/home/claude/slices/thronn.jpg.json')); b=rows[0][0]
save(frame_portrait('Actors/NPC/Thronn/Thronn.png',(b[0],b[1],b[2],b[3]),420),'portraits/thorn/default.png')
rows=_j.load(open('/home/claude/slices/dragon.jpg.json')); b=rows[0][5]
save(frame_portrait('Actors/Character/Boss/Dragon.png',(b[0],b[1],b[2],b[3]),440),'portraits/draegon/default.png')
rows=_j.load(open('/home/claude/slices/deadsword.jpg.json')); b=rows[9][3] if len(rows)>9 and len(rows[9])>3 else rows[0][0]
save(frame_portrait('Actors/NPC/Follower/DeadSoldier/DeadSwordman.png',(b[0],b[1],b[2],b[3]),420),'portraits/swordsman/default.png')
save(frame_portrait('Actors/NPC/Follower/DeadSoldier/DeadSwordman.png',(b[0],b[1],b[2],b[3]),440,dark=True),'portraits/mortis/default.png')
# grimoire portrait (book)
bk=Image.open(src('Inventory/MagicalBook2.png')).convert('RGBA')
left=tight(bk.crop((0,0,960,1080))); right=tight(bk.crop((960,0,1920,1080)))
save(fit_h(left,420),'portraits/grimoire/default.png')
save(fit_h(left,256),'ui/grimoire_icon.png'); save(fit_h(left,300),'props/grimoire_closed.png'); save(fit_h(right,300),'props/grimoire_open.png')
# ---------------- ui
save(fit_h(tight(Image.open(src('Actors/Character/Knate/KnateLifeHead.png')).convert('RGBA')),160),'ui/head_knate.png')
save(fit_h(tight(Image.open(src('Actors/Player/Elara/ElaraLifeHead.png')).convert('RGBA')),160),'ui/head_elara.png')
for n,f in [('btn_attack','Attack1'),('btn_dash','Attack2'),('btn_interact','Grab'),('btn_summon','NecromancerBook'),('btn_pause','Quest'),('btn_bag','Bag'),('btn_talk','NpcChat')]:
    im=Image.open(S2+f'UI/MobileUI/{f}.png').convert('RGBA'); im=tight(im); im=im.resize((256,round(256*im.height/im.width)),Image.LANCZOS); save(im,f'ui/{n}.png')
logo=tight(Image.open(src('Scenes/Start Screen/Start Screen/NewLogo.png')).convert('RGBA')); save(logo.resize((1800,round(1800*logo.height/logo.width)),Image.LANCZOS),'ui/logo.png')
save(Image.open(src('Autoloads/Illustration111.png')).convert('RGBA'),'ui/key_art.png')
save(Image.open(src('Scenes/Start Screen/Start Screen/StartScreen.png')).convert('RGBA'),'ui/start_screen.png')
# hearts (procedural, painted look)
def heart(fill, outline=(60,14,30,255), half=False, empty=False, size=128):
    S=size*4; im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
    import math
    pts=[]
    for i in range(400):
        t=i/400*2*math.pi
        x=16*math.sin(t)**3; y=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        pts.append((S/2+x*S/36, S/2-y*S/36+S*0.03))
    d.polygon(pts,fill=outline)
    inner=[(S/2+(x-S/2)*0.84, S/2+(y-S/2)*0.84+S*0.01) for x,y in pts]
    base=(50,22,40,255) if empty else fill
    d.polygon(inner,fill=base)
    if half and not empty:
        m=Image.new('L',(S,S),0); ImageDraw.Draw(m).rectangle((S/2,0,S,S),fill=255)
        dark=Image.new('RGBA',(S,S),(50,22,40,255)); mask=Image.new('L',(S,S),0); ImageDraw.Draw(mask).polygon(inner,fill=255)
        mask=Image.composite(mask,Image.new('L',(S,S),0),m); im.paste(dark,(0,0),mask)
    if not empty:
        hl=Image.new('RGBA',(S,S),(0,0,0,0)); ImageDraw.Draw(hl).ellipse((S*0.26,S*0.24,S*0.42,S*0.38),fill=(255,255,255,150))
        im.alpha_composite(hl.filter(ImageFilter.GaussianBlur(S*0.02)))
    return im.resize((size,size),Image.LANCZOS)
save(heart((226,52,72,255)),'ui/heart.png'); save(heart((226,52,72,255),half=True),'ui/heart_half.png'); save(heart(None,empty=True),'ui/heart_empty.png')
# ---------------- props
ch=Image.open(src('Inventory/collectibles/cherry.png')).convert('RGBA'); save(ch,'props/cherry_bush.png')
fish=tight(Image.open(src('Inventory/collectibles/fish.png')).convert('RGBA')); save(fish,'props/fish.png')
cherry=tight(Image.open(src('Inventory/cherry.png')).convert('RGBA')); save(cherry,'props/berry.png')
bt=Image.open(src('Components/Block_Trigger/blockAndTrigger.png')).convert('RGBA')
rows=_j.load(open('/home/claude/slices/bt.jpg.json'))
def btc(r,c): b=rows[r][c]; return bt.crop((b[0],b[1],b[2],b[3]))
save(btc(0,1),'props/crystal_block.png'); save(btc(0,4),'props/plate.png'); save(btc(0,3),'props/reset_stone.png'); save(btc(2,1),'props/crystal_pylon.png')
key=tight(Image.open(src('Components/Key/key.png')).convert('RGBA')); save(fit_h(key,120),'props/key.png')
arrow=tight(Image.open(S2+'Scenes/Forest_Realm/ForestCastle/Archer_Room/Arrow.png').convert('RGBA'))
save(fit_h(arrow,90),'fx/feather.png')
sw=tight(Image.open(S2+'Scenes/Forest_Realm/ForestCastle/Spearsman_room/Spear.png').convert('RGBA')); save(fit_h(sw,200),'props/spear.png')
door=Image.open(src('Scenes/Forest_Realm/ForestCastle/door.png')).convert('RGBA'); save(door.resize((394,390),Image.LANCZOS),'props/castle_door.png')
doors=Image.open(src('Scenes/Forest_Realm/ForestCastle/Doors.png')).convert('RGBA'); save(doors,'props/doors.png')
st=Image.open(S2+'Scenes/Forest_Realm/Initial_forest/Objects/Statue 1/statue1_000.png').convert('RGBA'); save(fit_h(tight(st),420),'props/statue.png')
for f in ['flame.png']:
    shutil.copy(S2+'VFX/'+f, A+'fx/'+f)
shutil.copy(S2+'VFX/particles/flame.png', A+'fx/flame_soft.png')
# fonts
os.makedirs(A+'fonts',exist_ok=True)
for f in ['Lora-Variable.ttf','Lora-Italic-Variable.ttf','Poppins-Regular.ttf','Poppins-Bold.ttf']:
    shutil.copy('/usr/share/fonts/truetype/google-fonts/'+f, A+'fonts/'+f)
print('done')

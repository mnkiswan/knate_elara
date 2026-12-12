import json,os
from PIL import Image
K='/home/claude/knate/'
def meta(c): return json.load(open(f'{K}assets/characters/{c}/{c}.json'))
def fmt(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return str(v)
    if isinstance(v,str):
        if v.startswith('RAW:'): return v[4:]
        return '"'+v+'"'
    if isinstance(v,tuple) and len(v)==2: return f'Vector2({v[0]}, {v[1]})'
    if isinstance(v,list): return 'Array[int]([' + ', '.join(str(x) for x in v) + '])'
    raise Exception(v)
def actor(name,root_name,script,char,props,feet_r=24,feet_y=-6,extra_ext=None,body=None):
    ext=[('Script',f'res://src/actors/{script}.gd')]
    if char: ext.append(('PackedScene',f'res://assets/characters/{char}/{char}_sprite.tscn'))
    if extra_ext: ext+=extra_ext
    lines=[f'[gd_scene load_steps={len(ext)+2} format=3]','']
    for i,(t,p) in enumerate(ext): lines.append(f'[ext_resource type="{t}" path="{p}" id="{i+1}"]')
    lines+=['',f'[sub_resource type="CircleShape2D" id="feet"]',f'radius = {feet_r}','',f'[node name="{root_name}" type="CharacterBody2D"]','script = ExtResource("1")']
    for k,v in props.items(): lines.append(f'{k} = {fmt(v)}')
    lines.append('')
    if char: lines+=[f'[node name="Sprite" parent="." instance=ExtResource("2")]','']
    if body:
        tex_id,region,offset,scale=body
        lines+=['[node name="Body" type="Sprite2D" parent="."]',f'texture = ExtResource("{tex_id}")','region_enabled = true',f'region_rect = Rect2({region[0]}, {region[1]}, {region[2]}, {region[3]})',f'offset = Vector2({offset[0]}, {offset[1]})',f'scale = Vector2({scale}, {scale})','']
    lines+=['[node name="Feet" type="CollisionShape2D" parent="."]',f'position = Vector2(0, {feet_y})','shape = SubResource("feet")','']
    os.makedirs(K+'scenes/actors',exist_ok=True)
    open(f'{K}scenes/actors/{name}.tscn','w').write('\n'.join(lines))
H=lambda p:('Texture2D',p)
actor('knate_player','Knate','player','knate',dict(display_name='Knate',character_id='knate',max_hp=12,move_speed=380.0,body_height=150.0,hurt_radius=40.0,combo_damage=[2,2,4],attack_reach=72.0,attack_radius=96.0,portrait_head='RAW:ExtResource("3")',hit_sfx='hit_player'),extra_ext=[H('res://assets/ui/head_knate.png')])
actor('elara_player','Elara','player','elara',dict(display_name='Elara',character_id='elara',max_hp=10,move_speed=370.0,body_height=150.0,hurt_radius=40.0,combo_damage=[2,3],attack_reach=78.0,attack_radius=100.0,portrait_head='RAW:ExtResource("3")',hit_sfx='hit_player'),extra_ext=[H('res://assets/ui/head_elara.png')])
actor('knate_follower','Knate','companion','knate',dict(display_name='Knate',move_speed=380.0,body_height=150.0,attack_damage=2,attack_range=130.0,follow_distance=120.0))
actor('elara_follower','Elara','companion','elara',dict(display_name='Elara',move_speed=370.0,body_height=150.0,attack_damage=2,attack_range=130.0,follow_distance=120.0))
actor('dead_swordsman','DeadSwordsman','companion','dead_swordsman',dict(display_name='Dead Swordsman',move_speed=430.0,body_height=170.0,attack_damage=4,attack_range=150.0,attack_cooldown=0.55,engage_range=650.0,lifetime=14.0,follow_distance=150.0))
actor('snake','Snake','snake','snake_basic',dict(display_name='Thicket Viper',combo_chance=0.35,max_hp=5,move_speed=250.0,body_height=90.0,hurt_radius=46.0,attack_range=150.0,attack_damage=1,windup_time=0.42,lunge_speed=560.0,strike_radius=80.0,strike_reach=80.0,ambush=True,ambush_range=330.0,shadow_size=(120,26),hit_sfx='hit_flesh',attack_sfx='snake_hiss'),feet_r=28)
actor('snake_roamer','Snake','snake','snake_basic',dict(display_name='Thicket Viper',combo_chance=0.35,max_hp=5,move_speed=250.0,body_height=90.0,hurt_radius=46.0,attack_range=150.0,attack_damage=1,windup_time=0.42,lunge_speed=560.0,strike_radius=80.0,strike_reach=80.0,shadow_size=(120,26),attack_sfx='snake_hiss'),feet_r=28)
actor('knight','Knight','enemy','knight',dict(display_name='Traitor Knight',max_hp=12,move_speed=230.0,body_height=170.0,hurt_radius=48.0,attack_range=150.0,attack_damage=2,windup_time=0.55,recover_time=0.7,attack_cooldown=1.5,knockback_resist=0.6,strike_radius=110.0,hit_sfx='hit_armor',aggro_range=900.0,shadow_size=(100,30)),feet_r=30)
actor('thornguard','Thornguard','enemy','forest_guard',dict(display_name='Thornguard',max_hp=14,move_speed=240.0,body_height=190.0,hurt_radius=52.0,attack_range=170.0,attack_damage=2,windup_time=0.5,recover_time=0.6,attack_cooldown=1.4,knockback_resist=0.55,strike_radius=120.0,strike_reach=90.0,hit_sfx='hit_armor',aggro_range=700.0,shadow_size=(120,34)),feet_r=34)
actor('draegon','Draegon','boss_draegon','draegon',dict(max_hp=110,move_speed=300.0,body_height=260.0,hurt_radius=80.0,shadow_size=(220,60),hit_sfx='hit_armor'),feet_r=56,feet_y=-10)
# NPCs
for n,c,props in [('elara_npc','elara',dict(display_name='Elara',body_height=150.0)),('knate_npc','knate',dict(display_name='Knate',body_height=150.0)),('king_npc','king',dict(display_name='King Aldric',body_height=165.0)),('elder_npc','elder',dict(display_name='Elder Willowbark',body_height=175.0)),('thorn_npc','thorn',dict(display_name='Thorn',body_height=170.0)),('dead_spearman_npc','dead_spearman',dict(display_name='Mortis Soldier',body_height=170.0)),('dead_archer_npc','dead_archer',dict(display_name='Mortis Soldier',body_height=170.0)),('draegon_npc','draegon',dict(display_name='Draegon',body_height=260.0))]:
    actor(n,n.replace('_npc','').title().replace('_',''),'npc',c,props)
# villagers from Npc's.png
rows=json.load(open('/home/claude/slices/npcs.jpg.json'))
names=['Pip the Fruiter','Fenwick','Old Brannoch','Tilly','Mother Moss','Granny Fern','Corvin','Sage Lirael','Weaver Ysolde']
lines=[["villager: Fresh mangoes! Well… fresh-ish. The snakes got to the good ones."],["villager: Elara's cooking? Best in Willowmere. Don't tell my wife."],["villager: A human boy? Hmph. Last human I saw was three hundred years ago. Rude fellow."],["villager: Are you lost? Everyone who comes from the Clearing looks lost."],["villager: The Elder has been watching the old statue glow. Strange days, dear."],["villager: Eat well, little ones. Bad winds blow from the Dead Lands lately."],["villager: The Forest King's guards were asking about 'unusual visitors'. I told them nothing."],["villager: Seasons bend around Willowmere. Stay a while and you'll see."],["villager: I weave cloaks from moonlit vines. Yours looks… very purple."]]
k=0
src=Image.open('/mnt/user-data/uploads/KnateElaraGame/Actors/NPC/ShopOwners/Npc\'s.png')
os.makedirs(K+'assets/characters/villagers',exist_ok=True)
src.save(K+'assets/characters/villagers/villagers.png',optimize=True)
for r in rows:
    for b in r:
        w=b[2]-b[0]; h=b[3]-b[1]; sc=round(170.0/h,3)
        actor(f'villager_{k+1}',f'Villager{k+1}','npc',None,dict(display_name=names[k],body_height=170.0,lines='RAW:PackedStringArray('+', '.join('"'+l.replace('"','\\"')+'"' for l in lines[k])+')'),extra_ext=[H('res://assets/characters/villagers/villagers.png')],body=(2,(b[0],b[1],w,h),(0,-h/2),sc))
        k+=1
print('villagers',k)
# pickups
def pickup(name,item,tex,scale,heal=0,quest=''):
    s=f'''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://src/world/pickup.gd" id="1"]
[ext_resource type="Texture2D" path="{tex}" id="2"]

[node name="{name.title().replace('_','')}" type="Area2D"]
script = ExtResource("1")
item = "{item}"
texture = ExtResource("2")
tex_scale = {scale}
heal = {heal}
quest_id = "{quest}"
'''
    os.makedirs(K+'scenes/world',exist_ok=True); open(f'{K}scenes/world/{name}.tscn','w').write(s)
pickup('heart_pickup','heart','res://assets/ui/heart.png',0.45,heal=2)
pickup('berry_pickup','berry','res://assets/props/berry.png',0.5,quest='berries')

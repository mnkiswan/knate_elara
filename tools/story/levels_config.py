import sys; sys.path.insert(0,'/home/claude/tools')
from gen_levels import build
from level import extract_level
OLD='/home/claude/old/'
G='res://src/world/'
def torches(path, ws=1.0, color=None):
    L=extract_level(OLD+path)
    out=[]
    seen=set()
    for i in L['inst']:
        if 'Fire' in (i['scene'] or ''):
            k=(round(i['pos'][0]/20),round(i['pos'][1]/20))
            if k in seen: continue
            seen.add(k)
            d={'_name':f"Torch{len(out)}"}
            if color: d['color']=color
            out.append((G+'torch.gd',(i['pos'][0]*ws,i['pos'][1]*ws),d))
    return out
F='Scenes/Forest_Realm/Initial_forest/'; C='Scenes/Forest_Realm/ForestCastle/'
LEVELS=[
dict(id='prologue',name='PrologueBasement',scene='prologue_basement',script='res://src/levels/prologue_basement.gd',src='Scenes/Battles/Basement_Battle/basement_battle_1.tscn',
  bgs=[('res://Scenes/Battles/Basement_Battle/BasementBattle1.png',0,0,1.0)],
  overlays=[dict(name='RitualGlowA',tex='res://Scenes/Battles/Basement_Battle/Basement_asset/EMISSION.png',pos=(1811,2434),additive=True,modulate=(0.8,0.5,1.0,0.0),z=-80),
            dict(name='RitualGlowB',tex='res://Scenes/Battles/Basement_Battle/Basement_asset/EMISSION_1.png',pos=(1811,2434),additive=True,modulate=(0.6,0.4,1.0,0.0),z=-79),
            dict(name='RitualGlowC',tex='res://Scenes/Battles/Basement_Battle/Basement_asset/EMISSION_2.png',pos=(1811,2434),additive=True,modulate=(0.6,0.4,1.0,0.0),z=-79)],
  exports=dict(music='battle',bounds=(0,0,3620,10762),tint=(0.82,0.78,0.95),ambient_fx='embers',player_character='knate',checkpoint=True),
  markers=dict(start=(1810,9300),king=(1810,2650),circle=(1811,2300),defend=(1810,3100),arena_gate=(1810,4150),spawn_l=(820,2900),spawn_r=(2800,2900),spawn_s=(1810,4300),
     w1a=(1700,7700),w1b=(1950,7300),w1c=(1810,6700),w2a=(1650,5800),w2b=(1980,5600),w2c=(1810,5200),corridor_end=(1810,4500),traitor=(1810,4700)),
  entities=torches('Scenes/Battles/Basement_Battle/basement_battle_1.tscn',1.0,'RAW:Color(0.75, 0.45, 1.0, 1)')),
dict(id='clearing',name='HeartwoodClearing',scene='heartwood_clearing',script='res://src/levels/heartwood_clearing.gd',src=F+'Scene1.tscn',
  bgs=[('res://Scenes/Forest_Realm/Initial_forest/Scene1.png',2.5,1,1.0)],
  exports=dict(music='forest',ambience='forest_amb',bounds=(2.5,1,3973,4096),ambient_fx='leaves,motes',player_character='elara',checkpoint=True),
  markers=dict(start=(2150,1440),knate_fall=(2420,1300),elara_enter=(1620,1520),elara_meet=(2110,1520),sword=(2600,1410),book=(2240,1340),portal=(2420,1150),exit_east=(3900,2250)),
  exits=[('East',(3995,2270),(140,340),'falls','start',False,'Better wake that boy before wandering off…')],
  entities=[('snake',(3300,1900)),('snake',(3640,2120))]),
dict(id='falls',name='WhisperingFalls',scene='whispering_falls',script='res://src/levels/whispering_falls.gd',src=F+'Scene2.tscn',
  bgs=[('res://Scenes/Forest_Realm/Initial_forest/Scene2.png',0,0,1.0)],
  overlays=[dict(name='Waterfall',tex='res://Scenes/Forest_Realm/Initial_forest/Scene2WaterFall.png',pos=(2390.5,331.5),scale=(0.674267,0.836538),shader='res://shaders/water.gdshader',z=-70)],
  exports=dict(music='forest',ambience='forest_amb',bounds=(0,0,4096,4096),ambient_fx='motes,leaves',player_character='elara',companion='knate',checkpoint=True),
  markers=dict(start=(200,2200)),
  exits=[('East',(4080,2980),(140,380),'maze','start',False,'Elara: Fish first — dinner won\'t catch itself!')],
  entities=[(G+'fishing_spot.gd',(2340,1740),{'_name':'Spot1'}),(G+'fishing_spot.gd',(2750,560),{'_name':'Spot2','face_left':True}),(G+'fishing_spot.gd',(1980,3420),{'_name':'Spot3','face_left':True}),
     ('snake',(1730,760)),('snake',(3470,860)),('snake',(2170,3220)),('snake',(2650,2250)),('snake',(3250,2750))]),
dict(id='maze',name='BerryMaze',scene='berry_maze',script='res://src/levels/berry_maze.gd',src=F+'Scene3.tscn',
  bgs=[('res://Scenes/Forest_Realm/Initial_forest/Scene3.png',0,0,1.0)],
  exports=dict(music='forest',ambience='forest_amb',bounds=(0,0,4096,4096),ambient_fx='motes,leaves',player_character='elara',companion='knate',checkpoint=True),
  markers=dict(start=(170,3520)),
  exits=[('East',(4085,760),(140,420),'village','start',False,'Elara: Six berries — then we head home through the market.')],
  entities=[(G+'berry_bush.gd',p,{'_name':f'Bush{i}','berries':1}) for i,p in enumerate([(1210,560),(2010,480),(2953,496),(560,1570),(494,1811),(2870,1780),(1145,2720),(901,3477),(2780,3738)])]+
     [('snake',(2300,1320)),('snake',(1800,2960)),('snake',(3400,2560)),('snake',(3620,1220))]),
dict(id='village',name='TreefolkVillage',scene='treefolk_village',script='res://src/levels/treefolk_village.gd',src=F+'Scene13.tscn',
  bgs=[('res://Scenes/Forest_Realm/Initial_forest/Scene13.png',-4,19,1.0)],
  exports=dict(music='village',ambience='forest_amb',bounds=(-4,19,4096,4096),ambient_fx='motes',player_character='elara',companion='knate',checkpoint=True),
  markers=dict(start=(610,260),elder=(1620,1960),thorn=(2250,1960),meet=(1620,2120)),
  exits=[('South',(690,4050),(320,140),'home','start',False,'Elara: The Elder will want to meet you first, Knate.')],
  entities=[('elder_npc',(1620,1960),{'_name':'Elder','custom_talk':True}),('thorn_npc',(2260,1980),{'_name':'Thorn','custom_talk':True})]+
     [(f'villager_{i+1}',p,{'_name':f'Villager{i+1}'}) for i,p in enumerate([(2050,780),(3210,860),(640,1400),(990,1390),(2720,1520),(1080,2490),(2270,2540),(1800,3420),(3000,2900)])]),
dict(id='home',name='ElaraHome',scene='elara_home',script='res://src/levels/elara_home.gd',src=F+'Scene10.tscn',
  bgs=[('res://Scenes/Forest_Realm/Initial_forest/Scene10.png',0,0,1.0)],
  exports=dict(music='hearth',ambience='forest_amb',bounds=(0,0,4096,4096),ambient_fx='motes',player_character='elara',companion='knate',checkpoint=True),
  markers=dict(start=(330,3250),gate=(1300,2900),door=(1650,1930),table=(2720,1700),knate_seat=(2560,1720),elara_seat=(2890,1720),cook=(1650,2050),
     east_in=(3950,3250),soldier_a=(2400,2050),soldier_b=(3100,2050),soldier_c=(2700,2250),thorn_in=(330,3250),thorn_stop=(2300,1950),knate_after=(2700,1900)),
  exits=[('East',(4085,3560),(140,420),'path','start',False,'')],
  entities=[]),
dict(id='path',name='ThornwoodPath',scene='thornwood_path',script='res://src/levels/thornwood_path.gd',src=C+'Scene14.tscn',
  bgs=[('res://Scenes/Forest_Realm/ForestCastle/Scene14.png',0,0,1.0)],
  exports=dict(music='journey',ambience='forest_amb',bounds=(0,0,5511,4096),ambient_fx='leaves,spirits',player_character='knate',tint=(0.92,0.9,1.0),checkpoint=True),
  markers=dict(start=(1850,260)),
  exits=[('East',(5440,1200),(160,420),'grounds','start',True,'')],
  entities=[('snake',(1700,1400)),('snake',(2120,1330)),('snake',(2650,1900)),('snake_roamer',(2250,2650)),('thornguard',(3650,1260)),('thornguard',(4700,1320)),('snake',(4100,1250))]),
dict(id='grounds',name='CastleGrounds',scene='castle_grounds',script='res://src/levels/castle_grounds.gd',src=C+'Scene15.tscn',
  bgs=[('res://Scenes/Forest_Realm/ForestCastle/Scene15.png',0,0,1.0)],
  exports=dict(music='journey',ambience='forest_amb',bounds=(0,0,5333,4096),ambient_fx='spirits',player_character='knate',tint=(0.88,0.86,0.98),checkpoint=True),
  markers=dict(start=(220,1170),gate=(2840,330),capture=(2840,720),amb_a=(2300,600),amb_b=(3400,600),amb_c=(2840,1100)),
  entities=[('thornguard',(900,1220)),('thornguard',(3830,1360)),('snake',(1500,2600)),('snake',(4000,2550))]),
dict(id='prison',name='CastlePrison',scene='castle_prison',script='res://src/levels/castle_prison.gd',src=C+'prison/Prison.tscn',
  bgs=[('res://Scenes/Forest_Realm/ForestCastle/prison/Prison.png',0,0,1.0)],bg_resize=(2750,1800),
  exports=dict(music='dungeon',bounds=(0,0,2750,1800),tint=(0.7,0.68,0.85),ambient_fx='motes',player_character='knate',checkpoint=True,camera_zoom=1.0),
  markers=dict(start=(2060,1420),bars=(2192,1205),swordsman=(2280,1390),guard=(950,880),rack=(330,860),exit=(2700,900)),
  wall_rects=[],
  exits=[('East',(2740,900),(120,320),'vault','start',False,'')],
  entities=[(G+'torch.gd',(760,560),{'_name':'TorchA','flame':False}),(G+'torch.gd',(1560,560),{'_name':'TorchB','flame':False}),(G+'torch.gd',(2200,560),{'_name':'TorchC','flame':False})]),
dict(id='vault',name='CastleVault',scene='castle_vault',script='res://src/levels/castle_vault.gd',src=C+'prison/Prison2.tscn',
  bgs=[('res://Scenes/Forest_Realm/ForestCastle/CastleBasementDoor.png',0,0,1.0)],bg_resize=(2502,2301),
  exports=dict(music='dungeon',bounds=(0,0,2502,2301),tint=(0.72,0.7,0.85),ambient_fx='motes',player_character='knate',checkpoint=True),
  markers=dict(start=(170,1250),door=(1430,470),reset=(700,1700),plate_a=(1016,1488),plate_b=(1400,1584),plate_c=(1784,1488),block_a=(1208,912),block_b=(1400,1008),block_c=(1592,912),g1=(1000,800),g2=(1850,820),exit=(1430,60)),
  exits=[('North',(1430,30),(320,120),'throne','start',True,'')],
  entities=[(G+'torch.gd',(540,640),{'_name':'TorchA'}),(G+'torch.gd',(2300,640),{'_name':'TorchB'}),(G+'torch.gd',(1100,380),{'_name':'TorchC','flame':False}),(G+'torch.gd',(1760,380),{'_name':'TorchD','flame':False})]),
dict(id='throne',name='ThroneArena',scene='throne_arena',script='res://src/levels/throne_arena.gd',src=C+'forest_boss_battle.tscn',ws=0.5,
  bgs=[('res://_work/ForestBossBattle_half.png',0,0,2.0)],
  exports=dict(music='boss',bounds=(0,0,4130,4193),tint=(0.8,0.78,0.92),ambient_fx='embers,spirits',player_character='knate',checkpoint=True,camera_zoom=0.82),
  markers=dict(start=(2038,1000),enter=(2000,1500),boss=(2000,2300),center=(2000,2350)),
  entities=[(G+'torch.gd',(700,1150),{'_name':'TorchA','color':'RAW:Color(0.6, 1.0, 0.5, 1)'}),(G+'torch.gd',(3420,1150),{'_name':'TorchB','color':'RAW:Color(0.6, 1.0, 0.5, 1)'})]),
]
if __name__=='__main__':
    want=sys.argv[1:]
    for c in LEVELS:
        if not want or c['id'] in want: build(c)

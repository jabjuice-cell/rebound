"""Write authored place definitions and tiny scene entry points. No physics edits."""
import json, re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BIOMES=['paper-skies','bead-reef','lantern-quilt','woolly-winter','paintbox-falls']
LANDMARKS=[['book','crane','plane','punch','letters','castle'],['shell','coral','whale','jewellery','kelp','oyster'],['clock','chimney','fish','quilt','moon','dragon'],['mitten','hat','loom','train','cardigan','yeti'],['palette','tube','brushes','washout','chalk','easel']]
PALETTES=[
[['80c9ec','fff0ce','eebf32'],['a7dbc8','fff8e6','ddb83c'],['3e66bb','ed9232','fff1d0'],['42b4af','9168ba','efda53'],['c59a62','83c1e4','df8d70'],['eddfb1','438db9','d3b53b']],
[['55c9c1','ffeccc','df9150'],['e39a64','71d8d0','ead562'],['bfd2db','69b69f','bca2d6'],['53678a','d3ba61','65a88e'],['6aa76d','459e9f','d5a956'],['e9e5d7','53bfc0','d6bd66']],
[['6374a4','e8b65c','fff0d0'],['697da8','e99e48','57b9b3'],['947caa','e0bf5e','b0c667'],['7b9bb7','e5b69b','9fd4b7'],['6e87a9','cbd8e2','e7c169'],['7a80b4','e8b65b','66c6b2']],
[['f2e5ce','9b79b3','9dc9df'],['f3eddf','a4dac5','e3a158'],['bbdce5','d4dbe6','aa95c5'],['6c9b85','d5bd62','f1e4cb'],['6985a7','8ad0a9','c5b0d8'],['eee8d8','7ccdc6','d2bb68']],
[['f5eedc','64b6cf','dfc465'],['6d98d2','70cbcf','f7edda'],['87ae73','c5a460','eee6cb'],['e4c2ab','c2b2d6','a1cbb6'],['a2b0bd','e5d18c','9fcbd9'],['f3e9d0','6cabc4','d6bb75']]]
SKIES=[['80c9ec','9cd6d4','8cb9dd','78b7c8','b6d4e4','a6cde0'],['6dc9d2','78cbd0','b3d7d4','52678a','72b29f','97d6d1'],['242c55','2d395f','3d2c52','4a5477','202e4c','333057'],['acd4df','b7dcdb','8aabc5','91bbbf','34496f','a1cfd6'],['b8d9df','a2c8e1','c9d8ae','d6d3db','adc6d0','bccfdf']]
TOOLS=['scissors','pins','tape','pins','paint']
LAYOUTS=[['open','ridge','harbour','ring','switchback','spiral'],['lagoon','spiral','swingline','switchback','ascent','ring'],['streets','roofs','market','zigzag','canal','spiral'],['hills','descent','ridge','railway','ascent','spiral'],['pools','ascent','forest','islands','switchback','spiral']]

# Every row has six named sections, each with its own route shape and escalation.
SECTIONS=[
['First Fold','Crane Wing','Knife-edge Ridge','Golden Saddle','Cloud Switchback','The Crown Fold'],
['Ruler Runway','Port Wing','Flap Crossing','Cargo Fold','Tailwind Turn','Harbour Beacon'],
['Punch Dots','Broken Circle','Cut the Canyon','Confetti Fan','Violet Narrows','Through the Arch'],
['Postbag Steps','First Envelope','Wax Seal Ledges','Airmail Turn','High Flaps','The Last Letter'],
['Open the Cover','Gatefold','Gold Battlements','Paper Turrets','Secret Stair','The Long Page','Crown Bridge','Castle Crest'],
['Bead Nursery','Forked Coral','Aqua Needles','Fan Coral','The Spiral Branch','Coral Canopy'],
['Silver Landing','First Sequin Swing','Whale Song Arc','Ribbon Rest','Tail Swing','Whale Crown'],
['Velvet Lip','Golden Clasp','Necklace Ledges','Emerald Hinge','Dancer Turn','Music Box Crest'],
['Root Knots','Braided Stems','High Kelp Swing','Leaf Tightrope','Amber Canopy','Surface Light'],
['Oyster Lip','Pearl Steps','First Ribbon Swing','Shell Spiral','Golden Chain','High Swing','Mother of Pearl','Pearl Throne'],
['First Roof','Tape Alley','Chimney Zigzag','Terracotta Rest','Long Roof Stitch','Chimney Crown'],
['Awning Walk','Hanging Signs','Market Stitch','Lantern Stalls','Fish Tail','Above the Market'],
['Peg Steps','First Washing Line','Duvet Fold','Mint Stitch','Clothes Peg Climb','Top of the Quilt'],
['Canal Boat','Low Bridge','Long Tape Crossing','Button Jetty','Silver Weir','Moon Reflection'],
['Festival Gate','Tail Stitch','Dragon Coil','Lantern Leap','Dorsal Ridge','High Tape Stitch','Gold Whiskers','Dragon Head'],
['Snowball Yard','Roll the Rib','Bobble Descent','Mint Launch','Tiny Landing','Hat Summit'],
['Warp Footing','First Thread','Silver Beams','Blink Loom','Violet Spindles','Top Shuttle'],
['Station Start','Scarf Trough','Train Roof','Mustard Launch','Wool Coupling','Engine Stack'],
['Hem Steps','Lower Buttons','Aurora Crossing','Pocket Rest','High Buttons','Collar Stars'],
['Yeti Toes','Ankle Roll','Woolly Knee','Scarf Launch','Shoulder Fold','Ear Crossing','Hat Brim','Pom-pom Crown'],
['Primer Lesson','First Painted Spring','Aqua Ledges','Cobalt Splash','High Spring','Tube Lip'],
['Handle Stumps','Bristle Crowns','Ochre Gap','Painted Canopy','Green Handles','Top Brush'],
['First Wash','Peach Islands','Paper Margin','Lilac Spring','Fading Edges','Last Brushstroke'],
['Pastel Floor','Lemon Pillars','Chalk Switchback','Mint Spring','Slate Ledges','Pastel Tower'],
['Blank Canvas','First Colour','Easel Foot','Blue Spring','Ochre Crossbar','Green Margin','High Colour','Final Brushstroke']]

def make_steps(bi,stage,si,finale=False):
    # Authored direction signatures give each location a recognisable footprint.
    signatures=[
      [[0,.28,-.28,0,.35,0],[.7,.7,-.7,-.7,0,0],[0,-.6,.6,.6,-.6,0],[.6,-.6,-.6,.6,0,0],[.9,.3,-.9,-.3,.6,0]],
      [[.3,-.3,.3,-.3,0,0],[0,.4,0,-.4,0,0],[-.6,0,.6,0,-.4,0],[.7,-.7,0,.5,-.5,0],[.9,.5,-.9,-.5,.8,0]],
      [[.7,0,-.7,.7,0,0],[.4,-.4,.8,-.8,0,0],[-.5,.5,-.5,.5,0,0],[0,.7,0,-.7,0,0],[.8,.3,-.8,-.3,.5,0]],
      [[0,.3,-.3,0,0,0],[.5,-.5,0,.5,-.5,0],[0,.15,.15,-.15,-.15,0],[.6,-.6,.6,-.6,0,0],[.5,0,-.5,0,.3,0]],
      [[0,.4,0,-.4,0,0],[.6,-.3,.6,-.6,0,0],[-.5,.6,-.4,.5,0,0],[.5,.5,-.5,-.5,0,0],[.7,-.3,-.7,.3,0,0]]]
    core=signatures[bi][stage-1]
    dirs=core[:5]+[core[2]*-1,core[1],core[4]*-1,0,0]
    steps=[]
    for ei,d in enumerate(dirs):
        d=d if si%2==0 else -d
        width=7.0 if ei==len(dirs)-1 else [4.8,4.4,4.2,4.0,3.8][stage-1]
        gap=(.30+.035*stage+.012*min(si,5)) if bi==0 and stage<3 else (.34+.045*stage+.025*min(si,5)+.015*bi)
        height=([.25,.12,.0,.4,.22][stage-1] if bi!=3 else .15)
        if bi==1 and stage==3:height=.2
        if ei%3==2:height=-.12
        mode='jump'
        if bi==0 and stage==1 and ei in [1,5,8]:mode='walk'
        if bi==0 and ei==2 and (stage in [3,5] or si in [1,4]):mode='cut';d=0;height=0
        if bi==0 and stage==2 and ei==3:mode='walk';height=-.2
        if bi==1 and ei==2 and (stage in [2,4,5] or si in [2,4]):mode='swing';d=0;height=0
        if bi==1 and stage==4 and ei==4:mode='walk';height=.15
        if bi==1 and stage==5 and si%5==3 and ei==4:mode='walk';height=.15
        if bi==2 and ei==2:mode='tape';d=0;gap=.5+.04*min(si,5);height=0
        if bi==2 and stage==3 and ei in [4,7]:mode='walk';height=.05
        if bi==2 and stage==4 and ei==4:mode='duck';d=0;height=0
        if bi==2 and stage==5 and si%5==2 and ei==4:mode='walk';height=.05
        if bi==2 and stage==5 and si%5==3 and ei==4:mode='duck';d=0;height=0
        if bi==3:
            mode='roll'
            if stage in [1,3,5] and ei in [0,6]:mode='roll_down';height=-.35-.05*min(si,5)
            if ei==3 and stage in [1,3,5]:mode='charge';d=0;gap=1.15;height=-1.2;width=9.0 if stage==5 else 7.0
            if stage==2 and ei==2:mode='thread';d=0;height=0
            if stage==3 and ei in [0,4,6]:mode='scarf';height=-.1
            if stage==4:height=.22;mode='jump'
            if stage==5:
                if si%5==1 and ei==2:mode='thread';d=0;height=0
                if si%5==2 and ei in [0,4,6]:mode='scarf';height=-.1
                if si%5==3:
                    mode='jump';height=.22
                    gap=.34+.045*stage+.025*min(si,5)+.015*bi
                    width=7.0 if ei==len(dirs)-1 else 3.8
        if bi==4 and ei==2:mode='paint';d=0;height=0
        if bi==4 and stage==3 and ei in [0,4]:mode='walk';height=-.1
        steps.append([d,height,gap,mode,width])
    steps[-1][4]=7.0
    return steps

def main():
    rows=re.findall(r'\| (\d+) \| (.*?) \| (.*?) \| (.*?) \| (.*?) \|',(ROOT/'design/chatgpt/BIOMES.md').read_text(encoding='utf-8'))
    definitions={}
    for number,title,colors,landmark,idea in rows:
        n=int(number);bi=n//10-1;stage=n%10
        title=re.sub(r'\*\*|Hub: |Finale: ','',title)
        slug=re.sub('[^a-z0-9]+','-',title.lower()).strip('-')
        cfg=dict(id=n,title=title,biome=BIOMES[bi],slug=slug,hub=(bi+1)*10,hub_title=re.sub(r'\*\*|Hub: ','',rows[bi*6][1]),colors=PALETTES[bi][stage],sky=SKIES[bi][stage],landmark=LANDMARKS[bi][stage],tool=TOOLS[bi],layout=LAYOUTS[bi][stage],round=bi==1 or (bi==0 and stage==3))
        if bi==3 and stage==4:cfg['round']=True
        if stage==0:cfg['preview']=LANDMARKS[bi][1:]
        else:
            if stage==5:cfg['mix']=LANDMARKS[bi][1:]
            tool_hint=('X cuts dotted paper. ' if bi==0 else 'Jump, hold X to swing; release past the pin. ' if bi==1 else 'At the edge, X lays a tape bridge. ' if bi==2 else 'On foot, Q blinks through threads. Roll between the beams. ' if bi==3 and stage==2 else 'Jump on foot from one broad button to the next. ' if bi==3 and stage==4 else 'Roll with Shift; hold Q to charge and release to launch. ' if bi==3 else 'X paints the primed pad. Jump and curl to spring upward. ')
            cfg['sections']=[dict(title=s,hint=tool_hint+idea,steps=make_steps(bi,stage,si,stage==5)) for si,s in enumerate(SECTIONS[bi*5+stage-1])]
        definitions[n]=cfg
    # Bonus JSON is hand-authored; include it without changing the original thirty definitions.
    for existing in (ROOT/'scripts/world/biomes').glob('*/level_*.json'):
        bonus=json.loads(existing.read_text(encoding='utf-8'))
        if int(bonus['id'])%10 in [6,7,8,9]:definitions[int(bonus['id'])]=bonus
    (ROOT/'output/biome-definitions.json').write_text(json.dumps(definitions,indent=2),encoding='utf-8')
    # Generation is opt-in per place, so unavailable courses never enter BOARDS.
    import sys
    ids=[int(a) for a in sys.argv[1:]]
    for n in ids:
        cfg=definitions[n];folder=ROOT/'scripts/world/biomes'/cfg['biome'];folder.mkdir(parents=True,exist_ok=True)
        data=folder/f"level_{n}_{cfg['slug'].replace('-','_')}.json"
        data.write_text(json.dumps(cfg,indent=2)+'\n',encoding='utf-8')
        gd=data.with_suffix('.gd');rel=data.relative_to(ROOT).as_posix()
        gd.write_text(f'extends {"BiomeHub" if n%10==0 else "BiomeLevel"}\n\nfunc definition() -> Dictionary:\n\treturn JSON.parse_string(FileAccess.get_file_as_string("res://{rel}"))\n',encoding='utf-8')
        scene=ROOT/'scenes/levels'/f'level_{n}_{cfg["slug"].replace("-","_")}.tscn'
        scene.write_text(f'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://{gd.relative_to(ROOT).as_posix()}" id="1"]\n\n[node name="Level{n}" type="Node3D"]\nscript = ExtResource("1")\n',encoding='utf-8')
    register()

def register():
    base=ROOT/'scripts/world/board_base.gd';s=base.read_text(encoding='utf-8')
    # Preserve registrations owned by other work happening in this shared checkout.
    boards={int(k):v for k,v in re.findall(r'(\d+): "([^"]+)"', re.search(r'const BOARDS := (.*)',s)[1])}
    names={int(k):v for k,v in re.findall(r'(\d+): "([^"]+)"', re.search(r'const LEVEL_NAMES := (.*)',s)[1])}
    defs=json.loads((ROOT/'output/biome-definitions.json').read_text(encoding='utf-8'))
    for p in sorted((ROOT/'scenes/levels').glob('level_*.tscn')):
        n=int(p.name.split('_')[1])
        if str(n) not in defs:continue
        boards[n]='res://'+p.relative_to(ROOT).as_posix();names[n]=defs[str(n)]['title']
    def gd_dict(d):return '{'+', '.join(f'{k}: {json.dumps(v)}' for k,v in d.items())+'}'
    s=re.sub(r'const BOARDS := .*', 'const BOARDS := '+gd_dict(boards),s)
    s=re.sub(r'const LEVEL_NAMES := .*','const LEVEL_NAMES := '+gd_dict(names),s)
    base.write_text(s,encoding='utf-8')

if __name__=='__main__':main()

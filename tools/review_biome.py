"""Create local art/level review sheets and verify deployed dimensions and tile edges."""
from pathlib import Path
import argparse,json,html
import numpy as np
from PIL import Image,ImageDraw,ImageOps
ROOT=Path(__file__).resolve().parents[1]

def review(biome):
    original=ROOT/'output/imagegen/biomes'/biome
    places=sorted(p for p in original.iterdir() if p.is_dir() and p.name!='shared')
    folder=ROOT/'output/biome-review'/biome;folder.mkdir(parents=True,exist_ok=True)
    sheet=Image.new('RGB',(1400,len(places)*170),(242,239,228));draw=ImageDraw.Draw(sheet)
    issues=[];entries=[]
    core=[p for p in places if int(p.name.split('-')[0])%10<=5]
    if len(core)!=6:issues.append(f'{len(core)}/6 core places have art')
    for row,place in enumerate(places):
        active={}
        for p in sorted(place.glob('*.png')):active[p.name.split('-v')[0]]=p
        images=list(active.values())
        if len(images)!=7:issues.append(f'{place.name}: {len(images)}/7 originals')
        game=ROOT/'art/biomes'/biome/place.name.split('-',1)[1]
        for stem in ['02-wall','03-sky','04-top','05-side','06-props','07-landmark']:
            if not (game/(stem+'.jpg')).exists():issues.append(f'{place.name}: missing deployed {stem}')
        for column,p in enumerate(images):
            im=Image.open(p).convert('RGB')
            preview=ImageOps.contain(im,(192,140))
            x=column*200;y=row*170
            sheet.paste(preview,(x,y))
            draw.text((x+2,y+142),p.stem[:25],fill=(30,30,30))
            if not p.with_suffix('.prompt.txt').exists():issues.append(f'{p.name}: missing prompt')
        draw.text((4,row*170+157),place.name,fill=(20,20,20))
    sheet.save(folder/'art-sheet.jpg',quality=92)
    shared_sheet=Image.new('RGB',(1400,250),(242,239,228));sd=ImageDraw.Draw(shared_sheet)
    for i,p in enumerate(sorted((original/'shared').glob('*.png'))):
        if i>=4:break
        shared_sheet.paste(ImageOps.contain(Image.open(p).convert('RGB'),(340,220)),(i*350,0))
        sd.text((i*350+4,225),p.stem,fill=(20,20,20))
    shared_sheet.save(folder/'shared-sheet.jpg',quality=92)
    tile_sheet=Image.new('RGB',(1200,len(places)*330),(242,239,228));td=ImageDraw.Draw(tile_sheet)
    for row,place in enumerate(places):
        game=ROOT/'art/biomes'/biome/place.name.split('-',1)[1]
        for column,stem in enumerate(['02-wall','03-sky','04-top','05-side']):
            p=game/(stem+'.jpg')
            if not p.exists():continue
            tile=ImageOps.contain(Image.open(p).convert('RGB'),(150,150))
            x=column*300;y=row*330
            for a in range(2):
                for b in range(2 if column>1 else 1):tile_sheet.paste(tile,(x+a*tile.width,y+b*tile.height))
            td.text((x+2,y+304),place.name[:28]+' '+stem,fill=(20,20,20))
    tile_sheet.save(folder/'tile-sheet.jpg',quality=94)
    for p in sorted((ROOT/'art/biomes'/biome).glob('*/*.jpg')):
        im=Image.open(p);a=np.asarray(im).astype(float)
        maximum=2048 if p.name.startswith('03') else 1024
        if max(im.size)>maximum:issues.append(f'{p}: exceeds {maximum}px')
        edge=None
        if p.name.startswith(('02','03','04','05')):
            edge=round(float(np.abs(a[:,0]-a[:,-1]).mean()),2)
            if edge>8:issues.append(f'{p}: horizontal seam mean {edge}/255')
            if p.name.startswith(('04','05')) and np.abs(a[0]-a[-1]).mean()>8:issues.append(f'{p}: vertical seam')
        entries.append(dict(file=p.relative_to(ROOT).as_posix(),size=im.size,horizontal_edge_error=edge))
    shared=list((original/'shared').glob('*.png'))
    if len(shared)!=4:issues.append(f'shared: {len(shared)}/4 originals')
    report=dict(biome=biome,originals=sum(len({p.name.split('-v')[0] for p in place.glob('*.png')}) for place in places)+len(shared),issues=issues,assets=entries)
    (folder/'art-checks.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    sections=[]
    for place in places:
        n=int(place.name.split('-')[0]);image_path=f'../../imagegen/biomes/{biome}/{place.name}/01-concept-v1.png'
        frames=sorted((ROOT/'output/biome-review'/str(n)).glob('f*.png'))
        render=frames[-1] if frames and n%10==0 else next((f for f in frames if f.name=='f00000003.png'),frames[0] if frames else None)
        sections.append(f'<section><h2>{html.escape(place.name)}</h2><img src="{image_path}" alt="Concept">'+(f'<img src="../{n}/{render.name}" alt="In-game">' if render else '')+'</section>')
    (folder/'review.html').write_text('<!doctype html><meta charset="utf-8"><title>'+biome+' review</title><style>body{background:#20283c;color:#fff;font:16px sans-serif;margin:24px}section{margin:36px 0}img{max-width:48%;vertical-align:top;margin:0.5%}h2{font-size:20px}</style><h1>'+biome+'</h1><p>Original concept beside actual Godot frame.</p>'+''.join(sections),encoding='utf-8')
    print(f'{biome}: {report["originals"]}/{4+7*len(places)} original images, {len(entries)} deployed assets, issues={len(issues)}',flush=True)
    for issue in issues:print(issue,flush=True)
    return not issues

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('biome');args=p.parse_args();raise SystemExit(0 if review(args.biome) else 1)

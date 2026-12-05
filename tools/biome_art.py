"""Asset manifest and import preparation. Originals stay outside Godot and git."""
import json, re, sys, shutil
from pathlib import Path
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
STYLE = 'Art for a bright, very colourful 3D platformer video game. Everything is handmade from real craft materials at toy scale, with visible fibres, folds, stitches, beads or brush marks. Rich saturated colours, soft fuzzy edges, clear simple shapes. Cheerful, cosy and full of wonder. Places to stand are plain and clean; decoration sits on walls, sides, backdrops and props. No text, no letters, no logos, no watermark, no people and no characters from existing games. '
BONUSES = [
    (26, 'The Chime Current', 'Amber, sea green, ivory', 'A giant wind chime of bead bells and sequin discs below a crown ring', 'Paired pin swings and narrow thread bridges at blue-hour dusk, with warmly lit landings'),
    (27, 'Compass Crossing', 'Cobalt, saffron, cream', 'A giant unlettered compass rose made of sequins and jewelled needles', 'Changing-direction pin swings and narrow compass-needle walks in clear dawn light'),
]
def manifest():
    text = (ROOT/'design/chatgpt/BIOMES.md').read_text(encoding='utf-8')
    names = ['paper-skies','bead-reef','lantern-quilt','woolly-winter','paintbox-falls']
    materials = ['creased origami paper','beads, sequins and shimmering ribbons','stitched patchwork fabric and glowing tissue lanterns','knitted wool, pom-poms and thread','watercolour paper, chalk and visible brush strokes']
    rows = re.findall(r'\| (\d+) \| (.*?) \| (.*?) \| (.*?) \| (.*?) \|', text)
    entries=[]
    for number,title,colors,landmark,idea in rows:
        n=int(number); biome=names[n//10-1]
        title=re.sub(r'\*\*|Hub: |Finale: ', '',title)
        slug=re.sub('[^a-z0-9]+','-',title.lower()).strip('-')
        base=f'output/imagegen/biomes/{biome}/{n}-{slug}'
        items=[('01-concept',f'Wide 16:9 miniature scene seen from a platformer camera: {title}. {landmark}. {idea}. Clear plain landings, warm light, tilt-shift miniature feel.'),('02-wall',f'16:9 straight-on backdrop wall for {title}, motif: {landmark}. Seamless horizontal repeat; matching left and right edges.'),('03-sky',f'Wide 3:1 distant sky panorama for {title}, craft clouds and distant {landmark}. Detail spread over full height. Matching left and right edges.'),('04-top',f'Square macro photograph of ONE SINGLE UNIFORM BLANK SHEET of {materials[n//10-1]}. One flat calm colour, only fine material grain. This is a blank material swatch for a walkable floor. Absolutely NO objects, icons, clouds, stars, pictures, borders, motifs, frames, geometric designs, patches, grids, props or decorations. Seamless on all four edges.'),('05-side',f'Square decorated platform side for {title}, small motifs evoking {landmark}. Seamless on all four edges; no diagonal stripes.'),('06-props',f'Prop sheet for {title}: eight separate craft props that suggest {idea}. Pure white background, not touching, clean outline, no cast shadows.'),('07-landmark',f'{landmark}, for {title}, entire landmark in frame, front view, pure white background, clean outline, no cast shadows.')]
        for stem,desc in items:
            palette=colors.split(',')[0] if stem=='04-top' else colors
            prompt=STYLE+f'{materials[n//10-1]}. Palette: {palette}. '+desc+' No jelly pink or red-and-black decoration.'
            if stem in ['02-wall','03-sky','04-top','05-side']: prompt+=' Flat even lighting, no shadows, no perspective, fills the whole frame, seamless repeating pattern.'
            if biome=='lantern-quilt':
                if stem=='01-concept':prompt+=' Set at NIGHT: deep indigo nocturnal sky, tissue lanterns glowing warm amber. Every landing is brightly lit and easy to read. No dark paths or silhouettes.'
                if stem=='02-wall':prompt+=' Night-town motif on indigo patchwork fabric with warm cream and amber lantern decorations.'
                if stem=='03-sky':prompt+=' NIGHT panorama only: deep indigo textile sky, small soft stars and distant warm lanterns. No sun, daylight or large foreground platforms. Fill the full height.'
                if stem in ['06-props','07-landmark']:prompt+=' Luminous craft lanterns photographed in flat studio light on PURE WHITE; no cast shadows.'
            if n==44 and stem in ['01-concept','02-wall','03-sky']:
                prompt+=' Set at NIGHT under northern lights: dark navy textile sky, sweeping aurora-green and lilac wool ribbons. Button landing faces stay warmly lit, plain and easy to see. No daylight or sun.'
            entries.append(dict(biome=biome,number=n,slug=slug,stem=stem,path=f'{base}/{stem}-v1.png',prompt=prompt))
    for i,biome in enumerate(names):
        subjects=[e for e in entries if e['biome']==biome and e['stem']=='01-concept']
        places='; '.join(e['prompt'].split('miniature scene seen from a platformer camera: ')[-1].split('Clear plain')[0] for e in subjects)
        for stem,desc in [('key-art','Wide 16:9 key art, warm light, tilt-shift miniature feel.'),('map','Map-like aerial view of all six distinct places, no labels.'),('materials','Shared material swatch sheet, square calm seamless textures, flat even lighting.'),('props','Eight shared props, pure white background, separate, clean outlines, no shadows.')]:
            prompt=STYLE+materials[i]+'. '+desc+' Places: '+places+' No pink or red-and-black decoration.'
            if biome=='lantern-quilt' and stem in ['key-art','map']:prompt+=' Set at NIGHT: deep indigo sky, glowing tissue lanterns, every landing warmly and brightly lit.'
            entries.append(dict(biome=biome,number=i*10+10,slug='shared',stem=stem,path=f'output/imagegen/biomes/{biome}/shared/{stem}-v1.png',prompt=prompt))
    # Append bonuses after the original 230 slots, preserving every installed asset index.
    for n,title,colors,landmark,idea in BONUSES:
        slug=re.sub('[^a-z0-9]+','-',title.lower()).strip('-')
        items=[('01-concept',f'Wide 16:9 miniature platformer scene: {title}. {landmark}. {idea}. Clear plain landings, warm light, tilt-shift miniature feel.'),('02-wall',f'16:9 straight-on backdrop for {title}: {landmark}. Matching left and right edges.'),('03-sky',f'Wide 3:1 distant sky panorama for {title}. {idea}. Distant bead islands, detail over the full height, matching left and right edges.'),('04-top','Square macro photograph of ONE SINGLE UNIFORM BLANK SHEET of bead-glaze material. One flat calm colour, only fine material grain. No objects, icons, pictures, borders, motifs, frames or decorations. Seamless on all four edges.'),('05-side',f'Square decorated platform side for {title}, small motifs of {landmark}. Seamless on all four edges, no diagonal stripes.'),('06-props',f'Eight separate craft props for {title}: {idea}. Pure white background, not touching, clean outlines, no cast shadows.'),('07-landmark',f'{landmark}, for {title}. Entire landmark, front view, pure white background, clean outline, no cast shadows.')]
        for stem,desc in items:
            palette=colors.split(',')[0] if stem=='04-top' else colors
            prompt=STYLE+f'Beads, sequins and shimmering ribbons. Palette: {palette}. '+desc+' No jelly pink or red-and-black decoration. No letters, including compass letters.'
            if stem in ['02-wall','03-sky','04-top','05-side']:prompt+=' Flat even lighting, no shadows, no perspective, fills the whole frame, seamless repeating pattern.'
            entries.append(dict(biome='bead-reef',number=n,slug=slug,stem=stem,path=f'output/imagegen/biomes/bead-reef/{n}-{slug}/{stem}-v1.png',prompt=prompt))
    return entries

def install(entry, source, variant='v1'):
    dest=ROOT/entry['path'].replace('-v1.png','-'+variant+'.png'); dest.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(source,dest)
    dest.with_suffix('.prompt.txt').write_text(entry['prompt'],encoding='utf-8')
    if entry['stem'] not in ['02-wall','03-sky','04-top','05-side','06-props','07-landmark']: return
    folder=ROOT/'art/biomes'/entry['biome']/entry['slug'];folder.mkdir(parents=True,exist_ok=True)
    im=Image.open(dest).convert('RGB')
    im.thumbnail((2048,2048) if entry['stem']=='03-sky' else (1024,1024),Image.Resampling.LANCZOS)
    # Source remains intact. Tile prep wraps both boundary strips to their mean;
    # the blend decays smoothly inward, so opposite boundary pixels are identical.
    if entry['stem'] in ['02-wall','03-sky','04-top','05-side']:
        import numpy as np
        a=np.asarray(im).astype(float); h,w,_=a.shape
        for axis,size in [(1,w)]+([(0,h)] if entry['stem'] in ['04-top','05-side'] else []):
            band=min(48,size//8)
            for k in range(band):
                weight=(1-k/band)**2
                if axis==1:
                    avg=(a[:,k]+a[:,-1-k])/2; a[:,k]=a[:,k]*(1-weight)+avg*weight;a[:,-1-k]=a[:,-1-k]*(1-weight)+avg*weight
                else:
                    avg=(a[k]+a[-1-k])/2;a[k]=a[k]*(1-weight)+avg*weight;a[-1-k]=a[-1-k]*(1-weight)+avg*weight
        im=Image.fromarray(a.clip(0,255).astype('uint8'))
    im.save(folder/(entry['stem']+'.jpg'),quality=92)

if __name__=='__main__':
    entries=manifest()
    if len(sys.argv)>1 and sys.argv[1]=='install':
        install(entries[int(sys.argv[2])],sys.argv[3],sys.argv[4] if len(sys.argv)>4 else 'v1')
    else:
        (ROOT/'output/biome-art-manifest.json').write_text(json.dumps(entries,indent=2),encoding='utf-8')
        print(f'{len(entries)} requested images')

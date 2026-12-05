"""Save one reviewed, passing place without including other tasks' staged files."""
import json,subprocess,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def git(*args,required=True):
    p=subprocess.run(['git',*args],cwd=ROOT,capture_output=True,text=True,encoding='utf-8',errors='replace')
    if p.returncode and required:raise RuntimeError(p.stdout+p.stderr)
    return p
def save(n):
    result=json.loads((ROOT/f'output/biome-tests/level-{n}.json').read_text(encoding='utf-8'))
    if not result['passed']:raise RuntimeError(f'Level {n} has no passing full test report')
    data=next((ROOT/'scripts/world/biomes').glob(f'*/level_{n}_*.json'))
    cfg=json.loads(data.read_text(encoding='utf-8'))
    paths=['design/chatgpt/PROGRESS.md','art/textures/CREDITS.md','scripts/world/board_base.gd']
    paths.append('scripts/ui/debug_menu.gd')
    report=f'design/chatgpt/test-results/{cfg["biome"]}.json'
    if (ROOT/report).exists():paths.append(report)
    bonus_report=f'design/chatgpt/test-results/bonus-{n}.json'
    if (ROOT/bonus_report).exists():paths.append(bonus_report)
    paths += [p.relative_to(ROOT).as_posix() for p in data.parent.glob(f'level_{n}_*')]
    paths += [p.relative_to(ROOT).as_posix() for p in (ROOT/'scenes/levels').glob(f'level_{n}_*.tscn')]
    paths += [f'art/biomes/{cfg["biome"]}/{cfg["slug"]}']
    paths += ['scripts/world/biomes/'+name+'.gd' for name in ['biome_hub','biome_level','biome_route_input','biome_scenery']]
    paths += [p.relative_to(ROOT).as_posix() for p in (ROOT/'shaders').glob('biome_*.gdshader*')]
    paths += ['tools/'+name for name in ['biome_art.py','build_biomes.py','review_biome.py','test_biomes.py','save_biome_place.py']]
    pull=git('pull','--ff-only',required=False)
    if pull.returncode:print('Pull needs attention: '+pull.stderr.strip(),flush=True)
    git('add','--',*paths)
    git('commit','--only','-m','Build and verify '+cfg['title'],'--',*paths)
    revision=git('rev-parse','--short','HEAD').stdout.strip()
    push=git('push','origin','main',required=False)
    print(f'Saved level {n}: {cfg["title"]}, commit {revision}; '+('pushed main' if push.returncode==0 else 'push pending: '+push.stderr.strip()),flush=True)
if __name__=='__main__':save(int(sys.argv[1]))

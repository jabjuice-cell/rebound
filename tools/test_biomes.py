"""Run real Godot-controller routes with bounded processes and durable review evidence."""
import argparse, json, re, subprocess, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ENGINE=ROOT.parent/'Godot_v4.7.2-stable_win64_console.exe'

def run(label, args, limit=600):
    folder=ROOT/'output/biome-tests';folder.mkdir(parents=True,exist_ok=True)
    start=time.monotonic()
    try:
        with (folder/(label+'.log')).open('w',encoding='utf-8') as log:
            with subprocess.Popen([str(ENGINE),'--headless','--fixed-fps','120','--path',str(ROOT),'--',*args],cwd=ROOT,stdout=log,stderr=subprocess.STDOUT) as result:
                try:result.wait(timeout=limit)
                except subprocess.TimeoutExpired:
                    result.kill();result.wait();raise
        text=(folder/(label+'.log')).read_text(encoding='utf-8',errors='replace')
        summaries=re.findall(r'AUTOTEST DONE[^\n]*failed=(\d+)',text)
        passed=result.returncode==0 and bool(summaries) and all(int(n)==0 for n in summaries) and 'SCRIPT ERROR' not in text and 'SHADER ERROR' not in text and 'CHECK FAIL' not in text
    except subprocess.TimeoutExpired as exc:
        text=str(exc)+'\nTEST PROCESS TIMED OUT';passed=False
    (folder/(label+'.log')).write_text(text,encoding='utf-8')
    row=dict(label=label,passed=passed,seconds=round(time.monotonic()-start,2),summaries=re.findall(r'AUTOTEST DONE[^\n]*',text),checks=re.findall(r'CHECK (?:OK|FAIL):[^\n]*',text))
    (folder/(label+'.json')).write_text(json.dumps(row,indent=2),encoding='utf-8')
    print(f'{label}: {"PASS" if passed else "FAIL"} ({row["seconds"]}s) '+ ' / '.join(row['summaries']),flush=True)
    if not passed:print(text[-2200:],flush=True)
    return row

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('levels',nargs='*',type=int);p.add_argument('--regressions',action='store_true');p.add_argument('--jobs',type=int,default=1);args=p.parse_args()
    with ThreadPoolExecutor(max_workers=max(1,min(args.jobs,3))) as pool:
        jobs=[pool.submit(run,f'level-{n}',['--autotest-level',str(n)]) for n in args.levels]
        results=[job.result() for job in jobs]
    if args.regressions:
        for flag in ['--autotest-board','--autotest','--autotest-debug']:results.append(run(flag[2:],[flag]))
    (ROOT/'output/biome-tests/latest.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
    raise SystemExit(0 if all(row['passed'] for row in results) else 1)

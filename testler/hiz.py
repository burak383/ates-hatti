"""python testler/hiz.py <Godot console> <rapor dizini>. Fizik izleri 30–144 Hz."""
from pathlib import Path
import subprocess,sys,hashlib

project = Path(__file__).resolve().parents[1]
output = Path(sys.argv[2]).resolve()
output.mkdir(parents=True,exist_ok=True)
control = output/'komut.txt'
control.write_text("""0 RIGHT+B
28 RIGHT+A+B
40 RIGHT+B
68 RIGHT+C
75 RIGHT+B
96 RIGHT+A
110 RIGHT+B
145 LEFT+B
168 LEFT
178 -
""",encoding='utf8')
reference = None
for hz in (60,30,90,120,144):
    trace = output/f'{hz}.csv'
    log = output/f'{hz}.log'
    args = [sys.argv[1],'--path',str(project),'--fixed-fps',str(hz),'--disable-vsync',
            '--quit-after','750','--','--bolum','1','--god','--pencere','852x480',
            '--sessiz','--tohum','84','--karakter','kizil','--input',str(control),
            '--frames','190','--trace',str(trace),'--pencere-resmi',str(output/f'{hz}.png'),'84']
    with log.open('wb') as f:
        subprocess.run(args,stdout=f,stderr=subprocess.STDOUT,timeout=120,check=True,
                       creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
    data = log.read_text('utf8',errors='replace')
    assert 'ERROR:' not in data and 'RESULT frame=190' in data, data[-600:]
    steps = trace.read_bytes().splitlines()
    assert len(steps)>=190 and len({line.split(b',')[2] for line in steps})>10
    if reference is None:
        reference = steps
    assert steps==reference, (hz,next(((a,b) for a,b in zip(reference,steps) if a!=b),len(steps)))
    print(hz,len(steps)-1,hashlib.sha256(trace.read_bytes()).hexdigest()[:16],flush=True)

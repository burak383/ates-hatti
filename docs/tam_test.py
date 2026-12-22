from pathlib import Path
import concurrent.futures as cf, subprocess, sys, re, json, time
import tempfile
src=Path(__file__).resolve().parents[1]
if len(sys.argv)<2: sys.exit("python docs/tam_test.py GODOT_CONSOLE_EXE [zor 3,19]")
motor=Path(sys.argv[1]).resolve(strict=True)
version=re.search(r'config/version="([^"]+)"',(src/'project.godot').read_text('utf8'))[1]
root=Path(tempfile.mkdtemp(prefix='AtesHatti-'+version+'-'))
print(root,flush=True)
def run(cmd,fn,limit=300):
 with (root/(fn+'.log')).open('wb') as f:
  result=subprocess.run([str(motor),'--headless','--path',str(src)]+cmd,stdout=f,stderr=subprocess.STDOUT,timeout=limit,creationflags=subprocess.CREATE_NO_WINDOW)
 data=(root/(fn+'.log')).read_text('utf8',errors='replace')
 errors=[l for l in data.splitlines() if 'ERROR:' in l or 'SCRIPT ERROR' in l or 'BASARISIZ' in l]
 if fn=='kayit':
  # Bozuk JSON iki kez bilerek sunulur. İki hata da yalnız doğrulayıcıdan gelmeli.
  assert 'KAYIT [true, true, true, true, true]' in data
  if len(errors)==2 and data.count('_gecerli (res://game/kayit.gd:')==2 and all(l.startswith('ERROR: Parse JSON failed.') for l in errors):
   errors=[]
 if result.returncode or errors:raise RuntimeError((fn,result.returncode,errors[:3]))
 return data
def check():
 run(['--import'],'import')
 print(run(['--script','res://testler/hd_kaya.gd'],'hd_kaya').splitlines()[-1],flush=True)
 print(run(['--script','res://testler/hd_sandik.gd'],'hd_sandik').splitlines()[-1],flush=True)
 print(run(['--script','res://testler/hd16_gecis.gd'],'hd16_gecis').splitlines()[-1],flush=True)
 print(run(['res://testler/gecit.tscn','--','--bolum','1','--iki-oyuncu','--sessiz'],'evren_paylasim').splitlines()[-1],flush=True)
 print(run(['res://testler/hatlar.tscn','--','--bolum','1','--sessiz'],'hatlar').splitlines()[-1],flush=True)
 print(run(['--script','res://testler/kayit_700.gd'],'kayit').splitlines()[-1],flush=True)
 print(run(['--script','res://testler/yerlesim.gd','--',str(root/'konum.csv')],'yerlesim').splitlines()[-1],flush=True)
 print(run(['res://testler/dusman_kareleri.tscn','--','--sessiz'],'kare').splitlines()[-1],flush=True)
def other():
 mods=run(['--fixed-fps','60','--quit-after','2600','res://testler/modlar.tscn','--','--bolum','1','--sessiz','--god'],'modlar')
 assert 'MODLAR 9/9' in mods,mods[-300:]
 out=run(['--fixed-fps','60','--quit-after','1400','res://testler/ortak.tscn','--','--bolum','1','--iki-oyuncu','--dusmansiz','--sessiz','--dokunmatik-test','--pencere','1280x592','--guvenli-alan','48,0,1184,564','--tohum','42','--karakter','kizil'],'ortak')
 assert 'ORTAK' in out and 'hata=0' in out,out[-500:]
 print(out.splitlines()[-1],flush=True)
 with (root/'mobil.log').open('wb') as f:
  ret=subprocess.run(['pwsh','-NoProfile','-File',str(src/'testler/mobil.ps1'),str(motor)],stdout=f,stderr=subprocess.STDOUT,timeout=220)
 data=(root/'mobil.log').read_text('utf8',errors='replace')
 print(re.findall('MOBIL .*',data),flush=True)
 assert not ret.returncode and data.count('hata=0')>=5,data[-400:]
def group(arg):
 mode,slot,ls=arg
 lab=mode+str(slot)
 fn=root/(lab+'.jsonl')
 if fn.exists():raise ValueError(lab)
 args=['--fixed-fps','60','--','--test-botu','--bolumler',','.join(map(str,ls)),'--hiz','16','--tohum','84','--sessiz','--zorluk','normal' if mode=='ikili' else mode,'--rapor',str(root/lab),'--acma','--denge-rapor',str(fn),'--dusman-denet',str(root/(lab+'.csv'))]
 args+=['--karakter',['komando','hayalet','muhendis'][slot-1]]
 if mode=='ikili':args+=['--iki-oyuncu','--karakter2',['hayalet','muhendis','komando'][slot-1]]
 run(args,lab,420)
 summary=next((root/lab).glob('*/ozet.txt')).read_text('utf8')
 a,b,e,w,f=map(int,re.findall(r'\d+',summary.splitlines()[2]))
 arr=[json.loads(x) for x in fn.read_text('utf8').splitlines()]
 assert sorted(x['bolum'] for x in arr)==sorted(ls) and a==b==len(ls) and 'v'+version.split('_')[0] in summary,lab
 res=[a,e,w,f,sum(x['isinlama'] for x in arr)]
 print(lab,res,flush=True)
 return mode,res
if __name__=='__main__':
 start=time.time()
 if len(sys.argv)>2:
  run(['--import'],'import')
  print(group((sys.argv[2],0,list(map(int,sys.argv[3].split(','))))));sys.exit()
 check()
 jobs=[(m,i,list(range(i,22,3))) for m in ['ikili','zor','normal','kolay'] for i in [1,2,3]]
 totals={m:[0]*5 for m,_,_ in jobs}
 with cf.ThreadPoolExecutor(max_workers=5) as pool:
  pending=pool.submit(other)
  for m,r in pool.map(group,jobs):totals[m]=[a+b for a,b in zip(totals[m],r)]
  pending.result()
 print(totals,round(time.time()-start),flush=True)
 (root/'sonuc.json').write_text(json.dumps(totals,indent=2),'utf8')

 if any(v[0]!=21 or v[1] or v[2] or v[4] for v in totals.values()):sys.exit(1)

"""Tái lập từ một bản chụp Git. Chạy ở gốc nghiên cứu."""
import argparse,os,pathlib,subprocess,sys,json,math,re,shlex,time,hashlib
from pathlib import Path
import importlib.metadata as md
def compare(a,b,nc,path=''):
    if isinstance(a,dict):
        if set(a)!=set(b):raise ValueError('Khác khóa '+path)
        return [v for k,x in a.items() for v in compare(x,b[k],nc,path+'/'+k)]
    if isinstance(a,list):
        if len(a)!=len(b):raise ValueError(path)
        return [v for i,x in enumerate(a) for v in compare(x,b[i],nc,path+'/'+str(i))]
    if not isinstance(a,(float,int)):return []
    if re.search(r"seconds|runtime|time_s|elapsed|solve_time|thoi_gian|duration|wall",path,re.I):return []
    tol={1:abs(a)*.005,2:.005,3:abs(a)*.01,4:abs(a)*.01}[nc]+1e-9
    return [dict(key=path,original=a,replica=b,tolerance=tol,ok=abs(a-b)<=tol)]

def git(*args):
    return subprocess.check_output(['git',*args],encoding='utf8').strip()

def main():
    p=argparse.ArgumentParser()
    p.add_argument('exp')
    p.add_argument('commit')
    p.add_argument('--kc')
    p.add_argument('--lenh',help='Lệnh tái lập có trong nhật ký bàn giao')
    p.add_argument('--nc',type=int)
    args=p.parse_args()
    assert re.fullmatch('EXP-[0-9]+',args.exp)
    rev=git('rev-parse',args.commit+'^{commit}')
    kc=args.kc or args.exp.replace('EXP','KC')
    assert re.fullmatch('KC-[0-9]+',kc)
    nc=args.nc or [1,2,1,2,3,3,4,4][int(args.exp[-2:])-1]
    path=Path('kiem_chung')/kc
    path.mkdir(exist_ok=True)
    tmp=path.parent/'_tam'
    tmp.mkdir(exist_ok=True)
    work=(tmp/('src_'+rev[:8])).resolve()
    if not work.exists():git('worktree','add','--detach',str(work),rev)
    assert git('-C',str(work),'rev-parse','HEAD')==rev
    req=work/'requirements.txt'
    venv=(tmp/('env_'+hashlib.sha256(req.read_bytes()).hexdigest()[:8])).resolve()
    py=venv/('Scripts/python.exe' if os.name=='nt' else 'bin/python')
    env=os.environ.copy()
    env.pop('SMARTBEE_SQL_CONN',None)
    env.update(PYTHONUTF8='1',PYTHONIOENCODING='utf8',OPENBLAS_NUM_THREADS='1',MKL_NUM_THREADS='1',OMP_NUM_THREADS='1')
    if not py.exists():
        subprocess.run([sys.executable,'-m','venv',str(venv)],check=True,env=env)
    pip=[str(py),'-m','pip','install','--disable-pip-version-check','--no-index','--find-links',str(tmp/'wheels'),'-r',str(req)]
    if subprocess.run(pip,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,env=env).returncode:
        pip.remove('--no-index')
        subprocess.run(pip,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,env=env,check=True)
    lines=req.read_text('utf-8-sig').splitlines()
    packages=[l.strip().split('==')[0] for l in lines if '==' in l and not l.startswith('#')]
    versions=json.loads(subprocess.check_output([str(py),'-c',f"import importlib.metadata as m,json;print(json.dumps({{k:m.version(k) for k in {packages!r}}}))"],env=env))
    cmd=args.lenh or f'python run_all.py --exp {args.exp} --tap S'
    cmd=shlex.split(cmd)
    cmd=cmd[cmd.index('run_all.py'):]
    assert args.exp in cmd and '--nhanh' not in cmd
    out=work/'thuc_nghiem'/args.exp
    if out.exists():
        backup=work.parent/(work.name+'_old_'+str(time.time_ns()))
        assert out.resolve().is_relative_to(work)
        out.rename(backup)
    start=time.monotonic()
    proc=subprocess.run([str(py),*cmd],cwd=work,capture_output=True,env=env)
    if proc.returncode:
        print('Lỗi lệnh tái lập, mã',proc.returncode)
        for l in proc.stderr.decode('utf8','replace').splitlines():
            if l.startswith('  File'):print(l.split('line ')[-1][:65])
        raise RuntimeError(kc)
    orig=Path('thuc_nghiem')/args.exp/'chi_so.json'
    report=compare(json.loads(orig.read_text('utf-8-sig')),json.loads((out/'chi_so.json').read_text('utf-8-sig')),nc)
    record=dict(exp=args.exp,commit=rev,command='python '+' '.join(cmd),versions=versions,
                system_site_packages=False,seconds=round(time.monotonic()-start,3),
                source_sha256=hashlib.sha256(orig.read_bytes()).hexdigest(),
                replica_sha256=hashlib.sha256((out/'chi_so.json').read_bytes()).hexdigest(),
                checked=len(report),failed=[r for r in report if not r['ok']])
    (path/'tai_lap.json').write_text(json.dumps(record,indent=2,ensure_ascii=False),encoding='utf8')
    print(kc,len(report),len(record['failed']))
    assert report and not record['failed']
if __name__=='__main__':main()





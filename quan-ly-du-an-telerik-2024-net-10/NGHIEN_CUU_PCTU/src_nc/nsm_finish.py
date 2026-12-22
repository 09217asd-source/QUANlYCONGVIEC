from .nsm_run import *
from .nsm_t2 import make21
from .nsm_export import audit
import subprocess,zipfile

def pack():
    test=subprocess.check_output([sys.executable,'-m','pytest','tests/test_nsm.py','-q','--tb=short','--disable-warnings'])
    (D/'pytest_nsm.txt').write_bytes(test)
    (D/'README.txt').write_text('\n\n'.join((N/f'README_A{i}.txt').read_text(encoding='utf-8-sig') for i in [1,2]),encoding='utf-8')
    files={p.name:p.read_bytes() for p in D.iterdir() if p.suffix=='.csv' or p.name in ('pytest_nsm.txt','README.txt')}
    for i in range(24,31):
        for suffix in ('','_hien_thi'):assert files[f'BANG-{i}{suffix}.csv']
    files['SHA256SUMS.txt']=''.join(hashlib.sha256(v).hexdigest()+'  '+k+'\n' for k,v in sorted(files.items())).encode()
    target=N/'PHU_LUC_NHAN_SU_MOI.zip'
    with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as z:
        for k,v in files.items():z.writestr(k,v)
    with zipfile.ZipFile(target) as z:
        assert z.testzip() is None
        for k,v in files.items():assert z.read(k)==v
    print(len(files),hashlib.sha256(target.read_bytes()).hexdigest())

if __name__=='__main__':
    if sys.argv[1]=='pack':pack()
    else:
        while not all((T2/t/'base.ok').exists() for t in worlds):time.sleep(15)
        print(make21(T2,D),flush=True)
        with ProcessPoolExecutor(8) as pool:
            list(pool.map(worker,[('T2',t) for t in worlds]))
        audit()


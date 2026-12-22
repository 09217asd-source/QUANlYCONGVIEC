from .nsm import *
def worker(t):
    op,tag=t
    s=tag[0];w=int(tag[1:])
    out=(T1 if op=='T1' else T2)/tag
    out.mkdir(parents=True,exist_ok=True)
    path=out/(op+'.ok')
    if path.exists():return
    p,d=read(tag)
    k=json.loads((N/'k.json').read_text())['k']
    if op=='T1':
        first(s,w,p,d,k,out)
    else:
        from . import nsm_t2 as m
        (m.baseline if op=='base' else m.run)(s,w,p,d,k,out)
    path.write_text('OK')
    print(op,tag,flush=True)
if __name__=='__main__':
    op=sys.argv[1]
    tags=sys.argv[3:] or worlds
    with ProcessPoolExecutor(int(sys.argv[2])) as pool:
        list(pool.map(worker,[(op,tag) for tag in tags]))


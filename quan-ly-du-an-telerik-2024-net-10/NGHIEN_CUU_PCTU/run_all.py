import argparse,os,sys,json,time,subprocess,yaml
from pathlib import Path
from datetime import datetime
for k in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS'):os.environ[k]='1'
import pandas as pd
from src_nc import tap_S,mo_hinh_gio,mo_hinh_tre
def main():
 p=argparse.ArgumentParser()
 p.add_argument('--nhanh',action='store_true')
 p.add_argument('--exp')
 p.add_argument('--tap',choices=['T','S'],default='S')
 args=p.parse_args()
 if args.nhanh:subprocess.run([sys.executable,'-m','pytest','-q','tests'],check=True)
 cfg=yaml.safe_load(Path('CAU_HINH.yaml').read_text('utf8'))
 cfg.update(quick=args.nhanh)
 if args.nhanh:cfg['seeds']=[42]
 base=Path('_nhanh' if args.nhanh else '.')
 if args.tap=='T':
    from src_nc import xuat_du_lieu,lam_sach
    from src_nc import tap_T
    if args.exp: p.error('T runs NC1 and NC2 subject to sample thresholds')
    if not Path('du_lieu/tho/T.csv').exists():xuat_du_lieu.main(cfg)
    tap_T.run(lam_sach.main(cfg),cfg,base/'du_lieu/sach',subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),Path('requirements.txt').read_text().splitlines())
    return
 commit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip()
 if args.exp and args.exp not in ['EXP-%02d'%k for k in (1,2,5,6,7,8,9,10,11,12)]:p.error('Use EXP-09/10 instead of EXP-03/04. Check experiment ID.')
 if not args.nhanh and (base/'thuc_nghiem'/(args.exp or '')).exists():
    base=Path(datetime.now().strftime('_replay_%Y%m%d_%H%M%S_%f'))
    print('Replay',base)
 dfs={}
 for i,nc in enumerate([1,2,1,2,3,3,4,4,1,2,4,4],1):
    exp=f'EXP-{i:02}';v='S1' if i in (1,2,5,7,11) else 'S2'
    if args.exp and exp!=args.exp:continue
    if i in (3,4):continue
    start=time.perf_counter()
    folder=base/'du_lieu/tap_S'
    if v not in dfs:dfs[v]=tap_S.generate(v,folder,cfg['seed'])
    df=dfs[v]
    if nc<3:
        df=df[~((df.split.eq('train') & (df.end>=df[df.split.eq('val')].start.min())) | (df.split.eq('val') & (df.end>=df[df.split.eq('test')].start.min())))]
    out=base/'thuc_nghiem'/exp
    out.mkdir(exist_ok=True,parents=True)
    def write(k,d):(out/(k+'.json')).write_text(json.dumps(d,ensure_ascii=False,indent=2,default=str,allow_nan=False),encoding='utf8')
    if i>=11:
        cfg.update(fallback_only=['N120_K200'] if i==11 else ['N60_K200','N60_K500'],node_limit=0)
    write('cau_hinh',dict(cfg,variant=v,nc=nc))
    if nc<3:result=(mo_hinh_gio if nc==1 else mo_hinh_tre).run(df,cfg,out)
    else:
        from src_nc.toi_uu import run
        result=run(df,pd.read_csv(folder/(v+'_pairs.csv')),cfg,out,nc)
    elapsed=time.perf_counter()-start
    write('chi_so',dict(result,commit=commit,seconds=elapsed,versions=Path('requirements.txt').read_text().splitlines(),
      seeds=cfg['seeds'],sizes=df.split.value_counts().to_dict() if nc<3 else dict(history=624,evaluation=624),experiment=exp,variant=v))
    (out/'nhat_ky.txt').write_text(f'{datetime.now():%F %T} TEST_ONCE {exp} {v} NC{nc} {commit} {elapsed:.2f}s\n',encoding='utf8')
    print(exp,elapsed,flush=True)
if __name__=='__main__':main()

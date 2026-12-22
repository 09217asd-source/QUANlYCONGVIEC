"""Traceability, calendar semantics and deterministic solver settings."""
import hashlib, json, os, subprocess, warnings
from pathlib import Path
from datetime import datetime
from scipy.optimize import milp

SHA='87DE5B7AA3496790C533D2966DB7E3AC8751CE96264F8585E6735FA8F44A3167'

def sha(f):
    return hashlib.sha256(Path(f).read_bytes()).hexdigest()

def manifest(folder,extra=()):
    assert sha('KE_HOACH_PHAN_TICH_V4.md').upper()==SHA
    paths=[f for f in Path(folder).rglob('*') if f.is_file() and f.name!='chi_so.json']
    data=dict(plan=SHA,commit=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),
              time=datetime.now().isoformat(),sha256={f.as_posix():sha(f) for f in sorted(paths+list(extra))})
    (Path(folder)/'chi_so.json').write_text(json.dumps(data,indent=2),'utf8')

def highs(*args,limit=60,nodes=None,**kwargs):
    with warnings.catch_warnings():
        warnings.filterwarnings('ignore',message='Unrecognized options detected.*')
        return milp(*args,options=dict(threads=1,random_seed=42,time_limit=limit,mip_rel_gap=0.,**({'node_limit':nodes} if nodes is not None else {})),**kwargs)

def duration(h,load,lost=0):
    from math import ceil
    return ceil((round(h,3)+load+lost)/8)

def split(df):
    t1=df.loc[df.batch.eq(21),'start'].min()
    t2=df.loc[df.batch.eq(27),'start'].min()
    x=df.copy()
    x['split']='train'
    x.loc[x.batch>=21,'split']='val'
    x.loc[x.batch>=27,'split']='test'
    x.loc[((x.batch<=20)&(x.end>=t1)) | (x.batch.between(21,26)&(x.end>=t2)),'split']='crossing'
    for part,k in [('train',t1),('val',t2)]:
        assert (x.loc[x.split.eq(part),'end']<k).all()
    assert x.groupby('job').split.nunique().max()==1
    return x

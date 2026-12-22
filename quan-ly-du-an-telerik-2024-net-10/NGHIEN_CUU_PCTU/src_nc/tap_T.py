"""Đánh giá thăm dò, lưu riêng trong du_lieu/sach."""
import json
import time
import pandas as pd
from . import dac_trung, danh_gia, mo_hinh_gio, mo_hinh_tre

def prepare(data):
    if data.start.nunique()<7:
        raise ValueError("Thiếu mốc thời gian để chia dữ liệu")
    d=dac_trung.transform(data)
    danh_gia.check(d)
    for name,nxt in [('train','val'),('val','test')]:
        d=d[~(d.split.eq(name)&(d.end>=d.loc[d.split.eq(nxt),'start'].min()))]
    if d.split.nunique()!=3:
        raise ValueError("Không đủ dữ liệu sau khi lọc theo ngày hoàn thành")
    return d

def run(data,cfg,folder,commit,versions):
    d=prepare(data)
    sizes=d.split.value_counts().to_dict()
    flags=[len(d)>=300, d.late.sum()>=50 and d.groupby('split').late.nunique().min()==2]
    report=dict(sizes=sizes,late=int(d.late.sum()),nc1=bool(flags[0]),nc2=bool(flags[1]))
    print(report)
    for i,model in enumerate([mo_hinh_gio,mo_hinh_tre]):
        if not flags[i]:continue
        exp=f'EXP-T-{i+1:02}'
        out=folder/exp
        out.mkdir(parents=True,exist_ok=False)
        t=time.perf_counter()
        (out/'cau_hinh.json').write_text(json.dumps(cfg,indent=2),encoding='utf8')
        (out/'nhat_ky.txt').write_text(f'{pd.Timestamp.now()} TEST_ONCE {exp} {commit}\n',encoding='utf8')
        result=model.run(d,cfg,out)
        result.update(commit=commit,versions=versions,sizes=sizes,experiment=exp,variant='T',seconds=time.perf_counter()-t,seeds=cfg['seeds'])
        (out/'chi_so.json').write_text(json.dumps(result,default=str,allow_nan=False,indent=2),encoding='utf8')
    return report

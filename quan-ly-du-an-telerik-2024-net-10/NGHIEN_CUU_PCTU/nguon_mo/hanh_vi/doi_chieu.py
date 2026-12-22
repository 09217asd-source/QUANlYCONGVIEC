"""Tái lập phân tích gộp Study 2 và rà soát cấu trúc UCI Audit Data."""
import argparse
import hashlib
import io
import json
import zipfile
from pathlib import Path
import pandas as pd
import requests
from scipy import stats
import numpy as np

F = {
    'Study2_DF_OSF.csv': ('https://osf.io/download/xmguw/', 'be31bc69168971726f522f14095ba74cc97cf2c655cecb71e83d491ef8ad43ab'),
    'Study2_RScript_OSF.R': ('https://osf.io/download/xm482/', '265781f5a4ffa96de8e23af9c36ec796744997c44bf53346b686f40470726295'),
    'audit.zip': ('https://archive.ics.uci.edu/static/public/475/audit+data.zip', '4d9f4dc4c398995505c88a903ce0b5e5c70516e5bcd6b3ba03c8f7a8db57a142'),
}

def fetch(name, local):
    url, check = F[name]
    if local:
        data = (local/name).read_bytes()
    else:
        response = requests.get(url, timeout=60)
        response.raise_for_status()
        data = response.content
    if hashlib.sha256(data).hexdigest() != check:
        raise ValueError(f'Phiên bản đã thay đổi ở {name}')
    return io.BytesIO(data)

def run(local):
    fetch('Study2_RScript_OSF.R', local)  # Xác thực mã gốc, không thực thi mã tải về.
    questions = ['dv_delay','dv_procr','dv_putoff']
    checks = [f'consent_{i}' for i in range(1,5)]
    cols = ['Status','demo_age','taskDelay','durSal','task',*checks,*questions]
    df = pd.read_csv(fetch('Study2_DF_OSF.csv', local), usecols=cols)
    sample = df.loc[df.Status.eq('IP Address') & df.demo_age.ge(18) & df[checks].eq('Yes').all(axis=1)]
    assert sample[questions+['taskDelay','durSal','task']].notna().all().all()
    np.testing.assert_allclose(sample[questions].mean(axis=1),sample.taskDelay,atol=1e-7)
    groups = {k:g.taskDelay for k,g in sample.groupby('durSal')}
    treated, control = groups['Salient'], groups['Control']
    test = stats.ttest_ind(treated,control,equal_var=False)
    ci = test.confidence_interval(.95)
    result = dict(n_raw=len(df),n=len(sample),groups={k:dict(n=len(s),mean=float(s.mean()),sd=float(s.std())) for k,s in groups.items()},
                  delta=float(treated.mean()-control.mean()),ci95=[float(ci.low),float(ci.high)],p=float(test.pvalue),
                  by_task=sample.groupby(['task','durSal']).taskDelay.mean().unstack().to_dict())
    with zipfile.ZipFile(fetch('audit.zip', local)) as z:
        structure = {}
        for name in z.namelist():
            if name.endswith('.csv'):
                table = pd.read_csv(z.open(name))
                structure[name] = dict(n=len(table),columns=table.columns.tolist())
    return dict(osf_qa69d=result,uci_475=structure,files=F)

if __name__ == '__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--local',type=Path,help='Thư mục chứa ba tệp gốc nếu chạy ngoại tuyến')
    p.add_argument('--out', type=Path, default=Path(__file__).with_name('tong_hop.json'))
    args=p.parse_args()
    args.out.write_text(json.dumps(run(args.local),ensure_ascii=False,indent=2)+'\n', encoding='utf8')

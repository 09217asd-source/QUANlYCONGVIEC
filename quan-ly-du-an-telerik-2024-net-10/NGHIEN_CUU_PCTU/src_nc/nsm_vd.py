"""Ví dụ mở rộng VD-MINH-HOA, chỉ dùng đầu vào giả định và mô hình A00."""
import json
from math import isclose
from pathlib import Path
from statistics import median, geometric_mean
from types import SimpleNamespace
from unittest.mock import patch

from .v4_data import model
from .dac_trung import history
from .nsm import groups
from mo_hinh import pctu
import pandas as pd
from threadpoolctl import threadpool_limits

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'kiem_tra_v4' / 'nhan_su_moi'
NEW = 'M04'
PERSON = dict(person=NEW, capacity=8, projects=['Web'], skills=['web'],
              level=1, block='K1', new=True)
# Ba quan sát là giả định cho tình huống n = 3.
HISTORY = [dict(job=f'V{i}', person=NEW, kind=i, start=i*2, end=i*2+1,
                estimate=e, hours=h, late=int(h>8))
           for i, (e,h) in enumerate([(4,5),(6,9),(5,6)])]


def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))


def frame_for(n, data, predict, prior):
    """Giữ toàn bộ cặp gốc. E là trung vị dự báo gốc do ví dụ thiếu dự toán."""
    rows = []
    personal = geometric_mean([r['hours']/r['estimate'] for r in HISTORY[:n]]) if n else 1.
    for i, job in enumerate(data['jobs']):
        e = median([r['pred_hours'] for r in job['pairs'].values() if r['pred_hours']])
        base = dict(batch=27, job=job['job'], project=job['project'], kind=i,
                    estimate=e, phase=1+i%3, days=1, complexity=i+1, subtasks=1,
                    load=0., backlog=0, change=0, lost=0, skill=.75, member=1)
        for person in data['people']:
            j = person['person']
            ok = set(job['required']).issubset(person['skills'])
            cap = person['capacity']
            common = dict(base, person=j, eligible=int(ok), capacity=cap, true_cap=cap)
            if j == NEW:
                row = dict(common, level=1, block='K1', rg=prior, rj=personal,
                           **history(HISTORY[:n], NEW, i, 8))
            else:
                # Trong tệp gốc, new là cờ hiển thị không kèm số việc.
                old = job['pairs'][j]
                assert ok == (old['pred_hours'] is not None)
                row = dict(common, level=1, block='K1', rg=1., rj=1., done=10,
                           experience=10, ratio=1., ontime=.5, last_end=None,
                           p50=old['pred_hours'], rank=old['rank'], prob=old['pred_late'])
            rows.append(row)
    df = pd.DataFrame(rows)
    sel = df.person.eq(NEW)
    pred = predict(df[sel])
    for key in ('p50','prob','rank'):
        df.loc[sel, key] = pred[key]
    # Không có giờ thực. Chỉ công bố dự báo và điểm dự kiến.
    df['raw'] = df['slow'] = df['ridge'] = df.p50.fillna(0.)
    return df


def run_api(df, data, kl, k):
    """Giữ phan_cong làm cổng lọc. Đổi S4 mặc định sang CL8+ với dự báo NC5."""
    per_pair = {(r.job,r.person):r for r in df.itertuples() if r.eligible}
    result = {}

    def route(rows, strategy, seed):
        assert (strategy, seed) == ('S4',42)
        by_pair = {(r.job,r.person):r for r in rows}
        assert set(by_pair) == set(per_pair)
        effective = df.copy()
        for i, r in df.iterrows():
            if r.eligible:
                rec = by_pair[r.job,r.person]
                effective.loc[i,['p50','prob','capacity']] = [rec.pred_hours,rec.pred_late,rec.capacity]
        from .nsm import solve
        metrics, selected, pairs, _ = solve(effective, {NEW}, 'CL8+', kl, k)
        coef = {(r['job'],r['person']):r for r in pairs}
        choices = {}
        for job, j in selected.items():
            if j is not None:
                row = coef[job,j]
                choices[job] = SimpleNamespace(person=j, job=job, capacity=row['cap'],
                                               pred_hours=row['h'], pred_late=row['prob'])
        result.update(metrics=metrics, selected=selected, coef=coef)
        return choices,'CL8+',0,0

    def predict_hours(job, person):
        return per_pair[job['job'],person['person']].p50

    def predict_risk(job, person):
        return per_pair[job['job'],person['person']].prob

    with patch.object(pctu, 'du_bao_gio', predict_hours), \
         patch.object(pctu, 'du_bao_tre', predict_risk), \
         patch.object(pctu, 'solve', route):
        plan = pctu.phan_cong(data['jobs'],data['people'],data['config'])
    assert all(row['person'] == result['selected'].get(row['job']) for row in plan)
    return plan, result['coef'], result['metrics']


def main():
    data = read(ROOT / 'thuc_nghiem/VD-MINH-HOA/dau_vao.json')
    data['people'].append(PERSON)
    k = int(read(OUT/'k.json')['k'])
    d = pd.read_csv(ROOT/'thuc_nghiem/EXP-22/A00/lich_su.csv.gz')
    prior, used, count = groups(d[d.split.eq('train')], 'K1', 1)
    predict = model(d)
    report = dict(label='VD-NGUOI-MOI', source='VD-MINH-HOA', person=PERSON,
                  history=HISTORY, k=k, r_g=prior, group=used, group_rows=count,
                  notes=['Giữ dự báo của Mai, Nam và Lan như ví dụ gốc. Coi cả ba đã ổn định vì cờ new cũ không mang số việc.',
                         'M04 chỉ làm web. Ba việc quá khứ là giả định. Không có quan sát giờ thật của đợt ví dụ.',
                         'E là trung vị dự báo gốc. Độ khó 1–4 theo thứ tự việc, hạn 1 ngày, kỹ năng 0,75, không có việc tồn.',
                         'phan_cong lọc tư cách. Bộ chuyển dùng dự báo A00 và CL8+ thay cho S4 mặc định.',
                         'c = giờ dự báo + 8 × xác suất trễ. Điểm tổng gồm cả tải đỉnh và tiền phạt.'],
                  forecast=[], schedules=[], totals=[])
    for n in (0,3):
        df = frame_for(n, data, predict, prior)
        methods = {kl:run_api(df,data,kl,k) for kl in ('KL0','KL1','KL3','KL4')}
        for r in df[(df.person==NEW)&df.eligible.eq(1)].itertuples():
            hrs = {kl:methods[kl][1][r.job,NEW]['h'] for kl in ('KL0','KL1','KL3')}
            assert isclose(hrs['KL0'],r.p50) and isclose(hrs['KL1'],r.estimate)
            z = n/(n+k)
            assert isclose(hrs['KL3'],r.estimate*(z*r.rj+(1-z)*prior),abs_tol=.00051)
            report['forecast'].append(dict(n=n,job=r.job,E=r.estimate,**hrs))
        for kl in ('KL0','KL4'):
            plan, pairs, m = methods[kl]
            loads = {}
            missing = 0
            cost = hours = 0.
            for assignment in plan:
                name, person = assignment['job'], assignment['person']
                row = dict(n=n,kl=kl,job=name,person=person or 'Chưa giao')
                if person is not None:
                    x = pairs[name,person]
                    c = x['h'] + 8*x['prob']
                    row.update(h=x['h'], c=c)
                    cost += c
                    hours += x['h']
                    loads[person] = loads.get(person,0.) + x['h']/x['cap']
                    assert loads[person] <= 1.000001
                else:
                    row.update(h=None,c=None)
                    missing += 1
                report['schedules'].append(row)
            peak = max(loads.values(),default=0.)
            score = cost + 10*peak + m['P']*missing + (20 if kl=='KL4' and NEW not in loads else 0)
            assert isclose(score, m['objective'], abs_tol=.00001)
            report['totals'].append(dict(n=n,kl=kl,h=hours,objective=score))
    for key,short in [('forecast','du_bao'),('schedules','lich'),('totals','tong')]:
        pd.DataFrame(report[key]).to_csv(OUT/f'vd_{short}_hien_thi.csv',
            index=False,sep=';',decimal=',',float_format='%.3f',encoding='utf-8-sig')
    (OUT/'vd_nguoi_moi.json').write_text(json.dumps(report,indent=2,ensure_ascii=False,
               allow_nan=False,default=lambda x:x.item())+'\n',encoding='utf-8')


if __name__ == '__main__':
    with threadpool_limits(limits=1):
        main()


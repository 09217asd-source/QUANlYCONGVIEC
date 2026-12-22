"""A2. Từ gốc nghiên cứu: py -3.11 -m kiem_chung.bang_v3"""
from pathlib import Path
import numpy as np
import pandas as pd

OUT=Path('so_lieu/bang/v3')
OLD=OUT.parent/'v2'
TMP=Path('kiem_chung/_tam/v3')
ROOT=Path('thuc_nghiem')
KEY=['strategy','batch','seed']
NAMES={1:'Mô phỏng A',2:'Mô phỏng B'}
def emit(k,table):
    data=pd.DataFrame(table)
    assert not data.astype(str).apply(lambda x:x.str.contains(r'\bS[1-5]\b')).any().any()
    OUT.mkdir(exist_ok=True,parents=True)
    data.to_csv(OUT/f'BANG-{k:02}.csv',index=False)
    data.to_csv(OUT/f'BANG-{k:02}_hien_thi.csv',index=False,encoding='utf-8-sig',float_format='%.3f',decimal=',')
    print('CHỐT',k,len(data))
def eq(x,y):
    np.testing.assert_allclose(x,y,rtol=1e-9,atol=1e-9)

def validate(plan,m,v):
    assert set(plan.seed)==set(range(42,47)) and set(plan.batch)==set(range(27,53))
    assert not plan.duplicated(KEY+['job']).any() and plan.groupby(KEY).size().eq(24).all()
    assert m.index.is_unique and m.index.equals(plan.groupby(KEY).size().index)
    pick=plan[plan.person!='NONE']
    pairs=pd.read_csv(f'du_lieu/tap_S/S{v}_pairs.csv')
    j=pick.drop(columns="eligible",errors="ignore").merge(pairs,on=['batch','job','person'],validate='many_to_one')
    assert len(j)==len(pick) and j.eligible.eq(1).all()
    for k in ['capacity','hours','late']:eq(j[k+'_x'],j[k+'_y'])
    loads=pick.groupby(KEY+['person'])
    cap=loads.capacity.first()
    assert (loads.pred_hours.sum()<=cap+1e-6).all()
    frac=loads.hours.sum()/cap
    eq(frac.groupby(level=KEY).max(),m.max_load)
    eq((frac>1).groupby(level=KEY).sum(),m.overloaded)
    eq(24-pick.groupby(KEY).size(),m.unassigned)
    for k in ['hours','late']:eq(pick.groupby(KEY)[k].sum(),m[k])
    h=m.hours+8*m.late
    obj=h+10*m.max_load+10000*m.unassigned
    eq(obj,m.objective)
    eq(100*(obj/obj.loc['S5'].reindex(obj.index.droplevel(0)).values-1),m.gap)
    assert m.gap.min()>-1e-6 and (h.loc['S5']>0).all()
    # Giữ nguyên lịch CL5, chấm lại cả hai lịch không phạt tải hoặc bỏ việc.
    m['gap_gio_tre']=100*(h/h.loc['S5'].reindex(h.index.droplevel(0)).values-1)
    return m

def ap(y,p):
    order=np.argsort(-p)
    y=y[order];p=p[order]
    ends=np.flatnonzero(np.r_[p[1:]!=p[:-1],True])
    hits=np.cumsum(y)[ends]
    return np.diff(np.r_[0,hits])@(hits/(ends+1))/y.sum()

def initial():
    schedule=[]; late=[]; benefit=[]
    for v,name in NAMES.items():
        key=f'S{v}'
        d=pd.read_csv(ROOT/f'EXP-{2 if v==1 else 10:02}/du_doan.csv').groupby('job').first()
        assert len(d)==192
        y=d.y_true.to_numpy();p=d.B1.to_numpy()
        true=pd.read_csv(f'du_lieu/tap_S/{key}.csv').set_index('job').loc[d.index]
        eq((true.hours+true.load>8*true.days).astype(int),y)
        correct=int(((true.estimate+true.load>8*true.days)==y).sum())
        ix=np.random.default_rng(42).integers(0,len(d),(1000,len(d)))
        q=y.mean(); qb=y[ix].mean(1); loss=(y-p)**2
        prev=pd.read_csv(OLD/'BANG-03.csv')
        for metric,b,x,boot in [('AP',q,ap(y,p),[ap(y[j],p[j]) for j in ix]-qb),
                                ('Brier',np.mean((y-q)**2),loss.mean(),loss[ix].mean(1)-qb*(1-qb))]:
            r=prev[(prev.tap==key)&(prev.chi_so==metric)].iloc[0].to_dict()
            lo,hi=np.quantile(boot,[.025,.975])
            eq([r[k] for k in ['gia_tri_moc','gia_tri','chenh','ci_duoi','ci_tren','ty_le','so_tre','dung_quy_tac']],
               [b,x,x-b,lo,hi,q,y.sum(),correct])
            late.append(dict(r,tap=name))
        folder=ROOT/f'EXP-0{v+4}'
        plan=pd.read_csv(folder/'du_doan.csv')
        m=validate(plan,pd.read_csv(folder/'per_batch.csv').set_index(KEY).sort_index(),v)
        exported=pd.read_csv(ROOT/'EXP-19/gap.csv').query('variant==@v').set_index(KEY).sort_index()
        assert m.index.equals(exported.index)
        eq(m.gap,exported.gap)
        eq(m.gap_gio_tre,exported.gap_hours_late)
        for i in range(1,6):
            a=m.loc[f'S{i}']
            assert len(a)==130
            schedule.append(dict(tap=name,cl=f'CL{i}',n=26,**a[['hours','late','overloaded','unassigned','max_load','gap','gap_gio_tre']].mean().to_dict()))
        old=m.loc['S3']
        counts=(old[['unassigned','overloaded']].groupby('batch').max()>0).sum()
        candidates=pd.read_csv(folder/'pairs.csv').query('eligible==1')
        idx=['batch','seed','job']
        top=candidates.sort_values('rank',ascending=False,kind='stable').drop_duplicates(idx).set_index(idx).sort_index()
        a,b=[plan[plan.strategy==s].set_index(idx).sort_index() for s in ['S3','S4']]
        assert b.person.ne('NONE').all()
        changed=100*b.person.ne(top.person).mean()
        work=a.groupby(['batch','seed','person'])
        overloaded=work.hours.transform('sum')>a.capacity
        omitted=a.person.eq('NONE')
        diff=(a.hours-b.hours)/130
        values=[*counts,changed,diff[~omitted&~overloaded].sum(),diff[~omitted&overloaded].sum(),diff[omitted].sum(),diff.sum()]
        prev=pd.read_csv(OLD/'BANG-13.csv')
        row=prev[prev.tap==key].iloc[0]
        eq(row.iloc[3:10].to_numpy(dtype=float),values)
        benefit.append(dict(row.to_dict(),tap=name))
    emit(3,late)
    emit(4,schedule)
    emit(13,benefit)

def scale():
    import json
    for filename in ('rung.json','quy_mo.csv','gap.csv'):
        assert (ROOT/'EXP-19'/filename).read_bytes()==(TMP/'EXP-19'/filename).read_bytes()
    demo=json.loads((ROOT/'EXP-19/rung.json').read_text('utf8'))
    assert len(set(demo['trees']))==3 and np.mean(demo['trees'])==demo['forecast']
    exported=pd.read_csv(ROOT/'EXP-19/quy_mo.csv')
    assert len(exported)==90
    results=[]
    for v,name in NAMES.items():
        folder=ROOT/f'EXP-0{6+v}'
        d=pd.read_csv(folder/'du_doan.csv')
        idx=['scenario','seed']
        runs=d[(d.strategy=='S4')&d.scenario.str.startswith('N')].groupby(idx)
        assert (runs[['seconds','status','mip_gap']].nunique(dropna=False)==1).all().all()
        one=runs.first()
        check=exported.query('variant==@v').set_index(idx).sort_index()
        assert one.index.equals(check.index)
        eq(one.seconds,check.seconds)
        eq(one.mip_gap,check.mip_gap)
        eq(100*one.mip_gap,check.mip_gap_pct)
        assert (one.status==check.status).all()
        pb=pd.read_csv(folder/'per_batch.csv').query('strategy=="S4"').set_index(idx).loc[one.index]
        for k in ['hours','late','unassigned','seconds']:eq(pb[k],check[k])
        for n in (20,60,120):
            for k in (50,200,500):
                a=check.loc[f'N{n}_K{k}']
                assert len(a)==5 and a.status.eq('limit').all() and a.mip_gap.notna().all()
                results.append(dict(tap=name,nguoi=n,viec=k,n=len(a),giay=a.seconds.mean(),so_lan_limit=int(a.status.eq('limit').sum()),so_lan_fallback=int(a.status.eq('fallback').sum()),mip_gap_tb_pct=a.mip_gap_pct.mean(),mip_gap_max_pct=a.mip_gap_pct.max(),ghi_chu='CL4, 1 nút và 60 giây',giay_tu_60=int(a.seconds.ge(60).sum()),gio=a.hours.mean(),tre=a.late.mean(),chua_giao=a.unassigned.mean()))
    emit(6,results)

def compare():
    ans=[]
    for v,name in NAMES.items():
        model='Ridge' if v==1 else 'P50'
        sub=f'EXP-{16+v}'
        for fname in ['du_doan.csv','theo_dot.csv']:
            d,e=[pd.read_csv(root/sub/fname).drop(columns=['seconds'],errors='ignore') for root in (ROOT,TMP)]
            pd.testing.assert_frame_equal(d,e,check_exact=True)
        p=pd.read_csv(ROOT/sub/'du_doan.csv')
        m=validate(p,pd.read_csv(ROOT/sub/'theo_dot.csv').set_index(KEY).sort_index(),v)
        eq(m.gap_gio_tre,m.gap_hours_late)
        assert p[p.strategy!='S3'].status.eq('optimal').all()
        original=ROOT/f'EXP-0{4+v}'
        pairs=pd.read_csv(original/'pairs.csv')
        j=p.query('person!="NONE"').merge(pairs,on=['job','person','seed','batch'],validate='many_to_one')
        assert len(j)==p.person.ne('NONE').sum()
        for k in ['pred_late','rank']:eq(j[k+'_x'],j[k+'_y'])
        ix=np.random.default_rng(42).integers(0,26,(1000,26))
        old=pd.read_csv(original/'per_batch.csv').set_index(KEY).sort_index().loc['S4']
        old['gap_gio_tre']=pd.read_csv(ROOT/'EXP-19/gap.csv').query('variant==@v and strategy=="S4"').set_index(['batch','seed']).gap_hours_late
        for baseline,base in [('Rừng CL4',old),(model+' CL3',m.loc['S3'])]:
            for k,unit in zip(['hours','late','overloaded','unassigned','max_load','gap','gap_gio_tre'],['giờ/đợt','việc/đợt','người/đợt','việc/đợt','tỷ số','điểm %','điểm %']):
                if baseline=='Rừng CL4' and k.startswith('gap'):continue # CL5 thay đổi khi thay dự báo giờ.
                a,b=[x.groupby('batch')[k].mean().to_numpy() for x in [base,m.loc['S4']]]
                sa,sb=[x[ix].mean(1) for x in (a,b)]
                lo,hi=np.quantile(sb-sa,[.025,.975])
                ans.append(dict(tap=name,chi_so=k,moc=baseline,mo_hinh=model+' CL4',n=26,gia_tri_moc=a.mean(),gia_tri=b.mean(),chenh=(b-a).mean(),ci_duoi=lo,ci_tren=hi,don_vi=unit,nhan='Không có cơ sở' if lo<=0<=hi else 'Có cơ sở',moc_lo=np.quantile(sa,.025),moc_hi=np.quantile(sa,.975),lo=np.quantile(sb,.025),hi=np.quantile(sb,.975)))
    emit(14,ans)
if __name__=='__main__':
    initial()
    scale()
    compare()


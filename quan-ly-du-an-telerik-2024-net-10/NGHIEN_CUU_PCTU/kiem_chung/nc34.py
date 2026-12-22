import numpy as np,pandas as pd,json
from pathlib import Path
from thong_ke import bootstrap,holm,wilcoxon_p
from xuat import Bang
from ve_hinh import *
from kiem_ro_ri import kiem_nhat_ky
unit={'hours':'giờ','late':'việc/đợt','overloaded':'người/đợt','max_load':'hệ số','sd_load':'hệ số','objective':'điểm','gap':'%','unassigned':'việc/đợt','seconds':'giây'}
def check(i):
    exp=f'EXP-{i:02}'
    data=Path('thuc_nghiem')/exp
    kc=Path('kiem_chung')/exp.replace('EXP','KC')
    kc.mkdir(exist_ok=True)
    kiem_nhat_ky(exp)
    nc=3 if i<7 else 4
    d=pd.read_csv(data/'du_doan.csv')
    pairs=pd.read_csv(data/'pairs.csv')
    assert sorted(d.seed.unique())==[42,43,44,45,46]
    keys=['scenario','batch','seed']
    groups=keys+['strategy']
    assert not d.duplicated(groups+['job']).any()
    assert (d.reason.str.len()>0).all()
    jobs=pairs.groupby(keys).job.nunique()
    assert (d.groupby(groups).job.nunique()==jobs.reindex(d.groupby(groups).size().index)).all()
    chosen=d[d.person!='NONE']
    fields=['hours','late','pred_hours','pred_late','member','eligible','capacity','project','level']
    refs=chosen.merge(pairs,on=keys+['job','person'],validate='many_to_one',suffixes=('','_pair'))
    assert len(refs)==len(chosen) and refs.member.eq(1).all() and refs.eligible.eq(1).all()
    for f in fields:assert np.allclose(refs[f],refs[f+'_pair'])
    cap=pairs.groupby(keys+['person']).capacity.first().reset_index()
    loads=d[groups].drop_duplicates().merge(cap,on=keys)
    loads=loads.merge(chosen.groupby(groups+['person'])[['hours','pred_hours']].sum().reset_index(),on=groups+['person'],how='left').fillna(0)
    assert (loads.pred_hours<=loads.capacity+1e-5).all()
    loads['load']=loads.hours/loads.capacity
    loads['over']=loads.load>1
    t=loads.groupby(groups).agg(max_load=('load','max'),overloaded=('over','sum'))
    t['sd_load']=loads.groupby(groups).load.std(ddof=0)
    t['hours']=chosen.groupby(groups).hours.sum()
    t['late']=chosen.groupby(groups).late.sum()
    t['unassigned']=d.person.eq('NONE').groupby([d[f] for f in groups]).sum()
    params=d.groupby(groups).first()
    t['seconds']=params.seconds
    t['objective']=t.hours+t.late*params.lam*params.H_tre+t.max_load*params.mu+t.unassigned*params.penalty
    assert np.allclose(t.objective,params.objective)
    if nc==3:
        assert d.loc[d.strategy.eq('S5'),'status'].eq('optimal').all()
        assert t.index.get_level_values('batch').nunique()==26
        oracle=t.xs('S5',level='strategy').objective.reindex(t.index)
        t['gap']=100*(t.objective/oracle-1)
        assert (t.gap>=-1e-5).all()
    orig=pd.read_csv(data/'per_batch.csv').set_index(groups).sort_index()
    assert orig.index.equals(t.index)
    for f in t:assert np.allclose(t[f],orig[f],atol=1e-6),f
    metrics=json.loads((data/'chi_so.json').read_text('utf-8-sig'))['metrics']
    for (case,s),part in t.groupby(level=['scenario','strategy']):
        for k in t:
            gold=metrics[s if nc==3 else case+'_'+s][k]
            assert abs(part[k].mean()-gold['mean'])<1e-6
            assert abs(part[k].std()-gold['std'])<1e-6
    t['status']=params.status
    t['mip_gap']=params.mip_gap
    t.to_csv(kc/'tinh_lai.csv')
    print(exp,len(t),t.status.value_counts().to_dict())
    return t.reset_index()
def run(nc):
    b=Bang(4 if nc==3 else 5)
    scale=Bang(6)
    fig,axs=plt.subplots(1,2,figsize=(8.3,3.6),layout='constrained')
    fig2,axx=plt.subplots(1,2,figsize=(8.3,3.6),layout='constrained')
    for idx in [0,1]:
        tap=f'S{idx+1}'
        tab=check((5 if nc==3 else 7)+idx)
        ax=axs[idx]; ax.set_title(tap)
        for (case,s),part in tab.groupby(['scenario','strategy']):
            target=scale if case.startswith('N') else b
            group='chinh' if nc==3 else case
            p=part.groupby('batch').mean(numeric_only=True) if nc==3 else part
            keys=[k for k in unit if k in p]
            draws=bootstrap(p[keys].values,lambda x:x.mean(0))
            for j,f in enumerate(keys):
                target.them(tap,group,s,f,p[f].mean(),unit[f],len(p),draws[:,j])
            for status in ['optimal','limit','fallback','greedy']:
                target.them(tap,group,s,'n_'+status,int((part.status==status).sum()),'lần',len(part))
            if s in ('S4','S5'):target.them(tap,group,s,'mip_gap_max',part.mip_gap.max(),'hệ số',len(part))
        if nc==3:
            t=tab.groupby(['batch','strategy']).mean(numeric_only=True)
            piv=t.max_load.unstack('strategy')
            ax.boxplot(piv.values,tick_labels=piv.columns)
            ax.set_ylabel('Hệ số tải lớn nhất')
            for field in ['hours','late','overloaded','objective','max_load','sd_load','unassigned','gap']:
                mat=t[field].unstack('strategy')
                ps=[]
                for s in ['S1','S2','S3']:
                    diff=(mat.S4-mat[s]).values
                    b.them(tap,'chenh_lech','S4-'+s,field,diff.mean(),unit[field],len(diff),bootstrap(diff))
                    ps.append(wilcoxon_p(mat.S4,mat[s]))
                    b.them(tap,'kiem_dinh','S4-'+s,field+'_p',ps[-1],'p',len(diff))
                    b.them(tap,'thang','S4-'+s,field,int((diff<0).sum()),'đợt',len(diff))
                for s,adj in zip(['S1','S2','S3'],holm(ps)):
                    b.them(tap,'kiem_dinh','S4-'+s,field+'_holm',adj,'p',26)
        else:
            p=tab[tab.scenario.str.startswith('L')].copy()
            p[['lambda','mu']]=p.scenario.str.extract('L([0-9.]+)_M([0-9]+)').astype(float)
            arr=p.groupby(["lambda","mu"])[["hours","max_load"]].mean().reset_index()
            for m,d in arr.groupby("mu"):
                ax.plot(d.hours,d.max_load,marker="o",label=f"μ={m:g}")
                for _,r in d.iterrows():
                    ax.annotate(f"{r['lambda']:g}",(r.hours,r.max_load),xytext=(3,4),textcoords="offset points",fontsize=7)
            ax.set(xlabel="Giờ thực",ylabel="Hệ số tải lớn nhất")
            ax.legend(fontsize=7)
            ax.grid(alpha=.25)
            a=axx[idx]
            a.set_title(tap)
            q=tab[tab.scenario.str.startswith('N')].copy()
            q[['N','K']]=q.scenario.str.extract('N([0-9]+)_K([0-9]+)').astype(int)
            for (s,n),p in q.groupby(['strategy','N']):
                z=p.groupby('K').seconds.mean()
                a.plot(z.index,z.values,label=f'{s} · {n}',ls='-' if s=='S4' else '--',marker='o',c={20:'#007467',60:'#864891',120:'#be5500'}[n])
            a.set(xlabel='Số việc',ylabel='Giây (thang log)',yscale='log')
            a.legend(fontsize=7,ncol=2)
    b.xuat()
    if nc==3:
        fig.suptitle('Phân bố hệ số tải lớn nhất theo chiến lược · 26 đợt')
        hinh(4,fig);plt.close(fig2)
    else:
        scale.xuat()
        fig.suptitle('Giờ và tải khi đổi μ · Nhãn điểm là λ · Tuần 27')
        fig2.suptitle('Thời gian giải theo chiến lược và số người')
        hinh(5,fig);hinh(6,fig2)
if __name__=='__main__':
 import sys
 run(int(sys.argv[1]))



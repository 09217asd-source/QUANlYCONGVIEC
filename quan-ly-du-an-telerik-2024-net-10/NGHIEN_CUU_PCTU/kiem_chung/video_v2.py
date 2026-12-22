"""From NGHIEN_CUU_PCTU run py -3.11 -m kiem_chung.video_v2"""
from pathlib import Path
import pandas as pd,numpy as np
from sklearn.metrics import average_precision_score
from nguon_mo.cong_suc import sip
from threadpoolctl import threadpool_limits
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
out=Path('so_lieu/bang/v2')
out.mkdir(parents=True,exist_ok=True)
base=Path('thuc_nghiem')
tmp=Path('kiem_chung/_tam/v2')
def emit(k,rows):
    df=pd.DataFrame(rows)
    df.to_csv(out/f'BANG-{k:02}.csv',index=False)
    df.to_csv(out/f'BANG-{k:02}_hien_thi.csv',index=False,decimal=',',float_format='%.3f',encoding='utf-8-sig')
def bounds(z):return np.quantile(z,[.025,.975])
def row(v,metric,baseline,model,n,b,x,bs,xs,unit,level=None):
    lo,hi=bounds(xs-bs)
    return dict(tap=v,chi_so=metric,moc=baseline,mo_hinh=model,n=n,gia_tri_moc=b,gia_tri=x,chenh=x-b,ci_duoi=lo,ci_tren=hi,don_vi=unit,nhan=level or ('Không có cơ sở' if lo<=0<=hi else 'Có cơ sở'),moc_lo=bounds(bs)[0],moc_hi=bounds(bs)[1],lo=bounds(xs)[0],hi=bounds(xs)[1])
def metrics():
    hours=[];late=[];schedule=[];breakdown=[]
    fig,axes=plt.subplots(2,1,figsize=(10,7),sharex=True,layout='constrained')
    for v in [1,2]:
        name=f'S{v}'
        def read(i,file='du_doan.csv'):return pd.read_csv(base/f'EXP-{i:02}'/file)
        nc1=read(1 if v==1 else 9)
        nc2=read(2 if v==1 else 10)
        a=nc1.groupby('job').first()
        n=len(a)
        assert n==192
        ix=np.random.default_rng(42).integers(0,n,(1000,n))
        b=abs(a.B1-a.y_true).to_numpy()
        for m in ['B2','M3']:
            x=abs(nc1[m]-nc1.y_true).groupby(nc1.job).mean().to_numpy()
            hours.append(row(name,'MAE','B1',m,n,b.mean(),x.mean(),b[ix].mean(1),x[ix].mean(1),'giờ'))
        c=nc2.groupby('job').first()
        assert nc2.groupby('job').B1.std().max()<1e-10
        y=c.y_true.to_numpy()
        p=c.B1.to_numpy()
        true=pd.read_csv(f'du_lieu/tap_S/{name}.csv').set_index('job').loc[c.index]
        assert np.array_equal(y,(true.load+true.hours>8*true.days).astype(int))
        basic=(true.estimate+true.load>8*true.days).astype(int)
        prior=y.mean()
        brier=(p-y)**2
        boot=y[ix].mean(1)
        ap=np.array([average_precision_score(y[i],p[i]) for i in ix])
        for stat,b0,x0,b1,x1 in [('Brier',prior*(1-prior),brier.mean(),boot*(1-boot),brier[ix].mean(1)),('AP',prior,average_precision_score(y,p),boot,ap)]:
            late.append(dict(**row(name,stat,'Tỷ lệ nền','Logistic',n,b0,x0,b1,x1,'hệ số'),ty_le=prior,so_tre=int(y.sum()),dung_quy_tac=int((basic==y).sum())))
        schedule0=read(4+v,'per_batch.csv')
        s=schedule0.groupby(['strategy','batch']).mean(numeric_only=True)
        verified=pd.read_csv('so_lieu/bang/BANG-04.csv')
        for key in ['hours','late','overloaded','unassigned','max_load','gap']:
            known=verified.loc[(verified.tap==name)&(verified.chi_so==key)&verified.nhom.isin(['chinh','chenh_lech'])].set_index('mo_hinh')
            vals=[s.loc[m,key].mean() for m in ['S3','S4','S5']]
            assert np.allclose(vals,known.loc[['S3','S4','S5'],'gia_tri'])
            ref=known.loc['S4-S3']
            assert np.isclose(vals[1]-vals[0],ref.gia_tri)
            schedule.append(dict(tap=name,chi_so=key,n=26,lan_luot=vals[0],pctu=vals[1],biet_truoc=vals[2],chenh=ref.gia_tri,ci_duoi=ref.ci_duoi,ci_tren=ref.ci_tren,don_vi=ref.don_vi,nhan='Không có cơ sở' if ref.ci_duoi<=0<=ref.ci_tren else 'Có cơ sở'))
        d=read(4+v)
        pairs=read(4+v,'pairs.csv')
        kj=['batch','seed','job']
        kp=['batch','seed','person']
        eligible=pairs[pairs.eligible==1]
        first=eligible.loc[eligible.groupby(kj)['rank'].idxmax()].set_index(kj)
        old=d[d.strategy=='S3'].set_index(kj).sort_index()
        new=d[d.strategy=='S4'].set_index(kj).sort_index()
        assert len(new)==3120 and (new.person!='NONE').all()
        first=first.loc[new.index]
        load=old[old.person!='NONE'].groupby(kp).hours.sum()
        old_over=load.gt(old[old.person!='NONE'].groupby(kp).capacity.first())
        mask=old.reset_index().set_index(kp).index.map(old_over).fillna(False).to_numpy(dtype=bool)
        delta=(old.hours-new.hours).to_numpy()
        shared=(old.person!='NONE').to_numpy()
        def contribution(selected):return delta[selected].sum()/130
        assert np.isclose(contribution(shared&mask)+contribution(shared&~mask)+contribution(~shared),delta.sum()/130)
        rec=dict(tap=name,n=26,seeds=5,thieu_dot=int((s.loc['S3','unassigned']>0).sum()),qua_dot=int((s.loc['S3','overloaded']>0).sum()),doi_nguoi_pct=100*(new.person!=first.person).mean(),gio_doi_nguoi_binh_thuong=contribution(shared&~mask),gio_doi_nguoi_qua_tai=contribution(shared&mask),gio_viec_moi=contribution(~shared),gio_giam=delta.sum()/130,don_vi='đợt, %, giờ/đợt')
        breakdown.append(rec)
        ax=axes[v-1]
        caps=pairs.groupby(kp).capacity.first()
        for method,plan,shift,color,lab in [('S3',old,-.17,'#245788','Giao lần lượt'),('S4',new,.17,'#087a70','PCTU')]:
            loads=plan[plan.person!='NONE'].groupby(kp).hours.sum().reindex(caps.index,fill_value=0)/caps
            frame=loads.groupby(['batch','person']).mean().unstack()
            assert frame.shape==(26,12)
            box=ax.boxplot(frame.values,positions=np.arange(12)+shift,widths=.30,patch_artist=True,boxprops=dict(facecolor=color),medianprops=dict(color='white'),manage_ticks=False)
            ax.plot([],[],color=color,lw=8,label=lab)
        ax.axhline(1,linestyle='--',color='#a34422')
        ax.set_ylabel('Giờ thực / giờ trống')
        ax.set_title('Mô phỏng '+('A · ổn định' if v==1 else 'B · biến động'),loc='left')
        ax.set_xticks(np.arange(12),frame.columns)
        ax.legend(ncol=2,loc='upper right')
    axes[1].set_xlabel('Mã người giả định · 26 tuần, mỗi tuần lấy trung bình năm lần chạy')
    (out/'HINH-04.png').parent.mkdir(exist_ok=True)
    fig.savefig('so_lieu/hinh/HINH-04_v2.png',dpi=200)
    emit(3,late);emit(4,schedule);emit(13,breakdown);emit(2,hours)
    print('OK',flush=True)
    valid,_=sip.dataset()
    valid=valid[valid.EstimateOn<valid.StartedOn]
    tr,te=valid[valid.CompletedOn<sip.CUTOFF],valid[valid.EstimateOn>=sip.CUTOFF]
    labs,names=pd.factorize(te.ProjectCode,sort=True)
    k=len(names)
    weights=np.random.default_rng(42).multinomial(k,np.repeat(1/k,k),size=10000)
    def boot(e):return (weights@np.bincount(labs,weights=e))/(weights@np.bincount(labs))
    b=abs(te.HoursEstimate-te.HoursActual).to_numpy()
    for m,cols in [('estimate',['log_est']),('estimate_category_project',['log_est','Category','SubCategory','ProjectCode'])]:
        x=abs(sip.predict(tr,te,cols)-te.HoursActual.to_numpy())
        hours.append(row('SiP','MAE','Dự toán gốc',m,len(te),b.mean(),x.mean(),boot(b),boot(x),'giờ'))
    emit(2,hours)
if __name__=='__main__':
    with threadpool_limits(limits=1):metrics()


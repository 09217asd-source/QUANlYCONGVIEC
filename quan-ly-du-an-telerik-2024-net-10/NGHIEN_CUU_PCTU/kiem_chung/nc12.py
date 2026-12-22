from pathlib import Path
import numpy as np,pandas as pd,json
from thong_ke import *
from ve_hinh import *
from xuat import Bang
from tinh_lai_chi_so import check_nc12
from kiem_ro_ri import kiem_nhat_ky
from du_lieu import load
def run(nc):
 b=Bang(nc+1)
 fig,axs=plt.subplots(1,2,figsize=(8.1,3.8),layout='constrained',sharey=True)
 f2,a2=plt.subplots(1,2,figsize=(8.1,3.8),layout='constrained',sharey=True)
 for i,(tap,exp) in enumerate(zip(['S1','S2'],['EXP-0'+str(nc),f'EXP-{8+nc:02}'])):
    path=Path('thuc_nghiem')/exp
    kc=Path('kiem_chung')/exp.replace('EXP','KC')
    assert json.loads((kc/'tai_lap.json').read_text('utf8'))['failed']==[]
    kiem_nhat_ky(exp)
    d,stats=check_nc12(exp,nc)
    df=load(tap)
    test=df[df.split=='test'].set_index('job')
    assert set(test.index)==set(d.job)
    test=test.loc[d[d.seed==42].job]
    y=test['hours' if nc==1 else 'late'].values
    for seed,g in d.groupby('seed'):
        assert np.allclose(g.y_true.values,y) and list(g.job)==list(test.index)
    n=len(y)
    models=(['B0','B1','B2','M1','M2','M3'] if nc==1 else ['B0','B1','M1','M2'])
    labels=models if nc==1 else list(stats.model.unique())
    scores=np.array([d[m].to_numpy().reshape(5,-1) for m in labels])
    v=np.abs(scores-y) if nc==1 else scores
    draws=np.random.default_rng(42).integers(n,size=(1000,n))
    if nc==1:
        vals=v.mean(axis=1)[:,draws].mean(axis=2)
        metric='mae'
    else:
        vals=np.mean([bootstrap_auc(y,scores[:,s])[:,:,1] for s in range(5)],axis=0).T
        metric='pr_auc'
    values={}
    for (m,key),grp in stats.groupby(['model','metric']):
        unit={'mae':'giờ','rmse':'giờ'}.get(key,'hệ số')
        ci=np.percentile(vals[labels.index(m)],[2.5,97.5]) if key==metric else (np.nan,np.nan)
        b.them(tap,'chinh',m,key,grp.replica.mean(),unit,n,ci)
        b.them(tap,'sd_seed',m,key,grp.replica.std(),unit,5)
        if key==metric:values[m]=(grp.replica.mean(),ci)
    ax=axs[i];ax.set_title(tap)
    for j,m in enumerate(models):
        value,(lo,hi)=values[m]
        ax.bar(m,value,color=mau[m],width=.65)
        ax.vlines(j,lo,hi,color='k');ax.hlines([lo,hi],j-.08,j+.08,color='k')
    ax.grid(axis='y',alpha=.25)
    if nc==1:
        pairs=[('M1','B1'),('M2','B1'),('M3','B1'),('M3','M2')]
        if i==0:ax.set_ylabel('MAE (giờ)')
    else:
        pairs=[('M1','B1'),('M2','B1'),('M2','M1')]
        if i==0:ax.set_ylabel('PR-AUC (AP)')
        ax=a2[i];ax.set_title(tap)
        ax.plot([0,1],[0,1],ls=':',c='0.4')
        for m in ['M2_raw','M2']:
            p=d[m].values
            z=pd.DataFrame({'mean':p,'frac':d.y_true}).groupby(np.minimum((10*p).astype(int),9)).mean()
            ax.plot(z['mean'],z.frac,'o-',color=('#8d5106' if m.endswith('raw') else mau['M2']),label='Trước' if m.endswith('raw') else 'Sau')
        ax.set(xlim=(0,1),ylim=(0,1),xlabel='Xác suất trễ dự báo')
        if i==0:ax.set_ylabel('Tỷ lệ trễ quan sát')
        ax.legend(loc='lower right')
    ps=[]
    for m,other in pairs:
        j,k=labels.index(m),labels.index(other)
        ci=np.percentile(vals[j]-vals[k],[2.5,97.5])
        dif=values[m][0]-values[other][0]
        b.them(tap,'so_sanh',m+'-'+other,metric,dif,'giờ' if nc==1 else 'hệ số',n,ci)
        if nc==1:p=wilcoxon_p(v[j].mean(0),v[k].mean(0))
        else:
            vote=lambda x:((d[x]>=d[x+'_threshold']).values.reshape(5,-1).sum(0)>=3)
            p=mcnemar_p(y,vote(m),vote(other))
        ps.append(p)
    for (m,other),raw,adj in zip(pairs,ps,holm(ps)):
        for name,val in [('p_raw',raw),('p_holm',adj)]:b.them(tap,'so_sanh',m+'-'+other,name,val,'p',n)
    for key in ['kind','block','level']:
        for group,idx in test.groupby(key).indices.items():
            for m in models:
                pred=scores[labels.index(m)][:,idx]
                x=np.abs(pred-y[idx]).mean() if nc==1 else ((pred-y[idx])**2).mean()
                b.them(tap,key+'_'+str(group),m,'mae' if nc==1 else 'brier',x,'giờ' if nc==1 else 'hệ số',len(idx))
    err=np.abs(scores[labels.index('M2')]-y).mean(axis=0)
    idx=np.argsort(-err)[:5]
    test.iloc[idx][['kind','complexity','estimate','load','hours','late']].assign(pred=scores[labels.index('M2')].mean(0)[idx],error=err[idx]).to_csv(kc/'nam_sai_so.csv')
 fig.suptitle(('Sai số giờ làm' if nc==1 else 'Khả năng xếp hạng rủi ro trễ')+' · KTC 95% theo việc')
 plt.close(fig)
 if nc==2:
    f2.suptitle('Hiệu chuẩn M2 · Gộp năm lần dự báo mỗi việc')
    hinh(2,f2)
 else:plt.close(f2)
 b.xuat()
if __name__=='__main__':
 for j in [1,2]:run(j)
 import bo_sung
 bo_sung.run()



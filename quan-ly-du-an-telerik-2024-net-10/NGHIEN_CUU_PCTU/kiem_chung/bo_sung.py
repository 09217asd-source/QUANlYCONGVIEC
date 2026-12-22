"""Bổ sung khoảng tin cậy và chẩn đoán theo nhóm."""
import pandas as pd,numpy as np
from xuat import Bang
from ve_hinh import *
from sklearn.metrics import precision_recall_curve
from du_lieu import load
def run():
 for nc,exps in [(1,[1,9]),(2,[2,10])]:
  b=Bang(1+nc)
  d0=pd.read_csv(f'so_lieu/bang/BANG-0{nc+1}.csv')
  fig,axs=plt.subplots(1,2,figsize=(8.8,3.6),layout='constrained',sharey=True)
  for i,exp in enumerate(exps):
    tap='S'+str(i+1)
    d=pd.read_csv(f'thuc_nghiem/EXP-{exp:02}/du_doan.csv',float_precision='round_trip')
    y=d.y_true.values.reshape(5,-1)[0]
    n=len(y)
    rng=np.random.default_rng(42)
    draw=rng.integers(n,size=(1000,n))
    w=np.stack([np.bincount(idx,minlength=n) for idx in draw]).astype(float)
    keys=d0.loc[(d0.tap==tap)&(d0.nhom=='chinh'),'mo_hinh'].unique()
    results={}
    ax=axs[i];ax.set_title(tap)
    for m in keys:
        p=d[m].values.reshape(5,-1)
        if nc==1:
            sq=w@((p-y)**2).T/n
            out={'rmse':np.sqrt(sq).mean(1),'mae':w@abs(p-y).mean(0)/n,'r2':(1-sq/np.var(y[draw],axis=1)[:,None]).mean(1)}
            if m=='M3':
                out['coverage']=w@((d.P10<=d.y_true)&(d.y_true<=d.P90)).values.reshape(5,-1).mean(0)/n
        else:
            out={'brier':w@((p-y)**2).mean(0)/n}
            bpred=(d[m]>=d[m+'_threshold']).values.reshape(5,-1)
            den=w@(bpred+y).T
            out['f1']=np.divide(2*w@(bpred*y).T,den,out=np.zeros_like(den),where=den>0).mean(1)
            out['ece']=np.mean([np.abs(w@((y-z)[:,None]*(np.minimum((10*z).astype(int),9)[:,None]==np.arange(10)))).sum(1)/n for z in p],axis=0)
            pr=[];roc=[]
            for z in p:
                ix=np.argsort(-z,kind='stable')
                g=np.r_[np.flatnonzero(np.diff(z[ix])),n-1]
                tp=np.cumsum(w[:,ix]*y[ix],axis=1)[:,g]
                fp=np.cumsum(w[:,ix],axis=1)[:,g]-tp
                zero=np.zeros((len(w),1))
                prec=np.divide(tp,tp+fp,out=np.zeros_like(tp),where=tp+fp>0)
                pr.append((np.diff(tp,axis=1,prepend=zero)*prec).sum(1)/tp[:,-1])
                roc.append((np.diff(fp,axis=1,prepend=zero)*(tp+np.c_[zero,tp[:,:-1]])).sum(1)/(2*tp[:,-1]*fp[:,-1]))
            out.update(roc_auc=np.mean(roc,axis=0),pr_auc=np.mean(pr,axis=0))
            if not m.endswith('_raw'):
                prec,rec,_=precision_recall_curve(y,p[0])
                ax.step(rec,prec,where='post',label=m,c=mau[m])
        results[m]=out
        for metric,v in out.items():
            mask=(d0.tap==tap)&(d0.nhom=='chinh')&(d0.mo_hinh==m)&(d0.chi_so==metric)
            d0.loc[mask,['ci_duoi','ci_tren']]=np.nanpercentile(v,[2.5,97.5])
    for m in keys:
        for base in (['B1','B2'] if nc==1 else ['B1','M1']):
            if m==base or m.endswith('_raw'):continue
            for metric in (['mae'] if nc==1 else ['pr_auc','roc_auc']):
                name=m+'-'+base
                if ((d0.mo_hinh==name)&(d0.chi_so==metric)&(d0.tap==tap)).any():continue
                vals=d0[(d0.tap==tap)&(d0.nhom=='chinh')&(d0.chi_so==metric)].set_index('mo_hinh').gia_tri
                b.them(tap,'so_sanh',name,metric,vals[m]-vals[base],'giờ' if nc==1 else 'hệ số',n,np.percentile(results[m][metric]-results[base][metric],[2.5,97.5]))
    if nc==1:
        tab=d0[(d0.tap==tap)&d0.nhom.str.startswith(('kind_','block_'))].pivot(index='nhom',columns='mo_hinh',values='gia_tri')
        for m in ['B1','B2','M2','M3']:
            ax.plot([k.split('_')[-1] for k in tab.index],tab[m],'o-',c=mau[m],label=m)
        if i==0:ax.set_ylabel('MAE (giờ)')
        ax.set_xlabel('Khối và loại việc')
    else:
        ax.set_xlim(0,1);ax.set_ylim(0,1.03)
        if i==0:ax.set_ylabel('Độ chính xác dự báo trễ')
        ax.set_xlabel('Độ bao phủ việc trễ')
    ax.legend(ncol=2,fontsize=8)
    ax.grid(alpha=.22)
  fig.suptitle('Sai số giờ công theo nhóm' if nc==1 else 'Đường Precision–Recall · seed 42')
  hinh(1 if nc==1 else 3,fig)
  b.rows+=d0.values.tolist()
  b.xuat()
if __name__=='__main__':
 from pathlib import Path
 run()


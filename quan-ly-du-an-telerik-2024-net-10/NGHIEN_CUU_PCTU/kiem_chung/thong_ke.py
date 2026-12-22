"""Thống kê cặp. Giá trị chênh lệch luôn là A trừ B."""
import numpy as np
from scipy.stats import wilcoxon, binomtest

def bootstrap(x, stat=np.mean, seed=42, n=1000):
    x=np.asarray(x)
    if not len(x):return np.nan,np.nan
    rng=np.random.default_rng(seed)
    draws=np.asarray([stat(x[rng.integers(len(x),size=len(x))]) for _ in range(n)])
    return np.nanpercentile(draws,[2.5,97.5],axis=0)

def holm(p):
    p=np.asarray(p,dtype=float)
    ix=np.argsort(p)
    adj=np.maximum.accumulate(p[ix]*np.arange(len(p),0,-1))
    return np.minimum(1,adj[np.argsort(ix)])

def wilcoxon_p(a,b):
    d=np.round(np.asarray(a)-np.asarray(b),11)
    return float(wilcoxon(d).pvalue) if np.any(d) else 1.

def mcnemar_p(y,a,b):
    ca,cb=np.asarray(a)==y,np.asarray(b)==y
    discord=int((ca!=cb).sum())
    return binomtest(int((ca & ~cb).sum()),discord).pvalue if discord else 1.

def auc_pair(y,p):
    """ROC AUC và average precision tính theo nhóm đồng điểm."""
    y,p=np.asarray(y,float),np.asarray(p,float)
    if y.sum()==0 or y.sum()==len(y):return np.nan,np.nan
    ix=np.argsort(-p,kind='stable')
    g=np.r_[np.flatnonzero(np.diff(p[ix])),len(y)-1]
    tp=y[ix].cumsum()[g]
    fp=g+1-tp
    delta=np.diff(np.r_[0,tp])
    auc=np.sum(np.diff(np.r_[0,fp])*(tp+np.r_[0,tp[:-1]]))/(2*tp[-1]*fp[-1])
    ap=np.sum(delta*tp/(g+1))/tp[-1]
    return auc,ap

def bootstrap_auc(y,probs,seed=42,n=1000):
    """Trả về [lần lấy mẫu, mô hình, chỉ số]. Rút cùng hàng cho mọi mô hình."""
    y=np.asarray(y)
    probs=np.asarray(probs)
    rng=np.random.default_rng(seed)
    out=[]
    for _ in range(n):
        rows=rng.integers(len(y),size=len(y))
        out.append([auc_pair(y[rows],p[rows]) for p in probs])
    return np.asarray(out)



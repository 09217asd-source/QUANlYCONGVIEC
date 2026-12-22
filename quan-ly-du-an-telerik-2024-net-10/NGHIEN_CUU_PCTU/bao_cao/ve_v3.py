"""Run from NGHIEN_CUU_PCTU with py -3.11 bao_cao/ve_v3.py."""
from pathlib import Path
import re
import matplotlib
matplotlib.use('Agg')
from matplotlib import pyplot as plt
from matplotlib.ticker import FuncFormatter
from matplotlib.text import Text
from unittest.mock import patch
from sklearn.metrics import precision_recall_curve
import numpy as np
import pandas as pd
from sys import path
path.insert(0,str(Path.cwd()))
from kiem_chung.ve_hinh import mau
from nguon_mo.kiem_tra_bien import kiem

OUT=Path(__file__).parent/'hinh/v3'
OUT.mkdir(parents=True,exist_ok=True)
names={'S1':'Mô phỏng A','S2':'Mô phỏng B'}

def save(fig,i):
    for t in fig.findobj(Text):
        if t.get_text() in names:
            t.set_text(names[t.get_text()])
    fig.canvas.draw()
    assert not any(re.search(r'\bS[1-5]\b',t.get_text()) for t in fig.findobj(Text))
    fig.savefig(OUT/f'HINH-{i:02}.png',dpi=300,bbox_inches='tight',pad_inches=.1,facecolor='white')
    plt.close(fig)

def read(i):
    return pd.read_csv(f'so_lieu/bang/BANG-{i:02}.csv')

def panels(i,title):
    fig,axes=plt.subplots(1,2,figsize=(9.1,4.1),layout='constrained',sharey=i!=5)
    fig.suptitle(title,weight='bold',fontsize=13)
    for j,(tap,ax) in enumerate(zip(names,axes)):
        ax.set_title(names[tap],color='#0a636d')
        ax.grid(alpha=.2)
        num=FuncFormatter(lambda v,_:f'{v:g}'.replace('.',','))
        ax.yaxis.set_major_formatter(num)
        if i==1:
            table=read(2)
            a=table[(table.tap==tap)&table.nhom.str.startswith(('kind_','block_'))].pivot(index='nhom',columns='mo_hinh',values='gia_tri')
            for m in ['B1','B2','M2','M3']:
                ax.plot([k.split('_')[-1] for k in a.index],a[m],'o-',c=mau[m],label=m)
            ax.set_xlabel('Khối và loại việc')
            if j==0:ax.set_ylabel('MAE (giờ)')
            ax.legend(ncol=2)
        if i in [2,3]:
            d=pd.read_csv(f'thuc_nghiem/EXP-{2+8*j:02}/du_doan.csv',float_precision='round_trip')
            if i==2:
                ax.plot([0,1],[0,1],ls=':',c='0.4')
                for m in ['M2_raw','M2']:
                    p=d[m].values
                    z=pd.DataFrame({'mean':p,'frac':d.y_true}).groupby(np.minimum((10*p).astype(int),9)).mean()
                    ax.plot(z['mean'],z.frac,'o-',color=('#8d5106' if m.endswith('raw') else mau['M2']),label='Trước' if m.endswith('raw') else 'Sau')
                ax.set(xlim=(0,1),ylim=(0,1),xlabel='Xác suất trễ dự báo')
                if j==0:ax.set_ylabel('Tỷ lệ trễ quan sát')
                ax.legend(loc='lower right')
            else:
                d=d[d.seed==42]
                for m in ['B0','B1','M1','M2']:
                    prec,rec,_=precision_recall_curve(d.y_true,d[m])
                    ax.step(rec,prec,where='post',label=m,c=mau[m])
                ax.set(xlim=(0,1),ylim=(0,1.03),xlabel='Độ bao phủ việc trễ')
                if j==0:ax.set_ylabel('Độ chính xác dự báo trễ')
                ax.legend(ncol=2,loc='lower left')
            ax.xaxis.set_major_formatter(num)
        if i==4:
            a=pd.read_csv(f'thuc_nghiem/EXP-{5+j:02}/per_batch.csv')
            piv=a.groupby(['batch','strategy']).max_load.mean().unstack()
            assert piv.shape==(26,5)
            ax.boxplot(piv.values,tick_labels=[x.replace('S','CL') for x in piv.columns])
            if j==0:ax.set_ylabel('Hệ số tải lớn nhất')
        if i==5:
            tab=read(5)
            p=tab[(tab.tap==tap)&tab.nhom.str.startswith('L')].pivot(index='nhom',columns='chi_so',values='gia_tri').reset_index()
            p[['lambda','mu']]=p.nhom.str.extract('L([0-9.]+)_M([0-9]+)').astype(float)
            for m,d in p.sort_values('lambda').groupby('mu'):
                ax.plot(d.hours,d.max_load,marker='o',label=f'μ = {m:g}')
                for _,r in d.iterrows():
                    ax.annotate(f"{r['lambda']:g}".replace('.',','),(r.hours,r.max_load),xytext=(4,5),textcoords='offset points',fontsize=8)
            ax.set(xlabel='Giờ thực',ylabel='Hệ số tải lớn nhất')
            ax.xaxis.set_major_formatter(num)
            ax.legend(fontsize=8)
            ax.margins(x=.14,y=.13)
        if i==6:
            tab=read(6)
            q=tab[(tab.tap==tap)&(tab.chi_so=='seconds')].copy()
            q[['N','K']]=q.nhom.str.extract('N([0-9]+)_K([0-9]+)').astype(int)
            for (s,n),p in q.groupby(['mo_hinh','N']):
                z=p.sort_values('K')
                label='CL4' if s=='S4' else 'Tham lam'
                ax.plot(z.K,z.gia_tri,label=f'{label} · {n}',ls='-' if s=='S4' else '--',marker='o',c={20:'#007467',60:'#864891',120:'#be5500'}[n])
            ax.set(xlabel='Số việc',yscale='log',xticks=[50,200,500])
            if j==0:ax.set_ylabel('Giây (thang log)')
            ax.legend(fontsize=8,ncols=2,loc='lower center',bbox_to_anchor=(.5,-.47))
    save(fig,i)

if __name__=='__main__':
    for i,title in enumerate(['Sai số giờ công theo nhóm','Hiệu chuẩn xác suất trễ của M2','Độ chính xác và độ bao phủ · hạt ngẫu nhiên 42','Phân bố hệ số tải lớn nhất theo chiến lược · 26 đợt','Giờ và tải khi đổi μ · Nhãn điểm là λ · Tuần 27','Thời gian đo gốc theo chiến lược và số người'],1):
        panels(i,title)
    real=plt.Figure.savefig
    def capture(fig,*args,**kwargs):
        with patch.object(plt.Figure,'savefig',real):
            save(fig,10)
    with patch.object(plt.Figure,'savefig',capture):
        kiem.draw(pd.read_csv(kiem.HERE/'ket_qua/so_sanh.csv'))
    from kiem_chung import ve_nhan
    with patch.object(ve_nhan,'save',save):
        ve_nhan.curve('mae',7)
        ve_nhan.curve('brier',8)
        ve_nhan.compare()


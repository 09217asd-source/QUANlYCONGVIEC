"""Chạy tại thư mục gốc của nghiên cứu sau bước đối chiếu nhãn."""
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter
import numpy as np
import pandas as pd

INK='#18364b'
MUTED='#3d5264'
COLORS=['#145995','#b44415']
GRID='#dce4ea'
SAVE=Path('so_lieu/hinh')
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':12,'axes.spines.top':False,
    'axes.spines.right':False,'axes.spines.left':False,'axes.spines.bottom':False,
    'axes.labelcolor':INK,'xtick.color':MUTED,'ytick.color':MUTED,
    'xtick.major.size':0,'ytick.major.size':0,'text.color':INK,'axes.titlecolor':INK})
def fmt(v,places=3):
    return f'{v:.{places}f}'.replace('.',',')

def save(fig,i):
    fig.savefig(SAVE/f'HINH-{i:02}.png',dpi=300,facecolor='white')
    plt.close(fig)

def curve(metric,i):
    mae=(metric=='mae')
    df=pd.read_csv('so_lieu/bang/BANG-09.csv').query('chi_so==@metric')
    title='Sai số giờ công của Ridge' if mae else 'Brier của hồi quy logistic chưa hiệu chuẩn'
    fig,axes=plt.subplots(1,2,figsize=(10.6,5.52))
    fig.subplots_adjust(top=.75,left=.081,right=.99,bottom=.195,wspace=.226)
    fig.text(.033,.923,title,fontsize=17,weight='bold')
    fig.text(.033,.86,'MAE (giờ)   ·   Càng thấp càng tốt' if mae else 'Brier   ·   Càng thấp càng tốt',color=MUTED)
    for j,(name,ax) in enumerate(zip(['S1','S2'],axes)):
        ax.set_title(name,fontsize=14,fontweight='bold',pad=9,loc='left')
        for k,(split,which) in enumerate([('train','Huấn luyện'),('val','Kiểm định')]):
            sub=df.query('tap==@name and nhom==@split').sort_values('mo_hinh')
            x,y=sub.mo_hinh.to_numpy(),sub.gia_tri.to_numpy()
            ax.plot(x,y,label=which,linestyle=['--','-'][k],linewidth=2.5,marker=['s','o'][k],
                    color=COLORS[k],markersize=7.2,markeredgecolor='white',markeredgewidth=1.)
            ax.annotate(fmt(y[-1]),(x[-1],y[-1]),xytext=(8,0),textcoords='offset points',
                        color=COLORS[k],va='center',weight='bold',fontsize=12.5)
        ax.set_xticks(x)
        ax.set_xlim(10.6,44.8)
        if mae:
            ax.set_ylim(*[(1.408,1.58),(2.40,3.075)][j])
            ax.set_yticks([np.arange(1.42,1.58,.04),np.arange(2.45,3.1,.15)][j])
        else:
            ax.set_ylim(0,.145)
            ax.set_yticks(np.arange(0,.145,.03))
        ax.yaxis.set_major_formatter(FuncFormatter(lambda v,_:fmt(v,2)))
        ax.grid(axis='y',color=GRID)
        ax.set_axisbelow(True)
    fig.text(.5,.088,'Số tuần huấn luyện',ha='center',weight='bold')
    fig.text(.5,.029,'Tập kiểm định cố định gồm 192 việc mỗi tập trong các tuần 37–44.',ha='center',color=MUTED,fontsize=11.5)
    fig.legend(*axes[0].get_legend_handles_labels(),loc='upper right',bbox_to_anchor=(.99,.92),
               frameon=False,ncols=2,handlelength=2.7,columnspacing=1.6)
    save(fig,i)

def compare():
    fig,axes=plt.subplots(1,2,figsize=(11.4,6.12))
    fig.subplots_adjust(top=.739,left=.178,right=.99,bottom=.17,wspace=.825)
    fig.text(.028,.915,'Cùng dự báo giờ công và nguy cơ trễ hạn',fontsize=17.5,weight='bold')
    fig.text(.028,.851,'Kiểm định trên 192 việc mỗi tập   ·   Hai chỉ số càng thấp càng tốt',color=MUTED,fontsize=12.)
    headers=['MAE của dự báo giờ (giờ)','Brier của dự báo trễ']
    orders=[{'hours_direct':'Giờ trực tiếp','hours_residual':'Chênh lệch','hours_ratio':'Tỷ số','hours_log':'Logarit','estimate':'Dự toán gốc'},
            {'late_direct':'Quá hạn','late_ontime':'Đảo đúng hạn','late_grace':'Trễ > 1 ngày','late_over':'Vượt dự toán'}]
    for idx,ax in enumerate(axes):
        raw=pd.read_csv(f'so_lieu/bang/BANG-{7+idx:02}.csv')
        metric=['mae','brier'][idx]
        order=orders[idx]
        ax.set_title(headers[idx],fontsize=13.5,weight='bold',loc='left',pad=12)
        levels=np.arange(len(order))[::-1]
        ax.set_yticks(levels,list(order.values()))
        ax.tick_params(axis='y',labelsize=12.5,pad=9)
        ax.get_yticklabels()[0].set_weight('bold')
        for j,tap in enumerate(['S1','S2']):
            vals=raw.query('tap==@tap and chi_so==@metric').set_index('mo_hinh').loc[list(order)].gia_tri.to_numpy()
            bars=ax.barh(levels+(.185-j*.37),vals,height=.32,color=COLORS[j],label=tap)
            ax.bar_label(bars,labels=[fmt(v) for v in vals],padding=4,fontsize=11.5,color=COLORS[j])
        ax.set_ylim(-.53,len(order)-.47)
        ax.set_xlim(0,[6.7,.206][idx])
        ax.set_xticks(*[([0,2,4,6],['0','2','4','6']),([0,.05,.10,.15],['0','0,05','0,10','0,15'])][idx])
        ax.set_axisbelow(True)
        ax.grid(axis='x',color=GRID)
    fig.legend(*axes[0].get_legend_handles_labels(),loc='upper right',bbox_to_anchor=(.98,.977),
               frameon=False,ncols=2,fontsize=13,handlelength=2.0,columnspacing=1.2)
    fig.text(.5,.034,'Đảo đúng hạn dùng 1 − P(đúng hạn). Dự toán gốc dùng trực tiếp số giờ dự kiến.',ha='center',color=MUTED,fontsize=11.5)
    save(fig,9)

if __name__=='__main__':
    curve('mae',7)
    curve('brier',8)
    compare()

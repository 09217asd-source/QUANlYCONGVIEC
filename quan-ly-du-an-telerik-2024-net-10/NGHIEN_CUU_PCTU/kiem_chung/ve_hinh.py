from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
plt.rcParams.update({"font.family":"DejaVu Sans","font.size":10,"axes.titleweight":"bold",
                     "axes.spines.top":False,"axes.spines.right":False,"axes.axisbelow":True})
mau=dict(zip("B0 B1 B2 M1 M2 M3 S0 S1 S2 S3 S4 S5".split(),
             "#5d6674 #ae5100 #804694 #006b67 #2759a5 #bc3e63 #435165 #b45c00 #527135 #3565ab #007467 #783395".split()))
def hinh(i,fig):
    p=Path("so_lieu/hinh");p.mkdir(exist_ok=True,parents=True)
    fig.savefig(p/f'HINH-{i:02}.png',bbox_inches="tight",dpi=200,facecolor="white")
    plt.close(fig)

def cot(i,labels,vals,title,unit,ci=None):
    fig,ax=plt.subplots(figsize=(7.7,3.9),layout="constrained")
    ax.grid(axis='y',alpha=.22)
    ax.bar(labels,vals,color=[mau[x] for x in labels],width=.64)
    if ci is not None:
        for x,(lo,hi) in enumerate(ci):
            ax.vlines(x,lo,hi,color='#162635')
            ax.hlines([lo,hi],x-.08,x+.08,color='#162635')
    ax.set(ylabel=unit,title=title)
    hinh(i,fig)



from pathlib import Path
import numpy as np
import pandas as pd
from datetime import datetime
from subprocess import check_output
class Bang:
    def __init__(self,i):
        self.i=i
        self.rows=[]
    def them(self,tap,nhom,mo_hinh,chi_so,gia_tri,don_vi,n,ci=(np.nan,np.nan)):
        self.rows.append([tap,nhom,mo_hinh,chi_so,gia_tri,ci[0],ci[1],don_vi,n])
    def xuat(self):
        df=pd.DataFrame(self.rows,columns='tap nhom mo_hinh chi_so gia_tri ci_duoi ci_tren don_vi n'.split())
        assert not df.duplicated(['tap','nhom','mo_hinh','chi_so']).any()
        p=Path('so_lieu/bang');p.mkdir(parents=True,exist_ok=True)
        prefix=p/f'BANG-{self.i:02}'
        df.to_csv(str(prefix)+'.csv',index=False,encoding='utf-8-sig')
        for i,row in df.iterrows():
            unit=row.don_vi
            digits={'giờ':1,'%':1,'giây':3,'việc':0,'người':0,'dòng':0,'đợt':0,'mẫu':0,'ngày':1,'YYYYMMDD':0,'p':5}.get(unit,3)
            for col in ('gia_tri','ci_duoi','ci_tren'):
                if df[col].dtype!=object:df[col]=df[col].astype(object)
                x=row[col]
                df.at[i,col]='' if pd.isna(x) else ('<0,00001' if unit=='p' and x<.00001 else f"{x:.{digits}f}".replace('.',','))
        df.to_csv(str(prefix)+'_hien_thi.csv',index=False,encoding='utf-8-sig')

def tien_do(done,next_step):
    p=Path('tien_do/A2.md')
    current=p.read_text('utf-8-sig')
    before=current.split("## VIỆC TIẾP THEO")[0].strip()
    commit=check_output(['git','rev-parse','--short','HEAD'],text=True).strip()
    stamp=datetime.now().strftime('%Y-%m-%d %H:%M')
    line=f'\n\n## {stamp} · {commit}\n\n{done}\n\n## VIỆC TIẾP THEO\n\n{next_step}\n'
    p.write_text(before+line,encoding='utf8')

def tin(target,msg):
    with open('dieu_phoi/A2_gui.md','a',encoding='utf8') as f:
        f.write(f'\n[{datetime.now():%Y-%m-%d %H:%M}] [A2→{target}] {msg}\n')




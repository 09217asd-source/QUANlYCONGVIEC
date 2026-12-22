from pathlib import Path
import numpy as np,pandas as pd
from du_lieu import load
from ve_hinh import *
def errors():
    output=['# Năm nhóm sai số cao theo mỗi thế giới mô phỏng','',
    'Nhóm M2 theo loại việc × độ phức tạp, tối thiểu 5 việc kiểm tra. Xếp theo MAE trung bình qua năm seed. Các giả thuyết dưới đây cần dữ liệu mới để kiểm tra.']
    for exp,tap in [('EXP-01','S1'),('EXP-09','S2')]:
        d=pd.read_csv('thuc_nghiem/'+exp+'/du_doan.csv')
        e=d.assign(error=abs(d.y_true-d.M2)).groupby('job').error.mean()
        df=load(tap).set_index('job').loc[e.index].assign(error=e)
        df['estimate_error']=abs(df.hours-df.estimate)
        grouped=df.groupby(['kind','complexity']).agg(n=('hours','size'),mae=('error','mean'),estimate_error=('estimate_error','mean'),hours=('hours','mean'),experience=('experience','mean'),load=('load','mean')).query('n>=5').nlargest(5,'mae')
        grouped.to_csv('kiem_chung/KC-'+exp[-2:]+'/nhom_loi.csv')
        output.extend(['',f'## {tap}','','| Loại | Độ phức tạp | n | MAE (giờ) | Giả thuyết |','|---|---|---|---|---|'])
        for (kind,level),r in grouped.iterrows():
            if r.estimate_error>df.estimate_error.mean():hyp='Sai lệch lớn từ ước lượng đầu vào có thể truyền sang mô hình.'
            elif r.hours>df.hours.mean():hyp='Việc dài có thể khuếch đại sai số tuyệt đối dù sai số tương đối nhỏ.'
            elif r.experience<df.experience.mean():hyp='Ít tiền lệ cùng loại có thể khiến đặc trưng cá nhân thiếu ổn định.'
            else:hyp='Tương tác giữa nhiễu và hệ số kỹ năng có thể chưa được mô hình nắm bắt.'
            output.append(f'| {kind} | {level} | {int(r.n)} | {r.mae:.1f} | {hyp} |'.replace('.',',',1))
    Path('so_lieu/PHAN_TICH_LOI.md').write_text('\n'.join(output)+'\n',encoding='utf8')
if __name__=='__main__':errors()


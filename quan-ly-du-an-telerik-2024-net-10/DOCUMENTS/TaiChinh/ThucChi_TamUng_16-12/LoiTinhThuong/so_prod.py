"""PROD: chụp kết quả sp_DUAN_ChiPhiSoSanh + sp_DUAN_KHCP_NhomChi (CT_LUONG) mọi dự án; mỗi lệnh rollback (chỉ đọc). python3 so_prod.py <tệp.pkl>"""
import sys,pickle; sys.dont_write_bytecode=True
sys.path.insert(0,'DOCUMENTS/TaiChinh/KeHoachDaDuyet_16-12/thu')
from ktc import *
cn=mo('QUANLYDUAN_2024'); c=cn.cursor()
c.execute("select cast(Id as varchar(36)),MaDuAn from DUAN_QUANLYDUAN where isnull(IsDeleted,0)=0"); r={}
for i,m in c.fetchall():
    for n,q in(('ss',"exec sp_DUAN_ChiPhiSoSanh 'DOC',%s,'ceo',1,2"),('nc',"exec sp_DUAN_KHCP_NhomChi @iLenh='CT_LUONG',@iDuAnId=%s,@iChiDuAnDuocPhanCong=0,@iMucXem=2")):
        try: r[m,n]=js(c,q,(i,))
        except Exception as e: r[m,n]='LOI '+str(e)[:60]
        cn.rollback()
pickle.dump(r,open(sys.argv[1],'wb')); print(len(r),'lỗi:',sorted(k[0] for k,v in r.items() if isinstance(v,str)))

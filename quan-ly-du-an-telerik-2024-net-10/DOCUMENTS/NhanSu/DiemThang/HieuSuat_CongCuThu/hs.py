import sys,re,time,json
from q import con
R='/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/NhanSu/DiemThang/hieusuat_theothoigian_15-12.sql'
DB={'D':'QUANLYDUAN_2024_DEV','P':'QUANLYDUAN_2024'}
def mo(d):
    "PROD: thủ tục tạm #hs, không ghi CSDL; DEV: thủ tục thật"
    k=con(DB[d],120);c=k.cursor(as_dict=True)
    if d=='P':
        sql=re.split(r'^\s*GO\s*$',open(R,encoding='utf-8').read(),flags=re.M)[1].replace('CREATE OR ALTER PROCEDURE dbo.sp_HR_HieuSuat','CREATE PROCEDURE #hs')
        # QUYỀN: chức năng mới chưa có trên PROD → giả lập 4 tài khoản sẽ cấp sẵn
        sql=sql.replace("dbo.fn_HT_CoChucNang(@iNguoi, 'thongtinnhansu_hieusuat_tatcacontroller')","(CASE WHEN @iNguoi IN ('ceo','admin','hienltt','hieutc') THEN 1 ELSE 0 END)")
        c.execute(sql)
    return k,c
def goi(d,c,u,lenh='tq',tk=None,n=6,ns=None,rls=True):
    if rls: c.execute("DECLARE @i varchar(36)=(SELECT CAST(Id AS varchar(36)) FROM dbo.TAIKHOAN WHERE UserName=%s); EXEC sp_set_session_context N'UserId',@i",(u,))
    if tk and len(tk)!=36:
        c.execute("EXEC sp_set_session_context N'UserId',NULL; SELECT CAST(Id AS varchar(36)) i FROM dbo.TAIKHOAN WHERE UserName=%s",(tk,)); tk=c.fetchone()['i']
        if rls: c.execute("DECLARE @i varchar(36)=(SELECT CAST(Id AS varchar(36)) FROM dbo.TAIKHOAN WHERE UserName=%s); EXEC sp_set_session_context N'UserId',@i",(u,))
    t=time.time(); c.execute("EXEC "+('#hs' if d=='P' else 'dbo.sp_HR_HieuSuat')+" @iNguoi=%s,@iLenh=%s,@iTaiKhoanId=%s,@iNhanSuId=%s,@iSoThang=%s",(u,lenh,tk,ns,n))
    out=[]
    while True:
        out.append(c.fetchall() if c.description else [])
        if not c.nextset(): break
    e=(time.time()-t)*1000
    c.execute("EXEC sp_set_session_context N'UserId',NULL")
    return out,e

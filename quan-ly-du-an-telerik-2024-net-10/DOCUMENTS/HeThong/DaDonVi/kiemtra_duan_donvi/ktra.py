import time
from q import ket,DB
k=ket(DB['P']);c=k.cursor()
def v(s,a=None):
    c.execute(s,a) if a else c.execute(s)
    return c.fetchall()
c.execute("EXEC sp_set_session_context N'UserId',NULL")
print('policy tat:',v("SELECT name FROM sys.security_policies WHERE is_enabled=0"))
print('chu tri con:',v("SELECT COUNT(*) FROM CL_CHAMNHANH_QUANLY WHERE NguoiCap=N'he-thong:chutri' AND TrangThai=1"))
for u in ['sontc','vietlq','ceo','hienltt','kiendt','tuanpq','hoadt','vilnk','Giangnth','longdd']:
    c.execute("EXEC sp_set_session_context N'UserId',NULL"); c.execute("DECLARE @i uniqueidentifier=(SELECT Id FROM TAIKHOAN WHERE UserName=%s); EXEC sp_set_session_context N'UserId',@i",(u,))
    s=time.time(); d=v("SELECT COUNT(*) FROM DUAN_QUANLYDUAN")[0][0]; w=v("SELECT COUNT(*) FROM DUAN_QUANLYCONGVIEC")[0][0]
    v("EXEC sp_DUAN_KHCP_TheoDoi @iLenh='DS'") if u in('sontc','ceo') else 0
    print(u,'duan',d,'viec',w,round(time.time()-s,2))
k.rollback()

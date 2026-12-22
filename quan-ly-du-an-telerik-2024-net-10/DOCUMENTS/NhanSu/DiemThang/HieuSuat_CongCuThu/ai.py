from api import *
def g(u,**p):
    r=urllib.request.Request('http://127.0.0.1:7571/api/diemthang/hieu-suat-ai',json.dumps(p).encode(),{'Content-Type':'application/json','Authorization':'Bearer '+tok(u)}); t=time.time()
    try: j=json.loads(urllib.request.urlopen(r,timeout=90).read())
    except urllib.error.HTTPError as e: j=dict(ma=e.code,b=e.read().decode()[:200])
    return j,round((time.time()-t)*1000)
if __name__=='__main__':
    for u,d in [('tuantm','tuantm'),('vietlq','vietlq'),('ceo','nhidh'),('ceo','hieuhh'),('ceo','tramttb'),('tuantm','vietlq')]:
        j,t=g(u,TaiKhoanId=U[d]); print('\n##',u,'→',d,t,'ms',json.dumps(j,ensure_ascii=False)[:1800])
    j,t=g('ceo',Loai='nhom'); print('\n## nhom',t,json.dumps(j,ensure_ascii=False)[:1500])
    c.execute("SELECT t.UserName,h.Thang,h.Diem,h.DiemTichLuy FROM dbo.HR_DIEMTHANG h JOIN dbo.TAIKHOAN t ON t.Id=h.TaiKhoanId WHERE t.UserName IN('tuantm','vietlq') AND Thang>=5 ORDER BY 1,2"); print(c.fetchall())

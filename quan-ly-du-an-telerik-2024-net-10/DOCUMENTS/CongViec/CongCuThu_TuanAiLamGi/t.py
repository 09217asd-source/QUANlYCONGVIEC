import json,time; from q import con
k=con('QUANLYDUAN_2024_DEV');c=k.cursor()
def J(l,o,u):
    t=time.time(); c.execute("exec dbo.sp_QCV_TuanAiLamGi %s,%s,%s",(l,json.dumps(o),u)); r=json.loads(''.join(x[0] for x in c.fetchall())); print(l,u,round(time.time()-t,2),'s'); return r
if __name__=='__main__':
    for u in ['ceo','hienltt','hieutc','vietlq','sontc','hailq','tuantm']: print(J('tal-quyen',{},u))
    c.execute("select cast(max(NgayHoanThanh) as date) from DUAN_QUANLYCONGVIEC_CHITIET where isnull(IsDeleted,0)=0 and NgayHoanThanh<getdate()"); print(c.fetchone())
    W={"TuNgay":"2026-11-23","DenNgay":"2026-11-29"}
    for u in ['ceo','vietlq']:
        d=J('tal-ds',W,u); print({a:b for a,b in d.items() if a not in('Nguoi','KhongCan')},len(d['Nguoi']),len(d['KhongCan']))
        for x in d['Nguoi']: print(x['UserName'],x['TinhTrang'],x['NgayCoMat'],x['Khai'],x['KhaiTruoc'],x['Xong'],x['Tao'],x['Duyet'],x['CcDa'],x['QuaHan'],x['SoViec'],(x['Viec'] or [{}])[0].get('Ten','')[:50])
    k.rollback()

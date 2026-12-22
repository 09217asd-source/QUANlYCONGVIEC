# chỉ đọc PROD: chạy thân thủ tục như một lô lệnh (chỉ bảng tạm), không tạo đối tượng; chỉ nhánh tal-ds / tal-ct
import re,json,sys; from q import con
s=open('/Users/hidayapplestore/rose/quan-ly-du-an/DOCUMENTS/CongViec/qcv_tuan_ailamgi_16-12.sql',encoding='utf-8').read()
b=s[s.index('SET NOCOUNT ON;\n    DECLARE @u'):]; b=b[:b.index('\nEND\nGO')]
i=b.index('    /* ---------- tal-canlam'); j=b.index('    /* ---------- khoảng ngày'); b=b[:i]+b[j:]
assert not re.search(r'(INSERT|UPDATE|DELETE)\s+dbo\.',b)
b=b.replace("dbo.fn_HT_CoChucNang(@u, 'dashboardcongviec_tuanmoiphongcontroller')","1")
def P(l,o,u='ceo'):
    k=con();c=k.cursor(); h="DECLARE @iLenh VARCHAR(30)='%s',@iJson NVARCHAR(MAX)=N'%s',@iNguoi NVARCHAR(100)=N'%s';\n"%(l,json.dumps(o),u)
    c.execute((h+b).replace('%','%%') if False else h+b); 
    while c.description is None: c.nextset()
    r=json.loads(''.join(x[0] for x in c.fetchall())); k.rollback(); return r
if __name__=='__main__':
    import time;t=time.time(); d=P('tal-ds',{"TuNgay":"2026-12-07","DenNgay":"2026-12-13"}); print(round(time.time()-t,2)); json.dump(d,open('prod.json','w'),ensure_ascii=False)
    print({a:b for a,b in d.items() if a not in('Nguoi','KhongCan')},len(d['KhongCan']),'tong',sum(x['Khai']+x['TuDong'] for x in d['Nguoi']))
    for x in d['Nguoi']: print(x['UserName'],x['TinhTrang'],x['NgayCoMat'],x['Khai'],x['KhaiTruoc'],x['Xong'],x['Tao'],x['Duyet'],x['CcDa'],x['QuaHan'],x['SoViec'],x['NgayPm'],x['CmNghi'])
    import collections; print(collections.Counter(x['LyDo'] for x in d['KhongCan']))

const t=require('../../../../PROJECTBASE/FE/wwwroot/js/sb-kh-nguonluc.js');let d=0,s=0;
function eq(a,b,n){if(JSON.stringify(a)===JSON.stringify(b))d++;else{s++;console.log('SAI',n,JSON.stringify(a),JSON.stringify(b))}}
for(const [x,v] of [['1.234.567,5',1234567.5],['1,234,567.5',1234567.5],['1.500',1500],['1,500',1500],['0,5',.5],['0,500',.5],['12,25',12.25],['1.234.567',1234567],['250 đ',250],[7.5,7.5],['',null],['-',null],['0',0],['1234,5',1234.5]]) eq(t.docSo(x).v,v,'so '+x);
for(const x of ['abc','1.2.3,4,5','-5','12.34.5']) eq(!!t.docSo(x).sai,true,'sai '+x);
eq(t.docSo('1,500').ngo,true,'ngo'); eq(!!t.docSo('1.500').ngo,false,'ngo2');
for(const [x,v] of [['31/12/2026','2026-12-31'],['2026-12-01','2026-12-01'],[46372,'2026-12-16'],['1-2-2027','2027-02-01']]) eq(t.docNgay(x).v,v,'ngay '+x); eq(!!t.docNgay('31/02/2026').sai,true,'31/2');
eq(t.tachDan('a\t"b\nc ""d"""\r\ne\tf\n'),[['a','b\nc "d"'],['e','f']],'tach');
let r=t.docBang(t.tachDan('STT\tPhân loại\tNhóm NS\tNội dung\tĐVT\tKL\tThời gian\tĐơn giá\tThành tiền\nI\tNhân sự quản lý\t\t\t\t\t\t\t\n1\t\tNS01\tQuản lý\tNgười/tháng\t2\t3\t12.000.000\t72.000.000\n2\t\tNS04\tQuét\tTrang\t10.000\t3\t250\t7.500.000\n3\t\tNS09\tX\tTrang\tabc\t\t1\t\nTổng cộng\t\t\t\t\t\t\t\t79.500.000'),1).dong;
eq(r.length,3,'so dong');eq([r[0].Nhom,r[0].ThanhTien,r[0].Nhac.length],['Nhân sự quản lý',72000000,0],'d1');eq([r[1].ThanhTien,r[1].Nhac.length],[2500000,1],'khoan ko nhan tg + nhac lech');eq(r[2].Loi.length,2,'loi');
r=t.docBang([['Dùng chung','Máy A3','Máy',2,3,'tháng',5000000,'x','Cty A','01/12/2026','28/02/2027','10%','gc']],2).dong[0];
eq([r.ThanhTien,r.Thue,r.BenChoThue,r.TuNgay,r.DenNgay,r.VAT,r.GhiChu],[30000000,true,'Cty A','2026-12-01','2027-02-28',10,'gc'],'tab2 khong tieu de');
r=t.docBang([['Đi lại','Vé','Chuyến',4,null,null,1500000,8]],3).dong[0];eq([r.ThanhTien,r.VAT],[6000000,8],'tab3');
console.log('dat',d,'sai',s);

EXTRA=[('VT-04','8','Công văn đi'),('KT-03','8','Kế toán tổng hợp'),('DEV-08','3','Báo cáo thống kê theo mẫu'),('BA-03','2','DMCN'),
('UI-03','2','Mockup/đồ hoạ'),('OPS-03','4','Hạ tầng máy chủ'),('OPS-04','4','Bảo mật ATTT'),('DT-05','5','Bảo lãnh'),('TV-04','5','KH thuê CNTT'),
('HC-04','8','ISO'),('PMO-04','1','Họp nội bộ'),('HC-05','8','Nghiên cứu/đào tạo nội bộ'),('DEV-09','3','Website'),('IMP-05','7','Chuyển đổi dữ liệu')]
S=lambda ma,u,tc,*ps:[(ma,'%'+p+'%',u,tc) for p in ps]
NEW_KW=(
 S('VT-04',60,1,'soan cong van','lam cong van','lap cong van','cong van de nghi','cong van phan hoi','cong van bao cao','phat hanh cong van','gui cong van','cong van thu hoi','cong van ve viec','cong van xin','cong van cap')
+S('KT-03',60,1,'cong viec ke toan','viec ke toan','cac viec ke toan','hach toan','to khai thue','bao cao thue','quyet toan thue','bctc','phan mem ke toan','hoa don mua vao','doi chieu cong no')
+[('KT-03',' ke toan %',60,1),('KT-03','%ke toan cty%',60,1),('KT-03','%ke toan cong ty%',60,1)]
+S('DEV-08',60,1,'man hinh thong ke','bao cao thong ke','mau thong ke','them thong ke','bo sung thong ke','bo xung thong ke','dieu chinh thong ke','cap nhat thong ke','xu ly thong ke','thong ke theo mau','mau bao cao','xuat bao cao')
+S('BA-03',50,1,'lap danh muc chuc nang','danh muc chuc nang ban dau',' dmcn ','ma tran chuc nang','ra soat danh muc chuc nang','bo sung danh muc chuc nang','hieu chinh danh muc chuc nang','theo danh muc chuc nang','xay dung danh muc chuc nang','mo ta cau truc du lieu','cau truc du lieu va moi quan he')
+S('UI-03',60,1,'mockup','figma','wireframe','slide','banner','icon ','thiet ke in','design','poster','brochure','ve layout','thiet ke layout')
+S('OPS-03',60,1,'cai dat may chu','cai dat 2 may chu','cai dat server','cai them instance','sql server','iis','ssl','map domain','subdomain','docker','restore','compare database','dong bo database','chuyen server','server moi','bad sector',' nas ','firewall','vpn','vps')
+S('OPS-04',60,1,'bao mat','attt','an toan thong tin','lo hong','pentest','an ninh mang')
+S('DT-05',40,1,'bao lanh','giai toa tam ung')
+S('TV-04',50,1,'ke hoach thue','thue dich vu cntt','thue dich vu cong nghe thong tin','thue cntt','bo tri von','thuyet minh von')
+S('HC-04',40,1,' iso ')
+S('PMO-04',60,1,'hop noi bo','giao ban','hop trao doi cong viec','hop tien do','hop phong','hop team','hop nhom','hop kiem tra tien do','hop trao doi tien do','hop danh gia')
+S('HC-05',60,1,'nghien cuu ung dung','tim hieu','tu hoc','dao tao noi bo','training','nghien cuu cong nghe','nghien cuu quy dinh','nghien cuu giai phap')
+S('DEV-09',300,1,'xay dung website','lam website','website','cong thong tin','landing page','trang tin')
+S('IMP-05',60,1,'chuyen doi du lieu','chuyen du lieu','dong bo du lieu','lam sach du lieu','chuan hoa du lieu','import du lieu','day du lieu','migrate','mapping cac table','du lieu ton dong')
# sửa mẫu hiện có
+S('SH-06',60,1,'trien khai du an so hoa','trien khai so hoa','lead so hoa','lead trien khai so hoa')
+S('VT-01',320,2,'dong bo ho so')
+S('HC-03',290,2,'qua tang','gui qua','cho qua')
)
DEMOTE={('DEV-01','% lam %'),('DEV-01','%trang%'),('HC-03','% qua %'),('PMO-02','% hang %'),('VT-01','%dong bo%'),('DEV-01','%website%'),('DEV-01','%cong thong tin%')}

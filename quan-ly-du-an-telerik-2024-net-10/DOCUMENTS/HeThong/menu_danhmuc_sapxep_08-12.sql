/* ============================================================
   08/12/2026 — SẮP XẾP LẠI NHÓM «Danh mục» HỆ THỐNG (26C0A9B6-...) CHO GỌN
   Chủ dự án «làm tiếp việc còn dở» (hiệu chỉnh chỗ rối theo nguyên tắc
   nhanh·đẹp·dễ dùng·không rối): nhóm «Danh mục» đang có Sort trùng nhau
   và danh mục cùng nghiệp vụ nằm rải rác. Gom 35 mục ĐANG HIỆN thành 4 cụm,
   Sort liên tục duy nhất. KHÔNG tạo/xoá/ẩn gì — chỉ đổi Sort (dễ nhìn hơn).
   4 dòng ẨN rác (Đăng ký công tác/lịch công tác thành phần, 2 bản trùng
   «Quản Lý Xe») GIỮ NGUYÊN — xử lý riêng khi chủ dự án duyệt.
   Idempotent. Đã chạy DEV: 08/12/2026 ; PROD: 08/12/2026
   ============================================================ */
SET NOCOUNT ON;
DECLARE @G uniqueidentifier = '26C0A9B6-F8DD-445B-AA1A-F80A0DECFD78';

/* -------- SAO LƯU (lần đầu) -------- */
IF OBJECT_ID('dbo._bk_SYS_MENU_danhmuc_sort_20261208','U') IS NULL
    SELECT ControllerName, Sort INTO dbo._bk_SYS_MENU_danhmuc_sort_20261208
    FROM SYS_MENU WHERE NhomQuyenId=@G;

/* -------- CỤM 1: Tổ chức & Nhân sự -------- */
UPDATE SYS_MENU SET Sort=1  WHERE NhomQuyenId=@G AND ControllerName='donvicontroller';
UPDATE SYS_MENU SET Sort=2  WHERE NhomQuyenId=@G AND ControllerName='phongbancontroller';
UPDATE SYS_MENU SET Sort=3  WHERE NhomQuyenId=@G AND ControllerName='chucvucontroller';
UPDATE SYS_MENU SET Sort=4  WHERE NhomQuyenId=@G AND ControllerName='chucdanhcontroller';
UPDATE SYS_MENU SET Sort=5  WHERE NhomQuyenId=@G AND ControllerName='nhomchucdanhcontroller';
UPDATE SYS_MENU SET Sort=6  WHERE NhomQuyenId=@G AND ControllerName='hesoluongcontroller';
UPDATE SYS_MENU SET Sort=7  WHERE NhomQuyenId=@G AND ControllerName='loaihopdonglaodongcontroller';
UPDATE SYS_MENU SET Sort=8  WHERE NhomQuyenId=@G AND ControllerName='loaiphepcontroller';
UPDATE SYS_MENU SET Sort=9  WHERE NhomQuyenId=@G AND ControllerName='hinhthucdaotaocontroller';
UPDATE SYS_MENU SET Sort=10 WHERE NhomQuyenId=@G AND ControllerName='hinhthuckhenthuongcontroller';
UPDATE SYS_MENU SET Sort=11 WHERE NhomQuyenId=@G AND ControllerName='danhhieukhenthuongcontroller';
UPDATE SYS_MENU SET Sort=12 WHERE NhomQuyenId=@G AND ControllerName='dantoccontroller';
UPDATE SYS_MENU SET Sort=13 WHERE NhomQuyenId=@G AND ControllerName='tongiaocontroller';
UPDATE SYS_MENU SET Sort=14 WHERE NhomQuyenId=@G AND ControllerName='quoctichcontroller';
UPDATE SYS_MENU SET Sort=15 WHERE NhomQuyenId=@G AND ControllerName='moiquanhecontroller';

/* -------- CỤM 2: Dự án & Công việc -------- */
UPDATE SYS_MENU SET Sort=16 WHERE NhomQuyenId=@G AND ControllerName='loaiduancontroller';
UPDATE SYS_MENU SET Sort=17 WHERE NhomQuyenId=@G AND ControllerName='giaidoanduancontroller';
UPDATE SYS_MENU SET Sort=18 WHERE NhomQuyenId=@G AND ControllerName='congviectronggiaidoancontroller';
UPDATE SYS_MENU SET Sort=19 WHERE NhomQuyenId=@G AND ControllerName='congvieccontroller';
UPDATE SYS_MENU SET Sort=20 WHERE NhomQuyenId=@G AND ControllerName='loaicongvieccontroller';
UPDATE SYS_MENU SET Sort=21 WHERE NhomQuyenId=@G AND ControllerName='kehoachmaucontroller';
UPDATE SYS_MENU SET Sort=22 WHERE NhomQuyenId=@G AND ControllerName='kehoachmau_chitietcontroller';

/* -------- CỤM 3: Tài chính -------- */
UPDATE SYS_MENU SET Sort=23 WHERE NhomQuyenId=@G AND ControllerName='loaichiphicontroller';
UPDATE SYS_MENU SET Sort=24 WHERE NhomQuyenId=@G AND ControllerName='loaitaichinhcontroller';
UPDATE SYS_MENU SET Sort=25 WHERE NhomQuyenId=@G AND ControllerName='phanloaithuchicontroller';
UPDATE SYS_MENU SET Sort=26 WHERE NhomQuyenId=@G AND ControllerName='quytrinhxulyphieutaichinhcontroller';
UPDATE SYS_MENU SET Sort=27 WHERE NhomQuyenId=@G AND ControllerName='taikhoanchuyencontroller';
UPDATE SYS_MENU SET Sort=28 WHERE NhomQuyenId=@G AND ControllerName='nganhangcontroller';
UPDATE SYS_MENU SET Sort=29 WHERE NhomQuyenId=@G AND ControllerName='loaihopdongcontroller';

/* -------- CỤM 4: Hàng hoá · Tài sản · Hồ sơ -------- */
UPDATE SYS_MENU SET Sort=30 WHERE NhomQuyenId=@G AND ControllerName='loaihanghoacontroller';
UPDATE SYS_MENU SET Sort=31 WHERE NhomQuyenId=@G AND ControllerName='donvitinhcontroller';
UPDATE SYS_MENU SET Sort=32 WHERE NhomQuyenId=@G AND ControllerName='loaitaisancontroller';
UPDATE SYS_MENU SET Sort=33 WHERE NhomQuyenId=@G AND ControllerName='quanlyxecontroller';
UPDATE SYS_MENU SET Sort=34 WHERE NhomQuyenId=@G AND ControllerName='loaihosocontroller';
UPDATE SYS_MENU SET Sort=35 WHERE NhomQuyenId=@G AND ControllerName='lydocontroller';

/* -------- 4 dòng ẩn rác: đẩy xuống cuối, GIỮ nguyên trạng thái ẩn -------- */
UPDATE SYS_MENU SET Sort=90 WHERE NhomQuyenId=@G AND ControllerName='dangkycongtac_thanhphancontroller';
UPDATE SYS_MENU SET Sort=91 WHERE NhomQuyenId=@G AND ControllerName='dangkylichcongtac_thanhphan';
UPDATE SYS_MENU SET Sort=92 WHERE NhomQuyenId=@G AND ControllerName='congtac_phuongtiencontroller';
UPDATE SYS_MENU SET Sort=93 WHERE NhomQuyenId=@G AND ControllerName='congtac_phuongtien';

/* -------- KIỂM TRA -------- */
SELECT ControllerName, TenGoi, Sort, CASE WHEN IsShowMenu=1 THEN N'hiện' ELSE N'ẩn' END AS Hien
FROM SYS_MENU WHERE NhomQuyenId=@G ORDER BY Sort;

/* ============================================================
   PHỤC HỒI: UPDATE m SET m.Sort=b.Sort FROM SYS_MENU m
   JOIN dbo._bk_SYS_MENU_danhmuc_sort_20261208 b ON b.ControllerName=m.ControllerName
   WHERE m.NhomQuyenId='26C0A9B6-F8DD-445B-AA1A-F80A0DECFD78';
   ============================================================ */

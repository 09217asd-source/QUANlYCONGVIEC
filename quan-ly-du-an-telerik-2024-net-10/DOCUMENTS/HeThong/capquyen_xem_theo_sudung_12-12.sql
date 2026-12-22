/* =====================================================================================================================
   capquyen_xem_theo_suudung_12-12.sql — cấp lại quyền XEM cho người ĐÃ DÙNG màn (nhật ký HT_SUDUNG_LOG 07–12/12 PROD) nhưng nay thiếu Xem
   (sau bộ phân quyền chung 12/12 + khoá quản trị / danh mục 07–09/12). Chủ dự án 12/12 tối: «dựa vào những lượt truy cập này… những người trước đó
   đã dùng thì hãy phân quyền cho họ dùng» → chọn Nhóm 1 (nghiệp vụ) + Nhóm 2 (quản trị / danh mục), KHÔNG Nhóm 3 (hạn chế riêng hienltt giữ nguyên).
   Cách cấp: HT_QUYEN_RIENG.MaThem |= 1 (bit Xem) từng người × chức năng; hạn chế riêng MaBo giữ nguyên (người đang bị bỏ Xem không có trong danh sách).
   Lịch sử: HT_QUYEN_RIENG_LS một lô, lý do «capxem-sudung-1212». Chạy lại: chỉ ghi dòng còn thiếu.
   Đã chạy: DEV 12/12/2026 (63 chỗ, lô 10AD3448-4327-4C98-A80D-6DCF97F68D25) · PROD 12/12/2026 (74 chỗ / 73 dòng mới, lô 5BCBCE89-3017-4C2B-8856-A137B5F97AB3,
   sao lưu _bk_HT_QUYEN_RIENG_capxem_20261212; kiểm sp_HT_UYQUYEN_QuyenHieuLuc 74/74 có Xem) — chủ dự án chọn «DEV rồi PROD».
   PHỤC HỒI: khối cuối tệp (chú thích) — trả MaThem về MaThemCu theo lô, xoá dòng tạo mới.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_capxem_20261212') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_capxem_20261212 FROM dbo.HT_QUYEN_RIENG;

DECLARE @ds TABLE (UserName VARCHAR(100), ControllerName VARCHAR(200), Nhom INT);
INSERT @ds VALUES
    ('ceo','caidatbaomatcontroller',2),
    ('ceo','cauhinhhethongcontroller',2),
    ('ceo','chudautucontroller',2),
    ('ceo','congvieccontroller',2),
    ('ceo','congviectronggiaidoancontroller',2),
    ('ceo','dantoccontroller',2),
    ('ceo','hanghoacontroller',2),
    ('ceo','kehoachmau_chitietcontroller',2),
    ('ceo','loaitaichinhcontroller',2),
    ('ceo','loaitaikhoancontroller',2),
    ('ceo','nhacungcapcontroller',2),
    ('ceo','nhatky_theodoisudungcontroller',2),
    ('ceo','nhatkycontroller',2),
    ('ceo','quanlyxecontroller',2),
    ('ceo','taikhoanchuyencontroller',2),
    ('ceo','taikhoancontroller',2),
    ('ceo','thongtinnhansu_khaibaotochuccontroller',2),
    ('ceo','vaitrocontroller',2),
    ('hienltt','chudautucontroller',2),
    ('hieutc','home_dashboardtongcontroller',1),
    ('hoantt','xulycongviec_menubaocaonhanhcontroller',1),
    ('huongltt','chamcongnhansuchinhlycontroller',1),
    ('khuyendm','chamcongchinhlycontroller',1),
    ('khuyendm','thongtinnhansu_khaibaotochuccontroller',2),
    ('khuyendm','xulycongviec_menubaocaonhanhcontroller',1),
    ('kimnta','dashboardcongvieccontroller',1),
    ('kimnta','dashboardduancontroller',1),
    ('kimnta','dashboardnhansucontroller',1),
    ('kimnta','hosoduancontroller',1),
    ('kimnta','kehoachcontroller',1),
    ('kimnta','quanlychamcongcontroller',1),
    ('kimnta','quanlychungtucontroller',1),
    ('kimnta','quanlyvanbandencontroller',1),
    ('kimnta','thongtinnhansucontroller',1),
    ('nhidh','xulycongviec_menubaocaonhanhcontroller',1),
    ('quypx','dashboardcongvieccontroller',1),
    ('quypx','xulycongviec_menubaocaonhanhcontroller',1),
    ('sontc','chudautucontroller',2),
    ('sontc','khenthuongkyluatcontroller',1),
    ('sontc','taikhoancontroller',2),
    ('sontc','thongtinnhansu_diemdanhgiacontroller',1),
    ('sontc','thongtinnhansu_tongquannhansucontroller',1),
    ('sontc','thongtinnhansucontroller',1),
    ('tannd','xulycongviec_menubaocaonhanhcontroller',1),
    ('thanglv','dashboardcongvieccontroller',1),
    ('thanglv','xulycongviec_menubaocaonhanhcontroller',1),
    ('thaoltt','thongtinnhansu_diemdanhgiacontroller',1),
    ('thaoltt','thongtinnhansu_quychekpicontroller',1),
    ('thaoltt','thongtinnhansucontroller',1),
    ('thaoltt88','bangluongcontroller',1),
    ('thaoltt88','congvieccontroller',2),
    ('thaoltt88','dashboardcongvieccontroller',1),
    ('thaoltt88','hosoduancontroller',1),
    ('thaoltt88','ketoancontroller',1),
    ('thaoltt88','thongkesogiocongcontroller',1),
    ('thaoltt88','xulycongviec_menubaocaonhanhcontroller',1),
    ('thoinv','hosoduancontroller',1),
    ('thoinv','quanlychamcongcontroller',1),
    ('thoinv','thongtintaisancontroller',2),
    ('tramttb','cauhinhhethongcontroller',2),
    ('tramttb','chiphiduancontroller',1),
    ('tramttb','dashboardcongvieccontroller',1),
    ('tramttb','ghinhanchiphithucteduancontroller',1),
    ('tramttb','kehoachchiphicontroller',1),
    ('tramttb','thongkebaocaocongvieccontroller',1),
    ('tramttb','xulycongviec_menubaocaonhanhcontroller',1),
    ('tuantm','xulycongviec_menubaocaonhanhcontroller',1),
    ('vietlq','taikhoanchuyencontroller',2),
    ('vuhn','quanlychamcongcontroller',1),
    ('vunht','baocaonhansucongvieccontroller',1),
    ('vunht','dashboardcongvieccontroller',1),
    ('vunht','luong_tongthunhapcontroller',1),
    ('vunht','xulycongviec_menubaocaonhanhcontroller',1),
    ('vunx','chamcongnhansuchinhlycontroller',1);

DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @ly NVARCHAR(400) = N'capxem-sudung-1212: đã dùng màn (nhật ký sử dụng 07–12/12) — chủ dự án cho dùng lại';
DECLARE @x TABLE (TaiKhoanId UNIQUEIDENTIFIER, ControllerName VARCHAR(200), CoDong BIT, MaBo INT, MaThemCu INT);
INSERT @x
SELECT T.Id, D.ControllerName, CASE WHEN R.TaiKhoanId IS NULL THEN 0 ELSE 1 END, ISNULL(R.MaBo, 0), ISNULL(R.MaThem, 0)
FROM @ds D
JOIN dbo.TAIKHOAN T ON LOWER(T.UserName) = D.UserName
JOIN dbo.SYS_MENU M ON LOWER(M.ControllerName) = D.ControllerName
LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = T.Id AND LOWER(R.ControllerName) = D.ControllerName
WHERE ISNULL(R.MaThem, 0) & 1 = 0 AND ISNULL(R.MaBo, 0) & 1 = 0;

BEGIN TRAN;
INSERT dbo.HT_QUYEN_RIENG_LS (Id, Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, LyDo, Nguoi, Luc, DaPhucHoi, MaThemCu, MaThemMoi)
SELECT NEWID(), @lo, TaiKhoanId, ControllerName, MaBo, MaBo, @ly + CASE WHEN CoDong = 0 THEN N' [mới]' ELSE N'' END, 'claude:capxem-1212', GETDATE(), 0, MaThemCu, MaThemCu | 1 FROM @x;
UPDATE R SET MaThem = R.MaThem | 1, NguoiSua = 'claude:capxem-1212', NgaySua = GETDATE(), LyDo = LEFT(ISNULL(R.LyDo + N' · ', N'') + @ly, 400)
FROM dbo.HT_QUYEN_RIENG R JOIN @x X ON X.TaiKhoanId = R.TaiKhoanId AND LOWER(R.ControllerName) = X.ControllerName WHERE X.CoDong = 1;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT TaiKhoanId, ControllerName, 0, @ly, 'claude:capxem-1212', GETDATE(), 1 FROM @x WHERE CoDong = 0;
COMMIT;
SELECT CAST(@lo AS VARCHAR(36)) AS Lo, COUNT(*) AS SoDong, SUM(CASE WHEN CoDong = 0 THEN 1 ELSE 0 END) AS DongMoi FROM @x;
GO

/* PHỤC HỒI (thay <LO> bằng mã lô in ra khi chạy):
SET XACT_ABORT ON; BEGIN TRAN;
DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN dbo.HT_QUYEN_RIENG_LS L ON L.TaiKhoanId = R.TaiKhoanId AND L.ControllerName = R.ControllerName
 WHERE L.Lo = '<LO>' AND L.LyDo LIKE N'%[[]mới]' AND R.MaBo = 0 AND R.MaThem = 1;
UPDATE R SET MaThem = L.MaThemCu FROM dbo.HT_QUYEN_RIENG R JOIN dbo.HT_QUYEN_RIENG_LS L ON L.TaiKhoanId = R.TaiKhoanId AND L.ControllerName = R.ControllerName
 WHERE L.Lo = '<LO>';
UPDATE dbo.HT_QUYEN_RIENG_LS SET DaPhucHoi = 1, NguoiPhucHoi = 'claude', LucPhucHoi = GETDATE() WHERE Lo = '<LO>';
COMMIT;
*/

/* ============================================================================
   13/12/2026 — «03. Chấm công – Thu nhập» (Quản lý nhân sự) thành nhóm con 6 chức năng như hình chủ dự án
   Chủ dự án: «Sửa lại chức năng Chấm công – Thu nhập (đang có trong nhóm Quản lý Nhân sự) thành các chức năng con như hình.
   Mỗi hình là một chức năng riêng và là con của nhóm Chấm công – Thu nhập» → chọn «Menu 6 mục như hình».
     1 Chấm công      chamcongnhanvien_chamcongtuancontroller   (đã có)  /ChamCongNhanVien/ChamCongTuan
     2 Tổng thu nhập  luong_thunhapcontroller                    (đổi tên «Thu nhập»)  /Luong/ThuNhap
     3 Tiền lương     luong_tienluongcontroller                  (đã có)  /Luong/TienLuong
     4 Tiền công      chamcongnhanvien_sanluongthunhapcontroller (CHUYỂN từ nhóm Chấm công – Sản lượng dự án, đổi tên «Sản lượng – Thu nhập»)
                      — màn quy trình 6 bước Tổng hợp chấm công · Chấm sản lượng · So sánh KH–TT · Tính tiền công · Bảng kê · Chuyển khoản MB
     5 Bảo hiểm       luong_pbaohiemcontroller                   (MỚI, chỉ Xem) /Luong/PBaoHiem — trước chỉ là liên kết, không có dòng chức năng
     6 Duyệt OT       chamcongnhanvien_dangkyotcontroller        (đổi tên «Đăng ký làm thêm ngoài giờ») /ChamCongNhanVien/DangKyOT
   Các chức năng khác của nhóm 03 giữ nguyên quyền, chỉ dời Sort ra sau (menu trái mới chỉ hiện 6 mục trên; còn lại ở thanh lối vào + Ctrl+K,
   sb-khung.js NHOM_CON «03» hien). Quyền 5 chức năng có sẵn KHÔNG đổi.
   «Bảo hiểm»: cấp sẵn Xem (CHỈ khi dòng vừa thêm) cho vai trò / quyền riêng đang có Xem Lương (payrollcontroller / luong_dulieucontroller)
   hoặc Phiếu lương (phieuinluongcontroller) — nguồn dữ liệu bảng kê trích nộp là dữ liệu lương; + Admin · Toàn quyền đủ 6 thao tác.
   FE: ChanTheoDong('luong_pbaohiemcontroller') — CSDL chưa có dòng thì không chặn.
   Idempotent. Sao lưu _bk_SYS_MENU_cctn6_20261213.
   ĐÃ CHẠY: DEV 13/12/2026 (15 tài khoản có Xem Bảo hiểm; 1 quyền riêng tramttb) · PROD 13/12/2026 (12 tài khoản có Xem Bảo hiểm; 1 quyền riêng tramttb)
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tienluongcontroller');
IF @Nhom IS NULL THROW 50001, N'Không thấy nhóm «03. Chấm công – Thu nhập».', 1;

IF OBJECT_ID('dbo._bk_SYS_MENU_cctn6_20261213') IS NULL
    SELECT ControllerName, TenGoi, NhomQuyenId, Sort, IsShowMenu INTO dbo._bk_SYS_MENU_cctn6_20261213
    FROM dbo.SYS_MENU WHERE NhomQuyenId = @Nhom OR ControllerName = 'chamcongnhanvien_sanluongthunhapcontroller';

BEGIN TRAN;
-- chức năng khác của nhóm: Sort ra sau 6 mục (giữ thứ tự tương đối)
UPDATE m SET Sort = b.Sort + 10
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_cctn6_20261213 b ON b.ControllerName = m.ControllerName
WHERE m.NhomQuyenId = @Nhom AND m.Sort = b.Sort AND b.Sort < 10
  AND m.ControllerName NOT IN ('chamcongnhanvien_chamcongtuancontroller','luong_thunhapcontroller','luong_tienluongcontroller',
                               'chamcongnhanvien_sanluongthunhapcontroller','luong_pbaohiemcontroller','chamcongnhanvien_dangkyotcontroller');

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_pbaohiemcontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('luong_pbaohiemcontroller', 'luong', 'pbaohiem', N'Bảo hiểm', @Nhom, 5, 1, 0, 0, 0, 0, 0, 1, 1);

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), v.Id, 'luong_pbaohiemcontroller', 1, 0, 0, 0, 0, 0
    FROM dbo.VAITRO v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.Ma, '') <> 'ADMIN_TOANQUYEN'
      AND EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.IsXem = 1
                  AND p.ControllerName IN ('payrollcontroller', 'luong_dulieucontroller', 'phieuinluongcontroller'));
    PRINT N'Bảo hiểm — cấp Xem: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' vai trò';

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), v.Id, 'luong_pbaohiemcontroller', 1, 1, 1, 1, 1, 1 FROM dbo.VAITRO v
    WHERE v.Ma = 'ADMIN_TOANQUYEN' AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'luong_pbaohiemcontroller');
END

UPDATE m SET NhomQuyenId = @Nhom, TenGoi = v.Ten, Sort = v.Sort
FROM dbo.SYS_MENU m JOIN (VALUES
    ('chamcongnhanvien_chamcongtuancontroller',    N'Chấm công',     1),
    ('luong_thunhapcontroller',                    N'Tổng thu nhập', 2),
    ('luong_tienluongcontroller',                  N'Tiền lương',    3),
    ('chamcongnhanvien_sanluongthunhapcontroller', N'Tiền công',     4),
    ('luong_pbaohiemcontroller',                   N'Bảo hiểm',      5),
    ('chamcongnhanvien_dangkyotcontroller',        N'Duyệt OT',      6)) v(Ma, Ten, Sort) ON v.Ma = m.ControllerName;
COMMIT;
GO

/* «Bảo hiểm» cho người có Xem Lương / Phiếu lương qua QUYỀN RIÊNG (không qua vai trò) — sp_HT_QuyenRieng_Luu (nhật ký, lô phục hồi). Một lần. */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG_LS WHERE ControllerName = 'luong_pbaohiemcontroller' AND LyDo LIKE N'%[[]baohiem-1312]%')
BEGIN
    DECLARE @Ma varchar(100) = 'luong_pbaohiemcontroller';
    DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256));
    INSERT @Cap
    SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL
      AND dbo.fn_HT_QuyenRieng_MienTru(a.UserName) = 0
      AND (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'phieuinluongcontroller')) & 1 = 1
      AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, @Ma) & 1 = 0;
    DECLARE @Id uniqueidentifier, @Json nvarchar(max);
    DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
    DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
        SELECT c.TaiKhoanId, (SELECT @Ma AS c, 1 | ISNULL(r.MaThem, 0) AS t FOR JSON PATH)
        FROM @Cap c LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c.TaiKhoanId AND r.ControllerName = @Ma;
    OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
            @iLyDo = N'13/12/2026 chủ dự án: chức năng «Bảo hiểm» (nhóm Chấm công – Thu nhập) cho tài khoản có quyền Lương / Phiếu lương [baohiem-1312]';
        FETCH NEXT FROM cu INTO @Id, @Json;
    END
    CLOSE cu; DEALLOCATE cu;
    SELECT CapRieng = (SELECT STRING_AGG(UserName, ', ') FROM @Cap);
END
GO

/* Kiểm (chỉ đọc):
SELECT ControllerName, TenGoi, Sort FROM dbo.SYS_MENU WHERE NhomQuyenId = (SELECT NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName='luong_tienluongcontroller') ORDER BY Sort;
SELECT a.UserName FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted,0)=0 AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName,'luong_pbaohiemcontroller') & 1 = 1;

   PHỤC HỒI:
UPDATE m SET TenGoi = b.TenGoi, NhomQuyenId = b.NhomQuyenId, Sort = b.Sort FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_cctn6_20261213 b ON b.ControllerName = m.ControllerName;
-- bỏ chức năng Bảo hiểm (mở lại như cũ: không chặn): quyền riêng gỡ bằng lô phục hồi HT_QUYEN_RIENG_LS LyDo [baohiem-1312], rồi
DELETE dbo.PHANQUYEN WHERE ControllerName = 'luong_pbaohiemcontroller'; DELETE dbo.SYS_MENU WHERE ControllerName = 'luong_pbaohiemcontroller';
*/

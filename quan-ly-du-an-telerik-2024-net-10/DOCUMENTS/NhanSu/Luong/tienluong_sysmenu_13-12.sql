/* ============================================================================
   «Tiền lương» — chức năng SYS_MENU mở màn quy trình lương 6 bước (13/12/2026)
   Chủ dự án 13/12: «trong nhóm Quản lý nhân sự thêm chức năng Tiền lương cho tài khoản có chức năng kế toán: gồm 6 màn hình
   (mở trong cùng 1 view, không phải mở cửa sổ popup)» + hàng nút Lập bảng lương · Nhập giờ công OT · Tính thêm giờ · Tính lương chuẩn ·
   Duyệt bảng lương · Thanh toán.
   Màn: /Luong/TienLuong (FE LuongController.TienLuong.cs, Views/Luong/TienLuong.cshtml, sb-tienluong.js/.css). Chỉ là cửa sổ nhìn vào
   dữ liệu lương sẵn có (Sổ lương, bảng lương tháng, duyệt lương, kỳ chi trả) + nút gọi đúng hành động sẵn có — KHÔNG thủ tục / bảng mới.
     luong_tienluongcontroller  «Tiền lương»  luong/tienluong  IsShowMenu = 1, chỉ Xem (CoXem = 1; thao tác theo quyền màn lương sẵn có, BE kiểm).
   Cấp sẵn Xem (CHỈ khi dòng vừa thêm — chạy lại không cấp lại cho người admin đã tắt) cho vai trò đang có Xem
   «Lương hàng tháng» (payrollcontroller) hoặc vai trò Kế toán (Ma KE_TOAN / tên «Nhóm · Tài chính – Kế toán…» có Xem ketoancontroller)
   + Admin · Toàn quyền (ADMIN_TOANQUYEN, đủ 6 thao tác như mọi dòng mới). Admin bật / tắt ở /VaiTro.
   Nhóm menu: tạm đặt CÙNG NHÓM với luong_tongthunhapcontroller («Quản lý Nhân sự › 03. Chấm công – Thu nhập»), Sort 2 — phiên cha gom menu
   (KHÔNG sửa nhóm menu / sb-menu-bocuc.js ở script này).
   FE: ChanTheoDong('luong_tienluongcontroller') — CSDL chưa có dòng thì không chặn.
   Idempotent.
   ĐÃ CHẠY DEV 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD») — 7 TK: admin, ceo, hailq, hienltt, hieutc, thaoltt88, tramttb
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Ma varchar(100) = 'luong_tienluongcontroller';
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
IF @Nhom IS NULL SET @Nhom = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'payrollcontroller');
IF @Nhom IS NULL THROW 50001, N'Không thấy nhóm menu Chấm công – Thu nhập / Lương.', 1;

BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'luong', 'tienluong', N'Tiền lương', @Nhom, 2, 1, 0, 0, 0, 0, 0, 1, 1);

    -- vai trò đang có Xem Lương hàng tháng, hoặc vai trò Kế toán
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), v.Id, @Ma, 1, 0, 0, 0, 0, 0
    FROM dbo.VAITRO v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.Ma, '') <> 'ADMIN_TOANQUYEN'
      AND (EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = 'payrollcontroller' AND p.IsXem = 1)
           OR (EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = 'ketoancontroller' AND p.IsXem = 1)
               AND (v.Ma = 'KE_TOAN' OR v.TenGoi LIKE N'Nhóm · Tài chính – Kế toán%')))
      AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = @Ma);
    PRINT N'Cấp Xem: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' vai trò';

    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), v.Id, @Ma, 1, 1, 1, 1, 1, 1 FROM dbo.VAITRO v
    WHERE v.Ma = 'ADMIN_TOANQUYEN' AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = @Ma);
END
COMMIT;
GO

/* Người có Xem Lương hàng tháng / Kế toán qua QUYỀN RIÊNG (không qua vai trò, vd tramttb, thaoltt88) → cấp Xem «Tiền lương» bằng
   sp_HT_QuyenRieng_Luu (nhật ký HT_QUYEN_RIENG_LS, lô phục hồi). Chỉ chạy MỘT lần (dấu «[tienluong-1312]» trong LyDo nhật ký). */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG_LS WHERE ControllerName = 'luong_tienluongcontroller' AND LyDo LIKE N'%[[]tienluong-1312]%')
BEGIN
    DECLARE @Ma varchar(100) = 'luong_tienluongcontroller';
    DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256));
    INSERT @Cap
    SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL
      AND dbo.fn_HT_QuyenRieng_MienTru(a.UserName) = 0
      AND (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'ketoancontroller')) & 1 = 1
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
            @iLyDo = N'13/12/2026 chủ dự án: chức năng «Tiền lương» cho tài khoản có quyền Lương / Kế toán (cấp sẵn Xem) [tienluong-1312]';
        FETCH NEXT FROM cu INTO @Id, @Json;
    END
    CLOSE cu; DEALLOCATE cu;
    SELECT CapRieng = (SELECT STRING_AGG(UserName, ', ') FROM @Cap);
END
GO

/* Kiểm (chỉ đọc):
SELECT v.TenGoi, p.* FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId WHERE p.ControllerName = 'luong_tienluongcontroller';
SELECT a.UserName FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_tienluongcontroller') & 1 = 1;
*/
/* PHỤC HỒI (cấp riêng: phục hồi theo lô ở /VaiTro › Lịch sử thay đổi, hoặc xoá thẳng như dưới):
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'luong_tienluongcontroller';
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'luong_tienluongcontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'luong_tienluongcontroller';
*/

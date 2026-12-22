/* 01/12/2026 — SỔ LƯƠNG LỌC THEO ĐƠN VỊ: tên công ty ở đầu các sheet = tên đơn vị (DM_DONVI.TenGoi); chọn đơn vị thì mọi sheet
   chỉ còn nhân sự của đơn vị đó (THONGTINNHANSU.DonViId) và các dòng tổng tính lại. Giờ công truyền @iDonViId như trang thống kê.
   Cầu nối /Payroll/TncnApi/ns-donvi. Chỉ đọc. Giống nhau PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DonVi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @DvNguoi UNIQUEIDENTIFIER = (SELECT TOP 1 t.DonViId FROM dbo.TAIKHOAN t WHERE t.UserName = @Nguoi);
    SELECT (SELECT
        DonViNguoi = @DvNguoi,
        DonVi = JSON_QUERY((SELECT d.Id, d.TenGoi, d.DiaChi, d.MaSoThue, IsDefault = ISNULL(d.IsDefault, 0),
                    SoNhanSu = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.DonViId = d.Id AND ISNULL(n.IsDeleted, 0) = 0)
             FROM dbo.DM_DONVI d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY ISNULL(d.IsDefault, 0) DESC, d.TenGoi FOR JSON PATH)),
        NhanSu = JSON_QUERY((SELECT n.Id, n.HoTen, n.MaNhanSu, n.DonViId, n.ThuTu, n.LoaiNhanVienId,   -- ThuTu = thứ tự danh sách như file lương
                    -- [01/12] Mã NS hiển thị = tên đăng nhập (TAIKHOAN.UserName) của chính người đó; không có tài khoản → MaNhanSu (mặc định)
                    UserName = (SELECT TOP 1 t.UserName FROM dbo.TAIKHOAN t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY ISNULL(t.IsActived, 1) DESC, t.NgayTao),
                    GhiNhanSan = JSON_QUERY(CASE WHEN OBJECT_ID('dbo.HR_LUONG_GHINHAN_DUOISAN') IS NULL THEN NULL ELSE (SELECT gn.TuNgay, gn.DenNgay, gn.LyDo, gn.NguoiTao, NgayTao = CONVERT(VARCHAR(16), gn.NgayTao, 120)
                                 FROM dbo.HR_LUONG_GHINHAN_DUOISAN gn WHERE gn.NhanSuId = n.Id AND gn.IsDeleted = 0 FOR JSON PATH) END),   -- [01/12] ghi nhận lương dưới mức sàn (không đổi)
                    LinhHoat = CAST(CASE WHEN OBJECT_ID('dbo.HR_LUONG_LINHHOAT') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = n.Id) THEN 1 ELSE 0 END AS BIT),   -- [01/12] lương linh hoạt: không áp mức sàn
                    MaNS = COALESCE((SELECT TOP 1 NULLIF(LTRIM(RTRIM(t.UserName)), N'') FROM dbo.TAIKHOAN t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY ISNULL(t.IsActived, 1) DESC, t.NgayTao), n.MaNhanSu),
                    TaiKhoanId = (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE t.NhanSuId = n.Id),
                    -- [01/12] đánh dấu nhân sự ĐÃ NGHỈ (hiện tại) khi xem tháng cũ: hết hợp đồng trước hôm nay hoặc hồ sơ ngừng hoạt động
                    -- [01/12] theo đợt làm việc (nghỉ → làm lại → nghỉ): hôm nay không còn làm = đã nghỉ; Dot = «từ|đến;…» để sheet ẩn người không làm trong tháng đang xem
                    DaNghi = CAST(CASE WHEN (SELECT CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, CAST(GETDATE() AS DATE), CAST(GETDATE() AS DATE))) = 1 THEN 0 ELSE 1 END AS BIT),
                    NgayNghi = COALESCE((SELECT TOP 1 CONVERT(VARCHAR(10), d.DenNgay, 23) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 ORDER BY d.TuNgay DESC), CONVERT(VARCHAR(10), n.NgayKetThucHopDong, 23)),
                    Dot = (SELECT STRING_AGG(CONCAT(CONVERT(VARCHAR(10), d.TuNgay, 23), '|', CONVERT(VARCHAR(10), d.DenNgay, 23), '|', CONVERT(VARCHAR(36), d.DonViId)), ';') WITHIN GROUP (ORDER BY d.TuNgay)   -- từ|đến|công ty
                           FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0),
                    -- [01/12] đơn vị khác trả hộ theo tháng: «từ|đến|đơn vị;…» (yyyymm) — lọc đơn vị chi trả vẫn thấy người này, có nhãn
                    TraHo = (SELECT STRING_AGG(CONCAT(c.TuThang, '|', c.DenThang, '|', CONVERT(VARCHAR(36), c.DonViId)), ';') FROM dbo.HR_LUONG_DONVI_CHITRA c WHERE c.NhanSuId = n.Id AND c.IsDeleted = 0),
                    TenDonVi = (SELECT LTRIM(RTRIM(v.TenGoi)) FROM dbo.DM_DONVI v WHERE v.Id = n.DonViId)
             FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 FOR JSON PATH))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

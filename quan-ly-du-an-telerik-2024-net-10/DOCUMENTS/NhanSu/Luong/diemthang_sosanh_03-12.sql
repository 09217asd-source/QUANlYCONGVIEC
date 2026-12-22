/* =====================================================================================================================
   03/12/2026 — ĐIỂM TÍCH LUỸ SO SÁNH (trang chủ › tab Điểm tích luỹ): ngoài điểm cá nhân, biểu đồ của TẤT CẢ người được trả lương
   trong tháng — nhân viên (NV) và cộng tác viên (CTV) theo HR_TRALUONG_THANG — để nhìn so sánh, đánh giá.
   - Điểm tháng: tháng đã chốt lấy HR_DIEMTHANG; chưa chốt thì tính xem trước sp_DIEMTHANG_Tinh @iGhi = 0 (KHÔNG ghi).
   - Danh sách người: trả lương tháng đó; tháng chưa có bảng trả lương thì lấy tháng gần nhất trước đó.
   - Tích luỹ năm: tổng DiemTichLuy đã lưu trong năm (HR_DIEMTHANG) + tích luỹ tạm tính của tháng đang xem nếu tháng đó chưa lưu.
   Chỉ đọc. CREATE OR ALTER — y hệt PROD + DEV.
   04/12/2026: thêm cột ChucVu (DM_CHUCVU.TenChucVu), TaiKhoan (UserName) — hiển thị dòng phụ dưới tên. Đã chạy DEV + PROD 04/12 (md5 OBJECT_DEFINITION khớp E3D82437…).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_SoSanh
    @iUserName VARCHAR(256), @iNam INT = NULL, @iThang INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hn DATE = GETDATE();
    SET @iNam = ISNULL(@iNam, YEAR(@hn)); SET @iThang = ISNULL(@iThang, CASE WHEN @iNam = YEAR(@hn) THEN MONTH(@hn) ELSE 12 END);
    -- tháng trả lương dùng để lấy danh sách người
    DECLARE @thTL INT = (SELECT MAX(Thang) FROM dbo.HR_TRALUONG_THANG WHERE Nam = @iNam AND Thang <= @iThang AND ISNULL(IsDeleted, 0) = 0);
    SELECT DISTINCT r.NhanSuId, r.Loai INTO #tl FROM dbo.HR_TRALUONG_THANG r WHERE r.Nam = @iNam AND r.Thang = @thTL AND ISNULL(r.IsDeleted, 0) = 0;

    CREATE TABLE #kq (TaiKhoanId UNIQUEIDENTIFIER, UserName VARCHAR(256), DiemCong DECIMAL(9, 2), DiemTru DECIMAL(9, 2), DiemPhuLuc DECIMAL(9, 2), Diem DECIMAL(9, 2), XepLoai VARCHAR(5),
                      DiemLiet BIT, SoViec INT, GioCong DECIMAL(12, 2), HeSo DECIMAL(9, 4), DiemTichLuy DECIMAL(12, 2), ChiTietJson NVARCHAR(MAX));
    BEGIN TRY
        INSERT #kq EXEC dbo.sp_DIEMTHANG_Tinh @iNam = @iNam, @iThang = @iThang, @iTaiKhoanId = NULL, @iGhi = 0;
    END TRY BEGIN CATCH END CATCH;   -- chưa có thang điểm hiệu lực: vẫn trả danh sách, điểm lấy từ bản đã lưu

    SELECT tk.TaiKhoanId, tl.NhanSuId, ISNULL(tk.HoTen, ns.HoTen) HoTen, tl.Loai, pb.TenGoi PhongBan, cv.TenChucVu ChucVu, tk.UserName TaiKhoan,   -- 04/12: + chức vụ, tài khoản (dòng phụ dưới tên)
           COALESCE(ch.Diem, k.Diem) Diem, COALESCE(ch.XepLoai, k.XepLoai) XepLoai, CAST(CASE WHEN ch.Id IS NOT NULL THEN 1 ELSE 0 END AS BIT) DaChot,
           COALESCE(ch.GioCong, k.GioCong) GioCong, COALESCE(ch.DiemTichLuy, k.DiemTichLuy) TichLuyThang,
           ISNULL((SELECT SUM(ISNULL(d.DiemTichLuy, 0)) FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = tk.TaiKhoanId AND d.Nam = @iNam AND d.Thang <> @iThang), 0)
             + ISNULL(COALESCE(ch.DiemTichLuy, k.DiemTichLuy), 0) TichLuyNam,
           CAST(CASE WHEN tk.UserName = @iUserName THEN 1 ELSE 0 END AS BIT) LaToi
    FROM #tl tl
    JOIN dbo.THONGTINNHANSU ns ON ns.Id = tl.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ns.ChucVuId
    OUTER APPLY (SELECT TOP 1 m.TaiKhoanId, m.HoTen, m.UserName FROM dbo.fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId = tl.NhanSuId) tk
    LEFT JOIN #kq k ON k.TaiKhoanId = tk.TaiKhoanId
    LEFT JOIN dbo.HR_DIEMTHANG ch ON ch.TaiKhoanId = tk.TaiKhoanId AND ch.Nam = @iNam AND ch.Thang = @iThang AND ch.TrangThai = 1
    ORDER BY tl.Loai DESC, COALESCE(ch.Diem, k.Diem) DESC;
    SELECT @iNam Nam, @iThang Thang, @thTL ThangTraLuong;
END
GO

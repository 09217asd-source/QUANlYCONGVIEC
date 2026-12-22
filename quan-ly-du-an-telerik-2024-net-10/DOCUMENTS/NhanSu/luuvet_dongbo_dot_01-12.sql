/* 01/12/2026 — sp_HR_NhanSu_LuuVet: thêm vết «Công ty (đơn vị)» + ĐỒNG BỘ ĐỢT LÀM VIỆC từ hồ sơ (sửa trên form hồ sơ vẫn giữ lịch sử làm việc theo thời gian).
   Bản PROD; DEV áp cùng phần bổ sung trên định nghĩa của DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_LuuVet
    @NhanSuId UNIQUEIDENTIFIER = NULL, @Nguoi NVARCHAR(256) = NULL, @Nguon NVARCHAR(50) = N'ho-so'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    ;WITH HT AS
    (
        SELECT n.Id AS NhanSuId, v.Truong, v.TenTruong, v.GiaTri, v.HienThi, n.NguoiSua, n.NgayVaoCty
        FROM dbo.THONGTINNHANSU n
        LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
        CROSS APPLY (VALUES
            (N'LoaiNhanVienId', N'Loại nhân viên', CAST(n.LoaiNhanVienId AS NVARCHAR(500)),
                CASE n.LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
                     WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Trả lương theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' END),
            (N'IsChamCong', N'Chấm công', CAST(CAST(n.IsChamCong AS INT) AS NVARCHAR(500)), CASE WHEN n.IsChamCong = 0 THEN N'Không' WHEN n.IsChamCong = 1 THEN N'Có' END),
            (N'ChucVuId', N'Chức vụ', CAST(n.ChucVuId AS NVARCHAR(500)), cv.TenChucVu),
            (N'PhongBanId', N'Phòng ban', CAST(n.PhongBanId AS NVARCHAR(500)), pb.TenGoi),
            (N'DonViId', N'Công ty (đơn vị)', CAST(n.DonViId AS NVARCHAR(500)), (SELECT LTRIM(RTRIM(v.TenGoi)) FROM dbo.DM_DONVI v WHERE v.Id = n.DonViId)),
            (N'MucLuong', N'Mức lương (hồ sơ)', CAST(n.MucLuong AS NVARCHAR(500)), FORMAT(n.MucLuong, N'#,##0')),
            (N'NgayVaoCty', N'Ngày vào công ty', CONVERT(NVARCHAR(10), n.NgayVaoCty, 23), CONVERT(NVARCHAR(10), n.NgayVaoCty, 103)),
            (N'NgayKetThucHopDong', N'Ngày kết thúc hợp đồng', CONVERT(NVARCHAR(10), n.NgayKetThucHopDong, 23), CONVERT(NVARCHAR(10), n.NgayKetThucHopDong, 103)),
            (N'IsActived', N'Đang làm việc', CAST(CAST(n.IsActived AS INT) AS NVARCHAR(500)), CASE WHEN n.IsActived = 0 THEN N'Đã nghỉ' ELSE N'Đang làm' END),
            (N'SoTaiKhoan', N'Số tài khoản', n.SoTaiKhoan, n.SoTaiKhoan),
            (N'NganHang', N'Ngân hàng', n.NganHang, n.NganHang),
            (N'ChuTaiKhoan', N'Chủ tài khoản', n.ChuTaiKhoan, n.ChuTaiKhoan),
            (N'HoTen', N'Họ tên', n.HoTen, n.HoTen),
            (N'MaNhanSu', N'Mã nhân sự', n.MaNhanSu, n.MaNhanSu)
        ) v (Truong, TenTruong, GiaTri, HienThi)
        WHERE ISNULL(n.IsDeleted, 0) = 0 AND (@NhanSuId IS NULL OR n.Id = @NhanSuId)
    )
    INSERT dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, TenTruong, GiaTriCu, GiaTriMoi, HienThiCu, HienThiMoi, NgayHieuLuc, Nguon, NguoiSua)
    SELECT h.NhanSuId, h.Truong, h.TenTruong, c.GiaTriMoi, h.GiaTri, c.HienThiMoi, h.HienThi,
           CASE WHEN c.Id IS NULL THEN ISNULL(CAST(h.NgayVaoCty AS DATE), @HomNay) ELSE @HomNay END,
           CASE WHEN c.Id IS NULL THEN N'khoitao' ELSE @Nguon END, COALESCE(@Nguoi, h.NguoiSua, N'he-thong')
    FROM HT h
    OUTER APPLY (SELECT TOP (1) l.Id, l.GiaTriMoi, l.HienThiMoi FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = h.NhanSuId AND l.Truong = h.Truong ORDER BY l.Id DESC) c
    WHERE c.Id IS NULL OR ISNULL(c.GiaTriMoi, N'∅') <> ISNULL(h.GiaTri, N'∅');

    -- Diễn biến loại nhân viên / chấm công theo ngày (bảng lương tháng dùng loại TẠI THÁNG)
    INSERT dbo.HR_NHANSU_DIENBIEN_LOAI (NhanSuId, TuNgay, LoaiNhanVienId, IsChamCong, GhiChu, Nguon, NguoiTao)
    SELECT n.Id, CASE WHEN h.Id IS NULL THEN CAST(ISNULL(n.NgayVaoCty, '2000-01-01') AS DATE) ELSE @HomNay END,
           n.LoaiNhanVienId, n.IsChamCong,
           CASE WHEN h.Id IS NULL THEN N'Nhân sự mới' ELSE N'Hồ sơ đổi: loại ' + ISNULL(CAST(h.LoaiNhanVienId AS NVARCHAR(5)), N'-') + N' → ' + ISNULL(CAST(n.LoaiNhanVienId AS NVARCHAR(5)), N'-') END,
           N'tudong', COALESCE(@Nguoi, n.NguoiSua, N'he-thong')
    FROM dbo.THONGTINNHANSU n
    OUTER APPLY (SELECT TOP (1) x.Id, x.LoaiNhanVienId, x.IsChamCong FROM dbo.HR_NHANSU_DIENBIEN_LOAI x
                 WHERE x.NhanSuId = n.Id AND x.IsDeleted = 0 AND x.TuNgay <= @HomNay ORDER BY x.TuNgay DESC, x.Id DESC) h
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND (@NhanSuId IS NULL OR n.Id = @NhanSuId)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DIENBIEN_LOAI f WHERE f.NhanSuId = n.Id AND f.IsDeleted = 0 AND f.TuNgay > @HomNay)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DIENBIEN_LOAI s WHERE s.NhanSuId = n.Id AND s.IsDeleted = 0 AND s.TuNgay = @HomNay AND h.Id IS NOT NULL
                        AND ISNULL(s.LoaiNhanVienId, -1) = ISNULL(n.LoaiNhanVienId, -1))
      AND (h.Id IS NULL OR ISNULL(h.LoaiNhanVienId, -1) <> ISNULL(n.LoaiNhanVienId, -1)
           OR ISNULL(CAST(h.IsChamCong AS INT), -1) <> ISNULL(CAST(n.IsChamCong AS INT), -1));
    DECLARE @SoDong INT = @@ROWCOUNT;

    /* [01/12] ĐỒNG BỘ ĐỢT LÀM VIỆC từ hồ sơ (sửa trực tiếp trên form hồ sơ vẫn giữ được lịch sử làm việc theo thời gian):
       a) chưa có đợt → tạo đợt từ hồ sơ  b) hồ sơ ngừng + có ngày nghỉ → khép đợt đang mở tại ngày nghỉ
       c) hồ sơ hoạt động lại mà các đợt đã khép (trước hôm nay) → mở đợt mới từ hôm nay (ghi chú «từ hồ sơ — kiểm tra ngày vào»)
       d) đổi công ty → khép đợt cũ hôm qua, mở đợt mới hôm nay ở công ty mới  e) chỉ 1 đợt khởi tạo mà ngày vào hồ sơ đổi → sửa ngày bắt đầu.
       sp_HR_NhanSu_DotLamViec đã đồng bộ hồ sơ trước khi gọi vết → các bước dưới đây không làm gì (không lặp). */
    INSERT dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay, DenNgay, LoaiNhanVienId, DonViId, GhiChu, Nguon, NguoiTao)
    SELECT n.Id, CAST(COALESCE(n.NgayVaoCty, n.NgayKyHopDong, n.NgayTao) AS DATE),
           CASE WHEN ISNULL(n.IsActived, 1) = 0 THEN CAST(n.NgayKetThucHopDong AS DATE) END, n.LoaiNhanVienId, n.DonViId, N'Tạo từ hồ sơ', 'hoso', COALESCE(@Nguoi, n.NguoiSua, N'he-thong')
    FROM dbo.THONGTINNHANSU n
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND (@NhanSuId IS NULL OR n.Id = @NhanSuId)
      AND (ISNULL(n.IsActived, 1) = 1 OR n.NgayKetThucHopDong IS NOT NULL)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0)
      AND (ISNULL(n.IsActived, 1) = 1 OR n.NgayKetThucHopDong >= CAST(COALESCE(n.NgayVaoCty, n.NgayKyHopDong, n.NgayTao) AS DATE));
    -- b) nghỉ trên hồ sơ
    UPDATE d SET DenNgay = CAST(n.NgayKetThucHopDong AS DATE), LyDoNghi = ISNULL(d.LyDoNghi, N'Nghỉ việc (cập nhật từ hồ sơ)'), NgaySua = GETDATE(), NguoiSua = COALESCE(@Nguoi, n.NguoiSua)
    FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
    WHERE d.IsDeleted = 0 AND d.DenNgay IS NULL AND (@NhanSuId IS NULL OR n.Id = @NhanSuId)
      AND ISNULL(n.IsActived, 1) = 0 AND n.NgayKetThucHopDong IS NOT NULL AND d.TuNgay <= CAST(n.NgayKetThucHopDong AS DATE);
    -- c) hoạt động lại trên hồ sơ
    INSERT dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay, LoaiNhanVienId, DonViId, GhiChu, Nguon, NguoiTao)
    SELECT n.Id, @HomNay, n.LoaiNhanVienId, n.DonViId, N'Vào làm lại (cập nhật từ hồ sơ — kiểm tra ngày vào)', 'hoso', COALESCE(@Nguoi, n.NguoiSua, N'he-thong')
    FROM dbo.THONGTINNHANSU n
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND (@NhanSuId IS NULL OR n.Id = @NhanSuId)
      AND ISNULL(n.IsActived, 1) = 1 AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong >= @HomNay)
      AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 AND (d.DenNgay IS NULL OR d.DenNgay >= @HomNay));
    -- d) đổi công ty
    DECLARE @doi TABLE (DotId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, DonViMoi UNIQUEIDENTIFIER, Loai INT);
    INSERT @doi SELECT d.Id, d.NhanSuId, d.TuNgay, n.DonViId, n.LoaiNhanVienId
    FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
    WHERE d.IsDeleted = 0 AND d.DenNgay IS NULL AND (@NhanSuId IS NULL OR n.Id = @NhanSuId)
      AND n.DonViId IS NOT NULL AND d.DonViId IS NOT NULL AND d.DonViId <> n.DonViId;
    UPDATE d SET DonViId = x.DonViMoi, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN @doi x ON x.DotId = d.Id WHERE x.TuNgay >= @HomNay;
    UPDATE d SET DenNgay = DATEADD(DAY, -1, @HomNay), LyDoNghi = N'Chuyển công ty', NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN @doi x ON x.DotId = d.Id WHERE x.TuNgay < @HomNay;
    INSERT dbo.HR_NHANSU_DOTLAMVIEC (NhanSuId, TuNgay, LoaiNhanVienId, DonViId, GhiChu, Nguon, NguoiTao)
    SELECT x.NhanSuId, @HomNay, x.Loai, x.DonViMoi, N'Chuyển công ty (cập nhật từ hồ sơ)', 'hoso', ISNULL(@Nguoi, N'he-thong') FROM @doi x WHERE x.TuNgay < @HomNay;
    UPDATE d SET DonViId = n.DonViId FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
    WHERE d.IsDeleted = 0 AND d.DonViId IS NULL AND n.DonViId IS NOT NULL AND (@NhanSuId IS NULL OR n.Id = @NhanSuId);
    -- e) sửa ngày vào khi mới có 1 đợt khởi tạo
    UPDATE d SET TuNgay = CAST(n.NgayVaoCty AS DATE), NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_NHANSU_DOTLAMVIEC d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
    WHERE d.IsDeleted = 0 AND d.Nguon IN ('khoitao', 'hoso') AND (@NhanSuId IS NULL OR n.Id = @NhanSuId) AND n.NgayVaoCty IS NOT NULL
      AND d.TuNgay <> CAST(n.NgayVaoCty AS DATE) AND (d.DenNgay IS NULL OR d.DenNgay >= CAST(n.NgayVaoCty AS DATE))
      AND (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC z WHERE z.NhanSuId = d.NhanSuId AND z.IsDeleted = 0) = 1;
    SELECT @SoDong AS SoDong;
END

GO

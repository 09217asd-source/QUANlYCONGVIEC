/* 01/12/2026 — LƯU VẾT THAY ĐỔI HỒ SƠ NHÂN SỰ để tính lương ĐÚNG Ở BẤT KỲ THỜI ĐIỂM NÀO.
   - HR_NHANSU_LICHSU: mỗi lần trường ảnh hưởng lương đổi giá trị → 1 dòng (cũ → mới, ngày hiệu lực, người sửa).
   - Loại nhân viên / chấm công còn ghi vào HR_NHANSU_DIENBIEN_LOAI (fn_HR_NhanSu_LoaiTaiNgay dùng cho bảng lương theo tháng).
   - Tham số lương đã có vết riêng theo ngày áp dụng: HR_LUONG_THAMSO_NHANSU; bậc lương: HR_QUATRINH_BACLUONG.
   - sp_HR_NhanSu_LuuVet @NhanSuId (NULL = tất cả): so hồ sơ hiện tại với vết gần nhất. Gọi sau khi lưu hồ sơ (C# Insert/Update),
     sau khi lưu chế độ trên Sổ lương, và trong CalculateAll (job đêm) → không bỏ sót thay đổi từ màn khác.
   - Không dùng trigger: EF Core 8 dùng OUTPUT khi lưu, trigger trên THONGTINNHANSU sẽ làm lỗi bản BE đang chạy.
   Chạy giống nhau trên PROD và DEV. */
IF OBJECT_ID('dbo.HR_NHANSU_LICHSU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_NHANSU_LICHSU
    (
        Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_NHANSU_LICHSU PRIMARY KEY,
        NhanSuId    UNIQUEIDENTIFIER NOT NULL,
        Truong      NVARCHAR(60)   NOT NULL,
        TenTruong   NVARCHAR(120)  NULL,
        GiaTriCu    NVARCHAR(500)  NULL,
        GiaTriMoi   NVARCHAR(500)  NULL,
        HienThiCu   NVARCHAR(500)  NULL,
        HienThiMoi  NVARCHAR(500)  NULL,
        NgayHieuLuc DATE           NOT NULL,
        Nguon       NVARCHAR(50)   NULL,
        NguoiSua    NVARCHAR(256)  NULL,
        NgaySua     DATETIME       NOT NULL DEFAULT GETDATE()
    );
    CREATE INDEX IX_HR_NHANSU_LICHSU_NS ON dbo.HR_NHANSU_LICHSU (NhanSuId, Truong, Id DESC);
END
GO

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
    SELECT @@ROWCOUNT AS SoDong;
END
GO

/* Vết lương của 1 nhân sự (tab «Lương hằng tháng» trong hồ sơ) — cầu nối /Payroll/TncnApi/ns-vet */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_VetLuong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER);
    SELECT (SELECT
        Loai = JSON_QUERY((SELECT TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), LoaiNhanVienId,
                    TenLoai = CASE LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
                                  WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' END,
                    IsChamCong, GhiChu, Nguon
             FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Id AND IsDeleted = 0 ORDER BY TuNgay DESC, Id DESC FOR JSON PATH)),
        ThamSo = JSON_QUERY((SELECT TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu
             FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @Id AND ISNULL(IsDeleted, 0) = 0 ORDER BY TuNgay DESC FOR JSON PATH)),
        LichSu = JSON_QUERY((SELECT TOP 100 TenTruong, HienThiCu, HienThiMoi, NgayHieuLuc = CONVERT(VARCHAR(10), NgayHieuLuc, 23), Nguon, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120)
             FROM dbo.HR_NHANSU_LICHSU WHERE NhanSuId = @Id AND Nguon <> N'khoitao' ORDER BY Id DESC FOR JSON PATH))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

-- Khởi tạo vết hiện trạng cho toàn bộ nhân sự (chạy lại không sinh trùng)
EXEC dbo.sp_HR_NhanSu_LuuVet @NhanSuId = NULL, @Nguoi = N'khoitao', @Nguon = N'khoitao';
GO

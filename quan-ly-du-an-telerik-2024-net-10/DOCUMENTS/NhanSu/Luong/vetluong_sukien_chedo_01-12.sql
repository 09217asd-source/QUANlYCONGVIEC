/* 01/12/2026 — VẾT LƯƠNG / SỰ KIỆN CHẾ ĐỘ của 1 nhân sự (tab «Lương hằng tháng» hồ sơ, ô ⓘ Sổ lương) — cầu nối ns-vet.
   Mọi thay đổi ảnh hưởng lương đều là SỰ KIỆN CÓ NGÀY HIỆU LỰC (không ghi đè) → truy được lương bất kỳ tháng nào:
     Đợt làm việc (vào / nghỉ / công ty) · Loại nhân viên (HR_NHANSU_DIENBIEN_LOAI) · Quá trình bậc lương (chức vụ, bậc, hệ số × Lmin)
     · Chế độ lương E / cơm / % xăng (HR_LUONG_THAMSO_NHANSU) · Vết hồ sơ (phòng ban, chức vụ, công ty, tài khoản… HR_NHANSU_LICHSU).
   Trả thêm «SuKien»: dòng thời gian hợp nhất, mới nhất trước; giữ nguyên các khối cũ (Loai, ThamSo, LichSu) cho giao diện đang dùng. PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_VetLuong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER);
    DECLARE @ev TABLE (Ngay DATE, Nhom NVARCHAR(50), NoiDung NVARCHAR(1000), Nguon NVARCHAR(100), ThuTu INT);
    -- đợt làm việc
    INSERT @ev SELECT d.TuNgay, N'Đợt làm việc', N'Vào làm' + ISNULL(N' tại ' + LTRIM(RTRIM(v.TenGoi)), N'') + ISNULL(N' · ' + d.GhiChu, N''), d.Nguon, 1
    FROM dbo.HR_NHANSU_DOTLAMVIEC d LEFT JOIN dbo.DM_DONVI v ON v.Id = d.DonViId WHERE d.NhanSuId = @Id AND d.IsDeleted = 0;
    INSERT @ev SELECT d.DenNgay, N'Đợt làm việc', N'Nghỉ việc (ngày làm cuối)' + ISNULL(N' · ' + d.LyDoNghi, N''), d.Nguon, 9
    FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @Id AND d.IsDeleted = 0 AND d.DenNgay IS NOT NULL;
    -- loại nhân viên
    INSERT @ev SELECT x.TuNgay, N'Loại nhân viên',
        CASE x.LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
             WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' ELSE N'?' END
        + CASE WHEN x.IsChamCong = 1 THEN N' · có chấm công' ELSE N' · không chấm công' END + ISNULL(N' · ' + x.GhiChu, N''), x.Nguon, 2
    FROM dbo.HR_NHANSU_DIENBIEN_LOAI x WHERE x.NhanSuId = @Id AND x.IsDeleted = 0;
    -- quá trình bậc lương (chức vụ, bậc, hệ số)
    INSERT @ev SELECT q.TuNgay, N'Bậc lương / chức vụ',
        ISNULL(cv.TenChucVu + N' · ', N'') + ISNULL(N'bậc ' + q.BacLuongText + N' · ', N'') + N'hệ số ' + FORMAT(q.HeSoLuong, N'0.####') +
        ISNULL(N' × ' + FORMAT(q.MucLuongCoSo, N'#,##0') + N' = ' + FORMAT(q.MucLuongApDung, N'#,##0'), N'') + ISNULL(N' · đến ' + CONVERT(NVARCHAR(10), q.DenNgay, 103), N''), q.NguoiTao, 3
    FROM dbo.HR_QUATRINH_BACLUONG q LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId WHERE q.NhanSuId = @Id AND ISNULL(q.IsDeleted, 0) = 0;
    -- chế độ lương E / cơm / xăng
    INSERT @ev SELECT t.TuNgay, N'Chế độ lương',
        N'Lương CB (E) ' + ISNULL(FORMAT(t.LuongCB, N'#,##0'), N'—') + N' · cơm ' + ISNULL(FORMAT(t.MucComTruaNgay, N'#,##0'), N'—') + N'/ngày · xăng ' + ISNULL(FORMAT(t.TyLeXangXe * 100, N'0.#') + N'%', N'—')
        + ISNULL(N' · ' + t.GhiChu, N''), ISNULL(t.Nguon, t.NguoiTao), 4
    FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Id AND ISNULL(t.IsDeleted, 0) = 0;
    -- vết hồ sơ các trường khác (đã có sự kiện riêng: loại, chấm công, ngày vào/nghỉ, đang làm)
    INSERT @ev SELECT l.NgayHieuLuc, N'Hồ sơ', l.TenTruong + N': ' + ISNULL(l.HienThiCu, N'(trống)') + N' → ' + ISNULL(l.HienThiMoi, N'(trống)') + N' · ' + ISNULL(l.NguoiSua, N''), l.Nguon, 5
    FROM dbo.HR_NHANSU_LICHSU l WHERE l.NhanSuId = @Id AND l.Nguon <> N'khoitao'
      AND l.Truong NOT IN (N'LoaiNhanVienId', N'IsChamCong', N'NgayVaoCty', N'NgayKetThucHopDong', N'IsActived');

    SELECT (SELECT
        Loai = JSON_QUERY((SELECT TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), LoaiNhanVienId,
                    TenLoai = CASE LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
                                  WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' END,
                    IsChamCong, GhiChu, Nguon
             FROM dbo.HR_NHANSU_DIENBIEN_LOAI WHERE NhanSuId = @Id AND IsDeleted = 0 ORDER BY TuNgay DESC, Id DESC FOR JSON PATH)),
        ThamSo = JSON_QUERY((SELECT TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu
             FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @Id AND ISNULL(IsDeleted, 0) = 0 ORDER BY TuNgay DESC FOR JSON PATH)),
        LichSu = JSON_QUERY((SELECT TOP 100 TenTruong, HienThiCu, HienThiMoi, NgayHieuLuc = CONVERT(VARCHAR(10), NgayHieuLuc, 23), Nguon, NguoiSua, NgaySua = CONVERT(VARCHAR(16), NgaySua, 120)
             FROM dbo.HR_NHANSU_LICHSU WHERE NhanSuId = @Id AND Nguon <> N'khoitao' ORDER BY Id DESC FOR JSON PATH)),
        Dot = JSON_QUERY((SELECT TuNgay = CONVERT(VARCHAR(10), d.TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), d.DenNgay, 23), d.LyDoNghi, TenDonVi = LTRIM(RTRIM(v.TenGoi))
             FROM dbo.HR_NHANSU_DOTLAMVIEC d LEFT JOIN dbo.DM_DONVI v ON v.Id = d.DonViId WHERE d.NhanSuId = @Id AND d.IsDeleted = 0 ORDER BY d.TuNgay FOR JSON PATH)),
        SuKien = JSON_QUERY((SELECT Ngay = CONVERT(VARCHAR(10), Ngay, 23), Nhom, NoiDung, Nguon FROM @ev WHERE Ngay IS NOT NULL ORDER BY Ngay DESC, ThuTu DESC FOR JSON PATH))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

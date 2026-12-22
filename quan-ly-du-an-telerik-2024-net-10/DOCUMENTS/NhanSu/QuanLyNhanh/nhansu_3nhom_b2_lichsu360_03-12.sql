/* =====================================================================================================================
   03/12/2026 — QUẢN LÝ 3 NHÓM NHÂN SỰ · BƯỚC 2: LỊCH SỬ 360° TỪNG NGƯỜI (CHỈ ĐỌC — gom từ bảng có sẵn, không thêm cấu trúc)
   sp_HR_NSN_LichSu360(@iNhanSuId):
     (1) Tóm tắt: nhóm hiện tại, đang làm, số đợt, thâm niên (fn_HR_NhanSu_ThamNienThang), dự án đang tham gia, số lần chuyển nhóm.
     (2) Dòng thời gian: đợt vào / nghỉ (HR_NHANSU_DOTLAMVIEC), loại theo ngày (HR_NHANSU_DIENBIEN_LOAI), chuyển nhóm (HR_NHANSU_CHUYENNHOM),
         thay đổi hồ sơ (HR_NHANSU_LICHSU + HR_NHANSU_SUANHANH_LS), bậc lương (HR_QUATRINH_BACLUONG), dự án (HR_NHANSU_DUAN).
     (3) Thu nhập theo tháng: bảng lương (HR_BANGLUONG_THANG), lương khoán / CTV (HR_LUONGKHOAN_THANG), đã chuyển khoản (HR_TRALUONG_THANG),
         chi trả thời vụ theo dự án (HR_THOIVU_CHITRA).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_LichSu360
    @iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId) THROW 52221, N'Không tìm thấy nhân sự.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @loai TABLE (Id INT PRIMARY KEY, Ten NVARCHAR(100));
    INSERT @loai SELECT TRY_CAST(Value AS INT), Text FROM dbo.fn_HR_NSN_DanhMuc() WHERE Nguon = 'LOAINV' AND TRY_CAST(Value AS INT) IS NOT NULL;

    -- (1) tóm tắt
    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.HoTen, t.MaNhanSu, t.LoaiNhanVienId, l.Ten LoaiNhanVien, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) Khoi,
           (SELECT CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @HomNay, @HomNay)) DangLam,
           (SELECT ThamNienThang FROM dbo.fn_HR_NhanSu_ThamNienThang(t.Id, @HomNay)) ThamNienThang,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = t.Id AND d.IsDeleted = 0) SoDot,
           (SELECT MIN(d.TuNgay) FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = t.Id AND d.IsDeleted = 0) NgayVaoDau,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_CHUYENNHOM c WHERE c.NhanSuId = t.Id AND c.DaHoanTac = 0) SoLanChuyenNhom,
           (SELECT STRING_AGG(CAST(x.MaDuAn AS NVARCHAR(MAX)), N', ') FROM (
                SELECT DISTINCT d.MaDuAn FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
                WHERE g.NhanSuId = t.Id AND g.IsDeleted = 0 AND (g.DenNgay IS NULL OR g.DenNgay >= @HomNay)
                UNION SELECT DISTINCT d.MaDuAn FROM dbo.HR_THOIVU_CHITRA c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.Nam * 12 + c.Thang >= YEAR(@HomNay) * 12 + MONTH(@HomNay) - 3) x) DuAnGanDay,
           dv.TenGoi DonVi, pb.TenGoi PhongBan
    FROM dbo.THONGTINNHANSU t LEFT JOIN @loai l ON l.Id = t.LoaiNhanVienId
    LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE t.Id = @iNhanSuId;

    -- (2) dòng thời gian
    DECLARE @ev TABLE (Ngay DATE, ThoiDiem DATETIME NULL, Nhom VARCHAR(10), TieuDe NVARCHAR(300), ChiTiet NVARCHAR(2000), Nguoi NVARCHAR(256));
    INSERT @ev SELECT d.TuNgay, d.NgayTao, 'LAMVIEC', N'Vào làm' + ISNULL(N' · ' + l.Ten, N''), ISNULL(LTRIM(RTRIM(v.TenGoi)), N'') + ISNULL(N' · ' + d.GhiChu, N''), d.NguoiTao
    FROM dbo.HR_NHANSU_DOTLAMVIEC d LEFT JOIN @loai l ON l.Id = d.LoaiNhanVienId LEFT JOIN dbo.DM_DONVI v ON v.Id = d.DonViId
    WHERE d.NhanSuId = @iNhanSuId AND d.IsDeleted = 0;
    INSERT @ev SELECT d.DenNgay, d.NgaySua, 'LAMVIEC', N'Nghỉ (ngày làm cuối)', ISNULL(d.LyDoNghi, N''), ISNULL(d.NguoiSua, d.NguoiTao)
    FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @iNhanSuId AND d.IsDeleted = 0 AND d.DenNgay IS NOT NULL;
    INSERT @ev SELECT c.NgayChuyen, c.NgayTao, 'NHOM', N'Chuyển nhóm: ' + ISNULL(a.Ten, N'?') + N' → ' + ISNULL(b.Ten, N'?') + CASE WHEN c.DaHoanTac = 1 THEN N' (đã hoàn tác)' ELSE N'' END,
           ISNULL(c.LyDo, N''), c.NguoiTao
    FROM dbo.HR_NHANSU_CHUYENNHOM c LEFT JOIN @loai a ON a.Id = c.LoaiCu LEFT JOIN @loai b ON b.Id = c.LoaiMoi WHERE c.NhanSuId = @iNhanSuId;
    INSERT @ev SELECT d.TuNgay, d.NgayTao, 'NHOM', N'Loại nhân viên từ ngày: ' + ISNULL(l.Ten, N'?'), ISNULL(d.GhiChu, N''), d.NguoiTao
    FROM dbo.HR_NHANSU_DIENBIEN_LOAI d LEFT JOIN @loai l ON l.Id = d.LoaiNhanVienId
    WHERE d.NhanSuId = @iNhanSuId AND d.IsDeleted = 0 AND ISNULL(d.Nguon, '') <> 'dotlamviec';   -- loại theo đợt đã hiện ở «Vào làm»
    INSERT @ev SELECT CAST(COALESCE(h.NgayHieuLuc, h.NgaySua) AS DATE), h.NgaySua, 'HOSO', ISNULL(h.TenTruong, h.Truong),
           ISNULL(h.HienThiCu, ISNULL(h.GiaTriCu, N'(trống)')) + N' → ' + ISNULL(h.HienThiMoi, ISNULL(h.GiaTriMoi, N'(trống)')) + ISNULL(N' · ' + h.Nguon, N''), h.NguoiSua
    FROM dbo.HR_NHANSU_LICHSU h WHERE h.NhanSuId = @iNhanSuId
      AND ISNULL(h.HienThiCu, ISNULL(h.GiaTriCu, N'')) <> ISNULL(h.HienThiMoi, ISNULL(h.GiaTriMoi, N''));   -- bỏ dòng khởi tạo trống → trống
    INSERT @ev SELECT CAST(s.NgaySua AS DATE), s.NgaySua, 'HOSO', ISNULL(f.Nhan, s.Cot) + CASE WHEN s.DaPhucHoi = 1 THEN N' (đã phục hồi)' ELSE N'' END,
           ISNULL(ISNULL(mc.Text, s.GiaTriCu), N'(trống)') + N' → ' + ISNULL(ISNULL(mm.Text, s.GiaTriMoi), N'(trống)') + ISNULL(N' · ' + s.GhiChu, N''), s.NguoiSua
    FROM dbo.HR_NHANSU_SUANHANH_LS s LEFT JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = s.Cot
    LEFT JOIN dbo.fn_HR_NSN_DanhMuc() mc ON mc.Nguon = f.Nguon AND mc.Value = s.GiaTriCu
    LEFT JOIN dbo.fn_HR_NSN_DanhMuc() mm ON mm.Nguon = f.Nguon AND mm.Value = s.GiaTriMoi
    WHERE s.NhanSuId = @iNhanSuId;
    INSERT @ev SELECT q.TuNgay, q.NgayTao, 'LUONG', N'Bậc lương' + ISNULL(N' ' + q.BacLuongText, ISNULL(N' ' + CAST(q.BacSo AS NVARCHAR(10)), N'')),
           N'Hệ số ' + ISNULL(CONVERT(NVARCHAR(20), q.HeSoLuong), N'?') + ISNULL(N' · ' + FORMAT(q.MucLuongApDung, 'N0', 'vi-VN') + N' đ', N'') + ISNULL(N' · ' + q.LyDo, N''), q.NguoiTao
    FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @iNhanSuId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay IS NOT NULL;
    INSERT @ev SELECT g.TuNgay, g.NgayTao, 'DUAN', N'Vào dự án ' + d.MaDuAn, ISNULL(d.TenDuAn, N'') + ISNULL(N' · ' + g.GhiChu, N''), g.NguoiTao
    FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId WHERE g.NhanSuId = @iNhanSuId AND g.TuNgay IS NOT NULL;
    INSERT @ev SELECT g.DenNgay, g.NgayXoa, 'DUAN', N'Rời dự án ' + d.MaDuAn, ISNULL(d.TenDuAn, N''), ISNULL(g.NguoiXoa, g.NguoiTao)
    FROM dbo.HR_NHANSU_DUAN g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId WHERE g.NhanSuId = @iNhanSuId AND g.DenNgay IS NOT NULL;
    SELECT CONVERT(VARCHAR(10), Ngay, 23) Ngay, ThoiDiem, Nhom, TieuDe, ChiTiet, Nguoi FROM @ev WHERE Ngay IS NOT NULL ORDER BY Ngay DESC, ThoiDiem DESC;

    -- (3) thu nhập theo tháng
    DECLARE @th TABLE (Nam INT, Thang INT, Nguon VARCHAR(10), SoTien DECIMAL(19,0), ChiTiet NVARCHAR(1000));
    INSERT @th SELECT b.Nam, b.Thang, 'BANGLUONG', b.ThucLinh, CASE b.TrangThaiDuyet WHEN 3 THEN N'Đã chốt' WHEN 2 THEN N'Đã duyệt' ELSE N'Nháp' END
    FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @iNhanSuId AND ISNULL(b.IsDeleted, 0) = 0;
    INSERT @th SELECT k.Nam, k.Thang, 'KHOAN', k.TongThucLanh, ISNULL(CONVERT(NVARCHAR(20), k.SoNgayCong) + N' công', N'') FROM dbo.HR_LUONGKHOAN_THANG k
    WHERE k.NhanSuId = @iNhanSuId AND ISNULL(k.IsDeleted, 0) = 0;
    INSERT @th SELECT r.Nam, r.Thang, 'DACHI', SUM(r.SoTien), MIN(r.Loai) FROM dbo.HR_TRALUONG_THANG r WHERE r.NhanSuId = @iNhanSuId AND ISNULL(r.IsDeleted, 0) = 0 GROUP BY r.Nam, r.Thang;
    INSERT @th SELECT c.Nam, c.Thang, 'THOIVU', SUM(c.ThucNhan), STRING_AGG(CAST(ISNULL(d.MaDuAn, N'?') + N': ' + FORMAT(c.ThucNhan, 'N0', 'vi-VN') AS NVARCHAR(MAX)), N'; ')
    FROM dbo.HR_THOIVU_CHITRA c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.NhanSuId = @iNhanSuId AND ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.Nam, c.Thang;
    SELECT Nam, Thang,
           SUM(CASE WHEN Nguon = 'BANGLUONG' THEN SoTien END) BangLuong, MAX(CASE WHEN Nguon = 'BANGLUONG' THEN ChiTiet END) TrangThaiBangLuong,
           SUM(CASE WHEN Nguon = 'KHOAN' THEN SoTien END) LuongKhoan, MAX(CASE WHEN Nguon = 'KHOAN' THEN ChiTiet END) CongKhoan,
           SUM(CASE WHEN Nguon = 'THOIVU' THEN SoTien END) ThoiVu, MAX(CASE WHEN Nguon = 'THOIVU' THEN ChiTiet END) ThoiVuDuAn,
           SUM(CASE WHEN Nguon = 'DACHI' THEN SoTien END) DaChuyenKhoan
    FROM @th GROUP BY Nam, Thang ORDER BY Nam DESC, Thang DESC;
END
GO

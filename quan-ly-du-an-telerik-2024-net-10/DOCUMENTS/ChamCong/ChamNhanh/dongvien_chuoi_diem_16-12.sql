/* dongvien_chuoi_diem_16-12.sql — DONGVIEN-1612: chuỗi ngày chấm công đều của từng điểm / dự án để hiện lời động viên
   (1) hàm fn_CL_DIEM_ChuoiNgay, (2) sp_CC_DiemDanh_HomNay thêm DuAn[].ChuoiNgay, (3) sp_CL_CHAMNHANH_CaNhan thêm DiemChuoi {Chuoi, SoNguoi} sau lượt chấm VÀO / RA.
   Chỉ đọc, không đổi dữ liệu. Giao diện cũ bỏ qua trường mới. Vá trên định nghĩa sống PROD = DEV (md5 5f83683d / 62f68147).
   Đã chạy: DEV + PROD 16/12/2026 (md5 3/3 khớp). Quay lại: chạy lại định nghĩa trước đó của 2 thủ tục (bỏ các dòng DONGVIEN-1612). */
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_DIEM_ChuoiNgay (@iDuAnId UNIQUEIDENTIFIER, @iNgay DATE)
RETURNS TABLE AS RETURN
/* DONGVIEN-1612 (chủ dự án «điểm nào có chấm công nghiêm túc hàng ngày … có những lời động viên»): số ngày có chấm công liên tiếp của một điểm / dự án, tính lùi từ @iNgay (tối đa 60 ngày).
   Chỉ ngày làm việc của công ty (trừ ngày nghỉ, lễ) mà không ai chấm mới làm đứt chuỗi; @iNgay chưa ai chấm thì chưa tính là đứt. SoNguoi = số người đã chấm trong @iNgay. */
    WITH n AS (SELECT g.Ngay, COUNT(DISTINCT ISNULL(g.NhanSuId, g.DangKyId)) AS Nguoi FROM dbo.CL_CHAMNHANH_NGAY g
               WHERE g.DuAnId = @iDuAnId AND g.Ngay > DATEADD(DAY, -60, @iNgay) AND g.Ngay <= @iNgay AND g.GioVao IS NOT NULL AND g.TrangThai <> 9 GROUP BY g.Ngay),
         so AS (SELECT a.v * 10 + b.v AS i FROM (VALUES (0),(1),(2),(3),(4),(5)) a(v) CROSS JOIN (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) b(v)),
         dut AS (SELECT MAX(x.Ngay) AS Ngay FROM (SELECT DATEADD(DAY, -so.i, @iNgay) AS Ngay FROM so WHERE so.i > 0) x CROSS APPLY dbo.fn_CC_CongTy_LichNgay(x.Ngay) l
                 WHERE l.HeSo > 0 AND NOT EXISTS (SELECT 1 FROM n WHERE n.Ngay = x.Ngay))
    SELECT (SELECT COUNT(*) FROM n WHERE n.Ngay > ISNULL((SELECT Ngay FROM dut), '19000101')) AS Chuoi,
           ISNULL((SELECT n.Nguoi FROM n WHERE n.Ngay = @iNgay), 0) AS SoNguoi;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CC_DiemDanh_HomNay
    @iLenh VARCHAR(40),
    @iJson NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @MeId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @CeoId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @Xem BIT = CASE WHEN @u = N'he-thong:nhac' THEN 1 ELSE dbo.fn_CC_DDHN_CoQuyen(@u) END;
    DECLARE @QuanLy BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR (@MeId IS NOT NULL AND dbo.fn_HT_UYQUYEN_LaQuanTri(@MeId) = 1) THEN 1 ELSE 0 END;

    /* ---------- ddhn-quyen: FE hiện / ẩn biểu tượng (không lỗi) ---------- */
    IF @iLenh = 'ddhn-quyen'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @MeId IS NULL THEN 0 ELSE @Xem END AS BIT) AS Xem, @QuanLy AS QuanLy, CAST(dbo.fn_HT_LaCeoDonVi(@u) AS BIT) AS LaCeo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ddhn-tongquan / ddhn-nhac: tính số liệu ---------- */
    IF @iLenh IN ('ddhn-tongquan', 'ddhn-nhac')
    BEGIN
        IF @iLenh = 'ddhn-nhac' AND @u <> N'he-thong:nhac' THROW 51960, N'Lệnh dành cho hệ thống.', 1;
        IF @Xem = 0 THROW 51961, N'Chỉ ceo hoặc người được ceo uỷ quyền xem «Điểm danh hôm nay».', 1;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ddhn-nhac' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51962, N'Chỉ xem được 31 ngày gần đây.', 1;

        -- (1) nhân viên công ty: dùng kết quả ngày của màn «Hôm nay» (tính lại hôm nay khi bản lưu cũ hơn 3 phút; ngày trước chưa có thì tính)
        DECLARE @Tinh DATETIME = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        IF @Tinh IS NULL OR (@Ngay = @HomNay AND @Tinh < DATEADD(MINUTE, -3, GETDATE()))
           OR EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.Ngay = @Ngay AND sg.NgaySua >= @Tinh)   -- DDHN-SUA-1512: vừa sửa giờ tay → tính lại ngay
           OR EXISTS (SELECT 1 FROM dbo.CHAMCONG cm WHERE cm.NgayThang >= @Ngay AND cm.NgayThang < DATEADD(DAY, 1, @Ngay)   -- DDHN-BU-1612: máy chấm công gửi bù / chấm công đổi sau lần tính → tính lại
                        AND (cm.NgayTao > @Tinh OR cm.NgaySua > @Tinh OR cm.NgayXoa > @Tinh))
        BEGIN
            DECLARE @jN NVARCHAR(100) = N'{"Ngay":"' + CONVERT(VARCHAR(10), @Ngay, 23) + N'"}';
            BEGIN TRY
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jN, @iNguoi = N'he-thong:nhac';
            END TRY
            BEGIN CATCH
                IF XACT_STATE() <> 0 ROLLBACK;
                IF NOT EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay) THROW;   -- không có bản cũ để dùng → báo lỗi
            END CATCH
            SET @Tinh = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        END

        DECLARE @Cty TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), TrangThai VARCHAR(10), Nhom VARCHAR(5),
                            GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, Noi VARCHAR(5), DuAn NVARCHAR(200), Sdt NVARCHAR(50),
                            KhongBb BIT NOT NULL DEFAULT 0, LamNgayNghi BIT NOT NULL DEFAULT 0);
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt)
        SELECT n.TaiKhoanId, n.HoTen, n.PhongBan, n.TrangThai,
               CASE WHEN n.TrangThai IN ('VAO', 'DU') THEN 'DA' WHEN n.TrangThai = 'CHUA' THEN 'CHUA' WHEN n.TrangThai = 'CHOMAY' THEN 'MAY'
                    WHEN n.TrangThai = 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               n.GioVao, n.GioRa, n.Muon, CASE WHEN n.Noi = 'MAY' THEN 'CTY' ELSE n.Noi END, n.DuAn, t.SoDienThoai
        FROM dbo.CC_CONGTY_NGAY n
        JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId
        WHERE n.Ngay = @Ngay
          AND n.TaiKhoanId NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH) — ẩn cả ngày đã lưu trước khi bật
        -- 13/12 (chủ dự án «thấy 3 người điểm danh nhưng chỉ báo 1»): người KHÔNG bắt buộc chấm công (hồ sơ IsChamCong = 0 / thời vụ) không có trong
        -- danh sách màn «Hôm nay» nhưng VẪN CHẤM ngày xem → tính «đã điểm danh» (KhongBb = 1), không bao giờ là «chưa». Chỉ thêm ở bảng này, màn khác không đổi.
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               CASE WHEN c.GioRa IS NULL THEN 'VAO' ELSE 'DU' END, 'DA',
               CONVERT(VARCHAR(5), c.GioVao, 108), CONVERT(VARCHAR(5), c.GioRa, 108), 0,
               CASE WHEN c.GhiChu LIKE N'%làm từ xa%' THEN 'WFH' WHEN c.GhiChu LIKE N'%công tác%' THEN 'CT'
                    WHEN ISNULL(c.IsChamCongTaiHienTruong, 0) = 1 OR c.GhiChu LIKE N'%hiện trường%' THEN 'HT' ELSE 'CTY' END,
               NULL, t.SoDienThoai, 1
        FROM dbo.TAIKHOAN a
        CROSS APPLY (SELECT TOP 1 x.GioVao, x.GioRa, x.GhiChu, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                     WHERE x.NhanVienId = a.Id AND x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.GioVao IS NOT NULL
                     ORDER BY x.GioVao) c
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND NOT EXISTS (SELECT 1 FROM @Cty z WHERE z.TkId = a.Id)
          AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH)

        /* 15/12/2026 DDHN-TP-1512 (chủ dự án «hiển thị điểm danh cả trưởng phòng»): trưởng phòng / người quản lý trực tiếp có hồ sơ không bắt buộc chấm công
           (IsChamCong = 0) trước đây chỉ có tên vào ngày họ có chấm → nay luôn có tên, trạng thái cùng quy tắc màn «Hôm nay».
           CHỈ HIỂN THỊ ở bảng này: không ghi CC_CONGTY_NGAY, không nhắc người đó, không trừ điểm, không đổi cờ hồ sơ / lương.
           Ngày đã qua mà không có dữ liệu thì không đưa vào (tránh ghi «Vắng chưa giải trình» cho người không bắt buộc chấm). */
        DECLARE @TpMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                          AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @TpNghi BIT = CASE WHEN (SELECT HeSo FROM dbo.fn_CC_CongTy_LichNgay(@Ngay)) = 0 THEN 1 ELSE 0 END;
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT z.Id, z.HoTen, z.PhongBan, z.Tt,
               CASE z.Tt WHEN 'DU' THEN 'DA' WHEN 'CHUA' THEN 'CHUA' WHEN 'CHOMAY' THEN 'MAY' WHEN 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               0, CASE WHEN z.Tt = 'DU' THEN 'DA' END, z.DuAn, z.Sdt, 1
        FROM (SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) AS HoTen,
                     (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                     da.Ma AS DuAn, t.SoDienThoai AS Sdt,
                     CASE WHEN da.Ma IS NOT NULL THEN 'DU' WHEN np.TrangThaiDuyetId = 2 THEN 'NGHI' WHEN wf.Id IS NOT NULL THEN 'WFH' WHEN np.Id IS NOT NULL THEN 'XINNGHI'
                          WHEN @TpNghi = 1 THEN 'NGAYNGHI'
                          WHEN @TpMay = 0 AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = a.Id AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                        AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0) THEN 'CHOMAY'
                          ELSE 'CHUA' END AS Tt
              FROM dbo.TAIKHOAN a
              JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
              CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
              OUTER APPLY (SELECT TOP 1 ISNULL(NULLIF(q.MaDuAn, N''), q.TenDuAn) AS Ma
                           FROM (SELECT l.DuAnId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                 UNION ALL SELECT dd.DuAnId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = t.Id AND dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) s
                           JOIN dbo.DUAN_QUANLYDUAN q ON q.Id = s.DuAnId) da
              OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = a.Id AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                             AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
              OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = a.Id AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
              WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND lk.CoLam = 1
                AND (dbo.fn_HR_LaLanhDao(t.ChucVuId) = 1
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN nv WHERE nv.NguoiQuanLyId = a.Id AND nv.Id <> a.Id AND ISNULL(nv.IsDeleted, 0) = 0 AND ISNULL(nv.IsActived, 1) = 1))
                AND NOT EXISTS (SELECT 1 FROM @Cty c0 WHERE c0.TkId = a.Id)
                AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())) z
        WHERE NOT (z.Tt = 'CHUA' AND @Ngay < @HomNay);

        -- (2) dự án đang làm: chưa kết thúc, có chấm công trong 7 ngày qua (tính đến ngày xem)
        DECLARE @Tu DATE = DATEADD(DAY, -7, @Ngay);
        DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, PRIMARY KEY (DuAnId, NhanSuId));   -- có điểm danh / chấm công ngày xem
        INSERT @Da
        SELECT DISTINCT x.DuAnId, x.NhanSuId FROM (
            SELECT g.DuAnId, g.NhanSuId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NOT NULL
            UNION ALL SELECT l.DuAnId, l.NhanSuId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NOT NULL
            UNION ALL SELECT dd.DuAnId, dd.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')
            UNION ALL SELECT c.DuAnId, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c
                      WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay) AND c.NhanSuId IS NOT NULL) x
        WHERE x.DuAnId IS NOT NULL;

        DECLARE @DuAn TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(200), Ten NVARCHAR(1000));
        INSERT @DuAn
        SELECT da.Id, da.MaDuAn, da.TenDuAn
        FROM dbo.DUAN_QUANLYDUAN da
        WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6
          AND (EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = da.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = da.Id AND g.Ngay >= @Tu AND g.Ngay <= @Ngay)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = da.Id AND dd.Ngay >= @Tu AND dd.Ngay <= @Ngay));

        DECLARE @Nl TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), Sdt NVARCHAR(50), TenTo NVARCHAR(300), Nhom VARCHAR(5), GioVao VARCHAR(5),
                           GioRa VARCHAR(5), ChoDuyet BIT NOT NULL DEFAULT 0, Nguon VARCHAR(5), CanhBao NVARCHAR(300),   -- 13/12 tối: giờ ra + người đăng ký mới + nguồn
                           PRIMARY KEY (DuAnId, NhanSuId));
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT p.Id, nl.NhanSuId, t.HoTen, t.SoDienThoai, pb.TenGoi,
               CASE WHEN EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId) THEN 'DA'
                    WHEN RTRIM(dd.TrangThai) IN ('V', 'P') THEN 'NGHI' ELSE 'CHUA' END
        FROM @DuAn p
        CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(p.Id, @Ngay) nl
        JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = p.Id AND dd.Ngay = @Ngay AND dd.NhanSuId = nl.NhanSuId
        WHERE ISNULL(nl.Khoi, '') <> 'CHINHTHUC'
           OR EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId);
        -- người có chấm công dự án nhưng không nằm trong nhân lực (thêm nhanh tại chỗ) vẫn tính đã điểm danh
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT d.DuAnId, d.NhanSuId, t.HoTen, t.SoDienThoai, NULL, 'DA'
        FROM @Da d JOIN @DuAn p ON p.Id = d.DuAnId JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = d.DuAnId AND n.NhanSuId = d.NhanSuId);
        -- 13/12 tối: người đăng ký mới (quét QR, chưa duyệt thành hồ sơ — NhanSuId NULL) vẫn là đã điểm danh; Id = DangKyId
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom, ChoDuyet)
        SELECT x.DuAnId, x.DangKyId, k.HoTen, k.SDT, NULL, 'DA', 1
        FROM (SELECT g.DuAnId, g.DangKyId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NULL AND g.DangKyId IS NOT NULL
              UNION SELECT l.DuAnId, l.DangKyId FROM dbo.CL_CHAMNHANH_LOG l
                    WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL) x
        JOIN @DuAn p ON p.Id = x.DuAnId
        JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = x.DuAnId AND (n.NhanSuId = x.DangKyId OR n.NhanSuId = k.NhanSuId));
        -- giờ vào / ra: bản ngày CL_CHAMNHANH_NGAY (đã hậu kiểm) trước, thiếu thì lấy lượt quét VAO / RA
        UPDATE n SET GioVao = COALESCE(CONVERT(VARCHAR(5), g.Vao, 108), CONVERT(VARCHAR(5), l.Vao, 108)),
                     GioRa  = COALESCE(CONVERT(VARCHAR(5), g.Ra, 108), CONVERT(VARCHAR(5), l.Ra, 108)),
                     CanhBao = g.CanhBao,
                     Nguon = CASE WHEN g.Vao IS NOT NULL OR l.Vao IS NOT NULL OR g.Co = 1 THEN 'QR'
                                  WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = n.DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = n.NhanSuId
                                                 AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) THEN 'QL'
                                  ELSE 'CC' END
        FROM @Nl n
        OUTER APPLY (SELECT MIN(g.GioVao) AS Vao, MAX(g.GioRa) AS Ra, MAX(g.CanhBao) AS CanhBao, CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END AS Co
                     FROM dbo.CL_CHAMNHANH_NGAY g
                     WHERE g.DuAnId = n.DuAnId AND g.Ngay = @Ngay AND (g.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND g.DangKyId = n.NhanSuId))) g
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.ThoiGian END) AS Vao, MAX(CASE WHEN l.Loai = 'RA' THEN l.ThoiGian END) AS Ra
                     FROM dbo.CL_CHAMNHANH_LOG l
                     WHERE l.DuAnId = n.DuAnId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                       AND (l.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND l.DangKyId = n.NhanSuId))) l
        WHERE n.Nhom = 'DA';
        DELETE p FROM @DuAn p WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = p.Id);   -- dự án không còn nhân lực thời vụ

        DECLARE @HeSoNgay DECIMAL(4, 2), @TenNgayNghi NVARCHAR(200);
        SELECT @HeSoNgay = HeSo, @TenNgayNghi = TenNghi FROM dbo.fn_CC_CongTy_LichNgay(@Ngay);
        -- 13/12: ngày nghỉ theo lịch → ai chấm là «làm ngày nghỉ», không tính đi muộn
        IF ISNULL(@HeSoNgay, 1) = 0 UPDATE @Cty SET Muon = 0, LamNgayNghi = 1 WHERE Nhom = 'DA';
        DECLARE @CtyDa INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'DA'), @CtyChua INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'CHUA'),
                @CtyMay INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'MAY'), @CtyNghi INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'NGHI'),
                @DaDa INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'DA'), @DaChua INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'CHUA'),
                @DaNghi INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'NGHI'), @SoDuAn INT = (SELECT COUNT(*) FROM @DuAn),
                @DuAnChua INT = (SELECT COUNT(DISTINCT DuAnId) FROM @Nl WHERE Nhom = 'CHUA');

        /* ---------- ddhn-nhac: chuông tổng hợp cho ceo + người được uỷ quyền ---------- */
        IF @iLenh = 'ddhn-nhac'
        BEGIN
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_DDHN_NHAC'), '$.Bat')), 1) = 0 RETURN;
            IF @HeSoNgay = 0 AND @DaDa = 0 AND @CtyDa = 0 RETURN;   -- ngày nghỉ theo lịch, không ai đi làm
            DECLARE @CaBd TIME = (SELECT TOP 1 CAST(ThoiGianBatDau AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau),
                    @CaKt TIME = (SELECT TOP 1 CAST(ThoiGianKetThuc AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau);
            DECLARE @Bay TIME = CAST(GETDATE() AS TIME);
            IF @Bay < DATEADD(MINUTE, 60, ISNULL(@CaBd, '08:00')) OR @Bay > ISNULL(@CaKt, '17:30') RETURN;
            DECLARE @Khoa NVARCHAR(40) = N'DDHN|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @TieuDe NVARCHAR(300) = LEFT(N'Điểm danh hôm nay: công ty ' + CAST(@CtyDa AS NVARCHAR(10)) + N'/' + CAST(@CtyDa + @CtyChua + @CtyMay AS NVARCHAR(10))
                                                + N' đã chấm · ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án ' + CAST(@DaDa AS NVARCHAR(10)) + N'/' + CAST(@DaDa + @DaChua AS NVARCHAR(10)) + N' người', 300);
            DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Cập nhật ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' ' + CONVERT(VARCHAR(10), @Ngay, 103)
                                                   + N'. Nhân viên công ty: ' + CAST(@CtyDa AS NVARCHAR(10)) + N' đã chấm, ' + CAST(@CtyChua AS NVARCHAR(10)) + N' chưa chấm'
                                                   + CASE WHEN @CtyMay > 0 THEN N', ' + CAST(@CtyMay AS NVARCHAR(10)) + N' chờ dữ liệu máy chấm công' ELSE N'' END
                                                   + CASE WHEN @CtyNghi > 0 THEN N', ' + CAST(@CtyNghi AS NVARCHAR(10)) + N' nghỉ / có đơn' ELSE N'' END
                                                   + N'. Dự án: ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án đang làm, ' + CAST(@DaDa AS NVARCHAR(10)) + N' người đã điểm danh, '
                                                   + CAST(@DaChua AS NVARCHAR(10)) + N' người chưa' + CASE WHEN @DuAnChua > 0 THEN N' (ở ' + CAST(@DuAnChua AS NVARCHAR(10)) + N' dự án)' ELSE N'' END
                                                   + N'. Bấm để xem ai chưa điểm danh.',
                                                Kieu = 'MOTLAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DECLARE @Nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @Nhan SELECT DISTINCT x.Id FROM (
                SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                UNION ALL
                SELECT U.NguoiNhanId FROM dbo.fn_HT_UYQUYEN_HieuLuc() U JOIN dbo.TAIKHOAN a ON a.Id = U.NguoiUyQuyenId
                WHERE dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                  AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))) x;
            -- chuông đã có hôm nay, chưa đọc → cập nhật số mới (không chồng chuông)
            UPDATE b SET TieuDe = @TieuDe, NoiDung = @Nd, MucDo = CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN @Nhan r ON r.UserId = b.UserId
            WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn' AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa AND ISNULL(b.DaDoc, 0) = 0 AND ISNULL(b.DaAn, 0) = 0;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC', @TieuDe, @Nd, N'/Home/Index?sbddhn=1',
                   CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), N'he-thong:ddhn', GETDATE()
            FROM @Nhan r
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn'
                              AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa);
            RETURN;
        END

        /* ---------- ddhn-tongquan ---------- */
        /* 14/12 XEMGIO-1412: giờ vào / ra + muộn của từng người chỉ cho người được xem (fn_CC_XemGio_TatCa / fn_CC_XemGio_Ds), còn lại chỉ trạng thái */
        DECLARE @XgTat BIT = dbo.fn_CC_XemGio_TatCa(@u);
        DECLARE @XgTk TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY); DECLARE @XgNs TABLE (NsId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @XgTat = 0
        BEGIN
            DECLARE @XgD TABLE (TkId UNIQUEIDENTIFIER, NsId UNIQUEIDENTIFIER);
            INSERT @XgD SELECT TkId, NsId FROM dbo.fn_CC_XemGio_Ds(@u);
            INSERT @XgTk SELECT DISTINCT TkId FROM @XgD WHERE TkId IS NOT NULL;
            INSERT @XgNs SELECT DISTINCT NsId FROM @XgD WHERE NsId IS NOT NULL;
        END
        /* 15/12/2026 DDHN-SUA-1512 (chủ dự án «trưởng phòng có thể cập nhật được cho các bạn theo thực tế»): cờ CoSua — đúng quy tắc quyền của ctytd-suagio
           (QUYEN-SUAGIO-1512: ceo hoặc chức năng «Chấm công · Sửa giờ của nhân viên»; không tự sửa của mình). Ghi vẫn qua ctytd-suagio, máy chủ kiểm lại. */
        DECLARE @LaCeoSg BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE @SuaAllSg BIT = CASE WHEN @LaCeoSg = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcong_suagiocontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @KhoaSg BIT = CASE WHEN @LaCeoSg = 0 AND dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Ngay), MONTH(@Ngay)) = 1 THEN 1
                                   WHEN @SuaAllSg = 0 AND dbo.fn_CC_BangCong_KhoaHan(@Ngay) = 1 THEN 1 ELSE 0 END;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @XgTat AS XemGioTatCa, CONVERT(VARCHAR(16), @Tinh, 120) AS LucTinh, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi,
                       @QuanLy AS QuanLy,
                       JSON_QUERY((SELECT @CtyDa + @CtyChua + @CtyMay + @CtyNghi AS Tong, @CtyDa AS Da, @CtyChua AS Chua, @CtyMay AS ChoMay, @CtyNghi AS Nghi,
                                          (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'LICH') AS NgayNghi, (SELECT COUNT(*) FROM @Cty WHERE Muon > 0) AS DiMuon,
                                          (SELECT COUNT(*) FROM @Cty WHERE KhongBb = 1) AS KhongBb, (SELECT COUNT(*) FROM @Cty WHERE LamNgayNghi = 1) AS LamNgayNghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Cty,
                       JSON_QUERY(ISNULL((SELECT CAST(c.TkId AS VARCHAR(36)) AS Id, c.HoTen, ISNULL(c.PhongBan, N'Chưa có phòng ban') AS PhongBan, c.TrangThai, c.Nhom,
                                                 CASE WHEN x.Xg = 1 THEN c.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN c.GioRa END AS GioRa, CASE WHEN x.Xg = 1 THEN c.Muon END AS Muon,
                                                 c.Noi, c.DuAn, c.Sdt, c.KhongBb, c.LamNgayNghi, x.Xg AS XemGio,
                                                 CAST(CASE WHEN @KhoaSg = 0 AND x.Xg = 1 AND ISNULL(c.Noi, '') <> 'DA' AND (c.TkId <> @MeId OR @LaCeoSg = 1)
                                                                AND @SuaAllSg = 1 THEN 1 ELSE 0 END AS BIT) AS CoSua,
                                                 (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.TaiKhoanId = c.TkId AND sg.Ngay = @Ngay) AS DaSua
                                          FROM @Cty c
                                          CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR c.TkId = @MeId OR EXISTS (SELECT 1 FROM @XgTk g WHERE g.TkId = c.TkId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                          ORDER BY CASE Nhom WHEN 'CHUA' THEN 0 WHEN 'MAY' THEN 1 WHEN 'NGHI' THEN 2 WHEN 'DA' THEN 3 ELSE 4 END, PhongBan, HoTen FOR JSON PATH), N'[]')) AS CtyDs,
                       JSON_QUERY((SELECT @SoDuAn AS SoDuAn, @DuAnChua AS DuAnChua, @DaDa + @DaChua + @DaNghi AS Tong, @DaDa AS Da, @DaChua AS Chua, @DaNghi AS Nghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAnThe,
                       JSON_QUERY(ISNULL((SELECT CAST(p.Id AS VARCHAR(36)) AS Id, p.Ma, p.Ten,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id) AS NhanLuc,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA') AS Da,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') AS Chua,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'NGHI') AS Nghi,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA' AND n.GioVao IS NOT NULL AND n.GioRa IS NULL) AS ChuaRa,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.ChoDuyet = 1) AS ChoDuyet,
                                                 (SELECT ch.Chuoi FROM dbo.fn_CL_DIEM_ChuoiNgay(p.Id, @Ngay) ch) AS ChuoiNgay,   -- DONGVIEN-1612
                                                 -- 13/12 tối (bản 2): người quản lý chấm công dự án còn hiệu lực ngày xem (★ = người phụ trách chính, Cap > 0 = uỷ quyền)
                                                 JSON_QUERY(ISNULL((SELECT t.HoTen, t.SoDienThoai AS Sdt,
                                                                           CAST(MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) AS BIT) AS Chinh,
                                                                           CAST(MIN(CASE WHEN ISNULL(q.Cap, 0) > 0 THEN 1 ELSE 0 END) AS BIT) AS UyQuyen
                                                                    FROM dbo.CL_CHAMNHANH_QUANLY q
                                                                    JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                                                    LEFT JOIN dbo.CL_DUAN_CC_CHINH c ON c.DuAnId = p.Id
                                                                         AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId AND tk.NhanSuId = q.NhanSuId)
                                                                    WHERE q.DuAnId = p.Id AND q.TrangThai = 1
                                                                      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @Ngay) = 1)
                                                                    GROUP BY t.Id, t.HoTen, t.SoDienThoai
                                                                    ORDER BY MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) DESC, MIN(ISNULL(q.Cap, 0)), t.HoTen FOR JSON PATH), N'[]')) AS QuanLy,
                                                 JSON_QUERY(ISNULL((SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS Id, n.HoTen, n.Sdt, n.TenTo, n.Nhom,
                                                                           CASE WHEN x.Xg = 1 THEN n.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN n.GioRa END AS GioRa,
                                                                           n.ChoDuyet, n.Nguon, CASE WHEN x.Xg = 1 THEN n.CanhBao END AS CanhBao, x.Xg AS XemGio
                                                                    FROM @Nl n
                                                                    CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR EXISTS (SELECT 1 FROM @XgNs g WHERE g.NsId = n.NhanSuId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                                                    WHERE n.DuAnId = p.Id
                                                                    ORDER BY CASE n.Nhom WHEN 'CHUA' THEN 0 WHEN 'NGHI' THEN 1 ELSE 2 END, n.TenTo, n.HoTen FOR JSON PATH), N'[]')) AS Ds
                                          FROM @DuAn p
                                          ORDER BY (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') DESC, p.Ma FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- UỶ QUYỀN XEM (ceo; admin thay mặt ceo) — ghi vào bảng uỷ quyền sẵn có ---------- */
    IF @iLenh IN ('ddhn-uq-ds', 'ddhn-uq-tim', 'ddhn-uq-luu', 'ddhn-uq-thuhoi')
    BEGIN
        IF @QuanLy = 0 OR @MeId IS NULL THROW 51963, N'Chỉ ceo (hoặc admin thay mặt ceo) uỷ quyền xem «Điểm danh hôm nay».', 1;
        IF @CeoId IS NULL THROW 51964, N'Không tìm thấy tài khoản ceo đang hoạt động.', 1;

        IF @iLenh = 'ddhn-uq-tim'
        BEGIN
            DECLARE @q NVARCHAR(200) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            SELECT ISNULL((SELECT TOP 20 CAST(a.Id AS VARCHAR(36)) AS Id, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) AS HoTen
                           FROM dbo.TAIKHOAN a
                           WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> @CeoId
                             AND (@q = N'' OR a.UserName LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI
                                  OR CONCAT(a.HoLot, N' ', a.Ten) LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                           ORDER BY a.Ten, a.HoLot FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @iLenh = 'ddhn-uq-luu'
        BEGIN
            DECLARE @Nhan1 UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiNhanId'));
            DECLARE @TuN DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenN DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.DenNgay'), ''));
            DECLARE @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            IF @Nhan1 IS NULL OR @Nhan1 = @CeoId THROW 51965, N'Chọn người được xem (khác ceo).', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Nhan1 AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) THROW 51966, N'Tài khoản không tồn tại hoặc đã bị khoá.', 1;
            IF @DenN IS NOT NULL AND @DenN < @TuN THROW 51967, N'Đến ngày phải sau hoặc bằng từ ngày.', 1;
            IF @DenN IS NOT NULL AND @DenN < @HomNay THROW 51968, N'Đến ngày đã qua.', 1;
            IF @LyDo IS NULL THROW 51969, N'Nhập lý do uỷ quyền.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN U JOIN dbo.HT_UYQUYEN_PHAMVI P ON P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay'
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.NguoiNhanId = @Nhan1 AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.DenNgay IS NULL OR U.DenNgay >= @HomNay))
                THROW 51970, N'Người này đang được uỷ quyền xem — thu hồi bản cũ trước khi cấp lại.', 1;
            DECLARE @IdM UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            INSERT dbo.HT_UYQUYEN (Id, NguoiUyQuyenId, NguoiNhanId, ToanBo, ChoLamThay, TuNgay, DenNgay, LyDo, TrangThai, NguoiTao, NgayTao)
            VALUES (@IdM, @CeoId, @Nhan1, 0, 0, @TuN, @DenN, @LyDo, 1, @u, GETDATE());
            INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem) VALUES (@IdM, 'diemdanhhomnay', 1);
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdM, N'TAO', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdM));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @Nhan1, N'NHAC',
                    LEFT(N'Bạn được uỷ quyền xem «Điểm danh hôm nay» (công ty + dự án) từ ' + CONVERT(NVARCHAR(10), @TuN, 103)
                         + CASE WHEN @DenN IS NULL THEN N', vĩnh viễn' ELSE N' đến ' + CONVERT(NVARCHAR(10), @DenN, 103) END, 300),
                    (SELECT Nd = @LyDo, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdM AS VARCHAR(36))), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/Home/Index?sbddhn=1', 'info', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        IF @iLenh = 'ddhn-uq-thuhoi'
        BEGIN
            DECLARE @IdT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NhanT UNIQUEIDENTIFIER;
            DECLARE @LyDoT NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SELECT @NhanT = U.NguoiNhanId FROM dbo.HT_UYQUYEN U
            WHERE U.Id = @IdT AND U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
              AND EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay');
            IF @NhanT IS NULL THROW 51971, N'Uỷ quyền không còn hiệu lực hoặc không phải uỷ quyền «Điểm danh hôm nay».', 1;
            BEGIN TRAN;
            UPDATE dbo.HT_UYQUYEN SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = @LyDoT WHERE Id = @IdT;
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdT, N'THUHOI', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdT));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @NhanT, N'NHAC', N'Đã thu hồi uỷ quyền xem «Điểm danh hôm nay»',
                    (SELECT Nd = @LyDoT, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdT AS VARCHAR(36)), '|THUHOI'), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/TaiKhoan/UyQuyen?tab=nhan', 'warn', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        -- ddhn-uq-ds: người đang xem được = uỷ quyền riêng 'diemdanhhomnay' + uỷ quyền toàn bộ của ceo (thu hồi toàn bộ ở màn Uỷ quyền)
        SELECT ISNULL((SELECT CAST(U.Id AS VARCHAR(36)) AS Id, CAST(U.NguoiNhanId AS VARCHAR(36)) AS NguoiNhanId, B.UserName,
                              LTRIM(RTRIM(CONCAT(B.HoLot, N' ', B.Ten))) AS HoTen, U.ToanBo, CONVERT(VARCHAR(10), U.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), U.DenNgay, 23) AS DenNgay,
                              U.LyDo, U.NguoiTao, CONVERT(VARCHAR(16), U.NgayTao, 120) AS NgayTao,
                              CASE WHEN U.TuNgay > @HomNay THEN 'CHUA' WHEN U.DenNgay IS NOT NULL AND U.DenNgay < @HomNay THEN 'HETHAN'
                                   WHEN B.IsActived = 0 OR B.IsDeleted = 1 THEN 'KHOA' ELSE 'HIEULUC' END AS TinhTrang
                       FROM dbo.HT_UYQUYEN U JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))
                       ORDER BY U.ToanBo, U.NgayTao DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    ;THROW 51972, N'Lệnh không hợp lệ.', 1;
END
GO

/* 09/12/2026 gộp lại (hồi quy 08/12): sp_CL_CHAMNHANH_CaNhan ← anh_batbuoc 06-12 → luong_quanly_chamcong_07-12 → bm12_chot_chan_ghi_07-12 + giữ nhiều điểm 08/12 */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_CaNhan
    @Mode VARCHAR(10), @Ns UNIQUEIDENTIFIER, @Dk UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @TheId UNIQUEIDENTIFIER, @Cach VARCHAR(10),
    @Nguoi NVARCHAR(100), @IP VARCHAR(64), @TB NVARCHAR(400), @Json NVARCHAR(MAX), @ThietBiLech BIT = 0, @Them NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @jc NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @kqC NVARCHAR(MAX), @CaC UNIQUEIDENTIFIER;
    SELECT TOP 1 @CaC = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @VtLat FLOAT, @VtLon FLOAT, @BanKinh INT;
    SELECT TOP 1 @VtLat = LAT, @VtLon = LON, @BanKinh = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @Da;
    DECLARE @TtMoi TINYINT = CASE WHEN @Ns IS NULL THEN 2 ELSE 0 END;

    IF @Mode = 'cham'
    BEGIN
        DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@jc, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@jc, '$.Lon'));
        DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@jc, '$.DoChinhXac')));
        IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
        -- 08/12: NHIỀU ĐIỂM THI CÔNG — xét bán kính theo điểm GẦN NHẤT vị trí người chấm (điểm mặc định + điểm phụ). Linh hoạt, chỉ cảnh báo; không có điểm thì giữ nguyên.
        SELECT @VtLat = Lat, @VtLon = Lon, @BanKinh = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@Da, @Lat, @Lon);
        IF @BanKinh IS NULL SET @BanKinh = 300;
        -- sự kiện từ điện thoại: mã duy nhất ClientEventId, giờ trên máy (lưu tạm khi mất sóng, gửi lại khi có mạng), ảnh chụp thực tế
        DECLARE @Cid VARCHAR(64) = NULLIF(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@jc, '$.ClientEventId'), ''))), 64), '');
        DECLARE @TgTB DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@jc, '$.ThoiGian'), 126), @Muon INT = 0, @GioSai BIT = 0;
        DECLARE @b64C VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@jc) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64C"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhC) < 3000 SET @AnhC = NULL;
        -- 06/12: MẶC ĐỊNH BẮT BUỘC chụp ảnh khi tự chấm (dự án chưa cấu hình); quản lý tắt được từng dự án (CL_CHAMNHANH_BATANH, có lịch sử)
        IF @AnhC IS NULL AND dbo.fn_CL_CHAMNHANH_BatAnh(@Ns, @Da) = 1
            THROW 51339, N'Cần chụp ảnh tại chỗ làm việc khi chấm công vào / ra — bấm lại và chụp ảnh.', 1;
        -- gửi lại cùng ClientEventId (mạng chập chờn, hàng đợi gửi lại): trả kết quả cũ, không ghi lần 2
        IF @Cid IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE ClientEventId = @Cid)
        BEGIN
            SET @kqC = (SELECT TOP 1 1 AS Ok, l.LyDo AS ThongBao, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe, 1 AS DaCo
                        FROM dbo.CL_CHAMNHANH_LOG l WHERE l.ClientEventId = @Cid FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            GOTO TrangThai;
        END
        IF @TgTB IS NULL SET @TgTB = GETDATE();
        ELSE IF @TgTB > DATEADD(MINUTE, 5, GETDATE()) SELECT @TgTB = GETDATE(), @GioSai = 1;            -- giờ máy chạy nhanh: dùng giờ máy chủ, gắn cờ
        ELSE IF @TgTB < DATEADD(HOUR, -48, GETDATE()) THROW 51326, N'Bản ghi chấm công quá cũ (hơn 48 giờ) — báo người quản lý chấm bù.', 1;
        SET @Muon = DATEDIFF(MINUTE, @TgTB, GETDATE());
        DECLARE @NgCham DATE = CAST(@TgTB AS DATE);
        -- giới hạn tần suất: thẻ / điện thoại < 5 giây / lần (bấm liên tục; bỏ qua lượt gửi muộn từ hàng đợi); tối đa 20 lần / ngày; IP tối đa 40 lần / 10 phút
        IF @TheId IS NOT NULL AND @Muon < 2 AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian > DATEADD(SECOND, -5, GETDATE()) AND (Loai IS NOT NULL OR KetQua = 'TUCHOI'))
            THROW 51303, N'Thao tác quá nhanh, chờ vài giây rồi thử lại.', 1;
        -- BAM-KHONG-GIOIHAN-1312: bỏ giới hạn 20 lượt / thẻ / ngày (51304) — giữ chống bấm liên tục 5 giây + giới hạn IP 10 phút
        IF @IP IS NOT NULL AND @Cach <> 'TK' AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @IP AND CachCham IN ('QR', 'DIEM') AND ThoiGian > DATEADD(MINUTE, -10, GETDATE())) >= 40
            THROW 51305, N'Thiết bị này thao tác quá nhiều lần. Vui lòng thử lại sau.', 1;
        /* PHÂN LOẠI (không chặn): HỢP LỆ NGAY = trong bán kính + GPS đạt chuẩn (≤ 100 m) + gửi đúng lúc (≤ 10 phút) — 04/12: KHÔNG bắt chụp ảnh, chỉ cần toạ độ vị trí;
           còn lại GẮN CỜ CHỜ DUYỆT kèm lý do: ngoài bán kính, sai số GPS cao, không có vị trí, không có ảnh, đồng bộ muộn (mất sóng), giờ máy sai.
           Bán kính công trường do người quản lý chọn («Đặt vị trí dự án»); dự án chưa đặt vị trí thì không xét khoảng cách. */
        DECLARE @Kc INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VtLat, @VtLon, @Lat, @Lon), @Npv BIT = 0, @LyDoQ NVARCHAR(300) = NULL, @CanhBao NVARCHAR(300) = NULL;
        DECLARE @co TABLE (i INT IDENTITY, t NVARCHAR(120));
        IF @Lat IS NULL INSERT @co VALUES (N'không có vị trí GPS');
        ELSE IF @DoCX > 100 INSERT @co VALUES (N'sai số GPS ±' + CAST(@DoCX AS NVARCHAR(10)) + N' m');
        IF @Kc IS NOT NULL AND @Kc > @BanKinh + CASE WHEN ISNULL(@DoCX, 0) > 100 THEN 100 ELSE ISNULL(@DoCX, 0) END
            INSERT @co VALUES (N'ngoài bán kính: cách ' + FORMAT(@Kc, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BanKinh AS NVARCHAR(10)) + N' m)');
        IF @Muon > 10 INSERT @co VALUES (N'đồng bộ muộn ' + CASE WHEN @Muon >= 120 THEN CAST(@Muon / 60 AS NVARCHAR(10)) + N' giờ' ELSE CAST(@Muon AS NVARCHAR(10)) + N' phút' END + N' (mất sóng)');
        IF @GioSai = 1 INSERT @co VALUES (N'giờ trên máy sai');
        IF EXISTS (SELECT 1 FROM @co) SELECT @Npv = CASE WHEN EXISTS (SELECT 1 FROM @co WHERE t LIKE N'ngoài bán kính%' OR t LIKE N'không có vị trí%' OR t LIKE N'sai số GPS%') THEN 1 ELSE 0 END,
                                             @CanhBao = LEFT(STUFF((SELECT N'; ' + t FROM @co ORDER BY i FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N''), 300);
        DECLARE @KqQr VARCHAR(10), @LD NVARCHAR(300), @LoaiRa VARCHAR(5), @GioRa DATETIME, @LogId BIGINT;
        DECLARE @CoAnhB BIT = CASE WHEN @AnhC IS NULL THEN 0 ELSE 1 END;
        DECLARE @TkCty UNIQUEIDENTIFIER = dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns), @CcId UNIQUEIDENTIFIER, @CcVao DATETIME, @CcRa DATETIME;
        IF @TkCty IS NOT NULL
        BEGIN   -- NHÂN VIÊN CÔNG TY: ghi bảng chấm công công ty CHAMCONG (quy tắc như «Chấm công tại hiện trường»: lượt đầu trong ngày = vào, các lượt sau = ra)
            DECLARE @UserCty VARCHAR(100) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @TkCty), @MaDaC NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @Da);
            DECLARE @CaCty UNIQUEIDENTIFIER = ISNULL((SELECT Id FROM dbo.DM_CALAMVIEC WHERE Id = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26'), @CaC);
            BEGIN TRAN;
            SELECT TOP 1 @CcId = Id, @CcVao = GioVao, @CcRa = GioRa FROM dbo.CHAMCONG WITH (UPDLOCK, HOLDLOCK)
            WHERE NhanVienId = @TkCty AND CAST(NgayThang AS DATE) = @NgCham AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
            SET @LoaiRa = CASE WHEN @CcId IS NULL OR @CcVao IS NULL THEN 'VAO' ELSE 'RA' END;
            IF @LoaiRa = 'RA' AND @TgTB < DATEADD(MINUTE, 1, ISNULL(@CcRa, @CcVao)) SET @LD = N'Vừa chấm lúc ' + CONVERT(VARCHAR(5), ISNULL(@CcRa, @CcVao), 108) + N', chờ 1 phút rồi thử lại.';
            ELSE
            BEGIN
                SELECT @GioRa = @TgTB, @KqQr = 'OK';
                IF @CcId IS NULL
                BEGIN
                    SET @CcId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@CcId, @TkCty, @TgTB, @CaCty, @TgTB, @Lat, @Lon, LEFT(N'Quét mã dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N' · VÀO: ' + @CanhBao ELSE N'' END, 500),
                            GETDATE(), @UserCty, GETDATE(), @UserCty, 0, 1);
                END
                ELSE IF @LoaiRa = 'VAO'
                    UPDATE dbo.CHAMCONG SET GioVao = @TgTB, LAT = @Lat, LON = @Lon, IsChamCongTaiHienTruong = 1, NgaySua = GETDATE(), NguoiSua = @UserCty WHERE Id = @CcId;
                ELSE
                    UPDATE dbo.CHAMCONG SET GioRa = @TgTB, LAT_RA = @Lat, LON_RA = @Lon, IsChamCongTaiHienTruong = 1, NgaySua = GETDATE(), NguoiSua = @UserCty,
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'RA: mã dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N' ⚠ ' + @CanhBao ELSE N'' END, 500)
                    WHERE Id = @CcId;
                SET @LD = CASE WHEN @LoaiRa = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioRa, 108) + N' — đã ghi Chấm công công ty';
            END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, Loai, GioGhi, CaId, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech,
                                         ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
            VALUES (@Cach, ISNULL(@KqQr, 'TUCHOI'), @LD, @Ns, @Da, @TheId, @NgCham, CASE WHEN @KqQr = 'OK' THEN @LoaiRa END, @GioRa, @CaCty, @Nguoi, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, NULLIF(@ThietBiLech, 0),
                    CASE WHEN @KqQr = 'OK' THEN @Cid END, @TgTB, @CoAnhB, CASE WHEN @KqQr = 'OK' THEN CASE WHEN @CanhBao IS NULL THEN 1 ELSE 0 END END, @CanhBao, CASE WHEN @KqQr = 'OK' THEN @CcId END);
            SET @LogId = SCOPE_IDENTITY();
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, LogId, Data) VALUES ('CHAM', @Ns, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
            IF @KqQr = 'OK'
            BEGIN   -- 04/12: báo trưởng phòng / người quản lý trực tiếp (nhân viên công ty chấm ở hiện trường dự án bằng quét mã)
                DECLARE @TdQl NVARCHAR(300) = LEFT((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns) + N' chấm ' + CASE WHEN @LoaiRa = 'VAO' THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioRa, 108)
                                                + N' tại hiện trường ' + ISNULL(@MaDaC, N''), 300);
                DECLARE @NdQl NVARCHAR(600) = LEFT(N'Quét mã chấm công dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã ghi Chấm công công ty.', 600);
                DECLARE @UrlQl NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@Da AS VARCHAR(36)));
                DECLARE @MdQl VARCHAR(10) = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END;
                EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkCty, @TdQl, @NdQl, @UrlQl, @Nguoi, @MdQl, @Da;   -- + người quản lý dự án
            END
        END
        ELSE IF @Ns IS NOT NULL
        BEGIN
            BEGIN TRAN;
            EXEC dbo.sp_CL_CHAMNHANH_Ghi @Ns, @Da, @NgCham, @CaC, 'TU', @Cach, @Nguoi, @TheId, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, @KqQr OUTPUT, @LD OUTPUT, @LoaiRa OUTPUT, @GioRa OUTPUT, @ThietBiLech,
                 @TgTB, @CanhBao, @Cid, @CoAnhB, @LogId OUTPUT;
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, LogId, Data) VALUES ('CHAM', @Ns, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
        END
        ELSE
        BEGIN   -- người mới đăng ký (tạm duyệt): chỉ ghi đầu ngày «tạm tính», chưa vào bảng chấm công gốc
            BEGIN TRAN;
            DECLARE @NgD UNIQUEIDENTIFIER, @VaoD DATETIME, @RaD DATETIME;
            SELECT @NgD = Id, @VaoD = GioVao, @RaD = GioRa FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @Da AND Ngay = @NgCham AND DangKyId = @Dk AND NhanSuId IS NULL;
            SET @LoaiRa = CASE WHEN @VaoD IS NULL THEN 'VAO' ELSE 'RA' END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE DangKyId = @Dk AND Ngay = @NgCham AND KetQua = 'OK' AND Loai IS NOT NULL AND ABS(DATEDIFF(SECOND, GioGhi, @TgTB)) < 60) SET @LD = N'Vừa chấm xong, chờ 1 phút rồi thử lại.';
            ELSE IF @RaD IS NOT NULL AND @TgTB <= @RaD SET @LD = N'Đã ra ca lúc ' + CONVERT(VARCHAR(5), @RaD, 108) + N'.';   -- BAM-KHONG-GIOIHAN-1312: ra lại = cập nhật giờ ra
            ELSE IF @LoaiRa = 'RA' AND @TgTB < DATEADD(MINUTE, 5, @VaoD) SET @LD = N'Mới vào ca lúc ' + CONVERT(VARCHAR(5), @VaoD, 108) + N', chưa ra ca được.';
            ELSE
            BEGIN
                SET @GioRa = @TgTB; SET @KqQr = 'OK';
                IF @NgD IS NULL INSERT dbo.CL_CHAMNHANH_NGAY (DuAnId, DangKyId, Ngay, GioVao, TrangThai, Nguon, CanhBao) VALUES (@Da, @Dk, @NgCham, @GioRa, 2, @Cach, CASE WHEN @CanhBao IS NOT NULL THEN N'VAO: ' + @CanhBao END);
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET GioRa = CASE WHEN @LoaiRa = 'RA' THEN @GioRa ELSE GioRa END, GioVao = CASE WHEN @LoaiRa = 'VAO' THEN @GioRa ELSE GioVao END, NgaySua = GETDATE(),
                            CanhBao = CASE WHEN @CanhBao IS NULL THEN CanhBao ELSE LEFT(ISNULL(CanhBao + N' · ', N'') + @LoaiRa + N': ' + @CanhBao, 500) END WHERE Id = @NgD;
                IF @LoaiRa = 'RA'
                BEGIN
                    DECLARE @h FLOAT = dbo.fn_CL_CHAMNHANH_SoGio(@VaoD, @GioRa);
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgD AND ISNULL(TGian, 0) > 0 AND TuDong = 0)
                    BEGIN
                        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgD AND TuDong = 1;
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, TuDong)
                        VALUES (@NgD, (SELECT CASE WHEN COUNT(*) = 1 THEN MAX(CAST(CongViecId AS VARCHAR(36))) END FROM dbo.fn_CL_CHAMNHANH_CongViec(NULL, @Da, @NgCham) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1) /* 10/12/2026 ra_dangky_viec */, CASE WHEN @h > 8 THEN 8 ELSE @h END, CASE WHEN @h > 8 THEN @h - 8 END, 1);
                    END
                END
                SET @LD = CASE WHEN @LoaiRa = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioRa, 108) + N' (tạm tính)';
            END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech,
                                         ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao)
            VALUES (@Cach, ISNULL(@KqQr, 'TUCHOI'), @LD, @Dk, @Da, @TheId, @NgCham, @LoaiRa, @GioRa, @Nguoi, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, NULLIF(@ThietBiLech, 0),
                    CASE WHEN @KqQr = 'OK' THEN @Cid END, @TgTB, CASE WHEN @AnhC IS NULL THEN 0 ELSE 1 END, CASE WHEN @KqQr = 'OK' THEN 0 END, @CanhBao);
            SET @LogId = SCOPE_IDENTITY();
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, LogId, Data) VALUES ('CHAM', @Dk, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
        END
        IF @KqQr = 'OK' AND @TkCty IS NULL AND @Ns IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @NgCham, @Nguoi;   -- chi phí thời gian thực
        -- báo người quản lý chỉ khi lượt chấm BỊ GẮN CỜ (hoặc người mới): lượt hợp lệ ngay không làm phiền
        IF @KqQr = 'OK' AND (@CanhBao IS NOT NULL OR @Ns IS NULL)
        BEGIN
            DECLARE @TenTB NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @Dk));
            DECLARE @SkC NVARCHAR(300) = LEFT(@TenTB + N' ' + LOWER(LEFT(@LyDoQ, 1)) + SUBSTRING(@LyDoQ, 2, 300) + N' — ' + CASE @Cach WHEN 'QR' THEN N'thẻ QR' WHEN 'DIEM' THEN N'điện thoại' ELSE N'tài khoản' END
                                     + CASE WHEN @CanhBao IS NOT NULL THEN N' ⚠ ' + @CanhBao ELSE N'' END
                                     -- GHEP-HOSO-1612: xa điểm thi công → báo luôn vị trí đang đứng (mở tab Duyệt thấy trên bản đồ)
                                     + CASE WHEN @CanhBao LIKE N'%ngoài bán kính%' THEN N' · đang ở ' + CONVERT(VARCHAR(12), CAST(@Lat AS DECIMAL(9,5))) + N', ' + CONVERT(VARCHAR(12), CAST(@Lon AS DECIMAL(9,5))) ELSE N'' END, 300);
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @Da, @SkC, @Nguoi;
        END
        SET @kqC = (SELECT CASE WHEN @KqQr = 'OK' THEN 1 ELSE 0 END AS Ok, @LyDoQ AS ThongBao, @LoaiRa AS Loai, CONVERT(VARCHAR(5), @GioRa, 108) AS Gio, @Kc AS KhoangCachM,
                           CASE WHEN @CanhBao LIKE N'%ngoài bán kính%' THEN 1 ELSE 0 END AS Xa, @Lat AS Lat, @Lon AS Lon, @VtLat AS CtLat, @VtLon AS CtLon, @BanKinh AS BanKinhM,   -- GHEP-HOSO-1612: hiện vị trí hiện tại cho người lao động
                           CASE WHEN @KqQr = 'OK' THEN @CanhBao END AS CanhBao, @Npv AS NgoaiPhamVi, CASE WHEN @KqQr = 'OK' AND @CanhBao IS NULL AND @Ns IS NOT NULL THEN 1 ELSE 0 END AS HopLe,
                           @Muon AS MuonPhut FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @KqQr IS NULL OR @KqQr <> 'OK' THROW 51306, @LyDoQ, 1;
    END

    IF @Mode = 'khai'   -- tự khai sản lượng / giờ theo việc — hôm nay hoặc hôm qua; thay toàn bộ dòng của ngày
    BEGIN
        DECLARE @NgK DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@jc, '$.Ngay')), @HomNay);
        IF dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns) IS NOT NULL THROW 51322, N'Nhân viên công ty chỉ chấm vào / ra (ghi Chấm công công ty), không khai khối lượng thời vụ.', 1;
        IF @NgK > @HomNay OR @NgK < DATEADD(DAY, -1, @HomNay) THROW 51320, N'Chỉ tự khai cho hôm nay hoặc hôm qua.', 1;
        IF dbo.fn_CL_BM12_DaChot(@Da, @NgK) = 1 THROW 51204, N'Sổ chấm công dự án tháng này đã CHỐT (đã chi) — không tự khai thêm được, báo người quản lý.', 1;   -- 07/12
        IF @TheId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian > DATEADD(SECOND, -5, GETDATE()) AND (Loai IS NOT NULL OR KetQua = 'TUCHOI'))
            THROW 51303, N'Thao tác quá nhanh, chờ vài giây rồi thử lại.', 1;
        -- cùng các cột form Chấm công NS chỉnh lý: thường (TGian, NoiDung, KLuong) + OT (OT_TGian, OT_NoiDung, OT_KLuong); Loại = mã công việc; Thưởng thêm do quản lý nhập
        DECLARE @dong TABLE (CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, GhiChu NVARCHAR(300), OT_NoiDung NVARCHAR(300));
        INSERT @dong
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, CongViecId), TRY_CONVERT(FLOAT, TGian), TRY_CONVERT(FLOAT, OT_TGian), TRY_CONVERT(FLOAT, KLuong), TRY_CONVERT(FLOAT, OT_KLuong),
               LEFT(NULLIF(LTRIM(RTRIM(COALESCE(NoiDung, GhiChu))), N''), 300), LEFT(NULLIF(LTRIM(RTRIM(OT_NoiDung)), N''), 300)
        FROM OPENJSON(@jc, '$.Dong') WITH (CongViecId NVARCHAR(50), TGian NVARCHAR(30), OT_TGian NVARCHAR(30), KLuong NVARCHAR(30), OT_KLuong NVARCHAR(30), GhiChu NVARCHAR(400), NoiDung NVARCHAR(400), OT_NoiDung NVARCHAR(400));
        DELETE @dong WHERE TGian IS NULL AND OT_TGian IS NULL AND KLuong IS NULL AND OT_KLuong IS NULL;
        IF EXISTS (SELECT 1 FROM @dong WHERE TGian < 0 OR TGian > 12 OR OT_TGian < 0 OR OT_TGian > 12 OR KLuong < 0 OR KLuong > 1000000 OR OT_KLuong < 0 OR OT_KLuong > 1000000)
            THROW 51321, N'Số giờ (0–12) hoặc sản lượng không hợp lệ.', 1;
        IF (SELECT ISNULL(SUM(ISNULL(TGian, 0) + ISNULL(OT_TGian, 0)), 0) FROM @dong) > 16 THROW 51322, N'Tổng giờ trong ngày vượt 16 giờ.', 1;
        IF EXISTS (SELECT 1 FROM @dong d WHERE d.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0))
            THROW 51323, N'Công việc không hợp lệ.', 1;
        -- 07/12/2026 (luồng người quản lý chấm công, mục 1): chỉ người ĐÃ được duyệt vào dự án VÀ được gắn đầu việc mới tự khai sản lượng;
        --   việc ngoài danh sách được giao chỉ gửi dạng ĐỀ XUẤT phát sinh (bắt buộc lý do) — người quản lý rà soát, nhận / không nhận.
        IF EXISTS (SELECT 1 FROM @dong)
        BEGIN
            IF @Ns IS NULL THROW 51329, N'Bạn chưa được duyệt vào dự án — chờ người quản lý duyệt đăng ký và giao việc rồi mới khai sản lượng.', 1;
            DECLARE @GiaoK TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @GiaoK SELECT CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @NgK) WHERE DaGan = 1;
            IF NOT EXISTS (SELECT 1 FROM @GiaoK) THROW 51329, N'Bạn chưa được giao đầu việc nào trong dự án — liên hệ người quản lý phân công việc trước khi khai sản lượng.', 1;
            IF EXISTS (SELECT 1 FROM @dong d WHERE d.GhiChu IS NULL AND (d.CongViecId IS NULL OR d.CongViecId NOT IN (SELECT CongViecId FROM @GiaoK)))
                THROW 51329, N'Việc ngoài danh sách được giao chỉ gửi dạng đề xuất phát sinh — ghi rõ lý do phát sinh.', 1;
        END
        -- 05/12/2026: CHỨNG TỪ kèm tự khai (mua sắm, thuê mướn, phí…): $.ChungTu [{CongViecId, Ten, Loai, Data = base64}], $.ChungTuXoa [Id tệp đã gửi]
        --             lưu KT_DINHKEM RefType 'CNTK', RefId = CL_CHAMNHANH_NGAY.Id, GhiChu = CongViecId; duyệt → chép sang dòng chấm công ('CCCV')
        DECLARE @ctK TABLE (CongViecId UNIQUEIDENTIFIER, Ten NVARCHAR(255), Loai NVARCHAR(100), Data VARBINARY(MAX));
        INSERT @ctK
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.CongViecId), LEFT(ISNULL(NULLIF(LTRIM(RTRIM(o.Ten)), N''), N'chung-tu.jpg'), 255), LEFT(LOWER(ISNULL(o.Loai, N'')), 100),
               CAST(N'' AS XML).value('xs:base64Binary(sql:column("o.Data"))', 'VARBINARY(MAX)')
        FROM OPENJSON(@jc, '$.ChungTu') WITH (CongViecId NVARCHAR(50), Ten NVARCHAR(400), Loai NVARCHAR(200), Data VARCHAR(MAX)) o;
        DELETE @ctK WHERE Data IS NULL OR DATALENGTH(Data) = 0;
        IF (SELECT COUNT(*) FROM @ctK) > 10 THROW 51327, N'Tối đa 10 tệp chứng từ mỗi lần gửi.', 1;
        IF EXISTS (SELECT 1 FROM @ctK WHERE DATALENGTH(Data) > 6291456 OR (Loai NOT LIKE N'image/%' AND Loai <> N'application/pdf'))
            THROW 51327, N'Chứng từ chỉ nhận ảnh hoặc PDF, mỗi tệp tối đa 6 MB.', 1;
        IF EXISTS (SELECT 1 FROM @ctK c WHERE c.CongViecId IS NULL OR NOT EXISTS (SELECT 1 FROM @dong d WHERE d.CongViecId = c.CongViecId))
            THROW 51327, N'Chứng từ phải gắn với một việc có số liệu trong khai báo.', 1;
        BEGIN TRAN;
        DECLARE @NgK2 UNIQUEIDENTIFIER, @TtK TINYINT;
        SELECT @NgK2 = Id, @TtK = TrangThai FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK, HOLDLOCK)
        WHERE DuAnId = @Da AND Ngay = @NgK AND ((NhanSuId = @Ns AND DangKyId IS NULL) OR (@Ns IS NULL AND NhanSuId IS NULL AND DangKyId = @Dk));
        IF @TtK = 1 BEGIN ROLLBACK; THROW 51324, N'Ngày này đã được duyệt — muốn sửa hãy báo người quản lý.', 1; END
        IF @TtK = 9 BEGIN ROLLBACK; THROW 51325, N'Ngày này đã bị từ chối.', 1; END
        IF @NgK2 IS NULL
        BEGIN
            SET @NgK2 = NEWID();
            INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, DangKyId, Ngay, TrangThai, Nguon) VALUES (@NgK2, @Da, @Ns, CASE WHEN @Ns IS NULL THEN @Dk END, @NgK, @TtMoi, @Cach);
        END
        ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NgaySua = GETDATE() WHERE Id = @NgK2;
        -- /* 10/12/2026 tukhai_tughi_bangcong */ khai lại khi đã tự ghi → hoàn số tự ghi lần trước (ô quản lý chưa sửa) rồi ghi số mới
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgK2 AND GhiBangCong IS NOT NULL) EXEC dbo.sp_CL_CHAMNHANH_HoanTuKhai @NgK2, @Nguoi;
        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgK2 AND (TuDong = 0 OR EXISTS (SELECT 1 FROM @dong WHERE ISNULL(TGian, 0) > 0));
        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung) SELECT @NgK2, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung FROM @dong;
        -- 05/12/2026: chứng từ tự khai — xoá tệp đã gửi (chỉ của ngày này), thêm tệp mới, chặn khi việc «Chứng từ: Bắt buộc» chưa có tệp
        UPDATE k SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(ISNULL(@Nguoi, N'tukhai'), 256)
        FROM dbo.KT_DINHKEM k JOIN OPENJSON(@jc, '$.ChungTuXoa') x ON TRY_CONVERT(UNIQUEIDENTIFIER, x.value) = k.Id
        WHERE k.RefType = 'CNTK' AND k.RefId = @NgK2 AND ISNULL(k.IsDeleted, 0) = 0;
        INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
        SELECT NEWID(), 'CNTK', @NgK2, Ten, Loai, DATALENGTH(Data), Data, CAST(CongViecId AS VARCHAR(36)), GETDATE(), LEFT(ISNULL(@Nguoi, N'tukhai'), 256), 0 FROM @ctK;
        DECLARE @ThieuCtK NVARCHAR(1000) = (SELECT STRING_AGG(N'«' + c.TenGoi + N'»', N', ') FROM @dong d
                                             JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = d.CongViecId AND q.ChungTu = 2 JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                                             WHERE NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = @NgK2 AND k.GhiChu = CAST(d.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0));
        IF @ThieuCtK IS NOT NULL
        BEGIN
            ROLLBACK;
            SET @ThieuCtK = N'Chưa đính kèm chứng từ cho khoản bắt buộc: ' + @ThieuCtK + N'. Bấm «📎 Chứng từ» ở dòng đó để chụp / chọn hoá đơn rồi gửi lại.';
            THROW 51328, @ThieuCtK, 1;
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, Ngay, NguoiCham, IP, ThietBi)
        VALUES (@Cach, 'OK', N'Tự khai ' + CAST((SELECT COUNT(*) FROM @dong) AS NVARCHAR(5)) + N' dòng việc', @Ns, @Dk, @Da, @TheId, @NgK, @Nguoi, @IP, @TB);
        COMMIT;
        DECLARE @SkK NVARCHAR(300) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @Dk))
                                   + N' tự khai ' + CAST((SELECT COUNT(*) FROM @dong) AS NVARCHAR(5)) + N' việc'
                                   + ISNULL(N', sản lượng ' + FORMAT((SELECT SUM(KLuong) FROM @dong), 'N0', 'vi-VN'), N'') + N' ngày ' + CONVERT(VARCHAR(5), @NgK, 103);
        -- 06/12/2026: có việc PHÁT SINH ngoài dự kiến → ghi rõ trong thông báo người quản lý (sp_CL_CHAMNHANH_ThongBao sẵn có)
        DECLARE @PsK NVARCHAR(400) = (SELECT STRING_AGG(N'«' + ISNULL(c.TenGoi, N'?') + N'»', N', ') FROM @dong d LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                                      CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(@Ns, @Da, @NgK, d.CongViecId, 0) ps WHERE ps.PhatSinh = 1);
        IF @PsK IS NOT NULL SET @SkK = LEFT(@SkK + N' — ĐỀ XUẤT việc phát sinh: ' + @PsK, 300);
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @Da, @SkK, @Nguoi;
        -- /* 10/12/2026 tukhai_tughi_bangcong */ tự khai GHI LUÔN vào bảng công (ngày vẫn chờ duyệt; dòng quản lý đã nhập / sửa không bị đè); lỗi thì giữ chờ duyệt như cũ
        DECLARE @DaGhiK BIT = 0;
        BEGIN TRY BEGIN TRAN; EXEC dbo.sp_CL_CHAMNHANH_GhiTuKhai @NgK2, @Nguoi, 0; COMMIT; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; END CATCH
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgK2 AND GhiBangCong IS NOT NULL) SET @DaGhiK = 1;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @NgK, @Nguoi;   -- chi phí tạm tính (chờ duyệt) cập nhật ngay
        SET @kqC = (SELECT 1 AS Ok, CASE WHEN @DaGhiK = 1 THEN N'Đã ghi vào bảng công — người quản lý sẽ xem xét, sửa nếu cần.' ELSE N'Đã gửi — chờ kiểm tra.' END AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    END

    TrangThai:
    /* ----- trạng thái: hôm nay, việc được khai, 31 ngày gần nhất (đã duyệt / chờ kiểm tra / tạm tính / từ chối) ----- */
    DECLARE @Vao DATETIME, @Ra DATETIME, @cccdQ NVARCHAR(512) = (SELECT NULLIF(LTRIM(RTRIM(CCCD)), N'') FROM dbo.THONGTINNHANSU WHERE Id = @Ns);
    DECLARE @TkTT UNIQUEIDENTIFIER = dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns);
    IF @TkTT IS NOT NULL
        SELECT TOP 1 @Vao = GioVao, @Ra = GioRa FROM dbo.CHAMCONG WHERE NhanVienId = @TkTT AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    ELSE IF @Ns IS NOT NULL
        SELECT TOP 1 @Vao = GioVao, @Ra = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG
        WHERE ISNULL(IsDeleted, 0) = 0 AND CAST(Ngay AS DATE) = @HomNay AND (NhanSuId = @Ns OR (NhanSuId IS NULL AND @cccdQ IS NOT NULL AND CCCD = @cccdQ))
        ORDER BY CASE WHEN NhanSuId = @Ns THEN 0 ELSE 1 END, NgayTao;
    ELSE SELECT @Vao = GioVao, @Ra = GioRa FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @Da AND Ngay = @HomNay AND DangKyId = @Dk AND NhanSuId IS NULL;
    DECLARE @Ngay31 TABLE (Ngay DATE PRIMARY KEY);
    INSERT @Ngay31 SELECT DATEADD(DAY, -v.number, @HomNay) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND 92;   -- 06/12/2026: lịch sử 3 tháng (cũ 31 ngày)
    SELECT (SELECT COALESCE(t.HoTen, k.HoTen) AS HoTen, t.MaNhanSu AS MaNV, d.TenDuAn, d.MaDuAn, CASE WHEN @Ns IS NULL THEN 1 ELSE 0 END AS TamDuyet,
                   CASE WHEN @Ns IS NULL AND k.TrangThai = 0 THEN k.MaXacNhan END AS MaXacNhan,
                   CASE WHEN @Ns IS NULL THEN k.TrangThai END AS DangKyTT, CASE WHEN @Ns IS NULL AND k.TrangThai = 3 THEN k.LyDo END AS DangKyLyDo,
                   CASE WHEN @Ns IS NULL THEN k.SDT END AS DangKySDT, CASE WHEN @Ns IS NULL THEN k.CCCD END AS DangKyCCCD, CASE WHEN @Ns IS NULL THEN CAST(k.ToTruongId AS VARCHAR(36)) END AS DangKyToTruong,
                   JSON_QUERY(CASE WHEN @Ns IS NULL THEN ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (
                        SELECT CAST(t2.Id AS VARCHAR(36)) AS Id, t2.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@Da, @HomNay) nl JOIN dbo.THONGTINNHANSU t2 ON t2.Id = nl.NhanSuId
                        WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                        UNION SELECT CAST(t2.Id AS VARCHAR(36)), t2.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t2 ON t2.Id = a.NhanSuId WHERE dd.Id = @Da
                        /* 10/12/2026 chuagan_noi_luoi */ -- cùng nguồn màn đăng ký (sp_CL_CHAMNHANH 07/12 Đợt 3): người được phân công quản lý chấm công dự án + tổ trưởng đã chọn
                        UNION SELECT CAST(t2.Id AS VARCHAR(36)), t2.HoTen, N'Quản lý chấm công' FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t2 ON t2.Id = q.NhanSuId
                        WHERE q.DuAnId = @Da AND q.TrangThai = 1 AND (q.Quyen & 4) = 4
                          AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                        UNION SELECT CAST(t2.Id AS VARCHAR(36)), t2.HoTen, NULL FROM dbo.THONGTINNHANSU t2 WHERE t2.Id = k.ToTruongId
                        ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]') END) AS ToTruong,
                   JSON_QUERY((SELECT c.TenCa, CONVERT(VARCHAR(5), c.ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), c.ThoiGianKetThuc, 108) AS KetThuc FROM dbo.DM_CALAMVIEC c WHERE c.Id = @CaC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS [Ca],
                   CONVERT(VARCHAR(10), @HomNay, 23) AS Ngay, CONVERT(VARCHAR(5), @Vao, 108) AS GioVao, CONVERT(VARCHAR(5), @Ra, 108) AS GioRa,
                   CASE WHEN @TkTT IS NOT NULL THEN CASE WHEN @Vao IS NULL THEN 'VAO' ELSE 'RA' END   -- công ty: các lượt sau đều là ra (cập nhật giờ ra)
                        WHEN @Vao IS NULL THEN 'VAO' WHEN @Ra IS NULL THEN 'RA' ELSE 'XONG' END AS TiepTheo,
                   CASE WHEN @TkTT IS NOT NULL THEN 1 ELSE 0 END AS CongTy, dbo.fn_CL_CHAMNHANH_BatAnh(@Ns, @Da) AS BatAnh,
                   JSON_QUERY(CASE WHEN @TkTT IS NOT NULL THEN ISNULL((SELECT CONVERT(VARCHAR(10), CAST(c.NgayThang AS DATE), 23) AS Ngay, CONVERT(VARCHAR(5), MIN(c.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), MAX(c.GioRa), 108) AS GioRa
                        FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkTT AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= DATEADD(DAY, -30, @HomNay)
                        GROUP BY CAST(c.NgayThang AS DATE) ORDER BY CAST(c.NgayThang AS DATE) DESC FOR JSON PATH), N'[]') END) AS CongTyNgay,
                   CASE WHEN @VtLat IS NOT NULL THEN 1 ELSE 0 END AS CoViTri, @BanKinh AS BanKinhM,
                   JSON_QUERY(ISNULL((SELECT CAST(cv.CongViecId AS VARCHAR(36)) AS Id, cv.TenGoi, cv.Ma, cv.LoaiChamCongId AS Loai, cv.DinhMuc AS DonViTinh, cv.DonVi AS DinhMucKL, cv.DonVi_GioCong AS GioCong, cv.DaGan, cv.DaGanDuAn, ISNULL(qdK.ChungTu, 0) AS ChungTu
                                      FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @HomNay) cv LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qdK ON qdK.CongViecId = cv.CongViecId WHERE @TkTT IS NULL ORDER BY cv.DaGan DESC, cv.DaGanDuAn DESC, cv.TenGoi FOR JSON PATH), N'[]')) AS CongViec,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), n.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), n.GioRa, 108) AS GioRa,
                                             n.TrangThai, n.LyDo, n.CanhBao,   -- GHEP-HOSO-1612: người lao động thấy cảnh báo của ngày
                                             /* 06/12/2026: kết quả xác nhận / duyệt theo thời gian — ai, khi nào */
                                             ISNULL(NULLIF(LEFT(n.NguoiKiemTraTT, CHARINDEX(N' · ', n.NguoiKiemTraTT + N' · ') - 1), N''), dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra)) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                                             ISNULL(NULLIF(LEFT(n.NguoiDuyetTT, CHARINDEX(N' · ', n.NguoiDuyetTT + N' · ') - 1), N''), dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet)) AS NguoiDuyet, CONVERT(VARCHAR(16), n.NgayDuyet, 120) AS NgayDuyet,
                                             JSON_QUERY(ISNULL((SELECT CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong, ps.PhatSinh,   -- 06/12/2026: việc phát sinh ngoài dự kiến
                                                                       JSON_QUERY(ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.KichThuoc FROM dbo.KT_DINHKEM k
                                                                                          WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]')) AS ChungTu
                                                                FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
                                      FROM dbo.CL_CHAMNHANH_NGAY n
                                      WHERE n.DuAnId = @Da AND n.Ngay >= DATEADD(DAY, -92, @HomNay)   /* 06/12/2026: 31 → 93 ngày */ AND ((n.NhanSuId = @Ns AND n.DangKyId IS NULL) OR (@Ns IS NULL AND n.NhanSuId IS NULL AND n.DangKyId = @Dk))
                                      ORDER BY n.Ngay DESC FOR JSON PATH), N'[]')) AS TuKhai,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, dl.GioVao, dl.GioRa, cg.TGian, cg.OT_TGian, cg.KLuong, cg.ThanhTien, RTRIM(dd.TrangThai) AS DiemDanh,
                                             /* 06/12/2026: sản lượng đã duyệt theo từng việc (bảng công) */
                                             JSON_QUERY(ISNULL((SELECT cv2.TenGoi, SUM(v.TGian) AS TGian, SUM(v.OT_TGian) AS OT_TGian, SUM(v.KLuong) AS KLuong, SUM(v.OT_KLuong) AS OT_KLuong, SUM(v.ThanhTien) AS ThanhTien
                                                                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                                LEFT JOIN dbo.DM_CONGVIEC cv2 ON cv2.Id = v.CongViecId
                                                                WHERE cg.SoDong > 0 AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay
                                                                  AND (v.TGian IS NOT NULL OR v.OT_TGian IS NOT NULL OR v.KLuong IS NOT NULL OR v.OT_KLuong IS NOT NULL OR ISNULL(v.ThanhTien, 0) <> 0)
                                                                GROUP BY cv2.TenGoi ORDER BY cv2.TenGoi FOR JSON PATH), N'[]')) AS Viec
                                      FROM @Ngay31 g
                                      OUTER APPLY (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), c.GioRa, 108) AS GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                                                   WHERE @Ns IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND (c.NhanSuId = @Ns OR (c.NhanSuId IS NULL AND @cccdQ IS NOT NULL AND c.CCCD = @cccdQ))) dl
                                      OUTER APPLY (SELECT SUM(v.TGian) AS TGian, SUM(v.OT_TGian) AS OT_TGian, SUM(v.KLuong) AS KLuong, SUM(v.ThanhTien) AS ThanhTien, COUNT(*) AS SoDong
                                                   FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                   WHERE @Ns IS NOT NULL AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) cg
                                      LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @Da AND dd.Ngay = g.Ngay AND dd.NhanSuId = @Ns
                                      WHERE dl.GioVao IS NOT NULL OR dl.GioRa IS NOT NULL OR cg.SoDong > 0 OR dd.TrangThai IS NOT NULL
                                      ORDER BY g.Ngay DESC FOR JSON PATH), N'[]')) AS DaDuyet,
                   /* 06/12/2026 (GĐ2): thẻ «Tạm tính / Đã nhận» trên trang QR — cùng nguồn bảng lương chỉnh lý:
                      ThangNay = Σ thành tiền bảng công (CHAMCONGNHANSUCHINHLY_CONGVIEC) tháng này ở dự án này (đã duyệt, chưa chi);
                      ChoDuyet = số ngày tự chấm / tự khai chờ kiểm tra; DaNhan = Σ thực nhận đã chi trả (HR_THOIVU_CHITRA) của người này */
                   JSON_QUERY((SELECT MONTH(@HomNay) AS Thang,
                          (SELECT SUM(v.ThanhTien) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE @Ns IS NOT NULL AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0
                              AND c.NgayChamCong >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) AND c.NgayChamCong < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1))) AS ThangNay,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @Da AND n.TrangThai IN (0, 2)
                              AND ((n.NhanSuId = @Ns AND n.DangKyId IS NULL) OR (@Ns IS NULL AND n.NhanSuId IS NULL AND n.DangKyId = @Dk))) AS ChoDuyet,
                          (SELECT SUM(ISNULL(x.ThucNhan, x.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA x WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND ISNULL(x.IsDeleted, 0) = 0) AS DaNhan,
                          (SELECT SUM(ISNULL(x.ThucNhan, x.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA x WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND x.DuAnId = @Da AND ISNULL(x.IsDeleted, 0) = 0) AS DaNhanDuAn,
                          (SELECT TOP 1 RIGHT('0' + CAST(x.Thang AS VARCHAR(2)), 2) + '/' + CAST(x.Nam AS VARCHAR(4)) FROM dbo.HR_THOIVU_CHITRA x
                            WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.Nam DESC, x.Thang DESC) AS KyCuoi
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tien,
                   JSON_QUERY(CASE WHEN JSON_VALUE(@kqC, '$.Loai') IN ('VAO', 'RA') AND @Da IS NOT NULL THEN (SELECT ch.Chuoi, ch.SoNguoi FROM dbo.fn_CL_DIEM_ChuoiNgay(@Da, @HomNay) ch FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END) AS DiemChuoi,   -- DONGVIEN-1612: chỉ tính ngay sau lượt chấm
                   JSON_QUERY(@kqC) AS KetQua, JSON_QUERY(@Them) AS Them
            FROM (SELECT 1 x) z
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = @Ns
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = @Dk
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = @Da
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

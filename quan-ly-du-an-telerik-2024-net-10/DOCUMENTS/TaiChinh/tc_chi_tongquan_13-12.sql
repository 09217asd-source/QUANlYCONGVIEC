/* =====================================================================================================
   THU – CHI › CHI — Chi-A (13/12/2026): tab «Tổng quan chi» + «Chi phí thực tế» trong /QuanLyChi/Index
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_ThuChi_PhanChi_4Hinh_13-12.md (chủ dự án «làm tiếp» sau Thu Đợt C).
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 sp_TC_Chi 5CA9FF9F khớp DEV)
   CHỈ ĐỌC — không tạo bảng, không ghi dữ liệu. Một nguồn số (không chép):
     · Biến phí thực tế  = dbo.fn_DUAN_ChiPhiThucTe (TinhVao = 1) — cùng nguồn Lãi lỗ / Điều hành / Chi phí dự án
     · Định phí thực tế  = lương đã phân bổ theo tháng DUAN_PHANBO_CHIPHINHANSU (Loai DUAN = phân bổ về dự án; BENCH / NOIBO = chung)
     · Kế hoạch biến phí = kế hoạch chi phí dự án bản mới nhất (DUAN_KEHOACH_CHIPHI.TongChiPhiKeHoach — toàn kỳ dự án)
     · Kế hoạch định phí = Kế hoạch tài chính năm (sp_TC_KeHoachNam) — màn tự tính bằng SBTcKeHoach.tinh (một công thức), không ở đây
   dbo.sp_TC_Chi @iLenh: tong (tổng hợp năm) | ds (danh sách khoản chi năm, lọc DuAnId / Nhom) — trả 1 cột Json.
   Quyền: BE api/quanlychi/tcchi-doc (Xem «Quản lý chi»).
   Phục hồi: DROP PROCEDURE dbo.sp_TC_Chi (không đụng dữ liệu).
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TC_Chi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    IF @lenh NOT IN ('tong', 'ds') THROW 52301, N'Chức năng không hợp lệ.', 1;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2000 OR @nam > 2100 THROW 52302, N'Năm không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52303, N'Không xác định được người dùng.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);

    /* ---- khoản chi thực tế trong năm (biến phí) ---- */
    SELECT f.DuAnId, f.Ngay, f.Nguon, f.NguonId, f.SoTien, f.NoiDung, f.TrangThai, f.Url, f.NghiTrung,
           CASE f.Nguon WHEN 'TUCHI' THEN N'Chi trực tiếp' WHEN 'THOIVU' THEN N'Nhân công thời vụ' WHEN 'CONGTAC' THEN N'Công tác phí – tạm ứng'
                        WHEN 'DNTT' THEN N'Thanh toán theo đề nghị' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'GHINHAN' THEN N'Ghi nhận theo kế hoạch'
                        WHEN 'DINHKY' THEN N'Chi phí định kỳ' WHEN 'TAISAN' THEN N'Thiết bị giao dự án' WHEN 'XE' THEN N'Xe – phương tiện'
                        WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (QLDA 360)' ELSE f.Nguon END Nhom
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@dau, @cuoi) f
    WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL
    OPTION (MAXRECURSION 1000);
    -- phân loại khoản chi (Đợt 8) nếu đã gán thì dùng tên khoản đó
    UPDATE c SET Nhom = CASE p.Khoan WHEN 'THUENGOAI' THEN N'Thuê dịch vụ ngoài' WHEN 'VATTU' THEN N'Thiết bị – vật tư' WHEN 'NHANCONG' THEN N'Nhân công'
                                     WHEN 'KHAC_TK' THEN N'Triển khai khác' WHEN 'XT_A' THEN N'Xúc tiến (a)' WHEN 'XT_B' THEN N'Xúc tiến (b)' WHEN 'VH' THEN N'Vận hành dự án' ELSE c.Nhom END
    FROM #cp c JOIN dbo.DUAN_CHIPHI_PHANLOAI p ON p.Nguon = c.Nguon AND p.NguonId = c.NguonId;

    /* ---- định phí: lương đã phân bổ theo tháng ---- */
    SELECT Thang, DuAnId = CASE WHEN Loai = 'DUAN' THEN DuAnId END, SoTien = SUM(ISNULL(ChiPhiPhanBo, 0))
    INTO #lg
    FROM dbo.DUAN_PHANBO_CHIPHINHANSU
    WHERE Nam = @nam AND IsDeleted = 0
    GROUP BY Thang, CASE WHEN Loai = 'DUAN' THEN DuAnId END;

    IF @lenh = 'ds'
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        DECLARE @nhom NVARCHAR(100) = NULLIF(JSON_VALUE(@iJson, '$.Nhom'), '');
        SELECT (
            SELECT x.Ngay, CAST(x.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, x.Nguon, x.NguonId, x.Nhom, x.NoiDung, x.TrangThai, x.SoTien, x.Url, x.NghiTrung, x.DinhPhi
            FROM (
                SELECT Ngay, DuAnId, Nguon, NguonId, Nhom, NoiDung, TrangThai, SoTien, Url, NghiTrung, 0 DinhPhi FROM #cp
                UNION ALL
                SELECT EOMONTH(DATEFROMPARTS(@nam, l.Thang, 1)), l.DuAnId, 'LUONG', NULL,
                       CASE WHEN l.DuAnId IS NULL THEN N'Định phí chung (lương)' ELSE N'Định phí phân bổ (lương)' END,
                       CONCAT(N'Lương phân bổ tháng ', l.Thang, N'/', @nam, CASE WHEN l.DuAnId IS NULL THEN N' — không thuộc dự án' ELSE N' — theo giờ công' END),
                       N'Phân bổ lương', l.SoTien, '/Luong/SoLuong', 0, 1
                FROM #lg l
            ) x
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
            WHERE (@da IS NULL OR x.DuAnId = @da) AND (@nhom IS NULL OR x.Nhom = @nhom)
            ORDER BY x.Ngay DESC, d.MaDuAn
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* ---- kế hoạch chi phí dự án bản mới nhất ---- */
    SELECT k.DuAnId, k.TongChiPhiKeHoach KeHoach, k.TrangThai, k.PhienBan
    INTO #kh
    FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.DuAnId ORDER BY ISNULL(x.PhienBan, 0) DESC, ISNULL(x.NgaySua, x.NgayTao) DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.DuAnId IS NOT NULL) k
    WHERE k.rn = 1;

    /* ---- luỹ kế toàn kỳ dự án (để so với kế hoạch toàn kỳ) ---- */
    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #lk
    FROM dbo.fn_DUAN_ChiPhiThucTe('2020-01-01', @homNay) f
    WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL GROUP BY f.DuAnId
    OPTION (MAXRECURSION 1000);
    INSERT #lk SELECT DuAnId, SUM(ISNULL(ChiPhiPhanBo, 0)) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE IsDeleted = 0 AND Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId;

    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, ld.TenGoi Nhom, pb.TenGoi Phong, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0 AND (EXISTS (SELECT 1 FROM #cp c WHERE c.DuAnId = da.Id) OR EXISTS (SELECT 1 FROM #lg l WHERE l.DuAnId = da.Id));

    SELECT (
        SELECT @nam Nam,
               (SELECT m.T,
                       ISNULL((SELECT SUM(SoTien) FROM #cp WHERE MONTH(Ngay) = m.T), 0) BienPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lg WHERE Thang = m.T AND DuAnId IS NOT NULL), 0) LuongDuAn,
                       ISNULL((SELECT SUM(SoTien) FROM #lg WHERE Thang = m.T AND DuAnId IS NULL), 0) LuongChung
                FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(T) FOR JSON PATH) Thang,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.Nhom, d.Phong, d.GiaTriHD,
                       k.KeHoach, k.TrangThai TrangThaiKH,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id), 0) BienPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id), 0) DinhPhi,
                       ISNULL((SELECT SUM(SoTien) FROM #lk l WHERE l.DuAnId = d.Id), 0) LuyKe,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 1), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 1 AND 3), 0) Q1,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 2), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 4 AND 6), 0) Q2,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 3), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 7 AND 9), 0) Q3,
                       ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND DATEPART(QUARTER, c.Ngay) = 4), 0) + ISNULL((SELECT SUM(SoTien) FROM #lg l WHERE l.DuAnId = d.Id AND l.Thang BETWEEN 10 AND 12), 0) Q4
                FROM #da d LEFT JOIN #kh k ON k.DuAnId = d.Id ORDER BY d.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               (SELECT Nhom, SUM(SoTien) SoTien, COUNT(*) So FROM #cp GROUP BY Nhom ORDER BY SUM(SoTien) DESC FOR JSON PATH) NhomChi,
               JSON_QUERY((SELECT
                    (SELECT COUNT(*) FROM #da d JOIN #kh k ON k.DuAnId = d.Id JOIN (SELECT DuAnId, SUM(SoTien) S FROM #lk GROUP BY DuAnId) l ON l.DuAnId = d.Id
                     WHERE ISNULL(k.KeHoach, 0) > 0 AND l.S > k.KeHoach) VuotKH,
                    (SELECT COUNT(*) FROM #da d WHERE NOT EXISTS (SELECT 1 FROM #kh k WHERE k.DuAnId = d.Id AND ISNULL(k.KeHoach, 0) > 0)) ChuaKH,
                    (SELECT COUNT(*) FROM #cp WHERE Nguon = 'CONGTAC' AND TrangThai LIKE N'Tạm ứng%' AND Ngay < DATEADD(DAY, -30, @homNay)) TamUngQuaHan,
                    ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nguon = 'CONGTAC' AND TrangThai LIKE N'Tạm ứng%' AND Ngay < DATEADD(DAY, -30, @homNay)), 0) TienTamUngQuaHan,
                    (SELECT COUNT(*) FROM #cp WHERE Nguon = 'DNTT' AND TrangThai LIKE N'Đã duyệt%') DnttChuaChi,
                    ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nguon = 'DNTT' AND TrangThai LIKE N'Đã duyệt%'), 0) TienDnttChuaChi,
                    (SELECT COUNT(*) FROM #cp WHERE NghiTrung = 1) NghiTrung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Viec
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

-- ĐÃ CHẠY PROD 16/12/2026 (chủ dự án «Chạy PROD»); md5 sau = DEV (SoSanh 9BC4AFBB…, NhomChi 3E4CE048…). Phục hồi: phuchoi_QUANLYDUAN_2024.sql
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* =====================================================================================
   07/12/2026 — KẾ HOẠCH CHI PHÍ: TÁCH RÕ CHI TỪ SẢN LƯỢNG ↔ NỘI SUY TỪ LƯƠNG ↔ CHI KHÁC
   Chủ dự án: «trong danh sách của kehoachchiphi: hãy rõ thêm chi tiết, chi nào là nội suy từ lương, chi nào là chi từ sản
   lượng để dễ theo dõi, đồng thời cho thông tin này trong xem hoặc cập nhật kế hoạch chi phí dự án» +
   «ghinhanchiphithucteduan: chính là chức năng cập nhật từ sản lượng chấm công hàng ngày của người lao động và bổ sung các
   loại chi phí khác … những khoản này chính là việc cập nhật sản lượng từ chấm công đưa vào, không tách rời».

   dbo.sp_DUAN_KHCP_NhomChi — CHỈ ĐỌC, một nguồn fn_DUAN_ChiPhiThucTe (TinhVao = 1, như cột «Đã chi thực tế» danh sách) +
   lương phân bổ theo giờ công (DUAN_PHANBO_CHIPHINHANSU / sp_DUAN_PhanBoChiPhiNhanSu_Tinh, như sp_DUAN_KHCP_TheoDoi):
     SANLUONG  tiền công theo chấm công sản lượng của người lao động:
               · khoản «Ghi nhận chi phí thực tế» đổ từ chấm công (GhiChu «[chamnhanh:yyyy-MM:…]», tạm tính → chốt)
               · tiền công chấm công chưa đẩy sang ghi nhận (fn: NguonId 'CL…', tạm tính)
               · chi trả thời vụ theo chấm công (tự chi «thoivu-chitra») · chứng từ tiền công thời vụ (THOIVU)
     LUONG     nội suy từ lương nhân viên công ty tham gia dự án (phân bổ theo giờ công): đã chi / tạm tính (bảng lương chưa chi)
               / ước tính (tháng chưa có bảng lương: giờ × đơn giá giờ tháng gần nhất). Chỉ khi mức xem lương (@iMucXem >= 2).
               KHÔNG cộng vào «Đã chi thực tế» của danh sách (giữ nguyên số một nguồn 07/12) — hiện thành dòng riêng.
     KHAC      chi phí khác bổ sung (ghi nhận nhập tay theo công việc, tự chi, phiếu chi, đề nghị TT, tạm ứng công tác, định kỳ…)
   @iLenh: 'DS' (nhiều dự án @iDanhSach = JSON mảng DuAnId, không lương) · 'DS_LUONG' (có lương) ·
           'CT' (một dự án @iDuAnId: nhóm + nguồn + tháng, không lương) · 'CT_LUONG' (có lương).
   Trả MỘT ô JSON (BE nối chuỗi như sp_DUAN_KHCP_DuTru).
   Chỉ tạo SP (CREATE OR ALTER), không đổi bảng / dữ liệu. Cuối tệp: sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetByPost thêm cột DuAnId
   (bản gốc DEV = PROD md5 7e17b6d4… sao lưu ở _saoluu_sp_GHINHAN_GetByPost_truoc_07-12.sql).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Chạy PROD») — md5 DEV = PROD: NhomChi ee714873…, GetByPost df23b2b8…
   07/12 chiều — bản nhanh (CT chỉ tính tháng dự án có giờ công): DEV + PROD ✓ (chủ dự án «Chạy PROD»; GetByPost không đổi). Số PROD giống bản cũ.
   10/12/2026: LUONG trừ «giảm trừ truy thu» (truy thu cuối năm đã thực thu, fn_DUAN_TruyThuGiamTru) đúng tháng, cột LuongGiamTru + Thang[].GiamTru.
   Gỡ: DROP PROCEDURE dbo.sp_DUAN_KHCP_NhomChi;
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_NhomChi
    @iLenh                 VARCHAR(20),
    @iDuAnId               UNIQUEIDENTIFIER = NULL,
    @iDanhSach             NVARCHAR(MAX) = NULL,
    @iTaiKhoanId           UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong  BIT = 0,
    @iMucXem               INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE), @d1 DATE = '2025-01-01';
    DECLARE @luong BIT = CASE WHEN @iLenh IN ('DS_LUONG', 'CT_LUONG') AND ISNULL(@iMucXem, 0) >= 2 THEN 1 ELSE 0 END;
    DECLARE @ct BIT = CASE WHEN @iLenh IN ('CT', 'CT_LUONG') THEN 1 ELSE 0 END;
    IF @iLenh NOT IN ('DS', 'DS_LUONG', 'CT', 'CT_LUONG') THROW 51800, N'Lệnh không hợp lệ.', 1;
    IF @ct = 1 AND @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;

    /* dự án được xem (cùng quy tắc sp_DUAN_KHCP_TheoDoi) */
    CREATE TABLE #da (Id UNIQUEIDENTIFIER PRIMARY KEY, NgayBatDau DATE NULL);
    INSERT #da (Id, NgayBatDau)
    SELECT da.Id, CAST(ISNULL(da.NgayBatDau, da.KyNgay) AS DATE)
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE da.IsDeleted = 0
      AND ((@ct = 1 AND da.Id = @iDuAnId)
           OR (@ct = 0 AND (ISJSON(ISNULL(@iDanhSach, N'')) <> 1
                            OR da.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@iDanhSach)))))
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));

    /* ---- chi thực tế một nguồn + phân nhóm ---- */
    SELECT f.DuAnId, f.Ngay, f.Nguon, f.NguonId, f.SoTien, f.TrangThai,
           CASE WHEN f.TrangThai LIKE N'%chưa chi%' OR f.TrangThai LIKE N'%tạm tính%' OR f.TrangThai LIKE N'%chưa quyết toán%' THEN 1 ELSE 0 END DuKien,
           CASE WHEN f.Nguon = 'THOIVU' THEN 'SANLUONG'
                WHEN f.Nguon = 'GHINHAN' AND f.NguonId LIKE 'CL%' THEN 'SANLUONG'
                WHEN f.Nguon = 'GHINHAN' AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
                                                     WHERE CAST(k.Id AS VARCHAR(36)) = f.NguonId AND k.GhiChu LIKE N'[[]chamnhanh:%') THEN 'SANLUONG'
                WHEN f.Nguon = 'TUCHI' AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_TUCHI t
                                                   WHERE CAST(t.Id AS VARCHAR(36)) = f.NguonId AND t.GhiChu = 'thoivu-chitra') THEN 'SANLUONG'
                ELSE 'KHAC' END Nhom
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @homNay) f
    JOIN #da d ON d.Id = f.DuAnId
    WHERE f.TinhVao = 1
    OPTION (MAXRECURSION 1000);

    /* ---- lương nội suy theo giờ công (chỉ mức xem lương) — cùng cách sp_DUAN_KHCP_TheoDoi ---- */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    CREATE TABLE #lb (DuAnId UNIQUEIDENTIFIER, Nam INT, Thang INT, ChiPhi DECIMAL(18,0), SoGio FLOAT, SoNguoi INT, TrangThai TINYINT);  -- 0 đã chi · 1 tạm tính · 2 ước tính
    CREATE TABLE #gt (DuAnId UNIQUEIDENTIFIER, Nam INT, Thang INT, SoTien DECIMAL(18,0));  -- 10/12: giảm trừ truy thu đã thực thu
    IF @luong = 1
    BEGIN
        /* tháng cần tính: DS = mọi tháng từ @d1; CT (một dự án) = CHỈ những tháng dự án có giờ công (chi tiết / fix / test —
           cùng nguồn fn_DUAN_GioCong_ThongKe, có thể trước ngày bắt đầu) hoặc đã có phân bổ lưu → dự án không giờ công trả ngay.
           (07/12: trước đó CT lặp mọi tháng, mỗi tháng gọi sp_DUAN_PhanBoChiPhiNhanSu_Tinh 2–6 s → popup PROD ~16 s) */
        CREATE TABLE #th (Th DATE PRIMARY KEY);
        IF @ct = 1
            INSERT #th (Th)
            SELECT DISTINCT DATEFROMPARTS(YEAR(x.Ngay), MONTH(x.Ngay), 1) FROM (
                SELECT ct.NgayHoanThanh Ngay FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
                WHERE cv.DuAnId = @iDuAnId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                UNION ALL
                SELECT l.NgayFix FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId
                WHERE cv.DuAnId = @iDuAnId AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                UNION ALL
                SELECT l.NgayTest FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId
                WHERE cv.DuAnId = @iDuAnId AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                UNION ALL
                SELECT DATEFROMPARTS(Nam, Thang, 1) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE DuAnId = @iDuAnId AND IsDeleted = 0
            ) x
            WHERE x.Ngay >= @d1 AND CAST(x.Ngay AS DATE) <= @homNay;
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1), @y INT, @t INT;
        IF @ct = 1 SET @m = ISNULL((SELECT MIN(Th) FROM #th), DATEADD(MONTH, 1, @homNay));
        WHILE @m <= @homNay
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF @ct = 1 AND NOT EXISTS (SELECT 1 FROM #th WHERE Th = @m) BEGIN SET @m = DATEADD(MONTH, 1, @m); CONTINUE; END
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;
            SET @m = DATEADD(MONTH, 1, @m);
        END
        /* tháng hiện tại chưa có bảng lương / chưa chốt → ước tính = giờ công đã ghi × đơn giá giờ tháng gần nhất có bảng lương */
        DECLARE @mc DATE = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);
        IF NOT EXISTS (SELECT 1 FROM #pb WHERE Nam = YEAR(@mc) AND Thang = MONTH(@mc))
           AND (@ct = 0 OR EXISTS (SELECT 1 FROM #th WHERE Th = @mc))  -- một dự án: chỉ ước tính khi tháng này dự án có giờ công
        BEGIN
            DECLARE @ny INT, @nt INT;
            SELECT TOP 1 @ny = Nam, @nt = Thang FROM dbo.HR_BANGLUONG_THANG
            WHERE IsDeleted = 0 AND Nam * 12 + Thang < YEAR(@mc) * 12 + MONTH(@mc) ORDER BY Nam DESC, Thang DESC;
            IF @ny IS NOT NULL
            BEGIN
                SELECT * INTO #pbGiu FROM #pb;
                DELETE #pb;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0)
                    INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                    FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0;
                ELSE IF NOT EXISTS (SELECT 1 FROM #pbGiu WHERE Nam = @ny AND Thang = @nt)
                    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @ny, @iThang = @nt, @iGhi = 0;
                ELSE
                    INSERT #pb SELECT * FROM #pbGiu WHERE Nam = @ny AND Thang = @nt;
                SELECT NhanSuId, MAX(DonGiaGio) DonGia INTO #dg FROM #pb
                WHERE NhanSuId IS NOT NULL AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 GROUP BY NhanSuId;
                DELETE #pb;
                INSERT #pb SELECT * FROM #pbGiu;
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT YEAR(@mc), MONTH(@mc), g.NhanSuId, MAX(g.TaiKhoanId), g.DuAnId, 'DUAN', SUM(g.SoGio), MAX(d.DonGia), ROUND(SUM(g.SoGio) * MAX(d.DonGia), 0), 'UOCTINH'
                FROM dbo.fn_DUAN_GioCong_ThongKe(@mc, @homNay) g JOIN #dg d ON d.NhanSuId = g.NhanSuId
                WHERE g.DuAnId IS NOT NULL AND ISNULL(g.SoGio, 0) > 0 AND g.DuAnId IN (SELECT Id FROM #da)
                GROUP BY g.NhanSuId, g.DuAnId;
            END
        END
        INSERT #lb (DuAnId, Nam, Thang, ChiPhi, SoGio, SoNguoi, TrangThai)
        SELECT DuAnId, Nam, Thang, SUM(ChiPhiPhanBo), SUM(SoGio), COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)),
               MAX(CASE WHEN NguonChiPhi = 'UOCTINH' THEN 2 ELSE 0 END)
        FROM #pb WHERE Loai = 'DUAN' AND DuAnId IN (SELECT Id FROM #da) GROUP BY DuAnId, Nam, Thang;
        UPDATE l SET TrangThai = 1 FROM #lb l
        WHERE l.TrangThai = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = l.Nam AND b.Thang = l.Thang AND b.TrangThaiDuyet = 3);
        /* 10/12/2026: truy thu cuối năm đã thực thu (trừ vào thưởng) → giảm lương nội suy của dự án đúng tháng, chia theo tỷ lệ phân bổ
           lương tháng đó của chính người đó (bảng phân bổ đã khoá giữ nguyên số; giảm trừ hiện riêng) */
        INSERT #gt (DuAnId, Nam, Thang, SoTien)
        SELECT g.DuAnId, g.Nam, g.Thang, SUM(g.SoTien) FROM dbo.fn_DUAN_TruyThuGiamTru() g
        WHERE g.DuAnId IN (SELECT Id FROM #da) GROUP BY g.DuAnId, g.Nam, g.Thang;
        UPDATE l SET ChiPhi = l.ChiPhi - g.SoTien FROM #lb l JOIN #gt g ON g.DuAnId = l.DuAnId AND g.Nam = l.Nam AND g.Thang = l.Thang;
        INSERT #lb (DuAnId, Nam, Thang, ChiPhi, SoGio, SoNguoi, TrangThai)
        SELECT g.DuAnId, g.Nam, g.Thang, -g.SoTien, 0, 0, 0 FROM #gt g
        WHERE NOT EXISTS (SELECT 1 FROM #lb l WHERE l.DuAnId = g.DuAnId AND l.Nam = g.Nam AND l.Thang = g.Thang);
    END

    IF @ct = 0
    BEGIN
        SELECT ISNULL((
            SELECT CAST(d.Id AS VARCHAR(36)) DuAnId,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'SANLUONG' AND c.DuKien = 0 THEN c.SoTien END), 0) SlDaChi,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'SANLUONG' AND c.DuKien = 1 THEN c.SoTien END), 0) SlTamTinh,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'KHAC' AND c.DuKien = 0 THEN c.SoTien END), 0) KhacDaChi,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'KHAC' AND c.DuKien = 1 THEN c.SoTien END), 0) KhacDuKien,
                   (SELECT SUM(l.ChiPhi) FROM #lb l WHERE l.DuAnId = d.Id AND l.TrangThai = 0) LuongDaChi,
                   (SELECT SUM(l.ChiPhi) FROM #lb l WHERE l.DuAnId = d.Id AND l.TrangThai = 1) LuongTamTinh,
                   (SELECT SUM(l.ChiPhi) FROM #lb l WHERE l.DuAnId = d.Id AND l.TrangThai = 2) LuongUocTinh,
                   (SELECT SUM(g.SoTien) FROM #gt g WHERE g.DuAnId = d.Id) LuongGiamTru,
                   @luong CoLuong
            FROM #da d LEFT JOIN #cp c ON c.DuAnId = d.Id
            GROUP BY d.Id
            FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]');
        RETURN;
    END

    /* ---- một dự án: nhóm · nguồn · tháng ---- */
    DECLARE @ra NVARCHAR(MAX) = (
        SELECT @luong CoLuong,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'SANLUONG' AND DuKien = 0), 0) SlDaChi,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'SANLUONG' AND DuKien = 1), 0) SlTamTinh,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'KHAC' AND DuKien = 0), 0) KhacDaChi,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'KHAC' AND DuKien = 1), 0) KhacDuKien,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 0) LuongDaChi,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 1) LuongTamTinh,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 2) LuongUocTinh,
               (SELECT SUM(SoTien) FROM #gt) LuongGiamTru,
               (SELECT SUM(SoGio) FROM #lb) LuongSoGio,
               JSON_QUERY(ISNULL((SELECT Nhom, Nguon,
                        SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi, SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKien, COUNT(*) SoKhoan
                   FROM #cp GROUP BY Nhom, Nguon ORDER BY Nhom DESC, SUM(SoTien) DESC FOR JSON PATH), N'[]')) Nguon,
               JSON_QUERY(ISNULL((SELECT x.Nam, x.Thang, SUM(x.Sl) Sl, SUM(x.SlTam) SlTam, SUM(x.Khac) Khac, SUM(x.Luong) Luong, MAX(x.LuongTT) LuongTT, NULLIF(SUM(x.GiamTru), 0) GiamTru
                   FROM (SELECT YEAR(Ngay) Nam, MONTH(Ngay) Thang,
                                CASE WHEN Nhom = 'SANLUONG' AND DuKien = 0 THEN SoTien ELSE 0 END Sl,
                                CASE WHEN Nhom = 'SANLUONG' AND DuKien = 1 THEN SoTien ELSE 0 END SlTam,
                                CASE WHEN Nhom = 'KHAC' THEN SoTien ELSE 0 END Khac, CAST(0 AS DECIMAL(18,0)) Luong, CAST(NULL AS TINYINT) LuongTT, CAST(0 AS DECIMAL(18,0)) GiamTru
                         FROM #cp
                         UNION ALL
                         SELECT Nam, Thang, 0, 0, 0, ChiPhi, TrangThai, 0 FROM #lb
                         UNION ALL
                         SELECT Nam, Thang, 0, 0, 0, 0, NULL, SoTien FROM #gt) x
                   GROUP BY x.Nam, x.Thang ORDER BY x.Nam DESC, x.Thang DESC FOR JSON PATH), N'[]')) Thang
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    -- 16/12/2026: nơi gọi đã tạo #nhomchi_ra → ghi thẳng (tránh INSERT…EXEC lồng nhau); không có → trả kết quả như cũ
    IF OBJECT_ID('tempdb..#nhomchi_ra') IS NOT NULL INSERT #nhomchi_ra (J) VALUES (@ra);
    ELSE SELECT @ra;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiPhiSoSanh
    @iLenh    VARCHAR(20) = 'DOC',          -- DOC · CHIA_TRINH · CHIA_DUYET · CHIA_TRALAI · CHIA_MOLAI · CHIA_LS
    @iDuAnId  UNIQUEIDENTIFIER,
    @iNguoi   VARCHAR(256) = NULL,
    @iXemHD   BIT = 0,
    @iMucXem  INT = 2,
    @iLyDo    NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51990, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem chi phí và phân chia lợi nhuận dự án.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND IsDeleted = 0) THROW 51991, N'Không tìm thấy dự án.', 1;

    DECLARE @duyet BIT = CASE WHEN dbo.fn_HT_LaCeo(@iNguoi) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'quanlyduancontroller') & 16 = 16 THEN 1 ELSE 0 END;

    IF @iLenh = 'CHIA_LS'
    BEGIN
        SELECT (SELECT TOP 100 l.HanhDong, l.KeHoach, l.ThucTe, l.TietKiem, l.TyLe, l.Thuong, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       ISNULL(tk.Ten, tk.UserName) NguoiNhan
                FROM dbo.DUAN_CHIA_TIETKIEM_LS l LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = l.NguoiNhanId
                WHERE l.DuAnId = @iDuAnId ORDER BY l.Id DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------- số liệu: một nguồn ---------- */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach DECIMAL(18, 0), TongThucTe DECIMAL(18, 0), TyLeDung DECIMAL(18, 1), LoiNhuanUoc DECIMAL(18, 0));
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = @iMucXem, @iUserName = @iNguoi;
    DECLARE @KH DECIMAL(18, 0) = ISNULL((SELECT TOP 1 KeHoach FROM #tatca), 0),
            @TT DECIMAL(18, 0) = ISNULL((SELECT TOP 1 TongThucTe FROM #tatca), 0),
            @TinhTrang VARCHAR(20) = (SELECT TOP 1 TinhTrang FROM #tatca);
    /* 14/12 (test PROD hienltt): TATCA không tính lương phân bổ theo giờ công (chỉ DS / NGUON / CANHBAO) → cộng lương từ
       sp_DUAN_KHCP_NhomChi CT_LUONG (đã chi + tạm tính + ước tính) khi được xem lương — khớp cột «Thực tế» màn Chi phí dự án. */
    DECLARE @luong DECIMAL(18, 0) = 0;
    IF ISNULL(@iMucXem, 0) >= 2
    BEGIN
        CREATE TABLE #nhomchi_ra (J NVARCHAR(MAX));   -- 16/12/2026: NhomChi ghi thẳng vào đây (trước: INSERT…EXEC lồng nhau → lỗi 8164)
        EXEC dbo.sp_DUAN_KHCP_NhomChi @iLenh = 'CT_LUONG', @iDuAnId = @iDuAnId, @iDanhSach = NULL, @iTaiKhoanId = NULL, @iChiDuAnDuocPhanCong = 0, @iMucXem = 2;
        DECLARE @nc NVARCHAR(MAX) = (SELECT TOP 1 J FROM #nhomchi_ra);
        IF ISJSON(@nc) = 1
            SET @luong = ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongDaChi') AS DECIMAL(18, 0)), 0) + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongTamTinh') AS DECIMAL(18, 0)), 0)
                       + ISNULL(TRY_CAST(JSON_VALUE(@nc, '$.LuongUocTinh') AS DECIMAL(18, 0)), 0);
        SET @TT = @TT + @luong;
    END

    DECLARE @d1 DATE = '2025-01-01', @d2 DATE = CAST(GETDATE() AS DATE);
    SELECT f.Nguon, f.NguonId, f.SoTien, f.Ngay, f.NoiDung, f.TrangThai
    INTO #f FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f WHERE f.TinhVao = 1 AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);
    -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12); còn treo thì chưa tính thưởng
    DECLARE @tuTreo DECIMAL(18, 0) = 0;
    SELECT @tuTreo = ISNULL(SUM(f.SoTien), 0) FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', @d2) f WHERE f.TinhVao = 0 AND f.Nguon = 'CONGTAC' AND f.DuAnId = @iDuAnId OPTION (MAXRECURSION 1000);

    DECLARE @khId UNIQUEIDENTIFIER, @khPB INT, @khTT INT;
    SELECT TOP 1 @khId = Id, @khPB = PhienBan, @khTT = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    -- thực tế theo dòng: khoản ghi nhận gắn dòng (mọi phiên bản kế hoạch của dự án), đúng các khoản fn đã tính
    SELECT k.DongKeHoachId, SUM(f.SoTien) ThucTe, COUNT(*) SoKhoan
    INTO #gan FROM #f f JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON f.Nguon = 'GHINHAN' AND f.NguonId = CAST(k.Id AS VARCHAR(36))
    WHERE k.DongKeHoachId IS NOT NULL GROUP BY k.DongKeHoachId;

    SELECT c.Id, ISNULL(n.TenGoi, N'Chi phí khác') Nhom, c.NhomViecId, c.NoiDungChi NoiDung, c.DVT,
           ISNULL(c.SoLuong, c.KhoiLuong) SoLuong, c.DonGia, c.ThoiGian, ISNULL(c.ThanhTien, 0) KeHoach,
           ISNULL(g.ThucTe, 0) ThucTe, ISNULL(g.SoKhoan, 0) SoKhoan, c.GhiChu
    INTO #dong
    FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN n ON n.Id = c.NhomViecId
    LEFT JOIN #gan g ON g.DongKeHoachId = c.Id
    WHERE c.KeHoachId = @khId AND ISNULL(c.IsDeleted, 0) = 0;
    -- khoản gắn dòng của phiên bản cũ (dòng không còn ở phiên bản mới nhất) → vẫn hiện, không mất số
    INSERT #dong (Id, Nhom, NhomViecId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu)
    SELECT c.Id, ISNULL(n.TenGoi, N'Chi phí khác'), c.NhomViecId, c.NoiDungChi + N' (phiên bản kế hoạch cũ)', c.DVT, NULL, NULL, NULL, 0, g.ThucTe, g.SoKhoan, c.GhiChu
    FROM #gan g JOIN dbo.DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = g.DongKeHoachId
    LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN n ON n.Id = c.NhomViecId
    WHERE NOT EXISTS (SELECT 1 FROM #dong d WHERE d.Id = g.DongKeHoachId);

    DECLARE @daGan DECIMAL(18, 0) = ISNULL((SELECT SUM(ThucTe) FROM #dong), 0),
            @sumDong DECIMAL(18, 0) = ISNULL((SELECT SUM(KeHoach) FROM #dong), 0);

    -- chưa gắn dòng kế hoạch: theo nguồn + phần dư (lương phân bổ theo giờ công / phải trả NCC)
    SELECT f.Nguon, SUM(f.SoTien) SoTien, COUNT(*) SoKhoan INTO #cg
    FROM #f f
    WHERE NOT (f.Nguon = 'GHINHAN' AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
                                               WHERE CAST(k.Id AS VARCHAR(36)) = f.NguonId AND k.DongKeHoachId IS NOT NULL))
    GROUP BY f.Nguon;
    DECLARE @du DECIMAL(18, 0) = @TT - @daGan - ISNULL((SELECT SUM(SoTien) FROM #cg), 0);
    IF @du <> 0 INSERT #cg (Nguon, SoTien, SoKhoan) VALUES ('LUONG', @du, 0);

    /* ---------- phân chia tiết kiệm ---------- */
    DECLARE @tyLe DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.TyLeLeader') AS DECIMAL(9, 4)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_CHIA_TIETKIEM' AND ISJSON(GiaTri) = 1), 20);
    /* 14/12 chủ dự án «Chỉ triển khai»: phần tiết kiệm tính trên CHI PHÍ TRIỂN KHAI = kế hoạch tổng − chi phí thưởng dự án
       (KeHoachChiPhiService: TongChiPhiKeHoach = ChiPhiTrienKhai + ChiPhiThuong) — quỹ thưởng chưa chi không tính là tiết kiệm. */
    DECLARE @khThuong DECIMAL(18, 0) = ISNULL((SELECT ISNULL(k.ChiPhiThuong, ISNULL(k.TongChiPhiKeHoach, 0) - ISNULL(k.ChiPhiTrienKhai, k.TongChiPhiKeHoach))
                                               FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @khId), 0);
    IF @khThuong < 0 OR @khThuong > @KH SET @khThuong = 0;
    /* 16/12: phần tiết kiệm chỉ tính theo kế hoạch ĐÃ DUYỆT (fn_DUAN_KeHoachHieuLuc; đang điều chỉnh ở tab 04 → bản đã duyệt) và khi không còn tạm ứng treo */
    DECLARE @khDuyet DECIMAL(19, 0) = (SELECT k.Tong FROM dbo.fn_DUAN_KeHoachHieuLuc(@iDuAnId) k);
    DECLARE @lyDoChua NVARCHAR(300) = CASE
        WHEN @KH <= 0 THEN NULL
        WHEN @khDuyet IS NULL THEN N'Kế hoạch chi phí chưa được duyệt nên chưa tính thưởng. Duyệt kế hoạch trước, rồi trình.'
        WHEN ISNULL(@khTT, 0) <> 2 THEN N'Kế hoạch chi phí đang sửa và chưa duyệt lại nên chưa tính thưởng. Duyệt kế hoạch trước, rồi trình.'
        WHEN @tuTreo > 0 THEN CONCAT(N'Dự án còn ', FORMAT(@tuTreo, N'#,0', 'vi-VN'), N' đ tạm ứng chưa quyết toán nên chưa tính thưởng. Quyết toán xong, rồi trình.') END;
    DECLARE @KHtk DECIMAL(18, 0) = CASE WHEN @khTT = 2 AND @khDuyet IS NOT NULL THEN @khDuyet ELSE @KH END - @khThuong;
    DECLARE @tk DECIMAL(18, 0) = @KHtk - @TT;
    DECLARE @thuong DECIMAL(18, 0) = CASE WHEN @lyDoChua IS NULL AND @KHtk > 0 AND @tk > 0 THEN ROUND(@tk * @tyLe / 100, 0) ELSE 0 END;
    DECLARE @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    IF @iLenh IN ('CHIA_TRINH', 'CHIA_DUYET', 'CHIA_TRALAI', 'CHIA_MOLAI')
    BEGIN
        DECLARE @cu TINYINT = (SELECT TrangThai FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId);
        IF @iLenh = 'CHIA_TRINH'
        BEGIN
            IF @cu = 2 THROW 51992, N'Bảng chia lợi nhuận đã duyệt — người duyệt «Mở lại» trước khi trình lại.', 1;
            IF @KHtk <= 0 THROW 51993, N'Dự án chưa có kế hoạch chi phí — chưa tính được phần tiết kiệm.', 1;
            IF @lyDoChua IS NOT NULL THROW 51999, @lyDoChua, 1;
            BEGIN TRAN;
            MERGE dbo.DUAN_CHIA_TIETKIEM t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
            WHEN MATCHED THEN UPDATE SET KeHoach = @KHtk, ThucTe = @TT, TietKiem = @tk, TyLe = @tyLe, Thuong = @thuong,
                 CongTy = CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END, NguoiNhanId = @chuTri, TrangThai = 1,
                 NguoiTrinh = @iNguoi, NgayTrinh = GETDATE(), NguoiDuyet = NULL, NgayDuyet = NULL, LyDo = @iLyDo
            WHEN NOT MATCHED THEN INSERT (DuAnId, KeHoach, ThucTe, TietKiem, TyLe, Thuong, CongTy, NguoiNhanId, TrangThai, NguoiTrinh, NgayTrinh, LyDo)
                 VALUES (@iDuAnId, @KHtk, @TT, @tk, @tyLe, @thuong, CASE WHEN @tk > 0 THEN @tk - @thuong ELSE 0 END, @chuTri, 1, @iNguoi, GETDATE(), @iLyDo);
            INSERT dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, HanhDong, KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, LyDo, Nguoi)
            VALUES (@iDuAnId, 'TRINH', @KHtk, @TT, @tk, @tyLe, @thuong, @chuTri, @iLyDo, @iNguoi);
            COMMIT;
        END
        ELSE
        BEGIN
            IF @duyet = 0 THROW 51994, N'Cần quyền Duyệt «Quản lý dự án» (hoặc CEO) để duyệt / trả lại / mở lại bảng chia lợi nhuận.', 1;
            IF @iLenh IN ('CHIA_DUYET', 'CHIA_TRALAI') AND ISNULL(@cu, 0) <> 1 THROW 51995, N'Bảng chia lợi nhuận không ở trạng thái chờ duyệt.', 1;
            IF @iLenh = 'CHIA_MOLAI' AND ISNULL(@cu, 0) <> 2 THROW 51996, N'Chỉ mở lại bảng đã duyệt.', 1;
            IF @iLenh = 'CHIA_TRALAI' AND NULLIF(LTRIM(@iLyDo), N'') IS NULL THROW 51997, N'Nhập lý do trả lại.', 1;
            IF @iLenh = 'CHIA_DUYET' AND @lyDoChua IS NOT NULL THROW 51999, @lyDoChua, 1;
            IF @iLenh = 'CHIA_DUYET' AND dbo.fn_HT_LaCeo(@iNguoi) = 0
               AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId AND NguoiTrinh = @iNguoi)
                THROW 51998, N'Người trình không tự duyệt bảng chia lợi nhuận của mình (trừ CEO).', 1;
            BEGIN TRAN;
            UPDATE dbo.DUAN_CHIA_TIETKIEM SET TrangThai = CASE @iLenh WHEN 'CHIA_DUYET' THEN 2 WHEN 'CHIA_TRALAI' THEN 3 ELSE 3 END,
                   NguoiDuyet = @iNguoi, NgayDuyet = GETDATE(), LyDo = ISNULL(@iLyDo, LyDo)
            WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_CHIA_TIETKIEM_LS (DuAnId, HanhDong, KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, LyDo, Nguoi)
            SELECT DuAnId, REPLACE(@iLenh, 'CHIA_', ''), KeHoach, ThucTe, TietKiem, TyLe, Thuong, NguoiNhanId, @iLyDo, @iNguoi
            FROM dbo.DUAN_CHIA_TIETKIEM WHERE DuAnId = @iDuAnId;
            COMMIT;
        END
    END

    /* ---------- DOC (và trả lại sau mỗi lệnh ghi) ---------- */
    SELECT (
        SELECT
            JSON_QUERY((SELECT da.MaDuAn Ma, da.TenDuAn Ten, CONVERT(VARCHAR(10), ISNULL(da.NgayBatDau, da.KyNgay), 23) BatDau, CONVERT(VARCHAR(10), da.ThoiGianKetThuc, 23) KetThuc,
                    CAST(da.NguoiChuTriId AS VARCHAR(36)) ChuTriId, ISNULL(ct.Ten, ct.UserName) ChuTri, ct.UserName ChuTriTk, @TinhTrang TinhTrang
             FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAn,
            JSON_QUERY((SELECT CAST(@khId AS VARCHAR(36)) Id, @khPB PhienBan, @khTT TrangThai,
                    CASE @khTT WHEN 0 THEN N'Chưa gửi' WHEN 1 THEN N'Chờ duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Từ chối' END TrangThaiText
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS KeHoachCP,
            JSON_QUERY((SELECT @KH KeHoach, @TT ThucTe, @daGan DaGan, @TT - @daGan ChuaGan, @sumDong KeHoachDong, @KHtk KeHoachTK, @khThuong KeHoachThuong, @tuTreo TamUngChuaQT, @iMucXem MucXem FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
            (SELECT CAST(Id AS VARCHAR(36)) Id, Nhom, CAST(NhomViecId AS VARCHAR(36)) NhomId, NoiDung, DVT, SoLuong, DonGia, ThoiGian, KeHoach, ThucTe, SoKhoan, GhiChu
             FROM #dong ORDER BY CASE WHEN NhomViecId IS NULL THEN 1 ELSE 0 END, Nhom, NoiDung FOR JSON PATH) AS Dong,
            (SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương / chứng từ)'
                                      WHEN 'GHINHAN' THEN N'Ghi nhận chi phí / chấm công sản lượng (chưa gắn dòng kế hoạch)' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                      WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                      WHEN 'DINHKY' THEN N'Định kỳ (Server / License)' WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án'
                                      WHEN 'XE' THEN N'Xe công ty' WHEN 'LUONG' THEN N'Lương nhân viên phân bổ theo giờ công · phải trả nhà cung cấp'
                                      ELSE Nguon END TenNguon, SoTien, SoKhoan
             FROM #cg WHERE SoTien <> 0 ORDER BY SoTien DESC FOR JSON PATH) AS ChuaGan,
            JSON_QUERY((SELECT @tyLe TyLe, @tk TietKiem, @thuong Thuong, CASE WHEN @lyDoChua IS NULL AND @tk > 0 THEN @tk - @thuong ELSE 0 END CongTy, @lyDoChua LyDoChua, @duyet QuyenDuyet,
                    JSON_QUERY((SELECT c.KeHoach, c.ThucTe, c.TietKiem, c.TyLe, c.Thuong, c.CongTy, c.TrangThai,
                            CASE c.TrangThai WHEN 1 THEN N'Chờ phê duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Trả lại' END TrangThaiText,
                            ISNULL(tk.Ten, tk.UserName) NguoiNhan, tk.UserName NguoiNhanTk, c.NguoiTrinh, CONVERT(VARCHAR(16), c.NgayTrinh, 120) NgayTrinh,
                            c.NguoiDuyet, CONVERT(VARCHAR(16), c.NgayDuyet, 120) NgayDuyet, c.LyDo
                     FROM dbo.DUAN_CHIA_TIETKIEM c LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = c.NguoiNhanId WHERE c.DuAnId = @iDuAnId
                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS BanGhi
             FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chia
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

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
            ELSE IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t)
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
                   @luong CoLuong
            FROM #da d LEFT JOIN #cp c ON c.DuAnId = d.Id
            GROUP BY d.Id
            FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]');
        RETURN;
    END

    /* ---- một dự án: nhóm · nguồn · tháng ---- */
    SELECT (
        SELECT @luong CoLuong,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'SANLUONG' AND DuKien = 0), 0) SlDaChi,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'SANLUONG' AND DuKien = 1), 0) SlTamTinh,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'KHAC' AND DuKien = 0), 0) KhacDaChi,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'KHAC' AND DuKien = 1), 0) KhacDuKien,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 0) LuongDaChi,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 1) LuongTamTinh,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 2) LuongUocTinh,
               (SELECT SUM(SoGio) FROM #lb) LuongSoGio,
               JSON_QUERY(ISNULL((SELECT Nhom, Nguon,
                        SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi, SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKien, COUNT(*) SoKhoan
                   FROM #cp GROUP BY Nhom, Nguon ORDER BY Nhom DESC, SUM(SoTien) DESC FOR JSON PATH), N'[]')) Nguon,
               JSON_QUERY(ISNULL((SELECT x.Nam, x.Thang, SUM(x.Sl) Sl, SUM(x.SlTam) SlTam, SUM(x.Khac) Khac, SUM(x.Luong) Luong, MAX(x.LuongTT) LuongTT
                   FROM (SELECT YEAR(Ngay) Nam, MONTH(Ngay) Thang,
                                CASE WHEN Nhom = 'SANLUONG' AND DuKien = 0 THEN SoTien ELSE 0 END Sl,
                                CASE WHEN Nhom = 'SANLUONG' AND DuKien = 1 THEN SoTien ELSE 0 END SlTam,
                                CASE WHEN Nhom = 'KHAC' THEN SoTien ELSE 0 END Khac, CAST(0 AS DECIMAL(18,0)) Luong, CAST(NULL AS TINYINT) LuongTT
                         FROM #cp
                         UNION ALL
                         SELECT Nam, Thang, 0, 0, 0, ChiPhi, TrangThai FROM #lb) x
                   GROUP BY x.Nam, x.Thang ORDER BY x.Nam DESC, x.Thang DESC FOR JSON PATH), N'[]')) Thang
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
END
GO
GO

/* ---- 07/12/2026: popup Ghi nhận cần DuAnId (SP cũ không trả) — chỉ THÊM một cột, giữ nguyên phần còn lại.
   Sao lưu bản gốc: DOCUMENTS/TaiChinh/_saoluu_sp_GHINHAN_GetByPost_truoc_07-12.sql ---- */
-- =============================================
-- Author:		nhidh
-- Update date: 03-11-2026
-- Description: Thêm trường trạng thái chi phí

-- Author:		nhidh
-- Update date: 11-11-2026
-- Description: Điều chỉnh trường tổng kế hoạch lấy từ trường chi phí triển khai của kế hoạch
-- Update date: 07-12-2026 (claude:khcp-nhomchi-0712)
-- Description: Thêm cột DuAnId (popup Ghi nhận: chi phí theo nguồn + Nhập sản lượng)
-- =============================================
CREATE OR ALTER PROC [dbo].[sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetByPost]
	@iKeHoachId UNIQUEIDENTIFIER
AS
BEGIN
	;WITH ChiPhi AS
    (
		SELECT
			ISNULL(SUM(CASE WHEN TrangThaiId = 1 THEN ISNULL(ThanhTienThucTe, 0) ELSE 0 END), 0) AS TongDaChi,
			ISNULL(SUM(CASE WHEN TrangThaiId = 0 THEN ISNULL(ThanhTienThucTe, 0) ELSE 0 END), 0) AS TongChoDuyet,
			ISNULL(SUM(ISNULL(ThanhTienThucTe, 0)), 0) AS TongGhiNhan
		FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI
		WHERE KeHoachId = @iKeHoachId
    )
	SELECT
		kh.Id,
		ISNULL(kh.ChiPhiTrienKhai, 0) AS TongKeHoach,
		-- Thực tế đã chi (đã duyệt)
		cp.TongDaChi AS TongThucTe,
		-- Khoản chờ duyệt
		cp.TongChoDuyet,
		-- Ngân sách còn lại (Kế hoạch - Đã chi - Chờ duyệt)
		(ISNULL(kh.TongChiPhiKeHoach, 0) - cp.TongGhiNhan) AS TongConLai,
		da.TenDuAn,
		da.MaDuAn,
		-- 07/12/2026: dự án của kế hoạch — popup Ghi nhận cần để hiện «Chi phí thực tế theo nguồn» + mở Nhập sản lượng
		kh.DuAnId
	FROM dbo.DUAN_KEHOACH_CHIPHI kh
	CROSS JOIN ChiPhi cp
	LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = kh.DuAnId
	WHERE kh.Id = @iKeHoachId;
END
GO

/* ---- 07/12/2026 tối: danh sách /GhiNhanChiPhiThucTeDuAn cần DuAnId cho cột «Nguồn chi» — chỉ THÊM cột kh.DuAnId.
   Sao lưu bản gốc (DEV = PROD md5 d58a8ed9…): DOCUMENTS/TaiChinh/_saoluu_sp_GHINHAN_GetListPaging_truoc_07-12.sql ---- */
/* 07/12/2026 — Màn /GhiNhanChiPhiThucTeDuAn: cột «Kế hoạch» trước đây = tổng kế hoạch GỒM thưởng (vd. 26.clshdutg 371,7tr)
   trong khi mọi màn khác so chi phí với KẾ HOẠCH TRIỂN KHAI (247,8tr) → «Mức ghi nhận» % sai gốc.
   Sửa: TongChiPhiKeHoach = Σ dòng kế hoạch hiệu lực (= ChiPhiTrienKhai lưu; PROD 07/12 lệch 0 dự án). Tên/kiểu cột giữ nguyên.
   Bản trước: _saoluu_sp_ghinhan_getlistpaging_truoc_07-12.sql (phục hồi = chạy tệp đó).
   Đã chạy: DEV 07/12/2026 · PROD (chưa — chờ chủ dự án «chạy PROD») */
-- =============================================
-- Author:		vunx
-- Create date: 29-10-2026
-- Description:	Lấy danh sách ghi nhận chi phí thực tế dự án

-- Author:		nhidh
-- Update date: 03-11-2026
-- Description:	Bổ xung trường trạng thái cho các khoản chi 
-- Update 07/12/2026 (claude): TongChiPhiKeHoach = KẾ HOẠCH TRIỂN KHAI (Σ dòng kế hoạch hiệu lực, không gồm thưởng)
--   cùng số «Kế hoạch triển khai» ở /KeHoachChiPhi/Index và /ChiPhiDuAn/IndexNew. Tên cột giữ nguyên (BE không đổi).
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetListPaging]
	@iDuAnId			UNIQUEIDENTIFIER = NULL,
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iPageIndex			INT = 0,
	@iRowsPerPage		INT = 20,
	@oTotalRow			BIGINT OUTPUT
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT	kh.Id
			,da.MaDuAn
			,da.TenDuAn
			,kh.NgayKeHoach
			,CAST(ISNULL((SELECT SUM(ISNULL(c.ThanhTien, 0)) FROM DUAN_KEHOACH_CHIPHI_CHITIET c
			              WHERE c.KeHoachId = kh.Id AND ISNULL(c.IsDeleted, 0) = 0 HAVING COUNT(*) > 0),
			             ISNULL(kh.ChiPhiTrienKhai, kh.TongChiPhiKeHoach)) AS FLOAT) AS TongChiPhiKeHoach
			,kh.SoNhomViec
			,kh.NgayDuyet
			,kh.DuAnId		-- 07/12/2026: cột «Nguồn chi» danh sách ghi nhận (sản lượng / lương nội suy / chi khác — sb-nhomchi.js)
			,ISNULL(
				(
					SELECT	SUM(ISNULL(gn.ThanhTienThucTe, 0))
					FROM DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI gn
					WHERE gn.KeHoachId = kh.Id
					AND gn.TrangThaiId = 1
				), 0
			) AS TongGhiNhan
	INTO #TEMP
	FROM DUAN_KEHOACH_CHIPHI kh
	LEFT JOIN DUAN_QUANLYDUAN da ON da.Id = kh.DuAnId
	WHERE kh.IsDeleted <> 1
	AND kh.TrangThai = 2
		AND kh.PhienBan = (
			SELECT MAX(kh2.PhienBan)
			FROM DUAN_KEHOACH_CHIPHI kh2
			WHERE kh2.DuAnId = kh.DuAnId
			  AND kh2.IsDeleted <> 1
		)
		AND (@iDuAnId IS NULL OR KH.DuAnId = @iDuAnId)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DA.MaDuAn LIKE N'%' + @iTextSearch + '%'
			OR DA.TenDuAn LIKE N'%' + @iTextSearch + '%'
			OR KH.NguoiTao LIKE N'%' + @iTextSearch + '%'
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgayDuyet DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO

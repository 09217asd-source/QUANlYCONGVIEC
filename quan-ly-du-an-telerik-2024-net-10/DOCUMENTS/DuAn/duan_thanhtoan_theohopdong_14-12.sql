/* =====================================================================================================
   14/12/2026 — Thanh toán RIÊNG TỪNG HỢP ĐỒNG (chủ dự án «Đúng, làm đi» sau thiết kế «Bảng đợt thanh toán phải thể hiện
   hợp đồng nào, hạng mục nào, công việc nào»; thông tin lấy từ Bảng giá hợp đồng).
   - Bảng phụ DUAN_HOPDONG_DIEUKHOAN_HD (HopDongId): số đợt, tỷ lệ tạm ứng, phương thức xác định khối lượng, % giữ lại bảo hành.
     Không có dòng → hợp đồng đầu tiên dùng điều khoản chung cũ DUAN_HOPDONG_DIEUKHOAN (dữ liệu cũ hiện y như trước).
   - Đợt DUAN_QUANLYDUAN_DOTTHANHTOAN gắn đúng HopDongId; khối lượng đợt DUAN_HOPDONG_DOT_KL chỉ cho công việc con của hợp đồng đó.
   - Thực thu đợt = nghiệm thu − giữ lại bảo hành − thu hồi tạm ứng của chính hợp đồng.
   - PROD: chạy SAU duan_giatrihd_tong_hopdong_14-12.sql + duan_hopdong_3cap_14-12.sql bản 2 (SP này đã gồm cả hai).
   - sp_DUAN_HopDongGiaTri sinh từ định nghĩa đang chạy (bản trước DEV md5 60A18B47 — chạy lại để phục hồi: duan_hopdong_3cap_14-12.sql bản 2); JSON kiểu cũ (lịch sử, phục hồi) vẫn nhận.
   Idempotent. ĐÃ chạy DEV 14/12 (md5 1D04B3F1; thử 2 hợp đồng — tạm ứng / giữ lại / thu hồi / khối lượng riêng, kiểu cũ, phục hồi, báo lỗi theo tên hợp đồng, lưu qua giao diện; dữ liệu thử đã dọn). PROD ✓ 14/12 (md5 1D04B3F1 = DEV; sao lưu _saoluu_PROD_truoc_thanhtoan_theohopdong_14-12.sql).
   ===================================================================================================== */
IF OBJECT_ID('dbo.DUAN_HOPDONG_DIEUKHOAN_HD') IS NULL
CREATE TABLE dbo.DUAN_HOPDONG_DIEUKHOAN_HD (
    HopDongId  UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_HOPDONG_DIEUKHOAN_HD PRIMARY KEY,
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    SoDot      INT NULL,
    TyLeTamUng FLOAT NULL,
    PhuongThuc VARCHAR(20) NULL,
    TyLeGiuLai FLOAT NULL,
    NguoiSua   NVARCHAR(256) NULL,
    NgaySua    DATETIME NULL CONSTRAINT DF_DUAN_HOPDONG_DIEUKHOAN_HD_NgaySua DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_HOPDONG_DIEUKHOAN_HD_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_HOPDONG_DIEUKHOAN_HD'))
    CREATE INDEX IX_DUAN_HOPDONG_DIEUKHOAN_HD_DuAn ON dbo.DUAN_HOPDONG_DIEUKHOAN_HD (DuAnId);
GO
/* ================= PHẦN 3 — sp_DUAN_HopDongGiaTri: dòng hợp đồng gắn công việc chi tiết (CongViecId) =================
   (Vượt trần dự trù chỉ CẢNH BÁO trên giao diện — sp_DUAN_KHCP_DuTru GIỮ NGUYÊN, không sửa.) */
/* 14/12 bản 3 cấp: Hợp đồng → Hạng mục chính → Công việc con (HopDongId, MaDichVu trên dòng; $.HopDong đồng bộ DUAN_QUANLYDUAN_HOPDONG). Bản trước DEV = PROD md5 CED73783.
   sp_DUAN_HopDongGiaTri bản định mức (12/12 khuya): dòng hạng mục hợp đồng gắn công việc chi tiết (CongViecId, danh mục CongViecController) — nhóm của dòng suy từ công việc. Bản gốc DEV = PROD md5 19B91A4B. */
/* ============================== TAB 2: GIÁ TRỊ HỢP ĐỒNG ============================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HopDongGiaTri
    @iLenh     VARCHAR(20),
    @iDuAnId   UNIQUEIDENTIFIER,
    @iDanhSach NVARCHAR(MAX) = NULL,
    @iNguoi    NVARCHAR(256) = NULL,
    @iXemHD    BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF ISNULL(@iXemHD, 0) = 0 THROW 51950, N'Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem và sửa giá trị hợp đồng.', 1;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
        THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256);
    /* 14/12 thanh toán theo từng hợp đồng: đợt / điều khoản kiểu cũ (chung dự án) thuộc hợp đồng đầu tiên */
    DECLARE @hd1 UNIQUEIDENTIFIER = (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao, h.Id);

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay
                FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @json NVARCHAR(MAX) = @iDanhSach;
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_HOPDONG_GIATRI_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51952, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @lenh = 'LUU';
    END

    /* bản đọc hiện tại (dùng cho DOC và làm bản chụp trước khi LUU) */
    DECLARE @doc NVARCHAR(MAX) = (SELECT
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        JSON_QUERY(ISNULL((SELECT g.Id HopDongId,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.SoDot WHEN g.Id = @hd1 THEN dk.SoDot END SoDot,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.TyLeTamUng WHEN g.Id = @hd1 THEN dk.TyLeTamUng END TyLeTamUng,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.PhuongThuc WHEN g.Id = @hd1 THEN dk.PhuongThuc END PhuongThuc, k.TyLeGiuLai
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN_HD k ON k.HopDongId = g.Id
            LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN dk ON dk.DuAnId = @iDuAnId
            WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DieuKhoanHd,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT, h.CongViecId, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, g.GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g
         WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        /* 14/12: công việc đã dự trù («Dự trù công việc» Kế hoạch chi phí) theo hạng mục chính — loại của dự án (tầng 2) trước, nhóm chuẩn danh mục (tầng 1) sau */
        JSON_QUERY(ISNULL((SELECT t.CongViecId, MAX(cv.TenGoi) TenGoi, CAST(NULL AS nvarchar(50)) DVT, CAST(SUM(ISNULL(t.KhoiLuong, 0)) AS float) KhoiLuong,
                CAST(SUM(ISNULL(t.ThanhTien, 0)) AS float) ThanhTien,
                UPPER(COALESCE(
                    (SELECT TOP 1 l.Ma FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @iDuAnId AND k.IsDeleted = 0
                       JOIN dbo.DM_LOAIDUAN l ON l.Id = k.LoaiDuAnId WHERE x.CongViecId = t.CongViecId ORDER BY k.ThuTu),
                    (SELECT TOP 1 l.Ma FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId WHERE m.CongViecId = t.CongViecId ORDER BY m.ThuTu, l.Ma))) MaDichVu
         FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t JOIN dbo.DM_CONGVIEC cv ON cv.Id = t.CongViecId
         WHERE t.DuAnId = @iDuAnId GROUP BY t.CongViecId FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DuTru,
        (SELECT d.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0) THEN d.HopDongId
                     WHEN NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId) THEN @hd1 END HopDongId, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu,
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    IF @lenh = 'DOC' BEGIN SELECT @doc AS Json; RETURN; END
    IF @lenh <> 'LUU' THROW 51953, N'Lệnh không hợp lệ.', 1;
    IF ISJSON(@json) <> 1 THROW 51954, N'Dữ liệu lưu không hợp lệ.', 1;

    DECLARE @gomVat BIT = ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DieuKhoan.DonGiaGomVAT') AS BIT), ISNULL(TRY_CAST(JSON_VALUE(@json, '$.DonGiaGomVAT') AS BIT), 1)),
            @soDot INT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.SoDot'), JSON_VALUE(@json, '$.SoDot')) AS INT),
            @tamUng FLOAT = TRY_CAST(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.TyLeTamUng'), JSON_VALUE(@json, '$.TyLeTamUng')) AS FLOAT),
            @pt VARCHAR(20) = UPPER(ISNULL(ISNULL(JSON_VALUE(@json, '$.DieuKhoan.PhuongThuc'), JSON_VALUE(@json, '$.PhuongThuc')), 'TYLE'));
    IF @pt NOT IN ('TYLE', 'KHOILUONG') SET @pt = 'TYLE';
    IF @soDot IS NOT NULL AND (@soDot < 0 OR @soDot > 24) THROW 51955, N'Số đợt thanh toán từ 0 đến 24.', 1;
    IF @tamUng IS NOT NULL AND (@tamUng < 0 OR @tamUng > 100) THROW 51956, N'Tỷ lệ tạm ứng từ 0 đến 100%.', 1;

    CREATE TABLE #hm (Id UNIQUEIDENTIFIER PRIMARY KEY, ThuTu INT, NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, Truoc FLOAT, Sau FLOAT, CongViecId UNIQUEIDENTIFIER, CoCv BIT, HopDongId UNIQUEIDENTIFIER, MaDichVu NVARCHAR(20), CoHd BIT, LaConLai BIT);
    INSERT #hm (Id, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, CongViecId, CoCv, HopDongId, MaDichVu, CoHd, LaConLai)
    SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()), ROW_NUMBER() OVER (ORDER BY TRY_CAST(j.[key] AS INT)),
           LEFT(LTRIM(RTRIM(j.NoiDung)), 500), LEFT(LTRIM(RTRIM(j.DVT)), 50), j.SoLuong, j.DonGia, j.VAT, (SELECT c.Id FROM dbo.DM_CONGVIEC c WHERE c.Id = TRY_CAST(j.CongViecId AS UNIQUEIDENTIFIER)), j.CoCv,
           TRY_CAST(j.HopDongId AS UNIQUEIDENTIFIER), (SELECT TOP 1 UPPER(l.Ma) FROM dbo.DM_LOAIDUAN l WHERE UPPER(l.Ma) = UPPER(LTRIM(RTRIM(j.MaDichVu)))), j.CoHd, CASE WHEN j.LaConLai = 1 THEN 1 END
    FROM (SELECT o.[key], x.*, q.CoCv, q.CoHd FROM OPENJSON(@json, '$.HangMuc') o
          CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), NoiDung NVARCHAR(500), DVT NVARCHAR(50), SoLuong FLOAT, DonGia FLOAT, VAT FLOAT, CongViecId NVARCHAR(50), HopDongId NVARCHAR(50), MaDichVu NVARCHAR(20), LaConLai BIT) x
          CROSS APPLY (SELECT CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'CongViecId') THEN 1 ELSE 0 END CoCv,
                                     CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'HopDongId') THEN 1 ELSE 0 END CoHd) q) j
    WHERE ISNULL(LTRIM(RTRIM(j.NoiDung)), N'') <> N'';
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(SoLuong, 0) < 0 OR ISNULL(DonGia, 0) < 0 OR ISNULL(VAT, 0) < 0 OR ISNULL(VAT, 0) > 100)
        THROW 51957, N'Số lượng / đơn giá không âm, VAT từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #hm WHERE ISNULL(DVT, N'') = N'' OR SoLuong IS NULL)
        THROW 51958, N'Mỗi hạng mục cần ĐVT và số lượng.', 1;
    -- hạng mục đang có ở dự án khác thì không nhận (chống sửa nhầm Id)
    IF EXISTS (SELECT 1 FROM #hm t JOIN dbo.DUAN_HOPDONG_HANGMUC h ON h.Id = t.Id WHERE h.DuAnId <> @iDuAnId)
        THROW 51959, N'Dữ liệu hạng mục không thuộc dự án này.', 1;
    /* 14/12 Bảng giá 3 cấp: Hợp đồng (DUAN_QUANLYDUAN_HOPDONG — dùng chung màn Quản lý hợp đồng) → Hạng mục chính (MaDichVu = ô «Dịch vụ / Hạng mục chính» tab 01) → Công việc con (dòng).
       Có khoá $.HopDong → đồng bộ danh sách hợp đồng của dự án; không có (dữ liệu / lịch sử cũ) → giữ nguyên. */
    DECLARE @coHd BIT = CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@json) z WHERE z.[key] = 'HopDong') THEN 1 ELSE 0 END;
    CREATE TABLE #hd (Id UNIQUEIDENTIFIER PRIMARY KEY, ThuTu INT, SoHopDong NVARCHAR(200), TenHopDong NVARCHAR(500), Moi BIT, GiaTri FLOAT);
    IF @coHd = 1
    BEGIN
        INSERT #hd (Id, ThuTu, SoHopDong, TenHopDong, Moi, GiaTri)
        SELECT x.Id, MIN(x.ThuTu), MAX(x.SoHopDong), MAX(x.TenHopDong), 0, MAX(CASE WHEN x.GiaTri > 0 THEN ROUND(x.GiaTri, 0) END)
        FROM (SELECT ISNULL(TRY_CAST(j.Id AS UNIQUEIDENTIFIER), NEWID()) Id, TRY_CAST(o.[key] AS INT) ThuTu,
                     LEFT(NULLIF(LTRIM(RTRIM(j.SoHopDong)), N''), 200) SoHopDong, LEFT(NULLIF(LTRIM(RTRIM(j.TenHopDong)), N''), 500) TenHopDong, j.GiaTri
              FROM OPENJSON(@json, '$.HopDong') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), SoHopDong NVARCHAR(200), TenHopDong NVARCHAR(500), GiaTri FLOAT) j) x
        GROUP BY x.Id;
        IF EXISTS (SELECT 1 FROM #hd t JOIN dbo.DUAN_QUANLYDUAN_HOPDONG g ON g.Id = t.Id WHERE g.DuAnId <> @iDuAnId)
            THROW 51963, N'Hợp đồng không thuộc dự án này.', 1;
        UPDATE t SET Moi = 1 FROM #hd t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = t.Id);
        -- hợp đồng mới chưa có dòng nào thì không tạo (tránh hợp đồng rỗng)
        DELETE t FROM #hd t WHERE t.Moi = 1 AND NOT EXISTS (SELECT 1 FROM #hm h WHERE h.HopDongId = t.Id);
        -- dòng gắn hợp đồng không có trong danh sách → hợp đồng đầu tiên
        UPDATE h SET HopDongId = (SELECT TOP 1 Id FROM #hd ORDER BY ThuTu) FROM #hm h WHERE h.CoHd = 1 AND (h.HopDongId IS NULL OR NOT EXISTS (SELECT 1 FROM #hd t WHERE t.Id = h.HopDongId));
        -- bỏ hợp đồng đã có phụ lục / nghiệm thu / giải ngân / đợt đã thu → không xoá được
        DECLARE @bo NVARCHAR(600) = (SELECT TOP 1 ISNULL(g.SoHopDong, g.TenHopDong) FROM dbo.DUAN_QUANLYDUAN_HOPDONG g
            WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM #hd t WHERE t.Id = g.Id)
              AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_GIAINGAN p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0)
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN p WHERE p.HopDongId = g.Id AND ISNULL(p.IsDeleted, 0) = 0 AND (ISNULL(p.DaThanhToan, 0) = 1 OR p.DeNghiThanhToanId IS NOT NULL))
                OR EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC p WHERE p.HopDongId = g.Id)
                OR EXISTS (SELECT 1 FROM dbo.KT_SAOKE_GIAODICH p WHERE p.HopDongId = g.Id)));
        IF @bo IS NOT NULL
        BEGIN
            DECLARE @msgBo NVARCHAR(800) = N'Hợp đồng «' + @bo + N'» đã có phụ lục / nghiệm thu / thanh toán — không bỏ khỏi bảng giá được (sửa ở Quản lý hợp đồng).';
            THROW 51964, @msgBo, 1;
        END
    END
    UPDATE #hm SET Sau = CASE WHEN @gomVat = 1 THEN ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) * (1 + ISNULL(VAT, 0) / 100.0) END;
    UPDATE #hm SET Truoc = CASE WHEN @gomVat = 1 THEN Sau / (1 + ISNULL(VAT, 0) / 100.0) ELSE ISNULL(SoLuong, 0) * ISNULL(DonGia, 0) END;
    DECLARE @tongSau FLOAT = (SELECT ROUND(SUM(Sau), 0) FROM #hm), @tongTruoc FLOAT = (SELECT SUM(Truoc) FROM #hm),
            @tongCu FLOAT = (SELECT GiaTriHD FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);

    /* 14/12 điều khoản + đợt thanh toán RIÊNG TỪNG HỢP ĐỒNG ($.DieuKhoanHd, Dot[].HopDongId); dữ liệu / lịch sử kiểu cũ (chỉ $.DieuKhoan) → một bộ cho hợp đồng đầu tiên */
    DECLARE @coDkh BIT = CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@json) z WHERE z.[key] = 'DieuKhoanHd') THEN 1 ELSE 0 END,
            @hdDau UNIQUEIDENTIFIER = CASE WHEN @coHd = 1 THEN (SELECT TOP 1 Id FROM #hd ORDER BY ThuTu) ELSE @hd1 END, @hdTao UNIQUEIDENTIFIER;
    IF @hdDau IS NULL SELECT @hdDau = NEWID(), @hdTao = NULL;
    IF @hdDau IS NOT NULL AND @coHd = 0 AND @hd1 IS NULL SET @hdTao = @hdDau;
    IF @coHd = 1 AND NOT EXISTS (SELECT 1 FROM #hd) SET @hdTao = @hdDau;
    CREATE TABLE #dkh (HopDongId UNIQUEIDENTIFIER PRIMARY KEY, SoDot INT, TamUng FLOAT, PT VARCHAR(20), GiuLai FLOAT, Tong FLOAT, Ten NVARCHAR(600));
    IF @coDkh = 1
        INSERT #dkh (HopDongId, SoDot, TamUng, PT, GiuLai)
        SELECT x.HopDongId, MAX(x.SoDot), MAX(x.TyLeTamUng), MAX(x.PhuongThuc), MAX(x.TyLeGiuLai)
        FROM (SELECT TRY_CAST(j.HopDongId AS UNIQUEIDENTIFIER) HopDongId, j.SoDot, j.TyLeTamUng, UPPER(j.PhuongThuc) PhuongThuc, j.TyLeGiuLai
              FROM OPENJSON(@json, '$.DieuKhoanHd') WITH (HopDongId NVARCHAR(50), SoDot INT, TyLeTamUng FLOAT, PhuongThuc VARCHAR(20), TyLeGiuLai FLOAT) j) x
        WHERE x.HopDongId IS NOT NULL
          AND (EXISTS (SELECT 1 FROM #hd t WHERE t.Id = x.HopDongId)
               OR (@coHd = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = x.HopDongId AND g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0)))
        GROUP BY x.HopDongId;
    ELSE IF @soDot IS NOT NULL OR @tamUng IS NOT NULL OR EXISTS (SELECT 1 FROM OPENJSON(@json, '$.Dot'))
        INSERT #dkh (HopDongId, SoDot, TamUng, PT, GiuLai) VALUES (@hdDau, @soDot, @tamUng, @pt, 0);
    UPDATE #dkh SET PT = CASE WHEN PT IN ('TYLE', 'KHOILUONG') THEN PT ELSE 'TYLE' END;
    IF EXISTS (SELECT 1 FROM #dkh WHERE SoDot < 0 OR SoDot > 24) THROW 51955, N'Số đợt thanh toán từ 0 đến 24.', 1;
    IF EXISTS (SELECT 1 FROM #dkh WHERE TamUng < 0 OR TamUng > 100) THROW 51956, N'Tỷ lệ tạm ứng từ 0 đến 100%.', 1;
    IF EXISTS (SELECT 1 FROM #dkh WHERE GiuLai < 0 OR GiuLai > 100) THROW 51966, N'Tỷ lệ giữ lại bảo hành từ 0 đến 100%.', 1;
    -- giá trị (sau thuế) từng hợp đồng: số nhập ở dòng hợp đồng → tổng công việc con → số đang lưu; kiểu cũ = tổng bảng giá
    UPDATE k SET Tong = CASE WHEN @coDkh = 0 THEN ISNULL(@tongSau, 0)
                             ELSE COALESCE((SELECT t.GiaTri FROM #hd t WHERE t.Id = k.HopDongId),
                                           (SELECT ROUND(SUM(h.Sau), 0) FROM #hm h WHERE h.HopDongId = k.HopDongId),
                                           (SELECT g.GiaTriHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = k.HopDongId), 0) END,
                 Ten = COALESCE((SELECT ISNULL(t.TenHopDong, t.SoHopDong) FROM #hd t WHERE t.Id = k.HopDongId),
                                (SELECT ISNULL(g.TenHopDong, g.SoHopDong) FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = k.HopDongId), N'Hợp đồng')
    FROM #dkh k;

    /* đợt: 0 = tạm ứng; 1..n theo nghiệm thu — theo từng hợp đồng */
    CREATE TABLE #dot (HopDongId UNIQUEIDENTIFIER NOT NULL, SoDot INT NOT NULL, LoaiDot TINYINT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, SoTien FLOAT, GiuLai FLOAT, KL NVARCHAR(MAX), DotId UNIQUEIDENTIFIER, PRIMARY KEY (HopDongId, SoDot));
    INSERT #dot (HopDongId, SoDot, LoaiDot, TenDot, MocDieuKien, TyLe, KL)
    SELECT x.HopDongId, x.SoDot, CASE WHEN x.SoDot = 0 THEN 1 ELSE 2 END,
           LEFT(ISNULL(NULLIF(LTRIM(RTRIM(x.TenDot)), N''), CASE WHEN x.SoDot = 0 THEN N'Tạm ứng hợp đồng' ELSE N'Đợt ' + CAST(x.SoDot AS nvarchar(5)) END), 500),
           x.MocDieuKien, x.TyLe, x.KL
    FROM (SELECT CASE WHEN @coDkh = 1 THEN TRY_CAST(j.HopDongId AS UNIQUEIDENTIFIER) ELSE @hdDau END HopDongId, j.SoDot, j.TenDot, j.MocDieuKien, j.TyLe, j.KL,
                 ROW_NUMBER() OVER (PARTITION BY CASE WHEN @coDkh = 1 THEN j.HopDongId END, j.SoDot ORDER BY (SELECT 1)) n
          FROM OPENJSON(@json, '$.Dot') WITH (HopDongId NVARCHAR(50), SoDot INT, TenDot NVARCHAR(500), MocDieuKien NVARCHAR(MAX), TyLe FLOAT, KL NVARCHAR(MAX) AS JSON) j) x
    JOIN #dkh k ON k.HopDongId = x.HopDongId
    WHERE x.n = 1 AND x.SoDot IS NOT NULL AND x.SoDot BETWEEN 0 AND ISNULL(k.SoDot, 24);
    INSERT #dot (HopDongId, SoDot, LoaiDot, TenDot, TyLe)
    SELECT k.HopDongId, 0, 1, N'Tạm ứng hợp đồng', k.TamUng FROM #dkh k
    WHERE ISNULL(k.TamUng, 0) > 0 AND NOT EXISTS (SELECT 1 FROM #dot t WHERE t.HopDongId = k.HopDongId AND t.SoDot = 0);
    UPDATE t SET TyLe = ISNULL(k.TamUng, 0) FROM #dot t JOIN #dkh k ON k.HopDongId = t.HopDongId WHERE t.SoDot = 0;
    DELETE #dot WHERE SoDot = 0 AND ISNULL(TyLe, 0) <= 0;
    IF EXISTS (SELECT 1 FROM #dot WHERE ISNULL(TyLe, 0) < 0 OR ISNULL(TyLe, 0) > 100) THROW 51960, N'Tỷ lệ mỗi đợt từ 0 đến 100%.', 1;
    DECLARE @lechTl NVARCHAR(600) = (SELECT TOP 1 k.Ten FROM #dkh k
        WHERE EXISTS (SELECT 1 FROM #dot t WHERE t.HopDongId = k.HopDongId AND t.SoDot > 0)
          AND ABS((SELECT SUM(ISNULL(t.TyLe, 0)) FROM #dot t WHERE t.HopDongId = k.HopDongId AND t.SoDot > 0) - 100) > 0.01);
    IF @lechTl IS NOT NULL
    BEGIN
        DECLARE @msgTl NVARCHAR(800) = N'Hợp đồng «' + @lechTl + N'»: tổng tỷ lệ các đợt thanh toán (không gồm tạm ứng) phải bằng 100%.';
        THROW 51961, @msgTl, 1;
    END
    -- thực thu từng hợp đồng: tạm ứng = HĐ × %TU; đợt k = nghiệm thu − giữ lại bảo hành − thu hồi tạm ứng (dồn từ đợt đầu cho tới hết)
    UPDATE t SET SoTien = ROUND(k.Tong * ISNULL(k.TamUng, 0) / 100.0, 0) FROM #dot t JOIN #dkh k ON k.HopDongId = t.HopDongId WHERE t.SoDot = 0;
    DECLARE @hdC UNIQUEIDENTIFIER, @hdTr UNIQUEIDENTIFIER, @k INT, @con FLOAT = 0, @tong1 FLOAT, @gl1 FLOAT, @nt FLOAT, @gl FLOAT, @th FLOAT;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT t.HopDongId, t.SoDot FROM #dot t WHERE t.SoDot > 0 ORDER BY t.HopDongId, t.SoDot;
    OPEN c; FETCH NEXT FROM c INTO @hdC, @k;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @hdTr IS NULL OR @hdTr <> @hdC
            SELECT @hdTr = @hdC, @tong1 = ISNULL(k.Tong, 0), @gl1 = ISNULL(k.GiuLai, 0), @con = ROUND(ISNULL(k.Tong, 0) * ISNULL(k.TamUng, 0) / 100.0, 0) FROM #dkh k WHERE k.HopDongId = @hdC;
        SET @nt = ROUND(@tong1 * (SELECT ISNULL(TyLe, 0) FROM #dot WHERE HopDongId = @hdC AND SoDot = @k) / 100.0, 0);
        SET @gl = ROUND(@nt * @gl1 / 100.0, 0);
        SET @th = CASE WHEN @con > @nt - @gl THEN @nt - @gl ELSE @con END;
        UPDATE #dot SET GiuLai = @gl, SoTien = @nt - @gl - @th WHERE HopDongId = @hdC AND SoDot = @k;
        SET @con = @con - @th;
        FETCH NEXT FROM c INTO @hdC, @k;
    END
    CLOSE c; DEALLOCATE c;

    BEGIN TRAN;
        INSERT dbo.DUAN_HOPDONG_GIATRI_LS (DuAnId, TruocKhi, TongCu, TongMoi, HanhDong, Nguoi)
        VALUES (@iDuAnId, @doc, @tongCu, @tongSau, CASE WHEN UPPER(@iLenh) = 'PHUCHOI' THEN 'PHUCHOI' ELSE 'LUU' END, @u);

        UPDATE h SET IsDeleted = 1, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM #hm t WHERE t.Id = h.Id);
        UPDATE h SET ThuTu = t.ThuTu, NoiDung = t.NoiDung, DVT = t.DVT, SoLuong = t.SoLuong, DonGia = t.DonGia, VAT = t.VAT, CongViecId = CASE WHEN t.CoCv = 1 THEN t.CongViecId ELSE h.CongViecId END, HopDongId = CASE WHEN t.CoHd = 1 THEN t.HopDongId ELSE h.HopDongId END, MaDichVu = CASE WHEN t.CoHd = 1 THEN t.MaDichVu ELSE h.MaDichVu END, LaConLai = CASE WHEN t.CoHd = 1 THEN t.LaConLai ELSE h.LaConLai END, IsDeleted = 0, NguoiSua = @u, NgaySua = GETDATE()
        FROM dbo.DUAN_HOPDONG_HANGMUC h JOIN #hm t ON t.Id = h.Id;
        INSERT dbo.DUAN_HOPDONG_HANGMUC (Id, DuAnId, ThuTu, NoiDung, DVT, SoLuong, DonGia, VAT, CongViecId, HopDongId, MaDichVu, LaConLai, NguoiSua)
        SELECT t.Id, @iDuAnId, t.ThuTu, t.NoiDung, t.DVT, t.SoLuong, t.DonGia, t.VAT, t.CongViecId, t.HopDongId, t.MaDichVu, t.LaConLai, @u FROM #hm t
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = t.Id);

        MERGE dbo.DUAN_HOPDONG_DIEUKHOAN AS d
        USING (SELECT @iDuAnId DuAnId) s ON d.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET SoDot = @soDot, TyLeTamUng = @tamUng, DonGiaGomVAT = @gomVat, PhuongThuc = @pt, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, SoDot, TyLeTamUng, DonGiaGomVAT, PhuongThuc, NguoiSua) VALUES (@iDuAnId, @soDot, @tamUng, @gomVat, @pt, @u);

        IF @coHd = 1
        BEGIN
            UPDATE g SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM #hd t WHERE t.Id = g.Id);
            UPDATE g SET SoHopDong = ISNULL(t.SoHopDong, g.SoHopDong), TenHopDong = ISNULL(t.TenHopDong, g.TenHopDong), IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g JOIN #hd t ON t.Id = g.Id;
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT t.Id, @iDuAnId, t.SoHopDong, ISNULL(t.TenHopDong, N'Hợp đồng ' + CAST(t.ThuTu + 1 AS NVARCHAR(5))), 0, NULL, 1, N'Tạo ở Bảng giá hợp đồng (Cập nhật dự án)', DATEADD(MILLISECOND, 10 * ISNULL(t.ThuTu, 0), GETDATE()), LEFT(@u, 256), 1, 0
            FROM #hd t WHERE t.Moi = 1;
            -- hạng mục chính của từng hợp đồng (chỉ hợp đồng gửi kèm khoá DichVu; không gửi = giữ nguyên)
            SELECT TRY_CAST(j.Id AS UNIQUEIDENTIFIER) HopDongId, j.DichVu INTO #hdv
            FROM OPENJSON(@json, '$.HopDong') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), DichVu NVARCHAR(MAX) AS JSON) j
            WHERE EXISTS (SELECT 1 FROM OPENJSON(o.[value]) z WHERE z.[key] = 'DichVu');
            DELETE v FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId IN (SELECT HopDongId FROM #hdv)
               OR v.HopDongId IN (SELECT g.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND g.IsDeleted = 1);
            INSERT dbo.DUAN_HOPDONG_DICHVU (HopDongId, MaDichVu, ThuTu)
            SELECT x.HopDongId, x.Ma, MIN(x.n) FROM (
                SELECT h.HopDongId, (SELECT TOP 1 UPPER(l.Ma) FROM dbo.DM_LOAIDUAN l WHERE UPPER(l.Ma) = UPPER(LTRIM(RTRIM(d.[value])))) Ma, TRY_CAST(d.[key] AS INT) n
                FROM #hdv h CROSS APPLY OPENJSON(ISNULL(h.DichVu, N'[]')) d
                WHERE EXISTS (SELECT 1 FROM #hd t WHERE t.Id = h.HopDongId)) x
            WHERE x.Ma IS NOT NULL GROUP BY x.HopDongId, x.Ma;
        END

        IF EXISTS (SELECT 1 FROM #hm)
        BEGIN
            UPDATE dbo.DUAN_QUANLYDUAN SET GiaTriHD = @tongSau, NguoiSua = @u, NgaySua = GETDATE() WHERE Id = @iDuAnId;
            IF @tongTruoc > 0
            BEGIN
                DECLARE @vat FLOAT = ROUND((@tongSau - @tongTruoc) / @tongTruoc * 100.0, 2);
                IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId)
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId AND ISNULL(TyLeVAT, -1) <> @vat)
                    BEGIN
                        INSERT dbo.DUAN_KHOAN_LS (Id, LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi, Ngay)
                        SELECT NEWID(), NEWID(), @iDuAnId, N'TyLeVAT', CONVERT(nvarchar(50), TyLeVAT), CONVERT(nvarchar(50), @vat), N'Tự tính từ bảng giá hợp đồng', @u, GETDATE()
                        FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId;
                        UPDATE dbo.DUAN_KHOAN SET TyLeVAT = @vat, NguoiSua = @u, NgaySua = GETDATE() WHERE DuAnId = @iDuAnId;
                    END
                END
                ELSE INSERT dbo.DUAN_KHOAN (DuAnId, TyLeVAT, GhiChu, NguoiSua, NgaySua) VALUES (@iDuAnId, @vat, N'VAT tự tính từ bảng giá hợp đồng', @u, GETDATE());
            END
        END

        -- đợt thanh toán (một nguồn DUAN_QUANLYDUAN_DOTTHANHTOAN)
        UPDATE t SET DotId = d.Id
        FROM #dot t CROSS APPLY (SELECT TOP 1 x.Id FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                                 WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.SoDot, 0) = t.SoDot
                                   AND (x.HopDongId = t.HopDongId OR (t.HopDongId = @hd1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = x.HopDongId AND g.DuAnId = @iDuAnId)))
                                   AND ISNULL(x.LoaiDot, CASE WHEN ISNULL(x.SoDot, 0) = 0 THEN 1 ELSE 2 END) = t.LoaiDot ORDER BY x.NgayTao) d;
        UPDATE x SET HopDongId = t.HopDongId, TenDot = t.TenDot, MocDieuKien = t.MocDieuKien, TyLePhanTram = t.TyLe, SoTien = t.SoTien, LoaiDot = t.LoaiDot, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #dot t ON t.DotId = x.Id
        WHERE ISNULL(x.DaThanhToan, 0) = 0;   -- đợt đã thu giữ nguyên số
        UPDATE #dot SET DotId = NEWID() WHERE DotId IS NULL;
        /* dự án chưa có hợp đồng → tạo «hợp đồng chính» (cùng cách sp_DUAN_KHCP_Thu) */
        IF @hdTao IS NOT NULL AND EXISTS (SELECT 1 FROM #dot t WHERE t.HopDongId = @hdTao)
           AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.Id = @hdTao)
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT @hdTao, da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
                   ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi lập giá trị hợp đồng (Cập nhật dự án)', GETDATE(), LEFT(@u, 256), 1, 0
            FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId;
        INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, MocDieuKien, TyLePhanTram, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, LoaiDot)
        SELECT t.DotId, t.HopDongId, @iDuAnId, t.SoDot, t.TenDot, t.MocDieuKien, t.TyLe, t.SoTien, 0, GETDATE(), LEFT(@u, 256), GETDATE(), LEFT(@u, 256), 1, 0, t.LoaiDot
        FROM #dot t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = t.DotId);
        -- đợt thừa (chưa thu, chưa đề nghị thanh toán) → xoá mềm
        UPDATE x SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.LoaiDot, 2) IN (1, 2)
          AND ISNULL(x.DaThanhToan, 0) = 0 AND x.DeNghiThanhToanId IS NULL
          AND NOT EXISTS (SELECT 1 FROM #dot t WHERE t.DotId = x.Id);

        -- khối lượng theo đợt × hạng mục (theo tỷ lệ: SL × % đợt; theo khối lượng: số nhập)
        DELETE k FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId IN (SELECT DotId FROM #dot) OR k.HangMucId IN (SELECT Id FROM dbo.DUAN_HOPDONG_HANGMUC WHERE DuAnId = @iDuAnId);
        INSERT dbo.DUAN_HOPDONG_DOT_KL (DotId, HangMucId, KhoiLuong)
        SELECT t.DotId, h.Id,
               CASE WHEN k.PT = 'KHOILUONG' THEN TRY_CAST((SELECT TOP 1 JSON_VALUE(v.[value], '$.KhoiLuong') FROM OPENJSON(t.KL) v
                                                       WHERE TRY_CAST(JSON_VALUE(v.[value], '$.HangMucId') AS UNIQUEIDENTIFIER) = h.Id
                                                          OR TRY_CAST(JSON_VALUE(v.[value], '$.ThuTu') AS INT) = h.ThuTu) AS FLOAT)
                    ELSE ROUND(ISNULL(h.SoLuong, 0) * ISNULL(t.TyLe, 0) / 100.0, 2) END
        FROM #dot t JOIN #dkh k ON k.HopDongId = t.HopDongId CROSS JOIN #hm h
        WHERE t.SoDot > 0 AND (@coDkh = 0 OR ISNULL(h.HopDongId, @hdDau) = t.HopDongId);   -- 14/12: chỉ công việc con của chính hợp đồng đó
        MERGE dbo.DUAN_HOPDONG_DIEUKHOAN_HD AS d
        USING (SELECT HopDongId, SoDot, TamUng, PT, GiuLai FROM #dkh) s ON d.HopDongId = s.HopDongId
        WHEN MATCHED THEN UPDATE SET DuAnId = @iDuAnId, SoDot = s.SoDot, TyLeTamUng = s.TamUng, PhuongThuc = s.PT, TyLeGiuLai = s.GiuLai, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (HopDongId, DuAnId, SoDot, TyLeTamUng, PhuongThuc, TyLeGiuLai, NguoiSua, NgaySua) VALUES (s.HopDongId, @iDuAnId, s.SoDot, s.TamUng, s.PT, s.GiuLai, @u, GETDATE());
        -- giá trị từng hợp đồng = số người dùng nhập ở dòng hợp đồng (số tổng); không nhập → tổng sau thuế các công việc con.
        -- Lệch (công việc con vượt số tổng) vẫn lưu — giao diện cảnh báo đỏ ở dòng tổng; còn thiếu thì dồn vào dòng «Phần còn lại (chung)».
        UPDATE g SET GiaTriHopDong = COALESCE(t.GiaTri, s.Sau), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256)
        FROM dbo.DUAN_QUANLYDUAN_HOPDONG g LEFT JOIN (SELECT h.HopDongId, ROUND(SUM(h.Sau), 0) Sau FROM #hm h WHERE h.HopDongId IS NOT NULL GROUP BY h.HopDongId) s ON s.HopDongId = g.Id
             LEFT JOIN #hd t ON t.Id = g.Id
        WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 AND (s.HopDongId IS NOT NULL OR t.GiaTri IS NOT NULL)   -- 14/12: hợp đồng chỉ có số tổng (chưa có công việc) cũng lưu
          AND ISNULL(g.GiaTriHopDong, -1) <> COALESCE(t.GiaTri, s.Sau);
        -- 14/12 nguyên tắc chung: Giá trị HĐ dự án = Σ các hợp đồng (duan_giatrihd_tong_hopdong_14-12.sql)
        EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iDuAnId = @iDuAnId;
    COMMIT;
    SET @hd1 = (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao, h.Id);

    SELECT (SELECT
        JSON_QUERY((SELECT CAST(da.GiaTriHD AS float) GiaTriHD, da.TenDuAn, da.MaDuAn FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT dk.SoDot, dk.TyLeTamUng, dk.DonGiaGomVAT, dk.PhuongThuc FROM dbo.DUAN_HOPDONG_DIEUKHOAN dk WHERE dk.DuAnId = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DieuKhoan,
        JSON_QUERY(ISNULL((SELECT g.Id HopDongId,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.SoDot WHEN g.Id = @hd1 THEN dk.SoDot END SoDot,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.TyLeTamUng WHEN g.Id = @hd1 THEN dk.TyLeTamUng END TyLeTamUng,
                CASE WHEN k.HopDongId IS NOT NULL THEN k.PhuongThuc WHEN g.Id = @hd1 THEN dk.PhuongThuc END PhuongThuc, k.TyLeGiuLai
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN_HD k ON k.HopDongId = g.Id
            LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN dk ON dk.DuAnId = @iDuAnId
            WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DieuKhoanHd,
        (SELECT h.Id, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, h.DonGia, h.VAT, h.CongViecId, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h
         WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS HangMuc,
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, g.GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g
         WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        /* 14/12: công việc đã dự trù («Dự trù công việc» Kế hoạch chi phí) theo hạng mục chính — loại của dự án (tầng 2) trước, nhóm chuẩn danh mục (tầng 1) sau */
        JSON_QUERY(ISNULL((SELECT t.CongViecId, MAX(cv.TenGoi) TenGoi, CAST(NULL AS nvarchar(50)) DVT, CAST(SUM(ISNULL(t.KhoiLuong, 0)) AS float) KhoiLuong,
                CAST(SUM(ISNULL(t.ThanhTien, 0)) AS float) ThanhTien,
                UPPER(COALESCE(
                    (SELECT TOP 1 l.Ma FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @iDuAnId AND k.IsDeleted = 0
                       JOIN dbo.DM_LOAIDUAN l ON l.Id = k.LoaiDuAnId WHERE x.CongViecId = t.CongViecId ORDER BY k.ThuTu),
                    (SELECT TOP 1 l.Ma FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId WHERE m.CongViecId = t.CongViecId ORDER BY m.ThuTu, l.Ma))) MaDichVu
         FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU t JOIN dbo.DM_CONGVIEC cv ON cv.Id = t.CongViecId
         WHERE t.DuAnId = @iDuAnId GROUP BY t.CongViecId FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DuTru,
        (SELECT d.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0) THEN d.HopDongId
                     WHEN NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.Id = d.HopDongId AND g.DuAnId = @iDuAnId) THEN @hd1 END HopDongId, ISNULL(d.SoDot, 0) SoDot, d.LoaiDot, d.TenDot, d.MocDieuKien, d.TyLePhanTram TyLe, d.SoTien, d.DaThanhToan,
                CASE WHEN d.DeNghiThanhToanId IS NOT NULL OR ISNULL(d.DaThanhToan, 0) = 1 THEN 1 ELSE 0 END DaThu,
                (SELECT k.HangMucId, k.KhoiLuong FROM dbo.DUAN_HOPDONG_DOT_KL k WHERE k.DotId = d.Id FOR JSON PATH) AS KL
         FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
         WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.LoaiDot, 2) IN (1, 2)
         ORDER BY CASE WHEN d.LoaiDot = 1 THEN 0 ELSE 1 END, d.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dot
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

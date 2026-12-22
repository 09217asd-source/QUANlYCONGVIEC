/* 14/12/2026 — TÁCH «Kế hoạch thực hiện» (Cập nhật dự án, tab 03) khỏi «Lập kế hoạch kinh phí» (Kế hoạch chi phí).
   Chủ dự án: «hai chức năng tuy tương tự nhưng hãy tách rời ra chứ không phải liên kết». Bỏ đồng bộ 12/12 khuya (duan_khth_dongbo_dutru_12-12.sql):
   LUU không còn tạo / ghi DUAN_KEHOACH_CHIPHI, _CHITIET ([KHTT]), _CONGVIEC, _DUTRU ([KHTT]), không cập nhật tổng kế hoạch chi phí;
   không khoá theo trạng thái duyệt kế hoạch chi phí; DOC trả KeHoach = null, GoiY rỗng. Dữ liệu: DEV + PROD lúc chạy có 0 dòng [KHTT] → không cần dọn.
   Sinh từ định nghĩa đang chạy (bản trước md5 F56359E2). Idempotent. ĐỪNG sửa chú thích này (nằm trong định nghĩa); tình trạng ghi cuối tệp. */
/* =====================================================================================
   Đồng bộ «Dự trù công việc» (Kế hoạch chi phí) theo «Kế hoạch thực hiện» — 12/12/2026 khuya
   Chủ dự án: «Từ cập nhật này, toàn bộ dữ liệu và hiển thị đồng bộ với Kế hoạch chi phí» → chọn nguồn chung = Kế hoạch thực hiện.
   sp_DUAN_KeHoachThucHien LUU: thêm bước ghi tổng mỗi công việc vào DUAN_KEHOACH_CHIPHI_DUTRU (dòng chung NhanSuId NULL, GhiChu '[KHTT]').
   Kèm (code, chờ deploy): KeHoachChiPhiService.Update không xoá / ghi đè dòng [KHTT]; popup Kế hoạch chi phí hiện bảng Kế hoạch thực hiện.
   ĐÃ CHẠY: DEV (chờ) · PROD (chờ). Phục hồi: DOCUMENTS/DuAn/_saoluu_sp_DUAN_KeHoachThucHien_truoc_dongbo_dutru_12-12.sql
   ===================================================================================== */
/* ============================== TAB 3: KẾ HOẠCH THỰC HIỆN ============================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KeHoachThucHien
    @iLenh                VARCHAR(20),
    @iDuAnId              UNIQUEIDENTIFIER,
    @iDanhSach            NVARCHAR(MAX) = NULL,
    @iNguoi               NVARCHAR(256) = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 51970, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256),
            @NhomMacDinh UNIQUEIDENTIFIER = '48D213E5-3F01-44A8-B96C-334E5AAECDD4';   -- «Nhân sự - Giai đoạn thi công» (như sp_DUAN_KHCP_TuThemCongViec)

    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, SoDong, TongCu, TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay
                FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    DECLARE @kh UNIQUEIDENTIFIER, @khTT INT, @khPB INT;
    SELECT TOP 1 @kh = Id, @khTT = TrangThai, @khPB = PhienBan FROM dbo.DUAN_KEHOACH_CHIPHI
    WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    SELECT @kh = NULL, @khTT = NULL, @khPB = NULL;   -- 14/12 tách rời kế hoạch chi phí: không đọc, không khoá, không gợi ý

    DECLARE @json NVARCHAR(MAX) = @iDanhSach, @laPhucHoi BIT = 0;
    IF @lenh = 'PHUCHOI'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT);
        SELECT @json = TruocKhi FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE Id = @lsId AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51971, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SET @json = N'{"Dong":' + @json + N'}'; SET @lenh = 'LUU'; SET @laPhucHoi = 1;
    END

    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        CREATE TABLE #r (Id UNIQUEIDENTIFIER PRIMARY KEY, ChaId UNIQUEIDENTIFIER, HangMucHdId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(500),
                         DVT NVARCHAR(50), KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay DATE, DenNgay DATE, ChiPhi FLOAT, GhiChu NVARCHAR(500),
                         ThuTu INT, DongKeHoachId UNIQUEIDENTIFIER, La BIT, TenCha NVARCHAR(500), HopDongId UNIQUEIDENTIFIER, MaDichVu NVARCHAR(20));
        INSERT #r (Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, HopDongId, MaDichVu)
        SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), TRY_CAST(x.ChaId AS UNIQUEIDENTIFIER), TRY_CAST(x.HangMucHdId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.CongViecId AS UNIQUEIDENTIFIER), LEFT(LTRIM(RTRIM(x.TenGoi)), 500), LEFT(LTRIM(RTRIM(x.DVT)), 50),
               x.KhoiLuong, x.NangSuat, x.NhanSu, x.MayMoc, TRY_CAST(x.TuNgay AS DATE), TRY_CAST(x.DenNgay AS DATE), x.ChiPhi, LEFT(x.GhiChu, 500),
               ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)), TRY_CAST(x.DongKeHoachId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.HopDongId AS UNIQUEIDENTIFIER), LEFT(UPPER(NULLIF(LTRIM(RTRIM(x.MaDichVu)), N'')), 20)
        FROM OPENJSON(@json, '$.Dong') o
        CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), ChaId NVARCHAR(50), HangMucHdId NVARCHAR(50), CongViecId NVARCHAR(50), TenGoi NVARCHAR(500), DVT NVARCHAR(50),
                    KhoiLuong FLOAT, NangSuat FLOAT, NhanSu INT, MayMoc INT, TuNgay NVARCHAR(30), DenNgay NVARCHAR(30), ChiPhi FLOAT, GhiChu NVARCHAR(500), DongKeHoachId NVARCHAR(50), HopDongId NVARCHAR(50), MaDichVu NVARCHAR(20)) x
        WHERE ISNULL(LTRIM(RTRIM(x.TenGoi)), N'') <> N'';
        -- cha phải là dòng hạng mục có trong bản lưu
        UPDATE r SET ChaId = NULL FROM #r r WHERE r.ChaId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r c WHERE c.Id = r.ChaId AND c.ChaId IS NULL);
        IF EXISTS (SELECT 1 FROM #r WHERE ISNULL(KhoiLuong, 0) < 0 OR ISNULL(NangSuat, 0) < 0 OR ISNULL(NhanSu, 0) < 0 OR ISNULL(MayMoc, 0) < 0 OR ISNULL(ChiPhi, 0) < 0)
            THROW 51974, N'Khối lượng, năng suất, nhân sự, máy móc, chi phí không được âm.', 1;
        IF EXISTS (SELECT 1 FROM #r WHERE TuNgay IS NOT NULL AND DenNgay IS NOT NULL AND DenNgay < TuNgay)
            THROW 51975, N'Có dòng «Đến ngày» trước «Từ ngày».', 1;
        IF EXISTS (SELECT 1 FROM #r r JOIN dbo.DUAN_KEHOACH_THUCHIEN t ON t.Id = r.Id WHERE t.DuAnId <> @iDuAnId)
            THROW 51976, N'Dữ liệu kế hoạch không thuộc dự án này.', 1;
        UPDATE r SET CongViecId = NULL FROM #r r WHERE r.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC d WHERE d.Id = r.CongViecId);
        -- dòng lá = công việc, hoặc hạng mục không có công việc con → mỗi dòng lá một dòng kế hoạch chi phí
        UPDATE r SET La = CASE WHEN r.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM #r c WHERE c.ChaId = r.Id) THEN 1 ELSE 0 END,
                     TenCha = (SELECT c.TenGoi FROM #r c WHERE c.Id = r.ChaId)
        FROM #r r;

        DECLARE @truoc NVARCHAR(MAX) = (SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc,
                                               CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
                                        FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES);
        DECLARE @tongCu FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId
                                 AND (t.ChaId IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id))),
                @tongMoi FLOAT = (SELECT SUM(ISNULL(ChiPhi, 0)) FROM #r WHERE La = 1);

        BEGIN TRAN;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN_LS (DuAnId, TruocKhi, SoDong, TongCu, TongMoi, HanhDong, Nguoi)
            VALUES (@iDuAnId, ISNULL(@truoc, N'[]'), (SELECT COUNT(*) FROM #r), @tongCu, @tongMoi, CASE WHEN @laPhucHoi = 1 THEN 'PHUCHOI' ELSE 'LUU' END, @u);

            -- 14/12/2026 TÁCH RỜI KẾ HOẠCH CHI PHÍ (chủ dự án): không tạo / ghi / cập nhật DUAN_KEHOACH_CHIPHI, _CHITIET, _CONGVIEC, _DUTRU nữa.
            DELETE dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KEHOACH_THUCHIEN (Id, DuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, DongKeHoachId, NguoiSua, HopDongId, MaDichVu)
            SELECT Id, @iDuAnId, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi, GhiChu, ThuTu, NULL, @u,
                   CASE WHEN ChaId IS NULL THEN HopDongId END, CASE WHEN ChaId IS NULL THEN MaDichVu END FROM #r;   -- 14/12: hạng mục (dòng cha) thuộc hợp đồng + hạng mục chính của Bảng giá
        COMMIT;
        SET @lenh = 'DOC';
    END

    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;

    /* khối lượng đã thực hiện theo công việc (chấm công sản lượng dự án) → tiến độ */
    SELECT v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) DaLam
    INTO #dl
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
    GROUP BY v.CongViecId;

    SELECT (SELECT
        JSON_QUERY((SELECT da.MaDuAn, da.TenDuAn, CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianBatDau, da.NgayBatDau) AS date), 23) BatDau,
                CONVERT(varchar(10), CAST(COALESCE(da.ThoiGianKetThuc, da.NgayBanGiao) AS date), 23) KetThuc
         FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS DuAn,
        JSON_QUERY((SELECT k.Id, k.PhienBan, k.TrangThai, k.LyDoKhongDuyet, CONVERT(varchar(10), k.NgayDuyet, 23) NgayDuyet, k.NguoiDuyet,
                CAST(k.TongChiPhiKeHoach AS float) TongKeHoach,
                (SELECT CAST(ISNULL(SUM(d.ThanhTien), 0) AS float) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') DongKhac,
                (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d WHERE d.KeHoachId = k.Id AND d.IsDeleted = 0
                   AND ISNULL(d.GhiChu, N'') NOT LIKE N'[[]KHTT]%') SoDongKhac
         FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.Id = @kh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)) AS KeHoach,
        (SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong, h.HopDongId, h.MaDichVu, h.LaConLai FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 ORDER BY h.ThuTu FOR JSON PATH) AS HangMucHd,
        /* 14/12 chủ dự án «Tab Kế hoạch cũng phân hạng mục như bên hợp đồng»: danh sách hợp đồng + hạng mục chính của từng hợp đồng (cùng Bảng giá) */
        JSON_QUERY(ISNULL((SELECT g.Id, g.SoHopDong, g.TenHopDong, CAST(g.GiaTriHopDong AS float) GiaTriHopDong,
                JSON_QUERY((SELECT N'[' + STRING_AGG(N'"' + STRING_ESCAPE(v.MaDichVu, 'json') + N'"', N',') WITHIN GROUP (ORDER BY v.ThuTu, v.MaDichVu) + N']'
                            FROM dbo.DUAN_HOPDONG_DICHVU v WHERE v.HopDongId = g.Id)) DichVu
            FROM dbo.DUAN_QUANLYDUAN_HOPDONG g WHERE g.DuAnId = @iDuAnId AND ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.NgayTao, g.Id FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong,
        (SELECT t.Id, t.ChaId, t.HangMucHdId, t.CongViecId, dm.Ma MaCongViec, t.TenGoi, t.DVT, t.KhoiLuong, t.NangSuat, t.NhanSu, t.MayMoc,
                CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay, t.ChiPhi, t.GhiChu, t.DongKeHoachId, dl.DaLam, t.HopDongId, t.MaDichVu
         FROM dbo.DUAN_KEHOACH_THUCHIEN t LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = t.CongViecId LEFT JOIN #dl dl ON dl.CongViecId = t.CongViecId
         WHERE t.DuAnId = @iDuAnId ORDER BY t.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES) AS Dong,
        /* chưa lập kế hoạch thực hiện → gợi ý từ dòng kế hoạch chi phí sẵn có (giữ Id dòng để lưu là cập nhật tại chỗ, không nhân đôi) */
        (SELECT d.Id DongKeHoachId, l.CongViecId, LTRIM(RTRIM(d.NoiDungChi)) TenGoi, d.DVT, COALESCE(d.SoLuong, d.KhoiLuong) KhoiLuong, d.SoNhanSu NhanSu,
                CAST(d.ThanhTien AS float) ChiPhi, dl.DaLam
         FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET d LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = d.Id LEFT JOIN #dl dl ON dl.CongViecId = l.CongViecId
         WHERE d.KeHoachId = @kh AND d.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.DuAnId = @iDuAnId)
         ORDER BY d.NgayTao FOR JSON PATH, INCLUDE_NULL_VALUES) AS GoiY,
        (SELECT CAST(COUNT(*) AS int) FROM dbo.DUAN_KEHOACH_THUCHIEN_LS WHERE DuAnId = @iDuAnId) AS SoLanLuu,
        CONVERT(varchar(10), GETDATE(), 23) AS HomNay
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

-- TÌNH TRẠNG: đã chạy DEV + PROD 14/12/2026 (md5 khớp hai bên).

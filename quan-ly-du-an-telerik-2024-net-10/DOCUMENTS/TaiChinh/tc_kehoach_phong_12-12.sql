/* =====================================================================================================
   KẾ HOẠCH PHÒNG BAN NĂM — «Mô tả smartbee» 4.2 (hình 53 Phòng Dự án · 54 Phòng Công nghệ · 55 Phòng Triển khai năm 2027)
   12/12/2026 — chủ dự án «làm tiếp các màn hình». Một màn chung, chọn phòng ban (ba hình cùng khuôn).
   ĐÃ CHẠY: DEV ✓ 12/12 · PROD ✓ 12/12 (md5 sp 852E2BB0 khớp)
   13/12/2026 (Kế hoạch tài chính Đợt B): cột Loại = tên DM_LOAIDUAN thay mã LoaiDuAn — DEV ✓ 13/12 · PROD ✓ 13/12 (md5 4DC57BC5 khớp)

   Một kế hoạch / (năm, phòng ban). Nguồn số — KHÔNG nhập lại cái đã có:
     · Nhân sự & chi phí nhân sự = dòng NS01/NS02 của KẾ HOẠCH CHI PHÍ NĂM toàn công ty (TC_KEHOACH_NAM) thuộc phòng
       (người có hồ sơ: phòng ban hiện tại; người dự kiến tuyển: cột PhongBan ghi đúng tên phòng). Năm chưa lập kế hoạch công ty →
       lấy số tính từ dữ liệu lương hiện tại (sp_TC_KeHoachNam DOC). Màn tính tháng/quý bằng cùng công thức sb-tc-kehoach.js.
     · Dự án của phòng = dự án có người chủ trì thuộc phòng, thời gian (ThoiGianBatDau/KyNgay → ThoiGianKetThuc) giao năm kế hoạch;
       doanh thu = giá trị hợp đồng, chi phí = Kế hoạch chi phí dự án (phiên bản mới nhất). Lập kế hoạch thì chép thành danh mục
       dự án kế hoạch (sửa được, thêm dự án dự kiến chưa có trong phần mềm); «Lấy dữ liệu dự án» chép lại.
     · Chi phí vận hành phòng + chỉ tiêu hiệu quả (KPI) nhập tại màn.
     · So với năm trước = kế hoạch phòng năm trước nếu đã lập, không thì số dự án / giá trị hợp đồng / thực chi lương của người trong phòng.
   Quyền như Kế hoạch chi phí năm: xem cần mức xem 2 (Xem Bảng lương); lập / sửa / trình CEO + Kế toán; duyệt / trả lại / mở khoá CEO.
   sp_TC_KeHoachPhong @iLenh: DOC | LAY | LS · LUU | PHUCHOI | TRINH | DUYET | TRALAI | MOKHOA. Trả 1 cột Json. Mã lỗi 5295x.
   Cần sp_TC_KeHoachNam (tc_kehoach_nam_11-12.sql) chạy trước. Idempotent. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
IF OBJECT_ID('dbo.TC_KEHOACH_PHONG') IS NULL
CREATE TABLE dbo.TC_KEHOACH_PHONG (
    Nam        INT NOT NULL,
    PhongBanId UNIQUEIDENTIFIER NOT NULL,
    TrangThai  VARCHAR(8) NOT NULL CONSTRAINT DF_TC_KEHOACH_PHONG_TT DEFAULT ('NHAP'),
    DuAn       NVARCHAR(MAX) NULL,   -- [{DuAnId, Ma, Ten, KhachHang, Loai, Tu, Den, DT, CP, TrangThai(KH|CB), GhiChu}]
    VH         NVARCHAR(MAX) NULL,   -- [{Ten, T:[12]}]
    KPI        NVARCHAR(MAX) NULL,   -- [{Ten, MucTieu}]
    GhiChu     NVARCHAR(2000) NULL,
    NguoiLap   NVARCHAR(256) NULL, NgayLap   DATETIME NULL,
    NguoiSua   NVARCHAR(256) NULL, NgaySua   DATETIME NULL,
    NguoiTrinh NVARCHAR(256) NULL, NgayTrinh DATETIME NULL,
    NguoiDuyet NVARCHAR(256) NULL, NgayDuyet DATETIME NULL,
    CONSTRAINT PK_TC_KEHOACH_PHONG PRIMARY KEY (Nam, PhongBanId)
);
GO
IF OBJECT_ID('dbo.TC_KEHOACH_PHONG_LS') IS NULL
CREATE TABLE dbo.TC_KEHOACH_PHONG_LS (
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_KEHOACH_PHONG_LS PRIMARY KEY DEFAULT (NEWID()),
    Nam          INT NOT NULL,
    PhongBanId   UNIQUEIDENTIFIER NOT NULL,
    HanhDong     VARCHAR(10) NOT NULL,
    TrangThaiCu  VARCHAR(8) NULL,
    TrangThaiMoi VARCHAR(8) NULL,
    BanCu        NVARCHAR(MAX) NULL,
    LyDo         NVARCHAR(500) NULL,
    Nguoi        NVARCHAR(256) NULL,
    Ngay         DATETIME NOT NULL CONSTRAINT DF_TC_KEHOACH_PHONG_LS_Ngay DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_KEHOACH_PHONG_LS')
    CREATE INDEX IX_TC_KEHOACH_PHONG_LS ON dbo.TC_KEHOACH_PHONG_LS (Nam, PhongBanId, Ngay DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachPhong
    @iLenh       VARCHAR(10),
    @iUserName   NVARCHAR(256),
    @iNam        INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iMucXem     INT = 0,
    @iSua        BIT = 0,
    @iJson       NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DOC'))));
    SET @iNam = ISNULL(NULLIF(@iNam, 0), YEAR(GETDATE()) + CASE WHEN MONTH(GETDATE()) >= 10 THEN 1 ELSE 0 END);
    IF @iNam NOT BETWEEN 2020 AND 2100 THROW 52951, N'Năm kế hoạch không hợp lệ.', 1;
    IF ISNULL(@iMucXem, 0) < 2 THROW 52952, N'Cần quyền xem lương (Bảng lương) để xem kế hoạch phòng ban.', 1;

    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @iSua = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, 1, 1), @cuoi DATE = DATEFROMPARTS(@iNam, 12, 31);

    /* phòng ban + số người (kế hoạch năm hoặc hồ sơ) / số dự án có trong năm — để chọn */
    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, PhongBanId UNIQUEIDENTIFIER, Ma NVARCHAR(100), Ten NVARCHAR(500), KhachHang NVARCHAR(500), Loai NVARCHAR(200),
                      Tu DATE, Den DATE, DT DECIMAL(18, 0), CP DECIMAL(18, 0));
    INSERT #DA (DuAnId, PhongBanId, Ma, Ten, KhachHang, Loai, Tu, Den, DT, CP)
    SELECT d.Id, n.PhongBanId, d.MaDuAn, d.TenDuAn, LEFT(d.ChuDauTu, 500), LEFT(COALESCE(NULLIF(LTRIM(RTRIM(ld.TenGoi)), N''), CAST(d.LoaiDuAn AS NVARCHAR(200))), 200),   -- 13/12: tên Loại dự án (DM_LOAIDUAN), mã cũ khi chưa gán
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0),
           ISNULL((SELECT TOP 1 k.TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                   ORDER BY k.PhienBan DESC, k.NgayTao DESC), 0)
    FROM dbo.DUAN_QUANLYDUAN d
    JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND n.PhongBanId IS NOT NULL
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= DATEADD(YEAR, -1, @dau);
    -- (#DA giữ cả dự án năm trước để so sánh)

    /* nhân sự kế hoạch năm toàn công ty */
    DECLARE @knTT VARCHAR(8), @knNS NVARCHAR(MAX), @knCH NVARCHAR(MAX);
    SELECT @knTT = TrangThai, @knNS = NS, @knCH = CauHinh FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam;
    IF @knNS IS NULL
    BEGIN
        DECLARE @tmp TABLE (Json NVARCHAR(MAX));
        INSERT @tmp EXEC dbo.sp_TC_KeHoachNam @iLenh = 'DOC', @iUserName = @iUserName, @iNam = @iNam, @iMucXem = @iMucXem, @iSua = 0, @iJson = NULL;
        SELECT @knNS = JSON_QUERY(Json, '$.NS'), @knCH = JSON_QUERY(Json, '$.CauHinh') FROM @tmp;
    END
    CREATE TABLE #NS (Pos INT PRIMARY KEY, PhongBanId UNIQUEIDENTIFIER, Dong NVARCHAR(MAX));
    INSERT #NS (Pos, PhongBanId, Dong)
    SELECT CAST(j.[key] AS INT), COALESCE(n.PhongBanId, pb.Id), j.value
    FROM OPENJSON(ISNULL(@knNS, '[]')) j
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER)
    OUTER APPLY (SELECT TOP 1 p.Id FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.TenGoi = JSON_VALUE(j.value, '$.PhongBan')) pb;

    DECLARE @dsPhong NVARCHAR(MAX) = (
        SELECT CAST(p.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(p.TenGoi)) Ten,
               (SELECT COUNT(*) FROM #NS x WHERE x.PhongBanId = p.Id) SoNS,
               (SELECT COUNT(*) FROM #DA a WHERE a.PhongBanId = p.Id AND a.Tu <= @cuoi AND ISNULL(a.Den, '2999-12-31') >= @dau) SoDA,
               (SELECT k.TrangThai FROM dbo.TC_KEHOACH_PHONG k WHERE k.Nam = @iNam AND k.PhongBanId = p.Id) TrangThai
        FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0
          AND (EXISTS (SELECT 1 FROM #NS x WHERE x.PhongBanId = p.Id) OR EXISTS (SELECT 1 FROM #DA a WHERE a.PhongBanId = p.Id)
               OR EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_PHONG k WHERE k.PhongBanId = p.Id))
        ORDER BY (SELECT COUNT(*) FROM #NS x WHERE x.PhongBanId = p.Id) DESC, p.TenGoi FOR JSON PATH);
    IF @iPhongBanId IS NULL
        SELECT TOP 1 @iPhongBanId = TRY_CAST(JSON_VALUE(v.value, '$.Id') AS UNIQUEIDENTIFIER) FROM OPENJSON(ISNULL(@dsPhong, '[]')) v ORDER BY CAST(v.[key] AS INT);
    IF @iPhongBanId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND ISNULL(IsDeleted, 0) = 0)
        THROW 52953, N'Chọn phòng ban.', 1;

    DECLARE @iLyDo NVARCHAR(500) = CASE WHEN ISJSON(@iJson) = 1 THEN NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'') END;
    DECLARE @tt VARCHAR(8) = (SELECT TrangThai FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId);
    DECLARE @tenPhong NVARCHAR(200) = (SELECT LTRIM(RTRIM(TenGoi)) FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId);
    DECLARE @KPIMacDinh NVARCHAR(MAX) = N'[{"Ten":"Hoàn thành dự án đúng hạn","MucTieu":"≥ 95%"},{"Ten":"Tỷ lệ nghiệm thu đạt yêu cầu","MucTieu":"≥ 98%"},'
        + N'{"Ten":"Hiệu suất giờ công (giờ/nhân sự/tháng)","MucTieu":"≥ 160 giờ"},{"Ten":"Tỷ lệ chi phí / doanh thu","MucTieu":"≤ 70%"}]';

    /* ---------------- GHI ---------------- */
    IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
    BEGIN
        IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH') AND @Sua = 0 THROW 52954, N'Chỉ CEO / Kế toán lập, sửa và trình kế hoạch phòng ban.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI', 'MOKHOA') AND @LaCeo = 0 THROW 52955, N'Chỉ CEO duyệt, trả lại và mở khoá kế hoạch.', 1;
        IF @iLenh IN ('TRALAI', 'MOKHOA') AND @iLyDo IS NULL THROW 52956, N'Nhập lý do.', 1;
        IF @iLenh IN ('LUU', 'PHUCHOI') AND ISNULL(@tt, 'NHAP') <> 'NHAP' THROW 52957, N'Kế hoạch đang trình / đã duyệt — không sửa được (CEO trả lại hoặc mở khoá trước).', 1;
        IF @iLenh = 'TRINH' AND ISNULL(@tt, '') <> 'NHAP' THROW 52958, N'Lưu nháp kế hoạch trước khi trình.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI') AND ISNULL(@tt, '') <> 'TRINH' THROW 52959, N'Kế hoạch chưa được trình.', 1;
        IF @iLenh = 'MOKHOA' AND ISNULL(@tt, '') <> 'DUYET' THROW 52960, N'Kế hoạch chưa được duyệt.', 1;

        DECLARE @mDA NVARCHAR(MAX), @mVH NVARCHAR(MAX), @mKPI NVARCHAR(MAX), @mGC NVARCHAR(2000);
        IF @iLenh = 'LUU'
        BEGIN
            IF ISJSON(@iJson) = 0 THROW 52961, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            SELECT @mDA = JSON_QUERY(@iJson, '$.DuAn'), @mVH = JSON_QUERY(@iJson, '$.VH'), @mKPI = JSON_QUERY(@iJson, '$.KPI'), @mGC = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 2000);
            IF @mDA IS NULL OR @mVH IS NULL THROW 52961, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@mDA) WITH (Ten NVARCHAR(500), DT DECIMAL(18, 0), CP DECIMAL(18, 0), Tu DATE, Den DATE)
                       WHERE NULLIF(LTRIM(Ten), '') IS NULL OR ISNULL(DT, 0) < 0 OR ISNULL(CP, 0) < 0 OR Tu IS NULL OR Den IS NULL OR Den < Tu)
                THROW 52962, N'Mỗi dự án kế hoạch cần tên, thời gian (từ ≤ đến) và doanh thu / chi phí không âm.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@mVH) WITH (Ten NVARCHAR(200)) WHERE NULLIF(LTRIM(Ten), '') IS NULL)
                THROW 52963, N'Mỗi khoản chi phí vận hành cần tên.', 1;
        END
        IF @iLenh = 'PHUCHOI'
        BEGIN
            DECLARE @lsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER), @ban NVARCHAR(MAX);
            SELECT @ban = BanCu FROM dbo.TC_KEHOACH_PHONG_LS WHERE Id = @lsId AND Nam = @iNam AND PhongBanId = @iPhongBanId;
            IF @ban IS NULL OR ISJSON(@ban) = 0 OR JSON_QUERY(@ban, '$.DuAn') IS NULL THROW 52964, N'Không tìm thấy bản để phục hồi.', 1;
            SELECT @mDA = JSON_QUERY(@ban, '$.DuAn'), @mVH = ISNULL(JSON_QUERY(@ban, '$.VH'), '[]'), @mKPI = JSON_QUERY(@ban, '$.KPI'), @mGC = JSON_VALUE(@ban, '$.GhiChu');
        END
        DECLARE @banCu NVARCHAR(MAX) = (SELECT JSON_QUERY(DuAn) DuAn, JSON_QUERY(VH) VH, JSON_QUERY(KPI) KPI, GhiChu
                                        FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ttMoi VARCHAR(8) = CASE @iLenh WHEN 'TRINH' THEN 'TRINH' WHEN 'DUYET' THEN 'DUYET' ELSE 'NHAP' END;
        BEGIN TRAN;
            IF @iLenh IN ('LUU', 'PHUCHOI')
            BEGIN
                IF @tt IS NULL
                    INSERT dbo.TC_KEHOACH_PHONG (Nam, PhongBanId, TrangThai, DuAn, VH, KPI, GhiChu, NguoiLap, NgayLap, NguoiSua, NgaySua)
                    VALUES (@iNam, @iPhongBanId, 'NHAP', @mDA, @mVH, ISNULL(@mKPI, @KPIMacDinh), @mGC, @iUserName, GETDATE(), @iUserName, GETDATE());
                ELSE
                    UPDATE dbo.TC_KEHOACH_PHONG SET DuAn = @mDA, VH = @mVH, KPI = ISNULL(@mKPI, KPI), GhiChu = @mGC, NguoiSua = @iUserName, NgaySua = GETDATE()
                    WHERE Nam = @iNam AND PhongBanId = @iPhongBanId;
            END
            ELSE
                UPDATE dbo.TC_KEHOACH_PHONG SET TrangThai = @ttMoi,
                       NguoiTrinh = CASE WHEN @iLenh = 'TRINH' THEN @iUserName ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @iLenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                       NguoiDuyet = CASE WHEN @iLenh = 'DUYET' THEN @iUserName WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NguoiDuyet END,
                       NgayDuyet = CASE WHEN @iLenh = 'DUYET' THEN GETDATE() WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NgayDuyet END
                WHERE Nam = @iNam AND PhongBanId = @iPhongBanId;
            INSERT dbo.TC_KEHOACH_PHONG_LS (Nam, PhongBanId, HanhDong, TrangThaiCu, TrangThaiMoi, BanCu, LyDo, Nguoi)
            VALUES (@iNam, @iPhongBanId, @iLenh, @tt, @ttMoi, CASE WHEN @iLenh IN ('LUU', 'PHUCHOI') THEN @banCu END, @iLyDo, @iUserName);
        COMMIT;

        IF @iLenh IN ('TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
        BEGIN TRY
            DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            IF @iLenh = 'TRINH'
                INSERT @Den SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @iUserName;
            ELSE
                INSERT @Den SELECT DISTINCT t.Id FROM dbo.TAIKHOAN t JOIN dbo.TC_KEHOACH_PHONG k ON k.Nam = @iNam AND k.PhongBanId = @iPhongBanId AND t.UserName IN (k.NguoiLap, k.NguoiTrinh)
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> @iUserName;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC',
                   CASE @iLenh WHEN 'TRINH' THEN N'Trình duyệt kế hoạch ' WHEN 'DUYET' THEN N'Đã duyệt kế hoạch ' WHEN 'TRALAI' THEN N'Trả lại kế hoạch ' ELSE N'Mở khoá kế hoạch ' END
                       + @tenPhong + N' năm ' + CAST(@iNam AS NVARCHAR(4)),
                   (SELECT Nd = LEFT(ISNULL(@iLyDo, N'Người gửi: ' + @iUserName), 500), Kieu = 'MOTLAN',
                           Khoa = 'TCKHP|' + CAST(@iNam AS VARCHAR(4)) + '|' + CAST(@iPhongBanId AS VARCHAR(36)) + '|' + @iLenh + '|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ChiPhiDuAn/KeHoachPhongBan?nam=' + CAST(@iNam AS NVARCHAR(4)) + N'&phong=' + CAST(@iPhongBanId AS NVARCHAR(36)),
                   CASE WHEN @iLenh IN ('TRINH', 'TRALAI') THEN 'warning' ELSE 'info' END, 0, 0, GETDATE(), @iUserName, GETDATE()
            FROM @Den;
        END TRY BEGIN CATCH END CATCH;
        SET @iLenh = 'DOC';
        SET @tt = (SELECT TrangThai FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId);
    END

    IF @iLenh = 'LS'
    BEGIN
        SELECT (SELECT CAST(l.Id AS VARCHAR(36)) Id, l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       CAST(CASE WHEN l.BanCu IS NOT NULL AND JSON_QUERY(l.BanCu, '$.DuAn') IS NOT NULL THEN 1 ELSE 0 END AS BIT) PhucHoi,
                       (SELECT COUNT(*) FROM OPENJSON(l.BanCu, '$.DuAn')) SoDA
                FROM dbo.TC_KEHOACH_PHONG_LS l WHERE l.Nam = @iNam AND l.PhongBanId = @iPhongBanId ORDER BY l.Ngay DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------------- ĐỌC ---------------- */
    DECLARE @daHienTai NVARCHAR(MAX) = (
        SELECT CAST(a.DuAnId AS VARCHAR(36)) DuAnId, a.Ma, a.Ten, a.KhachHang, a.Loai,
               CONVERT(VARCHAR(10), CASE WHEN a.Tu < @dau THEN @dau ELSE a.Tu END, 23) Tu,
               CONVERT(VARCHAR(10), CASE WHEN a.Den IS NULL OR a.Den > @cuoi THEN @cuoi ELSE a.Den END, 23) Den,
               CONVERT(VARCHAR(10), a.Tu, 23) TuGoc, CONVERT(VARCHAR(10), a.Den, 23) DenGoc,
               a.DT, a.CP, CASE WHEN a.Tu > CAST(GETDATE() AS DATE) THEN 'CB' ELSE 'KH' END TrangThai
        FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoi AND ISNULL(a.Den, '2999-12-31') >= @dau
        ORDER BY a.Tu, a.Ma FOR JSON PATH);

    /* năm trước: kế hoạch phòng nếu đã lập, không thì thực tế */
    DECLARE @dauTruoc DATE = DATEADD(YEAR, -1, @dau), @cuoiTruoc DATE = DATEADD(YEAR, -1, @cuoi);
    DECLARE @tyLeDv DECIMAL(9, 4), @tyLeBhxhNld DECIMAL(9, 4);
    SELECT TOP 1 @tyLeDv = ISNULL(c.TyLeBhxhDv, 0) + ISNULL(c.TyLeBhytDv, 0) + ISNULL(c.TyLeBhtnDv, 0) + ISNULL(c.TyLeKpcdDv, 0), @tyLeBhxhNld = c.TyLeBhxhNld
    FROM dbo.HR_CAUHINH_BAOHIEM c WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.TuNgay <= @cuoiTruoc ORDER BY c.TuNgay DESC;
    IF @tyLeDv > 1 SELECT @tyLeDv = @tyLeDv / 100, @tyLeBhxhNld = @tyLeBhxhNld / 100;
    DECLARE @thucTe NVARCHAR(MAX) = (SELECT
        SoDA = (SELECT COUNT(*) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        DT = (SELECT SUM(a.DT) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        CPDA = (SELECT SUM(a.CP) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        NS = (SELECT SUM(ISNULL(b.TongThuNhap, 0) + CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(@tyLeBhxhNld, 0) > 0 THEN ROUND(b.BhxhNlD / @tyLeBhxhNld * ISNULL(@tyLeDv, 0), 0) ELSE 0 END)
              FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
              WHERE n.PhongBanId = @iPhongBanId AND b.Nam = @iNam - 1 AND ISNULL(b.IsDeleted, 0) = 0)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    SELECT (SELECT
        @iNam Nam, CAST(@iPhongBanId AS VARCHAR(36)) PhongBanId, @tenPhong TenPhong,
        ISNULL(@tt, '') TrangThai, CAST(CASE WHEN @tt IS NULL THEN 0 ELSE 1 END AS BIT) DaLap, @Sua CoSua, @LaCeo LaCeo,
        JSON_QUERY(ISNULL(@dsPhong, '[]')) Phong,
        ISNULL(@knTT, '') TrangThaiNam,
        JSON_QUERY(ISNULL(@knCH, '{}')) CauHinh,
        JSON_QUERY(ISNULL((SELECT N'[' + STRING_AGG(x.Dong, N',') WITHIN GROUP (ORDER BY x.Pos) + N']' FROM #NS x WHERE x.PhongBanId = @iPhongBanId), '[]')) NS,
        JSON_QUERY(CASE WHEN @iLenh = 'LAY' OR k.Nam IS NULL THEN ISNULL(@daHienTai, '[]') ELSE ISNULL(k.DuAn, '[]') END) DuAn,
        JSON_QUERY(ISNULL(@daHienTai, '[]')) DuAnHienTai,
        JSON_QUERY(ISNULL(k.VH, '[]')) VH,
        JSON_QUERY(ISNULL(k.KPI, @KPIMacDinh)) KPI,
        k.GhiChu, k.NguoiLap, CONVERT(VARCHAR(16), k.NgayLap, 120) NgayLap, k.NguoiSua, CONVERT(VARCHAR(16), k.NgaySua, 120) NgaySua,
        k.NguoiTrinh, CONVERT(VARCHAR(16), k.NgayTrinh, 120) NgayTrinh, k.NguoiDuyet, CONVERT(VARCHAR(16), k.NgayDuyet, 120) NgayDuyet,
        JSON_QUERY(@thucTe) ThucTeTruoc,
        JSON_QUERY((SELECT JSON_QUERY(p.DuAn) DuAn, JSON_QUERY(p.VH) VH FROM dbo.TC_KEHOACH_PHONG p WHERE p.Nam = @iNam - 1 AND p.PhongBanId = @iPhongBanId
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KeHoachTruoc,
        JSON_QUERY((SELECT N'[' + STRING_AGG(x.Dong, N',') + N']' FROM OPENJSON((SELECT NS FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam - 1)) j
                    CROSS APPLY (SELECT j.value Dong) x
                    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER)
                    WHERE n.PhongBanId = @iPhongBanId)) NSTruoc,
        JSON_QUERY((SELECT CauHinh FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam - 1)) CauHinhTruoc
        FROM (SELECT 1 x) d LEFT JOIN dbo.TC_KEHOACH_PHONG k ON k.Nam = @iNam AND k.PhongBanId = @iPhongBanId
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

/* ---- PHỤC HỒI (bỏ toàn bộ chức năng) ----
DROP PROCEDURE IF EXISTS dbo.sp_TC_KeHoachPhong;
DROP TABLE IF EXISTS dbo.TC_KEHOACH_PHONG_LS;
DROP TABLE IF EXISTS dbo.TC_KEHOACH_PHONG;
*/

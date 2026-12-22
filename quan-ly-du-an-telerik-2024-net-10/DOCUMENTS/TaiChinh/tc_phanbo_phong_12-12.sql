/* =====================================================================================================
   PHÂN BỔ CHI BỔ SUNG THEO PHÒNG BAN («Mô tả smartbee» 4.1 — hình Trưởng phòng / leader) — 12/12/2026
   Chủ dự án chọn: bảng % RIÊNG THEO KỲ (tháng / quý / năm, lưu cùng kỳ phương án phân phối) · quyền xem giữ như Tổng quan tài chính
   (cần quyền Xem Bảng lương) · thêm khối vào màn Tài chính › Tổng quan (sb-tc-tongquan.js), không màn mới.
   ĐÃ CHẠY: DEV ✓ 12/12 (thử đủ lệnh, đã dọn) · PROD ✓ 12/12 (chủ dự án «Chạy PROD»; md5 sp_TC_TongQuan DEV = PROD 2DC982EB; trước khi chạy PROD 8A63DD14, phục hồi = chạy lại thủ tục trong tc_tongquan_phanphoi_11-12.sql)

   Bảng % = loại dự án × phòng ban: phần trăm LỢI NHUẬN (sau dự phòng thuế) của loại dự án chi bổ sung cho từng phòng; tổng một loại ≤ 100%.
   Số tiền tính ở màn từ số thu / chi dùng chung (dh-tonghop), không lưu; khi Lập phương án số tiền chia phòng được chụp kèm SoLieu.
   Kỳ chưa đặt → đọc kế thừa bảng lưu gần nhất (không ghi). Sửa: CEO / Kế toán (@iSua), khoá khi phương án kỳ đã trình / duyệt / chốt.
   Bảng mới: TC_PHANBO_PHONG (+_LS). sp_TC_TongQuan thêm lệnh LUU_PB {PhanBo:{Phong:[{Id,Ten}],TyLe:{MaLoai:{PhongId:%}},GhiChu:{MaLoai:text}},LyDo}
   · PHUCHOI_PB {LsId}; DOC thêm PhanBo, PhanBoKeThua, PhanBoNguoi/Ngay, PhongBan; LS thêm PhanBo.
   Các lệnh cũ giữ nguyên; sửa lỗi DOC trả PhuongAn dạng chuỗi (thiếu JSON_QUERY) → màn Tổng quan không nhận trạng thái Nháp/Trình/Duyệt/Chốt. Idempotent. Phục hồi: khối cuối tệp (chạy lại tc_tongquan_phanphoi_11-12.sql phần thủ tục).
   ===================================================================================================== */
IF OBJECT_ID('dbo.TC_PHANBO_PHONG') IS NULL
CREATE TABLE dbo.TC_PHANBO_PHONG (
    Nam      INT NOT NULL,
    Ky       VARCHAR(5) NOT NULL,      -- THANG · QUY · NAM
    So       INT NOT NULL,             -- NAM = 0
    BangPT   NVARCHAR(MAX) NOT NULL,
    NguoiSua NVARCHAR(256) NULL,
    NgaySua  DATETIME NOT NULL CONSTRAINT DF_TC_PHANBO_PHONG_NgaySua DEFAULT (GETDATE()),
    CONSTRAINT PK_TC_PHANBO_PHONG PRIMARY KEY (Nam, Ky, So)
);
GO
IF OBJECT_ID('dbo.TC_PHANBO_PHONG_LS') IS NULL
CREATE TABLE dbo.TC_PHANBO_PHONG_LS (
    Id     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_TC_PHANBO_PHONG_LS PRIMARY KEY DEFAULT (NEWID()),
    Nam    INT NOT NULL,
    Ky     VARCHAR(5) NOT NULL,
    So     INT NOT NULL,
    BanCu  NVARCHAR(MAX) NULL,
    BanMoi NVARCHAR(MAX) NULL,
    LyDo   NVARCHAR(500) NULL,
    Nguoi  NVARCHAR(256) NULL,
    Ngay   DATETIME NOT NULL DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TC_PHANBO_PHONG_LS_Ky')
    CREATE INDEX IX_TC_PHANBO_PHONG_LS_Ky ON dbo.TC_PHANBO_PHONG_LS (Nam, Ky, So, Ngay DESC);
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_TongQuan
    @iLenh     VARCHAR(12),
    @iUserName NVARCHAR(256),
    @iNam      INT = NULL,
    @iKy       VARCHAR(5) = NULL,
    @iSo       INT = NULL,
    @iMucXem   INT = 0,
    @iSua      BIT = 0,              -- BE: CEO / Kế toán (QuanLyDuAnController.CanViewProjectContract)
    @iJson     NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DOC'))));
    SET @iNam = ISNULL(@iNam, YEAR(GETDATE()));
    SET @iKy = UPPER(ISNULL(NULLIF(LTRIM(RTRIM(@iKy)), ''), 'NAM'));
    IF @iKy NOT IN ('THANG', 'QUY', 'NAM') SET @iKy = 'NAM';
    SET @iSo = CASE WHEN @iKy = 'NAM' THEN 0 WHEN @iKy = 'QUY' THEN ISNULL(NULLIF(@iSo, 0), (MONTH(GETDATE()) + 2) / 3)
                    ELSE ISNULL(NULLIF(@iSo, 0), MONTH(GETDATE())) END;
    IF (@iKy = 'QUY' AND @iSo NOT BETWEEN 1 AND 4) OR (@iKy = 'THANG' AND @iSo NOT BETWEEN 1 AND 12) THROW 52801, N'Kỳ không hợp lệ.', 1;
    IF ISNULL(@iMucXem, 0) < 2 THROW 52802, N'Cần quyền xem lợi nhuận (Bảng lương) để xem Tổng quan tài chính.', 1;

    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @iSua = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;
    DECLARE @iLyDo NVARCHAR(500) = CASE WHEN ISJSON(@iJson) = 1 THEN NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'') END;

    /* cấu hình mặc định (theo hình mẫu 4.1) — LnKyVong theo Ma loại dự án (Id DEV ≠ PROD) */
    DECLARE @MacDinh NVARCHAR(MAX) = N'{"KeHoach":{"Thu":22000000000,"Chi":15500000000,"LN":5500000000,"TyLeLN":25},"BuLo":0,'
        + N'"LnKyVong":{"PM":35,"SH":20,"CL":30,"TV":25,"PC":15,"TM":10},'
        + N'"Quy":[{"Ma":"DTPT","Ten":"Quỹ đầu tư phát triển","TyLe":9},{"Ma":"KT","Ten":"Quỹ khen thưởng","TyLe":9},{"Ma":"PL","Ten":"Quỹ phúc lợi","TyLe":12},'
        + N'{"Ma":"BGD","Ten":"Thưởng Ban Giám đốc và NLĐ","TyLe":50},{"Ma":"CT","Ten":"Chia cổ tức","TyLe":20}]}';
    DECLARE @CauHinh NVARCHAR(MAX) = (SELECT Json FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam = @iNam);
    IF @CauHinh IS NULL
        SET @CauHinh = ISNULL((SELECT TOP 1 Json FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam < @iNam ORDER BY Nam DESC), @MacDinh);   -- năm chưa đặt → lấy năm gần nhất

    DECLARE @pp UNIQUEIDENTIFIER, @tt VARCHAR(10), @SoLieu NVARCHAR(MAX), @NguoiLap NVARCHAR(256);
    SELECT @pp = Id, @tt = TrangThai, @SoLieu = SoLieu, @NguoiLap = NguoiLap FROM dbo.TC_PHANPHOI WHERE Nam = @iNam AND Ky = @iKy AND So = @iSo;

    /* 12/12 — bảng % chi bổ sung theo phòng ban của kỳ (4.1 Trưởng phòng); kỳ chưa đặt → kế thừa bảng lưu gần nhất (chưa ghi cho tới khi Lưu) */
    DECLARE @PhanBo NVARCHAR(MAX), @PbNguoi NVARCHAR(256), @PbNgay DATETIME, @PbNguon NVARCHAR(40);
    SELECT @PhanBo = BangPT, @PbNguoi = NguoiSua, @PbNgay = NgaySua FROM dbo.TC_PHANBO_PHONG WHERE Nam = @iNam AND Ky = @iKy AND So = @iSo;

    /* ---------------- GHI ---------------- */
    IF @iLenh IN ('LUU_CH', 'PHUCHOI_CH')
    BEGIN
        IF @Sua = 0 THROW 52803, N'Chỉ CEO / Kế toán sửa kế hoạch và quy chế chia lợi nhuận.', 1;
        DECLARE @moi NVARCHAR(MAX) = CASE WHEN @iLenh = 'LUU_CH' THEN JSON_QUERY(@iJson, '$.CauHinh') END;
        IF @iLenh = 'PHUCHOI_CH'
            SELECT @moi = l.JsonCu FROM dbo.TC_TONGQUAN_CAUHINH_LS l
            WHERE l.Id = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER) AND l.Nam = @iNam;
        IF @moi IS NULL OR ISJSON(@moi) = 0 THROW 52804, N'Cấu hình không hợp lệ.', 1;
        DECLARE @tongQuy FLOAT = (SELECT SUM(TRY_CAST(JSON_VALUE(q.value, '$.TyLe') AS FLOAT)) FROM OPENJSON(@moi, '$.Quy') q);
        IF ABS(ISNULL(@tongQuy, 0) - 100) > 0.001 THROW 52805, N'Tổng tỷ lệ các quỹ phân phối phải bằng 100%.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@moi, '$.Quy') q WHERE TRY_CAST(JSON_VALUE(q.value, '$.TyLe') AS FLOAT) < 0
                                                              OR NULLIF(LTRIM(JSON_VALUE(q.value, '$.Ten')), N'') IS NULL)
            THROW 52806, N'Mỗi quỹ cần tên và tỷ lệ không âm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.TC_PHANPHOI WHERE Nam = @iNam AND TrangThai = 'CHOT')
           AND @LaCeo = 0 THROW 52807, N'Năm đã có kỳ chốt quyết toán — chỉ CEO sửa quy chế năm này.', 1;
        DECLARE @cu NVARCHAR(MAX) = (SELECT Json FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam = @iNam);
        IF @cu IS NULL INSERT dbo.TC_TONGQUAN_CAUHINH (Nam, Json, NguoiSua) VALUES (@iNam, @moi, @iUserName);
        ELSE UPDATE dbo.TC_TONGQUAN_CAUHINH SET Json = @moi, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Nam = @iNam;
        INSERT dbo.TC_TONGQUAN_CAUHINH_LS (Nam, JsonCu, JsonMoi, LyDo, Nguoi)
        VALUES (@iNam, ISNULL(@cu, @CauHinh), @moi, CASE WHEN @iLenh = 'PHUCHOI_CH' THEN N'Phục hồi' + ISNULL(N': ' + @iLyDo, N'') ELSE @iLyDo END, @iUserName);
        SET @iLenh = 'DOC';
        SET @CauHinh = @moi;
    END
    ELSE IF @iLenh IN ('LUU_PB', 'PHUCHOI_PB')
    BEGIN
        IF @Sua = 0 THROW 52816, N'Chỉ CEO / Kế toán sửa bảng phân bổ chi bổ sung theo phòng ban.', 1;
        IF @tt IN ('TRINH', 'DUYET', 'CHOT') THROW 52817, N'Phương án kỳ này đã trình / duyệt / chốt — trả lại hoặc mở khoá trước khi sửa bảng phân bổ.', 1;
        DECLARE @pbMoi NVARCHAR(MAX) = CASE WHEN @iLenh = 'LUU_PB' THEN JSON_QUERY(@iJson, '$.PhanBo') END;
        IF @iLenh = 'PHUCHOI_PB'
        BEGIN
            DECLARE @pbLs UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.TC_PHANBO_PHONG_LS WHERE Id = @pbLs AND Nam = @iNam AND Ky = @iKy AND So = @iSo)
                THROW 52819, N'Không tìm thấy lần lưu cần phục hồi.', 1;
            SET @pbMoi = (SELECT BanCu FROM dbo.TC_PHANBO_PHONG_LS WHERE Id = @pbLs);
            IF @pbMoi IS NULL SET @pbMoi = N'{"Phong":[],"TyLe":{},"GhiChu":{}}';   -- trước lần đó kỳ chưa có bảng
        END
        IF @pbMoi IS NULL OR ISJSON(@pbMoi) = 0 OR JSON_QUERY(@pbMoi, '$.Phong') IS NULL THROW 52818, N'Bảng phân bổ không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@pbMoi, '$.Phong') p
                   WHERE TRY_CAST(JSON_VALUE(p.value, '$.Id') AS UNIQUEIDENTIFIER) IS NULL OR NULLIF(LTRIM(JSON_VALUE(p.value, '$.Ten')), N'') IS NULL)
            THROW 52818, N'Mỗi phòng ban cần Id và tên.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@pbMoi, '$.TyLe') l CROSS APPLY OPENJSON(l.value) v
                   WHERE TRY_CAST(v.value AS FLOAT) IS NULL OR TRY_CAST(v.value AS FLOAT) < 0 OR TRY_CAST(v.value AS FLOAT) > 100)
            THROW 52818, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@pbMoi, '$.TyLe') l
                   WHERE (SELECT SUM(TRY_CAST(v.value AS FLOAT)) FROM OPENJSON(l.value) v) > 100.0001)
            THROW 52818, N'Tổng chi bổ sung của một loại dự án không vượt 100% lợi nhuận.', 1;

        BEGIN TRAN;
        INSERT dbo.TC_PHANBO_PHONG_LS (Nam, Ky, So, BanCu, BanMoi, LyDo, Nguoi)
        VALUES (@iNam, @iKy, @iSo, @PhanBo, @pbMoi, CASE WHEN @iLenh = 'PHUCHOI_PB' THEN N'Phục hồi' + ISNULL(N': ' + @iLyDo, N'') ELSE @iLyDo END, @iUserName);
        IF @PhanBo IS NULL
            INSERT dbo.TC_PHANBO_PHONG (Nam, Ky, So, BangPT, NguoiSua, NgaySua) VALUES (@iNam, @iKy, @iSo, @pbMoi, @iUserName, GETDATE());
        ELSE
            UPDATE dbo.TC_PHANBO_PHONG SET BangPT = @pbMoi, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Nam = @iNam AND Ky = @iKy AND So = @iSo;
        COMMIT;
        SELECT @PhanBo = BangPT, @PbNguoi = NguoiSua, @PbNgay = NgaySua FROM dbo.TC_PHANBO_PHONG WHERE Nam = @iNam AND Ky = @iKy AND So = @iSo;
        SET @iLenh = 'DOC';
    END
    ELSE IF @iLenh IN ('LAP', 'TRINH', 'DUYET', 'TRALAI', 'CHOT', 'MOKHOA')
    BEGIN
        IF @iLenh IN ('LAP', 'TRINH') AND @Sua = 0 THROW 52803, N'Chỉ CEO / Kế toán lập và trình phương án phân phối.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI', 'CHOT', 'MOKHOA') AND @LaCeo = 0 THROW 52808, N'Chỉ CEO duyệt, trả lại, chốt và mở khoá quyết toán.', 1;
        IF @iLenh IN ('TRALAI', 'MOKHOA') AND @iLyDo IS NULL THROW 52809, N'Nhập lý do.', 1;
        DECLARE @ttMoi VARCHAR(10) = CASE @iLenh WHEN 'LAP' THEN 'NHAP' WHEN 'TRINH' THEN 'TRINH' WHEN 'DUYET' THEN 'DUYET'
                                                 WHEN 'TRALAI' THEN 'NHAP' WHEN 'CHOT' THEN 'CHOT' WHEN 'MOKHOA' THEN 'NHAP' END;
        IF @iLenh = 'LAP' AND ISNULL(@tt, 'NHAP') <> 'NHAP'
            THROW 52810, N'Phương án đang trình / đã duyệt / đã chốt — không sửa được (CEO trả lại hoặc mở khoá trước).', 1;
        IF @iLenh = 'TRINH' AND ISNULL(@tt, '') <> 'NHAP' THROW 52811, N'Lập phương án trước khi trình.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI') AND ISNULL(@tt, '') <> 'TRINH' THROW 52812, N'Phương án chưa được trình.', 1;
        IF @iLenh = 'CHOT' AND ISNULL(@tt, '') <> 'DUYET' THROW 52813, N'Phương án cần được duyệt trước khi chốt quyết toán.', 1;
        IF @iLenh = 'MOKHOA' AND ISNULL(@tt, '') <> 'CHOT' THROW 52814, N'Kỳ chưa chốt quyết toán.', 1;

        DECLARE @soMoi NVARCHAR(MAX) = CASE WHEN @iLenh = 'LAP' THEN JSON_QUERY(@iJson, '$.SoLieu') END;
        IF @iLenh = 'LAP' AND (@soMoi IS NULL OR ISJSON(@soMoi) = 0) THROW 52815, N'Thiếu số liệu phương án.', 1;

        BEGIN TRAN;
        IF @pp IS NULL
        BEGIN
            SET @pp = NEWID();
            INSERT dbo.TC_PHANPHOI (Id, Nam, Ky, So, TrangThai, SoLieu, GhiChu, NguoiLap, NgayLap)
            VALUES (@pp, @iNam, @iKy, @iSo, 'NHAP', @soMoi, LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 1000), @iUserName, GETDATE());
        END
        ELSE
            UPDATE dbo.TC_PHANPHOI SET TrangThai = @ttMoi,
                   SoLieu = ISNULL(@soMoi, SoLieu),
                   GhiChu = CASE WHEN @iLenh = 'LAP' THEN LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 1000) ELSE GhiChu END,
                   NguoiLap = CASE WHEN @iLenh = 'LAP' THEN @iUserName ELSE NguoiLap END, NgayLap = CASE WHEN @iLenh = 'LAP' THEN GETDATE() ELSE NgayLap END,
                   NguoiTrinh = CASE WHEN @iLenh = 'TRINH' THEN @iUserName ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @iLenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                   NguoiDuyet = CASE WHEN @iLenh = 'DUYET' THEN @iUserName WHEN @iLenh IN ('TRALAI', 'MOKHOA') THEN NULL ELSE NguoiDuyet END,
                   NgayDuyet = CASE WHEN @iLenh = 'DUYET' THEN GETDATE() WHEN @iLenh IN ('TRALAI', 'MOKHOA') THEN NULL ELSE NgayDuyet END,
                   NguoiChot = CASE WHEN @iLenh = 'CHOT' THEN @iUserName WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NguoiChot END,
                   NgayChot = CASE WHEN @iLenh = 'CHOT' THEN GETDATE() WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NgayChot END
            WHERE Id = @pp;
        INSERT dbo.TC_PHANPHOI_LS (PhanPhoiId, HanhDong, TrangThaiCu, TrangThaiMoi, SoLieu, LyDo, Nguoi)
        VALUES (@pp, @iLenh, @tt, @ttMoi, @soMoi, @iLyDo, @iUserName);
        COMMIT;

        /* nhắc chuông: trình → CEO; trả lại / duyệt / chốt / mở khoá → người lập */
        DECLARE @Rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
        DECLARE @tenKy NVARCHAR(40) = CASE @iKy WHEN 'NAM' THEN N'năm ' + CAST(@iNam AS NVARCHAR(4))
                                               WHEN 'QUY' THEN N'quý ' + CAST(@iSo AS NVARCHAR(2)) + N'/' + CAST(@iNam AS NVARCHAR(4))
                                               ELSE N'tháng ' + CAST(@iSo AS NVARCHAR(2)) + N'/' + CAST(@iNam AS NVARCHAR(4)) END;
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @iLenh = 'TRINH'
            INSERT @Den SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @iUserName;
        ELSE IF @iLenh IN ('TRALAI', 'DUYET', 'CHOT', 'MOKHOA')
            INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN
            WHERE ISNULL(IsDeleted, 0) = 0 AND UserName = (SELECT NguoiLap FROM dbo.TC_PHANPHOI WHERE Id = @pp) AND UserName <> @iUserName;
        IF EXISTS (SELECT 1 FROM @Den)
        BEGIN TRY
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @Rong, UserId, 'NHAC',
                   LEFT(CASE @iLenh WHEN 'TRINH' THEN N'Trình duyệt phương án chia lợi nhuận ' WHEN 'TRALAI' THEN N'Trả lại phương án chia lợi nhuận '
                                    WHEN 'DUYET' THEN N'Đã duyệt phương án chia lợi nhuận ' WHEN 'CHOT' THEN N'Đã chốt quyết toán '
                                    ELSE N'Mở khoá quyết toán ' END + @tenKy, 300),
                   (SELECT Nd = LEFT(ISNULL(@iLyDo, N'Người gửi: ' + @iUserName), 500), Kieu = 'MOTLAN', Khoa = 'TCPP|' + CAST(@pp AS VARCHAR(36)) + '|' + @iLenh
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/DashBoardTaiChinh/Index#tong-quan', CASE WHEN @iLenh IN ('TRINH', 'TRALAI') THEN 'warning' ELSE 'info' END,
                   0, 0, GETDATE(), @iUserName, GETDATE()
            FROM @Den;
        END TRY BEGIN CATCH END CATCH;   -- nhắc lỗi không chặn duyệt (đã COMMIT ở trên)
        SET @iLenh = 'DOC';
        SELECT @tt = TrangThai, @SoLieu = SoLieu FROM dbo.TC_PHANPHOI WHERE Id = @pp;
    END

    /* ---------------- LỊCH SỬ ---------------- */
    IF @iLenh = 'LS'
    BEGIN
        SELECT (SELECT
            (SELECT CAST(l.Id AS VARCHAR(36)) Id, N'Quy chế / kế hoạch' Loai, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay, 1 PhucHoi
             FROM dbo.TC_TONGQUAN_CAUHINH_LS l WHERE l.Nam = @iNam ORDER BY l.Ngay DESC FOR JSON PATH) CauHinh,
            (SELECT CAST(l.Id AS VARCHAR(36)) Id, p.Ky, p.So, l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay
             FROM dbo.TC_PHANPHOI_LS l JOIN dbo.TC_PHANPHOI p ON p.Id = l.PhanPhoiId WHERE p.Nam = @iNam ORDER BY l.Ngay DESC FOR JSON PATH) PhanPhoi,
            (SELECT CAST(l.Id AS VARCHAR(36)) Id, l.Ky, l.So, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                    CAST(CASE WHEN l.Ky = @iKy AND l.So = @iSo THEN 1 ELSE 0 END AS BIT) PhucHoi
             FROM dbo.TC_PHANBO_PHONG_LS l WHERE l.Nam = @iNam ORDER BY l.Ngay DESC FOR JSON PATH) PhanBo
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------- ĐỌC ---------------- */
    IF @PhanBo IS NULL
        SELECT TOP 1 @PhanBo = BangPT,
               @PbNguon = CASE Ky WHEN 'NAM' THEN N'năm ' WHEN 'QUY' THEN N'quý ' + CAST(So AS NVARCHAR(2)) + N'/' ELSE N'tháng ' + CAST(So AS NVARCHAR(2)) + N'/' END + CAST(Nam AS NVARCHAR(4))
        FROM dbo.TC_PHANBO_PHONG WHERE Nam <= @iNam ORDER BY Nam DESC, NgaySua DESC;
    DECLARE @dpThue DECIMAL(9, 2) = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
    SELECT (SELECT
        @iNam Nam, @iKy Ky, @iSo So, @Sua CoSua, @LaCeo LaCeo, @dpThue DuPhongThue,
        JSON_QUERY(@CauHinh) CauHinh,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.TC_TONGQUAN_CAUHINH WHERE Nam = @iNam) THEN 1 ELSE 0 END AS BIT) DaDatNam,
        (SELECT CAST(l.Id AS VARCHAR(36)) Id, UPPER(l.Ma) Ma, l.TenGoi Ten, t.TyLe TyLeKhoan
         FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
         WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH) Loai,
        (SELECT CAST(d.Id AS VARCHAR(36)) Id, CAST(d.LoaiDuAnId AS VARCHAR(36)) L
         FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.LoaiDuAnId IS NOT NULL FOR JSON PATH) DuAn,
        JSON_QUERY((SELECT CAST(p.Id AS VARCHAR(36)) Id, p.TrangThai, JSON_QUERY(p.SoLieu) SoLieu, p.GhiChu,
                p.NguoiLap, CONVERT(VARCHAR(16), p.NgayLap, 120) NgayLap, p.NguoiTrinh, CONVERT(VARCHAR(16), p.NgayTrinh, 120) NgayTrinh,
                p.NguoiDuyet, CONVERT(VARCHAR(16), p.NgayDuyet, 120) NgayDuyet, p.NguoiChot, CONVERT(VARCHAR(16), p.NgayChot, 120) NgayChot
         FROM dbo.TC_PHANPHOI p WHERE p.Nam = @iNam AND p.Ky = @iKy AND p.So = @iSo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) PhuongAn,   -- 12/12: JSON_QUERY — trước trả chuỗi, màn không đọc được trạng thái phương án
        (SELECT p.Ky, p.So, p.TrangThai FROM dbo.TC_PHANPHOI p WHERE p.Nam = @iNam ORDER BY p.Ky, p.So FOR JSON PATH) KyKhac,
        JSON_QUERY(@PhanBo) PhanBo, @PbNguon PhanBoKeThua, @PbNguoi PhanBoNguoi, CONVERT(VARCHAR(16), @PbNgay, 120) PhanBoNgay,
        (SELECT CAST(pb.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(pb.TenGoi)) Ten FROM dbo.DM_PHONGBAN pb WHERE ISNULL(pb.IsDeleted, 0) = 0 ORDER BY pb.TenGoi FOR JSON PATH) PhongBan
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

/* ===================== PHỤC HỒI =====================
-- 1) chạy lại phần CREATE OR ALTER PROCEDURE dbo.sp_TC_TongQuan trong tc_tongquan_phanphoi_11-12.sql (md5 8A63DD14)
-- 2) DROP TABLE IF EXISTS dbo.TC_PHANBO_PHONG_LS, dbo.TC_PHANBO_PHONG;
======================================================= */

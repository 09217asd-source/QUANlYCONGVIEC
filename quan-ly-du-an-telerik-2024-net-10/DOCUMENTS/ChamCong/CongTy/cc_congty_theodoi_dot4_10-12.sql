/* =====================================================================================================================
   10/12/2026 — THEO DÕI CHẤM CÔNG TẠI CÔNG TY · ĐỢT 4 (chủ dự án «Làm Đợt 4») — phần còn tồn Đợt 1–3
     - dbo.sp_CC_CongTy_TheoDoi bản đầy đủ (thay bản Đợt 3 — cc_congty_theodoi_dot3_10-12.sql), thêm ctytd-anh: ảnh lúc chấm vào / ra của một lượt
       (CcId) — quyền như xem lịch sử sửa giờ (chính mình / người quản lý / ceo, Sửa-Duyệt «Quản lý chấm công» / Xem Lương).
     - dbo.sp_CL_CHAMNHANH_BaoQuanLy: chuông «X chấm VÀO … làm việc công ty» mở Trang chủ › tab Chấm công («Hôm nay») thay /QuanLyChamCong/Index
       (chỉ chấm tại công ty — @DuAnId NULL; chấm tại hiện trường dự án giữ nguyên).
     - MÁY CHẤM CÔNG (chủ dự án «có chức năng nào gọi dữ liệu từ máy chấm công thì đồng bộ luôn, tránh chấm thiếu»): máy tự đẩy từng lượt vào
       sp_LienThongMayChamCong_CheckInOut — bản cũ chỉ tìm TAIKHOAN.MaNV, không khớp thì ghi dòng CHAMCONG NhanVienId rỗng (PROD 342 dòng, mất mã),
       lượt đến sau luôn đè giờ ra. Nay: bảng CC_MAY_LUOTCHAM (lượt gốc, trùng bỏ) + CC_MAY_MA(_LS) (gán tay mã → tài khoản) + sp_CC_May_GhiLuot
       (tìm người nhiều cách, vào = sớm nhất / ra = muộn nhất, chưa gắn → chuông) + lệnh ctytd-may-ds / ctytd-may-gan / ctytd-may-nhatky
       (BE đọc tệp nhật ký máy chấm công trên máy chủ, ghi lại lượt còn thiếu) + tongquan thêm MayQuyen / MayChuaGan / MayDaDongBo.
       Dòng CHAMCONG NhanVienId rỗng cũ GIỮ NGUYÊN (không ai thấy; lấy lại người qua «Đồng bộ lại từ nhật ký máy»).
   Không đổi bảng / dữ liệu. Idempotent. DEV trước → kiểm → PROD (khi chủ dự án «chạy PROD») → so md5.
   Đã chạy: DEV 10/12/2026 (thử đủ tình huống trong giao dịch rồi huỷ) · PROD 10/12/2026 («Chạy PROD», 1,1 giây) — md5 DEV = PROD: sp_CC_CongTy_TheoDoi DFBBAAB8, sp_CC_May_GhiLuot D9AB9BEB, sp_LienThongMayChamCong_CheckInOut A3AEAF6B, sp_CL_CHAMNHANH_BaoQuanLy 8686B20C; sao lưu bản trước _bk_sp_*_PROD_truoc_dot4_20261210.sql (3 thủ tục)
   ===================================================================================================================== */
GO
/* ---------- Đợt 4 — MÁY CHẤM CÔNG: lưu mọi lượt chấm gốc + tìm người nhiều cách + vào = sớm nhất / ra = muộn nhất ---------- */
IF OBJECT_ID('dbo.CC_MAY_LUOTCHAM', 'U') IS NULL
CREATE TABLE dbo.CC_MAY_LUOTCHAM (
    Id          BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CC_MAY_LUOTCHAM PRIMARY KEY,
    MaMay       NVARCHAR(50) NOT NULL,          -- mã nhân viên khai trên máy chấm công
    ThoiGian    DATETIME NOT NULL,              -- giờ chấm theo máy
    Serial      NVARCHAR(100) NULL,
    Nguon       VARCHAR(10) NOT NULL CONSTRAINT DF_CC_MAY_LUOTCHAM_Nguon DEFAULT 'MAY',   -- MAY (máy gửi) / NHATKY (đồng bộ lại từ tệp nhật ký)
    NgayNhan    DATETIME NOT NULL CONSTRAINT DF_CC_MAY_LUOTCHAM_NgayNhan DEFAULT GETDATE(),
    TrangThai   VARCHAR(10) NOT NULL CONSTRAINT DF_CC_MAY_LUOTCHAM_TrangThai DEFAULT 'MOI',  -- GHI / CHUAGAN
    TaiKhoanId  UNIQUEIDENTIFIER NULL,
    ChamCongId  UNIQUEIDENTIFIER NULL,
    CONSTRAINT UX_CC_MAY_LUOTCHAM UNIQUE (MaMay, ThoiGian)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CC_MAY_LUOTCHAM_TrangThai')
    CREATE INDEX IX_CC_MAY_LUOTCHAM_TrangThai ON dbo.CC_MAY_LUOTCHAM (TrangThai, ThoiGian) INCLUDE (MaMay);
GO
IF OBJECT_ID('dbo.CC_MAY_MA', 'U') IS NULL
CREATE TABLE dbo.CC_MAY_MA (   -- gán tay mã máy → tài khoản (khi MaNV / mã nhân sự chưa khớp)
    MaMay       NVARCHAR(50) NOT NULL CONSTRAINT PK_CC_MAY_MA PRIMARY KEY,
    TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
    NguoiGan    NVARCHAR(100) NULL,
    NgayGan     DATETIME NOT NULL CONSTRAINT DF_CC_MAY_MA_NgayGan DEFAULT GETDATE()
);
GO
IF OBJECT_ID('dbo.CC_MAY_MA_LS', 'U') IS NULL
CREATE TABLE dbo.CC_MAY_MA_LS (
    Id          BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CC_MAY_MA_LS PRIMARY KEY,
    MaMay       NVARCHAR(50) NOT NULL, TaiKhoanCu UNIQUEIDENTIFIER NULL, TaiKhoanMoi UNIQUEIDENTIFIER NULL,
    Nguoi       NVARCHAR(100) NULL, Ngay DATETIME NOT NULL CONSTRAINT DF_CC_MAY_MA_LS_Ngay DEFAULT GETDATE()
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_GhiLuot
    @MaMay       NVARCHAR(50) = NULL,
    @ThoiGian    DATETIME = NULL,
    @Serial      NVARCHAR(100) = NULL,
    @Nguon       VARCHAR(10) = 'MAY',
    @LuotId      BIGINT = NULL,              -- áp dụng lại một lượt đã lưu (sau khi gán mã)
    @CaLamViecId UNIQUEIDENTIFIER = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26',
    @oKetQua     VARCHAR(10) = NULL OUTPUT    -- GHI / TRUNG / CHUAGAN / LOI
AS
BEGIN
    /* 10/12/2026 Đợt 4 — một lượt chấm của máy chấm công. Không trả tập kết quả (gọi từ sp_LienThongMayChamCong_CheckInOut).
       1. Lưu lượt gốc CC_MAY_LUOTCHAM (MaMay + ThoiGian trùng → bỏ, máy gửi lại không sao).
       2. Tìm người: mã gán tay CC_MAY_MA → TAIKHOAN.MaNV → mã nhân sự hồ sơ (TAIKHOAN.NhanSuId) → UserName. Không thấy → CHUAGAN (KHÔNG ghi dòng chấm công
          không người như trước), báo chuông ceo + người Sửa/Duyệt «Quản lý chấm công» một lần mỗi mã mỗi ngày.
       3. Một dòng CHAMCONG / người / ngày: giờ vào = lượt sớm nhất, giờ ra = lượt muộn nhất (máy gửi chậm / không theo thứ tự vẫn đúng). */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @MaMay = LTRIM(RTRIM(ISNULL(@MaMay, N'')));
    BEGIN TRAN;
    IF @LuotId IS NULL
    BEGIN
        IF @MaMay = N'' OR @ThoiGian IS NULL BEGIN SET @oKetQua = 'LOI'; COMMIT; RETURN; END
        IF EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM WITH (UPDLOCK, HOLDLOCK) WHERE MaMay = @MaMay AND ThoiGian = @ThoiGian) BEGIN SET @oKetQua = 'TRUNG'; COMMIT; RETURN; END
        INSERT dbo.CC_MAY_LUOTCHAM (MaMay, ThoiGian, Serial, Nguon) VALUES (@MaMay, @ThoiGian, NULLIF(@Serial, N''), ISNULL(@Nguon, 'MAY'));
        SET @LuotId = SCOPE_IDENTITY();
    END
    ELSE SELECT @MaMay = MaMay, @ThoiGian = ThoiGian FROM dbo.CC_MAY_LUOTCHAM WHERE Id = @LuotId;
    IF @ThoiGian IS NULL BEGIN SET @oKetQua = 'LOI'; COMMIT; RETURN; END

    DECLARE @Tk UNIQUEIDENTIFIER, @Un NVARCHAR(256);
    SELECT TOP 1 @Tk = t.Id, @Un = t.UserName FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0 WHERE m.MaMay = @MaMay;
    IF @Tk IS NULL SELECT TOP 1 @Tk = Id, @Un = UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND MaNV = @MaMay;
    IF @Tk IS NULL SELECT TOP 1 @Tk = t.Id, @Un = t.UserName FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                   WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND n.MaNhanSu = @MaMay;
    IF @Tk IS NULL SELECT TOP 1 @Tk = Id, @Un = UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName = @MaMay;
    IF @Tk IS NULL
    BEGIN
        UPDATE dbo.CC_MAY_LUOTCHAM SET TrangThai = 'CHUAGAN' WHERE Id = @LuotId;
        IF ISNULL(@Nguon, 'MAY') = 'MAY' AND CAST(@ThoiGian AS DATE) = CAST(GETDATE() AS DATE)
        BEGIN
            DECLARE @Td NVARCHAR(300) = N'Máy chấm công: mã «' + @MaMay + N'» chưa gắn tài khoản — lượt chấm đã lưu, gán mã để không thiếu công';
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE TieuDe = @Td AND NgayTao >= CAST(GETDATE() AS DATE))
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', t.Id, 'NHAC', @Td,
                       (SELECT N'Mã ' + @MaMay + N' chấm lúc ' + CONVERT(VARCHAR(5), @ThoiGian, 108) + N' nhưng không khớp mã nhân viên (MaNV) hay mã nhân sự nào. Mở Chấm công › Hôm nay › «Gán mã».' AS Nd, 'MOTLAN' AS Kieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/Home/Index?tab=chamcong', 'warning', 0, 0, GETDATE(), N'he-thong:maychamcong', GETDATE()
                FROM dbo.TAIKHOAN t
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
                  AND (LOWER(t.UserName) = N'ceo' OR dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlychamcongcontroller') & 20 <> 0);
        END
        SET @oKetQua = 'CHUAGAN'; COMMIT; RETURN;
    END

    DECLARE @Ngay DATE = CAST(@ThoiGian AS DATE), @Cc UNIQUEIDENTIFIER, @V DATETIME, @R DATETIME;
    SELECT TOP 1 @Cc = Id, @V = GioVao, @R = GioRa FROM dbo.CHAMCONG WITH (UPDLOCK, HOLDLOCK)
    WHERE ISNULL(IsDeleted, 0) = 0 AND NhanVienId = @Tk AND CAST(NgayThang AS DATE) = @Ngay ORDER BY GioVao;
    IF @Cc IS NULL
    BEGIN
        SET @Cc = NEWID();
        INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        VALUES (@Cc, @Tk, @ThoiGian, @CaLamViecId, @ThoiGian, NULL, NULL, NULL, N'', GETDATE(), @Un, GETDATE(), @Un, 0);
    END
    ELSE IF @V IS NULL OR @ThoiGian < @V
        UPDATE dbo.CHAMCONG SET GioVao = @ThoiGian, GioRa = CASE WHEN @V IS NULL THEN GioRa ELSE ISNULL(GioRa, @V) END, NgaySua = GETDATE(), NguoiSua = @Un WHERE Id = @Cc;
    ELSE IF @ThoiGian > ISNULL(@R, @V)
        UPDATE dbo.CHAMCONG SET GioRa = @ThoiGian, NgaySua = GETDATE(), NguoiSua = @Un WHERE Id = @Cc;
    -- lượt nằm giữa giờ vào – giờ ra đã có: giữ nguyên
    UPDATE dbo.CC_MAY_LUOTCHAM SET TrangThai = 'GHI', TaiKhoanId = @Tk, ChamCongId = @Cc WHERE Id = @LuotId;
    SET @oKetQua = 'GHI';
    COMMIT;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_CongTy_TheoDoi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@iNguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51801, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---------- ctytd-ghi: người chấm tự ghi lượt vừa chấm (sau ChamCongTaiHienTruong/Post thành công) ---------- */
    IF @iLenh = 'ctytd-ghi'
    BEGIN
        DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @Tk IS NULL THROW 51802, N'Không tìm thấy tài khoản.', 1;
        DECLARE @Kieu VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @Vao BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1),
                @Lat DECIMAL(12, 8) = TRY_CONVERT(DECIMAL(12, 8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12, 8) = TRY_CONVERT(DECIMAL(12, 8), JSON_VALUE(@j, '$.Lon')),
                @Acc INT = TRY_CONVERT(INT, ROUND(TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')), 0)), @MayAnh BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.MayAnh')), 0);
        IF @Kieu NOT IN ('CTY', 'WFH', 'CONGTAC', 'DUAN') SET @Kieu = 'CTY';
        IF @Lat NOT BETWEEN -90 AND 90 OR @Lon NOT BETWEEN -180 AND 180 SELECT @Lat = NULL, @Lon = NULL;
        DECLARE @Cc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @Tk AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao);
        -- chống ghi trùng: cùng người + cùng loại trong 2 phút
        IF EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN WHERE TaiKhoanId = @Tk AND Ngay = @HomNay AND Loai = CASE WHEN @Vao = 1 THEN 'VAO' ELSE 'RA' END AND ThoiGian > DATEADD(MINUTE, -2, GETDATE()))
        BEGIN SELECT (SELECT 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Kc INT, @Bk INT, @TenCty NVARCHAR(300);
        IF @Lat IS NOT NULL AND @Kieu = 'CTY'
            SELECT TOP 1 @Kc = CAST(ROUND(geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326)), 0) AS INT), @Bk = ISNULL(v.BanKinhM, 200), @TenCty = v.Ten
            FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'CONGTY' AND v.LAT IS NOT NULL AND v.LON IS NOT NULL
            ORDER BY geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326));
        DECLARE @Ngoai BIT = CASE WHEN @Kc IS NOT NULL AND @Kc > @Bk + ISNULL(CASE WHEN @Acc < 100 THEN @Acc END, 0) THEN 1 ELSE 0 END;
        INSERT dbo.CC_CONGTY_SUKIEN (TaiKhoanId, Ngay, Loai, Kieu, ChamCongId, Lat, Lon, DoChinhXacM, KhoangCachM, BanKinhM, NgoaiBanKinh, MayAnh, NguoiTao)
        VALUES (@Tk, @HomNay, CASE WHEN @Vao = 1 THEN 'VAO' ELSE 'RA' END, @Kieu, @Cc, @Lat, @Lon, @Acc, @Kc, @Bk, @Ngoai, @MayAnh, LEFT(@u, 100));
        SELECT (SELECT @Kc AS KhoangCachM, @Bk AS BanKinhM, @Ngoai AS NgoaiBanKinh, @TenCty AS CongTy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- Đợt 3 (10/12): ctytd-tonghop — TỔNG HỢP CHẤM CÔNG CÔNG TY THEO KỲ (tuần / tháng / quý, tối đa 93 ngày) ----------
       Mỗi ngày = kết quả màn «Hôm nay» (cùng quy tắc: chấm công dự án = đã chấm, chờ máy, nghỉ phép, ngày nghỉ theo lịch) lưu ở CC_CONGTY_NGAY.
       Ngày chưa có / vừa có sửa chấm công / sửa giờ sau lần tính / còn trong 3 ngày sửa sai → tính lại; hôm nay luôn tính lại; TinhLai = 1 (quản lý toàn công ty) tính lại cả kỳ.
       Phạm vi: ceo / Sửa-Duyệt «Quản lý chấm công» / Xem Lương → toàn công ty (như màn Hôm nay); người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId). */
    /* ---------- Đợt 4 (10/12): MÁY CHẤM CÔNG — ctytd-may-ds (mã chưa gắn) · ctytd-may-gan (gán mã → tài khoản, áp lại lượt đã lưu)
       · ctytd-may-nhatky (BE đọc tệp nhật ký máy chấm công trên máy chủ → @j.Luot, ghi lại lượt còn thiếu, trùng tự bỏ).
       Quyền: ceo / Sửa-Duyệt «Quản lý chấm công». ---------- */
    IF @iLenh IN ('ctytd-may-ds', 'ctytd-may-gan', 'ctytd-may-nhatky')
    BEGIN
        IF NOT (dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0)
            THROW 51850, N'Cần quyền Sửa / Duyệt «Quản lý chấm công» để xử lý dữ liệu máy chấm công.', 1;
        IF @iLenh = 'ctytd-may-gan'
        BEGIN
            DECLARE @MaG NVARCHAR(50) = LTRIM(RTRIM(JSON_VALUE(@j, '$.MaMay'))), @TkG UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
            IF ISNULL(@MaG, N'') = N'' THROW 51851, N'Thiếu mã máy chấm công.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @TkG AND ISNULL(IsDeleted, 0) = 0) THROW 51852, N'Không tìm thấy tài khoản cần gán.', 1;
            DECLARE @TkCu UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.CC_MAY_MA WHERE MaMay = @MaG);
            SET XACT_ABORT ON; BEGIN TRAN;
                IF @TkCu IS NULL INSERT dbo.CC_MAY_MA (MaMay, TaiKhoanId, NguoiGan, NgayGan) VALUES (@MaG, @TkG, @u, GETDATE());
                ELSE UPDATE dbo.CC_MAY_MA SET TaiKhoanId = @TkG, NguoiGan = @u, NgayGan = GETDATE() WHERE MaMay = @MaG;
                INSERT dbo.CC_MAY_MA_LS (MaMay, TaiKhoanCu, TaiKhoanMoi, Nguoi, Ngay) VALUES (@MaG, @TkCu, @TkG, @u, GETDATE());
                DECLARE @Lg BIGINT, @SoAp INT = 0, @Kq VARCHAR(10);
                DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @MaG AND TrangThai = 'CHUAGAN' ORDER BY ThoiGian;
                OPEN cg; FETCH NEXT FROM cg INTO @Lg;
                WHILE @@FETCH_STATUS = 0
                BEGIN
                    EXEC dbo.sp_CC_May_GhiLuot @LuotId = @Lg, @oKetQua = @Kq OUTPUT;
                    IF @Kq = 'GHI' SET @SoAp += 1;
                    FETCH NEXT FROM cg INTO @Lg;
                END
                CLOSE cg; DEALLOCATE cg;
            COMMIT;
            SELECT (SELECT @MaG AS MaMay, @SoAp AS SoLuot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @iLenh = 'ctytd-may-nhatky'
        BEGIN
            DECLARE @Nk TABLE (Ma NVARCHAR(50), Tg DATETIME, Serial NVARCHAR(100));
            INSERT @Nk SELECT DISTINCT LTRIM(RTRIM(x.Ma)), TRY_CONVERT(DATETIME, STUFF(STUFF(STUFF(x.Tg, 9, 0, ' '), 12, 0, ':'), 15, 0, ':')), x.Serial
            FROM OPENJSON(@j, '$.Luot') WITH (Ma NVARCHAR(50) '$.Ma', Tg VARCHAR(14) '$.Tg', Serial NVARCHAR(100) '$.Serial') x WHERE LEN(x.Tg) = 14;
            DECLARE @NkMa NVARCHAR(50), @NkTg DATETIME, @NkSe NVARCHAR(100), @NkKq VARCHAR(10), @Moi INT = 0, @Trung INT = 0, @Cg INT = 0, @Loi INT = 0;
            DECLARE cn CURSOR LOCAL FAST_FORWARD FOR SELECT Ma, Tg, Serial FROM @Nk WHERE Tg IS NOT NULL AND ISNULL(Ma, N'') <> N'' ORDER BY Tg;
            OPEN cn; FETCH NEXT FROM cn INTO @NkMa, @NkTg, @NkSe;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @NkKq = NULL;
                BEGIN TRY EXEC dbo.sp_CC_May_GhiLuot @MaMay = @NkMa, @ThoiGian = @NkTg, @Serial = @NkSe, @Nguon = 'NHATKY', @oKetQua = @NkKq OUTPUT; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; SET @NkKq = 'LOI'; END CATCH
                IF @NkKq = 'GHI' SET @Moi += 1; ELSE IF @NkKq = 'TRUNG' SET @Trung += 1; ELSE IF @NkKq = 'CHUAGAN' SET @Cg += 1; ELSE SET @Loi += 1;
                FETCH NEXT FROM cn INTO @NkMa, @NkTg, @NkSe;
            END
            CLOSE cn; DEALLOCATE cn;
            SELECT (SELECT (SELECT COUNT(*) FROM @Nk) AS Tong, @Moi AS Moi, @Trung AS Trung, @Cg AS ChuaGan, @Loi + (SELECT COUNT(*) FROM @Nk WHERE Tg IS NULL OR ISNULL(Ma, N'') = N'') AS Loi,
                           TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoTep')) AS SoTep, JSON_VALUE(@j, '$.TuNgay') AS TuNgay, JSON_VALUE(@j, '$.DenNgay') AS DenNgay, CASE WHEN JSON_VALUE(@j, '$.CoThuMuc') = 'true' THEN 1 ELSE 0 END AS CoThuMuc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- ctytd-may-ds: mã chưa gắn (35 ngày) + mã đã gán tay
        SELECT (SELECT
            JSON_QUERY(ISNULL((SELECT l.MaMay, COUNT(*) AS SoLuot, CONVERT(VARCHAR(16), MIN(l.ThoiGian), 120) AS Dau, CONVERT(VARCHAR(16), MAX(l.ThoiGian), 120) AS Cuoi,
                                      COUNT(DISTINCT CAST(l.ThoiGian AS DATE)) AS SoNgay
                               FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TrangThai = 'CHUAGAN' AND l.ThoiGian >= DATEADD(DAY, -35, CAST(GETDATE() AS DATE))
                               GROUP BY l.MaMay ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS ChuaGan,
            JSON_QUERY(ISNULL((SELECT m.MaMay, CAST(m.TaiKhoanId AS VARCHAR(36)) AS TkId, ISNULL(n.HoTen, t.UserName) AS HoTen, m.NguoiGan, CONVERT(VARCHAR(16), m.NgayGan, 120) AS NgayGan
                               FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId ORDER BY m.NgayGan DESC FOR JSON PATH), N'[]')) AS DaGan,
            (SELECT CONVERT(VARCHAR(16), MAX(NgayNhan), 120) FROM dbo.CC_MAY_LUOTCHAM WHERE Nguon = 'NHATKY') AS NhatKyCuoi
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ctytd-tonghop'
    BEGIN
        DECLARE @TkTh UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkTh IS NULL THROW 51840, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                         OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @CapTh TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @ToanCty = 0
        BEGIN
            ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkTh AND ISNULL(a.IsDeleted, 0) = 0
                          UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
            INSERT @CapTh SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
            IF NOT EXISTS (SELECT 1 FROM @CapTh) THROW 51841, N'Tổng hợp chấm công dành cho người quản lý (có nhân viên cấp dưới) hoặc người có quyền Quản lý chấm công / Lương.', 1;
        END
        DECLARE @TuTh DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1)),
                @DenTh DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay')), @HomNay),
                @TinhLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TinhLai')), 0);
        IF @DenTh > @HomNay SET @DenTh = @HomNay;
        IF @TuTh > @DenTh THROW 51842, N'Từ ngày phải trước đến ngày (và không sau hôm nay).', 1;
        IF DATEDIFF(DAY, @TuTh, @DenTh) > 92 THROW 51843, N'Chọn tối đa 3 tháng (93 ngày) mỗi lần.', 1;
        IF @TinhLai = 1 AND @ToanCty = 0 SET @TinhLai = 0;

        DECLARE @dTh DATE = @TuTh, @jdTh NVARCHAR(100), @TinhTh DATETIME;
        WHILE @dTh <= @DenTh
        BEGIN
            SET @TinhTh = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @dTh);
            IF @dTh = @HomNay OR @TinhLai = 1 OR @TinhTh IS NULL OR @TinhTh < DATEADD(DAY, 3, CAST(@dTh AS DATETIME))
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NgayThang >= @dTh AND x.NgayThang < DATEADD(DAY, 1, @dTh)
                            AND (x.NgayTao > @TinhTh OR x.NgaySua > @TinhTh OR x.NgayXoa > @TinhTh))
               OR EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO g WHERE g.Ngay = @dTh AND g.NgaySua > @TinhTh)
            BEGIN
                SET @jdTh = N'{"Ngay":"' + CONVERT(VARCHAR(10), @dTh, 23) + N'"}';
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jdTh, @iNguoi = N'he-thong:nhac';
            END
            SET @dTh = DATEADD(DAY, 1, @dTh);
        END

        DECLARE @Lich TABLE (Ngay DATE PRIMARY KEY, HeSo DECIMAL(4, 2), TenNghi NVARCHAR(200));
        ;WITH k AS (SELECT @TuTh AS Ngay UNION ALL SELECT DATEADD(DAY, 1, Ngay) FROM k WHERE Ngay < @DenTh)
        INSERT @Lich SELECT k.Ngay, f.HeSo, f.TenNghi FROM k CROSS APPLY dbo.fn_CC_CongTy_LichNgay(k.Ngay) f OPTION (MAXRECURSION 100);

        -- mã một ký tự / người / ngày: D đủ · V đang làm · M muộn · R thiếu giờ ra · X ngoài văn phòng (từ xa / công tác / hiện trường / dự án) · C chưa chấm
        -- · P nghỉ phép / xin nghỉ · T chờ máy chấm công · L ngày nghỉ theo lịch · B làm ngày nghỉ · «.» chưa thuộc danh sách
        DECLARE @Nn TABLE (Ngay DATE, TkId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), TrangThai VARCHAR(10), Muon INT, VeSom INT, ThieuRa BIT,
                           Noi VARCHAR(5), HeSo DECIMAL(4, 2), Ma CHAR(1), PRIMARY KEY (TkId, Ngay));
        INSERT @Nn
        SELECT n.Ngay, n.TaiKhoanId, n.HoTen, n.PhongBan, n.TrangThai, n.Muon, n.VeSom, n.ThieuRa, n.Noi, l.HeSo,
               CASE WHEN n.TrangThai IN ('NGHI', 'XINNGHI') THEN 'P'
                    WHEN l.HeSo = 0 THEN CASE WHEN n.TrangThai IN ('VAO', 'DU', 'WFH') THEN 'B' ELSE 'L' END
                    WHEN n.TrangThai = 'CHUA' THEN 'C'
                    WHEN n.TrangThai = 'CHOMAY' THEN 'T'
                    WHEN n.Muon > 0 THEN 'M'
                    WHEN n.ThieuRa = 1 THEN 'R'
                    WHEN n.TrangThai = 'WFH' OR n.Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 'X'
                    WHEN n.TrangThai = 'VAO' THEN 'V'
                    ELSE 'D' END
        FROM dbo.CC_CONGTY_NGAY n JOIN @Lich l ON l.Ngay = n.Ngay
        WHERE @ToanCty = 1 OR n.TaiKhoanId IN (SELECT Id FROM @CapTh);

        SELECT (SELECT CONVERT(VARCHAR(10), @TuTh, 23) AS TuNgay, CONVERT(VARCHAR(10), @DenTh, 23) AS DenNgay, @ToanCty AS ToanCty,
                (SELECT COUNT(*) FROM @Lich WHERE HeSo > 0) AS SoNgayLam,
                JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.HeSo, l.TenNghi, COUNT(n.TkId) AS Tong,
                                          SUM(CASE WHEN n.Ma IN ('D', 'V', 'M', 'R', 'X', 'B') THEN 1 ELSE 0 END) AS DaCham,
                                          SUM(CASE WHEN n.Ma = 'C' THEN 1 ELSE 0 END) AS ChuaCham, SUM(CASE WHEN n.Ma = 'P' THEN 1 ELSE 0 END) AS Nghi,
                                          SUM(CASE WHEN n.Ma = 'T' THEN 1 ELSE 0 END) AS ChoMay, SUM(CASE WHEN n.Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                                          SUM(CASE WHEN n.ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                                          SUM(CASE WHEN n.Ma <> 'P' AND (n.TrangThai = 'WFH' OR n.Noi IN ('WFH', 'CT', 'HT', 'DA')) THEN 1 ELSE 0 END) AS NgoaiVP
                                   FROM @Lich l LEFT JOIN @Nn n ON n.Ngay = l.Ngay GROUP BY l.Ngay, l.HeSo, l.TenNghi ORDER BY l.Ngay FOR JSON PATH), N'[]')) AS Ngay,
                JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, p.HoTen, p.PhongBan,
                                          SUM(CASE WHEN n.HeSo > 0 THEN 1 ELSE 0 END) AS NgayPhai,
                                          SUM(CASE WHEN n.HeSo > 0 AND n.Ma IN ('D', 'V', 'M', 'R', 'X') THEN 1 ELSE 0 END) AS DaCham,
                                          SUM(CASE WHEN n.Ma = 'C' THEN 1 ELSE 0 END) AS ChuaCham,
                                          SUM(CASE WHEN n.HeSo > 0 AND n.Ma = 'P' THEN 1 ELSE 0 END) AS Nghi,
                                          SUM(CASE WHEN n.Ma = 'T' THEN 1 ELSE 0 END) AS ChoMay,
                                          SUM(CASE WHEN n.Muon > 0 THEN 1 ELSE 0 END) AS Muon, SUM(n.Muon) AS PhutMuon,
                                          SUM(CASE WHEN n.VeSom > 0 THEN 1 ELSE 0 END) AS VeSom, SUM(n.VeSom) AS PhutVeSom,
                                          SUM(CASE WHEN n.ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                                          SUM(CASE WHEN n.HeSo > 0 AND n.Ma <> 'P' AND (n.TrangThai = 'WFH' OR n.Noi IN ('WFH', 'CT', 'HT')) THEN 1 ELSE 0 END) AS NgoaiVP,
                                          SUM(CASE WHEN n.Noi = 'DA' THEN 1 ELSE 0 END) AS DuAn,
                                          SUM(CASE WHEN n.Ma = 'B' THEN 1 ELSE 0 END) AS LamNgayNghi,
                                          (SELECT STRING_AGG(ISNULL(m.Ma, '.'), '') WITHIN GROUP (ORDER BY l2.Ngay) FROM @Lich l2 LEFT JOIN @Nn m ON m.Ngay = l2.Ngay AND m.TkId = p.TkId) AS Ma
                                   FROM (SELECT TkId, MAX(HoTen) AS HoTen, MAX(PhongBan) AS PhongBan FROM @Nn GROUP BY TkId) p
                                   JOIN @Nn n ON n.TkId = p.TkId
                                   GROUP BY p.TkId, p.HoTen, p.PhongBan
                                   ORDER BY SUM(CASE WHEN n.Ma = 'C' THEN 1 ELSE 0 END) DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Nguoi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ctytd-tongquan: «Theo dõi hôm nay» ---------- */
    IF @iLenh IN ('ctytd-tongquan', 'ctytd-congkhai', 'ctytd-nhactudong', 'ctytd-chotngay')
    BEGIN
        /* Đợt 2 (10/12): ctytd-congkhai = bảng CÔNG KHAI cho mọi nhân viên có tài khoản (chủ dự án «công khai cho mọi nhân viên công ty») — cả công ty,
           chỉ trạng thái / giờ vào ra / nơi, KHÔNG khoảng cách, ảnh, sai lệch; ctytd-nhactudong = job nhắc tự động (chỉ «he-thong:nhac»). Cả hai đọc
           hn-tongquan với phạm vi toàn công ty (tài khoản ceo — chỉ đọc). */
        DECLARE @TkToi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @iLenh IN ('ctytd-nhactudong', 'ctytd-chotngay') AND @u <> N'he-thong:nhac' THROW 51810, N'Lệnh dành cho hệ thống.', 1;
        IF @iLenh = 'ctytd-congkhai' AND @TkToi IS NULL THROW 51811, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @uXem NVARCHAR(100) = CASE WHEN @iLenh = 'ctytd-tongquan' THEN @u
                                           ELSE ISNULL((SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0), @u) END;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ctytd-nhactudong' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        DECLARE @R TABLE (Json NVARCHAR(MAX));
        DECLARE @jg NVARCHAR(MAX) = (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT @R EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'hn-tongquan', @iJson = @jg, @iNguoi = @uXem;   -- cùng phạm vi + trạng thái màn «Hôm nay»
        DECLARE @G NVARCHAR(MAX) = (SELECT TOP 1 Json FROM @R);
        IF @G IS NULL OR ISJSON(@G) = 0 THROW 51803, N'Không đọc được dữ liệu chấm công hôm nay.', 1;

        -- ca (đang dùng), ca mặc định = ca bắt đầu sớm nhất (như hn-tongquan)
        DECLARE @Ca TABLE (Id UNIQUEIDENTIFIER, Ten NVARCHAR(200), KyHieu NVARCHAR(20), Bd TIME, Kt TIME);
        INSERT @Ca SELECT Id, TenCa, KyHieu, ThoiGianBatDau, ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL;
        DECLARE @CaMd UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM @Ca ORDER BY Bd);
        DECLARE @Bay TIME = CAST(GETDATE() AS TIME);

        DECLARE @Ds TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVaoS VARCHAR(5), GioRaS VARCHAR(5), MuonHn INT, HienTruong NVARCHAR(200),
                           CcId UNIQUEIDENTIFIER, GhiChu NVARCHAR(2000), LatV DECIMAL(12, 8), LonV DECIMAL(12, 8), LatR DECIMAL(12, 8), LonR DECIMAL(12, 8), TaiHt BIT,
                           Noi VARCHAR(5), CaId UNIQUEIDENTIFIER, Muon INT, VeSom INT, ThieuRa BIT, KcV INT, KcR INT, BkV INT, NgoaiBk BIT, KhongAnh BIT, MayAnh BIT, GioLa BIT,
                           NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DuAn NVARCHAR(200), DaNhac BIT);
        INSERT @Ds (TkId, TrangThai, GioVaoS, GioRaS, MuonHn, HienTruong, NsId, HoTen, PhongBan, DaNhac)
        SELECT TkId, TrangThai, GioVao, GioRa, ISNULL(Muon, 0), HienTruong, NsId, HoTen, PhongBan, ISNULL(DaNhac, 0)
        FROM OPENJSON(@G, '$.Ds') WITH (TkId UNIQUEIDENTIFIER, TrangThai VARCHAR(10), GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, HienTruong NVARCHAR(200),
                                        NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DaNhac BIT);

        UPDATE d SET CcId = c.Id, GhiChu = c.GhiChu, LatV = c.LAT, LonV = c.LON, LatR = c.LAT_RA, LonR = c.LON_RA, TaiHt = ISNULL(c.IsChamCongTaiHienTruong, 0)
        FROM @Ds d CROSS APPLY (SELECT TOP 1 x.Id, x.GhiChu, x.LAT, x.LON, x.LAT_RA, x.LON_RA, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                                WHERE x.NhanVienId = d.TkId AND CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.GioVao) c;

        -- Đợt 2 (chủ dự án 10/12): ngày nhân viên CÓ CHẤM CÔNG DỰ ÁN (quét mã dự án · điểm danh có mặt / muộn / nửa ngày · bảng công dự án)
        -- = có chấm công công ty: chưa chấm ở công ty → tính «đã chấm» (nơi DA, không muộn / thiếu ra — giờ giấc do dự án quản lý)
        UPDATE d SET DuAn = x.Ma
        FROM @Ds d CROSS APPLY (SELECT TOP 1 ISNULL(NULLIF(da.MaDuAn, N''), da.TenDuAn) AS Ma
                                FROM (SELECT l.DuAnId, 1 AS Uu FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = d.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                      UNION ALL SELECT dd.DuAnId, 2 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = d.NsId AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'M', 'NN')
                                      UNION ALL SELECT k.DuAnId, 3 FROM dbo.CHAMCONGNHANSUCHINHLY k WHERE k.NhanSuId = d.NsId AND CAST(k.NgayChamCong AS DATE) = @Ngay AND ISNULL(k.IsDeleted, 0) = 0) s
                                JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = s.DuAnId ORDER BY s.Uu) x
        WHERE d.NsId IS NOT NULL AND d.CcId IS NULL;
        UPDATE @Ds SET TrangThai = 'DU' WHERE DuAn IS NOT NULL AND TrangThai IN ('CHUA', 'VAO');

        -- Máy chấm công TỰ ĐẨY từng lượt vào hệ thống lúc chấm (api LienThongMayChamCong/check-in → sp_LienThongMayChamCong_CheckInOut, dòng không toạ độ;
        -- phần mềm KHÔNG có chức năng kéo dữ liệu từ máy). Hôm đó máy chưa gửi lượt nào (máy / kết nối ngừng) → người hay chấm bằng máy (dòng máy trong 14 ngày)
        -- là «CHOMAY» (chờ dữ liệu máy), KHÔNG tính chưa chấm, không nhắc / không hiện đỏ trên bảng công khai; máy gửi bù (có giờ chấm gốc) là tự đúng lại.
        DECLARE @DaNhapMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                              AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @MayCuoi DATETIME = (SELECT MAX(CASE WHEN x.GioRa > x.GioVao THEN x.GioRa ELSE x.GioVao END) FROM dbo.CHAMCONG x
                                     WHERE x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                       AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%');
        IF @DaNhapMay = 0
            UPDATE d SET TrangThai = 'CHOMAY' FROM @Ds d
            WHERE d.TrangThai = 'CHUA' AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = d.TkId AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                      AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0);

        -- Đợt 3 (10/12): ngày NGHỈ THEO LỊCH (chính sách ngày công mặc định HR_DM_CHINHSACH_NGAYCONG — hiện «Nghỉ Thứ 7 và Chủ nhật» — + ngày lễ HR_DM_NGAYNGHI_LE)
        -- → không ai «chưa chấm» / «chờ máy», không nhắc; ai vẫn chấm thì là làm ngày nghỉ.
        DECLARE @HeSoNgay DECIMAL(4, 2), @TenNgayNghi NVARCHAR(200);
        SELECT @HeSoNgay = HeSo, @TenNgayNghi = TenNghi FROM dbo.fn_CC_CongTy_LichNgay(@Ngay);
        IF @HeSoNgay = 0 UPDATE @Ds SET TrangThai = 'NGAYNGHI' WHERE TrangThai IN ('CHUA', 'CHOMAY');

        -- nơi chấm
        UPDATE @Ds SET Noi = CASE WHEN DuAn IS NOT NULL THEN 'DA'
                                  WHEN GioVaoS IS NULL THEN NULL
                                  WHEN GhiChu LIKE N'%làm từ xa%' OR TrangThai = 'WFH' THEN 'WFH'
                                  WHEN GhiChu LIKE N'%công tác%' THEN 'CT'
                                  WHEN HienTruong IS NOT NULL OR GhiChu LIKE N'%hiện trường%' THEN 'HT'
                                  WHEN CcId IS NOT NULL AND LatV IS NULL AND ISNULL(TaiHt, 0) = 0 THEN 'MAY'
                                  ELSE 'CTY' END;

        -- ca theo giờ vào thực tế: ca bắt đầu MUỘN NHẤT mà giờ bắt đầu ≤ giờ vào + 60 phút (10:50 → ca hành chính, muộn; 12:30 → ca chiều);
        -- không ca nào → ca mặc định; chưa vào → ca mặc định
        UPDATE d SET CaId = ISNULL(k.Id, @CaMd)
        FROM @Ds d OUTER APPLY (SELECT TOP 1 c.Id FROM @Ca c WHERE d.GioVaoS IS NOT NULL AND c.Bd <= DATEADD(MINUTE, 60, TRY_CONVERT(TIME, d.GioVaoS))
                                  AND TRY_CONVERT(TIME, d.GioVaoS) < '23:00'
                                ORDER BY c.Bd DESC) k;

        UPDATE d SET
            Muon = CASE WHEN d.GioVaoS IS NULL OR d.Noi IN ('CT', 'WFH', 'DA') THEN 0
                        WHEN d.MuonHn = 0 AND c.Id = @CaMd THEN 0                       -- hn-tongquan đã miễn (ngày đi / về công tác…)
                        WHEN DATEDIFF(MINUTE, c.Bd, TRY_CONVERT(TIME, d.GioVaoS)) > 15 THEN DATEDIFF(MINUTE, c.Bd, TRY_CONVERT(TIME, d.GioVaoS)) ELSE 0 END,
            VeSom = CASE WHEN d.GioRaS IS NULL OR d.Noi IN ('CT', 'DA') OR c.Kt IS NULL THEN 0
                         WHEN DATEDIFF(MINUTE, TRY_CONVERT(TIME, d.GioRaS), c.Kt) > 15 AND TRY_CONVERT(TIME, d.GioRaS) > TRY_CONVERT(TIME, d.GioVaoS) THEN DATEDIFF(MINUTE, TRY_CONVERT(TIME, d.GioRaS), c.Kt) ELSE 0 END,
            ThieuRa = CASE WHEN d.GioVaoS IS NOT NULL AND d.GioRaS IS NULL AND ISNULL(d.Noi, '') <> 'DA' AND (@Ngay < @HomNay OR @Bay > DATEADD(MINUTE, 60, c.Kt)) THEN 1 ELSE 0 END,
            GioLa = CASE WHEN d.GioVaoS IS NOT NULL AND (TRY_CONVERT(TIME, d.GioVaoS) < '05:00' OR (TRY_CONVERT(TIME, d.GioVaoS) > '21:00' AND c.Bd < '17:00')) THEN 1 ELSE 0 END
        FROM @Ds d JOIN @Ca c ON c.Id = d.CaId;

        -- khoảng cách tới điểm công ty gần nhất (chỉ lượt chấm tại công ty bằng điện thoại)
        UPDATE d SET KcV = v.Kc, BkV = v.Bk
        FROM @Ds d CROSS APPLY (SELECT TOP 1 CAST(ROUND(geography::Point(d.LatV, d.LonV, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326)), 0) AS INT) AS Kc, ISNULL(p.BanKinhM, 200) AS Bk
                                FROM dbo.HT_VITRI_MACDINH p WHERE p.Loai = 'CONGTY' AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
                                ORDER BY geography::Point(d.LatV, d.LonV, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326))) v
        WHERE d.Noi = 'CTY' AND d.LatV IS NOT NULL AND d.LatV BETWEEN -90 AND 90 AND d.LonV BETWEEN -180 AND 180;
        UPDATE d SET KcR = v.Kc
        FROM @Ds d CROSS APPLY (SELECT TOP 1 CAST(ROUND(geography::Point(d.LatR, d.LonR, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326)), 0) AS INT) AS Kc
                                FROM dbo.HT_VITRI_MACDINH p WHERE p.Loai = 'CONGTY' AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
                                ORDER BY geography::Point(d.LatR, d.LonR, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326))) v
        WHERE d.Noi = 'CTY' AND d.LatR IS NOT NULL AND d.LatR BETWEEN -90 AND 90 AND d.LonR BETWEEN -180 AND 180;

        UPDATE d SET
            NgoaiBk = CASE WHEN d.KcV > d.BkV + ISNULL(sv.Acc, 0) OR d.KcR > d.BkV + ISNULL(sr.Acc, 0) THEN 1 ELSE 0 END,
            KhongAnh = CASE WHEN d.CcId IS NOT NULL AND d.LatV IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = d.CcId) THEN 1 ELSE 0 END,
            MayAnh = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.MayAnh = 1) THEN 1 ELSE 0 END
        FROM @Ds d
        OUTER APPLY (SELECT MAX(CASE WHEN s.DoChinhXacM < 100 THEN s.DoChinhXacM END) AS Acc FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.Loai = 'VAO') sv
        OUTER APPLY (SELECT MAX(CASE WHEN s.DoChinhXacM < 100 THEN s.DoChinhXacM END) AS Acc FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.Loai = 'RA') sr;

        DECLARE @BoSung INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@G, '$.SoBoSungCho')), 0);
        DECLARE @CaMdBd TIME = (SELECT Bd FROM @Ca WHERE Id = @CaMd), @CaMdKt TIME = (SELECT Kt FROM @Ca WHERE Id = @CaMd);

        /* ---------- ctytd-congkhai: bảng công khai (mọi nhân viên) ---------- */
        IF @iLenh = 'ctytd-congkhai'
        BEGIN
            SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.ChuNhat')), 0) AS ChuNhat, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi,
                    CONVERT(VARCHAR(5), @CaMdBd, 108) AS CaBd, CONVERT(VARCHAR(5), @CaMdKt, 108) AS CaKt,
                    CASE WHEN @Ngay = @HomNay AND @HeSoNgay > 0 AND CAST(GETDATE() AS TIME) >= DATEADD(MINUTE, 15, ISNULL(@CaMdBd, '08:00')) THEN 1 ELSE 0 END AS QuaGioVao, @DaNhapMay AS DaNhapMay, CONVERT(VARCHAR(16), @MayCuoi, 120) AS MayCuoi,
                    JSON_QUERY((SELECT TrangThai, GioVaoS AS GioVao, GioRaS AS GioRa, Muon, ThieuRa, CASE WHEN Noi = 'MAY' THEN 'CTY' ELSE Noi END AS Noi, DuAn
                                FROM @Ds WHERE TkId = @TkToi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Toi,
                    JSON_QUERY((SELECT COUNT(*) AS Tong,
                                       SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham,
                                       SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                                       SUM(CASE WHEN TrangThai = 'CHOMAY' THEN 1 ELSE 0 END) AS ChoMay,
                                       SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                                       SUM(CASE WHEN TrangThai IN ('NGHI', 'XINNGHI') THEN 1 ELSE 0 END) AS Nghi,
                                       SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 1 ELSE 0 END) AS NgoaiVP,
                                       SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa
                                FROM @Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS The,
                    JSON_QUERY(ISNULL((SELECT d.HoTen, ISNULL(d.PhongBan, N'Chưa có phòng ban') AS PhongBan, d.TrangThai, d.GioVaoS AS GioVao, d.GioRaS AS GioRa,
                                              d.Muon, d.VeSom, d.ThieuRa, CASE WHEN d.Noi = 'MAY' THEN 'CTY' ELSE d.Noi END AS Noi, d.DuAn,
                                              CASE WHEN d.TkId = @TkToi THEN 1 ELSE 0 END AS LaToi
                                       FROM @Ds d ORDER BY CASE d.TrangThai WHEN 'CHUA' THEN 0 ELSE 1 END, d.PhongBan, d.HoTen FOR JSON PATH), N'[]')) AS Ds
                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---------- Đợt 3: ctytd-chotngay (nội bộ, «he-thong:nhac») — lưu kết quả MỘT NGÀY (toàn công ty, cùng quy tắc màn «Hôm nay») vào CC_CONGTY_NGAY
           để tổng hợp theo kỳ nhanh. Không trả bảng kết quả (được gọi lồng bằng EXEC). */
        IF @iLenh = 'ctytd-chotngay'
        BEGIN
            BEGIN TRAN;
            DELETE dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay;
            INSERT dbo.CC_CONGTY_NGAY (Ngay, TaiKhoanId, NsId, HoTen, PhongBan, TrangThai, GioVao, GioRa, Muon, VeSom, ThieuRa, Noi, DuAn, HeSoNgay, NgayTinh)
            SELECT @Ngay, TkId, NsId, HoTen, ISNULL(PhongBan, N'Chưa có phòng ban'), TrangThai, GioVaoS, GioRaS, ISNULL(Muon, 0), ISNULL(VeSom, 0), ISNULL(ThieuRa, 0), Noi, DuAn,
                   @HeSoNgay, GETDATE()
            FROM @Ds;
            COMMIT;
            RETURN;
        END

        /* ---------- ctytd-nhactudong: job 30 phút (NhacVanHanh) — CẢNH BÁO ai chưa chấm / quên giờ ra, mỗi người tối đa 1 lần / loại / ngày ----------
           Chưa chấm: từ giờ vào ca mặc định + 30 phút đến hết ca, trừ Chủ nhật, nghỉ phép / làm từ xa / công tác / đã chấm dự án (đã loại ở trên).
           Khoá «NHACCC|ngày» trùng khoá nút «Nhắc» của quản lý (hn-nhac) → không nhắc trùng. Quên giờ ra: sau hết ca + 60 phút, trước 23:00, khoá «NHACRA|ngày». */
        IF @iLenh = 'ctytd-nhactudong'
        BEGIN
            DECLARE @SoNhac INT = 0, @SoRa INT = 0, @KhoaCc NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23), @KhoaRa NVARCHAR(40) = N'NHACRA|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @CfN NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_NHAC_TUDONG');   -- bật / tắt từng loại nhắc
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.ChuNhat')), 0) = 0 AND @HeSoNgay > 0   -- Đợt 3: cả Thứ 7 / ngày lễ theo lịch
            BEGIN
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatChuaCham')), 1) = 1 AND @Bay >= DATEADD(MINUTE, 30, ISNULL(@CaMdBd, '08:00')) AND @Bay < ISNULL(@CaMdKt, '17:15')
                BEGIN
                    DECLARE @NdCc NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công hôm nay (ca bắt đầu ' + CONVERT(VARCHAR(5), ISNULL(@CaMdBd, '08:00'), 108)
                                                             + N'). Mở «Chấm công tại hiện trường» trên điện thoại để chấm (công ty, làm từ xa, công tác hoặc dự án). Nghỉ / làm ca khác thì gửi đơn để không bị tính thiếu công.',
                                                          Kieu = 'MOTLAN', Khoa = @KhoaCc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.TkId, 'NHAC', N'Chưa chấm công hôm nay', @NdCc, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM @Ds d WHERE d.TrangThai = 'CHUA'
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = d.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaCc + N'%');
                    SET @SoNhac = @@ROWCOUNT;
                END
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatThieuRa')), 1) = 1 AND @Bay < '23:00'
                BEGIN
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.TkId, 'NHAC', N'Chưa chấm giờ ra hôm nay',
                           (SELECT Nd = N'Bạn đã chấm vào lúc ' + d.GioVaoS + N' nhưng chưa chấm giờ ra. Chấm ra ngay trên điện thoại; đã về mà quên thì gửi «Bổ sung công» ở Trang chủ › Công của tôi.',
                                   Kieu = 'MOTLAN', Khoa = @KhoaRa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM @Ds d WHERE d.ThieuRa = 1
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = d.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaRa + N'%');
                    SET @SoRa = @@ROWCOUNT;
                END
            END
            SELECT (SELECT @SoNhac AS ChuaCham, @SoRa AS ThieuRa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- ctytd-tongquan: quyền sửa giờ theo dòng (Đợt 2) — ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; còn lại → cấp dưới (không tự sửa của mình)
        DECLARE @SuaTatCa BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkToi AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);

        -- «Vừa xảy ra»: 10 lượt vào / ra mới nhất trong phạm vi (ngày đang xem)
        -- Đợt 4: máy chấm công — lượt chưa gắn người (35 ngày), đã đồng bộ nhật ký chưa; chỉ người sửa được chấm công cả công ty thấy / thao tác
        DECLARE @MayQuyen BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @MayChuaGan INT = CASE WHEN @MayQuyen = 1 THEN (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN' AND ThoiGian >= DATEADD(DAY, -35, @HomNay)) ELSE 0 END;
        DECLARE @MayDaDongBo BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM WHERE Nguon = 'NHATKY') THEN 1 ELSE 0 END;
        DECLARE @Vxr NVARCHAR(MAX) = (
            SELECT TOP 10 CAST(e.TkId AS VARCHAR(36)) AS TkId, CAST(e.CcId AS VARCHAR(36)) AS CcId, e.Loai, CONVERT(VARCHAR(5), e.Gio, 108) AS Gio, e.Noi,
                   CASE WHEN e.Loai = 'VAO' THEN d.KcV ELSE d.KcR END AS KhoangCachM, d.BkV AS BanKinhM,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = e.CcId AND a.Loai = CASE WHEN e.Loai = 'VAO' THEN 1 ELSE 2 END) THEN 1 ELSE 0 END AS CoAnh,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = e.TkId AND s.Ngay = @Ngay AND s.Loai = e.Loai AND s.MayAnh = 1) THEN 1 ELSE 0 END AS MayAnh
            FROM (SELECT d.TkId, d.CcId, 'VAO' AS Loai, c.GioVao AS Gio, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioVao IS NOT NULL
                  UNION ALL
                  SELECT d.TkId, d.CcId, 'RA', c.GioRa, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioRa IS NOT NULL) e
            JOIN @Ds d ON d.TkId = e.TkId
            ORDER BY e.Gio DESC FOR JSON PATH);

        SELECT (SELECT
            JSON_QUERY(@G) AS Goc,
            JSON_QUERY((SELECT
                SUM(CASE WHEN TrangThai IN ('VAO', 'DU') AND Noi IN ('CTY', 'MAY') THEN 1 ELSE 0 END) AS HienDien,
                SUM(CASE WHEN TrangThai = 'CHUA' OR Muon > 0 OR VeSom > 0 OR ThieuRa = 1 THEN 1 ELSE 0 END) AS BatThuong,
                SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 1 ELSE 0 END) AS NgoaiVanPhong,
                SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) + @BoSung AS ChoDuyet,
                SUM(CASE WHEN NgoaiBk = 1 OR KhongAnh = 1 OR MayAnh = 1 OR GioLa = 1 THEN 1 ELSE 0 END) AS SaiLech,
                SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham, SUM(CASE WHEN TrangThai = 'CHOMAY' THEN 1 ELSE 0 END) AS ChoMay, SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                SUM(CASE WHEN VeSom > 0 THEN 1 ELSE 0 END) AS VeSom, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa
              FROM @Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS The,
            JSON_QUERY(ISNULL((SELECT CAST(d.TkId AS VARCHAR(36)) AS TkId, CAST(d.CcId AS VARCHAR(36)) AS CcId, d.Noi, c.KyHieu AS Ca, c.Ten AS TenCa,
                                      CONVERT(VARCHAR(5), c.Bd, 108) AS CaBd, CONVERT(VARCHAR(5), c.Kt, 108) AS CaKt,
                                      d.Muon, d.VeSom, d.ThieuRa, d.KcV AS KhoangCachVao, d.KcR AS KhoangCachRa, d.BkV AS BanKinhM,
                                      d.NgoaiBk AS NgoaiBanKinh, d.KhongAnh, d.MayAnh, d.GioLa, d.TrangThai, d.DuAn, d.GioVaoS AS GioVao, d.GioRaS AS GioRa,
                                      CASE WHEN (@SuaTatCa = 1 OR d.TkId IN (SELECT Id FROM @Cap)) AND (d.TkId <> @TkToi OR dbo.fn_HT_LaCeo(@u) = 1) THEN 1 ELSE 0 END AS CoSua,
                                      (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = d.TkId AND g.Ngay = @Ngay) AS DaSua
                               FROM @Ds d LEFT JOIN @Ca c ON c.Id = d.CaId FOR JSON PATH), N'[]')) AS Them,
            JSON_QUERY(ISNULL(@Vxr, N'[]')) AS VuaXayRa,
            JSON_QUERY(ISNULL((SELECT KyHieu, Ten, CONVERT(VARCHAR(5), Bd, 108) AS Bd, CONVERT(VARCHAR(5), Kt, 108) AS Kt FROM @Ca ORDER BY Bd FOR JSON PATH), N'[]')) AS Cas,
            CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'CONGTY' AND LAT IS NOT NULL) THEN 1 ELSE 0 END AS CoViTriCongTy, @DaNhapMay AS DaNhapMay, CONVERT(VARCHAR(16), @MayCuoi, 120) AS MayCuoi, @MayQuyen AS MayQuyen, @MayChuaGan AS MayChuaGan, @MayDaDongBo AS MayDaDongBo, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- Đợt 2 (10/12): SỬA GIỜ VÀO / RA tại dòng — lý do bắt buộc, lưu bản cũ (CC_CONGTY_SUAGIO + CHAMCONG_LICHSU), phục hồi theo lần ----------
       Quyền: ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp);
       không tự sửa giờ của mình (dùng đơn bổ sung công). Tháng đã chốt chi trả (fn_HR_LUONG_KhoaChiTra) → chỉ ceo, đánh dấu SauChi.
       Ngày tương lai không sửa. Báo chuông cho người được sửa. */
    IF @iLenh IN ('ctytd-suagio', 'ctytd-lichsu', 'ctytd-phuchoi', 'ctytd-anh')   -- Đợt 4: + ctytd-anh (ảnh lúc chấm, quyền như xem lịch sử)
    BEGIN
        DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkMe IS NULL THROW 51820, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @LaCeoS BIT = dbo.fn_HT_LaCeo(@u);
        DECLARE @SuaAll BIT = CASE WHEN @LaCeoS = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @CapS TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @CapS SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);

        DECLARE @SgId UNIQUEIDENTIFIER, @TkS UNIQUEIDENTIFIER, @NgS DATE, @VaoMoi DATETIME, @RaMoi DATETIME, @LyS NVARCHAR(500), @LoaiS VARCHAR(10) = 'SUA', @TuLan UNIQUEIDENTIFIER;
        IF @iLenh = 'ctytd-phuchoi'
        BEGIN
            SET @SgId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
            SELECT @TkS = TaiKhoanId, @NgS = Ngay, @VaoMoi = GioVaoCu, @RaMoi = GioRaCu, @TuLan = Id FROM dbo.CC_CONGTY_SUAGIO WHERE Id = @SgId;
            IF @TkS IS NULL THROW 51821, N'Không tìm thấy lần sửa cần phục hồi.', 1;
            SELECT @LoaiS = 'PHUCHOI', @LyS = LEFT(N'Phục hồi về trước lần sửa ' + (SELECT CONVERT(VARCHAR(16), NgaySua, 120) + N' (' + NguoiSua + N')' FROM dbo.CC_CONGTY_SUAGIO WHERE Id = @SgId)
                                                  + ISNULL(N': ' + NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), N''), 500);
        END
        ELSE IF @iLenh = 'ctytd-anh'
        BEGIN
            DECLARE @CcA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CcId'));
            SELECT @TkS = NhanVienId, @NgS = CAST(NgayThang AS DATE) FROM dbo.CHAMCONG WHERE Id = @CcA AND ISNULL(IsDeleted, 0) = 0;
            IF @TkS IS NULL THROW 51827, N'Không tìm thấy lượt chấm công.', 1;
        END
        ELSE
        BEGIN
            SET @TkS = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
            SET @NgS = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay'));
            IF @TkS IS NULL OR @NgS IS NULL THROW 51822, N'Thiếu người hoặc ngày.', 1;
        END
        IF NOT (@SuaAll = 1 OR @TkS IN (SELECT Id FROM @CapS) OR (@iLenh IN ('ctytd-lichsu', 'ctytd-anh') AND (@TkS = @TkMe OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1)))
            THROW 51823, N'Bạn chỉ sửa / xem lịch sử giờ chấm công của người mình quản lý.', 1;

        IF @iLenh = 'ctytd-lichsu'
        BEGIN
            SELECT ISNULL((SELECT CAST(g.Id AS VARCHAR(36)) AS Id, g.Loai, CONVERT(VARCHAR(5), g.GioVaoCu, 108) AS VaoCu, CONVERT(VARCHAR(5), g.GioRaCu, 108) AS RaCu,
                                  CONVERT(VARCHAR(5), g.GioVaoMoi, 108) AS VaoMoi, CONVERT(VARCHAR(5), g.GioRaMoi, 108) AS RaMoi, g.LyDo, g.SauChi, g.NguoiSua,
                                  CONVERT(VARCHAR(16), g.NgaySua, 120) AS NgaySua,
                                  CASE WHEN g.Loai <> 'PHUCHOI' AND (@SuaAll = 1 OR g.TaiKhoanId IN (SELECT Id FROM @CapS)) AND (g.TaiKhoanId <> @TkMe OR @LaCeoS = 1) THEN 1 ELSE 0 END AS CoPhucHoi
                           FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = @TkS AND g.Ngay = @NgS ORDER BY g.NgaySua DESC FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        -- Đợt 4 (10/12): ảnh lúc chấm vào / ra (CHAMCONG_DINHKEM, đường dẫn tệp BE «Files/…») — mở bằng trình xem tệp chung
        IF @iLenh = 'ctytd-anh'
        BEGIN
            SELECT ISNULL((SELECT CASE a.Loai WHEN 1 THEN 'VAO' WHEN 2 THEN 'RA' ELSE 'KHAC' END AS Loai, REPLACE(a.URL, '\', '/') AS Url, a.TenTapTin AS Ten, a.MoRong
                           FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = @CcA ORDER BY a.Loai FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @TkS = @TkMe AND @LaCeoS = 0 THROW 51824, N'Không tự sửa giờ chấm công của mình — gửi «Bổ sung công» để người quản lý duyệt.', 1;
        IF @NgS > @HomNay THROW 51825, N'Không sửa giờ cho ngày chưa tới.', 1;
        DECLARE @SauChi BIT = dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgS), MONTH(@NgS));
        IF @SauChi = 1 AND @LaCeoS = 0 THROW 51826, N'Tháng này đã chốt chi trả lương — chỉ CEO được sửa giờ chấm công (có lý do, lưu lịch sử).', 1;

        IF @iLenh = 'ctytd-suagio'
        BEGIN
            DECLARE @Vs VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GioVao'))), ''), @Rs VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GioRa'))), '');
            IF (@Vs IS NOT NULL AND TRY_CONVERT(TIME, @Vs) IS NULL) OR (@Rs IS NOT NULL AND TRY_CONVERT(TIME, @Rs) IS NULL) THROW 51827, N'Giờ không hợp lệ (dạng 08:05).', 1;
            IF @Vs IS NULL THROW 51828, N'Cần có giờ vào.', 1;
            SET @VaoMoi = CAST(@NgS AS DATETIME) + CAST(TRY_CONVERT(TIME, @Vs) AS DATETIME);
            SET @RaMoi = CASE WHEN @Rs IS NOT NULL THEN CAST(@NgS AS DATETIME) + CAST(TRY_CONVERT(TIME, @Rs) AS DATETIME) END;
            IF @RaMoi IS NOT NULL AND @RaMoi <= @VaoMoi THROW 51829, N'Giờ ra phải sau giờ vào.', 1;
            IF @NgS = @HomNay AND (@VaoMoi > DATEADD(MINUTE, 5, GETDATE()) OR @RaMoi > DATEADD(MINUTE, 5, GETDATE())) THROW 51830, N'Không đặt giờ sau thời điểm hiện tại.', 1;
            SET @LyS = LEFT(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), 500);
            IF LEN(ISNULL(@LyS, N'')) < 5 THROW 51831, N'Ghi lý do sửa (ít nhất 5 ký tự).', 1;
        END

        DECLARE @CcS UNIQUEIDENTIFIER, @VaoCu DATETIME, @RaCu DATETIME, @CaS UNIQUEIDENTIFIER, @MoiTao BIT = 0;
        SELECT TOP 1 @CcS = Id, @VaoCu = GioVao, @RaCu = GioRa FROM dbo.CHAMCONG WHERE NhanVienId = @TkS AND CAST(NgayThang AS DATE) = @NgS AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
        IF @iLenh = 'ctytd-suagio' AND @CcS IS NOT NULL AND ISNULL(@VaoCu, 0) = ISNULL(@VaoMoi, 0) AND ISNULL(@RaCu, 0) = ISNULL(@RaMoi, 0) THROW 51832, N'Giờ không thay đổi.', 1;
        SELECT TOP 1 @CaS = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;

        SET XACT_ABORT ON;
        BEGIN TRAN;
        IF @CcS IS NOT NULL
        BEGIN
            INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
            SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @CcS;
            IF @VaoMoi IS NULL   -- phục hồi về «chưa có dòng chấm công» (lần sửa đã tạo dòng mới) → xoá mềm
                UPDATE dbo.CHAMCONG SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50) WHERE Id = @CcS;
            ELSE
                UPDATE dbo.CHAMCONG SET GioVao = @VaoMoi, GioRa = @RaMoi, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50),
                       GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @LoaiS = 'PHUCHOI' THEN N'Phục hồi giờ (' ELSE N'Sửa giờ (' END + @u + N'): ' + @LyS, 1000)
                WHERE Id = @CcS;
        END
        ELSE
        BEGIN
            IF @VaoMoi IS NULL THROW 51833, N'Không có dòng chấm công để phục hồi.', 1;
            SELECT @CcS = NEWID(), @MoiTao = 1;
            INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
            VALUES (@CcS, @TkS, CAST(@NgS AS DATETIME), @CaS, @VaoMoi, @RaMoi, LEFT(N'Sửa giờ (' + @u + N'): ' + @LyS, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
        END
        DECLARE @MoiId UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CC_CONGTY_SUAGIO (Id, TaiKhoanId, Ngay, ChamCongId, Loai, GioVaoCu, GioRaCu, GioVaoMoi, GioRaMoi, LyDo, SauChi, NguoiSua, TuLanId)
        VALUES (@MoiId, @TkS, @NgS, @CcS, CASE WHEN @MoiTao = 1 THEN 'TAO' ELSE @LoaiS END, CASE WHEN @MoiTao = 1 THEN NULL ELSE @VaoCu END, CASE WHEN @MoiTao = 1 THEN NULL ELSE @RaCu END,
                @VaoMoi, @RaMoi, @LyS, @SauChi, LEFT(@u, 100), @TuLan);
        DECLARE @NdS NVARCHAR(MAX) = (SELECT Nd = N'Giờ chấm công ngày ' + CONVERT(VARCHAR(10), @NgS, 103) + N' đã được ' + @u + CASE WHEN @LoaiS = 'PHUCHOI' THEN N' phục hồi' ELSE N' sửa' END
                                                 + N': vào ' + ISNULL(CONVERT(VARCHAR(5), @VaoMoi, 108), N'—') + N', ra ' + ISNULL(CONVERT(VARCHAR(5), @RaMoi, 108), N'—') + N'. Lý do: ' + @LyS,
                                             Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @TkS, 'NHAC', N'Giờ chấm công đã được sửa', @NdS, N'/Home/Index?tab=congtoi', 'info', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
        COMMIT;
        SELECT (SELECT CAST(@MoiId AS VARCHAR(36)) AS Id, CAST(@CcS AS VARCHAR(36)) AS CcId, CONVERT(VARCHAR(5), @VaoMoi, 108) AS GioVao, CONVERT(VARCHAR(5), @RaMoi, 108) AS GioRa, @SauChi AS SauChi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51800, N'Lệnh không hợp lệ.', 1;
END
GO
/* 04/12: BÁO NGƯỜI QUẢN LÝ TRỰC TIẾP (trưởng phòng — TAIKHOAN.NguoiQuanLyId; chưa khai báo thì ceo) khi nhân viên công ty chấm công
   (Chấm công bằng điện thoại: TH1 công ty / TH2 hiện trường dự án; hoặc quét mã chung dự án). Nhắc việc hiện 1 lần (MOTLAN), mỗi lượt chấm 1 tin. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkNv UNIQUEIDENTIFIER, @TieuDe NVARCHAR(300), @NoiDung NVARCHAR(600), @Url NVARCHAR(400), @Nguoi NVARCHAR(100) = NULL, @MucDo VARCHAR(10) = 'info', @DuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        -- 10/12 Đợt 4: chấm tại công ty → mở Trang chủ › tab Chấm công «Hôm nay» (theo dõi + sai lệch + ảnh), không mở danh sách Quản lý chấm công
        IF @DuAnId IS NULL AND @Url = N'/QuanLyChamCong/Index' SET @Url = N'/Home/Index?tab=chamcong';
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        DECLARE @Ql UNIQUEIDENTIFIER = (SELECT TOP 1 q.Id FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1 WHERE a.Id = @TkNv);
        IF @Ql IS NOT NULL AND @Ql <> @TkNv INSERT @Den VALUES (@Ql);
        -- tại hiện trường dự án: + NGƯỜI QUẢN LÝ DỰ ÁN (chủ trì dự án, người được CEO phân công quản lý chấm công dự án có tài khoản)
        IF @DuAnId IS NOT NULL
        BEGIN
            INSERT @Den SELECT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.NguoiChuTriId IS NOT NULL AND d.NguoiChuTriId <> @TkNv AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = d.NguoiChuTriId);
            INSERT @Den SELECT DISTINCT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
            WHERE q.TrangThai = 1 AND q.DuAnId = @DuAnId AND a.Id <> @TkNv AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = a.Id);
        END
        IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0 AND Id <> @TkNv;
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = @NoiDung, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC', LEFT(@TieuDe, 300), @Nd, @Url, @MucDo, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamcong'), GETDATE() FROM @Den;
    END TRY
    BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lần chấm công
END
GO
CREATE OR ALTER PROC [dbo].[sp_LienThongMayChamCong_CheckInOut]
	@iMaNhanSu						NVARCHAR(MAX) = '',
	@iThoiGianChamCong				DATETIME = NULL,
	@oStatus						BIT OUTPUT,
	@CaLamViecId					UNIQUEIDENTIFIER = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26',
	@oMessage						NVARCHAR(MAX) OUTPUT
AS
BEGIN
	/* Lê Việt Thắng 04-09-2025 / 24-09-2025: CHẤM CÔNG VÀO/RA từ máy chấm công (BE api/LienThongMayChamCong/check-in).
	   10/12/2026 (chấm công công ty Đợt 4 — chủ dự án «chức năng gọi dữ liệu từ máy chấm công thì đồng bộ luôn, tránh chấm thiếu»):
	   chuyển sang dbo.sp_CC_May_GhiLuot — lưu lượt gốc, không còn ghi dòng chấm công KHÔNG NGƯỜI khi mã không khớp MaNV (PROD trước đó 342 dòng),
	   tìm cả mã nhân sự hồ sơ / mã gán tay, giờ vào = sớm nhất, giờ ra = muộn nhất. Giữ nguyên tham số + không trả tập kết quả (BE không đổi). */
	SET NOCOUNT ON;
	SET @oStatus = 1; SET @oMessage = N'';
	BEGIN TRY
		DECLARE @Kq VARCHAR(10);
		EXEC dbo.sp_CC_May_GhiLuot @MaMay = @iMaNhanSu, @ThoiGian = @iThoiGianChamCong, @Nguon = 'MAY', @CaLamViecId = @CaLamViecId, @oKetQua = @Kq OUTPUT;
		IF @Kq = 'CHUAGAN' SET @oMessage = N'Mã chấm công chưa gắn tài khoản — đã lưu lượt chấm, chờ gán mã.';
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0 ROLLBACK;
		SET @oStatus = 0;
		SET @oMessage = ERROR_MESSAGE();
	END CATCH
END
GO

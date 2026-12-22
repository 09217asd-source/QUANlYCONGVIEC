/* =====================================================================================================================
   13/12/2026 — «ĐĂNG KÝ LÀM THÊM NGOÀI GIỜ» (Chấm công – Thu nhập; hình «Nhập giờ công OT (Làm thêm giờ)»)
   ĐÃ CHẠY DEV 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD»), md5 DEV = PROD (05295ACE / A6A2C02B), 71 TK có Xem
   Idempotent (CREATE TABLE IF NOT EXISTS / CREATE OR ALTER). Không ALTER bảng EF.

   KẾ THỪA LUỒNG SẴN CÓ (không làm luồng lương song song):
     · Sổ lương / bảng tăng ca / điểm tích luỹ / báo cáo «Tăng ca & nghỉ bù» / màn /Luong/GioOT đều lấy giờ OT từ
       DUAN_QUANLYCONGVIEC_CHITIET.IsOT = 1 của việc đã hoàn thành (TrangThaiId = 6) — sp_ThongKe_SoGioCongNhanVien, fn_CC_OT_TrangThai,
       fn_CC_OT_CongViec, sp_HR_OT_DanhSach.
     · Đăng ký chỉ là BƯỚC TRƯỚC (kế hoạch + kết quả cần đạt + 2 cấp duyệt) lưu ở bảng phụ HR_OT_DANGKY. Khi TRƯỞNG PHÒNG PHÊ DUYỆT,
       sp_HR_OT_DANGKY_GhiNhan tạo đúng 1 công việc đã hoàn thành trong dự án (người thực hiện = người đăng ký, người kiểm tra = người duyệt,
       CongViecLienQuanId = việc liên quan nếu chọn, GhiChu «[OT-DK:<Id>]») + 1 việc con IsOT = 1 đã duyệt, SoGioCong = SỐ GIỜ PHÊ DUYỆT,
       NgayHoanThanh = ngày làm thêm → Sổ lương / GioOT / tích luỹ tự thấy, không sửa thủ tục lương nào.
       Không gắn làm việc con của việc liên quan (tránh làm mất «cấp lá» KPI). Huỷ duyệt / điều chỉnh giờ: xoá mềm / sửa đúng 2 dòng đó.
     · Tháng lương đã chi (fn_HR_LUONG_KhoaChiTraDV) → khoá mọi thao tác ghi của tháng đó.
     · Thông báo qua kênh nhắc chung sp_HT_Nhac_Gui (chuông, chống trùng theo Khoa), nguồn «otdk».

   QUYỀN: chức năng SYS_MENU «chamcongnhanvien_dangkyotcontroller» (URL /ChamCongNhanVien/DangKyOT), cấp sẵn Xem + Thêm cho vai trò nền
   «Cá nhân (tối giản)» (NHOMQUYEN_MACDINH → mọi tài khoản công ty trừ admin). Admin bật / tắt ở /VaiTro.
     · Xem (1) + Thêm (2): đăng ký / sửa / huỷ của mình (hoặc của cấp dưới khi là quản lý).
     · Phạm vi xem / duyệt theo dữ liệu sẵn có: cấp dưới (fn_DG_CapDuoi — TAIKHOAN.NguoiQuanLyId + TAIKHOAN_NGUOIQUANLY, ≤ 6 cấp),
       lãnh đạo phòng (fn_HR_LaLanhDao theo chức vụ, cùng phòng ban hồ sơ).
       Bước 2 «Xác nhận kết quả»: quản lý (mọi cấp) hoặc lãnh đạo phòng. Bước 3 «Phê duyệt»: lãnh đạo phòng, quản lý cấp ≥ 2,
       hoặc quản lý trực tiếp khi phòng không có lãnh đạo. Người vừa đủ cả hai quyền được «Xác nhận & phê duyệt» một lần.
     · Duyệt (16) trên chức năng = duyệt toàn công ty (admin phân công, vd Nhân sự). Thống kê (32) = xem toàn công ty (kế toán).
     · ceo (fn_HT_LaCeo) như Duyệt. Đơn giá / thành tiền chỉ hiện cho chính người đó, ceo, quyền Duyệt / Thống kê (lộ lương).

   ĐƠN GIÁ DỰ KIẾN (chỉ để ước chi phí; tiền OT thật vẫn do Sổ lương tính): lương giờ × hệ số.
     lương giờ = như sp_HR_TangCa_Thang_Calculate: chính thức → bảng lương tháng (LuongTinhLuong / LuongHopDong) hoặc THONGTINNHANSU.MucLuong,
     khác → mức lương cơ sở; ÷ công chuẩn tháng (sp_HR_GetSoNgayLamViecQuyDinh) ÷ 8.
     hệ số: ngày làm việc 1,5 · ngày nghỉ tuần 2 · ngày lễ 3 (fn_CC_CongTy_LichNgay) — sửa ở HT_CAUHINH_CHUNG «OT_DANGKY»
     {"HeSoThuong":1.5,"HeSoNghi":2,"HeSoLe":3,"DonGiaNhom":{"NS04":25000}} (DonGiaNhom = lương giờ cố định theo nhóm NS, thay công thức).

   Lệnh sp_HR_OT_DANGKY @iLenh: ds · chon · luu · huy · xn · duyet · huyduyet · dcgio · ls. Lỗi 52401–52449.
   PHỤC HỒI: cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.HR_OT_DANGKY', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_OT_DANGKY (
        Id                 UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_OT_DANGKY PRIMARY KEY CONSTRAINT DF_HR_OT_DANGKY_Id DEFAULT NEWID(),
        TaiKhoanId         UNIQUEIDENTIFIER NOT NULL,          -- người làm thêm (TAIKHOAN.Id)
        NhanSuId           UNIQUEIDENTIFIER NULL,
        DonViId            UNIQUEIDENTIFIER NULL,
        Ngay               DATE NOT NULL,                      -- ngày làm thêm
        TuGio              TIME(0) NULL,
        DenGio             TIME(0) NULL,
        DuAnId             UNIQUEIDENTIFIER NOT NULL,
        CongViecLienQuanId UNIQUEIDENTIFIER NULL,              -- việc liên quan (tuỳ chọn)
        NoiDung            NVARCHAR(500) NOT NULL,
        KetQuaCanDat       NVARCHAR(1000) NULL,
        DVT                NVARCHAR(50) NULL,
        KhoiLuong          DECIMAL(12, 2) NULL,
        SoGioDK            DECIMAL(5, 2) NOT NULL,
        KetQuaThucHien     NVARCHAR(1000) NULL,                -- người làm tự báo kết quả (trước khi xác nhận)
        Nhom               VARCHAR(5) NULL,
        HeSo               DECIMAL(4, 2) NULL,
        LuongGio           DECIMAL(18, 0) NULL,
        DonGia             DECIMAL(18, 0) NULL,                -- = LuongGio × HeSo (dự kiến)
        TrangThai          VARCHAR(12) NOT NULL CONSTRAINT DF_HR_OT_DANGKY_TT DEFAULT 'CHO_XN',   -- CHO_XN · CHO_DUYET · DA_DUYET · KHONG_DUYET · HUY
        DatKetQua          TINYINT NULL,                       -- 1 đạt · 2 đạt một phần · 0 không đạt
        KetQuaXacNhan      NVARCHAR(1000) NULL,
        SoGioXN            DECIMAL(5, 2) NULL,
        NguoiXacNhanId     UNIQUEIDENTIFIER NULL,
        XacNhanLuc         DATETIME NULL,
        SoGioDuyet         DECIMAL(5, 2) NULL,
        NguoiDuyetId       UNIQUEIDENTIFIER NULL,
        DuyetLuc           DATETIME NULL,
        LyDo               NVARCHAR(500) NULL,                 -- lý do không xác nhận / không phê duyệt / huỷ
        CongViecOTId       UNIQUEIDENTIFIER NULL,              -- công việc ghi nhận (DUAN_QUANLYCONGVIEC) khi đã phê duyệt
        ChiTietOTId        UNIQUEIDENTIFIER NULL,              -- việc con IsOT = 1
        NguoiTaoId         UNIQUEIDENTIFIER NULL,
        NgayTao            DATETIME NOT NULL CONSTRAINT DF_HR_OT_DANGKY_NT DEFAULT GETDATE(),
        NguoiSuaId         UNIQUEIDENTIFIER NULL,
        NgaySua            DATETIME NULL,
        CONSTRAINT CK_HR_OT_DANGKY_TT CHECK (TrangThai IN ('CHO_XN', 'CHO_DUYET', 'DA_DUYET', 'KHONG_DUYET', 'HUY')),
        CONSTRAINT CK_HR_OT_DANGKY_GIO CHECK (SoGioDK > 0 AND SoGioDK <= 16)
    );
    CREATE INDEX IX_HR_OT_DANGKY_Ngay ON dbo.HR_OT_DANGKY (Ngay, TaiKhoanId) INCLUDE (TrangThai, DuAnId, SoGioDK, SoGioDuyet);
    CREATE INDEX IX_HR_OT_DANGKY_Tk ON dbo.HR_OT_DANGKY (TaiKhoanId, Ngay);
END
GO
IF OBJECT_ID('dbo.HR_OT_DANGKY_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_OT_DANGKY_LS (
        Id          BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HR_OT_DANGKY_LS PRIMARY KEY,
        DangKyId    UNIQUEIDENTIFIER NOT NULL,
        HanhDong    VARCHAR(20) NOT NULL,          -- THEM · SUA · HUY · XN · KHONG_XN · DUYET · KHONG_DUYET · HUY_DUYET · DC_GIO
        TrangThaiCu VARCHAR(12) NULL,
        TrangThaiMoi VARCHAR(12) NULL,
        SoGio       DECIMAL(5, 2) NULL,
        GhiChu      NVARCHAR(1000) NULL,
        DuLieuCu    NVARCHAR(MAX) NULL,            -- ảnh chụp dòng trước thao tác (JSON) để phục hồi
        NguoiId     UNIQUEIDENTIFIER NULL,
        Luc         DATETIME NOT NULL CONSTRAINT DF_HR_OT_DANGKY_LS_Luc DEFAULT GETDATE()
    );
    CREATE INDEX IX_HR_OT_DANGKY_LS_DK ON dbo.HR_OT_DANGKY_LS (DangKyId, Luc);
END
GO

/* ---------- Ghi nhận vào tính lương (bước 4): tạo / sửa / bỏ công việc + việc con IsOT đã duyệt ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_OT_DANGKY_GhiNhan
    @Id UNIQUEIDENTIFIER, @Nguoi VARCHAR(256), @Bo BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cv UNIQUEIDENTIFIER, @ct UNIQUEIDENTIFIER, @tk UNIQUEIDENTIFIER, @ngay DATE, @den TIME(0), @da UNIQUEIDENTIFIER, @lq UNIQUEIDENTIFIER,
            @nd NVARCHAR(500), @kq NVARCHAR(1000), @kqxn NVARCHAR(1000), @gioDk DECIMAL(5, 2), @gio DECIMAL(5, 2), @tt VARCHAR(12), @dv UNIQUEIDENTIFIER;
    SELECT @cv = CongViecOTId, @ct = ChiTietOTId, @tk = TaiKhoanId, @ngay = Ngay, @den = DenGio, @da = DuAnId, @lq = CongViecLienQuanId,
           @nd = NoiDung, @kq = KetQuaCanDat, @kqxn = KetQuaXacNhan, @gioDk = SoGioDK, @gio = SoGioDuyet, @tt = TrangThai, @dv = DonViId
    FROM dbo.HR_OT_DANGKY WHERE Id = @Id;
    IF @tk IS NULL RETURN;
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @Nguoi AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @luc DATETIME = DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00' AS TIME), ISNULL(@den, CAST('18:00' AS TIME))), CAST(@ngay AS DATETIME));
    DECLARE @uTk VARCHAR(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @tk);

    IF @Bo = 1 OR @tt <> 'DA_DUYET' OR ISNULL(@gio, 0) <= 0
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @Nguoi WHERE Id = @ct AND ISNULL(IsDeleted, 0) = 0;
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @Nguoi WHERE Id = @cv AND ISNULL(IsDeleted, 0) = 0;
        UPDATE dbo.HR_OT_DANGKY SET CongViecOTId = NULL, ChiTietOTId = NULL WHERE Id = @Id;
        RETURN;
    END

    IF @cv IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @cv AND ISNULL(IsDeleted, 0) = 0)
    BEGIN
        SET @cv = NEWID(); SET @ct = NEWID();
        INSERT dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, CongViecLienQuanId, GhiChu, NguoiThucHienId, NguoiKiemTraId, TrangThaiId,
                                       DuKienTuNgay, DuKienDenNgay, GioCongDuKien, ThucTeTuNgay, ThucTeDenNgay, IsXacNhan, NgayHoanThanh, SoGioCong,
                                       KetQuaCongViec, IsKeHoach, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DonViId)
        VALUES (@cv, LEFT(N'Làm thêm ngoài giờ: ' + @nd, 1000), @da, @lq,
                N'[OT-DK:' + CAST(@Id AS VARCHAR(36)) + N'] Ghi nhận từ Đăng ký làm thêm ngoài giờ (đã phê duyệt). Kết quả cần đạt: ' + ISNULL(@kq, N'—'),
                @tk, @me, 6, @ngay, @ngay, @gioDk, @luc, @luc, 1, @luc, @gio, LEFT(ISNULL(@kqxn, @kq), 4000), 0,
                GETDATE(), ISNULL(@uTk, @Nguoi), GETDATE(), @Nguoi, 1, 0, @dv);
        INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, IsOT, LyDoOT,
                                               NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        VALUES (@ct, LEFT(@nd, 500), @gio, @luc, @cv, 6, 1, LEFT(ISNULL(@kq, @nd), 500), GETDATE(), ISNULL(@uTk, @Nguoi), GETDATE(), @Nguoi, 1, 0);
        UPDATE dbo.HR_OT_DANGKY SET CongViecOTId = @cv, ChiTietOTId = @ct WHERE Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET SoGioCong = @gio, NgayHoanThanh = @luc, ThucTeTuNgay = @luc, ThucTeDenNgay = @luc, DuAnId = @da,
               KetQuaCongViec = LEFT(ISNULL(@kqxn, @kq), 4000), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @cv;
        IF @ct IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE Id = @ct AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET SET SoGioCong = @gio, NgayHoanThanh = @luc, TrangThaiId = 6, IsOT = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @ct;
        ELSE
        BEGIN
            SET @ct = NEWID();
            INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, IsOT, LyDoOT,
                                                   NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            VALUES (@ct, LEFT(@nd, 500), @gio, @luc, @cv, 6, 1, LEFT(ISNULL(@kq, @nd), 500), GETDATE(), ISNULL(@uTk, @Nguoi), GETDATE(), @Nguoi, 1, 0);
            UPDATE dbo.HR_OT_DANGKY SET ChiTietOTId = @ct WHERE Id = @Id;
        END
    END
END
GO

/* ---------- Thủ tục chính ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_OT_DANGKY
    @iLenh VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @MA_CN VARCHAR(100) = 'chamcongnhanvien_dangkyotcontroller';
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, '')));
    IF ISJSON(ISNULL(@iJson, '{}')) = 0 SET @iJson = '{}';
    DECLARE @me UNIQUEIDENTIFIER, @meNs UNIQUEIDENTIFIER, @mePb UNIQUEIDENTIFIER, @meCv UNIQUEIDENTIFIER;
    SELECT TOP 1 @me = t.Id, @meNs = t.NhanSuId, @mePb = COALESCE(n.PhongBanId, t.PhongBanId), @meCv = COALESCE(n.ChucVuId, t.ChucVuID)
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52401, N'Vui lòng đăng nhập.', 1;

    DECLARE @ceo BIT = dbo.fn_HT_LaCeo(@u);
    DECLARE @ma INT = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @MA_CN AND ISNULL(IsActived, 1) = 1)
                           THEN dbo.fn_HT_QuyenHieuLuc_Ma(@u, @MA_CN) ELSE 3 END;   -- chưa có dòng chức năng → Xem + Thêm (như ChanTheoDong)
    IF @ceo = 1 SET @ma = 63;
    IF @ma & 1 = 0 THROW 52402, N'Bạn chưa được phân quyền «Đăng ký làm thêm ngoài giờ». Liên hệ quản trị.', 1;
    DECLARE @toanQuyen BIT = CASE WHEN @ma & 16 = 16 THEN 1 ELSE 0 END,
            @xemHet BIT = CASE WHEN @ma & 48 > 0 THEN 1 ELSE 0 END,
            @laLd BIT = CASE WHEN @mePb IS NOT NULL AND dbo.fn_HR_LaLanhDao(@meCv) = 1 THEN 1 ELSE 0 END;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @lenh VARCHAR(20) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));

    /* phạm vi: người tôi quản lý (mọi cấp) + phòng tôi lãnh đạo */
    CREATE TABLE #P (TkId UNIQUEIDENTIFIER PRIMARY KEY, Cap INT NOT NULL, Ld BIT NOT NULL);
    INSERT #P (TkId, Cap, Ld) SELECT TaiKhoanId, Cap, 0 FROM dbo.fn_DG_CapDuoi(@me);
    IF @laLd = 1
    BEGIN
        UPDATE p SET Ld = 1 FROM #P p JOIN dbo.TAIKHOAN t ON t.Id = p.TkId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE COALESCE(n.PhongBanId, t.PhongBanId) = @mePb;
        INSERT #P (TkId, Cap, Ld)
        SELECT t.Id, 99, 1 FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> @me AND COALESCE(n.PhongBanId, t.PhongBanId) = @mePb AND NOT EXISTS (SELECT 1 FROM #P x WHERE x.TkId = t.Id);
    END

    /* ánh xạ loại NV → nhóm NS (cấu hình Tổng quan nhân sự, như sp_HR_OT_DanhSach) */
    DECLARE @map TABLE (Loai INT PRIMARY KEY, Nhom VARCHAR(5));
    DECLARE @cfgN NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'NS_NHOM_TONGQUAN');
    IF ISJSON(@cfgN) = 1
        INSERT @map (Loai, Nhom)
        SELECT DISTINCT TRY_CAST(v.value AS INT), g.[key] FROM OPENJSON(@cfgN) g CROSS APPLY OPENJSON(g.value) v
        WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM OPENJSON(@cfgN) g2 CROSS APPLY OPENJSON(g2.value) v2 WHERE TRY_CAST(v2.value AS INT) = TRY_CAST(v.value AS INT) AND g2.[key] < g.[key]);
    IF NOT EXISTS (SELECT 1 FROM @map)
        INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

    DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.Ids') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER) IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @ids WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER))
        INSERT @ids VALUES (TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER));
    DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');

    /* ===== quyền theo dòng (dùng cho ds + các lệnh ghi) ===== */
    CREATE TABLE #R (Id UNIQUEIDENTIFIER PRIMARY KEY, TkId UNIQUEIDENTIFIER, TrangThai VARCHAR(12), Ngay DATE, Khoa BIT, LaToi BIT, Cap INT NULL, Ld BIT,
                     CoLd BIT, CoSua BIT, CoHuy BIT, CoXN BIT, CoDuyet BIT, CoHuyDuyet BIT, CoDcGio BIT, XemTien BIT, NguoiDuyetId UNIQUEIDENTIFIER, NguoiXacNhanId UNIQUEIDENTIFIER,
                     NguoiTaoId UNIQUEIDENTIFIER);
    DECLARE @nam INT, @thang INT, @cheDo VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@iJson, '$.CheDo'), 'canhan'));
    IF @lenh = 'ds'
    BEGIN
        SET @nam = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(@homNay));
        SET @thang = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Thang') AS INT), MONTH(@homNay));
        IF @thang NOT BETWEEN 1 AND 12 OR @nam NOT BETWEEN 2000 AND 2100 THROW 52403, N'Tháng không hợp lệ.', 1;
        DECLARE @tkLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER),
                @nsLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NhanSuId') AS UNIQUEIDENTIFIER);   -- màn khác nhúng theo hồ sơ nhân sự
        IF @tkLoc IS NULL AND @nsLoc IS NOT NULL
            SET @tkLoc = ISNULL((SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE t.NhanSuId = @nsLoc AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY ISNULL(t.IsActived, 1) DESC),
                                (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = @nsLoc AND n.MaNhanSu IN (t.MaNV, t.UserName) WHERE ISNULL(t.IsDeleted, 0) = 0));
        IF @nsLoc IS NOT NULL AND @tkLoc IS NULL SET @tkLoc = '00000000-0000-0000-0000-000000000001';   -- hồ sơ chưa có tài khoản → rỗng
        INSERT #R (Id, TkId, TrangThai, Ngay, NguoiDuyetId, NguoiXacNhanId, NguoiTaoId)
        SELECT d.Id, d.TaiKhoanId, d.TrangThai, d.Ngay, d.NguoiDuyetId, d.NguoiXacNhanId, d.NguoiTaoId
        FROM dbo.HR_OT_DANGKY d
        WHERE d.Ngay >= DATEFROMPARTS(@nam, @thang, 1) AND d.Ngay <= EOMONTH(DATEFROMPARTS(@nam, @thang, 1))
          AND (@tkLoc IS NULL OR d.TaiKhoanId = @tkLoc)
          AND (CASE WHEN @cheDo = 'canhan' THEN CASE WHEN d.TaiKhoanId = @me OR d.NguoiTaoId = @me THEN 1 ELSE 0 END
                    WHEN @cheDo = 'ketoan' AND (@xemHet = 1 OR @ceo = 1) THEN 1
                    WHEN @xemHet = 1 OR @ceo = 1 THEN 1
                    ELSE CASE WHEN d.TaiKhoanId = @me OR EXISTS (SELECT 1 FROM #P p WHERE p.TkId = d.TaiKhoanId) THEN 1 ELSE 0 END END) = 1;
    END
    ELSE
        INSERT #R (Id, TkId, TrangThai, Ngay, NguoiDuyetId, NguoiXacNhanId, NguoiTaoId)
        SELECT d.Id, d.TaiKhoanId, d.TrangThai, d.Ngay, d.NguoiDuyetId, d.NguoiXacNhanId, d.NguoiTaoId FROM dbo.HR_OT_DANGKY d JOIN @ids i ON i.Id = d.Id;

    UPDATE r SET LaToi = CASE WHEN r.TkId = @me THEN 1 ELSE 0 END, Cap = p.Cap, Ld = ISNULL(p.Ld, 0),
                 Khoa = dbo.fn_HR_LUONG_KhoaChiTraDV(YEAR(r.Ngay), MONTH(r.Ngay), t.DonViId),
                 CoLd = CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                                          WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> r.TkId
                                            AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1) THEN 1 ELSE 0 END
    FROM #R r JOIN dbo.TAIKHOAN t ON t.Id = r.TkId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId LEFT JOIN #P p ON p.TkId = r.TkId;
    UPDATE #R SET
        CoSua = CASE WHEN Khoa = 0 AND TrangThai = 'CHO_XN' AND (LaToi = 1 OR NguoiTaoId = @me) AND @ma & 2 = 2 THEN 1 ELSE 0 END,
        CoHuy = CASE WHEN Khoa = 0 AND TrangThai IN ('CHO_XN', 'CHO_DUYET') AND (LaToi = 1 OR NguoiTaoId = @me OR @toanQuyen = 1) THEN 1 ELSE 0 END,
        CoXN = CASE WHEN Khoa = 0 AND TrangThai = 'CHO_XN' AND Ngay <= @homNay AND (LaToi = 0 OR @ceo = 1)
                         AND (@toanQuyen = 1 OR Cap IS NOT NULL) THEN 1 ELSE 0 END,
        CoDuyet = CASE WHEN Khoa = 0 AND TrangThai IN ('CHO_XN', 'CHO_DUYET') AND Ngay <= @homNay AND (LaToi = 0 OR @ceo = 1)
                         AND (@toanQuyen = 1 OR Ld = 1 OR (Cap BETWEEN 2 AND 98) OR (Cap = 1 AND CoLd = 0)) THEN 1 ELSE 0 END,
        CoHuyDuyet = CASE WHEN Khoa = 0 AND TrangThai IN ('DA_DUYET', 'KHONG_DUYET') AND (@toanQuyen = 1 OR NguoiDuyetId = @me OR (TrangThai = 'KHONG_DUYET' AND NguoiXacNhanId = @me)) THEN 1 ELSE 0 END,
        CoDcGio = CASE WHEN Khoa = 0 AND TrangThai = 'DA_DUYET' AND (@toanQuyen = 1 OR NguoiDuyetId = @me) THEN 1 ELSE 0 END,
        XemTien = CASE WHEN LaToi = 1 OR @ceo = 1 OR @xemHet = 1 THEN 1 ELSE 0 END;
    /* CHO_XN chỉ «duyệt thẳng» khi người đó cũng xác nhận được (gộp 2 bước) */
    UPDATE #R SET CoDuyet = 0 WHERE TrangThai = 'CHO_XN' AND CoXN = 0;

    /* ===== ds ===== */
    IF @lenh = 'ds'
    BEGIN
        DECLARE @nhom VARCHAR(5) = NULLIF(JSON_VALUE(@iJson, '$.Nhom'), ''), @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.PhongBanId') AS UNIQUEIDENTIFIER),
                @tt VARCHAR(12) = NULLIF(UPPER(JSON_VALUE(@iJson, '$.TrangThai')), '');
        DECLARE @tu DATE = DATEFROMPARTS(@nam, @thang, 1); DECLARE @den DATE = EOMONTH(@tu);
        SELECT d.*, r.LaToi, r.Khoa, r.CoSua, r.CoHuy, r.CoXN, r.CoDuyet, r.CoHuyDuyet, r.CoDcGio, r.XemTien,
               HoTen = COALESCE(n.HoTen, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), t.UserName), t.UserName, n.MaNhanSu,
               PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId), PhongBan = pbn.TenGoi,
               NhomHt = COALESCE(d.Nhom, m.Nhom, 'KHAC'), da.MaDuAn, da.TenDuAn, TenViecLq = lq.TenCongViec,
               NguoiXN = LTRIM(RTRIM(ISNULL(xn.HoLot, N'') + N' ' + ISNULL(xn.Ten, N''))), NguoiPD = LTRIM(RTRIM(ISNULL(pd.HoLot, N'') + N' ' + ISNULL(pd.Ten, N''))),
               QuanLy = LTRIM(RTRIM(ISNULL(ql.HoLot, N'') + N' ' + ISNULL(ql.Ten, N''))),
               OtKhac = (SELECT CAST(SUM(ISNULL(ct.SoGioCong, 0)) AS DECIMAL(7, 2)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
                         WHERE ct.IsOT = 1 AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0 AND cv.NguoiThucHienId = d.TaiKhoanId
                           AND ct.NgayHoanThanh >= d.Ngay AND ct.NgayHoanThanh < DATEADD(DAY, 1, d.Ngay) AND (d.ChiTietOTId IS NULL OR ct.Id <> d.ChiTietOTId)
                           AND NOT EXISTS (SELECT 1 FROM dbo.HR_OT_DANGKY z WHERE z.ChiTietOTId = ct.Id))
        INTO #D
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id
        JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = COALESCE(d.NhanSuId, t.NhanSuId)
        LEFT JOIN dbo.DM_PHONGBAN pbn ON pbn.Id = COALESCE(n.PhongBanId, t.PhongBanId)
        LEFT JOIN @map m ON m.Loai = n.LoaiNhanVienId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC lq ON lq.Id = d.CongViecLienQuanId
        LEFT JOIN dbo.TAIKHOAN xn ON xn.Id = d.NguoiXacNhanId
        LEFT JOIN dbo.TAIKHOAN pd ON pd.Id = d.NguoiDuyetId
        LEFT JOIN dbo.TAIKHOAN ql ON ql.Id = t.NguoiQuanLyId;

        DECLARE @dsPb NVARCHAR(MAX) = (SELECT DISTINCT Id = x.PhongBanId, Ten = x.PhongBan FROM #D x WHERE x.PhongBanId IS NOT NULL FOR JSON PATH);
        DECLARE @dsNg NVARCHAR(MAX) = (SELECT DISTINCT Id = x.TaiKhoanId, Ten = x.HoTen, x.UserName FROM #D x FOR JSON PATH);
        DELETE FROM #D WHERE (@pb IS NOT NULL AND ISNULL(PhongBanId, '00000000-0000-0000-0000-000000000000') <> @pb) OR (@nhom IS NOT NULL AND NhomHt <> @nhom)
            OR (@tt IS NULL AND TrangThai = 'HUY')
            OR (@tt = 'CHO' AND TrangThai NOT IN ('CHO_XN', 'CHO_DUYET'))
            OR (@tt = 'CHOTOI' AND CoXN = 0 AND CoDuyet = 0)
            OR (@tt IN ('CHO_XN', 'CHO_DUYET', 'DA_DUYET', 'KHONG_DUYET', 'HUY') AND TrangThai <> @tt);
        /* người có thể đăng ký thay (quản lý → cấp dưới) */
        DECLARE @dsThay NVARCHAR(MAX) = CASE WHEN @ma & 2 = 2 THEN
            (SELECT Id = t.Id, Ten = COALESCE(n.HoTen, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), t.UserName), t.UserName, n.MaNhanSu
             FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
             WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND (t.Id = @me OR EXISTS (SELECT 1 FROM #P p WHERE p.TkId = t.Id AND p.Cap < 99) OR (@toanQuyen = 1 AND @cheDo <> 'canhan'))
             ORDER BY CASE WHEN t.Id = @me THEN 0 ELSE 1 END, 2 FOR JSON PATH) END;

        SELECT (SELECT Nam = @nam, Thang = @thang, CheDo = @cheDo,
                Khoa = dbo.fn_HR_LUONG_KhoaChiTra(@nam, @thang),
                Quyen = JSON_QUERY((SELECT Xem = CAST(1 AS BIT), Them = CAST(CASE WHEN @ma & 2 = 2 THEN 1 ELSE 0 END AS BIT), ToanQuyen = @toanQuyen, XemHet = @xemHet,
                                           LaCeo = @ceo, LaQuanLy = CAST(CASE WHEN EXISTS (SELECT 1 FROM #P) OR @toanQuyen = 1 THEN 1 ELSE 0 END AS BIT),
                                           XemTien = CAST(CASE WHEN @ceo = 1 OR @xemHet = 1 THEN 1 ELSE 0 END AS BIT), TkId = @me
                                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                Tong = JSON_QUERY((SELECT TongGio = ISNULL(SUM(CASE WHEN TrangThai <> 'HUY' THEN SoGioDK END), 0),
                                          GioDuyet = ISNULL(SUM(CASE WHEN TrangThai = 'DA_DUYET' THEN SoGioDuyet END), 0),
                                          GioCho = ISNULL(SUM(CASE WHEN TrangThai IN ('CHO_XN', 'CHO_DUYET') THEN SoGioDK END), 0),
                                          GioKhong = ISNULL(SUM(CASE WHEN TrangThai = 'KHONG_DUYET' THEN SoGioDK END), 0),
                                          SoCho = SUM(CASE WHEN TrangThai IN ('CHO_XN', 'CHO_DUYET') THEN 1 ELSE 0 END),
                                          SoChoToi = SUM(CASE WHEN CoXN = 1 OR CoDuyet = 1 THEN 1 ELSE 0 END),
                                          ChiPhi = SUM(CASE WHEN XemTien = 1 AND TrangThai <> 'HUY' AND TrangThai <> 'KHONG_DUYET'
                                                            THEN ROUND(ISNULL(DonGia, 0) * CASE WHEN TrangThai = 'DA_DUYET' THEN ISNULL(SoGioDuyet, 0) ELSE SoGioDK END, 0) END),
                                          CoAnTien = CAST(MAX(CASE WHEN XemTien = 0 THEN 1 ELSE 0 END) AS BIT),
                                          SoNhiemVu = SUM(CASE WHEN TrangThai <> 'HUY' THEN 1 ELSE 0 END),
                                          SoNguoi = COUNT(DISTINCT TaiKhoanId)
                                   FROM #D FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                DsPhongBan = JSON_QUERY(ISNULL(@dsPb, '[]')), DsNguoi = JSON_QUERY(ISNULL(@dsNg, '[]')), DsThay = JSON_QUERY(ISNULL(@dsThay, '[]')),
                Ds = JSON_QUERY(ISNULL((SELECT Id, TkId = TaiKhoanId, HoTen, UserName, MaNhanSu, PhongBan, Nhom = NhomHt, DuAnId, MaDuAn, TenDuAn,
                                               CongViecLienQuanId, TenViecLq, Ngay = CONVERT(VARCHAR(10), Ngay, 23), TuGio = CONVERT(VARCHAR(5), TuGio, 108), DenGio = CONVERT(VARCHAR(5), DenGio, 108),
                                               NoiDung, KetQuaCanDat, DVT, KhoiLuong, SoGioDK, KetQuaThucHien, HeSo,
                                               DonGia = CASE WHEN XemTien = 1 THEN DonGia END,
                                               ThanhTien = CASE WHEN XemTien = 1 THEN ROUND(ISNULL(DonGia, 0) * CASE WHEN TrangThai = 'DA_DUYET' THEN ISNULL(SoGioDuyet, 0) ELSE SoGioDK END, 0) END,
                                               TrangThai, DatKetQua, KetQuaXacNhan, SoGioXN, NguoiXN, XacNhanLuc = CONVERT(VARCHAR(16), XacNhanLuc, 120),
                                               SoGioDuyet, NguoiPD, DuyetLuc = CONVERT(VARCHAR(16), DuyetLuc, 120), LyDo, QuanLy, OtKhac,
                                               CongViecOTId, LaToi, Khoa, CoSua, CoHuy, CoXN, CoDuyet, CoHuyDuyet, CoDcGio
                                        FROM #D ORDER BY HoTen, Ngay, NgayTao FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ===== chon: dự án + việc liên quan của người làm thêm ===== */
    IF @lenh = 'chon'
    BEGIN
        DECLARE @tkC UNIQUEIDENTIFIER = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER), @me);
        SELECT (SELECT
            DsDuAn = JSON_QUERY(ISNULL((SELECT Id = da.Id, Ma = da.MaDuAn, Ten = da.TenDuAn,
                        Cua = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv WHERE cv.DuAnId = da.Id AND cv.NguoiThucHienId = @tkC AND ISNULL(cv.IsDeleted, 0) = 0
                                                      AND cv.NgayTao >= DATEADD(DAY, -180, @homNay))
                                        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = da.Id AND pc.NhanSuId = @tkC AND ISNULL(pc.IsDeleted, 0) = 0)
                                        OR da.NguoiChuTriId = @tkC THEN 1 ELSE 0 END AS BIT)
                     FROM dbo.DUAN_QUANLYDUAN da
                     WHERE ISNULL(da.IsDeleted, 0) = 0 AND NOT (da.TrangThaiDuAnId = 6 OR ((da.TrangThaiDuAnId IS NULL OR da.TrangThaiDuAnId < 1 OR da.TrangThaiDuAnId > 7) AND ISNULL(da.IsActived, 1) = 0))
                     ORDER BY 4 DESC, da.MaDuAn FOR JSON PATH), '[]')),
            DsViec = JSON_QUERY(ISNULL((SELECT TOP 300 Id = cv.Id, Ten = cv.TenCongViec, cv.DuAnId
                     FROM dbo.DUAN_QUANLYCONGVIEC cv
                     WHERE cv.NguoiThucHienId = @tkC AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(cv.TrangThaiId, 0) <> 6
                       AND ISNULL(cv.GhiChu, N'') NOT LIKE N'[[]OT-DK:%'
                     ORDER BY cv.NgayTao DESC FOR JSON PATH), '[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ===== ls ===== */
    IF @lenh = 'ls'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF NOT EXISTS (SELECT 1 FROM #R WHERE LaToi = 1 OR NguoiTaoId = @me OR Cap IS NOT NULL OR @xemHet = 1 OR @ceo = 1) THROW 52405, N'Bạn không xem được đăng ký này.', 1;
        SELECT (SELECT Ds = JSON_QUERY(ISNULL((SELECT l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.SoGio, l.GhiChu, Luc = CONVERT(VARCHAR(16), l.Luc, 120),
                                                      Nguoi = LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), a.UserName
                                               FROM dbo.HR_OT_DANGKY_LS l JOIN @ids i ON i.Id = l.DangKyId LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.NguoiId
                                               ORDER BY l.Luc DESC, l.Id DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* thông báo gom theo người nhận */
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(300));
    CREATE TABLE #Bao (DangKyId UNIQUEIDENTIFIER, Nhan UNIQUEIDENTIFIER, Loai VARCHAR(10));
    DECLARE @tenMe NVARCHAR(300) = (SELECT LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @me);
    DECLARE @n INT = 0;

    /* ===== luu: thêm / sửa ===== */
    IF @lenh = 'luu'
    BEGIN
        IF @ma & 2 = 0 THROW 52406, N'Bạn chưa có quyền Thêm ở «Đăng ký làm thêm ngoài giờ».', 1;
        DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
        DECLARE @tk UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER), @tkMa NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TkMa'))), N'');
        IF @tk IS NULL AND @tkMa IS NOT NULL   -- nhập Excel: mã nhân sự hoặc tên đăng nhập
            SELECT TOP 1 @tk = t.Id FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.UserName = @tkMa OR n.MaNhanSu = @tkMa OR t.MaNV = @tkMa) ORDER BY CASE WHEN t.UserName = @tkMa THEN 0 ELSE 1 END;
        IF @tkMa IS NOT NULL AND @tk IS NULL THROW 52407, N'Không tìm thấy tài khoản theo mã / tên đăng nhập đã nhập.', 1;
        SET @tk = ISNULL(@tk, @me);
        IF @id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM #R WHERE Id = @id) THROW 52404, N'Không tìm thấy đăng ký.', 1;
            IF NOT EXISTS (SELECT 1 FROM #R WHERE Id = @id AND CoSua = 1) THROW 52408, N'Chỉ sửa được đăng ký của mình khi đang chờ xác nhận và tháng lương chưa chi.', 1;
            SET @tk = (SELECT TkId FROM #R WHERE Id = @id);
        END
        ELSE IF @tk <> @me AND @toanQuyen = 0 AND NOT EXISTS (SELECT 1 FROM #P WHERE TkId = @tk AND Cap < 99)
            THROW 52409, N'Chỉ đăng ký thay cho người bạn quản lý.', 1;

        DECLARE @ngay DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @tuG TIME(0) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.TuGio'), '') AS TIME(0)),
                @denG TIME(0) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.DenGio'), '') AS TIME(0)), @da UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
                @daMa NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.MaDuAn'))), N''),
                @lq UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.CongViecLienQuanId'), '') AS UNIQUEIDENTIFIER),
                @nd NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), N''), @kq NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQuaCanDat'))), N''),
                @dvt NVARCHAR(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.DVT'))), N''), @kl DECIMAL(12, 2) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.KhoiLuong'), '') AS DECIMAL(12, 2)),
                @gio DECIMAL(5, 2) = TRY_CAST(JSON_VALUE(@iJson, '$.SoGioDK') AS DECIMAL(5, 2)), @kqth NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQuaThucHien'))), N'');
        IF @da IS NULL AND @daMa IS NOT NULL SET @da = (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @daMa AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC);
        IF @ngay IS NULL THROW 52410, N'Chọn ngày làm thêm.', 1;
        IF @ngay > DATEADD(DAY, 62, @homNay) OR @ngay < DATEADD(YEAR, -1, @homNay) THROW 52411, N'Ngày làm thêm phải trong vòng 1 năm trước đến 2 tháng tới.', 1;
        IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND ISNULL(IsDeleted, 0) = 0) THROW 52412, N'Chọn dự án làm thêm (dự án nội bộ nếu không thuộc dự án khách hàng).', 1;
        IF @nd IS NULL THROW 52413, N'Nhập nội dung công việc làm thêm.', 1;
        IF @kq IS NULL THROW 52414, N'Nhập kết quả cần đạt — căn cứ để quản lý xác nhận.', 1;
        IF @tuG IS NOT NULL AND @denG IS NOT NULL AND @gio IS NULL
            SET @gio = CAST(ROUND((DATEDIFF(MINUTE, @tuG, @denG) + CASE WHEN @denG <= @tuG THEN 1440 ELSE 0 END) / 60.0 * 4, 0) / 4 AS DECIMAL(5, 2));
        IF @gio IS NULL OR @gio <= 0 OR @gio > 16 THROW 52415, N'Số giờ đăng ký phải lớn hơn 0 và không quá 16.', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTraDV(YEAR(@ngay), MONTH(@ngay), (SELECT DonViId FROM dbo.TAIKHOAN WHERE Id = @tk)) = 1
            THROW 52416, N'Tháng này đã chi lương — không đăng ký / sửa được.', 1;
        IF @lq IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @lq AND ISNULL(IsDeleted, 0) = 0) SET @lq = NULL;
        IF EXISTS (SELECT 1 FROM dbo.HR_OT_DANGKY WHERE TaiKhoanId = @tk AND Ngay = @ngay AND TrangThai NOT IN ('HUY', 'KHONG_DUYET') AND (@id IS NULL OR Id <> @id)
                   GROUP BY TaiKhoanId HAVING SUM(SoGioDK) + @gio > 16)
            THROW 52417, N'Tổng giờ đăng ký làm thêm trong ngày vượt 16 giờ.', 1;

        /* đơn giá dự kiến */
        DECLARE @ns UNIQUEIDENTIFIER, @dv UNIQUEIDENTIFIER, @loai INT, @nhomNs VARCHAR(5), @luongCb DECIMAL(18, 2), @cong DECIMAL(18, 2), @heSo DECIMAL(4, 2), @luongGio DECIMAL(18, 0);
        SELECT @ns = t.NhanSuId, @dv = t.DonViId FROM dbo.TAIKHOAN t WHERE t.Id = @tk;
        IF @ns IS NULL SET @ns = (SELECT TOP 1 n.Id FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0 WHERE t.Id = @tk);
        SET @loai = (SELECT TOP 1 LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@ns, @ngay));
        SET @nhomNs = ISNULL((SELECT Nhom FROM @map WHERE Loai = @loai), 'KHAC');
        DECLARE @cfgOt NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'OT_DANGKY');
        IF ISJSON(@cfgOt) = 0 SET @cfgOt = '{}';
        SELECT @heSo = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                                 THEN ISNULL(TRY_CAST(JSON_VALUE(@cfgOt, '$.HeSoLe') AS DECIMAL(4, 2)), 3)
                            WHEN x.HeSo = 0 THEN ISNULL(TRY_CAST(JSON_VALUE(@cfgOt, '$.HeSoNghi') AS DECIMAL(4, 2)), 2)
                            ELSE ISNULL(TRY_CAST(JSON_VALUE(@cfgOt, '$.HeSoThuong') AS DECIMAL(4, 2)), 1.5) END
        FROM dbo.fn_CC_CongTy_LichNgay(@ngay) x;
        SET @luongGio = TRY_CAST(JSON_VALUE(@cfgOt, '$.DonGiaNhom.' + @nhomNs) AS DECIMAL(18, 0));
        IF ISNULL(@luongGio, 0) <= 0
        BEGIN
            IF ISNULL(@loai, 0) = 1
                SET @luongCb = COALESCE((SELECT TOP 1 COALESCE(NULLIF(CAST(bl.LuongTinhLuong AS DECIMAL(18, 2)), 0), NULLIF(CAST(bl.LuongHopDong AS DECIMAL(18, 2)), 0))
                                         FROM dbo.HR_BANGLUONG_THANG bl WHERE bl.NhanSuId = @ns AND ISNULL(bl.IsDeleted, 0) = 0 AND bl.Nam * 100 + bl.Thang <= YEAR(@ngay) * 100 + MONTH(@ngay)
                                         ORDER BY bl.Nam DESC, bl.Thang DESC),
                                        (SELECT NULLIF(CAST(MucLuong AS DECIMAL(18, 2)), 0) FROM dbo.THONGTINNHANSU WHERE Id = @ns));
            ELSE
                SET @luongCb = (SELECT TOP 1 MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO WHERE TuNgay <= EOMONTH(@ngay) AND (DenNgay IS NULL OR DenNgay >= DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1))
                                AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TuNgay DESC);
            DECLARE @y INT = YEAR(@ngay), @mo INT = MONTH(@ngay);
            EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh @iNam = @y, @iThang = @mo, @iChinhSachNgayCongId = NULL, @oSoNgayLamViecQuyDinh = @cong OUTPUT;
            IF ISNULL(@cong, 0) <= 0 SET @cong = 26;
            SET @luongGio = CASE WHEN ISNULL(@luongCb, 0) > 0 THEN ROUND(@luongCb / @cong / 8.0, 0) END;
        END

        DECLARE @cu NVARCHAR(MAX) = CASE WHEN @id IS NOT NULL THEN (SELECT * FROM dbo.HR_OT_DANGKY WHERE Id = @id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        BEGIN TRAN;
        IF @id IS NULL
        BEGIN
            SET @id = NEWID();
            INSERT dbo.HR_OT_DANGKY (Id, TaiKhoanId, NhanSuId, DonViId, Ngay, TuGio, DenGio, DuAnId, CongViecLienQuanId, NoiDung, KetQuaCanDat, DVT, KhoiLuong, SoGioDK,
                                     KetQuaThucHien, Nhom, HeSo, LuongGio, DonGia, TrangThai, NguoiTaoId, NgayTao)
            VALUES (@id, @tk, @ns, @dv, @ngay, @tuG, @denG, @da, @lq, @nd, @kq, @dvt, @kl, @gio, @kqth, @nhomNs, @heSo, @luongGio, ROUND(@luongGio * @heSo, 0), 'CHO_XN', @me, GETDATE());
            INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiMoi, SoGio, GhiChu, NguoiId) VALUES (@id, 'THEM', 'CHO_XN', @gio, @nd, @me);
            INSERT #Bao VALUES (@id, NULL, 'XN');
        END
        ELSE
        BEGIN
            UPDATE dbo.HR_OT_DANGKY SET Ngay = @ngay, TuGio = @tuG, DenGio = @denG, DuAnId = @da, CongViecLienQuanId = @lq, NoiDung = @nd, KetQuaCanDat = @kq, DVT = @dvt,
                   KhoiLuong = @kl, SoGioDK = @gio, KetQuaThucHien = @kqth, Nhom = @nhomNs, HeSo = @heSo, LuongGio = @luongGio, DonGia = ROUND(@luongGio * @heSo, 0),
                   NguoiSuaId = @me, NgaySua = GETDATE() WHERE Id = @id;
            INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, DuLieuCu, NguoiId) VALUES (@id, 'SUA', 'CHO_XN', 'CHO_XN', @gio, @nd, @cu, @me);
        END
        COMMIT;
        SET @n = 1;
        DELETE FROM @ids; INSERT @ids VALUES (@id);
    END

    /* ===== huy ===== */
    ELSE IF @lenh = 'huy'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoHuy = 0) THROW 52418, N'Có đăng ký không huỷ được (đã duyệt / đã xử lý / tháng đã chi lương / không phải của bạn).', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, GhiChu, NguoiId)
        SELECT Id, 'HUY', TrangThai, 'HUY', @lyDo, @me FROM #R;
        UPDATE d SET TrangThai = 'HUY', LyDo = ISNULL(@lyDo, d.LyDo), NguoiSuaId = @me, NgaySua = GETDATE() FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        COMMIT;
    END

    /* ===== xn: quản lý xác nhận kết quả ===== */
    ELSE IF @lenh = 'xn'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoXN = 0)
            THROW 52419, N'Có đăng ký không xác nhận được (không thuộc người bạn quản lý / chưa tới ngày làm thêm / đã xử lý / tháng đã chi lương / tự xác nhận cho mình).', 1;
        DECLARE @dat TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Dat') AS TINYINT), 1), @kqxn NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQua'))), N''),
                @gioXn DECIMAL(5, 2) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.SoGio'), '') AS DECIMAL(5, 2));
        IF @dat NOT IN (0, 1, 2) THROW 52420, N'Kết quả xác nhận không hợp lệ.', 1;
        IF @dat = 0 AND @lyDo IS NULL THROW 52421, N'Nhập lý do không xác nhận.', 1;
        IF @gioXn IS NOT NULL AND (SELECT COUNT(*) FROM #R) > 1 THROW 52422, N'Sửa số giờ chỉ khi xác nhận từng đăng ký.', 1;
        IF @gioXn IS NOT NULL AND (@gioXn < 0 OR @gioXn > 16) THROW 52423, N'Số giờ xác nhận từ 0 đến 16.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, NguoiId)
        SELECT r.Id, CASE WHEN @dat = 0 THEN 'KHONG_XN' ELSE 'XN' END, r.TrangThai, CASE WHEN @dat = 0 THEN 'KHONG_DUYET' ELSE 'CHO_DUYET' END,
               CASE WHEN @dat = 0 THEN 0 ELSE ISNULL(@gioXn, d.SoGioDK) END, ISNULL(@kqxn, @lyDo), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET TrangThai = CASE WHEN @dat = 0 THEN 'KHONG_DUYET' ELSE 'CHO_DUYET' END, DatKetQua = @dat, KetQuaXacNhan = @kqxn,
                     SoGioXN = CASE WHEN @dat = 0 THEN 0 ELSE ISNULL(@gioXn, d.SoGioDK) END, NguoiXacNhanId = @me, XacNhanLuc = GETDATE(),
                     LyDo = CASE WHEN @dat = 0 THEN @lyDo ELSE d.LyDo END, NguoiSuaId = @me, NgaySua = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        INSERT #Bao SELECT Id, NULL, CASE WHEN @dat = 0 THEN 'KQ' ELSE 'DUYET' END FROM #R;
        COMMIT;
    END

    /* ===== duyet: phê duyệt / không phê duyệt (CHO_DUYET, hoặc CHO_XN khi gộp 2 bước) ===== */
    ELSE IF @lenh = 'duyet'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoDuyet = 0)
            THROW 52424, N'Có đăng ký bạn không phê duyệt được (không thuộc phòng / người bạn quản lý cấp trên / chưa xác nhận kết quả / tháng đã chi lương).', 1;
        DECLARE @dongY BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DongY') AS BIT), 1), @gioPd DECIMAL(5, 2) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.SoGio'), '') AS DECIMAL(5, 2)),
                @kqPd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQua'))), N'');
        IF @dongY = 0 AND @lyDo IS NULL THROW 52425, N'Nhập lý do không phê duyệt.', 1;
        IF @gioPd IS NOT NULL AND (SELECT COUNT(*) FROM #R) > 1 THROW 52422, N'Sửa số giờ chỉ khi duyệt từng đăng ký.', 1;
        IF @gioPd IS NOT NULL AND (@gioPd <= 0 OR @gioPd > 16) THROW 52426, N'Số giờ phê duyệt lớn hơn 0 và không quá 16 (muốn 0 giờ thì chọn «Không phê duyệt»).', 1;
        BEGIN TRAN;
        /* gộp bước 2 cho dòng còn CHO_XN */
        UPDATE d SET DatKetQua = ISNULL(d.DatKetQua, 1), KetQuaXacNhan = ISNULL(d.KetQuaXacNhan, @kqPd), SoGioXN = ISNULL(d.SoGioXN, d.SoGioDK),
                     NguoiXacNhanId = @me, XacNhanLuc = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id WHERE r.TrangThai = 'CHO_XN' AND @dongY = 1;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, NguoiId)
        SELECT r.Id, CASE WHEN @dongY = 1 THEN 'DUYET' ELSE 'KHONG_DUYET' END, r.TrangThai, CASE WHEN @dongY = 1 THEN 'DA_DUYET' ELSE 'KHONG_DUYET' END,
               CASE WHEN @dongY = 1 THEN COALESCE(@gioPd, d.SoGioXN, d.SoGioDK) ELSE 0 END, ISNULL(@lyDo, @kqPd), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET TrangThai = CASE WHEN @dongY = 1 THEN 'DA_DUYET' ELSE 'KHONG_DUYET' END,
                     SoGioDuyet = CASE WHEN @dongY = 1 THEN COALESCE(@gioPd, d.SoGioXN, d.SoGioDK) ELSE 0 END,
                     NguoiDuyetId = @me, DuyetLuc = GETDATE(), LyDo = CASE WHEN @dongY = 0 THEN @lyDo ELSE d.LyDo END, NguoiSuaId = @me, NgaySua = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        /* bước 4: ghi nhận vào tính lương */
        DECLARE @g UNIQUEIDENTIFIER;
        DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM #R;
        OPEN cg; FETCH NEXT FROM cg INTO @g;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_OT_DANGKY_GhiNhan @g, @u, 0; FETCH NEXT FROM cg INTO @g; END
        CLOSE cg; DEALLOCATE cg;
        INSERT #Bao SELECT Id, NULL, 'KQ' FROM #R;
        COMMIT;
    END

    /* ===== huyduyet: đưa về chờ phê duyệt (bỏ ghi nhận lương) ===== */
    ELSE IF @lenh = 'huyduyet'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoHuyDuyet = 0) THROW 52427, N'Chỉ người đã duyệt (hoặc người có quyền Duyệt chức năng) huỷ duyệt được, khi tháng lương chưa chi.', 1;
        IF @lyDo IS NULL THROW 52428, N'Nhập lý do huỷ duyệt.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, DuLieuCu, NguoiId)
        SELECT r.Id, 'HUY_DUYET', r.TrangThai, CASE WHEN d.NguoiXacNhanId IS NOT NULL AND ISNULL(d.DatKetQua, 1) > 0 THEN 'CHO_DUYET' ELSE 'CHO_XN' END, d.SoGioDuyet, @lyDo,
               (SELECT x.* FROM dbo.HR_OT_DANGKY x WHERE x.Id = r.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET TrangThai = CASE WHEN d.NguoiXacNhanId IS NOT NULL AND ISNULL(d.DatKetQua, 1) > 0 THEN 'CHO_DUYET' ELSE 'CHO_XN' END,
                     SoGioDuyet = NULL, NguoiDuyetId = NULL, DuyetLuc = NULL,
                     DatKetQua = CASE WHEN ISNULL(d.DatKetQua, 1) = 0 THEN NULL ELSE d.DatKetQua END,
                     NguoiXacNhanId = CASE WHEN ISNULL(d.DatKetQua, 1) = 0 THEN NULL ELSE d.NguoiXacNhanId END,
                     XacNhanLuc = CASE WHEN ISNULL(d.DatKetQua, 1) = 0 THEN NULL ELSE d.XacNhanLuc END,
                     LyDo = @lyDo, NguoiSuaId = @me, NgaySua = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        DECLARE @h UNIQUEIDENTIFIER;
        DECLARE ch CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM #R;
        OPEN ch; FETCH NEXT FROM ch INTO @h;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_OT_DANGKY_GhiNhan @h, @u, 1; FETCH NEXT FROM ch INTO @h; END
        CLOSE ch; DEALLOCATE ch;
        COMMIT;
    END

    /* ===== dcgio: điều chỉnh số giờ phê duyệt sau khi duyệt ===== */
    ELSE IF @lenh = 'dcgio'
    BEGIN
        IF (SELECT COUNT(*) FROM #R) <> 1 THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoDcGio = 0) THROW 52429, N'Chỉ người đã duyệt (hoặc người có quyền Duyệt chức năng) điều chỉnh được, khi tháng lương chưa chi.', 1;
        DECLARE @gioDc DECIMAL(5, 2) = TRY_CAST(JSON_VALUE(@iJson, '$.SoGio') AS DECIMAL(5, 2));
        IF @gioDc IS NULL OR @gioDc <= 0 OR @gioDc > 16 THROW 52426, N'Số giờ phê duyệt lớn hơn 0 và không quá 16 (muốn 0 giờ thì «Huỷ duyệt» rồi «Không phê duyệt»).', 1;
        IF @lyDo IS NULL THROW 52430, N'Nhập lý do điều chỉnh.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, DuLieuCu, NguoiId)
        SELECT r.Id, 'DC_GIO', 'DA_DUYET', 'DA_DUYET', @gioDc, @lyDo + N' (trước: ' + CONVERT(NVARCHAR(20), d.SoGioDuyet) + N' giờ)',
               (SELECT x.* FROM dbo.HR_OT_DANGKY x WHERE x.Id = r.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET SoGioDuyet = @gioDc, NguoiSuaId = @me, NgaySua = GETDATE() FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        DECLARE @k UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM #R);
        EXEC dbo.sp_HR_OT_DANGKY_GhiNhan @k, @u, 0;
        INSERT #Bao SELECT Id, NULL, 'KQ' FROM #R;
        COMMIT;
    END
    ELSE THROW 52431, N'Lệnh không hợp lệ.', 1;

    /* ===== thông báo (kênh nhắc chung, chống trùng theo Khoa) ===== */
    IF EXISTS (SELECT 1 FROM #Bao)
    BEGIN
        /* XN → quản lý trực tiếp; không có thì lãnh đạo phòng; không có nữa thì ceo */
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT nh.Id, N'Đăng ký làm thêm chờ bạn xác nhận kết quả',
               COALESCE(n.HoTen, t.UserName) + N' · ' + CONVERT(NVARCHAR(10), d.Ngay, 103) + N' · ' + CONVERT(NVARCHAR(10), d.SoGioDK) + N' giờ — ' + d.NoiDung,
               N'/ChamCongNhanVien/DangKyOT?che=quanly&id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120), 'warn',
               N'OTDK|XN|' + CAST(d.Id AS VARCHAR(36))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        CROSS APPLY (SELECT TOP 1 x.Id FROM (
                        SELECT q.Id, 1 Ut FROM dbo.TAIKHOAN q WHERE q.Id = t.NguoiQuanLyId AND q.Id <> d.TaiKhoanId
                        UNION ALL SELECT a.Id, 2 FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                                  WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> d.TaiKhoanId AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1
                        UNION ALL SELECT c.Id, 3 FROM dbo.TAIKHOAN c WHERE c.UserName = 'ceo' AND c.Id <> d.TaiKhoanId) x ORDER BY x.Ut) nh
        WHERE b.Loai = 'XN' AND nh.Id <> @me;

        /* DUYET → lãnh đạo phòng (mọi người), không có thì quản lý cấp 2, không có nữa thì ceo */
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT nh.Id, N'Đăng ký làm thêm chờ bạn phê duyệt',
               COALESCE(n.HoTen, t.UserName) + N' · ' + CONVERT(NVARCHAR(10), d.Ngay, 103) + N' · ' + CONVERT(NVARCHAR(10), ISNULL(d.SoGioXN, d.SoGioDK)) + N' giờ (đã xác nhận bởi ' + ISNULL(@tenMe, @u) + N') — ' + d.NoiDung,
               N'/ChamCongNhanVien/DangKyOT?che=quanly&id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120), 'warn',
               N'OTDK|PD|' + CAST(d.Id AS VARCHAR(36))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        CROSS APPLY (SELECT a.Id FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                     WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> d.TaiKhoanId AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1
                     UNION
                     SELECT q2.Id FROM dbo.TAIKHOAN q1 JOIN dbo.TAIKHOAN q2 ON q2.Id = q1.NguoiQuanLyId
                     WHERE q1.Id = t.NguoiQuanLyId AND q2.Id <> d.TaiKhoanId
                       AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                                       WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> d.TaiKhoanId AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1)) nh
        WHERE b.Loai = 'DUYET' AND d.TrangThai = 'CHO_DUYET' AND nh.Id <> @me;
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT c.Id, N'Đăng ký làm thêm chờ bạn phê duyệt', N'Phòng chưa có người phê duyệt — ' + d.NoiDung,
               N'/ChamCongNhanVien/DangKyOT?che=quanly&id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120), 'warn', N'OTDK|PD|' + CAST(d.Id AS VARCHAR(36))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId JOIN dbo.TAIKHOAN c ON c.UserName = 'ceo'
        WHERE b.Loai = 'DUYET' AND d.TrangThai = 'CHO_DUYET' AND c.Id <> @me AND NOT EXISTS (SELECT 1 FROM #NhacGui g WHERE g.Khoa = N'OTDK|PD|' + CAST(d.Id AS VARCHAR(36)));

        /* KQ → người làm thêm */
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT d.TaiKhoanId,
               CASE d.TrangThai WHEN 'DA_DUYET' THEN N'Đăng ký làm thêm đã được phê duyệt' ELSE N'Đăng ký làm thêm không được phê duyệt' END,
               CONVERT(NVARCHAR(10), d.Ngay, 103) + N' · ' + d.NoiDung + CASE WHEN d.TrangThai = 'DA_DUYET' THEN N' — ' + CONVERT(NVARCHAR(10), d.SoGioDuyet) + N' giờ được tính lương'
                                                                          ELSE N' — lý do: ' + ISNULL(d.LyDo, N'—') END,
               N'/ChamCongNhanVien/DangKyOT?id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120),
               CASE WHEN d.TrangThai = 'DA_DUYET' THEN 'info' ELSE 'warn' END,
               N'OTDK|KQ|' + CAST(d.Id AS VARCHAR(36)) + N'|' + d.TrangThai + N'|' + CONVERT(NVARCHAR(10), ISNULL(d.SoGioDuyet, 0))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId
        WHERE b.Loai = 'KQ' AND d.TrangThai IN ('DA_DUYET', 'KHONG_DUYET') AND d.TaiKhoanId <> @me;

        IF EXISTS (SELECT 1 FROM #NhacGui)
        BEGIN
            CREATE TABLE #kqNhac (SoChuong INT);
            INSERT #kqNhac EXEC dbo.sp_HT_Nhac_Gui N'otdk', N'NHAC';
        END
    END

    SELECT (SELECT Ok = CAST(1 AS BIT), SoDong = @n, Id = (SELECT TOP 1 Id FROM @ids) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* ---------- Chức năng SYS_MENU + cấp sẵn Xem + Thêm cho vai trò nền (mọi tài khoản công ty) ---------- */
SET XACT_ABORT ON;
DECLARE @Ma varchar(100) = 'chamcongnhanvien_dangkyotcontroller';
DECLARE @Nhom uniqueidentifier = '29714B78-8D44-4660-A086-D22F8058A35C';   -- «03. Chấm công – Thu nhập» (phiên cha có thể đổi nhóm / thứ tự)
IF NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN WHERE Id = @Nhom) SET @Nhom = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
DECLARE @VtNen uniqueidentifier = (SELECT TOP 1 v.Id FROM dbo.VAITRO v
                                   WHERE v.TenGoi = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)')
                                     AND ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.NgayTao);
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'chamcongnhanvien', 'dangkyot', N'Đăng ký làm thêm ngoài giờ', @Nhom, 5, 1, 1, 0, 0, 1, 1, 1, 1);
    IF @VtNen IS NOT NULL
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        VALUES (NEWID(), @VtNen, @Ma, 1, 1, 0, 0, 0, 0);
END
COMMIT;
SELECT DongMenu = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName = @Ma), VaiTroNen = (SELECT COUNT(*) FROM dbo.PHANQUYEN WHERE ControllerName = @Ma AND VaiTroId = @VtNen);
GO

/* ===== PHỤC HỒI (bỏ hẳn chức năng; dữ liệu đăng ký giữ trong bảng, công việc ghi nhận giữ — xoá mềm riêng nếu cần) =====
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'chamcongnhanvien_dangkyotcontroller';
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chamcongnhanvien_dangkyotcontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'chamcongnhanvien_dangkyotcontroller';
DROP PROCEDURE IF EXISTS dbo.sp_HR_OT_DANGKY;
DROP PROCEDURE IF EXISTS dbo.sp_HR_OT_DANGKY_GhiNhan;
-- bỏ ghi nhận lương của mọi đăng ký đã duyệt:
-- UPDATE ct SET IsDeleted = 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.HR_OT_DANGKY d ON d.ChiTietOTId = ct.Id;
-- UPDATE cv SET IsDeleted = 1 FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN dbo.HR_OT_DANGKY d ON d.CongViecOTId = cv.Id;
-- DROP TABLE dbo.HR_OT_DANGKY_LS; DROP TABLE dbo.HR_OT_DANGKY;
*/

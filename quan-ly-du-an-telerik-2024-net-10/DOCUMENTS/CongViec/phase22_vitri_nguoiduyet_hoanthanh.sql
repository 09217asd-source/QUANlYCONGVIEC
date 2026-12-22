/* =====================================================================================================
   Phase 22 (30/11/2026) — Quản lý công việc:
   (A) Vị trí lưu khi thao tác: chọn nhanh Công ty / Hiện trường / Nhà / Vị trí hiện tại
       - HT_VITRI_MACDINH: vị trí công ty (theo đơn vị) + vị trí nhà (theo tài khoản)
       - Hiện trường = lần chấm công có toạ độ hôm nay (ưu tiên IsChamCongTaiHienTruong = 1) — CHAMCONG.NhanVienId = TAIKHOAN.Id
   (B) Người duyệt hoàn thành công việc chính
       - DUAN_QUANLYCONGVIEC chưa có cột này (NguoiKiemTraId là người kiểm tra/test) → bảng phụ DUAN_QUANLYCONGVIEC_DUYETHT
         (không đổi cấu trúc bảng gốc, không phải sinh lại entity)
       - Mặc định: Người quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId) → quản lý ngoài phòng (TAIKHOAN_NGUOIQUANLY) → Trưởng phòng
         (chức vụ "Trưởng phòng"/IsLeader cùng phòng ban)
       - Duyệt hoàn thành: người duyệt nhập giờ công của mình → tự tạo việc con (ParentId = việc chính) giao cho người duyệt,
         trạng thái Hoàn thành + 1 dòng chi tiết với số giờ đó (chờ Duyệt giờ công như mọi giờ khác).
   Chạy được nhiều lần (CREATE OR ALTER / IF NOT EXISTS). PROD và DEV phải giống hệt.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.HT_VITRI_MACDINH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_VITRI_MACDINH (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_HT_VITRI_MACDINH PRIMARY KEY DEFAULT NEWID(),
        Loai        varchar(10)      NOT NULL,              -- CONGTY | NHA
        DonViId     uniqueidentifier NULL,                  -- CONGTY: DM_DONVI.Id (NULL = dùng chung)
        TaiKhoanId  uniqueidentifier NULL,                  -- NHA: TAIKHOAN.Id
        Ten         nvarchar(200)    NULL,
        DiaChi      nvarchar(500)    NULL,
        LAT         decimal(12, 8)   NOT NULL,
        LON         decimal(12, 8)   NOT NULL,
        BanKinhM    int              NOT NULL CONSTRAINT DF_HT_VITRI_MACDINH_BK DEFAULT 200,
        NgaySua     datetime         NOT NULL CONSTRAINT DF_HT_VITRI_MACDINH_NS DEFAULT GETDATE(),
        NguoiSua    varchar(256)     NULL,
        CONSTRAINT CK_HT_VITRI_MACDINH_Loai CHECK (Loai IN ('CONGTY', 'NHA'))
    );
    CREATE UNIQUE INDEX UX_HT_VITRI_MACDINH_NHA ON dbo.HT_VITRI_MACDINH (TaiKhoanId) WHERE Loai = 'NHA';
    CREATE UNIQUE INDEX UX_HT_VITRI_MACDINH_CONGTY ON dbo.HT_VITRI_MACDINH (DonViId) WHERE Loai = 'CONGTY';
END
GO
IF OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC_DUYETHT', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_QUANLYCONGVIEC_DUYETHT (
        CongViecId           uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_QUANLYCONGVIEC_DUYETHT PRIMARY KEY,
        NguoiDuyetId         uniqueidentifier NULL,      -- người được chỉ định (NULL = theo mặc định)
        NgayGan              datetime         NULL,
        NguoiGan             varchar(256)     NULL,
        NgayDuyet            datetime         NULL,      -- lúc duyệt hoàn thành
        NguoiDuyetThucTeId   uniqueidentifier NULL,
        SoGioDuyet           decimal(6, 2)    NULL,
        NoiDungDuyet         nvarchar(1000)   NULL,
        CongViecDuyetId      uniqueidentifier NULL,      -- việc con ghi giờ của người duyệt
        ChiTietDuyetId       uniqueidentifier NULL,
        CONSTRAINT FK_DUAN_QUANLYCONGVIEC_DUYETHT_CV FOREIGN KEY (CongViecId) REFERENCES dbo.DUAN_QUANLYCONGVIEC (Id)
    );
    CREATE INDEX IX_DUAN_QUANLYCONGVIEC_DUYETHT_ND ON dbo.DUAN_QUANLYCONGVIEC_DUYETHT (NguoiDuyetId);
END
GO
/* Người duyệt hoàn thành mặc định của một người thực hiện */
CREATE OR ALTER FUNCTION dbo.fn_QCV_NguoiDuyetMacDinh (@NguoiThucHienId uniqueidentifier)
RETURNS uniqueidentifier
AS
BEGIN
    DECLARE @kq uniqueidentifier, @pb uniqueidentifier;
    SELECT @kq = CASE WHEN NguoiQuanLyId <> Id THEN NguoiQuanLyId END, @pb = PhongBanId FROM dbo.TAIKHOAN WHERE Id = @NguoiThucHienId;
    IF @kq IS NULL
        SELECT TOP (1) @kq = q.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY q
        JOIN dbo.TAIKHOAN t ON t.Id = q.NguoiQuanLyId AND ISNULL(t.IsDeleted, 0) = 0
        WHERE q.TaiKhoanId = @NguoiThucHienId AND ISNULL(q.IsDeleted, 0) = 0 AND q.NguoiQuanLyId <> @NguoiThucHienId;
    IF @kq IS NULL AND @pb IS NOT NULL
        SELECT TOP (1) @kq = tp.Id FROM dbo.TAIKHOAN tp JOIN dbo.DM_CHUCVU cv ON cv.Id = tp.ChucVuID
        WHERE tp.PhongBanId = @pb AND tp.Id <> @NguoiThucHienId AND ISNULL(tp.IsDeleted, 0) = 0 AND ISNULL(tp.IsActived, 1) = 1
          AND (cv.TenChucVu LIKE N'%trưởng phòng%' OR cv.TenChucVu LIKE N'%truong phong%' OR cv.IsLeader = 1)
        ORDER BY CASE WHEN cv.TenChucVu LIKE N'%phó%' THEN 1 ELSE 0 END, CASE WHEN cv.TenChucVu LIKE N'%trưởng phòng%' THEN 0 ELSE 1 END;
    RETURN @kq;
END
GO
CREATE OR ALTER FUNCTION dbo.fn_QCV_LaQuanTri (@UserName varchar(256))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @UserName = 'ceo' OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0
                AND VaiTroId = 'F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3') THEN 1 ELSE 0 END;
END
GO
/* ---------- (A) VỊ TRÍ ---------- */
-- sp_VITRI_GoiY: xem bản đầy đủ ở mục (D)
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_Luu
    @iUserName varchar(256), @iLoai varchar(10), @iLAT decimal(12, 8), @iLON decimal(12, 8),
    @iTen nvarchar(200) = NULL, @iDiaChi nvarchar(500) = NULL, @iBanKinhM int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @dv uniqueidentifier;
    SELECT @me = Id, @dv = DonViId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50001, N'Không xác định được tài khoản.', 1;
    IF @iLoai NOT IN ('CONGTY', 'NHA') THROW 50002, N'Loại vị trí không hợp lệ.', 1;
    IF @iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0) THROW 50003, N'Toạ độ không hợp lệ.', 1;
    IF @iLoai = 'CONGTY' AND dbo.fn_QCV_LaQuanTri(@iUserName) = 0 THROW 50004, N'Chỉ CEO hoặc quản trị được đặt vị trí công ty.', 1;
    IF @iLoai = 'NHA'
        MERGE dbo.HT_VITRI_MACDINH t USING (SELECT @me TaiKhoanId) s ON t.Loai = 'NHA' AND t.TaiKhoanId = s.TaiKhoanId
        WHEN MATCHED THEN UPDATE SET LAT = @iLAT, LON = @iLON, Ten = ISNULL(@iTen, t.Ten), DiaChi = ISNULL(@iDiaChi, t.DiaChi), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (Loai, TaiKhoanId, Ten, DiaChi, LAT, LON, NguoiSua) VALUES ('NHA', @me, ISNULL(@iTen, N'Nhà'), @iDiaChi, @iLAT, @iLON, @iUserName);
    ELSE
        MERGE dbo.HT_VITRI_MACDINH t USING (SELECT @dv DonViId) s ON t.Loai = 'CONGTY' AND ((t.DonViId = s.DonViId) OR (t.DonViId IS NULL AND s.DonViId IS NULL))
        WHEN MATCHED THEN UPDATE SET LAT = @iLAT, LON = @iLON, Ten = ISNULL(@iTen, t.Ten), DiaChi = ISNULL(@iDiaChi, t.DiaChi), BanKinhM = ISNULL(@iBanKinhM, t.BanKinhM), NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (Loai, DonViId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
             VALUES ('CONGTY', @dv, COALESCE(@iTen, (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), N'Công ty'), @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    EXEC dbo.sp_VITRI_GoiY @iUserName;
END
GO
/* ---------- (B) NGƯỜI DUYỆT HOÀN THÀNH ---------- */
/* Nguyên tắc chung: giờ của người duyệt hoàn thành NẰM TRONG giờ công khoán (GioCongDuKien) của việc chính, không được vượt.
   Đã dùng = giờ chi tiết + giờ test + giờ fix (cùng công thức TongThoiGianThucHien của UpdateGioCongCongViecChinh).
   GioKhoan NULL/0 = việc chưa đặt khoán → không giới hạn (GioConLai NULL). */
CREATE OR ALTER FUNCTION dbo.fn_QCV_GioKhoan (@CongViecId uniqueidentifier)
RETURNS TABLE
AS RETURN
    SELECT CAST(NULLIF(ISNULL(cv.GioCongDuKien, 0), 0) AS decimal(9, 2)) GioKhoan,
           CAST(ISNULL(ct.Gio, 0) + ISNULL(l.Gio, 0) AS decimal(9, 2)) GioDaDung,
           CAST(CASE WHEN ISNULL(cv.GioCongDuKien, 0) > 0
                     THEN CASE WHEN cv.GioCongDuKien - ISNULL(ct.Gio, 0) - ISNULL(l.Gio, 0) > 0 THEN cv.GioCongDuKien - ISNULL(ct.Gio, 0) - ISNULL(l.Gio, 0) ELSE 0 END END AS decimal(9, 2)) GioConLai
    FROM dbo.DUAN_QUANLYCONGVIEC cv
    OUTER APPLY (SELECT SUM(ISNULL(SoGioCong, 0)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = cv.Id AND ISNULL(IsDeleted, 0) = 0) ct
    OUTER APPLY (SELECT SUM(ISNULL(SoGioTest, 0) + ISNULL(SoGioFix, 0)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_LOI WHERE CongViecId = cv.Id AND ISNULL(IsDeleted, 0) = 0) l
    WHERE cv.Id = @CongViecId;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_Lay @iCongViecId uniqueidentifier, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    SELECT cv.Id CongViecId, cv.TrangThaiId, cv.NguoiThucHienId,
           x.NguoiDuyetId, LTRIM(CONCAT(nd.HoLot, N' ', nd.Ten)) TenNguoiDuyet, nd.UserName UserNguoiDuyet,
           CASE WHEN d.NguoiDuyetId IS NOT NULL THEN 'CHON' WHEN x.NguoiDuyetId IS NOT NULL THEN 'MACDINH' ELSE 'CHUACO' END Nguon,
           CAST(CASE WHEN @me IS NOT NULL AND @me = x.NguoiDuyetId THEN 1 ELSE 0 END AS bit) LaNguoiDuyet,
           CAST(CASE WHEN @me IS NOT NULL AND @me = cv.NguoiThucHienId THEN 1 ELSE 0 END AS bit) LaNguoiThucHien,
           -- Gợi ý giờ duyệt: 10% tổng giờ chi tiết của việc, tối thiểu 0,25 giờ, tối đa 2 giờ, làm tròn 0,25
           -- gợi ý ≈10% giờ chi tiết (0,25–2 giờ) nhưng KHÔNG vượt giờ khoán còn lại
           CAST(FLOOR(CASE WHEN kh.GioConLai IS NOT NULL AND kh.GioConLai < x2.GoiY THEN kh.GioConLai ELSE x2.GoiY END * 4) / 4 AS decimal(6, 2)) GioDeXuat,
           g.Gio TongGioChiTiet, kh.GioKhoan, kh.GioDaDung, kh.GioConLai,
           d.NgayDuyet, d.SoGioDuyet, d.NoiDungDuyet, d.CongViecDuyetId, LTRIM(CONCAT(tt.HoLot, N' ', tt.Ten)) TenNguoiDuyetThucTe
    FROM dbo.DUAN_QUANLYCONGVIEC cv
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = cv.Id
    CROSS APPLY (SELECT COALESCE(d.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(cv.NguoiThucHienId)) NguoiDuyetId) x
    LEFT JOIN dbo.TAIKHOAN nd ON nd.Id = x.NguoiDuyetId
    LEFT JOIN dbo.TAIKHOAN tt ON tt.Id = d.NguoiDuyetThucTeId
    CROSS APPLY (SELECT ISNULL(SUM(ct.SoGioCong), 0) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0) g
    CROSS APPLY (SELECT ROUND(CASE WHEN g.Gio * 0.1 < 0.25 THEN 0.25 WHEN g.Gio * 0.1 > 2 THEN 2 ELSE g.Gio * 0.1 END * 4, 0) / 4 GoiY) x2
    OUTER APPLY dbo.fn_QCV_GioKhoan(cv.Id) kh
    WHERE cv.Id = @iCongViecId;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_Gan @iCongViecId uniqueidentifier, @iNguoiDuyetId uniqueidentifier = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nth uniqueidentifier = (SELECT NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0);
    IF @@ROWCOUNT = 0 THROW 50011, N'Không tìm thấy công việc.', 1;
    IF @iNguoiDuyetId IS NOT NULL AND @iNguoiDuyetId = @nth THROW 50012, N'Người duyệt hoàn thành phải khác Người thực hiện.', 1;
    IF @iNguoiDuyetId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iNguoiDuyetId AND ISNULL(IsDeleted, 0) = 0) THROW 50013, N'Người duyệt không hợp lệ.', 1;
    MERGE dbo.DUAN_QUANLYCONGVIEC_DUYETHT t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
    WHEN MATCHED THEN UPDATE SET NguoiDuyetId = @iNguoiDuyetId, NgayGan = GETDATE(), NguoiGan = @iUserName
    WHEN NOT MATCHED THEN INSERT (CongViecId, NguoiDuyetId, NgayGan, NguoiGan) VALUES (@iCongViecId, @iNguoiDuyetId, GETDATE(), @iUserName);
    EXEC dbo.sp_QCV_DUYETHT_Lay @iCongViecId, @iUserName;
END
GO
/* Ghi giờ công của người duyệt khi duyệt hoàn thành (gọi ngay khi lưu trạng thái Hoàn thành thành công).
   Lần duyệt lại cùng việc: cập nhật số giờ của việc con đã có (giờ đã được Duyệt giờ công thì không sửa nữa). */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_GhiGio
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iSoGio decimal(6, 2),
    @iNoiDung nvarchar(1000) = NULL, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @ten nvarchar(500), @da uniqueidentifier, @gd uniqueidentifier, @nth uniqueidentifier, @tt int;
    SELECT @ten = TenCongViec, @da = DuAnId, @gd = GiaiDoanId, @nth = NguoiThucHienId, @tt = TrangThaiId
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @ten IS NULL THROW 50021, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL THROW 50022, N'Không xác định được tài khoản.', 1;
    IF @me = @nth THROW 50023, N'Người thực hiện không tự ghi giờ duyệt hoàn thành cho việc của mình.', 1;
    -- Giờ duyệt hoàn thành là CÔNG CỦA CHÍNH NGƯỜI DUYỆT HOÀN THÀNH (được chọn hoặc mặc định) — người khác không ghi được.
    -- Việc chưa xác định được người duyệt (không có quản lý/trưởng phòng) thì CEO là người duyệt.
    DECLARE @nd uniqueidentifier, @tenNd nvarchar(300), @tenNth nvarchar(300);
    SELECT @nd = COALESCE(d.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(@nth)) FROM (SELECT 1 x) z LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = @iCongViecId;
    IF NOT (@me = @nd OR (@nd IS NULL AND @iUserName = 'ceo'))
    BEGIN
        SELECT @tenNd = LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @nd;
        DECLARE @tb nvarchar(400) = N'Chỉ người duyệt hoàn thành (' + ISNULL(@tenNd, N'CEO') + N') mới ghi giờ duyệt hoàn thành cho việc này.';
        THROW 50026, @tb, 1;
    END
    SELECT @tenNd = LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @me;
    SELECT @tenNth = LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @nth;
    IF @iSoGio IS NULL OR @iSoGio < 0 OR @iSoGio > 24 THROW 50024, N'Số giờ duyệt phải từ 0 đến 24.', 1;
    -- Giờ của người duyệt nằm trong giờ công khoán của việc chính — không được vượt phần còn lại
    DECLARE @conLai decimal(9, 2), @khoan decimal(9, 2);
    SELECT @conLai = GioConLai, @khoan = GioKhoan FROM dbo.fn_QCV_GioKhoan(@iCongViecId);
    IF @conLai IS NOT NULL AND @iSoGio > @conLai
    BEGIN
        DECLARE @tbKhoan nvarchar(400) = CONCAT(N'Giờ của bạn (', FORMAT(@iSoGio, '0.##'), N') vượt giờ công khoán còn lại của việc chính (còn ', FORMAT(@conLai, '0.##'), N' / khoán ', FORMAT(@khoan, '0.##'), N' giờ).');
        THROW 50027, @tbKhoan, 1;
    END

    DECLARE @cv uniqueidentifier, @ct uniqueidentifier, @daDuyetGio bit = 0;
    SELECT @cv = d.CongViecDuyetId, @ct = d.ChiTietDuyetId FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT d
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecDuyetId AND ISNULL(c.IsDeleted, 0) = 0
    WHERE d.CongViecId = @iCongViecId;
    IF @ct IS NOT NULL SELECT @daDuyetGio = ISNULL(DuyetGio, 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE Id = @ct;
    IF @daDuyetGio = 1 THROW 50025, N'Giờ duyệt hoàn thành của việc này đã được duyệt giờ công, không sửa được.', 1;

    BEGIN TRAN;
    IF @iSoGio > 0 AND @cv IS NULL
    BEGIN
        SET @cv = NEWID(); SET @ct = NEWID();
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, GiaiDoanId, ParentId, GhiChu, NguoiThucHienId, AssignTo, TrangThaiId,
                                             DuKienTuNgay, DuKienDenNgay, ThucTeTuNgay, ThucTeDenNgay, GioCongDuKien, SoGioThucTe, SoGioCong, TienDo,
                                             NgayHoanThanh, NgayTao, NguoiTao, IsActived, IsDeleted, IsXacNhan, LAT, LON)
        VALUES (@cv, LEFT(N'Duyệt hoàn thành: ' + @ten, 500), @da, @gd, @iCongViecId,
                LEFT(N'Công của người duyệt hoàn thành ' + ISNULL(@tenNd, @iUserName) + N' (chính người duyệt, không phải của người thực hiện ' + ISNULL(@tenNth, N'') + N') — tự sinh khi duyệt hoàn thành công việc chính. ' + ISNULL(@iNoiDung, N''), 4000), @me, @me, 6,
                GETDATE(), GETDATE(), GETDATE(), GETDATE(), @iSoGio, @iSoGio, 0, 100, GETDATE(), GETDATE(), @iUserName, 1, 0, 0, @iLAT, @iLON);
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, NgayTao, NguoiTao, IsActived, IsDeleted, IsOT, LAT, LON)
        VALUES (@ct, LEFT(N'Công duyệt hoàn thành của ' + ISNULL(@tenNd, @iUserName) + ISNULL(N': ' + NULLIF(@iNoiDung, N''), N''), 500), @iSoGio, GETDATE(), @cv, 6, GETDATE(), @iUserName, 1, 0, 0, @iLAT, @iLON);
    END
    ELSE IF @cv IS NOT NULL
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET SET SoGioCong = @iSoGio, TenCongViecCon = LEFT(N'Công duyệt hoàn thành của ' + ISNULL(@tenNd, @iUserName) + ISNULL(N': ' + NULLIF(@iNoiDung, N''), N''), 500),
               IsDeleted = CASE WHEN @iSoGio = 0 THEN 1 ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @ct;
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET GioCongDuKien = @iSoGio, SoGioThucTe = @iSoGio, IsDeleted = CASE WHEN @iSoGio = 0 THEN 1 ELSE 0 END,
               NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @cv;
        IF @iSoGio = 0 SELECT @cv = NULL, @ct = NULL;
    END
    MERGE dbo.DUAN_QUANLYCONGVIEC_DUYETHT t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
    WHEN MATCHED THEN UPDATE SET NgayDuyet = GETDATE(), NguoiDuyetThucTeId = @me, SoGioDuyet = @iSoGio, NoiDungDuyet = @iNoiDung, CongViecDuyetId = @cv, ChiTietDuyetId = @ct
    WHEN NOT MATCHED THEN INSERT (CongViecId, NgayDuyet, NguoiDuyetThucTeId, SoGioDuyet, NoiDungDuyet, CongViecDuyetId, ChiTietDuyetId)
         VALUES (@iCongViecId, GETDATE(), @me, @iSoGio, @iNoiDung, @cv, @ct);
    COMMIT;
    EXEC dbo.sp_QCV_DUYETHT_Lay @iCongViecId, @iUserName;
END
GO
/* ---------- (C) DUYỆT NHANH (không mở chi tiết) — 30/11/2026 ----------
   Điều kiện giống popup: người duyệt ≠ người thực hiện; có quyền (CEO / người duyệt HT / quản lý trực tiếp / quản lý ngoài phòng);
   có chi tiết và tất cả Hoàn thành; kiểm thử hiệu lực (lỗi không phải cha của lỗi khác) đều đã test và đạt
   (không lỗi, hoặc đã đóng TrangThaiId=1, hoặc LoaiKetQuaId 3/4) — cùng quy tắc qlcvWorkflowDecision của PopupDetail. */
CREATE OR ALTER FUNCTION dbo.fn_QCV_TinhTrangDuyet (@CongViecId uniqueidentifier)
RETURNS TABLE
AS RETURN
    SELECT ch.SoChiTiet, ch.SoXong, ch.TongGio, t.SoTest, t.SoTestDat, t.SoLoiMo,
           CASE WHEN ch.SoChiTiet = 0 THEN N'Chưa có công việc chi tiết'
                WHEN ch.SoXong < ch.SoChiTiet THEN CONCAT(N'Còn ', ch.SoChiTiet - ch.SoXong, N' chi tiết chưa hoàn thành')
                WHEN t.SoLoiMo > 0 THEN CONCAT(N'Còn ', t.SoLoiMo, N' lỗi chưa xử lý/kiểm thử lại')
                WHEN t.SoTest > t.SoTestDat THEN CONCAT(N'Còn ', t.SoTest - t.SoTestDat, N' kiểm thử chưa đạt')
           END ChuaSanSang
    FROM (SELECT COUNT(*) SoChiTiet, SUM(CASE WHEN ct.TrangThaiId = 6 THEN 1 ELSE 0 END) SoXong, ISNULL(SUM(ct.SoGioCong), 0) TongGio
          FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = @CongViecId AND ISNULL(ct.IsDeleted, 0) = 0) ch
    CROSS JOIN (
        SELECT COUNT(*) SoTest,
               -- TrangThaiXuLyId 5 (đang sửa lỗi) / 4 (chờ test lại) = CHƯA đạt dù bit TrangThaiId = 1 (SP gốc ghi 5/4 vào cột bit)
               SUM(CASE WHEN ISNULL(l.TrangThaiXuLyId, 0) = 6 OR (ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4, 5) AND l.NgayTest IS NOT NULL
                         AND (ISNULL(l.IsCoLoi, 0) = 0 OR ISNULL(l.TrangThaiId, 0) = 1 OR l.LoaiKetQuaId IN (3, 4))) THEN 1 ELSE 0 END) SoTestDat,
               SUM(CASE WHEN ISNULL(l.TrangThaiXuLyId, 0) = 5
                         OR (ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4, 6) AND ISNULL(l.IsCoLoi, 0) = 1 AND ISNULL(l.TrangThaiId, 0) <> 1
                             AND (l.NgayFix IS NULL OR (l.NgayTest IS NOT NULL AND l.NgayTest >= l.NgayFix))) THEN 1 ELSE 0 END) SoLoiMo
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
        WHERE l.CongViecId = @CongViecId AND ISNULL(l.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI c WHERE c.ParentLoiId = l.Id AND ISNULL(c.IsDeleted, 0) = 0)) t;
GO
CREATE OR ALTER FUNCTION dbo.fn_QCV_CoQuyenDuyet (@CongViecId uniqueidentifier, @UserName varchar(256))
RETURNS bit
AS
BEGIN
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0), @nth uniqueidentifier, @nd uniqueidentifier;
    SELECT @nth = cv.NguoiThucHienId, @nd = COALESCE(d.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(cv.NguoiThucHienId))
    FROM dbo.DUAN_QUANLYCONGVIEC cv LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = cv.Id WHERE cv.Id = @CongViecId;
    IF @me IS NULL OR @me = @nth RETURN 0;
    IF @UserName = 'ceo' OR @me = @nd
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @nth AND NguoiQuanLyId = @me)
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY WHERE TaiKhoanId = @nth AND NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0) RETURN 1;
    RETURN 0;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_DuyetNhanh
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iSoGio decimal(6, 2) = NULL,
    @iNoiDung nvarchar(1000) = NULL, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @nth uniqueidentifier, @ten nvarchar(500), @lydo nvarchar(200), @at uniqueidentifier;
    SELECT @tt = TrangThaiId, @nth = NguoiThucHienId, @ten = TenCongViec, @at = AssignTo FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @ten IS NULL THROW 50031, N'Không tìm thấy công việc.', 1;
    -- Duyệt nhanh: CHỈ người đang được chuyển xử lý (AssignTo) của công việc (yêu cầu người dùng 30/11/2026)
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50035, N'Chỉ người đang được chuyển xử lý (AssignTo) mới duyệt nhanh việc này — người thực hiện cần "Chuyển xử lý đến" bạn.', 1;
    IF @tt = 6 THROW 50032, N'Công việc đã hoàn thành.', 1;
    IF dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 0 THROW 50033, N'Bạn không có quyền duyệt hoàn thành việc này (phải là người duyệt/quản lý và khác Người thực hiện).', 1;
    SELECT @lydo = ChuaSanSang FROM dbo.fn_QCV_TinhTrangDuyet(@iCongViecId);
    IF @lydo IS NOT NULL THROW 50034, @lydo, 1;
    IF @iSoGio IS NULL SELECT @iSoGio = CAST(ROUND(CASE WHEN TongGio * 0.1 < 0.25 THEN 0.25 WHEN TongGio * 0.1 > 2 THEN 2 ELSE TongGio * 0.1 END * 4, 0) / 4 AS decimal(6, 2)) FROM dbo.fn_QCV_TinhTrangDuyet(@iCongViecId);
    DECLARE @conLaiN decimal(9, 2), @khoanN decimal(9, 2); SELECT @conLaiN = GioConLai, @khoanN = GioKhoan FROM dbo.fn_QCV_GioKhoan(@iCongViecId);
    IF @conLaiN IS NOT NULL AND @iSoGio > @conLaiN
    BEGIN
        DECLARE @tbN nvarchar(400) = CONCAT(N'Giờ của bạn (', FORMAT(@iSoGio, '0.##'), N') vượt giờ công khoán còn lại của việc chính (còn ', FORMAT(@conLaiN, '0.##'), N' / khoán ', FORMAT(@khoanN, '0.##'), N' giờ) — giảm giờ hoặc nhập 0.');
        THROW 50036, @tbN, 1;
    END

    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC
       SET TrangThaiId = 6, IsXacNhan = 1, AssignTo = NguoiThucHienId, NgayHoanThanh = ISNULL(NgayHoanThanh, GETDATE()),
           ThucTeDenNgay = ISNULL(ThucTeDenNgay, GETDATE()), NgaySua = GETDATE(), NguoiSua = @iUserName   -- cùng các cột sp_HoanThanhViecChinh + AssignTo như Update(IsDuyet)
     WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, 6, @nth, LEFT(CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → 6 (duyệt hoàn thành nhanh) bởi ', @iUserName, ISNULL(N': ' + NULLIF(@iNoiDung, N''), N'')), 1000), @me, GETDATE());
    COMMIT;
    -- Giờ duyệt chỉ ghi khi người bấm duyệt là CHÍNH người duyệt hoàn thành; quản lý khác/CEO duyệt hộ thì không ghi giờ
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = cv.Id
               CROSS APPLY (SELECT COALESCE(d.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(cv.NguoiThucHienId)) nd) x
               WHERE cv.Id = @iCongViecId AND (x.nd = @me OR (x.nd IS NULL AND @iUserName = 'ceo')))
        EXEC dbo.sp_QCV_DUYETHT_GhiGio @iCongViecId, @iUserName, @iSoGio, @iNoiDung, @iLAT, @iLON;
    ELSE
    BEGIN
        MERGE dbo.DUAN_QUANLYCONGVIEC_DUYETHT t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
        WHEN MATCHED THEN UPDATE SET NgayDuyet = GETDATE(), NguoiDuyetThucTeId = @me, NoiDungDuyet = @iNoiDung
        WHEN NOT MATCHED THEN INSERT (CongViecId, NgayDuyet, NguoiDuyetThucTeId, NoiDungDuyet) VALUES (@iCongViecId, GETDATE(), @me, @iNoiDung);
        EXEC dbo.sp_QCV_DUYETHT_Lay @iCongViecId, @iUserName;
    END
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_TraLai @iCongViecId uniqueidentifier, @iUserName varchar(256), @iLyDo nvarchar(1000)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @nth uniqueidentifier, @at uniqueidentifier;
    SELECT @tt = TrangThaiId, @nth = NguoiThucHienId, @at = AssignTo FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @tt IS NULL THROW 50041, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50045, N'Chỉ người đang được chuyển xử lý (AssignTo) mới trả lại nhanh việc này.', 1;
    IF @tt = 6 THROW 50042, N'Công việc đã hoàn thành — mở chi tiết để mở khoá nếu cần.', 1;
    IF NULLIF(LTRIM(@iLyDo), N'') IS NULL THROW 50043, N'Nhập lý do trả lại.', 1;
    IF dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 0 THROW 50044, N'Bạn không có quyền trả lại việc này.', 1;
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET TrangThaiId = 3, AssignTo = NguoiThucHienId, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, 3, @nth, LEFT(CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → 3 (trả lại khi duyệt hoàn thành) bởi ', @iUserName, N': ', @iLyDo), 1000), @me, GETDATE());
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_PHANHOI (Id, ParentId, LienKetId, NguoiGuiId, NgayGui, NoiDungHtml, IsDeleted)
    VALUES (NEWID(), NULL, @iCongViecId, @me, GETDATE(), N'<p><b>↩ Trả lại khi duyệt hoàn thành:</b> ' + REPLACE(REPLACE(@iLyDo, N'<', N'&lt;'), N'>', N'&gt;') + N'</p>', 0);
    COMMIT;
    SELECT CAST(1 AS bit) Ok;
END
GO
/* Danh sách duyệt (bản đầy đủ cho màn duyệt nhanh): thêm giờ gợi ý, kiểm thử, lý do chưa sẵn sàng, quyền duyệt */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_CuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    ;WITH ung AS (   -- lọc trạng thái trước rồi mới tính người duyệt (nhanh)
        SELECT cv.Id, cv.TenCongViec, cv.DuAnId, cv.TrangThaiId, cv.DuKienDenNgay, cv.NguoiThucHienId, cv.NgayHoanThanh, cv.GioCongDuKien,
               cv.AssignTo, d.NguoiDuyetId, d.NgayDuyet, d.SoGioDuyet, d.NguoiDuyetThucTeId
        FROM dbo.DUAN_QUANLYCONGVIEC cv LEFT JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT d ON d.CongViecId = cv.Id
        WHERE @me IS NOT NULL AND ISNULL(cv.IsDeleted, 0) = 0 AND cv.ParentId IS NULL AND cv.NguoiThucHienId <> @me
          AND ((cv.TrangThaiId IN (3, 4, 5) AND cv.AssignTo = @me)       -- chờ duyệt: chỉ việc đang chuyển xử lý (AssignTo) cho tôi
               OR (cv.TrangThaiId = 6 AND d.NguoiDuyetThucTeId = @me AND d.NgayDuyet >= DATEADD(day, -30, GETDATE())))
    )
    SELECT TOP (300) u.Id, u.TenCongViec, da.TenDuAn, u.TrangThaiId, st.TenGoi TenTrangThai, u.DuKienDenNgay, u.GioCongDuKien,
           LTRIM(CONCAT(th.HoLot, N' ', th.Ten)) TenNguoiThucHien,
           CASE WHEN u.NguoiDuyetId IS NOT NULL THEN 'CHON' ELSE 'MACDINH' END Nguon,
           u.NgayDuyet, u.SoGioDuyet, k.SoChiTiet, k.SoXong, k.TongGio, k.SoTest, k.SoTestDat, k.SoLoiMo,
           COALESCE(k.ChuaSanSang, CASE WHEN u.TrangThaiId <> 6 AND dbo.fn_QCV_CoQuyenDuyet(u.Id, @iUserName) = 0
                THEN N'Bạn là người xử lý (AssignTo) nhưng không có quyền duyệt hoàn thành — chuyển cho quản lý/người duyệt' END) ChuaSanSang,
           CAST(CASE WHEN COALESCE(u.NguoiDuyetId, dbo.fn_QCV_NguoiDuyetMacDinh(u.NguoiThucHienId)) = @me THEN 1 ELSE 0 END AS bit) LaNguoiDuyet,
           CAST(FLOOR(CASE WHEN kh.GioConLai IS NOT NULL AND kh.GioConLai < x2.GoiY THEN kh.GioConLai ELSE x2.GoiY END * 4) / 4 AS decimal(6, 2)) GioDeXuat,
           kh.GioKhoan, kh.GioDaDung, kh.GioConLai,
           CASE WHEN u.TrangThaiId = 6 THEN 'DADUYET' ELSE 'CHO' END Nhom
    FROM ung u
    CROSS APPLY dbo.fn_QCV_TinhTrangDuyet(u.Id) k
    CROSS APPLY (SELECT ROUND(CASE WHEN k.TongGio * 0.1 < 0.25 THEN 0.25 WHEN k.TongGio * 0.1 > 2 THEN 2 ELSE k.TongGio * 0.1 END * 4, 0) / 4 GoiY) x2
    OUTER APPLY dbo.fn_QCV_GioKhoan(u.Id) kh
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = u.DuAnId
    LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = u.TrangThaiId
    LEFT JOIN dbo.TAIKHOAN th ON th.Id = u.NguoiThucHienId
    WHERE (u.TrangThaiId IN (4, 5) OR u.TrangThaiId = 6 OR (u.TrangThaiId = 3 AND k.SoChiTiet > 0 AND k.SoChiTiet = k.SoXong))
    ORDER BY CASE WHEN u.TrangThaiId = 6 THEN 1 ELSE 0 END, CASE WHEN k.ChuaSanSang IS NULL THEN 0 ELSE 1 END, u.DuKienDenNgay;
END
GO
/* ---------- (D) DANH MỤC VỊ TRÍ BẢN ĐỒ (30/11/2026) ----------
   HT_VITRI_MACDINH mở rộng: Loai CONGTY | KHACHHANG | DUAN | NHA; RefId = DM_CHUDAUTU.Id / DUAN_QUANLYDUAN.Id (CONGTY vẫn dùng DonViId, NHA dùng TaiKhoanId).
   Không đổi bảng gốc (DM_DONVI, DM_CHUDAUTU, DUAN_QUANLYDUAN) → không phải sinh lại entity. */
IF COL_LENGTH('dbo.HT_VITRI_MACDINH', 'RefId') IS NULL ALTER TABLE dbo.HT_VITRI_MACDINH ADD RefId uniqueidentifier NULL;
GO
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_Loai' AND definition NOT LIKE '%KHACHHANG%')
    ALTER TABLE dbo.HT_VITRI_MACDINH DROP CONSTRAINT CK_HT_VITRI_MACDINH_Loai;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_HT_VITRI_MACDINH_Loai')
    ALTER TABLE dbo.HT_VITRI_MACDINH ADD CONSTRAINT CK_HT_VITRI_MACDINH_Loai CHECK (Loai IN ('CONGTY', 'KHACHHANG', 'DUAN', 'NHA'));
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HT_VITRI_MACDINH_REF' AND object_id = OBJECT_ID('dbo.HT_VITRI_MACDINH'))
    CREATE UNIQUE INDEX UX_HT_VITRI_MACDINH_REF ON dbo.HT_VITRI_MACDINH (Loai, RefId) WHERE RefId IS NOT NULL;
GO
/* Danh sách địa điểm để quản lý toạ độ: công ty/đơn vị, khách hàng, dự án, nhà của tôi */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_DanhSach @iUserName varchar(256), @iLoai varchar(10) = NULL, @iTim nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tim nvarchar(202) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
    SELECT TOP (2000) x.* FROM (
        SELECT 'CONGTY' Loai, d.Id RefId, NULL Ma, d.TenGoi Ten, d.DiaChi DiaChiGoc, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.DM_DONVI d LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'CONGTY' AND v.DonViId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'KHACHHANG', k.Id, k.MaToChuc, k.TenToChuc, k.DiaChi, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.DM_CHUDAUTU k LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'KHACHHANG' AND v.RefId = k.Id
        WHERE ISNULL(k.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'DUAN', a.Id, a.MaDuAn, a.TenDuAn, a.DieuKienTrienKhai_DiaChi, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM dbo.DUAN_QUANLYDUAN a LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'DUAN' AND v.RefId = a.Id
        WHERE ISNULL(a.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'NHA', @me, NULL, N'Nhà của tôi', NULL, v.DiaChi, v.LAT, v.LON, v.BanKinhM, v.NgaySua, v.NguoiSua
        FROM (SELECT 1 x) z LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'NHA' AND v.TaiKhoanId = @me
        WHERE @me IS NOT NULL
    ) x
    WHERE (@iLoai IS NULL OR x.Loai = @iLoai) AND (@tim IS NULL OR x.Ten LIKE @tim OR x.Ma LIKE @tim OR x.DiaChiGoc LIKE @tim OR x.DiaChi LIKE @tim)
    ORDER BY CASE x.Loai WHEN 'CONGTY' THEN 0 WHEN 'NHA' THEN 1 WHEN 'DUAN' THEN 2 ELSE 3 END, CASE WHEN x.LAT IS NULL THEN 1 ELSE 0 END, x.Ten;
    SELECT dbo.fn_QCV_LaQuanTri(@iUserName) LaQuanTri;
END
GO
/* Lưu/xoá toạ độ một địa điểm. CONGTY: CEO/quản trị; NHA: của chính mình; KHACHHANG/DUAN: kiểm quyền ở FE (quyền sửa Quản lý công việc). */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_LuuMuc
    @iUserName varchar(256), @iLoai varchar(10), @iRefId uniqueidentifier, @iLAT decimal(12, 8) = NULL, @iLON decimal(12, 8) = NULL,
    @iDiaChi nvarchar(500) = NULL, @iBanKinhM int = NULL, @iXoa bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50051, N'Không xác định được tài khoản.', 1;
    IF @iLoai NOT IN ('CONGTY', 'KHACHHANG', 'DUAN', 'NHA') THROW 50052, N'Loại vị trí không hợp lệ.', 1;
    IF @iLoai = 'CONGTY' AND dbo.fn_QCV_LaQuanTri(@iUserName) = 0 THROW 50053, N'Chỉ CEO hoặc quản trị được sửa vị trí công ty.', 1;
    IF @iLoai = 'NHA' SET @iRefId = @me;
    IF ISNULL(@iXoa, 0) = 0 AND (@iLAT IS NULL OR @iLON IS NULL OR ABS(@iLAT) > 90 OR ABS(@iLON) > 180 OR (@iLAT = 0 AND @iLON = 0)) THROW 50054, N'Toạ độ không hợp lệ.', 1;
    IF @iLoai = 'KHACHHANG' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId) THROW 50055, N'Không tìm thấy khách hàng.', 1;
    IF @iLoai = 'DUAN' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) THROW 50056, N'Không tìm thấy dự án.', 1;
    IF @iLoai = 'CONGTY' AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @iRefId) THROW 50057, N'Không tìm thấy đơn vị.', 1;

    DECLARE @id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.HT_VITRI_MACDINH WHERE Loai = @iLoai
        AND ((@iLoai = 'CONGTY' AND DonViId = @iRefId) OR (@iLoai = 'NHA' AND TaiKhoanId = @iRefId) OR (@iLoai IN ('KHACHHANG', 'DUAN') AND RefId = @iRefId)));
    IF ISNULL(@iXoa, 0) = 1 BEGIN DELETE FROM dbo.HT_VITRI_MACDINH WHERE Id = @id; SELECT CAST(1 AS bit) Ok; RETURN; END
    DECLARE @ten nvarchar(200) = CASE @iLoai WHEN 'CONGTY' THEN (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @iRefId)
        WHEN 'KHACHHANG' THEN (SELECT LEFT(TenToChuc, 200) FROM dbo.DM_CHUDAUTU WHERE Id = @iRefId)
        WHEN 'DUAN' THEN (SELECT LEFT(TenDuAn, 200) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iRefId) ELSE N'Nhà' END;
    IF @id IS NULL
        INSERT INTO dbo.HT_VITRI_MACDINH (Loai, DonViId, TaiKhoanId, RefId, Ten, DiaChi, LAT, LON, BanKinhM, NguoiSua)
        VALUES (@iLoai, CASE WHEN @iLoai = 'CONGTY' THEN @iRefId END, CASE WHEN @iLoai = 'NHA' THEN @iRefId END,
                CASE WHEN @iLoai IN ('KHACHHANG', 'DUAN') THEN @iRefId END, @ten, @iDiaChi, @iLAT, @iLON, ISNULL(@iBanKinhM, 200), @iUserName);
    ELSE
        UPDATE dbo.HT_VITRI_MACDINH SET LAT = @iLAT, LON = @iLON, Ten = @ten, DiaChi = ISNULL(@iDiaChi, DiaChi), BanKinhM = ISNULL(@iBanKinhM, BanKinhM),
               NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @id;
    SELECT CAST(1 AS bit) Ok;
END
GO
/* Gợi ý vị trí khi lưu (thay bản ở mục A): thêm Khách hàng và Dự án của dự án đang chọn (@iDuAnId) */
CREATE OR ALTER PROCEDURE dbo.sp_VITRI_GoiY @iUserName varchar(256), @iDuAnId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @dv uniqueidentifier, @kh uniqueidentifier;
    SELECT @me = Id, @dv = DonViId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    SELECT @kh = ChuDauTuId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
    DECLARE @homNay date = CAST(GETDATE() AS date);
    ;WITH ct AS (
        SELECT TOP (1) v.Ten, v.DiaChi, v.LAT, v.LON FROM dbo.HT_VITRI_MACDINH v
        WHERE v.Loai = 'CONGTY' ORDER BY CASE WHEN v.DonViId = @dv THEN 0 WHEN v.DonViId IS NULL THEN 1 ELSE 2 END, v.NgaySua DESC
    ), ht AS (
        SELECT TOP (1) c.IsChamCongTaiHienTruong, COALESCE(c.LAT_RA, c.LAT) LAT, COALESCE(c.LON_RA, c.LON) LON,
               CASE WHEN c.LAT_RA IS NOT NULL THEN c.GioRa ELSE c.GioVao END Luc
        FROM dbo.CHAMCONG c
        WHERE c.NhanVienId = @me AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayThang AS date) = @homNay AND c.LAT IS NOT NULL
        ORDER BY ISNULL(c.IsChamCongTaiHienTruong, 0) DESC, c.NgayTao DESC
    )
    SELECT 'KHACHHANG' Loai, COALESCE(v.Ten, k.TenToChuc) Ten, v.LAT, v.LON, COALESCE(v.DiaChi, k.DiaChi) MoTa, CAST(CASE WHEN v.LAT IS NULL THEN 0 ELSE 1 END AS bit) CoSan, k.Id RefId
    FROM dbo.DM_CHUDAUTU k LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'KHACHHANG' AND v.RefId = k.Id WHERE k.Id = @kh
    UNION ALL
    SELECT 'DUAN', COALESCE(v.Ten, a.TenDuAn), v.LAT, v.LON, COALESCE(v.DiaChi, a.DieuKienTrienKhai_DiaChi), CAST(CASE WHEN v.LAT IS NULL THEN 0 ELSE 1 END AS bit), a.Id
    FROM dbo.DUAN_QUANLYDUAN a LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'DUAN' AND v.RefId = a.Id WHERE a.Id = @iDuAnId
    UNION ALL
    SELECT 'CONGTY', COALESCE((SELECT TOP 1 Ten FROM ct), (SELECT TenGoi FROM dbo.DM_DONVI WHERE Id = @dv), N'Công ty'),
           (SELECT LAT FROM ct), (SELECT LON FROM ct), (SELECT DiaChi FROM ct), CAST(CASE WHEN EXISTS (SELECT 1 FROM ct) THEN 1 ELSE 0 END AS bit), @dv
    UNION ALL
    SELECT 'HIENTRUONG', N'Hiện trường', (SELECT LAT FROM ht), (SELECT LON FROM ht),
           (SELECT CASE WHEN IsChamCongTaiHienTruong = 1 THEN N'Chấm công hiện trường ' ELSE N'Chấm công ' END + CONVERT(varchar(5), Luc, 108) FROM ht),
           CAST(CASE WHEN EXISTS (SELECT 1 FROM ht) THEN 1 ELSE 0 END AS bit), NULL
    UNION ALL
    SELECT 'NHA', N'Nhà', v.LAT, v.LON, v.DiaChi, CAST(CASE WHEN v.Id IS NULL THEN 0 ELSE 1 END AS bit), @me
    FROM (SELECT 1 x) d LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'NHA' AND v.TaiKhoanId = @me;

    SELECT dbo.fn_QCV_LaQuanTri(@iUserName) LaQuanTri;
END
GO
/* ---------- (E) HỘP DUYỆT: DUYỆT MỚI (xác nhận công việc mới giao) — 30/11/2026 ----------
   Cùng quy tắc BE (QUANLYCONGVIECService.Update): người duyệt là CEO / quản lý trực tiếp / quản lý ngoài phòng / người duyệt HT của người thực hiện,
   khác người thực hiện → IsXacNhan = 1, AssignTo = NguoiThucHienId, Chưa phân công (1) → Đã phân công (2); ghi lịch sử [XACNHAN]/[TRANGTHAI]. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_MoiCuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    SELECT TOP (300) cv.Id, cv.TenCongViec, da.TenDuAn, cv.TrangThaiId, cv.DuKienTuNgay, cv.DuKienDenNgay, cv.GioCongDuKien, cv.NgayTao, cv.NguoiTao,
           LTRIM(CONCAT(th.HoLot, N' ', th.Ten)) TenNguoiThucHien, LTRIM(CONCAT(kt.HoLot, N' ', kt.Ten)) TenNguoiKiemTra,
           CASE WHEN cv.NguoiThucHienId IS NULL THEN N'Chưa có Người thực hiện — mở chi tiết để phân công'
                WHEN dbo.fn_QCV_CoQuyenDuyet(cv.Id, @iUserName) = 0 THEN N'Bạn là người xử lý (AssignTo) nhưng không có quyền phê duyệt — chuyển cho quản lý' END ChuaSanSang
    FROM dbo.DUAN_QUANLYCONGVIEC cv
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = cv.DuAnId
    LEFT JOIN dbo.TAIKHOAN th ON th.Id = cv.NguoiThucHienId
    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = cv.NguoiKiemTraId
    WHERE @me IS NOT NULL AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(cv.IsXacNhan, 0) = 0 AND ISNULL(cv.TrangThaiId, 1) <> 6
      AND ISNULL(cv.NguoiThucHienId, '00000000-0000-0000-0000-000000000000') <> @me
      AND cv.AssignTo = @me   -- chỉ việc đang chuyển xử lý (AssignTo) cho tôi
    ORDER BY cv.NgayTao DESC;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_Moi @iCongViecId uniqueidentifier, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @nth uniqueidentifier, @kt uniqueidentifier, @xn bit, @co bit, @at uniqueidentifier;
    SELECT @tt = TrangThaiId, @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @xn = ISNULL(IsXacNhan, 0), @co = 1, @at = AssignTo
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50061, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50065, N'Chỉ người đang được chuyển xử lý (AssignTo) mới phê duyệt nhanh việc này.', 1;
    IF @xn = 1 THROW 50062, N'Công việc đã được duyệt (xác nhận) trước đó.', 1;
    IF @nth IS NULL THROW 50063, N'Chưa có Người thực hiện — mở chi tiết để phân công rồi phê duyệt.', 1;
    IF dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 0 THROW 50064, N'Bạn không có quyền phê duyệt việc này (phải là quản lý/người duyệt và khác Người thực hiện).', 1;
    DECLARE @moi int = CASE WHEN ISNULL(@tt, 1) <= 1 THEN 2 ELSE @tt END;
    BEGIN TRAN;
    -- như popup (qlcvApplyTransferDefaults): Người kiểm tra trống → người duyệt
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET IsXacNhan = 1, AssignTo = NguoiThucHienId, TrangThaiId = @moi, NguoiKiemTraId = ISNULL(NguoiKiemTraId, @me),
           NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
    SET @kt = ISNULL(@kt, @me);
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[XACNHAN] Xác nhận công việc (duyệt nhanh) bởi ', @iUserName, N'.'), @me, GETDATE());
    IF ISNULL(@tt, 0) <> @moi
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
        VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → ', @moi, N' (duyệt nhanh) bởi ', @iUserName, N'.'), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok;
END
GO
/* Quyền duyệt giờ 1 dòng chi tiết — y hệt điều kiện của sp_DUAN_GIOCONG_GetList / sp_DUAN_GIOCONG_Duyet (màn Duyệt giờ công):
   ceo · chủ trì dự án · người kiểm tra công việc · quản lý trực tiếp / ngoài phòng của người ghi giờ; không tự duyệt giờ của mình. */
CREATE OR ALTER FUNCTION dbo.fn_QCV_DuocDuyetGio (@ChiTietId uniqueidentifier, @Me uniqueidentifier)
RETURNS bit
AS
BEGIN
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @Me AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF LOWER(LTRIM(RTRIM(@u))) = 'ceo' RETURN 1;
    RETURN (SELECT TOP 1 CASE WHEN CT.NguoiTao = @u THEN 0
                    WHEN DA.NguoiChuTriId = @Me OR CV.NguoiKiemTraId = @Me OR NG.NguoiQuanLyId = @Me
                      OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @Me AND q.TaiKhoanId = NG.Id AND ISNULL(q.IsDeleted, 0) = 0) THEN 1
                    ELSE 0 END
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
            LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
            LEFT JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
            WHERE CT.Id = @ChiTietId);
END
GO
/* Tình trạng 1 dòng kiểm thử/lỗi (giống qlcvWorkflowDecision): Đạt · Chờ test · Đã sửa, chờ test lại · Chờ sửa lỗi */
CREATE OR ALTER FUNCTION dbo.fn_QCV_TinhTrangTest (@LoiId uniqueidentifier)
RETURNS nvarchar(40)
AS
BEGIN
    RETURN (SELECT CASE
        WHEN ISNULL(l.TrangThaiXuLyId, 0) = 6 THEN N'Đạt'
        WHEN ISNULL(l.TrangThaiXuLyId, 0) = 5 THEN N'Chờ sửa lỗi'
        WHEN ISNULL(l.TrangThaiXuLyId, 0) = 4 THEN N'Đã sửa, chờ test lại'
        WHEN l.NgayTest IS NOT NULL AND (ISNULL(l.IsCoLoi, 0) = 0 OR ISNULL(l.TrangThaiId, 0) = 1 OR l.LoaiKetQuaId IN (3, 4)) THEN N'Đạt'
        WHEN l.NgayTest IS NULL THEN N'Chờ test'
        WHEN ISNULL(l.IsCoLoi, 0) = 1 AND l.NgayFix IS NOT NULL AND l.NgayFix > l.NgayTest THEN N'Đã sửa, chờ test lại'
        ELSE N'Chờ sửa lỗi' END
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.Id = @LoiId);
END
GO
/* ---------- (F) CHI TIẾT BÊN TRONG MỘT VIỆC CHÍNH (Hộp duyệt › mở rộng dòng) — 30/11/2026 ----------
   Loai CHITIET = DUAN_QUANLYCONGVIEC_CHITIET (duyệt = duyệt giờ công qua LuuDuyetGioCong, như màn Duyệt giờ công);
   Loai VIECCON = công việc con (ParentId) — chỉ xem/mở, duyệt theo luồng của chính việc con. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYETHT_ChiTiet @iCongViecId uniqueidentifier, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @laAT bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND AssignTo = @me) THEN 1 ELSE 0 END;
    SELECT 'CHITIET' Loai, ct.Id, ct.TenCongViecCon Ten, ct.SoGioCong, ct.TrangThaiId, st.TenGoi TenTrangThai, ISNULL(ct.DuyetGio, 0) DuyetGio,
           ct.NgayHoanThanh Ngay, ISNULL(ct.IsOT, 0) IsOT, ct.LyDoTraGio,
           -- chờ duyệt giờ + tôi là AssignTo của việc + có quyền duyệt giờ theo luồng Duyệt giờ công (fn_QCV_DuocDuyetGio)
           CAST(CASE WHEN @laAT = 1 AND ct.TrangThaiId = 6 AND ISNULL(ct.DuyetGio, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0
                      AND dbo.fn_QCV_DuocDuyetGio(ct.Id, @me) = 1 THEN 1 ELSE 0 END AS bit) ChoDuyetGio,
           CAST(NULL AS nvarchar(300)) TenNguoiThucHien
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = ct.TrangThaiId
    WHERE ct.CongViecId = @iCongViecId AND ISNULL(ct.IsDeleted, 0) = 0
    UNION ALL
    SELECT 'VIECCON', c.Id, c.TenCongViec, c.SoGioThucTe, c.TrangThaiId, st.TenGoi, NULL, c.NgayHoanThanh, NULL, NULL, CAST(0 AS bit),
           LTRIM(CONCAT(t.HoLot, N' ', t.Ten))
    FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = c.TrangThaiId LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
    WHERE c.ParentId = @iCongViecId AND ISNULL(c.IsDeleted, 0) = 0
    UNION ALL
    -- Kiểm thử / lỗi hiệu lực (không phải cha của lỗi khác) — cùng quy tắc fn_QCV_TinhTrangDuyet
    SELECT 'TEST', l.Id, ISNULL(l.TenGoi, N'Kiểm thử'), CAST(ISNULL(l.SoGioTest, 0) + ISNULL(l.SoGioFix, 0) AS float), NULL,
           x.TinhTrang, NULL, ISNULL(l.NgayTest, l.NgayTao), NULL, NULL, CAST(0 AS bit), LTRIM(CONCAT(kt.HoLot, N' ', kt.Ten))
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = l.NguoiKiemTraId
    CROSS APPLY (SELECT dbo.fn_QCV_TinhTrangTest(l.Id) TinhTrang) x
    WHERE l.CongViecId = @iCongViecId AND ISNULL(l.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI c2 WHERE c2.ParentLoiId = l.Id AND ISNULL(c2.IsDeleted, 0) = 0)
    ORDER BY 1, 8;
END
GO
/* ---------- (G) GIỜ VIỆC CHI TIẾT — CHỈ AssignTo (30/11/2026) ----------
   Danh sách: chi tiết chờ duyệt giờ của các việc đang chuyển xử lý (AssignTo) cho tôi, kèm quyền duyệt theo luồng Duyệt giờ công.
   Duyệt: lọc Id thuộc việc AssignTo = tôi rồi gọi NGUYÊN sp_DUAN_GIOCONG_Duyet (giữ quy tắc quyền, đợt thanh toán… của màn Duyệt giờ công). */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_GioCuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    SELECT TOP (500) CT.Id, CT.NgayHoanThanh Ngay, CT.NguoiTao UserName, LTRIM(RTRIM(ISNULL(NG.HoLot, '') + N' ' + ISNULL(NG.Ten, ''))) HoTen,
           CV.DuAnId, DA.MaDuAn, DA.TenDuAn, CV.Id CongViecId, CV.TenCongViec, CT.TenCongViecCon,
           CAST(ISNULL(CT.SoGioCong, 0) AS float) SoGioCong, CAST(ISNULL(CT.IsOT, 0) AS bit) IsOT, CAST(ISNULL(CT.DuyetGio, 0) AS int) DuyetGio,
           CAST(dbo.fn_QCV_DuocDuyetGio(CT.Id, @me) AS bit) DuocDuyet,
           CASE WHEN dbo.fn_QCV_DuocDuyetGio(CT.Id, @me) = 0 THEN N'Bạn là người xử lý (AssignTo) nhưng không có quyền duyệt giờ của người này' END ChuaSanSang
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
    WHERE @me IS NOT NULL AND CV.AssignTo = @me AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
      AND ISNULL(CT.DuyetGio, 0) = 0 AND CT.NguoiTao <> @iUserName
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0)
    ORDER BY HoTen, CT.NgayHoanThanh;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_GioNhanh @iUserName varchar(256), @iIds nvarchar(max), @iDuyet tinyint, @iLyDo nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50071, N'Không xác định được tài khoản.', 1;
    DECLARE @tong int, @hop nvarchar(max);
    SELECT @tong = COUNT(DISTINCT TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(value)))) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(value))) IS NOT NULL;
    SELECT @hop = STRING_AGG(CAST(CT.Id AS nvarchar(36)), ',')
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    WHERE CV.AssignTo = @me AND CT.Id IN (SELECT TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(value))) FROM STRING_SPLIT(@iIds, ','));
    IF @hop IS NULL THROW 50072, N'Chỉ duyệt nhanh được giờ chi tiết của các việc đang chuyển xử lý (AssignTo) cho bạn.', 1;
    DECLARE @kq TABLE (SoDong int, ThongBao nvarchar(500));
    INSERT INTO @kq EXEC dbo.sp_DUAN_GIOCONG_Duyet @iUserNameId = @me, @iIds = @hop, @iDuyet = @iDuyet, @iLyDo = @iLyDo;
    SELECT k.SoDong, LTRIM(CONCAT(k.ThongBao, CASE WHEN @tong > (LEN(@hop) + 1) / 37 THEN CONCAT(N' ', @tong - (LEN(@hop) + 1) / 37, N' dòng bỏ qua vì việc không chuyển xử lý (AssignTo) cho bạn.') END)) ThongBao FROM @kq k;
END
GO
/* ---------- (H) KIỂM THỬ · LỖI — CHỈ AssignTo (30/11/2026) ----------
   Theo đúng chuỗi xử lý lỗi/test sẵn có (DUAN_QUANLYCONGVIEC_LOI.TrangThaiXuLyId + các SP của QLCV Pro):
     CHOTEST (mới/gửi test lại) ─ Đạt → sp_DUAN_QUANLYCONGVIEC_LOI_PassTest
                               └ Trả lỗi → sp_QCV_Loi_TraLoiTest (XuLy = 5, trả về người sửa)
     CHOSUA  (đã trả lỗi, chưa fix) ─ Cập nhật fix → sp_QCV_Loi_CapNhatFix (TrangThaiId = 8) → Gửi test lại → sp_QCV_Loi_GuiLaiTest (XuLy = 4)
     DASUA   (đã fix, chưa gửi)   ─ Gửi test lại → sp_QCV_Loi_GuiLaiTest
   Quyền của từng bước giữ nguyên trong các SP gốc (sp_QCV_KiemTraQuyenXuLyFixVaTest …); ở đây chỉ thêm điều kiện việc đang AssignTo cho tôi. */
CREATE OR ALTER FUNCTION dbo.fn_QCV_BuocTest (@LoiId uniqueidentifier)
RETURNS varchar(10)
AS
BEGIN
    RETURN (SELECT CASE
        WHEN ISNULL(l.TrangThaiXuLyId, 0) = 6 OR dbo.fn_QCV_TinhTrangTest(l.Id) = N'Đạt' AND ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4, 5) THEN 'DAT'
        WHEN ISNULL(l.TrangThaiXuLyId, 0) = 5 AND l.NgayFix IS NOT NULL THEN 'DASUA'   -- đã CapNhatFix (TraLoiTest xoá NgayFix), chưa gửi test lại
        WHEN ISNULL(l.TrangThaiXuLyId, 0) = 5 OR (ISNULL(l.TrangThaiXuLyId, 0) NOT IN (4) AND dbo.fn_QCV_TinhTrangTest(l.Id) = N'Chờ sửa lỗi') THEN 'CHOSUA'
        ELSE 'CHOTEST' END
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.Id = @LoiId);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_TestCuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    SELECT TOP (500) l.Id, l.CongViecId, l.ChiTietCongViecId, cv.TenCongViec, ISNULL(l.TenGoi, N'Kiểm thử') TenTest, l.MoTa, da.TenDuAn,
           LTRIM(CONCAT(th.HoLot, N' ', th.Ten)) TenNguoiThucHien, LTRIM(CONCAT(kt.HoLot, N' ', kt.Ten)) TenNguoiKiemTra,
           LTRIM(CONCAT(xl.HoLot, N' ', xl.Ten)) TenNguoiSua, x.Buoc,
           CASE x.Buoc WHEN 'CHOTEST' THEN CASE WHEN ISNULL(l.TrangThaiXuLyId, 0) = 4 THEN N'Đã sửa, chờ test lại' ELSE N'Chờ test' END
                       WHEN 'CHOSUA' THEN N'Bị trả lỗi, chờ sửa' WHEN 'DASUA' THEN N'Đã sửa, chưa gửi test lại' END TinhTrang,
           l.NgayTest, l.NgayFix, l.SoGioFix, ISNULL(l.IsCoLoi, 0) IsCoLoi, l.MucDoId, l.LanXuLy,
           CAST(CASE WHEN cv.NguoiThucHienId = @me OR l.NguoiXuLyLoiId = @me THEN 1 ELSE 0 END AS bit) LaNguoiSua
    FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = cv.DuAnId
    LEFT JOIN dbo.TAIKHOAN th ON th.Id = cv.NguoiThucHienId
    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = l.NguoiKiemTraId
    LEFT JOIN dbo.TAIKHOAN xl ON xl.Id = l.NguoiXuLyLoiId
    CROSS APPLY (SELECT dbo.fn_QCV_BuocTest(l.Id) Buoc) x
    WHERE @me IS NOT NULL AND cv.AssignTo = @me AND cv.TrangThaiId <> 6 AND ISNULL(l.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI c2 WHERE c2.ParentLoiId = l.Id AND ISNULL(c2.IsDeleted, 0) = 0)
      AND x.Buoc <> 'DAT'
    ORDER BY CASE x.Buoc WHEN 'CHOTEST' THEN 0 WHEN 'DASUA' THEN 1 ELSE 2 END, cv.TenCongViec;
END
GO
IF OBJECT_ID('dbo.sp_QCV_DUYET_TestDat', 'P') IS NOT NULL DROP PROCEDURE dbo.sp_QCV_DUYET_TestDat;
GO
/* Một cửa cho các bước test/lỗi: kiểm AssignTo rồi gọi NGUYÊN SP gốc; trả về đúng bộ kết quả (Status|Success, Message) của SP gốc */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_TestXuLy
    @iLoiId uniqueidentifier, @iUserName varchar(256), @iThaoTac varchar(10),
    @iNoiDung nvarchar(max) = NULL, @iSoGio float = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId
                   WHERE l.Id = @iLoiId AND cv.AssignTo = @me)
        THROW 50081, N'Chỉ người đang được chuyển xử lý (AssignTo) của công việc mới xử lý nhanh test/lỗi.', 1;
    IF @iThaoTac = 'DAT'         EXEC dbo.sp_DUAN_QUANLYCONGVIEC_LOI_PassTest @LoiId = @iLoiId, @UserName = @iUserName, @GhiChu = @iNoiDung;
    ELSE IF @iThaoTac = 'TRALOI'  EXEC dbo.sp_QCV_Loi_TraLoiTest @Id = @iLoiId, @NguoiTra = @iUserName;
    ELSE IF @iThaoTac = 'FIX'     EXEC dbo.sp_QCV_Loi_CapNhatFix @Id = @iLoiId, @NoiDungFix = @iNoiDung, @SoGioFix = @iSoGio, @NguoiSua = @iUserName, @NgayFix = NULL;
    ELSE IF @iThaoTac = 'GUILAI'  EXEC dbo.sp_QCV_Loi_GuiLaiTest @Id = @iLoiId, @NguoiGui = @iUserName;
    ELSE THROW 50082, N'Thao tác test/lỗi không hợp lệ.', 1;
END
GO
/* ---------- (I) ĐẾM HỘP DUYỆT cho badge trên tab "Chờ tôi duyệt" (30/11/2026) ----------
   Cùng điều kiện các danh sách *_CuaToi (chỉ việc AssignTo = tôi), chỉ COUNT để gọi nhẹ khi tải trang. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_DemCuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL BEGIN SELECT 0 Moi, 0 HoanThanh, 0 Gio, 0 Test, 0 Tong; RETURN; END
    DECLARE @moi int, @ht int, @gio int, @test int;
    SELECT @moi = COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC cv
    WHERE ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(cv.IsXacNhan, 0) = 0 AND ISNULL(cv.TrangThaiId, 1) <> 6
      AND cv.AssignTo = @me AND ISNULL(cv.NguoiThucHienId, '00000000-0000-0000-0000-000000000000') <> @me;
    SELECT @ht = COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC cv
    CROSS APPLY dbo.fn_QCV_TinhTrangDuyet(cv.Id) k
    WHERE ISNULL(cv.IsDeleted, 0) = 0 AND cv.ParentId IS NULL AND cv.AssignTo = @me AND cv.NguoiThucHienId <> @me
      AND (cv.TrangThaiId IN (4, 5) OR (cv.TrangThaiId = 3 AND k.SoChiTiet > 0 AND k.SoChiTiet = k.SoXong));
    SELECT @gio = COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
    WHERE CV.AssignTo = @me AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0 AND ISNULL(CT.DuyetGio, 0) = 0
      AND CT.NguoiTao <> @iUserName
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0);
    SELECT @test = COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    WHERE cv.AssignTo = @me AND cv.TrangThaiId <> 6 AND ISNULL(l.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI c2 WHERE c2.ParentLoiId = l.Id AND ISNULL(c2.IsDeleted, 0) = 0)
      AND dbo.fn_QCV_BuocTest(l.Id) <> 'DAT';
    SELECT @moi Moi, @ht HoanThanh, @gio Gio, @test Test, @moi + @ht + @gio + @test Tong;
END
GO

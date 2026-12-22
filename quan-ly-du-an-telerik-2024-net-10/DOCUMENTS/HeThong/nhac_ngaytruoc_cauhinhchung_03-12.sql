/* =====================================================================================================================
   03/12/2026 — NHẮC KHI ĐĂNG NHẬP: ngày làm việc trước KHÔNG CÓ CÔNG VIỆC hoặc KHÔNG CÓ CHẤM CÔNG
   + CẤU HÌNH CHUNG (tab mới ở Hệ thống › Cấu hình): bật/tắt từng loại nhắc, ngày nghỉ trong tuần, DANH SÁCH TÀI KHOẢN KHÔNG NHẮC.
   - Bảng HT_CAUHINH_CHUNG (Khoa, GiaTri JSON) — dùng chung cho các cấu hình sau này; khoá 'NHAC_NGAYTRUOC'.
   - sp_NHAC_NgayTruoc(@iUserName): gọi 1 lần/ngày lúc người dùng mở hệ thống. Ngày làm việc trước = lùi từ hôm qua, bỏ ngày nghỉ trong tuần
     (cấu hình) và ngày nghỉ lễ HR_DM_NGAYNGHI_LE (trừ loại 3 = làm bù). Thiếu việc / thiếu chấm công → ghi 1 lời nhắc DUAN_THONGBAO_NHACVIEC
     (LoaiNhac NHACNGAY, MOTLAN) — hiện trong khung Nhắc việc CHUNG với các lời nhắc tồn đọng khác. Mỗi người mỗi ngày tối đa 1 lời nhắc.
   - «Có công việc»: có chi tiết công việc do mình tạo / hoàn thành trong ngày, hoặc việc mình thực hiện có cập nhật trong ngày.
   - «Có chấm công»: CHAMCONG (NhanVienId = TAIKHOAN.Id) trong ngày.
   CREATE OR ALTER / IF NOT EXISTS — y hệt PROD + DEV.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG') IS NULL
CREATE TABLE dbo.HT_CAUHINH_CHUNG (
    Khoa VARCHAR(100) NOT NULL CONSTRAINT PK_HT_CAUHINH_CHUNG PRIMARY KEY,
    GiaTri NVARCHAR(MAX) NULL, MoTa NVARCHAR(500) NULL,
    NguoiSua VARCHAR(256) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_NGAYTRUOC')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua)
    VALUES ('NHAC_NGAYTRUOC', N'{"BatViec":true,"BatChamCong":true,"NgayNghiTuan":[1],"LoaiTru":[]}',
            N'Nhắc khi đăng nhập: ngày làm việc trước không có công việc / chấm công. NgayNghiTuan theo DATEPART(weekday) với DATEFIRST 7: 1 = Chủ nhật, 7 = Thứ bảy. LoaiTru = danh sách TaiKhoanId không nhắc.', 'he-thong');
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Doc
    @iKhoa VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Khoa, GiaTri, MoTa, NguoiSua, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
    -- danh sách tài khoản (để chọn loại trừ) — gọn: tên, tài khoản, phòng ban
    IF @iKhoa = 'NHAC_NGAYTRUOC'
        SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.TenGoi PhongBan
        FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY pb.TenGoi, t.Ten;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Luu
    @iUserName VARCHAR(256), @iKhoa VARCHAR(100), @iGiaTri NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iGiaTri) = 0 THROW 51701, N'Giá trị cấu hình không hợp lệ.', 1;
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @iGiaTri, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Khoa = @iKhoa;
    IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES (@iKhoa, @iGiaTri, @iUserName);
    SELECT Khoa, GiaTri, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_NHAC_NgayTruoc
    @iUserName VARCHAR(256), @iHomNay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON; SET DATEFIRST 7;
    DECLARE @me UNIQUEIDENTIFIER, @hn DATE = ISNULL(@iHomNay, CAST(GETDATE() AS DATE));
    SELECT @me = Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_NGAYTRUOC');
    DECLARE @batViec BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.BatViec') AS BIT), 1), @batCc BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.BatChamCong') AS BIT), 1);
    IF @me IS NULL OR (@batViec = 0 AND @batCc = 0)
       OR EXISTS (SELECT 1 FROM OPENJSON(@cfg, '$.LoaiTru') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) = @me)
    BEGIN SELECT CAST(NULL AS DATE) NgayTruoc, CAST(1 AS BIT) BoQua, CAST(NULL AS BIT) CoViec, CAST(NULL AS BIT) CoChamCong, CAST(0 AS BIT) DaNhac; RETURN; END
    -- ngày làm việc trước
    DECLARE @d DATE = DATEADD(DAY, -1, @hn), @i INT = 0;
    WHILE @i < 14 AND (EXISTS (SELECT 1 FROM OPENJSON(@cfg, '$.NgayNghiTuan') WHERE TRY_CAST(value AS INT) = DATEPART(WEEKDAY, @d))
                       OR (@cfg IS NULL AND DATEPART(WEEKDAY, @d) = 1)
                       OR EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @d AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1 AND ISNULL(l.LoaiNgay, 0) <> 3))
        SELECT @d = DATEADD(DAY, -1, @d), @i += 1;
    DECLARE @coViec BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.NguoiTao = @iUserName AND ISNULL(c.IsDeleted, 0) = 0
                                                 AND (CAST(c.NgayTao AS DATE) = @d OR CAST(c.NgayHoanThanh AS DATE) = @d))
                                 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND (v.NguoiThucHienId = @me OR v.AssignTo = @me)
                                                 AND (CAST(v.NgaySua AS DATE) = @d OR CAST(v.NgayTao AS DATE) = @d OR CAST(v.NgayHoanThanh AS DATE) = @d))
                               THEN 1 ELSE 0 END;
    DECLARE @coCc BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONG c WHERE c.NhanVienId = @me AND CAST(c.NgayThang AS DATE) = @d AND c.NgayXoa IS NULL) THEN 1 ELSE 0 END;
    DECLARE @thieuViec BIT = CASE WHEN @batViec = 1 AND @coViec = 0 THEN 1 ELSE 0 END, @thieuCc BIT = CASE WHEN @batCc = 1 AND @coCc = 0 THEN 1 ELSE 0 END;
    DECLARE @url NVARCHAR(500) = CASE WHEN @thieuViec = 1 THEN N'/QuanLyCongViec/Index#nhanh' ELSE N'/ChamCongTaiHienTruong/Index' END;
    DECLARE @khoa NVARCHAR(500) = N'NHACNGAY|' + CONVERT(VARCHAR(10), @d, 23), @daNhac BIT = 0;
    IF (@thieuViec = 1 OR @thieuCc = 1) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE UserId = @me AND LoaiNhac = 'NHACNGAY' AND TieuDe LIKE N'%' + CONVERT(VARCHAR(10), @d, 103) + N'%')
    BEGIN
        DECLARE @td NVARCHAR(500) = N'Ngày ' + CONVERT(VARCHAR(10), @d, 103) + N' chưa có ' +
                CASE WHEN @thieuViec = 1 AND @thieuCc = 1 THEN N'công việc và dữ liệu chấm công' WHEN @thieuViec = 1 THEN N'công việc nào' ELSE N'dữ liệu chấm công' END;
        DECLARE @nd NVARCHAR(MAX) = (SELECT CONCAT(
                    CASE WHEN @thieuViec = 1 THEN N'Bạn chưa ghi nhận công việc / chi tiết công việc nào trong ngày làm việc trước. ' ELSE N'' END,
                    CASE WHEN @thieuCc = 1 THEN N'Hệ thống chưa có dữ liệu chấm công (giờ vào/ra) của bạn trong ngày này. ' ELSE N'' END,
                    N'Nếu nghỉ phép / công tác, hãy cập nhật để giờ công và điểm tích luỹ được tính đúng.') Nd, 'MOTLAN' Kieu, @khoa Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @me, 'NHACNGAY', @td, @nd, @url, 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE());
        SET @daNhac = 1;
    END
    SELECT @d NgayTruoc, CAST(0 AS BIT) BoQua, @coViec CoViec, @coCc CoChamCong, @daNhac DaNhac;
END
GO

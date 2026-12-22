
CREATE   PROCEDURE dbo.sp_HT_CauHinhChung_Luu
    @iUserName VARCHAR(256), @iKhoa VARCHAR(100), @iGiaTri NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iGiaTri) = 0 THROW 51701, N'Giá trị cấu hình không hợp lệ.', 1;
    IF @iKhoa = 'TC_CHUACHI' AND ISNULL(@iUserName, '') <> 'ceo'
        THROW 51702, N'Chỉ CEO được uỷ quyền người theo dõi khoản chưa chi.', 1;
    -- 11/12 khuya: Ban Giám đốc quyết định ai xem tổng quan toàn công ty → chỉ CEO (fn_HT_LaCeo) lưu, phải còn ít nhất 1 người, ghi nhật ký
    -- 12/12: tuân thủ chấm công dự án (CC_DUAN_TUANTHU) — ghi lịch sử mỗi lần lưu (tuanthu_quanly_chamcong_12-12.sql)
    IF @iKhoa = 'CC_DUAN_TUANTHU'
    BEGIN
        IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
            CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa AND GiaTri = @iGiaTri)
            INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua) SELECT @iKhoa, (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa), @iGiaTri, @iUserName;
    END
    IF @iKhoa = 'BAN_GIAMDOC'
    BEGIN
        IF dbo.fn_HT_LaCeo(@iUserName) = 0 THROW 51703, N'Chỉ CEO được cấu hình Ban Giám đốc.', 1;
        IF NOT EXISTS (SELECT 1 FROM OPENJSON(@iGiaTri, '$.TaiKhoan') j JOIN dbo.TAIKHOAN a ON a.Id = TRY_CAST(j.value AS uniqueidentifier) WHERE ISNULL(a.IsDeleted, 0) = 0)
            THROW 51704, N'Ban Giám đốc phải có ít nhất một người.', 1;
        IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
            CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
        INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua) SELECT @iKhoa, (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa), @iGiaTri, @iUserName;
    END
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @iGiaTri, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Khoa = @iKhoa;
    IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES (@iKhoa, @iGiaTri, @iUserName);
    SELECT Khoa, GiaTri, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
END

/* =============================================================================
   Phase 21b (30/11/2026) — LOGO / TÊN ĐƠN VỊ HIỂN THỊ CỦA KHÁCH HÀNG (DM_CHUDAUTU dùng chung)
   - Bảng riêng DM_CHUDAUTU_LOGO (1-1 với DM_CHUDAUTU): không thêm cột vào DM_CHUDAUTU nên entity/SP cũ không đổi,
     code mới vẫn chạy khi bảng chưa có (chỉ không hiện logo).
   - Logo lưu dạng data URL ảnh đã thu nhỏ ở trình duyệt (≤ 256px, thường < 40KB) → FE/BE khác máy chủ vẫn hiển thị được.
   - TenVietTat: tên đơn vị hiển thị ngắn (vd "STP Đồng Nai") — dùng khi chưa có logo (huy hiệu chữ).
   Idempotent. PROD tạo gì thì DEV tạo nấy.
   ============================================================================= */
IF OBJECT_ID('dbo.DM_CHUDAUTU_LOGO') IS NULL
CREATE TABLE dbo.DM_CHUDAUTU_LOGO (
    ChuDauTuId uniqueidentifier NOT NULL CONSTRAINT PK_DM_CHUDAUTU_LOGO PRIMARY KEY
        CONSTRAINT FK_DM_CHUDAUTU_LOGO_DM_CHUDAUTU REFERENCES dbo.DM_CHUDAUTU(Id),
    Logo       nvarchar(max) NULL,
    TenVietTat nvarchar(200) NULL,
    NgaySua    datetime NOT NULL CONSTRAINT DF_DM_CHUDAUTU_LOGO_NgaySua DEFAULT GETDATE(),
    NguoiSua   varchar(256) NULL
);
GO

/* Danh sách logo: @iIds = chuỗi Id cách nhau dấu phẩy; NULL = tất cả khách chưa xoá */
CREATE OR ALTER PROCEDURE dbo.sp_KH_Logo_DanhSach @iIds nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.Id, c.TenToChuc, L.Logo, L.TenVietTat
    FROM dbo.DM_CHUDAUTU c
    JOIN dbo.DM_CHUDAUTU_LOGO L ON L.ChuDauTuId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0
      AND (@iIds IS NULL OR c.Id IN (SELECT TRY_CAST(LTRIM(value) AS uniqueidentifier) FROM STRING_SPLIT(@iIds, ',')));
END
GO

/* Lưu logo + tên viết tắt. @iXoaLogo = 1 → bỏ logo. Logo NULL và không xoá → giữ logo cũ (chỉ đổi tên viết tắt). */
CREATE OR ALTER PROCEDURE dbo.sp_KH_Logo_Luu
    @iId uniqueidentifier, @iLogo nvarchar(max) = NULL, @iTenVietTat nvarchar(200) = NULL, @iXoaLogo bit = 0, @iNguoi varchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_CHUDAUTU WHERE Id = @iId AND ISNULL(IsDeleted, 0) = 0) THROW 53011, N'Không tìm thấy khách hàng.', 1;
    IF @iLogo IS NOT NULL AND @iLogo NOT LIKE 'data:image/%' THROW 53012, N'Logo phải là ảnh (data:image/...).', 1;
    IF LEN(@iLogo) > 400000 THROW 53013, N'Logo quá lớn — chọn ảnh nhỏ hơn.', 1;
    SET @iTenVietTat = NULLIF(LTRIM(RTRIM(@iTenVietTat)), N'');
    MERGE dbo.DM_CHUDAUTU_LOGO AS t
    USING (SELECT @iId AS Id) AS s ON t.ChuDauTuId = s.Id
    WHEN MATCHED THEN UPDATE SET Logo = CASE WHEN @iXoaLogo = 1 THEN NULL ELSE ISNULL(@iLogo, t.Logo) END,
                                 TenVietTat = @iTenVietTat, NgaySua = GETDATE(), NguoiSua = @iNguoi
    WHEN NOT MATCHED THEN INSERT (ChuDauTuId, Logo, TenVietTat, NguoiSua) VALUES (@iId, CASE WHEN @iXoaLogo = 1 THEN NULL ELSE @iLogo END, @iTenVietTat, @iNguoi);
    -- không còn gì thì xoá dòng
    DELETE FROM dbo.DM_CHUDAUTU_LOGO WHERE ChuDauTuId = @iId AND Logo IS NULL AND TenVietTat IS NULL;
    SELECT 1 AS SoDong;
END
GO

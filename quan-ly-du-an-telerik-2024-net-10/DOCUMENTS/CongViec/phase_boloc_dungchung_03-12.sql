/* ĐÃ CHẠY DEV + PROD 03/12/2026 — BỘ LỌC ĐÃ LƯU DÙNG CHUNG (ClickUp "Shared views", Jira "Shared filters", 1Office bộ lọc chung)
   Trước: bộ lọc đã lưu nằm trên trình duyệt (localStorage) → mất khi đổi máy, không chia sẻ được.
   Nay lưu ở máy chủ, 3 phạm vi:
     0 = Chỉ mình tôi · 1 = Phòng ban của tôi (TAIKHOAN.PhongBanId lúc lưu) · 2 = Toàn công ty (chỉ quản trị: dbo.fn_QCV_LaQuanTri)
   ManHinh: 'phanviec' (QLCV › Phân việc) · 'xulycv' (Xử lý công việc) · 'duan' (Danh sách dự án) — DuLieu là JSON do màn hình tự định nghĩa.
   Sửa / xoá: người tạo hoặc quản trị. Xoá mềm (IsDeleted).
   Chỉ THÊM bảng / thủ tục; chạy lại được. Tạo y hệt trên PROD và DEV. */
IF OBJECT_ID('dbo.HT_BOLOC_LUU') IS NULL
    CREATE TABLE dbo.HT_BOLOC_LUU (
        Id uniqueidentifier NOT NULL CONSTRAINT PK_HT_BOLOC_LUU PRIMARY KEY DEFAULT NEWID(),
        ManHinh varchar(30) NOT NULL,
        Ten nvarchar(100) NOT NULL,
        DuLieu nvarchar(max) NULL,
        PhamVi tinyint NOT NULL DEFAULT 0,
        PhongBanId uniqueidentifier NULL,
        NguoiTaoId uniqueidentifier NOT NULL,
        NguoiTao varchar(256) NOT NULL,
        NgayTao datetime NOT NULL DEFAULT GETDATE(),
        NgaySua datetime NULL,
        IsDeleted bit NOT NULL DEFAULT 0
    );
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_BOLOC_LUU_ManHinh' AND object_id = OBJECT_ID('dbo.HT_BOLOC_LUU'))
    CREATE INDEX IX_HT_BOLOC_LUU_ManHinh ON dbo.HT_BOLOC_LUU (ManHinh, IsDeleted) INCLUDE (PhamVi, PhongBanId, NguoiTaoId);
GO
-- Danh sách bộ lọc tôi được dùng trên 1 màn: của tôi + của phòng ban tôi + toàn công ty
CREATE OR ALTER PROCEDURE dbo.sp_BOLOC_DanhSach @iUserName varchar(256), @iManHinh varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @pb uniqueidentifier;
    SELECT @me = Id, @pb = PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    DECLARE @qt bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    SELECT b.Id, b.Ten, b.DuLieu, CAST(b.PhamVi AS int) PhamVi, b.NguoiTao,
           LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) TacGia,
           pb.TenGoi TenPhongBan,
           CAST(CASE WHEN b.NguoiTaoId = @me THEN 1 ELSE 0 END AS bit) LaCuaToi,
           CAST(CASE WHEN b.NguoiTaoId = @me OR @qt = 1 THEN 1 ELSE 0 END AS bit) CoSua,
           ISNULL(b.NgaySua, b.NgayTao) NgayCapNhat
    FROM dbo.HT_BOLOC_LUU b
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = b.NguoiTaoId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = b.PhongBanId
    WHERE b.ManHinh = @iManHinh AND b.IsDeleted = 0
      AND (b.NguoiTaoId = @me OR b.PhamVi = 2 OR (b.PhamVi = 1 AND @pb IS NOT NULL AND b.PhongBanId = @pb))
    ORDER BY CASE WHEN b.NguoiTaoId = @me THEN 0 ELSE 1 END, b.PhamVi, ISNULL(b.NgaySua, b.NgayTao) DESC;
    SELECT @qt LaQuanTri, CAST(CASE WHEN @pb IS NULL THEN 0 ELSE 1 END AS bit) CoPhongBan;
END
GO
-- Thêm (@iId NULL) hoặc sửa bộ lọc; trùng tên trong cùng màn của chính tôi → ghi đè bộ lọc đó
CREATE OR ALTER PROCEDURE dbo.sp_BOLOC_Luu
    @iUserName varchar(256), @iId uniqueidentifier = NULL, @iManHinh varchar(30), @iTen nvarchar(100), @iDuLieu nvarchar(max) = NULL, @iPhamVi tinyint = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier, @pb uniqueidentifier;
    SELECT @me = Id, @pb = PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50331, N'Không xác định được tài khoản.', 1;
    SET @iTen = NULLIF(LTRIM(RTRIM(@iTen)), N''); SET @iManHinh = NULLIF(LTRIM(RTRIM(@iManHinh)), '');
    IF @iTen IS NULL OR @iManHinh IS NULL THROW 50332, N'Thiếu tên bộ lọc.', 1;
    IF ISNULL(@iPhamVi, 0) NOT IN (0, 1, 2) THROW 50333, N'Phạm vi không hợp lệ.', 1;
    DECLARE @qt bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    IF @iPhamVi = 2 AND @qt = 0 THROW 50334, N'Chỉ quản trị được chia sẻ bộ lọc cho toàn công ty — hãy chọn "Phòng ban của tôi".', 1;
    IF @iPhamVi = 1 AND @pb IS NULL THROW 50335, N'Tài khoản chưa thuộc phòng ban nào — chỉ lưu được cho riêng bạn.', 1;
    IF @iId IS NULL SELECT TOP (1) @iId = Id FROM dbo.HT_BOLOC_LUU WHERE ManHinh = @iManHinh AND NguoiTaoId = @me AND Ten = @iTen AND IsDeleted = 0;
    IF @iId IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_BOLOC_LUU WHERE Id = @iId AND IsDeleted = 0 AND (NguoiTaoId = @me OR @qt = 1))
            THROW 50336, N'Bạn chỉ sửa được bộ lọc do mình tạo.', 1;
        UPDATE dbo.HT_BOLOC_LUU SET Ten = @iTen, DuLieu = @iDuLieu, PhamVi = @iPhamVi,
               PhongBanId = CASE WHEN @iPhamVi = 1 THEN ISNULL(PhongBanId, @pb) ELSE PhongBanId END, NgaySua = GETDATE()
        WHERE Id = @iId;
    END
    ELSE
    BEGIN
        SET @iId = NEWID();
        INSERT dbo.HT_BOLOC_LUU (Id, ManHinh, Ten, DuLieu, PhamVi, PhongBanId, NguoiTaoId, NguoiTao)
        VALUES (@iId, @iManHinh, @iTen, @iDuLieu, @iPhamVi, @pb, @me, @iUserName);
    END
    SELECT @iId Id, CAST(@iPhamVi AS int) PhamVi;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_BOLOC_Xoa @iUserName varchar(256), @iId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50331, N'Không xác định được tài khoản.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_BOLOC_LUU WHERE Id = @iId AND IsDeleted = 0 AND (NguoiTaoId = @me OR dbo.fn_QCV_LaQuanTri(@iUserName) = 1))
        THROW 50337, N'Bạn chỉ xoá được bộ lọc do mình tạo.', 1;
    UPDATE dbo.HT_BOLOC_LUU SET IsDeleted = 1, NgaySua = GETDATE() WHERE Id = @iId;
    SELECT CAST(1 AS bit) Ok;
END
GO

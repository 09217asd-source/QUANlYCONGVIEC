/* =====================================================================================
   HR_TRALUONG_THANG (30/11/2026) — danh sách NGƯỜI ĐƯỢC TRẢ LƯƠNG theo tháng (nhân viên + CTV),
   đối chiếu từ chứng từ chi lương thật trên Drive ("1. chi luong hang thang 2026": file chuyển khoản ck…,
   bảng tính lương tháng NS 3341…/CTV <tháng>). Bảng RIÊNG, không đụng dữ liệu lương (HR_BANGLUONG_THANG,
   HR_LUONGKHOAN_THANG).
   Dùng cho: Thống kê giờ công (THONGKESOGIOCONGService.LocNguoiTraLuong) — tháng nào có dữ liệu ở bảng này
   thì bảng này là danh sách chuẩn người được trả lương của tháng đó.
   Chạy được nhiều lần (IF NOT EXISTS / CREATE OR ALTER). Tạo y hệt trên DEV và PROD.
   ===================================================================================== */
IF OBJECT_ID('dbo.HR_TRALUONG_THANG') IS NULL
BEGIN
    CREATE TABLE dbo.HR_TRALUONG_THANG (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_HR_TRALUONG_THANG PRIMARY KEY DEFAULT NEWID(),
        NhanSuId  uniqueidentifier NOT NULL CONSTRAINT FK_HR_TRALUONG_THANG_NHANSU REFERENCES dbo.THONGTINNHANSU(Id),
        Nam       int NOT NULL,
        Thang     int NOT NULL CONSTRAINT CK_HR_TRALUONG_THANG_THANG CHECK (Thang BETWEEN 1 AND 12),
        Loai      varchar(10) NOT NULL CONSTRAINT CK_HR_TRALUONG_THANG_LOAI CHECK (Loai IN ('NV', 'CTV')),
        SoTien    decimal(18, 0) NULL,          -- tổng tiền đã chuyển khoản trong tháng (nếu chứng từ có), chỉ để tham khảo
        Nguon     nvarchar(1000) NULL,          -- tên chứng từ (file/sheet) làm căn cứ
        GhiChu    nvarchar(500) NULL,
        NgayTao   datetime NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256) NULL,
        IsDeleted bit NOT NULL DEFAULT 0
    );
    CREATE UNIQUE INDEX UX_HR_TRALUONG_THANG ON dbo.HR_TRALUONG_THANG (NhanSuId, Nam, Thang) WHERE IsDeleted = 0;
    CREATE INDEX IX_HR_TRALUONG_THANG_KY ON dbo.HR_TRALUONG_THANG (Nam, Thang) INCLUDE (NhanSuId) WHERE IsDeleted = 0;
END
GO

-- Danh sách người được trả lương (NULL = mọi năm/tháng)
CREATE OR ALTER PROCEDURE dbo.sp_HR_TraLuong_DanhSach
    @iNam int = NULL, @iThang int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.NhanSuId, t.Nam, t.Thang, t.Loai
    FROM dbo.HR_TRALUONG_THANG t
    WHERE t.IsDeleted = 0 AND (@iNam IS NULL OR t.Nam = @iNam) AND (@iThang IS NULL OR t.Thang = @iThang);
END
GO

-- Số người theo tháng (đối chiếu nhanh)
CREATE OR ALTER PROCEDURE dbo.sp_HR_TraLuong_TongHop
    @iNam int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Thang, COUNT(*) SoNguoi, SUM(CASE WHEN Loai = 'NV' THEN 1 ELSE 0 END) SoNV, SUM(CASE WHEN Loai = 'CTV' THEN 1 ELSE 0 END) SoCTV
    FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam = @iNam GROUP BY Thang ORDER BY Thang;
END
GO

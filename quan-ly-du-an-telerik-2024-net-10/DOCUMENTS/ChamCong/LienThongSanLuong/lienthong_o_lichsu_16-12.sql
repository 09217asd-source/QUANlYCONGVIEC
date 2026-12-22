/* 16/12/2026 — «Đồng bộ sản lượng»: LƯU LỊCH SỬ khi số nguồn khác số đã lưu (chủ dự án «cho lưu lịch sử nếu dữ liệu khác với có đã lưu trước đó»).
   Đã có: CL_SLLT_GOC_LS (số nguồn đổi so với lần nhận trước), CL_SLLT_GHI + CL_CHAMCONG_O_LS (số ghi vào bảng công cũ → mới),
          CL_SLLT_NGUOI_LS (ngày sinh / CCCD nguồn khác hồ sơ).
   Thêm: CL_SLLT_O_LS — mỗi lần ô người × ngày × việc đổi trạng thái hoặc đổi số (số nguồn / số đang có trên bảng công), kể cả
         XUNGDOT (nguồn khác số nhập tay, giữ số tay), KHOP, GIUTAY, MAT… Ghi bằng trigger trên CL_SLLT_O (bảng chỉ SQL dùng, không EF).
   DEV: đã chạy 16/12 · PROD: đã chạy 16/12. Phục hồi: DROP TRIGGER dbo.trg_CL_SLLT_O_LS (bảng lịch sử giữ lại). */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.CL_SLLT_O_LS') IS NULL
CREATE TABLE dbo.CL_SLLT_O_LS (
    Id BIGINT IDENTITY NOT NULL CONSTRAINT PK_CL_SLLT_O_LS PRIMARY KEY, OId BIGINT NOT NULL, NguonId UNIQUEIDENTIFIER NOT NULL,
    TrangThaiCu VARCHAR(10) NULL, TrangThai VARCHAR(10) NULL, SoNguonCu FLOAT NULL, SoNguon FLOAT NULL, SoDangCoCu FLOAT NULL, SoDangCo FLOAT NULL,
    LyDo NVARCHAR(500) NULL, Luc DATETIME2(0) NOT NULL CONSTRAINT DF_CL_SLLT_O_LS DEFAULT SYSDATETIME(), INDEX IX_CL_SLLT_O_LS (OId), INDEX IX_CL_SLLT_O_LS_NG (NguonId, Luc));
GO
CREATE OR ALTER TRIGGER dbo.trg_CL_SLLT_O_LS ON dbo.CL_SLLT_O AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.CL_SLLT_O_LS (OId, NguonId, TrangThaiCu, TrangThai, SoNguonCu, SoNguon, SoDangCoCu, SoDangCo, LyDo)
    SELECT i.Id, i.NguonId, d.TrangThai, i.TrangThai, d.SoNguon, i.SoNguon, d.SoDangCo, i.SoDangCo, LEFT(i.LyDo, 500)
    FROM inserted i LEFT JOIN deleted d ON d.Id = i.Id
    WHERE d.Id IS NULL OR ISNULL(d.TrangThai, '') <> ISNULL(i.TrangThai, '')
       OR ABS(ISNULL(d.SoNguon, -1) - ISNULL(i.SoNguon, -1)) > 0.0001 OR ABS(ISNULL(d.SoDangCo, -1) - ISNULL(i.SoDangCo, -1)) > 0.0001;
END;
GO
/* Ghi nhận trạng thái hiện tại làm mốc (một lần) */
INSERT dbo.CL_SLLT_O_LS (OId, NguonId, TrangThai, SoNguon, SoDangCo, LyDo)
SELECT o.Id, o.NguonId, o.TrangThai, o.SoNguon, o.SoDangCo, LEFT(o.LyDo, 500) FROM dbo.CL_SLLT_O o WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SLLT_O_LS l WHERE l.OId = o.Id);
GO

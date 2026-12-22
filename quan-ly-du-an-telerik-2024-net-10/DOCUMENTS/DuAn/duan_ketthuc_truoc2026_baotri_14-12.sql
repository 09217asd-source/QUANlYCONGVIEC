/* =====================================================================================
   Dự án có thời gian kết thúc TRƯỚC 01/01/2026 → đưa vào nhóm «bảo trì» (14/12/2026)
   Yêu cầu chủ dự án: «Nếu những dự án có thời gian kết thúc trước năm 2026 thì đưa vào
   danh sách những dự án đang bảo trì (cập nhật lại trên PROD)».

   Danh mục SYS_QUANLYDUAN_TRANGTHAI không có «Đang bảo trì»; gần nhất:
     3 Đang bảo hành · 4 Đang duy trì (màn Quản lý dự án ghi «Hết BH – duy trì»).
   → @TT mặc định 4 (Đang duy trì). Đổi @TT = 3 nếu chủ dự án chọn «Đang bảo hành».

   Phạm vi: chưa xoá mềm, IsActived = 1 (không đụng dự án ngừng hoạt động = Kết thúc),
            ThoiGianKetThuc < 2026-01-01, TrangThaiDuAnId NULL / 1 / 2 / 5 / 7
            (không đụng 3, 4, 6), không phải dự án nội bộ (DUAN_QUANTRI_CO.LaNoiBo = 1).
   Dự án không có ngày kết thúc: không đụng.

   Ảnh hưởng: mọi nơi ẩn dự án chỉ xét TrangThaiDuAnId = 6 (Kết thúc) → 3/4 vẫn hiện ở
   Chấm công SL / Nhân sự dự án / Phân công / nhắc / chấm công / chi phí như cũ.
   Chỉ đổi tab + cột «Trạng thái» màn Quản lý dự án (Quá hạn → Duy trì).

   Idempotent: chạy lại không đổi gì thêm (dòng đã = 3/4 bị loại).
   Sao lưu: _bk_DUAN_QUANLYDUAN_20261214 (Id, TrangThaiDuAnId cũ) — chỉ ghi lần đầu mỗi Id.
   Nhật ký: DUAN_QUANLYDUAN_THAOTAC_LOG HanhDong DOI_TRANGTHAI, Nguoi 'claude:baotri-1412'.

   Đã chạy: DEV 14/12/2026 · PROD 14/12/2026 (xem ghi chú duan-ketthuc-truoc2026-baotri-1412.md)
   ===================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @TT INT = 4;                 -- 4 Đang duy trì (3 = Đang bảo hành)
DECLARE @Moc DATE = '2026-01-01';
DECLARE @Nguoi NVARCHAR(200) = N'claude:baotri-1412';

IF OBJECT_ID('dbo._bk_DUAN_QUANLYDUAN_20261214') IS NULL
    CREATE TABLE dbo._bk_DUAN_QUANLYDUAN_20261214 (
        Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
        MaDuAn NVARCHAR(200) NULL,
        TrangThaiDuAnId INT NULL,
        ThoiGianKetThuc DATETIME NULL,
        NgaySaoLuu DATETIME NOT NULL DEFAULT GETDATE());

BEGIN TRAN;

DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TTCu INT NULL);
INSERT @ds (Id, TTCu)
SELECT d.Id, d.TrangThaiDuAnId
FROM dbo.DUAN_QUANLYDUAN d
WHERE ISNULL(d.IsDeleted, 0) = 0
  AND ISNULL(d.IsActived, 1) = 1
  AND d.ThoiGianKetThuc < @Moc
  AND (d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId IN (1, 2, 5, 7))
  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = d.Id AND ISNULL(q.LaNoiBo, 0) = 1);

INSERT dbo._bk_DUAN_QUANLYDUAN_20261214 (Id, MaDuAn, TrangThaiDuAnId, ThoiGianKetThuc)
SELECT d.Id, d.MaDuAn, d.TrangThaiDuAnId, d.ThoiGianKetThuc
FROM dbo.DUAN_QUANLYDUAN d JOIN @ds s ON s.Id = d.Id
WHERE NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_QUANLYDUAN_20261214 b WHERE b.Id = d.Id);

UPDATE d SET d.TrangThaiDuAnId = @TT
FROM dbo.DUAN_QUANLYDUAN d JOIN @ds s ON s.Id = d.Id;

IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_THAOTAC_LOG') IS NOT NULL
    INSERT dbo.DUAN_QUANLYDUAN_THAOTAC_LOG (DuAnId, HanhDong, NoiDung, Nguoi, NgayTao)
    SELECT s.Id, 'DOI_TRANGTHAI',
           N'{"TrangThaiTruoc":' + ISNULL(CAST(s.TTCu AS VARCHAR(10)), 'null') + N',"TrangThaiSau":' + CAST(@TT AS VARCHAR(10))
           + N',"LyDo":"Kết thúc trước 01/01/2026 → bảo trì (chủ dự án 14/12)"}',
           @Nguoi, GETDATE()
    FROM @ds s;

COMMIT;
SELECT COUNT(*) AS SoDuAnDaChuyen FROM @ds;
GO

/* ------------------------- KHỐI PHỤC HỒI (chạy tay khi cần) -------------------------
BEGIN TRAN;
UPDATE d SET d.TrangThaiDuAnId = b.TrangThaiDuAnId
FROM dbo.DUAN_QUANLYDUAN d JOIN dbo._bk_DUAN_QUANLYDUAN_20261214 b ON b.Id = d.Id
WHERE d.TrangThaiDuAnId IN (3, 4);          -- chỉ trả lại dòng chưa bị người dùng đổi tiếp
DELETE dbo.DUAN_QUANLYDUAN_THAOTAC_LOG WHERE Nguoi = N'claude:baotri-1412';
COMMIT;
-- DROP TABLE dbo._bk_DUAN_QUANLYDUAN_20261214;   -- khi chắc chắn không cần nữa
------------------------------------------------------------------------------------- */

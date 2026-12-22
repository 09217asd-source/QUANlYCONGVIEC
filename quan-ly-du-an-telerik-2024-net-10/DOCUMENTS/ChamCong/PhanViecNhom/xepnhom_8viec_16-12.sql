/* 16/12/2026 — Xếp nhóm cho các đầu việc đang dùng chưa có nhóm. Chủ dự án duyệt 16/12: «Duyệt xếp nhóm».
   Chỉ THÊM liên kết DM_LOAIDUAN_CONGVIEC (như lệnh CV_LOAI_LUU), ghi lịch sử DUAN_KHOAN_LS; không đổi phân công / chấm công / tiền công.
   Bỏ qua việc đã có nhóm. «theogio», «trucca12» cố ý không xếp (thêm bằng «Việc phát sinh»).
   Idempotent. Sao lưu _bk_DM_LOAIDUAN_CONGVIEC_20261216. Phục hồi: xepnhom_8viec_phuchoi_16-12.sql.
   Đã chạy: DEV 16/12 (DEV không có việc «xulyso») · PROD ✓ 16/12, 7 liên kết (chủ dự án «Chạy PROD»). */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_DM_LOAIDUAN_CONGVIEC_20261216') IS NULL SELECT * INTO dbo._bk_DM_LOAIDUAN_CONGVIEC_20261216 FROM dbo.DM_LOAIDUAN_CONGVIEC;
BEGIN TRAN;
DECLARE @x TABLE (Ma NVARCHAR(50), Nhom NVARCHAR(100)); DECLARE @lan UNIQUEIDENTIFIER = NEWID();
INSERT @x VALUES (N'pt', N'Chỉnh lý'), (N'pl', N'Chỉnh lý'), (N'number', N'Chỉnh lý'), (N'udl', N'Số hóa'), (N'xulyso', N'Số hóa'), (N'sp', N'Số hóa'), (N'sp', N'Chỉnh lý');
IF (SELECT COUNT(*) FROM dbo.DM_LOAIDUAN WHERE TenGoi IN (N'Chỉnh lý', N'Số hóa') AND ISNULL(IsDeleted, 0) = 0) <> 2 THROW 52190, N'Nhóm Chỉnh lý / Số hóa không đúng 2 dòng.', 1;
DECLARE @them TABLE (LoaiDuAnId UNIQUEIDENTIFIER, MaLoai NVARCHAR(50), CongViecId UNIQUEIDENTIFIER, TenGoi NVARCHAR(500));
INSERT @them SELECT l.Id, l.Ma, c.Id, c.TenGoi FROM @x x
    JOIN dbo.DM_CONGVIEC c ON LTRIM(RTRIM(c.Ma)) = x.Ma AND c.IsDeleted = 0
    JOIN dbo.DM_LOAIDUAN l ON l.TenGoi = x.Nhom AND ISNULL(l.IsDeleted, 0) = 0
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN_CONGVIEC m WHERE m.CongViecId = c.Id);   -- đã có người xếp nhóm thì giữ nguyên
INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
SELECT @lan, NULL, LEFT('MAU:' + MaLoai + N' · công việc', 60), NULL, TenGoi, N'Xếp nhóm đầu việc chưa có nhóm (chủ dự án duyệt 16/12/2026)', N'claude:phanviec-nhom' FROM @them;
INSERT dbo.DM_LOAIDUAN_CONGVIEC (LoaiDuAnId, CongViecId, ThuTu)
SELECT t.LoaiDuAnId, t.CongViecId, ISNULL((SELECT MAX(ThuTu) FROM dbo.DM_LOAIDUAN_CONGVIEC WHERE LoaiDuAnId = t.LoaiDuAnId), 0) + ROW_NUMBER() OVER (PARTITION BY t.LoaiDuAnId ORDER BY t.TenGoi) FROM @them t;
SELECT MaLoai, TenGoi FROM @them ORDER BY 1, 2;
COMMIT;
GO

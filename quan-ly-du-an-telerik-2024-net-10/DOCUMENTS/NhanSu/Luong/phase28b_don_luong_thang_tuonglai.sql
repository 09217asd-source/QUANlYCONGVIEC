/* =====================================================================
   PHASE 28b — DỌN DÒNG LƯƠNG ĐÃ LƯU CHO THÁNG CHƯA TỚI (05/12/2026)
   Đi kèm phase28 (chốt chặn 51102). Ẩn mềm (IsDeleted = 1) các dòng HR_BANGLUONG_THANG và HR_LUONGKHOAN_THANG
   của kỳ SAU tháng hiện tại mà chưa duyệt / chưa chi (TrangThaiDuyet < 2; khoán chưa khoá dữ liệu).
   PROD 05/12 trước khi dọn: bảng lương 01–02/2027 (27 + 27), 09–12/2027 (13 × 4), 10–11/2028 (13 × 2) — tạo bởi ceo 03/12 qua nút Tính lương;
   lương khoán 01–02/2027 (14 + 14).
   - Sao lưu nguyên dòng vào _bk_bl_tuonglai_20261205 / _bk_lk_tuonglai_20261205 (chỉ lần chạy đầu).
   - NguoiSua = 'don-tuonglai-0512' để nhận biết. Chạy được nhiều lần. DEV trước, PROD sau — giống hệt.
   PHỤC HỒI: xem cuối file.
   ===================================================================== */
SET NOCOUNT ON;
GO
DECLARE @Ky int = YEAR(GETDATE()) * 100 + MONTH(GETDATE());
IF OBJECT_ID('dbo._bk_bl_tuonglai_20261205') IS NULL
    SELECT * INTO dbo._bk_bl_tuonglai_20261205 FROM dbo.HR_BANGLUONG_THANG
    WHERE Nam * 100 + Thang > @Ky AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TrangThaiDuyet, 0) < 2;
IF OBJECT_ID('dbo._bk_lk_tuonglai_20261205') IS NULL
    SELECT * INTO dbo._bk_lk_tuonglai_20261205 FROM dbo.HR_LUONGKHOAN_THANG
    WHERE Nam * 100 + Thang > @Ky AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsKhoaDuLieu, 0) = 0;
GO
DECLARE @Ky int = YEAR(GETDATE()) * 100 + MONTH(GETDATE());
UPDATE b SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = N'don-tuonglai-0512'
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo._bk_bl_tuonglai_20261205 k ON k.Id = b.Id
WHERE b.Nam * 100 + b.Thang > @Ky AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2;
PRINT N'Ẩn bảng lương tháng chưa tới: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' dòng.';
UPDATE l SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = N'don-tuonglai-0512'
FROM dbo.HR_LUONGKHOAN_THANG l JOIN dbo._bk_lk_tuonglai_20261205 k ON k.Id = l.Id
WHERE l.Nam * 100 + l.Thang > @Ky AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsKhoaDuLieu, 0) = 0;
PRINT N'Ẩn lương khoán tháng chưa tới: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' dòng.';
GO
/* ---------- PHỤC HỒI (chạy tay nếu cần) ----------
UPDATE b SET b.IsDeleted = 0, b.NgaySua = k.NgaySua, b.NguoiSua = k.NguoiSua
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo._bk_bl_tuonglai_20261205 k ON k.Id = b.Id WHERE b.NguoiSua = N'don-tuonglai-0512';
UPDATE l SET l.IsDeleted = 0, l.NgaySua = k.NgaySua, l.NguoiSua = k.NguoiSua
FROM dbo.HR_LUONGKHOAN_THANG l JOIN dbo._bk_lk_tuonglai_20261205 k ON k.Id = l.Id WHERE l.NguoiSua = N'don-tuonglai-0512';
---------------------------------------------------- */

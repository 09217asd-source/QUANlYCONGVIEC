/* 11/12/2026 — Dọn việc con tự sinh «Duyệt hoàn thành: …» (đi kèm duyetht_khong_sinh_viec_con_11-12.sql).
   PROD 11/12: 17 việc (30/11–02/12) gắn ParentId vào việc chính của nhân viên → việc chính mất cấp lá, giờ nhân viên không vào KPI.
   Xoá mềm việc tự sinh + chi tiết của nó, bỏ liên kết ở DUAN_QUANLYCONGVIEC_DUYETHT (giữ ngày duyệt / người duyệt / SoGioDuyet).
   Sau khi chạy: điểm KPI T11 + T12 của người liên quan chỉ đổi khi tính lại điểm (không tự tính).
   Sao lưu: _bk_DUAN_QUANLYCONGVIEC_tusinh_20261211, _bk_DUAN_QUANLYCONGVIEC_CHITIET_tusinh_20261211, _bk_DUAN_QUANLYCONGVIEC_DUYETHT_tusinh_20261211.
   Idempotent. DEV: không có dữ liệu cần dọn. PROD: ĐÃ CHẠY 11/12/2026 — 17 việc + 17 chi tiết xoá mềm, 17 DUYETHT bỏ liên kết, 17 việc chính trở lại cấp lá. */
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_tusinh_20261211') IS NULL
    SELECT x.* INTO dbo._bk_DUAN_QUANLYCONGVIEC_tusinh_20261211 FROM dbo.DUAN_QUANLYCONGVIEC x
    WHERE x.TenCongViec LIKE N'Duyệt hoàn thành: %' AND x.ParentId IS NOT NULL AND ISNULL(x.IsDeleted, 0) = 0;
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_tusinh_20261211') IS NULL
    SELECT ct.* INTO dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_tusinh_20261211 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ct.CongViecId IN (SELECT Id FROM dbo._bk_DUAN_QUANLYCONGVIEC_tusinh_20261211) AND ISNULL(ct.IsDeleted, 0) = 0;
IF OBJECT_ID('dbo._bk_DUAN_QUANLYCONGVIEC_DUYETHT_tusinh_20261211') IS NULL
    SELECT d.* INTO dbo._bk_DUAN_QUANLYCONGVIEC_DUYETHT_tusinh_20261211 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT d
    WHERE d.CongViecDuyetId IN (SELECT Id FROM dbo._bk_DUAN_QUANLYCONGVIEC_tusinh_20261211);
GO
SET XACT_ABORT ON;
BEGIN TRAN;
UPDATE ct SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = 'claude:don-tusinh-1112'
  FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_tusinh_20261211 b ON b.Id = ct.Id WHERE ISNULL(ct.IsDeleted, 0) = 0;
UPDATE x SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = 'claude:don-tusinh-1112'
  FROM dbo.DUAN_QUANLYCONGVIEC x JOIN dbo._bk_DUAN_QUANLYCONGVIEC_tusinh_20261211 b ON b.Id = x.Id WHERE ISNULL(x.IsDeleted, 0) = 0;
UPDATE d SET CongViecDuyetId = NULL, ChiTietDuyetId = NULL
  FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT d JOIN dbo._bk_DUAN_QUANLYCONGVIEC_DUYETHT_tusinh_20261211 b ON b.CongViecId = d.CongViecId;
COMMIT;
GO
/* PHỤC HỒI:
UPDATE x SET IsDeleted = 0, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua FROM dbo.DUAN_QUANLYCONGVIEC x JOIN dbo._bk_DUAN_QUANLYCONGVIEC_tusinh_20261211 b ON b.Id = x.Id;
UPDATE ct SET IsDeleted = 0, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo._bk_DUAN_QUANLYCONGVIEC_CHITIET_tusinh_20261211 b ON b.Id = ct.Id;
UPDATE d SET CongViecDuyetId = b.CongViecDuyetId, ChiTietDuyetId = b.ChiTietDuyetId FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT d JOIN dbo._bk_DUAN_QUANLYCONGVIEC_DUYETHT_tusinh_20261211 b ON b.CongViecId = d.CongViecId;
*/

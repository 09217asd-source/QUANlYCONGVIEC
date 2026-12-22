/* =====================================================================================================================
   03/12/2026 — ĐỒNG BỘ QUÁ TRÌNH THÂM NIÊN (HR_LUONG_THAMSO_NHANSU.LuongCB) THEO ThongTinNhanSu › Bậc lương & đãi ngộ (NHANSU_LUONGCOBAN)
   Người dùng xác nhận: số liệu trong ThongTinNhanSu là CHÍNH XÁC → ghi vào Quá trình thâm niên.
   Phạm vi: nhân sự có dòng NHANSU_LUONGCOBAN (đang dùng). Với mỗi người:
     - dòng QT cũ → IsDeleted = 1 (không xoá cứng), NguoiSua = 'dongbo-ttns-0312'
     - thêm dòng QT mới = từng dòng TTNS (TuNgay = NgayApDung, LuongCB = LuongCoBan); MucComTruaNgay/TyLeXangXe giữ theo dòng QT cũ
       đang hiệu lực tại ngày đó (không có thì dòng cũ sớm nhất)
     - THONGTINNHANSU.MucLuong = LuongCB của dòng TTNS hiệu lực hôm nay
   KHÔNG đổi bảng lương các tháng đã chi (HR_BANGLUONG_THANG không bị ghi).
   Sao lưu: _bk_qt_ttns_20261203 (QT cũ), _bk_ttns_mucluong_20261203 (MucLuong cũ). Phục hồi: khối cuối file.
   ===================================================================================================================== */
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_qt_ttns_20261203') IS NULL
    SELECT q.* INTO dbo._bk_qt_ttns_20261203 FROM dbo.HR_LUONG_THAMSO_NHANSU q
    WHERE q.NhanSuId IN (SELECT DISTINCT NhanSuId FROM dbo.NHANSU_LUONGCOBAN WHERE ISNULL(IsDeleted, 0) = 0);
IF OBJECT_ID('dbo._bk_ttns_mucluong_20261203') IS NULL
    SELECT Id, MucLuong INTO dbo._bk_ttns_mucluong_20261203 FROM dbo.THONGTINNHANSU
    WHERE Id IN (SELECT DISTINCT NhanSuId FROM dbo.NHANSU_LUONGCOBAN WHERE ISNULL(IsDeleted, 0) = 0);

DECLARE @Moi TABLE (NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, LuongCB DECIMAL(18, 2), Com DECIMAL(18, 2), Xang DECIMAL(18, 4));
INSERT @Moi
SELECT l.NhanSuId, CAST(l.NgayApDung AS DATE), l.LuongCoBan,
       COALESCE(tr.MucComTruaNgay, dau.MucComTruaNgay), COALESCE(tr.TyLeXangXe, dau.TyLeXangXe)
FROM dbo.NHANSU_LUONGCOBAN l
OUTER APPLY (SELECT TOP 1 b.MucComTruaNgay, b.TyLeXangXe FROM dbo._bk_qt_ttns_20261203 b
             WHERE b.NhanSuId = l.NhanSuId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TuNgay <= CAST(l.NgayApDung AS DATE) ORDER BY b.TuNgay DESC) tr
OUTER APPLY (SELECT TOP 1 b.MucComTruaNgay, b.TyLeXangXe FROM dbo._bk_qt_ttns_20261203 b
             WHERE b.NhanSuId = l.NhanSuId AND ISNULL(b.IsDeleted, 0) = 0 ORDER BY b.TuNgay) dau
WHERE ISNULL(l.IsDeleted, 0) = 0;

UPDATE q SET IsDeleted = 1, NguoiSua = 'dongbo-ttns-0312', NgaySua = GETDATE()
FROM dbo.HR_LUONG_THAMSO_NHANSU q
WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.NhanSuId IN (SELECT NhanSuId FROM @Moi);

INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
SELECT NEWID(), NhanSuId, TuNgay, LuongCB, Com, Xang, N'Đồng bộ từ ThongTinNhanSu › Bậc lương (03/12/2026)', 'dongbo-ttns-0312',
       GETDATE(), 'dongbo-ttns-0312', GETDATE(), 'dongbo-ttns-0312', 0
FROM @Moi;

UPDATE ns SET MucLuong = x.LuongCB, NgaySua = GETDATE(), NguoiSua = 'dongbo-ttns-0312'
FROM dbo.THONGTINNHANSU ns
CROSS APPLY (SELECT TOP 1 m.LuongCB FROM @Moi m WHERE m.NhanSuId = ns.Id AND m.TuNgay <= CAST(GETDATE() AS DATE) ORDER BY m.TuNgay DESC) x
WHERE ns.Id IN (SELECT NhanSuId FROM @Moi);

COMMIT;
GO

/* ===== PHỤC HỒI (chỉ chạy khi cần quay lại trạng thái trước đồng bộ) =====
BEGIN TRAN;
DELETE dbo.HR_LUONG_THAMSO_NHANSU WHERE Nguon = 'dongbo-ttns-0312';
UPDATE q SET IsDeleted = b.IsDeleted, NguoiSua = b.NguoiSua, NgaySua = b.NgaySua
FROM dbo.HR_LUONG_THAMSO_NHANSU q JOIN dbo._bk_qt_ttns_20261203 b ON b.Id = q.Id;
UPDATE ns SET MucLuong = b.MucLuong FROM dbo.THONGTINNHANSU ns JOIN dbo._bk_ttns_mucluong_20261203 b ON b.Id = ns.Id;
COMMIT;
*/

/* 01/12/2026 — BỔ SUNG QUÁ TRÌNH THÂM NIÊN: Lê Quang Hải thiếu dòng quá trình bậc sau 01/04/2026
   (file ÁP THÂM NIÊN 2026: dòng «2026-01-01 → 2026-04-01 TP. HCTH» — sau đó chưa ghi mức), nên T4–T11 không có bậc / hệ số / thang để đối chiếu.
   Lương CB đã chi (5.852.800 T4–T6, 6.500.000 từ T7) khớp tham số người — KHÔNG đổi. Bổ sung dòng nối tiếp từ 02/04/2026, giữ bậc 2/9, hệ số 1,21,
   chức vụ / thang như dòng trước; mức đóng = 1,21 × 5.310.000. Gỡ: đặt IsDeleted = 1 dòng có NguoiTao = 'bosung-qt-0112'. Chỉ PROD (DEV không có hồ sơ). */
DECLARE @Ns UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.THONGTINNHANSU WHERE HoTen = N'Lê Quang Hải' AND ISNULL(IsDeleted, 0) = 0);
IF @Ns IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WHERE NhanSuId = @Ns AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > '2026-04-01')
INSERT dbo.HR_QUATRINH_BACLUONG (Id, NhanSuId, TuNgay, DenNgay, BacLuong, HeSoLuong, MucLuongCoSo, MucLuongApDung, LoaiDieuChinh, LyDo, NgayTao, NguoiTao, IsActived, IsDeleted,
       CongThucLuongId, LoaiCongThuc, TenCongThuc, BacLuongText, BacSo, TongBac, BacLuongId, NgachLuongId, ThangBangLuongVTVLId, NgayDuKienTangBac, TuDongTang, TrangThai, ChucVuId)
SELECT TOP 1 NEWID(), q.NhanSuId, '2026-04-02', NULL, q.BacLuong, q.HeSoLuong, 5310000, ROUND(q.HeSoLuong * 5310000, 0), q.LoaiDieuChinh,
       N'Bổ sung 01/12/2026: file ÁP THÂM NIÊN chưa ghi mức sau 01/04/2026 — nối tiếp bậc ' + ISNULL(q.BacLuongText, N'') + N', hệ số ' + CAST(q.HeSoLuong AS NVARCHAR(20)) + N' (lương đã chi giữ theo tham số người)',
       GETDATE(), N'bosung-qt-0112', 1, 0, q.CongThucLuongId, q.LoaiCongThuc, q.TenCongThuc, q.BacLuongText, q.BacSo, q.TongBac, q.BacLuongId, q.NgachLuongId, q.ThangBangLuongVTVLId, q.NgayDuKienTangBac, q.TuDongTang, q.TrangThai, q.ChucVuId
FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay = '2026-01-01';
SELECT q.TuNgay, q.DenNgay, q.BacSo, q.HeSoLuong, q.MucLuongApDung, q.NguoiTao FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay >= '2024-01-01' ORDER BY q.TuNgay;
GO

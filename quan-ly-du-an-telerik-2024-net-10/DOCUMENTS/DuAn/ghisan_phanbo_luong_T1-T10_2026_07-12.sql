/* =====================================================================================
   07/12/2026 — GHI SẴN PHÂN BỔ LƯƠNG VÀO DỰ ÁN CÁC THÁNG ĐÃ CHI T1–T10/2026 (DUAN_PHANBO_CHIPHINHANSU)
   Chủ dự án 07/12: «Ghi sẵn, DEV trước». Lý do: job LUONG_DUAN chỉ ghi từ T11/2026 (TuThang) → T1–T10 bị tính lại
   (sp_DUAN_PhanBoChiPhiNhanSu_Tinh 2–6 s/tháng cho cả công ty) mỗi lần mở popup chi phí / P&L / Điều hành → dự án lớn ~16 s.
   Ghi bằng SP sẵn có sp_DUAN_LuongDuAn_GhiNhan @iGhi=1 (cùng công thức job; tháng bảng lương đã chi → DACHI, IsKhoa = 1;
   mỗi lần ghi có dòng DUAN_PHANBO_CHIPHINHANSU_LS chứa dữ liệu cũ JSON).

   ĐÃ CHẠY: DEV 07/12 (T1–T10, số lưu = số tính trực tiếp, lệch 0; popup tách lương 0,3 s).  PROD 07/12 (chủ dự án «Chạy PROD, bỏ T7–T9»): ĐÃ GHI T1–T6 + T10 (tổng khớp xem trước, IsKhoa = 1); sau khi bổ sung lương Kiên T6–T9 (DOCUMENTS/NhanSu/Luong/bosung_luong_ctv_o2-002_T6-T9_07-12.sql) ĐÃ GHI tiếp T7–T9 (198.523.501 / 204.350.872 / 364.843.038, Kiên nguồn BANGLUONG, 0 dòng ước tính T1–T10). Popup tách lương dự án lớn ~16 s → 0,5–1,1 s.
   Xem trước PROD (chỉ đọc, @iGhi=0): T1–T6, T10 lệch 0; T7 +7.304.348 · T8 +6.695.652 · T9 +3.608.695 = nội suy
   Đoàn Trung Kiên (CTV O2-002, có giờ dự án O2/DTI-DNI nhưng KHÔNG có dòng bảng lương T7–T9) × 43.478 đ/giờ.
   ===================================================================================================== */

-- 1) Sao lưu (một lần / CSDL)
IF OBJECT_ID('dbo._bk_DUAN_PHANBO_CHIPHINHANSU_20261207') IS NULL
    SELECT * INTO dbo._bk_DUAN_PHANBO_CHIPHINHANSU_20261207 FROM dbo.DUAN_PHANBO_CHIPHINHANSU;
IF OBJECT_ID('dbo._bk_DUAN_PHANBO_CHIPHINHANSU_LS_20261207') IS NULL
    SELECT * INTO dbo._bk_DUAN_PHANBO_CHIPHINHANSU_LS_20261207 FROM dbo.DUAN_PHANBO_CHIPHINHANSU_LS;
GO

-- 2) Ghi từng tháng (mỗi tháng một lô / kết nối — SP có XACT_ABORT + THROW)
--    Bỏ T7–T9 nếu chủ dự án không muốn nội suy CTV chưa có bảng lương (khi đó 3 tháng này vẫn tính trực tiếp).
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 1,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 2,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 3,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 4,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 5,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 6,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 7,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 8,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 9,  @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO
EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = 2026, @iThang = 10, @iGhi = 1, @iNguoi = 'claude:khcp-nhomchi-0712', @iLyDo = N'Ghi sẵn tháng đã chi để màn chi phí đọc số lưu (chủ dự án 07/12: «Ghi sẵn»)';
GO

-- 3) Kiểm
SELECT Thang, COUNT(*) SoDong, SUM(CASE WHEN Loai = 'DUAN' THEN ChiPhiPhanBo END) VaoDuAn, MIN(CAST(IsKhoa AS INT)) Khoa
FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = 2026 AND IsDeleted = 0 GROUP BY Thang ORDER BY Thang;
GO

/* 4) PHỤC HỒI (chỉ khi cần — các tháng trước đó CHƯA có dòng nào, nên phục hồi = xoá dòng ghi T1–T10 + dòng lịch sử của lần ghi này):
BEGIN TRAN;
DELETE dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = 2026 AND Thang BETWEEN 1 AND 10
   AND NOT EXISTS (SELECT 1 FROM dbo._bk_DUAN_PHANBO_CHIPHINHANSU_20261207 b WHERE b.Nam = 2026 AND b.Thang BETWEEN 1 AND 10);
DELETE dbo.DUAN_PHANBO_CHIPHINHANSU_LS WHERE Nam = 2026 AND Thang BETWEEN 1 AND 10 AND Nguoi = 'claude:khcp-nhomchi-0712';
COMMIT;
*/

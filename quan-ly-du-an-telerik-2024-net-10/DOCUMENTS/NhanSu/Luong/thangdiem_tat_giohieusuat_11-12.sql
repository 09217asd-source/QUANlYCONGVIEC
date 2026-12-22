/* Tắt cờ $.gioHieuSuat.bat (giờ công hiệu suất = giờ × độ khó × TIẾN ĐỘ × CHẤT LƯỢNG) ở các bản thang điểm DIEMTHANG 2026 đang bật
   (11/12/2026, phiên huongdan-kpi; chủ dự án «Tắt cờ cho khớp PROD»).
   Lý do: sp_DIEMTHANG_Tinh PROD KHÔNG đọc gioHieuSuat (giờ quy đổi chỉ nhân hệ số độ khó theo sao) → cờ bật nhưng không có tác dụng;
          sp_DIEMTHANG_Tinh DEV CÓ đọc → DEV tính khác PROD. Tắt cờ: DEV tính như PROD; PROD không đổi số (SP không đọc cờ), chỉ cho cấu hình nói đúng sự thật.
   Giữ nguyên các hệ số tienDo / chatLuong trong JSON (để bật lại sau). Không đụng bản 2025.
   Idempotent: bản đã tắt thì bỏ qua. Sao lưu: _bk_HR_DANHGIA_CAUHINH_giohieusuat_20261211 (dòng sẽ sửa).
   Phục hồi: UPDATE c SET ThamSoJson = b.ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH c JOIN dbo._bk_HR_DANHGIA_CAUHINH_giohieusuat_20261211 b ON b.Id = c.Id;
   Lưu ý: màn Quy chế KPI (DiemThangService «quy chế») vẫn hiện công thức có Tiến độ × Chất lượng bất kể cờ — cần sửa hiển thị riêng.
   Tình trạng: dòng cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
SELECT Id INTO #sua FROM dbo.HR_DANHGIA_CAUHINH
WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted,0) = 0 AND HieuLucTu >= '20260101' AND ISJSON(ThamSoJson) = 1
  AND JSON_VALUE(ThamSoJson, '$.gioHieuSuat.bat') = 'true';
IF NOT EXISTS (SELECT 1 FROM #sua) BEGIN SELECT N'Bỏ qua: không còn bản 2026 bật gioHieuSuat.' KetQua; RETURN; END
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_HR_DANHGIA_CAUHINH_giohieusuat_20261211') IS NULL
    SELECT c.* INTO dbo._bk_HR_DANHGIA_CAUHINH_giohieusuat_20261211 FROM dbo.HR_DANHGIA_CAUHINH c WHERE c.Id IN (SELECT Id FROM #sua);
UPDATE dbo.HR_DANHGIA_CAUHINH
   SET ThamSoJson = JSON_MODIFY(JSON_MODIFY(ThamSoJson, '$.gioHieuSuat.bat', CAST(0 AS bit)), '$.gioHieuSuat.tatGhiChu',
                    N'Tắt 11/12/2026: PROD chưa áp hệ số tiến độ / chất lượng; giờ quy đổi chỉ nhân hệ số độ khó (sao). Bật lại khi SP PROD có phần này.')
 WHERE Id IN (SELECT Id FROM #sua);
COMMIT;
SELECT PhienBan, HieuLucTu, IsActived, JSON_VALUE(ThamSoJson,'$.gioHieuSuat.bat') Bat FROM dbo.HR_DANHGIA_CAUHINH WHERE Id IN (SELECT Id FROM #sua) ORDER BY PhienBan;
-- DEV ✓ 11/12 (12 bản 2026, bản hiệu lực v13 bat=false; SP DEV @ghsBat=0 → hệ số ×1; tính thử T6 + T12 không lỗi; lần 2 bỏ qua) · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; 8 bản 2026; HR_DIEMTHANG 521 dòng không đổi; thang điểm hiệu lực DEV v13 = PROD v11 md5 17ED004B)

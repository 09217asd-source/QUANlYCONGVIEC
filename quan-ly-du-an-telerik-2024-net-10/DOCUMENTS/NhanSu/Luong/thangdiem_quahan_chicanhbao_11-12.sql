/* Thang điểm DIEMTHANG: mục trừ QUAHAN «Để quá hạn mà không báo cáo» — CHỈ đổi chữ hiển thị (ten + moTa) ở các phiên bản hiệu lực từ 2026,
   vì sp_DIEMTHANG_Tinh đã không trừ QUAHAN từ 12/2026 (HAN_NHAPTRE_1112) nhưng ngăn «Thang điểm» (sb-diemthang.js xemThangDiem) vẫn hiện −3.
   KHÔNG đổi diem/tran/ma → điểm T1–T11/2026 (vẫn trừ QUAHAN) và mọi số đã tính giữ nguyên (SP chỉ đọc ma, diem, tran, nguon). Phiên bản 2025 không đụng.
   Idempotent: phiên bản đã có chữ «từ 12/2026» thì bỏ qua. Sao lưu: _bk_HR_DANHGIA_CAUHINH_quahan_20261211 (các dòng sẽ sửa).
   Phục hồi: UPDATE c SET ThamSoJson = b.ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH c JOIN dbo._bk_HR_DANHGIA_CAUHINH_quahan_20261211 b ON b.Id = c.Id;
   (11/12/2026, phiên huongdan-kpi) Tình trạng: dòng cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Ten nvarchar(300) = N'Để quá hạn mà không báo cáo (áp dụng đến hết 11/2026 — từ 12/2026 chỉ cảnh báo, không trừ)';
DECLARE @MoTa nvarchar(500) = N'Việc chưa xong, hạn rơi trong tháng, không có dòng báo cáo từ ngày hạn. Từ 12/2026 quá hạn chỉ cảnh báo; trễ hạn chỉ tính khi xác nhận hoàn thành (TRE13 / TRE3).';
SELECT c.Id, CAST(j.[key] AS int) ViTri
INTO #sua
FROM dbo.HR_DANHGIA_CAUHINH c
CROSS APPLY OPENJSON(c.ThamSoJson, '$.tru') j
WHERE c.Ma = 'DIEMTHANG' AND ISNULL(c.IsDeleted,0) = 0 AND c.HieuLucTu >= '20260101' AND ISJSON(c.ThamSoJson) = 1
  AND JSON_VALUE(j.value, '$.ma') = 'QUAHAN' AND ISNULL(JSON_VALUE(j.value, '$.ten'), N'') NOT LIKE N'%từ 12/2026%';
IF NOT EXISTS (SELECT 1 FROM #sua) BEGIN SELECT N'Bỏ qua: không còn phiên bản cần sửa.' KetQua; RETURN; END
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_HR_DANHGIA_CAUHINH_quahan_20261211') IS NULL
    SELECT c.* INTO dbo._bk_HR_DANHGIA_CAUHINH_quahan_20261211 FROM dbo.HR_DANHGIA_CAUHINH c WHERE c.Id IN (SELECT Id FROM #sua);
DECLARE @Id uniqueidentifier, @i int, @p nvarchar(50);
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT Id, ViTri FROM #sua;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @i;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @p = N'$.tru[' + CAST(@i AS nvarchar(10)) + N']';
    UPDATE dbo.HR_DANHGIA_CAUHINH
       SET ThamSoJson = JSON_MODIFY(JSON_MODIFY(ThamSoJson, @p + N'.ten', @Ten), @p + N'.moTa', @MoTa)
     WHERE Id = @Id;
    FETCH NEXT FROM cu INTO @Id, @i;
END
CLOSE cu; DEALLOCATE cu;
COMMIT;
SELECT c.PhienBan, c.HieuLucTu, c.IsActived, JSON_VALUE(j.value,'$.diem') Diem, JSON_VALUE(j.value,'$.ten') Ten
FROM dbo.HR_DANHGIA_CAUHINH c CROSS APPLY OPENJSON(c.ThamSoJson,'$.tru') j
WHERE c.Id IN (SELECT Id FROM #sua) AND JSON_VALUE(j.value,'$.ma') = 'QUAHAN' ORDER BY c.PhienBan;
-- DEV ✓ 11/12 (12 phiên bản 2026 đổi chữ, chỉ ten/moTa QUAHAN khác — kiểm so JSON trước/sau; HR_DIEMTHANG không đổi; lần 2 bỏ qua; sao lưu _bk_HR_DANHGIA_CAUHINH_quahan_20261211) · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; 9 phiên bản 2026, chỉ ten/moTa QUAHAN khác; HR_DIEMTHANG 521 dòng không đổi; sao lưu cùng tên bảng)

/* 02/12/2026 — TẠM ỨNG DỰ ÁN (cột N sheet Lương chính thức, HR_BANGLUONG_THANG.PhuCapKhac) — MẶC ĐỊNH CHO THÁNG CHƯA CHI.
   Nguồn = số ĐÃ CHI trên bảng lương (tổng tạm ứng từ mọi dự án, không tách theo dự án) của 3 tháng ĐÃ CHI TRẢ gần nhất trước tháng xét
   (HR_LUONG_KY_CHITRA.TrangThai = 1; vd xét T11 → T8, T9, T10).
     • có đủ 3 tháng và 3 số bằng nhau → MacDinh = số đó (kể cả 0);
     • khác nhau / thiếu tháng → MacDinh = NULL (để trống, người làm lương tự nhập) + GoiY = số của tháng đã chi gần nhất có dòng.
   Sổ lương dùng MacDinh cho cột N ở tháng chưa chi (dòng chưa duyệt); sửa tay ô N = lưu vết như mọi ô (lịch sử, phục hồi theo lần).
   Cầu nối: tu-md (đọc). PROD + DEV. Chạy lại được. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TamUngDuAn_MacDinh
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    DECLARE @K TABLE (Nam INT, Thang INT, Stt INT);
    INSERT @K SELECT TOP 3 k.Nam, k.Thang, ROW_NUMBER() OVER (ORDER BY k.Nam DESC, k.Thang DESC)
    FROM dbo.HR_LUONG_KY_CHITRA k WHERE k.TrangThai = 1 AND k.Nam * 12 + k.Thang < @Nam * 12 + @Thang ORDER BY k.Nam DESC, k.Thang DESC;
    ;WITH V AS (
        SELECT b.NhanSuId, k.Stt, k.Nam, k.Thang, GiaTri = SUM(ISNULL(b.PhuCapKhac, 0))
        FROM @K k JOIN dbo.HR_BANGLUONG_THANG b ON b.Nam = k.Nam AND b.Thang = k.Thang AND ISNULL(b.IsDeleted, 0) = 0
        GROUP BY b.NhanSuId, k.Stt, k.Nam, k.Thang),
    G AS (
        SELECT NhanSuId, SoThang = COUNT(*), MinV = MIN(GiaTri), MaxV = MAX(GiaTri),
               GoiY = (SELECT TOP 1 v2.GiaTri FROM V v2 WHERE v2.NhanSuId = V.NhanSuId ORDER BY v2.Stt),
               ThangGoiY = (SELECT TOP 1 CAST(v2.Thang AS VARCHAR(2)) + '/' + CAST(v2.Nam AS VARCHAR(4)) FROM V v2 WHERE v2.NhanSuId = V.NhanSuId ORDER BY v2.Stt)
        FROM V GROUP BY NhanSuId)
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        CacThang = JSON_QUERY(ISNULL((SELECT k.Nam, k.Thang FROM @K k ORDER BY k.Stt DESC FOR JSON PATH), '[]')),
        Dong = JSON_QUERY(ISNULL((
            SELECT NhanSuId = CAST(g.NhanSuId AS VARCHAR(36)),
                   MacDinh = CASE WHEN g.SoThang = (SELECT COUNT(*) FROM @K) AND (SELECT COUNT(*) FROM @K) = 3 AND g.MinV = g.MaxV THEN g.MinV END,
                   g.GoiY, g.ThangGoiY,
                   CacSo = JSON_QUERY(ISNULL((SELECT v.Thang, v.Nam, v.GiaTri FROM V v WHERE v.NhanSuId = g.NhanSuId ORDER BY v.Stt DESC FOR JSON PATH), '[]'))
            FROM G g FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

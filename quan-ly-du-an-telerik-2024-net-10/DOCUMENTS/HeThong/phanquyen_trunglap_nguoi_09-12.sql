/* =====================================================================
   09/12/2026 — PHÁT HIỆN QUYỀN TRÙNG LẮP CỦA MỘT NGƯỜI (rải rác ở các nhóm quyền)
   Chủ dự án: «phát hiện ra một người đang có những cái quyền trùng lắp, nó rải rác nằm ở các nhóm quyền».
   Nguồn cấp quyền của 1 người = vai trò chính (TAIKHOAN.VaiTroId) + các nhóm cộng dồn (HT_TAIKHOAN_NHOMQUYEN).
   Trùng = cùng một chức năng (ControllerName) có ≥2 nguồn cùng cấp một thao tác (bit) → gỡ bớt ở 1 nhóm vẫn giữ nguyên quyền.
   CHỈ ĐỌC (không ghi gì). Dùng ở tab «Phân quyền từng người» (/VaiTro) — nút «Phát hiện quyền trùng».
   Đã chạy: DEV 09/12 ✓ + PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD») — thân thủ tục khớp DEV (md5 khác chỉ do chú thích đầu: DEV giữ chú thích, tệp này không). Phục hồi PROD: DROP PROCEDURE dbo.sp_HT_PhanQuyen_TrungLap.
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_PhanQuyen_TrungLap
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    -- 1) Các nguồn cấp quyền cho người này
    DECLARE @src TABLE (VaiTroId UNIQUEIDENTIFIER, NguonTen NVARCHAR(250), LaChinh BIT);
    INSERT @src (VaiTroId, NguonTen, LaChinh)
        SELECT v.Id, LTRIM(RTRIM(v.TenGoi)), 1
        FROM dbo.TAIKHOAN t JOIN dbo.VAITRO v ON v.Id = t.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0
        WHERE t.Id = @iTaiKhoanId
    UNION
        SELECT v.Id, LTRIM(RTRIM(v.TenGoi)), 0
        FROM dbo.HT_TAIKHOAN_NHOMQUYEN n JOIN dbo.VAITRO v ON v.Id = n.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0
        WHERE n.TaiKhoanId = @iTaiKhoanId;

    -- 2) Mặt nạ quyền (6 bit) của từng nguồn × chức năng
    SELECT s.VaiTroId, s.NguonTen, s.LaChinh, LOWER(LTRIM(RTRIM(p.ControllerName))) ControllerName,
           (CASE WHEN p.IsXem = 1 THEN 1 ELSE 0 END
          + CASE WHEN p.IsThem = 1 THEN 2 ELSE 0 END
          + CASE WHEN p.IsCapNhat = 1 THEN 4 ELSE 0 END
          + CASE WHEN p.IsXoa = 1 THEN 8 ELSE 0 END
          + CASE WHEN p.IsDuyet = 1 THEN 16 ELSE 0 END
          + CASE WHEN p.IsThongKe = 1 THEN 32 ELSE 0 END) Ma
    INTO #qn
    FROM @src s JOIN dbo.PHANQUYEN p ON p.VaiTroId = s.VaiTroId
    WHERE p.ControllerName IS NOT NULL;
    DELETE FROM #qn WHERE Ma = 0;

    -- 3) Với mỗi chức năng, bit nào bị ≥2 nguồn cùng cấp = bit trùng
    ;WITH bits AS (
        SELECT ControllerName, b.bit
        FROM #qn CROSS APPLY (VALUES (1), (2), (4), (8), (16), (32)) b(bit)
        WHERE (Ma & b.bit) <> 0
    ), ov AS (
        SELECT ControllerName, bit, COUNT(*) soNguonBit FROM bits GROUP BY ControllerName, bit
    )
    SELECT ControllerName, SUM(CASE WHEN soNguonBit >= 2 THEN bit ELSE 0 END) MaTrung
    INTO #trung
    FROM ov GROUP BY ControllerName
    HAVING SUM(CASE WHEN soNguonBit >= 2 THEN bit ELSE 0 END) > 0;

    -- 4) R0: tổng hợp chức năng trùng + nhóm quyền (để thấy «rải rác ở nhóm nào»)
    SELECT t.ControllerName,
           ISNULL(m.TenGoi, t.ControllerName) TenGoi,
           ISNULL(nq.TenGoi, N'(ngoài nhóm)') NhomQuyen,
           ISNULL(ncha.TenGoi, N'') NhomCha,
           (SELECT COUNT(*) FROM #qn x WHERE x.ControllerName = t.ControllerName) SoNguon,
           t.MaTrung
    FROM #trung t
    OUTER APPLY (SELECT TOP 1 s.TenGoi, s.NhomQuyenId FROM dbo.SYS_MENU s WHERE LOWER(LTRIM(RTRIM(s.ControllerName))) = t.ControllerName ORDER BY ISNULL(s.Sort, 9999)) m
    LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN nq ON nq.Id = m.NhomQuyenId
    LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN ncha ON ncha.Id = nq.ParentId
    ORDER BY ISNULL(ncha.TenGoi, N''), ISNULL(nq.TenGoi, N''), ISNULL(m.TenGoi, t.ControllerName);

    -- 5) R1: chi tiết nguồn cấp cho từng chức năng trùng
    SELECT q.ControllerName, q.NguonTen, q.LaChinh, q.Ma
    FROM #qn q WHERE q.ControllerName IN (SELECT ControllerName FROM #trung)
    ORDER BY q.ControllerName, q.LaChinh DESC, q.NguonTen;
END

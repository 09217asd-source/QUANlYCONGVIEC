/* =====================================================================================================================
   13/12/2026 — HIỆU NĂNG dbo.fn_CL_CHAMNHANH_CongViec (danh mục công việc của dự án / người, dùng ở 12 SP: Nhập nhanh sản lượng, trang QR,
   chấm công nhanh…). Chủ dự án «kiểm tra lại toàn bộ tốc độ của các chức năng liên quan» → «Sửa tiếp» (lưới Nhập nhanh sản lượng 0,9–1,5 s).
   Viết lại dạng tập hợp, kết quả y hệt (đối chiếu xem chú thích trong hàm). Không đổi SP nào.
   CHỐT CHỐNG ĐÈ: dừng nếu hàm đã bị sửa từ nơi khác. Phục hồi: khối chú thích cuối tệp (bản trước 13/12, md5 4A8710E5).
   Đã chạy: DEV 13/12/2026 ✓ · PROD 13/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 A719B406 hai bên; sau chạy đối chiếu lại hàm thật với thân cũ 66.154 dòng × 2 mốc = 0 lệch).
   ===================================================================================================================== */
DECLARE @m VARCHAR(8) = ISNULL(CONVERT(VARCHAR(8), HASHBYTES('MD5', OBJECT_DEFINITION(OBJECT_ID(N'dbo.fn_CL_CHAMNHANH_CongViec'))), 2), '');
IF @m NOT IN ('4A8710E5', 'A719B406') BEGIN DECLARE @s NVARCHAR(400) = N'Dừng: fn_CL_CHAMNHANH_CongViec đã bị sửa từ nơi khác (md5 ' + @m + N') — sinh lại script từ định nghĩa sống.'; THROW 51999, @s, 1; END
GO

/* 09/12/2026 gộp lại (hồi quy 08/12): fn_CL_CHAMNHANH_CongViec ← qr_baocao_sanluong_viecphancong_06-12 */
/* 13/12/2026 hiệu năng (chủ dự án «kiểm tra lại toàn bộ tốc độ…» → «Sửa tiếp»): viết lại dạng tập hợp, KẾT QUẢ Y HỆT.
   Trước: «DaGanDuAn» là EXISTS từng công việc + «x» OUTER APPLY TOP 1 từng công việc → mỗi lần gọi ~0,13–0,46 s trên PROD vì NHANSUCHINHLY
   có lọc đơn vị (RLS fn_RLS_DuAn) chạy lại từng dòng; lưới Nhập nhanh sản lượng gọi 4 lần + một lần mỗi người (0,9–1,5 s dự án lớn).
   Nay: DaGanDuAn = LEFT JOIN tập công việc đã gán trong dự án (một lần); x = LEFT JOIN dòng mới nhất theo NgayApDung (ROW_NUMBER).
   Đối chiếu PROD (chỉ đọc) 13/12: mọi cặp người × dự án trong NHANSUCHINHLY + (người NULL × mọi dự án), 4 mốc ngày
   (13/12/2026, 15/11/2026, 01/08/2026, 01/06/2027) — 66.154 dòng × 4, EXCEPT hai chiều 0 dòng; DEV 11.466 × 4, 0 dòng. */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_CongViec (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER, @iNgay DATE)
RETURNS TABLE
AS
RETURN (
    SELECT cv.Id AS CongViecId, cv.Ma, cv.TenGoi, ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,
           CASE WHEN x.CongViecId IS NULL THEN 0 ELSE 1 END AS DaGan,
           COALESCE(x.MucCong, cv.MucCongMin) AS MucCong, COALESCE(NULLIF(x.DinhMuc, N''), cv.DinhMuc) AS DinhMuc,
           COALESCE(x.DonVi, CAST(cv.DonVi AS FLOAT)) AS DonVi, ISNULL(x.DonVi_GioCong, 8) AS DonVi_GioCong, x.NgayApDung,
           CASE WHEN g.CongViecId IS NULL THEN 0 ELSE 1 END AS DaGanDuAn
    FROM dbo.DM_CONGVIEC cv
    LEFT JOIN (SELECT DISTINCT c2.CongViecId
               FROM dbo.NHANSUCHINHLY n2 JOIN dbo.NHANSUCHINHLY_CONGVIEC c2 ON c2.NhanSuChinhLyId = n2.Id
               WHERE n2.DuAnId = @iDuAnId AND ISNULL(n2.IsDeleted, 0) = 0 AND ISNULL(c2.IsDeleted, 0) = 0
                 AND ISNULL(c2.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@iNgay AS DATETIME))) g ON g.CongViecId = cv.Id
    LEFT JOIN (SELECT c.CongViecId, c.MucCong, c.DinhMuc, c.DonVi, c.DonVi_GioCong, c.NgayApDung,
                      ROW_NUMBER() OVER (PARTITION BY c.CongViecId ORDER BY c.NgayApDung DESC) AS rn
               FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC c ON c.NhanSuChinhLyId = n.Id
               WHERE @iNhanSuId IS NOT NULL AND n.NhanSuId = @iNhanSuId AND n.DuAnId = @iDuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0
                 AND ISNULL(c.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@iNgay AS DATETIME))) x ON x.CongViecId = cv.Id AND x.rn = 1
    WHERE ISNULL(cv.IsDeleted, 0) = 0
);
GO

-- ===== PHỤC HỒI bản trước 13/12 (bỏ dấu -- rồi chạy) =====
-- /* 09/12/2026 gộp lại (hồi quy 08/12): fn_CL_CHAMNHANH_CongViec ← qr_baocao_sanluong_viecphancong_06-12 */
-- CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_CongViec (@iNhanSuId UNIQUEIDENTIFIER, @iDuAnId UNIQUEIDENTIFIER, @iNgay DATE)
-- RETURNS TABLE
-- AS
-- RETURN (
--     SELECT cv.Id AS CongViecId, cv.Ma, cv.TenGoi, ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,
--            CASE WHEN x.CongViecId IS NULL THEN 0 ELSE 1 END AS DaGan,
--            COALESCE(x.MucCong, cv.MucCongMin) AS MucCong, COALESCE(NULLIF(x.DinhMuc, N''), cv.DinhMuc) AS DinhMuc,
--            COALESCE(x.DonVi, CAST(cv.DonVi AS FLOAT)) AS DonVi, ISNULL(x.DonVi_GioCong, 8) AS DonVi_GioCong, x.NgayApDung,
--            -- 06/12/2026: việc đã phân công cho bất kỳ ai trong dự án (Phân bổ nhanh / NS chỉnh lý) — trang QR liệt kê sẵn khi người chưa được giao riêng
--            CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_CONGVIEC c2 JOIN dbo.NHANSUCHINHLY n2 ON n2.Id = c2.NhanSuChinhLyId
--                              WHERE n2.DuAnId = @iDuAnId AND ISNULL(n2.IsDeleted, 0) = 0 AND ISNULL(c2.IsDeleted, 0) = 0 AND c2.CongViecId = cv.Id
--                                AND ISNULL(c2.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@iNgay AS DATETIME))) THEN 1 ELSE 0 END AS DaGanDuAn
--     FROM dbo.DM_CONGVIEC cv
--     OUTER APPLY (SELECT TOP 1 c.CongViecId, c.MucCong, c.DinhMuc, c.DonVi, c.DonVi_GioCong, c.NgayApDung
--                  FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
--                  WHERE @iNhanSuId IS NOT NULL AND n.NhanSuId = @iNhanSuId AND n.DuAnId = @iDuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(c.IsDeleted, 0) = 0
--                    AND c.CongViecId = cv.Id AND ISNULL(c.NgayApDung, '1900-01-01') < DATEADD(DAY, 1, CAST(@iNgay AS DATETIME))
--                  ORDER BY c.NgayApDung DESC) x
--     WHERE ISNULL(cv.IsDeleted, 0) = 0
-- );

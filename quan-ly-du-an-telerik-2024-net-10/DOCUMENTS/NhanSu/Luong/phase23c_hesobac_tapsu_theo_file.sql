/* Phase 23c (30/11/2026) — hệ số bậc 3–7 của VTVL "Tập sự, tạp vụ, bảo vệ, LĐPT" (MaVTVL = 'ts') theo thang lương ĐÃ KÝ
   "Thang luong Ap dung 01.01.2026.xlsx": 1,0815 / 1,1356 / 1,1924 / 1,2520 / 1,3146 (trước: 1,0609 / 1,0927 / 1,1255 / 1,1593 / 1,1941).
   Lưu ý: chính file ghi mức tăng 3%/bậc nhưng từ bậc 3 đang tính 5% — nếu công ty xác nhận là lỗi công thức thì chạy phần HOÀN TÁC cuối file.
   Tại thời điểm chạy KHÔNG có nhân sự nào ở bậc >= 3 của VTVL này → không ảnh hưởng lương đã/đang tính. Chạy PROD + DEV (danh mục). */
SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_tbl_bac_20261130','U') IS NULL
    SELECT b.* INTO dbo._bk_tbl_bac_20261130 FROM dbo.HR_DM_THANGBANG_LUONG_BAC b
    JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = b.VTVLId WHERE v.MaVTVL = 'ts';
UPDATE b SET GiaTriBac = m.GiaTri, GhiChu = LEFT(ISNULL(b.GhiChu,N'') + N' | Theo thang lương ký 01.01.2026', 500), NgaySua = GETDATE(), NguoiSua = 'thangluong-2026'
FROM dbo.HR_DM_THANGBANG_LUONG_BAC b
JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = b.VTVLId AND v.MaVTVL = 'ts'
JOIN (VALUES (3, 1.0815), (4, 1.1356), (5, 1.1924), (6, 1.2520), (7, 1.3146)) m(Bac, GiaTri) ON m.Bac = b.ThuTuBac
WHERE ISNULL(b.IsDeleted,0) = 0;
COMMIT;
GO
/* HOÀN TÁC (nếu cần):
UPDATE b SET GiaTriBac = k.GiaTriBac, GhiChu = k.GhiChu, NgaySua = GETDATE(), NguoiSua = 'hoantac-23c'
FROM dbo.HR_DM_THANGBANG_LUONG_BAC b JOIN dbo._bk_tbl_bac_20261130 k ON k.Id = b.Id;
*/

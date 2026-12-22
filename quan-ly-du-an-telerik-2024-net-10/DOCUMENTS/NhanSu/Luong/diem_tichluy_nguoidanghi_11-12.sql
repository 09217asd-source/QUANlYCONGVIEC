/* ============================================================================
   Điểm tích luỹ cả NGƯỜI ĐÃ NGHỈ (11/12/2026 — chủ dự án «hãy tích luỹ cả những người đã nghỉ»)
   Lỗi: fn_HR_DienTraLuongThang chỉ nối TÀI KHOẢN ĐANG HOẠT ĐỘNG (IsActived = 1) → người đã nghỉ (tài khoản khoá) rơi khỏi
   «diện trả lương» ở MỌI tháng, kể cả tháng họ còn làm và đã nhận lương → sp_DIEMTHANG_Tinh miễn tính điểm ($.mienTru.ngoaiDienLuong).
   PROD 11/12 trước khi sửa: vanglh 8 tháng / 1.110 h, tailt 7 / 1.100 h, thanhhv 7 / 920 h, huyenttn 6 / 876 h, khanhhm 3 / 272 h,
   hieut 2 / 136 h, hanhbh 2 / 80 h không có điểm.
   Sửa: diện trả lương theo THÁNG (point-in-time) — không xét tài khoản còn hoạt động hôm nay; mỗi hồ sơ một tài khoản
   (ưu tiên tài khoản đang hoạt động, rồi tài khoản nối NhanSuId, rồi UserName = MaNhanSu). Chỉ sp_DIEMTHANG_Tinh dùng hàm này.
   Sau đó tính lại điểm T1–T12/2026 (chưa chốt) cho người có giờ năm 2026 mà chưa có điểm tháng đó.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓
   Phục hồi: chạy lại định nghĩa cũ `_saoluu_fn_HR_DienTraLuongThang_truoc_11-12.sql` (cùng thư mục) + xoá dòng HR_DIEMTHANG
   NgayTinh ≥ lúc chạy của người trong _bk_HR_DIEMTHANG_nghi_20261211 (bảng chứa điểm 2026 trước khi tính).
   ============================================================================ */
CREATE OR ALTER FUNCTION dbo.fn_HR_DienTraLuongThang (@Nam INT, @Thang INT)
RETURNS TABLE
AS
/* 06/12/2026 — tài khoản thuộc diện TRẢ LƯƠNG của tháng (như THONGKESOGIOCONGService.LocNguoiTraLuong, không xét chấm công):
   HR_TRALUONG_THANG của tháng nếu tháng đó có; không thì bảng lương HR_BANGLUONG_THANG + lương khoán HR_LUONGKHOAN_THANG kỳ gần nhất ≤ tháng.
   11/12/2026: KHÔNG lọc tài khoản đang hoạt động (người đã nghỉ vẫn thuộc diện của tháng họ được trả lương); mỗi hồ sơ một tài khoản.
   Dùng để miễn tính điểm người không hưởng lương. */
RETURN
WITH k AS (SELECT @Nam * 12 + @Thang AS K),
tl AS (SELECT t.NhanSuId FROM dbo.HR_TRALUONG_THANG t, k WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Nam * 12 + t.Thang = k.K AND t.NhanSuId IS NOT NULL),
ns AS (
    SELECT NhanSuId FROM tl
    UNION
    SELECT b.NhanSuId FROM dbo.HR_BANGLUONG_THANG b, k
    WHERE NOT EXISTS (SELECT 1 FROM tl) AND ISNULL(b.IsDeleted, 0) = 0 AND b.NhanSuId IS NOT NULL
      AND b.Nam * 12 + b.Thang = (SELECT MAX(x.Nam * 12 + x.Thang) FROM dbo.HR_BANGLUONG_THANG x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Nam * 12 + x.Thang <= k.K)
    UNION
    SELECT b.NhanSuId FROM dbo.HR_LUONGKHOAN_THANG b, k
    WHERE NOT EXISTS (SELECT 1 FROM tl) AND ISNULL(b.IsDeleted, 0) = 0 AND b.NhanSuId IS NOT NULL
      AND b.Nam * 12 + b.Thang = (SELECT MAX(x.Nam * 12 + x.Thang) FROM dbo.HR_LUONGKHOAN_THANG x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Nam * 12 + x.Thang <= k.K)
)
SELECT DISTINCT a.TaiKhoanId
FROM ns
CROSS APPLY (
    SELECT TOP (1) TK.Id AS TaiKhoanId
    FROM dbo.TAIKHOAN TK
    WHERE TK.IsDeleted = 0
      AND (TK.NhanSuId = ns.NhanSuId
           OR (TK.NhanSuId IS NULL AND TK.UserName = (SELECT TOP 1 n.MaNhanSu FROM dbo.THONGTINNHANSU n WHERE n.Id = ns.NhanSuId)))
    ORDER BY ISNULL(TK.IsActived, 1) DESC, CASE WHEN TK.NhanSuId = ns.NhanSuId THEN 0 ELSE 1 END, TK.NgayTao DESC
) a;
GO

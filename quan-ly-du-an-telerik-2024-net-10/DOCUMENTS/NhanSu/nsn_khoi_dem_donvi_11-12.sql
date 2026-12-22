/* ============================================================================
   sp_HR_NSN_Khoi_Dem theo đơn vị (11/12/2026 tối, phiên Mô tả smartbee — demo menu PROD)
   Lỗi: /ThongTinNhanSu › Quản lý nhanh tự lọc theo đơn vị của người đăng nhập («Lọc 1») nhưng thẻ khối đếm MỌI đơn vị
        → «Chính thức 15/18» mà danh sách 14 người (PROD: 14 ở HINOVA + 1 đơn vị khác).
   Sửa: tham số tuỳ chọn @iDonViId (NULL = như cũ), FE gửi đơn vị đang lọc. Sinh từ định nghĩa đang chạy (DEV = PROD md5 AF20CB92).
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5 AF20CB92 → 8FC9BD16; không tham số = số cũ) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD 2 tệp SQL bước 1»; PROD trước AF20CB92; HINOVA Chính thức 14); chạy lại cả hai bên sau khi ghi dòng này để md5 khớp
   Phục hồi: _saoluu_sp_HR_NSN_Khoi_Dem_truoc_donvi_11-12.sql
   ============================================================================ */
/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ: khối «Nhân sự trả lương» TÁCH thành CHÍNH THỨC và CỘNG TÁC VIÊN (chỉ đọc, giữ nguyên dữ liệu)
   CHINHTHUC = LoaiNhanVienId 1 chính thức · 2 thử việc · 4 tập sự · 6 không trả lương (Ban giám đốc / cổ đông)
   CTV       = 3 cộng tác viên · 5 thực tập · 7 trả lương theo ngày · 8 khoán tháng
   THOIVU = 9; CHUAXAC = chưa có loại / lệch nguồn chi trả. @iKhoi 'TRALUONG' vẫn dùng được (= CHINHTHUC + CTV).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Khoi_Dem
    @iDonViId UNIQUEIDENTIFIER = NULL   -- 11/12 tối: đếm theo cùng đơn vị màn đang lọc (NULL = mọi đơn vị, như cũ)
AS
BEGIN
    SET NOCOUNT ON;
    -- 03/12: khối trả lương tách CHÍNH THỨC (1 chính thức · 2 thử việc · 4 tập sự · 6 không trả lương) và CỘNG TÁC VIÊN (3 CTV · 5 thực tập · 7 theo ngày · 8 khoán tháng)
    SELECT CASE WHEN LoaiNhanVienId = 9 THEN 'THOIVU' WHEN LoaiNhanVienId IN (1, 2, 4, 6) THEN 'CHINHTHUC' ELSE 'CTV' END Khoi,
           COUNT(*) Tong, SUM(CASE WHEN IsActived = 1 THEN 1 ELSE 0 END) DangLam
    FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND LoaiNhanVienId IS NOT NULL AND (@iDonViId IS NULL OR DonViId = @iDonViId)
    GROUP BY CASE WHEN LoaiNhanVienId = 9 THEN 'THOIVU' WHEN LoaiNhanVienId IN (1, 2, 4, 6) THEN 'CHINHTHUC' ELSE 'CTV' END
    UNION ALL
    SELECT 'CHUAXAC', COUNT(*), SUM(CASE WHEN t.IsActived = 1 THEN 1 ELSE 0 END)
    FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND (@iDonViId IS NULL OR t.DonViId = @iDonViId) AND (t.LoaiNhanVienId IS NULL
        OR (t.LoaiNhanVienId <> 9 AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA c WHERE c.NhanSuId = t.Id AND ISNULL(c.IsDeleted, 0) = 0))
        OR (t.LoaiNhanVienId = 9 AND EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG l WHERE l.NhanSuId = t.Id AND ISNULL(l.IsDeleted, 0) = 0)));
END
GO

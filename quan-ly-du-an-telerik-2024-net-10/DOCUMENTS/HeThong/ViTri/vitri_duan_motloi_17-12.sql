/* =====================================================================================================================
   P1 «MỘT LỐI ĐẶT VỊ TRÍ DỰ ÁN» (17/12/2026) — báo cáo DOCUMENTS/HeThong/RaSoat_BanDo_17-12.md
   Một cửa sổ chung (SBBanDo.moViTriDuAn, site.js) đặt điểm chính + bán kính + điểm thi công phụ của dự án,
   mở từ Quản lý dự án / Dự án của tôi / Chấm công SL / thẻ tóm tắt / Tài sản / Vị trí bản đồ. Một quy tắc quyền:
     ceo (hoặc CEO đơn vị) ∨ quản trị hệ thống ∨ Sửa «Theo dõi dự án» (quanlyduancontroller, dự án trong đơn vị mình)
     ∨ người chủ trì dự án (theo chức năng «Dự án · Quyền người chủ trì», bit Sửa) ∨ người quản lý chấm công dự án (fn_CL_CHAMNHANH_Quyen & 2).
   Không còn theo quyền Quản lý công việc.
   Tệp này: hàm dbo.fn_VITRI_DuAn_QuyenSua. Vá sp_CL_CHAMNHANH (lệnh vitri*) + sp_VITRI_LuuMuc (Loai DUAN) bằng
   vitri_duan_motloi_17-12_sinh.py (chạy SAU tệp này, sinh từ định nghĩa sống, sao lưu _saoluu_*_truoc_P1_17-12.sql).
   Không đổi dữ liệu. Phục hồi: chạy lại 2 tệp _saoluu_* rồi DROP FUNCTION dbo.fn_VITRI_DuAn_QuyenSua.
   Đã chạy: DEV 17/12/2026 ✓ · PROD 17/12/2026 ✓ (md5 hàm F255FCAC khớp DEV)
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_VITRI_DuAn_QuyenSua (@u NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    SET @u = NULLIF(LTRIM(RTRIM(ISNULL(@u, N''))), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' OR @DuAnId IS NULL RETURN 0;          -- người không tài khoản (quét mã) không đặt vị trí dự án
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) RETURN 0;   -- RLS: dự án ngoài đơn vị thì không thấy
    IF dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    IF ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlyduancontroller'), 0) & 4 = 4 RETURN 1;
    IF dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1 AND ISNULL(dbo.fn_DUAN_ChuTri_Ma(@u), 0) & 4 = 4 RETURN 1;
    IF ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId), 0) & 2 = 2 RETURN 1;
    RETURN 0;
END
GO

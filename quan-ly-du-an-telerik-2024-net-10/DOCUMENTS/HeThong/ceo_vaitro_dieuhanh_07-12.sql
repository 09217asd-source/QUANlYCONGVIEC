/* =====================================================================================================================
   CEO → VAI TRÒ «Điều hành (CEO)» (07/12/2026)
   Chủ dự án: «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra — Phân quyền cho ceo trên PROD quyền những chức năng điều hành».
   Điều kiện: đã chạy phanquyen_nhomchucnang_07-12.sql (tạo vai trò «Điều hành (CEO)» + PHANQUYEN).
   · Sao lưu vai trò hiện tại của ceo vào _bk_TAIKHOAN_VaiTro_ceo_20261207 (một lần), rồi đổi TAIKHOAN.VaiTroId của ceo.
   · BE đang chạy xét quyền theo vai trò → có hiệu lực ngay sau khi bộ nhớ quyền BE hết hạn (≤ 1 phút); FE cũ vẫn hiện nút như toàn quyền cho
     tới khi deploy FE mới (Common.ToanQuyenCeo chuyển sang admin) — thao tác ngoài phạm vi điều hành BE sẽ từ chối.
   PHỤC HỒI (chạy khối dưới cùng, bỏ comment):
     UPDATE T SET VaiTroId = B.VaiTroId FROM dbo.TAIKHOAN T JOIN dbo._bk_TAIKHOAN_VaiTro_ceo_20261207 B ON B.Id = T.Id;
   Đã chạy: DEV 07/12 · PROD 07/12/2026 (chủ dự án «Chạy PROD»; _bk lưu vai trò cũ «Quản trị» f8ed5b61…; ceo 138 chức năng, ẩn 29 màn quản trị/danh mục, 72 màn bớt thao tác)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Điều hành (CEO)' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @vt IS NULL THROW 52190, N'Chưa có vai trò «Điều hành (CEO)» — chạy phanquyen_nhomchucnang_07-12.sql trước.', 1;
IF OBJECT_ID('dbo._bk_TAIKHOAN_VaiTro_ceo_20261207', 'U') IS NULL
    SELECT Id, UserName, VaiTroId, GETDATE() LucSaoLuu INTO dbo._bk_TAIKHOAN_VaiTro_ceo_20261207 FROM dbo.TAIKHOAN WHERE UserName = 'ceo';
BEGIN TRAN;
    UPDATE dbo.TAIKHOAN SET VaiTroId = @vt, NgaySua = GETDATE(), NguoiSua = 'claude:ceo-dieuhanh-0712' WHERE UserName = 'ceo' AND ISNULL(VaiTroId, '00000000-0000-0000-0000-000000000000') <> @vt;
COMMIT;
SELECT T.UserName, V.TenGoi VaiTro, B.VaiTroId VaiTroCu FROM dbo.TAIKHOAN T JOIN dbo.VAITRO V ON V.Id = T.VaiTroId
LEFT JOIN dbo._bk_TAIKHOAN_VaiTro_ceo_20261207 B ON B.Id = T.Id WHERE T.UserName = 'ceo';

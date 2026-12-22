/* =====================================================================================================================
   hienltt — CẤP QUYỀN TÀI SẢN (07/12/2026 khuya) — chủ dự án «Cấp quyền Tài sản» (sau khi làm tab Trang chủ «Kế toán – Quản lý»:
   thẻ «Tài sản & hành chính» của hienltt thiếu các màn tài sản vì thongtintaisan = 0).
   Cấp thêm riêng TOÀN QUYỀN (63) các màn Quản lý tài sản: Thông tin tài sản (gốc phân hệ Tài sản — gồm Bảo trì, Mua & giao, Giao nhận xe,
   Kế toán tài sản), Đang quản lý, Cần xử lý, Xe công ty + danh mục tài sản (chủng loại, loại, trạng thái, hãng sản xuất, đơn vị tính).
   Chỉ các mã có trong SYS_MENU được ghi (SP tự lọc); không đụng quyền khác.
   Qua sp_HT_QuyenRieng_Luu (tài khoản thực hiện admin) → có lô + Phục hồi: EXEC dbo.sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='<Lo trả về>'.
   Đã chạy: DEV 07/12/2026 ✓ (lô 7756E82B-B775-4FFE-8E92-1AF73980C673, 7 thay đổi — DEV không có SYS_MENU chungloaitaisan/trangthaitaisan; 7 màn = 63, quyền khác không đổi) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; lô F67F3201-8997-4E65-8821-5DC937DCE453, 7 thay đổi — PROD cũng không có SYS_MENU chungloaitaisan/trangthaitaisan, hai danh mục này vào qua phân hệ Tài sản theo quyền gốc thongtintaisan = 63; quyền khác không đổi)
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @Id IS NULL THROW 50001, N'Không có tài khoản hienltt.', 1;
EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id,
     @iJson = N'[{"c":"thongtintaisancontroller","b":0,"t":63},{"c":"taisandangquanlycontroller","b":0,"t":63},{"c":"taisancanxulycontroller","b":0,"t":63},{"c":"quanlyxecontroller","b":0,"t":63},
                {"c":"chungloaitaisancontroller","b":0,"t":63},{"c":"loaitaisancontroller","b":0,"t":63},{"c":"trangthaitaisancontroller","b":0,"t":63},{"c":"hangsanxuatcontroller","b":0,"t":63},{"c":"donvitinhcontroller","b":0,"t":63}]',
     @iLyDo = N'Chủ dự án 07/12: «Cấp quyền Tài sản» cho hienltt (kế toán – hành chính) — toàn quyền các màn Quản lý tài sản + danh mục tài sản';

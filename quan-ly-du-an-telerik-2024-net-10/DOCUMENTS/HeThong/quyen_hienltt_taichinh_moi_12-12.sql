/* =====================================================================================================================
   hienltt: quyền MẶC ĐỊNH cho các chức năng Tài chính mới (12/12/2026) — chủ dự án: «hãy phân quyền các chức năng mới này mặc định cho hienltt
   (khi cần admin vào phân quyền lại)».
   Trước khi chạy hienltt đã Xem được (mã 1, qua vai trò chung); cấp RIÊNG cho hienltt (HT_QUYEN_RIENG.MaThem = 63, như «Tổng quan» tài chính mã 63)
   để không phụ thuộc vai trò dùng chung — không đổi quyền vai trò / người khác.
     · chiphiduan_kehoachtaichinhcontroller   (02 Kế hoạch chi phí năm)
     · chiphiduan_congnocontroller            (03 Công nợ)
     · chiphiduan_loinhuanphanphoicontroller  (04 Lợi nhuận – Phân phối)
     · chiphiduan_tonghoptaichinhcontroller   (05 Tổng hợp – Đối chiếu – Quyết toán)
   Ghi qua sp_HT_QuyenRieng_Luu (người 'admin' — SP chỉ nhận admin): một «lô» lịch sử HT_QUYEN_RIENG_LS → admin xem / sửa / PHỤC HỒI theo lô ở
   /VaiTro › «Phân quyền từng người». Idempotent (chạy lại không đổi gì).
   ĐÃ CHẠY: DEV ✓ · PROD ✓ 12/12 (4/4 mã hiệu lực 63; chạy 2 lần chỉ 1 lô 4 dòng lịch sử)
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @Id IS NULL THROW 50001, N'Không thấy tài khoản hienltt', 1;
EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id,
     @iJson = N'[{"c":"chiphiduan_kehoachtaichinhcontroller","b":0,"t":63},{"c":"chiphiduan_congnocontroller","b":0,"t":63},{"c":"chiphiduan_loinhuanphanphoicontroller","b":0,"t":63},{"c":"chiphiduan_tonghoptaichinhcontroller","b":0,"t":63}]',
     @iLyDo = N'Chủ dự án 12/12: quyền mặc định cho chức năng Tài chính mới (Kế hoạch chi phí năm · Công nợ · Lợi nhuận – Phân phối · Tổng hợp – Đối chiếu – Quyết toán); admin phân quyền lại khi cần';
GO
/* ---- PHỤC HỒI ----
   Cách 1: /VaiTro › Phân quyền từng người › hienltt › Lịch sử › Phục hồi lô 12/12 (lý do «Chủ dự án 12/12: quyền mặc định…»).
   Cách 2: DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
           EXEC dbo.sp_HT_QuyenRieng_Luu 'admin', @Id, N'[{"c":"chiphiduan_kehoachtaichinhcontroller","b":0,"t":0},{"c":"chiphiduan_congnocontroller","b":0,"t":0},{"c":"chiphiduan_loinhuanphanphoicontroller","b":0,"t":0},{"c":"chiphiduan_tonghoptaichinhcontroller","b":0,"t":0}]', N'Phục hồi: bỏ quyền mặc định Tài chính mới';
*/

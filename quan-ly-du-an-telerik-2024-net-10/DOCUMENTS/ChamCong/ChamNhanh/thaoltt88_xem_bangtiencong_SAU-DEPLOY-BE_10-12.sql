/* =====================================================================================================================
   thaoltt88: cấp thêm XEM màn «Bảng tiền công sản lượng» (bangluongchinhlycontroller) — 10/12/2026
   Chủ dự án: «Cấp thêm Bảng tiền công sản lượng cho thaoltt88» → chọn «Vá BE + cấp sau deploy».
   ⚠ CHỈ CHẠY PROD SAU KHI DEPLOY BE có kiểm phạm vi dự án ở BangLuongChinhLyController (get-list / export / giao-dich-export /
     export-tong-hop) + LuongDieuChinhController get-list (BE/Helper/PhamViDuAn.cs). BE cũ không giới hạn dự án → chạy sớm thì
     thaoltt88 xem được tiền công MỌI dự án.
   Cách cấp: quyền riêng cấp thêm (HT_QUYEN_RIENG.MaThem = 1 Xem) qua sp_HT_QuyenRieng_Luu (có lịch sử HT_QUYEN_RIENG_LS + phục hồi theo lô).
   Chỉ Xem: chốt (Duyệt) / sửa điều chỉnh (Cập nhật) vẫn theo người có thẩm quyền (09/12).
   Đã chạy: PROD 10/12 sau khi chủ dự án báo «Đã deploy BE» (lô HT_QUYEN_RIENG_LS 781A8CA2-45C6-43FA-8934-78898FC91129)
   Phục hồi: EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi='admin', @iTaiKhoanId=<Id thaoltt88>,
             @iJson=N'[{"c":"bangluongchinhlycontroller","b":0,"t":0}]', @iLyDo=N'phục hồi';
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'thaoltt88' AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL THROW 50001, N'Không thấy tài khoản thaoltt88.', 1;
EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @tk,
     @iJson = N'[{"c":"bangluongchinhlycontroller","b":0,"t":1}]',
     @iLyDo = N'10/12 chủ dự án: thaoltt88 xem Bảng tiền công sản lượng 14 dự án được giao (BE giới hạn phạm vi) — claude:thao-btc-1012';
SELECT ControllerName, MaBo, MaThem FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;

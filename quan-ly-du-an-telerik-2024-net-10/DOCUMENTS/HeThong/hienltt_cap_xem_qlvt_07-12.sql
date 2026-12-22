/* =====================================================================================================================
   hienltt — CẤP XEM 3 MÀN QUẢN LÝ VẬT TƯ (07/12/2026) — chủ dự án «hãy đảm bảo hiển thị đủ các màn hình theo link» (Drive Smartbee)
   Hình nhóm 28 «Sơ đồ phần mềm hệ thống»: KẾ TOÁN TÀI CHÍNH gồm QLVT (kho nhập/xuất, vật tư tồn kho / giá vốn) → màn
   Hàng hoá (/HangHoa), Xuất nhập tồn kho (/XuatNhapTonKho), Bảng tổng hợp lợi nhuận (/ThongKeLoiNhuanBanHang).
   hienltt hiện không có quyền Xem → các màn này bị ẩn. Cấp thêm riêng CHỈ Xem + Thống kê (33), không Thêm/Sửa/Xoá/Duyệt.
   Qua sp_HT_QuyenRieng_Luu (tài khoản thực hiện admin) → có lô + Phục hồi: EXEC sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='<Lo trả về>'.
   Đã chạy: PROD 07/12/2026 (chủ dự án «Chạy PROD cả hai») — lô 3E2BFC65-75CD-489A-8956-0EB39F19115A, 3 thay đổi · DEV không chạy (quyền hienltt DEV khác)
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @Id uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id,
     @iJson = N'[{"c":"hanghoacontroller","b":0,"t":33},{"c":"xuatnhaptonkhocontroller","b":0,"t":33},{"c":"thongkeloinhuanbanhangcontroller","b":0,"t":33}]',
     @iLyDo = N'Màn Drive Smartbee nhóm 28 (QLVT thuộc Kế toán tài chính) — chủ dự án «đảm bảo hiển thị đủ các màn hình theo link», chỉ Xem + Thống kê';

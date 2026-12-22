-- «Có gì mới»: popup «Cập nhật dự án» 4 tab + khoá kế hoạch chi phí đã duyệt. DEV ✓ 16/12. PROD: CHƯA — chạy sau khi cài BE + FE CapNhatDuAn4Tab, khi chủ dự án cho phép.
-- Chạy lại không ghi trùng.
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted,0)=0 AND NoiDung LIKE N'%Cập nhật dự án gọn còn 4 tab%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Quản lý dự án', @Nguoi='claude:duan-4tab',
        @NoiDung=N'**Cập nhật dự án gọn còn 4 tab**: Thông tin chung · Giá trị hợp đồng · Tiến độ thanh toán · Kế hoạch thực hiện. Dự toán nhân sự, máy móc, chi phí khác nhập ngay ở tab 04 rồi trình duyệt; khi điều chỉnh, bản đã duyệt vẫn giữ hiệu lực đến lúc duyệt bản mới — [/QuanLyDuAn/Index](/QuanLyDuAn/Index)';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE ISNULL(IsDeleted,0)=0 AND NoiDung LIKE N'%Khoá kế hoạch chi phí đã duyệt%')
    EXEC dbo.sp_HT_PhienBan_GhiThayDoi @PhienBanDangChay='v2026.12.06-b26', @Muc=N'Quản lý dự án', @Nguoi='claude:duan-4tab',
        @NoiDung=N'**Khoá kế hoạch chi phí đã duyệt**: không xoá được; muốn sửa phải ghi lý do điều chỉnh, bản cũ lưu trong lịch sử. Kế hoạch lập ở tab «Kế hoạch thực hiện» thì điều chỉnh tại tab đó — [/KeHoachChiPhi](/KeHoachChiPhi)';
GO

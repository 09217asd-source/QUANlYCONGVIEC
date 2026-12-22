/* 16/12/2026 — Dashboard tài chính: bỏ 2 tab trùng («Tài chính» ô lối tắt, «Tổng hợp» nhúng /KeToan/TongQuanTaiChinh).
   Hai dòng phân quyền tab tương ứng không còn tác dụng → tắt (IsActived = 0) để admin không thấy công tắc thừa ở /VaiTro.
   KHÔNG xoá dòng, KHÔNG đổi PHANQUYEN. Chạy SAU khi cài FE (bản FE cũ còn 2 tab này).
   16/12/2026 tối — chủ dự án «Gộp rồi bỏ»: thêm tab «Đối chiếu chi phí» (gộp vào /QuanLyChi › Chi phí thực tế) → tắt dòng dashboardtaichinh_doichieuchiphicontroller.
   («Tài chính cá nhân» không có dòng SYS_MENU riêng.)
   Phục hồi: UPDATE dbo.SYS_MENU SET IsActived = 1 WHERE ControllerName IN ('dashboardtaichinh_taichinhcontroller','dashboardtaichinh_tonghopcontroller','dashboardtaichinh_doichieuchiphicontroller')
   DEV: đã chạy 16/12/2026 (cả dòng Đối chiếu chi phí).
   PROD 16/12/2026 22:40 (chủ dự án «Chạy PROD»): ĐÃ tắt taichinh + tonghop (sao lưu dbo._bk_SYS_MENU_dashboardtc_20261216, 7 dòng).
     17/12 03:4x sau khi cài gói tcdash3-fe (SystemReleases Id 150): ĐÃ chạy lại PROD → doichieuchiphi tắt (rowcount 1), kiểm kết nối mới ✓.
     (Trước đó) CHƯA tắt doichieuchiphi: FE đang chạy (2026.12.16-intc-fe) còn tab này — tắt sớm thì người không toàn quyền mất tab. Chạy lại tệp này SAU khi cài gói
     SmartBee_FE_1616_KeHoachThucHien_TaiChinh (idempotent, chỉ đổi dòng còn bật). */
UPDATE dbo.SYS_MENU SET IsActived = 0
WHERE ControllerName IN ('dashboardtaichinh_taichinhcontroller', 'dashboardtaichinh_tonghopcontroller', 'dashboardtaichinh_doichieuchiphicontroller') AND ISNULL(IsActived, 1) = 1
GO

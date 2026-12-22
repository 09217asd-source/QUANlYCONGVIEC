/* 12/12/2026 tối — chủ dự án: «trang Tổng quan điều hành (sửa thành trang Tổng quan)».
   Chỉ đổi TÊN hiển thị chức năng SYS_MENU home_dieuhanhcontroller (danh sách quyền / Phân quyền); giữ mã quyền, đường dẫn /?tab=dieuhanh, quyền người dùng.
   Idempotent. Phục hồi: UPDATE SYS_MENU SET TenGoi = N'Tổng quan điều hành' WHERE ControllerName = 'home_dieuhanhcontroller';
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD cả hai tệp đổi tên»; sao lưu _bk_SYS_MENU_tongquan2_20261212) */
UPDATE dbo.SYS_MENU SET TenGoi = N'Tổng quan'
WHERE ControllerName = 'home_dieuhanhcontroller' AND ISNULL(TenGoi, N'') <> N'Tổng quan';
SELECT ControllerName, TenGoi FROM dbo.SYS_MENU WHERE ControllerName = 'home_dieuhanhcontroller';

/* Chạy PROD NGAY SAU khi cài BE + FE có màn «Chấm công sản lượng (New)». 16/12 PROD tạm ẩn mục menu vì FE chưa cài (bấm vào báo lỗi). DEV không ẩn. */
UPDATE dbo.SYS_MENU SET IsShowMenu = 1 WHERE ControllerName = 'chamcongnhansuchinhly_sanluongmoicontroller';

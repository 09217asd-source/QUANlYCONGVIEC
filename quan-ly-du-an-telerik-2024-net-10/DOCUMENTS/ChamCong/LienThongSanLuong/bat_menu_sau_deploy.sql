/* 16/12/2026 — «Đồng bộ sản lượng»: hiện dòng menu SAU KHI đã cài BE + FE mới (trước đó bấm vào sẽ báo không tìm thấy trang).
   Chạy sau lienthong_sanluong_16-12.sql. DEV: chưa · PROD: chưa. Chạy lại không sao. Phục hồi: đặt IsShowMenu = 0. */
UPDATE dbo.SYS_MENU SET IsShowMenu = 1 WHERE ControllerName = 'chamcongnhansuchinhly_lienthongsanluongcontroller' AND ISNULL(IsShowMenu, 0) = 0;

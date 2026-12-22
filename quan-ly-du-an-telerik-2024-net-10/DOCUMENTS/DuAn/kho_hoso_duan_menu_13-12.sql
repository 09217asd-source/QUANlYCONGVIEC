/* ============================================================================
   Menu «Quản lý dự án › 04 Kho lưu trữ hồ sơ» → màn mới «Hồ sơ dự án» /HoSoDuAn/KhoHoSoDuAn (13/12/2026)
   Chủ dự án chọn A (qua phiên «Menu & quyền hienltt theo hình»): mục 04 chuyển sang màn mới; tab «Lưu trữ / hạn sử dụng» vẫn vào từ
   Hồ sơ chung; màn cũ giữ nguyên + link sâu hai chiều; không chép / chuyển tệp.
   - Hiện dòng SYS_MENU 'hosoduan_khohosoduancontroller' (tạo ở kho_hoso_duan_13-12.sql, cùng nhóm quyền với «Hồ sơ dự án») trên menu.
     sb-khung.js mục 04 lấy màn gốc theo thứ tự ["hosoduan/khohosoduan", "hosoduan/khohoso"] → người có quyền màn mới mở màn mới,
     người chỉ có quyền màn cũ vẫn vào Hồ sơ chung › Lưu trữ. Admin bật / tắt ở /VaiTro như mọi chức năng.
   - Dòng cũ 'hosoduancontroller' (Action khohoso) GIỮ NGUYÊN (vẫn là quyền của Hồ sơ chung / hồ sơ dự án, hiện ở thanh lối vào).
   Thứ tự: chạy SAU kho_hoso_duan_13-12.sql; trên PROD chạy SAU khi deploy FE có /HoSoDuAn/KhoHoSoDuAn (trước đó dòng menu ra 404).
   ĐÃ CHẠY: DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «cập nhật trên PROD»; dòng nằm nhóm «04. Kho lưu trữ hồ sơ», IsShowMenu 1, Sort 3)
   PHỤC HỒI: UPDATE dbo.SYS_MENU SET IsShowMenu = 0, Sort = 4 WHERE ControllerName = 'hosoduan_khohosoduancontroller';
   ============================================================================ */
SET NOCOUNT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'hosoduan_khohosoduancontroller')
    THROW 51950, N'Chưa có dòng SYS_MENU hosoduan_khohosoduancontroller — chạy kho_hoso_duan_13-12.sql trước.', 1;
UPDATE dbo.SYS_MENU SET IsShowMenu = 1, Sort = 3   -- đứng trước dòng «Hồ sơ dự án» cũ (Sort 4) trong nhóm
WHERE ControllerName = 'hosoduan_khohosoduancontroller' AND (ISNULL(IsShowMenu, 0) <> 1 OR ISNULL(Sort, 0) <> 3);
SELECT ControllerName, Controller, Action, TenGoi, IsShowMenu, Sort FROM dbo.SYS_MENU
WHERE ControllerName IN ('hosoduan_khohosoduancontroller', 'hosoduancontroller');
GO

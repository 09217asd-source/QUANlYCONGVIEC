/* 10/12/2026 — Gộp «Thống kê báo cáo chấm công» vào màn gốc «Chấm công sản lượng» (/ChamCongNhanSuDuAn), chủ dự án «Gộp Thống kê báo cáo chấm công vào tab màn gốc».
   Màn riêng (tạo 09/12) chỉ là 2 tab «Tổng quan» + «Nhật ký» của Chấm công nhanh — màn gốc đã có sẵn đúng 2 tab này (cùng module, cùng quyền màn gốc).
   CHỈ ẩn khỏi menu (IsShowMenu = 0), giữ dòng + quyền; FE: /ChamCongNhanSuDuAn/ThongKeBaoCao chuyển tới /ChamCongNhanSuDuAn?cn=tq (?tab=nhatky → ?cn=log).
   Đã chạy: DEV 10/12/2026 ✓ · PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD»; sao lưu _bk_SYS_MENU_gop_tkbc_20261210). Idempotent.
*/
IF OBJECT_ID('dbo._bk_SYS_MENU_gop_tkbc_20261210') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_gop_tkbc_20261210 FROM dbo.SYS_MENU
    WHERE ControllerName = 'chamcongnhansuchinhly_thongkebaocaocontroller';
GO
UPDATE dbo.SYS_MENU SET IsShowMenu = 0
WHERE ControllerName = 'chamcongnhansuchinhly_thongkebaocaocontroller' AND IsShowMenu = 1;
SELECT TenGoi, IsShowMenu FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhly_thongkebaocaocontroller';
GO
/* PHỤC HỒI:
UPDATE m SET IsShowMenu = b.IsShowMenu FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_gop_tkbc_20261210 b ON b.ControllerName = m.ControllerName;
*/

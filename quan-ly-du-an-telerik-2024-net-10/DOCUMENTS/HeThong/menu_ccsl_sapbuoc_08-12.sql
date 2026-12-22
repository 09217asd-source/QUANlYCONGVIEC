/* ============================================================
   08/12/2026 — GỌN LUỒNG «Chấm công – Sản lượng dự án» (mức Nhẹ – an toàn)
   Chủ dự án chọn mức «Nhẹ – an toàn»: GIỮ nguyên mọi màn + mục menu, chỉ
   (1) sắp lại thứ tự menu theo BƯỚC công việc, (2) đổi tên 1 mục cho đỡ nhầm.
   KHÔNG ẩn/xoá/gộp màn nào, KHÔNG đổi quyền. (Nút chuyển nhanh giữa các màn
   làm ở FE, không thuộc script này.)

   Thứ tự theo luồng:  Người quản lý → Chuẩn bị → Chấm công → Kết quả → Dữ liệu
     1 Dự án của tôi (quản lý chấm công)        [lối vào người quản lý]
     2 Nhân lực dự án & phân bổ                  [Chuẩn bị: phân công]
     3 Chấm công sản lượng                        [Chấm công: nhập theo ngày]
     4 Chấm công nhanh · QR                        [Chấm công: điểm danh nhanh]
     5 Bảng công dự án                             [Kết quả: tổng hợp công]
     6 Bảng tiền công sản lượng                    [Kết quả: tiền công]
     7 Dữ liệu chấm công lao động (danh sách · nhập Excel)  [Dữ liệu gốc/import]
   (các mục đang ẩn giữ nguyên ẩn, dồn Sort về cuối)

   Idempotent. Đã chạy DEV: 08/12/2026 ; PROD: 08/12/2026
   ============================================================ */
SET NOCOUNT ON;
DECLARE @G uniqueidentifier = 'D1EC8751-31B9-4BEF-8F89-DE5D99DC8739';

IF OBJECT_ID('dbo._bk_SYS_MENU_ccsl_20261208b','U') IS NULL
    SELECT ControllerName, Sort, TenGoi, IsShowMenu
    INTO dbo._bk_SYS_MENU_ccsl_20261208b
    FROM SYS_MENU WHERE NhomQuyenId=@G;

/* -------- Sắp lại thứ tự theo bước (mục đang HIỆN) -------- */
UPDATE SYS_MENU SET Sort=1 WHERE NhomQuyenId=@G AND ControllerName='chamcongchinhly_menuduancuatoicontroller';
UPDATE SYS_MENU SET Sort=2 WHERE NhomQuyenId=@G AND ControllerName='nhansuchinhlycontroller';
UPDATE SYS_MENU SET Sort=3 WHERE NhomQuyenId=@G AND ControllerName='chamcongnhansuchinhlycontroller';
UPDATE SYS_MENU SET Sort=4 WHERE NhomQuyenId=@G AND ControllerName='chamcongchinhly_menuchamnhanhcontroller';
UPDATE SYS_MENU SET Sort=5 WHERE NhomQuyenId=@G AND ControllerName='bangcongcontroller';
UPDATE SYS_MENU SET Sort=6 WHERE NhomQuyenId=@G AND ControllerName='bangluongchinhlycontroller';
UPDATE SYS_MENU SET Sort=7 WHERE NhomQuyenId=@G AND ControllerName='chamcongchinhlycontroller';

/* -------- Đổi tên cho đỡ nhầm (chỉ nhãn menu, giữ chữ «lao động») -------- */
UPDATE SYS_MENU SET TenGoi=N'Dữ liệu chấm công lao động (danh sách · nhập Excel)'
 WHERE NhomQuyenId=@G AND ControllerName='chamcongchinhlycontroller';

/* -------- Mục đang ẩn: giữ ẩn, dồn Sort về cuối -------- */
UPDATE SYS_MENU SET Sort=20 WHERE NhomQuyenId=@G AND ControllerName='chamcongnhansuchinhly_menusanluongnhanhcontroller';
UPDATE SYS_MENU SET Sort=21 WHERE NhomQuyenId=@G AND ControllerName='chamcongnhansuchinhly_menusochamcongcontroller';
UPDATE SYS_MENU SET Sort=22 WHERE NhomQuyenId=@G AND ControllerName='noilamviecchinhlycontroller';

/* -------- KIỂM TRA -------- */
SELECT Sort, TenGoi, ControllerName, CASE WHEN IsShowMenu=1 THEN N'hiện' ELSE N'ẩn' END AS Hien
FROM SYS_MENU WHERE NhomQuyenId=@G ORDER BY IsShowMenu DESC, Sort;

/* ============================================================
   PHỤC HỒI: UPDATE m SET m.Sort=b.Sort, m.TenGoi=b.TenGoi FROM SYS_MENU m
   JOIN dbo._bk_SYS_MENU_ccsl_20261208b b ON b.ControllerName=m.ControllerName
   WHERE m.NhomQuyenId='D1EC8751-31B9-4BEF-8F89-DE5D99DC8739';
   ============================================================ */

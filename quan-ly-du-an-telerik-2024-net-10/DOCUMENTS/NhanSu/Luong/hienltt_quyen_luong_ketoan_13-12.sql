/* 13/12/2026 — Chủ dự án: «hãy cấp quyền lương kế toán cho hienltt».
   hienltt đã ở «Nhóm · Lương» + «Nhóm · Tài chính – Kế toán» (Lương hàng tháng, Kế toán, Cấu hình / phụ cấp / phiếu lương… đủ 6 thao tác).
   Bổ sung ĐỦ thao tác mà chức năng có (theo SYS_MENU.Co*) cho các chức năng lương / kế toán còn thiếu, qua quyền riêng (cấp thêm MaThem):
   Tiền lương · Thu nhập (3 dòng) · Bảng lương · Lương khoán · Kế toán · Định mức chi phí dự án · Lương · Dữ liệu lương (nếu đã có).
   KHÔNG gỡ hạn chế riêng sẵn có (Hệ số lương — danh mục dùng chung chỉ admin). Nhật ký HT_QUYEN_RIENG_LS nếu có trigger/SP; sao lưu _bk_HT_QUYEN_RIENG_hienltt_20261213.
   Trạng thái: CHƯA CHẠY — thử DEV (không ghi) 13/12: hienltt đã có đủ mọi thao tác SYS_MENU cho phép ở cả 10 chức năng → không cần chạy. */
SET XACT_ABORT ON;
DECLARE @Tk uniqueidentifier = (SELECT TOP 1 Id FROM TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @Tk IS NULL THROW 51991, N'Không thấy tài khoản hienltt', 1;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_hienltt_20261213') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_hienltt_20261213 FROM HT_QUYEN_RIENG WHERE TaiKhoanId = @Tk;
DECLARE @Ds TABLE (C varchar(256) PRIMARY KEY, Ma int);
INSERT @Ds (C, Ma)
SELECT m.ControllerName,
       (CASE WHEN m.CoXem = 1 THEN 1 ELSE 0 END) | (CASE WHEN m.CoThem = 1 THEN 2 ELSE 0 END) | (CASE WHEN m.CoCapNhat = 1 THEN 4 ELSE 0 END)
     | (CASE WHEN m.CoXoa = 1 THEN 8 ELSE 0 END) | (CASE WHEN m.CoDuyet = 1 THEN 16 ELSE 0 END) | (CASE WHEN m.CoThongKe = 1 THEN 32 ELSE 0 END)
FROM SYS_MENU m
WHERE m.IsActived = 1 AND m.ControllerName IN ('luong_tienluongcontroller', 'luong_thunhapcontroller', 'luong_thunhap_phongcontroller', 'luong_thunhap_toancongtycontroller',
      'bangluongcontroller', 'luongkhoancontroller', 'ketoancontroller', 'ketoan_dinhmucchiphicontroller', 'luong_dulieucontroller', 'payrollcontroller');
BEGIN TRAN;
UPDATE r SET MaThem = ISNULL(r.MaThem, 0) | d.Ma, NguoiSua = 'claude:hienltt-luong-ketoan', NgaySua = GETDATE(),
       LyDo = LEFT(ISNULL(r.LyDo, N'') + N' [13/12 cấp đủ quyền lương kế toán]', 500)
FROM HT_QUYEN_RIENG r JOIN @Ds d ON d.C = r.ControllerName
WHERE r.TaiKhoanId = @Tk AND (ISNULL(r.MaThem, 0) | d.Ma) <> ISNULL(r.MaThem, 0);
INSERT HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem, HetHan)
SELECT @Tk, d.C, 0, N'13/12 cấp đủ quyền lương kế toán (chủ dự án)', 'claude:hienltt-luong-ketoan', GETDATE(), d.Ma, NULL
FROM @Ds d WHERE NOT EXISTS (SELECT 1 FROM HT_QUYEN_RIENG r WHERE r.TaiKhoanId = @Tk AND r.ControllerName = d.C);
COMMIT;
SELECT d.C, d.Ma CanCo, dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', d.C) HieuLuc FROM @Ds d ORDER BY d.C;
/* PHỤC HỒI:
DECLARE @Tk uniqueidentifier = (SELECT TOP 1 Id FROM TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
DELETE HT_QUYEN_RIENG WHERE TaiKhoanId = @Tk;
INSERT HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_hienltt_20261213;
*/

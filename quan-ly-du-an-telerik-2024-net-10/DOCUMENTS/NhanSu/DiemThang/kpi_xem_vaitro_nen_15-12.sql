/* =====================================================================================================================
   15/12/2026 — Cấp quyền XEM «Điểm đánh giá & KPI» (thongtinnhansu_diemdanhgiacontroller) cho vai trò nền «Cá nhân (tối giản)» (Ma NHAN_VIEN)
   Chủ dự án «Cấp Xem» (sau khi rà: chỉ 7/72 TK có Xem → 65 nhân viên bị ẩn mọi lối vào «KPI của tôi», «Điểm tích luỹ mọi người»,
   «Bảng vinh danh» — hộp 🏅, khối Trang chủ, huy hiệu Điểm danh hôm nay, chuông vinh danh).
   Chỉ Xem (không Thêm / Sửa / Xoá / Duyệt / Thống kê). Dữ liệu trong màn đã giới hạn ở SP: điểm của mình, bảng tích luỹ công khai,
   bảng vinh danh; chấm điểm chỉ quản lý trực tiếp; tiền thưởng chỉ ceo / quyền Duyệt. Admin tắt lại ở /VaiTro (Ma trận) nếu cần.
   Idempotent. ĐÃ CHẠY: DEV ✓ 15/12 (8 → 50/50 TK) · PROD ✓ 15/12 (7 → 72/72 TK, nhân viên thường mã quyền = 1 chỉ Xem)
   PHỤC HỒI: DELETE p FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId
             WHERE v.Ma = 'NHAN_VIEN' AND p.ControllerName = 'thongtinnhansu_diemdanhgiacontroller';
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @vt uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'NHAN_VIEN' AND TenGoi = N'Cá nhân (tối giản)' AND ISNULL(IsDeleted, 0) = 0);
IF @vt IS NULL THROW 52901, N'Không thấy vai trò nền «Cá nhân (tối giản)».', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller') THROW 52902, N'Không thấy chức năng Điểm đánh giá & KPI.', 1;

DECLARE @truoc int = (SELECT COUNT(*) FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                      AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'thongtinnhansu_diemdanhgiacontroller') & 1 = 1);
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE VaiTroId = @vt AND ControllerName = 'thongtinnhansu_diemdanhgiacontroller')
    UPDATE dbo.PHANQUYEN SET IsXem = 1 WHERE VaiTroId = @vt AND ControllerName = 'thongtinnhansu_diemdanhgiacontroller';
ELSE
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @vt, 'thongtinnhansu_diemdanhgiacontroller', 1, 0, 0, 0, 0, 0);

SELECT TruocCoXem = @truoc,
       SauCoXem = (SELECT COUNT(*) FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                   AND dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'thongtinnhansu_diemdanhgiacontroller') & 1 = 1),
       TongTK = (SELECT COUNT(*) FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);

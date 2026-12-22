/* 13/12/2026 — chủ dự án: «cho hienltt toàn quyền» + «các cá nhân còn lại, từng cấp thì toàn quyền» (nhóm Chấm công – Thu nhập).
   Rà PROD: Thu nhập 72/72 (mỗi người phần mình, quản lý thêm phòng mình — phạm vi xét ở máy chủ), Đăng ký OT 71 Xem + Đăng ký
   (quản lý trực tiếp xác nhận / trưởng phòng duyệt theo cấp dưới, không cần quyền Duyệt), Tiền lương = tài khoản kế toán (theo yêu cầu gốc),
   hienltt đủ mọi thao tác (hienltt_quyen_chamcong_thunhap_13-12.sql).
   Còn thiếu cấp CÁ NHÂN ở «Chấm công» (tuần × dự án): 19 / 72 → cấp Xem cho vai trò nền (mọi tài khoản). Người lao động thấy «Chấm công của tôi»
   (chỉ dòng của mình, lệnh «toi»), người quản lý chấm công thấy dự án mình quản lý — phạm vi vẫn xét ở SQL như màn gốc.
   Idempotent. ĐÃ CHẠY: DEV + PROD 13/12. PHỤC HỒI: cuối tệp. */
SET NOCOUNT ON;
DECLARE @Ma varchar(100) = 'chamcongnhanvien_chamcongtuancontroller';
DECLARE @VtNen uniqueidentifier = (SELECT TOP 1 v.Id FROM dbo.VAITRO v
                                   WHERE v.TenGoi = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)')
                                     AND ISNULL(v.IsDeleted, 0) = 0 ORDER BY v.NgayTao);
IF @VtNen IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN WHERE ControllerName = @Ma AND VaiTroId = @VtNen)
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    VALUES (NEWID(), @VtNen, @Ma, 1, 0, 0, 0, 0, 0);
GO
/* PHỤC HỒI:
DELETE p FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId
WHERE p.ControllerName = 'chamcongnhanvien_chamcongtuancontroller'
  AND v.TenGoi = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH'), N'Cá nhân (tối giản)'); */

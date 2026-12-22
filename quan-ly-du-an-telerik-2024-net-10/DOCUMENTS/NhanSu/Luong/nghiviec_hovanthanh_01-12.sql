/* 01/12/2026 — Hồ Văn Thanh (00058) nghỉ việc từ cuối tháng 10/2026 (người dùng xác nhận). Chỉ PROD (DEV không có hồ sơ này).
   THONGTINNHANSU: NgayKetThucHopDong = 31/10/2026 (đã đúng), IsActived = 0 · ghi vết hồ sơ (sp_HR_NhanSu_LuuVet).
   Lương: ẩn dòng bảng lương T11/2026 (tính nhầm sau ngày nghỉ) · ẩn chế độ lương từ 01/12/2026 (ÁP THÂM NIÊN) · khép quá trình bậc lương 31/10/2026.
   Tháng 1–10 giữ nguyên (point-in-time). Sao lưu _bk_nghiviec_thanhhv_20261201. Chạy lại được. */
DECLARE @Id UNIQUEIDENTIFIER = '2D56B8C0-3FB8-4255-A1B1-395CBFF2B469', @Ngay DATE = '2026-10-31';
IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Id) RETURN;
IF OBJECT_ID('dbo._bk_nghiviec_thanhhv_20261201') IS NULL
    SELECT Bang = CAST('BANGLUONG' AS VARCHAR(30)), Id = b.Id, Json = (SELECT b.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) INTO dbo._bk_nghiviec_thanhhv_20261201
    FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Id AND b.Nam = 2026 AND b.Thang > 10
    UNION ALL SELECT 'THAMSO', t.Id, (SELECT t.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = @Id AND t.TuNgay > @Ngay
    UNION ALL SELECT 'QUATRINH', x.Id, (SELECT x.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.HR_QUATRINH_BACLUONG x WHERE x.NhanSuId = @Id AND (x.DenNgay IS NULL OR x.DenNgay > @Ngay)
    UNION ALL SELECT 'NHANSU', n.Id, (SELECT n.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) FROM dbo.THONGTINNHANSU n WHERE n.Id = @Id;
BEGIN TRAN;
UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = @Ngay, IsActived = 0, NgaySua = GETDATE(), NguoiSua = 'nghiviec-2026' WHERE Id = @Id;
UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = 'nghiviec-2026'
WHERE NhanSuId = @Id AND Nam = 2026 AND Thang > 10 AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TrangThaiDuyet, 0) < 2;
UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = 'nghiviec-2026', GhiChu = LEFT(ISNULL(GhiChu, N'') + N' [ẩn: nghỉ việc 31/10/2026]', 500)
WHERE NhanSuId = @Id AND TuNgay > @Ngay AND ISNULL(IsDeleted, 0) = 0;
UPDATE dbo.HR_QUATRINH_BACLUONG SET DenNgay = @Ngay, NgaySua = GETDATE(), NguoiSua = 'nghiviec-2026'
WHERE NhanSuId = @Id AND ISNULL(IsDeleted, 0) = 0 AND TuNgay <= @Ngay AND (DenNgay IS NULL OR DenNgay > @Ngay);
COMMIT;
EXEC dbo.sp_HR_NhanSu_LuuVet @NhanSuId = @Id, @Nguoi = 'nghiviec-2026', @Nguon = N'Nghỉ việc từ 31/10/2026';
SELECT n.HoTen, n.NgayKetThucHopDong, n.IsActived,
       BL_T11 = (SELECT COUNT(*) FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND b.Nam = 2026 AND b.Thang > 10 AND ISNULL(b.IsDeleted, 0) = 0)
FROM dbo.THONGTINNHANSU n WHERE n.Id = @Id;
GO

/* Bổ sung 01/12/2026 (người dùng: «nếu trong tháng 10 có lãnh lương thì vẫn giữ»): kiểm tra T10 — KHÔNG lãnh:
   không có chuyển khoản T10 (dữ liệu Drive T10 có 26 dòng, không có Thanh; lần cuối T8 tạm ứng 5.000.000), không có lương khoán,
   file T10 không có trong NS 3341, BHXH = 0 → ẩn dòng bảng lương T10 (10.841.000, tạo bởi «ceo» 11/11). Sao lưu _bk_bl_t10_thanhhv_20261201.
   UPDATE dbo.HR_BANGLUONG_THANG SET IsDeleted = 1, NguoiSua = 'khong-lanh-t10' WHERE NhanSuId = '2D56B8C0-3FB8-4255-A1B1-395CBFF2B469' AND Nam = 2026 AND Thang = 10; */

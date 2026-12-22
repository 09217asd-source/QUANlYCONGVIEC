/* =====================================================================
   PHASE 26 — CHUẨN HOÁ CẤU HÌNH LƯƠNG 2026 + TẠO THÁNG 01/2027 (01/12/2026)
   Theo DOCUMENTS/NhanSu/Luong/NguyenTac_TinhLuong_HangThang.md mục 6.
   - Sao lưu các dòng 2026 vào _bk_cauhinhluong_20261201 (chỉ lần chạy đầu).
   - Các tháng 2026: tỷ lệ BH dạng thập phân, hệ số OT 1,5/2/3, thử việc 0,85,
     giảm trừ 15.500.000 / 6.200.000 (NQ 110/2025, kỳ tính thuế 2026), chuyên cần nhập theo nghìn → đồng.
   - SoNgayCongChuan: chỉ điền 23 khi đang trống (giữ nguyên 26 nếu kế toán đã đặt) — công chuẩn tính lương lấy J5.
   - LuongToiThieuVung / LuongCoSo / ChiXangXe / IsKhoa: không đổi (chỉ điền 5.310.000 nếu trống).
   - Tạo dòng 2027/01 (sao từ 2026/12 đã chuẩn hoá) nếu chưa có. LTTV 2027 giữ 5.310.000 tới khi có nghị định mới.
   Chạy được nhiều lần. DEV trước, PROD sau — giống hệt. Dòng sửa: NguoiSua = 'cauhinh-chuanhoa-2026'.
   PHỤC HỒI: xem cuối file.
   ===================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo._bk_cauhinhluong_20261201') IS NULL
    SELECT * INTO dbo._bk_cauhinhluong_20261201 FROM dbo.HR_CAUHINH_LUONG WHERE Nam = 2026;
GO
UPDATE c SET
    TyLeBhxhNld = 0.08,  TyLeBhytNld = 0.015, TyLeBhtnNld = 0.01,
    TyLeBhxhDv  = 0.175, TyLeBhytDv  = 0.03,  TyLeBhtnDv  = 0.01, TyLeKpcdDv = 0.02,
    HeSoOtNgayThuong = 1.5, HeSoOtNgayNghi = 2, HeSoOtNgayLe = 3,
    GiamTruBanThan = 15500000, GiamTruNguoiPhuThuoc = 6200000,
    TyLeThuViec = 0.85,
    ChuyenCanMacDinh = CASE WHEN c.ChuyenCanMacDinh > 0 AND c.ChuyenCanMacDinh < 1000 THEN c.ChuyenCanMacDinh * 1000 ELSE c.ChuyenCanMacDinh END,
    SoNgayCongChuan = ISNULL(NULLIF(c.SoNgayCongChuan, 0), 23),
    LuongToiThieuVung = ISNULL(NULLIF(c.LuongToiThieuVung, 0), 5310000),
    NgaySua = GETDATE(), NguoiSua = N'cauhinh-chuanhoa-2026'
FROM dbo.HR_CAUHINH_LUONG c
WHERE c.Nam = 2026 AND ISNULL(c.IsDeleted, 0) = 0
  AND (   ISNULL(c.TyLeBhxhNld, -1) <> 0.08 OR ISNULL(c.TyLeBhytNld, -1) <> 0.015 OR ISNULL(c.TyLeBhtnNld, -1) <> 0.01
       OR ISNULL(c.TyLeBhxhDv, -1) <> 0.175 OR ISNULL(c.TyLeBhytDv, -1) <> 0.03 OR ISNULL(c.TyLeBhtnDv, -1) <> 0.01 OR ISNULL(c.TyLeKpcdDv, -1) <> 0.02
       OR ISNULL(c.HeSoOtNgayThuong, -1) <> 1.5 OR ISNULL(c.HeSoOtNgayNghi, -1) <> 2 OR ISNULL(c.HeSoOtNgayLe, -1) <> 3
       OR ISNULL(c.GiamTruBanThan, -1) <> 15500000 OR ISNULL(c.GiamTruNguoiPhuThuoc, -1) <> 6200000 OR ISNULL(c.TyLeThuViec, -1) <> 0.85
       OR (c.ChuyenCanMacDinh > 0 AND c.ChuyenCanMacDinh < 1000) OR ISNULL(c.SoNgayCongChuan, 0) = 0 OR ISNULL(c.LuongToiThieuVung, 0) = 0);
PRINT N'Chuẩn hoá 2026: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' dòng.';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HR_CAUHINH_LUONG WHERE Nam = 2027 AND Thang = 1 AND ISNULL(IsDeleted, 0) = 0)
BEGIN
    INSERT dbo.HR_CAUHINH_LUONG (Id, Nam, Thang, LuongCoSo, LuongToiThieuVung, SoNgayCongChuan,
        TyLeBhxhNld, TyLeBhytNld, TyLeBhtnNld, TyLeBhxhDv, TyLeBhytDv, TyLeBhtnDv, TyLeKpcdDv,
        HeSoOtNgayThuong, HeSoOtNgayNghi, HeSoOtNgayLe, GiamTruBanThan, GiamTruNguoiPhuThuoc, TyLeThuViec, ChuyenCanMacDinh,
        IsKhoa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsActived, ChiXangXe)
    SELECT TOP (1) NEWID(), 2027, 1, c.LuongCoSo, ISNULL(NULLIF(c.LuongToiThieuVung, 0), 5310000), 23,
        0.08, 0.015, 0.01, 0.175, 0.03, 0.01, 0.02,
        1.5, 2, 3, 15500000, 6200000, 0.85, c.ChuyenCanMacDinh,
        0, N'Tạo từ 12/2026 (phase26). Cập nhật LTTV nếu có nghị định mới áp dụng 2027.', GETDATE(), N'cauhinh-chuanhoa-2026', 0, 1, ISNULL(c.ChiXangXe, 1)
    FROM dbo.HR_CAUHINH_LUONG c
    WHERE c.Nam = 2026 AND c.Thang = 12 AND ISNULL(c.IsDeleted, 0) = 0
    ORDER BY c.NgaySua DESC, c.NgayTao DESC;
    PRINT N'Tạo cấu hình 01/2027: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' dòng.';
END
GO
/* ---------- PHỤC HỒI (chạy tay nếu cần) ----------
UPDATE c SET c.TyLeBhxhNld=b.TyLeBhxhNld, c.TyLeBhytNld=b.TyLeBhytNld, c.TyLeBhtnNld=b.TyLeBhtnNld, c.TyLeBhxhDv=b.TyLeBhxhDv,
  c.TyLeBhytDv=b.TyLeBhytDv, c.TyLeBhtnDv=b.TyLeBhtnDv, c.TyLeKpcdDv=b.TyLeKpcdDv, c.HeSoOtNgayThuong=b.HeSoOtNgayThuong,
  c.HeSoOtNgayNghi=b.HeSoOtNgayNghi, c.HeSoOtNgayLe=b.HeSoOtNgayLe, c.GiamTruBanThan=b.GiamTruBanThan,
  c.GiamTruNguoiPhuThuoc=b.GiamTruNguoiPhuThuoc, c.TyLeThuViec=b.TyLeThuViec, c.ChuyenCanMacDinh=b.ChuyenCanMacDinh,
  c.SoNgayCongChuan=b.SoNgayCongChuan, c.LuongToiThieuVung=b.LuongToiThieuVung, c.NgaySua=b.NgaySua, c.NguoiSua=b.NguoiSua
FROM dbo.HR_CAUHINH_LUONG c JOIN dbo._bk_cauhinhluong_20261201 b ON b.Id = c.Id;
DELETE dbo.HR_CAUHINH_LUONG WHERE Nam = 2027 AND Thang = 1 AND NguoiTao = N'cauhinh-chuanhoa-2026';
---------------------------------------------------- */

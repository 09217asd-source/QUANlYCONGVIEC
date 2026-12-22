/* =====================================================================================================================
   05/12/2026 — ĐÁNH DẤU BẤT THƯỜNG (KHÔNG SỬA SỐ) cho dòng lương thực tế khác thường
   Chủ dự án xác nhận: lương T9/2026 Lê Quang Hải (00059) [+ bổ sung (3): Trần Thị Bích Trâm (00010) T9] thực lĩnh 197.696.500 đ là SỐ THỰC TẾ (tạm ứng dự án N = 180.000.000 đ,
   đã chuyển khoản đúng 197.696.500 đ) → chỉ đánh dấu bất thường, KHÔNG đổi số.
   (1) sp_HR_BANGLUONG_TongHop trả thêm GhiChu (HR_BANGLUONG_THANG.GhiChu) → Sổ lương hiện ở cột «Ghi chú» sheet Lương chính thức + dòng ⚠ chân sheet.
   (2) Ghi GhiChu cho đúng dòng (chỉ khi GhiChu đang trống) — không đổi số tiền, trạng thái, NgaySua/NguoiSua. Sao lưu _bk_bl_ghichu_20261205.
   Idempotent. Chạy DEV trước (DEV không có dòng này → 0 dòng), PROD khi chủ dự án nói rõ.
   Phục hồi: UPDATE b SET GhiChu = k.GhiChu FROM dbo.HR_BANGLUONG_THANG b JOIN dbo._bk_bl_ghichu_20261205 k ON k.Id = b.Id;
             SP: bỏ dòng «GhiChu = …» (cột thêm, FE cũ bỏ qua — vô hại).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_BANGLUONG_TongHop @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50201, N'Chọn kỳ (tháng/năm).', 1;
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((
            SELECT n.HoTen, n.MaNhanSu, NhanSuId = n.Id, PhongBan = pb.TenGoi, ChucVu = cv.TenChucVu,
                   LoaiTaiKy = (SELECT TOP 1 lt.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1))) lt),   -- [01/12] loại tại tháng: 1,2,4 → sheet chính thức; 3,8 → CTV; 9 → thời vụ (như file lương)
                   LuongCoBan = ISNULL(b.LuongTinhLuong, 0),
                   LcbNgay = CASE WHEN ISNULL(b.SoNgayCongChuan, 0) > 0 THEN ROUND(ISNULL(b.LuongTinhLuong, 0) / b.SoNgayCongChuan, 0) ELSE 0 END,
                   LcbGio = CASE WHEN ISNULL(b.SoNgayCongChuan, 0) > 0 THEN ROUND(ISNULL(b.LuongTinhLuong, 0) / b.SoNgayCongChuan / 8, 0) ELSE 0 END,
                   SoCong = ISNULL(b.SoNgayCongThucTe, 0), SoCongChuan = ISNULL(b.SoNgayCongChuan, 0),
                   LcbThucLanh = ISNULL(b.LuongTheoNgayCong, 0) - ISNULL(b.TongBaoHiemNlD, 0),
                   PcAnTrua = ISNULL(b.PhuCapAnTrua, 0), PcDienThoai = ISNULL(b.PhuCapDienThoai, 0), PcCtp = ISNULL(b.PhuCapCongTacPhiThuongXuyen, 0),
                   PcVpp = ISNULL(b.PhuCapVanPhongPham, 0), PcXangXe = ISNULL(b.PhuCapXangXe, 0), ChuyenCan = ISNULL(b.PhuCapChuyenCan, 0), PcDocHai = ISNULL(b.PhuCapDocHai, 0),
                   ThuongHieuSuat = ISNULL(b.KpiAmount, 0), ThuongKhac = ISNULL(b.ThuongKhac, 0),
                   GioOtThuong = ISNULL(tc.SoGioOT, 0), TienOtThuong = ISNULL(tc.ThanhTienOTThuong, 0) + ISNULL(tc.TangThemOTThuong, 0),
                   GioOtCuoiTuan = ISNULL(tc.SoGioOTWeekend, 0), TienOtCuoiTuan = ISNULL(tc.ThanhTienOTWeekend, 0) + ISNULL(tc.TangThemOTWeekend, 0),
                   TienOtBangLuong = ISNULL(b.OvertimeAmount, 0),
                   TamUngDuAn = ISNULL(b.PhuCapKhac, 0),
                   TongCong = ISNULL(b.TongThuNhap, 0),
                   Bhxh = ISNULL(b.BhxhNlD, 0), Bhyt = ISNULL(b.BhytNlD, 0), Bhtn = ISNULL(b.BhtnNlD, 0), ThueTncn = ISNULL(b.ThueTncn, 0),
                   TamUng = ISNULL(b.TamUng, 0), KhauTruKhac = ISNULL(b.KhauTruKhac, 0),
                   TongGiamTru = ISNULL(b.TongBaoHiemNlD, 0) + ISNULL(b.ThueTncn, 0) + ISNULL(b.TamUng, 0) + ISNULL(b.KhauTruKhac, 0),
                   ThucLanh = ISNULL(b.ThucLinh, 0),
                   SoTaiKhoan = NULLIF(LTRIM(RTRIM(n.SoTaiKhoan)), ''), NguoiNhan = COALESCE(NULLIF(LTRIM(RTRIM(n.ChuTaiKhoan)), ''), n.HoTen),
                   NganHang = NULLIF(LTRIM(RTRIM(n.NganHang)), ''), DuyetLuong = ISNULL(b.TrangThaiDuyet, 0),
                   GhiChu = NULLIF(LTRIM(RTRIM(b.GhiChu)), '')   -- [05/12] ghi chú dòng bảng lương (dấu «⚠ Bất thường — đã xác nhận…» hiện ở cột Ghi chú + chân sheet Sổ lương)
            FROM dbo.HR_BANGLUONG_THANG b
            JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
            LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
            OUTER APPLY (SELECT TOP (1) t.* FROM dbo.HR_TANGCA_THANG t WHERE t.NhanSuId = b.NhanSuId AND t.Nam = @Nam AND t.Thang = @Thang AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY t.NgaySua DESC, t.NgayTao DESC) tc
            WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0
            ORDER BY pb.TenGoi, n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
IF OBJECT_ID('dbo._bk_bl_ghichu_20261205') IS NULL
    SELECT b.Id, b.NhanSuId, b.Nam, b.Thang, b.ThucLinh, b.GhiChu, NgaySaoLuu = GETDATE()
    INTO dbo._bk_bl_ghichu_20261205
    FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
    WHERE n.MaNhanSu = '00059' AND b.Nam = 2026 AND b.Thang = 9 AND ISNULL(b.IsDeleted, 0) = 0;
GO
UPDATE b SET GhiChu = N'⚠ Bất thường — ĐÃ XÁC NHẬN số thực tế (chủ dự án 05/12/2026): tạm ứng dự án 180.000.000 đ, thực lĩnh 197.696.500 đ = số đã chuyển khoản. Chỉ đánh dấu, không sửa số.'
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
WHERE n.MaNhanSu = '00059' AND b.Nam = 2026 AND b.Thang = 9 AND ISNULL(b.IsDeleted, 0) = 0
  AND b.ThucLinh = 197696500 AND NULLIF(LTRIM(RTRIM(b.GhiChu)), '') IS NULL;
SELECT SoDongDanhDau = @@ROWCOUNT;
GO
-- (3) 05/12/2026 bổ sung: Trần Thị Bích Trâm (00010) T9/2026 — tạm ứng dự án 181.500.000 đ, thực lĩnh 196.295.864 đ = số đã chuyển khoản (chủ dự án: chỉ đánh dấu)
IF OBJECT_ID('dbo._bk_bl_ghichu_20261205') IS NOT NULL
    INSERT dbo._bk_bl_ghichu_20261205 (Id, NhanSuId, Nam, Thang, ThucLinh, GhiChu, NgaySaoLuu)
    SELECT b.Id, b.NhanSuId, b.Nam, b.Thang, b.ThucLinh, b.GhiChu, GETDATE()
    FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
    WHERE n.MaNhanSu = '00010' AND b.Nam = 2026 AND b.Thang = 9 AND ISNULL(b.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo._bk_bl_ghichu_20261205 k WHERE k.Id = b.Id);
GO
UPDATE b SET GhiChu = N'⚠ Bất thường — ĐÃ XÁC NHẬN số thực tế (chủ dự án 05/12/2026): tạm ứng dự án 181.500.000 đ, thực lĩnh 196.295.864 đ = số đã chuyển khoản. Chỉ đánh dấu, không sửa số.'
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
WHERE n.MaNhanSu = '00010' AND b.Nam = 2026 AND b.Thang = 9 AND ISNULL(b.IsDeleted, 0) = 0
  AND b.ThucLinh = 196295864 AND NULLIF(LTRIM(RTRIM(b.GhiChu)), '') IS NULL;
GO

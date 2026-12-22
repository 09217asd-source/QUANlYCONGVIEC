/* 01/12/2026 — ĐỐI CHIẾU & TÁCH BẠCH lương T8–T10/2026 theo file "Lương HNV T8/T9/T10.2026" (công thức NS 3341).
   Công thức file: H = E/J5×G − F · L = I+J+K · M = H+L · O (Thực nhận) = M + N (cộng tạm ứng DA) · Q (Thanh toán) = O − P.
   Kết quả đối chiếu (DOCUMENTS/NhanSu/Luong/DoiChieu_T8-T10_01-12.md): công thức hệ thống khớp; lệch chỉ do DỮ LIỆU:
     (A) "Thêm giờ/Mừng SN" (K) bị nhập gộp vào "Tạm ứng DA" (PhuCapKhac, HR_PHUCAP_KY loại TAMUNG_DA) — 19 người-tháng.
     (B) T8: tạm ứng lương 5.000.000 × 14 người chưa nhập (TamUng = 0).
     (C) T9 Hồ Văn Thanh: file ghi "Tháng này không tính lương", Thanh toán = 0.
   Script này KHÔNG đổi tổng thu nhập ở (A) — chỉ tách đúng cột; (B), (C) đổi số Thanh toán cho khớp file.
   Có sao lưu trước. Chạy GIỐNG NHAU trên PROD và DEV (DEV chỉ cập nhật dòng tồn tại). ĐÃ CHẠY 01/12/2026 trên PROD (sửa 27 dòng) và DEV (sửa 11 dòng) — chạy lại an toàn (điều kiện chặn sửa lặp). */
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_bangluong_tachbach_20261201') IS NULL
    SELECT b.* INTO dbo._bk_bangluong_tachbach_20261201 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Nam = 2026 AND b.Thang IN (8, 9, 10);

DECLARE @F TABLE (Thang INT, HoTen NVARCHAR(200), Cot CHAR(1), SoTien DECIMAL(18,2));
INSERT @F VALUES
(8, N'Huỳnh Nhật Vũ', 'P', 5000000),
(8, N'Hồ Hữu Hiếu', 'P', 5000000),
(8, N'Hồ Văn Thanh', 'P', 5000000),
(8, N'Lê Quang Hải', 'P', 5000000),
(8, N'Lương Quốc Việt', 'P', 5000000),
(8, N'Nguyễn Trần Anh Kim', 'P', 5000000),
(8, N'Nguyễn Xuân Vũ', 'K', 3218182),
(8, N'Nguyễn Xuân Vũ', 'P', 5000000),
(8, N'Nguyễn Đình Tân', 'K', 518182),
(8, N'Nguyễn Đình Tân', 'P', 5000000),
(8, N'Phạm Xuân Hoàng', 'K', 1567614),
(8, N'Phạm Xuân Hoàng', 'P', 5000000),
(8, N'Trần Minh Tuấn', 'K', 2012500),
(8, N'Trần Minh Tuấn', 'P', 5000000),
(8, N'Trần Thị Bích Trâm', 'K', 1655682),
(8, N'Trần Thị Bích Trâm', 'P', 5000000),
(8, N'Trịnh Cao Sơn', 'K', 4042330),
(8, N'Trịnh Cao Sơn', 'P', 5000000),
(8, N'Từ Công Hiếu', 'P', 5000000),
(8, N'Đặng Minh Khuyên', 'P', 5000000),
(9, N'Huỳnh Nhật Vũ', 'K', 1000000),
(9, N'Hồ Văn Thanh', 'K', 500000),
(9, N'Lê Quang Hải', 'K', 500000),
(9, N'Lương Quốc Việt', 'K', 1500000),
(9, N'Nguyễn Đình Tân', 'K', 194318),
(9, N'Phạm Xuân Hoàng', 'K', 1500000),
(9, N'Trần Minh Tuấn', 'K', 398864),
(9, N'Trần Thị Bích Trâm', 'K', 598864),
(9, N'Trịnh Cao Sơn', 'K', 1500000),
(9, N'Từ Công Hiếu', 'K', 500000),
(10, N'Nguyễn Trần Anh Kim', 'K', 500000),
(10, N'Trần Thị Bích Trâm', 'K', 2261364),
(10, N'Đặng Minh Khuyên', 'K', 500000);

-- (A) tách Thêm giờ/Mừng SN khỏi Tạm ứng DA: ThuongKhac = K, PhuCapKhac = PhuCapKhac − K (thực lĩnh giữ nguyên)
UPDATE b SET b.ThuongKhac = f.SoTien, b.PhuCapKhac = ISNULL(b.PhuCapKhac, 0) - f.SoTien,
       b.NguoiSua = N'doichieu-file-2026', b.NgaySua = GETDATE()
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
JOIN @F f ON f.Cot = 'K' AND f.Thang = b.Thang AND LTRIM(RTRIM(n.HoTen)) = f.HoTen
WHERE b.Nam = 2026 AND ISNULL(b.ThuongKhac, 0) = 0 AND ISNULL(b.PhuCapKhac, 0) >= f.SoTien;

-- (B) T8 tạm ứng lương theo file: TamUng = P, Thanh toán = Thực nhận − P
UPDATE b SET b.TamUng = f.SoTien, b.ThucLinh = ISNULL(b.ThucLinh, 0) - f.SoTien,
       b.NguoiSua = N'doichieu-file-2026', b.NgaySua = GETDATE()
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
JOIN @F f ON f.Cot = 'P' AND f.Thang = b.Thang AND LTRIM(RTRIM(n.HoTen)) = f.HoTen
WHERE b.Nam = 2026 AND ISNULL(b.TamUng, 0) = 0;

-- (C) T9 Hồ Văn Thanh: không tính lương tháng này → khấu trừ khác = thực nhận, Thanh toán = 0
UPDATE b SET b.KhauTruKhac = ISNULL(b.ThucLinh, 0), b.ThucLinh = 0, b.GhiChu = N'Tháng này không tính lương (theo file lương T9/2026)',
       b.NguoiSua = N'doichieu-file-2026', b.NgaySua = GETDATE()
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
WHERE b.Nam = 2026 AND b.Thang = 9 AND LTRIM(RTRIM(n.HoTen)) = N'Hồ Văn Thanh' AND ISNULL(b.KhauTruKhac, 0) = 0 AND ISNULL(b.ThucLinh, 0) > 0;

COMMIT;
/* PHỤC HỒI: UPDATE b SET ThuongKhac = k.ThuongKhac, PhuCapKhac = k.PhuCapKhac, TamUng = k.TamUng, KhauTruKhac = k.KhauTruKhac, ThucLinh = k.ThucLinh, GhiChu = k.GhiChu
             FROM dbo.HR_BANGLUONG_THANG b JOIN dbo._bk_bangluong_tachbach_20261201 k ON k.Id = b.Id; */

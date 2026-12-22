/* 01/12/2026 — CHỈNH LOẠI NHÂN VIÊN THEO THỜI ĐIỂM cho khớp danh sách file lương (người dùng: «nếu dư là thuộc đối tượng Khoán, chỉnh lại ThongTinNhanSu cho đúng»).
   Đối chiếu sheet CTV của file T1–T4, T8–T10 với Sổ lương: người có lương khoán trong tháng mà file không xếp vào CTV = khoán / thời vụ (loại 9) TẠI THÁNG ĐÓ.
   Ghi diễn biến loại (HR_NHANSU_DIENBIEN_LOAI) theo ngày — các tháng khác giữ nguyên; loại hiện tại trên hồ sơ không đổi (đều là CTV).
     • Hoàng Minh Khánh        : 01/12/2025 → loại 9 (khoán) · 01/04/2026 → loại 3 (CTV, có trong sheet CTV 4, 5.26)
     • Lê Thị Thanh Thảo (vào 01/01/2026): 01/01/2026 → loại 9 · 01/02/2026 → loại 3 (có trong sheet CTV 2 trở đi)
     • Trương Thị Ngọc Huyền   : 01/04/2026 → loại 9 · 01/05/2026 → loại 3
   Sao lưu _bk_dienbien_loai_20261201. Chỉ PROD (DEV không có các hồ sơ này). Chạy lại được. */
IF OBJECT_ID('dbo._bk_dienbien_loai_20261201') IS NULL SELECT * INTO dbo._bk_dienbien_loai_20261201 FROM dbo.HR_NHANSU_DIENBIEN_LOAI;
GO
DECLARE @t TABLE (HoTen NVARCHAR(200), VaoCty DATE, TuNgay DATE, Loai INT, GhiChu NVARCHAR(300));
INSERT @t VALUES
 (N'Hoàng Minh Khánh', NULL, '2025-12-01', 9, N'Khoán (không có trong sheet CTV file T1–T3/2026)'),
 (N'Hoàng Minh Khánh', NULL, '2026-04-01', 3, N'CTV (sheet CTV 4, 5.26)'),
 (N'Lê Thị Thanh Thảo', '2026-01-01', '2026-01-01', 9, N'Khoán (không có trong sheet CTV file T1/2026)'),
 (N'Lê Thị Thanh Thảo', '2026-01-01', '2026-02-01', 3, N'CTV (sheet CTV 2/2026 trở đi)'),
 (N'Trương Thị Ngọc Huyền', NULL, '2026-04-01', 9, N'Khoán (không có trong sheet CTV file T4/2026)'),
 (N'Trương Thị Ngọc Huyền', NULL, '2026-05-01', 3, N'CTV');
-- dòng khởi tạo trùng ngày → sửa loại; ngày mới → thêm
UPDATE d SET LoaiNhanVienId = t.Loai, GhiChu = t.GhiChu, Nguon = N'theo-file', NgaySua = GETDATE(), NguoiSua = 'dienbien-file'
FROM dbo.HR_NHANSU_DIENBIEN_LOAI d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId JOIN @t t ON t.HoTen = n.HoTen AND (t.VaoCty IS NULL OR CAST(n.NgayVaoCty AS DATE) = t.VaoCty)
WHERE d.IsDeleted = 0 AND d.TuNgay = t.TuNgay AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(d.LoaiNhanVienId, -1) <> t.Loai;
INSERT dbo.HR_NHANSU_DIENBIEN_LOAI (NhanSuId, TuNgay, LoaiNhanVienId, IsChamCong, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
SELECT n.Id, t.TuNgay, t.Loai, ISNULL(n.IsChamCong, 0), t.GhiChu, N'theo-file', GETDATE(), 'dienbien-file', 0
FROM @t t JOIN dbo.THONGTINNHANSU n ON n.HoTen = t.HoTen AND (t.VaoCty IS NULL OR CAST(n.NgayVaoCty AS DATE) = t.VaoCty) AND ISNULL(n.IsDeleted, 0) = 0
WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DIENBIEN_LOAI d WHERE d.NhanSuId = n.Id AND d.IsDeleted = 0 AND d.TuNgay = t.TuNgay);
SELECT n.HoTen, d.TuNgay, d.LoaiNhanVienId, d.Nguon FROM dbo.HR_NHANSU_DIENBIEN_LOAI d JOIN dbo.THONGTINNHANSU n ON n.Id = d.NhanSuId
WHERE d.IsDeleted = 0 AND n.HoTen IN (N'Hoàng Minh Khánh', N'Lê Thị Thanh Thảo', N'Trương Thị Ngọc Huyền') ORDER BY n.HoTen, d.TuNgay;
GO

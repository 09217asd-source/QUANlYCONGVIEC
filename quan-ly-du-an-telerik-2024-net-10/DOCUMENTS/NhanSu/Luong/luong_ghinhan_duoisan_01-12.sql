/* 01/12/2026 — GHI NHẬN CHÊNH LỆCH: lương thoả thuận thấp hơn mức sàn Thang bảng lương (file «THANG BẢNG LƯƠNG TỪ 1.1.26»),
   theo quyết định của người dùng «Ghi nhận, không đổi» — không truy lĩnh, không đổi thang, không đổi bậc.
   Sổ lương: dòng nằm trong giai đoạn ghi nhận → ghi chú xám (không tính là lỗi khi rà soát); ngoài giai đoạn vẫn cảnh báo.
   Áp cho 6 người lương 5.400.000 từ T7/2026 (thấp hơn cả bậc 1): Hồ Văn Thanh, Nguyễn Trần Anh Kim, Nguyễn Xuân Vũ, Trần Minh Tuấn,
   Đặng Minh Khuyên (nv bậc 1 = 5.575.500), Trịnh Cao Sơn (leader bậc 1 = 5.734.800). Danh sách đọc qua sp_HR_SOLUONG_DonVi (GhiNhanSan). PROD + DEV. */
IF OBJECT_ID('dbo.HR_LUONG_GHINHAN_DUOISAN') IS NULL
CREATE TABLE dbo.HR_LUONG_GHINHAN_DUOISAN (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_LUONG_GHINHAN_DUOISAN PRIMARY KEY DEFAULT NEWID(),
    NhanSuId UNIQUEIDENTIFIER NOT NULL, TuNgay DATE NOT NULL, DenNgay DATE NULL, LyDo NVARCHAR(500) NOT NULL,
    NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), IsDeleted BIT NOT NULL DEFAULT 0);
GO
INSERT dbo.HR_LUONG_GHINHAN_DUOISAN (NhanSuId, TuNgay, DenNgay, LyDo, NguoiTao)
SELECT n.Id, '2026-07-01', '2026-12-31',
       N'Lương thoả thuận 5.400.000 thấp hơn bậc 1 Thang bảng lương 2026 (' + CASE WHEN n.HoTen = N'Trịnh Cao Sơn' THEN N'Leader 5.734.800' ELSE N'Nhân viên 5.575.500' END
       + N') — quyết định ghi nhận, không truy lĩnh, không đổi thang / bậc (01/12/2026)', N'ceo'
FROM dbo.THONGTINNHANSU n
WHERE ISNULL(n.IsDeleted, 0) = 0
  AND n.HoTen IN (N'Hồ Văn Thanh', N'Nguyễn Trần Anh Kim', N'Nguyễn Xuân Vũ', N'Trần Minh Tuấn', N'Đặng Minh Khuyên', N'Trịnh Cao Sơn')
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_GHINHAN_DUOISAN g WHERE g.NhanSuId = n.Id AND g.TuNgay = '2026-07-01' AND g.IsDeleted = 0);
SELECT n.HoTen, g.TuNgay, g.DenNgay FROM dbo.HR_LUONG_GHINHAN_DUOISAN g JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId WHERE g.IsDeleted = 0 ORDER BY n.HoTen;
GO

/* Bổ sung 01/12/2026 — người dùng chọn «Ghi nhận T1–T6»: thang 2026 (file THANG BẢNG LƯƠNG TỪ 1.1.26) áp dụng cả năm; T1–T6 thực chi chậm cập nhật
   (T1–T5 theo diễn biến 2025 × 4.960.000, T6 nâng sàn 5.310.000) → ghi nhận chênh lệch 01/01–30/06/2026, không truy lĩnh, không đổi diễn biến / thang.
   12 người dưới mức thang 2026 trong T1–T6 (rà soát PROD 01/12). */
INSERT dbo.HR_LUONG_GHINHAN_DUOISAN (NhanSuId, TuNgay, DenNgay, LyDo, NguoiTao)
SELECT n.Id, '2026-01-01', '2026-06-30',
       N'T1–T6/2026 áp chậm thang bảng lương 2026: T1–T5 chi theo diễn biến 2025 × Lmin 4.960.000, T6 nâng sàn 5.310.000 — thấp hơn mức Thang bảng lương 2026; quyết định ghi nhận, không truy lĩnh (01/12/2026)', N'ceo'
FROM dbo.THONGTINNHANSU n
WHERE ISNULL(n.IsDeleted, 0) = 0
  AND n.HoTen IN (N'Huỳnh Nhật Vũ', N'Hồ Văn Thanh', N'Lê Quang Hải', N'Lưu Tấn Tài', N'Lương Quốc Việt', N'Nguyễn Trần Anh Kim', N'Nguyễn Xuân Vũ',
                  N'Nguyễn Đình Tân', N'Trần Minh Tuấn', N'Trần Thị Bích Trâm', N'Trịnh Cao Sơn', N'Từ Công Hiếu')
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_GHINHAN_DUOISAN g WHERE g.NhanSuId = n.Id AND g.TuNgay = '2026-01-01' AND g.IsDeleted = 0);
SELECT Ky = CASE WHEN g.TuNgay = '2026-01-01' THEN 'T1-T6' ELSE 'T7-T12' END, SoNguoi = COUNT(*) FROM dbo.HR_LUONG_GHINHAN_DUOISAN g WHERE g.IsDeleted = 0 GROUP BY CASE WHEN g.TuNgay = '2026-01-01' THEN 'T1-T6' ELSE 'T7-T12' END;
GO

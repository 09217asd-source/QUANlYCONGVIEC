/* 01/12/2026 — Ẩn dòng bảng lương T10/2026 của 2 nhân sự đã nghỉ trước đó (người dùng xác nhận «Ẩn 2 dòng»):
   Hoàng Minh Khánh (nghỉ 31/05/2026) · Mạch Thị Kim Hạnh (nghỉ 30/06/2026) — mỗi dòng 5.000.000, không phải quyết toán.
   IsDeleted = 1 (giữ lại), sao lưu _bk_an_luong_saunghi_20261201. Chỉ PROD. Chạy lại được. */
IF OBJECT_ID('dbo._bk_an_luong_saunghi_20261201') IS NULL
    SELECT b.* INTO dbo._bk_an_luong_saunghi_20261201 FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
    WHERE b.Nam = 2026 AND b.Thang = 10 AND ISNULL(b.IsDeleted, 0) = 0 AND n.HoTen IN (N'Hoàng Minh Khánh', N'Mạch Thị Kim Hạnh')
      AND DATEFROMPARTS(2026, 10, 1) > n.NgayKetThucHopDong;
UPDATE b SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = 'an-saunghi-2026'
FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
WHERE b.Nam = 2026 AND b.Thang = 10 AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2
  AND n.HoTen IN (N'Hoàng Minh Khánh', N'Mạch Thị Kim Hạnh') AND DATEFROMPARTS(2026, 10, 1) > n.NgayKetThucHopDong;
SELECT DaAn = @@ROWCOUNT, SaoLuu = (SELECT COUNT(*) FROM dbo._bk_an_luong_saunghi_20261201);
GO

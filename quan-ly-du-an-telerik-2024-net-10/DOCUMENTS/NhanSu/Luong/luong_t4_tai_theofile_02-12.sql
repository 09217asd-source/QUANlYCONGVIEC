/* 02/12/2026 — ĐƯA DÒNG BẢNG LƯƠNG T4/2026 CỦA LƯU TẤN TÀI VỀ ĐÚNG FILE ĐÃ CHI (người dùng duyệt «Sửa theo file»).
   File «T4_chuan» sheet NS 3341_T4: E 5.307.200 · F 557.256 · G 22 · H 4.749.944 · I 1.760.000 · J 2.124.000 · N 395.178 · Q 9.029.122.
   Hệ thống trước khi sửa: E 5.681.700, công 0, không có cơm/xăng, tạm ứng DA 1.984.000, thực lĩnh 7.069.121.
   Ánh xạ cột (theo sp_HR_BANGLUONG_TongHop): E = LuongTinhLuong (= LuongHopDong), G = SoNgayCongThucTe, H = LuongTheoNgayCong − TongBaoHiemNlD,
   I = PhuCapAnTrua, J = PhuCapXangXe, N = PhuCapKhac, Q = ThucLinh; BH NLĐ 8% / 1,5% / 1%. Giữ TrangThaiDuyet (đã chi = 3).
   Sao lưu dòng cũ: _bk_bl_tai_t4_20261202 — PHỤC HỒI: UPDATE b SET … FROM HR_BANGLUONG_THANG b JOIN _bk_bl_tai_t4_20261202 x ON x.Id = b.Id. PROD. */
IF OBJECT_ID('dbo._bk_bl_tai_t4_20261202') IS NULL
    SELECT b.* INTO dbo._bk_bl_tai_t4_20261202 FROM dbo.HR_BANGLUONG_THANG b WHERE b.Id = '43AEE46E-D0F0-46B9-A29D-319042031164';
GO
UPDATE dbo.HR_BANGLUONG_THANG
SET LuongHopDong = 5307200, LuongTinhLuong = 5307200, SoNgayCongChuan = 22, SoNgayCongThucTe = 22, LuongTheoNgayCong = 5307200,
    PhuCapAnTrua = 1760000, PhuCapXangXe = 2124000, OvertimeAmount = 0, ThuongKhac = 0, PhuCapKhac = 395178,
    BhxhNlD = 424576, BhytNlD = 79608, BhtnNlD = 53072, TongBaoHiemNlD = 557256,
    TongThuNhap = 9586378, ThuNhapChiuThue = 9586378, TamUng = 0, ThucLinh = 9029122,
    GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'Theo file đã chi T4 (02/12/2026)', 500), NgaySua = GETDATE(), NguoiSua = N'theo-file-t4-0212'
WHERE Id = '43AEE46E-D0F0-46B9-A29D-319042031164' AND Nam = 2026 AND Thang = 4;
SELECT LuongTinhLuong, LuongTheoNgayCong - TongBaoHiemNlD AS H, ThucLinh, TrangThaiDuyet FROM dbo.HR_BANGLUONG_THANG WHERE Id = '43AEE46E-D0F0-46B9-A29D-319042031164';
GO

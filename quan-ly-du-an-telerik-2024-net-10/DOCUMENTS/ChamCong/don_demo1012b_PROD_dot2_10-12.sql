/* =====================================================================================
   Dọn đợt 2 sau demo PROD 10/12 (TV-280 «DEMO CLAUDE 1012B», dự án 26.clsh.bhh) — dấu vết phát hiện khi đối chiếu
   số dòng 833 bảng với mốc 19:58:33 (phiên «Tiếp tục công việc còn tồn»):
   - Bấm «Ra» điểm danh tự ghi 0,25h vào việc «Biên mục (hs mật)» → kế hoạch chi phí BHH tự thêm dòng 0đ (tu-dong:chamcong)
     + khoản chi TẠM TÍNH 7.500đ «[chamnhanh:2026-12:fe406827…]».
   - 2 dòng «tramttb đã xem Có gì mới» b19/b18 ghi trong lúc demo (để người dùng thật còn thấy hộp «Có gì mới»).
   Sao lưu: _bk_<bảng>_demo1012b2_20261210. Phục hồi: INSERT <bảng> SELECT * FROM _bk_… (CHITIET trước CONGVIEC / LS / KHOANCHI;
   HT_THONGBAO_CAPNHAT_LS có IDENTITY → SET IDENTITY_INSERT ON + liệt kê cột).
   ĐÃ CHẠY: PROD 10/12/2026 (DEV không có dữ liệu thử).
   ===================================================================================== */
SET XACT_ABORT ON;
IF OBJECT_ID('dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_demo1012b2_20261210') IS NOT NULL THROW 50022, N'Đã dọn đợt 2 trước đó.', 1;
DECLARE @Dong UNIQUEIDENTIFIER = '0C1733BE-B733-4E3B-95A7-C4AE7EA4FD5F',
        @Khoan UNIQUEIDENTIFIER = 'B8E78537-E723-4249-8100-7848DE01AAC3';
BEGIN TRAN;
SELECT * INTO dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_demo1012b2_20261210 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE Id = @Dong AND NguoiTao = 'tu-dong:chamcong';
SELECT * INTO dbo._bk_DUAN_KEHOACH_CHIPHI_CONGVIEC_demo1012b2_20261210 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC WHERE DongKeHoachId = @Dong;
SELECT * INTO dbo._bk_DUAN_KEHOACH_CHIPHI_CONGVIEC_LS_demo1012b2_20261210 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC_LS WHERE DongKeHoachId = @Dong;
SELECT * INTO dbo._bk_DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_demo1012b2_20261210 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE Id = @Khoan AND DongKeHoachId = @Dong;
SELECT * INTO dbo._bk_HT_THONGBAO_CAPNHAT_LS_demo1012b2_20261210 FROM dbo.HT_THONGBAO_CAPNHAT_LS WHERE UserName = 'tramttb' AND Ngay >= '2026-12-10 19:58' AND Ngay < '2026-12-10 20:20';
IF (SELECT COUNT(*) FROM dbo._bk_DUAN_KEHOACH_CHIPHI_CHITIET_demo1012b2_20261210) <> 1 THROW 50023, N'Không đúng dòng kế hoạch tự thêm.', 1;
DELETE dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI WHERE Id IN (SELECT Id FROM dbo._bk_DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_demo1012b2_20261210);
DELETE dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC_LS WHERE DongKeHoachId = @Dong;
DELETE dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC WHERE DongKeHoachId = @Dong;
DELETE dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE Id = @Dong;
DELETE dbo.HT_THONGBAO_CAPNHAT_LS WHERE Id IN (SELECT Id FROM dbo._bk_HT_THONGBAO_CAPNHAT_LS_demo1012b2_20261210);
COMMIT;

/* 02/12/2026 — GẮN THÁNG cho 31 tệp chứng từ «chưa rõ tháng» theo TÊN FILE hoặc NỘI DUNG SHEET (đã đọc trên Drive).
   Quy tắc: «-01_2026», «tháng 2», «T10», «1.10 - 28.10» → tháng đó; sao kê «Q1/Q2/Q3» → 3 tháng của quý (Thang..ThangDen);
   tổng hợp / ghi chú cả năm → T1–T12; DNTT ghi «Ngày 25/08/2026» → T8, ảnh CK + hợp đồng cùng thư mục → T8;
   «UNC nop bhxh T18.6.25» → 06/2025; BHXH DND (cột 01/2025…, sheet 2023/2024) → năm 2025.
   Khớp theo DriveId (PROD + DEV). Mỗi thay đổi ghi HR_LUONG_TEPCHITRA_LS (SUA) chung một LanId → phục hồi được. Chạy lại được (chỉ sửa tệp còn Thang NULL). */
SET XACT_ABORT ON;
DECLARE @G TABLE (DriveId NVARCHAR(100), Nam INT, Thang INT, ThangDen INT, LyDo NVARCHAR(300));
INSERT @G VALUES
 (N'1H1EOaA-XWIxqCAmqZ2FdkgvsW6zYLtiw', 2026, 10, NULL, N'tên file «_T10» + sheet «Bảng đi Lương T10»'),
 (N'18iLgYrApkkGmGkzoJU69J6-tr7snjVE7', 2026, 7, 9, N'sao kê Q3.2026 (giao dịch 07–09/2026)'),
 (N'1uTPxxRLiNJNkonFq7oFQO9QZw0zQ4N03', 2026, 8, NULL, N'cùng thư mục DNTT ngày 25/08/2026 (chi phí Khuyên Nhơn Trạch)'),
 (N'1-ogIT1L8vbd0wzXWLGnYiTdzrfDL623x', 2026, 2, NULL, N'tên file «-02_2026»'),
 (N'1eV_CBV8U9G2XzobTMi0UfNkHNv9_wclB', 2026, 1, 12, N'thang lương áp dụng — tham chiếu cả năm'),
 (N'1lrocvri2seBMfet2Zdp-vrZtynmlwAyx', 2026, 1, 3, N'sao kê Q1.2026 (giao dịch 01–03/2026)'),
 (N'16eFTEUh5wOYeyWdDe33BhhfoRgKUTu0b', 2026, 2, NULL, N'tên file «-02_2026»'),
 (N'1vS-jpDaHNXGo4YizdMlhqxy_qXkLRcqbvXTb8-dzJjc', 2026, 1, 12, N'bảo lãnh / giải ngân hạn mức — theo dõi cả năm (giao dịch 03–10/2026)'),
 (N'1MAuDfj9LARTO5z4mOzZyiM5FGxun2NyZ', 2026, 8, NULL, N'ảnh CK cùng thư mục DNTT ngày 25/08/2026'),
 (N'1qSXUWBph_kZLH0MEFk5VeV1oVe6SoMKU', 2025, 6, NULL, N'tên file «T18.6.25» = 18/06/2025'),
 (N'13iq5J2vkJhCaA2SXLWKQfpxyqgiF--WM', 2026, 1, NULL, N'tên file «-01_2026»'),
 (N'1H5F2nvhRzLbswRqlz9o3GbgfMNif-xZ0', 2026, 1, 3, N'sao kê Q1.2026 (giao dịch 01–03/2026)'),
 (N'1qVh78KpJ6NOMzSIbD4tMtTIDis-ZRUQP', 2026, 4, 6, N'sao kê Q2.2026 (giao dịch 04–06/2026)'),
 (N'1YG341U2JOB3ejdMkPCQq_f1iPf90x6Lw', 2026, 1, 12, N'tổng hợp chi phí SH SNV An Giang cả năm 2026'),
 (N'1mEqtc8rsqS0PIVdUaHA_CQL20tpjbs9x', 2026, 7, NULL, N'sheet «DNTU 26.7» (đề nghị tạm ứng 26/07/2026)'),
 (N'1MZln_Aq9LI5_cLZBlunScqIekXvNW7Fi', 2026, 1, NULL, N'tên file «-01_2026»'),
 (N'1n0coGqkMNeXgFVtIoqWg8RNXF7mWiEBY', 2026, 8, NULL, N'ảnh CK cùng thư mục DNTT ngày 25/08/2026'),
 (N'1IJGlzUjXwtVVCWwB-l4wpvJmc_7COX3a', 2026, 4, 6, N'sao kê Q2.2026 (giao dịch 04–06/2026)'),
 (N'1ss8KYI3F4V0GFba_csGxuPZAdwo8O4sh', 2026, 8, NULL, N'nội dung «GIẤY ĐỀ NGHỊ THANH TOÁN — Ngày 25/08/2026»'),
 (N'1FIZFQJhiIg0FVeTtVTI-YT0gQTgdrIBv19sdhSYIYl8', 2026, 1, 12, N'ghi chú lương + BHXH cả năm 2026'),
 (N'1oCrBSs8UP7sXre4LRy9APS5p9zx_5aE0', 2026, 7, 9, N'sao kê Q3.2026 (giao dịch 07–09/2026)'),
 (N'1IOsdfTMtU--JOJ8vbKvSBO1n94KUWZNuo1aA7H-TZ98', 2026, 1, 12, N'chi trả hằng tháng (điện, nhà…) cả năm 2026'),
 (N'1p_tg-bkkoeFEGbA_iqLWdGjDfwUDKumI', 2026, 2, NULL, N'tên file «tháng 2 2026 bổ sung»'),
 (N'1QdTd6Un28Ee-EESvgl1_QwNxANxMaeGj', 2026, 8, NULL, N'ảnh CK cùng thư mục DNTT ngày 25/08/2026'),
 (N'1oMyH3oArG_pZ8YoX7bODEV-VthvuNKxU', 2026, 10, NULL, N'tên file «1.10 - 28.10» (giao dịch 10/2026)'),
 (N'1DM-ltCDje4Rsbyte7PFXguVdHnZg-Gyv', 2026, 4, 6, N'sao kê Q2.2026 (giao dịch 04–06/2026)'),
 (N'1zBBMQbEwADFlZUC_1u8yojQsFf1HAKT_', 2026, 3, NULL, N'tên file «-03_2026»'),
 (N'1tCXgDm1VIpRCsWLt4nMRG0neLm924HV4', 2026, 7, NULL, N'sheet «DNTU 26.7» (đề nghị tạm ứng 26/07/2026)'),
 (N'1qr6kvlxaAukHpfhRozzREhCCxxxYtN0W', 2026, 1, 12, N'tổng chi CTV DULT cả năm 2026'),
 (N'1NJHIYdyHCsaOJFV9agZlGmMKZxajxqZA', 2025, 1, 12, N'đối chiếu BHXH DND (cột 01/2025…, sheet 2023/2024) — năm 2025'),
 (N'1Ekht4fp7yYJulQprb2fuTcKnkl8P5-in', 2025, 8, NULL, N'tên file «T23.8.25» = 23/08/2025');
DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @Nguoi NVARCHAR(100) = N'ceo';
DECLARE @S TABLE (Id UNIQUEIDENTIFIER, SnapCu NVARCHAR(MAX), LyDo NVARCHAR(300));
INSERT @S SELECT t.Id, (SELECT t2.Id, t2.Nam, t2.Thang, t2.ThangDen, t2.Loai, t2.DuAnId, t2.TenFile, t2.GhiChu FROM dbo.HR_LUONG_TEPCHITRA t2 WHERE t2.Id = t.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), g.LyDo
FROM dbo.HR_LUONG_TEPCHITRA t JOIN @G g ON g.DriveId = t.DriveId WHERE t.IsDeleted = 0 AND t.Thang IS NULL;
BEGIN TRAN;
UPDATE t SET Nam = g.Nam, Thang = g.Thang, ThangDen = g.ThangDen,
       GhiChu = LEFT(CASE WHEN t.GhiChu IS NULL THEN N'' ELSE t.GhiChu + N' · ' END + N'Gắn tháng: ' + g.LyDo, 1000), NguoiSua = @Nguoi, NgaySua = GETDATE()
FROM dbo.HR_LUONG_TEPCHITRA t JOIN @G g ON g.DriveId = t.DriveId JOIN @S s ON s.Id = t.Id;
INSERT dbo.HR_LUONG_TEPCHITRA_LS (LanId, TepId, ThaoTac, SnapCu, SnapMoi, LyDo, Nguoi)
SELECT @Lan, s.Id, 'SUA', s.SnapCu, (SELECT t.Id, t.Nam, t.Thang, t.ThangDen, t.Loai, t.DuAnId, t.TenFile, t.GhiChu FROM dbo.HR_LUONG_TEPCHITRA t WHERE t.Id = s.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
       N'Gắn tháng theo tên file / nội dung: ' + s.LyDo, @Nguoi FROM @S s;
COMMIT;
SELECT SoSua = (SELECT COUNT(*) FROM @S), LanId = @Lan, ConChuaRo = (SELECT COUNT(*) FROM dbo.HR_LUONG_TEPCHITRA WHERE IsDeleted = 0 AND Thang IS NULL);

/* 07/12/2026 — BỔ SUNG ĐỦ TÔN GIÁO vào DM_TONGIAO (chủ dự án «bổ sung tôn giáo cho đủ luôn», sau 54 dân tộc).
   Nguồn: 16 tôn giáo được Nhà nước công nhận (Ban Tôn giáo Chính phủ) + «Không tôn giáo» (đầu danh sách) + «Khác» (cuối).
   Giữ nguyên Id các dòng đang có (đang gắn hồ sơ nhân sự); chỉ chuẩn hoá tên + thứ tự, thêm dòng thiếu. Không xoá dòng nào.
   «Thiên chúa» → «Công giáo» (tên gọi khác ghi ở Mô tả, màn Tôn giáo tìm được theo cả tên này).
   Idempotent. Sao lưu: _bk_DM_TONGIAO_20261207. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (18 dòng, 3 Id cũ giữ nguyên, chạy lại không đổi) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; 18 dòng, Id cũ giữ, hồ sơ 12/3/3 không đổi, sao lưu 3 dòng)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_DM_TONGIAO_20261207') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_DM_TONGIAO_20261207 FROM dbo.DM_TONGIAO;

DECLARE @ds TABLE (ThuTu int, Ten nvarchar(150), TenKhac nvarchar(200));
INSERT INTO @ds VALUES
 (0,  N'Không tôn giáo', N'Không'),
 (1,  N'Phật giáo', NULL),
 (2,  N'Công giáo', N'Thiên chúa, Thiên Chúa giáo, Đạo Thiên Chúa'),
 (3,  N'Tin Lành', N'Đạo Tin Lành'),
 (4,  N'Cao Đài', N'Đạo Cao Đài'),
 (5,  N'Phật giáo Hòa Hảo', N'Hòa Hảo'),
 (6,  N'Hồi giáo', N'Islam'),
 (7,  N'Bà-la-môn', N'Bà La Môn'),
 (8,  N'Tôn giáo Baha''i', N'Baha''i'),
 (9,  N'Tịnh độ Cư sĩ Phật hội Việt Nam', NULL),
 (10, N'Cơ đốc Phục lâm', N'Cơ Đốc Phục Lâm'),
 (11, N'Phật giáo Tứ Ân Hiếu Nghĩa', N'Tứ Ân Hiếu Nghĩa'),
 (12, N'Minh Sư đạo', NULL),
 (13, N'Minh Lý đạo – Tam Tông Miếu', N'Minh Lý đạo'),
 (14, N'Các Thánh hữu Ngày sau của Chúa Giê-su Ky-tô', N'Mặc Môn'),
 (15, N'Phật giáo Hiếu Nghĩa Tà Lơn', NULL),
 (16, N'Bửu Sơn Kỳ Hương', NULL),
 (99, N'Khác', N'Tôn giáo khác');

DECLARE @khop TABLE (Id uniqueidentifier, ThuTu int);
INSERT INTO @khop
SELECT d.Id, x.ThuTu
FROM dbo.DM_TONGIAO d
CROSS APPLY (SELECT TOP 1 s.ThuTu FROM @ds s
             WHERE LTRIM(RTRIM(d.TenGoi)) = s.Ten
                OR (s.TenKhac IS NOT NULL AND EXISTS (SELECT 1 FROM STRING_SPLIT(s.TenKhac, ',') k WHERE LTRIM(RTRIM(k.value)) = LTRIM(RTRIM(d.TenGoi))))
             ORDER BY s.ThuTu) x
WHERE d.IsDeleted = 0;

UPDATE d SET TenGoi = s.Ten, ThuTuUuTien = s.ThuTu,
       MoTa = CASE WHEN d.MoTa IS NULL AND s.TenKhac IS NOT NULL THEN N'Tên gọi khác: ' + s.TenKhac ELSE d.MoTa END,
       NgaySua = GETDATE(), NguoiSua = 'claude:tongiao'
FROM dbo.DM_TONGIAO d JOIN @khop k ON k.Id = d.Id JOIN @ds s ON s.ThuTu = k.ThuTu
WHERE d.TenGoi <> s.Ten OR ISNULL(d.ThuTuUuTien, -1) <> s.ThuTu OR (d.MoTa IS NULL AND s.TenKhac IS NOT NULL);

INSERT INTO dbo.DM_TONGIAO (Id, TenGoi, MoTa, ThuTuUuTien, NgayTao, NguoiTao, IsDeleted)
SELECT NEWID(), s.Ten, CASE WHEN s.TenKhac IS NULL THEN NULL ELSE N'Tên gọi khác: ' + s.TenKhac END, s.ThuTu, GETDATE(), 'claude:tongiao', 0
FROM @ds s
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_TONGIAO d WHERE d.IsDeleted = 0 AND LTRIM(RTRIM(d.TenGoi)) = s.Ten);

COMMIT;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.DM_TONGIAO WHERE NguoiTao = 'claude:tongiao' AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.TonGiaoId = DM_TONGIAO.Id);
UPDATE d SET TenGoi = b.TenGoi, MoTa = b.MoTa, ThuTuUuTien = b.ThuTuUuTien, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
FROM dbo.DM_TONGIAO d JOIN dbo._bk_DM_TONGIAO_20261207 b ON b.Id = d.Id;
*/

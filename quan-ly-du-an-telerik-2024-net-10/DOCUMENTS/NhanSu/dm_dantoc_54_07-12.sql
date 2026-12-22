/* 07/12/2026 — BỔ SUNG ĐỦ 54 DÂN TỘC VIỆT NAM vào DM_DANTOC (chủ dự án «Bổ sung 54 dân tộc», sau khi làm màn Dân tộc).
   Nguồn: Danh mục các dân tộc Việt Nam (Tổng cục Thống kê, QĐ 121-TCTK/PPCĐ 1979) — thứ tự = số thứ tự trong danh mục (ThuTuUuTien).
   Giữ nguyên Id các dòng đang có (Kinh đang gắn hồ sơ nhân sự); chỉ chuẩn hoá tên + thứ tự, thêm dòng còn thiếu. Không xoá dòng nào.
   Dòng cũ khớp theo tên (bỏ khoảng trắng) hoặc tên gọi khác: «Kinh » → Kinh; «H'mông» → Mông.
   Idempotent. Sao lưu: _bk_DM_DANTOC_20261207. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Bổ sung 54 dân tộc» cho câu hỏi «… trên PROD?»)
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

IF OBJECT_ID('dbo._bk_DM_DANTOC_20261207') IS NULL
    SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_DM_DANTOC_20261207 FROM dbo.DM_DANTOC;

DECLARE @ds TABLE (ThuTu int, Ten nvarchar(100), TenKhac nvarchar(200));
INSERT INTO @ds VALUES
 (1,N'Kinh',N'Việt'),(2,N'Tày',NULL),(3,N'Thái',NULL),(4,N'Hoa',N'Hán'),(5,N'Khơ-me',N'Khmer'),(6,N'Mường',NULL),(7,N'Nùng',NULL),
 (8,N'Mông',N'H''mông, Hmông, Mèo'),(9,N'Dao',NULL),(10,N'Gia-rai',N'Gia Lai, Jrai'),(11,N'Ngái',NULL),(12,N'Ê-đê',N'Ê Đê, Rađê'),
 (13,N'Ba-na',N'Bahnar'),(14,N'Xơ-đăng',N'Xê Đăng'),(15,N'Sán Chay',N'Cao Lan, Sán Chỉ'),(16,N'Cơ-ho',N'K''ho'),(17,N'Chăm',N'Chàm'),
 (18,N'Sán Dìu',NULL),(19,N'Hrê',NULL),(20,N'Mnông',N'M''nông'),(21,N'Ra-glai',N'Raglai'),(22,N'Xtiêng',N'Stiêng'),
 (23,N'Bru-Vân Kiều',N'Bru, Vân Kiều'),(24,N'Thổ',NULL),(25,N'Giáy',NULL),(26,N'Cơ-tu',N'Katu'),(27,N'Gié-Triêng',N'Giẻ Triêng'),
 (28,N'Mạ',NULL),(29,N'Khơ-mú',N'Khơ Mú'),(30,N'Co',NULL),(31,N'Ta-ôi',N'Tà Ôi, Pa Kô'),(32,N'Chơ-ro',N'Chơ Ro'),(33,N'Kháng',NULL),
 (34,N'Xinh-mun',N'Xinh Mun'),(35,N'Hà Nhì',NULL),(36,N'Chu-ru',N'Chu Ru'),(37,N'Lào',NULL),(38,N'La Chí',NULL),(39,N'La Ha',NULL),
 (40,N'Phù Lá',NULL),(41,N'La Hủ',NULL),(42,N'Lự',NULL),(43,N'Lô Lô',NULL),(44,N'Chứt',NULL),(45,N'Mảng',NULL),(46,N'Pà Thẻn',NULL),
 (47,N'Cơ Lao',NULL),(48,N'Cống',NULL),(49,N'Bố Y',NULL),(50,N'Si La',NULL),(51,N'Pu Péo',NULL),(52,N'Brâu',NULL),(53,N'Ơ Đu',NULL),(54,N'Rơ-măm',N'Rơ Măm');

-- 1. Gán dòng cũ (chưa xoá) với dân tộc trong danh mục: theo tên chuẩn, hoặc một trong các tên gọi khác
DECLARE @khop TABLE (Id uniqueidentifier, ThuTu int);
INSERT INTO @khop
SELECT d.Id, x.ThuTu
FROM dbo.DM_DANTOC d
CROSS APPLY (SELECT TOP 1 s.ThuTu FROM @ds s
             WHERE LTRIM(RTRIM(d.TenGoi)) = s.Ten
                OR (s.TenKhac IS NOT NULL AND EXISTS (SELECT 1 FROM STRING_SPLIT(s.TenKhac, ',') k WHERE LTRIM(RTRIM(k.value)) = LTRIM(RTRIM(d.TenGoi))))
             ORDER BY s.ThuTu) x
WHERE d.IsDeleted = 0;

UPDATE d SET TenGoi = s.Ten, ThuTuUuTien = s.ThuTu,
       MoTa = CASE WHEN d.MoTa IS NULL AND s.TenKhac IS NOT NULL THEN N'Tên gọi khác: ' + s.TenKhac ELSE d.MoTa END,
       NgaySua = GETDATE(), NguoiSua = 'claude:dantoc54'
FROM dbo.DM_DANTOC d JOIN @khop k ON k.Id = d.Id JOIN @ds s ON s.ThuTu = k.ThuTu
WHERE d.TenGoi <> s.Ten OR ISNULL(d.ThuTuUuTien, -1) <> s.ThuTu OR (d.MoTa IS NULL AND s.TenKhac IS NOT NULL);

-- 2. Thêm dân tộc còn thiếu
INSERT INTO dbo.DM_DANTOC (Id, TenGoi, MoTa, ThuTuUuTien, NgayTao, NguoiTao, IsDeleted)
SELECT NEWID(), s.Ten, CASE WHEN s.TenKhac IS NULL THEN NULL ELSE N'Tên gọi khác: ' + s.TenKhac END, s.ThuTu, GETDATE(), 'claude:dantoc54', 0
FROM @ds s
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_DANTOC d WHERE d.IsDeleted = 0 AND (d.ThuTuUuTien = s.ThuTu OR LTRIM(RTRIM(d.TenGoi)) = s.Ten));

COMMIT;

SELECT SoDanToc = COUNT(*), SoKhacNhau = COUNT(DISTINCT TenGoi), ThuTuDu = COUNT(DISTINCT ThuTuUuTien) FROM dbo.DM_DANTOC WHERE IsDeleted = 0;

/* ===== PHỤC HỒI =====
DELETE FROM dbo.DM_DANTOC WHERE NguoiTao = 'claude:dantoc54' AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.DanTocId = DM_DANTOC.Id);
UPDATE d SET TenGoi = b.TenGoi, MoTa = b.MoTa, ThuTuUuTien = b.ThuTuUuTien, NgaySua = b.NgaySua, NguoiSua = b.NguoiSua
FROM dbo.DM_DANTOC d JOIN dbo._bk_DM_DANTOC_20261207 b ON b.Id = d.Id;
*/

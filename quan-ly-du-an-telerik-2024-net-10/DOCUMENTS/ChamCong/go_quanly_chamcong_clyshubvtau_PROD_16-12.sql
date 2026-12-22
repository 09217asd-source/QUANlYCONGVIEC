/* 16/12/2026 — Dự án 26.clyshubvtau «Chỉnh lý, số hóa TL UBND P. Vũng Tàu»: chỉ giữ Lê Thị Thanh Thảo (thaoltt88) quản lý chấm công.
   Chủ dự án: «hãy bỏ hết những người quản lý theo danh sách, chỉ để Thảo thôi trên PROD đối với dự án này».
   Thu hồi (TrangThai = 0, không xoá dòng) qua lệnh sẵn có sp_CL_CHAMNHANH 'pq-thuhoi': Lưu Văn Giang, Trần Văn Thanh Cao (caotvt), Trần Thị Bích Trâm (tramttb).
   Không đổi dự án khác, nhóm quyền, chủ trì, dữ liệu chấm công / sản lượng.
   Sao lưu: _bk_CL_CHAMNHANH_QUANLY_vtau_20261216 (mọi dòng của dự án trước khi đổi). Chỉ dành cho PROD.
   Đã chạy: PROD ✓ 16/12 11:56 (3 dòng thu hồi, còn 1; kiểm bằng sp_CC_DiemDanh_HomNay «ddhn-tongquan»). KHÔNG chạy lại. */
SET XACT_ABORT ON;
IF DB_NAME() <> N'QUANLYDUAN_2024' THROW 50001, N'Chỉ chạy trên PROD.', 1;
DECLARE @da UNIQUEIDENTIFIER = 'C97C5482-0874-406C-BBF0-A4409091CCAC';
IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND MaDuAn = N'26.clyshubvtau') THROW 50002, N'Sai dự án.', 1;
DECLARE @go TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER);
INSERT @go VALUES ('E39CA7D6-AA2C-439A-9485-63A35B61D12D', 'F8F93235-944B-4E45-A09B-48216DB34A3E'),  -- Lưu Văn Giang
                  ('BC7304EA-6CE8-4EF4-8C1F-9D65E500C42E', '51871285-6556-48FE-8FBA-60E41D74744D'),  -- Trần Văn Thanh Cao
                  ('79B1E69C-4BE9-47B6-9350-7DF46309FC7F', '47302CFD-A79C-4DD2-9158-B9500A5BE630');  -- Trần Thị Bích Trâm
IF (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @go g ON g.Id = q.Id AND g.NhanSuId = q.NhanSuId WHERE q.DuAnId = @da AND q.TrangThai = 1) <> 3
    THROW 50003, N'Phân công đã đổi so với lúc khảo sát — dừng.', 1;
IF (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE DuAnId = @da AND TrangThai = 1) <> 4
    THROW 50004, N'Số người quản lý của dự án đã đổi — dừng.', 1;
IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY c JOIN @go g ON g.Id = c.UyQuyenTuId WHERE c.TrangThai = 1)
    THROW 50005, N'Có người đang nhận uỷ quyền từ dòng sắp thu hồi — dừng.', 1;

SELECT * INTO dbo._bk_CL_CHAMNHANH_QUANLY_vtau_20261216 FROM dbo.CL_CHAMNHANH_QUANLY WHERE DuAnId = @da;

EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'pq-thuhoi', @iJson = N'{"Id":"E39CA7D6-AA2C-439A-9485-63A35B61D12D"}', @iNguoi = N'ceo';
EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'pq-thuhoi', @iJson = N'{"Id":"BC7304EA-6CE8-4EF4-8C1F-9D65E500C42E"}', @iNguoi = N'ceo';
EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'pq-thuhoi', @iJson = N'{"Id":"79B1E69C-4BE9-47B6-9350-7DF46309FC7F"}', @iNguoi = N'ceo';

UPDATE q SET LyDoThuHoi = N'16/12 chủ dự án: dự án này chỉ để Thảo quản lý chấm công (claude)'
FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @go g ON g.Id = q.Id WHERE q.TrangThai = 0;
IF @@ROWCOUNT <> 3 OR (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE DuAnId = @da AND TrangThai = 1) <> 1
    THROW 50006, N'Kết quả không đúng 3 dòng thu hồi / 1 dòng còn lại — huỷ.', 1;

/* ===== PHỤC HỒI (bỏ ghi chú rồi chạy trên PROD; muốn trả từng người thì lọc thêm b.Id) =====
UPDATE q SET TrangThai = b.TrangThai, NgayThuHoi = b.NgayThuHoi, NguoiThuHoi = b.NguoiThuHoi, LyDoThuHoi = b.LyDoThuHoi
FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo._bk_CL_CHAMNHANH_QUANLY_vtau_20261216 b ON b.Id = q.Id
WHERE q.TrangThai = 0 AND b.TrangThai = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY x WHERE x.NhanSuId = q.NhanSuId AND x.DuAnId = q.DuAnId AND x.TrangThai = 1);   -- 3 dòng
*/

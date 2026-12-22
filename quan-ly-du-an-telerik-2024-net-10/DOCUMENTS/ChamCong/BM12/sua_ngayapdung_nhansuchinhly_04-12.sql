/* =====================================================================
   Sửa ngày áp dụng mức công (NHANSUCHINHLY_CONGVIEC) muộn hơn ngày làm thật
   Dự án 26.clshdutg — phát hiện 04/12/2026 khi đối chiếu sổ SHSL ↔ bảng lương CL.
   Hệ quả lỗi: SP bảng lương chỉnh lý tính 0 đ cho các ngày trước NgayApDung.

   | Người              | Việc             | NgayApDung cũ | Làm từ  | Sửa thành |
   |--------------------|------------------|---------------|---------|-----------|
   | Nguyễn Gia Bảo     | Check scan       | 31/10/2026    | 01/10   | 01/10/2026|
   | Nguyễn Gia Bảo     | Scan A4          | 05/10/2026    | 01/10   | 01/10/2026|
   | Trần Lê Tiến Đạt   | Check nhập liệu  | 28/12/2026    | 28/10   | 28/10/2026|  (gõ nhầm tháng)
   | Trần Lê Tiến Đạt   | Check scan       | 28/10/2026    | 27/10   | 27/10/2026|
   | Trần Lê Tiến Đạt   | Phân loại        | 21/10/2026    | 20/10   | 20/10/2026|

   Quy tắc chọn ngày mới = MIN(NgayChamCong) của đúng người + việc trong dự án,
   chỉ sửa khi NgayApDung hiện tại > ngày làm đầu tiên.

   Trạng thái: ĐÃ CHẠY 04/12/2026 theo lệnh chủ dự án «Chạy PROD».
     - DEV: 0 dòng sửa (DEV không có dữ liệu này), bảng _bk rỗng.
     - PROD: 5 dòng sửa đúng bảng trên; _bk 151 dòng (toàn bộ cấu hình dự án);
       kiểm lại bằng kết nối mới: dự án còn 0 dòng NgayApDung > ngày làm đầu tiên.
   Idempotent: chạy lại không đổi gì thêm. Sao lưu: _bk_NSCL_CONGVIEC_20261204.
   ===================================================================== */
SET NOCOUNT ON;

IF OBJECT_ID('dbo._bk_NSCL_CONGVIEC_20261204') IS NULL
    SELECT c.* INTO dbo._bk_NSCL_CONGVIEC_20261204
    FROM dbo.NHANSUCHINHLY_CONGVIEC c
    JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId
    WHERE d.MaDuAn = '26.clshdutg';
GO

;WITH sua AS (
    SELECT c.Id, c.NgayApDung,
           NgayMoi = (SELECT MIN(CAST(cc.NgayChamCong AS DATE))
                      FROM dbo.CHAMCONGNHANSUCHINHLY cc
                      JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted,0) = 0
                      WHERE cc.NhanSuId = n.NhanSuId AND v.CongViecId = c.CongViecId
                        AND ISNULL(cc.IsDeleted,0) = 0)
    FROM dbo.NHANSUCHINHLY_CONGVIEC c
    JOIN dbo.NHANSUCHINHLY n ON n.Id = c.NhanSuChinhLyId AND ISNULL(n.IsDeleted,0) = 0
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId
    JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
    JOIN dbo.DM_CONGVIEC k ON k.Id = c.CongViecId
    WHERE d.MaDuAn = '26.clshdutg' AND ISNULL(c.IsDeleted,0) = 0
      AND (   (t.HoTen = N'Nguyễn Gia Bảo'   AND LTRIM(RTRIM(k.TenGoi)) IN (N'Check scan', N'Scan A4'))
           OR (t.HoTen = N'Trần Lê Tiến Đạt' AND LTRIM(RTRIM(k.TenGoi)) IN (N'Check nhập liệu', N'Check scan', N'Phân loại')))
)
UPDATE c SET c.NgayApDung = s.NgayMoi, c.NgaySua = GETDATE(), c.NguoiSua = 'sua-ngayapdung-04-12'
FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN sua s ON s.Id = c.Id
WHERE s.NgayMoi IS NOT NULL AND CAST(s.NgayApDung AS DATE) > s.NgayMoi;

SELECT SoDongDaSua = @@ROWCOUNT;
GO

/* ---------- PHỤC HỒI (chạy tay nếu cần) ----------
UPDATE c SET c.NgayApDung = b.NgayApDung, c.NgaySua = b.NgaySua, c.NguoiSua = b.NguoiSua
FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo._bk_NSCL_CONGVIEC_20261204 b ON b.Id = c.Id
WHERE c.NguoiSua = 'sua-ngayapdung-04-12';
-------------------------------------------------- */

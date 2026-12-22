/* =====================================================================================================================
   «CÔNG VIỆC DỰ ÁN & QUY ĐỔI» (congvieccontroller) — QUYỀN MẶC ĐỊNH CHO NGƯỜI CHẤM CÔNG / QUẢN LÝ DỰ ÁN / KẾ TOÁN (07/12/2026)
   Chủ dự án: «chức năng cấu hình congviecController … cho người chấm công hoặc quản lý dự án hay kế toán mặc định có được quyền này».
   · Vị trí: menu «Chấm công – Sản lượng dự án» › «Công việc dự án & quy đổi» (/CongViec) — danh mục công việc + 8 cách quy đổi
     ra chi phí / nhân công (fn_CL_QuyDoi), dùng cho chấm công sản lượng, kế hoạch chi phí, «＋ Công việc mới».
   · Cấp X Thêm Sửa (mã 7) cho nhóm cộng dồn — KHÔNG Xoá (xoá công việc đang dùng ảnh hưởng chấm công / chi phí → giữ cho Điều phối 15 + admin):
       Nhóm · Quản lý chấm công dự án (trước 3 = X T) · Nhóm · Chấm công (trước không có) · Nhóm · Tài chính – Kế toán (trước không có)
       · Nhóm · Dự án – Điều phối (đã 15, giữ). Chỉ CỘNG bit (OR), không bớt quyền sẵn có.
   · Bảng mẫu nguồn cũng đã sửa để chạy lại không mất: phanquyen_nhomchucnang_07-12.sql (Chấm công, TCKT), nhom_quanly_chamcong_duan_07-12.sql (7).
   · Hạn chế riêng (HT_QUYEN_RIENG, «qr:») vẫn thắng nhóm — vd hienltt đang bị bỏ congviec theo hienltt_bo_danhmuc_07-12.sql.
   Mã: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê. Idempotent.
   · hienltt: gỡ hạn chế riêng congviec (chủ dự án «mở hienltt»); phục hồi: EXEC dbo.sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='<lô ghi ở dòng Đã chạy>'.
   Sao lưu: _bk_PHANQUYEN_congviec_20261207 (mọi dòng congvieccontroller trước khi đổi). Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (sửa 1 + thêm 2; chạy lại 0; hienltt lô 86175F87-5537-47DA-BA68-59E6221855E0) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD + mở hienltt»; sửa 1 + thêm 2; Nhóm · Chấm công 8 người 33 → 39; hienltt 0 → 15, lô A3246D60-A9D1-49DF-A602-E978D0B52E41, còn 37 hạn chế riêng khác; chạy lại 0)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @c VARCHAR(256) = 'congvieccontroller';
DECLARE @n TABLE (Ten NVARCHAR(100) PRIMARY KEY, Ma INT);
INSERT @n VALUES (N'Nhóm · Quản lý chấm công dự án', 7), (N'Nhóm · Chấm công', 7), (N'Nhóm · Tài chính – Kế toán', 7), (N'Nhóm · Dự án – Điều phối', 7);

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @c AND IsActived = 1) THROW 50001, N'Không thấy menu congvieccontroller đang bật.', 1;

BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_PHANQUYEN_congviec_20261207') IS NULL
        SELECT p.*, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_congviec_20261207 FROM dbo.PHANQUYEN p WHERE p.ControllerName = @c;

    -- có dòng: cộng bit còn thiếu
    UPDATE p SET IsXem = CASE WHEN n.Ma & 1 = 1 THEN 1 ELSE p.IsXem END, IsThem = CASE WHEN n.Ma & 2 = 2 THEN 1 ELSE p.IsThem END,
                 IsCapNhat = CASE WHEN n.Ma & 4 = 4 THEN 1 ELSE p.IsCapNhat END
    FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0 JOIN @n n ON n.Ten = v.TenGoi
    WHERE p.ControllerName = @c
      AND ((n.Ma & 1 = 1 AND ISNULL(p.IsXem, 0) = 0) OR (n.Ma & 2 = 2 AND ISNULL(p.IsThem, 0) = 0) OR (n.Ma & 4 = 4 AND ISNULL(p.IsCapNhat, 0) = 0));
    DECLARE @sua INT = @@ROWCOUNT;

    -- chưa có dòng: thêm
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), v.Id, @c, CAST(n.Ma & 1 AS BIT), CAST(n.Ma & 2 AS BIT), CAST(n.Ma & 4 AS BIT), 0, 0, 0
    FROM @n n JOIN dbo.VAITRO v ON v.TenGoi = n.Ten AND ISNULL(v.IsDeleted, 0) = 0
    WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.ControllerName = @c);
    DECLARE @them INT = @@ROWCOUNT;
COMMIT;

SELECT DongSua = @sua, DongThem = @them;
SELECT v.TenGoi, Ma = CAST(p.IsXem AS INT) + 2 * p.IsThem + 4 * p.IsCapNhat + 8 * p.IsXoa + 16 * p.IsDuyet + 32 * p.IsThongKe,
       SoTaiKhoan = (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN h WHERE h.VaiTroId = v.Id)
FROM dbo.PHANQUYEN p JOIN dbo.VAITRO v ON v.Id = p.VaiTroId AND ISNULL(v.IsDeleted, 0) = 0
WHERE p.ControllerName = @c ORDER BY v.TenGoi;

-- ---- hienltt (Kế toán): chủ dự án 07/12 «mở hienltt» → gỡ hạn chế riêng congviec (các danh mục khác giữ nguyên) qua sp_HT_QuyenRieng_Luu (lịch sử theo lô)
DECLARE @hl UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0);
IF @hl IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @hl AND ControllerName = @c AND ISNULL(MaBo, 0) <> 0)
    EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @hl, @iJson = N'[{"c":"congvieccontroller","b":0,"t":0}]',
         @iLyDo = N'Chủ dự án 07/12: kế toán mặc định có quyền Công việc dự án & quy đổi — mở cho hienltt';
SELECT hienltt_congviec = dbo.fn_HT_QuyenHieuLuc_Ma('hienltt', @c);

/* ===== PHỤC HỒI =====
BEGIN TRAN;
  DELETE p FROM dbo.PHANQUYEN p WHERE p.ControllerName = 'congvieccontroller' AND NOT EXISTS (SELECT 1 FROM dbo._bk_PHANQUYEN_congviec_20261207 b WHERE b.Id = p.Id);
  UPDATE p SET IsXem = b.IsXem, IsThem = b.IsThem, IsCapNhat = b.IsCapNhat, IsXoa = b.IsXoa, IsDuyet = b.IsDuyet, IsThongKe = b.IsThongKe
  FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_congviec_20261207 b ON b.Id = p.Id;
COMMIT;
*/

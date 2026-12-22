/* 11/12/2026 — Trưởng phòng / người duyệt điều chỉnh lại NGÀY HOÀN THÀNH việc đã hoàn thành (chủ dự án: «thêm thao tác cho phép
   trưởng phòng thao tác điều chỉnh lại ngày hoàn thành (không chỉnh gì khác) để khắc phục nếu chưa chi lương»).
   - CHỈ đổi DUAN_QUANLYCONGVIEC.ThucTeDenNgay (+ NgaySua/NguoiSua) của việc TrangThaiId = 6; không đổi gì khác.
   - Ai: ceo · người duyệt hoàn thành / quản lý trực tiếp / người quản lý (dbo.fn_QCV_CoQuyenDuyet) · trưởng phòng (chức vụ trưởng phòng /
     IsLeader cùng phòng ban với người thực hiện, như fn_QCV_NguoiDuyetMacDinh). Người thực hiện không tự sửa.
   - Chặn: ngày sau hôm nay; tháng của ngày CŨ hoặc ngày MỚI đã chi lương (dbo.fn_HR_LUONG_KhoaChiTra hoặc bảng lương của người thực hiện
     TrangThaiDuyet = 3) hoặc điểm KPI tháng đó của người thực hiện đã chốt (HR_DIEMTHANG.TrangThai = 1). Lý do bắt buộc.
   - Lịch sử: DUAN_QUANLYCONGVIEC_LICHSU «[NGAYHT] … từ dd/MM/yyyy → dd/MM/yyyy: lý do» (phục hồi = sửa lại theo ngày cũ trong lịch sử).
   - Điểm KPI cập nhật ở lần tính điểm tháng tiếp theo (không tự tính lại).
   @iChiKiem = 1: chỉ trả quyền + tình trạng khoá (FE ẩn/hiện nút), không ghi.
   Idempotent (CREATE OR ALTER). DEV: ĐÃ CHẠY 11/12/2026. PROD: ĐÃ CHẠY 11/12/2026 (chủ dự án «Chạy PROD»), md5 DEV = PROD (sp 8C260F23, fn DFB1B629). */
CREATE OR ALTER FUNCTION dbo.fn_QCV_SuaNgayHT_KhoaThang (@NhanSuId uniqueidentifier, @TaiKhoanId uniqueidentifier, @Ngay date)
RETURNS nvarchar(200)
AS
BEGIN
    IF @Ngay IS NULL RETURN NULL;
    DECLARE @n int = YEAR(@Ngay), @t int = MONTH(@Ngay);
    IF dbo.fn_HR_LUONG_KhoaChiTra(@n, @t) = 1
       OR EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @NhanSuId AND b.Nam = @n AND b.Thang = @t AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThaiDuyet = 3)
        RETURN CONCAT(N'Tháng ', @t, N'/', @n, N' đã chi lương — không điều chỉnh ngày hoàn thành.');
    IF EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = @TaiKhoanId AND d.Nam = @n AND d.Thang = @t AND d.TrangThai = 1)
        RETURN CONCAT(N'Điểm KPI tháng ', @t, N'/', @n, N' đã chốt — không điều chỉnh ngày hoàn thành.');
    RETURN NULL;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_SuaNgayHoanThanh
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iNgay date = NULL, @iLyDo nvarchar(500) = NULL, @iChiKiem bit = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @nth uniqueidentifier, @cu datetime, @ten nvarchar(500), @pb uniqueidentifier, @ns uniqueidentifier;
    SELECT @tt = c.TrangThaiId, @nth = c.NguoiThucHienId, @cu = ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh), @ten = c.TenCongViec
    FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = @iCongViecId AND ISNULL(c.IsDeleted, 0) = 0;
    SELECT @pb = t.PhongBanId, @ns = ISNULL(t.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = t.UserName AND ISNULL(x.IsDeleted, 0) = 0))
    FROM dbo.TAIKHOAN t WHERE t.Id = @nth;
    DECLARE @quyen bit = CASE WHEN @me IS NULL OR @ten IS NULL OR @me = @nth THEN 0
        WHEN dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 1 THEN 1
        WHEN @pb IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN tp JOIN dbo.DM_CHUCVU cv ON cv.Id = tp.ChucVuID
              WHERE tp.Id = @me AND tp.PhongBanId = @pb AND (cv.TenChucVu LIKE N'%trưởng phòng%' OR cv.TenChucVu LIKE N'%truong phong%' OR cv.IsLeader = 1)) THEN 1
        ELSE 0 END;
    DECLARE @khoaCu nvarchar(200) = dbo.fn_QCV_SuaNgayHT_KhoaThang(@ns, @nth, CAST(@cu AS date));
    IF @iChiKiem = 1
    BEGIN
        SELECT CAST(CASE WHEN @quyen = 1 AND @tt = 6 AND @khoaCu IS NULL THEN 1 ELSE 0 END AS bit) DuocSua, @quyen CoQuyen,
               CASE WHEN @tt <> 6 THEN N'Việc chưa hoàn thành.' ELSE @khoaCu END LyDoKhoa, @cu NgayHoanThanh;
        RETURN;
    END
    IF @ten IS NULL THROW 50041, N'Không tìm thấy công việc.', 1;
    IF @tt <> 6 THROW 50042, N'Chỉ điều chỉnh ngày hoàn thành của việc đã hoàn thành.', 1;
    IF @quyen = 0 THROW 50043, N'Chỉ trưởng phòng / người duyệt / quản lý của người thực hiện (hoặc ceo) mới điều chỉnh ngày hoàn thành.', 1;
    IF @iNgay IS NULL THROW 50044, N'Chọn ngày hoàn thành.', 1;
    IF @iNgay > CAST(GETDATE() AS date) THROW 50045, N'Ngày hoàn thành không được sau hôm nay.', 1;
    SET @iLyDo = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
    IF @iLyDo IS NULL THROW 50046, N'Nhập lý do điều chỉnh ngày hoàn thành.', 1;
    IF @khoaCu IS NOT NULL THROW 50047, @khoaCu, 1;
    DECLARE @khoaMoi nvarchar(200) = dbo.fn_QCV_SuaNgayHT_KhoaThang(@ns, @nth, @iNgay);
    IF @khoaMoi IS NOT NULL THROW 50047, @khoaMoi, 1;
    IF CAST(@cu AS date) = @iNgay
    BEGIN
        SELECT CAST(1 AS bit) Ok, @iCongViecId CongViecId, @cu NgayCu, CAST(@iNgay AS datetime) NgayMoi, N'Ngày hoàn thành không đổi.' ThongBao;
        RETURN;
    END
    BEGIN TRAN;
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET ThucTeDenNgay = CAST(@iNgay AS datetime), NgaySua = GETDATE(), NguoiSua = @iUserName
     WHERE Id = @iCongViecId AND TrangThaiId = 6;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, 6, 6, @nth, LEFT(CONCAT(N'[NGAYHT] Điều chỉnh ngày hoàn thành từ ', ISNULL(CONVERT(varchar(10), @cu, 103), N'(trống)'), N' → ',
            CONVERT(varchar(10), @iNgay, 103), N' bởi ', @iUserName, N': ', @iLyDo), 1000), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok, @iCongViecId CongViecId, @cu NgayCu, CAST(@iNgay AS datetime) NgayMoi,
           N'Đã điều chỉnh ngày hoàn thành — điểm KPI cập nhật ở lần tính điểm tháng tiếp theo.' ThongBao;
END
GO

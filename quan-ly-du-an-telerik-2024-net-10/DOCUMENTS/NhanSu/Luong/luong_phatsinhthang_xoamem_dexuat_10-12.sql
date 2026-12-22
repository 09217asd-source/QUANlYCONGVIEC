/* =====================================================================
   SỬA (LƯƠNG THẬT — ĐÃ CHẠY DEV + PROD 10/12): lỗi PayrollSchedulerService / GetListPayroll
   «PhatSinhNhomB: Violation of UNIQUE KEY constraint 'UQ_HR_BANGLUONG_THANG' … (14170af9-…, 2026, 11)» (184 dòng log 03–10/12).
   Nguyên nhân: sp_HR_BangLuong_PhatSinhThang MERGE … ON … AND ISNULL(t.IsDeleted,0)=0 → dòng bảng lương đã XOÁ MỀM
   (ceo reset T11 ngày 02/12: 6 thời vụ + Đoàn Trung Kiên) bị coi là «chưa có» → INSERT, nhưng UQ (NhanSuId, Nam, Thang)
   KHÔNG lọc IsDeleted → trùng khoá → cả câu MERGE hỏng: 7 dòng CTV/khoán T11 chưa duyệt cũng không được cập nhật từ 02/12.
   Sửa: ON không lọc IsDeleted; WHEN MATCHED chỉ cập nhật dòng còn sống + chưa duyệt; dòng xoá mềm GIỮ NGUYÊN (tôn trọng việc xoá).
   Tác động PROD khi chạy (mô phỏng chỉ đọc 10/12 T11): Đào Hoàng Nhi 5.714.286 → 6.000.000 (theo HR_LUONGKHOAN_THANG);
   6 dòng CTV khác số không đổi; 6 dòng đã duyệt bỏ qua; 7 dòng xoá mềm giữ nguyên. Kiểm lại trước khi chạy.
   DEV ✓ + PROD ✓ 10/12/2026 (chủ dự án gõ «chạy PROD lỗi 5»), md5 utf-16 OBJECT_DEFINITION DEV = PROD 29e0c180281b150853165c62353cc322
   (bản PROD cũ md5 33ef6703f42902147a170e0f0a13307f → _saoluu_PROD_sp_HR_BangLuong_PhatSinhThang_truoc_10-12.sql).
   Sao lưu dữ liệu: dbo._bk_HR_BANGLUONG_THANG_T11_20261210 (42 dòng T11, PROD).
   Sau khi chạy, đã gọi SP T11 (NguoiSua 'claude:sualoi-uq-1012'): 7 dòng MERGE, CHỈ 1 dòng đổi số:
     Đào Hoàng Nhi 5.714.286 → 6.000.000 (TrangThaiDuyet 0). Tổng thực lĩnh dòng còn sống T11 283.228.964 → 283.514.678.
     0 dòng thêm mới, 0 dòng đã duyệt đổi, 7 dòng xoá mềm giữ nguyên. Kiểm bằng kết nối mới.
   PHỤC HỒI (nếu cần):
     -- 1) SP: chạy _saoluu_PROD_sp_HR_BangLuong_PhatSinhThang_truoc_10-12.sql (đổi CREATE → CREATE OR ALTER)
     -- 2) Số liệu T11:
     -- UPDATE b SET b.LuongTinhLuong=o.LuongTinhLuong, b.LuongTheoNgayCong=o.LuongTheoNgayCong, b.TongThuNhap=o.TongThuNhap,
     --        b.TongBaoHiemNlD=o.TongBaoHiemNlD, b.ThucLinh=o.ThucLinh, b.SoNgayCongThucTe=o.SoNgayCongThucTe, b.GhiChu=o.GhiChu,
     --        b.NgaySua=o.NgaySua, b.NguoiSua=o.NguoiSua
     -- FROM dbo.HR_BANGLUONG_THANG b JOIN dbo._bk_HR_BANGLUONG_THANG_T11_20261210 o ON o.Id=b.Id
     -- WHERE b.NguoiSua IN ('claude:sualoi-uq-1012','system') AND ISNULL(b.TrangThaiDuyet,0)=0;
   ===================================================================== */
GO

CREATE OR ALTER PROCEDURE [dbo].[sp_HR_BangLuong_PhatSinhThang]
(
    @iNam INT,
    @iThang INT,
    @iNguoiThucHien NVARCHAR(256) = N'system',
    @iTraKetQua BIT = 1,              -- 1: tra result set (goi doc lap); 0: im lang (goi tu SP khac)
    @oSoDong INT = NULL OUTPUT         -- so dong nhom B da phat sinh/cap nhat
)
AS
BEGIN
    SET NOCOUNT ON;
    -- [02/12] THÁNG ĐÃ CHI TRẢ (HR_LUONG_KY_CHITRA) → không tính lại / không ghi đè bảng lương (số thực chi giữ nguyên; ceo mở khoá mới tính được)
    IF ISNULL(@iNam, 0) > 0 AND ISNULL(@iThang, 0) BETWEEN 1 AND 12 AND dbo.fn_HR_LUONG_KhoaChiTra(@iNam, @iThang) = 1
        THROW 51101, N'Tháng đã chi trả — bảng lương thực chi đã khoá, không tính lại (ceo «Mở khoá sửa» nếu cần).', 1;
    -- [05/12 phase28] THÁNG CHƯA TỚI → chỉ tính để xem (roster / Sổ lương), không lưu bảng lương / lương khoán
    IF dbo.fn_HR_LUONG_ThangTuongLai(@iNam, @iThang) = 1
        THROW 51102, N'Tháng chưa tới — lương tháng tương lai chỉ xem trước, không lưu. Tính và lưu từ tháng hiện tại trở về trước.', 1;
    SET XACT_ABORT ON;

    -- Phat sinh ban ghi luong NHAP (TrangThaiDuyet=0) cho NHOM B (CTV/khoan/theo ngay) vao HR_BANGLUONG_THANG.
    -- Nhom A chinh thuc da co engine rieng (sp_HR_TinhLuongTatCaNhanSu). KHONG dung ban ghi DA DUYET.
    -- Idempotent: ky da co ban NHAP thi cap nhat; da duyet thi bo qua; chua co thi them.

    DECLARE @ThangNam DATETIME = DATEFROMPARTS(@iNam, @iThang, 1);

    ;WITH NB AS
    (
        SELECT
            NS.Id AS NhanSuId,
            NS.LoaiNhanVienId AS Loai,
            CAST(ISNULL(GC.SoNgayLamViec, 0) AS DECIMAL(18,2)) AS NgayCong,
            CAST(
                CASE
                    WHEN NS.LoaiNhanVienId IN (3, 8, 9)
                        THEN ISNULL((
                            SELECT SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien))
                            FROM dbo.HR_LUONGKHOAN_THANG LK
                            WHERE LK.NhanSuId = NS.Id AND ISNULL(LK.IsDeleted, 0) = 0
                              AND LK.Nam = @iNam AND LK.Thang = @iThang), 0)
                    WHEN NS.LoaiNhanVienId = 7
                        THEN ROUND(ISNULL(NS.MucLuong, 0) * ISNULL(GC.SoNgayLamViec, 0), 0)
                    ELSE 0
                END
                AS DECIMAL(18,2)
            ) AS Base
        FROM dbo.THONGTINNHANSU NS
        OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @ThangNam) GC
        WHERE ISNULL(NS.IsDeleted, 0) = 0
          AND NS.LoaiNhanVienId IN (3, 7, 8, 9)
          AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, DATEFROMPARTS(@iNam, @iThang, 1), EOMONTH(@ThangNam)) DLV WHERE DLV.CoLam = 1)   -- [01/12] đợt làm việc
    )
    MERGE dbo.HR_BANGLUONG_THANG AS t
    USING (SELECT * FROM NB WHERE Base > 0) AS s
        ON t.NhanSuId = s.NhanSuId AND t.Nam = @iNam AND t.Thang = @iThang
       -- [10/12/2026] khớp CẢ dòng đã xoá mềm: UQ_HR_BANGLUONG_THANG (NhanSuId, Nam, Thang) không lọc IsDeleted
       -- → trước đây dòng xoá mềm (vd ceo reset T11 02/12) bị coi là «chưa có» → INSERT trùng khoá → cả MERGE hỏng (log mỗi lần job chạy).
       -- Dòng đã xoá mềm = người dùng chủ ý bỏ → GIỮ NGUYÊN, không hồi sinh, không thêm mới.
    WHEN MATCHED AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.TrangThaiDuyet, 0) = 0 THEN
        UPDATE SET
            t.LuongTinhLuong = s.Base,
            t.LuongTheoNgayCong = s.Base,
            t.TongThuNhap = s.Base,
            t.TongBaoHiemNlD = 0,
            t.ThucLinh = s.Base,
            t.SoNgayCongThucTe = s.NgayCong,
            t.GhiChu = N'Phát sinh tự động (nhóm B: CTV/khoán/theo ngày)',
            t.NgaySua = GETDATE(),
            t.NguoiSua = @iNguoiThucHien
    WHEN NOT MATCHED THEN
        INSERT (Id, NhanSuId, Nam, Thang, LuongTinhLuong, LuongTheoNgayCong, TongThuNhap,
                TongBaoHiemNlD, ThucLinh, SoNgayCongThucTe, TrangThaiDuyet, GhiChu,
                NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (NEWID(), s.NhanSuId, @iNam, @iThang, s.Base, s.Base, s.Base,
                0, s.Base, s.NgayCong, 0, N'Phát sinh tự động (nhóm B: CTV/khoán/theo ngày)',
                GETDATE(), @iNguoiThucHien, 1, 0);

    SET @oSoDong = @@ROWCOUNT;
    IF @iTraKetQua = 1
        SELECT @oSoDong AS SoDongPhatSinh;
END

GO

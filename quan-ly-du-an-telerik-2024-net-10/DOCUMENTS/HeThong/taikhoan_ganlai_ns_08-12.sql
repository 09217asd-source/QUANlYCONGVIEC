/* =====================================================================================================================
   GẮN LẠI HỒ SƠ NHÂN SỰ cho TÀI KHOẢN trùng tên (08/12/2026) — bổ sung cho rà soát quản lý tài khoản.
   Chủ dự án: «gắn lại cho nhân sự nào có cùng tên». An toàn: KHÔNG tự gắn theo tên (trùng tên dễ nhầm người) — SP chỉ
   GỢI Ý danh sách hồ sơ cùng tên (kèm MaNV/CCCD/SĐT/phòng ban + đang gắn mấy tài khoản) để admin tự chọn; SP gắn lại
   có nhật ký (HanhDong GANLAINS, lưu NhanSuId cũ ở ChiTiet) để phục hồi. Dữ liệu THẬT trên PROD chỉ đổi khi admin bấm
   chọn trong màn (không chạy sẵn trong tệp này).

   PHỤ THUỘC: taikhoan_quantri_schema_08-12.sql (bảng HT_TAIKHOAN_KHOA_LS). CREATE OR ALTER. DEV ✓ · PROD ✓ (08/12)
   md5 OBJECT_DEFINITION DEV=PROD: (điền sau)
   Phục hồi object: DROP PROCEDURE IF EXISTS dbo.sp_HT_TaiKhoan_GanLaiNS_GoiY, dbo.sp_HT_TaiKhoan_GanLaiNS;
   Phục hồi 1 lần gắn lại: UPDATE TAIKHOAN SET NhanSuId = <cũ> WHERE Id=<tk>  (NhanSuId cũ ở HT_TAIKHOAN_KHOA_LS.ChiTiet).
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
/* Gợi ý: các hồ sơ nhân sự CÙNG TÊN với tài khoản (để admin đối chiếu rồi chọn) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_GanLaiNS_GoiY
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ten NVARCHAR(400), @cur UNIQUEIDENTIFIER;
    SELECT @ten = LTRIM(RTRIM(ISNULL(HoLot,'') + ' ' + Ten)), @cur = NhanSuId
    FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0;
    IF @ten IS NULL BEGIN RAISERROR(N'Không tìm thấy tài khoản', 16, 1); RETURN; END

    SELECT CAST(N.Id AS VARCHAR(36)) NhanSuId, N.MaNhanSu, N.HoTen, N.CCCD, N.SoDienThoai,
           PB.TenGoi AS PhongBan,
           CAST(CASE WHEN N.Id = @cur THEN 1 ELSE 0 END AS BIT) AS DangGan,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN t2 WHERE t2.NhanSuId = N.Id AND t2.IsDeleted = 0) AS SoTkDangGan
    FROM dbo.THONGTINNHANSU N
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = N.PhongBanId AND ISNULL(PB.IsDeleted,0) = 0
    WHERE ISNULL(N.IsDeleted,0) = 0
      AND LTRIM(RTRIM(N.HoTen)) = @ten
    ORDER BY DangGan DESC, N.MaNhanSu;
END
GO
/* Gắn lại NhanSuId cho 1 tài khoản (admin đã chọn) + nhật ký giữ NhanSuId cũ để phục hồi */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TaiKhoan_GanLaiNS
    @iNguoi      VARCHAR(255),
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iNhanSuId   UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND IsDeleted = 0)
    BEGIN RAISERROR(N'Không tìm thấy tài khoản', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId AND ISNULL(IsDeleted,0) = 0)
    BEGIN RAISERROR(N'Không tìm thấy hồ sơ nhân sự', 16, 1); RETURN; END

    DECLARE @old UNIQUEIDENTIFIER = (SELECT NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);
    UPDATE dbo.TAIKHOAN SET NhanSuId = @iNhanSuId, NguoiSua = @iNguoi, NgaySua = GETDATE()
     WHERE Id = @iTaiKhoanId AND IsDeleted = 0;
    INSERT dbo.HT_TAIKHOAN_KHOA_LS(Id, TaiKhoanId, HanhDong, TuDong, NhanSuId, LyDo, ChiTiet, NguoiLam)
    VALUES (NEWID(), @iTaiKhoanId, 'GANLAINS', 0, @iNhanSuId, N'Gắn lại hồ sơ nhân sự (trùng tên)',
            N'NhanSuId cũ: ' + ISNULL(CAST(@old AS NVARCHAR(36)), N'∅'), @iNguoi);
    SELECT @iTaiKhoanId AS Id, CAST(@iNhanSuId AS VARCHAR(36)) NhanSuId;
END
GO

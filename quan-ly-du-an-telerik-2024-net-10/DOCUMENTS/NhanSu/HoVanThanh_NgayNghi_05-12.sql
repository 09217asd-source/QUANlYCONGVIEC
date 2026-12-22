/* 05/12/2026 — Hồ Văn Thanh: ngày nghỉ thực tế 30/09/2026 (người dùng xác nhận).
   Trước: hợp đồng + đợt làm việc đến 31/10/2026 → roster còn tính lương T10 (dòng T10 đã xoá «không lãnh»).
   Sửa: THONGTINNHANSU.NgayKetThucHopDong và HR_NHANSU_DOTLAMVIEC.DenNgay = 2026-09-30. Không đổi số đã chi.
   Sao lưu: _bk_hovanthanh_20261205. Nhật ký: HR_NHANSU_DONGBO_LOG. Chạy được nhiều lần. Chạy DEV rồi PROD. */
SET XACT_ABORT ON;
DECLARE @id uniqueidentifier = (SELECT TOP (1) Id FROM dbo.THONGTINNHANSU WHERE HoTen = N'Hồ Văn Thanh' AND ISNULL(IsDeleted, 0) = 0);
IF @id IS NULL BEGIN PRINT N'Không có Hồ Văn Thanh trong CSDL này'; RETURN; END
IF OBJECT_ID('dbo._bk_hovanthanh_20261205') IS NULL
    SELECT 'THONGTINNHANSU' Bang, CAST(Id AS varchar(36)) Id, CONVERT(varchar(10), NgayKetThucHopDong, 23) GiaTri INTO dbo._bk_hovanthanh_20261205 FROM dbo.THONGTINNHANSU WHERE Id = @id
    UNION ALL SELECT 'HR_NHANSU_DOTLAMVIEC', CAST(Id AS varchar(36)), CONVERT(varchar(10), DenNgay, 23) FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE NhanSuId = @id;
BEGIN TRAN;
INSERT dbo.HR_NHANSU_DONGBO_LOG (NhanSuId, Truong, GiaTriCu, GiaTriMoi, Nguon, NguoiTao)
SELECT Id, 'NgayKetThucHopDong', CONVERT(nvarchar(10), NgayKetThucHopDong, 23), '2026-09-30', N'Người dùng xác nhận ngày nghỉ 30/09/2026 (T9 chi 0, T10 không lãnh)', 'luongmau-2026'
FROM dbo.THONGTINNHANSU WHERE Id = @id AND (NgayKetThucHopDong IS NULL OR NgayKetThucHopDong <> '2026-09-30');
UPDATE dbo.THONGTINNHANSU SET NgayKetThucHopDong = '2026-09-30', NgaySua = GETDATE(), NguoiSua = 'luongmau-2026'
WHERE Id = @id AND (NgayKetThucHopDong IS NULL OR NgayKetThucHopDong <> '2026-09-30');
UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DenNgay = '2026-09-30'
WHERE NhanSuId = @id AND ISNULL(IsDeleted, 0) = 0 AND DenNgay = '2026-10-31';
COMMIT;
/* Phục hồi: UPDATE THONGTINNHANSU / HR_NHANSU_DOTLAMVIEC theo dbo._bk_hovanthanh_20261205 (GiaTri). */
GO

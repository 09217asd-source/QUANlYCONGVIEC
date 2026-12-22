/* 12/12/2026 — DEV: xoá hẳn đơn vị thử «SÂN TẬP GOLF NHẬT LÂM» (chủ dự án: «Xoá luôn Golf trên DEV»). PROD đã xoá bằng dadonvi_xoa_golf_12-12.sql.
   DEV còn dữ liệu thử gắn Golf → xử lý trước khi xoá dòng đơn vị:
   - 9 hàng hoá thử: xoá; 4 tài khoản thử chỉ thuộc Golf (nhidh4, vanglh, nhidhkt3, nhidhkt4): KHOÁ + chuyển về HINOVA, bỏ dòng TAIKHOAN_DONVI Golf;
   - 2 hồ sơ NS thử + 1 phòng ban «Tên gọi»: chuyển về HINOVA + xoá mềm; HR_NHANSU_DONVI Golf: xoá;
   - chấm công tháng / đợt làm việc / vị trí công tác / thông báo / Log: chuyển con trỏ đơn vị về HINOVA.
   Sao lưu từng bảng _bk_<bảng>_golfdev_20261212 (chỉ tạo một lần). Chỉ DEV — đã chạy DEV 12/12/2026. */
SET XACT_ABORT ON;
DECLARE @G UNIQUEIDENTIFIER = '6AF7E7B5-356E-42D1-B31C-8F3B194B761B', @H UNIQUEIDENTIFIER = '06F58867-F9A1-4F3D-84A9-7C78352ED824';
IF OBJECT_ID('dbo._bk_DM_DONVI_golfdev_20261212') IS NULL
BEGIN
    SELECT * INTO dbo._bk_DM_DONVI_golfdev_20261212 FROM dbo.DM_DONVI WHERE Id = @G;
    SELECT * INTO dbo._bk_DM_HANGHOA_golfdev_20261212 FROM dbo.DM_HANGHOA WHERE DonViId = @G;
    SELECT * INTO dbo._bk_TAIKHOAN_golfdev_20261212 FROM dbo.TAIKHOAN WHERE DonViId = @G;
    SELECT * INTO dbo._bk_TAIKHOAN_DONVI_golfdev_20261212 FROM dbo.TAIKHOAN_DONVI WHERE DonViId = @G;
    SELECT * INTO dbo._bk_THONGTINNHANSU_golfdev_20261212 FROM dbo.THONGTINNHANSU WHERE DonViId = @G;
    SELECT * INTO dbo._bk_HR_NHANSU_DONVI_golfdev_20261212 FROM dbo.HR_NHANSU_DONVI WHERE DonViId = @G;
    SELECT * INTO dbo._bk_DM_PHONGBAN_golfdev_20261212 FROM dbo.DM_PHONGBAN WHERE DonViId = @G;
    SELECT * INTO dbo._bk_HR_CONG_THANG_golfdev_20261212 FROM dbo.HR_CONG_THANG WHERE DonViId = @G;
    SELECT * INTO dbo._bk_HR_NHANSU_DOTLAMVIEC_golfdev_20261212 FROM dbo.HR_NHANSU_DOTLAMVIEC WHERE DonViId = @G;
    SELECT * INTO dbo._bk_NHANSU_VITRICONGTAC_golfdev_20261212 FROM dbo.NHANSU_VITRICONGTAC WHERE Den_DonViId = @G;
    SELECT Id, DonViId INTO dbo._bk_HETHONG_THONGBAO_golfdev_20261212 FROM dbo.HETHONG_THONGBAO WHERE DonViId = @G;
    SELECT Id, DonViId INTO dbo._bk_Log_golfdev_20261212 FROM dbo.[Log] WHERE DonViId = @G;
END
BEGIN TRAN;
    DELETE FROM dbo.DM_HANGHOA WHERE DonViId = @G;
    UPDATE dbo.TAIKHOAN SET IsActived = 0, DonViId = @H WHERE DonViId = @G;
    DELETE FROM dbo.TAIKHOAN_DONVI WHERE DonViId = @G;
    UPDATE dbo.THONGTINNHANSU SET DonViId = @H, IsDeleted = 1 WHERE DonViId = @G;
    DELETE FROM dbo.HR_NHANSU_DONVI WHERE DonViId = @G;
    UPDATE dbo.DM_PHONGBAN SET DonViId = @H, IsDeleted = 1 WHERE DonViId = @G;
    UPDATE dbo.HR_CONG_THANG SET DonViId = @H WHERE DonViId = @G;
    UPDATE dbo.HR_NHANSU_DOTLAMVIEC SET DonViId = @H WHERE DonViId = @G;
    UPDATE dbo.NHANSU_VITRICONGTAC SET Den_DonViId = @H WHERE Den_DonViId = @G;
    UPDATE dbo.HETHONG_THONGBAO SET DonViId = @H WHERE DonViId = @G;
    UPDATE dbo.[Log] SET DonViId = @H WHERE DonViId = @G;
    DELETE FROM dbo.DM_DONVI WHERE Id = @G;
COMMIT;
GO
/* PHỤC HỒI (DEV): chèn lại DM_DONVI, DM_HANGHOA, TAIKHOAN_DONVI, HR_NHANSU_DONVI từ _bk_*_golfdev_20261212;
   cập nhật lại DonViId / IsActived / IsDeleted của TAIKHOAN, THONGTINNHANSU, DM_PHONGBAN, HR_CONG_THANG, HR_NHANSU_DOTLAMVIEC,
   NHANSU_VITRICONGTAC (Den_DonViId), HETHONG_THONGBAO, Log theo Id từ bảng sao lưu tương ứng. */

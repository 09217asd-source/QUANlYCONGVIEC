/* Bài chi tiết «quy-trinh-danh-gia-thang»: bỏ dòng «Để quá hạn mà không báo cáo −3» (sp_DIEMTHANG_Tinh không trừ QUAHAN từ 12/2026 — HAN_NHAPTRE_1112),
   thêm ghi chú «quá hạn chỉ cảnh báo; trễ hạn chỉ tính khi xác nhận hoàn thành; việc nhập sau hạn tính hạn từ ngày tạo». (11/12/2026, phiên huongdan-kpi)
   Sửa trên NỘI DUNG SỐNG mỗi bên (DEV = PROD trước khi sửa), qua sp_HETHONG_HuongDan_Save (tăng số phụ, có lịch sử). Idempotent: đã sửa thì bỏ qua.
   Sao lưu: _bk_HETHONG_HUONGDAN_quahan_20261211 (dòng bài trước khi sửa). Phục hồi: /Home/HuongDan chọn phiên bản trước, hoặc
     EXEC sp_HETHONG_HuongDan_Save với NoiDung từ bảng sao lưu.
   Tình trạng: xem dòng cuối tệp. */
SET NOCOUNT ON;
DECLARE @Ma nvarchar(100) = N'quy-trinh-danh-gia-thang';
DECLARE @Cu nvarchar(400) = N'| Để quá hạn mà không báo cáo / cập nhật tiến độ | −3 | Việc quá hạn không có dòng báo cáo |' + NCHAR(10);
DECLARE @NeoGhiChu nvarchar(200) = N'- **Không phạt kép:**';
DECLARE @Moi nvarchar(600) = N'- **Việc quá hạn chưa xong:** từ tháng 12/2026 chỉ **cảnh báo**, không trừ điểm. Trễ hạn chỉ tính khi việc được **xác nhận hoàn thành**; việc giao / nhập sau ngày hạn thì tính hạn từ ngày tạo.' + NCHAR(10);
DECLARE @ND nvarchar(max), @TieuDe nvarchar(300), @Nhom nvarchar(150), @ViTri nvarchar(1000), @TuKhoa nvarchar(1000), @MoTa nvarchar(1000), @ThuTu int;
SELECT @ND = NoiDung, @TieuDe = TieuDe, @Nhom = Nhom, @ViTri = ViTri, @TuKhoa = TuKhoa, @MoTa = MoTa, @ThuTu = ThuTu
FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND ISNULL(IsDeleted,0) = 0;
IF @ND IS NULL THROW 51990, N'Không thấy bài quy-trinh-danh-gia-thang.', 1;
IF CHARINDEX(@Cu, @ND) = 0
BEGIN
    SELECT N'Bỏ qua: bài không còn dòng quá hạn −3 (đã sửa).' KetQua;
    RETURN;
END
IF CHARINDEX(@NeoGhiChu, @ND) = 0 THROW 51991, N'Không thấy neo «Không phạt kép» — kiểm lại bài trước khi sửa.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_quahan_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_quahan_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;
SET @ND = REPLACE(@ND, @Cu, N'');
SET @ND = STUFF(@ND, CHARINDEX(@NeoGhiChu, @ND), 0, @Moi);
EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = @Ma, @Ma = @Ma, @TieuDe = @TieuDe, @Nhom = @Nhom, @ViTri = @ViTri, @TuKhoa = @TuKhoa,
     @MoTa = @MoTa, @ThuTu = @ThuTu, @NoiDung = @ND, @GhiChu = N'Bỏ «Để quá hạn mà không báo cáo −3» (không trừ từ 12/2026), thêm ghi chú quá hạn chỉ cảnh báo',
     @ThayDoiLon = 0, @NguoiSua = 'claude:huongdan-kpi-1112';
SELECT Ma, SoChinh, SoPhu, LEN(NoiDung) DoDai, CONVERT(varchar(32), HASHBYTES('MD5', NoiDung), 2) Md5 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;
-- DEV ✓ 11/12 (v5.1, md5 15BF8CDF, lần 2 bỏ qua; sao lưu 1 dòng) · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; v4.1, md5 15BF8CDF = DEV; sao lưu 1 dòng)

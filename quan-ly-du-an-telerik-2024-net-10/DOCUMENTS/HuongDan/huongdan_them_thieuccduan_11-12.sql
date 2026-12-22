/* Bài chi tiết «quy-trinh-danh-gia-thang»: thêm dòng THIEU_CC_DUAN (người quản lý chấm công dự án: −1 / ngày dự án không có chấm công, tối đa −10, lần đầu trong năm chỉ nhắc)
   vào bảng «Trừ điểm», ngay sau dòng «Thiếu chấm công tại công ty». Số liệu theo thang điểm đang áp dụng (DEV v13 = PROD v11) + sp_DIEMTHANG_Tinh. (11/12/2026, phiên huongdan-kpi;
   chủ dự án «Thêm dòng trừ điểm quản lý chấm công dự án vào bài», chuyển qua phiên Chấm công)
   Sửa trên NỘI DUNG SỐNG mỗi bên qua sp_HETHONG_HuongDan_Save (tăng số phụ, có lịch sử). Idempotent: đã có dòng thì bỏ qua.
   Sao lưu: _bk_HETHONG_HUONGDAN_thieuccduan_20261211. Phục hồi: /Home/HuongDan chọn phiên bản trước, hoặc sp_HETHONG_HuongDan_Save với NoiDung từ bảng sao lưu.
   Tình trạng: dòng cuối tệp. */
SET NOCOUNT ON;
DECLARE @Ma nvarchar(100) = N'quy-trinh-danh-gia-thang';
DECLARE @Neo nvarchar(1000) = N'| Thiếu chấm công tại công ty (không chấm cả ngày / có giờ vào mà thiếu giờ ra) | −1 / ngày (tối đa −10) | Chấm công tại công ty, ngày T2–T6; không tính ngày nghỉ phép / làm tại nhà / công tác đã duyệt, ngày có làm việc dự án, ngày lễ. Chỉ trừ khi trưởng phòng xác nhận bảng công tháng (hoặc tự xác nhận theo dữ liệu); trưởng phòng sửa ngày thành «X» (có đi làm) thì không trừ |' + NCHAR(10);
DECLARE @Moi nvarchar(1000) = N'| Người quản lý chấm công dự án: dự án không có chấm công | −1 / ngày (tối đa −10); **lần đầu trong năm chỉ nhắc** | Người được phân công quản lý chấm công ở dự án có người lao động: mỗi ngày T2–T6 trong mốc chấm công mà dự án không có dòng chấm công / điểm danh nào. Không tính ngày lễ, ngày dự án nghỉ có lý do, ngày đã uỷ quyền cho người khác. Mốc do người quản lý hoặc trưởng phòng khai (chưa khai thì lấy mốc dự án) |' + NCHAR(10);
DECLARE @ND nvarchar(max), @TieuDe nvarchar(300), @Nhom nvarchar(150), @ViTri nvarchar(1000), @TuKhoa nvarchar(1000), @MoTa nvarchar(1000), @ThuTu int;
SELECT @ND = NoiDung, @TieuDe = TieuDe, @Nhom = Nhom, @ViTri = ViTri, @TuKhoa = TuKhoa, @MoTa = MoTa, @ThuTu = ThuTu
FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND ISNULL(IsDeleted,0) = 0;
IF @ND IS NULL THROW 51990, N'Không thấy bài quy-trinh-danh-gia-thang.', 1;
IF CHARINDEX(N'| Người quản lý chấm công dự án', @ND) > 0 BEGIN SELECT N'Bỏ qua: bài đã có dòng quản lý chấm công dự án.' KetQua; RETURN; END
IF CHARINDEX(@Neo, @ND) = 0 THROW 51991, N'Không thấy dòng neo «Thiếu chấm công tại công ty» — kiểm lại bài trước khi sửa.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_thieuccduan_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_thieuccduan_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;
SET @ND = STUFF(@ND, CHARINDEX(@Neo, @ND) + LEN(@Neo + N'x') - 1, 0, @Moi);
EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = @Ma, @Ma = @Ma, @TieuDe = @TieuDe, @Nhom = @Nhom, @ViTri = @ViTri, @TuKhoa = @TuKhoa,
     @MoTa = @MoTa, @ThuTu = @ThuTu, @NoiDung = @ND, @GhiChu = N'Thêm dòng «Người quản lý chấm công dự án: dự án không có chấm công −1 / ngày, tối đa −10, lần đầu chỉ nhắc» vào bảng trừ điểm',
     @ThayDoiLon = 0, @NguoiSua = 'claude:huongdan-kpi-1112';
SELECT Ma, SoChinh, SoPhu, LEN(NoiDung) DoDai, CONVERT(varchar(32), HASHBYTES('MD5', NoiDung), 2) Md5 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;
-- DEV ✓ 11/12 (v5.3, md5 C957BE53, lần 2 bỏ qua; sao lưu 1 dòng) · PROD ✓ 11/12 (chủ dự án «Chạy PROD»; v4.3, md5 C957BE53 = DEV, lần 2 bỏ qua; sao lưu 1 dòng)

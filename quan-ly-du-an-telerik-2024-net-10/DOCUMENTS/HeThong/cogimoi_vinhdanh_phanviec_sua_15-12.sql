/* 15/12/2026 — chủ dự án «sai rồi chỗ vinh danh … gắn thêm tab thôi, nằm sau tab Công việc»: sửa đúng một gạch đầu dòng «Có gì mới»
   do cogimoi_vinhdanh_phanviec_15-12.sql ghi (khối đầu màn → tab «Vinh danh» ở Quản lý công việc + Dashboard công việc). Không có SP sửa mục → UPDATE thay chữ đúng dòng đó trong bản nháp chứa nó.
   Sao lưu _bk_HETHONG_HUONGDAN_vdtab_20261215. Phục hồi: UPDATE h SET NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_vdtab_20261215 b ON b.Id=h.Id;
   Chạy: DEV ✓ + PROD ✓ 15/12/2026 (chủ dự án «Chạy PROD»). */
DECLARE @cu nvarchar(600) = N'**Phân việc**: khối «Vinh danh» luôn hiện đầu màn, 3 bài theo thứ tự ưu tiên (Xuất sắc tháng → bài về bạn → nổi bật tuần → mới nhất);';
DECLARE @moi nvarchar(600) = N'**Quản lý công việc** + **Dashboard công việc**: thêm tab «Vinh danh» (ở Quản lý công việc nằm ngay sau tab «Công việc») — trên cùng 3 bài theo thứ tự ưu tiên (Xuất sắc tháng → bài về bạn → nổi bật tuần → mới nhất), dưới là toàn bộ bảng vinh danh (thả cảm xúc, chúc mừng);';
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_vdtab_20261215') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_vdtab_20261215 FROM dbo.HETHONG_HUONGDAN WHERE IsDeleted = 0 AND NoiDung LIKE N'%' + @cu + N'%';
UPDATE dbo.HETHONG_HUONGDAN SET NoiDung = REPLACE(REPLACE(NoiDung, @cu, @moi), N'(/QuanLyCongViec?module=phanViec)', N'(/QuanLyCongViec#vinhdanh)'), NgaySua = GETDATE(), NguoiSua = 'claude:vinhdanh-tab'
 WHERE IsDeleted = 0 AND NoiDung LIKE N'%' + @cu + N'%';
DECLARE @n1 int = @@ROWCOUNT;
-- lần chạy trước (DEV) đã ghi câu chưa có Dashboard công việc → nâng lên câu mới
DECLARE @moi1 nvarchar(600) = N'**Quản lý công việc**: thêm tab «Vinh danh» ngay sau tab «Công việc» — trên cùng 3 bài theo thứ tự ưu tiên (Xuất sắc tháng → bài về bạn → nổi bật tuần → mới nhất), dưới là toàn bộ bảng vinh danh (thả cảm xúc, chúc mừng);';
UPDATE dbo.HETHONG_HUONGDAN SET NoiDung = REPLACE(NoiDung, @moi1, @moi), NgaySua = GETDATE(), NguoiSua = 'claude:vinhdanh-tab'
 WHERE IsDeleted = 0 AND NoiDung LIKE N'%' + @moi1 + N'%';
SELECT @n1 + @@ROWCOUNT SoDong;

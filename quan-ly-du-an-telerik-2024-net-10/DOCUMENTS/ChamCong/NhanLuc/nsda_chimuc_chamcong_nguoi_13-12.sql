/* 13/12/2026 — /NhanSuDuAn chậm với hienltt + chủ dự án «tối ưu dữ liệu nhanh nhất, mỗi ngày phát sinh trên 10.000 dòng, thao tác liên tục».
   sp_CL_NHANLUC nl-ds (mỗi người: công đầu / công cuối ở dự án), sp_CL_NS_LienHe lh-ds, sp_CL_DUAN_CuaToi (theo người × dự án) tìm
   CHAMCONGNHANSUCHINHLY theo (DuAnId, NhanSuId). Chỉ mục có sẵn (DuAnId, NgayChamCong) buộc quét MỌI công của dự án cho từng người —
   nay 4,7 nghìn dòng chưa thấy, ~3,6 triệu dòng/năm sẽ thành nghẽn. Thêm chỉ mục (DuAnId, NhanSuId, NgayChamCong): MIN/MAX theo người = 1 lần tìm.
   Không đổi dữ liệu / SP / quyền; bảng EF chỉ thêm chỉ mục phụ (EF không quản lý chỉ mục này). Ghi thêm ~1 dòng chỉ mục mỗi lần chấm công.
   Idempotent. Đã chạy: DEV 13/12 · PROD 13/12 (chủ dự án «Chạy PROD»; kiểm cột chỉ mục DEV = PROD). Phục hồi: DROP INDEX IX_CHAMCONGNHANSUCHINHLY_DuAnNguoiNgay ON dbo.CHAMCONGNHANSUCHINHLY; */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY') AND name = 'IX_CHAMCONGNHANSUCHINHLY_DuAnNguoiNgay')
    CREATE NONCLUSTERED INDEX IX_CHAMCONGNHANSUCHINHLY_DuAnNguoiNgay ON dbo.CHAMCONGNHANSUCHINHLY (DuAnId, NhanSuId, NgayChamCong) INCLUDE (IsDeleted);
GO

/* 13/12/2026 bổ sung (chủ dự án «Làm tiếp» — tải trên 10.000 dòng / ngày): các lệnh mở trang Nhân lực / Chấm công dự án («Dự án của tôi»
   dact-ds, dact-tomtat, dact-tongquan) lọc theo DỰ ÁN × NGÀY / NGƯỜI × NGÀY trên các bảng nhật ký tăng theo ngày, nhưng chưa có chỉ mục khớp:
   - CL_CHAMNHANH_LOG (mỗi lượt quét QR): «có mặt hôm nay» theo DuAnId + Ngay → nay quét toàn bảng cho từng dự án (× 199 dự án với hienltt).
   - CL_CHAMNHANH_DANGKY: đăng ký chờ duyệt theo DuAnId + TrangThai, sự kiện cuối MAX(NgayTao) theo DuAnId.
   - CHINHLY_DULIEUCHAMCONG (giờ vào / ra, máy chấm công): chỉ có khoá chính, tra theo NhanSuId + ngày.
   Chỉ thêm chỉ mục phụ, không đổi dữ liệu / SP. Đã chạy: DEV 13/12 · PROD 13/12 (chủ dự án «Chạy PROD»). LOG_DuAnNgay PROD là bản ít cột; DOCUMENTS/ChamCong/HieuNang/ccsl_hieunang_chimuc_13-12.sql tạo lại đủ cột (DROP_EXISTING) khi chạy.
   Phục hồi: DROP INDEX IX_CL_CHAMNHANH_LOG_DuAnNgay ON dbo.CL_CHAMNHANH_LOG; DROP INDEX IX_CL_CHAMNHANH_DANGKY_DuAnTT ON dbo.CL_CHAMNHANH_DANGKY;
             DROP INDEX IX_CHINHLY_DULIEUCHAMCONG_NguoiNgay ON dbo.CHINHLY_DULIEUCHAMCONG; */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_LOG') AND name = 'IX_CL_CHAMNHANH_LOG_DuAnNgay')
    CREATE NONCLUSTERED INDEX IX_CL_CHAMNHANH_LOG_DuAnNgay ON dbo.CL_CHAMNHANH_LOG (DuAnId, Ngay) INCLUDE (KetQua, Loai, NhanSuId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_DANGKY') AND name = 'IX_CL_CHAMNHANH_DANGKY_DuAnTT')
    CREATE NONCLUSTERED INDEX IX_CL_CHAMNHANH_DANGKY_DuAnTT ON dbo.CL_CHAMNHANH_DANGKY (DuAnId, TrangThai) INCLUDE (NgayTao);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHINHLY_DULIEUCHAMCONG') AND name = 'IX_CHINHLY_DULIEUCHAMCONG_NguoiNgay')
    CREATE NONCLUSTERED INDEX IX_CHINHLY_DULIEUCHAMCONG_NguoiNgay ON dbo.CHINHLY_DULIEUCHAMCONG (NhanSuId, Ngay) INCLUDE (GioVao, GioRa, IsDeleted);
GO

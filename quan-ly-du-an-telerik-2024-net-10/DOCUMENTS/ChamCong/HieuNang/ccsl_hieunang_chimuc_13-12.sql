/* =====================================================================================================================
   13/12/2026 — CHỈ MỤC cho «Chấm công sản lượng» ở quy mô lớn (chủ dự án: «mỗi ngày phát sinh trên 10.000 dòng, mọi người thao tác liên tục»).
   Các danh sách mọi dự án (duan / dact-ds / theo-doi / dact-tomtat / Cần xử lý) đếm theo TỪNG dự án: lượt chấm hôm nay, đăng ký chờ,
   ngày công chờ duyệt, «sự kiện cuối» (MAX ngày sửa), kế hoạch mới nhất, việc đang mở, hợp đồng, nhân lực dự án. Hiện bảng còn nhỏ
   (vài nghìn dòng) nên chưa thấy, nhưng thiếu chỉ mục theo DuAnId thì mỗi lần mở = quét toàn bảng × 200 dự án khi dữ liệu dày lên.
   Nguyên tắc: chỉ THÊM chỉ mục (IF NOT EXISTS) hoặc mở rộng cột kèm của chỉ mục sẵn có (DROP_EXISTING, giữ khoá cũ) — không đổi dữ liệu,
   không đổi kết quả. Bảng hiện nhỏ → tạo vài giây. Chạy: DEV 13/12/2026 ✓ · PROD 13/12/2026 ✓ (md5 khớp DEV).
   ===================================================================================================================== */
SET NOCOUNT ON;
-- 1. Lượt chấm theo dự án × ngày (duan: LuotHomNay / NguoiVaoHomNay / SuKienCuoi; dact-ds: CoMatHomNay; hn / ma-ds / theo-doi tổng hợp)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_LOG') AND name = 'IX_CL_CHAMNHANH_LOG_DuAnNgay')
    CREATE NONCLUSTERED INDEX IX_CL_CHAMNHANH_LOG_DuAnNgay ON dbo.CL_CHAMNHANH_LOG (DuAnId, Ngay) INCLUDE (KetQua, Loai, NhanSuId, DangKyId, HopLe, ThoiGian);
-- 1b. Phiên NhanSuDuAn (nsda_chimuc_chamcong_nguoi_13-12.sql) tạo cùng tên với cột kèm ít hơn → chạy trước/sau đều ra bản đủ cột
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_LOG') AND name = 'IX_CL_CHAMNHANH_LOG_DuAnNgay')
   AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
                   JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                   WHERE i.object_id = OBJECT_ID('dbo.CL_CHAMNHANH_LOG') AND i.name = 'IX_CL_CHAMNHANH_LOG_DuAnNgay' AND c.name = 'DangKyId')
    CREATE NONCLUSTERED INDEX IX_CL_CHAMNHANH_LOG_DuAnNgay ON dbo.CL_CHAMNHANH_LOG (DuAnId, Ngay) INCLUDE (KetQua, Loai, NhanSuId, DangKyId, HopLe, ThoiGian) WITH (DROP_EXISTING = ON);
GO
-- 2. Đăng ký chờ xác nhận theo dự án
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_DANGKY') AND name = 'IX_CL_CHAMNHANH_DANGKY_DuAnTT')
    CREATE NONCLUSTERED INDEX IX_CL_CHAMNHANH_DANGKY_DuAnTT ON dbo.CL_CHAMNHANH_DANGKY (DuAnId, TrangThai) INCLUDE (NgayTao);
GO
-- 3. Ngày công chờ duyệt / sự kiện cuối: mở rộng cột kèm của IX_CL_CHAMNHANH_NGAY_TT (khoá giữ nguyên DuAnId, TrangThai, Ngay)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CL_CHAMNHANH_NGAY') AND name = 'IX_CL_CHAMNHANH_NGAY_TT')
   AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
                   JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                   WHERE i.object_id = OBJECT_ID('dbo.CL_CHAMNHANH_NGAY') AND i.name = 'IX_CL_CHAMNHANH_NGAY_TT' AND c.name = 'NgaySua')
    CREATE NONCLUSTERED INDEX IX_CL_CHAMNHANH_NGAY_TT ON dbo.CL_CHAMNHANH_NGAY (DuAnId, TrangThai, Ngay) INCLUDE (NhanSuId, NgayTao, NgaySua) WITH (DROP_EXISTING = ON);
GO
-- 4. Công dự án theo dự án × ngày: thêm NgayTao / NgaySua vào cột kèm (MAX sự kiện cuối không phải đọc lại bảng gốc)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY') AND name = 'IX_CHAMCONGNHANSUCHINHLY_DuAnNgay')
   AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
                   JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                   WHERE i.object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY') AND i.name = 'IX_CHAMCONGNHANSUCHINHLY_DuAnNgay' AND c.name = 'NgaySua')
    CREATE NONCLUSTERED INDEX IX_CHAMCONGNHANSUCHINHLY_DuAnNgay ON dbo.CHAMCONGNHANSUCHINHLY (DuAnId, NgayChamCong)
        INCLUDE (NhanSuId, NoiLamViecId, IsDeleted, NgayTao, NgaySua) WITH (DROP_EXISTING = ON);
GO
-- 5. Dòng công việc của một lần chấm: thêm số giờ / khối lượng / tiền (tổng hợp tháng dact-ds, tiến độ dact-tomtat)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC') AND name = 'IX_CHAMCONGNHANSUCHINHLY_CONGVIEC_ChamCong')
   AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
                   JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                   WHERE i.object_id = OBJECT_ID('dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC') AND i.name = 'IX_CHAMCONGNHANSUCHINHLY_CONGVIEC_ChamCong' AND c.name = 'KLuong')
    CREATE NONCLUSTERED INDEX IX_CHAMCONGNHANSUCHINHLY_CONGVIEC_ChamCong ON dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC (ChamCongId)
        INCLUDE (CongViecId, IsDeleted, TGian, OT_TGian, KLuong, OT_KLuong, ThanhTien) WITH (DROP_EXISTING = ON);
GO
-- 6. Nhân lực dự án theo ngày (fn_CL_CHAMNHANH_NhanLuc gọi 1–2 lần mỗi dự án)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.HR_NHANSU_DUAN') AND name = 'IX_HR_NHANSU_DUAN_DuAn')
   AND NOT EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
                   JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                   WHERE i.object_id = OBJECT_ID('dbo.HR_NHANSU_DUAN') AND i.name = 'IX_HR_NHANSU_DUAN_DuAn' AND c.name = 'TuNgay')
    CREATE NONCLUSTERED INDEX IX_HR_NHANSU_DUAN_DuAn ON dbo.HR_NHANSU_DUAN (DuAnId) INCLUDE (NhanSuId, IsDeleted, TuNgay, DenNgay, VaiTro) WITH (DROP_EXISTING = ON);
GO
-- 7. Kế hoạch chi phí mới nhất của dự án + dòng kế hoạch
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_KEHOACH_CHIPHI') AND name = 'IX_DUAN_KEHOACH_CHIPHI_DuAn')
    CREATE NONCLUSTERED INDEX IX_DUAN_KEHOACH_CHIPHI_DuAn ON dbo.DUAN_KEHOACH_CHIPHI (DuAnId) INCLUDE (IsDeleted, TrangThai, NgayTao, NgaySua);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_KEHOACH_CHIPHI_CHITIET') AND name = 'IX_DUAN_KEHOACH_CHIPHI_CHITIET_KH')
    CREATE NONCLUSTERED INDEX IX_DUAN_KEHOACH_CHIPHI_CHITIET_KH ON dbo.DUAN_KEHOACH_CHIPHI_CHITIET (KeHoachId) INCLUDE (IsDeleted, KhoiLuong, ThanhTien);
GO
-- 8. Việc đang mở / cập nhật cuối của dự án, hợp đồng dự án
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYCONGVIEC') AND name = 'IX_DUAN_QUANLYCONGVIEC_DuAn')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYCONGVIEC_DuAn ON dbo.DUAN_QUANLYCONGVIEC (DuAnId) INCLUDE (IsDeleted, TrangThaiId, NgayTao, NgaySua);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.DUAN_QUANLYDUAN_HOPDONG') AND name = 'IX_DUAN_QUANLYDUAN_HOPDONG_DuAn')
    CREATE NONCLUSTERED INDEX IX_DUAN_QUANLYDUAN_HOPDONG_DuAn ON dbo.DUAN_QUANLYDUAN_HOPDONG (DuAnId) INCLUDE (IsDeleted);
GO
/* PHỤC HỒI (nếu cần): DROP INDEX IX_CL_CHAMNHANH_LOG_DuAnNgay ON dbo.CL_CHAMNHANH_LOG; DROP INDEX IX_CL_CHAMNHANH_DANGKY_DuAnTT ON dbo.CL_CHAMNHANH_DANGKY;
   DROP INDEX IX_DUAN_KEHOACH_CHIPHI_DuAn ON dbo.DUAN_KEHOACH_CHIPHI; DROP INDEX IX_DUAN_KEHOACH_CHIPHI_CHITIET_KH ON dbo.DUAN_KEHOACH_CHIPHI_CHITIET;
   DROP INDEX IX_DUAN_QUANLYCONGVIEC_DuAn ON dbo.DUAN_QUANLYCONGVIEC; DROP INDEX IX_DUAN_QUANLYDUAN_HOPDONG_DuAn ON dbo.DUAN_QUANLYDUAN_HOPDONG;
   chỉ mục mở rộng (3–6): tạo lại với cột kèm cũ bằng WITH (DROP_EXISTING = ON) — NGAY_TT (không cột kèm), DuAnNgay (NhanSuId, NoiLamViecId, IsDeleted),
   CONGVIEC_ChamCong (CongViecId, IsDeleted), HR_NHANSU_DUAN_DuAn (không cột kèm). */

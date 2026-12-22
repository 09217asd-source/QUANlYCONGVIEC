/* =====================================================================================================================
   LOẠI TRỪ QUYỀN KHÔNG ĐÚNG CHỨC NĂNG (07/12/2026) — chủ dự án «dựa vào thống kê hãy loại trừ các quyền cho các tài khoản khác không đúng chức năng»
   Thống kê (sau banlamviec_xem_taichinh_07-12.sql + manhinh_drive_phamvi_quyen_07-12.sql), đối chiếu mẫu vị trí đã áp 07/12:
     • Duyệt «Theo dõi dự án» (quanlyduancontroller bit 16) đến từ nhóm «Nhóm · Dự án» → 18 tài khoản Lập trình viên (15) + Nhân viên dự án (3)
       thấy «Theo dõi phân công · dự án» toàn công ty và có quyền duyệt của phân hệ Dự án (vd chốt phân bổ lương) — không đúng chức năng.
       → hạn chế riêng b = 16 (bỏ Duyệt), giữ Xem/Thêm/Sửa/Xoá/Thống kê như mẫu.
       Giữ: Leader triển khai (caotvt, thaoltt), Trưởng phòng dự án / kỹ thuật (hieutc, sontc, vietlq), hienltt.
     • Xem «Dashboard tài chính» (bit 1, từ «Nhóm · Tài chính – Kế toán (xem)») → 3 Trưởng phòng dự án / kỹ thuật (hieutc, sontc, vietlq) thấy
       số tài chính toàn công ty (Dashboard tài chính + thẻ Bàn làm việc) — không đúng chức năng → hạn chế riêng b = 1 (= bỏ hẳn màn này).
       Giữ phần còn lại của nhóm TC-KT (xem): chi phí / thu / chi dự án. Giữ: hienltt, hailq (Trưởng phòng HCTH, nhóm Tài chính).
     • Giữ nguyên (đúng chức năng): Tình trạng công việc theo phòng ban — HCNS (7) + hailq + hienltt; Đóng góp thêm — hailq, hienltt.
   Qua sp_HT_QuyenRieng_Luu (tài khoản thực hiện admin) → mỗi tài khoản một lô, phục hồi: EXEC sp_HT_QuyenRieng_PhucHoi @iNguoi='admin', @iLo='<Lo>'.
   Đã chạy: PROD 07/12/2026 (chủ dự án «Chạy PROD») — 21 lô, mỗi tài khoản 1 thay đổi; so quyền hiệu lực 79 TK trước/sau: chỉ 21 TK đổi đúng dự kiến
   (quanlyduan 63→47 ×18, dashboardtaichinh 33→0 ×3), 58 TK khác không đổi. Lô từng tài khoản: HeThong/hienltt_phanquyen_PROD_07-12.md · DEV: không
   ===================================================================================================================== */
SET NOCOUNT ON;
DECLARE @ds TABLE (UserName varchar(256), Json nvarchar(400), LyDo nvarchar(400));
INSERT @ds SELECT u, N'[{"c":"quanlyduancontroller","b":16}]', N'Bỏ Duyệt «Theo dõi dự án» — không đúng chức năng (lập trình viên / nhân viên dự án), loại trừ theo thống kê 07/12'
FROM (VALUES ('dangcn'),('haibd'),('hoangpx'),('huongttt'),('kiendt'),('longdd'),('nghiadt'),('nhidh'),('quypx'),('thanglv'),('thanhhv'),('tuantm'),('vuhn'),('vunht'),('vunx'),
             ('tannd'),('tramttb'),('tuanpq')) v(u);
INSERT @ds SELECT u, N'[{"c":"dashboardtaichinhcontroller","b":1}]', N'Bỏ «Dashboard tài chính» (số tài chính toàn công ty) — không đúng chức năng trưởng phòng dự án / kỹ thuật, loại trừ theo thống kê 07/12'
FROM (VALUES ('hieutc'),('sontc'),('vietlq')) v(u);

DECLARE @kq TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE @u varchar(256), @j nvarchar(400), @l nvarchar(400), @id uniqueidentifier;
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT UserName, Json, LyDo FROM @ds;
OPEN cu; FETCH NEXT FROM cu INTO @u, @j, @l;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @id = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @id IS NOT NULL INSERT @kq EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @id, @iJson = @j, @iLyDo = @l;
    FETCH NEXT FROM cu INTO @u, @j, @l;
END
CLOSE cu; DEALLOCATE cu;
SELECT * FROM @kq ORDER BY UserName;

/* Sao lưu PROD 11/12/2026 trước khi chạy bản 5 (md5 BE3F5B2E). Phục hồi: chạy tệp này trên PROD (CREATE → đổi thành CREATE OR ALTER). */
/* ============================================================================
   Dashboard công việc › tab «Thống kê công việc»: giờ duyệt chia đều theo người trong kỳ (11/12/2026 tối, phiên thuvien-cv)
   Đặc tả giờ công mục 4 — giờ công = giờ tự làm + phần giờ việc mình duyệt ÷ số người duyệt (cùng nguồn + trần ngày bộ tính KPI qua dbo.fn_QCV_GioDuyetChiaNgay).
   KHÔNG sửa sp_ThongKe_SoGioCongNhanVien (dùng chung tính lương / OT / thuế): BE THONGKESOGIOCONGService gọi thêm SP này rồi gắn GioDuyetChia vào từng nhân viên,
   màn cộng vào cột «Giờ công».
   ĐÃ CHẠY: DEV ✓ 11/12 tối  ·  PROD ✓ 11/12 tối (chủ dự án «Chạy PROD»; md5 DEV = PROD A96BA72D; T11: vietlq 168, hieutc 113, sontc 52 = KPI)
   Bản 2 (11/12 tối, chủ dự án «hãy cho thêm cột quy đổi KPI»): thêm cột GioQuyDoiKPI = HR_DIEMTHANG.ChiTietJson.GioQD (giờ tính tích luỹ KPI:
     giờ tự làm × hệ số độ khó + giờ duyệt chia) của các tháng có ngày đầu tháng nằm trong kỳ — số KPI đã lưu, không tính lại.  ĐÃ CHẠY bản 2: DEV ✓ 11/12 tối (thay bằng bản 3)
   Bản 3 (11/12 tối, chủ dự án «bỏ hết những nhân viên nghỉ việc hoặc không trả lương hoặc những người không nằm trong ban giám đốc» → chọn «Bỏ luôn Ban giám đốc»):
     cột BoQua = 1 khi KHÔNG còn làm trong kỳ (dbo.fn_HR_NhanSu_LamTrongKy) / loại «Không lương» (LoaiNhanVienId 6) / thuộc phòng «Ban Giám Đốc»;
     BE bỏ các tài khoản này khỏi bảng (BE vẫn giữ lọc sẵn có: có trả lương + có chấm công).  ĐÃ CHẠY bản 3: DEV ✓ + PROD ✓ 11/12 tối (chủ dự án «Chạy PROD bản 3»)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_GioDuyetChia_TheoNguoi;  (BE cũ không gọi SP này; BE mới gặp lỗi thì bỏ qua — xem try/catch trong service)
   ============================================================================ */
CREATE   PROCEDURE dbo.sp_QCV_GioDuyetChia_TheoNguoi
    @iTuNgay date,
    @iDenNgay date
AS
BEGIN
    SET NOCOUNT ON;
    WITH dc AS (SELECT d.TaiKhoanId, SUM(d.Gio) Gio FROM dbo.fn_QCV_GioDuyetChiaNgay(@iTuNgay, @iDenNgay) d GROUP BY d.TaiKhoanId),
         kpi AS (SELECT k.TaiKhoanId, SUM(TRY_CAST(JSON_VALUE(k.ChiTietJson, '$.GioQD') AS decimal(12,2))) Gio
                 FROM dbo.HR_DIEMTHANG k
                 WHERE DATEFROMPARTS(k.Nam, k.Thang, 1) BETWEEN @iTuNgay AND @iDenNgay
                 GROUP BY k.TaiKhoanId),
         nv AS (SELECT t.Id TaiKhoanId,
                       CAST(CASE WHEN n.Id IS NULL THEN 0
                                 WHEN ISNULL(n.LoaiNhanVienId, 0) = 6 THEN 1
                                 WHEN p.TenGoi LIKE N'%Ban Giám Đốc%' THEN 1
                                 WHEN ISNULL((SELECT l.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @iTuNgay, @iDenNgay) l), 1) = 0 THEN 1
                                 ELSE 0 END AS bit) BoQua
                FROM dbo.TAIKHOAN t
                LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
                WHERE ISNULL(t.IsDeleted, 0) = 0)
    SELECT t.UserName, CAST(dc.Gio AS float) GioDuyetChia, CAST(kpi.Gio AS float) GioQuyDoiKPI, nv.BoQua
    FROM dbo.TAIKHOAN t
    JOIN nv ON nv.TaiKhoanId = t.Id
    LEFT JOIN dc ON dc.TaiKhoanId = t.Id
    LEFT JOIN kpi ON kpi.TaiKhoanId = t.Id
    WHERE ISNULL(dc.Gio, 0) > 0 OR kpi.TaiKhoanId IS NOT NULL OR nv.BoQua = 1;
END

GO

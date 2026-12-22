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
   Bản 4 (11/12 tối, chủ dự án «bổ sung thêm cột điểm tích luỹ» / «sort theo điểm tích luỹ»): thêm cột DiemTichLuy = SUM(HR_DIEMTHANG.DiemTichLuy) các tháng trong kỳ;
   + chủ dự án «những người không có tài khoản thì cũng không thể hiện»: trả MỌI tài khoản chưa xoá + cờ CoTaiKhoan = 1, tài khoản bị khoá (IsActived = 0) BoQua = 1;
     BE thấy cờ CoTaiKhoan thì bỏ người không có trong danh sách (không tài khoản / tài khoản đã xoá).
   ĐÃ CHẠY bản 4: DEV ✓ 11/12 tối · PROD ✓ 11/12 tối (cùng bản 5)
   Bản 5 (11/12 tối, chủ dự án «quản lý các trường hợp loại trừ hoặc chỉ định … để ẩn luôn», chỉ ceo): đọc dbo.QCV_THONGKE_LOAITRU
     (tệp thongke_loaitru_11-12.sql — CHẠY TRƯỚC): «Luôn ẩn» → BoQua = 1; «Luôn hiện» → BoQua = 0 (gỡ loại trừ tự động); không có → như bản 4.
   ĐÃ CHẠY bản 5: DEV ✓ 11/12 tối (thử AN → ẩn, HIEN → hiện, gỡ → tự động; đã xoá dòng thử) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD»; md5 DEV = PROD 29954767; sao lưu bản 3: _bk_sp_QCV_GioDuyetChia_TheoNguoi_PROD_ban3_20261211.sql)
   Bản 6 (11/12 tối, chủ dự án «Lấy giờ từ công việc»): thêm cột GioCongViec = Σ giờ gốc công việc cấp lá của tháng (HR_DIEMTHANG.ChiTietJson.GioGoc).
   ĐÃ CHẠY bản 6: DEV ✓ + PROD ✓ 11/12 tối (sao lưu PROD bản 5: _bk_sp_QCV_GioDuyetChia_TheoNguoi_PROD_ban5_20261211.sql)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_GioDuyetChia_TheoNguoi;  (BE cũ không gọi SP này; BE mới gặp lỗi thì bỏ qua — xem try/catch trong service)
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_GioDuyetChia_TheoNguoi
    @iTuNgay date,
    @iDenNgay date
AS
BEGIN
    SET NOCOUNT ON;
    WITH dc AS (SELECT d.TaiKhoanId, SUM(d.Gio) Gio FROM dbo.fn_QCV_GioDuyetChiaNgay(@iTuNgay, @iDenNgay) d GROUP BY d.TaiKhoanId),
         -- bản 6: GG = giờ gốc đã ghi trong công việc cấp lá của tháng (ChiTietJson.GioGoc, gồm cả OT — cùng nguồn tính điểm tháng);
         --   BE dùng thay giờ làm việc ở tháng KHÔNG có chấm công (chủ dự án 11/12 tối «Lấy giờ từ công việc»)
         kpi AS (SELECT k.TaiKhoanId, SUM(TRY_CAST(JSON_VALUE(k.ChiTietJson, '$.GioQD') AS decimal(12,2))) Gio, SUM(k.DiemTichLuy) TL,
                        SUM(TRY_CAST(JSON_VALUE(k.ChiTietJson, '$.GioGoc') AS decimal(12,2))) GG
                 FROM dbo.HR_DIEMTHANG k
                 WHERE DATEFROMPARTS(k.Nam, k.Thang, 1) BETWEEN @iTuNgay AND @iDenNgay
                 GROUP BY k.TaiKhoanId),
         nv AS (SELECT t.Id TaiKhoanId,
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.QCV_THONGKE_LOAITRU l WHERE l.IsDeleted = 0 AND l.Loai = 'AN'
                                               AND (l.TaiKhoanId = t.Id OR (n.Id IS NOT NULL AND l.NhanSuId = n.Id))) THEN 1
                                 WHEN EXISTS (SELECT 1 FROM dbo.QCV_THONGKE_LOAITRU l WHERE l.IsDeleted = 0 AND l.Loai = 'HIEN'
                                               AND (l.TaiKhoanId = t.Id OR (n.Id IS NOT NULL AND l.NhanSuId = n.Id))) THEN 0
                                 WHEN ISNULL(t.IsActived, 1) = 0 THEN 1
                                 WHEN n.Id IS NULL THEN 0
                                 WHEN ISNULL(n.LoaiNhanVienId, 0) = 6 THEN 1
                                 WHEN p.TenGoi LIKE N'%Ban Giám Đốc%' THEN 1
                                 WHEN ISNULL((SELECT l.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @iTuNgay, @iDenNgay) l), 1) = 0 THEN 1
                                 ELSE 0 END AS bit) BoQua
                FROM dbo.TAIKHOAN t
                LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
                WHERE ISNULL(t.IsDeleted, 0) = 0)
    SELECT t.UserName, CAST(dc.Gio AS float) GioDuyetChia, CAST(kpi.Gio AS float) GioQuyDoiKPI, CAST(kpi.TL AS float) DiemTichLuy, nv.BoQua, CAST(1 AS bit) CoTaiKhoan, CAST(kpi.GG AS float) GioCongViec
    FROM dbo.TAIKHOAN t
    JOIN nv ON nv.TaiKhoanId = t.Id
    LEFT JOIN dc ON dc.TaiKhoanId = t.Id
    LEFT JOIN kpi ON kpi.TaiKhoanId = t.Id
    ; -- bản 4: trả mọi tài khoản còn dùng (BE chỉ giữ người có trong danh sách này = có tài khoản)
END
GO

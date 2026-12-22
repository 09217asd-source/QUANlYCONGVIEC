/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 4a (12/12/2026): TÁCH NHÂN SỰ + LƯƠNG + CHẤM CÔNG VĂN PHÒNG + ĐIỂM/KPI THEO ĐƠN VỊ
   Chủ dự án 12/12: «HINOVA, O2, DND không thấy nhau; dùng chung CSDL, tên miền» · «Làm Đợt 4, nhân sự và lương trước».
   Báo cáo: DOCUMENTS/HeThong/DeXuat_DaDonVi_ChoThue_12-12.md mục 10–11.
   ---------------------------------------------------------------------
   Cách làm: policy RIÊNG dbo.pol_DaDonVi_NhanSu (chỉ FILTER) trên các bảng gắn người, suy đơn vị qua người:
     - cột NhanSuId  → THONGTINNHANSU.DonViId (fn_RLS_NhanSu)
     - cột TaiKhoanId/NhanVienId/UserId → TAIKHOAN_DONVI (fn_RLS_NguoiTaiKhoan, như fn_RLS_TaiKhoan + NULL = dùng chung)
     - bảng con điểm tháng → HR_DIEMTHANG.TaiKhoanId (fn_RLS_DiemThang)
     - lượt chấm máy (CC_MAY_LUOTCHAM, CHAMCONG) → fn_RLS_LuotCham: dòng chưa gán người chỉ người «xem tất cả» thấy
   Qua lọc khi: không có SESSION_CONTEXT (job nền, SSMS) · người gọi «xem tất cả» · cùng đơn vị đang chọn · chính mình · khoá người NULL.
   ⇒ PROD hiện 115/115 tài khoản «xem tất cả» → KHÔNG ai đổi gì cho tới khi bỏ «xem tất cả» (Đợt 4e, theo chủ dự án).
   KHÔNG lọc (giữ toàn CSDL để chống trùng / dùng chung, toàn vẹn thắng):
     HR_NHANSU_MA_SOHUU, HR_NHANSU_MA_HIEULUC, HR_NHANSU_MACU, HR_NHANSU_DINHDANH(_LS), CC_MAY_MA(_HIEULUC), CC_MAY_KHONGDUNG
     (sổ mã nhân sự / mã máy chấm công / định danh dùng để chống trùng toàn CSDL);
     HR_NHANSU_DUAN, HR_CHIPHI_DUAN_NHANSU, HR_HOSO_CCCD (theo dự án — Đợt 4b, chờ quy tắc phân công chéo);
     HR_CHAT_* (Đợt 4c); bảng cấu hình / thang bảng lương / danh mục (dùng chung — chờ câu hỏi 4);
     bảng nhật ký không có cột người (_LS dạng Snap JSON) — Đợt sau.
   TẮT KHẨN: ALTER SECURITY POLICY dbo.pol_DaDonVi_NhanSu WITH (STATE = OFF);
   PHỤC HỒI HẲN: DROP SECURITY POLICY dbo.pol_DaDonVi_NhanSu; (hàm để lại vô hại)
   Idempotent (xoá policy rồi tạo lại theo danh sách). Chạy: DEV 12/12 ✓ (98 bảng; chạy lại được). Thử DEV (tài khoản không «xem tất cả»):
     cùng đơn vị (sontc, HINOVA) thấy 2.251/14.325 dòng (đơn vị mình + dùng chung); đơn vị khác (nhidh4, Golf) 161 dòng — 0 bảng lương / điểm / công tháng /
     hồ sơ phụ HINOVA, còn lại là dòng không gắn người (cấu hình, nhật ký chung); UPDATE bảng lương / DELETE điểm tháng của đơn vị khác = 0 dòng;
     «chính mình» vẫn thấy dữ liệu của mình khi hồ sơ ở đơn vị khác (17/17); người «xem tất cả» / không SESSION_CONTEXT thấy đủ như cũ.
     Hiệu năng PROD (mô phỏng chỉ đọc, 6 bảng lớn nhất 0,6–12 nghìn dòng): +10…80 ms mỗi lần quét toàn bảng.
   · PROD 12/12 ✓ (chủ dự án «Chạy PROD»): 98 bảng, md5 4 hàm DEV = PROD; bảng lương 2026 đọc như người dùng thật («xem tất cả») không đổi;
     KPI toàn công ty T11 đủ 25 người — người dùng không đổi gì vì 115/115 «xem tất cả».
   ===================================================================== */
SET NOCOUNT ON;
GO
IF EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_NhanSu')
    DROP SECURITY POLICY dbo.pol_DaDonVi_NhanSu;
GO
DROP FUNCTION IF EXISTS dbo.fn_RLS_DiemThang;   -- tham chiếu fn_RLS_NguoiTaiKhoan (SCHEMABINDING) → xoá trước để sửa được
GO
/* Hàm lọc theo hồ sơ nhân sự */
CREATE OR ALTER FUNCTION dbo.fn_RLS_NhanSu(@NhanSuId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @NhanSuId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1
                    AND (cur.IsXemTatCa = 1
                         OR EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n
                                    WHERE n.Id = @NhanSuId AND (n.DonViId IS NULL OR n.DonViId = cur.DonViId))))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t
                  WHERE t.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId')) AND t.NhanSuId = @NhanSuId);
GO
/* Hàm lọc theo tài khoản (người) — như fn_RLS_TaiKhoan, thêm NULL = dùng chung (vd lượt chấm máy chưa gán người) */
CREATE OR ALTER FUNCTION dbo.fn_RLS_NguoiTaiKhoan(@TaiKhoanId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @TaiKhoanId IS NULL
       OR @TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1
                    AND (cur.IsXemTatCa = 1
                         OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI o
                                    WHERE o.TaiKhoanId = @TaiKhoanId AND o.DonViId = cur.DonViId AND o.IsActived = 1)));
GO
/* Hàm lọc lượt chấm máy: như fn_RLS_NguoiTaiKhoan nhưng lượt CHƯA gán người chỉ người «xem tất cả» thấy (quản trị rà mã máy) */
CREATE OR ALTER FUNCTION dbo.fn_RLS_LuotCham(@TaiKhoanId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1
                    AND (cur.IsXemTatCa = 1
                         OR (@TaiKhoanId IS NOT NULL
                             AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI o
                                         WHERE o.TaiKhoanId = @TaiKhoanId AND o.DonViId = cur.DonViId AND o.IsActived = 1))));
GO
/* Hàm lọc bảng con điểm tháng (qua HR_DIEMTHANG.TaiKhoanId) */
CREATE OR ALTER FUNCTION dbo.fn_RLS_DiemThang(@DiemThangId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @DiemThangId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d
                  CROSS APPLY dbo.fn_RLS_NguoiTaiKhoan(d.TaiKhoanId) r
                  WHERE d.Id = @DiemThangId);
GO
/* Tạo policy theo danh sách (bỏ qua bảng/cột không có, bảng đã có FILTER ở policy khác) */
DECLARE @ds TABLE (Bang sysname, Cot sysname, Ham sysname);
INSERT @ds (Bang, Cot, Ham) VALUES
 -- hồ sơ nhân sự + lương + thuế + bảo hiểm (cột NhanSuId)
 ('HR_BANGCHAMCONG_THANG','NhanSuId','fn_RLS_NhanSu'), ('HR_BANGLUONG_THANG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_CHIPHI_NHOM_GAN','NhanSuId','fn_RLS_NhanSu'), ('HR_CHITAMUNG_NHANSU','NhanSuId','fn_RLS_NhanSu'),
 ('HR_CHUYENKHOAN_DONG','NhanSuId','fn_RLS_NhanSu'), ('HR_DANHGIA_KETQUA','NhanSuId','fn_RLS_NhanSu'),
 ('HR_HOPDONG_PHULUC','NhanSuId','fn_RLS_NhanSu'), ('HR_KHAUTRU_GIACANH','NhanSuId','fn_RLS_NhanSu'),
 ('HR_KHOAN_NGAYNGHI_TANGTHEM_THANG','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_BATTHUONG_XACNHAN','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONG_CHISAI_CHOT','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_CHISAI_KQ','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONG_CHISAI_XACNHAN','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_CHUYENGOP','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONG_DIEUCHINH','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_DONGBO_LS','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONG_DONVI_CHITRA','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_GHINHAN_DUOISAN','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONG_LINHHOAT','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_NGUOIKY','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONG_THAMSO_NHANSU','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONG_TINHHUONG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_LUONGCB_TTNS_LS','NhanSuId','fn_RLS_NhanSu'), ('HR_LUONGKHOAN_THANG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NGUOIPHUTHUOC','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_CHUYENNHOM','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHANSU_DIENBIEN_LOAI','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_DONGBO_LOG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHANSU_DONGDOT','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_DOTLAMVIEC','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHANSU_LICHSU','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_LICHSU_DC','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHANSU_LUONG_LS','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_NGAYLAMVIEC_THANG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHANSU_SUADOT','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_SUANHANH_LS','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHANSU_THEMDOT','NhanSuId','fn_RLS_NhanSu'), ('HR_NHANSU_TUSUA_DEXUAT','NhanSuId','fn_RLS_NhanSu'),
 ('HR_NHATKY_THAMSO_LUONG','NhanSuId','fn_RLS_NhanSu'), ('HR_PHIEULUONG_GUI','NhanSuId','fn_RLS_NhanSu'),
 ('HR_PHUCAP_KY','NhanSuId','fn_RLS_NhanSu'), ('HR_QT_DOIHIEULUC_LS','NhanSuId','fn_RLS_NhanSu'),
 ('HR_QT_LUONGCB_LS','NhanSuId','fn_RLS_NhanSu'), ('HR_QT_THEM_LS','NhanSuId','fn_RLS_NhanSu'),
 ('HR_QT_XEPBAC_LS','NhanSuId','fn_RLS_NhanSu'), ('HR_QUATRINH_BACLUONG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_QUYETDINH_NHANSU','NhanSuId','fn_RLS_NhanSu'), ('HR_SOLUONG_GHIBL_LS','NhanSuId','fn_RLS_NhanSu'),
 ('HR_SOLUONG_GHILK_LS','NhanSuId','fn_RLS_NhanSu'), ('HR_TANGCA_THANG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_TBL_LANDOI_CT','NhanSuId','fn_RLS_NhanSu'), ('HR_THOIVU_CHITRA','NhanSuId','fn_RLS_NhanSu'),
 ('HR_THUETNCN_NHANSU','NhanSuId','fn_RLS_NhanSu'), ('HR_THUETNCN_THANG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_TRALUONG_NHAP','NhanSuId','fn_RLS_NhanSu'), ('HR_TRALUONG_THANG','NhanSuId','fn_RLS_NhanSu'),
 ('HR_TRUYTHU_CUOINAM','NhanSuId','fn_RLS_NhanSu'), ('HR_TUYENDUNG_UNGVIEN','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_DANHHIEU_PHONGTANG','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_DIENBIENBACLUONG','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_DIENBIENCHUCDANH','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_KYNANG','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_LICHSU_PHAPLUAT','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_LUONGCOBAN','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_NUOCNGOAI_DADI','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_PHUCAP_KHAC_CHITIET','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_QUANHEGIADINH','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_QUANLYHOPDONG','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_QUATRINH_CONGTAC','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_QUATRINH_LICHSU','NhanSuId','fn_RLS_NhanSu'),
 ('NHANSU_QUATRINHDAOTAO','NhanSuId','fn_RLS_NhanSu'), ('NHANSU_VITRICONGTAC','NhanSuId','fn_RLS_NhanSu'),
 ('THONGTINNHANSU_PHUCAP','NhanSuId','fn_RLS_NhanSu'),
 -- chấm công văn phòng + công tháng + điểm/KPI + thưởng (cột tài khoản)
 ('CHAMCONG','NhanVienId','fn_RLS_LuotCham'), ('CHAMCONG_LICHSU','NhanVienId','fn_RLS_NguoiTaiKhoan'),
 ('CC_CONGTY_NGAY','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('CC_CONGTY_SUAGIO','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('CC_CONGTY_SUKIEN','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('CC_MAY_LUOTCHAM','TaiKhoanId','fn_RLS_LuotCham'),
 ('HR_CC_CA_NGUOI','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_CC_DOICA','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_CC_NGHIBU','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_CHAMCONG_BOSUNG','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_CONG_THANG','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_CONG_THANG_LS','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_CONG_THANG_NVXN','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_CONG_THANG_SUA','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_DANHGIA_PHUCKHAO','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_DIEMCHUYENCAN_NGAY','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_DIEMTHANG','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_DIEMTHANG_CHAMTAY','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_DIEMTHANG_DIEUCHINH','TaiKhoanId','fn_RLS_NguoiTaiKhoan'), ('HR_GIOCONG_DIEUCHINH','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_PHEP_TONDAUKY','UserId','fn_RLS_NguoiTaiKhoan'), ('HR_THUONGNAM_CANHAN','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 ('HR_THUONGNAM_CHUYENCAN','TaiKhoanId','fn_RLS_NguoiTaiKhoan'),
 -- bảng con điểm tháng
 ('HR_DIEMTHANG_DUAN','DiemThangId','fn_RLS_DiemThang'), ('HR_DIEMTHANG_KHIEUNAI','DiemThangId','fn_RLS_DiemThang');

DECLARE @sql nvarchar(max) = N'';
SELECT @sql = @sql + CASE WHEN @sql = N'' THEN N'' ELSE N',' + CHAR(10) END
     + N' ADD FILTER PREDICATE dbo.' + QUOTENAME(d.Ham) + N'(' + QUOTENAME(d.Cot) + N') ON dbo.' + QUOTENAME(d.Bang)
FROM @ds d
WHERE COL_LENGTH('dbo.' + d.Bang, d.Cot) IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates p
                  WHERE p.target_object_id = OBJECT_ID('dbo.' + d.Bang) AND p.predicate_type = 0);
SELECT N'Số bảng đưa vào policy' AS Muc,
       (SELECT COUNT(*) FROM @ds d WHERE COL_LENGTH('dbo.' + d.Bang, d.Cot) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM sys.security_predicates p WHERE p.target_object_id = OBJECT_ID('dbo.' + d.Bang) AND p.predicate_type = 0)) AS SoBang,
       (SELECT COUNT(*) FROM @ds) AS TrongDanhSach;
IF @sql <> N''
BEGIN
    SET @sql = N'CREATE SECURITY POLICY dbo.pol_DaDonVi_NhanSu' + CHAR(10) + @sql + CHAR(10) + N'WITH (STATE = ON, SCHEMABINDING = ON);';
    EXEC (@sql);
END
GO
SELECT N'Policy pol_DaDonVi_NhanSu: số bảng lọc' AS Muc, COUNT(*) AS SoLuong
FROM sys.security_predicates p JOIN sys.security_policies s ON s.object_id = p.object_id
WHERE s.name = 'pol_DaDonVi_NhanSu';
GO

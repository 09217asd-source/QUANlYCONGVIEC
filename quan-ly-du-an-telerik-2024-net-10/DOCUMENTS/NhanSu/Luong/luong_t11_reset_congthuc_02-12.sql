/* 02/12/2026 — T11 CHƯA CHỐT: TÍNH LẠI THEO CÔNG THỨC + CHẶN TỰ PHÁT SINH SAI CHO CÁC THÁNG SAU (người dùng yêu cầu 02/12)
   Lỗi tìm thấy khi kiểm T1–T11:
   • sp_HR_LuongKhoan_TuPhatSinh (PROD) tự phát sinh cả loại 9 THỜI VỤ bằng cách chép số tháng 10 (Phạm Phi Vu 200tr, 88,6tr… khoản chi 1 lần thành «lương tháng»).
     Thời vụ chỉ TỰ NHẬP hoặc IMPORT ở sheet Thời vụ → không tự phát sinh.
   • Dòng khoán CTV T11 tạo bằng THỰC LÃNH T10 (đã gồm tăng thêm) thay vì mức khoán; «Đồng bộ quá trình» sau đó lấy số này làm mức khoán từ 01/11
     (Kiều 3,24tr / Thời 12tr / Quý 9tr / Cao 15tr / Hương 7,2tr) — Thảo T11 59,5tr.
   PHẦN 1 (DEV + PROD): SP — tự phát sinh chỉ CTV (loại 3/8 TẠI THÁNG), mức = Quá trình thâm niên tại tháng, chưa có → mức khoán THÁNG ĐÃ CHI gần nhất.
           (sp_HR_LUONG_DongBoQuaTrinh: «mức khoán gần nhất» chỉ lấy tháng đã chi — sửa trong luong_dongbo_quatrinh_01-12.sql.)
   PHẦN 2 (CHỈ PROD, tháng chưa chốt): sao lưu → sửa Quá trình 01/11 của CTV về mức khoán T10 đã chi · dòng khoán CTV T11 = mức (tăng thêm / tạm ứng 0, người làm lương nhập)
           · xoá mềm dòng khoán thời vụ chép tự động T11 (giữ dòng «Bảng lương chỉnh lý») · đồng bộ bản sao bảng lương (sp_HR_BangLuong_DongBoKhoan).
           Sao lưu: _bk_lk_t11_reset_20261202, _bk_bl_t11_reset_20261202, _bk_qt_t11_reset_20261202 — khối PHỤC HỒI ở cuối. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TuPhatSinh @iNam int, @iThang int, @iNguoi nvarchar(256) = N'system'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @cuoi date = EOMONTH(@dau), @k int = @iNam * 12 + @iThang;
    IF dbo.fn_HR_LUONG_KhoaChiTra(@iNam, @iThang) = 1 BEGIN SELECT 0 AS SoDong; RETURN; END   -- tháng đã chi: không đụng
    INSERT INTO dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu,
                                         IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
    SELECT NEWID(), NS.Id, @iNam, @iThang, M.Muc, M.Muc, 0, M.Muc, M.Nguon, 0, 1, GETDATE(), @iNguoi, LT.LoaiNhanVienId, 0, 0, 0, 0
    FROM dbo.THONGTINNHANSU NS
    CROSS APPLY (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(NS.Id, @cuoi) x) LT
    -- chỉ người là CTV các tháng gần đây: có lương khoán trong 3 tháng trước
    CROSS APPLY (SELECT TOP (1) 1 AS Co FROM dbo.HR_LUONGKHOAN_THANG L
                 WHERE L.NhanSuId = NS.Id AND ISNULL(L.IsDeleted, 0) = 0 AND L.Nam * 12 + L.Thang < @k AND L.Nam * 12 + L.Thang >= @k - 3) G
    CROSS APPLY (SELECT TOP 1 Muc = q.Muc, Nguon = q.Nguon FROM (
                    SELECT Muc = CAST(t.LuongCB AS decimal(18,2)), Nguon = N'Tự phát sinh theo Quá trình thâm niên (mức khoán từ ' + CONVERT(nvarchar(10), t.TuNgay, 103) + N')', UuTien = 1, Ngay = t.TuNgay
                    FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = NS.Id AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.LuongCB, 0) > 0 AND t.TuNgay <= @cuoi
                    UNION ALL
                    SELECT L.MucTienCongKhoan, N'Tự phát sinh theo mức khoán tháng đã chi ' + CAST(L.Thang AS nvarchar(2)) + N'/' + CAST(L.Nam AS nvarchar(4)), 2, DATEFROMPARTS(L.Nam, L.Thang, 1)
                    FROM dbo.HR_LUONGKHOAN_THANG L WHERE L.NhanSuId = NS.Id AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.MucTienCongKhoan, 0) > 0
                      AND L.Nam * 12 + L.Thang < @k AND dbo.fn_HR_LUONG_KhoaChiTra(L.Nam, L.Thang) = 1) q
                 ORDER BY q.UuTien, q.Ngay DESC) M
    WHERE ISNULL(NS.IsDeleted, 0) = 0
      AND LT.LoaiNhanVienId IN (3, 8)   -- [02/12] CTV / khoán tháng; THỜI VỤ (9) tự nhập hoặc import ở sheet Thời vụ — không tự phát sinh
      AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(NS.Id, @dau, @cuoi) DLV WHERE DLV.CoLam = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = NS.Id AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);
    SELECT @@ROWCOUNT AS SoDong;
END
GO

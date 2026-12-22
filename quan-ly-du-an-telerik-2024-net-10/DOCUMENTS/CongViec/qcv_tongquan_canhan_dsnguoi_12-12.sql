/* =====================================================================================================
   12/12/2026 khuya — Trang chủ › Tổng quan › tab con «Công việc» (Dashboard công việc › «Việc cá nhân»):
   chủ dự án «trong tab này sẽ lọc được từng cá nhân nhân viên có lương của toàn công ty và có tài khoản đăng nhập».
   sp_QCV_TongQuan_CaNhan_DsNguoi: danh sách người để chọn (CHỈ ĐỌC, không ghi dữ liệu).
     - Tài khoản còn dùng (chưa xoá, đang hoạt động) GẮN hồ sơ nhân sự (TAIKHOAN.NhanSuId).
     - Có lương: có trong HR_BANGLUONG_THANG / HR_LUONGKHOAN_THANG / HR_TRALUONG_THANG 3 kỳ gần nhất tới ngày xét
       (cùng quy tắc «Kết quả công việc» — sp_ThongKeKetQuaCongViec_nhanvien_11-12.sql); bỏ loại «Không lương» (6).
     - Còn làm tại ngày xét (fn_HR_NhanSu_LamTrongKy); ngày xét = cuối tháng chọn, tháng hiện tại thì hôm nay.
     - Danh sách loại trừ của ceo (QCV_THONGKE_LOAITRU): «Luôn ẩn» bỏ, «Luôn hiện» giữ.
     - Không bỏ Ban Giám đốc (người có lương vẫn chọn xem được).
   Quyền: BE chỉ gọi khi người xem là CEO / toàn quyền Quản lý dự án (QcvViTriDuyetController tongquan-canhan-ds).
   Chạy: DEV + PROD 12/12/2026 khuya (chủ dự án «Chạy PROD»), md5 C6AA89F3 khớp; PROD 28 người.
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CaNhan_DsNguoi
    @iThang date = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @dau date = DATEFROMPARTS(YEAR(ISNULL(@iThang, @homNay)), MONTH(ISNULL(@iThang, @homNay)), 1);
    DECLARE @ngayXet date = EOMONTH(@dau);
    IF @ngayXet > @homNay SET @ngayXet = @homNay;
    IF @ngayXet < @dau SET @ngayXet = @dau;
    DECLARE @kyXet int = YEAR(@ngayXet) * 12 + MONTH(@ngayXet);

    SELECT DISTINCT x.NhanSuId INTO #tra
    FROM (
        SELECT b.NhanSuId, b.Nam, b.Thang FROM dbo.HR_BANGLUONG_THANG b WHERE ISNULL(b.IsDeleted, 0) = 0
        UNION ALL SELECT k.NhanSuId, k.Nam, k.Thang FROM dbo.HR_LUONGKHOAN_THANG k WHERE ISNULL(k.IsDeleted, 0) = 0
        UNION ALL SELECT t.NhanSuId, t.Nam, t.Thang FROM dbo.HR_TRALUONG_THANG t WHERE ISNULL(t.IsDeleted, 0) = 0
    ) x
    WHERE x.NhanSuId IS NOT NULL AND x.Nam * 12 + x.Thang BETWEEN @kyXet - 3 AND @kyXet;

    SELECT t.UserName,
           COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), LTRIM(RTRIM(CONCAT(t.HoLot, ' ', t.Ten)))) HoTen,
           n.MaNhanSu, p.TenGoi PhongBan
    FROM dbo.TAIKHOAN t
    JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 0) = 1 AND ISNULL(t.UserName, '') <> ''
      AND NOT EXISTS (SELECT 1 FROM dbo.QCV_THONGKE_LOAITRU l WHERE l.IsDeleted = 0 AND l.Loai = 'AN' AND (l.TaiKhoanId = t.Id OR l.NhanSuId = n.Id))
      AND (
            EXISTS (SELECT 1 FROM dbo.QCV_THONGKE_LOAITRU l WHERE l.IsDeleted = 0 AND l.Loai = 'HIEN' AND (l.TaiKhoanId = t.Id OR l.NhanSuId = n.Id))
            OR (    ISNULL(n.LoaiNhanVienId, 0) <> 6
                AND EXISTS (SELECT 1 FROM #tra r WHERE r.NhanSuId = n.Id)
                AND ISNULL((SELECT l.CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @ngayXet, @ngayXet) l), 1) = 1)
          )
    ORDER BY p.TenGoi, HoTen;
END
GO

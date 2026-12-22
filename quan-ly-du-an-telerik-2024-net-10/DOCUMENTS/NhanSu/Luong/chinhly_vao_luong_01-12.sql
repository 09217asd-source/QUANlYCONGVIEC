/* 01/12/2026 — NỐI BẢNG LƯƠNG CHỈNH LÝ (khoán theo dự án) VÀO LƯƠNG THÁNG của nhân viên khoán/thời vụ (loại 9).
   Công thức chỉnh lý (sp_BANGLUONGCHINHLY_GetListPaging, giữ nguyên):
     tiền công ngày = giờ × (mức công ÷ 8)  hoặc  khối lượng × (mức công ÷ đơn vị)  (+ OT) + tiền thưởng thêm;
     mức công theo NHANSUCHINHLY_CONGVIEC (người × dự án × công việc, hiệu lực theo ngày áp dụng).
   sp_HR_LuongKhoan_TuChinhLy @iNam, @iThang: cộng tiền công chỉnh lý của tháng theo người (mọi nơi làm việc / dự án) →
     HR_LUONGKHOAN_THANG (ThanhTien = mức khoán tháng, GhiChu tách theo nơi làm việc). Chỉ người loại khoán (3, 8, 9) tại tháng;
     không đụng dòng đã khoá dữ liệu; Thực lãnh do sp_HR_LuongKhoan_TinhCongThuc tính (± tăng thêm − tạm ứng).
   Gọi trong CalculateAll (nút Tính lương + job đêm) trước sp_HR_LuongKhoan_TinhCongThuc. Chạy lại được. Giống nhau PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongKhoan_TuChinhLy
    @iNam INT, @iThang INT, @iNguoi NVARCHAR(256) = N'chinh-ly'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, @iThang, 1), @t BIGINT;
    DECLARE @cuoi DATE = EOMONTH(@dau);
    CREATE TABLE #CL (NhanSuId UNIQUEIDENTIFIER, MaNhanSu NVARCHAR(100), HoTen NVARCHAR(300), NoiLamViecId UNIQUEIDENTIFIER, MaNoiLamViec NVARCHAR(100),
                      TongGioCongThuong NVARCHAR(100), TongGioCongOT NVARCHAR(100), TongGioCong NVARCHAR(100), DonGiaTrungBinh NVARCHAR(100), /* dạng «giờ/khối lượng» */ ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100));
    INSERT #CL EXEC dbo.sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId = NULL, @iNoiLamViecId = NULL, @iThang = @dau, @iPageIndex = 0, @iRowsPerPage = 100000, @oTotalRow = @t OUTPUT;

    ;WITH T AS
    (
        SELECT c.NhanSuId, CAST(ROUND(SUM(ISNULL(c.ThanhTien, 0)), 0) AS DECIMAL(18,2)) AS Tong,
               STRING_AGG(CAST(ISNULL(n.TenGoi, c.MaNoiLamViec) + N': ' + FORMAT(ROUND(ISNULL(c.ThanhTien, 0), 0), N'#,##0') + N' (giờ/KL ' + ISNULL(c.TongGioCong, N'0') + N')' AS NVARCHAR(MAX)), N'; ') AS ChiTiet
        FROM #CL c LEFT JOIN dbo.DM_NOILAMVIECCHINHLY n ON n.Id = c.NoiLamViecId
        GROUP BY c.NhanSuId
        HAVING SUM(ISNULL(c.ThanhTien, 0)) > 0
    )
    SELECT T.*, LT.LoaiNhanVienId INTO #T
    FROM T CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(T.NhanSuId, @cuoi) LT
    WHERE ISNULL(LT.LoaiNhanVienId, 0) IN (3, 8, 9);

    UPDATE L SET L.MucTienCongKhoan = T.Tong, L.ThanhTien = T.Tong,
                 L.GhiChu = LEFT(N'Bảng lương chỉnh lý — ' + T.ChiTiet, 1000), L.NgaySua = GETDATE(), L.NguoiSua = @iNguoi
    FROM dbo.HR_LUONGKHOAN_THANG L JOIN #T T ON T.NhanSuId = L.NhanSuId
    WHERE L.Nam = @iNam AND L.Thang = @iThang AND ISNULL(L.IsDeleted, 0) = 0 AND ISNULL(L.IsKhoaDuLieu, 0) = 0
      AND (ISNULL(L.ThanhTien, 0) <> T.Tong OR ISNULL(L.GhiChu, N'') <> LEFT(N'Bảng lương chỉnh lý — ' + T.ChiTiet, 1000));

    INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao,
                                    LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
    SELECT NEWID(), T.NhanSuId, @iNam, @iThang, T.Tong, T.Tong, 0, T.Tong, LEFT(N'Bảng lương chỉnh lý — ' + T.ChiTiet, 1000), 0, 1, GETDATE(), @iNguoi,
           T.LoaiNhanVienId, 0, 0, 0, 0
    FROM #T T
    WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG X WHERE X.NhanSuId = T.NhanSuId AND X.Nam = @iNam AND X.Thang = @iThang AND ISNULL(X.IsDeleted, 0) = 0);

    SELECT COUNT(*) AS SoDong FROM #T;
END
GO

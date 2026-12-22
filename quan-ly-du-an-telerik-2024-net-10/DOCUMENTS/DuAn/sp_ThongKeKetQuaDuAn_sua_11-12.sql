/* =====================================================================================================
   Sửa tab «Kết quả dự án» (/ThongKeKetQuaCongViecDuan, tab «Kết quả» trong Quản lý dự án / Theo dõi dự án)
   11/12/2026 khuya — chủ dự án «Sửa A + B» (báo cáo DOCUMENTS/DuAn/RaSoat_ThongKeKetQuaCongViec_11-12.md mục 1).

   Lỗi: PROD báo 9829 «STRING_AGG vượt 8000 byte» với MỌI năm → tab luôn trắng. CTE DanhSachNguoi nối tên + giờ
   TỪNG VIỆC (không gộp theo người, không lọc theo năm) cho mọi dự án.

   Sửa (giữ nguyên cột đầu ra cho CORE MODELThongKeKetQuaCongViecDuAn, thêm SoLuongNhanVien):
   - Danh sách người GỘP THEO NGƯỜI (tên [tổng giờ], giờ giảm dần), NVARCHAR(MAX), cùng bộ lọc năm.
   - Chỉ VIỆC CẤP LÁ (việc chính có việc con không tính giờ — như KPI / Dashboard công việc), tránh đếm trùng cha + con.
   - (bản 1) Tháng theo ngày làm thực tế (ThucTeTuNgay) — bản 2 thay bằng ngày khai giờ (CHITIET.NgayHoanThanh); lọc năm theo CHÍNH ngày đó (trước lọc cả việc vắt năm nhưng xếp
     tháng theo ngày bắt đầu → việc 12/2025–01/2026 rơi vào «Tháng 12» của năm 2026).
   - Tên người lấy cả tài khoản đã khoá (trước để NULL → «Không có»). Việc chưa gắn dự án gom một dòng «(Chưa gắn dự án)».
   - @Nam = 0: mọi năm (giữ như cũ).

   Đã chạy bản 1: DEV + PROD 11/12/2026 khuya ✓ (md5 49D602E0). Bản 2 (12/12, giờ = giờ công khai từng ngày, khớp KPI): DEV + PROD 12/12 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD).
   Phục hồi bản 1: DOCUMENTS/DuAn/_saoluu_sp_DUAN_QUANLYCONGVIEC_ThongKeKetQuaDuAn_ban1_11-12.sql
   Phục hồi: DOCUMENTS/DuAn/_saoluu_sp_DUAN_QUANLYCONGVIEC_ThongKeKetQuaDuAn_truoc_11-12.sql (bản cũ DEV = PROD md5 0E75A792).
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_QUANLYCONGVIEC_ThongKeKetQuaDuAn]
    @Nam INT   -- Năm cần thống kê (0 = mọi năm)
AS
BEGIN
    SET NOCOUNT ON;

    -- Bản 2 (12/12): giờ = giờ công khai từng ngày (DUAN_QUANLYCONGVIEC_CHITIET.SoGioCong theo NgayHoanThanh) của việc CẤP LÁ — cùng nguồn KPI /
    --   Thống kê số giờ công / Kết quả công việc. Bản 1 cộng CẢ việc vào tháng BẮT ĐẦU việc → việc dài thiếu giờ các tháng sau
    --   (PROD 2026 dự án 26.pm.cbttkv: 8.699 h thay vì 13.560 h). Người = người khai (giờ người duyệt mặc định nhập hộ thuộc người thực hiện).
    DECLARE @tu date = CASE WHEN @Nam > 0 THEN DATEFROMPARTS(@Nam, 1, 1) ELSE '19000101' END;
    DECLARE @denEx date = CASE WHEN @Nam > 0 THEN DATEFROMPARTS(@Nam + 1, 1, 1) ELSE '99991231' END;
    CREATE TABLE #nh (TaiKhoanId uniqueidentifier PRIMARY KEY, QL uniqueidentifier);
    INSERT INTO #nh (TaiKhoanId, QL)
    SELECT x.Id, dbo.fn_QCV_NguoiDuyetMacDinh(x.Id) FROM (
        SELECT DISTINCT c.NguoiThucHienId Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.SoGioCong, 0) > 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND c.NguoiThucHienId IS NOT NULL) x;
    DELETE FROM #nh WHERE QL IS NULL OR QL = TaiKhoanId;

    SELECT  ISNULL(CV.DuAnId, '00000000-0000-0000-0000-000000000000') AS DuAnId,
            CASE WHEN nh.QL IS NOT NULL THEN CV.NguoiThucHienId ELSE e.Id END AS NguoiThucHienId,
            MONTH(d.NgayHoanThanh) AS Thang,
            CAST(d.SoGioCong AS FLOAT) AS Gio
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = d.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0 AND ISNULL(CV.IsActived, 0) = 1
    JOIN dbo.TAIKHOAN e ON e.UserName = d.NguoiTao AND ISNULL(e.IsDeleted, 0) = 0
    LEFT JOIN #nh nh ON nh.TaiKhoanId = CV.NguoiThucHienId AND nh.QL = e.Id
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.SoGioCong, 0) > 0
      AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC K2 WHERE K2.ParentId = CV.Id AND ISNULL(K2.IsDeleted, 0) = 0);

    -- Giờ theo dự án × người
    SELECT  v.DuAnId, v.NguoiThucHienId,
            LTRIM(RTRIM(CONCAT(TK.HoLot, ' ', TK.Ten))) AS TenNguoi,
            SUM(v.Gio) AS GioNguoi
    INTO #n
    FROM #v v
    LEFT JOIN dbo.TAIKHOAN TK ON TK.Id = v.NguoiThucHienId
    GROUP BY v.DuAnId, v.NguoiThucHienId, TK.HoLot, TK.Ten;

    ;WITH PivotData AS (
        SELECT  DuAnId,
                ISNULL([1], 0) AS Thang1,  ISNULL([2], 0) AS Thang2,  ISNULL([3], 0) AS Thang3,
                ISNULL([4], 0) AS Thang4,  ISNULL([5], 0) AS Thang5,  ISNULL([6], 0) AS Thang6,
                ISNULL([7], 0) AS Thang7,  ISNULL([8], 0) AS Thang8,  ISNULL([9], 0) AS Thang9,
                ISNULL([10], 0) AS Thang10, ISNULL([11], 0) AS Thang11, ISNULL([12], 0) AS Thang12
        FROM (SELECT DuAnId, Thang, Gio FROM #v) s
        PIVOT (SUM(Gio) FOR Thang IN ([1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12])) p
    ),
    NguoiMax AS (
        SELECT DuAnId, TenNguoi, GioNguoi,
               ROW_NUMBER() OVER (PARTITION BY DuAnId ORDER BY GioNguoi DESC) AS Hang
        FROM #n
    ),
    DanhSach AS (
        SELECT DuAnId,
               COUNT(*) AS SoLuongNhanVien,
               STRING_AGG(CAST(CONCAT(ISNULL(NULLIF(TenNguoi, ''), N'(không rõ)'), N' [', FORMAT(GioNguoi, '0.##'), N']') AS NVARCHAR(MAX)), N', ')
                   WITHIN GROUP (ORDER BY GioNguoi DESC) AS DanhsachNguoi
        FROM #n
        GROUP BY DuAnId
    )
    SELECT  P.DuAnId AS Id,
            ISNULL(DA.MaDuAn, N'') AS MaDuAn,
            ISNULL(DA.TenDuAn, N'(Chưa gắn dự án)') AS TenDuAn,
            P.Thang1, P.Thang2, P.Thang3, P.Thang4, P.Thang5, P.Thang6,
            P.Thang7, P.Thang8, P.Thang9, P.Thang10, P.Thang11, P.Thang12,
            P.Thang1 + P.Thang2 + P.Thang3 + P.Thang4 + P.Thang5 + P.Thang6
              + P.Thang7 + P.Thang8 + P.Thang9 + P.Thang10 + P.Thang11 + P.Thang12 AS TongSoGioNam,
            N.TenNguoi AS NguoiThucHien,
            N.GioNguoi AS TongGioNguoiMax,
            CAST(D.SoLuongNhanVien AS FLOAT) AS SoLuongNhanVien,
            D.DanhsachNguoi
    FROM PivotData P
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = P.DuAnId
    LEFT JOIN NguoiMax N ON N.DuAnId = P.DuAnId AND N.Hang = 1
    LEFT JOIN DanhSach D ON D.DuAnId = P.DuAnId
    ORDER BY TongSoGioNam DESC;
END;
GO

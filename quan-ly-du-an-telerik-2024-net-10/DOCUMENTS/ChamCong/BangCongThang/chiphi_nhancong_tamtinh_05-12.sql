/* 05/12/2026 — CHI PHÍ NHÂN CÔNG TẠM TÍNH (đợt 4 «Tổng hợp công · chi phí nhân công · lời lãi», DOCUMENTS/HeThong/THIETKE_TongHopCong_ChiPhiNhanCong_LaiLo_05-12.md)
   CHỈ ĐỌC — không ghi bảng nào. Không làm nguồn mới: lấy đúng kết quả sp_DUAN_PhanBoChiPhiNhanSu_Tinh (một nguồn chi phí nhân sự cho P&L / Lãi lỗ dự án):
     · NV công ty: HR_BANGLUONG_THANG (tổng thu nhập − tạm ứng dự án) + BH công ty 21,5%;
     · khoán / CTV / thời vụ: HR_LUONGKHOAN_THANG; chỉnh lý gắn thẳng dự án (bảng lương chỉnh lý);
     · phân bổ dự án theo giờ công việc; phần dư = BENCH; tạm ứng dự án (N) tách riêng (chi phí dự án, không phải lương).
   Thêm cho THÁNG ĐANG CHẠY: «đến hôm nay» = dự kiến cả tháng × (ngày làm việc T2–T6 đã qua ÷ ngày làm việc của tháng); chỉnh lý tính theo công đã chấm nên giữ nguyên.
   Trạng thái số: «Đã chi» (TrangThaiDuyet 3) / «Đã duyệt» (2) / «Tạm tính» (còn lại) theo bảng lương tháng của người đó.
   Đối chiếu ngày công thực tế từ bảng công tháng (HR_CONG_THANG, đợt 3) → cảnh báo.
   Quyền: ceo / admin / quyền Xem «Lương» (payrollcontroller) hoặc «Dashboard tài chính» — người khác không xem được chi phí từng người.
   Gọi qua sp_CL_CHAMNHANH lệnh 'bc-chiphi' (JSON {Thang:'yyyy-mm'}).
   Trạng thái: ĐÃ CHẠY DEV + PROD 05/12/2026 (md5 khớp; sao lưu SP cổng cũ: DOCUMENTS/ChamCong/ChamNhanh/_saoluu_sp_CL_CHAMNHANH_PROD_truoc_dot4_05-12.sql) (chạy tệp này TRƯỚC chamnhanh_thoivu_04-12.sql — lệnh bc-chiphi gọi SP này). Đã thử logic trên PROD bằng thủ tục tạm (#proc, không ghi). */
CREATE OR ALTER PROCEDURE dbo.sp_HR_ChiPhiNhanCong_Thang
    @Thang DATE,
    @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));
    DECLARE @Vt UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @u NOT IN (N'ceo', N'admin')
       AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsXem = 1 AND p.ControllerName IN ('payrollcontroller', 'dashboardtaichinhcontroller'))
        THROW 51390, N'Chi phí nhân công từng người chỉ dành cho ceo / người có quyền xem «Lương» hoặc «Dashboard tài chính».', 1;

    DECLARE @d1 DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @d2 DATE = EOMONTH(@d1);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @d1 > @HomNay THROW 51391, N'Tháng chưa tới.', 1;
    DECLARE @Nam INT = YEAR(@d1), @Th INT = MONTH(@d1);

    -- tiến độ tháng theo ngày làm việc T2–T6 (1900-01-01 là thứ Hai)
    DECLARE @NgayLV INT = 0, @NgayQua INT = 0;
    SELECT @NgayLV = COUNT(*), @NgayQua = SUM(CASE WHEN d <= @HomNay THEN 1 ELSE 0 END)
    FROM (SELECT TOP (DAY(@d2)) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @d1) d FROM sys.all_objects) x
    WHERE DATEDIFF(DAY, '19000101', d) % 7 < 5;
    DECLARE @TienDo DECIMAL(9, 4) = CASE WHEN @d2 < @HomNay OR @NgayLV = 0 THEN 1 ELSE CAST(@NgayQua AS DECIMAL(9, 4)) / @NgayLV END;

    -- kết quả phân bổ sống (nơi gọi tạo #pb → SP ghi thẳng, không INSERT…EXEC lồng)
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(1000),
                      Loai VARCHAR(20), SoGio FLOAT, TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0), TongChiPhiThang DECIMAL(18, 0),
                      DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @Th, @iGhi = 0;

    -- theo người: chi phí nhân công (không gồm tạm ứng dự án), phần vào dự án theo giờ đã ghi, phần gắn thẳng (chỉnh lý)
    SELECT p.NhanSuId, MAX(p.TaiKhoanId) TaiKhoanId, MAX(p.HoTen) HoTen,
           MAX(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.NguonChiPhi END) Nguon,
           SUM(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) CaThang,
           SUM(CASE WHEN p.NguonChiPhi = 'CHINHLY' THEN p.ChiPhiPhanBo ELSE 0 END) ChinhLy,
           SUM(CASE WHEN p.NguonChiPhi NOT IN ('TAMUNG_DA', 'CHINHLY') AND p.Loai = 'DUAN' THEN p.ChiPhiPhanBo ELSE 0 END) DuAnTheoGio,
           SUM(CASE WHEN p.NguonChiPhi NOT IN ('TAMUNG_DA', 'CHINHLY') AND p.Loai = 'NOIBO' THEN p.ChiPhiPhanBo ELSE 0 END) NoiBo,
           SUM(CASE WHEN p.NguonChiPhi = 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) TamUngDuAn,
           MAX(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.TongGioThang END) GioViec,
           MAX(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.GioChuan END) GioChuan,
           MAX(p.ChiPhiLuong) ChiPhiLuong, MAX(p.ChiPhiBHCongTy) ChiPhiBH
    INTO #ng
    FROM #pb p
    GROUP BY p.NhanSuId, CASE WHEN p.NhanSuId IS NULL THEN p.TaiKhoanId END;

    ALTER TABLE #ng ADD DenNay DECIMAL(18, 0), BenchDenNay DECIMAL(18, 0), TrangThai TINYINT, PhongBan NVARCHAR(300), DonVi NVARCHAR(300),
                        NgayCong DECIMAL(6, 2), CongChuan DECIMAL(6, 2), Vang INT, CanhBao NVARCHAR(400);
    UPDATE #ng SET DenNay = CASE WHEN Nguon = 'CHINHLY' THEN CaThang ELSE ChinhLy + ROUND((CaThang - ChinhLy) * @TienDo, 0) END;
    -- bench đến nay = phần chưa vào dự án / nội bộ (không âm)
    UPDATE #ng SET BenchDenNay = CASE WHEN DenNay - ChinhLy - DuAnTheoGio - NoiBo > 0 THEN DenNay - ChinhLy - DuAnTheoGio - NoiBo ELSE 0 END;
    UPDATE n SET TrangThai = ISNULL((SELECT MAX(b.TrangThaiDuyet) FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = @Nam AND b.Thang = @Th AND b.NhanSuId = n.NhanSuId AND b.TrangThaiDuyet IN (2, 3)), 0)
    FROM #ng n;
    UPDATE n SET PhongBan = (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId),
                 DonVi = (SELECT TOP 1 dv.TenGoi FROM dbo.DM_DONVI dv WHERE dv.Id = t.DonViId)
    FROM #ng n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId;
    UPDATE n SET NgayCong = c.NgayCong, CongChuan = c.CongChuan, Vang = c.Vang, PhongBan = ISNULL(n.PhongBan, c.PhongBan)
    FROM #ng n JOIN dbo.HR_CONG_THANG c ON c.Thang = @d1 AND (c.TaiKhoanId = n.TaiKhoanId OR c.NhanSuId = n.NhanSuId);
    -- cảnh báo để số liệu đúng
    UPDATE #ng SET CanhBao = NULLIF(CONCAT(
            CASE WHEN ISNULL(Nguon, 'KHONG_CO') = 'KHONG_CO' AND ISNULL(GioViec, 0) > 0 THEN N'Có giờ việc nhưng chưa có lương/khoán tháng · ' END,
            CASE WHEN Nguon = 'BANGLUONG' AND NgayCong IS NOT NULL AND NgayCong = 0 AND @NgayQua >= 3 THEN N'Có lương nhưng 0 ngày công chấm · ' END,
            CASE WHEN Nguon = 'BANGLUONG' AND ISNULL(GioViec, 0) < 0.5 * ISNULL(GioChuan, 0) * @TienDo AND @NgayQua >= 3 THEN N'Ghi giờ việc dưới 50% → chi phí rơi vào chờ việc (BENCH) · ' END,
            CASE WHEN Nguon = 'BANGLUONG' AND ISNULL(NgayCong, 0) > 0 AND ISNULL(GioViec, 0) > NgayCong * 8 * 1.2 THEN N'Giờ việc vượt ngày công chấm · ' END), N'');

    -- theo dự án (đến nay: giờ đã ghi là số thật; chỉnh lý theo công đã chấm)
    SELECT p.DuAnId, MAX(p.MaDuAn) MaDuAn, MAX(p.TenDuAn) TenDuAn,
           SUM(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) NhanCong,
           SUM(CASE WHEN p.NguonChiPhi = 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) TamUng,
           SUM(ISNULL(p.SoGio, 0)) SoGio, COUNT(DISTINCT ISNULL(p.NhanSuId, p.TaiKhoanId)) SoNguoi
    INTO #da
    FROM #pb p WHERE p.Loai = 'DUAN' AND p.DuAnId IS NOT NULL
    GROUP BY p.DuAnId;

    DECLARE @SoTamTinh INT = (SELECT COUNT(*) FROM #ng WHERE TrangThai < 2 AND CaThang > 0);
    SELECT (SELECT CONVERT(VARCHAR(7), @d1, 126) AS Thang, @NgayLV AS NgayLV, @NgayQua AS NgayQua, @TienDo AS TienDo,
                   CASE WHEN @SoTamTinh = 0 AND EXISTS (SELECT 1 FROM #ng WHERE CaThang > 0) THEN 1 ELSE 0 END AS DaChotHet, @SoTamTinh AS SoTamTinh,
                   (SELECT SUM(CaThang) FROM #ng) AS CaThang, (SELECT SUM(DenNay) FROM #ng) AS DenNay,
                   (SELECT SUM(ChinhLy + DuAnTheoGio) FROM #ng) AS VaoDuAn, (SELECT SUM(NoiBo) FROM #ng) AS NoiBo,
                   (SELECT SUM(BenchDenNay) FROM #ng) AS Bench, (SELECT SUM(TamUngDuAn) FROM #ng) AS TamUngDuAn,
                   JSON_QUERY(ISNULL((SELECT ISNULL(Nguon, 'KHONG_CO') AS Nguon, COUNT(*) AS SoNguoi, SUM(CaThang) AS CaThang, SUM(DenNay) AS DenNay FROM #ng GROUP BY ISNULL(Nguon, 'KHONG_CO') FOR JSON PATH), '[]')) AS TheoNguon,
                   JSON_QUERY(ISNULL((SELECT ISNULL(DonVi, N'(Chưa gán đơn vị)') AS DonVi, COUNT(*) AS SoNguoi, SUM(CaThang) AS CaThang, SUM(DenNay) AS DenNay, SUM(ChinhLy + DuAnTheoGio) AS VaoDuAn, SUM(BenchDenNay) AS Bench
                                      FROM #ng GROUP BY ISNULL(DonVi, N'(Chưa gán đơn vị)') ORDER BY SUM(DenNay) DESC FOR JSON PATH), '[]')) AS TheoDonVi,
                   JSON_QUERY(ISNULL((SELECT CAST(DuAnId AS VARCHAR(36)) AS DuAnId, MaDuAn, TenDuAn, NhanCong, TamUng, CAST(SoGio AS DECIMAL(10, 1)) AS SoGio, SoNguoi
                                      FROM #da ORDER BY NhanCong + TamUng DESC FOR JSON PATH), '[]')) AS DuAn,
                   JSON_QUERY(ISNULL((SELECT CAST(NhanSuId AS VARCHAR(36)) AS NsId, CAST(TaiKhoanId AS VARCHAR(36)) AS TkId, HoTen, PhongBan, DonVi, ISNULL(Nguon, 'KHONG_CO') AS Nguon, TrangThai,
                                             ChiPhiLuong, ChiPhiBH, CaThang, DenNay, ChinhLy + DuAnTheoGio AS VaoDuAn, NoiBo, BenchDenNay AS Bench, TamUngDuAn,
                                             CAST(GioViec AS DECIMAL(10, 1)) AS GioViec, CAST(GioChuan AS DECIMAL(10, 1)) AS GioChuan, NgayCong, CongChuan, Vang, CanhBao
                                      FROM #ng ORDER BY DenNay DESC FOR JSON PATH), '[]')) AS Nguoi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

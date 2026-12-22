/* ============================================================================
   Tổng quan Việc toàn công ty — hình mẫu 1.1.5 «Tổng quan – Toàn công ty (Ban Giám đốc)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   CHỈ ĐỌC; chỉ người toàn quyền dự án (@iToanCongTy = 1, BE truyền QuanLyDuAnController.HasFullProjectControl). Không tạo quyền mới.
   Phần dự án (tiến độ các dự án, vấn đề cần chỉ đạo, báo cáo Leader) dùng lại sp_QCV_TongQuan_QLDA; thủ tục này trả phần còn lại:
     1 đầu trang: SoNhanSu, SoPhongBan, TongViec, HoanThanh, QuaHan, GioKH, GioDat, GioTang, GioThieu, NgayLamKy
     2 hiệu quả theo phòng ban: PhongBanId, PhongBan, NS, GioKH, GioDat, GioThieu, GioTang (người không phòng ban → «Chưa gán phòng ban»)
     3 lợi nhuận & quỹ thưởng: ThucThu, ChiPhi, LoiNhuan (luỹ kế các dự án), QuyThuong (phương án chi thưởng mới nhất mỗi dự án), DaChia
     4 phân bổ quỹ thưởng theo phòng ban: PhongBan, SoTien (DUAN_CHITHUONG_NGUOI.SoTien theo phòng ban người nhận)
   Nhân sự = tài khoản còn hoạt động (IsActived ≠ 0, chưa xoá); giờ = DUAN_QUANLYCONGVIEC_CHITIET (không tính giờ bị từ chối);
   việc trong kỳ = còn mở bắt đầu trước cuối kỳ hoặc hoàn thành trong kỳ (như sp_QCV_TongQuan_Phong).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_CongTy;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CongTy
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    IF ISNULL(@iToanCongTy, 0) = 0 THROW 50491, N'Chỉ Ban Giám đốc / người toàn quyền dự án xem được tổng quan toàn công ty.', 1;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50492, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50493, N'Khoảng ngày tối đa 400 ngày.', 1;

    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay
                                                  FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.PhongBanId INTO #ns FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    SELECT ct.NguoiTao, SUM(CASE WHEN ISNULL(ct.IsOT, 0) = 0 THEN ct.SoGioCong ELSE 0 END) GioDat, SUM(CASE WHEN ISNULL(ct.IsOT, 0) = 1 THEN ct.SoGioCong ELSE 0 END) GioTang INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den
    GROUP BY ct.NguoiTao;
    SELECT n.Id, n.PhongBanId, @ngayLam * 8 GioKH, ISNULL(g.GioDat, 0) GioDat, ISNULL(g.GioTang, 0) GioTang INTO #hs FROM #ns n LEFT JOIN #g g ON g.NguoiTao = n.UserName;

    SELECT c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(CAST(c.DuKienTuNgay AS date), @tu) <= @den
      AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) BETWEEN @tu AND @den);

    /* 1. đầu trang */
    SELECT (SELECT COUNT(*) FROM #hs) SoNhanSu, (SELECT COUNT(DISTINCT PhongBanId) FROM #hs WHERE PhongBanId IS NOT NULL) SoPhongBan,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT SUM(GioKH) FROM #hs) GioKH, (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT SUM(GioTang) FROM #hs) GioTang,
           (SELECT SUM(CASE WHEN GioKH > GioDat THEN GioKH - GioDat ELSE 0 END) FROM #hs) GioThieu, @ngayLam NgayLamKy, @tu TuNgay, @den DenNgay;

    /* 2. hiệu quả theo phòng ban */
    SELECT CAST(h.PhongBanId AS varchar(36)) PhongBanId, ISNULL(p.TenGoi, N'Chưa gán phòng ban') PhongBan, COUNT(*) NS, SUM(h.GioKH) GioKH, SUM(h.GioDat) GioDat,
           SUM(CASE WHEN h.GioKH > h.GioDat THEN h.GioKH - h.GioDat ELSE 0 END) GioThieu, SUM(h.GioTang) GioTang
    FROM #hs h LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = h.PhongBanId
    GROUP BY h.PhongBanId, p.TenGoi
    ORDER BY CASE WHEN h.PhongBanId IS NULL THEN 1 ELSE 0 END, SUM(h.GioDat + h.GioTang) * 1.0 / NULLIF(SUM(h.GioKH), 0) DESC;

    /* 3. lợi nhuận & quỹ thưởng (luỹ kế các dự án chưa xoá) */
    SELECT d.Id INTO #da FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0;
    SELECT x.Id, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_DUAN_ThucThu(x.DuAnId) * x.TyLeA / 100.0) Quy INTO #ct
    FROM #da d CROSS APPLY (SELECT TOP 1 c.* FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.NgayTao DESC) x;
    DECLARE @thu decimal(18,0) = (SELECT SUM(dbo.fn_DUAN_ThucThu(Id)) FROM #da),
            @chi decimal(18,0) = (SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @den) f JOIN #da d ON d.Id = f.DuAnId WHERE ISNULL(f.TinhVao, 1) = 1 AND ISNULL(f.NghiTrung, 0) = 0);
    SELECT @thu ThucThu, @chi ChiPhi, ISNULL(@thu, 0) - ISNULL(@chi, 0) LoiNhuan, (SELECT SUM(Quy) FROM #ct) QuyThuong,
           (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0) DaChia;

    /* 4. phân bổ quỹ thưởng theo phòng ban người nhận */
    SELECT ISNULL(p.TenGoi, N'Chưa gán phòng ban') PhongBan, SUM(ISNULL(n.SoTien, 0)) SoTien
    FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId LEFT JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = a.PhongBanId
    WHERE ISNULL(n.IsDeleted, 0) = 0
    GROUP BY p.TenGoi HAVING SUM(ISNULL(n.SoTien, 0)) > 0 ORDER BY SUM(ISNULL(n.SoTien, 0)) DESC;
END
GO

/* 16/12/2026 — Công nợ · doanh thu nghiệm thu · liên danh (đặc tả «Cập nhật dự án 4 tab» II.4, IV.1.4)
   Sinh bằng sinh.py từ định nghĩa đang chạy; chỉ đổi cách TÍNH, không đổi bảng / dữ liệu.  DEV ✓ 16/12 · PROD: CHƯA chạy (xem README.md) */
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* Phần của công ty trong hợp đồng liên danh (0–1). Không phải liên danh / chưa khai phần công ty → 1 (như trước). */
CREATE OR ALTER FUNCTION dbo.fn_TC_TyLeCongTy (@DuAnId UNIQUEIDENTIFIER)
RETURNS FLOAT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGTIN_BOSUNG WHERE DuAnId = @DuAnId AND LaLienDanh = 1) RETURN 1;
    DECLARE @hd FLOAT = (SELECT NULLIF(GiaTriHD, 0) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId), @gt FLOAT, @tl FLOAT;
    SELECT @gt = SUM(GiaTri), @tl = SUM(TyLe) FROM dbo.DUAN_LIENDANH WHERE DuAnId = @DuAnId AND LaCongTy = 1 AND ISNULL(IsDeleted, 0) = 0;
    DECLARE @r FLOAT = CASE WHEN @gt > 0 AND @hd > 0 THEN @gt / @hd WHEN @tl > 0 THEN @tl / 100.0 ELSE 1 END;
    RETURN CASE WHEN @r > 1 THEN 1 ELSE @r END;
END
GO
/* Đợt đã thành công nợ chưa: đã nghiệm thu, hoặc đã xuất hoá đơn / gửi hồ sơ / đề nghị thanh toán. Đến ngày kế hoạch KHÔNG đủ. */
CREATE OR ALTER FUNCTION dbo.fn_TC_DotPhatSinhNo (@DotId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d WHERE d.Id = @DotId
                               AND (d.NgayNghiemThu IS NOT NULL OR d.NgayXuatHoaDon IS NOT NULL OR NULLIF(LTRIM(d.SoHoaDon), N'') IS NOT NULL OR d.DeNghiThanhToanId IS NOT NULL))
                  OR EXISTS (SELECT 1 FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = @DotId AND ISNULL(t.IsDeleted, 0) = 0 AND (t.NgayGuiHoSo IS NOT NULL OR t.NgayXuatHoaDon IS NOT NULL))
                THEN 1 ELSE 0 END;
END
GO
/* Doanh thu của một đợt (nguyên tệ, đã tính phần công ty nếu liên danh):
   - đợt lập ở «Giá trị hợp đồng» (có điều khoản hợp đồng): tạm ứng = 0; đợt thanh toán = giá trị NGHIỆM THU = hợp đồng × tỷ lệ đợt (không trừ thu hồi tạm ứng / giữ lại)
   - tạm ứng lập ở nơi khác: chỉ tính khi có ngày nghiệm thu · đợt khác: số tiền đợt như trước */
CREATE OR ALTER FUNCTION dbo.fn_TC_DotDoanhThu (@DotId UNIQUEIDENTIFIER)
RETURNS FLOAT
AS
BEGIN
    DECLARE @da UNIQUEIDENTIFIER, @st FLOAT;
    SELECT @da = d.DuAnId,
           @st = CASE WHEN d.LoaiDot = 1 AND (k.HopDongId IS NOT NULL OR d.NgayNghiemThu IS NULL) THEN 0
                      WHEN d.LoaiDot = 2 AND k.HopDongId IS NOT NULL AND d.SoDot BETWEEN 1 AND k.SoDot AND d.TyLePhanTram > 0 AND h.GiaTriHopDong > 0
                           THEN ROUND(h.GiaTriHopDong * d.TyLePhanTram / 100.0, 0)
                      ELSE ISNULL(d.SoTien, 0) END
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d
    LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
    LEFT JOIN dbo.DUAN_HOPDONG_DIEUKHOAN_HD k ON k.HopDongId = d.HopDongId
    WHERE d.Id = @DotId;
    IF ISNULL(@st, 0) = 0 RETURN 0;
    DECLARE @tl FLOAT = dbo.fn_TC_TyLeCongTy(@da);
    RETURN CASE WHEN @tl = 1 THEN @st ELSE ROUND(@st * @tl, 0) END;
END
GO
/* Dự án đã khai đợt tạm ứng / thanh toán → doanh thu chỉ theo nghiệm thu, không lấy tiền đã thu thay thế. */
CREATE OR ALTER FUNCTION dbo.fn_TC_DuAnTheoNghiemThu (@DuAnId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND LoaiDot IN (1, 2)) THEN 1 ELSE 0 END;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ---------- 5. Đợt 9: cơ sở quỹ ---------- */
-- doanh thu nghiệm thu (quy VND) — cùng định nghĩa «doanh thu ghi nhận» của sp_QLDA_TongQuan / sp_TC_VanHanh_TinhThang
CREATE OR ALTER FUNCTION dbo.fn_THUONG_DoanhThuNT (@DuAnId uniqueidentifier, @Tu date, @Den date)
RETURNS decimal(18,0)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(CAST(dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1) AS decimal(18,0)))
                   FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
                   WHERE d.DuAnId = @DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) IS NOT NULL
                     AND CAST(COALESCE(d.NgayNghiemThu, d.NgayThucTe) AS date) BETWEEN ISNULL(@Tu, '20000101') AND @Den), 0);
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* 03/12/2026 — Lãi/lỗ dự án + Điều hành tài chính đọc chi phí thực tế từ NGUỒN DÙNG CHUNG fn_DUAN_ChiPhiThucTe
   (DOCUMENTS/DuAn/chiphi_nguon_chung_03-12.sql) — cùng 1 dự án mọi màn ra cùng một số. Người dùng duyệt 03/12: chuyển + tính ghi nhận thực tế.
   Bản trước (DEV = PROD, md5 ad91f6e5 / 31194481): scratchpad _saoluu_*_0312.sql. */
/* ---------- 4. P&L dự án: thêm công tác phí (tạm ứng gắn dự án) ---------- */
/* ---------- 8. P&L THEO DU AN ----------
   Lai/Lo = Doanh thu nghiem thu - (Chi phi luong phan bo + Chi phi Server/License + Chi phi khac)
   Phan quyen tai tang truy van:
     @iMucXem 0 = chi gio cong ; 1 = + doanh thu & chi phi ngoai luong ; 2 = day du (luong, lai/lo, bien LN)
     @iChiDuAnDuocPhanCong=1 -> chi du an @iTaiKhoanId duoc phan cong / chu tri
   Thang chua co snapshot phan bo se tinh truc tiep (khong ghi). */
CREATE OR ALTER PROCEDURE sp_DUAN_LaiLo_GetList
    @iTuNgay DATE, @iDenNgay DATE,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem INT = 2
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(YEAR(@iTuNgay),MONTH(@iTuNgay),1), @d2 DATE = EOMONTH(@iDenNgay);

    /* du an duoc xem */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.GiaTriHD INTO #da
    FROM DUAN_QUANLYDUAN da
    WHERE da.IsDeleted=0 AND (@iDuAnId IS NULL OR da.Id=@iDuAnId)
      AND (@iChiDuAnDuocPhanCong=0 OR da.NguoiChuTriId=@iTaiKhoanId
           OR EXISTS(SELECT 1 FROM DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId=da.Id AND p.IsDeleted=0 AND p.NhanSuId=@iTaiKhoanId));

    /* chi phi luong phan bo: snapshot + tinh truc tiep thang thieu */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    DECLARE @m DATE = @d1, @y INT, @t INT;
    WHILE @m <= @d2
    BEGIN
        SELECT @y=YEAR(@m), @t=MONTH(@m);
        IF EXISTS(SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@y AND Thang=@t AND IsDeleted=0)
            INSERT #pb(Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,ChiPhiPhanBo)
            SELECT Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,ChiPhiPhanBo
            FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@y AND Thang=@t AND IsDeleted=0;
        ELSE
            EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam=@y, @iThang=@t, @iGhi=0;   -- 03/12: Tinh tự ghi vào #pb
        SET @m = DATEADD(MONTH,1,@m);
    END

    /* doanh thu nghiem thu (dot thanh toan co moc nghiem thu / thuc te), quy VND */
    SELECT d.DuAnId, SUM(dbo.fn_TC_DotDoanhThu(d.Id)*COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe,h.MaTienTe), COALESCE(d.NgayNghiemThu,d.NgayThucTe)),1)) DoanhThuNghiemThu
    INTO #dt
    FROM DUAN_QUANLYDUAN_DOTTHANHTOAN d
    LEFT JOIN DUAN_QUANLYDUAN_HOPDONG h ON h.Id=d.HopDongId
    WHERE d.IsDeleted=0 AND COALESCE(d.NgayNghiemThu,d.NgayThucTe) BETWEEN @d1 AND @d2
    GROUP BY d.DuAnId;

    SELECT DuAnId, SUM(ISNULL(TongThu,0)) ThucThu INTO #thu
    FROM TAICHINH_QUANLYTHU WHERE IsDeleted=0 AND COALESCE(NgayChungTu,NgayTao) BETWEEN @d1 AND DATEADD(DAY,1,@d2)
    GROUP BY DuAnId;

    /* chi phi Server/License dinh ky (phan bo deu theo thang) */
    SELECT c.DuAnId, SUM(
        CASE WHEN c.ChuKyThang=0 THEN CASE WHEN c.TuNgay BETWEEN @d1 AND @d2 THEN c.SoTienNguyenTe ELSE 0 END
             ELSE c.SoTienNguyenTe/c.ChuKyThang *
                  (DATEDIFF(MONTH, CASE WHEN c.TuNgay>@d1 THEN c.TuNgay ELSE @d1 END,
                                   CASE WHEN c.DenNgay IS NOT NULL AND c.DenNgay<@d2 THEN c.DenNgay ELSE @d2 END)+1)
        END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe,@d2), 1)) ChiPhiDinhKy
    INTO #dk
    FROM DUAN_CHIPHI_DINHKY c
    WHERE c.IsDeleted=0 AND c.IsActived=1 AND c.TuNgay<=@d2 AND (c.DenNgay IS NULL OR c.DenNgay>=@d1)
    GROUP BY c.DuAnId;

    /* 03/12/2026: chi phí thực tế từ NGUỒN DÙNG CHUNG fn_DUAN_ChiPhiThucTe (liên thông, chống trùng) — thay cho tự cộng bảng:
       chi phí khác = tự chi/CTV + chứng từ thời vụ (chưa nằm trong bảng lương thời vụ) + đề nghị TT đã duyệt (chưa có phiếu chi) + phiếu chi + ghi nhận thực tế + QLDA 360;
       công tác phí = tạm ứng công tác (quyết toán / tạm ứng). Định kỳ (#dk) và lương phân bổ (#pb) giữ nguyên. Bản cũ: scratchpad _saoluu_sp_DUAN_LaiLo_GetList_*_0312.sql */
    SELECT Nguon, DuAnId, SoTien INTO #cpc FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) WHERE TinhVao = 1 AND Nguon <> 'DINHKY' OPTION (MAXRECURSION 1000);
    SELECT DuAnId, SUM(SoTien) ChiPhiKhac INTO #ck FROM #cpc WHERE Nguon <> 'CONGTAC' GROUP BY DuAnId;
    SELECT DuAnId, SUM(SoTien) ChiPhiCongTac INTO #ct FROM #cpc WHERE Nguon = 'CONGTAC' GROUP BY DuAnId;

    SELECT DuAnId, SUM(SoGio) SoGio, SUM(ChiPhiPhanBo) ChiPhiLuong, COUNT(DISTINCT COALESCE(NhanSuId,TaiKhoanId)) SoNhanSu
    INTO #lb FROM #pb WHERE Loai='DUAN' GROUP BY DuAnId;

    /* 10/12/2026: giảm trừ truy thu cuối năm ĐÃ THU (fn_DUAN_TruyThuGiamTru — trừ vào thưởng / khấu trừ kỳ lương sau) theo tháng truy thu,
       chia theo tỷ lệ lương phân bổ của chính người đó tháng đó; số phân bổ đã khoá giữ nguyên, chỉ trừ khi cộng. Cùng số với Kế hoạch chi phí / Ghi nhận chi phí. */
    SELECT g.DuAnId, SUM(g.SoTien) GiamTru INTO #gt
    FROM dbo.fn_DUAN_TruyThuGiamTru() g JOIN #da d ON d.Id = g.DuAnId
    WHERE DATEFROMPARTS(g.Nam, g.Thang, 1) BETWEEN @d1 AND @d2 GROUP BY g.DuAnId;
    UPDATE lb SET ChiPhiLuong = ISNULL(lb.ChiPhiLuong, 0) - g.GiamTru FROM #lb lb JOIN #gt g ON g.DuAnId = lb.DuAnId;

    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.GiaTriHD,
           ISNULL(lb.SoGio,0) SoGioCong, ISNULL(lb.SoNhanSu,0) SoNhanSu,
           CASE WHEN @iMucXem>=1 THEN ISNULL(dt.DoanhThuNghiemThu,0) END DoanhThuNghiemThu,
           CASE WHEN @iMucXem>=1 THEN ISNULL(th.ThucThu,0) END ThucThu,
           CASE WHEN @iMucXem>=2 THEN ISNULL(lb.ChiPhiLuong,0) END ChiPhiLuong,
           CASE WHEN @iMucXem>=1 THEN ISNULL(dk.ChiPhiDinhKy,0) END ChiPhiServerLicense,
           CASE WHEN @iMucXem>=1 THEN ISNULL(ck.ChiPhiKhac,0) END ChiPhiKhac,
           CASE WHEN @iMucXem>=1 THEN ISNULL(ct.ChiPhiCongTac,0) END ChiPhiCongTac,
           CASE WHEN @iMucXem>=2 THEN ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0) END TongChiPhi,
           CASE WHEN @iMucXem>=2 THEN ISNULL(dt.DoanhThuNghiemThu,0)-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0)) END LaiLo,
           CASE WHEN @iMucXem>=2 AND ISNULL(dt.DoanhThuNghiemThu,0)<>0
                THEN ROUND(100.0*(dt.DoanhThuNghiemThu-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0)))/dt.DoanhThuNghiemThu,1) END BienLoiNhuan,
           CASE WHEN @iMucXem>=2 THEN gt.GiamTru END LuongGiamTru   -- 10/12: đã trừ trong ChiPhiLuong
    FROM #da da
    LEFT JOIN #lb lb ON lb.DuAnId=da.Id
    LEFT JOIN #dt dt ON dt.DuAnId=da.Id
    LEFT JOIN #thu th ON th.DuAnId=da.Id
    LEFT JOIN #dk dk ON dk.DuAnId=da.Id
    LEFT JOIN #ck ck ON ck.DuAnId=da.Id
    LEFT JOIN #ct ct ON ct.DuAnId=da.Id
    LEFT JOIN #gt gt ON gt.DuAnId=da.Id
    WHERE lb.DuAnId IS NOT NULL OR dt.DuAnId IS NOT NULL OR th.DuAnId IS NOT NULL OR dk.DuAnId IS NOT NULL OR ck.DuAnId IS NOT NULL OR ct.DuAnId IS NOT NULL
    ORDER BY ISNULL(lb.ChiPhiLuong,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0) DESC;

    /* result 2: chi tiet chi phi luong theo nguoi (chi muc 2 va chi khi loc 1 du an) */
    IF @iMucXem>=2 AND @iDuAnId IS NOT NULL
        SELECT p.Nam, p.Thang, p.NhanSuId, COALESCE(n.HoTen, m.HoTen) HoTen, p.SoGio, p.ChiPhiPhanBo
        FROM #pb p
        LEFT JOIN THONGTINNHANSU n ON n.Id=p.NhanSuId
        LEFT JOIN fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId=p.TaiKhoanId AND p.NhanSuId IS NULL
        WHERE p.Loai='DUAN' AND p.DuAnId=@iDuAnId
        ORDER BY p.Nam, p.Thang, p.ChiPhiPhanBo DESC;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* qlda_tongquan_bgd_11-12.sql — sp_QLDA_TongQuan: Ban Giám đốc (fn_QCV_LaBanGiamDoc, Cấu hình chung) mặc định thấy mọi dự án,
   «Dự án của tôi» = tất cả dự án (nút vẫn tô chọn). Người khác không đổi. CREATE OR ALTER, chạy lại được.
   Phục hồi: qlda_tongquan_truoc_bgd_11-12.sql (md5 7590C4B2, DEV = PROD).
   ĐÃ CHẠY: DEV ✓ + PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»; PROD hienltt/admin «Của tôi» = 200 = tất cả, người ngoài BGĐ không đổi) */
/* qlda_tongquan_xemtheo_11-12.sql — sp_QLDA_TongQuan thêm «Xem theo» (Dự án của tôi / Phòng / Toàn công ty), chủ dự án duyệt 11/12 khuya.
   Idempotent (CREATE OR ALTER). Bản trước: md5 679CFBDB… (DEV = PROD) — phục hồi bằng định nghĩa đó (sao lưu cùng thư mục: qlda_tongquan_truoc_xemtheo_11-12.sql).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (md5 4F92BE5B; không chọn Xem theo = kết quả như cũ)  ·  PROD chưa (chờ chủ dự án) */
/* ============================================================================
   QLDA › 01. Tổng quan — theo hình 19 «Mô tả smartbee» (11/12/2026), màn /DashBoardDuAn
   «Dashboard tiến độ, doanh thu, chi phí, dòng tiền và cảnh báo dự án». CHỈ ĐỌC.
   Nguồn dùng chung (cùng số với các màn khác):
     - Doanh thu ghi nhận = đợt thanh toán có ngày nghiệm thu / thực tế trong năm (như sp_DUAN_LaiLo_GetList), quy VND.
     - Chi phí thực tế = fn_DUAN_ChiPhiThucTe (TinhVao = 1). Thực chi = phần chi bằng tiền (bỏ GHINHAN / DINHKY / THUCHIEN ước tính).
     - Thực thu = phiếu thu + đợt đã thu chưa có phiếu (như fn_DUAN_ThucThu), trong năm.
     - Công nợ phải thu = doanh thu nghiệm thu luỹ kế − thực thu luỹ kế (không âm), dự án trong phạm vi.
   Trạng thái tiến độ (dự án đang thực hiện; đặc tả 2.1):
     Trễ hạn  = quá hạn dự án mà tiến độ < 100%.
     Sắp trễ  = tiến độ thấp hơn kế hoạch theo thời gian (≥ 10 điểm %) hoặc còn ≤ 14 ngày mà chưa xong.
     Đúng tiến độ = còn lại. Tiến độ % = báo cáo tiến độ Leader mới nhất, chưa có thì % nhập ở dự án.
   Phạm vi: @iToanBo = 1 (BE: toàn quyền dự án / Kế toán / ceo) thấy mọi dự án; còn lại = fn_DUAN_TrongPhamVi.
   Tiền: chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract), ngược lại NULL.
   11/12/2026 khuya — chủ dự án chọn «Thêm Xem theo 3 nút»: @iPhamVi = 'TOI' (dự án tôi chủ trì / quản lý chấm công còn hiệu lực — vai Leader)
     · 'PHONG' (dự án do tôi hoặc người tôi quản lý trực tiếp chủ trì — vai Trưởng phòng, cùng nguồn TAIKHOAN.NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY như
       «Việc phòng») · NULL / 'CONGTY' = như cũ (toàn bộ hoặc fn_DUAN_TrongPhamVi). Vai không có thì phạm vi đó bị bỏ qua (về như cũ).
     Tiền vẫn theo @iXemTien. Thêm result set cuối (8): CoToi / CoPhong / CoCongTy / Dang — để FE vẽ nút «Xem theo».
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (ceo 0,5 s; nhidh chỉ dự án mình, tiền NULL)  ·  PROD 11/12/2026 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_TongQuan;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_TongQuan
    @iUserName varchar(256), @iNam int = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iTrangThai varchar(10) = NULL, @iPhongBanId uniqueidentifier = NULL,
    @iPhamVi varchar(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @nam int = ISNULL(@iNam, YEAR(@nay));
    IF @nam < 2000 OR @nam > 2100 THROW 50601, N'Năm không hợp lệ.', 1;
    DECLARE @tu date = DATEFROMPARTS(@nam, 1, 1), @den date = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @tuT date = DATEFROMPARTS(@nam - 1, 1, 1), @denT date = DATEFROMPARTS(@nam - 1, 12, 31);
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    /* 11/12/2026 khuya chủ dự án «quyền thuộc Ban Giám đốc: mặc định thấy được tất cả dự án, của tôi là tất cả».
       Ban Giám đốc = dbo.fn_QCV_LaBanGiamDoc (danh sách ở Cấu hình chung, dùng chung với Tổng quan Quản lý việc). Tiền vẫn theo @iXemTien. */
    DECLARE @bgd bit = CASE WHEN dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 THEN 1 ELSE 0 END;
    IF @bgd = 1 SET @iToanBo = 1;

    /* «Xem theo» (11/12 khuya): vai Leader / Trưởng phòng từ dữ liệu sẵn có */
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    DECLARE @nv TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
        UNION SELECT x.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE x.NguoiQuanLyId = @me AND ISNULL(x.IsDeleted, 0) = 0 AND x.TaiKhoanId IS NOT NULL;
    DECLARE @daToi TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @daToi SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0
        AND (d.NguoiChuTriId = @me OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                                                    AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @nay)));
    DECLARE @coToi bit = CASE WHEN EXISTS (SELECT 1 FROM @daToi) THEN 1 ELSE 0 END, @coPhong bit = CASE WHEN EXISTS (SELECT 1 FROM @nv) THEN 1 ELSE 0 END;
    SET @iPhamVi = UPPER(NULLIF(LTRIM(RTRIM(@iPhamVi)), ''));
    DECLARE @pvGoc varchar(20) = @iPhamVi;
    IF @bgd = 1 SET @coToi = 1;
    IF @bgd = 1 AND @iPhamVi = 'TOI' SET @iPhamVi = NULL;   -- Ban Giám đốc: «Dự án của tôi» = tất cả dự án
    IF NOT ((@iPhamVi = 'TOI' AND @coToi = 1) OR (@iPhamVi = 'PHONG' AND @coPhong = 1)) SET @iPhamVi = NULL;

    /* dự án trong phạm vi + lọc loại / phòng ban (phòng ban của người chủ trì) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD,
           CAST(ISNULL(d.TongDuToan, 0) AS decimal(18, 0)) TongDuToan, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau, d.NgayTao) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(d.BaoHanh_DenNgay AS date) HetBaoHanh,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (   (@iPhamVi IS NULL AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1))
           OR (@iPhamVi = 'TOI' AND d.Id IN (SELECT Id FROM @daToi))
           OR (@iPhamVi = 'PHONG' AND (d.NguoiChuTriId = @me OR d.NguoiChuTriId IN (SELECT Id FROM @nv))))
      AND (@iLoaiDuAnId IS NULL OR d.LoaiDuAnId = @iLoaiDuAnId)
      AND (@iPhongBanId IS NULL OR ct.PhongBanId = @iPhongBanId);

    /* tiến độ % + trạng thái (dự án chưa đóng, đã bắt đầu đến hết năm chọn) */
    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL
                     WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #th
    FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b
    WHERE a.DaDong = 0 AND (a.BatDau IS NULL OR a.BatDau <= @den);
    ALTER TABLE #th ADD TrangThai varchar(10);
    UPDATE #th SET TrangThai = CASE
        WHEN BaoTri = 1 THEN 'DUNG'
        WHEN TienDo < 100 AND KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
        WHEN TienDo < 100 AND ((KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay))) THEN 'SAP'
        ELSE 'DUNG' END;
    IF @iTrangThai IN ('DUNG', 'SAP', 'TRE')
    BEGIN
        DELETE #th WHERE TrangThai <> @iTrangThai;
        DELETE a FROM #da a WHERE NOT EXISTS (SELECT 1 FROM #th t WHERE t.Id = a.Id);
    END

    /* tiền (chỉ khi được xem) */
    CREATE TABLE #dt (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0));
    CREATE TABLE #cp (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0), TienMat bit);
    CREATE TABLE #thu (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #dt
        SELECT d.DuAnId, CAST(COALESCE(d.NgayNghiemThu, d.NgayThucTe) AS date),
               dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d JOIN #da a ON a.Id = d.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) IS NOT NULL AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) <= @den;

        INSERT #cp
        SELECT f.DuAnId, CAST(f.Ngay AS date), f.SoTien, CAST(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE 1 END AS bit)
        FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @den) f JOIN #da a ON a.Id = f.DuAnId
        WHERE ISNULL(f.TinhVao, 1) = 1;

        INSERT #thu
        SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS date), ISNULL(t.TongThu, 0)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da a ON a.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS date) <= @den
        UNION ALL
        SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayDuKien) AS date), ISNULL(x.SoTien, 0)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da a ON a.Id = x.DuAnId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) <= @den
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU');
    END

    /* 1. đầu trang: 6 thẻ + dòng tiền */
    DECLARE @dtN decimal(18, 0) = (SELECT SUM(SoTien) FROM #dt WHERE Ngay >= @tu),
            @cpN decimal(18, 0) = (SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu),
            @thuN decimal(18, 0) = (SELECT SUM(SoTien) FROM #thu WHERE Ngay >= @tu),
            @chiN decimal(18, 0) = (SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu AND TienMat = 1);
    SELECT
        (SELECT COUNT(*) FROM #da a WHERE (a.BatDau IS NULL OR a.BatDau <= @den) AND (a.DaDong = 0 OR a.KetThuc >= @tu)) TongDuAn,   -- còn mở, hoặc đã đóng mà kết thúc trong năm
        (SELECT COUNT(*) FROM #da a WHERE a.BatDau <= @denT AND (a.KetThuc IS NULL OR a.KetThuc >= @tuT)) TongDuAnNamTruoc,
        (SELECT COUNT(*) FROM #th) DangThucHien,
        @iXemTien XemTien, @nam Nam,
        CASE WHEN @iXemTien = 1 THEN (SELECT SUM(GiaTriHD) FROM #da a WHERE (a.BatDau IS NULL OR a.BatDau <= @den) AND (a.DaDong = 0 OR a.KetThuc >= @tu)) END GiaTriHD,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@dtN, 0) END DoanhThu,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@cpN, 0) END ChiPhi,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@dtN, 0) - ISNULL(@cpN, 0) END LoiNhuan,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@thuN, 0) END ThucThu,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@chiN, 0) END ThucChi,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@thuN, 0) - ISNULL(@chiN, 0) END DongTienRong,
        CASE WHEN @iXemTien = 1 THEN (SELECT SUM(CASE WHEN n > 0 THEN n ELSE 0 END) FROM (
            SELECT ISNULL((SELECT SUM(SoTien) FROM #dt x WHERE x.DuAnId = a.Id), 0) - ISNULL((SELECT SUM(SoTien) FROM #thu y WHERE y.DuAnId = a.Id), 0) n FROM #da a) z) END CongNo;

    /* 2. tiến độ các dự án đang thực hiện */
    SELECT SUM(CASE WHEN TrangThai = 'DUNG' THEN 1 ELSE 0 END) Dung, SUM(CASE WHEN TrangThai = 'SAP' THEN 1 ELSE 0 END) Sap,
           SUM(CASE WHEN TrangThai = 'TRE' THEN 1 ELSE 0 END) Tre, COUNT(*) Tong
    FROM #th;

    /* 3. doanh thu – chi phí theo tháng (năm chọn) */
    SELECT m.Thang,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #dt WHERE Ngay >= @tu AND MONTH(Ngay) = m.Thang), 0) END DoanhThu,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu AND MONTH(Ngay) = m.Thang), 0) END ChiPhi
    FROM (VALUES (1), (2), (3), (4), (5), (6), (7), (8), (9), (10), (11), (12)) m(Thang)
    ORDER BY m.Thang;

    /* 4. dự án trọng điểm: đang thực hiện, giá trị HĐ lớn nhất (không xem tiền: hạn gần nhất) */
    SELECT TOP 5 CAST(t.Id AS varchar(36)) Id, t.MaDuAn, t.TenDuAn,
           CASE WHEN @iXemTien = 1 THEN t.GiaTriHD END GiaTriHD,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #dt x WHERE x.DuAnId = t.Id), 0) END DoanhThu,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp x WHERE x.DuAnId = t.Id), 0) END ChiPhi,
           t.TienDo, t.KeHoach, t.KetThuc Han, t.TrangThai
    FROM #th t
    ORDER BY CASE WHEN @iXemTien = 1 THEN t.GiaTriHD ELSE 0 END DESC, CASE WHEN t.TrangThai = 'TRE' THEN 0 WHEN t.TrangThai = 'SAP' THEN 1 ELSE 2 END, t.KetThuc;

    /* 5. cảnh báo & việc cần xử lý */
    SELECT x.Ma, x.Ten, x.So, x.Url, x.MucDo FROM (
        SELECT 1 Tt, 'TRE' Ma, N'Dự án trễ hạn' Ten, (SELECT COUNT(*) FROM #th WHERE TrangThai = 'TRE') So, N'/QuanLyDuAn_QuaHan/Index' Url, 'do' MucDo
        UNION ALL SELECT 2, 'SAPHAN', N'Dự án sắp đến hạn', (SELECT COUNT(*) FROM #th WHERE TienDo < 100 AND KetThuc BETWEEN @nay AND DATEADD(DAY, 30, @nay)), N'/TienDoDuAn/Index', 'cam'
        UNION ALL SELECT 3, 'VUOTCP', N'Chi phí vượt kế hoạch',
            CASE WHEN @iXemTien = 1 THEN (SELECT COUNT(*) FROM #da a CROSS APPLY (SELECT ISNULL(NULLIF((SELECT SUM(ISNULL(k.ThanhTien, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU k WHERE k.DuAnId = a.Id), 0), a.TongDuToan) KH) kh
                WHERE kh.KH > 0 AND ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = a.Id), 0) > kh.KH) END, N'/ChiPhiDuAn/IndexNew', 'do'
        UNION ALL SELECT 4, 'DENHANTT', N'Hợp đồng đến hạn thanh toán',
            CASE WHEN @iXemTien = 1 THEN (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t JOIN #da a ON a.Id = t.DuAnId
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.DaThanhToan, 0) = 0 AND t.NgayThucTe IS NULL AND t.NgayDuKien IS NOT NULL AND CAST(t.NgayDuKien AS date) <= DATEADD(DAY, 7, @nay)) END,
            N'/QuanLyDuAn/QuanLyHopDong', 'cam'
        UNION ALL SELECT 5, 'BAOHANH', N'Dự án sắp hết bảo hành',
            (SELECT COUNT(*) FROM #da a WHERE ISNULL(a.HetBaoHanh, (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = a.Id AND ISNULL(h.IsDeleted, 0) = 0))
                BETWEEN @nay AND DATEADD(DAY, 30, @nay)), N'/QuanLyDuAn/Index', 'xanh'
        UNION ALL SELECT 6, 'COHOI', N'Cơ hội lớn chưa ký hợp đồng',
            (SELECT COUNT(*) FROM dbo.KH_COHOI c LEFT JOIN dbo.SYS_GIAIDOANCOHOI g ON g.Id = c.GiaiDoanId
             WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NULL AND c.NgayDong IS NULL AND ISNULL(g.KetQua, 0) = 0
               AND ((@iToanBo = 1 AND @iPhamVi IS NULL) OR c.NguoiPhuTrachId = @me OR (@iPhamVi = 'PHONG' AND c.NguoiPhuTrachId IN (SELECT Id FROM @nv)))
               AND ISNULL(c.GiaTriDuKien, 0) >= 1000000000), N'/QuanLyDuAn/CoHoi', 'xanh'
    ) x
    ORDER BY x.Tt;

    /* 6–7. lựa chọn bộ lọc */
    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_LOAIDUAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;

    /* 8. «Xem theo» (11/12 khuya) */
    SELECT @coToi CoToi, @coPhong CoPhong, CAST(@iToanBo AS bit) CoCongTy, CASE WHEN @bgd = 1 AND UPPER(LTRIM(RTRIM(@pvGoc))) = 'TOI' THEN 'TOI' ELSE ISNULL(@iPhamVi, CASE WHEN @iToanBo = 1 THEN 'CONGTY' ELSE 'CUATOI' END) END Dang;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* qlda_dadong_14-12: dự án đã kết thúc (DaDong) không xếp «Chưa có HĐ» → NGHIEMTHU (hoặc BAOHANH nếu còn hạn bảo hành). Phục hồi: _truoc_dadong_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_noibo_14-12: dự án Kế toán đánh dấu nội bộ (DUAN_QUANTRI_CO.LaNoiBo) → DAUTU. Phục hồi: _truoc_noibo_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* ============================================================================
   QLDA › 02. Thông tin dự án — danh sách theo hình 20 «Mô tả smartbee» (11/12/2026), đầu màn /QuanLyDuAn/Index. CHỈ ĐỌC.
   Mỗi dòng 1 dự án trong phạm vi + khoảng ngày (dự án giao với [@tu, @den], hoặc còn mở): mã, số HĐ, tên, CĐT, giá trị HĐ,
   thời gian, tiến độ + trạng thái (Đúng / Sắp trễ / Trễ — cùng quy tắc sp_QLDA_TongQuan), doanh thu / chi phí / LN / thực thu / thực chi.
   Giai đoạn (dữ liệu GiaiDoanDuAnId chưa dùng → suy từ dữ liệu sẵn có):
     DAUTU   Đầu tư – Phát triển = dự án nội bộ (không có chủ đầu tư)
     CHUAHD  Chưa có HĐ          = giá trị HĐ = 0 và chưa có hợp đồng
     BAOHANH Bảo hành – Duy trì  = đã nghiệm thu / kết thúc mà còn hạn bảo hành, hoặc hợp đồng thuê bao (ChuKyThueBaoThang > 0)
     NGHIEMTHU Đã nghiệm thu     = có ngày nghiệm thu hoặc trạng thái Kết thúc
     DANGTH  Đang thực hiện      = còn lại
   Tiền chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract). Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi.
   Bản 2 (11/12): phòng ban phụ trách ưu tiên DUAN_QUANLYDUAN_THONGTINTHEM (chạy SAU qlda_thongtinthem_11-12.sql).
   ĐÃ CHẠY: bản 1 DEV + PROD 11/12 (md5 2313D899)  ·  bản 2: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_DanhSach;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_DanhSach
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iTuKhoa nvarchar(200) = NULL, @iPhongBanId uniqueidentifier = NULL, @iNguoiPhuTrachId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, COALESCE(tt.PhongBanId, ct.PhongBanId) PhongBanId,
           LTRIM(ISNULL(ct.HoLot, '') + ' ' + ISNULL(ct.Ten, '')) NguoiPhuTrach,
           COALESCE(NULLIF(c.TenToChuc, N''), NULLIF(c.TenDayDu, N''), NULLIF(d.ChuDauTu, N'')) ChuDauTu,
           (SELECT TOP 1 NULLIF(h.SoHopDong, N'') FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayKy DESC) SoHopDong,
           CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) = 6 OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 7 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(d.HoanThanh_NgayNghiemThu AS date) NgayNghiemThu,
           COALESCE(CAST(d.BaoHanh_DenNgay AS date), (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0)) HetBaoHanh,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit) CoHD,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.ChuKyThueBaoThang, 0) > 0) THEN 1 ELSE 0 END AS bit) ThueBao,
           CAST(CASE WHEN (d.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(d.ChuDauTu)), N'') IS NULL)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO qn /* 14/12 cờ nội bộ Kế toán */ WHERE qn.DuAnId = d.Id AND ISNULL(qn.LaNoiBo, 0) = 1) THEN 1 ELSE 0 END AS bit) NoiBo,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id = d.ChuDauTuId
    LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM tt ON tt.DuAnId = d.Id   -- bản 2: phòng ban phụ trách khai ở «Thêm dự án mới»
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iPhongBanId IS NULL OR COALESCE(tt.PhongBanId, ct.PhongBanId) = @iPhongBanId)
      AND (@iNguoiPhuTrachId IS NULL OR d.NguoiChuTriId = @iNguoiPhuTrachId)
      AND (@k IS NULL OR d.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.ChuDauTu LIKE @k COLLATE Latin1_General_CI_AI
           OR c.TenToChuc LIKE @k COLLATE Latin1_General_CI_AI
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND h.SoHopDong LIKE @k COLLATE Latin1_General_CI_AI));
    /* khoảng ngày: giao [@tu,@den] hoặc còn mở đã bắt đầu trước @den */
    DELETE #da WHERE NOT ((BatDau IS NULL OR BatDau <= @den) AND (DaDong = 0 OR KetThuc IS NULL OR KetThuc >= @tu));

    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #r FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b;
    ALTER TABLE #r ADD TrangThai varchar(10), GiaiDoan varchar(10);
    UPDATE #r SET
        TrangThai = CASE WHEN DaDong = 1 OR TienDo >= 100 THEN 'XONG'
                         WHEN BaoTri = 1 THEN 'DUNG'
                         WHEN KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
                         WHEN (KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay)) THEN 'SAP'
                         ELSE 'DUNG' END,
        GiaiDoan = CASE WHEN BaoTri = 1 THEN 'BAOHANH'
                        WHEN NoiBo = 1 THEN 'DAUTU'
                        WHEN DaDong = 1 THEN CASE WHEN HetBaoHanh >= @nay THEN 'BAOHANH' ELSE 'NGHIEMTHU' END   -- 14/12 đã kết thúc / ngừng: không còn «Chưa có HĐ»
                        WHEN GiaTriHD = 0 AND CoHD = 0 THEN 'CHUAHD'
                        WHEN ThueBao = 1 OR ((NgayNghiemThu IS NOT NULL OR DaDong = 1) AND HetBaoHanh >= @nay) THEN 'BAOHANH'
                        WHEN NgayNghiemThu IS NOT NULL OR DaDong = 1 THEN 'NGHIEMTHU'
                        ELSE 'DANGTH' END;

    CREATE TABLE #t (DuAnId uniqueidentifier PRIMARY KEY, DoanhThu decimal(18, 0), ChiPhi decimal(18, 0), ThucThu decimal(18, 0), ThucChi decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #t (DuAnId) SELECT Id FROM #r;
        UPDATE t SET DoanhThu = x.S FROM #t t CROSS APPLY (SELECT SUM(dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) S
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den) x;
        UPDATE t SET ChiPhi = x.S, ThucChi = x.M FROM #t t JOIN (SELECT f.DuAnId, SUM(f.SoTien) S, SUM(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE f.SoTien END) M
            FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE ISNULL(f.TinhVao, 1) = 1 GROUP BY f.DuAnId) x ON x.DuAnId = t.DuAnId;
        UPDATE t SET ThucThu = ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = t.DuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                         AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN @tu AND @den), 0)
                         + ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = t.DuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                   AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) BETWEEN @tu AND @den
                                   AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU')), 0)
        FROM #t t;
    END

    SELECT CAST(r.Id AS varchar(36)) Id, r.MaDuAn, r.TenDuAn, r.SoHopDong, r.ChuDauTu, r.NguoiPhuTrach, CAST(r.NguoiChuTriId AS varchar(36)) NguoiChuTriId,
           CASE WHEN @iXemTien = 1 THEN r.GiaTriHD END GiaTriHD, r.BatDau, r.KetThuc, r.TienDo, r.KeHoach, r.TrangThai, r.GiaiDoan,
           ISNULL(t.DoanhThu, CASE WHEN @iXemTien = 1 THEN 0 END) DoanhThu, ISNULL(t.ChiPhi, CASE WHEN @iXemTien = 1 THEN 0 END) ChiPhi,
           ISNULL(t.ThucThu, CASE WHEN @iXemTien = 1 THEN 0 END) ThucThu, ISNULL(t.ThucChi, CASE WHEN @iXemTien = 1 THEN 0 END) ThucChi,
           @iXemTien XemTien
    FROM #r r LEFT JOIN #t t ON t.DuAnId = r.Id
    ORDER BY CASE r.TrangThai WHEN 'TRE' THEN 0 WHEN 'SAP' THEN 1 WHEN 'DUNG' THEN 2 ELSE 3 END, r.KetThuc, r.MaDuAn;

    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT DISTINCT CAST(t.Id AS varchar(36)) Id, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) Ten
    FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
    ORDER BY Ten;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ============================================================================
   sp_QLDA_BaoCaoThongKe bản 2 — 13/12/2026 «Báo cáo tổng hợp» (Thống kê - Báo cáo): lệnh 'tonghop' thêm tập kết quả 3 «Văn bản đến hạn»
   (văn bản dự án có lượt luân chuyển chưa xử lý; hạn = ngày chuyển + Nhắc bổ sung › Văn bản sau … ngày; quá hạn / đến hạn trong 7 ngày).
   Sinh từ định nghĩa sống PROD (md5 F936DDEA… = DEV) + chèn khối 3; mọi phần khác giữ nguyên. Chỉ đọc. FE đọc Data[2] (sb-baocao-tonghop.js).
   ĐÃ CHẠY: DEV + PROD 13/12 ✓ (chủ dự án «Chạy PROD»; bản trước md5 F936DDEA… hai bên)
   PHỤC HỒI: _saoluu_sp_QLDA_BaoCaoThongKe_truoc_13-12.sql (bản trước, md5 F936DDEA8029CC8A6D3B43F12BB8F5F8)
   ============================================================================ */
/* ============================================================================
   QLDA › 05. Báo cáo & Thống kê — hình 26 (bổ sung) · 27 · 29 «Mô tả smartbee» (11/12/2026). CHỈ ĐỌC, không tạo bảng.
   @iLenh:
     'tonghop'  bổ sung tab Tổng hợp chung: số tệp hồ sơ / hồ sơ chưa hoàn thiện / hồ sơ sắp hết hạn theo dự án + mốc công việc 30 ngày tới
     'baocao'   danh sách báo cáo tiến độ (DUAN_BAOCAO_TIENDO) mọi dự án trong phạm vi + danh sách dự án để lọc / tạo báo cáo
     'thongke'  một dự án: tiến độ KH vs TT theo tháng, phân loại hồ sơ, chi phí / thu theo tháng, bảng chỉ tiêu KH / TT
   Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi. Tiền chỉ khi @iXemTien (BE: CanViewProjectContract). ceo = toàn bộ.
   Nội dung báo cáo: @iXemBaoCao (BE: toàn bộ dự án hoặc quyền Xem «Tiến độ dự án»); không có → chỉ báo cáo của dự án mình chủ trì / mình lập.
   Báo cáo nháp (TrangThai 0) chỉ người lập thấy — như sp_DUAN_BaoCaoTienDo.
   Tệp hồ sơ: vw_HT_HOSO_TEP theo DuAnId, BỎ tệp cá nhân (CCCD, lương).
   ĐÃ CHẠY: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_BaoCaoThongKe;
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QLDA_BaoCaoThongKe
    @iUserName varchar(256), @iLenh varchar(20) = 'tonghop', @iToanBo bit = 0, @iXemTien bit = 0, @iXemBaoCao bit = 0,
    @iDuAnId uniqueidentifier = NULL, @iTuNgay date = NULL, @iDenNgay date = NULL,
    @iLoai varchar(20) = NULL, @iTrangThai varchar(10) = NULL, @iTuKhoa nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1, @iXemBaoCao = 1;
    IF @iToanBo = 1 SET @iXemBaoCao = 1;
    SET @iLenh = LOWER(ISNULL(@iLenh, 'tonghop'));
    DECLARE @toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    /* dự án trong phạm vi */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iDuAnId IS NULL OR d.Id = @iDuAnId);
    CREATE UNIQUE CLUSTERED INDEX ix ON #pv (Id);

    /* tệp hồ sơ của dự án, gom nhóm hiển thị (bỏ tệp cá nhân) */
    IF @iLenh IN ('tonghop', 'thongke')
        SELECT t.DuAnId,
               CASE WHEN t.Nguon IN ('VIEC', 'LOI', 'HOSO', 'YEUCAU') THEN N'Kỹ thuật – công việc'
                    WHEN t.Nguon IN ('DNTT', 'DNTTCT', 'TTTU', 'TTTUCT', 'TAMUNG', 'CHUNGTU', 'CHI', 'THU', 'CPCAY', 'CPTUCHI') THEN N'Tài chính – thanh toán'
                    WHEN t.Nguon = 'VANBAN' THEN N'Văn bản – pháp lý'
                    WHEN t.Nguon = 'CHAMCONG' THEN N'Chấm công hiện trường'
                    ELSE N'Khác' END Nhom
        INTO #tep FROM dbo.vw_HT_HOSO_TEP t JOIN #pv p ON p.Id = t.DuAnId
        WHERE ISNULL(t.Nguon, '') NOT IN ('CCCD', 'LUONGCT', 'KTLUONG');

    IF @iLenh = 'tonghop'
    BEGIN
        /* 1. số liệu hồ sơ theo dự án */
        SELECT CAST(p.Id AS varchar(36)) DuAnId,
               (SELECT COUNT(*) FROM #tep t WHERE t.DuAnId = p.Id) SoTep,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_THEODOI h WHERE h.DuAnId = p.Id AND ISNULL(h.TrangThai, '') NOT IN ('HT')) HoSoChuaHT,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_THEODOI h WHERE h.DuAnId = p.Id AND ISNULL(h.TrangThai, '') NOT IN ('HT') AND h.HanHoanThanh < @nay) HoSoQuaHan,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSO_HAN h WHERE h.DuAnId = p.Id AND ISNULL(h.VinhVien, 0) = 0 AND h.HanSuDung BETWEEN @nay AND DATEADD(DAY, 30, @nay)) HoSoDenHan
        FROM #pv p;
        /* 2. mốc công việc 30 ngày tới (việc lá chưa hoàn thành) */
        SELECT TOP 40 CAST(c.Id AS varchar(36)) Id, c.TenCongViec, CAST(c.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn,
               CAST(c.DuKienDenNgay AS date) Han, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) NguoiThucHien
        FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #pv p ON p.Id = c.DuAnId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
          AND CAST(c.DuKienDenNgay AS date) BETWEEN @nay AND DATEADD(DAY, 30, @nay)
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0)
        ORDER BY c.DuKienDenNgay, p.MaDuAn;
        /* 3. 13/12/2026 «Báo cáo tổng hợp» — văn bản đến hạn: văn bản của dự án có lượt luân chuyển chưa xử lý (TrangThai < 2);
              hạn = ngày chuyển + «Nhắc bổ sung › Văn bản sau … ngày» (cùng định nghĩa nhắc sp_VB_LuanChuyen_GuiNhac); lấy văn bản quá hạn / đến hạn trong 7 ngày */
        IF OBJECT_ID('dbo.DUAN_QUANLYVANBAN_LUANCHUYEN', 'U') IS NOT NULL
        BEGIN
            DECLARE @vbSau int = ISNULL(dbo.fn_HT_NhacBoSung_So('$.VanBan.SauNgay', 3), 3);
            SELECT TOP 40 CAST(vb.Id AS varchar(36)) VanBanId, CAST(vb.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn,
                   ISNULL(NULLIF(vb.SoVanBan, N''), LEFT(vb.NoiDung, 80)) Ten, MIN(DATEADD(DAY, @vbSau, CAST(ISNULL(lc.NgayChuyen, lc.NgayTao) AS date))) Han, COUNT(*) SoLuot
            FROM dbo.DUAN_QUANLYVANBAN vb JOIN #pv p ON p.Id = vb.DuAnId
            JOIN dbo.DUAN_QUANLYVANBAN_LUANCHUYEN lc ON lc.VanBanId = vb.Id AND ISNULL(lc.IsDeleted, 0) = 0 AND ISNULL(lc.TrangThai, 0) < 2
            WHERE ISNULL(vb.isDeleted, 0) = 0
            GROUP BY vb.Id, vb.DuAnId, p.MaDuAn, p.TenDuAn, vb.SoVanBan, vb.NoiDung
            HAVING MIN(DATEADD(DAY, @vbSau, CAST(ISNULL(lc.NgayChuyen, lc.NgayTao) AS date))) <= DATEADD(DAY, 7, @nay)
            ORDER BY Han, p.MaDuAn;
        END
        ELSE SELECT CAST(NULL AS varchar(36)) VanBanId, CAST(NULL AS varchar(36)) DuAnId, CAST(NULL AS nvarchar(50)) MaDuAn, CAST(NULL AS nvarchar(500)) TenDuAn,
                    CAST(NULL AS nvarchar(200)) Ten, CAST(NULL AS date) Han, 0 SoLuot WHERE 1 = 0;
        RETURN;
    END

    IF @iLenh = 'baocao'
    BEGIN
        SELECT TOP 500 CAST(b.Id AS varchar(36)) Id, CAST(b.DuAnId AS varchar(36)) DuAnId, p.MaDuAn, p.TenDuAn, ISNULL(b.Loai, 'TUAN') Loai,
               b.TuNgay, b.DenNgay, CAST(b.TienDo AS decimal(9, 1)) TienDo, b.DanhGia,
               CASE WHEN ISNULL(b.TrangThai, 1) = 0 THEN 'NHAP' WHEN b.NgayXem IS NULL THEN 'CHO' ELSE 'DAXEM' END TrangThai,
               b.NgayXem, COALESCE(NULLIF(LTRIM(ISNULL(tx.HoLot, '') + ' ' + ISNULL(tx.Ten, '')), ''), b.NguoiXem) NguoiXem,
               COALESCE(NULLIF(LTRIM(ISNULL(tt.HoLot, '') + ' ' + ISNULL(tt.Ten, '')), ''), b.NguoiTao) NguoiLap,
               ISNULL(b.NgaySua, b.NgayTao) NgayCapNhat, b.NoiDung, b.KhoKhan, b.KeHoachTiep, b.KhoiLuong
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #pv p ON p.Id = b.DuAnId
        LEFT JOIN dbo.TAIKHOAN tt ON tt.UserName = b.NguoiTao AND ISNULL(tt.IsDeleted, 0) = 0
        LEFT JOIN dbo.TAIKHOAN tx ON tx.UserName = b.NguoiXem AND ISNULL(tx.IsDeleted, 0) = 0
        WHERE ISNULL(b.IsDeleted, 0) = 0
          AND (ISNULL(b.TrangThai, 1) <> 0 OR b.NguoiTao = @iUserName)
          AND (@iXemBaoCao = 1 OR p.NguoiChuTriId = @toi OR b.LeaderId = @toi OR b.NguoiTao = @iUserName)
          AND (@iLoai IS NULL OR ISNULL(b.Loai, 'TUAN') = @iLoai)
          AND ISNULL(b.TuNgay, CAST(b.NgayTao AS date)) <= @den AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @tu
          AND (@iTrangThai IS NULL OR @iTrangThai = CASE WHEN ISNULL(b.TrangThai, 1) = 0 THEN 'NHAP' WHEN b.NgayXem IS NULL THEN 'CHO' ELSE 'DAXEM' END)
          AND (@k IS NULL OR p.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR p.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI
               OR b.NoiDung LIKE @k COLLATE Latin1_General_CI_AI OR b.NguoiTao LIKE @k COLLATE Latin1_General_CI_AI)
        ORDER BY ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) DESC, ISNULL(b.NgaySua, b.NgayTao) DESC;
        SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn FROM #pv ORDER BY MaDuAn;
        SELECT @iXemBaoCao XemBaoCao;
        RETURN;
    END

    IF @iLenh = 'thongke'
    BEGIN
        IF @iDuAnId IS NULL THROW 50612, N'Chọn dự án.', 1;
        IF NOT EXISTS (SELECT 1 FROM #pv) THROW 50613, N'Bạn không có quyền xem dự án này.', 1;
        IF DATEDIFF(MONTH, @tu, @den) > 35 THROW 50614, N'Khoảng thời gian tối đa 36 tháng.', 1;
        DECLARE @bd date, @kt date, @gthd decimal(18, 0), @tdNhap float;
        SELECT @bd = CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), @kt = CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date),
               @gthd = CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)), @tdNhap = ISNULL(d.TienDo, 0)
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId;

        /* việc lá của dự án */
        SELECT c.Id, CAST(c.NgayHoanThanh AS date) Xong, ISNULL(c.TrangThaiId, 0) TrangThaiId, c.NguoiThucHienId,
               CAST(COALESCE(c.ThucTeTuNgay, c.DuKienTuNgay, c.NgayTao) AS date) Tu, CAST(COALESCE(c.ThucTeDenNgay, c.NgayHoanThanh, c.DuKienDenNgay, c.NgayTao) AS date) Den
        INTO #cv FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = c.Id AND ISNULL(x.IsDeleted, 0) = 0);
        DECLARE @tongCv int = (SELECT COUNT(*) FROM #cv);

        /* tháng trong khoảng */
        ;WITH m AS (SELECT DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM m WHERE DATEADD(MONTH, 1, T) <= @den)
        SELECT T, CASE WHEN EOMONTH(T) > @den THEN @den ELSE EOMONTH(T) END C INTO #m FROM m OPTION (MAXRECURSION 40);

        CREATE TABLE #cp (Ngay date, SoTien decimal(18, 0));
        IF @iXemTien = 1
            INSERT #cp SELECT f.Ngay, f.SoTien FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f WHERE f.DuAnId = @iDuAnId AND ISNULL(f.TinhVao, 1) = 1;

        /* 1. thông tin */
        SELECT CAST(p.Id AS varchar(36)) Id, p.MaDuAn, p.TenDuAn, @bd BatDau, @kt KetThuc, CASE WHEN @iXemTien = 1 THEN @gthd END GiaTriHD, @iXemTien XemTien, @tongCv SoViec
        FROM #pv p;

        /* 2. theo tháng */
        SELECT m.T Thang,
               CAST(CASE WHEN @kt IS NULL OR @bd IS NULL OR @kt <= @bd THEN NULL WHEN m.C >= @kt THEN 100.0 WHEN m.C <= @bd THEN 0.0
                         ELSE 100.0 * DATEDIFF(DAY, @bd, m.C) / DATEDIFF(DAY, @bd, @kt) END AS decimal(9, 1)) KeHoach,
               (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = @iDuAnId AND ISNULL(r.IsDeleted, 0) = 0 AND ISNULL(r.TrangThai, 1) <> 0 AND r.TienDo IS NOT NULL
                   AND ISNULL(r.DenNgay, CAST(r.NgayTao AS date)) <= m.C ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) TienDoBaoCao,
               CAST(CASE WHEN @tongCv = 0 THEN NULL ELSE 100.0 * (SELECT COUNT(*) FROM #cv c WHERE c.TrangThaiId = 6 AND ISNULL(c.Xong, c.Den) <= m.C) / @tongCv END AS decimal(9, 1)) TienDoCongViec,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Ngay BETWEEN m.T AND m.C), 0) END ChiPhi,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                                     AND CAST(x.NgayDuKien AS date) BETWEEN m.T AND m.C), 0) END ThuKeHoach,
               CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                                     AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien) AS date) BETWEEN m.T AND m.C), 0)
                                          + ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = @iDuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                                     AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN m.T AND m.C), 0) END ThucThu
        FROM #m m ORDER BY m.T;

        /* 3. phân loại hồ sơ */
        SELECT Nhom, COUNT(*) SoTep FROM #tep GROUP BY Nhom ORDER BY COUNT(*) DESC;

        /* 4. chỉ tiêu KH / TT trong khoảng */
        DECLARE @tdTT decimal(9, 1) = (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) FROM dbo.DUAN_BAOCAO_TIENDO r
                                        WHERE r.DuAnId = @iDuAnId AND ISNULL(r.IsDeleted, 0) = 0 AND ISNULL(r.TrangThai, 1) <> 0 AND r.TienDo IS NOT NULL
                                          AND ISNULL(r.DenNgay, CAST(r.NgayTao AS date)) <= @den ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC);
        IF @tdTT IS NULL AND @tongCv > 0 SET @tdTT = CAST(100.0 * (SELECT COUNT(*) FROM #cv WHERE TrangThaiId = 6 AND ISNULL(Xong, Den) <= @den) / @tongCv AS decimal(9, 1));
        IF @tdTT IS NULL SET @tdTT = @tdNhap;
        DECLARE @mocTD date = CASE WHEN @den > @nay THEN @nay ELSE @den END;
        DECLARE @tdKH decimal(9, 1) = CASE WHEN @kt IS NULL OR @bd IS NULL OR @kt <= @bd THEN NULL WHEN @mocTD >= @kt THEN 100.0 WHEN @mocTD <= @bd THEN 0.0
                                           ELSE 100.0 * DATEDIFF(DAY, @bd, @mocTD) / DATEDIFF(DAY, @bd, @kt) END;
        DECLARE @dtTT decimal(18, 0), @cpKH decimal(18, 0), @cpTT decimal(18, 0);
        IF @iXemTien = 1
        BEGIN
            SELECT @dtTT = ISNULL(SUM(dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)), 0)
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den;
            SELECT TOP 1 @cpKH = CAST(k.TongChiPhiKeHoach AS decimal(18, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI k
            WHERE k.DuAnId = @iDuAnId AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao DESC;
            SELECT @cpTT = ISNULL(SUM(SoTien), 0) FROM #cp;
        END
        DECLARE @ct TABLE (Thu int, Ma varchar(10), ChiTieu nvarchar(100), DonVi nvarchar(20), KeHoach decimal(18, 1), ThucTe decimal(18, 1));
        INSERT @ct VALUES (1, 'TIENDO', N'Tiến độ', N'%', @tdKH, @tdTT);
        IF @iXemTien = 1
            INSERT @ct VALUES (2, 'DOANHTHU', N'Doanh thu (nghiệm thu)', N'đ', NULLIF(@gthd, 0), @dtTT),
                              (3, 'CHIPHI', N'Chi phí', N'đ', @cpKH, @cpTT),
                              (4, 'LOINHUAN', N'Lợi nhuận', N'đ', NULLIF(@gthd, 0) - @cpKH, @dtTT - @cpTT);
        INSERT @ct VALUES
            (5, 'NHANSU', N'Nhân sự (phân công · có làm việc trong kỳ)', N'người',
                (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0),
                (SELECT COUNT(DISTINCT NguoiThucHienId) FROM #cv WHERE NguoiThucHienId IS NOT NULL AND Tu <= @den AND Den >= @tu)),
            (6, 'LAODONG', N'Lao động chấm công trong kỳ', N'người', NULL,
                (SELECT COUNT(DISTINCT NhanSuId) FROM dbo.CHAMCONGNHANSUCHINHLY WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 AND CAST(NgayChamCong AS date) BETWEEN @tu AND @den)),
            (7, 'TAISAN', N'Máy móc, tài sản đang ở dự án', N'cái', NULL,
                (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE DuAnHienTaiId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)),
            (8, 'CONGVIEC', N'Công việc hoàn thành / tổng', N'việc', @tongCv,
                (SELECT COUNT(*) FROM #cv WHERE TrangThaiId = 6));
        SELECT Ma, ChiTieu, DonVi, KeHoach, ThucTe FROM @ct ORDER BY Thu;
        RETURN;
    END
    ;THROW 50610, N'Lệnh không hợp lệ.', 1;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- thu đủ công nợ: thực thu ≥ max(doanh thu nghiệm thu, giá trị HĐ) − 1.000đ (và có doanh thu)
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ThuDu (@DuAnId uniqueidentifier, @Ngay date)
RETURNS bit
AS
BEGIN
    DECLARE @thu decimal(18,0) = dbo.fn_DUAN_ThucThu(@DuAnId), @nt decimal(18,0) = dbo.fn_THUONG_DoanhThuNT(@DuAnId, NULL, @Ngay),
            @hd decimal(18,0) = (SELECT CAST(ISNULL(GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(@DuAnId) AS decimal(18,0)) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);
    DECLARE @can decimal(18,0) = CASE WHEN ISNULL(@hd, 0) > @nt THEN @hd ELSE @nt END;
    RETURN CASE WHEN @can > 0 AND @thu >= @can - 1000 THEN 1 ELSE 0 END;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* Phần riêng của sức khoẻ dự án (giờ công QLCV + trần định mức + cờ nội bộ) — số tiền kế hoạch / thực tế lấy ở sp_DUAN_KHCP_TheoDoi. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_SucKhoe (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
WITH hm AS (SELECT SUM(ISNULL(V, 0)) V, SUM(C) C, COUNT(*) SoHm, SUM(CASE WHEN C IS NULL THEN 1 ELSE 0 END) HmChuaLoai
            FROM dbo.fn_DUAN_DuTruTrienKhai(@DuAnId)),
g AS (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, COUNT(DISTINCT v.NguoiThucHienId) SoNguoi,
             SUM(CASE WHEN c.NgayHoanThanh >= DATEADD(DAY, -7, CAST(GETDATE() AS DATE)) THEN CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2)) ELSE 0 END) Gio7Ngay
      FROM dbo.DUAN_QUANLYCONGVIEC v
      JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
      WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0)
SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, ISNULL(d.TienDo, 0) TienDo,
       CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo,
       CASE WHEN ISNULL(hm.V, 0) > 0 THEN ROUND(hm.V * dbo.fn_TC_TyLeCongTy(@DuAnId), 0) ELSE ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(@DuAnId) END GiaTri,
       NULLIF(ISNULL(hm.C, 0), 0) TranDinhMuc, ISNULL(hm.SoHm, 0) SoHangMuc, ISNULL(hm.HmChuaLoai, 0) HangMucChuaLoai,
       ISNULL(g.Gio, 0) GioDaLam, ISNULL(g.Gio7Ngay, 0) Gio7Ngay, ISNULL(g.SoNguoi, 0) SoNguoi
FROM dbo.DUAN_QUANLYDUAN d
CROSS JOIN hm CROSS JOIN g
LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
WHERE d.Id = @DuAnId;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* C_DT,i từng hạng mục hợp đồng */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_DuTruTrienKhai (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
WITH t AS (
    SELECT COALESCE((SELECT k.TyLeDuPhongThue FROM dbo.DUAN_KHOAN k WHERE k.DuAnId = @DuAnId),
                    (SELECT y.TyLe FROM dbo.DUAN_KHOAN_TYLE y WHERE y.LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17) AS Thue,
           ISNULL((SELECT CAST(d.DonGiaGomVAT AS INT) FROM dbo.DUAN_HOPDONG_DIEUKHOAN d WHERE d.DuAnId = @DuAnId), 1) AS GomVat)
SELECT h.Id AS HangMucId, h.ThuTu, h.NoiDung, h.DVT, h.SoLuong, l.Id AS KhoanLoaiId, h.CongViecId, CAST(CASE WHEN cvl.KhoanLoaiId IS NOT NULL THEN 1 ELSE 0 END AS BIT) AS LoaiTheoCv, l.TenLoai, l.TyLe, t.Thue AS DuPhongThue, v.V,
       CASE WHEN l.TyLe IS NOT NULL THEN ROUND(v.V * dbo.fn_TC_TyLeCongTy(@DuAnId) * (1 - t.Thue / 100.0) * l.TyLe / 100.0, 0) END AS C
FROM dbo.DUAN_HOPDONG_HANGMUC h
CROSS JOIN t
CROSS APPLY (SELECT ROUND(CASE WHEN t.GomVat = 1 THEN ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0)
                              ELSE ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) * (1 + ISNULL(h.VAT, 0) / 100.0) END, 0) AS V) v
OUTER APPLY (SELECT TOP 1 x.KhoanLoaiId FROM dbo.DUAN_KHOAN_LOAI_CV x JOIN dbo.DUAN_KHOAN_LOAI k ON k.Id = x.KhoanLoaiId AND k.DuAnId = @DuAnId AND k.IsDeleted = 0
             WHERE x.CongViecId = h.CongViecId ORDER BY k.ThuTu, k.TenLoai) cvl
LEFT JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = COALESCE(cvl.KhoanLoaiId, h.KhoanLoaiId) AND l.IsDeleted = 0
WHERE h.DuAnId = @DuAnId AND h.IsDeleted = 0;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* =====================================================================================================
   KẾ HOẠCH TÀI CHÍNH — Đợt A (13/12/2026): tổng hợp Doanh thu – Biến phí – Định phí phân bổ theo dự án cho màn Kế hoạch chi phí năm
   Đề xuất: DOCUMENTS/TaiChinh/DeXuat_KeHoachTaiChinh_7Hinh_13-12.md (chủ dự án chọn «Kế hoạch tài chính», 13/12).
   Đã chạy: DEV 13/12/2026 · PROD: chưa
   CHỈ ĐỌC — không tạo bảng, không ghi. Một nguồn số, cùng cách Kế hoạch phòng ban (sp_TC_KeHoachPhong) dựng danh mục dự án:
     · Dự án trong năm = thời gian (ThoiGianBatDau/KyNgay → ThoiGianKetThuc) giao năm; phòng = phòng người chủ trì;
       doanh thu = giá trị hợp đồng; biến phí = Kế hoạch chi phí dự án bản mới nhất.
     · Phòng đã lập Kế hoạch phòng ban năm (TC_KEHOACH_PHONG) → dùng danh mục dự án kế hoạch của phòng (kể cả dự án dự kiến chưa có trong phần mềm).
     · Định phí phân bổ = Kế hoạch chi › phân bổ theo giờ công (TC_KEHOACH_CHI_DUAN — cần tc_chi_kehoach_dinhphi_13-12.sql chạy trước).
   Kế hoạch thu / quy chế phân phối / dự phòng thuế: màn đọc thẳng Tổng quan tài chính (sp_TC_TongQuan) — không chép ở đây.
   dbo.sp_TC_KeHoachNam_TongHop @iLenh = 'th', @iJson {Nam}. Quyền: BE chiphiduan/tc-kehoach-nam-th (mức xem lợi nhuận ≥ 2, như Kế hoạch chi phí năm).
   Phục hồi: DROP PROCEDURE dbo.sp_TC_KeHoachNam_TongHop.
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachNam_TongHop
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    IF LOWER(ISNULL(@iLenh, '')) <> 'th' THROW 52321, N'Chức năng không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0) THROW 52323, N'Không xác định được người dùng.', 1;
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam NOT BETWEEN 2020 AND 2100 THROW 52322, N'Năm không hợp lệ.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);

    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER NULL, PhongBanId UNIQUEIDENTIFIER NULL, Ma NVARCHAR(100), Ten NVARCHAR(500), Loai NVARCHAR(200),
                      Tu DATE, Den DATE, DT DECIMAL(18, 0), CP DECIMAL(18, 0), Nguon VARCHAR(10), TrangThai NVARCHAR(20));
    -- dự án trong năm (phòng chưa lập kế hoạch phòng ban)
    INSERT #DA
    SELECT d.Id, n.PhongBanId, d.MaDuAn, d.TenDuAn, LEFT(ld.TenGoi, 200),
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(d.Id),
           ISNULL((SELECT TOP 1 k.TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                   ORDER BY k.PhienBan DESC, k.NgayTao DESC), 0), 'DUAN', NULL
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= @dau
      AND NOT EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_PHONG p WHERE p.Nam = @nam AND p.PhongBanId = n.PhongBanId AND p.DuAn IS NOT NULL);
    -- phòng đã lập kế hoạch: danh mục dự án kế hoạch của phòng
    INSERT #DA
    SELECT TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER), p.PhongBanId,
           LEFT(JSON_VALUE(j.value, '$.Ma'), 100), LEFT(JSON_VALUE(j.value, '$.Ten'), 500), LEFT(JSON_VALUE(j.value, '$.Loai'), 200),
           TRY_CAST(JSON_VALUE(j.value, '$.Tu') AS DATE), TRY_CAST(JSON_VALUE(j.value, '$.Den') AS DATE),
           ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.DT') AS DECIMAL(18, 0)), 0), ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.CP') AS DECIMAL(18, 0)), 0),
           'PHONG', LEFT(JSON_VALUE(j.value, '$.TrangThai'), 20)
    FROM dbo.TC_KEHOACH_PHONG p
    CROSS APPLY OPENJSON(CASE WHEN ISJSON(p.DuAn) = 1 THEN p.DuAn ELSE N'[]' END) j
    WHERE p.Nam = @nam;

    -- định phí phân bổ theo giờ công (Chi-B)
    SELECT k.DuAnId, k.DinhPhi INTO #dp FROM dbo.TC_KEHOACH_CHI_DUAN k JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId WHERE k.Nam = @nam;

    SELECT (
        SELECT @nam Nam,
               (SELECT ISNULL(SUM(DinhPhi), 0) FROM #dp) DinhPhiPhanBo,
               (SELECT CAST(pb.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(pb.TenGoi)) Ten,
                       (SELECT k.TrangThai FROM dbo.TC_KEHOACH_PHONG k WHERE k.Nam = @nam AND k.PhongBanId = pb.Id) TrangThai,
                       COUNT(*) SoDA, SUM(a.DT) DT, SUM(a.CP) CP, ISNULL(SUM(x.DinhPhi), 0) DinhPhi
                FROM #DA a JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN #dp x ON x.DuAnId = a.DuAnId
                GROUP BY pb.Id, pb.TenGoi ORDER BY SUM(a.DT) DESC FOR JSON PATH) Phong,
               (SELECT CAST(a.DuAnId AS VARCHAR(36)) DuAnId, a.Ma, a.Ten, a.Loai, LTRIM(RTRIM(pb.TenGoi)) Phong, a.Tu, a.Den, a.DT, a.CP,
                       x.DinhPhi, a.Nguon, a.TrangThai
                FROM #DA a LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId LEFT JOIN #dp x ON x.DuAnId = a.DuAnId
                ORDER BY a.DT DESC, a.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               -- dự án có định phí phân bổ nhưng không nằm trong danh mục dự án năm (vẫn gánh định phí)
               (SELECT CAST(x.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, x.DinhPhi
                FROM #dp x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                WHERE NOT EXISTS (SELECT 1 FROM #DA a WHERE a.DuAnId = x.DuAnId) ORDER BY x.DinhPhi DESC FOR JSON PATH) NgoaiDanhMuc
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachPhong
    @iLenh       VARCHAR(10),
    @iUserName   NVARCHAR(256),
    @iNam        INT = NULL,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iMucXem     INT = 0,
    @iSua        BIT = 0,
    @iJson       NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iLenh = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DOC'))));
    SET @iNam = ISNULL(NULLIF(@iNam, 0), YEAR(GETDATE()) + CASE WHEN MONTH(GETDATE()) >= 10 THEN 1 ELSE 0 END);
    IF @iNam NOT BETWEEN 2020 AND 2100 THROW 52951, N'Năm kế hoạch không hợp lệ.', 1;
    IF ISNULL(@iMucXem, 0) < 2 THROW 52952, N'Cần quyền xem lương (Bảng lương) để xem kế hoạch phòng ban.', 1;

    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @iSua = 1 OR @LaCeo = 1 THEN 1 ELSE 0 END;
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, 1, 1), @cuoi DATE = DATEFROMPARTS(@iNam, 12, 31);

    /* phòng ban + số người (kế hoạch năm hoặc hồ sơ) / số dự án có trong năm — để chọn */
    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, PhongBanId UNIQUEIDENTIFIER, Ma NVARCHAR(100), Ten NVARCHAR(500), KhachHang NVARCHAR(500), Loai NVARCHAR(200),
                      Tu DATE, Den DATE, DT DECIMAL(18, 0), CP DECIMAL(18, 0));
    INSERT #DA (DuAnId, PhongBanId, Ma, Ten, KhachHang, Loai, Tu, Den, DT, CP)
    SELECT d.Id, n.PhongBanId, d.MaDuAn, d.TenDuAn, LEFT(d.ChuDauTu, 500), LEFT(COALESCE(NULLIF(LTRIM(RTRIM(ld.TenGoi)), N''), CAST(d.LoaiDuAn AS NVARCHAR(200))), 200),   -- 13/12: tên Loại dự án (DM_LOAIDUAN), mã cũ khi chưa gán
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(d.Id),
           ISNULL((SELECT TOP 1 k.TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                   ORDER BY k.PhienBan DESC, k.NgayTao DESC), 0)
    FROM dbo.DUAN_QUANLYDUAN d
    JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND n.PhongBanId IS NOT NULL
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= DATEADD(YEAR, -1, @dau);
    -- (#DA giữ cả dự án năm trước để so sánh)

    /* nhân sự kế hoạch năm toàn công ty */
    DECLARE @knTT VARCHAR(8), @knNS NVARCHAR(MAX), @knCH NVARCHAR(MAX);
    SELECT @knTT = TrangThai, @knNS = NS, @knCH = CauHinh FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam;
    IF @knNS IS NULL
    BEGIN
        DECLARE @tmp TABLE (Json NVARCHAR(MAX));
        INSERT @tmp EXEC dbo.sp_TC_KeHoachNam @iLenh = 'DOC', @iUserName = @iUserName, @iNam = @iNam, @iMucXem = @iMucXem, @iSua = 0, @iJson = NULL;
        SELECT @knNS = JSON_QUERY(Json, '$.NS'), @knCH = JSON_QUERY(Json, '$.CauHinh') FROM @tmp;
    END
    CREATE TABLE #NS (Pos INT PRIMARY KEY, PhongBanId UNIQUEIDENTIFIER, Dong NVARCHAR(MAX));
    INSERT #NS (Pos, PhongBanId, Dong)
    SELECT CAST(j.[key] AS INT), COALESCE(n.PhongBanId, pb.Id), j.value
    FROM OPENJSON(ISNULL(@knNS, '[]')) j
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER)
    OUTER APPLY (SELECT TOP 1 p.Id FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.TenGoi = JSON_VALUE(j.value, '$.PhongBan')) pb;

    DECLARE @dsPhong NVARCHAR(MAX) = (
        SELECT CAST(p.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(p.TenGoi)) Ten,
               (SELECT COUNT(*) FROM #NS x WHERE x.PhongBanId = p.Id) SoNS,
               (SELECT COUNT(*) FROM #DA a WHERE a.PhongBanId = p.Id AND a.Tu <= @cuoi AND ISNULL(a.Den, '2999-12-31') >= @dau) SoDA,
               (SELECT k.TrangThai FROM dbo.TC_KEHOACH_PHONG k WHERE k.Nam = @iNam AND k.PhongBanId = p.Id) TrangThai
        FROM dbo.DM_PHONGBAN p WHERE ISNULL(p.IsDeleted, 0) = 0
          AND (EXISTS (SELECT 1 FROM #NS x WHERE x.PhongBanId = p.Id) OR EXISTS (SELECT 1 FROM #DA a WHERE a.PhongBanId = p.Id)
               OR EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_PHONG k WHERE k.PhongBanId = p.Id))
        ORDER BY (SELECT COUNT(*) FROM #NS x WHERE x.PhongBanId = p.Id) DESC, p.TenGoi FOR JSON PATH);
    IF @iPhongBanId IS NULL
        SELECT TOP 1 @iPhongBanId = TRY_CAST(JSON_VALUE(v.value, '$.Id') AS UNIQUEIDENTIFIER) FROM OPENJSON(ISNULL(@dsPhong, '[]')) v ORDER BY CAST(v.[key] AS INT);
    IF @iPhongBanId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId AND ISNULL(IsDeleted, 0) = 0)
        THROW 52953, N'Chọn phòng ban.', 1;

    DECLARE @iLyDo NVARCHAR(500) = CASE WHEN ISJSON(@iJson) = 1 THEN NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'') END;
    DECLARE @tt VARCHAR(8) = (SELECT TrangThai FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId);
    DECLARE @tenPhong NVARCHAR(200) = (SELECT LTRIM(RTRIM(TenGoi)) FROM dbo.DM_PHONGBAN WHERE Id = @iPhongBanId);
    DECLARE @KPIMacDinh NVARCHAR(MAX) = N'[{"Ten":"Hoàn thành dự án đúng hạn","MucTieu":"≥ 95%"},{"Ten":"Tỷ lệ nghiệm thu đạt yêu cầu","MucTieu":"≥ 98%"},'
        + N'{"Ten":"Hiệu suất giờ công (giờ/nhân sự/tháng)","MucTieu":"≥ 160 giờ"},{"Ten":"Tỷ lệ chi phí / doanh thu","MucTieu":"≤ 70%"}]';

    /* ---------------- GHI ---------------- */
    IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
    BEGIN
        IF @iLenh IN ('LUU', 'PHUCHOI', 'TRINH') AND @Sua = 0 THROW 52954, N'Chỉ CEO / Kế toán lập, sửa và trình kế hoạch phòng ban.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI', 'MOKHOA') AND @LaCeo = 0 THROW 52955, N'Chỉ CEO duyệt, trả lại và mở khoá kế hoạch.', 1;
        IF @iLenh IN ('TRALAI', 'MOKHOA') AND @iLyDo IS NULL THROW 52956, N'Nhập lý do.', 1;
        IF @iLenh IN ('LUU', 'PHUCHOI') AND ISNULL(@tt, 'NHAP') <> 'NHAP' THROW 52957, N'Kế hoạch đang trình / đã duyệt — không sửa được (CEO trả lại hoặc mở khoá trước).', 1;
        IF @iLenh = 'TRINH' AND ISNULL(@tt, '') <> 'NHAP' THROW 52958, N'Lưu nháp kế hoạch trước khi trình.', 1;
        IF @iLenh IN ('DUYET', 'TRALAI') AND ISNULL(@tt, '') <> 'TRINH' THROW 52959, N'Kế hoạch chưa được trình.', 1;
        IF @iLenh = 'MOKHOA' AND ISNULL(@tt, '') <> 'DUYET' THROW 52960, N'Kế hoạch chưa được duyệt.', 1;

        DECLARE @mDA NVARCHAR(MAX), @mVH NVARCHAR(MAX), @mKPI NVARCHAR(MAX), @mGC NVARCHAR(2000);
        IF @iLenh = 'LUU'
        BEGIN
            IF ISJSON(@iJson) = 0 THROW 52961, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            SELECT @mDA = JSON_QUERY(@iJson, '$.DuAn'), @mVH = JSON_QUERY(@iJson, '$.VH'), @mKPI = JSON_QUERY(@iJson, '$.KPI'), @mGC = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 2000);
            IF @mDA IS NULL OR @mVH IS NULL THROW 52961, N'Dữ liệu kế hoạch không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@mDA) WITH (Ten NVARCHAR(500), DT DECIMAL(18, 0), CP DECIMAL(18, 0), Tu DATE, Den DATE)
                       WHERE NULLIF(LTRIM(Ten), '') IS NULL OR ISNULL(DT, 0) < 0 OR ISNULL(CP, 0) < 0 OR Tu IS NULL OR Den IS NULL OR Den < Tu)
                THROW 52962, N'Mỗi dự án kế hoạch cần tên, thời gian (từ ≤ đến) và doanh thu / chi phí không âm.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@mVH) WITH (Ten NVARCHAR(200)) WHERE NULLIF(LTRIM(Ten), '') IS NULL)
                THROW 52963, N'Mỗi khoản chi phí vận hành cần tên.', 1;
        END
        IF @iLenh = 'PHUCHOI'
        BEGIN
            DECLARE @lsId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS UNIQUEIDENTIFIER), @ban NVARCHAR(MAX);
            SELECT @ban = BanCu FROM dbo.TC_KEHOACH_PHONG_LS WHERE Id = @lsId AND Nam = @iNam AND PhongBanId = @iPhongBanId;
            IF @ban IS NULL OR ISJSON(@ban) = 0 OR JSON_QUERY(@ban, '$.DuAn') IS NULL THROW 52964, N'Không tìm thấy bản để phục hồi.', 1;
            SELECT @mDA = JSON_QUERY(@ban, '$.DuAn'), @mVH = ISNULL(JSON_QUERY(@ban, '$.VH'), '[]'), @mKPI = JSON_QUERY(@ban, '$.KPI'), @mGC = JSON_VALUE(@ban, '$.GhiChu');
        END
        DECLARE @banCu NVARCHAR(MAX) = (SELECT JSON_QUERY(DuAn) DuAn, JSON_QUERY(VH) VH, JSON_QUERY(KPI) KPI, GhiChu
                                        FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ttMoi VARCHAR(8) = CASE @iLenh WHEN 'TRINH' THEN 'TRINH' WHEN 'DUYET' THEN 'DUYET' ELSE 'NHAP' END;
        BEGIN TRAN;
            IF @iLenh IN ('LUU', 'PHUCHOI')
            BEGIN
                IF @tt IS NULL
                    INSERT dbo.TC_KEHOACH_PHONG (Nam, PhongBanId, TrangThai, DuAn, VH, KPI, GhiChu, NguoiLap, NgayLap, NguoiSua, NgaySua)
                    VALUES (@iNam, @iPhongBanId, 'NHAP', @mDA, @mVH, ISNULL(@mKPI, @KPIMacDinh), @mGC, @iUserName, GETDATE(), @iUserName, GETDATE());
                ELSE
                    UPDATE dbo.TC_KEHOACH_PHONG SET DuAn = @mDA, VH = @mVH, KPI = ISNULL(@mKPI, KPI), GhiChu = @mGC, NguoiSua = @iUserName, NgaySua = GETDATE()
                    WHERE Nam = @iNam AND PhongBanId = @iPhongBanId;
            END
            ELSE
                UPDATE dbo.TC_KEHOACH_PHONG SET TrangThai = @ttMoi,
                       NguoiTrinh = CASE WHEN @iLenh = 'TRINH' THEN @iUserName ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @iLenh = 'TRINH' THEN GETDATE() ELSE NgayTrinh END,
                       NguoiDuyet = CASE WHEN @iLenh = 'DUYET' THEN @iUserName WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NguoiDuyet END,
                       NgayDuyet = CASE WHEN @iLenh = 'DUYET' THEN GETDATE() WHEN @iLenh = 'MOKHOA' THEN NULL ELSE NgayDuyet END
                WHERE Nam = @iNam AND PhongBanId = @iPhongBanId;
            INSERT dbo.TC_KEHOACH_PHONG_LS (Nam, PhongBanId, HanhDong, TrangThaiCu, TrangThaiMoi, BanCu, LyDo, Nguoi)
            VALUES (@iNam, @iPhongBanId, @iLenh, @tt, @ttMoi, CASE WHEN @iLenh IN ('LUU', 'PHUCHOI') THEN @banCu END, @iLyDo, @iUserName);
        COMMIT;

        IF @iLenh IN ('TRINH', 'DUYET', 'TRALAI', 'MOKHOA')
        BEGIN TRY
            DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            IF @iLenh = 'TRINH'
                INSERT @Den SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @iUserName;
            ELSE
                INSERT @Den SELECT DISTINCT t.Id FROM dbo.TAIKHOAN t JOIN dbo.TC_KEHOACH_PHONG k ON k.Nam = @iNam AND k.PhongBanId = @iPhongBanId AND t.UserName IN (k.NguoiLap, k.NguoiTrinh)
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> @iUserName;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC',
                   CASE @iLenh WHEN 'TRINH' THEN N'Trình duyệt kế hoạch ' WHEN 'DUYET' THEN N'Đã duyệt kế hoạch ' WHEN 'TRALAI' THEN N'Trả lại kế hoạch ' ELSE N'Mở khoá kế hoạch ' END
                       + @tenPhong + N' năm ' + CAST(@iNam AS NVARCHAR(4)),
                   (SELECT Nd = LEFT(ISNULL(@iLyDo, N'Người gửi: ' + @iUserName), 500), Kieu = 'MOTLAN',
                           Khoa = 'TCKHP|' + CAST(@iNam AS VARCHAR(4)) + '|' + CAST(@iPhongBanId AS VARCHAR(36)) + '|' + @iLenh + '|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ChiPhiDuAn/KeHoachPhongBan?nam=' + CAST(@iNam AS NVARCHAR(4)) + N'&phong=' + CAST(@iPhongBanId AS NVARCHAR(36)),
                   CASE WHEN @iLenh IN ('TRINH', 'TRALAI') THEN 'warning' ELSE 'info' END, 0, 0, GETDATE(), @iUserName, GETDATE()
            FROM @Den;
        END TRY BEGIN CATCH END CATCH;
        SET @iLenh = 'DOC';
        SET @tt = (SELECT TrangThai FROM dbo.TC_KEHOACH_PHONG WHERE Nam = @iNam AND PhongBanId = @iPhongBanId);
    END

    IF @iLenh = 'LS'
    BEGIN
        SELECT (SELECT CAST(l.Id AS VARCHAR(36)) Id, l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.Ngay, 120) Ngay,
                       CAST(CASE WHEN l.BanCu IS NOT NULL AND JSON_QUERY(l.BanCu, '$.DuAn') IS NOT NULL THEN 1 ELSE 0 END AS BIT) PhucHoi,
                       (SELECT COUNT(*) FROM OPENJSON(l.BanCu, '$.DuAn')) SoDA
                FROM dbo.TC_KEHOACH_PHONG_LS l WHERE l.Nam = @iNam AND l.PhongBanId = @iPhongBanId ORDER BY l.Ngay DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------------- ĐỌC ---------------- */
    DECLARE @daHienTai NVARCHAR(MAX) = (
        SELECT CAST(a.DuAnId AS VARCHAR(36)) DuAnId, a.Ma, a.Ten, a.KhachHang, a.Loai,
               CONVERT(VARCHAR(10), CASE WHEN a.Tu < @dau THEN @dau ELSE a.Tu END, 23) Tu,
               CONVERT(VARCHAR(10), CASE WHEN a.Den IS NULL OR a.Den > @cuoi THEN @cuoi ELSE a.Den END, 23) Den,
               CONVERT(VARCHAR(10), a.Tu, 23) TuGoc, CONVERT(VARCHAR(10), a.Den, 23) DenGoc,
               a.DT, a.CP, CASE WHEN a.Tu > CAST(GETDATE() AS DATE) THEN 'CB' ELSE 'KH' END TrangThai
        FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoi AND ISNULL(a.Den, '2999-12-31') >= @dau
        ORDER BY a.Tu, a.Ma FOR JSON PATH);

    /* năm trước: kế hoạch phòng nếu đã lập, không thì thực tế */
    DECLARE @dauTruoc DATE = DATEADD(YEAR, -1, @dau), @cuoiTruoc DATE = DATEADD(YEAR, -1, @cuoi);
    DECLARE @tyLeDv DECIMAL(9, 4), @tyLeBhxhNld DECIMAL(9, 4);
    SELECT TOP 1 @tyLeDv = ISNULL(c.TyLeBhxhDv, 0) + ISNULL(c.TyLeBhytDv, 0) + ISNULL(c.TyLeBhtnDv, 0) + ISNULL(c.TyLeKpcdDv, 0), @tyLeBhxhNld = c.TyLeBhxhNld
    FROM dbo.HR_CAUHINH_BAOHIEM c WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 AND c.TuNgay <= @cuoiTruoc ORDER BY c.TuNgay DESC;
    IF @tyLeDv > 1 SELECT @tyLeDv = @tyLeDv / 100, @tyLeBhxhNld = @tyLeBhxhNld / 100;
    DECLARE @thucTe NVARCHAR(MAX) = (SELECT
        SoDA = (SELECT COUNT(*) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        DT = (SELECT SUM(a.DT) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        CPDA = (SELECT SUM(a.CP) FROM #DA a WHERE a.PhongBanId = @iPhongBanId AND a.Tu <= @cuoiTruoc AND ISNULL(a.Den, '2999-12-31') >= @dauTruoc),
        NS = (SELECT SUM(ISNULL(b.TongThuNhap, 0) + CASE WHEN ISNULL(b.BhxhNlD, 0) > 0 AND ISNULL(@tyLeBhxhNld, 0) > 0 THEN ROUND(b.BhxhNlD / @tyLeBhxhNld * ISNULL(@tyLeDv, 0), 0) ELSE 0 END)
              FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.THONGTINNHANSU n ON n.Id = b.NhanSuId
              WHERE n.PhongBanId = @iPhongBanId AND b.Nam = @iNam - 1 AND ISNULL(b.IsDeleted, 0) = 0)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    SELECT (SELECT
        @iNam Nam, CAST(@iPhongBanId AS VARCHAR(36)) PhongBanId, @tenPhong TenPhong,
        ISNULL(@tt, '') TrangThai, CAST(CASE WHEN @tt IS NULL THEN 0 ELSE 1 END AS BIT) DaLap, @Sua CoSua, @LaCeo LaCeo,
        JSON_QUERY(ISNULL(@dsPhong, '[]')) Phong,
        ISNULL(@knTT, '') TrangThaiNam,
        JSON_QUERY(ISNULL(@knCH, '{}')) CauHinh,
        JSON_QUERY(ISNULL((SELECT N'[' + STRING_AGG(x.Dong, N',') WITHIN GROUP (ORDER BY x.Pos) + N']' FROM #NS x WHERE x.PhongBanId = @iPhongBanId), '[]')) NS,
        JSON_QUERY(CASE WHEN @iLenh = 'LAY' OR k.Nam IS NULL THEN ISNULL(@daHienTai, '[]') ELSE ISNULL(k.DuAn, '[]') END) DuAn,
        JSON_QUERY(ISNULL(@daHienTai, '[]')) DuAnHienTai,
        JSON_QUERY(ISNULL(k.VH, '[]')) VH,
        JSON_QUERY(ISNULL(k.KPI, @KPIMacDinh)) KPI,
        k.GhiChu, k.NguoiLap, CONVERT(VARCHAR(16), k.NgayLap, 120) NgayLap, k.NguoiSua, CONVERT(VARCHAR(16), k.NgaySua, 120) NgaySua,
        k.NguoiTrinh, CONVERT(VARCHAR(16), k.NgayTrinh, 120) NgayTrinh, k.NguoiDuyet, CONVERT(VARCHAR(16), k.NgayDuyet, 120) NgayDuyet,
        JSON_QUERY(@thucTe) ThucTeTruoc,
        JSON_QUERY((SELECT JSON_QUERY(p.DuAn) DuAn, JSON_QUERY(p.VH) VH FROM dbo.TC_KEHOACH_PHONG p WHERE p.Nam = @iNam - 1 AND p.PhongBanId = @iPhongBanId
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KeHoachTruoc,
        JSON_QUERY((SELECT N'[' + STRING_AGG(x.Dong, N',') + N']' FROM OPENJSON((SELECT NS FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam - 1)) j
                    CROSS APPLY (SELECT j.value Dong) x
                    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = TRY_CAST(JSON_VALUE(j.value, '$.NhanSuId') AS UNIQUEIDENTIFIER)
                    WHERE n.PhongBanId = @iPhongBanId)) NSTruoc,
        JSON_QUERY((SELECT CauHinh FROM dbo.TC_KEHOACH_NAM WHERE Nam = @iNam - 1)) CauHinhTruoc
        FROM (SELECT 1 x) d LEFT JOIN dbo.TC_KEHOACH_PHONG k ON k.Nam = @iNam AND k.PhongBanId = @iPhongBanId
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_KeHoachCaNhan
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @me UNIQUEIDENTIFIER, @mePb UNIQUEIDENTIFIER, @meCv UNIQUEIDENTIFIER;
    SELECT TOP 1 @me = t.Id, @mePb = COALESCE(n.PhongBanId, t.PhongBanId), @meCv = n.ChucVuId
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52331, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 THROW 52332, N'Dữ liệu gửi lên không hợp lệ.', 1;
    SET @iJson = ISNULL(@iJson, N'{}');

    DECLARE @lenh VARCHAR(20) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2020 OR @nam > 2100 SET @nam = YEAR(GETDATE());
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @ceo BIT = ISNULL(dbo.fn_HT_LaCeo(@u), 0);
    DECLARE @mt BIT = ISNULL(dbo.fn_HT_QuyenRieng_MienTru(@u), 0);
    DECLARE @xemHet BIT = CASE WHEN @ceo = 1 OR @mt = 1 THEN 1
                               WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_kehoachcanhan_nguoikhaccontroller' AND ISNULL(IsActived, 1) = 1)
                                    AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chiphiduan_kehoachcanhan_nguoikhaccontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @laLd BIT = CASE WHEN @mePb IS NOT NULL AND dbo.fn_HR_LaLanhDao(@meCv) = 1 THEN 1 ELSE 0 END;

    /* phạm vi quản lý: cấp dưới (mọi cấp) + phòng tôi lãnh đạo */
    CREATE TABLE #P (TkId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT #P (TkId) SELECT TaiKhoanId FROM dbo.fn_DG_CapDuoi(@me) WHERE TaiKhoanId <> @me;
    IF @laLd = 1
        INSERT #P (TkId)
        SELECT t.Id FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> @me AND COALESCE(n.PhongBanId, t.PhongBanId) = @mePb
          AND NOT EXISTS (SELECT 1 FROM #P x WHERE x.TkId = t.Id);

    /* người được xem / thao tác */
    DECLARE @tk UNIQUEIDENTIFIER = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER), @me);
    DECLARE @laToi BIT = CASE WHEN @tk = @me THEN 1 ELSE 0 END;
    DECLARE @tkUser NVARCHAR(256), @tkTen NVARCHAR(500), @tkMa NVARCHAR(100), @tkNs UNIQUEIDENTIFIER, @tkPb NVARCHAR(500);
    SELECT TOP 1 @tkUser = t.UserName, @tkTen = COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName), @tkMa = COALESCE(n.MaNhanSu, t.MaNV), @tkNs = t.NhanSuId,
                 @tkPb = (SELECT TOP 1 LTRIM(RTRIM(pb.TenGoi)) FROM dbo.DM_PHONGBAN pb WHERE pb.Id = COALESCE(n.PhongBanId, t.PhongBanId))
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @tk AND ISNULL(t.IsDeleted, 0) = 0;
    IF @tkUser IS NULL THROW 52333, N'Không tìm thấy tài khoản.', 1;
    DECLARE @quanLy BIT = CASE WHEN EXISTS (SELECT 1 FROM #P WHERE TkId = @tk) THEN 1 ELSE 0 END;
    IF @laToi = 0 AND @xemHet = 0 AND @quanLy = 0 AND @lenh <> 'ds'
        THROW 52334, N'Bạn không xem được kế hoạch cá nhân của người này (chỉ người quản lý, CEO hoặc người được cấp quyền «Kế hoạch cá nhân · xem của mọi người»).', 1;

    /* người duyệt: quản lý trực tiếp, không có → CEO */
    DECLARE @duyetId UNIQUEIDENTIFIER = dbo.fn_HT_QuanLyTrucTiep(@tk);
    DECLARE @coDuyet BIT = CASE WHEN @laToi = 1 AND @ceo = 0 THEN 0 WHEN @ceo = 1 OR @duyetId = @me THEN 1 ELSE 0 END;
    DECLARE @tt VARCHAR(8) = (SELECT TrangThai FROM dbo.TC_KEHOACH_CANHAN WHERE Nam = @nam AND TaiKhoanId = @tk);
    DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
    DECLARE @tbTieuDe NVARCHAR(300);
    DECLARE @tbDen TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);

    /* ============ ghi ============ */
    IF @lenh IN ('luu', 'trinh', 'duyet', 'tralai', 'mokhoa')
    BEGIN
        IF @lenh IN ('luu', 'trinh')
        BEGIN
            IF @laToi = 0 THROW 52335, N'Chỉ người lập được sửa / trình kế hoạch cá nhân của mình.', 1;
            IF @tt IN ('TRINH', 'DUYET') THROW 52336, N'Kế hoạch đã trình / đã duyệt — nhờ người duyệt trả lại hoặc mở khoá trước khi sửa.', 1;
        END
        ELSE
        BEGIN
            IF @coDuyet = 0 THROW 52337, N'Chỉ người quản lý trực tiếp (hoặc CEO) được duyệt / trả lại / mở khoá kế hoạch này.', 1;
            IF @lenh IN ('duyet', 'tralai') AND ISNULL(@tt, '') <> 'TRINH' THROW 52338, N'Kế hoạch chưa được trình.', 1;
            IF @lenh = 'mokhoa' AND ISNULL(@tt, '') <> 'DUYET' THROW 52338, N'Kế hoạch chưa được duyệt.', 1;
            IF @lenh IN ('tralai', 'mokhoa') AND @lyDo IS NULL THROW 52339, N'Nhập lý do.', 1;
        END

        BEGIN TRAN;
        IF @lenh = 'luu'
        BEGIN
            DECLARE @j NVARCHAR(MAX) = JSON_QUERY(@iJson, '$.KeHoach');
            IF @j IS NULL OR ISJSON(@j) = 0 THROW 52332, N'Thiếu nội dung kế hoạch.', 1;
            IF @tt IS NULL
                INSERT dbo.TC_KEHOACH_CANHAN (Nam, TaiKhoanId, Json, TrangThai, NguoiLap, NgayLap, NguoiSua, NgaySua) VALUES (@nam, @tk, @j, 'NHAP', @u, GETDATE(), @u, GETDATE());
            ELSE
                UPDATE dbo.TC_KEHOACH_CANHAN SET Json = @j, NguoiSua = @u, NgaySua = GETDATE() WHERE Nam = @nam AND TaiKhoanId = @tk;
        END
        ELSE IF @lenh = 'trinh'
        BEGIN
            IF @tt IS NULL THROW 52336, N'Lưu nháp kế hoạch trước khi trình.', 1;
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'TRINH', NguoiTrinh = @u, NgayTrinh = GETDATE(), LyDo = NULL WHERE Nam = @nam AND TaiKhoanId = @tk;
        END
        ELSE IF @lenh = 'duyet'
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'DUYET', NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = @lyDo WHERE Nam = @nam AND TaiKhoanId = @tk;
        ELSE IF @lenh = 'tralai'
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'TRALAI', NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = @lyDo WHERE Nam = @nam AND TaiKhoanId = @tk;
        ELSE
            UPDATE dbo.TC_KEHOACH_CANHAN SET TrangThai = 'NHAP', NguoiDuyet = NULL, NgayDuyet = NULL, LyDo = @lyDo WHERE Nam = @nam AND TaiKhoanId = @tk;
        INSERT dbo.TC_KEHOACH_CANHAN_LS (Nam, TaiKhoanId, Lenh, TrangThai, Json, LyDo, Nguoi)
        SELECT Nam, TaiKhoanId, UPPER(@lenh), TrangThai, Json, @lyDo, @u FROM dbo.TC_KEHOACH_CANHAN WHERE Nam = @nam AND TaiKhoanId = @tk;
        COMMIT;

        IF @lenh <> 'luu'
        BEGIN TRY
            IF @lenh = 'trinh'
            BEGIN
                IF @duyetId IS NOT NULL INSERT @tbDen SELECT @duyetId WHERE @duyetId <> @me;
                ELSE INSERT @tbDen SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(UserName) = 1 AND UserName <> @u;
            END
            ELSE INSERT @tbDen SELECT @tk WHERE @tk <> @me;
            SET @tbTieuDe = CASE @lenh WHEN 'trinh' THEN N'Trình duyệt kế hoạch cá nhân ' + @tkTen WHEN 'duyet' THEN N'Đã duyệt kế hoạch cá nhân của bạn'
                                       WHEN 'tralai' THEN N'Trả lại kế hoạch cá nhân của bạn' ELSE N'Mở khoá kế hoạch cá nhân của bạn' END + N' năm ' + CAST(@nam AS NVARCHAR(4));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC', @tbTieuDe,
                   (SELECT Nd = LEFT(ISNULL(@lyDo, N'Người gửi: ' + @u), 500), Kieu = 'MOTLAN',
                           Khoa = 'TCKHCN|' + CAST(@nam AS VARCHAR(4)) + '|' + CAST(@tk AS VARCHAR(36)) + '|' + UPPER(@lenh) + '|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ChiPhiDuAn/KeHoachCaNhan?nam=' + CAST(@nam AS NVARCHAR(4)) + CASE WHEN @lenh = 'trinh' THEN N'&tk=' + CAST(@tk AS NVARCHAR(36)) ELSE N'' END,
                   CASE WHEN @lenh IN ('trinh', 'tralai') THEN 'warning' ELSE 'info' END, 0, 0, GETDATE(), @u, GETDATE()
            FROM @tbDen;
        END TRY BEGIN CATCH END CATCH;
        SET @lenh = 'doc';
        SET @tt = (SELECT TrangThai FROM dbo.TC_KEHOACH_CANHAN WHERE Nam = @nam AND TaiKhoanId = @tk);
    END

    /* ============ ds: người tôi xem được ============ */
    IF @lenh = 'ds'
    BEGIN
        CREATE TABLE #D (TkId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT #D SELECT @me;
        INSERT #D SELECT TkId FROM #P WHERE TkId <> @me;
        IF @xemHet = 1
            INSERT #D SELECT t.Id FROM dbo.TAIKHOAN t
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #D x WHERE x.TkId = t.Id);
        SELECT (SELECT Nam = @nam, XemHet = @xemHet,
                   Ds = JSON_QUERY(ISNULL((
                        SELECT TkId = CAST(t.Id AS VARCHAR(36)), HoTen = COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName), Ma = COALESCE(n.MaNhanSu, t.MaNV),
                               PhongBan = LTRIM(RTRIM(pb.TenGoi)), LaToi = CASE WHEN t.Id = @me THEN 1 ELSE 0 END,
                               QuanLy = CASE WHEN EXISTS (SELECT 1 FROM #P p WHERE p.TkId = t.Id) THEN 1 ELSE 0 END,
                               ChoToiDuyet = CASE WHEN k.TrangThai = 'TRINH' AND t.Id <> @me AND (dbo.fn_HT_QuanLyTrucTiep(t.Id) = @me OR (@ceo = 1 AND dbo.fn_HT_QuanLyTrucTiep(t.Id) IS NULL)) THEN 1 ELSE 0 END,
                               TrangThai = k.TrangThai, NgaySua = CONVERT(VARCHAR(16), k.NgaySua, 120),
                               ThuongDA = (SELECT SUM(TRY_CAST(JSON_VALUE(x.value, '$.DuKien') AS DECIMAL(18, 0))) FROM OPENJSON(k.Json, '$.ThuongDA') x),
                               GioOT = (SELECT SUM(TRY_CAST(JSON_VALUE(x.value, '$.Gio') AS DECIMAL(9, 2))) FROM OPENJSON(k.Json, '$.OT') x)
                        FROM #D d JOIN dbo.TAIKHOAN t ON t.Id = d.TkId
                        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(n.PhongBanId, t.PhongBanId)
                        LEFT JOIN dbo.TC_KEHOACH_CANHAN k ON k.Nam = @nam AND k.TaiKhoanId = t.Id
                        ORDER BY CASE WHEN t.Id = @me THEN 0 ELSE 1 END, pb.TenGoi, n.HoTen
                        FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT Ds = JSON_QUERY(ISNULL((
                    SELECT TOP 50 Lenh, TrangThai, LyDo, Nguoi, Ngay = CONVERT(VARCHAR(16), Ngay, 120)
                    FROM dbo.TC_KEHOACH_CANHAN_LS WHERE Nam = @nam AND TaiKhoanId = @tk ORDER BY Ngay DESC, Id DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @lenh <> 'doc' THROW 52332, N'Lệnh không hợp lệ.', 1;

    /* ============ doc ============ */
    -- dòng lương & phụ cấp của người này trong kế hoạch chi phí năm (một nguồn; năm chưa lập → số tính từ dữ liệu lương hiện tại)
    DECLARE @kn TABLE (i INT IDENTITY(1, 1) PRIMARY KEY, J NVARCHAR(MAX));   -- FOR JSON trả nhiều dòng → ghép theo thứ tự
    DECLARE @knJ NVARCHAR(MAX), @ns NVARCHAR(MAX), @ch NVARCHAR(MAX), @knTT VARCHAR(8);
    BEGIN TRY
        INSERT @kn (J) EXEC dbo.sp_TC_KeHoachNam @iLenh = 'DOC', @iUserName = @u, @iNam = @nam, @iMucXem = 2, @iSua = 0, @iJson = NULL;
        SET @knJ = (SELECT STRING_AGG(CAST(J AS NVARCHAR(MAX)), N'') WITHIN GROUP (ORDER BY i) FROM @kn);
    END TRY BEGIN CATCH SET @knJ = NULL; END CATCH;
    IF ISJSON(@knJ) = 1
    BEGIN
        SET @ch = JSON_QUERY(@knJ, '$.CauHinh');
        SET @knTT = JSON_VALUE(@knJ, '$.TrangThai');
        SET @ns = (SELECT TOP 1 x.value FROM OPENJSON(@knJ, '$.NS') x
                   WHERE @tkNs IS NOT NULL AND TRY_CAST(JSON_VALUE(x.value, '$.NhanSuId') AS UNIQUEIDENTIFIER) = @tkNs);
    END

    -- dự án tham gia trong năm + gợi ý thưởng
    CREATE TABLE #DA (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(100), Ten NVARCHAR(500), VaiTro NVARCHAR(50), Tu DATE, Den DATE,
                      GiaTriHD DECIMAL(18, 0), PhanNam DECIMAL(9, 6), TyLe DECIMAL(9, 4), SoNguoi INT, GoiY DECIMAL(18, 0));
    INSERT #DA (DuAnId, Ma, Ten, VaiTro, Tu, Den, GiaTriHD)
    SELECT d.Id, d.MaDuAn, d.TenDuAn,
           CASE WHEN d.NguoiChuTriId = @tk THEN N'Chủ trì' ELSE N'Thành viên' END,
           CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE), CAST(d.ThoiGianKetThuc AS DATE), ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(d.Id)
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (d.NguoiChuTriId = @tk OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @tk AND ISNULL(p.IsDeleted, 0) = 0))
      AND ISNULL(d.ThoiGianBatDau, d.KyNgay) IS NOT NULL
      AND CAST(ISNULL(d.ThoiGianBatDau, d.KyNgay) AS DATE) <= @cuoi AND ISNULL(CAST(d.ThoiGianKetThuc AS DATE), '2999-12-31') >= @dau;
    UPDATE a SET
        PhanNam = CASE WHEN a.Den IS NULL OR a.Den < a.Tu THEN 1.0
                       ELSE CAST(DATEDIFF(DAY, CASE WHEN a.Tu > @dau THEN a.Tu ELSE @dau END, CASE WHEN a.Den < @cuoi THEN a.Den ELSE @cuoi END) + 1 AS DECIMAL(18, 6))
                            / NULLIF(DATEDIFF(DAY, a.Tu, a.Den) + 1, 0) END,
        TyLe = ISNULL(dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @cuoi, a.DuAnId), 0),
        SoNguoi = (SELECT COUNT(DISTINCT p.NhanSuId) FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = a.DuAnId AND ISNULL(p.IsDeleted, 0) = 0)
    FROM #DA a;
    UPDATE #DA SET SoNguoi = CASE WHEN ISNULL(SoNguoi, 0) < 1 THEN 1 ELSE SoNguoi END;
    UPDATE #DA SET GoiY = ROUND(GiaTriHD * ISNULL(PhanNam, 1) * TyLe / 100.0 / SoNguoi, -3);

    -- công quản lý (chỉ khi tôi đang xem chính mình / người quản lý — tính cho người được xem)
    DECLARE @pctQL DECIMAL(9, 4) = ISNULL(dbo.fn_THUONG_So('KH.CONG_QUANLY_PCT', @cuoi, NULL), 20);
    CREATE TABLE #CD (TkId UNIQUEIDENTIFIER PRIMARY KEY);
    DECLARE @tkPbId UNIQUEIDENTIFIER, @tkCv UNIQUEIDENTIFIER;
    SELECT @tkPbId = COALESCE(n.PhongBanId, t.PhongBanId), @tkCv = n.ChucVuId FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @tk;
    INSERT #CD SELECT TaiKhoanId FROM dbo.fn_DG_CapDuoi(@tk) WHERE TaiKhoanId <> @tk;
    IF @tkPbId IS NOT NULL AND dbo.fn_HR_LaLanhDao(@tkCv) = 1
        INSERT #CD SELECT t.Id FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> @tk AND COALESCE(n.PhongBanId, t.PhongBanId) = @tkPbId AND NOT EXISTS (SELECT 1 FROM #CD x WHERE x.TkId = t.Id);

    SELECT (SELECT Nam = @nam, TkId = CAST(@tk AS VARCHAR(36)), HoTen = @tkTen, Ma = @tkMa, PhongBan = @tkPb, LaToi = @laToi, XemHet = @xemHet,
               TrangThai = ISNULL(@tt, ''), CoSua = CASE WHEN @laToi = 1 AND ISNULL(@tt, '') NOT IN ('TRINH', 'DUYET') THEN 1 ELSE 0 END,
               CoDuyet = CASE WHEN @coDuyet = 1 AND @tt = 'TRINH' THEN 1 ELSE 0 END,
               CoMoKhoa = CASE WHEN @coDuyet = 1 AND @tt = 'DUYET' THEN 1 ELSE 0 END,
               NguoiDuyetDuKien = ISNULL((SELECT TOP 1 COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName) FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @duyetId), N'CEO'),
               k.NguoiTrinh, NgayTrinh = CONVERT(VARCHAR(16), k.NgayTrinh, 120), k.NguoiDuyet, NgayDuyet = CONVERT(VARCHAR(16), k.NgayDuyet, 120), k.LyDo,
               k.NguoiSua, NgaySua = CONVERT(VARCHAR(16), k.NgaySua, 120),
               KeHoachNamTT = @knTT, CauHinh = JSON_QUERY(@ch), NS = JSON_QUERY(@ns),
               KeHoach = JSON_QUERY(k.Json),
               DuAn = JSON_QUERY(ISNULL((SELECT DuAnId = CAST(DuAnId AS VARCHAR(36)), Ma, Ten, VaiTro, Tu, Den, GiaTriHD, PhanNam, TyLe, SoNguoi, GoiY
                                         FROM #DA ORDER BY Tu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
               TyLeCongQL = @pctQL,
               CapDuoi = JSON_QUERY(ISNULL((
                    SELECT TkId = CAST(t.Id AS VARCHAR(36)), HoTen = COALESCE(NULLIF(LTRIM(RTRIM(n.HoTen)), N''), t.Ten, t.UserName), TrangThai = c.TrangThai,
                           ThuongDA = ISNULL((SELECT SUM(TRY_CAST(JSON_VALUE(x.value, '$.DuKien') AS DECIMAL(18, 0))) FROM OPENJSON(c.Json, '$.ThuongDA') x), 0)
                    FROM #CD d JOIN dbo.TAIKHOAN t ON t.Id = d.TkId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                    JOIN dbo.TC_KEHOACH_CANHAN c ON c.Nam = @nam AND c.TaiKhoanId = t.Id
                    ORDER BY n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')),
               SoCapDuoi = (SELECT COUNT(*) FROM #CD)
            FROM (SELECT 1 x) z LEFT JOIN dbo.TC_KEHOACH_CANHAN k ON k.Nam = @nam AND k.TaiKhoanId = @tk
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ---------- Đợt D: bộ phân bổ Đợt C có thêm dự án tiềm năng + quỹ theo sản phẩm (bản sửa từ duan_doituong_chiphi_dotC_13-12.sql) ---------- */
/* ---------- tính một tháng vào bảng tạm #ptt_kq của nơi gọi ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PhanBoTT_Tinh
    @iNam INT, @iThang INT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC sys.sp_set_session_context N'TinhToan', 1;   -- 16/12/2026: tính toán phải thấy đủ dự án mọi đơn vị; bỏ ở cuối thủ tục
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @d2 DATE = EOMONTH(@d1);
    /* 1) lương theo người × dự án: tháng đã khoá đọc bảng ghi nhận; còn lại tính như màn «Lương → chi phí dự án» */
    CREATE TABLE #ptt_l (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(10), SoGio FLOAT, ChiPhi DECIMAL(18,0));
    IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND IsKhoa = 1)
        INSERT #ptt_l SELECT NhanSuId, DuAnId, Loai, SoGio, ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0;
    ELSE
    BEGIN
        CREATE TABLE #lda_ng (NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(255), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), Loai VARCHAR(10), SoGio FLOAT, DonGiaGio DECIMAL(18,2), ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
        CREATE TABLE #lda_kq (Nam INT, Thang INT, TrangThai VARCHAR(10), TrangThaiCu VARCHAR(10), KetQua VARCHAR(20), TongDuAn DECIMAL(18,0), TongDuAnCu DECIMAL(18,0),
                              TongBench DECIMAL(18,0), SoDuAn INT, SoNguoi INT, ThangDonGia VARCHAR(10), DaKhoa BIT);
        EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = @iNam, @iThang = @iThang, @iGhi = 0;
        INSERT #ptt_l SELECT NhanSuId, DuAnId, Loai, SoGio, ChiPhi FROM #lda_ng;
        UPDATE #ptt_kq_tt SET LuongTrangThai = (SELECT TOP 1 TrangThai FROM #lda_kq);
    END
    DELETE #ptt_l WHERE ISNULL(ChiPhi, 0) = 0;

    /* dự án nội bộ: có trung tâm / giỏ chung */
    CREATE TABLE #ptt_nb (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, TrungTamMa VARCHAR(20));
    INSERT #ptt_nb SELECT DuAnId, TrungTamMa FROM dbo.DUAN_QUANTRI_CO WHERE LaNoiBo = 1;

    /* 2) lương ở giỏ chung → tách theo giờ từng việc của từng người trong tháng */
    CREATE TABLE #ptt_gv (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, DichDuAn UNIQUEIDENTIFIER, DichTT VARCHAR(20), Gio FLOAT);
    INSERT #ptt_gv
    SELECT tk.NhanSuId, cv.DuAnId, dt.DuAnId, CASE WHEN dt.TrungTamMa = 'SANPHAM' AND dt.SanPhamMa IS NOT NULL THEN 'SP:' + dt.SanPhamMa ELSE dt.TrungTamMa END, SUM(ct.SoGioCong)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    JOIN #ptt_nb nb ON nb.DuAnId = cv.DuAnId AND nb.TrungTamMa IS NULL
    JOIN (SELECT UserName, MAX(CAST(NhanSuId AS VARCHAR(36))) NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() WHERE NhanSuId IS NOT NULL GROUP BY UserName) tk0 ON tk0.UserName = ct.NguoiTao
    CROSS APPLY (SELECT CAST(tk0.NhanSuId AS UNIQUEIDENTIFIER) NhanSuId) tk
    LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG dt ON dt.CongViecId = cv.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @d1 AND ct.NgayHoanThanh < DATEADD(DAY, 1, @d2)
    GROUP BY tk.NhanSuId, cv.DuAnId, dt.DuAnId, CASE WHEN dt.TrungTamMa = 'SANPHAM' AND dt.SanPhamMa IS NOT NULL THEN 'SP:' + dt.SanPhamMa ELSE dt.TrungTamMa END;
    /* bỏ đích là dự án vừa thành nội bộ */
    UPDATE g SET DichDuAn = NULL FROM #ptt_gv g WHERE g.DichDuAn IN (SELECT DuAnId FROM #ptt_nb);

    /* phần rã chi tiết (trước khi gộp): Loai, DuAnId, Nguon, LaLuong, ChiPhi (thập phân), Gio, NhanSuId */
    CREATE TABLE #ptt_r (Loai VARCHAR(10), DuAnId UNIQUEIDENTIFIER, Nguon VARCHAR(20), LaLuong BIT, ChiPhi DECIMAL(24,6), Gio FLOAT, NhanSuId UNIQUEIDENTIFIER);
    -- lương ngoài giờ khai báo (BENCH) / không dự án
    INSERT #ptt_r SELECT 'POOL', NULL, 'NGOAIGIO', 1, l.ChiPhi, l.SoGio, l.NhanSuId FROM #ptt_l l WHERE l.Loai <> 'DUAN' OR l.DuAnId IS NULL;
    -- dự án có hợp đồng
    INSERT #ptt_r SELECT 'TRUCTIEP', l.DuAnId, NULL, 1, l.ChiPhi, l.SoGio, l.NhanSuId FROM #ptt_l l
    WHERE l.Loai = 'DUAN' AND l.DuAnId IS NOT NULL AND l.DuAnId NOT IN (SELECT DuAnId FROM #ptt_nb);
    -- nội bộ gắn trung tâm
    INSERT #ptt_r SELECT 'POOL', NULL, nb.TrungTamMa, 1, l.ChiPhi, l.SoGio, l.NhanSuId FROM #ptt_l l JOIN #ptt_nb nb ON nb.DuAnId = l.DuAnId AND nb.TrungTamMa IS NOT NULL
    WHERE l.Loai = 'DUAN';
    -- giỏ chung: theo tỷ lệ giờ việc của chính người đó trong dự án đó
    ;WITH tong AS (SELECT NhanSuId, DuAnId, SUM(Gio) G FROM #ptt_gv GROUP BY NhanSuId, DuAnId)
    INSERT #ptt_r
    SELECT CASE WHEN g.DichDuAn IS NOT NULL THEN 'GAN' ELSE 'POOL' END, g.DichDuAn,
           CASE WHEN g.DichDuAn IS NOT NULL THEN NULL WHEN g.DichTT IS NOT NULL THEN g.DichTT ELSE 'CHUAGAN' END,
           1, l.ChiPhi * g.Gio / t.G, l.SoGio * g.Gio / t.G, l.NhanSuId
    FROM #ptt_l l JOIN #ptt_nb nb ON nb.DuAnId = l.DuAnId AND nb.TrungTamMa IS NULL
    JOIN tong t ON t.NhanSuId = l.NhanSuId AND t.DuAnId = l.DuAnId AND t.G > 0
    JOIN #ptt_gv g ON g.NhanSuId = l.NhanSuId AND g.DuAnId = l.DuAnId
    WHERE l.Loai = 'DUAN';
    -- giỏ chung mà người đó không có dòng giờ đọc được (không có tài khoản ↔ hồ sơ…) → chưa gán
    INSERT #ptt_r SELECT 'POOL', NULL, 'CHUAGAN', 1, l.ChiPhi, l.SoGio, l.NhanSuId
    FROM #ptt_l l JOIN #ptt_nb nb ON nb.DuAnId = l.DuAnId AND nb.TrungTamMa IS NULL
    WHERE l.Loai = 'DUAN' AND NOT EXISTS (SELECT 1 FROM #ptt_gv g WHERE g.NhanSuId = l.NhanSuId AND g.DuAnId = l.DuAnId);

    /* 3) chi phí khác (một nguồn fn_DUAN_ChiPhiThucTe) */
    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #ptt_k FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f WHERE f.TinhVao = 1 GROUP BY f.DuAnId OPTION (MAXRECURSION 1000);
    INSERT #ptt_r SELECT 'KHAC', k.DuAnId, NULL, 0, k.SoTien, NULL, NULL FROM #ptt_k k WHERE k.DuAnId IS NOT NULL AND k.DuAnId NOT IN (SELECT DuAnId FROM #ptt_nb);
    INSERT #ptt_r SELECT 'POOL', NULL, ISNULL(nb.TrungTamMa, 'KHACCHUNG'), 0, k.SoTien, NULL, NULL
    FROM #ptt_k k LEFT JOIN #ptt_nb nb ON nb.DuAnId = k.DuAnId WHERE k.DuAnId IS NULL OR nb.DuAnId IS NOT NULL;

    /* 4) thu thực tế tháng */
    INSERT #ptt_r SELECT 'THU', t.DuAnId, NULL, 0, SUM(ISNULL(t.TongThu, 0)), NULL, NULL
    FROM dbo.TAICHINH_QUANLYTHU t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.DuAnId IS NOT NULL AND t.DuAnId NOT IN (SELECT DuAnId FROM #ptt_nb)
      AND COALESCE(t.NgayChungTu, t.NgayTao) >= @d1 AND COALESCE(t.NgayChungTu, t.NgayTao) < DATEADD(DAY, 1, @d2)
    GROUP BY t.DuAnId;

    /* 4b) Đợt D — dự án tiềm năng (đang xúc tiến): chưa ký / huỷ → mọi chi phí vào quỹ XUCTIEN; đã ký sang dự án hợp đồng khác → chuyển về dự án đó */
    CREATE TABLE #ptt_tn (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), DichDuAnId UNIQUEIDENTIFIER);
    INSERT #ptt_tn SELECT DuAnId, TrangThai, DichDuAnId FROM dbo.DUAN_TIEMNANG;
    UPDATE r SET Loai = CASE WHEN r.Loai = 'THU' THEN 'THU' ELSE 'POOL' END, Nguon = CASE WHEN r.Loai = 'THU' THEN NULL ELSE 'XUCTIEN' END,
                 DuAnId = CASE WHEN r.Loai = 'THU' THEN r.DuAnId END
    FROM #ptt_r r JOIN #ptt_tn t ON t.DuAnId = r.DuAnId
    WHERE r.Loai IN ('TRUCTIEP', 'GAN', 'KHAC') AND t.TrangThai <> 'DAKY';
    UPDATE r SET Loai = CASE r.Loai WHEN 'TRUCTIEP' THEN 'GAN' ELSE r.Loai END, DuAnId = t.DichDuAnId
    FROM #ptt_r r JOIN #ptt_tn t ON t.DuAnId = r.DuAnId
    WHERE r.Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'THU') AND t.TrangThai = 'DAKY' AND t.DichDuAnId IS NOT NULL AND t.DichDuAnId <> t.DuAnId;
    DELETE #ptt_r WHERE Loai = 'THU' AND DuAnId IS NULL;

    /* 5) dự án nhận + trọng số */
    CREATE TABLE #ptt_nhan (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, SoNguoi INT, GiaTriHD DECIMAL(19,0), Thu DECIMAL(19,0));
    INSERT #ptt_nhan (DuAnId, Gio, SoNguoi)
    SELECT DuAnId, SUM(ISNULL(Gio, 0)), COUNT(DISTINCT NhanSuId) FROM #ptt_r WHERE Loai IN ('TRUCTIEP', 'GAN') AND DuAnId IS NOT NULL GROUP BY DuAnId HAVING SUM(ISNULL(Gio, 0)) > 0;
    UPDATE n SET GiaTriHD = ISNULL(d.GiaTriHD, 0) * dbo.fn_TC_TyLeCongTy(d.Id) FROM #ptt_nhan n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId;
    UPDATE n SET Thu = ISNULL((SELECT SUM(ChiPhi) FROM #ptt_r r WHERE r.Loai = 'THU' AND r.DuAnId = n.DuAnId), 0) FROM #ptt_nhan n;

    /* 6) quỹ → cấu hình (trung tâm theo danh mục; CHUAGAN / NGOAIGIO / KHACCHUNG = giờ, tầng 2) */
    SELECT Nguon, LaLuong, SUM(ChiPhi) ChiPhi, SUM(Gio) Gio INTO #ptt_q FROM #ptt_r WHERE Loai = 'POOL' GROUP BY Nguon, LaLuong;
    SELECT q.*, TieuThuc = CASE WHEN q.Nguon IN ('CHUAGAN', 'NGOAIGIO', 'KHACCHUNG') THEN 'GIO' ELSE ISNULL(t.TieuThuc, 'GIO') END,
           Tang = CASE WHEN q.Nguon IN ('CHUAGAN', 'NGOAIGIO', 'KHACCHUNG') OR t.ChiQuanTri = 1 THEN 2 ELSE 1 END
    INTO #ptt_q2 FROM #ptt_q q LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = CASE WHEN q.Nguon LIKE 'SP:%' THEN 'SANPHAM' ELSE q.Nguon END;
    /* trọng số theo tiêu thức; tổng 0 → lùi về giờ */
    SELECT q.Nguon, q.LaLuong, q.ChiPhi, q.Tang, q.TieuThuc, n.DuAnId,
           W = CAST(CASE q.TieuThuc WHEN 'NGUOI' THEN n.SoNguoi WHEN 'GIATRIHD' THEN n.GiaTriHD WHEN 'DOANHTHU' THEN n.Thu ELSE n.Gio END AS FLOAT)
    INTO #ptt_w FROM #ptt_q2 q CROSS JOIN #ptt_nhan n WHERE q.TieuThuc <> 'KHONG';
    UPDATE w SET W = n.Gio, TieuThuc = w.TieuThuc + '>GIO' FROM #ptt_w w JOIN #ptt_nhan n ON n.DuAnId = w.DuAnId
    WHERE NOT EXISTS (SELECT 1 FROM #ptt_w x WHERE x.Nguon = w.Nguon AND x.LaLuong = w.LaLuong AND x.W > 0);
    DELETE #ptt_w WHERE ISNULL(W, 0) <= 0;
    /* Đợt D — quỹ một sản phẩm chỉ vào hợp đồng dùng sản phẩm đó (nếu tháng này có hợp đồng như vậy nhận phân bổ) */
    DELETE w FROM #ptt_w w
    WHERE w.Nguon LIKE 'SP:%'
      AND EXISTS (SELECT 1 FROM dbo.DUAN_SANPHAM_HD h JOIN #ptt_w x ON x.DuAnId = h.DuAnId AND x.Nguon = w.Nguon WHERE h.SanPhamMa = SUBSTRING(w.Nguon, 4, 20))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_SANPHAM_HD h WHERE h.DuAnId = w.DuAnId AND h.SanPhamMa = SUBSTRING(w.Nguon, 4, 20));
    ;WITH s AS (SELECT Nguon, LaLuong, SUM(W) SW FROM #ptt_w GROUP BY Nguon, LaLuong)
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT 'PB', w.DuAnId, w.Nguon, w.LaLuong, w.Tang, w.TieuThuc, ROUND(w.ChiPhi * w.W / s.SW, 0), NULL
    FROM #ptt_w w JOIN s ON s.Nguon = w.Nguon AND s.LaLuong = w.LaLuong;
    /* quỹ không phân bổ được (KHONG / không có dự án nhận) */
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT 'DERIENG', NULL, q.Nguon, q.LaLuong, NULL, q.TieuThuc, ROUND(q.ChiPhi, 0), q.Gio FROM #ptt_q2 q
    WHERE NOT EXISTS (SELECT 1 FROM #ptt_w w WHERE w.Nguon = q.Nguon AND w.LaLuong = q.LaLuong);
    /* quỹ (để xem) + phần trực tiếp / gán / khác / thu gộp theo dự án */
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT 'POOL', NULL, Nguon, LaLuong, Tang, TieuThuc, ROUND(ChiPhi, 0), Gio FROM #ptt_q2;
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT Loai, DuAnId, NULL, LaLuong, NULL, NULL, ROUND(SUM(ChiPhi), 0), SUM(Gio) FROM #ptt_r WHERE Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'THU') GROUP BY Loai, DuAnId, LaLuong;
    /* làm tròn: phần lệch mỗi quỹ dồn vào dự án nhận phần lớn nhất */
    ;WITH lech AS (SELECT q.Nguon, q.LaLuong, ROUND(q.ChiPhi, 0) - SUM(k.ChiPhi) L FROM #ptt_q2 q JOIN #ptt_kq k ON k.Loai = 'PB' AND k.Nguon = q.Nguon AND k.LaLuong = q.LaLuong
                   GROUP BY q.Nguon, q.LaLuong, q.ChiPhi HAVING ROUND(q.ChiPhi, 0) - SUM(k.ChiPhi) <> 0),
          lon AS (SELECT k.*, rn = ROW_NUMBER() OVER (PARTITION BY k.Nguon, k.LaLuong ORDER BY k.ChiPhi DESC) FROM #ptt_kq k WHERE k.Loai = 'PB')
    UPDATE lon SET ChiPhi = lon.ChiPhi + lech.L FROM lon JOIN lech ON lech.Nguon = lon.Nguon AND lech.LaLuong = lon.LaLuong WHERE lon.rn = 1;
    UPDATE #ptt_kq_tt SET TongNguon = ROUND((SELECT SUM(ChiPhi) FROM #ptt_l), 0) + ROUND(ISNULL((SELECT SUM(SoTien) FROM #ptt_k), 0), 0),
                          TongLuong = ROUND((SELECT SUM(ChiPhi) FROM #ptt_l), 0);
    EXEC sys.sp_set_session_context N'TinhToan', NULL;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* khcp_theodoi_nhanh_13-12.sql — sp_DUAN_KHCP_TheoDoi DS/NGUON/CANHBAO (mức xem lương): các tháng phải tính lại phân bổ lương dùng chung
   giờ công một lần đọc (#pbt_gio) + bản chụp tài khoản ↔ nhân sự (#pbt_tkns). PROD DS: 2,7–3,5 s → 0,7–1,2 s; JSON trùng hoàn toàn với bản cũ
   (hienltt, vietlq, ceo, thanglv × mọi dự án / dự án được phân công / mức xem 1 / kỳ 2026 H1). Phần còn lại chủ yếu là lọc quyền theo dòng (RLS). */
/* khoantreo_duan_11-12.sql — Khoản treo theo dự án: Tạm ứng · Thanh toán tạm ứng · Đề nghị thanh toán ↔ Kế hoạch chi phí / Chi phí dự án / Ghi nhận chi phí (11/12/2026)
   Chủ dự án: «đồng bộ với kehoachchiphi, /chiphiduan/indexnew, ghinhanchiphithucteduan» + «cái nào treo thì cảnh báo với nhau»
            + «tạm ứng vượt quá chi phí kế hoạch thì cảnh báo, và thông báo đến người có trách nhiệm» + «để treo tạm ứng mà không thanh toán thì nhắc hằng ngày».
   1) sp_DUAN_KHCP_TheoDoi: thêm nhánh chỉ-đọc TATCA (ghi mọi dự án vào #tatca của nơi gọi). Bản trước DEV = PROD md5 36A0A256E00B714D98A31FB3482218FB,
      sao lưu _saoluu_sp_DUAN_KHCP_TheoDoi_truoc_khoantreo_11-12.sql (chạy lại tệp đó để quay về).
   2) sp_DUAN_KhoanTreo  DS (danh sách dự án có khoản treo / cảnh báo ngân sách) · DUAN (phiếu treo của một dự án) · NHAC (thông báo — lịch 30' ChuaChiScheduler).
      Khoản treo: TU_CHODUYET / TU_CHUACHI / TU_CHUAHOAN (QuaHan > @iSoNgayQuaHan ngày, mặc định 30) / TT_CHODUYET / DN_CHODUYET / DN_CHUACHI.
      TinhTrang thêm SE_VUOT = đang trong kế hoạch nhưng cộng khoản chờ duyệt / chưa chi thì vượt.
   DS/DUAN chỉ đọc; NHAC ghi DUAN_THONGBAO_NHACVIEC (khoá chống trùng KTVUOT|dự án|số phiếu|tổng tiền, TUTREO|ngày, TUTREO-QL|ngày).
   Đã chạy: DEV 11/12/2026 · PROD: chưa (chờ «Chạy PROD»)
*/

/* ===== 1) sp_DUAN_KHCP_TheoDoi (+ TATCA) ===== */
/* khcp_theodoi_snapshot_nguon_06-12.sql — sp_DUAN_KHCP_TheoDoi đọc thêm NguonChiPhi / DonGiaGio từ DUAN_PHANBO_CHIPHINHANSU (06/12/2026)
   Kèm luong_duan_ghinhan_noisuy_06-12.sql: tháng đã qua chưa có bảng lương được GHI ước tính (NguonChiPhi = 'UOCTINH') → Theo dõi kế hoạch
   hiện «Lương ước tính» (TamTinh = 2) thay vì «đã chi»; nhãn LUONG_UOC bỏ chữ «tháng đang chạy». Chỉ đổi 1 câu INSERT + 1 nhãn; còn lại giữ nguyên bản DEV = PROD (md5 C9F07C59BC9CF674CE39F0FF78EB0537).
   Phục hồi: _saoluu_sp_DUAN_KHCP_TheoDoi_truoc_luongduan_06-12.sql
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (md5 DEV = PROD)
*/

-- =====================================================================
-- khcp_luong_congno_06-12.sql — sp_DUAN_KHCP_TheoDoi: lương tháng đang chạy + tách lương tạm tính + công nợ (06/12/2026)
-- Đối chiếu «Mô tả quy trình chi phí» (DOCUMENTS/TaiChinh/DoiChieu_QuyTrinhChiPhi_06-12.md, mục E.1 + E.3).
-- Bản trước (05/12, md5 7003D084A2C26A4A03D343D5F1F198D2 DEV = PROD) ở quytrinh_chiphi_05-12.sql — muốn quay lại thì chạy lại khối SP trong tệp đó.
-- Chỉ thay SP (CREATE OR ALTER), không ghi dữ liệu. Kết quả DS thêm cột LuongTamTinh, PhaiTraNCC, PhaiThuKH; NGUON thêm LUONG_UOC, MUAHANG.
-- Trạng thái: DEV + PROD 06/12/2026.
-- =====================================================================
/* ===================================================================================================================== */
/* [06/12/2026] (khcp_luong_congno_06-12.sql)
   · LƯƠNG THÁNG ĐANG CHẠY: tháng cuối kỳ chưa có bảng lương / chưa chốt phân bổ → ước tính = giờ công đã ghi vào dự án trong tháng
     × đơn giá giờ của người ở tháng gần nhất có bảng lương (NguonChiPhi 'UOCTINH'). Lương chia 3 mức: 0 đã chi (bảng lương đã chi),
     1 tạm tính (bảng lương chưa chi), 2 ước tính. Tổng thực tế vẫn cộng đủ lương như trước; DS trả thêm LuongTamTinh.
   · CÔNG NỢ: phải trả NCC = đề xuất mua hàng đã duyệt / đã đặt / đã nhận hàng (TrangThaiId 2,4,5) chưa có phiếu chi → nguồn 'MUAHANG'
     tính vào DỰ KIẾN CHI (đã duyệt chưa chi); phải thu khách hàng = doanh thu nghiệm thu − thực thu (chỉ hiển thị, không cộng chi phí). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTuNgay              DATE = NULL,              -- mặc định 01/01/2025 (lũy kế như Điều hành tài chính)
    @iDenNgay             DATE = NULL,              -- mặc định hôm nay
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 2,                  -- 1: không thấy lương / lợi nhuận ; 2: đầy đủ
    @iUserName            VARCHAR(256) = NULL,
    @iDanhSach            NVARCHAR(MAX) = NULL      -- LIENKET: [{"DongId":"..","CongViecId":".."|null,"HeSo":1}]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @d1 DATE = ISNULL(@iTuNgay, '2025-01-01'), @d2 DATE = ISNULL(@iDenNgay, @homNay);
    IF @d2 > @homNay SET @d2 = @homNay;

    /* ---------------- LIENKET: lưu liên kết dòng kế hoạch ↔ công việc CL&SH (có lịch sử) ---------------- */
    IF @iLenh = 'LIENKET'
    BEGIN
        IF ISNULL(@iMucXem, 0) < 1 THROW 51801, N'Cần quyền cập nhật chi phí dự án.', 1;
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        SELECT TRY_CAST(JSON_VALUE(j.value, '$.DongId') AS UNIQUEIDENTIFIER) DongId,
               TRY_CAST(JSON_VALUE(j.value, '$.CongViecId') AS UNIQUEIDENTIFIER) CongViecId,
               ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.HeSo') AS FLOAT), 1) HeSo
        INTO #lk FROM OPENJSON(ISNULL(@iDanhSach, '[]')) j;
        DELETE #lk WHERE DongId IS NULL OR NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.Id = #lk.DongId);
        DELETE #lk WHERE CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM DM_CONGVIEC d WHERE d.Id = #lk.CongViecId AND d.IsDeleted = 0);
        UPDATE #lk SET HeSo = 1 WHERE HeSo <= 0;

        BEGIN TRAN;
        INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
        SELECT @lan, l.DongId, c.KeHoachId, o.CongViecId, l.CongViecId, o.HeSo, CASE WHEN l.CongViecId IS NULL THEN NULL ELSE l.HeSo END, ISNULL(@iUserName, 'system')
        FROM #lk l JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongId
        LEFT JOIN DUAN_KEHOACH_CHIPHI_CONGVIEC o ON o.DongKeHoachId = l.DongId
        WHERE ISNULL(CAST(o.CongViecId AS VARCHAR(36)), '') <> ISNULL(CAST(l.CongViecId AS VARCHAR(36)), '')
           OR (l.CongViecId IS NOT NULL AND ISNULL(o.HeSo, -1) <> l.HeSo);

        DELETE o FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o JOIN #lk l ON l.DongId = o.DongKeHoachId WHERE l.CongViecId IS NULL;
        UPDATE o SET CongViecId = l.CongViecId, HeSo = l.HeSo, NguoiSua = ISNULL(@iUserName, 'system'), NgaySua = GETDATE()
        FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o JOIN #lk l ON l.DongId = o.DongKeHoachId WHERE l.CongViecId IS NOT NULL;
        INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua)
        SELECT l.DongId, c.KeHoachId, l.CongViecId, l.HeSo, ISNULL(@iUserName, 'system')
        FROM #lk l JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongId
        WHERE l.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o WHERE o.DongKeHoachId = l.DongId);
        COMMIT;
        SELECT (SELECT COUNT(*) FROM #lk) SoDong, CAST(@lan AS VARCHAR(36)) LanId;
        RETURN;
    END

    /* ---------------- dự án được xem ---------------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, ISNULL(da.GiaTriHD, 0) GiaTriHD, da.NguoiChuTriId,
           ISNULL(da.NgayBatDau, da.KyNgay) NgayBatDau, da.ThoiGianKetThuc, da.DonViId,
           ISNULL(cdt.MaToChuc, da.ChuDauTu) ChuDauTu
    INTO #da
    FROM DUAN_QUANLYDUAN da
    LEFT JOIN DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId AND ISNULL(cdt.IsDeleted, 0) = 0
    WHERE da.IsDeleted = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));

    /* kế hoạch: phiên bản mới nhất mỗi dự án; «đã duyệt» = phiên bản duyệt mới nhất */
    ;WITH r AS (SELECT kh.*, ROW_NUMBER() OVER (PARTITION BY kh.DuAnId ORDER BY kh.PhienBan DESC, kh.NgaySua DESC) rn
                FROM DUAN_KEHOACH_CHIPHI kh WHERE ISNULL(kh.IsDeleted, 0) = 0)
    SELECT r.DuAnId, r.Id KeHoachId, r.TrangThai, r.PhienBan, r.NgayKeHoach, ISNULL(r.TongChiPhiKeHoach, 0) TongKeHoach,
           ISNULL(r.ChiPhiTrienKhai, 0) ChiPhiTrienKhai, ISNULL(r.ChiPhiThuong, 0) ChiPhiThuong
    INTO #kh FROM r JOIN #da da ON da.Id = r.DuAnId WHERE r.rn = 1;

    /* ---------------- GOIY: gợi ý liên kết theo tên/mã ---------------- */
    IF @iLenh IN ('CV', 'GOIY')
    BEGIN
        IF @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;
        DECLARE @kh UNIQUEIDENTIFIER = (SELECT KeHoachId FROM #kh);

        SELECT c.Id DongId, c.NoiDungChi, c.DVT, ISNULL(c.SoLuong, c.KhoiLuong) SoLuongKH, c.ThoiGian ThoiGianKH, c.DonGia, c.ThanhTien, c.IsDauRa,
               l.CongViecId, ISNULL(l.HeSo, 1) HeSo,
               g.Id GoiYId
        INTO #dong
        FROM DUAN_KEHOACH_CHIPHI_CHITIET c
        LEFT JOIN DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
        OUTER APPLY (SELECT TOP 1 d.Id FROM DM_CONGVIEC d
                     WHERE d.IsDeleted = 0 AND (LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(c.NoiDungChi)) OR d.Ma = LTRIM(RTRIM(c.NoiDungChi))
                                                OR N' ' + c.NoiDungChi + N' ' LIKE N'% ' + LTRIM(RTRIM(d.TenGoi)) + N' %')
                     ORDER BY CASE WHEN LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(c.NoiDungChi)) THEN 0 ELSE 1 END, LEN(d.TenGoi) DESC) g
        WHERE c.KeHoachId = @kh AND c.IsDeleted = 0;

        IF @iLenh = 'GOIY'
        BEGIN
            SELECT CAST(DongId AS VARCHAR(36)) DongId, NoiDungChi, CAST(GoiYId AS VARCHAR(36)) CongViecId, d.Ma, d.TenGoi
            FROM #dong JOIN DM_CONGVIEC d ON d.Id = #dong.GoiYId
            WHERE #dong.CongViecId IS NULL;
            RETURN;
        END

        /* thực tế theo công việc từ chấm công sản lượng (CHAMCONGNHANSUCHINHLY), lũy kế trong kỳ */
        SELECT cv.CongViecId, SUM(ISNULL(cv.KLuong, 0) + ISNULL(cv.OT_KLuong, 0)) KhoiLuong,
               SUM(ISNULL(cv.TGian, 0) + ISNULL(cv.OT_TGian, 0)) GioCong,
               SUM(ISNULL(cv.ThanhTien, 0)) ThanhTien, COUNT(DISTINCT cc.NhanSuId) SoNguoi,
               MIN(cc.NgayChamCong) TuNgay, MAX(cc.NgayChamCong) DenNgay
        INTO #tt
        FROM CHAMCONGNHANSUCHINHLY cc
        JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cv ON cv.ChamCongId = cc.Id AND ISNULL(cv.IsDeleted, 0) = 0
        WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId = @iDuAnId AND cc.NgayChamCong BETWEEN @d1 AND @d2
        GROUP BY cv.CongViecId;

        /* 1: dòng kế hoạch + thực tế công việc liên kết (nhiều dòng cùng công việc → thực tế chia theo tỷ lệ thành tiền KH) */
        ;WITH ds AS (
            SELECT d.*, SUM(d.ThanhTien) OVER (PARTITION BY d.CongViecId) TongKHCV,
                   COUNT(*) OVER (PARTITION BY d.CongViecId) SoDongCV
            FROM #dong d)
        SELECT CAST(ds.DongId AS VARCHAR(36)) DongId, ds.NoiDungChi, ds.DVT, ds.SoLuongKH, ds.DonGia, ds.ThanhTien ThanhTienKH, ds.IsDauRa,
               CAST(ds.CongViecId AS VARCHAR(36)) CongViecId, cv.Ma MaCongViec, cv.TenGoi TenCongViec, cv.DinhMuc DonViCongViec, ds.HeSo,
               CAST(ds.GoiYId AS VARCHAR(36)) GoiYId,
               CASE WHEN ds.CongViecId IS NULL THEN NULL
                    ELSE ISNULL(tt.KhoiLuong, 0) * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END / NULLIF(ds.HeSo, 0) END KhoiLuongTT,
               CASE WHEN ds.CongViecId IS NULL THEN NULL
                    ELSE ISNULL(tt.ThanhTien, 0) * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END END ThanhTienTT,
               tt.SoNguoi, tt.GioCong, tt.TuNgay, tt.DenNgay, ds.ThoiGianKH, cv.DonVi DinhMucNgay,
               CASE WHEN dtr.SoO > 0 THEN dtr.KhoiLuong * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END
                    WHEN ISNULL(ds.DonGia, 0) <= 0 OR ISNULL(ds.ThanhTien, 0) <= 0 THEN ds.SoLuongKH * ISNULL(NULLIF(ds.ThoiGianKH, 0), 1)
                    WHEN ds.DonGia < 20000 THEN ds.ThanhTien / ds.DonGia
                    WHEN ISNULL(cv.DonVi, 0) > 0 THEN ROUND(ds.ThanhTien / ds.DonGia, 2) * cv.DonVi
                    ELSE NULL END KhoiLuongKH,
               CASE WHEN dtr.SoO > 0 THEN ROUND(dtr.Cong * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END, 2)
                    WHEN ISNULL(ds.DonGia, 0) >= 20000 THEN ROUND(ISNULL(ds.ThanhTien, 0) / ds.DonGia, 2) END SoCongKH
        FROM ds
        LEFT JOIN DM_CONGVIEC cv ON cv.Id = ds.CongViecId
        LEFT JOIN #tt tt ON tt.CongViecId = ds.CongViecId
        OUTER APPLY (SELECT COUNT(*) SoO, SUM(x.KhoiLuong) KhoiLuong, SUM(q.CongQuyDoi) Cong
                     FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x
                     OUTER APPLY dbo.fn_DUAN_KHCP_DuTru_O(@iDuAnId, x.NhanSuId, x.CongViecId, x.KhoiLuong, x.DonGia, CAST(GETDATE() AS DATE)) q
                     WHERE x.DuAnId = @iDuAnId AND x.CongViecId = ds.CongViecId) dtr
        ORDER BY CASE WHEN ds.CongViecId IS NULL THEN 1 ELSE 0 END, ds.NoiDungChi;

        /* 2: công việc có sản lượng nhưng KHÔNG có trong kế hoạch (phát sinh ngoài kế hoạch) */
        SELECT CAST(tt.CongViecId AS VARCHAR(36)) CongViecId, cv.Ma MaCongViec, cv.TenGoi TenCongViec, cv.DinhMuc DonViCongViec,
               tt.KhoiLuong, tt.GioCong, tt.ThanhTien, tt.SoNguoi, tt.TuNgay, tt.DenNgay
        FROM #tt tt LEFT JOIN DM_CONGVIEC cv ON cv.Id = tt.CongViecId
        WHERE NOT EXISTS (SELECT 1 FROM #dong d WHERE d.CongViecId = tt.CongViecId)
        ORDER BY tt.ThanhTien DESC;

        /* 3: danh mục công việc CL&SH để chọn liên kết */
        SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin, DonVi, LoaiChamCongId FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;
        RETURN;
    END

    /* ---------------- chi phí thực tế (nguồn dùng chung) ---------------- */
    SELECT f.DuAnId, f.Nguon, f.NguonId, f.Ngay, f.SoTien, f.NoiDung, f.TrangThai, f.Url,
           CASE WHEN f.TrangThai LIKE N'%chưa chi%' OR f.TrangThai LIKE N'%tạm tính%' OR f.TrangThai LIKE N'%chưa quyết toán%'
                THEN 1 ELSE 0 END DuKien
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f
    WHERE f.TinhVao = 1 AND f.DuAnId IN (SELECT Id FROM #da)
    OPTION (MAXRECURSION 1000);
    /* [06/12] phải trả NCC: đề xuất mua hàng đã duyệt / đã đặt / đã nhận hàng, chưa lập phiếu chi → dự kiến chi */
    IF OBJECT_ID('dbo.DM_DEXUATMUAHANG') IS NOT NULL
        INSERT #cp (DuAnId, Nguon, NguonId, Ngay, SoTien, NoiDung, TrangThai, Url, DuKien)
        SELECT m.DuAnId, 'MUAHANG', CAST(m.Id AS VARCHAR(36)), CAST(COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) AS DATE), CAST(ISNULL(m.TongTien, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(m.SoDeXuat, N' · ', m.TieuDe), 500),
               CASE m.TrangThaiId WHEN 2 THEN N'Đã duyệt, chưa chi' WHEN 4 THEN N'Đã đặt hàng, chưa chi' ELSE N'Đã nhận hàng, chưa chi' END,
               '/KeToan/DeXuatMuaHang', 1
        FROM dbo.DM_DEXUATMUAHANG m
        WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TrangThaiId IN (2, 4, 5) AND m.PhieuChiId IS NULL AND ISNULL(m.TongTien, 0) > 0
          AND m.DuAnId IN (SELECT Id FROM #da)
          AND COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) >= @d1 AND COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) < DATEADD(DAY, 1, @d2);

    /* lương phân hệ Lương phân bổ theo giờ công (chỉ mức xem 2) — y như sp_DUAN_LaiLo_GetList */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    IF ISNULL(@iMucXem, 0) >= 2 AND @iLenh IN ('DS', 'NGUON', 'CANHBAO')
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1), @y INT, @t INT;
        /* 13/12/2026 (khcp_theodoi_nhanh_13-12.sql): các tháng phải tính lại bằng sp_DUAN_PhanBoChiPhiNhanSu_Tinh (chưa ghi phân bổ, đã có bảng lương)
           dùng chung 2 bảng tạm thay vì mỗi tháng tự tính: #pbt_gio = giờ công từng tháng (ĐÚNG truy vấn fn_DUAN_GioCong_ThongKe, tách theo tháng,
           đọc bảng công việc MỘT lần — lọc quyền theo dòng chỉ chạy một lần) · #pbt_tkns = bản chụp fn_DUAN_TaiKhoanNhanSu (Tinh nạp khi cần).
           Tinh tự nhận 2 bảng này; nơi gọi khác không có → Tinh tính như cũ. Sửa fn_DUAN_GioCong_ThongKe thì sửa cả khối dưới. */
        CREATE TABLE #pbt_gio_ky (Nam INT, Thang INT, PRIMARY KEY (Nam, Thang));
        CREATE TABLE #pbt_gio (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, DuAnId UNIQUEIDENTIFIER NULL, SoGio FLOAT NULL);
        CREATE TABLE #pbt_tkns (Stt INT IDENTITY(1,1) PRIMARY KEY, TaiKhoanId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(MAX));
        WHILE @m <= @d2
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = YEAR(@m) AND Thang = MONTH(@m) AND IsDeleted = 0)
               AND EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = YEAR(@m) AND Thang = MONTH(@m) AND IsDeleted = 0)
                INSERT #pbt_gio_ky (Nam, Thang) VALUES (YEAR(@m), MONTH(@m));
            SET @m = DATEADD(MONTH, 1, @m);
        END
        IF EXISTS (SELECT 1 FROM #pbt_gio_ky)
        BEGIN
            DECLARE @gTu DATE = (SELECT MIN(DATEFROMPARTS(Nam, Thang, 1)) FROM #pbt_gio_ky),
                    @gDen DATE = (SELECT EOMONTH(MAX(DATEFROMPARTS(Nam, Thang, 1))) FROM #pbt_gio_ky);
            SELECT CV.Id, CV.NguoiThucHienId, CV.DuAnId, CV.TrangThaiId INTO #pbt_cv
            FROM dbo.DUAN_QUANLYCONGVIEC CV WHERE ISNULL(CV.IsDeleted, 0) = 0;
            ;WITH HourSource AS
            (
                -- [01/12] dòng chi tiết OT đã sửa (HR_GIOCONG_DIEUCHINH, Cot OT_CT) → dùng số đã sửa (bản mới nhất = TOP 1 … ORDER BY Id DESC)
                SELECT CV.NguoiThucHienId AS TaiKhoanId, CV.DuAnId, COALESCE(DC.GiaTriMoi, CT.SoGioCong, 0) AS SoGio, CT.NgayHoanThanh AS Ngay
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                JOIN #pbt_cv CV ON CV.Id = CT.CongViecId
                LEFT JOIN (SELECT x.ChiTietId, x.GiaTriMoi, ROW_NUMBER() OVER (PARTITION BY x.ChiTietId ORDER BY x.Id DESC) AS rn
                           FROM dbo.HR_GIOCONG_DIEUCHINH x WHERE x.Cot = 'OT_CT' AND x.IsHieuLuc = 1 AND x.Loai = 'SUA') DC ON DC.ChiTietId = CT.Id AND DC.rn = 1
                WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6
                  AND CT.NgayHoanThanh >= @gTu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @gDen)
                UNION ALL
                SELECT CV.NguoiThucHienId, CV.DuAnId, ISNULL(LOI.SoGioFix, 0), LOI.NgayFix
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI LOI
                JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = LOI.ChiTietCongViecId
                JOIN #pbt_cv CV ON CV.Id = LOI.CongViecId
                WHERE ISNULL(LOI.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6
                  AND LOI.NgayFix >= @gTu AND LOI.NgayFix < DATEADD(DAY, 1, @gDen)
                UNION ALL
                SELECT TK.Id, CV.DuAnId, ISNULL(LOI.SoGioTest, 0), LOI.NgayTest
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI LOI
                JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = LOI.ChiTietCongViecId
                JOIN #pbt_cv CV ON CV.Id = LOI.CongViecId
                JOIN dbo.TAIKHOAN TK ON TK.UserName = LOI.NguoiTao AND TK.IsDeleted = 0
                WHERE ISNULL(LOI.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0
                  AND CT.NguoiTao <> LOI.NguoiTao
                  AND LOI.NgayTest >= @gTu AND LOI.NgayTest < DATEADD(DAY, 1, @gDen)
            ), Gop AS
            (
                SELECT YEAR(h.Ngay) AS Nam, MONTH(h.Ngay) AS Thang, h.TaiKhoanId, h.DuAnId, SUM(h.SoGio) AS SoGio
                FROM HourSource h
                WHERE h.TaiKhoanId IS NOT NULL
                  AND EXISTS (SELECT 1 FROM #pbt_gio_ky k WHERE k.Nam = YEAR(h.Ngay) AND k.Thang = MONTH(h.Ngay))
                GROUP BY YEAR(h.Ngay), MONTH(h.Ngay), h.TaiKhoanId, h.DuAnId
                HAVING SUM(h.SoGio) > 0
            )
            INSERT #pbt_gio (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, SoGio)
            SELECT g.Nam, g.Thang, m.NhanSuId, g.TaiKhoanId, g.DuAnId, g.SoGio
            FROM Gop g
            OUTER APPLY (SELECT TOP 1 x.NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() x WHERE x.TaiKhoanId = g.TaiKhoanId) m;   -- một dòng / tài khoản: gắn sau khi gộp = gắn trước
        END
        SET @m = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1);
        WHILE @m <= @d2
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                -- [06/12 luong_duan_ghinhan_noisuy] mang NguonChiPhi / DonGiaGio để tháng đã ghi ƯỚC TÍNH (NguonChiPhi = 'UOCTINH') hiện đúng mức «ước tính»
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE IF EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;
            SET @m = DATEADD(MONTH, 1, @m);
        END
        /* [06/12] tháng cuối kỳ chưa có bảng lương / chốt → ước tính theo giờ công đã ghi × đơn giá giờ tháng gần nhất có bảng lương */
        DECLARE @mc DATE = DATEFROMPARTS(YEAR(@d2), MONTH(@d2), 1);
        IF NOT EXISTS (SELECT 1 FROM #pb WHERE Nam = YEAR(@mc) AND Thang = MONTH(@mc))
        BEGIN
            DECLARE @ny INT, @nt INT;
            SELECT TOP 1 @ny = Nam, @nt = Thang FROM HR_BANGLUONG_THANG
            WHERE IsDeleted = 0 AND Nam * 12 + Thang < YEAR(@mc) * 12 + MONTH(@mc) ORDER BY Nam DESC, Thang DESC;
            IF @ny IS NOT NULL
            BEGIN
                SELECT * INTO #pbGiu FROM #pb;
                DELETE #pb;
                IF EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0)
                    INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                    FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0;
                ELSE
                    EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @ny, @iThang = @nt, @iGhi = 0;
                SELECT NhanSuId, MAX(DonGiaGio) DonGia INTO #dg FROM #pb
                WHERE NhanSuId IS NOT NULL AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 GROUP BY NhanSuId;
                DELETE #pb;
                INSERT #pb SELECT * FROM #pbGiu;
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT YEAR(@mc), MONTH(@mc), g.NhanSuId, MAX(g.TaiKhoanId), g.DuAnId, 'DUAN', SUM(g.SoGio), MAX(d.DonGia), ROUND(SUM(g.SoGio) * MAX(d.DonGia), 0), 'UOCTINH'
                FROM dbo.fn_DUAN_GioCong_ThongKe(@mc, @d2) g JOIN #dg d ON d.NhanSuId = g.NhanSuId
                WHERE g.DuAnId IS NOT NULL AND ISNULL(g.SoGio, 0) > 0
                GROUP BY g.NhanSuId, g.DuAnId;
            END
        END
    END
    SELECT DuAnId, Nam, Thang, SUM(ChiPhiPhanBo) ChiPhiLuong, SUM(SoGio) SoGio, COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) SoNguoi,
           MAX(CASE WHEN NguonChiPhi = 'UOCTINH' THEN 2 ELSE 0 END) TamTinh
    INTO #lb FROM #pb WHERE Loai = 'DUAN' AND DuAnId IN (SELECT Id FROM #da) GROUP BY DuAnId, Nam, Thang;
    /* [06/12] 0 đã chi (bảng lương tháng đã chi) · 1 tạm tính (bảng lương chưa chi) · 2 ước tính (chưa có bảng lương) */
    UPDATE l SET TamTinh = 1 FROM #lb l
    WHERE l.TamTinh = 0 AND NOT EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = l.Nam AND b.Thang = l.Thang AND b.TrangThaiDuyet = 3);

    /* ---------------- NGUON: chi tiết một dự án theo nguồn · tháng · khoản ---------------- */
    IF @iLenh = 'NGUON'
    BEGIN
        IF @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;
        -- 1: theo nguồn
        SELECT x.Nguon, x.TenNguon, SUM(x.DaChi) DaChi, SUM(x.DuKien) DuKien, SUM(x.SoKhoan) SoKhoan FROM (
            SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương chỉnh lý / chứng từ)'
                                     WHEN 'GHINHAN' THEN N'Ghi nhận chi phí thực tế / chấm công sản lượng' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                     WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                     WHEN 'DINHKY' THEN N'Định kỳ (Server/License)'
                                     WHEN 'MUAHANG' THEN N'Phải trả nhà cung cấp (mua hàng đã duyệt, chưa chi)'
                                     WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án' WHEN 'XE' THEN N'Xe công ty (chi phí phát sinh)' ELSE Nguon END TenNguon,
                   CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END DaChi, CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END DuKien, 1 SoKhoan
            FROM #cp
            UNION ALL
            SELECT 'LUONG', N'Lương nhân viên công ty (phân hệ Lương, phân bổ theo giờ công)',
                   CASE WHEN TamTinh = 0 THEN ChiPhiLuong ELSE 0 END, CASE WHEN TamTinh = 1 THEN ChiPhiLuong ELSE 0 END, 0 FROM #lb WHERE TamTinh < 2
            UNION ALL
            SELECT 'LUONG_UOC', N'Lương ước tính (tháng chưa có bảng lương: giờ đã ghi × đơn giá giờ tháng gần nhất)', 0, ChiPhiLuong, 0 FROM #lb WHERE TamTinh = 2
        ) x GROUP BY x.Nguon, x.TenNguon ORDER BY SUM(x.DaChi) + SUM(x.DuKien) DESC;
        -- 2: theo tháng
        SELECT YEAR(Ngay) Nam, MONTH(Ngay) Thang, SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi,
               SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKien, CAST(0 AS DECIMAL(18,0)) Luong
        INTO #th FROM #cp GROUP BY YEAR(Ngay), MONTH(Ngay);
        MERGE #th t USING (SELECT Nam, Thang, SUM(ChiPhiLuong) L FROM #lb GROUP BY Nam, Thang) s ON t.Nam = s.Nam AND t.Thang = s.Thang
        WHEN MATCHED THEN UPDATE SET Luong = s.L
        WHEN NOT MATCHED THEN INSERT (Nam, Thang, DaChi, DuKien, Luong) VALUES (s.Nam, s.Thang, 0, 0, s.L);
        SELECT * FROM #th ORDER BY Nam, Thang;
        -- 3: các khoản (mới nhất trước)
        SELECT TOP 500 Nguon, CAST(NguonId AS VARCHAR(50)) NguonId, Ngay, SoTien, NoiDung, TrangThai, Url, DuKien FROM #cp ORDER BY Ngay DESC;
        RETURN;
    END

    /* ---------------- tổng hợp từng dự án ---------------- */
    SELECT DuAnId, SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi, SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKienChi,
           SUM(CASE WHEN Nguon IN ('THOIVU', 'GHINHAN') THEN SoTien ELSE 0 END) NhanCongThoiVu,
           MAX(Ngay) NgayChiCuoi
    INTO #cpd FROM #cp GROUP BY DuAnId;
    SELECT DuAnId, SUM(ChiPhiLuong) ChiPhiLuong, SUM(CASE WHEN TamTinh > 0 THEN ChiPhiLuong ELSE 0 END) LuongTamTinh INTO #lbd FROM #lb GROUP BY DuAnId;
    SELECT DuAnId, SUM(SoTien) PhaiTraNCC INTO #ncc FROM #cp WHERE Nguon = 'MUAHANG' GROUP BY DuAnId;

    SELECT d.DuAnId, SUM(dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) DoanhThu
    INTO #dt FROM DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
    WHERE d.IsDeleted = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @d1 AND @d2 AND d.DuAnId IN (SELECT Id FROM #da)
    GROUP BY d.DuAnId;
    SELECT DuAnId, SUM(ISNULL(TongThu, 0)) ThucThu INTO #thu FROM TAICHINH_QUANLYTHU
    WHERE IsDeleted = 0 AND COALESCE(NgayChungTu, NgayTao) BETWEEN @d1 AND DATEADD(DAY, 1, @d2) AND DuAnId IN (SELECT Id FROM #da)
    GROUP BY DuAnId;

    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.ChuDauTu, da.NgayBatDau, da.ThoiGianKetThuc, da.GiaTriHD, da.NguoiChuTriId, da.DonViId,
           kh.KeHoachId, kh.TrangThai TrangThaiKH, kh.PhienBan, kh.NgayKeHoach,
           CASE kh.TrangThai WHEN 0 THEN N'Chưa gửi' WHEN 1 THEN N'Chờ duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Từ chối' END TrangThaiKHText,
           ISNULL(kh.TongKeHoach, 0) KeHoach,
           ISNULL(cp.DaChi, 0) DaChi, ISNULL(cp.DuKienChi, 0) DuKienChi, ISNULL(cp.NhanCongThoiVu, 0) NhanCongThoiVu,
           CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.ChiPhiLuong, 0) END ChiPhiLuong,
           ISNULL(cp.DaChi, 0) + ISNULL(cp.DuKienChi, 0) + CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.ChiPhiLuong, 0) ELSE 0 END TongThucTe,
           ISNULL(dt.DoanhThu, 0) DoanhThu, ISNULL(th.ThucThu, 0) ThucThu, cp.NgayChiCuoi,
           CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.LuongTamTinh, 0) END LuongTamTinh, ISNULL(ncc.PhaiTraNCC, 0) PhaiTraNCC,
           CASE WHEN ISNULL(dt.DoanhThu, 0) > ISNULL(th.ThucThu, 0) THEN ISNULL(dt.DoanhThu, 0) - ISNULL(th.ThucThu, 0) ELSE 0 END PhaiThuKH
    INTO #kq
    FROM #da da
    LEFT JOIN #kh kh ON kh.DuAnId = da.Id
    LEFT JOIN #cpd cp ON cp.DuAnId = da.Id
    LEFT JOIN #lbd lb ON lb.DuAnId = da.Id
    LEFT JOIN #dt dt ON dt.DuAnId = da.Id
    LEFT JOIN #thu th ON th.DuAnId = da.Id
    LEFT JOIN #ncc ncc ON ncc.DuAnId = da.Id;

    SELECT k.*,
           CASE WHEN k.KeHoach > 0 THEN ROUND(100.0 * k.TongThucTe / k.KeHoach, 1) END TyLeDung,
           CASE WHEN k.KeHoachId IS NULL AND k.TongThucTe <= 0 THEN 'CHUA_KH'
                WHEN k.KeHoachId IS NULL THEN 'PS_KHONG_KH'
                WHEN k.TongThucTe <= 0 THEN 'CHUA_PS'
                WHEN k.KeHoach > 0 AND k.TongThucTe > k.KeHoach THEN 'VUOT'
                WHEN k.KeHoach > 0 AND k.TongThucTe >= 0.8 * k.KeHoach THEN 'SAP_VUOT'
                ELSE 'TRONG_NS' END TinhTrang,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThu - k.TongThucTe END LoiNhuanThucTe,
           /* ước lợi nhuận khi kết thúc: giá trị HĐ (chưa có → doanh thu) − MAX(kế hoạch, thực tế + dự kiến) */
           CASE WHEN @iMucXem >= 2 AND (k.GiaTriHD > 0 OR k.DoanhThu > 0)
                THEN CASE WHEN k.GiaTriHD > 0 THEN k.GiaTriHD * dbo.fn_TC_TyLeCongTy(k.DuAnId) ELSE k.DoanhThu END
                     - CASE WHEN k.KeHoach > k.TongThucTe THEN k.KeHoach ELSE k.TongThucTe END END LoiNhuanUoc
    INTO #ds FROM #kq k;

    /* 11/12/2026 (khoantreo_duan_11-12.sql): TATCA — ghi MỌI dự án vào #tatca do nơi gọi tạo (sp_DUAN_KhoanTreo: phiếu tạm ứng / đề nghị
       chờ duyệt sẽ đẩy dự án đang trong kế hoạch thành vượt) — tránh INSERT…EXEC lồng. Chỉ đọc. */
    IF @iLenh = 'TATCA'
    BEGIN
        IF OBJECT_ID('tempdb..#tatca') IS NOT NULL
            INSERT #tatca (DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, TyLeDung, LoiNhuanUoc)
            SELECT CAST(DuAnId AS VARCHAR(36)), MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, TyLeDung, LoiNhuanUoc FROM #ds;
        RETURN;
    END

    IF @iLenh = 'CANHBAO'
    BEGIN
        /* nơi gọi đã tạo #cb (sp_DUAN_KHCP_CanhBao_GuiNhac) → ghi thẳng, tránh INSERT…EXEC lồng (Tinh có INSERT…EXEC bên trong) */
        IF OBJECT_ID('tempdb..#cb') IS NOT NULL
        BEGIN
            INSERT #cb (DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc, MucDo, LyDo)
            SELECT CAST(DuAnId AS VARCHAR(36)), MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc,
                   CASE TinhTrang WHEN 'VUOT' THEN 'bad' WHEN 'PS_KHONG_KH' THEN 'bad' ELSE 'warn' END,
                   CASE TinhTrang WHEN 'VUOT' THEN N'Vượt kế hoạch chi phí' WHEN 'SAP_VUOT' THEN N'Sắp vượt kế hoạch (≥ 80%)'
                                  WHEN 'PS_KHONG_KH' THEN N'Phát sinh chi phí nhưng chưa lập kế hoạch dự trù' ELSE N'Ước lỗ khi kết thúc' END
            FROM #ds WHERE TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR LoiNhuanUoc < 0;
            RETURN;
        END
        SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc,
               CASE TinhTrang WHEN 'VUOT' THEN 'bad' WHEN 'PS_KHONG_KH' THEN 'bad' ELSE 'warn' END MucDo,
               CASE TinhTrang WHEN 'VUOT' THEN N'Vượt kế hoạch chi phí'
                              WHEN 'SAP_VUOT' THEN N'Sắp vượt kế hoạch (≥ 80%)'
                              WHEN 'PS_KHONG_KH' THEN N'Phát sinh chi phí nhưng chưa lập kế hoạch dự trù'
                              ELSE N'Ước lỗ khi kết thúc' END LyDo
        FROM #ds
        WHERE TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR LoiNhuanUoc < 0
        ORDER BY CASE TinhTrang WHEN 'VUOT' THEN 0 WHEN 'PS_KHONG_KH' THEN 1 WHEN 'SAP_VUOT' THEN 2 ELSE 3 END, TongThucTe DESC;
        RETURN;
    END

    /* DS: 1 danh sách dự án · 2 tổng · 3 đếm theo tình trạng */
    SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, ChuDauTu, NgayBatDau, ThoiGianKetThuc, GiaTriHD,
           CAST(KeHoachId AS VARCHAR(36)) KeHoachId, TrangThaiKH, TrangThaiKHText, PhienBan, NgayKeHoach, KeHoach,
           DaChi, DuKienChi, NhanCongThoiVu, ChiPhiLuong, TongThucTe, TyLeDung, TinhTrang,
           CASE WHEN @iMucXem >= 1 THEN DoanhThu END DoanhThu, CASE WHEN @iMucXem >= 1 THEN ThucThu END ThucThu,
           LoiNhuanThucTe, LoiNhuanUoc, NgayChiCuoi,
           LuongTamTinh, PhaiTraNCC, CASE WHEN @iMucXem >= 1 THEN PhaiThuKH END PhaiThuKH
    FROM #ds
    WHERE NOT (TinhTrang = 'CHUA_KH' AND ThoiGianKetThuc IS NOT NULL AND ThoiGianKetThuc < DATEADD(YEAR, -1, @homNay))
    ORDER BY CASE TinhTrang WHEN 'VUOT' THEN 0 WHEN 'PS_KHONG_KH' THEN 1 WHEN 'SAP_VUOT' THEN 2 WHEN 'TRONG_NS' THEN 3 WHEN 'CHUA_PS' THEN 4 ELSE 5 END,
             TongThucTe DESC, MaDuAn;

    SELECT COUNT(*) SoDuAn, SUM(CASE WHEN KeHoachId IS NOT NULL THEN 1 ELSE 0 END) SoCoKeHoach,
           SUM(KeHoach) KeHoach, SUM(DaChi) DaChi, SUM(DuKienChi) DuKienChi, SUM(ISNULL(ChiPhiLuong, 0)) ChiPhiLuong,
           SUM(TongThucTe) TongThucTe, SUM(DoanhThu) DoanhThu, SUM(ThucThu) ThucThu,
           CASE WHEN @iMucXem >= 2 THEN SUM(DoanhThu) - SUM(TongThucTe) END LoiNhuanThucTe,
           CASE WHEN @iMucXem >= 2 THEN SUM(ISNULL(LoiNhuanUoc, 0)) END LoiNhuanUoc,
           @d1 TuNgay, @d2 DenNgay, @iMucXem MucXem,
           CASE WHEN @iMucXem >= 2 THEN SUM(ISNULL(LuongTamTinh, 0)) END LuongTamTinh, SUM(PhaiTraNCC) PhaiTraNCC, SUM(PhaiThuKH) PhaiThuKH
    FROM #ds;

    SELECT TinhTrang, COUNT(*) SoDuAn, SUM(TongThucTe) TongThucTe FROM #ds GROUP BY TinhTrang;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_TinhThang
    @Th DATE      -- nơi gọi tạo sẵn #vhDa, #vhTong (xem sp_TC_VanHanh)
AS
BEGIN
    SET NOCOUNT ON;
    SET @Th = DATEFROMPARTS(YEAR(@Th), MONTH(@Th), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th), @Cuoi DATE = EOMONTH(@Th);
    DECLARE @CachPB VARCHAR(20) = ISNULL((SELECT UPPER(JSON_VALUE(GiaTri, '$.CachPhanBo')) FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'VH_PHANBO_CPC'), 'GIO');
    IF @CachPB NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') SET @CachPB = 'GIO';
    DECLARE @Nam INT, @T INT, @NguonNc VARCHAR(10) = NULL, @ThCs DATE = @Th, @Lui INT;

    -- ---------- nhân công (sp phân bổ ghi thẳng vào #pb) ----------
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(1000),
                      Loai VARCHAR(20), SoGio FLOAT, TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0), TongChiPhiThang DECIMAL(18, 0),
                      DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @Th <= GETDATE()
    BEGIN
        SELECT @Nam = YEAR(@Th), @T = MONTH(@Th);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0)
        BEGIN
            INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi)
            SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0;
            SET @NguonNc = 'CHOT';
        END
        ELSE
        BEGIN
            EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @T, @iGhi = 0;
            SET @NguonNc = 'SONG';
        END
    END
    SELECT DuAnId, SUM(ISNULL(SoGio, 0)) SoGio, SUM(ISNULL(ChiPhiPhanBo, 0)) Nc INTO #ncda FROM #pb WHERE Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId;
    DECLARE @NcDuAn DECIMAL(18, 0) = ISNULL((SELECT SUM(Nc) FROM #ncda), 0),
            @NcNoiBo DECIMAL(18, 0) = ISNULL((SELECT SUM(ISNULL(ChiPhiPhanBo, 0)) FROM #pb WHERE Loai = 'NOIBO' OR (Loai = 'DUAN' AND DuAnId IS NULL)), 0),
            @NcBench DECIMAL(18, 0) = ISNULL((SELECT SUM(ISNULL(ChiPhiPhanBo, 0)) FROM #pb WHERE Loai = 'BENCH'), 0),
            @SoNguoi INT = (SELECT COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) FROM #pb),
            @SoTamTinh INT = (SELECT COUNT(DISTINCT p.NhanSuId) FROM #pb p WHERE p.NguonChiPhi = 'BANGLUONG' AND p.NhanSuId IS NOT NULL
                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = @Nam AND b.Thang = @T AND b.NhanSuId = p.NhanSuId AND b.TrangThaiDuyet IN (2, 3)));

    -- ---------- doanh thu ----------
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(4), SoTien DECIMAL(18, 0));
    INSERT #dt SELECT x.DuAnId, 'NT', CAST(dbo.fn_TC_DotDoanhThu(x.Id) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2;
    INSERT #dt SELECT x.DuAnId, 'THU', CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
      AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @Th AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @Th2
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU');
    INSERT #dt SELECT t.DuAnId, 'THU', ISNULL(t.TongThu, 0)
    FROM dbo.TAICHINH_QUANLYTHU t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2;
    SELECT DuAnId, SUM(CASE WHEN Loai = 'NT' THEN SoTien ELSE 0 END) NT, SUM(CASE WHEN Loai = 'THU' THEN SoTien ELSE 0 END) THU
    INTO #dtda FROM #dt WHERE DuAnId IS NOT NULL GROUP BY DuAnId;

    -- ---------- chi phí trực tiếp (nguồn dùng chung, như «Điều hành») ----------
    CREATE TABLE #tt (DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 0));
    INSERT #tt SELECT f.DuAnId, f.SoTien FROM dbo.fn_DUAN_ChiPhiThucTe(@Th, @Cuoi) f
    WHERE f.TinhVao = 1 AND f.Nguon <> 'DINHKY' AND f.DuAnId IS NOT NULL OPTION (MAXRECURSION 1000);
    INSERT #tt SELECT c.DuAnId, CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, @Th), 1), 0) AS DECIMAL(18, 0))
    FROM dbo.DUAN_CHIPHI_DINHKY c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1 AND DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1) <= @Th
      AND (c.ChuKyThang <> 0 OR DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1) = @Th) AND (c.DenNgay IS NULL OR @Th <= c.DenNgay);

    -- ---------- cơ sở phân bổ chi phí chung ----------
    CREATE TABLE #cs (DuAnId UNIQUEIDENTIFIER, CoSo FLOAT);
    IF @CachPB = 'DOANHTHU'
        INSERT #cs SELECT DuAnId, CASE WHEN NT > 0 THEN NT ELSE THU END FROM #dtda WHERE NT > 0 OR (THU > 0 AND dbo.fn_TC_DuAnTheoNghiemThu(DuAnId) = 0);
    ELSE
    BEGIN
        INSERT #cs SELECT DuAnId, CASE @CachPB WHEN 'GIO' THEN SoGio ELSE Nc END FROM #ncda WHERE (CASE @CachPB WHEN 'GIO' THEN SoGio ELSE Nc END) > 0;
        SET @Lui = 1;   -- tháng đang chạy chưa có giờ công → tạm theo cơ sở tháng gần nhất (≤ 3 tháng)
        WHILE NOT EXISTS (SELECT 1 FROM #cs) AND @Lui <= 3
        BEGIN
            SET @ThCs = DATEADD(MONTH, -@Lui, @Th);
            IF @ThCs <= GETDATE()
            BEGIN
                SELECT @Nam = YEAR(@ThCs), @T = MONTH(@ThCs);
                TRUNCATE TABLE #pb;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0)
                    INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo, NguonChiPhi FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @Nam AND Thang = @T AND IsDeleted = 0;
                ELSE
                    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @T, @iGhi = 0;
                INSERT #cs SELECT DuAnId, SUM(CASE @CachPB WHEN 'GIO' THEN ISNULL(SoGio, 0) ELSE ISNULL(ChiPhiPhanBo, 0) END)
                FROM #pb WHERE Loai = 'DUAN' AND DuAnId IS NOT NULL GROUP BY DuAnId HAVING SUM(CASE @CachPB WHEN 'GIO' THEN ISNULL(SoGio, 0) ELSE ISNULL(ChiPhiPhanBo, 0) END) > 0;
            END
            SET @Lui += 1;
        END
        IF NOT EXISTS (SELECT 1 FROM #cs) SET @ThCs = @Th;
    END

    -- ---------- phân bổ chi phí chung: dòng gắn đơn vị chia trong đơn vị (đơn vị chưa có cơ sở → toàn công ty) ----------
    SELECT c.DuAnId, d.DonViId, c.CoSo INTO #csd FROM #cs c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId;
    SELECT DonViId, SUM(SoTien) Tien INTO #nhom FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY DonViId;
    DECLARE @Sall FLOAT = (SELECT SUM(CoSo) FROM #csd);
    CREATE TABLE #pbc (DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18, 2));
    ;WITH e AS (SELECT n.DonViId NDv, n.Tien, c.DuAnId, c.CoSo FROM #nhom n JOIN #csd c ON n.DonViId IS NULL OR c.DonViId = n.DonViId),
          s AS (SELECT NDv, SUM(CoSo) S FROM e GROUP BY NDv)
    INSERT #pbc SELECT e.DuAnId, e.Tien * e.CoSo / s.S FROM e JOIN s ON (s.NDv = e.NDv OR (s.NDv IS NULL AND e.NDv IS NULL)) WHERE s.S > 0;
    INSERT #pbc SELECT c.DuAnId, n.Tien * c.CoSo / @Sall
    FROM #nhom n CROSS JOIN #csd c
    WHERE @Sall > 0 AND n.DonViId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #csd x WHERE x.DonViId = n.DonViId);

    -- ---------- kết quả theo dự án ----------
    INSERT #vhDa (DuAnId, DonViId, NghiemThu, ThucThu, DoanhThu, CpTrucTiep, NhanCong, SoGio, CoSo, CpChung)
    SELECT a.DuAnId, d.DonViId, ISNULL(dt.NT, 0), ISNULL(dt.THU, 0), CASE WHEN ISNULL(dt.NT, 0) > 0 OR dbo.fn_TC_DuAnTheoNghiemThu(a.DuAnId) = 1 THEN ISNULL(dt.NT, 0) ELSE ISNULL(dt.THU, 0) END,
           ISNULL(tt.SoTien, 0), ISNULL(nc.Nc, 0), ISNULL(nc.SoGio, 0), cs.CoSo, ISNULL(pc.SoTien, 0)
    FROM (SELECT DuAnId FROM #dtda UNION SELECT DuAnId FROM #tt UNION SELECT DuAnId FROM #ncda UNION SELECT DuAnId FROM #pbc) a
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
    LEFT JOIN #dtda dt ON dt.DuAnId = a.DuAnId
    LEFT JOIN (SELECT DuAnId, SUM(SoTien) SoTien FROM #tt GROUP BY DuAnId) tt ON tt.DuAnId = a.DuAnId
    LEFT JOIN #ncda nc ON nc.DuAnId = a.DuAnId
    LEFT JOIN #cs cs ON cs.DuAnId = a.DuAnId
    LEFT JOIN (SELECT DuAnId, SUM(SoTien) SoTien FROM #pbc GROUP BY DuAnId) pc ON pc.DuAnId = a.DuAnId;

    INSERT #vhTong (Thang, CachPhanBo, ThangCoSo, NguonNc, CpChungTong, CpChungDaPB, SoDongCpc, NcDuAn, NcNoiBo, NcBench, SoNguoi, SoTamTinh)
    SELECT @Th, @CachPB, @ThCs, @NguonNc, ISNULL((SELECT SUM(Tien) FROM #nhom), 0), ISNULL((SELECT ROUND(SUM(SoTien), 0) FROM #pbc), 0),
           (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0), @NcDuAn, @NcNoiBo, @NcBench, ISNULL(@SoNguoi, 0), ISNULL(@SoTamTinh, 0);
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh
    @Lenh VARCHAR(40),
    @Json NVARCHAR(MAX),
    @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));
    DECLARE @j NVARCHAR(MAX) = ISNULL(@Json, N'{}');
    DECLARE @Vt UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Ceo BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @Xem BIT = CASE WHEN @Ceo = 1 OR (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'dashboardtaichinhcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller')) & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @Ceo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'dashboardtaichinhcontroller') & 4 = 4 THEN 1 ELSE 0 END;
    IF @Xem = 0 THROW 51400, N'Vận hành tháng chỉ dành cho ceo / người có quyền xem «Dashboard tài chính» hoặc «Lương».', 1;
    IF @Lenh IN ('vh-cpc-luu', 'vh-cpc-xoa', 'vh-cpc-chep', 'vh-dt-luu', 'vh-phuchoi') AND @Sua = 0
        THROW 51401, N'Cần quyền Cập nhật «Dashboard tài chính» để sửa chi phí chung / doanh thu.', 1;

    DECLARE @Th DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
    IF @Th IS NULL SET @Th = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th);
    DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
    DECLARE @Cu NVARCHAR(MAX), @Moi NVARCHAR(MAX);

    /* ================= CHI PHÍ CHUNG ================= */
    IF @Lenh = 'vh-cpc-luu'
    BEGIN
        DECLARE @Khoan NVARCHAR(150) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoan'))), N'');
        DECLARE @SoTien DECIMAL(18, 0) = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@j, '$.SoTien'));
        IF @Khoan IS NULL THROW 51402, N'Chưa nhập khoản chi phí.', 1;
        IF @SoTien IS NULL OR @SoTien < 0 THROW 51403, N'Số tiền không hợp lệ.', 1;
        DECLARE @Dv UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DonViId'));
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id)
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.TC_CHIPHICHUNG SET DonViId = @Dv, Khoan = @Khoan, NoiDung = JSON_VALUE(@j, '$.NoiDung'), SoTien = @SoTien,
                   GhiChu = JSON_VALUE(@j, '$.GhiChu'), IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        END
        ELSE
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguoiTao)
            VALUES (@Id, @Th, @Dv, @Khoan, JSON_VALUE(@j, '$.NoiDung'), @SoTien, JSON_VALUE(@j, '$.GhiChu'), @u);
        END
        SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-xoa'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id AND IsDeleted = 0) THROW 51404, N'Không tìm thấy dòng chi phí chung.', 1;
        SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, 'XOA', @Cu, NULL, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-chep'   -- chép các khoản tháng trước (khoản định kỳ) sang tháng đang xem, bỏ qua khoản đã có (cùng Khoản + Nội dung + Đơn vị)
    BEGIN
        DECLARE @Tr DATE = DATEADD(MONTH, -1, @Th);
        DECLARE @chep TABLE (Id UNIQUEIDENTIFIER, Nguon UNIQUEIDENTIFIER);
        INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguonChep, NguoiTao)
        OUTPUT inserted.Id, inserted.NguonChep INTO @chep
        SELECT NEWID(), @Th, c.DonViId, c.Khoan, c.NoiDung, c.SoTien, c.GhiChu, c.Id, @u
        FROM dbo.TC_CHIPHICHUNG c
        WHERE c.Thang = @Tr AND c.IsDeleted = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG d WHERE d.Thang = @Th AND d.IsDeleted = 0 AND d.Khoan = c.Khoan
                          AND ISNULL(d.NoiDung, N'') = ISNULL(c.NoiDung, N'') AND ISNULL(d.DonViId, '00000000-0000-0000-0000-000000000000') = ISNULL(c.DonViId, '00000000-0000-0000-0000-000000000000'));
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', c.Id, @Th, 'CHEP', NULL,
               (SELECT x.Id, CONVERT(CHAR(7), x.Thang, 120) Thang, x.DonViId, x.Khoan, x.NoiDung, x.SoTien, x.GhiChu, x.IsDeleted FROM dbo.TC_CHIPHICHUNG x WHERE x.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'Chép từ tháng ' + CONVERT(CHAR(7), @Tr, 120), @u
        FROM @chep c;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM @chep) SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cauhinh'   -- đọc (không có CachPhanBo) / lưu cách phân bổ (chỉ ceo/admin)
    BEGIN
        DECLARE @Cach VARCHAR(20) = UPPER(JSON_VALUE(@j, '$.CachPhanBo'));
        IF @Cach IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51405, N'Chỉ ceo đổi được cách phân bổ chi phí chung.', 1;
            IF @Cach NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') THROW 51406, N'Cách phân bổ không hợp lệ.', 1;
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(ISNULL(GiaTri, N'{}'), '$.CachPhanBo', @Cach), NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_PHANBO_CPC';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_PHANBO_CPC', N'{"CachPhanBo":"' + @Cach + N'"}', N'Vận hành tháng: cơ sở phân bổ chi phí chung', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
            SELECT 'CAUHINH', NULL, NULL, 'CAUHINH', @Cu, GiaTri, @LyDo, @u FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
        END
        SELECT (SELECT ISNULL(JSON_VALUE(GiaTri, '$.CachPhanBo'), 'GIO') CachPhanBo, @Ceo LaCeo FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- doanh thu tháng theo dự án (cùng quy tắc «Điều hành»): dùng cho vh-cpc-ds (cơ sở DOANHTHU) và vh-dt-ds ---------- */
    /* ---------- số của tháng: MỘT nơi tính (sp_TC_VanHanh_TinhThang) cho chi phí chung / doanh thu / lời lãi ---------- */
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds', 'vh-xuhuong')   -- vh-lailo / báo cáo tự tạo bảng riêng trong sp_TC_VanHanh_LaiLoJson (không trùng tên lồng nhau)
    BEGIN
    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    END
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds')
        EXEC dbo.sp_TC_VanHanh_TinhThang @Th;

    IF @Lenh = 'vh-cpc-ds'
    BEGIN
        DECLARE @Tong DECIMAL(18, 0), @DaPB DECIMAL(18, 0), @CachPB VARCHAR(20), @ThCs DATE;
        SELECT @Tong = CpChungTong, @DaPB = CpChungDaPB, @CachPB = CachPhanBo, @ThCs = ThangCoSo FROM #vhTong;
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @CachPB CachPhanBo, CONVERT(CHAR(7), @ThCs, 120) ThangCoSo, @Sua QuyenSua, @Ceo LaCeo,
                       @Tong Tong, @DaPB DaPhanBo, @Tong - @DaPB ChuaPhanBo,
                       ISNULL((SELECT SUM(SoTien) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0), 0) ThangTruoc,
                       (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0) SoDongThangTruoc,
                       (SELECT c.Id, c.Khoan, c.NoiDung, c.SoTien, c.DonViId, dv.TenGoi TenDonVi, c.GhiChu, ISNULL(c.NguoiSua, c.NguoiTao) NguoiSua,
                               CONVERT(VARCHAR(16), ISNULL(c.NgaySua, c.NgayTao), 120) NgaySua, CASE WHEN c.NguonChep IS NULL THEN 0 ELSE 1 END DaChep
                        FROM dbo.TC_CHIPHICHUNG c LEFT JOIN dbo.DM_DONVI dv ON dv.Id = c.DonViId
                        WHERE c.Thang = @Th AND c.IsDeleted = 0 ORDER BY c.Khoan, c.NoiDung FOR JSON PATH) Dong,
                       (SELECT Khoan, SUM(SoTien) SoTien, COUNT(*) SoDong FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY Khoan ORDER BY SUM(SoTien) DESC FOR JSON PATH) TheoKhoan,
                       (SELECT p.DuAnId, d.MaDuAn, d.TenDuAn, ROUND(p.CoSo, 2) CoSo,
                               CAST(ROUND(100.0 * p.CpChung / NULLIF(@Tong, 0), 1) AS DECIMAL(6, 1)) TyLe, CAST(ROUND(p.CpChung, 0) AS DECIMAL(18, 0)) SoTien
                        FROM #vhDa p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                        WHERE p.CpChung > 0 ORDER BY p.CpChung DESC FOR JSON PATH) PhanBo,
                       (SELECT Id, TenGoi FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi FOR JSON PATH) DonVi,
                       (SELECT DISTINCT TOP 50 Khoan FROM dbo.TC_CHIPHICHUNG WHERE IsDeleted = 0 ORDER BY Khoan FOR JSON PATH) KhoanDaDung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= DOANH THU ================= */
    IF @Lenh = 'vh-dt-ds'
    BEGIN
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @Sua QuyenSua,
                       ISNULL((SELECT SUM(NghiemThu) FROM #vhDa), 0) NghiemThu, ISNULL((SELECT SUM(ThucThu) FROM #vhDa), 0) ThucThu, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0) DoanhThu,
                       (SELECT x.Id, x.DuAnId, d.MaDuAn, d.TenDuAn, x.HopDongId, h.SoHopDong, h.TenHopDong, x.SoDot, x.TenDot,
                               CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, ISNULL(x.MaTienTe, h.MaTienTe) MaTienTe,
                               CONVERT(CHAR(10), x.NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), x.NgayNghiemThu, 120) NgayNghiemThu, CONVERT(CHAR(10), x.NgayThucTe, 120) NgayThucTe,
                               x.DaThanhToan, CONVERT(CHAR(10), x.NgayXuatHoaDon, 120) NgayXuatHoaDon, x.SoHoaDon, x.GhiChu,
                               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu'
                                    WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu'
                                    WHEN x.NgayDuKien < CAST(GETDATE() AS DATE) THEN CASE WHEN dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN N'Quá hạn' ELSE N'Quá ngày kế hoạch, chưa nghiệm thu' END ELSE N'Chưa đến hạn' END TrangThai,
                               CASE WHEN COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2 THEN 1
                                    WHEN x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2 THEN 1 ELSE 0 END TrongThang,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU') THEN 1 ELSE 0 END CoPhieuThu
                        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
                        WHERE ISNULL(x.IsDeleted, 0) = 0
                          AND ((COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2)
                               OR (x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2)
                               OR (ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND (x.NgayDuKien IS NULL OR x.NgayDuKien < @Th2)))
                        ORDER BY CASE WHEN ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL THEN 0 ELSE 1 END, x.NgayDuKien, d.MaDuAn, x.SoDot FOR JSON PATH) Dot,
                       (SELECT t.Id, d.MaDuAn, d.TenDuAn, CONVERT(CHAR(10), COALESCE(t.NgayChungTu, t.NgayTao), 120) Ngay, ISNULL(t.TongThu, 0) SoTien, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 300) NoiDung
                        FROM dbo.TAICHINH_QUANLYTHU t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2
                        ORDER BY COALESCE(t.NgayChungTu, t.NgayTao) FOR JSON PATH) PhieuThu,
                       (SELECT h.Id, h.DuAnId, d.MaDuAn, d.TenDuAn, h.SoHopDong, h.TenHopDong, CAST(ISNULL(h.GiaTriHopDong, 0) AS DECIMAL(18, 0)) GiaTri, h.MaTienTe,
                               ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.HopDongId = h.Id AND ISNULL(x.IsDeleted, 0) = 0), 0) DotCuoi
                        FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                        WHERE ISNULL(h.IsDeleted, 0) = 0 ORDER BY d.MaDuAn, h.SoHopDong FOR JSON PATH) HopDong,
                       -- dự án có chi phí trong tháng (trực tiếp hoặc nhân công) nhưng CHƯA có doanh thu nào (đợt thanh toán / phiếu thu) → gợi ý nhập
                       (SELECT c.DuAnId, d.MaDuAn, d.TenDuAn, CAST(c.CpTrucTiep + c.NhanCong AS DECIMAL(18, 0)) ChiPhi,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = c.DuAnId AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END CoHopDong
                        FROM #vhDa c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                        WHERE c.CpTrucTiep + c.NhanCong > 0
                          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = c.DuAnId AND ISNULL(x.IsDeleted, 0) = 0)
                          AND NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYTHU t WHERE t.DuAnId = c.DuAnId AND ISNULL(t.IsDeleted, 0) = 0)
                        ORDER BY c.CpTrucTiep + c.NhanCong DESC FOR JSON PATH) ThieuDoanhThu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= ĐỢT 6: LỜI LÃI VẬN HÀNH · XU HƯỚNG · BÁO CÁO ĐỊNH KỲ ================= */
    IF @Lenh = 'vh-lailo'
    BEGIN
        DECLARE @LL NVARCHAR(MAX);
        EXEC dbo.sp_TC_VanHanh_LaiLoJson @Th, @LL OUTPUT;
        SELECT JSON_MODIFY(JSON_MODIFY(@LL, '$.LaCeo', CAST(@Ceo AS BIT)), '$.QuyenSua', CAST(@Sua AS BIT)) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-xuhuong'   -- tính theo nút (nặng: mỗi tháng một lượt tính) — N tháng kết thúc ở tháng đang xem
    BEGIN
        DECLARE @SoTh INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoThang')), 6), @k INT, @Tk DATE;
        IF @SoTh < 2 SET @SoTh = 2; IF @SoTh > 12 SET @SoTh = 12;
        CREATE TABLE #xh (Thang DATE, DoanhThu DECIMAL(18, 0), CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), CpChung DECIMAL(18, 0), SoTamTinh INT);
        SET @k = @SoTh - 1;
        WHILE @k >= 0
        BEGIN
            SET @Tk = DATEADD(MONTH, -@k, @Th);
            TRUNCATE TABLE #vhDa; TRUNCATE TABLE #vhTong;
            EXEC dbo.sp_TC_VanHanh_TinhThang @Tk;
            INSERT #xh SELECT @Tk, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0), ISNULL((SELECT SUM(CpTrucTiep) FROM #vhDa), 0),
                              t.NcDuAn + t.NcNoiBo + t.NcBench, t.CpChungTong, t.SoTamTinh FROM #vhTong t;
            SET @k -= 1;
        END
        SELECT (SELECT CONVERT(CHAR(7), Thang, 120) Thang, DoanhThu, CpTrucTiep, NhanCong, CpChung, DoanhThu - CpTrucTiep - NhanCong - CpChung LoiNhuan, SoTamTinh
                FROM #xh ORDER BY Thang FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-cauhinh'   -- đọc / lưu cấu hình báo cáo định kỳ (lưu: chỉ ceo)
    BEGIN
        IF JSON_QUERY(@j, '$.CauHinh') IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51412, N'Chỉ ceo đổi được cấu hình báo cáo định kỳ.', 1;
            DECLARE @ch NVARCHAR(MAX) = JSON_QUERY(@j, '$.CauHinh');
            DECLARE @chMoi NVARCHAR(MAX) = (SELECT CAST(CASE WHEN JSON_VALUE(@ch, '$.Bat') = 'false' THEN 0 ELSE 1 END AS BIT) Bat,
                                                   JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(t.Id AS VARCHAR(36)) + '"', ',') + ']'
                                                                      FROM OPENJSON(@ch, '$.NguoiNhan') x JOIN dbo.TAIKHOAN t ON t.Id = TRY_CAST(x.value AS UNIQUEIDENTIFIER)), '[]')) NguoiNhan,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) BETWEEN 1 AND 28 THEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) ELSE 5 END NgayThang,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) BETWEEN 0 AND 23 THEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) ELSE 8 END Gio,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.HangTuan') = 'false' THEN 0 ELSE 1 END AS BIT) HangTuan,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.Email') = 'false' THEN 0 ELSE 1 END AS BIT) Email
                                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @chMoi, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_BAOCAO';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_BAOCAO', @chMoi, N'Vận hành tháng: báo cáo lời lãi định kỳ', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi) VALUES ('CAUHINH', NULL, NULL, 'CAUHINH', @Cu, @chMoi, N'Báo cáo định kỳ', @u);
        END
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO' AND ISJSON(GiaTri) = 1), N'{}')) CauHinh, @Ceo LaCeo,
                       (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, CASE WHEN NULLIF(LTRIM(t.Email), '') IS NULL THEN 0 ELSE 1 END CoEmail
                        FROM dbo.TAIKHOAN t WHERE @Ceo = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.UserName NOT LIKE N'ns:%'
                        ORDER BY t.Ten, t.HoLot FOR JSON PATH) TaiKhoan,
                       (SELECT TOP 10 g.Khoa, CONVERT(VARCHAR(16), MAX(g.NgayGui), 120) NgayGui, COUNT(*) SoNguoi, SUM(CASE WHEN g.NgayEmail IS NOT NULL AND g.EmailLoi IS NULL THEN 1 ELSE 0 END) SoThu,
                               MAX(g.EmailLoi) EmailLoi
                        FROM dbo.TC_VANHANH_GUI g GROUP BY g.Khoa ORDER BY MAX(g.NgayGui) DESC FOR JSON PATH) LanGui
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-gui'   -- «Gửi ngay» báo cáo tháng đang xem cho người nhận (chuông ngay; thư gửi ở lượt BE kế tiếp)
    BEGIN
        IF @Ceo = 0 THROW 51413, N'Chỉ ceo gửi được báo cáo định kỳ.', 1;
        EXEC dbo.sp_TC_VanHanh_BaoCao_Gui @iCheDo = 'GUINGAY', @iChiGhi = 1, @iNguoi = @u, @iThang = @Th;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan()) SoNguoi,
                       (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan() WHERE Email IS NOT NULL) SoCoEmail FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-dt-luu'   -- sửa đợt thanh toán có sẵn (Id) hoặc thêm đợt mới vào hợp đồng (HopDongId)
    BEGIN
        DECLARE @Hd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.HopDongId'));
        DECLARE @DtTien FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.SoTien'));
        DECLARE @NNT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayNghiemThu'), '')),
                @NTT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayThucTe'), '')),
                @NDK DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayDuKien'), '')),
                @NHD DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayXuatHoaDon'), ''));
        DECLARE @DaTT BIT = CASE WHEN @NTT IS NOT NULL THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.DaThanhToan')), 0) END;
        IF @DtTien IS NULL OR @DtTien < 0 THROW 51407, N'Số tiền đợt thanh toán không hợp lệ.', 1;
        IF @Id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0) THROW 51408, N'Không tìm thấy đợt thanh toán.', 1;
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), TenDot), SoTien = @DtTien, NgayDuKien = @NDK, NgayNghiemThu = @NNT, NgayThucTe = @NTT,
                DaThanhToan = @DaTT, NgayXuatHoaDon = @NHD, SoHoaDon = NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), GhiChu = JSON_VALUE(@j, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Id;
        END
        ELSE
        BEGIN
            DECLARE @HdDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @Hd AND ISNULL(IsDeleted, 0) = 0);
            IF @HdDa IS NULL THROW 51409, N'Chọn hợp đồng để thêm đợt thanh toán.', 1;
            SET @Id = NEWID();
            INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, NgayDuKien, NgayNghiemThu, NgayThucTe, DaThanhToan, NgayXuatHoaDon, SoHoaDon, GhiChu, NguoiTao)
            VALUES (@Id, @Hd, @HdDa, ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE HopDongId = @Hd AND ISNULL(IsDeleted, 0) = 0), 0) + 1,
                    ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), N'Đợt thanh toán'), @DtTien, @NDK, @NNT, @NTT, @DaTT, @NHD, NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), JSON_VALUE(@j, '$.GhiChu'), LEFT(@u, 50));
        END
        SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                              CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                       FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES ('DT', @Id, @Th, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u);
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= LỊCH SỬ + PHỤC HỒI THEO LẦN ================= */
    IF @Lenh = 'vh-ls'
    BEGIN
        SELECT (SELECT TOP 300 l.Id, l.Bang, l.BanGhiId, CONVERT(CHAR(7), l.Thang, 120) Thang, l.HanhDong, l.DuLieuCu, l.DuLieuMoi, l.LyDo, l.Nguoi,
                       CONVERT(VARCHAR(16), l.Ngay, 120) Ngay
                FROM dbo.TC_VANHANH_LS l
                WHERE (@Id IS NOT NULL AND l.BanGhiId = @Id)
                   OR (@Id IS NULL AND (l.Thang = @Th OR l.Bang = 'CAUHINH') AND (JSON_VALUE(@j, '$.Bang') IS NULL OR l.Bang = JSON_VALUE(@j, '$.Bang')))
                ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-phuchoi'   -- đưa bản ghi về trạng thái TRƯỚC lần thay đổi LsId (DuLieuCu); lần THEM/CHEP → xoá mềm (CPC)
    BEGIN
        DECLARE @Ls BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LsId'));
        DECLARE @Bang VARCHAR(20), @Bg UNIQUEIDENTIFIER, @Old NVARCHAR(MAX), @Hdg VARCHAR(20), @LsTh DATE;
        SELECT @Bang = Bang, @Bg = BanGhiId, @Old = DuLieuCu, @Hdg = HanhDong, @LsTh = Thang FROM dbo.TC_VANHANH_LS WHERE Id = @Ls;
        IF @Bang IS NULL OR @Bang NOT IN ('CPC', 'DT') THROW 51410, N'Không tìm thấy lần thay đổi để phục hồi.', 1;
        IF @Bang = 'DT' AND @Old IS NULL THROW 51411, N'Đợt thanh toán thêm mới không phục hồi về «chưa có» tại đây — xoá đợt ở màn Hợp đồng.', 1;
        IF @Bang = 'CPC'
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            IF @Old IS NULL
                UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Bg;
            ELSE
                UPDATE dbo.TC_CHIPHICHUNG SET DonViId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Old, '$.DonViId')), Khoan = JSON_VALUE(@Old, '$.Khoan'),
                       NoiDung = JSON_VALUE(@Old, '$.NoiDung'), SoTien = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@Old, '$.SoTien')), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                       IsDeleted = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.IsDeleted')), 0), NgaySua = GETDATE(), NguoiSua = @u
                WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        ELSE
        BEGIN
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = JSON_VALUE(@Old, '$.TenDot'), SoTien = TRY_CONVERT(FLOAT, JSON_VALUE(@Old, '$.SoTien')),
                NgayDuKien = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayDuKien')), NgayNghiemThu = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayNghiemThu')),
                NgayThucTe = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayThucTe')), DaThanhToan = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.DaThanhToan')), 0),
                NgayXuatHoaDon = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayXuatHoaDon')), SoHoaDon = JSON_VALUE(@Old, '$.SoHoaDon'), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                  CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                           FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES (@Bang, @Bg, @LsTh, 'PHUCHOI', @Cu, @Moi, ISNULL(@LyDo, N'Phục hồi về trước lần #' + CAST(@Ls AS NVARCHAR(20))), @u);
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51499, N'Lệnh vận hành không hợp lệ.', 1;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* Lời lãi một tháng dạng JSON (màn «Lời lãi» + báo cáo định kỳ dùng chung) — gồm cảnh báo. */
CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh_LaiLoJson
    @Th DATE,
    @Json NVARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @Th = DATEFROMPARTS(YEAR(@Th), MONTH(@Th), 1);
    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    EXEC dbo.sp_TC_VanHanh_TinhThang @Th;

    SELECT a.*, d.MaDuAn, d.TenDuAn, dv.TenGoi TenDonVi,
           CAST(a.DoanhThu - a.CpTrucTiep - a.NhanCong - ROUND(a.CpChung, 0) AS DECIMAL(18, 0)) LoiNhuan,
           CAST(a.DoanhThu - a.CpTrucTiep - a.NhanCong AS DECIMAL(18, 0)) LaiGop,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = a.DuAnId AND ISNULL(x.IsDeleted, 0) = 0)
                  OR EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYTHU t WHERE t.DuAnId = a.DuAnId AND ISNULL(t.IsDeleted, 0) = 0) THEN 1 ELSE 0 END CoDoanhThu
    INTO #kq FROM #vhDa a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = a.DonViId;

    DECLARE @DT DECIMAL(18, 0), @TT DECIMAL(18, 0), @NC DECIMAL(18, 0), @CPC DECIMAL(18, 0), @LN DECIMAL(18, 0), @NcTong DECIMAL(18, 0);
    SELECT @DT = ISNULL(SUM(DoanhThu), 0), @TT = ISNULL(SUM(CpTrucTiep), 0) FROM #kq;
    SELECT @NcTong = NcDuAn + NcNoiBo + NcBench, @CPC = CpChungTong FROM #vhTong;
    SET @LN = @DT - @TT - ISNULL(@NcTong, 0) - ISNULL(@CPC, 0);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    -- ---------- cảnh báo (Muc: bad / warn / info) ----------
    CREATE TABLE #cb (ThuTu INT, Muc VARCHAR(5), Ma VARCHAR(20), NoiDung NVARCHAR(500), DuAnId UNIQUEIDENTIFIER NULL, Url VARCHAR(200) NULL);
    IF @LN < 0 AND (@DT > 0 OR @TT + @NcTong + @CPC > 0)
        INSERT #cb VALUES (1, 'bad', 'LO_CONGTY', N'Công ty lỗ ' + dbo.fn_TC_Tien(-@LN) + N' trong tháng', NULL, NULL);
    INSERT #cb SELECT 2, 'bad', 'LO_DUAN', CONCAT(N'Dự án ', MaDuAn, N' lỗ ', dbo.fn_TC_Tien(-LoiNhuan), N' (doanh thu ', dbo.fn_TC_Tien(DoanhThu), N')'), DuAnId, '/DashBoardTaiChinh/Index#tai-chinh-du-an'
    FROM #kq WHERE DoanhThu > 0 AND LoiNhuan < 0;
    INSERT #cb SELECT 3, 'warn', 'BIEN_THAP', CONCAT(N'Dự án ', MaDuAn, N' biên lợi nhuận chỉ ', FORMAT(100.0 * LoiNhuan / DoanhThu, 'N1'), N'%'), DuAnId, '/DashBoardTaiChinh/Index#tai-chinh-du-an'
    FROM #kq WHERE DoanhThu > 0 AND LoiNhuan >= 0 AND LoiNhuan < DoanhThu * 0.1;
    INSERT #cb SELECT 4, 'warn', 'KHONG_DT', CONCAT(COUNT(*), N' dự án có chi phí ', dbo.fn_TC_Tien(SUM(CpTrucTiep + NhanCong)), N' nhưng chưa có doanh thu / hợp đồng nào'), NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM #kq WHERE CoDoanhThu = 0 AND CpTrucTiep + NhanCong > 0 HAVING COUNT(*) > 0;
    INSERT #cb SELECT 5, 'warn', 'BENCH_CAO', CONCAT(N'Nhân công chờ việc (BENCH) ', dbo.fn_TC_Tien(NcBench), N' = ', FORMAT(100.0 * NcBench / NULLIF(NcDuAn + NcNoiBo + NcBench, 0), 'N0'), N'% chi phí nhân công'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc'
    FROM #vhTong WHERE NcBench > 0.3 * (NcDuAn + NcNoiBo + NcBench);
    INSERT #cb SELECT 6, 'info', 'NC_TAMTINH', CONCAT(SoTamTinh, N' người chưa duyệt lương tháng — nhân công đang là số tạm tính'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc'
    FROM #vhTong WHERE SoTamTinh > 0;
    -- công tháng (bảng công đợt 3 HR_CONG_THANG): việc cần làm để giờ công / nhân công đúng
    IF OBJECT_ID('dbo.HR_CONG_THANG') IS NOT NULL
    BEGIN
        DECLARE @ThNay DATE = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1), @CgN INT, @CgTr INT, @CgNg INT, @CgCc INT, @CgLe INT;
        SELECT @CgN = COUNT(*), @CgTr = SUM(ThieuRa), @CgNg = SUM(CASE WHEN ThieuRa > 0 THEN 1 ELSE 0 END),
               @CgCc = SUM(CASE WHEN TrangThai < 3 THEN 1 ELSE 0 END), @CgLe = SUM(CASE WHEN LechSauChot = 1 THEN 1 ELSE 0 END)
        FROM dbo.HR_CONG_THANG WHERE Thang = @Th;
        IF @CgN = 0 AND @Th <= @ThNay
            INSERT #cb VALUES (6, 'warn', 'CONG_CHUATH', N'Chưa tổng hợp bảng công tháng — giờ công / nhân công chưa có căn cứ', NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
        IF @CgTr > 0
            INSERT #cb VALUES (6, 'warn', 'CONG_THIEURA', CONCAT(@CgTr, N' lượt thiếu giờ ra (', @CgNg, N' người) — giờ công chưa đúng'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
        IF @CgCc > 0 AND @Th < @ThNay
            INSERT #cb VALUES (6, 'info', 'CONG_CHUACHOT', CONCAT(@CgCc, N'/', @CgN, N' người chưa chốt công tháng'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
        IF @CgLe > 0
            INSERT #cb VALUES (6, 'warn', 'CONG_LECH', CONCAT(@CgLe, N' người có dữ liệu chấm công đổi sau khi duyệt / chốt'), NULL, '/ChamCongChinhLy?chamnhanh=1&tab=bc');
    END
    INSERT #cb SELECT 7, 'info', 'CPC_TRONG', N'Chưa nhập chi phí chung của tháng', NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM #vhTong WHERE SoDongCpc = 0 AND Thang <= @HomNay;
    INSERT #cb SELECT 8, 'warn', 'CPC_CHUAPB', CONCAT(N'Chi phí chung ', dbo.fn_TC_Tien(CpChungTong - CpChungDaPB), N' chưa phân bổ được vào dự án (chưa có cơ sở)'), NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM #vhTong WHERE CpChungTong - CpChungDaPB > 1000;
    INSERT #cb SELECT 9, 'warn', 'DT_QUAHAN', CONCAT(COUNT(*), N' đợt thanh toán quá hạn chưa thu · ', dbo.fn_TC_Tien(SUM(ISNULL(x.SoTien, 0)))), NULL, '/DashBoardTaiChinh/Index#van-hanh'
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND x.NgayDuKien < @HomNay AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1
    HAVING COUNT(*) > 0;

    SET @Json = (SELECT CONVERT(CHAR(7), t.Thang, 120) Thang, t.CachPhanBo, CONVERT(CHAR(7), t.ThangCoSo, 120) ThangCoSo, t.NguonNc, t.SoNguoi, t.SoTamTinh,
                        CASE WHEN t.Thang > @HomNay THEN N'TUONGLAI' WHEN t.Thang = DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) THEN N'DANGCHAY' ELSE N'DAQUA' END KyThang,
                        @DT DoanhThu, (SELECT SUM(NghiemThu) FROM #kq) NghiemThu, (SELECT SUM(ThucThu) FROM #kq) ThucThu,
                        @TT CpTrucTiep, t.NcDuAn, t.NcNoiBo, t.NcBench, @NcTong NhanCong, @CPC CpChung, t.CpChungDaPB,
                        @TT + ISNULL(@NcTong, 0) + ISNULL(@CPC, 0) TongChiPhi, @LN LoiNhuan,
                        CAST(CASE WHEN @DT > 0 THEN 100.0 * @LN / @DT END AS DECIMAL(9, 1)) BienLN,
                        (SELECT DuAnId, MaDuAn, TenDuAn, ISNULL(TenDonVi, N'Chưa gắn đơn vị') TenDonVi, DoanhThu, NghiemThu, ThucThu, CpTrucTiep, NhanCong, CAST(ROUND(CpChung, 0) AS DECIMAL(18, 0)) CpChung,
                                LaiGop, LoiNhuan, CAST(CASE WHEN DoanhThu > 0 THEN 100.0 * LoiNhuan / DoanhThu END AS DECIMAL(9, 1)) Bien, CoDoanhThu
                         FROM #kq ORDER BY LoiNhuan FOR JSON PATH) DuAn,
                        (SELECT ISNULL(TenDonVi, N'Chưa gắn đơn vị') TenDonVi, COUNT(*) SoDuAn, SUM(DoanhThu) DoanhThu, SUM(CpTrucTiep) CpTrucTiep, SUM(NhanCong) NhanCong,
                                CAST(ROUND(SUM(CpChung), 0) AS DECIMAL(18, 0)) CpChung, SUM(LoiNhuan) LoiNhuan
                         FROM #kq GROUP BY TenDonVi ORDER BY SUM(DoanhThu) DESC FOR JSON PATH) DonVi,
                        (SELECT Muc, Ma, NoiDung, DuAnId, Url FROM #cb ORDER BY ThuTu, NoiDung FOR JSON PATH) CanhBao
                 FROM #vhTong t FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* dieuhanh_taichinh_xemtheo_11-12.sql — sp_DUAN_DieuHanhTaiChinh thêm @iPhamVi «Xem theo» (Tài chính › Tổng quan › Điều hành), chủ dự án chọn 11/12 khuya.
   Idempotent. Bản trước md5 B6AC9BB9 (DEV = PROD) — phục hồi: dieuhanh_taichinh_truoc_xemtheo_11-12.sql.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (không chọn Xem theo = như cũ) · PROD chưa */
/* ===================================================================================================================
   ĐỌC — 9 kết quả (9 = «Xem theo», thêm 11/12 khuya):
     1 TỔNG      (1 dòng)           2 DỰ ÁN (mỗi dự án 1 dòng)        3 THÁNG (dòng tiền trong kỳ)
     4 NHẮC VIỆC (cảnh báo + nhắc)   5 KHOẢN (chi tiết thu/chi trong kỳ — khi chọn 1 dự án)
     6 NHÂN CÔNG theo người (khi chọn 1 dự án, mức xem 2)          7 ĐỢT THU theo hợp đồng (khi chọn 1 dự án)
     8 CÔNG NỢ (phải thu / phải trả / tạm ứng chưa hoàn ứng, tuổi nợ — tại thời điểm hiện tại)
   Mức xem như sp_DUAN_LaiLo_GetList: 0 = không xem tiền; 1 = doanh thu + chi phí ngoài lương; 2 = đầy đủ (lương, LN, thưởng)
   Kỳ = [@iTuNgay, @iDenNgay]; LŨY KẾ = từ @iLuyKeTu đến @iDenNgay (so ngân sách, phải thu, quỹ thưởng); KỲ TRƯỚC = cùng độ dài liền trước.
   =================================================================================================================== */
/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh
    @iTuNgay DATE, @iDenNgay DATE,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem INT = 2,
    @iLuyKeTu DATE = '2025-01-01',
    @iPhamVi VARCHAR(10) = NULL      -- 11/12 khuya «Xem theo»: 'TOI' (dự án tôi chủ trì / quản lý chấm công) · 'PHONG' (tôi + người tôi quản lý trực tiếp chủ trì) · NULL = như cũ
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay < @iTuNgay BEGIN DECLARE @tmp DATE = @iTuNgay; SET @iTuNgay = @iDenNgay; SET @iDenNgay = @tmp; END;
    DECLARE @e DATE = DATEADD(DAY, 1, @iDenNgay);                               -- cuối kỳ (không gồm)
    DECLARE @len INT = DATEDIFF(DAY, @iTuNgay, @iDenNgay) + 1;
    DECLARE @p1 DATE = DATEADD(DAY, -@len, @iTuNgay), @p2 DATE = @iTuNgay;       -- kỳ trước [@p1, @p2)
    DECLARE @lk1 DATE = CASE WHEN @iLuyKeTu < @p1 THEN @iLuyKeTu ELSE @p1 END;   -- đầu dữ liệu cần đọc
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @iDenNgay, NULL);

    /* ---------- 11/12/2026 khuya — «Xem theo» (chủ dự án chọn «Tổng quan Tài chính theo vai»): chỉ THU HẸP trong phạm vi được xem, quyền / mức xem tiền không đổi ---------- */
    DECLARE @nsMe UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);
    DECLARE @nv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE @iTaiKhoanId IS NOT NULL AND t.NguoiQuanLyId = @iTaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0
        UNION SELECT x.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE @iTaiKhoanId IS NOT NULL AND x.NguoiQuanLyId = @iTaiKhoanId AND ISNULL(x.IsDeleted, 0) = 0 AND x.TaiKhoanId IS NOT NULL;
    DECLARE @daToi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @daToi SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE @iTaiKhoanId IS NOT NULL AND ISNULL(d.IsDeleted, 0) = 0
        AND (d.NguoiChuTriId = @iTaiKhoanId OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                                                                 AND ISNULL(CAST(q.HetHan AS DATE), '99991231') >= @homNay)));
    DECLARE @coToi BIT = CASE WHEN EXISTS (SELECT 1 FROM @daToi) THEN 1 ELSE 0 END, @coPhong BIT = CASE WHEN EXISTS (SELECT 1 FROM @nv) THEN 1 ELSE 0 END;
    SET @iPhamVi = UPPER(NULLIF(LTRIM(RTRIM(@iPhamVi)), ''));
    IF NOT ((@iPhamVi = 'TOI' AND @coToi = 1) OR (@iPhamVi = 'PHONG' AND @coPhong = 1)) SET @iPhamVi = NULL;

    /* ---------- dự án được xem ---------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId, ISNULL(da.TienDo, 0) TienDo, da.ThoiGianKetThuc, da.BaoHanh_DenNgay,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHDDuAn,
           LTRIM(RTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N''))) ChuTri
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId))
      AND (@iPhamVi IS NULL
           OR (@iPhamVi = 'TOI' AND da.Id IN (SELECT Id FROM @daToi))
           OR (@iPhamVi = 'PHONG' AND (da.NguoiChuTriId = @iTaiKhoanId OR da.NguoiChuTriId IN (SELECT Id FROM @nv))));
    CREATE UNIQUE CLUSTERED INDEX IX_da ON #da (Id);

    /* ---------- các khoản CHI (đã ghi nhận) ---------- */
    CREATE TABLE #cp (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Nguon VARCHAR(10), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL, TrangThai NVARCHAR(100) NULL);

    -- nhân công nội bộ (lương phân bổ theo giờ công) — chỉ mức 2
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0),
        TongChiPhiThang DECIMAL(18, 0), DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @iMucXem >= 2
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1), @mCuoi DATE = DATEFROMPARTS(YEAR(@iDenNgay), MONTH(@iDenNgay), 1), @y INT, @t INT;
        IF @mCuoi > DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1) SET @mCuoi = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);   -- tháng tương lai chưa có lương
        WHILE @m <= @mCuoi
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;   -- tự ghi vào #pb
            SET @m = DATEADD(MONTH, 1, @m);
        END
        INSERT #cp (DuAnId, Ngay, Nguon, SoTien, NoiDung)
        SELECT p.DuAnId, DATEFROMPARTS(p.Nam, p.Thang, 1), 'NC', SUM(ISNULL(p.ChiPhiPhanBo, 0)),
               CONCAT(N'Lương phân bổ T', p.Thang, N'/', p.Nam, N' · ', COUNT(DISTINCT COALESCE(p.NhanSuId, p.TaiKhoanId)), N' người · ', FORMAT(SUM(ISNULL(p.SoGio, 0)), 'N1'), N' giờ')
        FROM #pb p JOIN #da d ON d.Id = p.DuAnId
        WHERE p.Loai = 'DUAN'
        GROUP BY p.DuAnId, p.Nam, p.Thang;
        -- 10/12/2026: giảm trừ truy thu cuối năm đã thu (fn_DUAN_TruyThuGiamTru) — dòng âm nhân công theo tháng truy thu, như Lãi lỗ / Kế hoạch chi phí
        INSERT #cp (DuAnId, Ngay, Nguon, SoTien, NoiDung)
        SELECT g.DuAnId, DATEFROMPARTS(g.Nam, g.Thang, 1), 'NC', -SUM(g.SoTien),
               CONCAT(N'Giảm trừ nhắc nhở chấm công T', g.Thang, N'/', g.Nam, N' (đã thu) · ', COUNT(DISTINCT g.TaiKhoanId), N' người')
        FROM dbo.fn_DUAN_TruyThuGiamTru() g JOIN #da d ON d.Id = g.DuAnId
        WHERE DATEFROMPARTS(g.Nam, g.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1) AND @mCuoi
        GROUP BY g.DuAnId, g.Nam, g.Thang;
    END

    IF @iMucXem >= 1
    BEGIN
        -- 03/12/2026: mọi khoản chi thực tế từ NGUỒN DÙNG CHUNG fn_DUAN_ChiPhiThucTe (như Lãi/lỗ) — thay 4 khối tự cộng bảng.
        -- Mã hiển thị giữ nguyên: CTV (tự chi + chứng từ thời vụ + ghi nhận thực tế + QLDA 360, có ghi chú nguồn) · DNTT · CTP · CHI. Định kỳ giữ khối riêng bên dưới.
        INSERT #cp SELECT f.DuAnId, f.Ngay,
               CASE f.Nguon WHEN 'DNTT' THEN 'DNTT' WHEN 'CONGTAC' THEN 'CTP' WHEN 'PHIEUCHI' THEN 'CHI' ELSE 'CTV' END,
               f.SoTien, TRY_CAST(f.NguonId AS UNIQUEIDENTIFIER),
               LEFT(CASE f.Nguon WHEN 'THOIVU' THEN N'[Chứng từ thời vụ] ' WHEN 'GHINHAN' THEN N'[Ghi nhận thực tế] ' WHEN 'THUCHIEN' THEN N'[QLDA 360] ' WHEN 'TAISAN' THEN N'[Tài sản giao dự án] ' WHEN 'XE' THEN N'[Xe công ty] ' ELSE N'' END + ISNULL(f.NoiDung, N''), 500),
               CASE WHEN f.Nguon = 'TUCHI' THEN NULL ELSE f.TrangThai END
        FROM dbo.fn_DUAN_ChiPhiThucTe(@lk1, DATEADD(DAY, -1, @e)) f JOIN #da d ON d.Id = f.DuAnId
        WHERE f.TinhVao = 1 AND f.Nguon <> 'DINHKY'
        OPTION (MAXRECURSION 1000);
        -- server / license định kỳ: phân bổ đều theo tháng (chu kỳ 0 = một lần vào tháng bắt đầu)
        ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
        INSERT #cp SELECT c.DuAnId, th.T, 'DK',
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END
                          * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)), c.Id, NULL, NULL
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN #da d ON d.Id = c.DuAnId
        JOIN th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
               AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1))
               AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
        OPTION (MAXRECURSION 400);
    END
    CREATE CLUSTERED INDEX IX_cp ON #cp (DuAnId, Ngay);

    /* ---------- DOANH THU / THU ---------- */
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Loai VARCHAR(4), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL);
    IF @iMucXem >= 1
    BEGIN
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayNghiemThu, x.NgayThucTe) AS DATE), 'NT',
               CAST(dbo.fn_TC_DotDoanhThu(x.Id) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0)),
               x.Id, x.TenDot
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @lk1 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @e;
        -- đợt thu đã thu (có ngày thu thực tế / đã thanh toán) mà chưa có phiếu thu liên kết (KT_HOPDONG_THUTRUOC) → thực thu
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) AS DATE), 'THU',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)),
               x.Id, CONCAT(N'Đợt thu: ', x.TenDot)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @lk1 AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @e
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU');
        INSERT #dt SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS DATE), 'THU', ISNULL(t.TongThu, 0), t.Id, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 500)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da d ON d.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @lk1 AND COALESCE(t.NgayChungTu, t.NgayTao) < @e;
    END

    /* ---------- ngân sách (kế hoạch chi phí mới nhất, ưu tiên đã duyệt) · hợp đồng · chờ duyệt · tỷ lệ thưởng ---------- */
    SELECT k.DuAnId, k.Id KeHoachId, CAST(ISNULL(k.TongChiPhiKeHoach, 0) AS DECIMAL(18, 0)) NganSach, CAST(ISNULL(k.ChiPhiThuong, 0) AS DECIMAL(18, 0)) ThuongKeHoach,
           k.TrangThai TrangThaiKeHoach, k.PhienBan
    INTO #ns
    FROM (SELECT k.*, ROW_NUMBER() OVER (PARTITION BY k.DuAnId ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, k.PhienBan DESC, k.NgayKeHoach DESC, k.NgayTao DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI k JOIN #da d ON d.Id = k.DuAnId WHERE ISNULL(k.IsDeleted, 0) = 0) k
    WHERE k.rn = 1;

    SELECT h.DuAnId, CAST(SUM(ISNULL(h.GiaTriHopDong, 0) * COALESCE(h.TyGia, dbo.fn_TyGia(h.MaTienTe, h.NgayKy), 1)) AS DECIMAL(18, 0)) GiaTri, COUNT(*) SoHD
    INTO #hd FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN #da d ON d.Id = h.DuAnId WHERE ISNULL(h.IsDeleted, 0) = 0 GROUP BY h.DuAnId;

    SELECT DuAnId, SUM(SoTien) SoTien, COUNT(*) SoPhieu INTO #cd FROM (
        SELECT x.DuAnId, ISNULL(x.SoTienThanhToan, 0) SoTien FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0
        UNION ALL
        SELECT u.DuAnId, ISNULL(u.SoTienTamUng, 0) FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0
    ) z GROUP BY DuAnId;

    /* ---------- tổng hợp theo dự án ---------- */
    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.ChuTri, d.NguoiChuTriId, d.TienDo, d.ThoiGianKetThuc, d.BaoHanh_DenNgay,
           CASE WHEN ISNULL(h.GiaTri, 0) > 0 THEN h.GiaTri ELSE d.GiaTriHDDuAn END GiaTriHD, ISNULL(h.SoHD, 0) SoHopDong,
           ns.KeHoachId, ISNULL(ns.NganSach, 0) NganSach, ISNULL(ns.ThuongKeHoach, 0) ThuongKeHoach, ns.TrangThaiKeHoach,
           -- kỳ
           ISNULL(k.NT, 0) NghiemThuKy, ISNULL(k.THU, 0) ThucThuKy,
           ISNULL(k.NC, 0) NhanCongKy, ISNULL(k.CTV, 0) CTVKy, ISNULL(k.DNTT, 0) DeNghiTTKy, ISNULL(k.CTP, 0) CongTacPhiKy, ISNULL(k.CHI, 0) PhieuChiKy, ISNULL(k.DK, 0) DinhKyKy,
           ISNULL(k.NC, 0) + ISNULL(k.CTV, 0) + ISNULL(k.DNTT, 0) + ISNULL(k.CTP, 0) + ISNULL(k.CHI, 0) + ISNULL(k.DK, 0) ChiPhiKy,
           ISNULL(kt.CP, 0) ChiPhiKyTruoc, ISNULL(kt.DT, 0) DoanhThuKyTruoc,
           -- lũy kế
           ISNULL(l.NT, 0) NghiemThuLK, ISNULL(l.THU, 0) ThucThuLK, ISNULL(l.CP, 0) ChiPhiLK,
           ISNULL(cd.SoTien, 0) ChoDuyet, ISNULL(cd.SoPhieu, 0) SoPhieuChoDuyet,
           ISNULL(g.SoGio, 0) SoGioKy,
           COALESCE(qt.TyLe, @tlMd) TyLeThuong, CASE WHEN qt.TyLe IS NULL THEN 0 ELSE 1 END TyLeThuongRieng
    INTO #kq
    FROM #da d
    LEFT JOIN #hd h ON h.DuAnId = d.Id
    LEFT JOIN #ns ns ON ns.DuAnId = d.Id
    LEFT JOIN #cd cd ON cd.DuAnId = d.Id
    OUTER APPLY (SELECT SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END) NC, SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END) CTV,
                        SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END) DNTT, SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END) CTP,
                        SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END) CHI, SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END) DK,
                        (SELECT SUM(CASE WHEN r.Loai = 'NT' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) NT,
                        (SELECT SUM(CASE WHEN r.Loai = 'THU' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) THU
                 FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iTuNgay AND c.Ngay < @e) k
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @p1 AND c.Ngay < @p2) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @p1 AND r.Ngay < @p2 AND r.Loai = 'NT') DT) kt
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iLuyKeTu) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'NT') NT,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'THU') THU) l
    OUTER APPLY (SELECT SUM(p.SoGio) SoGio FROM #pb p WHERE p.DuAnId = d.Id AND p.Loai = 'DUAN' AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e) g
    OUTER APPLY (SELECT dbo.fn_THUONG_TyLeTrichRieng(d.Id, @iDenNgay) TyLe) qt;

    -- chỉ giữ dự án có số liệu (hoặc đang xem 1 dự án)
    DELETE FROM #kq WHERE @iDuAnId IS NULL AND GiaTriHD = 0 AND NganSach = 0 AND ChiPhiLK = 0 AND NghiemThuLK = 0 AND ThucThuLK = 0 AND ChoDuyet = 0 AND ChiPhiKyTruoc = 0;

    -- đợt thu quá hạn / đến hạn (cho sức khỏe + nhắc)
    SELECT x.Id, x.DuAnId, x.TenDot, x.SoDot, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(x.NgayDuKien AS DATE) NgayDuKien, CASE WHEN dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN DATEDIFF(DAY, x.NgayDuKien, @homNay) END TreNgay   -- 16/12: chưa nghiệm thu / chưa đề nghị thanh toán thì chưa phải nợ quá hạn
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #kq k ON k.DuAnId = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND x.NgayDuKien IS NOT NULL AND x.NgayDuKien < DATEADD(DAY, 8, @homNay);

    /* chỉ số dẫn xuất (doanh thu ghi nhận = nghiệm thu, chưa có nghiệm thu thì lấy thực thu) */
    SELECT k.*,
           CASE WHEN k.NghiemThuKy > 0 OR dbo.fn_TC_DuAnTheoNghiemThu(k.DuAnId) = 1 THEN k.NghiemThuKy ELSE k.ThucThuKy END DoanhThuKy,
           CASE WHEN k.NghiemThuLK > 0 OR dbo.fn_TC_DuAnTheoNghiemThu(k.DuAnId) = 1 THEN k.NghiemThuLK ELSE k.ThucThuLK END DoanhThuLK,
           CASE WHEN k.NghiemThuLK > k.ThucThuLK THEN k.NghiemThuLK - k.ThucThuLK ELSE 0 END PhaiThu,
           CASE WHEN k.NganSach > 0 THEN ROUND(100.0 * k.ChiPhiLK / k.NganSach, 1) END TyLeNganSach,
           CASE WHEN k.TienDo >= 5 AND k.TienDo <= 100 THEN CAST(ROUND(k.ChiPhiLK * 100.0 / k.TienDo, 0) AS DECIMAL(18, 0)) END DuBaoChiPhi,
           (SELECT COUNT(*) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) SoDotQuaHan,
           (SELECT SUM(o.SoTien) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) TienDotQuaHan
    INTO #kq2 FROM #kq k;

    SELECT k.*,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuKy - k.ChiPhiKy END LoiNhuanKy,
           CASE WHEN @iMucXem >= 2 AND k.DoanhThuKy <> 0 THEN ROUND(100.0 * (k.DoanhThuKy - k.ChiPhiKy) / k.DoanhThuKy, 1) END BienLoiNhuanKy,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuLK - k.ChiPhiLK END LoiNhuanLK,
           CASE WHEN @iMucXem >= 2 AND k.DuBaoChiPhi IS NOT NULL AND k.GiaTriHD > 0 THEN k.GiaTriHD * dbo.fn_TC_TyLeCongTy(k.DuAnId) - k.DuBaoChiPhi END DuBaoLoiNhuan,
           CASE WHEN @iMucXem >= 2 THEN CAST(ROUND(CASE WHEN k.DoanhThuLK - k.ChiPhiLK > 0 THEN (k.DoanhThuLK - k.ChiPhiLK) * k.TyLeThuong / 100.0 ELSE 0 END, 0) AS DECIMAL(18, 0)) END QuyThuong,
           CASE WHEN k.ChiPhiKyTruoc > 0 THEN ROUND(100.0 * (k.ChiPhiKy - k.ChiPhiKyTruoc) / k.ChiPhiKyTruoc, 1) END TangChiPhi
    INTO #kq3 FROM #kq2 k;

    /* đèn sức khỏe: Đỏ / Vàng / Xanh + lý do */
    SELECT k.*,
           CASE WHEN (@iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.TyLeNganSach >= 100 OR (@iMucXem >= 2 AND k.DuBaoLoiNhuan < 0) OR k.SoDotQuaHan > 0 THEN 'DO'
                WHEN k.TyLeNganSach >= 80 OR (k.ChiPhiLK > 0 AND k.DoanhThuLK = 0) OR k.ChoDuyet > 0 OR (k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0) THEN 'VANG'
                ELSE 'XANH' END SucKhoe,
           STUFF(CONCAT(
                CASE WHEN @iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N' · Đang lỗ' END,
                CASE WHEN k.TyLeNganSach >= 100 THEN CONCAT(N' · Vượt ngân sách (', FORMAT(k.TyLeNganSach, 'N0'), N'%)') WHEN k.TyLeNganSach >= 80 THEN CONCAT(N' · Đã dùng ', FORMAT(k.TyLeNganSach, 'N0'), N'% ngân sách') END,
                CASE WHEN @iMucXem >= 2 AND k.DuBaoLoiNhuan < 0 THEN N' · Dự báo lỗ khi hoàn thành' END,
                CASE WHEN k.SoDotQuaHan > 0 THEN CONCAT(N' · ', k.SoDotQuaHan, N' đợt thu quá hạn') END,
                CASE WHEN k.ChiPhiLK > 0 AND k.DoanhThuLK = 0 THEN N' · Có chi, chưa có doanh thu' END,
                CASE WHEN k.ChoDuyet > 0 THEN CONCAT(N' · ', k.SoPhieuChoDuyet, N' phiếu chờ duyệt') END,
                CASE WHEN k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0 THEN N' · Quá hạn kết thúc' END), 1, 3, N'') LyDo
    INTO #kq4 FROM #kq3 k;

    /* ===== 1. TỔNG ===== */
    SELECT COUNT(*) SoDuAn,
           SUM(CASE WHEN SucKhoe = 'DO' THEN 1 ELSE 0 END) SoDo, SUM(CASE WHEN SucKhoe = 'VANG' THEN 1 ELSE 0 END) SoVang, SUM(CASE WHEN SucKhoe = 'XANH' THEN 1 ELSE 0 END) SoXanh,
           SUM(GiaTriHD) GiaTriHD, SUM(NganSach) NganSach, SUM(DoanhThuKy) DoanhThuKy, SUM(ThucThuKy) ThucThuKy,
           SUM(NhanCongKy) NhanCongKy, SUM(CTVKy) CTVKy, SUM(DeNghiTTKy) DeNghiTTKy, SUM(CongTacPhiKy) CongTacPhiKy, SUM(PhieuChiKy) PhieuChiKy, SUM(DinhKyKy) DinhKyKy,
           SUM(ChiPhiKy) ChiPhiKy, SUM(ChiPhiKyTruoc) ChiPhiKyTruoc, SUM(DoanhThuKyTruoc) DoanhThuKyTruoc,
           SUM(LoiNhuanKy) LoiNhuanKy, CASE WHEN SUM(DoanhThuKy) <> 0 AND @iMucXem >= 2 THEN ROUND(100.0 * SUM(LoiNhuanKy) / SUM(DoanhThuKy), 1) END BienLoiNhuanKy,
           SUM(DoanhThuLK) DoanhThuLK, SUM(ThucThuLK) ThucThuLK, SUM(ChiPhiLK) ChiPhiLK, SUM(LoiNhuanLK) LoiNhuanLK, SUM(PhaiThu) PhaiThu,
           SUM(ChoDuyet) ChoDuyet, SUM(SoPhieuChoDuyet) SoPhieuChoDuyet, SUM(QuyThuong) QuyThuong, SUM(ThuongKeHoach) ThuongKeHoach, SUM(SoGioKy) SoGioKy,
           CASE WHEN SUM(SoGioKy) > 0 AND @iMucXem >= 2 THEN ROUND(SUM(NhanCongKy) / SUM(SoGioKy), 0) END ChiPhiMoiGio,
           @iMucXem MucXem, @tlMd TyLeThuongMacDinh, @iTuNgay TuNgay, @iDenNgay DenNgay, @p1 KyTruocTu, DATEADD(DAY, -1, @p2) KyTruocDen, @iLuyKeTu LuyKeTu
    FROM #kq4;

    /* ===== 2. DỰ ÁN ===== */
    SELECT * FROM #kq4
    ORDER BY CASE SucKhoe WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, ChiPhiKy DESC, ChiPhiLK DESC;

    /* ===== 3. THÁNG (dòng tiền trong kỳ) ===== */
    ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
    SELECT YEAR(th.T) Nam, MONTH(th.T) Thang,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'NT' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) NghiemThu,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'THU' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) ThucThu,
           ISNULL(SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END), 0) NhanCong, ISNULL(SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END), 0) CTV,
           ISNULL(SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END), 0) DeNghiTT, ISNULL(SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END), 0) CongTacPhi,
           ISNULL(SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END), 0) PhieuChi, ISNULL(SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END), 0) DinhKy,
           ISNULL(SUM(c.SoTien), 0) ChiPhi
    FROM th
    LEFT JOIN (SELECT c.* FROM #cp c JOIN #kq4 k ON k.DuAnId = c.DuAnId) c ON c.Ngay >= th.T AND c.Ngay < DATEADD(MONTH, 1, th.T) AND c.Ngay >= @iTuNgay AND c.Ngay < @e
    GROUP BY th.T ORDER BY th.T
    OPTION (MAXRECURSION 400);

    /* ===== 4. NHẮC VIỆC / CẢNH BÁO ===== */
    CREATE TABLE #nhac (Loai VARCHAR(30), MucDo VARCHAR(6), DuAnId UNIQUEIDENTIFIER NULL, MaDuAn NVARCHAR(255) NULL, TenDuAn NVARCHAR(MAX) NULL,
                        TieuDe NVARCHAR(300), NoiDung NVARCHAR(1000), SoTien DECIMAL(18, 0) NULL, Han DATE NULL, SoNgay INT NULL,
                        NguonId UNIQUEIDENTIFIER NULL, Url NVARCHAR(300) NULL);
    IF @iMucXem >= 1
    BEGIN
        -- đề nghị thanh toán chờ duyệt
        INSERT #nhac SELECT 'DNTT_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đề nghị thanh toán chờ duyệt · ', ISNULL(x.NguoiDeNghi, N'')),
               CONCAT(LEFT(ISNULL(x.LyDo, x.GhiChu), 200), N' — chờ ', DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), N' ngày (bước ', ISNULL(x.Level, 1), N')'),
               ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
        -- tạm ứng chờ duyệt
        INSERT #nhac SELECT 'TU_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chờ duyệt · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — chờ ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0;
        -- đã duyệt, chưa chi
        INSERT #nhac SELECT 'DNTT_CHUACHI', 'CAM', x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đã duyệt, chưa chi · ', ISNULL(x.NguoiDeNghi, N'')),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 300), ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE),
               DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND ISNULL(x.TrangThaiChiId, 0) <> 1;
        -- tạm ứng đã chi > 30 ngày chưa quyết toán
        INSERT #nhac SELECT 'TU_CHUAQT', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 60 THEN 'DO' ELSE 'CAM' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chưa quyết toán · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — đã ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyThanhToanTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
          AND DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 30
          AND NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0);
        -- đợt thu hợp đồng quá hạn / đến hạn trong 7 ngày
        INSERT #nhac SELECT 'DOT_THU', CASE WHEN o.TreNgay > 0 THEN 'DO' ELSE 'CAM' END, o.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN o.TreNgay > 0 THEN CONCAT(N'Đợt thu quá hạn ', o.TreNgay, N' ngày') WHEN o.NgayDuKien < @homNay THEN CONCAT(N'Quá ngày kế hoạch thu ', FORMAT(o.NgayDuKien, 'dd/MM'), N' — chưa nghiệm thu') ELSE CONCAT(N'Đợt thu đến hạn ', FORMAT(o.NgayDuKien, 'dd/MM')) END,
               CONCAT(N'Đợt ', ISNULL(CAST(o.SoDot AS NVARCHAR(10)), N''), N' ', ISNULL(o.TenDot, N''), N' — chưa thu'), o.SoTien, o.NgayDuKien, o.TreNgay, o.Id, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #dot o JOIN #kq4 k ON k.DuAnId = o.DuAnId;
        -- dự án: vượt / sát ngân sách
        INSERT #nhac SELECT 'VUOT_NS', CASE WHEN k.TyLeNganSach >= 100 THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.TyLeNganSach >= 100 THEN N'Vượt ngân sách' ELSE N'Sắp hết ngân sách' END,
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' / ngân sách ', FORMAT(k.NganSach, 'N0'), N' (', FORMAT(k.TyLeNganSach, 'N0'), N'%)'),
               k.ChiPhiLK - k.NganSach, NULL, NULL, k.KeHoachId, '/KeHoachChiPhi/Index'
        FROM #kq4 k WHERE k.TyLeNganSach >= 80;
        -- dự án lỗ / dự báo lỗ (mức 2)
        INSERT #nhac SELECT 'LO', 'DO', k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N'Dự án đang lỗ' ELSE N'Dự báo lỗ khi hoàn thành' END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN CONCAT(N'Doanh thu ', FORMAT(k.DoanhThuLK, 'N0'), N' · chi phí ', FORMAT(k.ChiPhiLK, 'N0'))
                    ELSE CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' → ước ', FORMAT(k.DuBaoChiPhi, 'N0'), N' trên HĐ ', FORMAT(k.GiaTriHD, 'N0')) END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN k.LoiNhuanLK ELSE k.DuBaoLoiNhuan END, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE @iMucXem >= 2 AND ((k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.DuBaoLoiNhuan < 0);
        -- có chi nhưng chưa có thu (nhắc thu tiền)
        INSERT #nhac SELECT 'CHI_CHUA_THU', 'CAM', k.DuAnId, k.MaDuAn, k.TenDuAn, N'Đã chi nhưng chưa có doanh thu / thu',
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), CASE WHEN k.GiaTriHD > 0 THEN CONCAT(N' · HĐ ', FORMAT(k.GiaTriHD, 'N0')) ELSE N' · chưa có giá trị HĐ' END, N' — lập đợt thu / nghiệm thu'),
               k.ChiPhiLK, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE k.ChiPhiKy > 0 AND k.DoanhThuLK = 0;   -- chỉ dự án có chi trong kỳ (đang chạy)
        -- hợp đồng / dự án sắp hết hạn hoặc quá hạn kết thúc
        INSERT #nhac SELECT 'DA_HETHAN', CASE WHEN k.ThoiGianKetThuc < @homNay THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.ThoiGianKetThuc < @homNay THEN CONCAT(N'Quá hạn kết thúc ', DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), N' ngày') ELSE CONCAT(N'Sắp hết hạn ', FORMAT(k.ThoiGianKetThuc, 'dd/MM/yyyy')) END,
               CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% — gia hạn hoặc nghiệm thu, thanh lý'), NULL, CAST(k.ThoiGianKetThuc AS DATE),
               DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.TienDo < 100 AND k.ThoiGianKetThuc IS NOT NULL AND k.ThoiGianKetThuc < DATEADD(DAY, 31, @homNay) AND k.ThoiGianKetThuc > DATEADD(DAY, -365, @homNay)
          AND (k.ChiPhiKy > 0 OR k.ChoDuyet > 0);   -- chỉ dự án còn phát sinh
        -- bảo hành sắp hết
        INSERT #nhac SELECT 'DA_BAOHANH', 'XANH', k.DuAnId, k.MaDuAn, k.TenDuAn, CONCAT(N'Bảo hành hết hạn ', FORMAT(k.BaoHanh_DenNgay, 'dd/MM/yyyy')),
               N'Rà soát thu hồi bảo lãnh bảo hành / thanh lý hợp đồng', NULL, CAST(k.BaoHanh_DenNgay AS DATE), DATEDIFF(DAY, k.BaoHanh_DenNgay, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.BaoHanh_DenNgay BETWEEN @homNay AND DATEADD(DAY, 30, @homNay);
    END
    SELECT n.*, CONCAT(n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36)))) Khoa,
           -- đã gửi nhắc hôm nay chưa (chống gửi trùng)
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36))))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay,
           (SELECT STRING_AGG(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N', ') FROM dbo.fn_DUAN_DH_NguoiNhan(n.Loai, n.NguonId, n.DuAnId) f JOIN dbo.TAIKHOAN t ON t.Id = f.UserId) NguoiNhan
    FROM #nhac n
    ORDER BY CASE n.MucDo WHEN 'DO' THEN 0 WHEN 'CAM' THEN 1 ELSE 2 END, ABS(ISNULL(n.SoTien, 0)) DESC;

    /* ===== 5. KHOẢN THU/CHI trong kỳ (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL
        SELECT TOP 2000 x.* FROM (
            SELECT c.Ngay, c.Nguon, CAST(-c.SoTien AS DECIMAL(18, 0)) SoTien, c.NguonId, c.NoiDung, c.TrangThai FROM #cp c WHERE c.DuAnId = @iDuAnId AND c.Ngay >= @iTuNgay AND c.Ngay < @e
            UNION ALL
            SELECT r.Ngay, r.Loai, r.SoTien, r.NguonId, r.NoiDung, NULL FROM #dt r WHERE r.DuAnId = @iDuAnId AND r.Ngay >= @iTuNgay AND r.Ngay < @e
        ) x ORDER BY x.Ngay DESC;
    ELSE SELECT TOP 0 CAST(NULL AS DATE) Ngay, CAST(NULL AS VARCHAR(10)) Nguon, CAST(NULL AS DECIMAL(18, 0)) SoTien, CAST(NULL AS UNIQUEIDENTIFIER) NguonId, CAST(NULL AS NVARCHAR(500)) NoiDung, CAST(NULL AS NVARCHAR(100)) TrangThai;

    /* ===== 6. NHÂN CÔNG theo người trong kỳ (1 dự án, mức 2) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 2
        SELECT COALESCE(n.HoTen, m.HoTen, p.HoTen) HoTen, SUM(ISNULL(p.SoGio, 0)) SoGio, SUM(ISNULL(p.ChiPhiPhanBo, 0)) ChiPhi,
               CASE WHEN SUM(ISNULL(p.SoGio, 0)) > 0 THEN ROUND(SUM(ISNULL(p.ChiPhiPhanBo, 0)) / SUM(p.SoGio), 0) END DonGiaGio
        FROM #pb p
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId
        LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = p.TaiKhoanId AND p.NhanSuId IS NULL
        WHERE p.Loai = 'DUAN' AND p.DuAnId = @iDuAnId AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e
        GROUP BY COALESCE(n.HoTen, m.HoTen, p.HoTen)
        ORDER BY ChiPhi DESC;
    ELSE SELECT TOP 0 CAST(NULL AS NVARCHAR(255)) HoTen, CAST(NULL AS FLOAT) SoGio, CAST(NULL AS DECIMAL(18, 0)) ChiPhi, CAST(NULL AS DECIMAL(18, 0)) DonGiaGio;

    /* ===== 7. ĐỢT THU theo hợp đồng (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 1
        SELECT x.Id, x.HopDongId, h.SoHopDong, x.SoDot, x.TenDot, x.MocDieuKien, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, x.TyLePhanTram,
               CAST(x.NgayDuKien AS DATE) NgayDuKien, x.NgayNghiemThu, CAST(x.NgayThucTe AS DATE) NgayThucTe, x.DaThanhToan, x.SoHoaDon, x.NgayXuatHoaDon, x.GhiChu,
               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu' WHEN x.NgayDuKien < @homNay THEN CASE WHEN dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN N'Quá hạn' ELSE N'Quá ngày kế hoạch, chưa nghiệm thu' END WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu' ELSE N'Chưa đến hạn' END TrangThai
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
        ORDER BY ISNULL(x.SoDot, 999), x.NgayDuKien;
    ELSE SELECT TOP 0 CAST(NULL AS UNIQUEIDENTIFIER) Id;

    /* ===== 8. CÔNG NỢ (03/12/2026): phải thu khách hàng · phải trả · tạm ứng chưa hoàn ứng — tuổi nợ theo hạn ===== */
    IF @iMucXem >= 1
    BEGIN
        SELECT z.*, CASE WHEN z.Han IS NULL OR z.Han >= @homNay THEN 'CHUADEN' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 30 THEN 'D30'
                         WHEN DATEDIFF(DAY, z.Han, @homNay) <= 60 THEN 'D60' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 90 THEN 'D90' ELSE 'TREN90' END TuoiNo,
               CASE WHEN z.Han < @homNay THEN DATEDIFF(DAY, z.Han, @homNay) END SoNgayQuaHan,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                      AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', z.LoaiNhac, '|', CAST(z.NguonId AS VARCHAR(36)))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay
        FROM (
            -- phải thu: đợt thu hợp đồng chưa thu (đã nghiệm thu = đến hạn đòi tiền)
            SELECT CASE WHEN dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN 'PHAITHU' ELSE 'KHTHU' END Nhom, 'DOT_THU' LoaiNhac,   -- 16/12: KHTHU = mới là kế hoạch thu, chưa phải công nợ
                   x.DuAnId, d.MaDuAn, d.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) DoiTuong,
                   CONCAT(N'Đợt ', x.SoDot, N' · ', ISNULL(x.TenDot, N''), CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N' · đã nghiệm thu' END) NoiDung,
                   CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE) Han, x.Id NguonId, '/DashBoardTaiChinh/Index#dieu-hanh' Url,
                   CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu' WHEN dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN N'Đã đề nghị thanh toán, chưa thu' ELSE N'Chưa nghiệm thu' END TrangThai
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId
            WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
            UNION ALL
            -- phải trả: đề nghị thanh toán đã duyệt chưa chi + đang chờ duyệt (cam kết chi)
            SELECT 'PHAITRA', CASE WHEN x.IsDuyet = 1 THEN 'DNTT_CHUACHI' ELSE 'DNTT_CHODUYET' END, x.DuAnId, d.MaDuAn, d.TenDuAn,
                   CONCAT(ISNULL(x.NguoiDeNghi, N''), CASE WHEN x.BoPhan IS NOT NULL THEN CONCAT(N' · ', x.BoPhan) END), LEFT(ISNULL(x.LyDo, x.GhiChu), 300),
                   CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), x.Id, '/QuanLyDeNghiThanhToan/Index',
                   CASE WHEN x.IsDuyet = 1 THEN N'Đã duyệt, chưa chi' ELSE N'Chờ duyệt' END
            FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            WHERE ISNULL(x.isDeleted, 0) = 0 AND (ISNULL(x.IsDuyet, 0) = 0 OR ISNULL(x.TrangThaiChiId, 0) <> 1)
            UNION ALL
            -- tạm ứng đã chi, chưa hoàn ứng hết (nhân viên còn nợ công ty) — hạn hoàn ứng 30 ngày
            SELECT 'TAMUNG', 'TU_CHUAQT', u.DuAnId, d.MaDuAn, d.TenDuAn, u.NguoiYeuCau, LEFT(u.LyDo, 300),
                   CAST(ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) AS DECIMAL(18, 0)), CAST(DATEADD(DAY, 30, COALESCE(u.NgayTamUng, u.NgayTao)) AS DATE), u.Id, '/QuanLyThanhToanTamUng/Index',
                   CASE WHEN qt.SoQT IS NULL THEN N'Chưa quyết toán' ELSE N'Quyết toán một phần' END
            FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
            OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
            WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
              AND ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) > 0
        ) z
        ORDER BY z.Nhom, CASE WHEN z.Han IS NULL THEN 1 ELSE 0 END, z.Han;
    END
    ELSE SELECT TOP 0 CAST(NULL AS VARCHAR(10)) Nhom;

    /* 9. «Xem theo» (11/12 khuya) */
    SELECT @coToi CoToi, @coPhong CoPhong, CAST(CASE WHEN @iChiDuAnDuocPhanCong = 0 THEN 1 ELSE 0 END AS BIT) CoCongTy, ISNULL(@iPhamVi, '') Dang;

    DROP TABLE #pb;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ===================================================== 2) ĐỌC / KIỂM ===================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CanhBao
    @iLenh      VARCHAR(20),
    @iUserName  NVARCHAR(256),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iDuLieu    NVARCHAR(MAX) = NULL,    -- KIEM_VIEC: {CongViecId, NguoiIds:[TAIKHOAN.Id], TuNgay, DenNgay, GioDuKien} · AI_LUU: {NoiDung, Ai, CoTien}
    @iMucXem    INT = 0                  -- BE: ≥ 1 được thấy tiền ở KIEM_VIEC / AI (như thanh sức khoẻ: chủ trì / Kế toán / xem chi phí dự án trong phạm vi)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hn DATE = CAST(GETDATE() AS DATE), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iDuLieu) = 1 THEN @iDuLieu ELSE N'{}' END;
    DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @tk IS NULL THROW 53500, N'Không xác định được tài khoản.', 1;
    DECLARE @ceo BIT = ISNULL(dbo.fn_HT_LaCeoDonVi(@iUserName), 0);
    DECLARE @qTD BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_canhbaotiendocontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @qCP BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_canhbaochiphicontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @qDT BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_canhbaodongtiencontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @tatTD BIT = CASE WHEN @ceo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_moiduancontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @tatTC BIT = CASE WHEN @ceo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'chiphiduan_moiduancontroller') & 1 = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'ketoan_dinhmucchiphicontroller') & 1 = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_taichinhdayducontroller') & 1 = 1 THEN 1 ELSE 0 END;

    /* ---------------- KIEM_VIEC: dải cảnh báo khi tạo / sửa một việc thuộc dự án (sống, không dùng ảnh chụp) ---------------- */
    IF @iLenh = 'KIEM_VIEC'
    BEGIN
        IF @iDuAnId IS NULL OR @iDuAnId = '00000000-0000-0000-0000-000000000000' BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.CongViecId') AS UNIQUEIDENTIFIER),
                @tu DATE = TRY_CAST(JSON_VALUE(@j, '$.TuNgay') AS DATE), @den DATE = TRY_CAST(JSON_VALUE(@j, '$.DenNgay') AS DATE),
                @gio DECIMAL(18, 2) = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.GioDuKien') AS DECIMAL(18, 2)), 0);
        DECLARE @tien BIT = CASE WHEN @iMucXem >= 1 THEN 1 ELSE 0 END;
        SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(d.TrangThaiDuAnId, 0) TT, CAST(d.ThoiGianBatDau AS DATE) BD, CAST(d.ThoiGianKetThuc AS DATE) KT INTO #d
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM #d) BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @tt INT, @bd DATE, @kt DATE; SELECT @tt = TT, @bd = BD, @kt = KT FROM #d;
        CREATE TABLE #k (Nhom VARCHAR(10), Ma VARCHAR(30), Muc VARCHAR(4), NoiDung NVARCHAR(500));

        -- dự án / hạn
        IF @tt = 6 INSERT #k VALUES ('TIENDO', 'DUAN_KETTHUC', 'VANG', N'Dự án đã ở trạng thái Kết thúc — kiểm tra lại dự án của việc.');
        ELSE IF @kt < @hn AND @tt NOT IN (3, 4)
            INSERT #k VALUES ('TIENDO', 'DUAN_QUAHAN', 'DO', CONCAT(N'Dự án đã quá hạn ', DATEDIFF(DAY, @kt, @hn), N' ngày (kết thúc ', CONVERT(VARCHAR(10), @kt, 103), N') — gia hạn hoặc xem lại kế hoạch.'));
        ELSE IF @den > @kt AND @tt NOT IN (3, 4)
            INSERT #k VALUES ('TIENDO', 'HAN_SAU_DUAN', 'VANG', CONCAT(N'Hạn việc ', CONVERT(VARCHAR(10), @den, 103), N' sau ngày kết thúc dự án ', CONVERT(VARCHAR(10), @kt, 103), N'.'));
        -- tiến độ so thời gian
        IF @tt NOT IN (3, 4, 6) AND @bd < @hn AND @kt >= @hn
        BEGIN
            DECLARE @td DECIMAL(9, 2) = (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(@iDuAnId)),
                    @daQua DECIMAL(9, 2) = DATEDIFF(DAY, @bd, @hn) * 100.0 / NULLIF(DATEDIFF(DAY, @bd, @kt), 0);
            DECLARE @nTre INT = ISNULL(TRY_CAST(JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_CANHBAO'), '$.NguongTre') AS INT), 20);
            IF @td IS NOT NULL AND @daQua - @td >= @nTre
                INSERT #k VALUES ('TIENDO', 'DUBAO_TRE', 'VANG', CONCAT(N'Dự án đã qua ', FORMAT(@daQua, '0'), N'% thời gian nhưng tiến độ mới ', FORMAT(@td, '0.#', 'vi-VN'), N'% — nguy cơ trễ hạn.'));
        END

        -- người được giao: tải việc trong khoảng việc + nghỉ phép (cùng quy tắc bảng tải việc)
        DECLARE @ng TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ng SELECT DISTINCT TOP 5 TRY_CAST(v.value AS UNIQUEIDENTIFIER) FROM OPENJSON(@j, '$.NguoiIds') v WHERE TRY_CAST(v.value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @ng)
        BEGIN
            DECLARE @wTu DATE = CASE WHEN @tu > @hn THEN @tu ELSE @hn END;
            DECLARE @wDen DATE = CASE WHEN @den >= @wTu THEN @den ELSE DATEADD(DAY, 6, @wTu) END;
            IF DATEDIFF(DAY, @wTu, @wDen) > 92 SET @wDen = DATEADD(DAY, 92, @wTu);   -- việc dài: xét 3 tháng đầu
            DECLARE @nl TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT TOP (DATEDIFF(DAY, @wTu, @wDen) + 1) ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1 i FROM sys.all_objects)
            INSERT @nl SELECT DATEADD(DAY, i, @wTu) FROM n
            WHERE DATEDIFF(DAY, '19000101', DATEADD(DAY, i, @wTu)) % 7 < 5
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = DATEADD(DAY, i, @wTu) AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1);
            DECLARE @soNgay INT = (SELECT COUNT(*) FROM @nl);
            SELECT g.Id, ISNULL(NULLIF(t.Ten, N''), t.UserName) Ten,
                   NangLuc = @soNgay * 8.0 - ISNULL(nghi.Gio, 0), NgayNghi = ISNULL(nghi.SoNgay, 0),
                   Tai = ISNULL(tai.Gio, 0) + @gio, QuaHan = ISNULL(qh.SoViec, 0)
            INTO #ng
            FROM @ng g JOIN dbo.TAIKHOAN t ON t.Id = g.Id
            OUTER APPLY (SELECT SUM(z.Gio) Gio, COUNT(*) SoNgay FROM (
                            SELECT n.Ngay, MAX(CASE WHEN CAST(np.TuNgay AS DATE) = CAST(np.DenNgay AS DATE) AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) > 0
                                                         AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) < 8
                                                    THEN ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) ELSE 8 END) Gio
                            FROM dbo.NS_NGHIPHEP np JOIN @nl n ON n.Ngay >= CAST(np.TuNgay AS DATE) AND n.Ngay <= CAST(np.DenNgay AS DATE)
                            WHERE ISNULL(np.IsDeleted, 0) = 0 AND np.TrangThaiDuyetId = 2 AND np.UserId = g.Id GROUP BY n.Ngay) z) nghi
            OUTER APPLY (SELECT SUM(CASE WHEN ISNULL(v.GioCongDuKien, 0) > ISNULL(c.Gio, 0) THEN ISNULL(v.GioCongDuKien, 0) - ISNULL(c.Gio, 0) ELSE 0 END) Gio
                         FROM dbo.DUAN_QUANLYCONGVIEC v
                         OUTER APPLY (SELECT SUM(CAST(ISNULL(x.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, MAX(x.NgayTao) Lc FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x
                                      WHERE x.CongViecId = v.Id AND ISNULL(x.IsDeleted, 0) = 0) c
                         WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND (v.NguoiThucHienId = g.Id OR v.AssignTo = g.Id)
                           AND (@cv IS NULL OR v.Id <> @cv) AND CAST(v.DuKienDenNgay AS DATE) <= @wDen
                           AND (CASE WHEN c.Lc > ISNULL(v.NgaySua, v.NgayTao) THEN c.Lc ELSE ISNULL(v.NgaySua, v.NgayTao) END) >= DATEADD(DAY, -30, @hn)) tai
            OUTER APPLY (SELECT COUNT(*) SoViec FROM dbo.DUAN_QUANLYCONGVIEC v
                         WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND (v.NguoiThucHienId = g.Id OR v.AssignTo = g.Id)
                           AND CAST(v.DuKienDenNgay AS DATE) < @hn AND (@cv IS NULL OR v.Id <> @cv)) qh;
            INSERT #k SELECT 'TIENDO', 'NGUOI_NGHI', 'VANG',
                   CASE WHEN n.NangLuc <= 0 THEN CONCAT(n.Ten, N' nghỉ phép cả khoảng ', CONVERT(VARCHAR(5), @wTu, 103), N'–', CONVERT(VARCHAR(5), @wDen, 103), N'.')
                        ELSE CONCAT(n.Ten, N' có ', n.NgayNghi, N' ngày nghỉ phép trong khoảng việc.') END
            FROM #ng n WHERE n.NgayNghi > 0;
            INSERT #k SELECT 'TIENDO', 'NGUOI_QUATAI', CASE WHEN n.Tai > n.NangLuc THEN 'DO' ELSE 'VANG' END,
                   CONCAT(n.Ten, CASE WHEN n.Tai > n.NangLuc THEN N' đã kín lịch: ' ELSE N' gần kín lịch: ' END, FORMAT(n.Tai, '0.#', 'vi-VN'), N' giờ việc / ', FORMAT(n.NangLuc, '0.#', 'vi-VN'),
                          N' giờ làm (', CONVERT(VARCHAR(5), @wTu, 103), N'–', CONVERT(VARCHAR(5), @wDen, 103), N', tính cả việc này).')
            FROM #ng n WHERE n.NangLuc > 0 AND n.Tai >= n.NangLuc * 0.8 AND n.Tai > 0;
            INSERT #k SELECT 'TIENDO', 'NGUOI_QUAHAN', 'VANG', CONCAT(n.Ten, N' đang có ', n.QuaHan, N' việc quá hạn chưa trình.')
            FROM #ng n WHERE n.QuaHan >= 5;
        END

        -- chi phí / quỹ giờ / khoản treo của dự án (cùng nguồn Kế hoạch chi phí + 3 tab Tạm ứng)
        CREATE TABLE #kt1 (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), TuChoDuyet INT, TienTuChoDuyet DECIMAL(19, 0), TuChuaChi INT, TienTuChuaChi DECIMAL(19, 0),
                           TuChuaHoan INT, TienTuChuaHoan DECIMAL(19, 0), TuQuaHan INT, TtChoDuyet INT, TienTtChoDuyet DECIMAL(19, 0), DnChoDuyet INT, TienDnChoDuyet DECIMAL(19, 0),
                           DnChuaChi INT, TienDnChuaChi DECIMAL(19, 0), SoTreo INT, TienSapChi DECIMAL(19, 0), SoNgayQuaHan INT, TinhTrang VARCHAR(20),
                           KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, ConLai FLOAT);
        INSERT #kt1 EXEC dbo.sp_DUAN_KhoanTreo @iLenh = 'DS', @iDuAnId = @iDuAnId, @iMucXem = 2;
        DECLARE @ttKH VARCHAR(20), @kh DECIMAL(19, 0), @thuc DECIMAL(19, 0), @tl DECIMAL(9, 1), @tuQH INT, @sap DECIMAL(19, 0), @ngQH INT;
        SELECT TOP 1 @ttKH = TinhTrang, @kh = ISNULL(KeHoach, 0), @thuc = ISNULL(TongThucTe, 0), @tl = TyLeDung, @tuQH = ISNULL(TuQuaHan, 0), @sap = ISNULL(TienSapChi, 0), @ngQH = SoNgayQuaHan FROM #kt1;
        DECLARE @gioLam DECIMAL(18, 2), @noiBo BIT;
        SELECT @gioLam = GioDaLam, @noiBo = LaNoiBo FROM dbo.fn_DUAN_SucKhoe(@iDuAnId);
        DECLARE @quy DECIMAL(18, 1) = (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @kh) WHERE LaTong = 1);
        IF @quy > 0 AND @gioLam + @gio >= @quy * 0.8
            INSERT #k VALUES ('CHIPHI', 'QUY_GIO', CASE WHEN @gioLam + @gio > @quy THEN 'DO' ELSE 'VANG' END,
                   CONCAT(N'Quỹ giờ dự án: đã dùng ', FORMAT(@gioLam, '0.#', 'vi-VN'), CASE WHEN @gio > 0 THEN CONCAT(N' + ', FORMAT(@gio, '0.#', 'vi-VN'), N' giờ việc này') ELSE N'' END,
                          N' / ', FORMAT(@quy, '0.#', 'vi-VN'), N' giờ', CASE WHEN @gioLam + @gio > @quy THEN N' — vượt quỹ (ghi giờ sẽ hỏi lý do).' ELSE N'.' END));
        IF ISNULL(@noiBo, 0) = 0
        BEGIN
            IF @ttKH = 'VUOT'
                INSERT #k VALUES ('CHIPHI', 'KH_VUOT', 'DO', CASE WHEN @tien = 1 THEN CONCAT(N'Dự án đã vượt kế hoạch chi phí: ', FORMAT(@thuc / 1e6, 'N1', 'vi-VN'), N' / ', FORMAT(@kh / 1e6, 'N1', 'vi-VN'), N' tr.')
                                                              ELSE N'Dự án đã vượt kế hoạch chi phí.' END);
            ELSE IF @ttKH IN ('SAP_VUOT', 'SE_VUOT')
                INSERT #k VALUES ('CHIPHI', 'KH_SAPVUOT', 'VANG', CASE WHEN @ttKH = 'SE_VUOT' THEN N'Cộng các khoản tạm ứng / đề nghị đang chờ thì dự án sẽ vượt kế hoạch chi phí.'
                                                                    ELSE CONCAT(N'Dự án đã dùng ', FORMAT(@tl, '0.#', 'vi-VN'), N'% kế hoạch chi phí.') END);
            ELSE IF ISNULL(@ttKH, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH')
                INSERT #k VALUES ('CHIPHI', 'CHUA_DUTRU', 'VANG', N'Dự án chưa lập kế hoạch chi phí (dự trù) — giờ công / chi phí chưa có mốc so sánh.');
            IF @tuQH > 0
                INSERT #k VALUES ('CHIPHI', 'TU_QUAHAN', 'VANG', CONCAT(@tuQH, N' tạm ứng của dự án quá ', @ngQH, N' ngày chưa hoàn ứng.'));
        END
        -- 15/12 ưu tiên số 1: công nợ phải thu quá hạn của dự án (cùng điều kiện «Phải thu khách hàng») — mọi người làm dự án cùng đôn đốc
        DECLARE @thuN INT, @thuTien DECIMAL(19, 0), @thuLau INT;
        SELECT @thuN = COUNT(*), @thuTien = SUM(CAST(ISNULL(x.SoTien, 0) AS DECIMAL(19, 0))), @thuLau = MAX(DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @hn))
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
          AND COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1;
        IF @thuN > 0
            INSERT #k VALUES ('DONGTIEN', 'THU_QUAHAN', 'DO', CONCAT(N'Dự án có ', @thuN, N' đợt thu quá hạn', CASE WHEN @tien = 1 THEN CONCAT(N' (', FORMAT(@thuTien / 1e6, 'N1', 'vi-VN'), N' tr)') END,
                                                                   N', lâu nhất ', @thuLau, N' ngày — cùng đôn đốc khách hàng thanh toán / hoàn thiện hồ sơ nghiệm thu.'));
        -- 16/12: quá ngày kế hoạch thu mà chưa nghiệm thu → việc cần làm là nghiệm thu, chưa phải công nợ
        DECLARE @khN INT = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0
                            AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0 AND x.NgayDuKien < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 0);
        IF @khN > 0 INSERT #k VALUES ('DONGTIEN', 'THU_CHUANT', 'VANG', CONCAT(N'Dự án có ', @khN, N' đợt thu quá ngày kế hoạch mà chưa nghiệm thu — hoàn thiện nghiệm thu để đề nghị thanh toán.'));
        SELECT (SELECT DuAnId = LOWER(CAST(d.Id AS VARCHAR(36))), d.MaDuAn, d.TenDuAn,
                       Muc = CASE WHEN EXISTS (SELECT 1 FROM #k WHERE Muc = 'DO') THEN 'DO' WHEN EXISTS (SELECT 1 FROM #k) THEN 'VANG' ELSE 'XANH' END,
                       CoAi = CAST(CASE WHEN @qTD | @qCP | @qDT = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@iDuAnId, @hn) q WHERE q.UserId = @tk AND q.ChiDoiTac = 0) THEN 1 ELSE 0 END AS BIT),
                       XemCanhBao = CAST(@qTD | @qCP | @qDT AS BIT),
                       Co = (SELECT k.Nhom, k.Ma, k.Muc, k.NoiDung FROM #k k ORDER BY CASE WHEN k.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, CASE k.Muc WHEN 'DO' THEN 0 ELSE 1 END, k.Nhom DESC FOR JSON PATH)
                FROM #d d FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------- ảnh chụp dùng chung cho DS / TINH / AI ---------------- */
    DECLARE @rls NVARCHAR(64) = CAST(SESSION_CONTEXT(N'UserId') AS NVARCHAR(64)), @lan UNIQUEIDENTIFIER, @lanLuc DATETIME;
    SELECT TOP 1 @lan = LanId, @lanLuc = NgayTinh FROM dbo.DUAN_CANHBAO_LAN
    WHERE Ngay = @hn AND (NguoiRls IS NULL OR NguoiRls = @rls) ORDER BY NgayTinh DESC;

    IF @iLenh IN ('DS', 'TINH')
    BEGIN
        IF @qTD | @qCP | @qDT = 0
        BEGIN
            SELECT (SELECT Quyen = 0, Ds = JSON_QUERY('[]') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN;
        END
        IF @lan IS NULL OR (@iLenh = 'TINH' AND @lanLuc < DATEADD(MINUTE, -10, GETDATE()))
            EXEC dbo.sp_DUAN_CanhBao_Tinh @iNguoi = @iUserName, @oLanId = @lan OUTPUT;
        SELECT @lanLuc = NgayTinh FROM dbo.DUAN_CANHBAO_LAN WHERE LanId = @lan;

        -- dự án trong phạm vi (DUAN_QUANLYDUAN đã lọc theo đơn vị — RLS)
        SELECT DISTINCT c.DuAnId INTO #da FROM dbo.DUAN_CANHBAO c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId WHERE c.LanId = @lan;
        SELECT a.DuAnId,
               Minh = CAST(CASE WHEN d.NguoiChuTriId = @tk OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(a.DuAnId, @hn) q WHERE q.UserId = @tk AND q.ChiDoiTac = 0) THEN 1 ELSE 0 END AS BIT)
        INTO #pv FROM #da a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId;

        SELECT (SELECT Quyen = 1, Lan = CONVERT(VARCHAR(16), @lanLuc, 120), TienDo = @qTD, ChiPhi = @qCP, DongTien = @qDT,
                       PhamViTienDo = CASE WHEN @tatTD = 1 THEN 'TAT' ELSE 'MINH' END, PhamViTaiChinh = CASE WHEN @tatTC = 1 THEN 'TAT' ELSE 'MINH' END,
                       Ds = (SELECT DuAnId = LOWER(CAST(c.DuAnId AS VARCHAR(36))), d.MaDuAn, d.TenDuAn, ChuTri = ISNULL(NULLIF(t.Ten, N''), t.UserName),
                                    c.Nhom, c.Ma, c.Muc, c.NoiDung, c.SoTien, c.Url
                             FROM dbo.DUAN_CANHBAO c
                             JOIN #pv p ON p.DuAnId = c.DuAnId
                             JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                             LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
                             WHERE c.LanId = @lan
                               AND ((c.Nhom = 'TIENDO' AND @qTD = 1 AND (@tatTD = 1 OR p.Minh = 1))
                                 OR (c.Nhom = 'CHIPHI' AND @qCP = 1 AND (@tatTC = 1 OR p.Minh = 1))
                                 OR (c.Nhom = 'DONGTIEN' AND @qDT = 1 AND (@tatTC = 1 OR p.Minh = 1)))
                             ORDER BY CASE WHEN c.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, CASE c.Muc WHEN 'DO' THEN 0 ELSE 1 END, d.MaDuAn, c.Nhom DESC
                             FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------- AI: dữ liệu gửi đi (đã tổng hợp, không tên người) + đoạn đã hỏi hôm nay ---------------- */
    IF @iLenh IN ('AI_DULIEU', 'AI_LUU')
    BEGIN
        IF @iDuAnId IS NULL THROW 53501, N'Chọn một dự án.', 1;
        DECLARE @minh BIT = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND d.NguoiChuTriId = @tk)
                                         OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@iDuAnId, @hn) q WHERE q.UserId = @tk AND q.ChiDoiTac = 0) THEN 1 ELSE 0 END AS BIT);
        IF @minh = 0 AND NOT ((@qTD = 1 AND @tatTD = 1) OR ((@qCP | @qDT) = 1 AND @tatTC = 1))
            THROW 53502, N'Chỉ người có chức năng «Cảnh báo dự án» hoặc người có thẩm quyền dự án được hỏi AI diễn giải.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) THROW 53503, N'Không tìm thấy dự án (hoặc khác đơn vị).', 1;
        DECLARE @coTien BIT = CASE WHEN @iMucXem >= 1 OR (@qCP | @qDT) = 1 THEN 1 ELSE 0 END;
        IF @iLenh = 'AI_LUU'
        BEGIN
            DECLARE @nd NVARCHAR(MAX) = JSON_VALUE(@j, '$.NoiDung');
            IF ISNULL(@nd, N'') = N'' THROW 53504, N'Chưa có nội dung.', 1;
            MERGE dbo.DUAN_CANHBAO_AI AS t
            USING (SELECT @iDuAnId DuAnId, @hn Ngay, @coTien CoTien) s ON t.DuAnId = s.DuAnId AND t.Ngay = s.Ngay AND t.CoTien = s.CoTien
            WHEN MATCHED THEN UPDATE SET NoiDung = @nd, Ai = LEFT(JSON_VALUE(@j, '$.Ai'), 20), NguoiHoi = @iUserName, NgayTao = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, CoTien, NoiDung, Ai, NguoiHoi, NgayTao) VALUES (s.DuAnId, s.Ngay, s.CoTien, @nd, LEFT(JSON_VALUE(@j, '$.Ai'), 20), @iUserName, GETDATE());
            SELECT (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END
        IF @lan IS NULL EXEC dbo.sp_DUAN_CanhBao_Tinh @iNguoi = @iUserName, @oLanId = @lan OUTPUT;
        SELECT (SELECT DuAnId = LOWER(CAST(d.Id AS VARCHAR(36))), d.MaDuAn, d.TenDuAn, CoTien = @coTien,
                       TrangThai = tt.TenGoi, BatDau = CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23), KetThuc = CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23),
                       HomNay = CONVERT(VARCHAR(10), @hn, 23),
                       Co = (SELECT c.Nhom, c.Ma, c.Muc, c.NoiDung FROM dbo.DUAN_CANHBAO c
                             WHERE c.LanId = @lan AND c.DuAnId = d.Id AND (c.Nhom = 'TIENDO' OR @coTien = 1)
                             ORDER BY CASE WHEN c.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, CASE c.Muc WHEN 'DO' THEN 0 ELSE 1 END FOR JSON PATH),
                       DaHoi = (SELECT a.NoiDung, a.Ai, NgayTao = CONVERT(VARCHAR(16), a.NgayTao, 120) FROM dbo.DUAN_CANHBAO_AI a
                                WHERE a.DuAnId = d.Id AND a.Ngay = @hn AND a.CoTien = @coTien FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.DUAN_QUANLYDUAN d
                LEFT JOIN dbo.SYS_QUANLYDUAN_TRANGTHAI tt ON tt.Id = d.TrangThaiDuAnId
                WHERE d.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 53509, N'Lệnh không hợp lệ.', 1;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ===================================================== 1) TÍNH ẢNH CHỤP ===================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CanhBao_Tinh
    @iNguoi  NVARCHAR(256) = NULL,
    @oLanId  UNIQUEIDENTIFIER = NULL OUTPUT
AS
BEGIN
    -- 15/12/2026 (duan_canhbao_tiendo_taichinh_15-12.sql): chỉ đọc nguồn sẵn có rồi ghi cờ vào DUAN_CANHBAO theo lần.
    SET NOCOUNT ON;
    EXEC sys.sp_set_session_context N'TinhToan', 1;   -- 16/12/2026: tính toán phải thấy đủ dự án mọi đơn vị; bỏ ở cuối thủ tục
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE), @lan UNIQUEIDENTIFIER = NEWID();
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_CANHBAO');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @nTre INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NguongTre') AS INT), 20),
            @nUng DECIMAL(19, 0) = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NguongUngVon') AS DECIMAL(19, 0)), 100000000),
            @nViec INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.ViecQuaHanDo') AS INT), 10);

    /* khoản treo + «sẽ vượt» (cùng nguồn 3 tab Tạm ứng / Chi phí dự án) — gọi TRƯỚC khi tạo #tatca của thủ tục này (thủ tục con tự tạo #tatca riêng) */
    CREATE TABLE #kt (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), TuChoDuyet INT, TienTuChoDuyet DECIMAL(19, 0), TuChuaChi INT, TienTuChuaChi DECIMAL(19, 0),
                      TuChuaHoan INT, TienTuChuaHoan DECIMAL(19, 0), TuQuaHan INT, TtChoDuyet INT, TienTtChoDuyet DECIMAL(19, 0), DnChoDuyet INT, TienDnChoDuyet DECIMAL(19, 0),
                      DnChuaChi INT, TienDnChuaChi DECIMAL(19, 0), SoTreo INT, TienSapChi DECIMAL(19, 0), SoNgayQuaHan INT, TinhTrang VARCHAR(20),
                      KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, ConLai FLOAT);
    INSERT #kt EXEC dbo.sp_DUAN_KhoanTreo @iLenh = 'DS', @iMucXem = 2;
    /* đợt thu / đã thu (Kế hoạch thu dự án) */
    CREATE TABLE #th (DuAnId VARCHAR(36), KeHoachThu DECIMAL(19, 0), DaThu DECIMAL(19, 0), ConPhaiThu DECIMAL(19, 0), SoDot INT, SoQuaHan INT, TienQuaHan DECIMAL(19, 0),
                      SoCanhBaoHoSo INT, NgayThuKeTiep DATE, KeHoachChi DECIMAL(19, 0));
    INSERT #th EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'DS', @iMucXem = 2;
    /* tình trạng kế hoạch chi phí mọi dự án (cùng số màn Kế hoạch chi phí) */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iMucXem = 2;

    /* giờ 60 ngày theo dự án (dự án «đang hoạt động») + việc quá hạn còn động 60 ngày */
    SELECT v.DuAnId, MAX(c.NgayHoanThanh) GioCuoi INTO #hd
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND c.NgayHoanThanh >= DATEADD(DAY, -60, @hn)
    GROUP BY v.DuAnId;
    SELECT v.DuAnId, COUNT(*) SoViec, MAX(DATEDIFF(DAY, CAST(v.DuKienDenNgay AS DATE), @hn)) TreNhat INTO #vq
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
      AND CAST(v.DuKienDenNgay AS DATE) < @hn
      AND (ISNULL(v.NgaySua, v.NgayTao) >= DATEADD(DAY, -60, @hn)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= DATEADD(DAY, -60, @hn)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)   -- việc lá
    GROUP BY v.DuAnId;

    /* 15/12 (ưu tiên số 1 theo chủ dự án — «trễ hạn công việc rất nhiều, đặc biệt là công nợ»):
       đợt thanh toán chưa thu (cùng điều kiện «Phải thu khách hàng» / N5 sp_DUAN_CongNo_GuiNhac) + dự án có giá trị HĐ mà chưa khai đợt thu */
    SELECT x.DuAnId, SoQH = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN 1 ELSE 0 END),
           SoChuaNt = SUM(CASE WHEN x.NgayDuKien < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 0 THEN 1 ELSE 0 END),
           LauNhat = MAX(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @hn) END),
           SoKhongNgay = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) IS NULL THEN 1 ELSE 0 END),
           TienKhongNgay = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) IS NULL THEN CAST(ISNULL(x.SoTien, 0) AS DECIMAL(19, 0)) ELSE 0 END)
    INTO #dt
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
    GROUP BY x.DuAnId;
    SELECT d.Id DuAnId, CAST(d.GiaTriHD AS DECIMAL(19, 0)) GiaTriHD INTO #hdk
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.GiaTriHD, 0) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = d.Id AND ISNULL(x.IsDeleted, 0) = 0);
    /* việc lá quá hạn > 90 ngày, 60 ngày không ai cập nhật — làm sai số «trễ hạn», cần đóng / huỷ / gia hạn */
    SELECT v.DuAnId, COUNT(*) SoViec INTO #vt
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
      AND CAST(v.DuKienDenNgay AS DATE) < DATEADD(DAY, -90, @hn)
      AND ISNULL(v.NgaySua, v.NgayTao) < DATEADD(DAY, -60, @hn)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= DATEADD(DAY, -60, @hn))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)
    GROUP BY v.DuAnId;

    /* ứng viên: dự án chưa kết thúc có ít nhất một dấu hiệu — công nợ thì cả dự án đã hoàn thành */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(d.TrangThaiDuAnId, 0) TT, CAST(d.ThoiGianBatDau AS DATE) BD, CAST(d.ThoiGianKetThuc AS DATE) KT,
           HoatDong = CAST(CASE WHEN EXISTS (SELECT 1 FROM #hd h WHERE h.DuAnId = d.Id)
                                  OR EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND k.TinhTrang IN ('VUOT', 'SAP_VUOT')) THEN 1 ELSE 0 END AS BIT)
    INTO #u
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
      AND (ISNULL(d.TrangThaiDuAnId, 0) <> 6 OR EXISTS (SELECT 1 FROM #dt t WHERE t.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #hdk t WHERE t.DuAnId = d.Id))
      AND (EXISTS (SELECT 1 FROM #hd h WHERE h.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #dt t WHERE t.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #hdk t WHERE t.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #vt t WHERE t.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #vq q WHERE q.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND (k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR k.LoiNhuanUoc < 0))
           OR EXISTS (SELECT 1 FROM #kt t WHERE t.DuAnId = CAST(d.Id AS VARCHAR(36)) AND (t.TuQuaHan > 0 OR t.TinhTrang = 'SE_VUOT'))
           OR EXISTS (SELECT 1 FROM #th t WHERE t.DuAnId = CAST(d.Id AS VARCHAR(36)) AND t.SoQuaHan > 0)
           OR (CAST(d.ThoiGianKetThuc AS DATE) < @hn AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (3, 4)));

    /* số đo từng dự án (quỹ giờ / tiến độ chỉ tính cho dự án đang hoạt động — như «Dự án có cờ») */
    SELECT u.*, s.GioDaLam, s.LaNoiBo, k.TinhTrang, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ThucTe,
           CAST(k.TyLeDung AS DECIMAL(9, 1)) TyLe, CAST(k.LoiNhuanUoc AS DECIMAL(19, 0)) LoiNhuanUoc,
           CAST(q.QuyGio AS DECIMAL(18, 1)) QuyGio, td.TienDo
    INTO #p
    FROM #u u
    CROSS APPLY dbo.fn_DUAN_SucKhoe(u.Id) s
    LEFT JOIN #tatca k ON k.DuAnId = CAST(u.Id AS VARCHAR(36))
    OUTER APPLY (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(u.Id, k.KeHoach) WHERE LaTong = 1 AND u.HoatDong = 1) q
    OUTER APPLY (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(u.Id) WHERE u.HoatDong = 1) td;

    CREATE TABLE #c (DuAnId UNIQUEIDENTIFIER, Nhom VARCHAR(10), Ma VARCHAR(30), Muc VARCHAR(4), NoiDung NVARCHAR(500), SoTien DECIMAL(19, 0), Url NVARCHAR(300));
    DECLARE @tr NVARCHAR(10) = N' tr';

    /* ---------- TIẾN ĐỘ ---------- */
    INSERT #c SELECT p.Id, 'TIENDO', 'DUAN_QUAHAN', 'DO',
           CONCAT(N'Quá hạn ', DATEDIFF(DAY, p.KT, @hn), N' ngày (kết thúc ', CONVERT(VARCHAR(10), p.KT, 103), N')',
                  CASE WHEN p.TienDo IS NOT NULL THEN CONCAT(N' · tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%') END), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.KT < @hn AND p.TT NOT IN (3, 4, 6);
    INSERT #c SELECT p.Id, 'TIENDO', 'DUBAO_TRE', 'VANG',
           CONCAT(N'Đã qua ', FORMAT(x.DaQua, '0'), N'% thời gian nhưng tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'% (kết thúc ', CONVERT(VARCHAR(10), p.KT, 103), N')'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT DaQua = DATEDIFF(DAY, p.BD, @hn) * 100.0 / NULLIF(DATEDIFF(DAY, p.BD, p.KT), 0)) x
    WHERE p.TT NOT IN (3, 4, 6) AND p.KT >= @hn AND p.BD < @hn AND p.TienDo IS NOT NULL AND x.DaQua - p.TienDo >= @nTre;
    INSERT #c SELECT p.Id, 'TIENDO', 'VIEC_QUAHAN', CASE WHEN q.SoViec >= @nViec THEN 'DO' ELSE 'VANG' END,
           CONCAT(q.SoViec, N' việc quá hạn chưa trình (trễ nhất ', q.TreNhat, N' ngày)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #vq q ON q.DuAnId = p.Id;
    INSERT #c SELECT p.Id, 'TIENDO', 'VIEC_TON', 'VANG',
           CONCAT(q.SoViec, N' việc quá hạn trên 90 ngày, 60 ngày không ai cập nhật — đóng / huỷ / gia hạn để số trễ hạn đúng'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #vt q ON q.DuAnId = p.Id;
    INSERT #c SELECT p.Id, 'TIENDO', 'QUY_GIO', CASE WHEN p.GioDaLam > p.QuyGio THEN 'DO' ELSE 'VANG' END,
           CONCAT(CASE WHEN p.GioDaLam > p.QuyGio THEN N'Vượt quỹ giờ: ' ELSE N'Quỹ giờ đã dùng ' END, FORMAT(p.GioDaLam, '0.#', 'vi-VN'), N' / ', FORMAT(p.QuyGio, '0.#', 'vi-VN'),
                  N' giờ (', FORMAT(p.GioDaLam * 100.0 / p.QuyGio, '0'), N'%)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.QuyGio > 0 AND p.GioDaLam >= p.QuyGio * 0.8;
    INSERT #c SELECT p.Id, 'TIENDO', 'DUBAO_GIO', 'VANG',
           CONCAT(N'Dự báo khi xong ', FORMAT(x.Eac, '0'), N' giờ — vượt quỹ ', FORMAT(x.Eac - p.QuyGio, '0'), N' giờ (tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT Eac = p.GioDaLam * 100.0 / p.TienDo) x
    WHERE p.TienDo >= 10 AND p.QuyGio > 0 AND p.GioDaLam > 0 AND p.GioDaLam <= p.QuyGio AND x.Eac > p.QuyGio;

    /* ---------- CHI PHÍ (Kế toán) ---------- */
    INSERT #c SELECT p.Id, 'CHIPHI', 'KH_VUOT', 'DO',
           CONCAT(N'Vượt kế hoạch chi phí: đã chi ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), @tr, N' / kế hoạch ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr,
                  CASE WHEN p.TyLe IS NOT NULL THEN CONCAT(N' (', FORMAT(p.TyLe, '0.#', 'vi-VN'), N'%)') END),
           p.ThucTe - p.KeHoach, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.TinhTrang = 'VUOT';
    INSERT #c SELECT p.Id, 'CHIPHI', 'KH_SAPVUOT', 'VANG',
           CASE WHEN t.TinhTrang = 'SE_VUOT'
                THEN CONCAT(N'Cộng khoản tạm ứng / đề nghị đang chờ (', FORMAT(t.TienSapChi / 1e6, 'N1', 'vi-VN'), @tr, N') sẽ vượt kế hoạch ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr)
                ELSE CONCAT(N'Sắp vượt kế hoạch chi phí: đã dùng ', FORMAT(p.TyLe, '0.#', 'vi-VN'), N'% (', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), N' / ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr, N')') END,
           CASE WHEN t.TinhTrang = 'SE_VUOT' THEN t.TienSapChi END, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p LEFT JOIN #kt t ON t.DuAnId = CAST(p.Id AS VARCHAR(36))
    WHERE ISNULL(p.TinhTrang, '') <> 'VUOT' AND (p.TinhTrang = 'SAP_VUOT' OR t.TinhTrang = 'SE_VUOT');
    INSERT #c SELECT p.Id, 'CHIPHI', 'CHUA_DUTRU', 'VANG',
           CASE WHEN p.TinhTrang = 'PS_KHONG_KH' THEN CONCAT(N'Đã phát sinh ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), @tr, N' chi phí nhưng chưa lập kế hoạch chi phí')
                ELSE CONCAT(N'Đã ghi ', FORMAT(p.GioDaLam, '0.#', 'vi-VN'), N' giờ công nhưng chưa lập kế hoạch chi phí') END,
           CASE WHEN p.TinhTrang = 'PS_KHONG_KH' THEN p.ThucTe END, N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p
    WHERE ISNULL(p.LaNoiBo, 0) = 0 AND (p.TinhTrang = 'PS_KHONG_KH' OR (ISNULL(p.TinhTrang, 'CHUA_KH') = 'CHUA_KH' AND p.HoatDong = 1 AND p.GioDaLam > 0));
    INSERT #c SELECT p.Id, 'CHIPHI', 'DUBAO_TIEN', 'VANG',
           CONCAT(N'Dự báo khi xong chi ', FORMAT(x.Eac / 1e6, 'N1', 'vi-VN'), @tr, N' — vượt kế hoạch ', FORMAT((x.Eac - p.KeHoach) / 1e6, 'N1', 'vi-VN'), @tr,
                  N' (tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%)'), CAST(x.Eac - p.KeHoach AS DECIMAL(19, 0)), N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT Eac = p.ThucTe * 100.0 / NULLIF(p.TienDo, 0)) x
    WHERE p.TienDo >= 10 AND p.ThucTe > 0 AND p.KeHoach > 0 AND ISNULL(p.TinhTrang, '') NOT IN ('VUOT') AND x.Eac > p.KeHoach;
    INSERT #c SELECT p.Id, 'CHIPHI', 'TU_QUAHAN', 'VANG',
           CONCAT(t.TuQuaHan, N' tạm ứng quá ', t.SoNgayQuaHan, N' ngày chưa hoàn ứng (tổng tạm ứng chưa hoàn ', FORMAT(t.TienTuChuaHoan / 1e6, 'N1', 'vi-VN'), @tr, N')'),
           t.TienTuChuaHoan, N'/QuanLyTamUng/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #kt t ON t.DuAnId = CAST(p.Id AS VARCHAR(36)) WHERE t.TuQuaHan > 0;

    /* ---------- DÒNG TIỀN (Tài chính) ---------- */
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_QUAHAN', 'DO',
           CONCAT(t.SoQuaHan, N' đợt thu quá hạn — còn phải thu ', FORMAT(t.TienQuaHan / 1e6, 'N1', 'vi-VN'), @tr,
                  CASE WHEN x.LauNhat IS NOT NULL THEN CONCAT(N', lâu nhất ', x.LauNhat, N' ngày') END), t.TienQuaHan,
           N'/ChiPhiDuAn/CongNo'
    FROM #p p JOIN #th t ON t.DuAnId = CAST(p.Id AS VARCHAR(36)) LEFT JOIN #dt x ON x.DuAnId = p.Id WHERE t.SoQuaHan > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_CHUANT', 'VANG', CONCAT(x.SoChuaNt, N' đợt thu quá ngày kế hoạch mà chưa nghiệm thu — hoàn thiện nghiệm thu để đề nghị thanh toán'),
           NULL, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #dt x ON x.DuAnId = p.Id WHERE x.SoChuaNt > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_KHONGNGAY', CASE WHEN p.TT = 6 OR p.KT < @hn THEN 'DO' ELSE 'VANG' END,
           CONCAT(x.SoKhongNgay, N' đợt thu chưa có ngày dự kiến / nghiệm thu (', FORMAT(x.TienKhongNgay / 1e6, 'N1', 'vi-VN'), @tr, N') — không biết khi nào quá hạn'),
           x.TienKhongNgay, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #dt x ON x.DuAnId = p.Id WHERE x.SoKhongNgay > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_CHUAKHAI', CASE WHEN p.TT = 6 OR p.KT < @hn THEN 'DO' ELSE 'VANG' END,
           CONCAT(N'Hợp đồng ', FORMAT(h.GiaTriHD / 1e6, 'N1', 'vi-VN'), @tr, N' chưa khai đợt thu — chưa theo dõi được công nợ', CASE WHEN p.TT = 6 OR p.KT < @hn THEN N' (dự án đã kết thúc)' END),
           h.GiaTriHD, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #hdk h ON h.DuAnId = p.Id WHERE ISNULL(p.LaNoiBo, 0) = 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'UNG_VON', 'VANG',
           CONCAT(N'Đang ứng vốn ', FORMAT((p.ThucTe - ISNULL(t.DaThu, 0)) / 1e6, 'N1', 'vi-VN'), @tr, N' (đã chi ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), N' · đã thu ',
                  FORMAT(ISNULL(t.DaThu, 0) / 1e6, 'N1', 'vi-VN'), @tr, N')'), p.ThucTe - ISNULL(t.DaThu, 0), N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p LEFT JOIN #th t ON t.DuAnId = CAST(p.Id AS VARCHAR(36))
    WHERE ISNULL(p.LaNoiBo, 0) = 0 AND p.ThucTe - ISNULL(t.DaThu, 0) >= @nUng;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'UOC_LO', 'DO',
           CONCAT(N'Ước lỗ khi kết thúc ', FORMAT(-p.LoiNhuanUoc / 1e6, 'N1', 'vi-VN'), @tr), -p.LoiNhuanUoc, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.LoiNhuanUoc < 0 AND ISNULL(p.LaNoiBo, 0) = 0;

    INSERT dbo.DUAN_CANHBAO_LAN (LanId, Ngay, NgayTinh, NguoiChay, NguoiRls, SoDuAn, SoCo, ThoiGianMs)
    VALUES (@lan, @hn, @bg, @iNguoi, CAST(SESSION_CONTEXT(N'UserId') AS NVARCHAR(64)), (SELECT COUNT(DISTINCT DuAnId) FROM #c), (SELECT COUNT(*) FROM #c), DATEDIFF(MILLISECOND, @bg, GETDATE()));
    INSERT dbo.DUAN_CANHBAO (LanId, DuAnId, Nhom, Ma, Muc, NoiDung, SoTien, Url)
    SELECT @lan, DuAnId, Nhom, Ma, Muc, LEFT(NoiDung, 500), SoTien, Url FROM #c;
    UPDATE dbo.DUAN_CANHBAO_LAN SET ThoiGianMs = DATEDIFF(MILLISECOND, @bg, GETDATE()) WHERE LanId = @lan;

    /* dọn: ảnh chụp > 45 ngày (giữ lần đã gửi chuông gần nhất để so «cờ mới») + lần tính lại trong ngày đã cũ (giữ lần mới nhất mỗi người / ngày) */
    DELETE c FROM dbo.DUAN_CANHBAO c JOIN dbo.DUAN_CANHBAO_LAN l ON l.LanId = c.LanId
    WHERE (l.Ngay < DATEADD(DAY, -45, @hn) OR (l.Ngay < @hn AND l.DaGui = 0))
      AND l.LanId <> ISNULL((SELECT TOP 1 LanId FROM dbo.DUAN_CANHBAO_LAN WHERE DaGui = 1 ORDER BY NgayTinh DESC), '00000000-0000-0000-0000-000000000000');
    DELETE l FROM dbo.DUAN_CANHBAO_LAN l WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CANHBAO c WHERE c.LanId = l.LanId) AND l.LanId <> @lan AND l.Ngay < @hn;
    DELETE dbo.DUAN_CANHBAO_AI WHERE Ngay < DATEADD(DAY, -45, @hn);
    SET @oLanId = @lan;
    EXEC sys.sp_set_session_context N'TinhToan', NULL;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ---------- N5: công nợ phải thu quá hạn (lặp mỗi tuần) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongNo_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.CongNo.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    -- cùng điều kiện «Phải thu khách hàng» sheet Công nợ (sp_DUAN_DieuHanhTaiChinh mục 8)
    SELECT x.DuAnId, da.MaDuAn, da.NguoiChuTriId, SoTien = CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)),
           QuaHan = DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @ngay)
    INTO #no
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId AND ISNULL(da.IsDeleted, 0) = 0
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
      AND COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @ngay AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1;   -- 16/12: chỉ khoản đã nghiệm thu / xuất hoá đơn / đề nghị thanh toán
    IF NOT EXISTS (SELECT 1 FROM #no) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    -- tài chính: ceo + Sửa / Duyệt «Công nợ» — toàn công ty
    INSERT #NhacGui
    SELECT a.Id, CONCAT(s.N, N' khoản phải thu quá hạn · ', FORMAT(s.Tien, 'N0', 'vi-VN'), N' đ'),
           CONCAT(N'Lâu nhất ', s.Lau, N' ngày. Dự án: ', s.Ds, N'. Mở Công nợ › Phải thu khách hàng để nhắc khách hàng / cập nhật đã thu.'),
           N'/ChiPhiDuAn/CongNo', 'bad', CONCAT(N'CONGNO|', @tuan)
    FROM dbo.TAIKHOAN a
    CROSS APPLY (SELECT N = COUNT(*), Tien = SUM(o.SoTien), Lau = MAX(o.QuaHan),   -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận
                       Ds = (SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N', ') FROM (SELECT DISTINCT TOP 10 m = ISNULL(o2.MaDuAn, N'?') FROM #no o2
                                                                                     CROSS APPLY dbo.fn_DUAN_DuocThay(a.Id, o2.DuAnId) y) t)
                 FROM #no o CROSS APPLY dbo.fn_DUAN_DuocThay(a.Id, o.DuAnId) x HAVING COUNT(*) > 0) s
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
      AND (a.Id = @ceo OR dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chiphiduan_congnocontroller') & 20 <> 0);
    -- chủ trì: dự án của mình
    INSERT #NhacGui
    SELECT n.NguoiChuTriId, CONCAT(COUNT(*), N' khoản phải thu quá hạn ở dự án bạn chủ trì'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(n.MaDuAn, N'?'), N': ', FORMAT(n.SoTien, 'N0', 'vi-VN'), N' đ, quá ', n.QuaHan, N' ngày') AS NVARCHAR(MAX)), N'; '),
                  N'. Đôn đốc khách hàng thanh toán / hoàn thiện hồ sơ nghiệm thu.'),
           N'/ChiPhiDuAn/CongNo', 'warn', CONCAT(N'CONGNO-CT|', @tuan)
    FROM #no n WHERE n.NguoiChuTriId IS NOT NULL GROUP BY n.NguoiChuTriId;
    DELETE g FROM #NhacGui g WHERE g.Khoa LIKE N'CONGNO-CT|%' AND EXISTS (SELECT 1 FROM #NhacGui t WHERE t.UserId = g.UserId AND t.Khoa LIKE N'CONGNO|%');
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'congno', @iLoaiNhac = N'TAICHINH';
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_Thu
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 1,               -- 0: không xem tiền → từ chối
    @iUserName            VARCHAR(256) = NULL,
    @iDanhSach            NVARCHAR(MAX) = NULL,
    @iLyDo                NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DS'))));
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    IF ISNULL(@iMucXem, 0) < 1 THROW 51901, N'Cần quyền xem chi phí / doanh thu dự án.', 1;
    IF @iDanhSach IS NOT NULL AND ISJSON(@iDanhSach) <> 1 THROW 51902, N'Dữ liệu gửi lên không hợp lệ.', 1;

    /* ===================================== GHI ===================================== */
    IF @lenh IN ('LUU', 'XOA', 'PHUCHOI')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0) THROW 51903, N'Không xác định được người sửa.', 1;
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        CREATE TABLE #in (Stt INT, Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Moi BIT);
        CREATE TABLE #s (Stt INT IDENTITY(1, 1), Id UNIQUEIDENTIFIER, Truong VARCHAR(40), GiaTri NVARCHAR(1000));
        DECLARE @lanGoc UNIQUEIDENTIFIER;

        IF @lenh = 'LUU'
        BEGIN
            DECLARE @arr NVARCHAR(MAX) = CASE WHEN LEFT(LTRIM(@iDanhSach), 1) = '[' THEN @iDanhSach ELSE N'[' + @iDanhSach + N']' END;
            INSERT #in (Stt, Id, DuAnId, Moi)
            SELECT CAST(j.[key] AS INT), TRY_CAST(JSON_VALUE(j.value, '$.Id') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER), 0
            FROM OPENJSON(@arr) j;
            UPDATE i SET Moi = 1, Id = ISNULL(i.Id, NEWID()) FROM #in i
            WHERE i.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = i.Id);
            UPDATE i SET DuAnId = x.DuAnId FROM #in i JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = i.Id WHERE i.Moi = 0;
            IF EXISTS (SELECT 1 FROM #in WHERE DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = #in.DuAnId AND d.IsDeleted = 0))
                THROW 51904, N'Đợt thu chưa gắn dự án hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM #in i JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = i.Id WHERE i.Moi = 0 AND ISNULL(x.IsDeleted, 0) = 1)
                THROW 51905, N'Đợt thu đã bị xoá — phục hồi trước khi sửa.', 1;
            INSERT #s (Id, Truong, GiaTri)
            SELECT i.Id, k.[key], NULLIF(LTRIM(RTRIM(k.value)), N'')
            FROM OPENJSON(@arr) j JOIN #in i ON i.Stt = CAST(j.[key] AS INT)
            CROSS APPLY OPENJSON(j.value) k
            WHERE k.[key] IN ('TenDot', 'SoDot', 'LoaiDot', 'HopDongId', 'PhuLucId', 'MocDieuKien', 'TyLePhanTram', 'SoTien', 'NgayDuKien',
                              'NgayNghiemThu', 'NgayXuatHoaDon', 'SoHoaDon', 'NgayThucTe', 'DaThanhToan', 'GhiChu');
            -- có tỷ lệ mà không có số tiền → số tiền = tỷ lệ × (phụ lục nếu đợt phụ lục, ngược lại giá trị hợp đồng / giá trị HĐ dự án)
            INSERT #s (Id, Truong, GiaTri)
            SELECT i.Id, 'SoTien', CONVERT(NVARCHAR(50), CAST(ROUND(TRY_CAST(t.GiaTri AS FLOAT) / 100.0 *
                       COALESCE(pl.GiaTriThayDoi, NULLIF(h.GiaTriHopDong, 0), NULLIF(da.GiaTriHD, 0), 0), 0) AS DECIMAL(18, 0)))
            FROM #in i JOIN #s t ON t.Id = i.Id AND t.Truong = 'TyLePhanTram' AND t.GiaTri IS NOT NULL
            LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = i.Id
            OUTER APPLY (SELECT TOP 1 TRY_CAST(GiaTri AS UNIQUEIDENTIFIER) v FROM #s s WHERE s.Id = i.Id AND s.Truong = 'PhuLucId') sp
            OUTER APPLY (SELECT TOP 1 TRY_CAST(GiaTri AS UNIQUEIDENTIFIER) v FROM #s s WHERE s.Id = i.Id AND s.Truong = 'HopDongId') sh
            LEFT JOIN dbo.DUAN_QUANLYDUAN_PHULUCHD pl ON pl.Id = COALESCE(sp.v, x.PhuLucId) AND ISNULL(pl.IsDeleted, 0) = 0
            OUTER APPLY (SELECT TOP 1 hh.GiaTriHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG hh WHERE ISNULL(hh.IsDeleted, 0) = 0
                         AND (hh.Id = COALESCE(sh.v, x.HopDongId) OR (COALESCE(sh.v, x.HopDongId) IS NULL AND hh.DuAnId = i.DuAnId)) ORDER BY hh.NgayTao) h
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = i.DuAnId
            WHERE NOT EXISTS (SELECT 1 FROM #s s WHERE s.Id = i.Id AND s.Truong = 'SoTien' AND s.GiaTri IS NOT NULL);
            -- nhập ngày tiền về mà không nói «đã thanh toán» → ghi kèm (để nhật ký / phục hồi đủ)
            INSERT #s (Id, Truong, GiaTri)
            SELECT t.Id, 'DaThanhToan', CASE WHEN t.GiaTri IS NOT NULL THEN N'1' ELSE N'0' END FROM #s t
            WHERE t.Truong = 'NgayThucTe' AND NOT EXISTS (SELECT 1 FROM #s d WHERE d.Id = t.Id AND d.Truong = 'DaThanhToan');
            DELETE s FROM #s s WHERE s.Truong = 'SoTien' AND s.GiaTri IS NULL AND EXISTS (SELECT 1 FROM #s t WHERE t.Id = s.Id AND t.Truong = 'SoTien' AND t.GiaTri IS NOT NULL);
        END
        ELSE IF @lenh = 'XOA'
        BEGIN
            DECLARE @xId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Id') AS UNIQUEIDENTIFIER);
            INSERT #in SELECT 1, x.Id, x.DuAnId, 0 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @xId AND ISNULL(x.IsDeleted, 0) = 0;
            IF NOT EXISTS (SELECT 1 FROM #in) THROW 51906, N'Không tìm thấy đợt thu.', 1;
            IF EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = @xId AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')
                THROW 51907, N'Đợt đã được cấn trừ tiền thu — huỷ cấn trừ (Hợp đồng › Thu trước) trước khi xoá.', 1;
            INSERT #s (Id, Truong, GiaTri) VALUES (@xId, '_XOA', N'1');
        END
        ELSE    -- PHUCHOI: đảo một lần sửa đợt thu (chung nhật ký với sheet Điều hành)
        BEGIN
            SET @lanGoc = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LanId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_DIEUHANH_LS WHERE LanId = @lanGoc AND Bang = 'DOTTT' AND ISNULL(DaPhucHoi, 0) = 0)
                THROW 51908, N'Không tìm thấy lần sửa (hoặc đã phục hồi).', 1;
            INSERT #in SELECT DISTINCT 1, l.BanGhiId, l.DuAnId, 0 FROM dbo.DUAN_DIEUHANH_LS l WHERE l.LanId = @lanGoc AND l.Bang = 'DOTTT';
            INSERT #s (Id, Truong, GiaTri)
            SELECT l.BanGhiId, CASE l.Truong WHEN '_THEM' THEN '_XOA' WHEN '_XOA' THEN '_KHOIPHUC' ELSE l.Truong END,
                   CASE WHEN l.Truong IN ('_THEM', '_XOA') THEN N'1' ELSE l.GiaTriCu END
            FROM dbo.DUAN_DIEUHANH_LS l WHERE l.LanId = @lanGoc AND l.Bang = 'DOTTT'
              AND l.Truong IN ('_THEM', '_XOA', 'TenDot', 'SoDot', 'LoaiDot', 'HopDongId', 'PhuLucId', 'MocDieuKien', 'TyLePhanTram', 'SoTien',
                               'NgayDuKien', 'NgayNghiemThu', 'NgayXuatHoaDon', 'SoHoaDon', 'NgayThucTe', 'DaThanhToan', 'GhiChu');
            SET @iLyDo = ISNULL(@iLyDo, N'Phục hồi lần sửa đợt thu');
        END

        -- dự án được phân công
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND EXISTS (SELECT 1 FROM #in i JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = i.DuAnId
              WHERE NOT (da.NguoiChuTriId = @iTaiKhoanId OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
            THROW 51909, N'Bạn không được phân công dự án này.', 1;
        -- kiểm dữ liệu
        IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('SoDot', 'LoaiDot') AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS INT) IS NULL)
           OR EXISTS (SELECT 1 FROM #s WHERE Truong IN ('SoTien', 'TyLePhanTram') AND GiaTri IS NOT NULL AND TRY_CAST(REPLACE(GiaTri, ',', '') AS FLOAT) IS NULL)
            THROW 51910, N'Giá trị số không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('SoTien', 'TyLePhanTram') AND TRY_CAST(REPLACE(GiaTri, ',', '') AS FLOAT) < 0)
            THROW 51911, N'Số tiền / tỷ lệ không được âm.', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong LIKE 'Ngay%' AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS DATE) IS NULL)
            THROW 51912, N'Ngày không hợp lệ (định dạng yyyy-MM-dd).', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('HopDongId', 'PhuLucId') AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS UNIQUEIDENTIFIER) IS NULL)
            THROW 51913, N'Mã hợp đồng / phụ lục không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM #s s JOIN #in i ON i.Id = s.Id WHERE s.Truong = 'HopDongId' AND s.GiaTri IS NOT NULL
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.Id = TRY_CAST(s.GiaTri AS UNIQUEIDENTIFIER) AND h.DuAnId = i.DuAnId AND ISNULL(h.IsDeleted, 0) = 0))
            THROW 51914, N'Hợp đồng không thuộc dự án.', 1;
        IF EXISTS (SELECT 1 FROM #s s JOIN #in i ON i.Id = s.Id WHERE s.Truong = 'PhuLucId' AND s.GiaTri IS NOT NULL
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.Id = TRY_CAST(s.GiaTri AS UNIQUEIDENTIFIER) AND p.DuAnId = i.DuAnId AND ISNULL(p.IsDeleted, 0) = 0))
            THROW 51915, N'Phụ lục không thuộc dự án.', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong = 'TenDot' AND GiaTri IS NULL AND @lenh = 'LUU')
            THROW 51916, N'Tên đợt không được để trống.', 1;
        IF NOT EXISTS (SELECT 1 FROM #s) AND NOT EXISTS (SELECT 1 FROM #in WHERE Moi = 1) THROW 51917, N'Không có gì để lưu.', 1;

        BEGIN TRAN;
        /* thêm đợt mới: dự án chưa có hợp đồng → tạo «hợp đồng chính» (như sheet Điều hành tài chính) */
        IF EXISTS (SELECT 1 FROM #in WHERE Moi = 1)
        BEGIN
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT NEWID(), da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
                   ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi lập kế hoạch thu (Chi phí dự án)', GETDATE(), @iUserName, 1, 0
            FROM dbo.DUAN_QUANLYDUAN da
            WHERE da.Id IN (SELECT DuAnId FROM #in i WHERE i.Moi = 1
                            AND NOT EXISTS (SELECT 1 FROM #s s WHERE s.Id = i.Id AND s.Truong = 'HopDongId' AND s.GiaTri IS NOT NULL))
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = da.Id AND ISNULL(h.IsDeleted, 0) = 0);
            INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            SELECT i.Id, (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = i.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao),
                   i.DuAnId, ISNULL((SELECT MAX(x.SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = i.DuAnId AND ISNULL(x.IsDeleted, 0) = 0), 0)
                     + ROW_NUMBER() OVER (PARTITION BY i.DuAnId ORDER BY i.Stt),
                   N'Đợt mới', 0, 0, GETDATE(), @iUserName, GETDATE(), @iUserName, 1, 0
            FROM #in i WHERE i.Moi = 1;
            INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
            SELECT @lan, 'DOTTT', i.Id, i.DuAnId, '_THEM', NULL, N'Thêm đợt thu', ISNULL(@iLyDo, N'Kế hoạch thu'), @iUserName FROM #in i WHERE i.Moi = 1;
        END
        /* nhật ký từng ô (giá trị cũ ≠ mới) */
        INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
        SELECT @lan, 'DOTTT', x.Id, x.DuAnId, s.Truong, v.Cu,
               CASE s.Truong WHEN '_XOA' THEN N'Xoá đợt thu' WHEN '_KHOIPHUC' THEN N'Khôi phục đợt thu' ELSE s.GiaTri END,
               ISNULL(@iLyDo, N'Kế hoạch thu'), @iUserName
        FROM #s s JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = s.Id
        JOIN #in i ON i.Id = s.Id AND i.Moi = 0
        CROSS APPLY (SELECT CASE s.Truong
                WHEN 'TenDot' THEN x.TenDot WHEN 'SoDot' THEN CONVERT(NVARCHAR(20), x.SoDot) WHEN 'LoaiDot' THEN CONVERT(NVARCHAR(5), x.LoaiDot)
                WHEN 'HopDongId' THEN CONVERT(NVARCHAR(36), x.HopDongId) WHEN 'PhuLucId' THEN CONVERT(NVARCHAR(36), x.PhuLucId)
                WHEN 'MocDieuKien' THEN x.MocDieuKien WHEN 'TyLePhanTram' THEN CONVERT(NVARCHAR(30), x.TyLePhanTram)
                WHEN 'SoTien' THEN CONVERT(NVARCHAR(50), CAST(x.SoTien AS DECIMAL(18, 0)))
                WHEN 'NgayDuKien' THEN CONVERT(NVARCHAR(10), x.NgayDuKien, 23) WHEN 'NgayNghiemThu' THEN CONVERT(NVARCHAR(10), x.NgayNghiemThu, 23)
                WHEN 'NgayXuatHoaDon' THEN CONVERT(NVARCHAR(10), x.NgayXuatHoaDon, 23) WHEN 'SoHoaDon' THEN x.SoHoaDon
                WHEN 'NgayThucTe' THEN CONVERT(NVARCHAR(10), x.NgayThucTe, 23) WHEN 'DaThanhToan' THEN CONVERT(NVARCHAR(5), CAST(x.DaThanhToan AS INT))
                WHEN 'GhiChu' THEN x.GhiChu WHEN '_XOA' THEN N'(có)' WHEN '_KHOIPHUC' THEN N'(đã xoá)' END Cu) v
        WHERE ISNULL(v.Cu, N'') <> ISNULL(CASE WHEN s.Truong IN ('_XOA', '_KHOIPHUC') THEN N'#' ELSE s.GiaTri END, N'')
          AND NOT ISNULL(CASE WHEN s.Truong = 'SoTien' THEN CASE WHEN TRY_CAST(v.Cu AS DECIMAL(18, 0)) = TRY_CAST(ROUND(TRY_CAST(REPLACE(s.GiaTri, ',', '') AS FLOAT), 0) AS DECIMAL(18, 0)) THEN 1 END
                                 WHEN s.Truong LIKE 'Ngay%' THEN CASE WHEN TRY_CAST(v.Cu AS DATE) = TRY_CAST(s.GiaTri AS DATE) THEN 1 END
                                 WHEN s.Truong IN ('HopDongId', 'PhuLucId') THEN CASE WHEN TRY_CAST(v.Cu AS UNIQUEIDENTIFIER) = TRY_CAST(s.GiaTri AS UNIQUEIDENTIFIER) THEN 1 END
                                 WHEN s.Truong = 'DaThanhToan' THEN CASE WHEN v.Cu = CASE WHEN s.GiaTri IN ('1', 'true', N'có') THEN N'1' ELSE N'0' END THEN 1 END END, 0) = 1;
        /* gom theo dòng rồi cập nhật 1 lần (UPDATE…FROM JOIN nhiều ô cùng dòng chỉ áp 1) */
        SELECT Id,
            MAX(CASE WHEN Truong = 'TenDot' THEN 1 ELSE 0 END) cTen, MAX(CASE WHEN Truong = 'TenDot' THEN GiaTri END) vTen,
            MAX(CASE WHEN Truong = 'SoDot' THEN 1 ELSE 0 END) cSo, MAX(CASE WHEN Truong = 'SoDot' THEN GiaTri END) vSo,
            MAX(CASE WHEN Truong = 'LoaiDot' THEN 1 ELSE 0 END) cLoai, MAX(CASE WHEN Truong = 'LoaiDot' THEN GiaTri END) vLoai,
            MAX(CASE WHEN Truong = 'HopDongId' THEN 1 ELSE 0 END) cHdId, MAX(CASE WHEN Truong = 'HopDongId' THEN GiaTri END) vHdId,
            MAX(CASE WHEN Truong = 'PhuLucId' THEN 1 ELSE 0 END) cPl, MAX(CASE WHEN Truong = 'PhuLucId' THEN GiaTri END) vPl,
            MAX(CASE WHEN Truong = 'MocDieuKien' THEN 1 ELSE 0 END) cMoc, MAX(CASE WHEN Truong = 'MocDieuKien' THEN GiaTri END) vMoc,
            MAX(CASE WHEN Truong = 'TyLePhanTram' THEN 1 ELSE 0 END) cTl, MAX(CASE WHEN Truong = 'TyLePhanTram' THEN GiaTri END) vTl,
            MAX(CASE WHEN Truong = 'SoTien' THEN 1 ELSE 0 END) cTien, MAX(CASE WHEN Truong = 'SoTien' THEN GiaTri END) vTien,
            MAX(CASE WHEN Truong = 'NgayDuKien' THEN 1 ELSE 0 END) cDk, MAX(CASE WHEN Truong = 'NgayDuKien' THEN GiaTri END) vDk,
            MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN 1 ELSE 0 END) cNt, MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN GiaTri END) vNt,
            MAX(CASE WHEN Truong = 'NgayXuatHoaDon' THEN 1 ELSE 0 END) cXhd, MAX(CASE WHEN Truong = 'NgayXuatHoaDon' THEN GiaTri END) vXhd,
            MAX(CASE WHEN Truong = 'SoHoaDon' THEN 1 ELSE 0 END) cHd, MAX(CASE WHEN Truong = 'SoHoaDon' THEN GiaTri END) vHd,
            MAX(CASE WHEN Truong = 'NgayThucTe' THEN 1 ELSE 0 END) cTt, MAX(CASE WHEN Truong = 'NgayThucTe' THEN GiaTri END) vTt,
            MAX(CASE WHEN Truong = 'DaThanhToan' THEN 1 ELSE 0 END) cDa, MAX(CASE WHEN Truong = 'DaThanhToan' THEN GiaTri END) vDa,
            MAX(CASE WHEN Truong = 'GhiChu' THEN 1 ELSE 0 END) cGc, MAX(CASE WHEN Truong = 'GhiChu' THEN GiaTri END) vGc,
            MAX(CASE WHEN Truong = '_XOA' THEN 1 ELSE 0 END) cXoa, MAX(CASE WHEN Truong = '_KHOIPHUC' THEN 1 ELSE 0 END) cKp
        INTO #st FROM #s WHERE Id IS NOT NULL GROUP BY Id;
        UPDATE x SET
            TenDot = CASE WHEN s.cTen = 1 THEN s.vTen ELSE x.TenDot END,
            SoDot = CASE WHEN s.cSo = 1 THEN TRY_CAST(s.vSo AS INT) ELSE x.SoDot END,
            LoaiDot = CASE WHEN s.cLoai = 1 THEN TRY_CAST(s.vLoai AS TINYINT) ELSE x.LoaiDot END,
            HopDongId = CASE WHEN s.cHdId = 1 AND s.vHdId IS NOT NULL THEN TRY_CAST(s.vHdId AS UNIQUEIDENTIFIER) ELSE x.HopDongId END,
            PhuLucId = CASE WHEN s.cPl = 1 THEN TRY_CAST(s.vPl AS UNIQUEIDENTIFIER) ELSE x.PhuLucId END,
            MocDieuKien = CASE WHEN s.cMoc = 1 THEN s.vMoc ELSE x.MocDieuKien END,
            TyLePhanTram = CASE WHEN s.cTl = 1 THEN TRY_CAST(s.vTl AS FLOAT) ELSE x.TyLePhanTram END,
            SoTien = CASE WHEN s.cTien = 1 THEN ISNULL(ROUND(TRY_CAST(REPLACE(s.vTien, ',', '') AS FLOAT), 0), 0) ELSE x.SoTien END,
            NgayDuKien = CASE WHEN s.cDk = 1 THEN TRY_CAST(s.vDk AS DATE) ELSE x.NgayDuKien END,
            NgayNghiemThu = CASE WHEN s.cNt = 1 THEN TRY_CAST(s.vNt AS DATE) ELSE x.NgayNghiemThu END,
            NgayXuatHoaDon = CASE WHEN s.cXhd = 1 THEN TRY_CAST(s.vXhd AS DATE) ELSE x.NgayXuatHoaDon END,
            SoHoaDon = CASE WHEN s.cHd = 1 THEN s.vHd ELSE x.SoHoaDon END,
            NgayThucTe = CASE WHEN s.cTt = 1 THEN TRY_CAST(s.vTt AS DATE) ELSE x.NgayThucTe END,
            DaThanhToan = CASE WHEN s.cDa = 1 THEN CASE WHEN s.vDa IN ('1', 'true', N'có') THEN 1 ELSE 0 END
                               WHEN s.cTt = 1 THEN CASE WHEN s.vTt IS NOT NULL THEN 1 ELSE 0 END ELSE x.DaThanhToan END,  -- có ngày tiền về = đã thu
            GhiChu = CASE WHEN s.cGc = 1 THEN s.vGc ELSE x.GhiChu END,
            IsDeleted = CASE WHEN s.cXoa = 1 THEN 1 WHEN s.cKp = 1 THEN 0 ELSE x.IsDeleted END,
            NgayXoa = CASE WHEN s.cXoa = 1 THEN GETDATE() WHEN s.cKp = 1 THEN NULL ELSE x.NgayXoa END,
            NguoiXoa = CASE WHEN s.cXoa = 1 THEN @iUserName WHEN s.cKp = 1 THEN NULL ELSE x.NguoiXoa END,
            NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #st s ON s.Id = x.Id;
        IF @lenh = 'PHUCHOI'
            UPDATE dbo.DUAN_DIEUHANH_LS SET DaPhucHoi = 1 WHERE LanId = @lanGoc AND Bang = 'DOTTT';
        COMMIT;
        SELECT CAST(@lan AS VARCHAR(36)) LanId, (SELECT COUNT(*) FROM #in) SoDot,
               (SELECT CAST(Id AS VARCHAR(36)) Id FROM #in FOR JSON PATH) DsId;
        RETURN;
    END

    IF @lenh = 'HOSO'   -- hồ sơ thanh toán của đợt → TC_THU_THEODOI (một nguồn với màn Theo dõi thu)
    BEGIN
        DECLARE @dot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DotId') AS UNIQUEIDENTIFIER);
        DECLARE @dDuAn UNIQUEIDENTIFIER, @dTen NVARCHAR(500);
        SELECT @dDuAn = x.DuAnId, @dTen = CONCAT(N'Đợt ', x.SoDot, N' · ', x.TenDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @dot AND ISNULL(x.IsDeleted, 0) = 0;
        IF @dDuAn IS NULL THROW 51906, N'Không tìm thấy đợt thu.', 1;
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @dDuAn AND (da.NguoiChuTriId = @iTaiKhoanId
              OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
            THROW 51909, N'Bạn không được phân công dự án này.', 1;
        SELECT [key] k, NULLIF(LTRIM(RTRIM(value)), N'') v INTO #h FROM OPENJSON(@iDanhSach)
        WHERE [key] IN ('NgayGuiHoSo', 'BanLuu', 'NgayThuHoiBanLuu', 'ViecCanLam', 'HanXuLy', 'NguoiPhuTrachId', 'BaoLanh', 'GhiChu');
        IF EXISTS (SELECT 1 FROM #h WHERE k IN ('NgayGuiHoSo', 'NgayThuHoiBanLuu', 'HanXuLy') AND v IS NOT NULL AND TRY_CAST(v AS DATE) IS NULL)
            THROW 51912, N'Ngày không hợp lệ (định dạng yyyy-MM-dd).', 1;
        IF EXISTS (SELECT 1 FROM #h WHERE k = 'BanLuu' AND ISNULL(TRY_CAST(v AS INT), -1) NOT IN (0, 1, 2)) THROW 51918, N'Trạng thái bản lưu không hợp lệ.', 1;
        DECLARE @tdId UNIQUEIDENTIFIER = (SELECT TOP 1 t.Id FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = @dot AND t.IsDeleted = 0 ORDER BY ISNULL(t.NgaySua, t.NgayTao) DESC);
        DECLARE @pt UNIQUEIDENTIFIER = TRY_CAST((SELECT v FROM #h WHERE k = 'NguoiPhuTrachId') AS UNIQUEIDENTIFIER);
        BEGIN TRAN;
        IF @tdId IS NULL
        BEGIN
            SET @tdId = NEWID();
            INSERT dbo.TC_THU_THEODOI (Id, DuAnId, DotThanhToanId, NoiDung, NguoiPhuTrachId, NguoiPhuTrachTen, BanLuu, NguoiTao, NgayTao)
            SELECT @tdId, @dDuAn, @dot, @dTen, @pt, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @pt), 1, @iUserName, GETDATE();
            INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi) VALUES (@tdId, 'THEM', N'Tạo từ Kế hoạch thu (Chi phí dự án)', @iUserName);
        END
        ELSE
            INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi)
            SELECT @tdId, 'SUA', (SELECT t.* FROM dbo.TC_THU_THEODOI t WHERE t.Id = @tdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName;
        UPDATE t SET
            NgayGuiHoSo = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NgayGuiHoSo') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'NgayGuiHoSo') AS DATE) ELSE t.NgayGuiHoSo END,
            BanLuu = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'BanLuu') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'BanLuu') AS TINYINT) ELSE t.BanLuu END,
            NgayThuHoiBanLuu = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NgayThuHoiBanLuu') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'NgayThuHoiBanLuu') AS DATE)
                                    WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'BanLuu' AND v = '2') AND t.NgayThuHoiBanLuu IS NULL THEN @homNay ELSE t.NgayThuHoiBanLuu END,
            ViecCanLam = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'ViecCanLam') THEN (SELECT v FROM #h WHERE k = 'ViecCanLam') ELSE t.ViecCanLam END,
            HanXuLy = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'HanXuLy') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'HanXuLy') AS DATE) ELSE t.HanXuLy END,
            BaoLanh = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'BaoLanh') THEN (SELECT v FROM #h WHERE k = 'BaoLanh') ELSE t.BaoLanh END,
            GhiChu = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'GhiChu') THEN (SELECT v FROM #h WHERE k = 'GhiChu') ELSE t.GhiChu END,
            NguoiPhuTrachId = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NguoiPhuTrachId') THEN @pt ELSE t.NguoiPhuTrachId END,
            NguoiPhuTrachTen = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NguoiPhuTrachId') THEN (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @pt) ELSE t.NguoiPhuTrachTen END,
            NguoiSua = @iUserName, NgaySua = GETDATE()
        FROM dbo.TC_THU_THEODOI t WHERE t.Id = @tdId;
        COMMIT;
        SELECT CAST(@tdId AS VARCHAR(36)) TheoDoiId;
        RETURN;
    END

    IF @lenh = 'GANPHIEU'   -- gắn phiếu thu sẵn có vào đợt (không nhập lại tiền)
    BEGIN
        DECLARE @gDot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DotId') AS UNIQUEIDENTIFIER),
                @gPt UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.PhieuThuId') AS UNIQUEIDENTIFIER),
                @gTien DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoTien') AS DECIMAL(18, 2));
        DECLARE @gHd UNIQUEIDENTIFIER, @gDa UNIQUEIDENTIFIER;
        SELECT @gHd = x.HopDongId, @gDa = x.DuAnId FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @gDot AND ISNULL(x.IsDeleted, 0) = 0;
        IF @gDa IS NULL THROW 51906, N'Không tìm thấy đợt thu.', 1;
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @gDa AND (da.NguoiChuTriId = @iTaiKhoanId
              OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
            THROW 51909, N'Bạn không được phân công dự án này.', 1;
        IF @gHd IS NULL THROW 51920, N'Đợt chưa gắn hợp đồng.', 1;
        /* mô hình sẵn có (Hợp đồng › Thu trước): phiếu thu → hợp đồng (dòng THU), rồi cấn trừ vào đợt (dòng CANTRU, đủ thì đợt «đã thu»).
           Gọi lại 2 SP sẵn có, không tự ghi bảng. PhieuThuId trống = chỉ cấn trừ từ số dư thu trước của hợp đồng. */
        DECLARE @gCon DECIMAL(18, 2) = ISNULL((SELECT ISNULL(x.SoTien, 0) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @gDot), 0)
              - ISNULL((SELECT SUM(SoTien) FROM dbo.KT_HOPDONG_THUTRUOC WHERE DotThanhToanId = @gDot AND Loai = 'CANTRU' AND IsDeleted = 0), 0);
        IF @gCon <= 0 THROW 51615, N'Đợt này đã được cấn trừ đủ.', 1;
        IF @gPt IS NOT NULL
        BEGIN
            DECLARE @gTong DECIMAL(18, 2), @gPtDa UNIQUEIDENTIFIER;
            SELECT @gTong = CAST(TongThu AS DECIMAL(18, 2)), @gPtDa = DuAnId FROM dbo.TAICHINH_QUANLYTHU WHERE Id = @gPt AND ISNULL(IsDeleted, 0) = 0;
            IF @gTong IS NULL THROW 51602, N'Không tìm thấy phiếu thu.', 1;
            IF @gPtDa IS NULL OR @gPtDa <> @gDa THROW 51603, N'Phiếu thu không thuộc dự án của đợt.', 1;
            DECLARE @gConPt DECIMAL(18, 2) = @gTong - (SELECT ISNULL(SUM(SoTien), 0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE PhieuThuId = @gPt AND IsDeleted = 0);
            IF @gConPt <= 0 THROW 51604, N'Phiếu thu đã được gắn hết.', 1;
            IF @gTien IS NULL SET @gTien = CASE WHEN @gConPt < @gCon THEN @gConPt ELSE @gCon END;
            IF @gTien > @gConPt THROW 51605, N'Số tiền vượt phần còn lại của phiếu thu.', 1;
        END
        IF @gTien IS NOT NULL AND @gTien > @gCon THROW 51617, N'Số tiền vượt phần còn phải thu của đợt.', 1;
        DECLARE @r1 TABLE (SoTien DECIMAL(18, 2));
        DECLARE @r2 TABLE (SoTien DECIMAL(18, 2), SoDot INT, SoDuConLai DECIMAL(18, 2));
        BEGIN TRAN;
        IF @gPt IS NOT NULL
            INSERT @r1 EXEC dbo.sp_KT_THUTRUOC_GanPhieuThu @HopDongId = @gHd, @PhieuThuId = @gPt, @SoTien = @gTien, @GhiChu = N'Gắn từ Kế hoạch thu', @Nguoi = @iUserName;
        INSERT @r2 EXEC dbo.sp_KT_THUTRUOC_CanTru @HopDongId = @gHd, @DotThanhToanId = @gDot, @SoTien = @gTien, @GhiChu = N'Cấn trừ từ Kế hoạch thu', @Nguoi = @iUserName;
        COMMIT;
        SELECT SoTien, SoDuConLai FROM @r2;
        RETURN;
    END

    /* ===================================== ĐỌC ===================================== */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, ISNULL(da.GiaTriHD, 0) GiaTriHD
    INTO #da FROM dbo.DUAN_QUANLYDUAN da
    WHERE da.IsDeleted = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));
    IF @lenh IN ('DUAN', 'LS') AND @iDuAnId IS NULL THROW 51919, N'Chọn một dự án.', 1;
    IF @lenh IN ('DUAN', 'LS') AND NOT EXISTS (SELECT 1 FROM #da) THROW 51909, N'Bạn không được xem dự án này.', 1;

    IF @lenh = 'LS'
    BEGIN
        SELECT TOP 300 CAST(l.LanId AS VARCHAR(36)) LanId, CAST(l.BanGhiId AS VARCHAR(36)) DotId, x.SoDot, x.TenDot, l.Truong, l.GiaTriCu, l.GiaTriMoi,
               l.LyDo, l.NguoiSua, l.NgaySua, ISNULL(l.DaPhucHoi, 0) DaPhucHoi
        FROM dbo.DUAN_DIEUHANH_LS l LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = l.BanGhiId
        WHERE l.Bang = 'DOTTT' AND l.DuAnId = @iDuAnId
        ORDER BY l.NgaySua DESC;
        RETURN;
    END

    /* đợt thu (kế hoạch) — quy đổi VND như Điều hành tài chính */
    SELECT x.Id, x.DuAnId, x.HopDongId, x.PhuLucId, x.SoDot, x.TenDot, x.LoaiDot, x.MocDieuKien, x.TyLePhanTram,
           CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)) SoTien,
           CAST(x.NgayDuKien AS DATE) NgayDuKien, x.NgayNghiemThu, x.NgayXuatHoaDon, x.SoHoaDon, CAST(x.NgayThucTe AS DATE) NgayThucTe,
           CAST(ISNULL(x.DaThanhToan, 0) AS BIT) DaThanhToan, x.GhiChu, h.SoHopDong
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
    LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0;
    /* đợt đã được trả bằng phiếu thu (cấn trừ thu trước của hợp đồng — KT_HOPDONG_THUTRUOC dòng CANTRU) */
    SELECT t.DotThanhToanId DotId, SUM(t.SoTien) DaThuPhieu, COUNT(*) SoPhieu, MAX(t.Ngay) NgayPhieu
    INTO #gan FROM dbo.KT_HOPDONG_THUTRUOC t JOIN #dot o ON o.Id = t.DotThanhToanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU' GROUP BY t.DotThanhToanId;
    /* hồ sơ thanh toán (Theo dõi thu) — bản mới nhất mỗi đợt */
    ;WITH r AS (SELECT t.*, ROW_NUMBER() OVER (PARTITION BY t.DotThanhToanId ORDER BY ISNULL(t.NgaySua, t.NgayTao) DESC) rn
                FROM dbo.TC_THU_THEODOI t JOIN #dot o ON o.Id = t.DotThanhToanId WHERE t.IsDeleted = 0)
    SELECT r.Id TheoDoiId, r.DotThanhToanId DotId, r.NgayGuiHoSo, r.NgayXuatHoaDon, r.NgayThuTien, r.BanLuu, r.NgayThuHoiBanLuu, r.ViecCanLam, r.HanXuLy,
           r.NguoiPhuTrachId, r.NguoiPhuTrachTen, r.TrangThai,
           (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'TCTHU' AND k.RefId = r.Id AND ISNULL(k.IsDeleted, 0) = 0) SoTep
    INTO #hs FROM r WHERE r.rn = 1;

    SELECT o.*, ISNULL(g.DaThuPhieu, 0) DaThuPhieu, ISNULL(g.SoPhieu, 0) SoPhieu,
           CAST(CASE WHEN g.DotId IS NOT NULL THEN g.DaThuPhieu WHEN o.DaThanhToan = 1 OR o.NgayThucTe IS NOT NULL THEN o.SoTien ELSE 0 END AS DECIMAL(18, 0)) DaThu,
           COALESCE(o.NgayThucTe, g.NgayPhieu) NgayTienVe,
           hs.TheoDoiId, hs.NgayGuiHoSo, COALESCE(o.NgayXuatHoaDon, hs.NgayXuatHoaDon) NgayXuatHD, ISNULL(CAST(hs.BanLuu AS INT), -1) BanLuu, hs.NgayThuHoiBanLuu,
           hs.ViecCanLam, hs.HanXuLy, hs.NguoiPhuTrachTen, ISNULL(hs.SoTep, 0) SoTep
    INTO #d2 FROM #dot o LEFT JOIN #gan g ON g.DotId = o.Id LEFT JOIN #hs hs ON hs.DotId = o.Id;
    /* trạng thái tiền + hồ sơ + «Cần làm gì?» (mục 5.1: kiểm soát chéo tiền ↔ hồ sơ) */
    SELECT d.*,
           CASE WHEN d.DaThu >= d.SoTien AND d.SoTien > 0 OR (d.DaThu > 0 AND d.SoTien = 0) THEN 'DATHU'
                WHEN d.DaThu > 0 THEN 'MOTPHAN'
                WHEN d.NgayDuKien < @homNay THEN 'QUAHAN'
                WHEN d.NgayDuKien < DATEADD(DAY, 8, @homNay) THEN 'DENHAN'
                ELSE 'CHUA' END TrangThaiTien,
           CASE WHEN d.BanLuu = 2 THEN 'DATHUHOI'
                WHEN d.NgayGuiHoSo IS NOT NULL OR d.NgayXuatHD IS NOT NULL THEN CASE WHEN d.BanLuu = 0 THEN 'KHONGCAN' ELSE 'CHOTHUHOI' END
                ELSE 'CHUAGUI' END TrangThaiHoSo
    INTO #d3 FROM #d2 d;
    -- 16/12: quá ngày kế hoạch nhưng chưa nghiệm thu / chưa xuất hoá đơn / chưa gửi đề nghị → «đến hạn» kế hoạch, chưa phải nợ quá hạn
    UPDATE #d3 SET TrangThaiTien = 'DENHAN' WHERE TrangThaiTien = 'QUAHAN' AND dbo.fn_TC_DotPhatSinhNo(Id) = 0;
    SELECT d.*,
           CASE WHEN NULLIF(d.ViecCanLam, N'') IS NOT NULL THEN d.ViecCanLam
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHOTHUHOI' AND d.SoTep > 0 THEN N'Đã có tiền + bản scan — thu hồi bản cứng lưu kho'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHOTHUHOI' THEN N'Đã thu tiền — thu hồi bộ hồ sơ gốc'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHUAGUI' AND d.TheoDoiId IS NULL THEN N'Đã thu — cập nhật hồ sơ thanh toán'
                WHEN d.TrangThaiTien = 'DATHU' THEN N'Hoàn tất'
                WHEN d.TrangThaiTien = 'MOTPHAN' THEN N'Đôn đốc thu phần còn lại'
                WHEN d.TrangThaiHoSo IN ('CHOTHUHOI', 'KHONGCAN', 'DATHUHOI') AND d.TrangThaiTien = 'QUAHAN' THEN N'Đã gửi hồ sơ — đôn đốc thu tiền (quá hạn)'
                WHEN d.TrangThaiHoSo IN ('CHOTHUHOI', 'KHONGCAN', 'DATHUHOI') THEN N'Đã gửi hồ sơ — chờ tiền về'
                WHEN d.TrangThaiTien = 'DENHAN' AND d.NgayDuKien < @homNay AND dbo.fn_TC_DotPhatSinhNo(d.Id) = 0 THEN N'Quá ngày kế hoạch — hoàn thiện nghiệm thu để đề nghị thanh toán'
                WHEN d.TrangThaiTien IN ('QUAHAN', 'DENHAN') OR d.NgayNghiemThu IS NOT NULL THEN N'Xuất hoá đơn & gửi hồ sơ thanh toán'
                ELSE N'Chờ ' + ISNULL(NULLIF(d.MocDieuKien, N''), N'đến hạn') END CanLam,
           CASE WHEN d.TrangThaiTien = 'QUAHAN' THEN 'bad'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo IN ('DATHUHOI', 'KHONGCAN') THEN 'ok'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHUAGUI' AND d.TheoDoiId IS NULL THEN 'mute'
                WHEN d.TrangThaiTien IN ('DENHAN', 'MOTPHAN') OR d.TrangThaiHoSo = 'CHOTHUHOI' THEN 'warn'
                ELSE 'mute' END MucDo,
           CASE WHEN d.TrangThaiTien = 'QUAHAN' THEN DATEDIFF(DAY, d.NgayDuKien, @homNay) END TreNgay
    INTO #d4 FROM #d3 d;

    /* thực thu = phiếu thu của dự án + đợt đã thu chưa gắn phiếu thu */
    SELECT q.Id, q.DuAnId, CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS DATE) Ngay, CAST(ISNULL(q.TongThu, 0) AS DECIMAL(18, 0)) SoTien,
           q.SoPhieu, LEFT(ISNULL(q.NoiDungThu, q.LyDo), 500) NoiDung,
           (SELECT ISNULL(SUM(t.SoTien), 0) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.PhieuThuId = q.Id AND t.Loai = 'THU' AND ISNULL(t.IsDeleted, 0) = 0) DaGan
    INTO #pt FROM dbo.TAICHINH_QUANLYTHU q JOIN #da d ON d.Id = q.DuAnId WHERE ISNULL(q.IsDeleted, 0) = 0;
    SELECT DuAnId, Ngay, SoTien, 'PHIEUTHU' Nguon, Id NguonId INTO #thu FROM #pt;
    INSERT #thu SELECT o.DuAnId, CAST(COALESCE(o.NgayThucTe, o.NgayNghiemThu, o.NgayDuKien, @homNay) AS DATE), o.SoTien, 'DOT', o.Id
    FROM #d4 o WHERE (o.DaThanhToan = 1 OR o.NgayThucTe IS NOT NULL) AND o.SoPhieu = 0;

    /* kế hoạch chi (phiên bản mới nhất) */
    ;WITH r AS (SELECT kh.DuAnId, ISNULL(kh.TongChiPhiKeHoach, 0) TongKeHoach, ROW_NUMBER() OVER (PARTITION BY kh.DuAnId ORDER BY kh.PhienBan DESC, kh.NgaySua DESC) rn
                FROM dbo.DUAN_KEHOACH_CHIPHI kh JOIN #da d ON d.Id = kh.DuAnId WHERE ISNULL(kh.IsDeleted, 0) = 0)
    SELECT DuAnId, TongKeHoach INTO #khc FROM r WHERE rn = 1;

    IF @lenh = 'DS'
    BEGIN
        SELECT CAST(d.Id AS VARCHAR(36)) DuAnId,
               ISNULL(o.KeHoachThu, 0) KeHoachThu, ISNULL(t.ThucThu, 0) DaThu,
               CASE WHEN ISNULL(o.KeHoachThu, 0) > ISNULL(t.ThucThu, 0) THEN ISNULL(o.KeHoachThu, 0) - ISNULL(t.ThucThu, 0) ELSE 0 END ConPhaiThu,
               ISNULL(o.SoDot, 0) SoDot, ISNULL(o.SoQuaHan, 0) SoQuaHan, ISNULL(o.TienQuaHan, 0) TienQuaHan, ISNULL(o.SoCanhBaoHoSo, 0) SoCanhBaoHoSo,
               o.NgayThuKeTiep, ISNULL(k.TongKeHoach, 0) KeHoachChi
        FROM #da d
        LEFT JOIN (SELECT DuAnId, SUM(SoTien) KeHoachThu, COUNT(*) SoDot,
                          SUM(CASE WHEN TrangThaiTien = 'QUAHAN' THEN 1 ELSE 0 END) SoQuaHan,
                          SUM(CASE WHEN TrangThaiTien = 'QUAHAN' THEN SoTien - DaThu ELSE 0 END) TienQuaHan,
                          SUM(CASE WHEN TrangThaiTien = 'DATHU' AND TrangThaiHoSo = 'CHOTHUHOI' THEN 1 ELSE 0 END) SoCanhBaoHoSo,
                          MIN(CASE WHEN TrangThaiTien NOT IN ('DATHU') THEN NgayDuKien END) NgayThuKeTiep
                   FROM #d4 GROUP BY DuAnId) o ON o.DuAnId = d.Id
        LEFT JOIN (SELECT DuAnId, SUM(SoTien) ThucThu FROM #thu GROUP BY DuAnId) t ON t.DuAnId = d.Id
        LEFT JOIN #khc k ON k.DuAnId = d.Id
        WHERE o.DuAnId IS NOT NULL OR t.DuAnId IS NOT NULL;
        RETURN;
    END

    /* ---------- DUAN ---------- */
    DECLARE @hd DECIMAL(18, 0) = (SELECT SUM(ISNULL(h.GiaTriHopDong, 0)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0);
    DECLARE @pl DECIMAL(18, 0) = (SELECT SUM(ISNULL(p.GiaTriThayDoi, 0)) FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.DuAnId = @iDuAnId AND ISNULL(p.IsDeleted, 0) = 0);
    DECLARE @gtDa DECIMAL(18, 0) = (SELECT GiaTriHD FROM #da);
    DECLARE @gt DECIMAL(18, 0) = COALESCE(NULLIF(@hd, 0), @gtDa, 0) + ISNULL(@pl, 0);
    DECLARE @khThu DECIMAL(18, 0) = ISNULL((SELECT SUM(SoTien) FROM #d4), 0);
    DECLARE @daThu DECIMAL(18, 0) = ISNULL((SELECT SUM(SoTien) FROM #thu), 0);
    DECLARE @khChi DECIMAL(18, 0) = ISNULL((SELECT TongKeHoach FROM #khc), 0);
    -- 1 tổng
    SELECT CAST(@iDuAnId AS VARCHAR(36)) DuAnId, @gtDa GiaTriHDDuAn, ISNULL(@hd, 0) TongHopDong, ISNULL(@pl, 0) PhuLucTang, @gt GiaTriSauPhuLuc,
           @khThu KeHoachThu, @daThu DaThu, CASE WHEN @khThu > @daThu THEN @khThu - @daThu ELSE 0 END ConPhaiThu,
           CASE WHEN @gt > @khThu THEN @gt - @khThu ELSE 0 END ChuaChiaDot,
           @khChi KeHoachChi, CAST((CASE WHEN @gt > @khThu THEN @gt ELSE @khThu END) * dbo.fn_TC_TyLeCongTy(@iDuAnId) - @khChi AS DECIMAL(19, 0)) LaiKeHoach,
           (SELECT COUNT(*) FROM #d4) SoDot, (SELECT COUNT(*) FROM #d4 WHERE TrangThaiTien = 'QUAHAN') SoQuaHan,
           (SELECT COUNT(*) FROM #d4 WHERE TrangThaiTien = 'DATHU' AND TrangThaiHoSo = 'CHOTHUHOI') SoCanhBaoHoSo,
           ISNULL((SELECT SUM(SoTien - DaGan) FROM #pt WHERE SoTien > DaGan), 0) ThuChuaGanDot,
           ISNULL((SELECT SUM(CASE WHEN t.Loai = 'THU' THEN t.SoTien ELSE -t.SoTien END) FROM dbo.KT_HOPDONG_THUTRUOC t
                   JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = t.HopDongId WHERE h.DuAnId = @iDuAnId AND ISNULL(t.IsDeleted, 0) = 0), 0) SoDuThuTruoc;
    -- 2 đợt
    SELECT CAST(Id AS VARCHAR(36)) Id, CAST(HopDongId AS VARCHAR(36)) HopDongId, CAST(PhuLucId AS VARCHAR(36)) PhuLucId, SoHopDong,
           SoDot, TenDot, LoaiDot, MocDieuKien, TyLePhanTram, SoTien, NgayDuKien, NgayNghiemThu, NgayXuatHD, SoHoaDon, NgayThucTe, DaThanhToan,
           DaThu, SoPhieu, NgayTienVe, GhiChu, CAST(TheoDoiId AS VARCHAR(36)) TheoDoiId, NgayGuiHoSo, BanLuu, ViecCanLam, NgayThuHoiBanLuu, HanXuLy, NguoiPhuTrachTen, SoTep,
           TrangThaiTien, TrangThaiHoSo, CanLam, MucDo, TreNgay
    FROM #d4 ORDER BY ISNULL(SoDot, 999), NgayDuKien;
    -- 3 thực thu
    SELECT x.Nguon, CAST(x.NguonId AS VARCHAR(36)) NguonId, x.Ngay, x.SoTien,
           CASE WHEN x.Nguon = 'PHIEUTHU' THEN p.SoPhieu END SoPhieu,
           CASE WHEN x.Nguon = 'PHIEUTHU' THEN p.NoiDung ELSE CONCAT(N'Đợt ', o.SoDot, N' · ', o.TenDot, N' (đánh dấu đã thu, chưa có phiếu thu)') END NoiDung,
           CASE WHEN x.Nguon = 'PHIEUTHU' THEN p.SoTien - p.DaGan END ChuaGan,
           (SELECT STRING_AGG(h.SoHopDong, N', ') FROM dbo.KT_HOPDONG_THUTRUOC t JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = t.HopDongId
             WHERE t.PhieuThuId = x.NguonId AND t.Loai = 'THU' AND ISNULL(t.IsDeleted, 0) = 0) GanHopDong
    FROM #thu x LEFT JOIN #pt p ON p.Id = x.NguonId AND x.Nguon = 'PHIEUTHU' LEFT JOIN #d4 o ON o.Id = x.NguonId AND x.Nguon = 'DOT'
    ORDER BY x.Ngay DESC;
    -- 4 theo tháng: thu kế hoạch (theo ngày dự kiến, đợt chưa thu) · thực thu
    SELECT Nam, Thang, SUM(KeHoach) ThuKeHoach, SUM(ThucThu) ThucThu FROM (
        SELECT YEAR(NgayDuKien) Nam, MONTH(NgayDuKien) Thang, SoTien KeHoach, CAST(0 AS DECIMAL(18, 0)) ThucThu FROM #d4 WHERE NgayDuKien IS NOT NULL
        UNION ALL SELECT YEAR(Ngay), MONTH(Ngay), 0, SoTien FROM #thu
    ) z GROUP BY Nam, Thang ORDER BY Nam, Thang;
    -- 5 hợp đồng · 6 phụ lục (chọn khi thêm đợt)
    SELECT CAST(h.Id AS VARCHAR(36)) Id, h.SoHopDong, h.TenHopDong, CAST(ISNULL(h.GiaTriHopDong, 0) AS DECIMAL(18, 0)) GiaTriHopDong, CAST(h.NgayKy AS DATE) NgayKy
    FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao;
    SELECT CAST(p.Id AS VARCHAR(36)) Id, CAST(p.HopDongId AS VARCHAR(36)) HopDongId, p.SoPhuLuc, p.NoiDung, CAST(ISNULL(p.GiaTriThayDoi, 0) AS DECIMAL(18, 0)) GiaTriThayDoi, CAST(p.NgayKy AS DATE) NgayKy
    FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.DuAnId = @iDuAnId AND ISNULL(p.IsDeleted, 0) = 0 ORDER BY p.NgayKy;
    -- 7 phiếu thu còn phần chưa gắn (để gắn vào đợt)
    SELECT CAST(Id AS VARCHAR(36)) Id, SoPhieu, Ngay, SoTien, SoTien - DaGan ConLai, NoiDung FROM #pt WHERE SoTien > DaGan ORDER BY Ngay DESC;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_Thu
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(GETDATE()));
    IF @nam < 2000 OR @nam > 2100 THROW 52201, N'Năm không hợp lệ.', 1;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0);
    IF @TkId IS NULL THROW 52202, N'Không xác định được người dùng.', 1;
    DECLARE @tt VARCHAR(8) = ISNULL((SELECT TrangThai FROM dbo.TC_KEHOACH_THU_NAM WHERE Nam = @nam), 'NHAP');

    /* ---------------------------------- trạng thái kế hoạch ---------------------------------- */
    IF @lenh IN ('trinh', 'duyet', 'mokhoa')
    BEGIN
        DECLARE @moi VARCHAR(8) = CASE @lenh WHEN 'trinh' THEN 'TRINH' WHEN 'duyet' THEN 'DUYET' ELSE 'NHAP' END;
        IF @lenh = 'trinh' AND @tt <> 'NHAP' THROW 52203, N'Kế hoạch thu năm này đã trình hoặc đã duyệt.', 1;
        IF @lenh = 'duyet' AND @tt = 'DUYET' THROW 52204, N'Kế hoạch thu năm này đã duyệt.', 1;
        IF @lenh = 'mokhoa' AND @tt = 'NHAP' THROW 52205, N'Kế hoạch thu đang ở trạng thái nháp.', 1;
        DECLARE @lyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @lenh = 'mokhoa' AND @lyDo IS NULL THROW 52206, N'Nhập lý do mở lại kế hoạch.', 1;
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM dbo.TC_KEHOACH_THU_NAM WHERE Nam = @nam)
            INSERT dbo.TC_KEHOACH_THU_NAM (Nam, TrangThai) VALUES (@nam, 'NHAP');
        UPDATE dbo.TC_KEHOACH_THU_NAM SET TrangThai = @moi,
               NguoiTrinh = CASE WHEN @lenh = 'trinh' THEN @iNguoi ELSE NguoiTrinh END, NgayTrinh = CASE WHEN @lenh = 'trinh' THEN GETDATE() ELSE NgayTrinh END,
               NguoiDuyet = CASE WHEN @lenh = 'duyet' THEN @iNguoi WHEN @lenh = 'mokhoa' THEN NULL ELSE NguoiDuyet END,
               NgayDuyet = CASE WHEN @lenh = 'duyet' THEN GETDATE() WHEN @lenh = 'mokhoa' THEN NULL ELSE NgayDuyet END,
               NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Nam = @nam;
        INSERT dbo.TC_KEHOACH_THU_NAM_LS (Nam, HanhDong, NoiDung, Nguoi) VALUES (@nam, UPPER(@lenh), @lyDo, @iNguoi);
        COMMIT;
        SELECT (SELECT @nam Nam, @moi TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END
    IF @lenh = 'ls'
    BEGIN
        SELECT (SELECT TOP 200 HanhDong, NoiDung, Nguoi, Ngay FROM dbo.TC_KEHOACH_THU_NAM_LS WHERE Nam = @nam ORDER BY Ngay DESC FOR JSON PATH) Json;
        RETURN;
    END

    /* ---------------------------------- chỉnh kế hoạch theo quý ---------------------------------- */
    IF @lenh = 'kh-quy'
    BEGIN
        IF @tt <> 'NHAP' THROW 52207, N'Kế hoạch thu năm này đã trình / duyệt — mở lại trước khi sửa.', 1;
        DECLARE @in TABLE (DuAnId UNIQUEIDENTIFIER, Quy INT, SoTien DECIMAL(18, 0));
        INSERT @in SELECT TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(j.value, '$.Quy') AS INT),
                          ROUND(TRY_CAST(JSON_VALUE(j.value, '$.SoTien') AS FLOAT), 0)
        FROM OPENJSON(@iJson, '$.Ds') j;
        IF NOT EXISTS (SELECT 1 FROM @in) THROW 52208, N'Không có ô nào thay đổi.', 1;
        IF EXISTS (SELECT 1 FROM @in WHERE DuAnId IS NULL OR Quy NOT BETWEEN 1 AND 4 OR SoTien IS NULL OR SoTien < 0)
            THROW 52209, N'Dữ liệu kế hoạch quý không hợp lệ (số tiền phải ≥ 0).', 1;
        /* tổng hiện có theo quý (quy đổi VND), đợt «Kế hoạch thu Qx/năm» sẵn có */
        DECLARE @cur TABLE (DuAnId UNIQUEIDENTIFIER, Quy INT, Tong DECIMAL(18, 0), DotKhId UNIQUEIDENTIFIER, TienKh DECIMAL(18, 0), DaThuKh DECIMAL(18, 0));
        INSERT @cur
        SELECT i.DuAnId, i.Quy,
               ISNULL((SELECT SUM(CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, 1) AS DECIMAL(18, 0)))
                       FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
                       WHERE x.DuAnId = i.DuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND YEAR(x.NgayDuKien) = @nam AND DATEPART(QUARTER, x.NgayDuKien) = i.Quy), 0),
               k.Id, CAST(ISNULL(k.SoTien, 0) AS DECIMAL(18, 0)),
               CASE WHEN k.Id IS NOT NULL AND (k.DaThanhToan = 1 OR k.NgayThucTe IS NOT NULL
                         OR EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = k.Id AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0)) THEN 1 ELSE 0 END
        FROM @in i
        OUTER APPLY (SELECT TOP 1 x.Id, x.SoTien, x.DaThanhToan, x.NgayThucTe FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                     WHERE x.DuAnId = i.DuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.LoaiDot, 0) = 9 AND ISNULL(x.MaTienTe, 'VND') IN ('VND', '')
                       AND x.TenDot = N'Kế hoạch thu Q' + CAST(i.Quy AS NVARCHAR(1)) + N'/' + CAST(@nam AS NVARCHAR(4))
                     ORDER BY x.NgayTao) k;
        IF EXISTS (SELECT 1 FROM @cur c JOIN @in i ON i.DuAnId = c.DuAnId AND i.Quy = c.Quy
                   WHERE i.SoTien <> c.Tong AND (c.DotKhId IS NULL AND i.SoTien < c.Tong
                                                 OR c.DotKhId IS NOT NULL AND (c.TienKh + i.SoTien - c.Tong < 0 OR c.DaThuKh = 1)))
            THROW 52210, N'Giảm kế hoạch quý quá phần đợt «Kế hoạch thu» tự tạo (hoặc đợt đó đã thu) — sửa trực tiếp các đợt thu ở tab Thu thực tế.', 1;
        DECLARE @ds NVARCHAR(MAX) = (
            SELECT CASE WHEN c.DotKhId IS NOT NULL THEN CAST(c.DotKhId AS VARCHAR(36)) END Id,
                   CAST(c.DuAnId AS VARCHAR(36)) DuAnId,
                   CASE WHEN c.DotKhId IS NULL THEN N'Kế hoạch thu Q' + CAST(c.Quy AS NVARCHAR(1)) + N'/' + CAST(@nam AS NVARCHAR(4)) END TenDot,
                   CASE WHEN c.DotKhId IS NULL THEN '9' END LoaiDot,
                   CASE WHEN c.DotKhId IS NULL THEN CONVERT(VARCHAR(10), EOMONTH(DATEFROMPARTS(@nam, c.Quy * 3, 1)), 23) END NgayDuKien,
                   CONVERT(VARCHAR(30), c.TienKh + i.SoTien - c.Tong) SoTien
            FROM @cur c JOIN @in i ON i.DuAnId = c.DuAnId AND i.Quy = c.Quy
            WHERE i.SoTien <> c.Tong
            FOR JSON PATH);
        IF @ds IS NULL BEGIN SELECT (SELECT 0 SoDot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kq TABLE (LanId VARCHAR(36), SoDot INT, DsId NVARCHAR(MAX));
        INSERT @kq EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'LUU', @iTaiKhoanId = @TkId, @iChiDuAnDuocPhanCong = 0, @iMucXem = 1,
                                             @iUserName = @iNguoi, @iDanhSach = @ds, @iLyDo = N'Kế hoạch thu năm (Quản lý thu)';
        SELECT (SELECT TOP 1 LanId, SoDot FROM @kq FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------------------------- ghi nhận đợt đã thu (khung «Nhập thu thực tế») ---------------------------------- */
    IF @lenh = 'da-thu'
    BEGIN
        DECLARE @dotId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DotId') AS UNIQUEIDENTIFIER);
        DECLARE @ngayThu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.NgayThu') AS DATE);
        IF @dotId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @dotId AND ISNULL(IsDeleted, 0) = 0) THROW 52212, N'Chọn đợt thu.', 1;
        IF @ngayThu IS NULL THROW 52213, N'Nhập ngày thu tiền.', 1;
        IF @ngayThu > DATEADD(DAY, 1, @homNay) THROW 52214, N'Ngày thu tiền không được ở tương lai.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = @dotId AND t.Loai = 'CANTRU' AND ISNULL(t.IsDeleted, 0) = 0)
            THROW 52215, N'Đợt này đã gắn phiếu thu — sửa ở phiếu thu.', 1;
        DECLARE @ds2 NVARCHAR(MAX) = (SELECT CAST(@dotId AS VARCHAR(36)) Id, CONVERT(VARCHAR(10), @ngayThu, 23) NgayThucTe, '1' DaThanhToan,
                                             NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.SoHoaDon'))), N'') SoHoaDon,
                                             CONVERT(VARCHAR(10), TRY_CAST(JSON_VALUE(@iJson, '$.NgayHoaDon') AS DATE), 23) NgayXuatHoaDon,
                                             NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GhiChu'))), N'') GhiChu
                                      FOR JSON PATH);
        DECLARE @kq2 TABLE (LanId VARCHAR(36), SoDot INT, DsId NVARCHAR(MAX));
        INSERT @kq2 EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'LUU', @iTaiKhoanId = @TkId, @iChiDuAnDuocPhanCong = 0, @iMucXem = 1,
                                              @iUserName = @iNguoi, @iDanhSach = @ds2, @iLyDo = N'Ghi nhận thu thực tế (Quản lý thu)';
        SELECT (SELECT TOP 1 LanId, SoDot FROM @kq2 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @lenh NOT IN ('tong', 'congno') THROW 52211, N'Chức năng không hợp lệ.', 1;
    /* congno (Đợt C, 13/12): mọi đợt còn phải thu của mọi năm — tuổi nợ theo hạn + bước hồ sơ ở «Theo dõi thu» (TC_THU_THEODOI) */
    DECLARE @laCongNo BIT = CASE WHEN @lenh = 'congno' THEN 1 ELSE 0 END;

    /* ---------------------------------- đọc tổng hợp năm ---------------------------------- */
    DECLARE @dau DATE = DATEFROMPARTS(@nam, 1, 1), @cuoi DATE = DATEFROMPARTS(@nam, 12, 31);
    SELECT x.Id, x.DuAnId, x.SoDot, x.TenDot, ISNULL(x.LoaiDot, 0) LoaiDot,
           CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)) SoTien,
           CAST(x.NgayDuKien AS DATE) Han, CAST(x.NgayThucTe AS DATE) NgayThucTe, CAST(ISNULL(x.DaThanhToan, 0) AS BIT) DaThanhToan,
           x.SoHoaDon, x.NgayXuatHoaDon, x.NgayNghiemThu, h.SoHopDong
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId AND da.IsDeleted = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (@laCongNo = 1 OR (x.NgayDuKien >= @dau AND x.NgayDuKien < DATEADD(DAY, 1, @cuoi)));
    SELECT t.DotThanhToanId DotId, SUM(t.SoTien) DaThu, MAX(t.Ngay) NgayPhieu
    INTO #gan FROM dbo.KT_HOPDONG_THUTRUOC t JOIN #dot o ON o.Id = t.DotThanhToanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU' GROUP BY t.DotThanhToanId;
    SELECT o.*, CAST(CASE WHEN g.DotId IS NOT NULL THEN g.DaThu WHEN o.DaThanhToan = 1 OR o.NgayThucTe IS NOT NULL THEN o.SoTien ELSE 0 END AS DECIMAL(18, 0)) DaThu,
           COALESCE(o.NgayThucTe, CAST(g.NgayPhieu AS DATE)) NgayThu, CASE WHEN g.DotId IS NOT NULL THEN 1 ELSE 0 END CoPhieu
    INTO #d2 FROM #dot o LEFT JOIN #gan g ON g.DotId = o.Id;
    SELECT d.*, CASE WHEN d.DaThu >= d.SoTien AND d.SoTien > 0 OR (d.DaThu > 0 AND d.SoTien = 0) THEN 'DATHU'
                     WHEN d.DaThu > 0 THEN 'MOTPHAN'
                     WHEN d.Han < @homNay THEN 'QUAHAN'
                     WHEN d.Han < DATEADD(DAY, 8, @homNay) THEN 'DENHAN'
                     ELSE 'CHUA' END TT
    INTO #d3 FROM #d2 d;
    -- 16/12: chưa nghiệm thu / chưa xuất hoá đơn / chưa gửi đề nghị thì mới là kế hoạch, chưa phải nợ quá hạn
    UPDATE #d3 SET TT = 'DENHAN' WHERE TT = 'QUAHAN' AND dbo.fn_TC_DotPhatSinhNo(Id) = 0;

    IF @laCongNo = 1
    BEGIN
        SELECT (
            SELECT CAST(o.Id AS VARCHAR(36)) Id, CAST(o.DuAnId AS VARCHAR(36)) DuAnId, da.MaDuAn Ma, da.TenDuAn Ten, k.TenToChuc KhachHang,
                   ld.TenGoi Nhom, tt.Ten Tinh, pb.TenGoi Phong,
                   o.SoDot, o.TenDot, o.LoaiDot, o.SoTien, o.DaThu, CAST(o.SoTien - o.DaThu AS DECIMAL(18, 0)) ConNo, o.Han, o.TT,
                   ps.PhatSinh, CASE WHEN o.Han < @homNay AND ps.PhatSinh = 1 THEN DATEDIFF(DAY, o.Han, @homNay) ELSE 0 END SoNgayQua,
                   CASE WHEN o.Han IS NULL OR o.Han >= @homNay OR ps.PhatSinh = 0 THEN 'CHUA'
                        WHEN DATEDIFF(DAY, o.Han, @homNay) <= 30 THEN 'D30'
                        WHEN DATEDIFF(DAY, o.Han, @homNay) <= 60 THEN 'D60'
                        WHEN DATEDIFF(DAY, o.Han, @homNay) <= 90 THEN 'D90'
                        ELSE 'T90' END Tuoi,
                   o.SoHoaDon, o.NgayXuatHoaDon, o.NgayNghiemThu, o.SoHopDong, o.CoPhieu,
                   CAST(td.Id AS VARCHAR(36)) TheoDoiId, td.NguoiPhuTrachTen, td.NgayGuiHoSo, td.HanXuLy, td.ViecCanLam, td.BanLuu, td.GhiChu TheoDoiGhiChu,
                   CASE WHEN td.Id IS NULL THEN NULL
                        WHEN td.TrangThai = 2 THEN N'Hoàn tất'
                        WHEN td.NgayGuiHoSo IS NULL THEN N'Gửi hồ sơ'
                        WHEN COALESCE(o.NgayXuatHoaDon, td.NgayXuatHoaDon) IS NULL THEN N'Xuất hoá đơn'
                        WHEN COALESCE(td.NgayThuTien, o.NgayThucTe) IS NULL THEN N'Thu tiền'
                        WHEN td.BanLuu = 1 THEN N'Thu hồi bản lưu'
                        ELSE N'Hoàn tất' END Buoc,
                   CASE WHEN td.Id IS NOT NULL THEN (SELECT COUNT(*) FROM dbo.KT_DINHKEM f WHERE f.RefType = 'TCTHU' AND f.RefId = td.Id AND ISNULL(f.IsDeleted, 0) = 0) ELSE 0 END SoTep
            FROM #d3 o
            CROSS APPLY (SELECT dbo.fn_TC_DotPhatSinhNo(o.Id) PhatSinh) ps
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = o.DuAnId
            LEFT JOIN dbo.DM_CHUDAUTU k ON k.Id = da.ChuDauTuId
            LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
            LEFT JOIN dbo.SYS_TINHTHANH tt ON tt.Id = da.TinhThanhId
            LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
            LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
            OUTER APPLY (SELECT TOP 1 t.* FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = o.Id AND t.IsDeleted = 0 ORDER BY ISNULL(t.NgaySua, t.NgayTao) DESC) td
            WHERE o.TT <> 'DATHU' AND o.SoTien > o.DaThu
            ORDER BY CASE WHEN o.Han < @homNay AND ps.PhatSinh = 1 THEN 0 WHEN ps.PhatSinh = 1 THEN 1 ELSE 2 END, o.Han, da.MaDuAn, o.SoDot
            FOR JSON PATH, INCLUDE_NULL_VALUES) Json;
        RETURN;
    END

    /* thực thu trong năm: phiếu thu + đợt đã thu chưa có phiếu (ngày tiền về trong năm) */
    SELECT q.DuAnId, CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS DATE) Ngay, CAST(ISNULL(q.TongThu, 0) AS DECIMAL(18, 0)) SoTien
    INTO #thu FROM dbo.TAICHINH_QUANLYTHU q
    WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.DuAnId IS NOT NULL AND COALESCE(q.NgayChungTu, q.NgayTao) >= DATEADD(YEAR, -1, @dau) AND COALESCE(q.NgayChungTu, q.NgayTao) < DATEADD(DAY, 1, @cuoi);
    INSERT #thu
    SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) AS DATE),
           CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, 1) AS DECIMAL(18, 0))
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')
      AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= DATEADD(YEAR, -1, @dau) AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < DATEADD(DAY, 1, @cuoi);

    /* dự án có đợt hoặc có thu trong năm */
    SELECT da.Id, da.MaDuAn Ma, da.TenDuAn Ten, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD,
           ld.TenGoi Nhom, tt.Ten Tinh, pb.TenGoi Phong, CAST(pb.Id AS VARCHAR(36)) PhongId, CAST(da.LoaiDuAnId AS VARCHAR(36)) NhomId, CAST(da.TinhThanhId AS VARCHAR(36)) TinhId
    INTO #da FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.SYS_TINHTHANH tt ON tt.Id = da.TinhThanhId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = da.NguoiChuTriId
    LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = tk.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
    WHERE da.IsDeleted = 0 AND (EXISTS (SELECT 1 FROM #d3 d WHERE d.DuAnId = da.Id)
                                OR EXISTS (SELECT 1 FROM #thu t WHERE t.DuAnId = da.Id AND YEAR(t.Ngay) = @nam));

    DECLARE @namTruoc DECIMAL(18, 0) = ISNULL((SELECT SUM(SoTien) FROM #thu WHERE YEAR(Ngay) = @nam - 1), 0);
    DECLARE @phieuChuaGan INT = (SELECT COUNT(*) FROM dbo.TAICHINH_QUANLYTHU q
                                 WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.DuAnId IS NOT NULL AND YEAR(COALESCE(q.NgayChungTu, q.NgayTao)) = @nam
                                   AND ISNULL(q.TongThu, 0) > ISNULL((SELECT SUM(t.SoTien) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.PhieuThuId = q.Id AND t.Loai = 'THU' AND ISNULL(t.IsDeleted, 0) = 0), 0)
                                   AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = q.DuAnId AND ISNULL(x.IsDeleted, 0) = 0));
    DECLARE @duAnChuaKh INT = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN da
                               WHERE da.IsDeleted = 0 AND ISNULL(da.GiaTriHD, 0) > 0
                                 AND ISNULL(CAST(da.ThoiGianKetThuc AS DATE), '2999-12-31') >= @dau AND CAST(ISNULL(da.ThoiGianBatDau, da.KyNgay) AS DATE) <= @cuoi
                                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = da.Id AND ISNULL(x.IsDeleted, 0) = 0));

    SELECT (
        SELECT @nam Nam, @tt TrangThai,
               JSON_QUERY((SELECT NguoiTrinh, NgayTrinh, NguoiDuyet, NgayDuyet FROM dbo.TC_KEHOACH_THU_NAM WHERE Nam = @nam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KhNam,
               @namTruoc ThucThuNamTruoc,
               (SELECT CAST(d.Id AS VARCHAR(36)) Id, d.Ma, d.Ten, d.GiaTriHD, d.Nhom, d.NhomId, d.Tinh, d.TinhId, d.Phong, d.PhongId,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id), 0) KeHoach,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 1), 0) Q1,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 2), 0) Q2,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 3), 0) Q3,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE o.DuAnId = d.Id AND DATEPART(QUARTER, o.Han) = 4), 0) Q4,
                       ISNULL((SELECT SUM(SoTien) FROM #thu t WHERE t.DuAnId = d.Id AND YEAR(t.Ngay) = @nam), 0) DaThu,
                       (SELECT COUNT(*) FROM #d3 o WHERE o.DuAnId = d.Id) SoDot,
                       (SELECT COUNT(*) FROM #d3 o WHERE o.DuAnId = d.Id AND o.TT = 'QUAHAN') SoQuaHan,
                       (SELECT COUNT(*) FROM #d3 o WHERE o.DuAnId = d.Id AND o.TT = 'DENHAN') SoDenHan
                FROM #da d ORDER BY d.Ma FOR JSON PATH, INCLUDE_NULL_VALUES) DuAn,
               (SELECT CAST(o.Id AS VARCHAR(36)) Id, CAST(o.DuAnId AS VARCHAR(36)) DuAnId, o.SoDot, o.TenDot, o.LoaiDot, o.SoTien, o.Han, o.DaThu, o.NgayThu,
                       o.TT, o.SoHoaDon, o.NgayXuatHoaDon, o.NgayNghiemThu, o.SoHopDong, o.CoPhieu
                FROM #d3 o ORDER BY o.DuAnId, o.Han, o.SoDot FOR JSON PATH, INCLUDE_NULL_VALUES) Dot,
               (SELECT m.T,
                       ISNULL((SELECT SUM(SoTien) FROM #d3 o WHERE MONTH(o.Han) = m.T), 0) KH,
                       ISNULL((SELECT SUM(SoTien) FROM #thu t WHERE YEAR(t.Ngay) = @nam AND MONTH(t.Ngay) = m.T), 0) TT
                FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(T) FOR JSON PATH) Thang,
               JSON_QUERY((SELECT @duAnChuaKh DuAnChuaKh, @phieuChuaGan PhieuChuaGan,
                       (SELECT COUNT(*) FROM #d3 WHERE TT = 'DENHAN') DotDenHan,
                       (SELECT COUNT(*) FROM #d3 WHERE TT = 'QUAHAN') DotQuaHan,
                       ISNULL((SELECT SUM(SoTien - DaThu) FROM #d3 WHERE TT = 'DENHAN'), 0) TienDenHan,
                       ISNULL((SELECT SUM(SoTien - DaThu) FROM #d3 WHERE TT = 'QUAHAN'), 0) TienQuaHan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) Viec
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Json;
END
GO

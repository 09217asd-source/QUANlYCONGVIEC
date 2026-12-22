-- Bản gốc trước đợt 7 (12/12/2026) — chạy lại để phục hồi

/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 7 trọng số giờ/điểm + trừ lỗi nghiêm trọng + giữ lại bảo hành (mặc định tắt = số như cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_ChiTiet
    @iDuAnId UNIQUEIDENTIFIER, @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL,
    @iChiJson BIT = 0, @oKetQuaJson NVARCHAR(MAX) = NULL OUTPUT, @oDauVaoJson NVARCHAR(MAX) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @iDenNgay, NULL);
    DECLARE @ct UNIQUEIDENTIFIER, @quyA DECIMAL(18, 0), @tyLeA DECIMAL(9, 4), @tt TINYINT, @gc NVARCHAR(1000), @ngayChot DATETIME, @nguoiChot VARCHAR(256);
    SELECT TOP 1 @ct = Id, @quyA = QuyA, @tyLeA = TyLeA, @tt = TrangThai, @gc = GhiChu, @ngayChot = NgayChot, @nguoiChot = NguoiChot
    FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    -- đợt 12: giả lập đè tỷ lệ trích / cơ sở quỹ → bỏ quỹ & tỷ lệ nhập tay của phiếu
    IF dbo.fn_THUONG_De('QUY.TRICH_DUAN_PCT') IS NOT NULL OR dbo.fn_THUONG_De('QUY.CO_SO_DUAN') IS NOT NULL SELECT @quyA = NULL, @tyLeA = NULL;
    DECLARE @anh NVARCHAR(MAX), @anhLan INT, @anhNgay DATETIME, @anhNguoi VARCHAR(256);
    IF ISNULL(@tt, 0) >= 1 AND ISNULL(@iChiJson, 0) = 0
        SELECT TOP 1 @anh = KetQuaJson, @anhLan = LanChot, @anhNgay = NgayChot, @anhNguoi = NguoiChot
        FROM dbo.THUONG_CHOT WHERE NguonId = @ct AND Loai = 'CHITHUONG_DUAN' AND TrangThai = 1 ORDER BY LanChot DESC;
    DECLARE @thucThu DECIMAL(18, 0) = dbo.fn_DUAN_ThucThu(@iDuAnId);
    -- đợt 9: cơ sở trích quỹ (THUCTHU mặc định = thực thu như trước)
    DECLARE @coSoLoai varchar(20) = dbo.fn_THUONG_CoSoLoai(@iDuAnId, @iDenNgay);
    DECLARE @coSo DECIMAL(18, 0) = CASE WHEN @coSoLoai = 'THUCTHU' THEN @thucThu ELSE dbo.fn_THUONG_CoSoQuy(@iDuAnId, @iDenNgay) END;
    DECLARE @tlDA DECIMAL(9, 4) = COALESCE(@tyLeA, dbo.fn_THUONG_TyLeTrichRieng(@iDuAnId, @iDenNgay), @tlMd);
    DECLARE @A DECIMAL(18, 0) = COALESCE(@quyA, CAST(ROUND(@coSo * @tlDA / 100.0, 0) AS DECIMAL(18, 0)));

    -- giờ công theo người trong dự án
    SELECT g.TaiKhoanId, MAX(g.NhanSuId) NhanSuId, SUM(g.SoGio) SoGio INTO #g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) g WHERE g.DuAnId = @iDuAnId AND g.TaiKhoanId IS NOT NULL GROUP BY g.TaiKhoanId;

    CREATE TABLE #d (DongId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(255), VaiTro NVARCHAR(100), LaQuanLy BIT, TyLeQuanLy DECIMAL(9, 4),
                     SoGio DECIMAL(12, 2), SoGioTuDong DECIMAL(12, 2), MucPhucTap DECIMAL(6, 2), DaTamUng DECIMAL(18, 0), GhiChu NVARCHAR(500), ThuTu INT, GoiY BIT,
                     TyLeTre DECIMAL(9, 4) NULL, HeSoVaiTro DECIMAL(9, 4) NULL);   -- 04/12: NULL = theo gợi ý trễ hạn
    IF @ct IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI WHERE ChiThuongId = @ct AND IsDeleted = 0)
        INSERT #d (DongId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, TyLeQuanLy, SoGio, SoGioTuDong, MucPhucTap, DaTamUng, GhiChu, ThuTu, GoiY, TyLeTre) SELECT n.Id, n.TaiKhoanId, COALESCE(n.HoTen, m.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), n.VaiTro, n.LaQuanLy, n.TyLeQuanLy,
                         COALESCE(n.SoGio, g.SoGio, 0), ISNULL(g.SoGio, 0), n.MucPhucTap, n.DaTamUng, n.GhiChu, n.ThuTu, 0, n.TyLeTre
        FROM dbo.DUAN_CHITHUONG_NGUOI n LEFT JOIN #g g ON g.TaiKhoanId = n.TaiKhoanId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = n.TaiKhoanId
        WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
    ELSE
    BEGIN
        DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo'), @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);
        INSERT #d (DongId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, TyLeQuanLy, SoGio, SoGioTuDong, MucPhucTap, DaTamUng, GhiChu, ThuTu, GoiY, TyLeTre) SELECT NULL, @ceo, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @ceo), N'GĐ', 1, dbo.fn_THUONG_So('VAITRO.QL.GD_PCT', @iDenNgay, @iDuAnId), 0, ISNULL((SELECT SoGio FROM #g WHERE TaiKhoanId = @ceo), 0), NULL, NULL, NULL, 1, 1, NULL WHERE @ceo IS NOT NULL;
        INSERT #d (DongId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, TyLeQuanLy, SoGio, SoGioTuDong, MucPhucTap, DaTamUng, GhiChu, ThuTu, GoiY, TyLeTre) SELECT NULL, @chuTri, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @chuTri), N'Leader', 1, dbo.fn_THUONG_So('VAITRO.QL.CHUTRI_PCT', @iDenNgay, @iDuAnId), 0, ISNULL((SELECT SoGio FROM #g WHERE TaiKhoanId = @chuTri), 0), NULL, NULL, NULL, 2, 1, NULL
        WHERE @chuTri IS NOT NULL AND ISNULL(@chuTri, '00000000-0000-0000-0000-000000000000') <> ISNULL(@ceo, '00000000-0000-0000-0000-000000000000');
        INSERT #d (DongId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, TyLeQuanLy, SoGio, SoGioTuDong, MucPhucTap, DaTamUng, GhiChu, ThuTu, GoiY, TyLeTre) SELECT NULL, g.TaiKhoanId, COALESCE(m.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), ISNULL(cv.TenChucVu, N'thực hiện'), 0, NULL, g.SoGio, g.SoGio,
                         COALESCE(dbo.fn_DUAN_MucPhucTapDMCN(@iDuAnId, g.TaiKhoanId), dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)),   -- 03/12: ưu tiên phân loại DMCN (dmcn_phanloai_mucphuctap_03-12.sql)
                         (SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.HR_CHIPHI_DUAN_NHANSU x WHERE x.DuAnId = @iDuAnId AND x.NhanSuId = g.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0),
                         NULL, 10 + ROW_NUMBER() OVER (ORDER BY g.SoGio DESC), 1, NULL
        FROM #g g LEFT JOIN dbo.TAIKHOAN t ON t.Id = g.TaiKhoanId LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = g.TaiKhoanId
        LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = COALESCE(g.NhanSuId, m.NhanSuId) LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ns.ChucVuId
        WHERE NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = g.TaiKhoanId);
    END

    -- đợt 8: hệ số vai trò dự án (mặc định 1) nhân vào điểm người thực hiện
    UPDATE #d SET HeSoVaiTro = dbo.fn_THUONG_HeSoVaiTro(@iDuAnId, TaiKhoanId, @iDenNgay) WHERE LaQuanLy = 0;
    -- tính: R = A − Σ%QL×A; điểm TH = giờ × mức phức tạp; thành tiền TH = R × điểm/Σđiểm TH
    DECLARE @tlQL DECIMAL(9, 4) = ISNULL((SELECT SUM(ISNULL(TyLeQuanLy, 0)) FROM #d WHERE LaQuanLy = 1), 0);
    /* 12/12/2026 đợt 7: trọng số giờ/điểm KPI + trừ % theo lỗi «Nghiêm trọng» (người xử lý lỗi, không có thì người thực hiện việc) —
       mặc định 100/0/0 → #d7 rỗng → điểm như cũ. Bật: điểm hiệu dụng = giờ×MPT × (tsG + tsD × KPI/KPI trung bình)/(tsG + tsD) × (1 − trừ%), quy về cùng tổng điểm cũ (quỹ, % quản lý không đổi). */
    DECLARE @tsG decimal(9, 4) = ISNULL(dbo.fn_THUONG_So('NANGSUAT.TRONGSO_GIO_PCT', @iDenNgay, @iDuAnId), 100),
            @tsD decimal(9, 4) = ISNULL(dbo.fn_THUONG_So('NANGSUAT.TRONGSO_DIEM_PCT', @iDenNgay, @iDuAnId), 0),
            @truLoi decimal(9, 4) = ISNULL(dbo.fn_THUONG_So('MERIT.LOI_NGHIEMTRONG_TRU_PCT', @iDenNgay, @iDuAnId), 0),
            @tranLoi decimal(9, 4) = ISNULL(dbo.fn_THUONG_So('MERIT.LOI_NGHIEMTRONG_TRAN_PCT', @iDenNgay, @iDuAnId), 30),
            @gl decimal(9, 4) = ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_PCT', CAST(ISNULL(@ngayChot, @iDenNgay) AS date), @iDuAnId), 0),
            @glNgay decimal(9, 0) = ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_NGAY', CAST(ISNULL(@ngayChot, @iDenNgay) AS date), @iDuAnId), 90);
    CREATE TABLE #d7 (TaiKhoanId uniqueidentifier PRIMARY KEY, DiemGoc decimal(18, 4), DiemKPI decimal(9, 2), SoLoiNT int, TruLoiPct decimal(9, 4), DiemHD decimal(18, 4));
    IF @tsG <> 100 OR @tsD <> 0 OR @truLoi <> 0
    BEGIN
        INSERT #d7 (TaiKhoanId, DiemGoc, DiemKPI, SoLoiNT)
        SELECT d.TaiKhoanId, SUM(d.SoGio * ISNULL(d.MucPhucTap, 0) * ISNULL(d.HeSoVaiTro, 1)),
               (SELECT CAST(AVG(CAST(x.Diem AS decimal(9, 2))) AS decimal(9, 2)) FROM dbo.HR_DIEMTHANG x WHERE x.TaiKhoanId = d.TaiKhoanId
                  AND x.Nam * 100 + x.Thang BETWEEN YEAR(@iTuNgay) * 100 + MONTH(@iTuNgay) AND YEAR(@iDenNgay) * 100 + MONTH(@iDenNgay)),
               (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId
                 WHERE cv.DuAnId = @iDuAnId AND l.MucDoId = 1 AND l.IsCoLoi = 1 AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                   AND COALESCE(l.NguoiXuLyLoiId, cv.NguoiThucHienId) = d.TaiKhoanId AND CAST(l.NgayTao AS date) BETWEEN @iTuNgay AND @iDenNgay)
        FROM #d d WHERE d.LaQuanLy = 0 AND d.TaiKhoanId IS NOT NULL GROUP BY d.TaiKhoanId;
        -- KPI điều chỉnh phần giờ quanh mức trung bình: hệ số = (tsG + tsD × KPI ÷ KPI trung bình) ÷ (tsG + tsD); chưa có KPI = trung bình (hệ số 1)
        DECLARE @kpiTB decimal(9, 2) = (SELECT AVG(DiemKPI) FROM #d7 WHERE DiemKPI IS NOT NULL), @sG decimal(18, 4) = (SELECT SUM(DiemGoc) FROM #d7);
        UPDATE #d7 SET TruLoiPct = CASE WHEN @truLoi * SoLoiNT > @tranLoi THEN @tranLoi ELSE @truLoi * SoLoiNT END;
        UPDATE #d7 SET DiemHD = DiemGoc * CASE WHEN @tsG + @tsD > 0 AND @kpiTB > 0 THEN (@tsG + @tsD * ISNULL(DiemKPI, @kpiTB) / @kpiTB) / (@tsG + @tsD) ELSE 1 END
                              * (1 - TruLoiPct / 100.0);
        DECLARE @sH decimal(18, 4) = (SELECT SUM(DiemHD) FROM #d7), @goc decimal(18, 4) = ISNULL(@sG, 0);
        IF @sH > 0 UPDATE #d7 SET DiemHD = DiemHD * @goc / @sH;
    END
    DECLARE @diemTH DECIMAL(18, 4) = ISNULL((SELECT SUM(ISNULL(e.DiemHD, d.SoGio * ISNULL(d.MucPhucTap, 0) * ISNULL(d.HeSoVaiTro, 1))) FROM #d d LEFT JOIN #d7 e ON e.TaiKhoanId = d.TaiKhoanId WHERE d.LaQuanLy = 0), 0);
    DECLARE @R DECIMAL(18, 4) = @A * (1 - @tlQL / 100.0);
    DECLARE @diemTong DECIMAL(18, 4) = CASE WHEN @tlQL < 100 THEN @diemTH / (1 - @tlQL / 100.0) ELSE @diemTH END;

    SELECT @ct ChiThuongId, da.Id DuAnId, da.MaDuAn, da.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) ChuDauTu, ld.TenGoi LoaiDuAn,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD, @thucThu ThucThu, @coSoLoai CoSoLoai, @coSo CoSoQuy, @tlDA TyLeA, CASE WHEN @tyLeA IS NULL THEN 0 ELSE 1 END TyLeARieng,
           @A QuyA, CASE WHEN @quyA IS NULL THEN 0 ELSE 1 END QuyANhapTay,
           ISNULL((SELECT SUM(ISNULL(DaTamUng, 0)) FROM #d), 0) DaChi, @A - ISNULL((SELECT SUM(ISNULL(DaTamUng, 0)) FROM #d), 0) ConLai,
           ISNULL(@tt, 0) TrangThai, @gc GhiChu, @ngayChot NgayChot, @nguoiChot NguoiChot, CASE WHEN @ct IS NULL THEN 1 ELSE 0 END LaGoiY,
           @tlQL TongTyLeQuanLy, @diemTong TongDiem, (SELECT SUM(SoGio) FROM #d WHERE LaQuanLy = 0) TongGio, @tlMd TyLeMacDinh,
           ct.UserName LeaderUser, LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) Leader,
           @tsG TrongSoGio, @tsD TrongSoDiem, @truLoi TruLoiNghiemTrongPct, @tranLoi TranLoiNghiemTrongPct,
           CAST(CASE WHEN @tsG <> 100 OR @tsD <> 0 OR @truLoi <> 0 THEN 1 ELSE 0 END AS bit) Dot7Bat,
           @gl GiuLaiPct, @glNgay GiuLaiNgay, ISNULL(dbo.fn_THUONG_Chuoi('QUY.GIULAI_DIEUKIEN', CAST(ISNULL(@ngayChot, @iDenNgay) AS date), @iDuAnId), 'NGAY') GiuLaiDieuKien,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM #d WHERE ISNULL(HeSoVaiTro, 1) <> 1) THEN 1 ELSE 0 END AS bit) HeSoBat, CASE WHEN @gl > 0 THEN DATEADD(day, CAST(@glNgay AS int), CAST(ISNULL(@ngayChot, GETDATE()) AS date)) END NgayTraGiuLai
    INTO #h
    FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE da.Id = @iDuAnId;

    SELECT d.*, t.UserName, e.DiemGoc DiemGioGoc, e.DiemKPI, e.SoLoiNT SoLoiNghiemTrong, e.TruLoiPct TruLoiNghiemTrongPct,
           CAST(CASE WHEN d.LaQuanLy = 1 THEN ISNULL(d.TyLeQuanLy, 0) / 100.0 * @diemTong ELSE ISNULL(e.DiemHD, d.SoGio * ISNULL(d.MucPhucTap, 0) * ISNULL(d.HeSoVaiTro, 1)) END AS DECIMAL(18, 2)) Diem,
           CAST(CASE WHEN @A = 0 THEN 0 WHEN d.LaQuanLy = 1 THEN ISNULL(d.TyLeQuanLy, 0)
                     WHEN @diemTH = 0 THEN 0 ELSE 100.0 * (@R * ISNULL(e.DiemHD, d.SoGio * ISNULL(d.MucPhucTap, 0) * ISNULL(d.HeSoVaiTro, 1)) / @diemTH) / @A END AS DECIMAL(9, 4)) TyLeThucHien,
           CAST(ROUND(CASE WHEN d.LaQuanLy = 1 THEN @A * ISNULL(d.TyLeQuanLy, 0) / 100.0
                           WHEN @diemTH = 0 THEN 0 ELSE @R * ISNULL(e.DiemHD, d.SoGio * ISNULL(d.MucPhucTap, 0) * ISNULL(d.HeSoVaiTro, 1)) / @diemTH END, 0) AS DECIMAL(18, 0)) ThanhTien
    INTO #kq FROM #d d LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId LEFT JOIN #d7 e ON e.TaiKhoanId = d.TaiKhoanId AND d.LaQuanLy = 0;
    -- 04/12/2026 (hình «Thưởng DA»): Thưởng = phần chia như cũ; % trễ = nhập tay hoặc gợi ý (giờ việc trễ / giờ việc của người trong DA);
    -- Trừ = Thưởng × % trễ; Thành tiền = Thưởng − Trừ; còn lại = Thành tiền − đã tạm ứng
    SELECT k.*, k.ThanhTien Thuong, CAST(ROUND(k.ThanhTien * x.Tre / 100.0, 0) AS DECIMAL(18, 0)) Tru, x.Tre TyLeTreApDung, x.GoiY TyLeTreGoiY,
           CAST(CASE WHEN k.TyLeTre IS NULL THEN 0 ELSE 1 END AS BIT) TyLeTreNhapTay
    INTO #kq2 FROM #kq k
    CROSS APPLY (SELECT dbo.fn_DUAN_TyLeTreGoiY(@iDuAnId, k.TaiKhoanId) GoiY) g
    CROSS APPLY (SELECT COALESCE(k.TyLeTre, g.GoiY, 0) Tre, g.GoiY) x;
    UPDATE #kq2 SET ThanhTien = Thuong - Tru;
    SELECT k.*, k.ThanhTien - ISNULL(k.DaTamUng, 0) ConLai,
           CAST(ROUND(k.ThanhTien * (100 - @gl) / 100.0, 0) AS DECIMAL(18, 0)) ChiDot1, k.ThanhTien - CAST(ROUND(k.ThanhTien * (100 - @gl) / 100.0, 0) AS DECIMAL(18, 0)) GiuLai,
           ISNULL(nk.TrangThaiCK, 0) TrangThaiCK, nk.NgayCK, nk.NguoiCK, nk.DiemDongGop, nk.SoTien SoTienPhanBo, gl.TrangThai GiuLaiTT, gl.Ngay GiuLaiNgayXL
    INTO #r FROM #kq2 k LEFT JOIN dbo.DUAN_CHITHUONG_NGUOI nk ON nk.Id = k.DongId AND nk.IsDeleted = 0
    LEFT JOIN dbo.THUONG_GIULAI gl ON gl.DongId = k.DongId AND gl.IsDeleted = 0;
    IF @iChiJson = 1
    BEGIN
        SET @oKetQuaJson = (SELECT JSON_QUERY((SELECT * FROM #h FOR JSON PATH, INCLUDE_NULL_VALUES)) H,
                                   JSON_QUERY(ISNULL((SELECT * FROM #r ORDER BY LaQuanLy DESC, ThuTu, ThanhTien DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) R
                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SET @oDauVaoJson = (SELECT @iTuNgay TuNgay, @iDenNgay DenNgay, @thucThu ThucThu, @tlMd TyLeMacDinh, @tlDA TyLeA, @quyA QuyANhapTay, @A QuyA,
                                   JSON_QUERY(ISNULL((SELECT * FROM #g FOR JSON PATH), N'[]')) GioCong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END
    IF @anh IS NOT NULL
    BEGIN   -- đã chốt: số theo ảnh chụp; trạng thái / ghi chú / chuyển khoản vẫn theo dữ liệu sống
        DELETE FROM #h; DELETE FROM #r;
        DECLARE @jh NVARCHAR(MAX) = JSON_QUERY(@anh, '$.H'), @jr NVARCHAR(MAX) = JSON_QUERY(@anh, '$.R');
        EXEC dbo.sp_THUONG_JsonVaoBang '#h', @jh;
        EXEC dbo.sp_THUONG_JsonVaoBang '#r', @jr;
        UPDATE #h SET TrangThai = ISNULL(@tt, 0), GhiChu = @gc, NgayChot = @ngayChot, NguoiChot = @nguoiChot;
        UPDATE r SET TrangThaiCK = ISNULL(nk.TrangThaiCK, 0), NgayCK = nk.NgayCK, NguoiCK = nk.NguoiCK
        FROM #r r LEFT JOIN dbo.DUAN_CHITHUONG_NGUOI nk ON nk.Id = r.DongId AND nk.IsDeleted = 0;
        UPDATE r SET GiuLaiTT = gl.TrangThai, GiuLaiNgayXL = gl.Ngay FROM #r r LEFT JOIN dbo.THUONG_GIULAI gl ON gl.DongId = r.DongId AND gl.IsDeleted = 0;
    END
    SELECT h.*, CAST(CASE WHEN @anh IS NULL THEN 0 ELSE 1 END AS BIT) TheoAnhChot, @anhLan AnhChotLan, @anhNgay AnhChotNgay, @anhNguoi AnhChotNguoi FROM #h h;
    SELECT * FROM #r ORDER BY LaQuanLy DESC, ThuTu, ThanhTien DESC;
END

GO

/* ===== 2) Tính/điều phối phân bổ theo điểm đóng góp (Bể 1 dự án) ===== */
/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_TinhPhanBo
    @iUserName VARCHAR(256) = NULL, @iDuAnId UNIQUEIDENTIFIER, @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL,
    @iGhi BIT = 0, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9,4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @iDenNgay, NULL);
    DECLARE @ct UNIQUEIDENTIFIER, @quyA DECIMAL(18,0), @tyLeA DECIMAL(9,4);
    SELECT TOP 1 @ct = Id, @quyA = QuyA, @tyLeA = TyLeA FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    DECLARE @thucThu DECIMAL(18,0) = dbo.fn_DUAN_ThucThu(@iDuAnId);
    DECLARE @tlDA DECIMAL(9,4) = COALESCE(@tyLeA, dbo.fn_THUONG_TyLeTrichRieng(@iDuAnId, @iDenNgay), @tlMd);
    DECLARE @A DECIMAL(18,0) = COALESCE(@quyA, CAST(ROUND(dbo.fn_THUONG_CoSoQuy(@iDuAnId, @iDenNgay) * @tlDA / 100.0, 0) AS DECIMAL(18,0)));

    -- điểm đóng góp theo người: ưu tiên điểm tích luỹ KPI (HR_DIEMTHANG_DUAN) trong kỳ; kèm giờ công thực tế
    SELECT g.TaiKhoanId, ISNULL(dd.Diem, 0) DiemTL, ISNULL(g.SoGio, 0) SoGio
    INTO #p
    FROM (SELECT TaiKhoanId, SUM(SoGio) SoGio FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) WHERE DuAnId = @iDuAnId AND TaiKhoanId IS NOT NULL GROUP BY TaiKhoanId) g
    LEFT JOIN (SELECT dt.TaiKhoanId, SUM(d2.DiemTichLuy) Diem
               FROM dbo.HR_DIEMTHANG_DUAN d2 JOIN dbo.HR_DIEMTHANG dt ON dt.Id = d2.DiemThangId
               WHERE d2.DuAnId = @iDuAnId AND DATEFROMPARTS(dt.Nam, dt.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND @iDenNgay
               GROUP BY dt.TaiKhoanId) dd ON dd.TaiKhoanId = g.TaiKhoanId;
    -- cơ sở chia: điểm tích luỹ nếu có, không thì giờ công
    DECLARE @tongDiem DECIMAL(18,4) = ISNULL((SELECT SUM(DiemTL) FROM #p), 0);
    DECLARE @tongGio  DECIMAL(18,4) = ISNULL((SELECT SUM(SoGio) FROM #p), 0);
    DECLARE @dungDiem BIT = CASE WHEN @tongDiem > 0 THEN 1 ELSE 0 END;

    SELECT p.TaiKhoanId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.UserName,
           p.DiemTL DiemDongGop, p.SoGio,
           CAST(ROUND(CASE WHEN @dungDiem = 1 THEN (CASE WHEN @tongDiem=0 THEN 0 ELSE @A * p.DiemTL / @tongDiem END)
                           ELSE (CASE WHEN @tongGio=0 THEN 0 ELSE @A * p.SoGio / @tongGio END) END, 0) AS DECIMAL(18,0)) SoTien
    INTO #kq
    FROM #p p LEFT JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId;

    IF @iGhi = 1 AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG WHERE Id = @ct AND TrangThai >= 1)
        THROW 52931, N'Phân bổ thưởng đã chốt — ceo mở khoá (về nháp) trước khi điều phối lại.', 1;
    IF @iGhi = 1
    BEGIN
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        IF @ct IS NULL
        BEGIN
            SET @ct = NEWID();
            INSERT dbo.DUAN_CHITHUONG (Id, DuAnId, QuyA, TyLeA, TrangThai, GhiChu, NguoiTao) VALUES (@ct, @iDuAnId, @A, @tlDA, 0, N'Điều phối theo điểm đóng góp', @iUserName);
            INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_TAO', N'Lập phân bổ (điểm đóng góp)', @iLyDo, @iUserName);
        END
        -- cập nhật người đã có
        UPDATE n SET DiemDongGop = k.DiemDongGop, SoTien = k.SoTien, SoGio = COALESCE(n.SoGio, k.SoGio), NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #kq k ON k.TaiKhoanId = n.TaiKhoanId WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
        -- thêm người mới có đóng góp mà chưa có dòng
        INSERT dbo.DUAN_CHITHUONG_NGUOI (Id, ChiThuongId, DuAnId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, SoGio, DiemDongGop, SoTien, TrangThaiCK, ThuTu, NgayTao, NguoiTao, IsDeleted)
        SELECT NEWID(), @ct, @iDuAnId, k.TaiKhoanId, k.HoTen, N'thực hiện', 0, k.SoGio, k.DiemDongGop, k.SoTien, 0,
               100 + ROW_NUMBER() OVER (ORDER BY k.SoTien DESC), GETDATE(), @iUserName, 0
        FROM #kq k WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = @ct AND n.TaiKhoanId = k.TaiKhoanId AND n.IsDeleted = 0);
        INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_PHANBO', N'Điều phối theo điểm đóng góp (' + CAST((SELECT COUNT(*) FROM #kq) AS NVARCHAR(10)) + N' người)', @iLyDo, @iUserName);
        COMMIT;
    END
    SELECT @ct ChiThuongId, @A QuyA, @tlDA TyLeA, @thucThu ThucThu, @dungDiem DungDiem, @tongDiem TongDiem, @tongGio TongGio FROM (SELECT 1 x) z;
    SELECT * FROM #kq ORDER BY SoTien DESC;
END

GO
/* ===== DANH SÁCH dự án (mẫu 1) ===== */
/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_DanhSach
    @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL, @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @iDenNgay, NULL);
    SELECT g.DuAnId, SUM(g.SoGio) SoGio, COUNT(DISTINCT g.TaiKhoanId) SoNguoi INTO #g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) g WHERE g.DuAnId IS NOT NULL GROUP BY g.DuAnId;
    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, ct.UserName Leader, LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) TenLeader, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD,
           -- «chức năng» = việc chính, phân loại theo giờ dự kiến (≤ 8h đơn giản · ≤ 40h trung bình · > 40h phức tạp)
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.GioCongDuKien, 0) <= 8) CNDonGian,
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioCongDuKien > 8 AND c.GioCongDuKien <= 40) CNTrungBinh,
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioCongDuKien > 40) CNPhucTap,
           ISNULL(g.SoGio, 0) SoGio, ISNULL(g.SoNguoi, 0) SoNguoi, dbo.fn_DUAN_ThucThu(da.Id) ThucThu, dbo.fn_THUONG_CoSoQuy(da.Id, @iDenNgay) CoSoQuy,
           ch.Id ChiThuongId, ch.QuyA, ch.TyLeA, ISNULL(ch.TrangThai, 0) TrangThai,
           COALESCE(ch.TyLeA, dbo.fn_THUONG_TyLeTrichRieng(da.Id, @iDenNgay), @tlMd) TyLe,
           ISNULL((SELECT SUM(ISNULL(n.DaTamUng, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0),
                  (SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.HR_CHIPHI_DUAN_NHANSU x WHERE x.DuAnId = da.Id AND ISNULL(x.IsDeleted, 0) = 0)) DaTamUng
    INTO #k
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN #g g ON g.DuAnId = da.Id
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    OUTER APPLY (SELECT TOP 1 * FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = da.Id AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (g.DuAnId IS NOT NULL OR ch.Id IS NOT NULL)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId));
    SELECT k.*, k.CNDonGian + k.CNTrungBinh + k.CNPhucTap TongCN,
           COALESCE(dbo.fn_THUONG_ChotQuyDuAn(k.ChiThuongId), k.QuyA, CAST(ROUND(k.CoSoQuy * k.TyLe / 100.0, 0) AS DECIMAL(18, 0))) SoTien,
           COALESCE(dbo.fn_THUONG_ChotQuyDuAn(k.ChiThuongId), k.QuyA, CAST(ROUND(k.CoSoQuy * k.TyLe / 100.0, 0) AS DECIMAL(18, 0))) - ISNULL(k.DaTamUng, 0) ConLai
    FROM #k k ORDER BY CASE WHEN k.ChiThuongId IS NULL THEN 1 ELSE 0 END, k.SoGio DESC;
END
GO

/* 04/12/2026 — SỬA LỖI sp_TaiChinhCaNhan: dòng phân bổ chi thưởng để «số giờ tự động» (DUAN_CHITHUONG_NGUOI.SoGio NULL) bị tính 0 giờ
   → thưởng cá nhân 0 trong Tài chính cá nhân, trong khi màn chi tiết (sp_DUAN_ChiThuong_ChiTiet) lấy giờ công thật.
   Nay lấy giờ công cùng nguồn, cùng kỳ (fn_DUAN_GioCong_ThongKe 01/01/2025 → hôm nay) → hai màn ra cùng số. Dựa trên bản trong chithuong_tre_tru_04-12.sql.
   ĐÃ CHẠY DEV + PROD 04/12/2026 (đối chiếu DEV 12/12 người khớp màn chi tiết; PROD chạy theo lời chủ dự án «Chạy lên PROD»). */
/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 7 trọng số giờ/điểm + trừ lỗi nghiêm trọng + giữ lại bảo hành (mặc định tắt = số như cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_TaiChinhCaNhan
    @iTaiKhoanId UNIQUEIDENTIFIER, @iNam INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() WHERE TaiKhoanId = @iTaiKhoanId);
    -- 12 tháng
    ;WITH th AS (SELECT 1 Thang UNION ALL SELECT Thang + 1 FROM th WHERE Thang < 12)
    SELECT th.Thang, b.TongThuNhap, b.ThucLinh, b.TamUng, b.TrangThaiDuyet,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG r WHERE r.NhanSuId = @ns AND r.Nam = @iNam AND r.Thang = th.Thang AND ISNULL(r.IsDeleted, 0) = 0)
                       OR ISNULL(b.TrangThaiDuyet, 0) >= 3 THEN 1 ELSE 0 END AS BIT) DaNhan
    INTO #l
    FROM th OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_BANGLUONG_THANG x WHERE x.NhanSuId = @ns AND x.Nam = @iNam AND x.Thang = th.Thang AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.NgayTao DESC) b;

    -- thưởng dự án (phân bổ đã lập), tính lại như sp_DUAN_ChiThuong_ChiTiet cho đúng người
    SELECT ch.Id ChiThuongId, ch.DuAnId, da.MaDuAn, da.TenDuAn, ch.TrangThai,
           COALESCE(ch.QuyA, CAST(ROUND(dbo.fn_THUONG_CoSoQuy(ch.DuAnId, CAST(GETDATE() AS date)) * COALESCE(ch.TyLeA,
                dbo.fn_THUONG_TyLeTrichRieng(ch.DuAnId, CAST(GETDATE() AS date)),
                dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', CAST(GETDATE() AS date), NULL)) / 100.0, 0) AS DECIMAL(18, 0))) A
    INTO #ch
    FROM dbo.DUAN_CHITHUONG ch JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ch.DuAnId
    WHERE ch.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0 AND n.TaiKhoanId = @iTaiKhoanId);
    -- 04/12 (sửa lỗi): dòng để «số giờ tự động» (SoGio NULL) lấy giờ công như sp_DUAN_ChiThuong_ChiTiet (fn_DUAN_GioCong_ThongKe 01/01/2025 → hôm nay), trước đây bị tính 0
    SELECT g.DuAnId, g.TaiKhoanId, SUM(g.SoGio) SoGio INTO #gc
    FROM dbo.fn_DUAN_GioCong_ThongKe('2025-01-01', CAST(GETDATE() AS DATE)) g
    WHERE g.TaiKhoanId IS NOT NULL AND g.DuAnId IN (SELECT DuAnId FROM #ch) GROUP BY g.DuAnId, g.TaiKhoanId;
    SELECT n.ChiThuongId, n.Id DongId, n.TaiKhoanId, n.VaiTro, n.LaQuanLy, n.TyLeQuanLy, COALESCE(n.SoGio, gc.SoGio, 0) SoGio, ISNULL(n.MucPhucTap, 0) MucPhucTap, ISNULL(n.DaTamUng, 0) DaTamUng, n.TyLeTre
    INTO #n FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ch c ON c.ChiThuongId = n.ChiThuongId LEFT JOIN #gc gc ON gc.DuAnId = c.DuAnId AND gc.TaiKhoanId = n.TaiKhoanId WHERE n.IsDeleted = 0;
    SELECT c.*, x.DongId, x.VaiTro, x.LaQuanLy, x.DaTamUng,
           CAST(ROUND(CASE WHEN x.LaQuanLy = 1 THEN c.A * ISNULL(x.TyLeQuanLy, 0) / 100.0
                           WHEN s.DiemTH = 0 THEN 0 ELSE c.A * (1 - s.TlQL / 100.0) * x.SoGio * x.MucPhucTap / s.DiemTH END, 0) AS DECIMAL(18, 0)) ThanhTien,
           COALESCE(x.TyLeTre, dbo.fn_DUAN_TyLeTreGoiY(c.DuAnId, @iTaiKhoanId), 0) TyLeTre
    INTO #t
    FROM #ch c JOIN #n x ON x.ChiThuongId = c.ChiThuongId AND x.TaiKhoanId = @iTaiKhoanId
    CROSS APPLY (SELECT ISNULL(SUM(CASE WHEN LaQuanLy = 1 THEN ISNULL(TyLeQuanLy, 0) END), 0) TlQL, ISNULL(SUM(CASE WHEN LaQuanLy = 0 THEN SoGio * MucPhucTap END), 0) DiemTH
                 FROM #n WHERE ChiThuongId = c.ChiThuongId) s;
    -- 04/12: trừ trễ hạn như sp_DUAN_ChiThuong_ChiTiet (Thành tiền = Thưởng − Thưởng × % trễ)
    UPDATE #t SET ThanhTien = ThanhTien - CAST(ROUND(ThanhTien * TyLeTre / 100.0, 0) AS DECIMAL(18, 0));
    -- 12/12 đợt 7 trọng số giờ/điểm + trừ lỗi nghiêm trọng: dự án đã bật → lấy đúng số màn chi tiết (sp_DUAN_ChiThuong_ChiTiet), mặc định không chạy
    DECLARE @d7Ct uniqueidentifier, @d7Da uniqueidentifier, @d7Kq nvarchar(max), @d7Dv nvarchar(max), @d7Den date = CAST(GETDATE() AS date);
    DECLARE d7 CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT ChiThuongId, DuAnId FROM #t WHERE dbo.fn_THUONG_Dot7Bat(DuAnId, @d7Den) = 1;
    OPEN d7; FETCH NEXT FROM d7 INTO @d7Ct, @d7Da;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @d7Kq = NULL;
        EXEC dbo.sp_DUAN_ChiThuong_ChiTiet @iDuAnId = @d7Da, @iTuNgay = '2025-01-01', @iDenNgay = @d7Den, @iChiJson = 1, @oKetQuaJson = @d7Kq OUTPUT, @oDauVaoJson = @d7Dv OUTPUT;
        UPDATE t SET ThanhTien = j.ThanhTien FROM #t t
        JOIN OPENJSON(ISNULL(@d7Kq, N'{}'), '$.R') WITH (DongId uniqueidentifier, ThanhTien decimal(18, 0)) j ON j.DongId = t.DongId
        WHERE t.ChiThuongId = @d7Ct;
        FETCH NEXT FROM d7 INTO @d7Ct, @d7Da;
    END
    CLOSE d7; DEALLOCATE d7;
    -- 12/12 đợt 4: phân bổ đã chốt → số đã chốt (ảnh chụp)
    UPDATE t SET ThanhTien = a.ThanhTien FROM #t t CROSS APPLY (SELECT dbo.fn_THUONG_ChotTienDong(t.ChiThuongId, t.DongId) ThanhTien) a WHERE a.ThanhTien IS NOT NULL;

    SELECT (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l) LuongNam, (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l WHERE DaNhan = 1) LuongDaNhan,
           (SELECT SUM(ThanhTien) FROM #t) ThuongKeHoach,
           (SELECT SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongDaNhan,
           (SELECT SUM(DaTamUng) FROM #t) ThuongDaTamUng,
           (SELECT SUM(ThanhTien) - SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongConLai,
           (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId) HoTen, @iNam Nam;
    SELECT * FROM #l ORDER BY Thang;
    SELECT MaDuAn, TenDuAn, VaiTro, LaQuanLy, TrangThai, ThanhTien, DaTamUng, ThanhTien - DaTamUng ConLai, DuAnId FROM #t ORDER BY LaQuanLy, ThanhTien DESC;
END

GO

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
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_CongTy
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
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
    SELECT n.Id, n.PhongBanId, @ngayLam * 8 GioKH, ISNULL(g.GioDat, 0) + ISNULL(d.Gio, 0) GioDat, ISNULL(g.GioTang, 0) GioTang INTO #hs   -- bản 6: + giờ duyệt chia
    FROM #ns n LEFT JOIN #g g ON g.NguoiTao = n.UserName
    LEFT JOIN (SELECT TaiKhoanId, SUM(Gio) Gio FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) GROUP BY TaiKhoanId) d ON d.TaiKhoanId = n.Id;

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
    SELECT x.Id, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_THUONG_CoSoQuy(x.DuAnId, CAST(GETDATE() AS date)) * x.TyLeA / 100.0) Quy INTO #ct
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
/* ============================================================================
   Ban Giám đốc: thẻ «nhân sự» = TẤT CẢ nhân viên công ty (11/12/2026 khuya — chủ dự án «7 nhân sự cũng chưa đúng» → «tất cả nhân viên của công ty»)
   sp_QCV_TongQuan_Phong: @bgd → #ns = mọi tài khoản đang hoạt động (cùng định nghĩa SoNhanSu của sp_QCV_TongQuan_CongTy) + không chặn «chưa quản lý ai».
   sp_QCV_TongQuan_DonVi: @bgd → #nv = mọi nhân viên trừ mình, nhãn «Nhân viên công ty (n)». Ban Giám đốc = dbo.fn_QCV_LaBanGiamDoc (Cấu hình chung).
   Sinh từ định nghĩa đang chạy (DEV = PROD). Phục hồi: _saoluu_qcv_tongquan_phong_donvi_truoc_bgd_nhansu_11-12.sql
   ============================================================================ */
/* ============================================================================
   sp_QCV_TongQuan_Phong — đầu thẻ đúng họ tên / chức vụ / phòng ban (11/12/2026 khuya, phiên Mô tả smartbee)
   Lỗi (chủ dự án «thông tin lấy chưa đúng»): tên = TAIKHOAN.Ten («Hiền»), vai trò cứng «Trưởng phòng», phòng ban theo tài khoản.
   Sửa: họ tên + phòng ban + chức vụ theo THONGTINNHANSU (TAIKHOAN.NhanSuId), thiếu mới dùng tài khoản; không có chức vụ → «Quản lý trực tiếp».
   Sinh từ định nghĩa đang chạy (DEV = PROD md5 83BB6311). Phục hồi: _saoluu_sp_QCV_TongQuan_Phong_truoc_hoten_11-12.sql
   ĐÃ CHẠY: xem ghi chú nangcap-mota-smartbee-1112.md (dòng này không đổi sau khi chạy để md5 hai bên khớp)
   ============================================================================ */
/* ============================================================================
   sp_QCV_TongQuan_Phong — bỏ tài khoản đã khoá khỏi «nhân sự phòng» (11/12/2026 tối, phiên Mô tả smartbee — demo menu PROD)
   Lỗi: Dashboard công việc › Việc đơn vị, ô chọn «Nhân viên tôi quản lý (6)» (sp_QCV_TongQuan_DonVi chỉ đếm TK đang hoạt động)
        nhưng thẻ đầu màn ghi «8 nhân sự» (= 6 + bạn + 1 tài khoản đã khoá, ví dụ hienltt có haota đã khoá).
   Sửa: #ns = bạn + nhân viên NguoiQuanLyId = bạn CÒN HOẠT ĐỘNG (IsActived) — cùng quy ước sp_QCV_TongQuan_DonVi; FE ghi «n nhân sự (gồm bạn)».
   Sinh từ định nghĩa đang chạy DEV (md5 trước EA8CAE20); chỉ đổi đúng một dòng.
   ĐÃ CHẠY: DEV ✓ 11/12 tối (md5 EA8CAE20 → DD881666; hienltt DEV 3 = 2 NV + bạn) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD 2 tệp SQL bước 1»; PROD trước EA8CAE20; hienltt PROD = 7); chạy lại cả hai bên sau khi ghi dòng này để md5 khớp
   Phục hồi: _saoluu_sp_QCV_TongQuan_Phong_truoc_botkkhoa_11-12.sql
   ============================================================================ */
/* ============================================================================
   Tổng quan Việc của phòng — hình mẫu 1.1.4 «Tổng quan – Trưởng phòng» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» phạm vi «Nhân viên tôi quản lý». CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Nhân sự phòng = tôi + tài khoản có NguoiQuanLyId = tôi (cùng quy ước sp_QCV_TongQuan_DonVi / điểm trưởng phòng).
   Trả CÙNG cấu trúc 8 bộ với sp_QCV_TongQuan_DuAn (giao diện dùng chung tqDuAn), bộ 1 thêm cột riêng phòng:
     1 đầu trang + thẻ (Loai = 'PHONG', SoDuAn, QuyPhong, QuyDaChia, ThuongToi, HsDuoi, NsChuaDat) · 2 hạng mục (dự án đã chọn; chưa chọn → hạng mục các dự án của phòng, tên kèm mã dự án)
     3 tình trạng việc · 4 giờ luỹ kế theo ngày · 5 hiệu suất nhân sự · 6 mốc (đợt thanh toán dự án đã chọn / các dự án của phòng) · 7 thưởng · 8 chốt định kỳ (số dự án đã chốt / tổng)
     9 lựa chọn lọc dự án
   Nguồn: việc + giờ của nhân sự phòng (DUAN_QUANLYCONGVIEC(_CHITIET)), hạng mục fn_QCV_ChotKy_Tinh, quỹ thưởng = phương án chi thưởng các dự án có người phòng (DUAN_CHITHUONG(_NGUOI)).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_Phong;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_Phong
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iDuAnId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50481, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50482, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @anh nvarchar(500);
    DECLARE @nsMe uniqueidentifier, @cvMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @ten = Ten, @pbMe = PhongBanId, @anh = NULLIF(AnhDaiDien, N''), @nsMe = NhanSuId, @cvMe = ChucVuID FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    -- 11/12 khuya: đầu thẻ lấy họ tên / phòng ban / chức vụ theo hồ sơ nhân sự (thiếu mới dùng tài khoản) — trước ghi «Hiền» + cứng «Trưởng phòng»
    SELECT @ten = ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), @ten), @pbMe = ISNULL(t.PhongBanId, @pbMe), @cvMe = ISNULL(t.ChucVuId, @cvMe) FROM dbo.THONGTINNHANSU t WHERE t.Id = @nsMe;
    IF @me IS NULL THROW 50483, N'Không tìm thấy tài khoản.', 1;
    DECLARE @bgd bit = dbo.fn_QCV_LaBanGiamDoc(@iUserName);   -- 11/12 khuya: Ban Giám đốc → nhân sự = mọi nhân viên công ty (cùng định nghĩa sp_QCV_TongQuan_CongTy)
    IF @bgd = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0) THROW 50484, N'Bạn chưa quản lý nhân viên nào.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    SELECT a.Id, a.UserName, a.NhanSuId, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten, a.ChucVuID INTO #ns
    FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND (a.Id = @me OR (ISNULL(a.IsActived, 1) = 1 AND (@bgd = 1 OR a.NguoiQuanLyId = @me)));   -- 11/12 tối: bỏ tài khoản đã khoá, khớp «Nhân viên tôi quản lý (n)» của sp_QCV_TongQuan_DonVi (+ bạn)
    /* việc của phòng trong kỳ: còn mở bắt đầu trước cuối kỳ hoặc hoàn thành trong kỳ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay, ISNULL(c.NguoiThucHienId, c.AssignTo) Nguoi INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ns n ON n.Id = ISNULL(c.NguoiThucHienId, c.AssignTo)
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId)
      AND ISNULL(CAST(c.DuKienTuNgay AS date), @tu) <= @den AND (ISNULL(c.TrangThaiId, 0) <> 6 OR CAST(c.NgayHoanThanh AS date) BETWEEN @tu AND @den);
    SELECT ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.DuyetGio, ct.NguoiTao, CAST(ct.NgayHoanThanh AS date) Ngay, c.DuAnId INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #ns n ON n.UserName = ct.NguoiTao JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den
      AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId);
    /* dự án của phòng = có việc / giờ của phòng trong kỳ (trước lọc dự án để làm danh sách chọn) */
    SELECT DISTINCT d.Id, d.MaDuAn, d.TenDuAn INTO #da FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (EXISTS (SELECT 1 FROM #v v WHERE v.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #g g WHERE g.DuAnId = d.Id)
          OR (@iDuAnId IS NOT NULL AND d.Id = @iDuAnId));

    SELECT n.Id, n.UserName, n.NhanSuId, n.Ten, cv.TenChucVu ChucDanh, @ngayLam * 8 GioChuan,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE d.TaiKhoanId = n.Id AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId)), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) GioTang
    INTO #hs FROM #ns n LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, n.ChucVuID);

    SELECT d.MaDuAn, h.* INTO #hm FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h;
    DECLARE @tdThuc decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN LuyKe >= KhoiLuongKH THEN 100.0 ELSE LuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);
    DECLARE @tdKH decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN ChiTieuLuyKe >= KhoiLuongKH THEN 100.0 ELSE ChiTieuLuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);

    /* quỹ thưởng phòng = phương án chi thưởng mới nhất của các dự án phòng; đã chia = tiền đã dự kiến cho người */
    SELECT x.Id, x.DuAnId, COALESCE(NULLIF(x.QuyA, 0), dbo.fn_THUONG_CoSoQuy(x.DuAnId, CAST(GETDATE() AS date)) * x.TyLeA / 100.0) Quy INTO #ct
    FROM #da d CROSS APPLY (SELECT TOP 1 c.* FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.NgayTao DESC) x;
    DECLARE @quy decimal(18,0) = (SELECT SUM(Quy) FROM #ct),
            @daChia decimal(18,0) = (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0),
            @thToi decimal(18,0) = (SELECT SUM(ISNULL(n.SoTien, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ct c ON c.Id = n.ChiThuongId WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.TaiKhoanId = @me);
    DECLARE @da1 uniqueidentifier = CASE WHEN (SELECT COUNT(*) FROM #da) = 1 THEN (SELECT TOP 1 Id FROM #da) ELSE @iDuAnId END;
    DECLARE @kt date = (SELECT CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da1);

    /* 1. đầu trang + thẻ */
    SELECT 'PHONG' Loai, (SELECT MaDuAn FROM #da WHERE Id = @da1) MaDuAn, (SELECT TenDuAn FROM #da WHERE Id = @da1) TenDuAn,
           (SELECT CAST(COALESCE(NgayBatDau, ThoiGianBatDau) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da1) BatDau, @kt KetThuc, NULL LoaiDuAn, NULL TienDoNhap, @tu TuNgay, @den DenNgay,
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan, ISNULL((SELECT TenChucVu FROM dbo.DM_CHUCVU WHERE Id = @cvMe), N'Quản lý trực tiếp') VaiTro,
           (SELECT COUNT(*) FROM #hs) NhanSuKeHoach, (SELECT COUNT(*) FROM #hs WHERE GioDat + GioTang > 0) NhanSuHoatDong,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           @tdThuc TienDo, @tdKH TienDoKH, (SELECT COUNT(*) FROM #hm) SoHangMuc,
           (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT COUNT(*) FROM #hs) * @ngayLam * 8 GioChuanKH, (SELECT SUM(GioTang) FROM #hs) GioTang,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1 AND DuyetGio = 1), 0) GioTangDaDuyet,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 4) ChoXacNhan, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 5) Loi,
           (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0
                AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL) VuongMac,
           (SELECT SUM(CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END) FROM #hs) GioThieu, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM (SELECT TOP (CASE WHEN @kt > @nay THEN DATEDIFF(DAY, @nay, @kt) ELSE 0 END) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)), @nay) x
                   FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0)) NgayLamConLai,
           (SELECT COUNT(*) FROM #da) SoDuAn, @quy QuyPhong, @daChia QuyDaChia, @thToi ThuongToi,
           (SELECT COUNT(*) FROM #hs WHERE GioChuan > 0 AND GioDat < GioChuan) NsChuaDat,
           (SELECT COUNT(*) FROM #hs WHERE GioChuan > 0 AND (GioDat + GioTang) * 100.0 / GioChuan < 90) HsDuoi;

    /* 2. hạng mục */
    SELECT CAST(DmCongViecId AS varchar(36)) Id, Ma, CASE WHEN @da1 IS NULL THEN MaDuAn + N' · ' ELSE N'' END + TenGoi TenGoi, DonVi, Nguon, KhoiLuongKH, ChiTieuLuyKe, LuyKe, Dat
    FROM #hm ORDER BY MaDuAn, Ma, TenGoi;
    /* 3. tình trạng */
    SELECT Nhom, COUNT(*) SoViec FROM (SELECT CASE WHEN TrangThaiId = 6 THEN 'HT' WHEN CAST(DuKienDenNgay AS date) < @nay THEN 'QH' WHEN TrangThaiId = 3 THEN 'DL'
        WHEN TrangThaiId = 4 THEN 'CHO' WHEN TrangThaiId = 5 THEN 'LOI' ELSE 'GIAO' END Nhom FROM #v) x GROUP BY Nhom;
    /* 4. giờ luỹ kế */
    DECLARE @nKH int = (SELECT COUNT(*) FROM #hs);
    SELECT n.Ngay, @nKH * 8 * (SELECT COUNT(*) FROM #ngay m WHERE m.Ngay <= n.Ngay AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(m.Ngay) lch WHERE lch.HeSo = 0)) KeHoachLuyKe,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.Ngay <= n.Ngay), 0) ThucHienLuyKe FROM #ngay n ORDER BY n.Ngay;
    /* 5. hiệu suất nhân sự */
    SELECT CAST(Id AS varchar(36)) TaiKhoanId, CAST(NhanSuId AS varchar(36)) NhanSuId, UserName, Ten, ChucDanh, CAST(1 AS bit) KeHoach, GioChuan, GioDat,
           CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END GioThieu, GioTang, GioDat + GioTang GioTong
    FROM #hs ORDER BY GioDat + GioTang DESC, Ten;
    /* 6. mốc: đợt thanh toán dự án đã chọn (hoặc các dự án của phòng, sắp tới trước) */
    SELECT TOP 6 x.SoDot, CASE WHEN @da1 IS NULL THEN d.MaDuAn + N' · ' ELSE N'' END + ISNULL(NULLIF(x.TenDot, N''), N'Đợt ' + CAST(x.SoDot AS nvarchar(10))) TenDot, x.MocDieuKien, x.TyLePhanTram,
           CAST(x.NgayDuKien AS date) NgayDuKien, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu) AS date) NgayThucTe, CAST(ISNULL(x.DaThanhToan, 0) AS bit) DaThanhToan
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND (@da1 IS NULL OR x.DuAnId = @da1)
    ORDER BY CASE WHEN @da1 IS NULL THEN CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN 1 ELSE 0 END ELSE 0 END, x.NgayDuKien, x.SoDot;
    /* 7. thưởng (cùng cột màn Leader) */
    SELECT @quy QuyThuong, CASE WHEN EXISTS (SELECT 1 FROM #ct) THEN 1 ELSE 0 END DaLapQuy, NULL TrangThaiQuy, CAST(0 AS decimal(18,2)) CongQuyDoiDuAn, CAST(0 AS decimal(18,2)) CongQuyDoiToi;
    /* 8. chốt định kỳ: số dự án phòng (có hạng mục) đã chốt kỳ hiện tại */
    SELECT l.LoaiKy, l.Ten, k.KyTu, CAST(NULL AS date) KyDen,
           (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu AND c.DuAnId IN (SELECT Id FROM #da)) DaChot,
           (SELECT COUNT(DISTINCT MaDuAn) FROM #hm) TongDuAn,
           CASE WHEN NOT EXISTS (SELECT 1 FROM #hm) THEN 'KHONG'
                WHEN (SELECT COUNT(DISTINCT c.DuAnId) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu AND c.DuAnId IN (SELECT Id FROM #da)) >= (SELECT COUNT(DISTINCT MaDuAn) FROM #hm) THEN 'DA_CHOT'
                ELSE 'CHUA_DEN' END TrangThai
    FROM (VALUES ('TUAN', N'Cuối tuần', 1), ('THANG', N'Cuối tháng', 2), ('6THANG', N'6 tháng', 3), ('NAM', N'Cuối năm', 4)) l(LoaiKy, Ten, TT)
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @nay) % 7), @nay) WHEN 'THANG' THEN DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)
                                      WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@nay), CASE WHEN MONTH(@nay) <= 6 THEN 1 ELSE 7 END, 1) ELSE DATEFROMPARTS(YEAR(@nay), 1, 1) END KyTu) k
    ORDER BY l.TT;
    /* 9. lựa chọn lọc dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn + N' · ' + TenDuAn Ten FROM #da ORDER BY MaDuAn;
END

GO

/* ============================================================================
   Tổng quan «Việc của dự án» — hình mẫu 1.1.2 «Tổng quan – Leader dự án» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn MỘT dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Được xem: chủ trì / quản lý chấm công còn hiệu lực của dự án, hoặc @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật).
   Nguồn (dùng lại, không tính lại kiểu khác):
     - hạng mục kế hoạch + khối lượng luỹ kế + chỉ tiêu tới hôm nay: fn_QCV_ChotKy_Tinh (cùng số tab Chốt định kỳ)
     - giờ công = HAI nguồn cộng theo người (không trùng: một bên theo tài khoản, một bên theo hồ sơ người lao động):
         · giờ ghi trong công việc của dự án DUAN_QUANLYCONGVIEC_CHITIET (trừ giờ bị trả lại), tăng thêm = giờ OT đã khai (cùng quy ước tab Của tôi)
         · chấm công dự án (người lao động / thời vụ) CHAMCONGNHANSUCHINHLY_CONGVIEC: TGian = giờ thường, OT_TGian = giờ tăng thêm
     - nhân sự kế hoạch: phân công DUAN_QUANLYDUAN_PHANCONGNHANSU (TAIKHOAN.Id) ∪ nhân sự dự án NHANSUCHINHLY (THONGTINNHANSU.Id); công chuẩn người = ngày T2–T6 trong kỳ × 8
     - mốc: DUAN_QUANLYDUAN_DOTTHANHTOAN + ngày bàn giao; vướng mắc: DUAN_CONGVIEC_BAOCAO (VUONGMAC chưa trả lời)
     - thưởng dự án: DUAN_CHITHUONG (QuyA hoặc thực thu × TyLeA) + công quy đổi = giờ × mức phức tạp (DUAN_CHITHUONG_NGUOI, thiếu → fn_DUAN_MucPhucTapMacDinh)
     - chốt định kỳ: DUAN_CONGVIEC_CHOTKY (tuần / tháng / 6 tháng / năm)
   Chốt định kỳ: DA_CHOT kỳ hiện tại đã chốt · CHUA_DEN kỳ trước đã chốt (hoặc dự án chưa bắt đầu) · TRE kỳ trước chưa chốt · KHONG chưa có hạng mục kế hoạch
   Kết quả: 1 đầu trang + thẻ số · 2 hạng mục · 3 tình trạng việc · 4 giờ luỹ kế theo ngày · 5 hiệu suất nhân sự · 6 mốc · 7 thưởng · 8 chốt định kỳ
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_DuAn;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   Bản 6 (11/12 tối, «dashboardcongviec — kiểm tra lại … theo mô tả»): giờ THEO NGƯỜI = giờ tự làm + phần giờ duyệt chia đều (đặc tả mục 4, dbo.fn_QCV_GioDuyetChiaNgay
     = cùng nguồn + trần ngày bộ tính KPI sp_DIEMTHANG_Tinh); tổng giờ thực hiện luỹ kế của nhóm vẫn là giờ làm thật. Tệp DOCUMENTS/CongViec/dashboard_giocong_duyetchia_11-12.sql
   ============================================================================ */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_DuAn
    @iUserName varchar(256), @iDuAnId uniqueidentifier, @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50461, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50462, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50463, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @chuTri bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND NguoiChuTriId = @me) THEN 1 ELSE 0 END;
    DECLARE @qlcc bit = CASE WHEN @nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = @iDuAnId AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                              AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu) THEN 1 ELSE 0 END;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0)
       OR (@iToanCongTy = 0 AND @chuTri = 0 AND @qlcc = 0)
        THROW 50464, N'Không tìm thấy dự án hoặc bạn không phụ trách dự án này.', 1;

    SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) Ngay INTO #ngay FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM #ngay WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(Ngay) lch WHERE lch.HeSo = 0));

    /* việc của dự án (mọi việc chưa xoá) */
    SELECT c.Id, c.TrangThaiId, c.DuKienDenNgay, c.NgayHoanThanh, Nguoi = ISNULL(c.NguoiThucHienId, c.AssignTo)
    INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0;
    /* giờ trong kỳ — nguồn 1: giờ ghi trong công việc của dự án (theo tài khoản) */
    SELECT ct.CongViecId, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.DuyetGio, ct.NguoiTao, CAST(ct.NgayHoanThanh AS date) Ngay
    INTO #g FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    /* nguồn 2: chấm công dự án (theo hồ sơ người lao động) */
    SELECT c.NhanSuId, CAST(c.NgayChamCong AS date) Ngay, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT
    INTO #gc FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE c.DuAnId = @iDuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS date);
    /* nhân sự: tài khoản (phân công / có giờ công việc) + hồ sơ người lao động (nhân sự dự án / có chấm công) — gộp khi tài khoản trỏ cùng hồ sơ */
    CREATE TABLE #ns (TkId uniqueidentifier NULL, UserName varchar(256) NULL, NsId uniqueidentifier NULL, Ten nvarchar(256) NULL, CvId uniqueidentifier NULL, KeHoach bit NOT NULL);
    INSERT #ns SELECT a.Id, a.UserName, a.NhanSuId, a.Ten, a.ChucVuID,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = a.Id AND ISNULL(p.IsDeleted, 0) = 0)
           OR EXISTS (SELECT 1 FROM #g g WHERE g.NguoiTao = a.UserName));
    INSERT #ns SELECT NULL, NULL, t.Id, t.HoTen, t.ChucVuId,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = t.Id AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
    FROM dbo.THONGTINNHANSU t
    WHERE (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = t.Id AND ISNULL(n.IsDeleted, 0) = 0) OR EXISTS (SELECT 1 FROM #gc g WHERE g.NhanSuId = t.Id))
      AND NOT EXISTS (SELECT 1 FROM #ns x WHERE x.NsId = t.Id);
    UPDATE x SET KeHoach = 1 FROM #ns x WHERE x.TkId IS NOT NULL AND x.KeHoach = 0
      AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @iDuAnId AND n.NhanSuId = x.NsId AND ISNULL(n.IsDeleted, 0) = 0);
    SELECT n.TkId Id, n.UserName, n.NsId, ISNULL(NULLIF(n.Ten, N''), n.UserName) Ten, n.KeHoach, cv.TenChucVu ChucDanh,
           @ngayLam * 8 GioChuan,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc g WHERE g.NhanSuId = n.NsId), 0)
             + ISNULL((SELECT SUM(d.Gio) FROM dbo.fn_QCV_GioDuyetChiaNgay(@tu, @den) d WHERE n.TkId IS NOT NULL AND d.TaiKhoanId = n.TkId AND d.DuAnId = @iDuAnId), 0) GioDat,   -- bản 6: + giờ duyệt chia
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.NguoiTao = n.UserName AND g.IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc g WHERE g.NhanSuId = n.NsId), 0) GioTang
    INTO #hs FROM #ns n LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, n.CvId);

    /* hạng mục kế hoạch (cùng nguồn Chốt định kỳ): kỳ = từ ngày bắt đầu dự án tới @den để có luỹ kế + chỉ tiêu luỹ kế tới @den */
    SELECT * INTO #hm FROM dbo.fn_QCV_ChotKy_Tinh(@iDuAnId, @tu, @den);
    DECLARE @tdThuc decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN LuyKe >= KhoiLuongKH THEN 100.0 ELSE LuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);
    DECLARE @tdKH decimal(9,2) = (SELECT CAST(AVG(CASE WHEN KhoiLuongKH > 0 THEN CASE WHEN ChiTieuLuyKe >= KhoiLuongKH THEN 100.0 ELSE ChiTieuLuyKe * 100.0 / KhoiLuongKH END END) AS decimal(9,2)) FROM #hm);

    DECLARE @quaHan int = (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay);
    DECLARE @cho int = (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 4), @loi int = (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 5);
    DECLARE @vm int = (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId
                       WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL);

    /* 1. đầu trang + thẻ số */
    SELECT d.MaDuAn, d.TenDuAn, CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           ld.TenGoi LoaiDuAn, d.TienDo TienDoNhap, @tu TuNgay, @den DenNgay,
           @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           CASE WHEN @chuTri = 1 THEN N'Chủ trì dự án' WHEN @qlcc = 1 THEN N'Quản lý chấm công dự án' ELSE N'Lãnh đạo' END VaiTro,
           (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1) NhanSuKeHoach,
           (SELECT COUNT(*) FROM #hs h WHERE h.KeHoach = 1 AND (h.GioDat + h.GioTang > 0 OR EXISTS (SELECT 1 FROM #v v WHERE v.Nguoi = h.Id AND ISNULL(v.TrangThaiId, 0) <> 6))) NhanSuHoatDong,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           @tdThuc TienDo, @tdKH TienDoKH, (SELECT COUNT(*) FROM #hm) SoHangMuc,
           (SELECT SUM(GioDat) FROM #hs) GioDat, (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1) * @ngayLam * 8 GioChuanKH,
           (SELECT SUM(GioTang) FROM #hs) GioTang, ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1 AND DuyetGio = 1), 0) GioTangDaDuyet,   -- chỉ giờ OT khai trong công việc có duyệt
           @quaHan QuaHan, @cho ChoXacNhan, @loi Loi, @vm VuongMac,
           (SELECT SUM(CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END) FROM #hs WHERE KeHoach = 1) GioThieu,
           @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM (SELECT TOP (CASE WHEN COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) > @nay THEN DATEDIFF(DAY, @nay, COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao)) ELSE 0 END)
                   DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)), @nay) x FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0)) NgayLamConLai
    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId
    WHERE d.Id = @iDuAnId;

    /* 2. hạng mục kế hoạch */
    SELECT CAST(DmCongViecId AS varchar(36)) Id, Ma, TenGoi, DonVi, Nguon, KhoiLuongKH, ChiTieuLuyKe, LuyKe, Dat FROM #hm ORDER BY Ma, TenGoi;

    /* 3. tình trạng công việc (quá hạn tách riêng, ưu tiên trước trạng thái) */
    SELECT Nhom, COUNT(*) SoViec FROM (
        SELECT CASE WHEN TrangThaiId = 6 THEN 'HT' WHEN CAST(DuKienDenNgay AS date) < @nay THEN 'QH' WHEN TrangThaiId = 3 THEN 'DL'
                    WHEN TrangThaiId = 4 THEN 'CHO' WHEN TrangThaiId = 5 THEN 'LOI' ELSE 'GIAO' END Nhom FROM #v) x GROUP BY Nhom;

    /* 4. giờ công luỹ kế theo ngày: kế hoạch = người phân công × 8 / ngày T2–T6, thực hiện = giờ ghi (gồm OT) */
    DECLARE @nKH int = (SELECT COUNT(*) FROM #hs WHERE KeHoach = 1);
    SELECT n.Ngay,
           @nKH * 8 * (SELECT COUNT(*) FROM #ngay m WHERE m.Ngay <= n.Ngay AND NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(m.Ngay) lch WHERE lch.HeSo = 0)) KeHoachLuyKe,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.Ngay <= n.Ngay), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.Ngay <= n.Ngay), 0) ThucHienLuyKe
    FROM #ngay n ORDER BY n.Ngay;

    /* 5. hiệu suất nhân sự dự án */
    SELECT CAST(Id AS varchar(36)) TaiKhoanId, CAST(NsId AS varchar(36)) NhanSuId, UserName, Ten, ChucDanh, KeHoach, GioChuan, GioDat,
           CASE WHEN GioChuan > GioDat THEN GioChuan - GioDat ELSE 0 END GioThieu, GioTang, GioDat + GioTang GioTong
    FROM #hs ORDER BY KeHoach DESC, GioDat + GioTang DESC, Ten;

    /* 6. mốc thực hiện: đợt thanh toán + bàn giao */
    SELECT SoDot, ISNULL(NULLIF(TenDot, N''), N'Đợt ' + CAST(SoDot AS nvarchar(10))) TenDot, MocDieuKien, TyLePhanTram, CAST(NgayDuKien AS date) NgayDuKien,
           CAST(COALESCE(NgayThucTe, NgayNghiemThu) AS date) NgayThucTe, CAST(ISNULL(DaThanhToan, 0) AS bit) DaThanhToan
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY SoDot, NgayDuKien;

    /* 7. thưởng dự án (dự kiến): quỹ = phương án chi thưởng đã lập; công quy đổi = giờ (mọi thời điểm) × mức phức tạp */
    DECLARE @quy decimal(18,0), @ctId uniqueidentifier, @ctTT int;
    SELECT TOP 1 @ctId = Id, @ctTT = TrangThai, @quy = COALESCE(dbo.fn_THUONG_ChotQuyDuAn(Id), NULLIF(QuyA, 0), dbo.fn_THUONG_CoSoQuy(@iDuAnId, CAST(GETDATE() AS date)) * TyLeA / 100.0)
    FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC;
    SELECT ct.NguoiTao, SUM(ct.SoGioCong) Gio INTO #gAll FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) GROUP BY ct.NguoiTao;
    SELECT g.NguoiTao, g.Gio * COALESCE(cn.MucPhucTap, dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)) QuyDoi INTO #qd
    FROM #gAll g JOIN dbo.TAIKHOAN a ON a.UserName = g.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ISNULL(t.ChucVuId, a.ChucVuID)
    OUTER APPLY (SELECT TOP 1 x.MucPhucTap FROM dbo.DUAN_CHITHUONG_NGUOI x WHERE x.ChiThuongId = @ctId AND x.TaiKhoanId = a.Id AND ISNULL(x.IsDeleted, 0) = 0) cn;
    SELECT @quy QuyThuong, CASE WHEN @ctId IS NULL THEN 0 ELSE 1 END DaLapQuy, @ctTT TrangThaiQuy,
           CAST(ISNULL((SELECT SUM(QuyDoi) FROM #qd), 0) AS decimal(18,2)) CongQuyDoiDuAn,
           CAST(ISNULL((SELECT SUM(QuyDoi) FROM #qd WHERE NguoiTao = @iUserName), 0) AS decimal(18,2)) CongQuyDoiToi;

    /* 8. chốt định kỳ: kỳ hiện tại đã chốt? / kỳ trước đã chốt? */
    SELECT l.LoaiKy, l.Ten, k.KyTu, k.KyDen,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @iDuAnId AND c.LoaiKy = l.LoaiKy AND c.KyTu = k.KyTu) THEN 'DA_CHOT'
                WHEN NOT EXISTS (SELECT 1 FROM #hm) THEN 'KHONG'   -- dự án chưa có hạng mục kế hoạch → không có chỉ tiêu để chốt
                WHEN p.TruocDen < (SELECT CAST(COALESCE(NgayBatDau, ThoiGianBatDau) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId)
                  OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @iDuAnId AND c.LoaiKy = l.LoaiKy AND c.KyTu = p.TruocTu) THEN 'CHUA_DEN'
                ELSE 'TRE' END TrangThai
    FROM (VALUES ('TUAN', N'Cuối tuần', 1), ('THANG', N'Cuối tháng', 2), ('6THANG', N'6 tháng', 3), ('NAM', N'Cuối năm', 4)) l(LoaiKy, Ten, TT)
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @nay) % 7), @nay)
                                      WHEN 'THANG' THEN DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)
                                      WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@nay), CASE WHEN MONTH(@nay) <= 6 THEN 1 ELSE 7 END, 1)
                                      ELSE DATEFROMPARTS(YEAR(@nay), 1, 1) END KyTu) k0
    CROSS APPLY (SELECT k0.KyTu, CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, 6, k0.KyTu) WHEN 'THANG' THEN EOMONTH(k0.KyTu)
                                              WHEN '6THANG' THEN DATEADD(DAY, -1, DATEADD(MONTH, 6, k0.KyTu)) ELSE DATEFROMPARTS(YEAR(@nay), 12, 31) END KyDen) k
    CROSS APPLY (SELECT CASE l.LoaiKy WHEN 'TUAN' THEN DATEADD(DAY, -7, k.KyTu) WHEN 'THANG' THEN DATEADD(MONTH, -1, k.KyTu)
                                      WHEN '6THANG' THEN DATEADD(MONTH, -6, k.KyTu) ELSE DATEADD(YEAR, -1, k.KyTu) END TruocTu, DATEADD(DAY, -1, k.KyTu) TruocDen) p
    ORDER BY l.TT;
END

GO

/* ---------- 10. Thưởng cuối năm: @iLaiLoJson = [{"DuAnId":"…","LaiLo":123}] (BE lấy từ sp_DUAN_LaiLo_GetList cả năm) ---------- */
/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 6 công thức động: chia quỹ theo công thức ceo đã duyệt (BE tính bằng bộ tính C#) */
/* 12/12/2026 cấu hình thưởng động đợt 8–12: hệ số vai trò, cơ sở trích quỹ, giữ lại theo điều kiện, thưởng năm trừ thưởng dự án đã nhận (mặc định = số như cũ) */
CREATE OR ALTER PROCEDURE dbo.sp_THUONGNAM_Tinh
    @iNam int, @iLaiLoJson nvarchar(max), @iGhi bit = 0, @iUserName varchar(256) = NULL, @iChot bit = 0, @iChiaJson nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) AND @iGhi = 1 THROW 52031, N'Thưởng năm này đã chốt.', 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(DATEFROMPARTS(@iNam, 12, 31)));
    DECLARE @cach varchar(10) = ISNULL(dbo.fn_THUONG_Chuoi('QUY.CACH_CHIA_NAM', DATEFROMPARTS(@iNam, 12, 31), NULL),'DUAN'), @tlMd decimal(9,4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', DATEFROMPARTS(@iNam, 12, 31), NULL);
    DECLARE @cuoi date = DATEFROMPARTS(@iNam, 12, 31);
    DECLARE @daChot bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) THEN 1 ELSE 0 END;
    CREATE TABLE #ll (DuAnId uniqueidentifier PRIMARY KEY, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0));
    INSERT INTO #ll (DuAnId, LaiLo)
    SELECT DuAnId, SUM(ISNULL(LaiLo,0)) FROM OPENJSON(@iLaiLoJson) WITH (DuAnId uniqueidentifier, LaiLo decimal(18,0)) WHERE DuAnId IS NOT NULL GROUP BY DuAnId;
    -- đợt 9: cơ sở quỹ thưởng năm — LAILO (mặc định, lãi dự án BE gửi) / DOANHTHUTHUAN (doanh thu nghiệm thu trong năm)
    IF UPPER(ISNULL(dbo.fn_THUONG_Chuoi('QUY.CO_SO_NAM', @cuoi, NULL), 'LAILO')) = 'DOANHTHUTHUAN'
        UPDATE #ll SET LaiLo = dbo.fn_THUONG_DoanhThuNT(DuAnId, DATEFROMPARTS(@iNam, 1, 1), @cuoi);
    UPDATE l SET TyLe = ISNULL(dbo.fn_THUONG_TyLeTrichRieng(l.DuAnId, @cuoi), @tlMd)
    FROM #ll l;
    UPDATE #ll SET Quy = ROUND(CASE WHEN LaiLo > 0 THEN LaiLo * TyLe / 100.0 ELSE 0 END, 0);
    -- điểm tích luỹ cả năm theo dự án (mọi tháng đã tính; tháng chưa chốt vẫn tính để xem trước)
    CREATE TABLE #dd (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Diem decimal(16,2));
    INSERT INTO #dd SELECT d.TaiKhoanId, x.DuAnId, SUM(x.DiemTichLuy) FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = @iNam GROUP BY d.TaiKhoanId, x.DuAnId;
    -- 11/12/2026: người đã nghỉ (tài khoản khoá) không hiện / không chia quỹ thưởng năm; điểm tháng của họ vẫn giữ
    DELETE d FROM #dd d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId WHERE ISNULL(t.IsActived, 1) = 0;
    CREATE TABLE #q (QuyId uniqueidentifier, DuAnId uniqueidentifier NULL, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0), TongDiem decimal(16,2));
    CREATE TABLE #c (QuyId uniqueidentifier, TaiKhoanId uniqueidentifier, Diem decimal(16,2), TyLe decimal(9,6), SoTien decimal(18,0));
    IF @cach = 'CHUNG'
    BEGIN
        DECLARE @qid uniqueidentifier = NEWID(), @tong decimal(16,2) = ISNULL((SELECT SUM(Diem) FROM #dd), 0);
        INSERT INTO #q SELECT @qid, NULL, SUM(LaiLo), NULL, SUM(Quy), @tong FROM #ll;
        INSERT INTO #c SELECT @qid, TaiKhoanId, SUM(Diem), CASE WHEN @tong > 0 THEN SUM(Diem) / @tong ELSE 0 END, 0 FROM #dd GROUP BY TaiKhoanId;
        UPDATE c SET SoTien = ROUND(q.Quy * c.TyLe, 0) FROM #c c JOIN #q q ON q.QuyId = c.QuyId;
    END
    ELSE
    BEGIN
        INSERT INTO #q SELECT NEWID(), l.DuAnId, l.LaiLo, l.TyLe, l.Quy, ISNULL((SELECT SUM(Diem) FROM #dd d WHERE d.DuAnId = l.DuAnId), 0) FROM #ll l;
        INSERT INTO #c SELECT q.QuyId, d.TaiKhoanId, d.Diem, CASE WHEN q.TongDiem > 0 THEN d.Diem / q.TongDiem ELSE 0 END, 0 FROM #q q JOIN #dd d ON d.DuAnId = q.DuAnId;
        UPDATE c SET SoTien = ROUND(q.Quy * c.TyLe, 0) FROM #c c JOIN #q q ON q.QuyId = c.QuyId;
    END
    /* 12/12/2026 đợt 6: công thức chia quỹ mới (ceo đã duyệt) → BE tính bằng bộ tính C# rồi gửi kết quả từng người; NULL = chia như cũ.
       Phải phủ ĐÚNG mọi dòng người × quỹ đang chia, không âm, tổng mỗi quỹ không vượt quỹ (cho lệch làm tròn ≤ 1đ/người). */
    IF @iChiaJson IS NOT NULL AND @daChot = 0
    BEGIN
        IF ISJSON(@iChiaJson) = 0 THROW 52932, N'Kết quả chia theo công thức mới không hợp lệ.', 1;
        CREATE TABLE #chia (DuAnId uniqueidentifier NULL, TaiKhoanId uniqueidentifier, TyLe decimal(9,6), SoTien decimal(18,0));
        INSERT INTO #chia SELECT DuAnId, TaiKhoanId, ISNULL(TyLe, 0), ISNULL(SoTien, 0)
        FROM OPENJSON(@iChiaJson) WITH (DuAnId uniqueidentifier, TaiKhoanId uniqueidentifier, TyLe decimal(9,6), SoTien decimal(18,0));
        IF EXISTS (SELECT 1 FROM #chia WHERE SoTien < 0 OR TyLe < 0) THROW 52932, N'Công thức chia ra số âm — không thưởng âm.', 1;
        IF (SELECT COUNT(*) FROM #chia) <> (SELECT COUNT(*) FROM #c)
           OR EXISTS (SELECT 1 FROM #c c JOIN #q q ON q.QuyId = c.QuyId WHERE NOT EXISTS (SELECT 1 FROM #chia j WHERE j.TaiKhoanId = c.TaiKhoanId AND (j.DuAnId = q.DuAnId OR (j.DuAnId IS NULL AND q.DuAnId IS NULL))))
            THROW 52932, N'Kết quả chia theo công thức mới không khớp danh sách người — tải lại rồi tính lại.', 1;
        UPDATE c SET TyLe = j.TyLe, SoTien = j.SoTien FROM #c c JOIN #q q ON q.QuyId = c.QuyId
        JOIN #chia j ON j.TaiKhoanId = c.TaiKhoanId AND (j.DuAnId = q.DuAnId OR (j.DuAnId IS NULL AND q.DuAnId IS NULL));
        IF EXISTS (SELECT 1 FROM #q q WHERE (SELECT ISNULL(SUM(c.SoTien), 0) FROM #c c WHERE c.QuyId = q.QuyId) > q.Quy + (SELECT COUNT(*) FROM #c c WHERE c.QuyId = q.QuyId))
            THROW 52932, N'Tổng chia theo công thức mới vượt quỹ thưởng.', 1;
    END
    /* 12/12/2026 đợt 4: năm đã chốt → đúng số đã chốt (HR_THUONGNAM_QUY / _CANHAN), không tính lại theo lãi lỗ / tham số hiện hành */
    IF @daChot = 1
    BEGIN
        DELETE FROM #c; DELETE FROM #q;
        INSERT INTO #q SELECT Id, DuAnId, LaiLo, CASE WHEN DuAnId IS NULL THEN NULL ELSE TyLeTrich END, SoTienQuy, TongDiem FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1;
        INSERT INTO #c SELECT c.QuyId, c.TaiKhoanId, c.DiemTichLuy, c.TyLe, c.SoTien FROM dbo.HR_THUONGNAM_CANHAN c JOIN #q q ON q.QuyId = c.QuyId;
        SET @cach = CASE WHEN EXISTS (SELECT 1 FROM #q WHERE DuAnId IS NULL) THEN 'CHUNG' ELSE 'DUAN' END;
    END
    /* 10/12/2026: truy thu cuối năm (ceo đã duyệt, HR_TRUYTHU_CUOINAM TrangThai = 2) trừ vào thưởng của chính người đó.
       Chưa chốt: xem trước số sẽ trừ = MIN(thưởng, còn phải thu). Chốt: ghi DaThu theo tháng (tháng sớm trước), dòng đã trừ khoá.
       Thưởng không đủ → «còn nợ» → khấu trừ kỳ lương sau (sp_HR_TruyThu_CuoiNam KHAUTRU). DaTruThuong = phần đã trừ vào thưởng. */
    CREATE TABLE #tt (TaiKhoanId uniqueidentifier PRIMARY KEY, Duyet decimal(18,0), DaTru decimal(18,0), ConLai decimal(18,0), Thuong decimal(18,0), TruLanNay decimal(18,0));
    INSERT INTO #tt (TaiKhoanId, Duyet, DaTru, ConLai)
    SELECT TaiKhoanId, SUM(SoTienDuyet), SUM(ISNULL(DaTruThuong, 0)), SUM(SoTienDuyet - ISNULL(DaThu, 0))
    FROM dbo.HR_TRUYTHU_CUOINAM WHERE Nam = @iNam AND TrangThai = 2 AND ISNULL(SoTienDuyet, 0) > 0 GROUP BY TaiKhoanId;
    UPDATE x SET Thuong = ISNULL((SELECT SUM(c.SoTien) FROM #c c WHERE c.TaiKhoanId = x.TaiKhoanId), 0) FROM #tt x;
    /* đợt 11 (Q1): chi thưởng dự án đã nhận trong năm = tạm ứng thưởng, trừ vào thưởng cuối năm cùng người (khoá QUY.TRU_THUONGDUAN_NAM, mặc định CO).
       Năm đã chốt: theo ảnh chụp lúc chốt. */
    CREATE TABLE #dn (TaiKhoanId uniqueidentifier PRIMARY KEY, SoTien decimal(18,0), SoDuAn int);
    IF @daChot = 1
        INSERT INTO #dn SELECT j.TaiKhoanId, j.SoTien, j.SoDuAn FROM OPENJSON(ISNULL((SELECT TOP (1) KetQuaJson FROM dbo.THUONG_CHOT WHERE Loai = 'THUONGNAM' AND Nam = @iNam AND TrangThai = 1 ORDER BY LanChot DESC), N'{}'), '$.ThuongDuAnDaNhan')
            WITH (TaiKhoanId uniqueidentifier, SoTien decimal(18,0), SoDuAn int) j WHERE j.TaiKhoanId IS NOT NULL;
    ELSE IF UPPER(ISNULL(dbo.fn_THUONG_Chuoi('QUY.TRU_THUONGDUAN_NAM', @cuoi, NULL), 'CO')) <> 'KHONG'
        INSERT INTO #dn SELECT TaiKhoanId, SoTien, SoDuAn FROM dbo.fn_THUONG_DuAnDaNhan(@iNam);
    /* bản 7: thưởng chuyên cần cả năm */
    DECLARE @cfgK nvarchar(max) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM');
    IF ISJSON(@cfgK) = 0 SET @cfgK = N'{}';
    DECLARE @ThuongCC decimal(18,0) = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.ThuongChuyenCan') AS decimal(18,0)), 0),
            @MinThangCC int = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.ChuyenCanSoThangToiThieu') AS int), 6);
    IF @MinThangCC < 1 OR @MinThangCC > 12 SET @MinThangCC = 6;
    CREATE TABLE #ccn (TaiKhoanId uniqueidentifier PRIMARY KEY, SoThang int, SoTien decimal(18,0));
    IF @daChot = 1
        INSERT INTO #ccn SELECT TaiKhoanId, MAX(SoThang), SUM(SoTien) FROM dbo.HR_THUONGNAM_CHUYENCAN WHERE Nam = @iNam AND TrangThai = 1 GROUP BY TaiKhoanId;
    ELSE IF @ThuongCC > 0
    BEGIN
        CREATE TABLE #cm (TaiKhoanId uniqueidentifier, Thang int, SoV int);
        DECLARE @m int = 1;
        WHILE @m <= 12
        BEGIN
            IF EOMONTH(DATEFROMPARTS(@iNam, @m, 1)) < CAST(GETDATE() AS date)
                INSERT INTO #cm (TaiKhoanId, Thang, SoV)
                SELECT c.TaiKhoanId, @m, ISNULL(MAX(v.SoV), 0)
                FROM dbo.HR_CONG_THANG c
                LEFT JOIN (SELECT TaiKhoanId, COUNT(*) SoV FROM dbo.fn_HR_ThieuChamCong_Ngay(@iNam, @m) WHERE Tinh = 1 AND Ma = 'V' GROUP BY TaiKhoanId) v ON v.TaiKhoanId = c.TaiKhoanId
                WHERE c.Thang = DATEFROMPARTS(@iNam, @m, 1) AND c.TaiKhoanId IS NOT NULL GROUP BY c.TaiKhoanId;
            SET @m += 1;
        END;
        DECLARE @thangCuoi int = (SELECT MAX(Thang) FROM #cm);
        INSERT INTO #ccn (TaiKhoanId, SoThang, SoTien)
        SELECT m.TaiKhoanId, COUNT(*), @ThuongCC FROM #cm m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
        WHERE ISNULL(dbo.fn_HT_LaCeoDonVi(t.UserName), 0) = 0
        GROUP BY m.TaiKhoanId HAVING COUNT(*) >= @MinThangCC AND SUM(m.SoV) = 0 AND MAX(m.Thang) = @thangCuoi;
    END
    UPDATE #tt SET TruLanNay = CASE WHEN @daChot = 1 OR ConLai <= 0 OR Thuong <= 0 THEN 0 WHEN ConLai < Thuong THEN ConLai ELSE Thuong END;
    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        DELETE FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 0;
        INSERT INTO dbo.HR_THUONGNAM_QUY (Id, Nam, DuAnId, LaiLo, TyLeTrich, SoTienQuy, TongDiem, TrangThai, NgayTinh, NguoiChot, NgayChot)
        SELECT QuyId, @iNam, DuAnId, LaiLo, ISNULL(TyLe,0), Quy, TongDiem, CASE WHEN @iChot = 1 THEN 1 ELSE 0 END, GETDATE(), CASE WHEN @iChot = 1 THEN @iUserName END, CASE WHEN @iChot = 1 THEN GETDATE() END FROM #q;
        INSERT INTO dbo.HR_THUONGNAM_CANHAN (Id, QuyId, Nam, TaiKhoanId, DiemTichLuy, TyLe, SoTien) SELECT NEWID(), QuyId, @iNam, TaiKhoanId, Diem, TyLe, SoTien FROM #c;
        DELETE FROM dbo.HR_THUONGNAM_CHUYENCAN WHERE Nam = @iNam AND TrangThai = 0;   -- bản 7
        INSERT INTO dbo.HR_THUONGNAM_CHUYENCAN (Nam, TaiKhoanId, SoThang, SoTien, TrangThai, NguoiTao)
        SELECT @iNam, TaiKhoanId, SoThang, SoTien, CASE WHEN @iChot = 1 THEN 1 ELSE 0 END, @iUserName FROM #ccn;
        IF @iChot = 1 AND EXISTS (SELECT 1 FROM #tt WHERE TruLanNay > 0)
        BEGIN
            DECLARE @lanTT uniqueidentifier = NEWID();
            SELECT r.Id, r.SoTienDuyet - ISNULL(r.DaThu, 0) ConLai,
                   SUM(r.SoTienDuyet - ISNULL(r.DaThu, 0)) OVER (PARTITION BY r.TaiKhoanId ORDER BY r.Thang ROWS UNBOUNDED PRECEDING) LuyKe, x.TruLanNay
            INTO #pb FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #tt x ON x.TaiKhoanId = r.TaiKhoanId
            WHERE r.Nam = @iNam AND r.TrangThai = 2 AND r.SoTienDuyet - ISNULL(r.DaThu, 0) > 0 AND x.TruLanNay > 0;
            UPDATE #pb SET TruLanNay = CASE WHEN TruLanNay - (LuyKe - ConLai) <= 0 THEN 0 WHEN TruLanNay - (LuyKe - ConLai) < ConLai THEN TruLanNay - (LuyKe - ConLai) ELSE ConLai END;
            INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
            SELECT r.Id, r.Nam, @lanTT, 'TRU_THUONG', (SELECT r.TrangThai, r.SoTienDuyet, r.DaThu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT r.TrangThai, r.SoTienDuyet, DaThu = ISNULL(r.DaThu, 0) + p.TruLanNay, ThuQua = 'THUONGNAM' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'Trừ vào thưởng cuối năm ' + CAST(@iNam AS varchar(4)) + N' khi chốt thưởng', @iUserName
            FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #pb p ON p.Id = r.Id WHERE p.TruLanNay > 0;
            UPDATE r SET DaThu = ISNULL(r.DaThu, 0) + p.TruLanNay, DaTruThuong = ISNULL(r.DaTruThuong, 0) + p.TruLanNay, ThuQua = 'THUONGNAM', NgayThu = GETDATE(), NguoiThu = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #pb p ON p.Id = r.Id WHERE p.TruLanNay > 0;
            UPDATE #tt SET DaTru = DaTru + TruLanNay, ConLai = ConLai - TruLanNay, TruLanNay = 0;
        END
        IF @iChot = 1   -- 12/12 đợt 4: ảnh chụp bất biến của lần chốt
        BEGIN
            DECLARE @anhJ nvarchar(max) = (SELECT 'THUONGNAM' Loai, @iNam Nam, CONVERT(varchar(10), DATEFROMPARTS(@iNam, 1, 1), 23) TuNgay,
                       CONVERT(varchar(10), @cuoi, 23) DenNgay, CONVERT(varchar(10), @cuoi, 23) NgayTinh,
                       JSON_QUERY(ISNULL((SELECT * FROM dbo.fn_THUONG_ThamSo_Bo(@cuoi, NULL) FOR JSON PATH), N'[]')) ThamSoJson,
                       JSON_QUERY(ISNULL((SELECT * FROM (SELECT * FROM dbo.fn_THUONG_CongThuc('QUY_DUAN', @cuoi, NULL) UNION ALL SELECT * FROM dbo.fn_THUONG_CongThuc('CHIA_THUONGNAM', @cuoi, NULL)) x FOR JSON PATH), N'[]')) CongThucJson,
                       JSON_QUERY((SELECT @cach CachChia, JSON_QUERY(ISNULL(@iLaiLoJson, N'[]')) LaiLo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) DauVaoJson,
                       JSON_QUERY((SELECT JSON_QUERY(ISNULL((SELECT * FROM #q FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Quy,
                                          JSON_QUERY(ISNULL((SELECT * FROM #c FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Nguoi,
                                          JSON_QUERY(ISNULL((SELECT * FROM #ccn FOR JSON PATH), N'[]')) ChuyenCan,
                                          JSON_QUERY(ISNULL((SELECT TaiKhoanId, DaTru FROM #tt FOR JSON PATH), N'[]')) TruyThu,
                                          JSON_QUERY(ISNULL((SELECT * FROM #dn FOR JSON PATH), N'[]')) ThuongDuAnDaNhan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KetQuaJson,
                       ISNULL((SELECT SUM(SoTien) FROM #c), 0) + ISNULL((SELECT SUM(SoTien) FROM #ccn), 0) TongTien
                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_THUONG_Chot_NoiBo 'GHI', @anhJ, @iUserName;
        END
        COMMIT;
    END
    -- 1) theo người · 2) theo quỹ
    -- TruyThu = đã ceo duyệt · TruThuong = đã trừ + sẽ trừ khi chốt · ThucNhan = thưởng − trừ · ConNo = truy thu chưa trừ hết
    SELECT p.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, p.DiemTichLuy, p.SoTien,
           ISNULL(x.Duyet, 0) TruyThu, ISNULL(x.DaTru, 0) + ISNULL(x.TruLanNay, 0) TruThuong,
           CASE WHEN p.SoTien - ISNULL(x.DaTru, 0) - ISNULL(x.TruLanNay, 0) - ISNULL(dn.SoTien, 0) > 0 THEN p.SoTien - ISNULL(x.DaTru, 0) - ISNULL(x.TruLanNay, 0) - ISNULL(dn.SoTien, 0) ELSE 0 END + ISNULL(cc.SoTien, 0) ThucNhan,
           ISNULL(dn.SoTien, 0) ThuongDuAnDaNhan, dn.SoDuAn SoDuAnDaNhan,   -- đợt 11
           ISNULL(x.ConLai, 0) - ISNULL(x.TruLanNay, 0) ConNo,
           ISNULL(cc.SoTien, 0) ThuongChuyenCan, cc.SoThang ThangChuyenCan   -- bản 7: ThucNhan đã gồm thưởng chuyên cần (cộng bên dưới)
    FROM (SELECT u.TaiKhoanId, ISNULL(c.Diem, 0) DiemTichLuy, ISNULL(c.SoTien, 0) SoTien
          FROM (SELECT TaiKhoanId FROM #c UNION SELECT TaiKhoanId FROM #tt UNION SELECT TaiKhoanId FROM #ccn) u
          LEFT JOIN (SELECT TaiKhoanId, SUM(Diem) Diem, SUM(SoTien) SoTien FROM #c GROUP BY TaiKhoanId) c ON c.TaiKhoanId = u.TaiKhoanId) p
    JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId LEFT JOIN #tt x ON x.TaiKhoanId = p.TaiKhoanId LEFT JOIN #ccn cc ON cc.TaiKhoanId = p.TaiKhoanId
    LEFT JOIN #dn dn ON dn.TaiKhoanId = p.TaiKhoanId
    ORDER BY p.SoTien + ISNULL(cc.SoTien, 0) DESC, p.DiemTichLuy DESC;
    SELECT q.DuAnId, d.MaDuAn, d.TenDuAn, q.LaiLo, q.TyLe TyLeTrich, q.Quy SoTienQuy, q.TongDiem, @cach CachChia
    FROM #q q LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId ORDER BY q.Quy DESC;
    -- 3) truy thu chưa ceo duyệt (cần duyệt ở Sổ lương › Truy thu trước khi chốt)
    SELECT COUNT(*) SoDongCho, ISNULL(SUM(ISNULL(SoTienDuyet, SoTienGoiY)), 0) TienCho
    FROM dbo.HR_TRUYTHU_CUOINAM WHERE Nam = @iNam AND TrangThai IN (0, 1);
END

GO

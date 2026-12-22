-- Bản gốc trước sửa tạm ứng bỏ tiền công (12/12/2026) — chạy lại để phục hồi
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

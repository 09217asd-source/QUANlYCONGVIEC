/* 03/12/2026 — SỬA LỖI «An INSERT EXEC statement cannot be nested» khiến P&L dự án (sp_DUAN_LaiLo_GetList) lỗi khi tháng chưa chốt snapshot.
   sp_DUAN_PhanBoChiPhiNhanSu_Tinh bên trong đã INSERT…EXEC sp_BANGLUONGCHINHLY_GetListPaging nên không gọi lồng bằng INSERT…EXEC được.
   Cách sửa: nếu nơi gọi đã tạo #pb (đúng cột kết quả) thì Tinh GHI THẲNG vào #pb, không thì trả kết quả như cũ (BE gọi trực tiếp không đổi).
   sp_DUAN_LaiLo_GetList gọi EXEC thẳng (bỏ INSERT #pb EXEC). Chạy y hệt PROD + DEV. Sao lưu: _saoluu_fix_lailo_insertexec_truoc_03-12.sql */
/* 01/12/2026 — RÀ SOÁT LIÊN KẾT DỰ ÁN ĐỂ THỐNG KÊ CHI PHÍ NHÂN SỰ (sp_DUAN_PhanBoChiPhiNhanSu_Tinh → P&L dự án).
   Sửa theo lương tự tính 01/12:
   1) Nhân viên: chi phí lương = TongThuNhap − PhuCapKhac (Tạm ứng dự án N là hoàn ứng chi phí dự án, KHÔNG phải lương).
   2) Khoán/CTV/thời vụ: chi phí = ThanhTien + NgayNghiTangThem (trước tạm ứng; trước đây lấy Thực lãnh sau tạm ứng → thiếu).
   3) Chỉnh lý: chi phí gắn THẲNG dự án theo bảng lương chỉnh lý từng dự án (chấm công chỉnh lý có DuAnId), Nguồn CHINHLY;
      phần còn lại mới chia theo giờ công QLCV, dư → BENCH.
   Giống nhau PROD + DEV. */
/* ---------- 7. TINH PHAN BO LUONG -> CHI PHI DU AN (1 thang) ----------
   @iGhi=0: chi tra ket qua ; @iGhi=1: ghi de snapshot thang (tru khi thang da khoa)
   @iTyLeBHCongTy: BH doanh nghiep dong tren luong dong BH (17.5+3+1 = 21.5%; them 2% KPCD neu co) */
CREATE OR ALTER PROCEDURE sp_DUAN_PhanBoChiPhiNhanSu_Tinh
    @iNam INT, @iThang INT,
    @iGhi BIT = 0,
    @iTyLeBHCongTy FLOAT = 0.215,
    @iGioMoiNgay FLOAT = 8,
    @iNguoiThucHien VARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam,@iThang,1);
    DECLARE @d2 DATE = EOMONTH(@d1);

    /* 7.1 chi phi nhan su thang */
    CREATE TABLE #cp(NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ChiPhiLuong DECIMAL(18,0), ChiPhiBH DECIMAL(18,0),
                     GioChuan FLOAT, Nguon VARCHAR(20));
    INSERT #cp
    -- [01/12] chi phí lương = tổng thu nhập − Tạm ứng dự án (N = PhuCapKhac: hoàn ứng chi phí dự án, không phải lương)
    SELECT b.NhanSuId, MAX(ISNULL(b.TongThuNhap,0) - ISNULL(b.PhuCapKhac,0)),
           -- luong dong BH = BH NLD / 10.5%  -> BH cong ty = luong dong BH x ty le
           MAX(ROUND(ISNULL(b.TongBaoHiemNlD,0)/0.105*@iTyLeBHCongTy,0)),
           MAX(NULLIF(b.SoNgayCongChuan,0))*@iGioMoiNgay, 'BANGLUONG'
    FROM HR_BANGLUONG_THANG b
    CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, @d2) LTb          -- [01/12] chỉ nhóm chính thức; nhóm khoán lấy từ lương khoán (một nguồn)
    WHERE b.IsDeleted=0 AND b.Nam=@iNam AND b.Thang=@iThang AND ISNULL(b.TongThuNhap,0) - ISNULL(b.PhuCapKhac,0)>0
      AND ISNULL(LTb.LoaiNhanVienId, 1) NOT IN (3, 8, 9)
    GROUP BY b.NhanSuId;

    INSERT #cp
    -- [01/12] khoán/CTV/thời vụ: tiền công trước tạm ứng = mức khoán (ThanhTien) ± ngày nghỉ/tăng thêm
    SELECT k.NhanSuId, SUM(ISNULL(k.ThanhTien,0) + ISNULL(k.NgayNghiTangThem,0)), 0,
           MAX(NULLIF(k.SoNgayLamViecQuyDinh,0))*@iGioMoiNgay, 'KHOAN'
    FROM HR_LUONGKHOAN_THANG k
    WHERE k.IsDeleted=0 AND k.Nam=@iNam AND k.Thang=@iThang
      AND NOT EXISTS(SELECT 1 FROM #cp c WHERE c.NhanSuId=k.NhanSuId)
    GROUP BY k.NhanSuId
    HAVING SUM(ISNULL(k.ThanhTien,0) + ISNULL(k.NgayNghiTangThem,0))>0;

    /* [01/12] 7.1b chi phí GẮN THẲNG DỰ ÁN: bảng lương chỉnh lý (chấm công chỉnh lý có DuAnId) — công thức sp_BANGLUONGCHINHLY_GetListPaging */
    CREATE TABLE #cl1 (NhanSuId UNIQUEIDENTIFIER, MaNhanSu NVARCHAR(100), HoTen NVARCHAR(300), NoiLamViecId UNIQUEIDENTIFIER, MaNoiLamViec NVARCHAR(100),
                       TongGioCongThuong NVARCHAR(100), TongGioCongOT NVARCHAR(100), TongGioCong NVARCHAR(100), DonGiaTrungBinh NVARCHAR(100),
                       ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100));
    CREATE TABLE #tt (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
    DECLARE @da UNIQUEIDENTIFIER, @tr BIGINT;
    DECLARE cDA CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM CHAMCONGNHANSUCHINHLY WHERE ISNULL(IsDeleted,0)=0 AND DuAnId IS NOT NULL AND NgayChamCong >= @d1 AND NgayChamCong < DATEADD(DAY,1,@d2);
    OPEN cDA; FETCH NEXT FROM cDA INTO @da;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #cl1;
        INSERT #cl1 EXEC sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId=@da, @iNoiLamViecId=NULL, @iThang=@d1, @iPageIndex=0, @iRowsPerPage=100000, @oTotalRow=@tr OUTPUT;
        INSERT #tt SELECT NhanSuId, @da, ROUND(SUM(ISNULL(ThanhTien,0)),0), 'CHINHLY' FROM #cl1 GROUP BY NhanSuId HAVING SUM(ISNULL(ThanhTien,0)) > 0;
        FETCH NEXT FROM cDA INTO @da;
    END
    CLOSE cDA; DEALLOCATE cDA;
    -- [01/12] tiền công khoán / thời vụ đã GẮN DỰ ÁN (HR_CHIPHI_DUAN_NHANSU, Khoan TIENCONG) — ganduan_khoan_luong_01-12.sql
    IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU') IS NOT NULL
        INSERT #tt SELECT g.NhanSuId, g.DuAnId, ROUND(SUM(g.SoTien),0), 'KHOAN_DUAN'
        FROM dbo.HR_CHIPHI_DUAN_NHANSU g
        WHERE g.IsDeleted = 0 AND g.Khoan = 'TIENCONG' AND g.Nam = @iNam AND g.Thang = @iThang
          AND NOT EXISTS (SELECT 1 FROM #tt x WHERE x.NhanSuId = g.NhanSuId AND x.Nguon = 'CHINHLY')
        GROUP BY g.NhanSuId, g.DuAnId;
    -- chỉ người có chi phí trong tháng (khoán theo dự án); nhân viên chính thức làm chỉnh lý đã có lương ở bảng lương → vẫn chia theo giờ
    DELETE t FROM #tt t WHERE NOT EXISTS (SELECT 1 FROM #cp c WHERE c.NhanSuId = t.NhanSuId AND c.Nguon = 'KHOAN');

    -- gio chuan mac dinh: so ngay T2-T6 trong thang x gio/ngay
    -- 1900-01-01 la thu Hai -> %7 < 5 la T2..T6 (khong phu thuoc @@DATEFIRST)
    DECLARE @NgayLV INT = (SELECT COUNT(*) FROM (SELECT TOP (DAY(@d2)) DATEADD(DAY,ROW_NUMBER() OVER(ORDER BY (SELECT 1))-1,@d1) d
                           FROM sys.all_objects) x WHERE DATEDIFF(DAY,'19000101',d) % 7 < 5);
    UPDATE #cp SET GioChuan = @NgayLV*@iGioMoiNgay WHERE GioChuan IS NULL;

    /* 7.2 gio cong */
    -- [01/12] giờ công = ĐÚNG truy vấn trang «Thống kê số giờ công» (giocong_thongke_phanbo_01-12.sql)
    SELECT * INTO #g FROM dbo.fn_DUAN_GioCong_ThongKe(@d1,@d2);
    ALTER TABLE #g ALTER COLUMN DuAnId UNIQUEIDENTIFIER NULL;
    ALTER TABLE #g ALTER COLUMN SoGio FLOAT NULL;
    -- [01/12] giờ công đã SỬA trên trang thống kê (HR_GIOCONG_DIEUCHINH, có lịch sử): co giãn giờ người × dự án theo tổng giờ mới
    IF OBJECT_ID('dbo.HR_GIOCONG_DIEUCHINH') IS NOT NULL
    BEGIN
        SELECT TaiKhoanId, SUM(GiaTriMoi - ISNULL(GiaTriGoc, 0)) AS Them INTO #gdc FROM dbo.HR_GIOCONG_DIEUCHINH
        WHERE Nam = @iNam AND Thang = @iThang AND IsHieuLuc = 1 AND Loai = 'SUA' AND TaiKhoanId IS NOT NULL
          AND Cot IN ('SoGioCong', 'SoGioOT', 'SoGioCongOTWeekend')
        GROUP BY TaiKhoanId;
        SELECT TaiKhoanId, SUM(SoGio) AS Tong INTO #gt FROM #g GROUP BY TaiKhoanId;
        UPDATE g SET SoGio = g.SoGio * (t.Tong + d.Them) / t.Tong
        FROM #g g JOIN #gt t ON t.TaiKhoanId = g.TaiKhoanId JOIN #gdc d ON d.TaiKhoanId = g.TaiKhoanId
        WHERE t.Tong > 0 AND t.Tong + d.Them >= 0;
        INSERT #g (NhanSuId, TaiKhoanId, DuAnId, SoGio)
        SELECT (SELECT TOP 1 x.NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() x WHERE x.TaiKhoanId = d.TaiKhoanId), d.TaiKhoanId, NULL, d.Them
        FROM #gdc d WHERE d.Them > 0 AND NOT EXISTS (SELECT 1 FROM #gt t WHERE t.TaiKhoanId = d.TaiKhoanId AND t.Tong > 0);
    END

    /* 7.3 tong hop theo nguoi */
    SELECT p.NhanSuId, p.TaiKhoanId,
           ISNULL(c.ChiPhiLuong,0) ChiPhiLuong, ISNULL(c.ChiPhiBH,0) ChiPhiBH,
           ISNULL(c.ChiPhiLuong,0)+ISNULL(c.ChiPhiBH,0) TongChiPhi,
           COALESCE(c.GioChuan, @NgayLV*@iGioMoiNgay) GioChuan,
           ISNULL(p.TongGio,0) TongGio, ISNULL(c.Nguon,'KHONG_CO') Nguon
    INTO #ng
    FROM (SELECT COALESCE(g.NhanSuId,c.NhanSuId) NhanSuId, MAX(g.TaiKhoanId) TaiKhoanId, SUM(ISNULL(g.SoGio,0)) TongGio
          FROM #g g FULL JOIN #cp c ON c.NhanSuId=g.NhanSuId
          GROUP BY COALESCE(g.NhanSuId,c.NhanSuId), CASE WHEN COALESCE(g.NhanSuId,c.NhanSuId) IS NULL THEN g.TaiKhoanId END) p
    LEFT JOIN #cp c ON c.NhanSuId=p.NhanSuId;

    UPDATE n SET TaiKhoanId = (SELECT TOP 1 TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.NhanSuId)
    FROM #ng n WHERE n.TaiKhoanId IS NULL AND n.NhanSuId IS NOT NULL;

    /* [01/12] 7.3b phần đã gắn thẳng dự án → chỉ chia theo giờ phần còn lại */
    SELECT n.*, ISNULL((SELECT SUM(t.ChiPhi) FROM #tt t WHERE t.NhanSuId = n.NhanSuId), 0) AS GanThang INTO #ng2 FROM #ng n;
    UPDATE #ng2 SET GanThang = TongChiPhi WHERE GanThang > TongChiPhi;

    /* 7.4 phan bo */
    SELECT n.NhanSuId, n.TaiKhoanId, g.DuAnId,
           CASE WHEN g.DuAnId IS NULL THEN 'NOIBO' ELSE 'DUAN' END Loai,
           g.SoGio, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)) DonGiaGio,
           CAST(ROUND(g.SoGio * (n.TongChiPhi - n.GanThang) / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0),0) AS DECIMAL(18,0)) ChiPhiPhanBo,
           n.Nguon
    INTO #kq
    FROM #ng2 n
    JOIN #g g ON (g.NhanSuId=n.NhanSuId) OR (n.NhanSuId IS NULL AND g.NhanSuId IS NULL AND g.TaiKhoanId=n.TaiKhoanId);

    ALTER TABLE #kq ALTER COLUMN DuAnId UNIQUEIDENTIFIER NULL;   -- [01/12] BENCH / tạm ứng chưa gắn không có dự án
    ALTER TABLE #kq ALTER COLUMN TaiKhoanId UNIQUEIDENTIFIER NULL;
    UPDATE #kq SET ChiPhiPhanBo=0 WHERE ChiPhiPhanBo IS NULL;

    -- [01/12] chi phí chỉnh lý gắn thẳng dự án (Nguồn CHINHLY)
    INSERT #kq
    SELECT n.NhanSuId, n.TaiKhoanId, t.DuAnId, 'DUAN', 0, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi, NULL, t.ChiPhi, t.Nguon
    FROM #tt t JOIN #ng2 n ON n.NhanSuId = t.NhanSuId;

    -- phan con lai = BENCH (nguoi co luong nhung khong du gio)
    INSERT #kq
    SELECT n.NhanSuId, n.TaiKhoanId, NULL, 'BENCH',
           CASE WHEN n.GioChuan>n.TongGio THEN n.GioChuan-n.TongGio ELSE 0 END,
           n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi/NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)),
           n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #kq k WHERE k.NhanSuId=n.NhanSuId),0),
           n.Nguon
    FROM #ng n
    WHERE n.NhanSuId IS NOT NULL AND n.TongChiPhi>0
      AND n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #kq k WHERE k.NhanSuId=n.NhanSuId),0) <> 0;

    /* [01/12] 7.5 TẠM ỨNG DỰ ÁN (N = PhuCapKhac): chi phí dự án, không phải lương — nguồn 'TAMUNG_DA'
       đã gắn dự án (HR_CHIPHI_DUAN_NHANSU) → dự án đó; phần chưa gắn → chia theo giờ công của người trên các dự án; không giờ → BENCH */
    CREATE TABLE #ta (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, N DECIMAL(18,0), DaGan DECIMAL(18,0));
    INSERT #ta SELECT b.NhanSuId, MAX(ISNULL(b.PhuCapKhac,0)), 0 FROM HR_BANGLUONG_THANG b
    WHERE b.IsDeleted=0 AND b.Nam=@iNam AND b.Thang=@iThang AND ISNULL(b.PhuCapKhac,0)<>0 GROUP BY b.NhanSuId;
    IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU') IS NOT NULL
    BEGIN
        INSERT #kq
        SELECT g.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = g.NhanSuId), g.DuAnId, 'DUAN', 0, 0, 0, 0, 0, t.N, NULL, ROUND(SUM(g.SoTien),0), 'TAMUNG_DA'
        FROM dbo.HR_CHIPHI_DUAN_NHANSU g JOIN #ta t ON t.NhanSuId = g.NhanSuId
        WHERE g.IsDeleted = 0 AND g.Khoan = 'TAMUNG_DA' AND g.Nam = @iNam AND g.Thang = @iThang
        GROUP BY g.NhanSuId, g.DuAnId, t.N;
        UPDATE t SET DaGan = ISNULL((SELECT SUM(g.SoTien) FROM dbo.HR_CHIPHI_DUAN_NHANSU g WHERE g.IsDeleted = 0 AND g.Khoan = 'TAMUNG_DA'
                                     AND g.Nam = @iNam AND g.Thang = @iThang AND g.NhanSuId = t.NhanSuId), 0) FROM #ta t;
    END
    SELECT g.NhanSuId, g.DuAnId, SUM(g.SoGio) SoGio INTO #tg FROM #g g WHERE g.DuAnId IS NOT NULL AND g.NhanSuId IN (SELECT NhanSuId FROM #ta) GROUP BY g.NhanSuId, g.DuAnId;
    INSERT #kq
    SELECT t.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = t.NhanSuId), h.DuAnId, 'DUAN', h.SoGio, 0, 0, 0, 0, t.N, NULL,
           ROUND((t.N - t.DaGan) * h.SoGio / NULLIF((SELECT SUM(x.SoGio) FROM #tg x WHERE x.NhanSuId = t.NhanSuId), 0), 0), 'TAMUNG_DA'
    FROM #ta t JOIN #tg h ON h.NhanSuId = t.NhanSuId
    WHERE t.N - t.DaGan <> 0;
    INSERT #kq
    SELECT t.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = t.NhanSuId), NULL, 'BENCH', 0, 0, 0, 0, 0, t.N, NULL, t.N - t.DaGan, 'TAMUNG_DA'
    FROM #ta t WHERE t.N - t.DaGan <> 0 AND NOT EXISTS (SELECT 1 FROM #tg h WHERE h.NhanSuId = t.NhanSuId);

    IF @iGhi=1
    BEGIN
        IF EXISTS(SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@iNam AND Thang=@iThang AND IsDeleted=0 AND IsKhoa=1)
        BEGIN
            RAISERROR(N'Thang %d/%d da khoa phan bo, khong ghi de.',16,1,@iThang,@iNam); RETURN;
        END
        BEGIN TRAN;
        DELETE FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam=@iNam AND Thang=@iThang;
        INSERT DUAN_PHANBO_CHIPHINHANSU(Nam,Thang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,TongGioThang,GioChuan,
               ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi,NguoiTao)
        SELECT @iNam,@iThang,NhanSuId,TaiKhoanId,DuAnId,Loai,SoGio,TongGio,GioChuan,
               ChiPhiLuong,ChiPhiBH,TongChiPhi,DonGiaGio,ChiPhiPhanBo,Nguon,ISNULL(@iNguoiThucHien,'system-phanbo')
        FROM #kq;
        COMMIT;
    END

    -- 03/12/2026: nơi gọi đã tạo #pb → ghi thẳng (tránh INSERT…EXEC lồng nhau); không có #pb → trả kết quả như cũ
    IF OBJECT_ID('tempdb..#pb') IS NOT NULL
        INSERT #pb (Nam,Thang,NhanSuId,TaiKhoanId,HoTen,DuAnId,MaDuAn,TenDuAn,Loai,SoGio,TongGioThang,GioChuan,ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi)
        SELECT @iNam, @iThang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
               k.SoGio, k.TongGio, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH, k.TongChiPhi, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon
        FROM #kq k
        LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
        OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                     LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                     LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m;
    ELSE
    SELECT @iNam Nam, @iThang Thang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
           k.SoGio, k.TongGio TongGioThang, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH ChiPhiBHCongTy,
           k.TongChiPhi TongChiPhiThang, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon NguonChiPhi
    FROM #kq k
    LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
    OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                 LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                 LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m
    ORDER BY m.HoTen, k.Loai, da.MaDuAn;
END
GO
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
    SELECT d.DuAnId, SUM(ISNULL(d.SoTien,0)*COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe,h.MaTienTe), COALESCE(d.NgayNghiemThu,d.NgayThucTe)),1)) DoanhThuNghiemThu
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

    /* chi phi khac thuc chi */
    SELECT DuAnId, SUM(SoTien) ChiPhiKhac INTO #ck FROM (
        SELECT DuAnId, ISNULL(SoTien,0) SoTien FROM DUAN_CHIPHI_TUCHI WHERE IsDeleted=0 AND NgayChi BETWEEN @d1 AND DATEADD(DAY,1,@d2)
        UNION ALL
        SELECT DuAnId, ISNULL(TongTien,0) FROM TAICHINH_QUANLYCHI WHERE IsDeleted=0 AND COALESCE(NgayChungTu,NgayThu,NgayTao) BETWEEN @d1 AND DATEADD(DAY,1,@d2)
    ) x GROUP BY DuAnId;

    /* cong tac phi (phase 12, 30/11/2026): tam ung da chi gan du an (tru tam ung luong);
       da quyet toan (thanh toan tam ung da duyet) -> so de nghi thuc te, chua quyet toan -> so da tam ung */
    SELECT u.DuAnId, SUM(CASE WHEN qt.SoQT IS NOT NULL THEN qt.SoQT ELSE ISNULL(u.SoTienTamUng,0) END) ChiPhiCongTac
    INTO #ct
    FROM DM_QUANLYTAMUNG u
    OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi,0)) SoQT FROM DM_QUANLYTHANHTOANTAMUNG t
                 WHERE t.TamUngId=u.Id AND ISNULL(t.isDeleted,0)=0 AND t.IsDuyet=1) qt
    WHERE ISNULL(u.isDeleted,0)=0 AND u.IsDuyet=1 AND u.TrangThaiChiId=1 AND ISNULL(u.IsTamUngLuong,0)=0 AND u.DuAnId IS NOT NULL
      AND COALESCE(u.NgayTamUng,u.NgayTao) BETWEEN @d1 AND DATEADD(DAY,1,@d2)
    GROUP BY u.DuAnId;

    SELECT DuAnId, SUM(SoGio) SoGio, SUM(ChiPhiPhanBo) ChiPhiLuong, COUNT(DISTINCT COALESCE(NhanSuId,TaiKhoanId)) SoNhanSu
    INTO #lb FROM #pb WHERE Loai='DUAN' GROUP BY DuAnId;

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
                THEN ROUND(100.0*(dt.DoanhThuNghiemThu-(ISNULL(lb.ChiPhiLuong,0)+ISNULL(dk.ChiPhiDinhKy,0)+ISNULL(ck.ChiPhiKhac,0)+ISNULL(ct.ChiPhiCongTac,0)))/dt.DoanhThuNghiemThu,1) END BienLoiNhuan
    FROM #da da
    LEFT JOIN #lb lb ON lb.DuAnId=da.Id
    LEFT JOIN #dt dt ON dt.DuAnId=da.Id
    LEFT JOIN #thu th ON th.DuAnId=da.Id
    LEFT JOIN #dk dk ON dk.DuAnId=da.Id
    LEFT JOIN #ck ck ON ck.DuAnId=da.Id
    LEFT JOIN #ct ct ON ct.DuAnId=da.Id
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

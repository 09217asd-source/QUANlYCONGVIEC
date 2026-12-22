/* phanbo_bo_khoan_thoivu_05-12.sql — chống P&L tính trùng lương khoán thời vụ
   Lỗi: dòng HR_LUONGKHOAN_THANG đã chi trả thời vụ cho dự án (HR_THOIVU_CHITRA.KhoanId, có DuAnId) vừa nằm trong
        fn_DUAN_ChiPhiThucTe (TUCHI/THOIVU) vừa được sp_DUAN_PhanBoChiPhiNhanSu_Tinh phân bổ vào dự án → T7/2026 trùng 144.125.000đ
        (26.cly.thongnhat 100tr, 26.clynhontrach 20tr, 26.clshlonghai 24,125tr).
   Sửa: bỏ các dòng khoán đó khỏi chi phí nhân sự tháng (#cp). Đo trên PROD (chỉ đọc, thủ tục tạm): T7 DUAN −144.125.000;
        BENCH giảm T5 −90tr, T6 −90tr, T7 −467,4tr, T9 −40tr, T10 −30,84tr (chuyển gộp/thời vụ không còn treo BENCH);
        T12 SVH_DT_GD02 CHINHLY −230.000 (trước đó bù bằng BENCH âm −180.000); các tháng khác không đổi.
   Không đổi bảng lương, khoán, chi trả, số đã chi — chỉ cách P&L phân bổ.
   ĐÃ CHẠY: DEV 05/12/2026; PROD 05/12/2026 (chủ dự án duyệt «Chạy PROD»). md5 DEV = PROD = 3dceb90d2a. Phục hồi: _saoluu_phanbo_truoc_05-12.sql
*/
GO

-- sp_DUAN_PhanBoChiPhiNhanSu_Tinh: không tách chuyển gộp (05/12); bỏ dòng khoán đã chi trả thời vụ theo dự án (05/12, chống trùng P&L)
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
      -- [05/12] dòng khoán đã CHI TRẢ THỜI VỤ cho dự án (HR_THOIVU_CHITRA.KhoanId, có DuAnId) → chi phí dự án đã nằm ở
      -- fn_DUAN_ChiPhiThucTe (TUCHI/THOIVU); không phân bổ lại theo giờ, tránh P&L tính trùng (T7/2026 trùng 144,1tr)
      AND NOT EXISTS(SELECT 1 FROM dbo.HR_THOIVU_CHITRA tv WHERE tv.KhoanId = k.Id AND tv.IsDeleted = 0 AND tv.DuAnId IS NOT NULL)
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

/* doiten_bangtam_phanbo_tinh_06-12.sql — SỬA LỖI 213 còn lại trên PROD sau sua_insertexec_bangluongcl_17cot_06-12.sql (06/12/2026)
   Nguyên nhân: sp_DUAN_KHCP_TheoDoi tạo #cp (cấu trúc khác) rồi gọi sp_DUAN_PhanBoChiPhiNhanSu_Tinh; Tinh cũng tạo #cp / #kq / #tt
   trùng tên bảng tạm của bên gọi → SQL Server có thể gắn nhầm bảng của bên gọi khi biên dịch lại → «Column name or number…»
   (DEV chạy được chỉ nhờ kế hoạch thực thi). Sửa: đổi tên 3 bảng tạm RIÊNG của Tinh thành #pbt_cp / #pbt_kq / #pbt_tt.
   Logic, tham số, kết quả GIỮ NGUYÊN; #pb (dùng chung có chủ ý với bên gọi) không đổi.
   Phục hồi: chạy lại sua_insertexec_bangluongcl_17cot_06-12.sql (bản trước tệp này).
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án «Chạy PROD»); md5 DEV = PROD 98B8E3EFDBAC1851926E132AE2D98392;
   kết quả Tinh T10/T11 (@iGhi=0) trước = sau trên cả DEV và PROD; KHCP mức xem lương PROD chạy lại được (172 dự án).
*/
/* sua_insertexec_bangluongcl_17cot_06-12.sql — SỬA LỖI 213 sau khi sp_BANGLUONGCHINHLY_GetListPaging thêm 4 cột (06/12/2026)
   Lỗi: bangluongcl_thangchot_soluu_06-12.sql (DEV 10:21, PROD 10:34 ngày 06/12) thêm ThanhTienTinhLai, DaChot, LechTinhLai, LyDoChot
        vào CUỐI kết quả sp_BANGLUONGCHINHLY_GetListPaging (13 → 17 cột). Hai SP gọi «INSERT #bảng(13 cột) EXEC …» nên lỗi
        213 «Column name or number of supplied values does not match table definition»:
          · sp_DUAN_PhanBoChiPhiNhanSu_Tinh (#cl1) → kéo theo sp_DUAN_LaiLo_GetList, sp_DUAN_KHCP_TheoDoi (mức xem lương),
            sp_DUAN_DieuHanhTaiChinh, sp_TC_VanHanh_TinhThang, sp_HR_ChiPhiNhanCong_Thang — P&L / Chi phí dự án / Bento / Dashboard tài chính
            với người xem lương; phân bổ chi phí nhân sự (@iGhi=1) cũng lỗi.
          · sp_HR_LuongKhoan_TuChinhLy (#CL) → CalculateAll (nút Tính lương + job đêm) bước nối bảng lương chỉnh lý vào lương khoán.
        Lỗi thì THROW → không ghi gì, số liệu đã lưu KHÔNG bị sai; chỉ không tính / không xem được.
   Sửa: chỉ thêm 4 cột vào 2 bảng tạm (đúng thứ tự cuối). Logic giữ nguyên; ThanhTien nay là số đã lưu với tháng đã chốt
        (đúng ý quyết định 06/12 «tháng chốt dùng số lưu»).
   md5 TRƯỚC (DEV = PROD): sp_DUAN_PhanBoChiPhiNhanSu_Tinh 81D676E6361BAC81F21528B4B3EC080F · sp_HR_LuongKhoan_TuChinhLy 0BF4AD11B47C56D04A0EEECE63604283
   Sao lưu bản trước: _saoluu_sua_insertexec_bangluongcl_truoc_06-12.sql (chạy tệp đó để phục hồi).
   Sinh từ OBJECT_DEFINITION DEV 06/12, CREATE OR ALTER, chạy lại được.
   Đã chạy: DEV 06/12/2026 · PROD: CHƯA — CẦN CHẠY SỚM khi chủ dự án nói «chạy PROD» (đang lỗi trên PROD từ 10:34 06/12).
*/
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
    CREATE TABLE #pbt_cp(NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ChiPhiLuong DECIMAL(18,0), ChiPhiBH DECIMAL(18,0),
                     GioChuan FLOAT, Nguon VARCHAR(20));
    INSERT #pbt_cp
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

    INSERT #pbt_cp
    -- [01/12] khoán/CTV/thời vụ: tiền công trước tạm ứng = mức khoán (ThanhTien) ± ngày nghỉ/tăng thêm
    SELECT k.NhanSuId, SUM(ISNULL(k.ThanhTien,0) + ISNULL(k.NgayNghiTangThem,0)), 0,
           MAX(NULLIF(k.SoNgayLamViecQuyDinh,0))*@iGioMoiNgay, 'KHOAN'
    FROM HR_LUONGKHOAN_THANG k
    WHERE k.IsDeleted=0 AND k.Nam=@iNam AND k.Thang=@iThang
      AND NOT EXISTS(SELECT 1 FROM #pbt_cp c WHERE c.NhanSuId=k.NhanSuId)
      -- [05/12] dòng khoán đã CHI TRẢ THỜI VỤ cho dự án (HR_THOIVU_CHITRA.KhoanId, có DuAnId) → chi phí dự án đã nằm ở
      -- fn_DUAN_ChiPhiThucTe (TUCHI/THOIVU); không phân bổ lại theo giờ, tránh P&L tính trùng (T7/2026 trùng 144,1tr)
      AND NOT EXISTS(SELECT 1 FROM dbo.HR_THOIVU_CHITRA tv WHERE tv.KhoanId = k.Id AND tv.IsDeleted = 0 AND tv.DuAnId IS NOT NULL)
    GROUP BY k.NhanSuId
    HAVING SUM(ISNULL(k.ThanhTien,0) + ISNULL(k.NgayNghiTangThem,0))>0;

    /* [01/12] 7.1b chi phí GẮN THẲNG DỰ ÁN: bảng lương chỉnh lý (chấm công chỉnh lý có DuAnId) — công thức sp_BANGLUONGCHINHLY_GetListPaging */
    CREATE TABLE #cl1 (NhanSuId UNIQUEIDENTIFIER, MaNhanSu NVARCHAR(100), HoTen NVARCHAR(300), NoiLamViecId UNIQUEIDENTIFIER, MaNoiLamViec NVARCHAR(100),
                       TongGioCongThuong NVARCHAR(100), TongGioCongOT NVARCHAR(100), TongGioCong NVARCHAR(100), DonGiaTrungBinh NVARCHAR(100),
                       ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100), ThanhTienTinhLai FLOAT, DaChot BIT, LechTinhLai BIT, LyDoChot NVARCHAR(MAX));
    CREATE TABLE #pbt_tt (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
    DECLARE @da UNIQUEIDENTIFIER, @tr BIGINT;
    DECLARE cDA CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM CHAMCONGNHANSUCHINHLY WHERE ISNULL(IsDeleted,0)=0 AND DuAnId IS NOT NULL AND NgayChamCong >= @d1 AND NgayChamCong < DATEADD(DAY,1,@d2);
    OPEN cDA; FETCH NEXT FROM cDA INTO @da;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #cl1;
        INSERT #cl1 EXEC sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId=@da, @iNoiLamViecId=NULL, @iThang=@d1, @iPageIndex=0, @iRowsPerPage=100000, @oTotalRow=@tr OUTPUT;
        INSERT #pbt_tt SELECT NhanSuId, @da, ROUND(SUM(ISNULL(ThanhTien,0)),0), 'CHINHLY' FROM #cl1 GROUP BY NhanSuId HAVING SUM(ISNULL(ThanhTien,0)) > 0;
        FETCH NEXT FROM cDA INTO @da;
    END
    CLOSE cDA; DEALLOCATE cDA;
    -- [01/12] tiền công khoán / thời vụ đã GẮN DỰ ÁN (HR_CHIPHI_DUAN_NHANSU, Khoan TIENCONG) — ganduan_khoan_luong_01-12.sql
    IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU') IS NOT NULL
        INSERT #pbt_tt SELECT g.NhanSuId, g.DuAnId, ROUND(SUM(g.SoTien),0), 'KHOAN_DUAN'
        FROM dbo.HR_CHIPHI_DUAN_NHANSU g
        WHERE g.IsDeleted = 0 AND g.Khoan = 'TIENCONG' AND g.Nam = @iNam AND g.Thang = @iThang
          AND NOT EXISTS (SELECT 1 FROM #pbt_tt x WHERE x.NhanSuId = g.NhanSuId AND x.Nguon = 'CHINHLY')
        GROUP BY g.NhanSuId, g.DuAnId;
    -- chỉ người có chi phí trong tháng (khoán theo dự án); nhân viên chính thức làm chỉnh lý đã có lương ở bảng lương → vẫn chia theo giờ
    DELETE t FROM #pbt_tt t WHERE NOT EXISTS (SELECT 1 FROM #pbt_cp c WHERE c.NhanSuId = t.NhanSuId AND c.Nguon = 'KHOAN');

    -- gio chuan mac dinh: so ngay T2-T6 trong thang x gio/ngay
    -- 1900-01-01 la thu Hai -> %7 < 5 la T2..T6 (khong phu thuoc @@DATEFIRST)
    DECLARE @NgayLV INT = (SELECT COUNT(*) FROM (SELECT TOP (DAY(@d2)) DATEADD(DAY,ROW_NUMBER() OVER(ORDER BY (SELECT 1))-1,@d1) d
                           FROM sys.all_objects) x WHERE DATEDIFF(DAY,'19000101',d) % 7 < 5);
    UPDATE #pbt_cp SET GioChuan = @NgayLV*@iGioMoiNgay WHERE GioChuan IS NULL;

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
          FROM #g g FULL JOIN #pbt_cp c ON c.NhanSuId=g.NhanSuId
          GROUP BY COALESCE(g.NhanSuId,c.NhanSuId), CASE WHEN COALESCE(g.NhanSuId,c.NhanSuId) IS NULL THEN g.TaiKhoanId END) p
    LEFT JOIN #pbt_cp c ON c.NhanSuId=p.NhanSuId;

    UPDATE n SET TaiKhoanId = (SELECT TOP 1 TaiKhoanId FROM fn_DUAN_TaiKhoanNhanSu() m WHERE m.NhanSuId=n.NhanSuId)
    FROM #ng n WHERE n.TaiKhoanId IS NULL AND n.NhanSuId IS NOT NULL;

    /* [01/12] 7.3b phần đã gắn thẳng dự án → chỉ chia theo giờ phần còn lại */
    SELECT n.*, ISNULL((SELECT SUM(t.ChiPhi) FROM #pbt_tt t WHERE t.NhanSuId = n.NhanSuId), 0) AS GanThang INTO #ng2 FROM #ng n;
    UPDATE #ng2 SET GanThang = TongChiPhi WHERE GanThang > TongChiPhi;

    /* 7.4 phan bo */
    SELECT n.NhanSuId, n.TaiKhoanId, g.DuAnId,
           CASE WHEN g.DuAnId IS NULL THEN 'NOIBO' ELSE 'DUAN' END Loai,
           g.SoGio, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)) DonGiaGio,
           CAST(ROUND(g.SoGio * (n.TongChiPhi - n.GanThang) / NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0),0) AS DECIMAL(18,0)) ChiPhiPhanBo,
           n.Nguon
    INTO #pbt_kq
    FROM #ng2 n
    JOIN #g g ON (g.NhanSuId=n.NhanSuId) OR (n.NhanSuId IS NULL AND g.NhanSuId IS NULL AND g.TaiKhoanId=n.TaiKhoanId);

    ALTER TABLE #pbt_kq ALTER COLUMN DuAnId UNIQUEIDENTIFIER NULL;   -- [01/12] BENCH / tạm ứng chưa gắn không có dự án
    ALTER TABLE #pbt_kq ALTER COLUMN TaiKhoanId UNIQUEIDENTIFIER NULL;
    UPDATE #pbt_kq SET ChiPhiPhanBo=0 WHERE ChiPhiPhanBo IS NULL;

    -- [01/12] chi phí chỉnh lý gắn thẳng dự án (Nguồn CHINHLY)
    INSERT #pbt_kq
    SELECT n.NhanSuId, n.TaiKhoanId, t.DuAnId, 'DUAN', 0, n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi, NULL, t.ChiPhi, t.Nguon
    FROM #pbt_tt t JOIN #ng2 n ON n.NhanSuId = t.NhanSuId;

    -- phan con lai = BENCH (nguoi co luong nhung khong du gio)
    INSERT #pbt_kq
    SELECT n.NhanSuId, n.TaiKhoanId, NULL, 'BENCH',
           CASE WHEN n.GioChuan>n.TongGio THEN n.GioChuan-n.TongGio ELSE 0 END,
           n.TongGio, n.GioChuan, n.ChiPhiLuong, n.ChiPhiBH, n.TongChiPhi,
           CAST(n.TongChiPhi/NULLIF(CASE WHEN n.TongGio>n.GioChuan THEN n.TongGio ELSE n.GioChuan END,0) AS DECIMAL(18,2)),
           n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #pbt_kq k WHERE k.NhanSuId=n.NhanSuId),0),
           n.Nguon
    FROM #ng n
    WHERE n.NhanSuId IS NOT NULL AND n.TongChiPhi>0
      AND n.TongChiPhi - ISNULL((SELECT SUM(k.ChiPhiPhanBo) FROM #pbt_kq k WHERE k.NhanSuId=n.NhanSuId),0) <> 0;

    /* [01/12] 7.5 TẠM ỨNG DỰ ÁN (N = PhuCapKhac): chi phí dự án, không phải lương — nguồn 'TAMUNG_DA'
       đã gắn dự án (HR_CHIPHI_DUAN_NHANSU) → dự án đó; phần chưa gắn → chia theo giờ công của người trên các dự án; không giờ → BENCH */
    CREATE TABLE #ta (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, N DECIMAL(18,0), DaGan DECIMAL(18,0));
    INSERT #ta SELECT b.NhanSuId, MAX(ISNULL(b.PhuCapKhac,0)), 0 FROM HR_BANGLUONG_THANG b
    WHERE b.IsDeleted=0 AND b.Nam=@iNam AND b.Thang=@iThang AND ISNULL(b.PhuCapKhac,0)<>0 GROUP BY b.NhanSuId;
    IF OBJECT_ID('dbo.HR_CHIPHI_DUAN_NHANSU') IS NOT NULL
    BEGIN
        INSERT #pbt_kq
        SELECT g.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = g.NhanSuId), g.DuAnId, 'DUAN', 0, 0, 0, 0, 0, t.N, NULL, ROUND(SUM(g.SoTien),0), 'TAMUNG_DA'
        FROM dbo.HR_CHIPHI_DUAN_NHANSU g JOIN #ta t ON t.NhanSuId = g.NhanSuId
        WHERE g.IsDeleted = 0 AND g.Khoan = 'TAMUNG_DA' AND g.Nam = @iNam AND g.Thang = @iThang
        GROUP BY g.NhanSuId, g.DuAnId, t.N;
        UPDATE t SET DaGan = ISNULL((SELECT SUM(g.SoTien) FROM dbo.HR_CHIPHI_DUAN_NHANSU g WHERE g.IsDeleted = 0 AND g.Khoan = 'TAMUNG_DA'
                                     AND g.Nam = @iNam AND g.Thang = @iThang AND g.NhanSuId = t.NhanSuId), 0) FROM #ta t;
    END
    SELECT g.NhanSuId, g.DuAnId, SUM(g.SoGio) SoGio INTO #tg FROM #g g WHERE g.DuAnId IS NOT NULL AND g.NhanSuId IN (SELECT NhanSuId FROM #ta) GROUP BY g.NhanSuId, g.DuAnId;
    INSERT #pbt_kq
    SELECT t.NhanSuId, (SELECT TOP 1 x.TaiKhoanId FROM #ng2 x WHERE x.NhanSuId = t.NhanSuId), h.DuAnId, 'DUAN', h.SoGio, 0, 0, 0, 0, t.N, NULL,
           ROUND((t.N - t.DaGan) * h.SoGio / NULLIF((SELECT SUM(x.SoGio) FROM #tg x WHERE x.NhanSuId = t.NhanSuId), 0), 0), 'TAMUNG_DA'
    FROM #ta t JOIN #tg h ON h.NhanSuId = t.NhanSuId
    WHERE t.N - t.DaGan <> 0;
    INSERT #pbt_kq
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
        FROM #pbt_kq;
        COMMIT;
    END

    -- 03/12/2026: nơi gọi đã tạo #pb → ghi thẳng (tránh INSERT…EXEC lồng nhau); không có #pb → trả kết quả như cũ
    IF OBJECT_ID('tempdb..#pb') IS NOT NULL
        INSERT #pb (Nam,Thang,NhanSuId,TaiKhoanId,HoTen,DuAnId,MaDuAn,TenDuAn,Loai,SoGio,TongGioThang,GioChuan,ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi)
        SELECT @iNam, @iThang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
               k.SoGio, k.TongGio, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH, k.TongChiPhi, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon
        FROM #pbt_kq k
        LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
        OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                     LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                     LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m;
    ELSE
    SELECT @iNam Nam, @iThang Thang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
           k.SoGio, k.TongGio TongGioThang, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH ChiPhiBHCongTy,
           k.TongChiPhi TongChiPhiThang, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon NguonChiPhi
    FROM #pbt_kq k
    LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
    OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                 LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                 LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m
    ORDER BY m.HoTen, k.Loai, da.MaDuAn;
END
GO

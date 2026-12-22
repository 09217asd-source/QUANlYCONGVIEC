/* =====================================================================================================================
   SỬA LỖI 213 lần 2 (07/12/2026) — sp_BANGLUONGCHINHLY_GetListPaging thêm cột thứ 18 «DaChiDanhSach» (bangluongcl_chuagan_noilamviec_07-12.sql)
   nên «INSERT #bảng(17 cột) EXEC …» lỗi 213 «Column name or number of supplied values does not match table definition» ở:
     · sp_DUAN_PhanBoChiPhiNhanSu_Tinh (#cl1) → Lương → chi phí dự án (Sổ lương sheet cpda, job tự ghi nhận, Chi phí dự án mức xem lương, P&L, Điều hành…)
     · sp_HR_LuongKhoan_TuChinhLy (#CL)
   Phát hiện: PROD chỉ đọc 07/12 tối — sp_HR_LUONG_ChiPhiDuAn CT T10/T11/T12 đều lỗi 213.
   Sửa: thêm cột DaChiDanhSach BIT cuối bảng tạm + bỏ dòng «Chưa gán nơi làm việc» (NoiLamViecId NULL) ngay sau khi nạp → số y như trước 07/12.
   (Có tính dòng chưa gán vào chi phí dự án / lương khoán hay không: chờ chủ dự án quyết.)
   Sao lưu bản trước: _saoluu_sua_insertexec_bangluongcl_18cot_truoc_07-12.sql
   Đã chạy: DEV 07/12/2026 ✓ (Tinh 37CC5242…, TuChinhLy F98D5C7D…; CT T10 = 62.739.364 như 06/12). PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD bản sửa lỗi 213»; md5 khớp DEV; CT T10 DACHI tổng dự án 169.119.058 = số đã lưu, T11 / T12 TAMTINH chạy được).
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
/* luong_duan_ctv_bangluong_06-12.sql — CTV vào chi phí dự án THEO CHI LƯƠNG HẰNG THÁNG (06/12/2026, chủ dự án: «Tính luôn CTV theo chi lương hàng tháng»)
   Trước: CTV (LoaiNhanVienId 3) lấy chi phí từ lương khoán (HR_LUONGKHOAN_THANG ThanhTien + ngày tăng thêm) → lệch số đã chi ở bảng lương tháng
     và phần tạm ứng dự án N của CTV bị tính 2 lần (một lần trong khoán chia theo giờ, một lần nguồn TAMUNG_DA): PROD T9 7,44tr · T10 9,92tr.
   Nay: CTV có dòng bảng lương tháng → chi phí = tổng thu nhập − N (CTV không BH) chia theo giờ như nhân viên chính thức; chưa có dòng bảng lương
     → vẫn lấy lương khoán như cũ. Phần gắn thẳng dự án (chỉnh lý / tiền công gắn dự án) của CTV vẫn giữ. Khoán tháng (8), thời vụ (9) không đổi.
   Kèm: luong_duan_ghinhan_noisuy_06-12.sql (ước tính gồm CTV + người chưa có lương trong tháng đã có bảng lương),
        DOCUMENTS/TaiChinh/khcp_lapnhanh_luong_06-12.sql (Lập nhanh «Nhân công hưởng lương» gồm CTV).
   Sao lưu bản trước: _saoluu_sp_DUAN_PhanBoChiPhiNhanSu_Tinh_truoc_ctv_06-12.sql (md5 98B8E3EF… DEV = PROD) — chạy tệp đó để phục hồi.
   Đã chạy: DEV + PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 DEV = PROD)
*/
/* doiten_bangtam_phanbo_tinh_06-12.sql — SỬA LỖI 213 còn lại trên PROD sau sua_insertexec_bangluongcl_17cot_06-12.sql (06/12/2026)
   Nguyên nhân: sp_DUAN_KHCP_TheoDoi tạo #cp (cấu trúc khác) rồi gọi sp_DUAN_PhanBoChiPhiNhanSu_Tinh; Tinh cũng tạo #cp / #kq / #tt
   trùng tên bảng tạm của bên gọi → SQL Server có thể gắn nhầm bảng của bên gọi khi biên dịch lại → «Column name or number…»
   (DEV chạy được chỉ nhờ kế hoạch thực thi). Sửa: đổi tên 3 bảng tạm RIÊNG của Tinh thành #pbt_cp / #pbt_kq / #pbt_tt.
   Logic, tham số, kết quả GIỮ NGUYÊN; #pb (dùng chung có chủ ý với bên gọi) không đổi.
   Phục hồi: chạy lại sua_insertexec_bangluongcl_17cot_06-12.sql (bản trước tệp này).
   Đã chạy: DEV 06/12/2026 · PROD: chờ chủ dự án duyệt.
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
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh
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
      AND ISNULL(LTb.LoaiNhanVienId, 1) NOT IN (8, 9)   -- [06/12 ctv] CTV (3) theo bảng lương tháng = chi lương hằng tháng (tổng thu nhập − N); khoán tháng (8) / thời vụ (9) vẫn lấy lương khoán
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
                       ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100), ThanhTienTinhLai FLOAT, DaChot BIT, LechTinhLai BIT, LyDoChot NVARCHAR(MAX), DaChiDanhSach BIT);   /* 07/12: GetListPaging thêm cột 18 DaChiDanhSach */
    CREATE TABLE #pbt_tt (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
    DECLARE @da UNIQUEIDENTIFIER, @tr BIGINT;
    DECLARE cDA CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM CHAMCONGNHANSUCHINHLY WHERE ISNULL(IsDeleted,0)=0 AND DuAnId IS NOT NULL AND NgayChamCong >= @d1 AND NgayChamCong < DATEADD(DAY,1,@d2);
    OPEN cDA; FETCH NEXT FROM cDA INTO @da;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #cl1;
        INSERT #cl1 EXEC sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId=@da, @iNoiLamViecId=NULL, @iThang=@d1, @iPageIndex=0, @iRowsPerPage=100000, @oTotalRow=@tr OUTPUT;
        DELETE #cl1 WHERE NoiLamViecId IS NULL;   /* 07/12: dòng «Chưa gán nơi làm việc» mới có trong bảng lương CL — giữ số như trước (chưa tính vào đây cho tới khi chủ dự án quyết) */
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
    -- [06/12 ctv] CTV tính theo bảng lương vẫn giữ phần gắn thẳng dự án (chỉnh lý / tiền công gắn dự án) — trừ vào tổng lương như khi còn lấy lương khoán
    DELETE t FROM #pbt_tt t WHERE NOT EXISTS (SELECT 1 FROM #pbt_cp c WHERE c.NhanSuId = t.NhanSuId
        AND (c.Nguon = 'KHOAN' OR EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(c.NhanSuId, @d2) l WHERE l.LoaiNhanVienId = 3)));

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
    -- [05/12 phase28] THÁNG CHƯA TỚI → chỉ tính để xem (roster / Sổ lương), không lưu bảng lương / lương khoán
    IF dbo.fn_HR_LUONG_ThangTuongLai(@iNam, @iThang) = 1
        THROW 51102, N'Tháng chưa tới — lương tháng tương lai chỉ xem trước, không lưu. Tính và lưu từ tháng hiện tại trở về trước.', 1;
    DECLARE @dau DATE = DATEFROMPARTS(@iNam, @iThang, 1), @t BIGINT;
    DECLARE @cuoi DATE = EOMONTH(@dau);
    CREATE TABLE #CL (NhanSuId UNIQUEIDENTIFIER, MaNhanSu NVARCHAR(100), HoTen NVARCHAR(300), NoiLamViecId UNIQUEIDENTIFIER, MaNoiLamViec NVARCHAR(100),
                      TongGioCongThuong NVARCHAR(100), TongGioCongOT NVARCHAR(100), TongGioCong NVARCHAR(100), DonGiaTrungBinh NVARCHAR(100), /* dạng «giờ/khối lượng» */ ThanhTien FLOAT, GhiChu NVARCHAR(MAX), IsDieuChinh BIT, Ten NVARCHAR(100), ThanhTienTinhLai FLOAT, DaChot BIT, LechTinhLai BIT, LyDoChot NVARCHAR(MAX), DaChiDanhSach BIT);   /* 07/12: GetListPaging thêm cột 18 DaChiDanhSach */
    INSERT #CL EXEC dbo.sp_BANGLUONGCHINHLY_GetListPaging @iDuAnId = NULL, @iNoiLamViecId = NULL, @iThang = @dau, @iPageIndex = 0, @iRowsPerPage = 100000, @oTotalRow = @t OUTPUT;
        DELETE #CL WHERE NoiLamViecId IS NULL;   /* 07/12: dòng «Chưa gán nơi làm việc» mới có trong bảng lương CL — giữ số như trước (chưa tính vào đây cho tới khi chủ dự án quyết) */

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

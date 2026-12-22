/* ============================================================================================================
   khcp_theodoi_nhanh_13-12.sql — mở /ChiPhiDuAn/IndexNew + /DashboardDuAn nhanh hơn (sp_DUAN_KHCP_TheoDoi 'DS')
   Nguyên nhân chậm (đo PROD 13/12): vòng tháng gọi sp_DUAN_PhanBoChiPhiNhanSu_Tinh cho 5 tháng chưa ghi phân bổ (2025-01/03/11/12, 2026-12);
   mỗi lần Tinh lại gọi bảng lương chỉnh lý TỪNG dự án + hàm giờ công + tra tài khoản ↔ nhân sự từng dòng.
   Chỉ CREATE OR ALTER 2 thủ tục, không ghi dữ liệu. Chạy lại được. Phục hồi: _saoluu_khcp_theodoi_nhanh_truoc_13-12.sql
   Đã chạy: DEV + PROD 13/12/2026 («chạy PROD» chủ dự án) — MD5 OBJECT_DEFINITION khớp hai bên (số md5 ghi ở ghi chú khcp-theodoi-nhanh-1312.md)
   ============================================================================================================ */

/* khcp_theodoi_nhanh_13-12.sql — sp_DUAN_PhanBoChiPhiNhanSu_Tinh nhanh hơn, KẾT QUẢ GIỮ NGUYÊN (13/12/2026)
   · chỉ gọi sp_BANGLUONGCHINHLY_GetListPaging cho dự án có người khoán / CTV (phần gắn thẳng dự án của người khác vốn bị DELETE ngay sau)
     — PROD T7–T10/2026 từ 1,5–6 s còn 0,25–0,9 s; hệ quả phụ: không còn chạy sp_CL_DongBoThanhTien cho dự án bỏ qua (màn bảng công tự đồng bộ khi mở).
   · #g / #pbt_kq tạo sẵn cột cho phép NULL (bỏ 4 câu ALTER bảng tạm).
   · nhận bảng tạm nơi gọi nạp sẵn (#pbt_gio_ky/#pbt_gio giờ công theo tháng, #pbt_tkns bản chụp fn_DUAN_TaiKhoanNhanSu) — chỉ sp_DUAN_KHCP_TheoDoi tạo;
     nơi gọi khác (P&L, Điều hành, ghi phân bổ…) chạy như cũ. So PROD 24 tháng 2025–2026: kết quả trùng từng dòng với bản cũ.
   Phục hồi: _saoluu_khcp_theodoi_nhanh_truoc_13-12.sql
   Đã chạy: DEV + PROD 13/12/2026 (MD5 khớp hai bên) */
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
    /* 13/12/2026 (khcp_theodoi_nhanh_13-12.sql): phần gắn thẳng dự án chỉ giữ cho người khoán / CTV (cùng điều kiện câu DELETE #pbt_tt bên dưới)
       → chỉ gọi bảng lương chỉnh lý cho dự án có chấm công trong tháng VÀ có người đó (chấm công / nhân sự chỉnh lý của dự án);
       dự án khác mọi dòng đều bị câu DELETE xoá → kết quả giữ nguyên, bớt gọi sp_BANGLUONGCHINHLY_GetListPaging từng dự án. */
    SELECT c.NhanSuId INTO #pbt_dk FROM #pbt_cp c
    WHERE c.Nguon = 'KHOAN' OR EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(c.NhanSuId, @d2) l WHERE l.LoaiNhanVienId = 3);
    DECLARE cDA CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT x.DuAnId FROM CHAMCONGNHANSUCHINHLY x
        WHERE EXISTS (SELECT 1 FROM #pbt_dk) AND ISNULL(x.IsDeleted,0)=0 AND x.DuAnId IS NOT NULL AND x.NgayChamCong >= @d1 AND x.NgayChamCong < DATEADD(DAY,1,@d2)
          AND (EXISTS (SELECT 1 FROM #pbt_dk e JOIN CHAMCONGNHANSUCHINHLY y ON y.DuAnId = x.DuAnId AND y.NhanSuId = e.NhanSuId)
               OR EXISTS (SELECT 1 FROM #pbt_dk e JOIN NHANSUCHINHLY n ON n.DuAnId = x.DuAnId AND n.NhanSuId = e.NhanSuId));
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
    -- 13/12/2026: tạo sẵn cột cho phép NULL thay cho SELECT INTO + ALTER (ALTER bảng tạm làm biên dịch lại các câu sau ở mỗi lần gọi)
    CREATE TABLE #g (NhanSuId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, DuAnId UNIQUEIDENTIFIER NULL, SoGio FLOAT NULL);
    -- 13/12/2026: nơi gọi (sp_DUAN_KHCP_TheoDoi) đã nạp sẵn giờ công các tháng cần tính (#pbt_gio = truy vấn fn_DUAN_GioCong_ThongKe tách tháng, một lần đọc)
    DECLARE @coGio BIT = 0;
    IF OBJECT_ID('tempdb..#pbt_gio_ky') IS NOT NULL
        IF EXISTS (SELECT 1 FROM #pbt_gio_ky WHERE Nam = @iNam AND Thang = @iThang) SET @coGio = 1;
    IF @coGio = 1
        INSERT #g (NhanSuId, TaiKhoanId, DuAnId, SoGio) SELECT NhanSuId, TaiKhoanId, DuAnId, SoGio FROM #pbt_gio WHERE Nam = @iNam AND Thang = @iThang;
    ELSE
        INSERT #g (NhanSuId, TaiKhoanId, DuAnId, SoGio) SELECT NhanSuId, TaiKhoanId, DuAnId, SoGio FROM dbo.fn_DUAN_GioCong_ThongKe(@d1,@d2);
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

    -- 13/12/2026: nơi gọi tạo #pbt_tkns (bản chụp fn_DUAN_TaiKhoanNhanSu, nạp một lần khi cần) → tra bảng tạm thay vì tính lại hàm cho từng dòng
    IF OBJECT_ID('tempdb..#pbt_tkns') IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM #ng WHERE TaiKhoanId IS NULL AND NhanSuId IS NOT NULL)
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM #pbt_tkns)
                INSERT #pbt_tkns (TaiKhoanId, NhanSuId, HoTen) SELECT TaiKhoanId, NhanSuId, HoTen FROM fn_DUAN_TaiKhoanNhanSu();
            UPDATE n SET TaiKhoanId = (SELECT TOP 1 m.TaiKhoanId FROM #pbt_tkns m WHERE m.NhanSuId = n.NhanSuId ORDER BY m.Stt)
            FROM #ng n WHERE n.TaiKhoanId IS NULL AND n.NhanSuId IS NOT NULL;
        END
    END
    ELSE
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

    -- [01/12] BENCH / tạm ứng chưa gắn không có dự án: DuAnId (từ #g) và TaiKhoanId (MAX, có thể NULL) đã cho phép NULL sẵn — 13/12 bỏ 2 câu ALTER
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
    BEGIN
        -- 13/12/2026: bản chụp #pbt_tkns (sp_DUAN_KHCP_TheoDoi) đã nạp → tra họ tên từ bản chụp (TaiKhoanId là khoá, cùng kết quả)
        DECLARE @coTk BIT = 0;
        IF OBJECT_ID('tempdb..#pbt_tkns') IS NOT NULL
            IF EXISTS (SELECT 1 FROM #pbt_tkns) SET @coTk = 1;
        IF @coTk = 1
            INSERT #pb (Nam,Thang,NhanSuId,TaiKhoanId,HoTen,DuAnId,MaDuAn,TenDuAn,Loai,SoGio,TongGioThang,GioChuan,ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi)
            SELECT @iNam, @iThang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
                   k.SoGio, k.TongGio, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH, k.TongChiPhi, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon
            FROM #pbt_kq k
            LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
            OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                         LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                         LEFT JOIN #pbt_tkns x ON x.TaiKhoanId=k.TaiKhoanId) m;
        ELSE
            INSERT #pb (Nam,Thang,NhanSuId,TaiKhoanId,HoTen,DuAnId,MaDuAn,TenDuAn,Loai,SoGio,TongGioThang,GioChuan,ChiPhiLuong,ChiPhiBHCongTy,TongChiPhiThang,DonGiaGio,ChiPhiPhanBo,NguonChiPhi)
            SELECT @iNam, @iThang, k.NhanSuId, k.TaiKhoanId, m.HoTen, k.DuAnId, da.MaDuAn, da.TenDuAn, k.Loai,
                   k.SoGio, k.TongGio, k.GioChuan, k.ChiPhiLuong, k.ChiPhiBH, k.TongChiPhi, k.DonGiaGio, k.ChiPhiPhanBo, k.Nguon
            FROM #pbt_kq k
            LEFT JOIN DUAN_QUANLYDUAN da ON da.Id=k.DuAnId
            OUTER APPLY (SELECT TOP 1 COALESCE(n.HoTen, x.HoTen) HoTen FROM (SELECT 1 a) z
                         LEFT JOIN THONGTINNHANSU n ON n.Id=k.NhanSuId
                         LEFT JOIN fn_DUAN_TaiKhoanNhanSu() x ON x.TaiKhoanId=k.TaiKhoanId) m;
    END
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
               AND EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = YEAR(@m) AND Thang = MONTH(@m))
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
            ELSE IF EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t)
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

    SELECT d.DuAnId, SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) DoanhThu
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
                THEN CASE WHEN k.GiaTriHD > 0 THEN k.GiaTriHD ELSE k.DoanhThu END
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

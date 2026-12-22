/* khoantreo_duan_11-12.sql — Khoản treo theo dự án: Tạm ứng · Thanh toán tạm ứng · Đề nghị thanh toán ↔ Kế hoạch chi phí / Chi phí dự án / Ghi nhận chi phí (11/12/2026)
   Chủ dự án: «đồng bộ với kehoachchiphi, /chiphiduan/indexnew, ghinhanchiphithucteduan» + «cái nào treo thì cảnh báo với nhau»
            + «tạm ứng vượt quá chi phí kế hoạch thì cảnh báo, và thông báo đến người có trách nhiệm» + «để treo tạm ứng mà không thanh toán thì nhắc hằng ngày».
   1) sp_DUAN_KHCP_TheoDoi: thêm nhánh chỉ-đọc TATCA (ghi mọi dự án vào #tatca của nơi gọi). Bản trước DEV = PROD md5 36A0A256E00B714D98A31FB3482218FB,
      sao lưu _saoluu_sp_DUAN_KHCP_TheoDoi_truoc_khoantreo_11-12.sql (chạy lại tệp đó để quay về).
   2) sp_DUAN_KhoanTreo  DS (danh sách dự án có khoản treo / cảnh báo ngân sách) · DUAN (phiếu treo của một dự án) · NHAC (thông báo — lịch 30' ChuaChiScheduler).
      Khoản treo: TU_CHODUYET / TU_CHUACHI / TU_CHUAHOAN (QuaHan > @iSoNgayQuaHan ngày, mặc định 30) / TT_CHODUYET / DN_CHODUYET / DN_CHUACHI.
      TinhTrang thêm SE_VUOT = đang trong kế hoạch nhưng cộng khoản chờ duyệt / chưa chi thì vượt.
   DS/DUAN chỉ đọc; NHAC ghi DUAN_THONGBAO_NHACVIEC (khoá chống trùng KTVUOT|dự án|số phiếu|tổng tiền, TUTREO|ngày, TUTREO-QL|ngày).
   Đã chạy: DEV 11/12/2026 · PROD 11/12/2026 (chủ dự án «Chạy PROD»; md5 TheoDoi F294454E…, KhoanTreo 3193B8B1… khớp DEV)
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

/* ===== 2) sp_DUAN_KhoanTreo ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KhoanTreo
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 1,
    @iSoNgayQuaHan        INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE), @han INT = ISNULL(NULLIF(@iSoNgayQuaHan, 0), 30);

    IF @iLenh NOT IN ('DS', 'DUAN', 'NHAC') THROW 51830, N'Lệnh không hợp lệ.', 1;
    IF @iLenh = 'DUAN' AND @iDuAnId IS NULL THROW 51831, N'Chọn một dự án.', 1;
    IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND @iDuAnId IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @iDuAnId AND p.NhanSuId = @iTaiKhoanId AND ISNULL(p.IsDeleted, 0) = 0)
        THROW 51832, N'Bạn không được xem dự án này.', 1;

    /* phiếu treo */
    CREATE TABLE #t (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(20), Id VARCHAR(36), So NVARCHAR(100), Ngay DATE, Nguoi NVARCHAR(256),
                     NoiDung NVARCHAR(300), SoTien DECIMAL(18, 0), SoNgay INT, QuaHan BIT, Url VARCHAR(100));

    INSERT #t
    SELECT u.DuAnId,
           CASE WHEN ISNULL(u.IsDuyet, 0) = 0 THEN 'TU_CHODUYET' WHEN ISNULL(u.TrangThaiChiId, 0) <> 1 THEN 'TU_CHUACHI' ELSE 'TU_CHUAHOAN' END,
           CAST(u.Id AS VARCHAR(36)), u.SoTamUng, CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), u.NguoiYeuCau, LEFT(ISNULL(u.LyDo, u.GhiChu), 300),
           ISNULL(u.SoTienTamUng, 0), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay),
           CASE WHEN u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > @han THEN 1 ELSE 0 END,
           '/QuanLyTamUng/Index'
    FROM dbo.DM_QUANLYTAMUNG u
    WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsTamUngLuong, 0) = 0 AND u.DuAnId IS NOT NULL
      AND (@iDuAnId IS NULL OR u.DuAnId = @iDuAnId)
      AND NOT (u.IsDuyet = 1 AND u.TrangThaiChiId = 1
               AND EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG x WHERE x.TamUngId = u.Id AND ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1));

    INSERT #t
    SELECT COALESCE(x.DuAnId, u.DuAnId), 'TT_CHODUYET', CAST(x.Id AS VARCHAR(36)), x.SoThanhToanTamUng,
           CAST(COALESCE(x.NgayThanhToanTamUng, x.NgayTao) AS DATE), x.NguoiDeNghi, LEFT(ISNULL(x.LyDo, ISNULL(x.NoiDung, x.GhiChu)), 300),
           ISNULL(x.SoTienThanhToanTamUng, 0), DATEDIFF(DAY, COALESCE(x.NgayThanhToanTamUng, x.NgayTao), @homNay), 0, '/QuanLyThanhToanTamUng/Index'
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG x
    LEFT JOIN dbo.DM_QUANLYTAMUNG u ON u.Id = x.TamUngId
    WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0 AND ISNULL(u.IsTamUngLuong, 0) = 0
      AND COALESCE(x.DuAnId, u.DuAnId) IS NOT NULL AND (@iDuAnId IS NULL OR COALESCE(x.DuAnId, u.DuAnId) = @iDuAnId);

    INSERT #t
    SELECT d.DuAnId, CASE WHEN ISNULL(d.IsDuyet, 0) = 0 THEN 'DN_CHODUYET' ELSE 'DN_CHUACHI' END, CAST(d.Id AS VARCHAR(36)), NULL,
           CAST(COALESCE(d.NgayDeNghi, d.NgayTao) AS DATE), d.NguoiDeNghi, LEFT(ISNULL(d.LyDo, d.GhiChu), 300),
           ISNULL(d.SoTienThanhToan, 0), DATEDIFF(DAY, COALESCE(d.NgayDeNghi, d.NgayTao), @homNay), 0, '/QuanLyDeNghiThanhToan/Index'
    FROM dbo.DM_QUANLYDENGHITHANHTOAN d
    WHERE ISNULL(d.isDeleted, 0) = 0 AND d.DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId)
      AND NOT (d.IsDuyet = 1 AND d.TrangThaiChiId = 1);

    IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1
        DELETE t FROM #t t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
                                             WHERE p.DuAnId = t.DuAnId AND p.NhanSuId = @iTaiKhoanId AND ISNULL(p.IsDeleted, 0) = 0);

    IF @iLenh = 'DUAN'
    BEGIN
        SELECT Loai, Id, So, CONVERT(VARCHAR(10), Ngay, 23) Ngay, Nguoi, NoiDung, SoTien, SoNgay, QuaHan, Url
        FROM #t ORDER BY CASE Loai WHEN 'TU_CHUAHOAN' THEN 0 WHEN 'DN_CHUACHI' THEN 1 WHEN 'TU_CHUACHI' THEN 2 ELSE 3 END, QuaHan DESC, Ngay;
        RETURN;
    END

    /* tình trạng ngân sách MỌI dự án — cùng nguồn màn Kế hoạch chi phí (sp_DUAN_KHCP_TheoDoi TATCA ghi thẳng vào #tatca) */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iTaiKhoanId = @iTaiKhoanId,
                                  @iChiDuAnDuocPhanCong = @iChiDuAnDuocPhanCong, @iMucXem = @iMucXem;

    /* tổng khoản treo theo dự án */
    ;WITH g AS (
        SELECT DuAnId,
               SUM(CASE WHEN Loai = 'TU_CHODUYET' THEN 1 ELSE 0 END) TuChoDuyet,  SUM(CASE WHEN Loai = 'TU_CHODUYET' THEN SoTien ELSE 0 END) TienTuChoDuyet,
               SUM(CASE WHEN Loai = 'TU_CHUACHI' THEN 1 ELSE 0 END) TuChuaChi,    SUM(CASE WHEN Loai = 'TU_CHUACHI' THEN SoTien ELSE 0 END) TienTuChuaChi,
               SUM(CASE WHEN Loai = 'TU_CHUAHOAN' THEN 1 ELSE 0 END) TuChuaHoan,  SUM(CASE WHEN Loai = 'TU_CHUAHOAN' THEN SoTien ELSE 0 END) TienTuChuaHoan,
               SUM(CASE WHEN Loai = 'TU_CHUAHOAN' AND QuaHan = 1 THEN 1 ELSE 0 END) TuQuaHan,
               SUM(CASE WHEN Loai = 'TT_CHODUYET' THEN 1 ELSE 0 END) TtChoDuyet,  SUM(CASE WHEN Loai = 'TT_CHODUYET' THEN SoTien ELSE 0 END) TienTtChoDuyet,
               SUM(CASE WHEN Loai = 'DN_CHODUYET' THEN 1 ELSE 0 END) DnChoDuyet,  SUM(CASE WHEN Loai = 'DN_CHODUYET' THEN SoTien ELSE 0 END) TienDnChoDuyet,
               SUM(CASE WHEN Loai = 'DN_CHUACHI' THEN 1 ELSE 0 END) DnChuaChi,    SUM(CASE WHEN Loai = 'DN_CHUACHI' THEN SoTien ELSE 0 END) TienDnChuaChi,
               COUNT(*) SoTreo,
               /* CHƯA tính vào «Tổng chi phí» (fn_DUAN_ChiPhiThucTe chỉ lấy tạm ứng đã chi + đề nghị đã duyệt): tạm ứng chờ duyệt / chưa chi + đề nghị chờ duyệt.
                  Đề nghị đã duyệt chưa chi + tạm ứng chưa hoàn ứng ĐÃ nằm trong tổng chi phí (dự kiến) → không cộng lại */
               SUM(CASE WHEN Loai IN ('TU_CHODUYET', 'TU_CHUACHI', 'DN_CHODUYET') THEN SoTien ELSE 0 END) TienSapChi
        FROM #t GROUP BY DuAnId)
    SELECT g.*, TRY_CAST(a.DuAnId AS UNIQUEIDENTIFIER) DaId, a.MaDuAn, a.TenDuAn, a.NguoiChuTriId, a.TinhTrang, a.KeHoach, a.TongThucTe, a.TyLeDung, a.LoiNhuanUoc
    INTO #kq
    FROM g FULL JOIN #tatca a ON TRY_CAST(a.DuAnId AS UNIQUEIDENTIFIER) = g.DuAnId;
    UPDATE #kq SET DuAnId = DaId WHERE DuAnId IS NULL;
    /* «sẽ vượt»: dự án đang trong kế hoạch nhưng cộng khoản chờ duyệt / chưa chi thì vượt */
    UPDATE #kq SET TinhTrang = 'SE_VUOT' WHERE ISNULL(TinhTrang, '') NOT IN ('VUOT', 'PS_KHONG_KH') AND KeHoach > 0 AND ISNULL(TienSapChi, 0) > 0
                                            AND ISNULL(TongThucTe, 0) + TienSapChi > KeHoach;

    IF @iLenh = 'DS'
    BEGIN
        SELECT CAST(k.DuAnId AS VARCHAR(36)) DuAnId, COALESCE(k.MaDuAn, da.MaDuAn) MaDuAn, COALESCE(k.TenDuAn, da.TenDuAn) TenDuAn,
               ISNULL(TuChoDuyet, 0) TuChoDuyet, ISNULL(TienTuChoDuyet, 0) TienTuChoDuyet, ISNULL(TuChuaChi, 0) TuChuaChi, ISNULL(TienTuChuaChi, 0) TienTuChuaChi,
               ISNULL(TuChuaHoan, 0) TuChuaHoan, ISNULL(TienTuChuaHoan, 0) TienTuChuaHoan, ISNULL(TuQuaHan, 0) TuQuaHan,
               ISNULL(TtChoDuyet, 0) TtChoDuyet, ISNULL(TienTtChoDuyet, 0) TienTtChoDuyet,
               ISNULL(DnChoDuyet, 0) DnChoDuyet, ISNULL(TienDnChoDuyet, 0) TienDnChoDuyet, ISNULL(DnChuaChi, 0) DnChuaChi, ISNULL(TienDnChuaChi, 0) TienDnChuaChi,
               ISNULL(SoTreo, 0) SoTreo, ISNULL(TienSapChi, 0) TienSapChi, @han SoNgayQuaHan,
               k.TinhTrang, k.KeHoach, k.TongThucTe, k.TyLeDung,
               CASE WHEN k.KeHoach > 0 THEN k.KeHoach - ISNULL(k.TongThucTe, 0) END ConLai
        FROM #kq k LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = k.DuAnId
        WHERE ISNULL(SoTreo, 0) > 0 OR k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH', 'SE_VUOT') OR @iDuAnId IS NOT NULL;
        RETURN;
    END

    /* ===== NHAC (lịch 30' ChuaChiScheduler, từ 8 giờ) — gửi qua DUAN_THONGBAO_NHACVIEC, khoá chống trùng trong JSON =====
       1) Phiếu tạm ứng / đề nghị CHỜ DUYỆT hoặc tạm ứng chưa chi làm dự án VƯỢT kế hoạch chi phí → 1 thông báo / người / dự án (báo lại khi có phiếu vượt mới):
          người đề nghị · chủ trì dự án · người đã duyệt các bước của phiếu · ceo · người nhận «Thông báo tổng hợp khoản chưa chi» (Cấu hình chung TC_CHUACHI).
       2) Tạm ứng ĐÃ CHI mà chưa thanh toán (hoàn ứng) quá @iSoNgayQuaHan ngày → nhắc HẰNG NGÀY người tạm ứng (1 thông báo / người / ngày gộp các phiếu);
          chủ trì dự án + người nhận TC_CHUACHI + ceo nhận 1 thông báo tổng hợp / ngày. */
    IF DATEPART(HOUR, GETDATE()) < 8 BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @so INT = 0;
    SELECT DISTINCT x.UserId INTO #ql FROM (
        SELECT Id UserId FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND IsDeleted = 0
        UNION ALL
        SELECT TRY_CAST(j.value AS UNIQUEIDENTIFIER) FROM dbo.HT_CAUHINH_CHUNG c
        CROSS APPLY OPENJSON(c.GiaTri, '$.NguoiNhan') j WHERE c.Khoa = 'TC_CHUACHI' AND ISJSON(c.GiaTri) = 1) x
    WHERE x.UserId IS NOT NULL;

    /* 1) vượt kế hoạch theo phiếu */
    SELECT t.Loai, t.Id, t.So, t.SoTien, t.Nguoi, t.Url, k.DuAnId, k.MaDuAn, k.KeHoach, k.TongThucTe, k.TienSapChi, k.TinhTrang
    INTO #v FROM #t t JOIN #kq k ON k.DuAnId = t.DuAnId
    WHERE t.Loai IN ('TU_CHODUYET', 'TU_CHUACHI', 'DN_CHODUYET') AND k.KeHoach > 0 AND ISNULL(k.TongThucTe, 0) + ISNULL(k.TienSapChi, 0) > k.KeHoach;

    SELECT DISTINCT v.Id, n.UserId INTO #vn FROM #v v
    CROSS APPLY (
        SELECT tk.Id UserId FROM dbo.TAIKHOAN tk WHERE tk.IsDeleted = 0 AND tk.UserName = v.Nguoi
        UNION ALL SELECT da.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = v.DuAnId
        UNION ALL SELECT x.U FROM dbo.DM_QUANLYTAMUNG u CROSS APPLY (VALUES (u.TruongPhongId), (u.TongGiamDocId), (u.KeToanId), (u.NguoiDuyetId)) x(U) WHERE CAST(u.Id AS VARCHAR(36)) = v.Id
        UNION ALL SELECT x.U FROM dbo.DM_QUANLYDENGHITHANHTOAN d CROSS APPLY (VALUES (d.TruongPhongId), (d.TongGiamDocId), (d.KeToanId), (d.NguoiDuyetId)) x(U) WHERE CAST(d.Id AS VARCHAR(36)) = v.Id
        UNION ALL SELECT UserId FROM #ql) n
    WHERE n.UserId IS NOT NULL;

    /* gộp: 1 thông báo / người / dự án, liệt kê phiếu liên quan tới người đó; khoá = dự án + số phiếu + tổng tiền → có phiếu vượt mới thì báo lại, không thì không lặp */
    ;WITH g AS (
        SELECT vn.UserId, v.DuAnId, MAX(v.MaDuAn) MaDuAn, MAX(v.KeHoach) KeHoach, MAX(ISNULL(v.TongThucTe, 0)) TongThucTe, MAX(ISNULL(v.TienSapChi, 0)) TienSapChi,
               COUNT(*) SoPhieu, SUM(v.SoTien) Tien, MAX(CASE WHEN v.Loai LIKE 'TU%' THEN 1 ELSE 0 END) CoTu, MIN(v.Url) Url,
               STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(CASE WHEN v.Loai LIKE 'TU%' THEN N'Tạm ứng ' ELSE N'Đề nghị ' END, ISNULL(v.So + N' ', N''),
                          ISNULL(v.Nguoi, N''), N' ', FORMAT(v.SoTien, 'N0', 'vi-VN'), N' đ')), N'; ') DsPhieu
        FROM #vn vn JOIN #v v ON v.Id = vn.Id GROUP BY vn.UserId, v.DuAnId),
    k AS (SELECT g.*, CONCAT('KTVUOT|', CAST(g.DuAnId AS VARCHAR(36)), '|', g.SoPhieu, '|', CAST(g.Tien AS DECIMAL(18, 0))) Khoa FROM g)
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', k.UserId, 'TAICHINH',
           LEFT(CONCAT(N'Vượt kế hoạch chi phí dự án ', k.MaDuAn, N': ', k.SoPhieu, N' phiếu ', CASE WHEN k.CoTu = 1 THEN N'tạm ứng / đề nghị ' ELSE N'đề nghị ' END, N'chờ duyệt / chưa chi'), 300),
           (SELECT Nd = CONCAT(N'Kế hoạch ', FORMAT(k.KeHoach, 'N0', 'vi-VN'), N' đ, đã dùng ', FORMAT(k.TongThucTe, 'N0', 'vi-VN'), N' đ, đang chờ duyệt / chưa chi ',
                               FORMAT(k.TienSapChi, 'N0', 'vi-VN'), N' đ → vượt ', FORMAT(k.TongThucTe + k.TienSapChi - k.KeHoach, 'N0', 'vi-VN'),
                               N' đ. Xem lại trước khi duyệt / chi: ', LEFT(k.DsPhieu, 1500)),
                   Kieu = 'MOTLAN', Khoa = k.Khoa, Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           CONCAT(CASE WHEN k.CoTu = 1 THEN '/QuanLyTamUng/Index' ELSE '/QuanLyDeNghiThanhToan/Index' END, '?duAnId=', CAST(k.DuAnId AS VARCHAR(36))),
           'bad', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM k
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = k.UserId AND x.LoaiNhac = 'TAICHINH'
                        AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = k.Khoa);
    SET @so += @@ROWCOUNT;

    /* 2) tạm ứng treo chưa thanh toán — nhắc hằng ngày */
    SELECT t.Id, t.So, t.SoTien, t.SoNgay, t.Nguoi, t.DuAnId, k.MaDuAn, tk.Id NguoiId
    INTO #tr FROM #t t LEFT JOIN #kq k ON k.DuAnId = t.DuAnId
    LEFT JOIN dbo.TAIKHOAN tk ON tk.UserName = t.Nguoi AND tk.IsDeleted = 0
    WHERE t.Loai = 'TU_CHUAHOAN' AND t.QuaHan = 1;

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.NguoiId, 'TAICHINH',
           LEFT(CONCAT(N'Nhắc thanh toán tạm ứng: ', g.SoPhieu, N' phiếu chưa hoàn ứng (', FORMAT(g.Tien, 'N0', 'vi-VN'), N' đ)'), 300),
           (SELECT Nd = CONCAT(N'Tạm ứng đã nhận quá ', @han, N' ngày chưa lập thanh toán tạm ứng (lâu nhất ', g.LauNhat, N' ngày): ', g.DsPhieu,
                               N'. Vui lòng lập thanh toán tạm ứng / hoàn ứng.'),
                   Kieu = 'MOTLAN', Khoa = CONCAT('TUTREO|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/QuanLyTamUng/Index#tt-tam-ung', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM (SELECT NguoiId, COUNT(*) SoPhieu, SUM(SoTien) Tien, MAX(SoNgay) LauNhat,
                 STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(ISNULL(So, N'(chưa số)'), N' · ', ISNULL(MaDuAn, N''), N' · ', FORMAT(SoTien, 'N0', 'vi-VN'), N' đ')), N'; ') DsPhieu
          FROM #tr WHERE NguoiId IS NOT NULL GROUP BY NguoiId) g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = g.NguoiId AND x.LoaiNhac = 'TAICHINH' AND x.NgayTao >= CAST(GETDATE() AS DATE)
                        AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = CONCAT('TUTREO|', @ngay));
    SET @so += @@ROWCOUNT;

    ;WITH n AS (
        SELECT DISTINCT q.UserId, r.Id FROM #tr r
        CROSS APPLY (SELECT da.NguoiChuTriId UserId FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = r.DuAnId UNION ALL SELECT UserId FROM #ql) q
        WHERE q.UserId IS NOT NULL),
    g AS (SELECT n.UserId, COUNT(*) SoPhieu, SUM(r.SoTien) Tien, COUNT(DISTINCT r.Nguoi) SoNguoi FROM n JOIN #tr r ON r.Id = n.Id GROUP BY n.UserId)
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'TAICHINH',
           LEFT(CONCAT(N'Tạm ứng treo chưa thanh toán: ', g.SoPhieu, N' phiếu · ', g.SoNguoi, N' người · ', FORMAT(g.Tien, 'N0', 'vi-VN'), N' đ'), 300),
           (SELECT Nd = CONCAT(N'Tạm ứng đã chi quá ', @han, N' ngày chưa hoàn ứng. Người tạm ứng đã được nhắc hằng ngày.'),
                   Kieu = 'MOTLAN', Khoa = CONCAT('TUTREO-QL|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/QuanLyTamUng/Index#tam-ung', 'warn', 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = g.UserId AND x.LoaiNhac = 'TAICHINH' AND x.NgayTao >= CAST(GETDATE() AS DATE)
                        AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = CONCAT('TUTREO-QL|', @ngay));
    SET @so += @@ROWCOUNT;
    SELECT @so SoNhac;
END
GO

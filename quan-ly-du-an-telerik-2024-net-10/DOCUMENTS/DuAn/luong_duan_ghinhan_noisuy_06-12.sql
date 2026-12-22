/* =====================================================================================
   luong_duan_ghinhan_noisuy_06-12.sql — LƯƠNG NHÂN VIÊN THAM GIA DỰ ÁN → GHI NHẬN CHI PHÍ DỰ ÁN (06/12/2026)
   Chủ dự án: «Phần nhân công trả lương mà có tham gia dự án thì nội suy để tính toán chi phí trong kế hoạch và ghi nhận chi phí
   thực tế đã trả (nếu qua tháng mà chưa phát sinh lương thì tự động phát sinh và tính nội suy đưa vào ghi nhận chi phí dự án)».
   Thiết kế: DOCUMENTS/DuAn/ThietKe_LuongDuAn_GhiNhan_06-12.md

   Một nguồn: bảng sẵn có DUAN_PHANBO_CHIPHINHANSU (P&L, Theo dõi kế hoạch, Điều hành đều đọc bảng này trước khi tự tính).
   Tháng đã qua được GHI theo 3 trạng thái (một tháng chỉ một trạng thái):
     UOCTINH — chưa có bảng lương: giờ công dự án đã ghi × đơn giá giờ tháng gần nhất có bảng lương (NguonChiPhi = 'UOCTINH').
     TAMTINH — có bảng lương chưa chi: sp_DUAN_PhanBoChiPhiNhanSu_Tinh (không đổi công thức), tự cập nhật khi số lương / giờ đổi.
     DACHI   — bảng lương đã chi (TrangThaiDuyet = 3 mọi dòng): ghi số thật + KHOÁ (IsKhoa = 1) → không đổi số nữa.
   Mỗi lần số đổi: ghi DUAN_PHANBO_CHIPHINHANSU_LS (bản cũ dạng JSON, ai / khi / lý do) → phục hồi theo lần (tháng chưa khoá).
   Ước tính (cập nhật 06/12 tối, chủ dự án «Tính luôn CTV theo chi lương hàng tháng»): nhân viên chính thức + CTV (3) + khoán tháng (8)
     — trả lương hằng tháng; KHÔNG thời vụ (9: chi qua chi trả thời vụ / chỉnh lý gắn thẳng dự án). Đơn giá từ dòng 'BANGLUONG' / 'KHOAN'
     tháng gần nhất, thiếu → bảng lương gần nhất của người, thiếu nữa → lương khoán gần nhất; không lấy tạm ứng dự án (N).
     Tháng ĐÃ có bảng lương mà người có giờ dự án chưa có lương (Tinh ra KHONG_CO = 0đ, vd. CTV chưa lên lương) cũng được nội suy.
     CTV trong số thật: luong_duan_ctv_bangluong_06-12.sql (Tinh lấy CTV theo bảng lương tháng thay lương khoán).
   Đối chiếu PROD (chỉ đọc, thủ tục tạm) ước tính ↔ số thật bảng lương phần dự án: T8 108,6 / 115,9tr (−6,4%) · T9 107,8 / 106,7 (+1,1%)
     · T10 108,7 / 105,6 (+3,0%) · T11 xem DOCUMENTS/DuAn/ThietKe_LuongDuAn_GhiNhan_06-12.md.

   Đối tượng (CREATE OR ALTER, chạy lại được):
     bảng   dbo.DUAN_PHANBO_CHIPHINHANSU_LS
     SP     dbo.sp_DUAN_LuongDuAn_GhiNhan   (@iGhi = 0 chỉ tính / 1 ghi; @iCheDo = 'UOCTINH' ép ước tính để đối chiếu — chỉ khi @iGhi = 0)
     SP     dbo.sp_DUAN_LuongDuAn_TuDong    (job 30' ChuaChiScheduler: mỗi ngày 1 lần, tháng từ cấu hình LUONG_DUAN.TuThang đến tháng trước)
     SP     dbo.sp_HR_LUONG_ChiPhiDuAn      (cổng JSON phân hệ Lương /Payroll/TncnApi/cpda-ds · cpda: DS / CT / THU / LS / GHI / TUDONG / PHUCHOI / CAUHINH)
     cấu hình HT_CAUHINH_CHUNG 'LUONG_DUAN' {"Bat":true,"TuThang":"2026-11"} (chỉ thêm khi chưa có; chủ dự án 06/12 chọn «chỉ từ T11/2026» — T1–T10 không ghi, P&L các tháng đó vẫn tự tính như cũ)
   Không ghi số liệu khi chạy tệp này (job / nút «Ghi nhận» mới ghi).
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 DEV = PROD)
   Bản CTV (06/12 tối): DEV + PROD 06/12/2026 (md5 DEV = PROD)
   Sửa nhãn tháng lệnh DS (06/12 khuya): khoá → DACHI, có bảng lương → TAMTINH, chưa có → UOCTINH + cờ CoNoiSuy — chỉ sp_HR_LUONG_ChiPhiDuAn đổi: DEV ✓ + PROD ✓ 06/12 (md5 217D96F2 hai bên; chỉ chạy khối sp_HR_LUONG_ChiPhiDuAn; bản gốc PROD 7C251163: _saoluu_sp_HR_LUONG_ChiPhiDuAn_PROD_truoc_nhanthang_06-12.sql)
   Gỡ: DROP PROCEDURE dbo.sp_HR_LUONG_ChiPhiDuAn, dbo.sp_DUAN_LuongDuAn_TuDong, dbo.sp_DUAN_LuongDuAn_GhiNhan;
       (bảng _LS giữ lại làm nhật ký); DELETE HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_DUAN';
   ===================================================================================== */
IF OBJECT_ID('dbo.DUAN_PHANBO_CHIPHINHANSU_LS') IS NULL
CREATE TABLE dbo.DUAN_PHANBO_CHIPHINHANSU_LS (
    Id          BIGINT IDENTITY(1,1) PRIMARY KEY,
    Nam         INT NOT NULL,
    Thang       INT NOT NULL,
    LanGhi      INT NOT NULL,
    HanhDong    VARCHAR(20) NOT NULL,          -- GHI / KHOA / PHUCHOI
    TrangThaiCu VARCHAR(10) NULL,              -- NULL (chưa ghi) / UOCTINH / TAMTINH / DACHI
    TrangThai   VARCHAR(10) NULL,
    TongDuAnCu  DECIMAL(18,0) NULL,
    TongDuAn    DECIMAL(18,0) NULL,
    SoDongCu    INT NULL,
    SoDong      INT NULL,
    DuLieuCu    NVARCHAR(MAX) NULL,            -- các dòng DUAN_PHANBO_CHIPHINHANSU trước lần ghi (JSON) → phục hồi
    LyDo        NVARCHAR(500) NULL,
    Nguoi       NVARCHAR(100) NULL,
    NgayTao     DATETIME NOT NULL DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_PHANBO_CHIPHINHANSU_LS_Ky')
    CREATE INDEX IX_DUAN_PHANBO_CHIPHINHANSU_LS_Ky ON dbo.DUAN_PHANBO_CHIPHINHANSU_LS (Nam, Thang, LanGhi);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_DUAN')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('LUONG_DUAN', N'{"Bat":true,"TuThang":"2026-11"}',
            N'Lương nhân viên tham gia dự án → ghi nhận chi phí dự án: tự ghi tháng đã qua từ TuThang (ước tính khi chưa có bảng lương, khoá khi đã chi)',
            'claude:luong-duan-0612', GETDATE());
GO

/* -------------------------------------------------------------------------------------
   sp_DUAN_LuongDuAn_GhiNhan — tính (và ghi) chi phí lương dự án một tháng
   Nơi gọi tạo #lda_kq (tóm tắt) / #lda_ct (theo dự án) / #lda_ng (theo người) thì ghi vào đó; không có thì trả tập kết quả.
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LuongDuAn_GhiNhan
    @iNam   INT,
    @iThang INT,
    @iGhi   BIT = 0,
    @iCheDo VARCHAR(10) = NULL,      -- NULL tự chọn · 'UOCTINH' ép ước tính (chỉ để đối chiếu, không ghi)
    @iNguoi NVARCHAR(100) = NULL,
    @iLyDo  NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @d2 DATE = EOMONTH(@d1);
    SET @iNguoi = ISNULL(NULLIF(@iNguoi, ''), 'system-luongduan');
    IF @iGhi = 1 AND @d2 >= CAST(GETDATE() AS DATE) THROW 51901, N'Tháng chưa kết thúc — chỉ ghi nhận tháng đã qua (tháng đang chạy xem ở Theo dõi kế hoạch, số ước tính).', 1;
    IF @iGhi = 1 AND @iCheDo IS NOT NULL THROW 51902, N'Chế độ ép ước tính chỉ dùng để đối chiếu, không ghi.', 1;

    DECLARE @khoa BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND IsKhoa = 1) THEN 1 ELSE 0 END;
    DECLARE @coBL BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0) THEN 1 ELSE 0 END;
    DECLARE @daChi BIT = CASE WHEN @coBL = 1 AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND ISNULL(TrangThaiDuyet, 0) < 3) THEN 1 ELSE 0 END;
    DECLARE @tt VARCHAR(10) = CASE WHEN @iCheDo = 'UOCTINH' OR @coBL = 0 THEN 'UOCTINH' WHEN @daChi = 1 THEN 'DACHI' ELSE 'TAMTINH' END;
    DECLARE @ttCu VARCHAR(10) = (SELECT CASE WHEN COUNT(*) = 0 THEN NULL WHEN MAX(CAST(IsKhoa AS INT)) = 1 THEN 'DACHI'
                                             WHEN MIN(CASE WHEN NguonChiPhi IN ('UOCTINH', 'KHONG_CO') THEN 1 ELSE 0 END) = 1 THEN 'UOCTINH' ELSE 'TAMTINH' END
                                 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0);
    DECLARE @ny INT, @nt INT;   -- tháng lấy đơn giá (ước tính)

    /* #pb: đúng cấu trúc sp_DUAN_PhanBoChiPhiNhanSu_Tinh ghi thẳng vào khi nơi gọi có #pb */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));

    IF @tt <> 'UOCTINH'
        EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @iNam, @iThang = @iThang, @iGhi = 0;

    /* [06/12 ctv] NỘI SUY cho người có giờ công dự án mà CHƯA CÓ LƯƠNG tháng đó:
         · tháng chưa có bảng lương (UOCTINH): mọi người;
         · tháng đã có bảng lương: người Tinh ra «KHONG_CO» (có giờ, chưa có dòng bảng lương / lương khoán — vd. CTV chưa lên lương).
       Gồm nhân viên chính thức, CTV (3), khoán tháng (8) — trả lương hằng tháng; KHÔNG thời vụ (9: chi qua chi trả thời vụ / chỉnh lý gắn thẳng dự án).
       Chi phí = giờ dự án × đơn giá giờ của chính người đó ở tháng gần nhất có bảng lương (dòng BANGLUONG / KHOAN của phân bổ);
       thiếu → dòng bảng lương gần nhất của người đó: (thu nhập − tạm ứng dự án + BH công ty 21,5%) ÷ (ngày công chuẩn × 8);
       thiếu nữa → lương khoán gần nhất: (mức khoán + ngày tăng thêm) ÷ (ngày làm việc quy định × 8). */
    SELECT g.NhanSuId, MAX(g.TaiKhoanId) TaiKhoanId, g.DuAnId, SUM(g.SoGio) SoGio
    INTO #lda_g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@d1, @d2) g
    CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(g.NhanSuId, @d1, @d2) lk
    OUTER APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(g.NhanSuId, @d2) lt
    WHERE g.DuAnId IS NOT NULL AND g.NhanSuId IS NOT NULL AND ISNULL(g.SoGio, 0) > 0 AND lk.CoLam = 1
      AND ISNULL(lt.LoaiNhanVienId, 1) <> 9
      AND (@tt = 'UOCTINH' OR g.NhanSuId IN (SELECT NhanSuId FROM #pb WHERE NguonChiPhi = 'KHONG_CO' AND NhanSuId IS NOT NULL))
    GROUP BY g.NhanSuId, g.DuAnId;
    DECLARE @soUoc INT = 0;
    IF EXISTS (SELECT 1 FROM #lda_g)
    BEGIN
        SELECT TOP (1) @ny = Nam, @nt = Thang FROM dbo.HR_BANGLUONG_THANG
        WHERE IsDeleted = 0 AND Nam * 12 + Thang < @iNam * 12 + @iThang ORDER BY Nam DESC, Thang DESC;
        CREATE TABLE #lda_dg (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, DonGia DECIMAL(18,2), TaiKhoanId UNIQUEIDENTIFIER);
        IF @ny IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0 AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0)
                INSERT #lda_dg SELECT NhanSuId, MAX(DonGiaGio), MAX(TaiKhoanId) FROM dbo.DUAN_PHANBO_CHIPHINHANSU
                WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0 AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 AND NhanSuId IS NOT NULL
                  AND NhanSuId IN (SELECT NhanSuId FROM #lda_g) GROUP BY NhanSuId;
            ELSE
            BEGIN
                SELECT * INTO #lda_giu FROM #pb;      -- Tinh tháng gốc ghi vào #pb của nơi gọi → giữ kết quả tháng này
                DELETE #pb;
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @ny, @iThang = @nt, @iGhi = 0;
                INSERT #lda_dg SELECT NhanSuId, MAX(DonGiaGio), MAX(TaiKhoanId) FROM #pb
                WHERE NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 AND NhanSuId IS NOT NULL
                  AND NhanSuId IN (SELECT NhanSuId FROM #lda_g) GROUP BY NhanSuId;
                DELETE #pb;
                INSERT #pb SELECT * FROM #lda_giu;
            END
        END
        INSERT #lda_dg (NhanSuId, DonGia)
        SELECT b.NhanSuId, CAST((ISNULL(b.TongThuNhap, 0) - ISNULL(b.PhuCapKhac, 0) + ROUND(ISNULL(b.TongBaoHiemNlD, 0) / 0.105 * 0.215, 0))
                               / (ISNULL(NULLIF(b.SoNgayCongChuan, 0), 22) * 8.0) AS DECIMAL(18,2))
        FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.NhanSuId ORDER BY x.Nam DESC, x.Thang DESC) rn
              FROM dbo.HR_BANGLUONG_THANG x
              WHERE x.IsDeleted = 0 AND x.Nam * 12 + x.Thang < @iNam * 12 + @iThang
                AND ISNULL(x.TongThuNhap, 0) - ISNULL(x.PhuCapKhac, 0) > 0 AND x.NhanSuId IN (SELECT NhanSuId FROM #lda_g)) b
        WHERE b.rn = 1 AND NOT EXISTS (SELECT 1 FROM #lda_dg d WHERE d.NhanSuId = b.NhanSuId);
        INSERT #lda_dg (NhanSuId, DonGia)
        SELECT k.NhanSuId, CAST((ISNULL(k.ThanhTien, 0) + ISNULL(k.NgayNghiTangThem, 0)) / (ISNULL(NULLIF(k.SoNgayLamViecQuyDinh, 0), 22) * 8.0) AS DECIMAL(18,2))
        FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.NhanSuId ORDER BY x.Nam DESC, x.Thang DESC) rn
              FROM dbo.HR_LUONGKHOAN_THANG x
              WHERE x.IsDeleted = 0 AND x.Nam * 12 + x.Thang < @iNam * 12 + @iThang
                AND ISNULL(x.ThanhTien, 0) + ISNULL(x.NgayNghiTangThem, 0) > 0 AND x.NhanSuId IN (SELECT NhanSuId FROM #lda_g)) k
        WHERE k.rn = 1 AND NOT EXISTS (SELECT 1 FROM #lda_dg d WHERE d.NhanSuId = k.NhanSuId);
        -- dòng «KHONG_CO» (0đ) của người được nội suy → thay bằng dòng ước tính
        DELETE p FROM #pb p WHERE p.NguonChiPhi = 'KHONG_CO' AND p.NhanSuId IN (SELECT NhanSuId FROM #lda_dg WHERE DonGia > 0);
        INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
        SELECT @iNam, @iThang, g.NhanSuId, g.TaiKhoanId, g.DuAnId, 'DUAN', g.SoGio, d.DonGia, ROUND(g.SoGio * d.DonGia, 0), 'UOCTINH'
        FROM #lda_g g JOIN #lda_dg d ON d.NhanSuId = g.NhanSuId WHERE d.DonGia > 0;
        SET @soUoc = (SELECT COUNT(DISTINCT g.NhanSuId) FROM #lda_g g JOIN #lda_dg d ON d.NhanSuId = g.NhanSuId WHERE d.DonGia > 0);
        -- tổng chi phí tháng (để hiện) của dòng ước tính = giờ dự án × đơn giá
        UPDATE p SET TongGioThang = x.Gio, TongChiPhiThang = x.CP
        FROM #pb p JOIN (SELECT NhanSuId, SUM(SoGio) Gio, SUM(ChiPhiPhanBo) CP FROM #pb WHERE NguonChiPhi = 'UOCTINH' GROUP BY NhanSuId) x ON x.NhanSuId = p.NhanSuId
        WHERE p.NguonChiPhi = 'UOCTINH';
    END

    /* so sánh với số đang ghi (theo dự án, phần vào dự án) */
    SELECT DuAnId, SUM(ChiPhiPhanBo) Moi, SUM(SoGio) Gio, COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) SoNguoi INTO #lda_moi FROM #pb WHERE Loai = 'DUAN' GROUP BY DuAnId;
    SELECT DuAnId, SUM(ChiPhiPhanBo) Cu INTO #lda_cu FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND Loai = 'DUAN' GROUP BY DuAnId;
    DECLARE @tongMoi DECIMAL(18,0) = ISNULL((SELECT SUM(Moi) FROM #lda_moi), 0),
            @tongCu  DECIMAL(18,0) = (SELECT SUM(Cu) FROM #lda_cu),
            @soDong  INT = (SELECT COUNT(*) FROM #pb),
            @soDongCu INT = (SELECT COUNT(*) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0),
            @tongBench DECIMAL(18,0) = ISNULL((SELECT SUM(ChiPhiPhanBo) FROM #pb WHERE Loai <> 'DUAN'), 0);
    DECLARE @thayDoi BIT = CASE WHEN @ttCu IS NULL AND @soDong > 0 THEN 1
                                WHEN ISNULL(@ttCu, '') <> @tt AND @ttCu IS NOT NULL THEN 1
                                WHEN @soDong <> @soDongCu THEN 1
                                WHEN EXISTS (SELECT 1 FROM #lda_moi m FULL JOIN #lda_cu c ON c.DuAnId = m.DuAnId OR (c.DuAnId IS NULL AND m.DuAnId IS NULL)
                                             WHERE ABS(ISNULL(m.Moi, 0) - ISNULL(c.Cu, 0)) >= 1) THEN 1 ELSE 0 END;
    DECLARE @kq VARCHAR(20) = CASE WHEN @iGhi = 0 THEN 'XEM' WHEN @khoa = 1 THEN 'DAKHOA' WHEN @thayDoi = 0 AND NOT (@tt = 'DACHI' AND @soDongCu > 0) THEN 'KHONGDOI'
                                   WHEN @thayDoi = 0 THEN 'KHOA' ELSE 'GHI' END;

    IF @kq IN ('GHI', 'KHOA')
    BEGIN
        DECLARE @lan INT = ISNULL((SELECT MAX(LanGhi) FROM dbo.DUAN_PHANBO_CHIPHINHANSU_LS WHERE Nam = @iNam AND Thang = @iThang), 0) + 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_PHANBO_CHIPHINHANSU_LS (Nam, Thang, LanGhi, HanhDong, TrangThaiCu, TrangThai, TongDuAnCu, TongDuAn, SoDongCu, SoDong, DuLieuCu, LyDo, Nguoi)
        SELECT @iNam, @iThang, @lan, @kq, @ttCu, @tt, @tongCu, @tongMoi, @soDongCu, @soDong,
               (SELECT CAST(NhanSuId AS VARCHAR(36)) NhanSuId, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId, CAST(DuAnId AS VARCHAR(36)) DuAnId, Loai, SoGio, TongGioThang, GioChuan,
                       ChiPhiLuong, ChiPhiBHCongTy, TongChiPhiThang, DonGiaGio, ChiPhiPhanBo, NguonChiPhi, IsKhoa, CONVERT(VARCHAR(19), NgayTao, 120) NgayTao, NguoiTao
                FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 FOR JSON PATH),
               COALESCE(@iLyDo, CASE @tt WHEN 'UOCTINH' THEN N'Tháng đã qua chưa có bảng lương → ước tính theo đơn giá giờ ' + CONCAT(@nt, '/', @ny)
                                         WHEN 'TAMTINH' THEN N'Bảng lương chưa chi → số tạm tính' ELSE N'Bảng lương đã chi → số thật, khoá' END
                        + CASE WHEN @tt <> 'UOCTINH' AND @soUoc > 0 THEN CONCAT(N' (+', @soUoc, N' người có giờ dự án chưa có lương tháng này: ước tính)') ELSE N'' END),
               @iNguoi;
        IF @kq = 'GHI'
        BEGIN
            DELETE dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang;
            INSERT dbo.DUAN_PHANBO_CHIPHINHANSU (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, TongGioThang, GioChuan,
                   ChiPhiLuong, ChiPhiBHCongTy, TongChiPhiThang, DonGiaGio, ChiPhiPhanBo, NguonChiPhi, IsKhoa, NguoiTao)
            SELECT @iNam, @iThang, NhanSuId, TaiKhoanId, DuAnId, Loai, ISNULL(SoGio, 0), TongGioThang, GioChuan,
                   ChiPhiLuong, ChiPhiBHCongTy, TongChiPhiThang, DonGiaGio, ISNULL(ChiPhiPhanBo, 0), NguonChiPhi,
                   CASE WHEN @tt = 'DACHI' THEN 1 ELSE 0 END, LEFT(@iNguoi, 100)
            FROM #pb;
        END
        ELSE UPDATE dbo.DUAN_PHANBO_CHIPHINHANSU SET IsKhoa = 1 WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0;
        COMMIT;
    END

    /* kết quả */
    IF OBJECT_ID('tempdb..#lda_kq') IS NOT NULL
        INSERT #lda_kq (Nam, Thang, TrangThai, TrangThaiCu, KetQua, TongDuAn, TongDuAnCu, TongBench, SoDuAn, SoNguoi, ThangDonGia, DaKhoa)
        SELECT @iNam, @iThang, @tt, @ttCu, @kq, @tongMoi, @tongCu, @tongBench, (SELECT COUNT(*) FROM #lda_moi WHERE DuAnId IS NOT NULL),
               (SELECT COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) FROM #pb WHERE Loai = 'DUAN'),
               CASE WHEN @ny IS NOT NULL THEN CONCAT(@nt, '/', @ny) END, CASE WHEN @khoa = 1 OR @kq IN ('GHI', 'KHOA') AND @tt = 'DACHI' THEN 1 ELSE 0 END;
    ELSE
        SELECT @iNam Nam, @iThang Thang, @tt TrangThai, @ttCu TrangThaiCu, @kq KetQua, @tongMoi TongDuAn, @tongCu TongDuAnCu, @tongBench TongBench,
               CASE WHEN @ny IS NOT NULL THEN CONCAT(@nt, '/', @ny) END ThangDonGia;
    IF OBJECT_ID('tempdb..#lda_ct') IS NOT NULL
        INSERT #lda_ct (DuAnId, MaDuAn, TenDuAn, SoNguoi, SoGio, TinhLai, DangGhi)
        SELECT COALESCE(m.DuAnId, c.DuAnId), d.MaDuAn, LTRIM(RTRIM(d.TenDuAn)), m.SoNguoi, m.Gio, ISNULL(m.Moi, 0), c.Cu
        FROM #lda_moi m FULL JOIN #lda_cu c ON c.DuAnId = m.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = COALESCE(m.DuAnId, c.DuAnId);
    IF OBJECT_ID('tempdb..#lda_ng') IS NOT NULL
        INSERT #lda_ng (NhanSuId, HoTen, DuAnId, MaDuAn, Loai, SoGio, DonGiaGio, ChiPhi, Nguon)
        SELECT p.NhanSuId, COALESCE(n.HoTen, x.HoTen), p.DuAnId, d.MaDuAn, p.Loai, p.SoGio, p.DonGiaGio, p.ChiPhiPhanBo, p.NguonChiPhi
        FROM #pb p LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
        OUTER APPLY (SELECT TOP (1) t.HoTen FROM dbo.fn_DUAN_TaiKhoanNhanSu() t WHERE t.TaiKhoanId = p.TaiKhoanId) x;
END
GO

/* -------------------------------------------------------------------------------------
   sp_DUAN_LuongDuAn_TuDong — mỗi ngày 1 lần (job gọi 30'/lần): ghi tháng đã qua từ LUONG_DUAN.TuThang, bỏ tháng đã khoá
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LuongDuAn_TuDong
    @iEp    BIT = 0,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ch NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_DUAN');
    IF @ch IS NULL OR ISJSON(@ch) = 0 RETURN;
    IF ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.Bat') AS BIT), 0) = 0 AND @iEp = 0 RETURN;
    DECLARE @homNay VARCHAR(10) = CONVERT(VARCHAR(10), GETDATE(), 23);
    IF @iEp = 0 AND JSON_VALUE(@ch, '$.NgayChay') = @homNay RETURN;
    DECLARE @tu DATE = TRY_CAST(JSON_VALUE(@ch, '$.TuThang') + '-01' AS DATE);
    IF @tu IS NULL RETURN;
    -- ghi ngày chạy trước (lỗi một tháng không làm job chạy lại liên tục)
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(GiaTri, '$.NgayChay', @homNay) WHERE Khoa = 'LUONG_DUAN';

    DECLARE @tao BIT = 0;
    IF OBJECT_ID('tempdb..#lda_kq') IS NULL
    BEGIN
        SET @tao = 1;
        CREATE TABLE #lda_kq (Nam INT, Thang INT, TrangThai VARCHAR(10), TrangThaiCu VARCHAR(10), KetQua VARCHAR(20), TongDuAn DECIMAL(18,0), TongDuAnCu DECIMAL(18,0),
                              TongBench DECIMAL(18,0), SoDuAn INT, SoNguoi INT, ThangDonGia VARCHAR(10), DaKhoa BIT, Loi NVARCHAR(4000));
    END
    DECLARE @m DATE = DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1), @cuoi DATE = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)), @y INT, @t INT;
    WHILE @m <= @cuoi
    BEGIN
        SELECT @y = YEAR(@m), @t = MONTH(@m);
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0 AND IsKhoa = 1)
        BEGIN TRY
            EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = @y, @iThang = @t, @iGhi = 1, @iNguoi = @iNguoi, @iLyDo = NULL;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            INSERT #lda_kq (Nam, Thang, KetQua, Loi) VALUES (@y, @t, 'LOI', ERROR_MESSAGE());
        END CATCH
        SET @m = DATEADD(MONTH, 1, @m);
    END
    IF @tao = 1 SELECT * FROM #lda_kq ORDER BY Nam, Thang;
END
GO

/* -------------------------------------------------------------------------------------
   sp_HR_LUONG_ChiPhiDuAn — cổng JSON phân hệ Lương (Sổ lương › sheet «Lương → chi phí dự án»)
   @ThamSo: {HanhDong, Nam, Thang, LyDo, Id, Bat, TuThang}
   ------------------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_ChiPhiDuAn
    @ThamSo NVARCHAR(MAX) = NULL,
    @Nguoi  NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hd VARCHAR(20) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), '');
    SET @nam = ISNULL(@nam, YEAR(GETDATE()));
    CREATE TABLE #lda_kq (Nam INT, Thang INT, TrangThai VARCHAR(10), TrangThaiCu VARCHAR(10), KetQua VARCHAR(20), TongDuAn DECIMAL(18,0), TongDuAnCu DECIMAL(18,0),
                          TongBench DECIMAL(18,0), SoDuAn INT, SoNguoi INT, ThangDonGia VARCHAR(10), DaKhoa BIT, Loi NVARCHAR(4000));

    IF @hd = 'DS'
    BEGIN
        ;WITH th AS (SELECT TOP (12) ROW_NUMBER() OVER (ORDER BY (SELECT 1)) t FROM sys.all_objects),
        bl AS (SELECT Thang, COUNT(*) SoNguoi, MIN(ISNULL(TrangThaiDuyet, 0)) TTMin FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @nam AND IsDeleted = 0 GROUP BY Thang),
        pb AS (SELECT Thang, SUM(CASE WHEN Loai = 'DUAN' THEN ChiPhiPhanBo ELSE 0 END) TongDuAn, SUM(CASE WHEN Loai <> 'DUAN' THEN ChiPhiPhanBo ELSE 0 END) TongBench,
                      COUNT(DISTINCT CASE WHEN Loai = 'DUAN' THEN DuAnId END) SoDuAn, MAX(CAST(IsKhoa AS INT)) Khoa,
                      MAX(CASE WHEN NguonChiPhi = 'UOCTINH' THEN 1 ELSE 0 END) UocTinh, MAX(NgayTao) NgayGhi
               FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @nam AND IsDeleted = 0 GROUP BY Thang),
        ls AS (SELECT Thang, COUNT(*) SoLan, MAX(Id) IdCuoi FROM dbo.DUAN_PHANBO_CHIPHINHANSU_LS WHERE Nam = @nam GROUP BY Thang)
        SELECT (SELECT (SELECT th.t Thang,
                       CASE WHEN bl.Thang IS NULL THEN N'Chưa có' WHEN bl.TTMin >= 3 THEN N'Đã chi' WHEN bl.TTMin = 2 THEN N'Đã duyệt' ELSE N'Chưa duyệt' END BangLuong,
                       -- [06/12 khuya] cùng quy tắc CT/GHI: khoá → DACHI; tháng đã có bảng lương → TAMTINH (dòng nội suy chỉ là phần bù, cờ CoNoiSuy); chưa có → UOCTINH
                       CASE WHEN pb.Thang IS NULL THEN NULL WHEN pb.Khoa = 1 THEN 'DACHI' WHEN bl.Thang IS NOT NULL THEN 'TAMTINH' ELSE 'UOCTINH' END TrangThai,
                       CAST(ISNULL(pb.UocTinh, 0) AS BIT) CoNoiSuy,
                       CAST(ISNULL(pb.Khoa, 0) AS BIT) DaKhoa, pb.TongDuAn, pb.TongBench, pb.SoDuAn,
                       CONVERT(VARCHAR(16), pb.NgayGhi, 120) NgayGhi, ls.SoLan, l.Nguoi NguoiCuoi, l.LyDo LyDoCuoi,
                       CAST(CASE WHEN DATEFROMPARTS(@nam, th.t, 1) < DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1) THEN 1 ELSE 0 END AS BIT) DaQua
                FROM th LEFT JOIN bl ON bl.Thang = th.t LEFT JOIN pb ON pb.Thang = th.t LEFT JOIN ls ON ls.Thang = th.t
                LEFT JOIN dbo.DUAN_PHANBO_CHIPHINHANSU_LS l ON l.Id = ls.IdCuoi
                ORDER BY th.t FOR JSON PATH, INCLUDE_NULL_VALUES) Dong,
               JSON_QUERY((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_DUAN')) CauHinh
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @hd IN ('CT', 'THU')
    BEGIN
        IF @thang IS NULL THROW 51911, N'Chọn tháng.', 1;
        CREATE TABLE #lda_ct (DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), SoNguoi INT, SoGio FLOAT, TinhLai DECIMAL(18,0), DangGhi DECIMAL(18,0));
        CREATE TABLE #lda_ng (NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), Loai VARCHAR(10), SoGio FLOAT, DonGiaGio DECIMAL(18,2), ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
        DECLARE @che VARCHAR(10) = CASE WHEN @hd = 'THU' THEN 'UOCTINH' END;
        EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = @nam, @iThang = @thang, @iGhi = 0, @iCheDo = @che, @iNguoi = @Nguoi;
        IF @hd = 'THU'
        BEGIN
            -- ĐỐI CHIẾU NỘI SUY: ước tính (giờ × đơn giá tháng trước) ↔ số thật của tháng (Tinh theo bảng lương), chỉ người bảng lương chính thức
            CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
                DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
                TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
                TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
            IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @nam AND Thang = @thang AND IsDeleted = 0)
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @nam, @iThang = @thang, @iGhi = 0;
            SELECT (SELECT JSON_QUERY((SELECT TOP (1) Nam, Thang, ThangDonGia, TongDuAn TongUocTinh,
                           (SELECT SUM(ChiPhiPhanBo) FROM #pb WHERE Loai = 'DUAN' AND NguonChiPhi = 'BANGLUONG') TongThucBangLuong
                    FROM #lda_kq FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) TomTat,
                   (SELECT CAST(COALESCE(u.DuAnId, t.DuAnId) AS VARCHAR(36)) DuAnId, d.MaDuAn, LTRIM(RTRIM(d.TenDuAn)) TenDuAn, u.UocTinh, t.Thuc, u.Gio GioUoc, t.Gio GioThuc
                    FROM (SELECT DuAnId, SUM(ChiPhi) UocTinh, SUM(SoGio) Gio FROM #lda_ng WHERE Loai = 'DUAN' GROUP BY DuAnId) u
                    FULL JOIN (SELECT DuAnId, SUM(ChiPhiPhanBo) Thuc, SUM(SoGio) Gio FROM #pb WHERE Loai = 'DUAN' AND NguonChiPhi = 'BANGLUONG' GROUP BY DuAnId) t ON t.DuAnId = u.DuAnId
                    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = COALESCE(u.DuAnId, t.DuAnId)
                    ORDER BY ISNULL(t.Thuc, 0) + ISNULL(u.UocTinh, 0) DESC FOR JSON PATH) DuAn
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SELECT (SELECT JSON_QUERY((SELECT * FROM #lda_kq FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) TomTat,
               (SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, SoNguoi, SoGio, TinhLai, DangGhi, TinhLai - ISNULL(DangGhi, 0) Chenh
                FROM #lda_ct ORDER BY CASE WHEN DuAnId IS NULL THEN 1 ELSE 0 END, ISNULL(TinhLai, DangGhi) DESC FOR JSON PATH) DuAn,
               (SELECT CAST(NhanSuId AS VARCHAR(36)) NhanSuId, HoTen, CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, Loai, SoGio, DonGiaGio, ChiPhi, Nguon
                FROM #lda_ng ORDER BY HoTen, Loai, MaDuAn FOR JSON PATH) Nguoi
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @hd = 'GHI'
    BEGIN
        IF @thang IS NULL THROW 51911, N'Chọn tháng.', 1;
        EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = @nam, @iThang = @thang, @iGhi = 1, @iNguoi = @Nguoi, @iLyDo = @lyDo;
        SELECT (SELECT JSON_QUERY((SELECT * FROM #lda_kq FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) TomTat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @hd = 'TUDONG'
    BEGIN
        -- Ep = 1 (nút «Chạy ngay», mặc định): chạy dù hôm nay đã chạy / đang tắt · Ep = 0 (job 30'): mỗi ngày 1 lần, theo cờ Bat
        DECLARE @ep BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ep') AS BIT), 1);
        EXEC dbo.sp_DUAN_LuongDuAn_TuDong @iEp = @ep, @iNguoi = @Nguoi;
        SELECT (SELECT (SELECT * FROM #lda_kq ORDER BY Nam, Thang FOR JSON PATH) Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @hd = 'LS'
    BEGIN
        SELECT (SELECT (SELECT Id, Nam, Thang, LanGhi, HanhDong, TrangThaiCu, TrangThai, TongDuAnCu, TongDuAn, SoDongCu, SoDong, LyDo, Nguoi, CONVERT(VARCHAR(16), NgayTao, 120) Ngay,
                       CAST(CASE WHEN DuLieuCu IS NOT NULL THEN 1 ELSE 0 END AS BIT) CoBanCu
                FROM dbo.DUAN_PHANBO_CHIPHINHANSU_LS WHERE Nam = @nam AND (@thang IS NULL OR Thang = @thang)
                ORDER BY Thang DESC, LanGhi DESC FOR JSON PATH) Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @hd = 'PHUCHOI'
    BEGIN
        -- phục hồi bản TRƯỚC một lần ghi (DuLieuCu); tháng đã khoá (đã chi) không phục hồi
        DECLARE @id BIGINT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS BIGINT), @py INT, @pt INT, @du NVARCHAR(MAX);
        SELECT @py = Nam, @pt = Thang, @du = DuLieuCu FROM dbo.DUAN_PHANBO_CHIPHINHANSU_LS WHERE Id = @id;
        IF @py IS NULL THROW 51912, N'Không tìm thấy lần ghi.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @py AND Thang = @pt AND IsDeleted = 0 AND IsKhoa = 1)
            THROW 51913, N'Tháng đã chi (đã khoá) — không đổi số. Chỉ ceo mở khoá ở P&L dự án.', 1;
        DECLARE @lanP INT = ISNULL((SELECT MAX(LanGhi) FROM dbo.DUAN_PHANBO_CHIPHINHANSU_LS WHERE Nam = @py AND Thang = @pt), 0) + 1;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        INSERT dbo.DUAN_PHANBO_CHIPHINHANSU_LS (Nam, Thang, LanGhi, HanhDong, TrangThaiCu, TrangThai, TongDuAnCu, TongDuAn, SoDongCu, SoDong, DuLieuCu, LyDo, Nguoi)
        SELECT @py, @pt, @lanP, 'PHUCHOI', NULL, NULL,
               (SELECT SUM(ChiPhiPhanBo) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @py AND Thang = @pt AND IsDeleted = 0 AND Loai = 'DUAN'),
               (SELECT SUM(ChiPhiPhanBo) FROM OPENJSON(ISNULL(@du, '[]')) WITH (Loai VARCHAR(10), ChiPhiPhanBo DECIMAL(18,0)) WHERE Loai = 'DUAN'),
               (SELECT COUNT(*) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @py AND Thang = @pt AND IsDeleted = 0),
               (SELECT COUNT(*) FROM OPENJSON(ISNULL(@du, '[]'))),
               (SELECT CAST(NhanSuId AS VARCHAR(36)) NhanSuId, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId, CAST(DuAnId AS VARCHAR(36)) DuAnId, Loai, SoGio, TongGioThang, GioChuan,
                       ChiPhiLuong, ChiPhiBHCongTy, TongChiPhiThang, DonGiaGio, ChiPhiPhanBo, NguonChiPhi, IsKhoa, CONVERT(VARCHAR(19), NgayTao, 120) NgayTao, NguoiTao
                FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @py AND Thang = @pt AND IsDeleted = 0 FOR JSON PATH),
               ISNULL(@lyDo, CONCAT(N'Phục hồi bản trước lần ghi #', @id)), @Nguoi;
        DELETE dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @py AND Thang = @pt;
        INSERT dbo.DUAN_PHANBO_CHIPHINHANSU (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, TongGioThang, GioChuan,
               ChiPhiLuong, ChiPhiBHCongTy, TongChiPhiThang, DonGiaGio, ChiPhiPhanBo, NguonChiPhi, IsKhoa, NguoiTao)
        SELECT @py, @pt, NhanSuId, TaiKhoanId, DuAnId, Loai, ISNULL(SoGio, 0), TongGioThang, GioChuan, ChiPhiLuong, ChiPhiBHCongTy, TongChiPhiThang, DonGiaGio,
               ISNULL(ChiPhiPhanBo, 0), NguonChiPhi, 0, LEFT(ISNULL(@Nguoi, 'phuchoi'), 100)
        FROM OPENJSON(ISNULL(@du, '[]')) WITH (NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(10), SoGio FLOAT,
               TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0), TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2),
               ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
        COMMIT;
        SELECT (SELECT JSON_QUERY((SELECT @py Nam, @pt Thang, @lanP LanGhi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) TomTat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @hd = 'CAUHINH'
    BEGIN
        DECLARE @bat BIT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Bat') AS BIT), @tuT VARCHAR(7) = JSON_VALUE(@ThamSo, '$.TuThang');
        IF @tuT IS NOT NULL AND TRY_CAST(@tuT + '-01' AS DATE) IS NULL THROW 51914, N'Từ tháng không hợp lệ (yyyy-MM).', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_DUAN')
            INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('LUONG_DUAN', N'{}', N'Lương nhân viên tham gia dự án → ghi nhận chi phí dự án', LEFT(@Nguoi, 100), GETDATE());
        UPDATE dbo.HT_CAUHINH_CHUNG
        SET GiaTri = JSON_MODIFY(JSON_MODIFY(GiaTri, '$.Bat', CAST(ISNULL(@bat, ISNULL(TRY_CAST(JSON_VALUE(GiaTri, '$.Bat') AS BIT), 1)) AS BIT)),
                                 '$.TuThang', ISNULL(@tuT, JSON_VALUE(GiaTri, '$.TuThang'))),
            NguoiSua = LEFT(@Nguoi, 100), NgaySua = GETDATE()
        WHERE Khoa = 'LUONG_DUAN';
        SELECT (SELECT JSON_QUERY((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'LUONG_DUAN')) CauHinh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 51910, N'Hành động không hợp lệ.', 1;
END
GO

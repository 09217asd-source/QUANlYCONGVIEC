/* diem_tichluy_chuyencan_06-12.sql — Đặc tả «MODULE TÍNH ĐIỂM TÍCH LUỸ NHÂN SỰ HÀNG THÁNG» (chủ dự án 06/12/2026)
   Nền có sẵn (phase 20): điểm tháng 100 ± tiêu chí (sp_DIEMTHANG_Tinh, thang điểm HR_DANHGIA_CAUHINH Ma DIEMTHANG có PHIÊN BẢN + NGÀY HIỆU LỰC),
   điểm tích luỹ = giờ công đã duyệt × điểm tháng / 100 → chia quỹ thưởng cuối năm. Tệp này bổ sung theo đặc tả:
   1. Phạm vi: ceo + người không hưởng lương (ngoài diện trả lương tháng: HR_TRALUONG_THANG / bảng lương + lương khoán kỳ gần nhất) MIỄN tính điểm
      ($.mienTru); họ vẫn được đếm khi chia giờ duyệt.  → dbo.fn_HR_DienTraLuongThang
   2. Giờ công người duyệt = Σ giờ được duyệt của việc ÷ số người trực tiếp duyệt + giờ tự làm (dbo.fn_CV_GioDuyetBQNgay — tệp DOCUMENTS/CongViec/canhbao_thieu_giocong_06-12.sql).
   3. Chuyên cần theo ngày: ≥ giờ chuẩn +1, < chuẩn −1 (giờ tự làm phải ghi trước 24:00; giờ duyệt đối soát lùi T+1), bỏ cuối tuần / lễ / phép / công tác / làm từ xa;
      trần cộng RIÊNG +10/tháng → tối đa 130. Lưu từng ngày ở dbo.HR_DIEMCHUYENCAN_NGAY (điểm lần đầu + số lần tính lại), chấm bởi dbo.sp_DIEMCHUYENCAN_Chot
      (gọi tự động đầu sp_DIEMTHANG_Tinh, tối đa 1 lần/giờ; cửa sổ = đầu tháng trước → hôm qua).
   4. Xếp loại A ≥ 105 · B ≥ 90 · C ≥ 75 · D ≥ 60 · F < 60 / điểm liệt; lỗi chỉ đếm lỗi thật; trả về không phạt kép với lỗi cùng ngày; «không lỗi» chỉ việc có nghiệm thu
      độc lập + độ khó ≥ trung bình; việc gấp = OT hoặc mức ưu tiên ≥ $.otUuTienTu.
   5. Thang điểm PHIÊN BẢN MỚI (hiệu lực 01/01/2026 — chủ dự án 06/12 tối: mặc định áp dụng từ đầu năm; phiên bản cũ có ngày hiệu lực sau đó bị tắt IsActived=0) chứa toàn bộ số liệu trên — sửa số liệu + ngày áp dụng ở Cấu hình hệ thống › Cấu hình chung
      hoặc Điểm đánh giá › Thang điểm (phiên bản đã dùng tính điểm thì tự tạo phiên bản mới). Tháng dùng phiên bản cũ → số y như trước.
   Chạy SAU canhbao_thieu_giocong_06-12.sql (bản 06/12 tối có fn_CV_GioDuyetBQNgay + Kieu CHAMDIEM). Sao lưu: _saoluu_diem_tichluy_ngay_truoc_06-12.sql.
   Idempotent. Trạng thái: ĐÃ CHẠY DEV 06/12 tối · ĐÃ CHẠY PROD 06/12 khuya (chủ dự án «Chạy PROD»; md5 10/10 đối tượng PROD = DEV; sao lưu _bk_HR_DANHGIA_CAUHINH_20261206, _bk_HR_DIEMTHANG_20261206, _bk_HETHONG_HUONGDAN_20261206). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_DIEMCHUYENCAN_NGAY (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HR_DIEMCHUYENCAN_NGAY_Id DEFAULT NEWID() CONSTRAINT PK_HR_DIEMCHUYENCAN_NGAY PRIMARY KEY NONCLUSTERED,
        TaiKhoanId UNIQUEIDENTIFIER NOT NULL,
        Ngay DATE NOT NULL,
        Diem DECIMAL(9,2) NOT NULL,              -- +điểm đủ giờ / −điểm thiếu giờ / 0 trong dung sai (số hiện hành)
        DiemLanDau DECIMAL(9,2) NOT NULL,        -- điểm lần chấm đầu tiên (đối soát lùi)
        Chuan DECIMAL(9,2) NOT NULL,             -- giờ chuẩn ngày (đã trừ phép theo giờ)
        Gio DECIMAL(9,2) NOT NULL,               -- giờ ghi nhận = tự làm (ghi đúng hạn) + phần duyệt
        GioTuLam DECIMAL(9,2) NOT NULL,
        GioDuyet DECIMAL(9,2) NOT NULL,
        GioGhiMuon DECIMAL(9,2) NOT NULL CONSTRAINT DF_HR_DIEMCHUYENCAN_NGAY_GGM DEFAULT 0,   -- giờ tự làm ghi sau 24:00 (không tính)
        CauHinhId UNIQUEIDENTIFIER NULL, PhienBan INT NULL,
        SoLanTinhLai INT NOT NULL CONSTRAINT DF_HR_DIEMCHUYENCAN_NGAY_SL DEFAULT 0,
        NgayTao DATETIME NOT NULL CONSTRAINT DF_HR_DIEMCHUYENCAN_NGAY_NT DEFAULT GETDATE(),
        NgayTinh DATETIME NULL
    );
    CREATE UNIQUE CLUSTERED INDEX UX_HR_DIEMCHUYENCAN_NGAY ON dbo.HR_DIEMCHUYENCAN_NGAY (Ngay, TaiKhoanId);
    CREATE INDEX IX_HR_DIEMCHUYENCAN_NGAY_TK ON dbo.HR_DIEMCHUYENCAN_NGAY (TaiKhoanId, Ngay) INCLUDE (Diem, Gio, Chuan);
END
GO
IF OBJECT_ID('dbo.HR_DIEMCHUYENCAN_CHOT', 'U') IS NULL
    CREATE TABLE dbo.HR_DIEMCHUYENCAN_CHOT (Id INT NOT NULL CONSTRAINT PK_HR_DIEMCHUYENCAN_CHOT PRIMARY KEY, LanChay DATETIME NULL, TuNgay DATE NULL, DenNgay DATE NULL,
                                            ThoiGianMs INT NULL, Loi NVARCHAR(4000) NULL);
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DIEMCHUYENCAN_CHOT WHERE Id = 1) INSERT dbo.HR_DIEMCHUYENCAN_CHOT (Id, LanChay) VALUES (1, '20000101');
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_DienTraLuongThang (@Nam INT, @Thang INT)
RETURNS TABLE
AS
/* 06/12/2026 — tài khoản thuộc diện TRẢ LƯƠNG của tháng (như THONGKESOGIOCONGService.LocNguoiTraLuong, không xét chấm công):
   HR_TRALUONG_THANG của tháng nếu tháng đó có; không thì bảng lương HR_BANGLUONG_THANG + lương khoán HR_LUONGKHOAN_THANG kỳ gần nhất ≤ tháng.
   Nối tài khoản: TAIKHOAN.NhanSuId, thiếu mới UserName = MaNhanSu. Dùng để miễn tính điểm người không hưởng lương. */
RETURN
WITH k AS (SELECT @Nam * 12 + @Thang AS K),
tl AS (SELECT t.NhanSuId FROM dbo.HR_TRALUONG_THANG t, k WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Nam * 12 + t.Thang = k.K AND t.NhanSuId IS NOT NULL),
ns AS (
    SELECT NhanSuId FROM tl
    UNION
    SELECT b.NhanSuId FROM dbo.HR_BANGLUONG_THANG b, k
    WHERE NOT EXISTS (SELECT 1 FROM tl) AND ISNULL(b.IsDeleted, 0) = 0 AND b.NhanSuId IS NOT NULL
      AND b.Nam * 12 + b.Thang = (SELECT MAX(x.Nam * 12 + x.Thang) FROM dbo.HR_BANGLUONG_THANG x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Nam * 12 + x.Thang <= k.K)
    UNION
    SELECT b.NhanSuId FROM dbo.HR_LUONGKHOAN_THANG b, k
    WHERE NOT EXISTS (SELECT 1 FROM tl) AND ISNULL(b.IsDeleted, 0) = 0 AND b.NhanSuId IS NOT NULL
      AND b.Nam * 12 + b.Thang = (SELECT MAX(x.Nam * 12 + x.Thang) FROM dbo.HR_LUONGKHOAN_THANG x WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.Nam * 12 + x.Thang <= k.K)
)
SELECT DISTINCT TK.Id AS TaiKhoanId
FROM ns
JOIN dbo.TAIKHOAN TK ON TK.IsDeleted = 0 AND ISNULL(TK.IsActived, 1) = 1
     AND (TK.NhanSuId = ns.NhanSuId
          OR (NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t2 WHERE t2.NhanSuId = ns.NhanSuId AND t2.IsDeleted = 0 AND ISNULL(t2.IsActived, 1) = 1)
              AND TK.UserName = (SELECT TOP 1 n.MaNhanSu FROM dbo.THONGTINNHANSU n WHERE n.Id = ns.NhanSuId)));
GO

CREATE OR ALTER PROCEDURE dbo.sp_DIEMCHUYENCAN_Chot
    @iEp BIT = 0,              -- 1 = chạy ngay (bỏ giới hạn 1 lần/giờ)
    @iTuNgay DATE = NULL       -- mặc định: đầu tháng trước (đối soát lùi)
AS
BEGIN
    /* 06/12/2026 — chấm điểm chuyên cần giờ công các ngày đã qua (đến hôm qua, giờ VN) cho mọi người trong diện → dbo.HR_DIEMCHUYENCAN_NGAY.
       Ngày nào thuộc phiên bản thang điểm có $.chuyenCan.bat = true mới chấm. Không ném lỗi (ghi vào HR_DIEMCHUYENCAN_CHOT.Loi), không trả kết quả. */
    SET NOCOUNT ON; SET XACT_ABORT OFF;
    DECLARE @nay DATE = CAST(DATEADD(HOUR, 7, SYSUTCDATETIME()) AS DATE);
    DECLARE @den DATE = DATEADD(DAY, -1, @nay);
    DECLARE @tu DATE = ISNULL(@iTuNgay, DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)));
    DECLARE @dau DATE = (SELECT MIN(HieuLucTu) FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1
                         AND ISJSON(ThamSoJson) = 1 AND JSON_VALUE(ThamSoJson, '$.chuyenCan.bat') = 'true');
    IF @dau IS NULL RETURN;
    IF @tu < @dau SET @tu = @dau;
    IF DATEDIFF(DAY, @tu, @den) > 70 SET @tu = DATEADD(DAY, -70, @den);
    IF @tu > @den RETURN;
    -- giành lượt chạy (nguyên tử): tối đa 1 lần / 60 phút trừ khi @iEp = 1
    UPDATE dbo.HR_DIEMCHUYENCAN_CHOT SET LanChay = GETDATE(), TuNgay = @tu, DenNgay = @den, Loi = NULL
    WHERE Id = 1 AND (@iEp = 1 OR LanChay IS NULL OR LanChay < DATEADD(MINUTE, -60, GETDATE()));
    IF @@ROWCOUNT = 0 RETURN;
    DECLARE @t0 DATETIME2 = SYSDATETIME(), @ts NVARCHAR(200) = (SELECT 'CHAMDIEM' Kieu, @tu TuNgay, @den DenNgay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    BEGIN TRY
        EXEC dbo.sp_CV_ThieuGioCong @ThamSo = @ts, @iUserName = 'he-thong';
        UPDATE dbo.HR_DIEMCHUYENCAN_CHOT SET ThoiGianMs = DATEDIFF(MILLISECOND, @t0, SYSDATETIME()) WHERE Id = 1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() = -1 ROLLBACK;
        UPDATE dbo.HR_DIEMCHUYENCAN_CHOT SET Loi = LEFT(CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 4000), ThoiGianMs = DATEDIFF(MILLISECOND, @t0, SYSDATETIME()) WHERE Id = 1;
    END CATCH
END
GO

/* 06/12/2026 (lần 3) — đặc tả «Tính điểm tích luỹ nhân sự hàng tháng» của chủ dự án (thang điểm phiên bản có khoá mới; phiên bản cũ → số y như trước):
   · CHUYÊN CẦN giờ công theo ngày ($.chuyenCan.bat, dbo.HR_DIEMCHUYENCAN_NGAY do sp_DIEMCHUYENCAN_Chot chấm): tiêu chí CHUYENCAN cộng (trần RIÊNG $.cong CHUYENCAN.tran, mặc định 10,
     KHÔNG chung trần tranCong) / trừ ($.tru CHUYENCAN) → tối đa 100 + 20 + 10 = 130.
   · Miễn tính điểm ($.mienTru.ceo / .ngoaiDienLuong): ceo và người ngoài diện trả lương tháng (dbo.fn_HR_DienTraLuongThang) không có điểm tháng (dòng chưa chốt của họ bị xoá).
   · Lỗi chỉ đếm lỗi thật ($.loiChiTinhLoiThat: LOI.IsCoLoi = 1); trả về không trừ trùng khi cùng ngày việc đã có lỗi báo về ($.traVeTachLoi).
   · Không lỗi chỉ xét việc có nghiệm thu độc lập + độ khó ≥ $.khongLoi.doKhoToiThieu ($.khongLoi.canNghiemThu); việc gấp = OT hoặc MucUuTien ≥ $.otUuTienTu.
   Bản trước: _saoluu_diem_tichluy_ngay_truoc_06-12.sql */

/* 06/12/2026 (lần 2) — thêm tiêu chí LOI_CUOITHANG: mỗi lỗi việc chốt cuối tháng (sp_CV_CUOITHANG, fn_CV_CUOITHANG_LoiThang) của người phụ trách
   trừ điểm theo thang điểm ($.tru ma LOI_CUOITHANG; chưa khai báo → −2/lỗi, trần 10 — fn_CV_CUOITHANG_MucTru). Không lỗi → số y như bản trước.
   Bản trước: _saoluu_loi_cuoithang_tru_diem_truoc_06-12.sql */
/* 06/12/2026 — thêm CHẤM SAO công việc (DUAN_CONGVIEC_SAO, fn_QCV_SAO_Bang): sao Kết quả → tiêu chí KETQUA_SAO (bình quân theo giờ, nội suy,
   cộng trong trần tranCong / trừ thẳng); sao Độ khó → hệ số nhân giờ tích luỹ (GioQD). Không có sao → số y như bản cũ. Bản cũ: _saoluu_sp_DIEMTHANG_Tinh_truoc_06-12.sql
   ---------- 4. Tính điểm tháng (tất cả hoặc 1 người). Tháng đã chốt thì không tính lại. @iGhi = 0 chỉ xem trước. ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_Tinh
    @iNam int, @iThang int, @iTaiKhoanId uniqueidentifier = NULL, @iGhi bit = 1
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    -- 06/12/2026: chấm chuyên cần các ngày đã qua (tối đa 1 lần/giờ; lỗi không chặn tính điểm)
    IF @iGhi = 1 AND OBJECT_ID('dbo.sp_DIEMCHUYENCAN_Chot', 'P') IS NOT NULL EXEC dbo.sp_DIEMCHUYENCAN_Chot;
    DECLARE @tu date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @den date = EOMONTH(@tu), @denEx datetime = DATEADD(DAY, 1, CAST(EOMONTH(@tu) AS datetime));
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @chId uniqueidentifier, @pb int, @js nvarchar(max);
    SELECT @chId = Id, @pb = PhienBan, @js = ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den);
    IF @js IS NULL THROW 52001, N'Chưa có thang điểm DIEMTHANG hiệu lực cho tháng này.', 1;

    DECLARE @goc decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemGoc'),100), @tranCong decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tranCong'),20),
            @min decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemToiThieu'),0), @tyLe bit = CASE WHEN JSON_VALUE(@js,'$.chuanHoa') = 'TYLE' THEN 1 ELSE 0 END,
            @dmg decimal(9,4) = ISNULL(JSON_VALUE(@js,'$.tichLuy.diemMoiGio'),1), @nhan bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.nhanHeSo') = 'false' THEN 0 ELSE 1 END,
            @chiDuyet bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.chiGioDaDuyet') = 'false' THEN 0 ELSE 1 END,
            @knNgay int = ISNULL(JSON_VALUE(@js,'$.khieuNaiNgay'),5);
    DECLARE @tc TABLE (Nhom varchar(4), Ma varchar(30), Diem decimal(9,2), TranDiem decimal(9,2) NULL, Nguon varchar(20));
    INSERT INTO @tc SELECT 'CONG', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.cong') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    INSERT INTO @tc SELECT 'TRU', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    DECLARE @loi1 decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tru[2].diemMucDo."1"'), 3);
    SELECT @loi1 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."1"') AS decimal(9,2)), 3) FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    DECLARE @loi2 decimal(9,2) = 2, @loi3 decimal(9,2) = 1;
    SELECT @loi2 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."2"') AS decimal(9,2)), 2), @loi3 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."3"') AS decimal(9,2)), 1)
    FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    -- 06/12/2026: bảng quy đổi sao (thang điểm $.saoDanhGia, thiếu thì mặc định); $.saoDanhGia.bat = false để tắt
    DECLARE @saoBat bit = CASE WHEN JSON_VALUE(@js,'$.saoDanhGia.bat') = 'false' THEN 0 ELSE 1 END;
    DECLARE @saoKQ TABLE (Sao int PRIMARY KEY, Diem decimal(9,4)); DECLARE @saoDK TABLE (Sao int PRIMARY KEY, HeSo decimal(9,4));
    INSERT INTO @saoKQ SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'ketQua';
    INSERT INTO @saoDK SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'doKho';
    -- 06/12/2026: mức trừ lỗi việc cuối tháng (thang điểm $.tru LOI_CUOITHANG; thiếu → 2 điểm/lỗi, trần 10; điểm 0 = tắt)
    DECLARE @lctDiem decimal(9,2), @lctTran decimal(9,2);
    SELECT @lctDiem = DiemMoiLoi, @lctTran = TranDiem FROM dbo.fn_CV_CUOITHANG_MucTru(@den);
    -- 06/12/2026 (lần 3): khoá mới của thang điểm — thiếu khoá = như cũ
    DECLARE @ccBat bit = CASE WHEN JSON_VALUE(@js,'$.chuyenCan.bat') = 'true' THEN 1 ELSE 0 END,
            @mienCeo bit = CASE WHEN JSON_VALUE(@js,'$.mienTru.ceo') = 'true' THEN 1 ELSE 0 END,
            @mienLuong bit = CASE WHEN JSON_VALUE(@js,'$.mienTru.ngoaiDienLuong') = 'true' THEN 1 ELSE 0 END,
            @loiThat bit = CASE WHEN JSON_VALUE(@js,'$.loiChiTinhLoiThat') = 'true' THEN 1 ELSE 0 END,
            @tvTachLoi bit = CASE WHEN JSON_VALUE(@js,'$.traVeTachLoi') = 'true' THEN 1 ELSE 0 END,
            @klDoKho int = TRY_CAST(JSON_VALUE(@js,'$.khongLoi.doKhoToiThieu') AS int),
            @klNghiemThu bit = CASE WHEN JSON_VALUE(@js,'$.khongLoi.canNghiemThu') = 'true' THEN 1 ELSE 0 END,
            @otUuTien int = TRY_CAST(JSON_VALUE(@js,'$.otUuTienTu') AS int);
    DECLARE @ccTranCong decimal(9,2) = 10, @ccTranTru decimal(9,2) = NULL;
    SELECT @ccTranCong = TranDiem FROM @tc WHERE Nhom = 'CONG' AND Ma = 'CHUYENCAN';
    SELECT @ccTranTru = TranDiem FROM @tc WHERE Nhom = 'TRU' AND Ma = 'CHUYENCAN';

    /* Người được tính: có việc hoàn thành / giờ công / chấm tay trong tháng (hoặc chỉ 1 người) */
    CREATE TABLE #ng (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256), NhanSuId uniqueidentifier);
    INSERT INTO #ng
    SELECT t.Id, t.UserName, t.NhanSuId FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted,0) = 0 AND (@iTaiKhoanId IS NULL OR t.Id = @iTaiKhoanId)
      AND (@iTaiKhoanId IS NOT NULL
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = t.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0)
        OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY m WHERE m.TaiKhoanId = t.Id AND m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0)
        -- 06/12/2026: có lỗi việc cuối tháng của kỳ này
        OR (@lctDiem > 0 AND EXISTS (SELECT 1 FROM dbo.fn_CV_CUOITHANG_LoiThang(@iNam, @iThang) l WHERE l.NguoiId = t.Id))
        -- 06/12/2026: có điểm chuyên cần trong tháng
        OR (@ccBat = 1 AND OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_DIEMCHUYENCAN_NGAY c WHERE c.TaiKhoanId = t.Id AND c.Ngay BETWEEN @tu AND @den)));
    -- 06/12/2026: miễn tính điểm — ceo / ngoài diện trả lương tháng; dòng điểm CHƯA chốt của họ bị xoá khi ghi
    CREATE TABLE #mien (TaiKhoanId uniqueidentifier PRIMARY KEY);
    INSERT INTO #mien SELECT n.TaiKhoanId FROM #ng n
    WHERE (@mienCeo = 1 AND dbo.fn_HT_LaCeo(n.UserName) = 1)
       OR (@mienLuong = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_DienTraLuongThang(@iNam, @iThang) x WHERE x.TaiKhoanId = n.TaiKhoanId));
    DELETE n FROM #ng n JOIN #mien m ON m.TaiKhoanId = n.TaiKhoanId;
    -- tháng đã chốt: bỏ qua
    DELETE n FROM #ng n JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = n.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 1;

    /* Việc hoàn thành trong tháng (không tính việc "Nhập liệu" tự sinh — luôn đúng hạn) */
    CREATE TABLE #cv (TaiKhoanId uniqueidentifier, CongViecId uniqueidentifier, Tre int NULL, CoLoi bit, CoOT bit, SaoKQ tinyint NULL, TrongSo decimal(12,2) NULL, XetKL bit NOT NULL DEFAULT 1);
    INSERT INTO #cv (TaiKhoanId, CongViecId, Tre, CoLoi, CoOT)
    SELECT c.NguoiThucHienId, c.Id,
           CASE WHEN c.DuKienDenNgay IS NULL THEN NULL ELSE DATEDIFF(DAY, CAST(c.DuKienDenNgay AS date), CAST(ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) AS date)) END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0 AND (@loiThat = 0 OR l.IsCoLoi = 1)) THEN 1 ELSE 0 END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.IsOT = 1 AND ISNULL(d.SoGioCong,0) > 0) OR c.MucUuTien >= @otUuTien THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ng n ON n.TaiKhoanId = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6
      AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);
    -- 06/12/2026 (lần 3): «Không lỗi» chỉ xét việc có nghiệm thu độc lập (người duyệt HT / người kiểm tra khác người thực hiện) và độ khó ≥ ngưỡng (chưa chấm độ khó = trung bình 3★)
    IF @klNghiemThu = 1 OR @klDoKho IS NOT NULL
        UPDATE x SET XetKL = CASE WHEN (@klDoKho IS NULL OR ISNULL((SELECT TOP 1 s.DoKho FROM dbo.DUAN_CONGVIEC_SAO s WHERE s.CongViecId = x.CongViecId AND s.DoKho BETWEEN 1 AND 5), 3) >= @klDoKho)
                                     AND (@klNghiemThu = 0
                                          OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT h WHERE h.CongViecId = x.CongViecId AND h.NgayDuyet IS NOT NULL AND h.NguoiDuyetThucTeId <> x.TaiKhoanId)
                                          OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = x.CongViecId AND c.NguoiKiemTraId IS NOT NULL AND c.NguoiKiemTraId <> x.TaiKhoanId)) THEN 1 ELSE 0 END
        FROM #cv x;
    -- 06/12/2026: sao Kết quả của việc + trọng số = giờ người thực hiện đã ghi cho việc (không có giờ → 1)
    UPDATE x SET SaoKQ = s.KetQua,
           TrongSo = ISNULL(NULLIF((SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ng n ON n.UserName = d.NguoiTao
                                    WHERE d.CongViecId = x.CongViecId AND n.TaiKhoanId = x.TaiKhoanId AND ISNULL(d.IsDeleted,0) = 0), 0), 1)
    FROM #cv x JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = x.CongViecId
    WHERE @saoBat = 1 AND s.KetQua BETWEEN 1 AND 5;

    /* Số liệu tự động theo người */
    CREATE TABLE #sl (TaiKhoanId uniqueidentifier PRIMARY KEY, SoViec int, SoCoHan int, DungHan int, SomHan int, Tre13 int, Tre3 int, KhongLoi int, OT int,
                      Loi1 int, Loi2 int, Loi3 int, TraVe int, QuaHan int, NoiQuy int, NgayNghi decimal(9,2) NULL, GioChoDuyet decimal(12,2) NULL,
                      SoViecSao int NULL, SaoKQTB decimal(9,2) NULL, SoXetKL int NULL, CcNgayDu int NULL, CcNgayThieu int NULL, CcDiem decimal(9,2) NULL);
    INSERT INTO #sl (TaiKhoanId, SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet)
    SELECT n.TaiKhoanId,
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre IS NOT NULL),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre < 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre BETWEEN 1 AND 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre > 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoLoi = 0 AND x.XetKL = 1),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoOT = 1),
        -- lỗi ghi nhận trong tháng trên việc của người này, theo mức độ (1 nghiêm trọng · 2 bình thường · 3 không nghiêm trọng)
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND l.MucDoId = 1),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND ISNULL(l.MucDoId,2) = 2),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND l.MucDoId = 3),
        -- trả về: chờ duyệt (4) → đang làm/đã giao/lỗi (2,3,5) trong lịch sử
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2,3,5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx
            -- 06/12/2026: không trừ trùng — cùng ngày việc đã có lỗi báo về (tiêu chí LOI) thì lần trả về này không tính
            AND (@tvTachLoi = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0 AND l.IsCoLoi = 1
                                                       AND l.NgayTao >= CAST(h.CreatedDate AS date) AND l.NgayTao < DATEADD(DAY, 1, CAST(h.CreatedDate AS date))))),
        -- quá hạn không báo cáo: việc chưa hoàn thành, hạn rơi trong tháng (đã qua), không có dòng báo cáo nào từ ngày hạn
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId NOT IN (6) AND c.DuKienDenNgay IS NOT NULL
            AND CAST(c.DuKienDenNgay AS date) BETWEEN @tu AND CASE WHEN @den < @homNay THEN @den ELSE DATEADD(DAY,-1,@homNay) END
            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayTao >= CAST(c.DuKienDenNgay AS date))),
        -- nội quy: bảng chấm công tháng
        ISNULL((SELECT TOP 1 CASE WHEN b.CoViPhamNoiQuy = 1 THEN 1 ELSE 0 END FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0), 0),
        (SELECT TOP 1 ISNULL(b.SoNgayPhepNam,0) + ISNULL(b.SoNgayPhepKhongLuong,0) FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0),
        -- giờ công chưa duyệt trong tháng (chưa vào điểm tích luỹ khi cấu hình chỉ tính giờ đã duyệt)
        (SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = n.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.DuyetGio,0) <> 1 AND ISNULL(d.SoGioCong,0) > 0)
    FROM #ng n;
    UPDATE s SET SoXetKL = (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = s.TaiKhoanId AND x.XetKL = 1) FROM #sl s;
    UPDATE s SET SoViecSao = a.n, SaoKQTB = a.tb
    FROM #sl s JOIN (SELECT TaiKhoanId, COUNT(*) n, CAST(SUM(SaoKQ * TrongSo) / SUM(TrongSo) AS decimal(9,2)) tb FROM #cv WHERE SaoKQ IS NOT NULL GROUP BY TaiKhoanId) a ON a.TaiKhoanId = s.TaiKhoanId;

    /* Điểm từng tiêu chí tự động. TYLE: nhóm cộng = tỷ lệ việc đạt × trần; nhóm trừ: theo lần × điểm, có trần. */
    CREATE TABLE #d (TaiKhoanId uniqueidentifier, Nhom varchar(4), Ma varchar(30), SoLan decimal(9,2), Diem decimal(9,2));
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'CONG', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0
                WHEN @tyLe = 1 THEN ROUND(CASE WHEN v.MauSo > 0 THEN v.SoLan * 1.0 / v.MauSo ELSE 0 END * ISNULL(t.TranDiem, t.Diem * v.SoLan), 2)
                ELSE CASE WHEN t.TranDiem IS NULL THEN t.Diem * v.SoLan WHEN t.Diem * v.SoLan > t.TranDiem THEN t.TranDiem ELSE t.Diem * v.SoLan END END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'DUNGHAN' THEN s.DungHan WHEN 'SOMHAN' THEN s.SomHan WHEN 'KHONGLOI' THEN s.KhongLoi WHEN 'OT' THEN s.OT ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'DUNGHAN' THEN s.SoCoHan WHEN 'SOMHAN' THEN s.SoCoHan WHEN 'KHONGLOI' THEN ISNULL(s.SoXetKL, s.SoViec) ELSE s.SoViec END MauSo) v
    WHERE t.Nhom = 'CONG' AND t.Nguon = 'TUDONG';
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'TRU', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0 WHEN t.TranDiem IS NOT NULL AND v.Diem > t.TranDiem THEN t.TranDiem ELSE v.Diem END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'TRE13' THEN s.Tre13 WHEN 'TRE3' THEN s.Tre3 WHEN 'LOI' THEN s.Loi1 + s.Loi2 + s.Loi3 WHEN 'TRAVE' THEN s.TraVe WHEN 'QUAHAN' THEN s.QuaHan WHEN 'NOIQUY' THEN s.NoiQuy ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'LOI' THEN s.Loi1 * @loi1 + s.Loi2 * @loi2 + s.Loi3 * @loi3
                                  WHEN 'TRE13' THEN s.Tre13 * t.Diem WHEN 'TRE3' THEN s.Tre3 * t.Diem WHEN 'TRAVE' THEN s.TraVe * t.Diem
                                  WHEN 'QUAHAN' THEN s.QuaHan * t.Diem WHEN 'NOIQUY' THEN s.NoiQuy * t.Diem ELSE 0 END Diem) v
    WHERE t.Nhom = 'TRU' AND t.Nguon IN ('TUDONG','CHAMCONG');
    -- 06/12/2026: KETQUA_SAO — sao Kết quả bình quân theo giờ, nội suy giữa 2 mức sao (vd 4,5★ = giữa +2 và +5); dương vào nhóm cộng (chung trần), âm vào nhóm trừ
    INSERT INTO #d
    SELECT s.TaiKhoanId, CASE WHEN v.Diem < 0 THEN 'TRU' ELSE 'CONG' END, 'KETQUA_SAO', s.SoViecSao, ABS(v.Diem)
    FROM #sl s JOIN @saoKQ a ON a.Sao = FLOOR(s.SaoKQTB) LEFT JOIN @saoKQ b ON b.Sao = a.Sao + 1
    CROSS APPLY (SELECT CAST(ROUND(a.Diem + (s.SaoKQTB - a.Sao) * (ISNULL(b.Diem, a.Diem) - a.Diem), 2) AS decimal(9,2)) Diem) v
    WHERE s.SoViecSao > 0;
    -- 06/12/2026: LOI_CUOITHANG — mỗi lỗi việc chốt cuối tháng (kỳ = tháng điểm) × điểm/lỗi, có trần; miễn trừ / điều chỉnh TC:TRU:LOI_CUOITHANG như tiêu chí khác
    INSERT INTO #d
    SELECT n.TaiKhoanId, 'TRU', 'LOI_CUOITHANG', l.SoLoi,
           CASE WHEN @lctTran IS NOT NULL AND l.SoLoi * @lctDiem > @lctTran THEN @lctTran ELSE l.SoLoi * @lctDiem END
    FROM #ng n JOIN dbo.fn_CV_CUOITHANG_LoiThang(@iNam, @iThang) l ON l.NguoiId = n.TaiKhoanId
    WHERE @lctDiem > 0 AND l.SoLoi > 0;
    -- 06/12/2026 (lần 3): CHUYÊN CẦN giờ công theo ngày — cộng (trần riêng, không chung tranCong) / trừ
    IF @ccBat = 1 AND OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY') IS NOT NULL
    BEGIN
        UPDATE s SET CcNgayDu = x.Du, CcNgayThieu = x.Thieu, CcDiem = x.Tong
        FROM #sl s JOIN (SELECT TaiKhoanId, SUM(CASE WHEN Diem > 0 THEN 1 ELSE 0 END) Du, SUM(CASE WHEN Diem < 0 THEN 1 ELSE 0 END) Thieu, SUM(Diem) Tong
                         FROM dbo.HR_DIEMCHUYENCAN_NGAY WHERE Ngay BETWEEN @tu AND @den GROUP BY TaiKhoanId) x ON x.TaiKhoanId = s.TaiKhoanId;
        INSERT INTO #d
        SELECT c.TaiKhoanId, 'CONG', 'CHUYENCAN', SUM(CASE WHEN c.Diem > 0 THEN 1 ELSE 0 END),
               CASE WHEN @ccTranCong IS NOT NULL AND SUM(CASE WHEN c.Diem > 0 THEN c.Diem ELSE 0 END) > @ccTranCong THEN @ccTranCong ELSE SUM(CASE WHEN c.Diem > 0 THEN c.Diem ELSE 0 END) END
        FROM dbo.HR_DIEMCHUYENCAN_NGAY c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
        WHERE c.Ngay BETWEEN @tu AND @den GROUP BY c.TaiKhoanId HAVING SUM(CASE WHEN c.Diem > 0 THEN 1 ELSE 0 END) > 0;
        INSERT INTO #d
        SELECT c.TaiKhoanId, 'TRU', 'CHUYENCAN', SUM(CASE WHEN c.Diem < 0 THEN 1 ELSE 0 END),
               CASE WHEN @ccTranTru IS NOT NULL AND SUM(CASE WHEN c.Diem < 0 THEN -c.Diem ELSE 0 END) > @ccTranTru THEN @ccTranTru ELSE SUM(CASE WHEN c.Diem < 0 THEN -c.Diem ELSE 0 END) END
        FROM dbo.HR_DIEMCHUYENCAN_NGAY c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
        WHERE c.Ngay BETWEEN @tu AND @den GROUP BY c.TaiKhoanId HAVING SUM(CASE WHEN c.Diem < 0 THEN 1 ELSE 0 END) > 0;
    END

    /* Chấm tay trong tháng: CONG/TRU (áp trần theo tiêu chí), MIEN (hoàn điểm trừ), PL (Phụ lục I), LIET */
    CREATE TABLE #m (TaiKhoanId uniqueidentifier, Loai varchar(10), TieuChi varchar(30), SoLan int, Diem decimal(9,2));
    INSERT INTO #m SELECT m.TaiKhoanId, m.Loai, m.TieuChi, SUM(m.SoLan), SUM(m.Diem) FROM dbo.HR_DIEMTHANG_CHAMTAY m JOIN #ng n ON n.TaiKhoanId = m.TaiKhoanId
    WHERE m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0 GROUP BY m.TaiKhoanId, m.Loai, m.TieuChi;
    INSERT INTO #d
    SELECT m.TaiKhoanId, CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END, m.TieuChi, m.SoLan,
           CASE WHEN t.TranDiem IS NOT NULL AND ABS(m.Diem) > t.TranDiem THEN t.TranDiem ELSE ABS(m.Diem) END
    FROM #m m LEFT JOIN @tc t ON t.Ma = m.TieuChi AND t.Nhom = CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END
    WHERE m.Loai IN ('CONG','TRU');
    -- miễn trừ: giảm điểm trừ tự động của tiêu chí tương ứng (không âm)
    UPDATE d SET Diem = CASE WHEN d.Diem - m.Diem < 0 THEN 0 ELSE d.Diem - m.Diem END
    FROM #d d JOIN #m m ON m.TaiKhoanId = d.TaiKhoanId AND m.Loai = 'MIEN' AND m.TieuChi = d.Ma AND d.Nhom = 'TRU';

    /* Điều chỉnh của lãnh đạo phòng (đang áp dụng): ghi đè điểm từng tiêu chí; giữ số hệ thống tính trong cột Goc */
    CREATE TABLE #dc (TaiKhoanId uniqueidentifier, Truong varchar(60), GiaTri decimal(14,2), Nguoi varchar(256), Ngay datetime, LyDo nvarchar(1000));
    INSERT INTO #dc SELECT c.TaiKhoanId, c.Truong, c.GiaTriMoi, c.NguoiSua, c.NgaySua, c.LyDo FROM dbo.HR_DIEMTHANG_DIEUCHINH c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
    WHERE c.Nam = @iNam AND c.Thang = @iThang AND c.TrangThai = 1;
    ALTER TABLE #d ADD Goc decimal(9,2) NULL;
    UPDATE #d SET Goc = Diem;
    INSERT INTO #d (TaiKhoanId, Nhom, Ma, SoLan, Diem, Goc)
    SELECT c.TaiKhoanId, PARSENAME(REPLACE(c.Truong, ':', '.'), 2), PARSENAME(REPLACE(c.Truong, ':', '.'), 1), 0, 0, 0
    FROM #dc c WHERE c.Truong LIKE 'TC:%' AND NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = c.TaiKhoanId AND 'TC:' + d.Nhom + ':' + d.Ma = c.Truong);
    UPDATE d SET Diem = ABS(c.GiaTri) FROM #d d JOIN #dc c ON c.TaiKhoanId = d.TaiKhoanId AND c.Truong = 'TC:' + d.Nhom + ':' + d.Ma;

    /* Phụ lục I: tự động từ bảng chấm công (nghỉ phép) khi có dữ liệu và quản lý chưa chấm tiêu chí này */
    CREATE TABLE #pl (TaiKhoanId uniqueidentifier, TieuChi varchar(30), Diem decimal(9,2));
    INSERT INTO #pl SELECT m.TaiKhoanId, m.TieuChi, m.Diem FROM #m m WHERE m.Loai = 'PL';
    DECLARE @plNghiCong decimal(9,2) = 4, @plNghiTru decimal(9,2) = 5;
    SELECT @plNghiCong = ISNULL(TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)),4), @plNghiTru = ISNULL(TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)),5)
    FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = 'PL_NGHIPHEP';
    INSERT INTO #pl
    SELECT s.TaiKhoanId, 'PL_NGHIPHEP', CASE WHEN s.NgayNghi = 0 THEN @plNghiCong WHEN s.NgayNghi > 1 THEN -@plNghiTru * CEILING(s.NgayNghi - 1) ELSE 0 END
    FROM #sl s WHERE s.NgayNghi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #m m WHERE m.TaiKhoanId = s.TaiKhoanId AND m.Loai = 'PL' AND m.TieuChi = 'PL_NGHIPHEP');

    /* Giờ công trong tháng theo dự án (chỉ giờ đã duyệt nếu cấu hình) */
    -- 06/12/2026: GioQD = giờ × hệ số sao Độ khó của việc (chưa chấm = ×1) — dùng tính điểm tích luỹ; GioCong vẫn là giờ thật
    CREATE TABLE #gio (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Gio decimal(12,2), GioQD decimal(12,2));
    INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD)
    SELECT n.TaiKhoanId, c.DuAnId, SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))),
           ROUND(SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2)) * ISNULL(h.HeSo, 1)), 2)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
    LEFT JOIN dbo.DUAN_CONGVIEC_SAO sk ON sk.CongViecId = c.Id AND @saoBat = 1
    LEFT JOIN @saoDK h ON h.Sao = sk.DoKho
    JOIN #ng n ON n.UserName = d.NguoiTao
    WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
      AND (@chiDuyet = 0 OR d.DuyetGio = 1)
    GROUP BY n.TaiKhoanId, c.DuAnId;

    /* Tổng hợp */
    CREATE TABLE #kq (TaiKhoanId uniqueidentifier PRIMARY KEY, CC decimal(9,2) NULL, Cong decimal(9,2), Tru decimal(9,2), PL decimal(9,2), Diem decimal(9,2), XepLoai varchar(2), Liet bit, SoViec int, Gio decimal(12,2), HeSo decimal(9,4), TichLuy decimal(14,2), ChiTiet nvarchar(max), GioQD decimal(12,2) NULL);
    INSERT INTO #kq (TaiKhoanId, Cong, Tru, PL, Liet, SoViec, Gio, GioQD)
    SELECT n.TaiKhoanId,
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'CONG' AND Ma <> 'CHUYENCAN'), 0),
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'TRU'), 0),
        ISNULL((SELECT SUM(Diem) FROM #pl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        CASE WHEN EXISTS (SELECT 1 FROM #m WHERE TaiKhoanId = n.TaiKhoanId AND Loai = 'LIET') THEN 1 ELSE 0 END,
        ISNULL((SELECT SoViec FROM #sl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(Gio) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(GioQD) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0)
    FROM #ng n;
    -- điều chỉnh giờ công tính tích luỹ: chia lại theo tỷ lệ giờ từng dự án
    ALTER TABLE #kq ADD GioGoc decimal(12,2) NULL, DiemGocTinh decimal(9,2) NULL;
    UPDATE #kq SET GioGoc = Gio;
    UPDATE k SET Gio = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'GIOCONG';
    UPDATE #kq SET GioQD = CASE WHEN GioGoc > 0 THEN ROUND(GioQD * Gio / GioGoc, 2) ELSE Gio END WHERE Gio <> GioGoc;
    UPDATE g SET Gio = ROUND(g.Gio * k.Gio / NULLIF(k.GioGoc, 0), 2), GioQD = ROUND(g.GioQD * k.Gio / NULLIF(k.GioGoc, 0), 2) FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId WHERE k.Gio <> k.GioGoc AND k.GioGoc > 0;
    -- 06/12/2026: chuyên cần cộng có trần riêng (đã áp khi tạo dòng / điều chỉnh tay), không chung trần tranCong
    UPDATE k SET CC = ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND Nhom = 'CONG' AND Ma = 'CHUYENCAN'), 0) FROM #kq k;
    -- phần cộng (tiêu chí cộng + Phụ lục dương) chung trần tranCong; Phụ lục âm trừ thẳng
    UPDATE #kq SET Diem = @goc
        + CASE WHEN Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END > @tranCong THEN @tranCong ELSE Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END END
        - Tru + CASE WHEN PL < 0 THEN PL ELSE 0 END + ISNULL(CC, 0);
    UPDATE #kq SET Diem = CASE WHEN Diem < @min THEN @min ELSE Diem END;
    -- điều chỉnh điểm cuối tháng (ghi đè sau cùng)
    UPDATE #kq SET DiemGocTinh = Diem;
    UPDATE k SET Diem = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'DIEM';
    UPDATE k SET XepLoai = CASE WHEN k.Liet = 1 THEN 'F' ELSE x.ma END
    FROM #kq k OUTER APPLY (SELECT TOP 1 ma FROM OPENJSON(@js,'$.xepLoai') WITH (tu decimal(9,2), ma varchar(2)) WHERE k.Diem >= tu ORDER BY tu DESC) x;
    UPDATE #kq SET HeSo = CASE WHEN @nhan = 1 THEN Diem / 100.0 ELSE 1 END;
    UPDATE #kq SET TichLuy = ROUND(GioQD * @dmg * HeSo, 2);
    UPDATE k SET ChiTiet = (SELECT
            JSON_QUERY((SELECT Nhom, Ma, SoLan, Diem, Goc, CAST(CASE WHEN EXISTS (SELECT 1 FROM #dc c WHERE c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'TC:' + #d.Nhom + ':' + #d.Ma) THEN 1 ELSE 0 END AS bit) DaSua
                        FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND (Diem <> 0 OR SoLan <> 0 OR Goc <> 0) FOR JSON PATH)) AS TieuChi,
            JSON_QUERY((SELECT Truong, GiaTri, Nguoi, Ngay, LyDo FROM #dc WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS DieuChinh,
            k.GioGoc, k.DiemGocTinh, k.GioQD,
            JSON_QUERY((SELECT TieuChi, Diem FROM #pl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS PhuLuc,
            JSON_QUERY((SELECT SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet, SoViecSao, SaoKQTB, SoXetKL, CcNgayDu, CcNgayThieu, CcDiem FROM #sl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS SoLieu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM #kq k;

    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        -- 06/12/2026: người miễn tính điểm — bỏ dòng điểm CHƯA chốt của tháng này
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN #mien m ON m.TaiKhoanId = d.TaiKhoanId WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        DELETE d FROM dbo.HR_DIEMTHANG d JOIN #mien m ON m.TaiKhoanId = d.TaiKhoanId WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        MERGE dbo.HR_DIEMTHANG AS t
        USING #kq AS s ON t.TaiKhoanId = s.TaiKhoanId AND t.Nam = @iNam AND t.Thang = @iThang
        WHEN MATCHED AND t.TrangThai = 0 THEN UPDATE SET CauHinhId = @chId, PhienBan = @pb, DiemGoc = @goc, DiemCong = s.Cong, DiemTru = s.Tru, DiemPhuLuc = s.PL, Diem = s.Diem,
             XepLoai = s.XepLoai, DiemLiet = s.Liet, SoViecHT = s.SoViec, GioCong = s.Gio, HeSo = s.HeSo, DiemTichLuy = s.TichLuy, ChiTietJson = s.ChiTiet, NgayTinh = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Id, TaiKhoanId, Nam, Thang, CauHinhId, PhienBan, DiemGoc, DiemCong, DiemTru, DiemPhuLuc, Diem, XepLoai, DiemLiet, SoViecHT, GioCong, HeSo, DiemTichLuy, ChiTietJson, TrangThai, NgayTinh)
             VALUES (NEWID(), s.TaiKhoanId, @iNam, @iThang, @chId, @pb, @goc, s.Cong, s.Tru, s.PL, s.Diem, s.XepLoai, s.Liet, s.SoViec, s.Gio, s.HeSo, s.TichLuy, s.ChiTiet, 0, GETDATE());
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN #kq k ON k.TaiKhoanId = d.TaiKhoanId
        WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        INSERT INTO dbo.HR_DIEMTHANG_DUAN (DiemThangId, DuAnId, GioCong, DiemTichLuy)
        SELECT d.Id, g.DuAnId, g.Gio, ROUND(g.GioQD * @dmg * k.HeSo, 2)
        FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = g.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        COMMIT;
    END
    SELECT k.TaiKhoanId, n.UserName, k.Cong DiemCong, k.Tru DiemTru, k.PL DiemPhuLuc, k.Diem, k.XepLoai, k.Liet DiemLiet, k.SoViec, k.Gio GioCong, k.HeSo, k.TichLuy DiemTichLuy, k.ChiTiet ChiTietJson
    FROM #kq k JOIN #ng n ON n.TaiKhoanId = k.TaiKhoanId ORDER BY k.Diem DESC;
END

GO

/* 06/12/2026: thêm cột BienDong (chuyên cần theo ngày). Bản trước: _saoluu_diem_tichluy_ngay_truoc_06-12.sql */
/* ---------- 6. Thống kê cá nhân (gắn ở các màn liên quan) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_CaNhan
    @iTaiKhoanId uniqueidentifier, @iNam int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @thang int = CASE WHEN @iNam = YEAR(GETDATE()) THEN MONTH(GETDATE()) ELSE 12 END;
    SELECT
        (SELECT TOP 1 Diem FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @thang) DiemThangNay,
        (SELECT TOP 1 XepLoai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @thang) XepLoaiThangNay,
        (SELECT TOP 1 TrangThai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @thang) TrangThaiThangNay,
        ISNULL((SELECT SUM(DiemTichLuy) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam), 0) TichLuyNam,
        ISNULL((SELECT SUM(GioCong) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam), 0) GioCongNam,
        (SELECT AVG(Diem) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam) DiemBinhQuan,
        (SELECT COUNT(*) + 1 FROM (SELECT TaiKhoanId, SUM(DiemTichLuy) s FROM dbo.HR_DIEMTHANG WHERE Nam = @iNam GROUP BY TaiKhoanId) x
            WHERE x.s > ISNULL((SELECT SUM(DiemTichLuy) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam), 0)) XepHangTichLuy,
        (SELECT COUNT(DISTINCT TaiKhoanId) FROM dbo.HR_DIEMTHANG WHERE Nam = @iNam) SoNguoi,
        (SELECT SoTien FROM dbo.HR_THUONGNAM_CANHAN c JOIN dbo.HR_THUONGNAM_QUY q ON q.Id = c.QuyId WHERE c.TaiKhoanId = @iTaiKhoanId AND c.Nam = @iNam AND q.TrangThai = 1 FOR JSON PATH) ThuongDaChot,
        JSON_QUERY((SELECT Thang, Diem, XepLoai, GioCong, DiemTichLuy, TrangThai FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam ORDER BY Thang FOR JSON PATH)) CacThang,
        -- 06/12/2026: biến động chuyên cần giờ công theo ngày (dấu ▲/▼ trên huy hiệu điểm header): ngày chấm gần nhất + 7 ngày gần nhất + cộng dồn tháng
        BienDong = CASE WHEN OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY') IS NULL THEN NULL ELSE JSON_QUERY((
            SELECT TOP 1 c.Ngay, c.Diem, c.Gio, c.Chuan, c.GioTuLam, c.GioDuyet, c.GioGhiMuon, c.SoLanTinhLai,
                   (SELECT SUM(x.Diem) FROM dbo.HR_DIEMCHUYENCAN_NGAY x WHERE x.TaiKhoanId = c.TaiKhoanId AND x.Ngay >= DATEFROMPARTS(YEAR(c.Ngay), MONTH(c.Ngay), 1) AND x.Ngay <= c.Ngay) DiemThang,
                   (SELECT COUNT(*) FROM dbo.HR_DIEMCHUYENCAN_NGAY x WHERE x.TaiKhoanId = c.TaiKhoanId AND x.Ngay >= DATEFROMPARTS(YEAR(c.Ngay), MONTH(c.Ngay), 1) AND x.Ngay <= c.Ngay AND x.Diem > 0) SoNgayDu,
                   (SELECT COUNT(*) FROM dbo.HR_DIEMCHUYENCAN_NGAY x WHERE x.TaiKhoanId = c.TaiKhoanId AND x.Ngay >= DATEFROMPARTS(YEAR(c.Ngay), MONTH(c.Ngay), 1) AND x.Ngay <= c.Ngay AND x.Diem < 0) SoNgayThieu,
                   Gan = JSON_QUERY((SELECT TOP 7 x.Ngay, x.Diem, x.Gio, x.Chuan FROM dbo.HR_DIEMCHUYENCAN_NGAY x WHERE x.TaiKhoanId = c.TaiKhoanId ORDER BY x.Ngay DESC FOR JSON PATH))
            FROM dbo.HR_DIEMCHUYENCAN_NGAY c WHERE c.TaiKhoanId = @iTaiKhoanId AND YEAR(c.Ngay) = @iNam ORDER BY c.Ngay DESC
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) END;
END

GO

-- Thang điểm PHIÊN BẢN MỚI theo đặc tả (hiệu lực 01/01/2026 — sửa số liệu / ngày áp dụng ở Cấu hình chung hoặc Điểm đánh giá › Thang điểm)
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'script-0612-tichluy')
    INSERT dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
    SELECT NEWID(), 'DIEMTHANG', (SELECT TOP 1 Ten FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' ORDER BY PhienBan DESC),
           ISNULL((SELECT MAX(PhienBan) FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG'), 0) + 1, '2026-01-01',
           N'{
 "diemGoc": 100,
 "tranCong": 20,
 "diemToiThieu": 0,
 "chuanHoa": "SOLUONG",
 "cong": [
  {
   "ma": "DUNGHAN",
   "ten": "Hoàn thành đúng hạn",
   "diem": 1,
   "tran": null,
   "nguon": "TUDONG",
   "moTa": "Ngày dự kiến xong so với ngày thực tế xong"
  },
  {
   "ma": "SOMHAN",
   "ten": "Hoàn thành sớm hạn",
   "diem": 2,
   "tran": null,
   "nguon": "TUDONG",
   "moTa": "Xong trước ngày dự kiến"
  },
  {
   "ma": "KHONGLOI",
   "ten": "Không lỗi (đạt kiểm thử / duyệt ngay lần đầu)",
   "diem": 2,
   "tran": null,
   "nguon": "TUDONG",
   "moTa": "Chỉ việc có nghiệm thu độc lập (người duyệt hoàn thành / người kiểm tra khác người thực hiện) và độ khó từ Trung bình (3★) trở lên, không có lỗi thật"
  },
  {
   "ma": "OT",
   "ten": "Nhận việc gấp / OT và hoàn thành đạt yêu cầu",
   "diem": 2,
   "tran": null,
   "nguon": "TUDONG",
   "moTa": "Việc hoàn thành có giờ OT hoặc mức ưu tiên Cao / Khẩn (≥ otUuTienTu)"
  },
  {
   "ma": "CHATLUONG",
   "ten": "Chất lượng đầu ra xuất sắc",
   "diem": 3,
   "tran": null,
   "nguon": "CHAMTAY",
   "moTa": "Người duyệt / QA đánh giá chất lượng cao (chấm tay; sao Kết quả tính riêng)"
  },
  {
   "ma": "SANGKIEN",
   "ten": "Sáng kiến / hỗ trợ đồng đội",
   "diem": 5,
   "tran": null,
   "nguon": "CHAMTAY",
   "moTa": "Quản lý chấm"
  },
  {
   "ma": "CHUYENCAN",
   "ten": "Chuyên cần: đủ giờ công trong ngày",
   "diem": 1,
   "tran": 10,
   "nguon": "CHUYENCAN",
   "moTa": "Mỗi ngày phải làm có giờ ghi nhận ≥ giờ chuẩn: +1. Trần RIÊNG +10/tháng, không chung trần cộng 20"
  }
 ],
 "tru": [
  {
   "ma": "TRE13",
   "ten": "Trễ hạn từ 1 đến 3 ngày",
   "diem": 2,
   "tran": null,
   "nguon": "TUDONG"
  },
  {
   "ma": "TRE3",
   "ten": "Trễ hạn trên 3 ngày",
   "diem": 5,
   "tran": null,
   "nguon": "TUDONG"
  },
  {
   "ma": "LOI",
   "ten": "Lỗi phát sinh (theo mức độ nghiêm trọng)",
   "diemMucDo": {
    "1": 3,
    "2": 2,
    "3": 1
   },
   "diem": 2,
   "tran": null,
   "nguon": "TUDONG",
   "moTa": "Chỉ lỗi thật (IsCoLoi). Nghiêm trọng −3 · Bình thường −2 · Không nghiêm trọng −1"
  },
  {
   "ma": "TRAVE",
   "ten": "Mỗi lần bị trả về làm lại (lỗi do nhân viên)",
   "diem": 2,
   "tran": null,
   "nguon": "TUDONG",
   "moTa": "Không trừ khi trả về do khách hàng / cấp trên đổi yêu cầu (quản lý ghi miễn trừ); cùng ngày việc đã có lỗi báo về thì không trừ thêm (tránh phạt kép)"
  },
  {
   "ma": "QUAHAN",
   "ten": "Để quá hạn mà không báo cáo",
   "diem": 3,
   "tran": null,
   "nguon": "TUDONG"
  },
  {
   "ma": "BODO",
   "ten": "Không hoàn thành / bỏ dở công việc",
   "diem": 10,
   "tran": null,
   "nguon": "CHAMTAY"
  },
  {
   "ma": "NOIQUY",
   "ten": "Vi phạm nội quy chấm công (đi trễ, nghỉ không phép)",
   "diem": 5,
   "tran": null,
   "nguon": "CHAMCONG",
   "moTa": "Từ bảng chấm công tháng hoặc quản lý chấm"
  },
  {
   "ma": "LOI_CUOITHANG",
   "ten": "Lỗi việc chốt cuối tháng (trễ hạn, tính lỗi)",
   "diem": 2,
   "tran": 10,
   "nguon": "CUOITHANG",
   "moTa": "Mỗi việc chốt cuối tháng của người phụ trách bị trễ hạn, cách xử lý «Tính lỗi», quản lý chưa bỏ lỗi — kỳ việc = tháng điểm. Chỉ trừ điểm tháng, không trừ tiền trực tiếp."
  },
  {
   "ma": "CHUYENCAN",
   "ten": "Chuyên cần: thiếu giờ công trong ngày",
   "diem": 1,
   "tran": null,
   "nguon": "CHUYENCAN",
   "moTa": "Mỗi ngày phải làm có giờ ghi nhận < giờ chuẩn: −1"
  }
 ],
 "phuLuc": [
  {
   "ma": "PL_TRACHNHIEM",
   "ten": "Tinh thần trách nhiệm",
   "cong": 3,
   "tru": 3,
   "bac": [
    "Không vi phạm + phát hiện ra vi phạm",
    "Không vi phạm",
    "Vi phạm quy định không nghiêm trọng 1–2 lần/quý",
    "Vi phạm quy định ở mức 1 lần/tháng",
    "Vi phạm quy định ở mức 2 lần/tháng"
   ]
  },
  {
   "ma": "PL_CHATLUONG",
   "ten": "Chất lượng công việc",
   "cong": 3,
   "tru": 3,
   "bac": [
    "Hoàn thành với chất lượng tốt, đem lại giá trị cao cho công ty",
    "Đảm bảo chất lượng tốt, được khách hàng đánh giá cao",
    "Đảm bảo theo đúng yêu cầu",
    "Không đảm bảo yêu cầu 1–2 lần/quý",
    "Không đảm bảo yêu cầu ≥3 lần/quý hoặc 1–2 lần nhưng ảnh hưởng đến công ty"
   ]
  },
  {
   "ma": "PL_THOIGIAN",
   "ten": "Thời gian hoàn thành công việc",
   "cong": 3,
   "tru": 3,
   "bac": [
    "Trước thời hạn và mang lại giá trị cao cho công ty",
    "Hoàn thành công việc trước thời hạn",
    "Hoàn thành công việc đúng thời hạn",
    "Không hoàn thành đúng thời hạn 1–2 lần/quý",
    "Không đúng thời hạn ≥3 lần/quý hoặc 1–2 lần/quý nhưng ảnh hưởng nghiêm trọng"
   ]
  },
  {
   "ma": "PL_NGHIPHEP",
   "ten": "Nghỉ phép theo quy chế",
   "cong": 4,
   "tru": 5,
   "bac": [
    "Đi làm đầy đủ",
    "Nghỉ quá 1 ngày/tháng",
    "Nghỉ quá 2 ngày/tháng",
    "Nghỉ quá 3 ngày/tháng",
    "Nghỉ quá 4 ngày/tháng"
   ],
   "moTa": "Bình quân 1 ngày nghỉ/tháng (≤12 ngày/năm; đủ 5 năm +1 ngày/năm). Quá số ngày, có lý do hay không đều trừ 5 điểm/lần."
  },
  {
   "ma": "PL_TATMAY",
   "ten": "Tắt nguồn máy tính khi không sử dụng",
   "cong": 4,
   "tru": 4,
   "bac": [
    "Áp dụng chính sách màn hình sạch theo quy định công ty",
    "Chủ động tắt / sleep / hibernate khi không dùng",
    "Không tắt (công tác ngoài trên 1 ngày)",
    "Không tắt (công tác ngoài trên 1 buổi)",
    "Không tắt khi không dùng (công tác ngoài trên 2 tiếng)"
   ]
  },
  {
   "ma": "PL_TATDIEN",
   "ten": "Tắt điện, máy lạnh/quạt khi là người cuối cùng ra khỏi văn phòng",
   "cong": 4,
   "tru": 4,
   "bac": [
    "Áp dụng chính sách màn hình sạch theo quy định công ty",
    "Chủ động tắt điện và máy lạnh/quạt",
    "Không tắt",
    "Không tắt",
    "Không tắt"
   ],
   "moTa": "Thất thoát, mất mát tài sản công ty thì bồi thường tài sản làm mất."
  }
 ],
 "bacSoLan": {
  "1": 1,
  "2": 0,
  "3": 0,
  "4": -1,
  "5": -2
 },
 "bacTen": [
  "Bậc I (90–100%)",
  "Bậc II (70–90%)",
  "Bậc III (50–70%)",
  "Bậc IV (20–50%)",
  "Bậc V (10–20%)"
 ],
 "xepLoai": [
  {
   "tu": 105,
   "ma": "A",
   "ten": "Xuất sắc",
   "heQua": "Thưởng, ưu tiên xét tăng lương"
  },
  {
   "tu": 90,
   "ma": "B",
   "ten": "Tốt",
   "heQua": "Hoàn thành tốt kỳ vọng"
  },
  {
   "tu": 75,
   "ma": "C",
   "ten": "Đạt",
   "heQua": "Bình thường"
  },
  {
   "tu": 60,
   "ma": "D",
   "ten": "Cần cải thiện",
   "heQua": "Nhắc nhở, kèm cặp"
  },
  {
   "tu": -1000,
   "ma": "F",
   "ten": "Kỷ luật",
   "heQua": "Dưới 60 điểm hoặc dính điểm liệt"
  }
 ],
 "diemLiet": "Gian lận kết quả / bỏ việc gây hậu quả nghiêm trọng → tự động xếp loại F bất kể tổng điểm",
 "khieuNaiNgay": 5,
 "tichLuy": {
  "diemMoiGio": 1,
  "nhanHeSo": true,
  "chiGioDaDuyet": true
 },
 "quy": {
  "cachChia": "DUAN",
  "tyLeTrichMacDinh": 10,
  "luongMinThang": 5000000,
  "ghiChu": "Khối lượng công: tổng giờ công quy đổi thành điểm tích luỹ trên phần mềm nhập việc — mức lương MIN 5tr/tháng làm việc đầy đủ"
 },
 "chuyenCan": {
  "bat": true,
  "dungSai": 0,
  "anHanGio": 2,
  "ghiChu": "Giờ chuẩn/ngày lấy ở Cấu hình chung › Nhắc thiếu giờ công (mặc định 8). Giờ tự làm phải ghi trước 24:00 (+ ân hạn); giờ duyệt được đối soát lùi khi quản lý duyệt muộn. Bỏ cuối tuần, lễ, nghỉ phép cả ngày, công tác / làm từ xa đã duyệt."
 },
 "mienTru": {
  "ceo": true,
  "ngoaiDienLuong": true
 },
 "loiChiTinhLoiThat": true,
 "traVeTachLoi": true,
 "khongLoi": {
  "doKhoToiThieu": 3,
  "canNghiemThu": true
 },
 "otUuTienTu": 3
}',
           N'Đặc tả tính điểm tích luỹ 06/12/2026 (mặc định theo đặc tả): cộng theo số lần, nhóm cộng chung trần +20, chuyên cần trần riêng +10, các mục trừ không trần (trừ Lỗi chốt cuối tháng −10), lỗi 3/2/1 theo mức độ, xếp loại 105/90/75/60, miễn ceo + người không hưởng lương, lỗi thật, trả về không phạt kép',
           1, 0, GETDATE(), 'script-0612-tichluy';
GO
-- 06/12 tối: mặc định THEO ĐẶC TẢ — cộng theo SỐ LẦN (chuanHoa SOLUONG thay TYLE), bỏ trần riêng từng tiêu chí (đặc tả chỉ có trần nhóm cộng +20 và chuyên cần +10; mục trừ không trần,
-- giữ trần −10 «Lỗi chốt cuối tháng» theo quyết định riêng 06/12). Chỉ sửa tại chỗ khi v3 CHƯA được dùng; đã dùng thì sửa ở Cấu hình chung.
DECLARE @id uniqueidentifier, @js nvarchar(max), @i int, @n int, @ma varchar(30);
SELECT @id = Id, @js = ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH
WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'script-0612-tichluy' AND IsDeleted = 0
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.CauHinhId = HR_DANHGIA_CAUHINH.Id);
IF @id IS NOT NULL
BEGIN
    SELECT @n = COUNT(*) FROM OPENJSON(@js, '$.cong'); SET @i = 0;
    WHILE @i < @n BEGIN
        SET @ma = JSON_VALUE(@js, '$.cong[' + CAST(@i AS varchar(5)) + '].ma');
        IF @ma <> 'CHUYENCAN' SET @js = JSON_MODIFY(@js, 'strict $.cong[' + CAST(@i AS varchar(5)) + '].tran', NULL);
        SET @i += 1;
    END
    SELECT @n = COUNT(*) FROM OPENJSON(@js, '$.tru'); SET @i = 0;
    WHILE @i < @n BEGIN
        SET @ma = JSON_VALUE(@js, '$.tru[' + CAST(@i AS varchar(5)) + '].ma');
        IF @ma <> 'LOI_CUOITHANG' SET @js = JSON_MODIFY(@js, 'strict $.tru[' + CAST(@i AS varchar(5)) + '].tran', NULL);
        SET @i += 1;
    END
    SET @js = JSON_MODIFY(@js, '$.chuanHoa', 'SOLUONG');   -- đặc tả: cộng theo số lần (+1/việc…), chung trần nhóm +20
    UPDATE dbo.HR_DANHGIA_CAUHINH SET ThamSoJson = @js,
        GhiChu = N'Đặc tả tính điểm tích luỹ 06/12/2026 (mặc định theo đặc tả): cộng theo số lần, nhóm cộng chung trần +20, chuyên cần trần riêng +10, các mục trừ không trần (trừ Lỗi chốt cuối tháng −10), lỗi 3/2/1 theo mức độ, xếp loại 105/90/75/60, miễn ceo + người không hưởng lương, lỗi thật, trả về không phạt kép'
    WHERE Id = @id;
END
GO
-- 06/12 tối (chủ dự án): «cho áp dụng mặc định từ ngày 1/1/2026» → v3 hiệu lực 01/01/2026 (sửa tại chỗ khi CHƯA khoá tháng nào dùng v3)
-- và TẮT (IsActived=0, giữ lịch sử) các phiên bản tạo TRƯỚC v3 có ngày hiệu lực sau 01/01/2026 (v2 01/12 «Lỗi chốt cuối tháng» — nội dung đã gộp vào v3),
-- nếu không fn_DIEMTHANG_CauHinh (HieuLucTu DESC) sẽ chọn v2 cho tháng 12. Dòng HR_DIEMTHANG đã KHOÁ (TrangThai=1) không bị tính lại.
DECLARE @v3 uniqueidentifier, @v3Tao datetime;
SELECT @v3 = Id, @v3Tao = NgayTao FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'script-0612-tichluy' AND IsDeleted = 0;
IF @v3 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.CauHinhId = @v3 AND d.TrangThai = 1)
BEGIN
    UPDATE dbo.HR_DANHGIA_CAUHINH SET HieuLucTu = '2026-01-01', IsActived = 1 WHERE Id = @v3;
    UPDATE dbo.HR_DANHGIA_CAUHINH
       SET IsActived = 0,
           GhiChu = LEFT(ISNULL(GhiChu, N'') + N' [06/12: tắt — gộp vào phiên bản ' + CAST((SELECT PhienBan FROM dbo.HR_DANHGIA_CAUHINH WHERE Id = @v3) AS nvarchar(5)) + N' áp dụng từ 01/01/2026]', 4000)
     WHERE Ma = 'DIEMTHANG' AND Id <> @v3 AND ISNULL(IsActived, 1) = 1 AND ISNULL(IsDeleted, 0) = 0
       AND HieuLucTu > '2026-01-01' AND NgayTao <= @v3Tao;
END
GO
-- 06/12 khuya (chủ dự án): «đặt ân hạn 2 giờ cho chuyên cần» → giờ tự làm ghi trước 02:00 hôm sau vẫn tính cho ngày đó.
-- Sửa tại chỗ khi v3 chưa có tháng CHỐT dùng nó; idempotent (chỉ ghi khi khác 2). ĐÃ CHẠY DEV + PROD 06/12 khuya.
UPDATE dbo.HR_DANHGIA_CAUHINH SET ThamSoJson = JSON_MODIFY(ThamSoJson, '$.chuyenCan.anHanGio', 2)
WHERE Ma = 'DIEMTHANG' AND NguoiTao = 'script-0612-tichluy' AND IsDeleted = 0
  AND ISNULL(TRY_CAST(JSON_VALUE(ThamSoJson, '$.chuyenCan.anHanGio') AS int), -1) <> 2
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.CauHinhId = HR_DANHGIA_CAUHINH.Id AND d.TrangThai = 1);
GO

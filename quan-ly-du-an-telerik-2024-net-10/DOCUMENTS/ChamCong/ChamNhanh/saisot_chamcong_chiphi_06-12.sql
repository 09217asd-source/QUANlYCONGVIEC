-- SAI SÓT CHẤM CÔNG ↔ CHI PHÍ: tự phát hiện · cảnh báo · khắc phục hoặc giải trình (06/12/2026)
-- Đã chạy: DEV 06/12/2026 (thử đủ ca, rollback) + PROD 06/12/2026 khuya (chủ dự án «Chạy PROD») — md5 DEV = PROD: DongBoChiPhi 9C6857…, sp_CL_SAISOT FBE5EC…, sp_CL_SAISOT_Quet 8C8EFC…
-- 07/12: sp_CL_SAISOT ss-ds thêm ChiTiet (THIEU_TIEN: ≤50 ô + lý do; LECH_CHITRA [bản 07/12 b]: ≤50 người chi trả ↔ chấm công + lý do — DEV + PROD 07/12 «Chạy PROD», md5 D3FD5177… khớp; bản PROD trước: _saoluu_sp_CL_SAISOT_PROD_truoc_07-12b.sql) — ĐÃ chạy DEV + PROD 07/12 (chủ dự án «Chạy PROD»), md5 sp_CL_SAISOT 4F9A69C4… khớp; bản PROD cũ: _saoluu_sp_CL_SAISOT_PROD_truoc_07-12.sql
-- Idempotent (bảng IF NOT EXISTS, SP/hàm CREATE OR ALTER). Không đổi dữ liệu sẵn có khi chạy script.
--  · dbo.CL_SAISOT (+ _LS)       : mỗi sai sót = 1 dòng theo Khoa (Loai:DuAnId:yyyy-MM); trạng thái 0 đang mở · 1 đã khắc phục · 2 đã giải trình · 3 tự hết
--  · dbo.sp_CL_SAISOT_Quet       : quét (một dự án / mọi dự án, từ 01/2026) → ghi bảng; sai sót MỚI → nhắc việc người theo dõi chi phí (bit 16) / ceo
--                                  gọi tự động: job ChamNhanhHauKiemService (mỗi lần hậu kiểm) + sau «Cập nhật theo file» + nút «Kiểm tra ngay»
--  · dbo.sp_CL_SAISOT            : API màn Nhập nhanh sản lượng (api/chamcongchinhly/sanluong-ss-*): ss-tong · ss-ds · ss-kiem · ss-khacphuc · ss-giaitrinh · ss-molai
-- Loại sai sót:
--  TRUNG_CHITRA  tháng đã chi trả thời vụ mà «Ghi nhận chi phí thực tế» còn khoản [chamnhanh:] > 0 → chi phí tính 2 lần. Khắc phục: xoá khoản (lưu bản sao vào _LS).
--  LECH_GHINHAN  tháng chưa chi trả, đã có khoản [chamnhanh:]: tổng khoản [chamnhanh:] ≠ tổng thành tiền chấm công. Khắc phục: sp_CL_CHAMNHANH_DongBoChiPhi.
--  THIEU_TIEN    ô chấm công có giờ / khối lượng mà thành tiền = 0 (thiếu mức công…). Khắc phục: sp_CL_DongBoThanhTien (tháng chốt tự bỏ qua) → còn thì khai mức công / giải trình.
--  LECH_CHITRA   tháng đã chi trả: chi trả (HR_THOIVU_CHITRA) lệch thành tiền chấm công > max(1.000.000 đ; 10%). Chỉ giải trình (không tự sửa số đã chi).
-- Giải trình giữ số liệu lúc giải trình; quét sau thấy số đổi → mở lại. Quyền: fn_CL_CHAMNHANH_Quyen (xem bit 1; giải trình / THIEU_TIEN bit 2; sửa chi phí bit 8).
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID('dbo.CL_SAISOT') IS NULL
CREATE TABLE dbo.CL_SAISOT (
    Id          BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CL_SAISOT PRIMARY KEY,
    Khoa        NVARCHAR(120) NOT NULL,
    Loai        VARCHAR(30) NOT NULL,
    DuAnId      UNIQUEIDENTIFIER NOT NULL,
    Thang       DATE NOT NULL,
    MoTa        NVARCHAR(1000) NULL,
    GiaTri1     DECIMAL(18, 0) NULL,          -- số theo nguồn thứ nhất (vd. chi trả / ghi nhận)
    GiaTri2     DECIMAL(18, 0) NULL,          -- số theo chấm công
    SoDong      INT NULL,
    TrangThai   TINYINT NOT NULL CONSTRAINT DF_CL_SAISOT_TT DEFAULT (0),
    GiaiTrinh   NVARCHAR(1000) NULL,
    GT1_GiaiTrinh DECIMAL(18, 0) NULL, GT2_GiaiTrinh DECIMAL(18, 0) NULL,
    NguoiXuLy   NVARCHAR(100) NULL,
    LucXuLy     DATETIME NULL,
    LucPhatHien DATETIME NOT NULL CONSTRAINT DF_CL_SAISOT_PH DEFAULT (GETDATE()),
    LucKiem     DATETIME NOT NULL CONSTRAINT DF_CL_SAISOT_LK DEFAULT (GETDATE()),
    SoLanGap    INT NOT NULL CONSTRAINT DF_CL_SAISOT_SL DEFAULT (1)
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_CL_SAISOT_Khoa') CREATE UNIQUE INDEX UX_CL_SAISOT_Khoa ON dbo.CL_SAISOT (Khoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_SAISOT_DuAn') CREATE INDEX IX_CL_SAISOT_DuAn ON dbo.CL_SAISOT (DuAnId, TrangThai) INCLUDE (Thang, Loai);
GO
IF OBJECT_ID('dbo.CL_SAISOT_LS') IS NULL
CREATE TABLE dbo.CL_SAISOT_LS (
    Id        BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CL_SAISOT_LS PRIMARY KEY,
    SaiSotId  BIGINT NOT NULL,
    HanhDong  VARCHAR(20) NOT NULL,           -- PHATHIEN / MOLAI / TUHET / KHACPHUC / GIAITRINH / BOGIAITRINH
    NoiDung   NVARCHAR(1000) NULL,
    DuLieu    NVARCHAR(MAX) NULL,             -- bản sao dữ liệu bị xoá / đổi khi khắc phục (JSON) — để phục hồi
    Nguoi     NVARCHAR(100) NULL,
    Luc       DATETIME NOT NULL CONSTRAINT DF_CL_SAISOT_LS_Luc DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_SAISOT_LS_SS') CREATE INDEX IX_CL_SAISOT_LS_SS ON dbo.CL_SAISOT_LS (SaiSotId);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SAISOT_Quet
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @Nguoi  NVARCHAR(100) = N'tu-dong',
    @Tu     DATE = '2026-01-01'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Den DATE = DATEADD(DAY, 1, EOMONTH(GETDATE())), @Luc DATETIME = GETDATE();
    -- chấm công theo dự án·tháng
    SELECT cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AS T,
           SUM(CAST(ISNULL(v.ThanhTien, 0) AS DECIMAL(18, 0))) AS Tien,
           SUM(CASE WHEN ISNULL(v.ThanhTien, 0) = 0 AND (ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0 THEN 1 ELSE 0 END) AS ThieuTien
    INTO #cc
    FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId)
    GROUP BY cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1);
    -- chi trả thời vụ (cùng điều kiện «đã chi trả» của fn_DUAN_ChiPhiThucTe / sp_CL_CHAMNHANH_DongBoChiPhi)
    SELECT x.DuAnId, x.T, SUM(x.Tien) AS Tien, MAX(x.CoBang) AS CoBang
    INTO #ct
    FROM (SELECT h.DuAnId, DATEFROMPARTS(h.Nam, h.Thang, 1) AS T, CAST(ISNULL(h.ThanhTien, 0) AS DECIMAL(18, 0)) AS Tien, 1 AS CoBang
          FROM dbo.HR_THOIVU_CHITRA h WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL AND (@DuAnId IS NULL OR h.DuAnId = @DuAnId)
          UNION ALL
          SELECT t.DuAnId, DATEFROMPARTS(YEAR(t.NgayChi), MONTH(t.NgayChi), 1), 0, 0
          FROM dbo.DUAN_CHIPHI_TUCHI t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu = 'thoivu-chitra' AND t.DuAnId IS NOT NULL AND (@DuAnId IS NULL OR t.DuAnId = @DuAnId)) x
    WHERE x.T >= @Tu AND x.T < @Den
    GROUP BY x.DuAnId, x.T;
    -- khoản [chamnhanh:yyyy-MM:…] ở «Ghi nhận chi phí thực tế»
    SELECT kh.DuAnId, CAST(SUBSTRING(k.GhiChu, 12, 7) + '-01' AS DATE) AS T,
           SUM(CASE WHEN k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' THEN CAST(ISNULL(k.ThanhTienThucTe, 0) AS DECIMAL(18, 0)) ELSE 0 END) AS Tien,
           SUM(CASE WHEN k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' AND ISNULL(k.ThanhTienThucTe, 0) <> 0 THEN 1 ELSE 0 END) AS SoKhoan,
           MAX(CASE WHEN k.GhiChu LIKE N'%] ĐÃ BỎ (%' THEN 1 ELSE 0 END) AS DaBo
    INTO #kc
    FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
    WHERE k.GhiChu LIKE N'[[]chamnhanh:2[0-9][0-9][0-9]-[01][0-9]:%' AND (@DuAnId IS NULL OR kh.DuAnId = @DuAnId)
    GROUP BY kh.DuAnId, CAST(SUBSTRING(k.GhiChu, 12, 7) + '-01' AS DATE);
    DELETE #kc WHERE T < @Tu OR T >= @Den;

    CREATE TABLE #f (Khoa NVARCHAR(120) PRIMARY KEY, Loai VARCHAR(30), DuAnId UNIQUEIDENTIFIER, Thang DATE, MoTa NVARCHAR(1000), GT1 DECIMAL(18, 0), GT2 DECIMAL(18, 0), SoDong INT);
    -- 1. tính trùng: đã chi trả mà còn khoản ghi nhận theo chấm công
    INSERT #f SELECT 'TRUNG_CHITRA:' + LOWER(CAST(k.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), k.T, 23), 'TRUNG_CHITRA', k.DuAnId, k.T,
           N'Tháng đã chi trả thời vụ nhưng «Ghi nhận chi phí thực tế» còn ' + CAST(k.SoKhoan AS NVARCHAR(10)) + N' khoản tạm tính theo chấm công ('
           + FORMAT(k.Tien, 'N0', 'vi-VN') + N' đ) → chi phí dự án bị tính 2 lần.', ISNULL(c.Tien, 0), k.Tien, k.SoKhoan
    FROM #kc k JOIN #ct c ON c.DuAnId = k.DuAnId AND c.T = k.T
    WHERE k.Tien <> 0;
    -- 2. ghi nhận lệch chấm công (tháng chưa chi trả, không bị bỏ, dự án có kế hoạch chi phí)
    INSERT #f SELECT 'LECH_GHINHAN:' + LOWER(CAST(x.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), x.T, 23), 'LECH_GHINHAN', x.DuAnId, x.T,
           N'«Ghi nhận chi phí thực tế» theo chấm công ' + FORMAT(x.KC, 'N0', 'vi-VN') + N' đ khác thành tiền chấm công ' + FORMAT(x.CC, 'N0', 'vi-VN')
           + N' đ (lệch ' + FORMAT(x.KC - x.CC, '+#,0;-#,0', 'vi-VN') + N' đ) — chưa đồng bộ chi phí.', x.KC, x.CC, NULL
    -- chỉ tháng ĐÃ có khoản [chamnhanh:] (tháng chưa có khoản nào thì fn_DUAN_ChiPhiThucTe đã tạm tính đúng theo chấm công)
    FROM (SELECT k.DuAnId, k.T, k.Tien KC, ISNULL(c.Tien, 0) CC, k.DaBo
          FROM #kc k LEFT JOIN #cc c ON c.DuAnId = k.DuAnId AND c.T = k.T) x
    WHERE x.DaBo = 0 AND ABS(x.KC - x.CC) >= 1000
      AND NOT EXISTS (SELECT 1 FROM #ct t WHERE t.DuAnId = x.DuAnId AND t.T = x.T)
      AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI kh WHERE kh.DuAnId = x.DuAnId AND ISNULL(kh.IsDeleted, 0) = 0);
    -- 3. ô có giờ / khối lượng mà chưa có thành tiền
    INSERT #f SELECT 'THIEU_TIEN:' + LOWER(CAST(c.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), c.T, 23), 'THIEU_TIEN', c.DuAnId, c.T,
           CAST(c.ThieuTien AS NVARCHAR(10)) + N' ô chấm công có giờ / khối lượng nhưng thành tiền = 0 (thiếu mức công, đơn vị hoặc chưa tính lại).', NULL, c.Tien, c.ThieuTien
    FROM #cc c WHERE c.ThieuTien > 0;
    -- 4. chi trả lệch chấm công
    INSERT #f SELECT 'LECH_CHITRA:' + LOWER(CAST(c.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), c.T, 23), 'LECH_CHITRA', c.DuAnId, c.T,
           N'Đã chi trả thời vụ ' + FORMAT(t.Tien, 'N0', 'vi-VN') + N' đ nhưng thành tiền chấm công ' + FORMAT(c.Tien, 'N0', 'vi-VN') + N' đ (lệch '
           + FORMAT(t.Tien - c.Tien, '+#,0;-#,0', 'vi-VN') + N' đ) — thiếu chấm công, thiếu người hoặc chi khoản khác.', t.Tien, c.Tien, NULL
    FROM #cc c JOIN #ct t ON t.DuAnId = c.DuAnId AND t.T = c.T
    WHERE t.CoBang = 1 AND c.Tien > 0
      AND ABS(t.Tien - c.Tien) > CASE WHEN 1000000 > 0.1 * CASE WHEN t.Tien > c.Tien THEN t.Tien ELSE c.Tien END THEN 1000000
                                      ELSE 0.1 * CASE WHEN t.Tien > c.Tien THEN t.Tien ELSE c.Tien END END;

    -- ghi bảng: mới / mở lại / cập nhật / tự hết
    DECLARE @ls TABLE (Id BIGINT, HanhDong VARCHAR(20));
    UPDATE s SET MoTa = f.MoTa, GiaTri1 = f.GT1, GiaTri2 = f.GT2, SoDong = f.SoDong, LucKiem = @Luc,
           TrangThai = CASE WHEN s.TrangThai = 2 AND ISNULL(f.GT1, -1) = ISNULL(s.GT1_GiaiTrinh, -1) AND ISNULL(f.GT2, -1) = ISNULL(s.GT2_GiaiTrinh, -1) THEN 2 ELSE 0 END,
           LucPhatHien = CASE WHEN s.TrangThai IN (1, 3) THEN @Luc ELSE s.LucPhatHien END,
           SoLanGap = s.SoLanGap + CASE WHEN s.TrangThai IN (1, 3) THEN 1 ELSE 0 END
    OUTPUT inserted.Id, CASE WHEN deleted.TrangThai IN (1, 2, 3) AND inserted.TrangThai = 0 THEN 'MOLAI' END INTO @ls
    FROM dbo.CL_SAISOT s JOIN #f f ON f.Khoa = s.Khoa;
    INSERT dbo.CL_SAISOT (Khoa, Loai, DuAnId, Thang, MoTa, GiaTri1, GiaTri2, SoDong, TrangThai, LucPhatHien, LucKiem)
    OUTPUT inserted.Id, 'PHATHIEN' INTO @ls
    SELECT f.Khoa, f.Loai, f.DuAnId, f.Thang, f.MoTa, f.GT1, f.GT2, f.SoDong, 0, @Luc, @Luc FROM #f f
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SAISOT s WHERE s.Khoa = f.Khoa);
    UPDATE s SET TrangThai = 3, LucXuLy = @Luc, LucKiem = @Luc
    OUTPUT inserted.Id, 'TUHET' INTO @ls
    FROM dbo.CL_SAISOT s
    WHERE s.TrangThai IN (0, 2) AND (@DuAnId IS NULL OR s.DuAnId = @DuAnId) AND s.Thang >= @Tu AND s.Thang < @Den
      AND NOT EXISTS (SELECT 1 FROM #f f WHERE f.Khoa = s.Khoa);
    INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi)
    SELECT l.Id, l.HanhDong, CASE l.HanhDong WHEN 'TUHET' THEN N'Lần quét sau không còn sai sót.' WHEN 'MOLAI' THEN N'Số liệu đổi / sai sót xuất hiện lại.' ELSE s.MoTa END, @Nguoi
    FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IS NOT NULL;

    -- báo người theo dõi chi phí (bit 16 phân công CEO; không có thì ceo): một nhắc việc / người / ngày, cộng dồn số mục mới
    DECLARE @Moi INT = (SELECT COUNT(*) FROM @ls WHERE HanhDong IN ('PHATHIEN', 'MOLAI'));
    IF @Moi > 0
    BEGIN
        DECLARE @Den2 TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Den2 SELECT DISTINCT a.Id
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
        WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16
          AND (q.DuAnId IS NULL OR q.DuAnId IN (SELECT s.DuAnId FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IN ('PHATHIEN', 'MOLAI')));
        IF NOT EXISTS (SELECT 1 FROM @Den2) INSERT @Den2 SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @Url NVARCHAR(200) = N'/ChamCongNhanSuChinhLy?slnhanh=1&saisot=1';
        DECLARE @TongMo INT = (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE TrangThai = 0);
        DECLARE @TieuDe NVARCHAR(300) = N'Sai sót chấm công – chi phí: ' + CAST(@TongMo AS NVARCHAR(10)) + N' mục cần khắc phục / giải trình';
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = CAST(@Moi AS NVARCHAR(10)) + N' sai sót mới (tính trùng chi phí, lệch ghi nhận, thiếu thành tiền, chi trả lệch chấm công). Mở «Nhập nhanh sản lượng › Sai sót» để khắc phục hoặc giải trình.', Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE n SET TieuDe = @TieuDe, NoiDung = @Nd, NgayNhac = GETDATE(), MucDo = 'bad'
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Den2 d ON d.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, 'bad', 0, 0, GETDATE(), ISNULL(@Nguoi, N'tu-dong'), GETDATE()
        FROM @Den2 d WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                                       AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
    END
    SELECT @Moi AS Moi, (SELECT COUNT(*) FROM #f) AS DangCo;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SAISOT
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51480, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
            @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT),
            @LyDo NVARCHAR(1000) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.LyDo'), N''))),
            @Loc VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.Loc'), 'mo');
    IF @iLenh = 'ss-tong'   -- dự án (trong quyền xem) đang có sai sót — cho link từ chuông / chọn dự án trong hộp Sai sót
    BEGIN
        SELECT (SELECT JSON_QUERY(ISNULL((
                    SELECT x.DuAnId, d.MaDuAn, d.TenDuAn, x.SoMo, x.SoGiaiTrinh
                    FROM (SELECT s.DuAnId, SUM(CASE WHEN s.TrangThai = 0 THEN 1 ELSE 0 END) SoMo, SUM(CASE WHEN s.TrangThai = 2 THEN 1 ELSE 0 END) SoGiaiTrinh
                          FROM dbo.CL_SAISOT s WHERE s.TrangThai IN (0, 2) GROUP BY s.DuAnId) x
                    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                    WHERE dbo.fn_CL_CHAMNHANH_Quyen(@u, x.DuAnId) & 1 = 1
                    ORDER BY x.SoMo DESC, d.MaDuAn FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS J;
        RETURN;
    END
    IF @Id IS NOT NULL SELECT @DuAnId = DuAnId FROM dbo.CL_SAISOT WHERE Id = @Id;
    IF @DuAnId IS NULL THROW 51481, N'Chưa chọn dự án.', 1;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    IF @Q & 1 = 0 THROW 51482, N'Bạn chưa được phân công chấm công dự án này.', 1;
    DECLARE @ThongBao NVARCHAR(500) = NULL;

    IF @iLenh = 'ss-kiem'
        EXEC dbo.sp_CL_SAISOT_Quet @DuAnId = @DuAnId, @Nguoi = @u;
    ELSE IF @iLenh IN ('ss-khacphuc', 'ss-giaitrinh', 'ss-molai')
    BEGIN
        DECLARE @Loai VARCHAR(30), @Thang DATE, @TT TINYINT;
        SELECT @Loai = Loai, @Thang = Thang, @TT = TrangThai FROM dbo.CL_SAISOT WHERE Id = @Id;
        IF @Loai IS NULL THROW 51483, N'Không tìm thấy sai sót.', 1;
        IF @iLenh = 'ss-giaitrinh'
        BEGIN
            IF @Q & 2 = 0 THROW 51484, N'Bạn không có quyền giải trình (cần quyền chấm công hộ / cập nhật dự án này).', 1;
            IF LEN(@LyDo) < 5 THROW 51485, N'Nhập lý do giải trình (ít nhất 5 ký tự).', 1;
            UPDATE dbo.CL_SAISOT SET TrangThai = 2, GiaiTrinh = @LyDo, GT1_GiaiTrinh = GiaTri1, GT2_GiaiTrinh = GiaTri2, NguoiXuLy = @u, LucXuLy = GETDATE() WHERE Id = @Id;
            INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi) VALUES (@Id, 'GIAITRINH', @LyDo, @u);
            SET @ThongBao = N'Đã ghi giải trình.';
        END
        ELSE IF @iLenh = 'ss-molai'
        BEGIN
            IF @Q & 2 = 0 THROW 51484, N'Bạn không có quyền với sai sót của dự án này.', 1;
            IF @TT <> 2 THROW 51486, N'Chỉ bỏ được giải trình của sai sót đã giải trình.', 1;
            UPDATE dbo.CL_SAISOT SET TrangThai = 0, NguoiXuLy = @u, LucXuLy = GETDATE() WHERE Id = @Id;
            INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi) VALUES (@Id, 'BOGIAITRINH', N'Bỏ giải trình, mở lại sai sót.', @u);
            SET @ThongBao = N'Đã mở lại sai sót.';
        END
        ELSE
        BEGIN
            IF @Loai = 'LECH_CHITRA' THROW 51487, N'Chi trả lệch chấm công không tự sửa được (không đổi số đã chi) — bổ sung chấm công ở lưới hoặc ghi giải trình.', 1;
            IF @Loai IN ('TRUNG_CHITRA', 'LECH_GHINHAN') AND @Q & 8 = 0
                THROW 51488, N'Khắc phục sai sót chi phí cần quyền DUYỆT CUỐI (ra chi phí) — nhờ ceo hoặc người được uỷ quyền, hoặc ghi giải trình.', 1;
            IF @Loai = 'THIEU_TIEN' AND @Q & 2 = 0 THROW 51484, N'Bạn không có quyền cập nhật chấm công dự án này.', 1;
            DECLARE @DuLieu NVARCHAR(MAX) = NULL, @Khoa NVARCHAR(30) = N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%';
            SET XACT_ABORT ON;
            BEGIN TRAN;
            IF @Loai = 'TRUNG_CHITRA'
            BEGIN
                SET @DuLieu = (SELECT k.* FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                               WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @Khoa AND k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' FOR JSON PATH);
                DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @Khoa AND k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%';
                SET @ThongBao = N'Đã xoá ' + CAST(@@ROWCOUNT AS NVARCHAR(10)) + N' khoản ghi nhận trùng (bản sao lưu trong lịch sử sai sót).';
            END
            ELSE IF @Loai = 'LECH_GHINHAN'
            BEGIN
                SET @DuLieu = (SELECT k.Id, k.ThanhTienThucTe, k.GhiChu FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                               WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @Khoa FOR JSON PATH);
                EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId = @DuAnId, @Ngay = @Thang, @Nguoi = @u;
                SET @ThongBao = N'Đã đồng bộ lại «Ghi nhận chi phí thực tế» theo chấm công.';
            END
            ELSE IF @Loai = 'THIEU_TIEN'
            BEGIN
                EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAnId, @Thang = @Thang, @Nguoi = @u;   -- lịch sử ở CL_THANHTIEN_LS; tháng chốt tự bỏ qua
                SET @ThongBao = N'Đã tính lại thành tiền theo mức công hiện hành.';
            END
            INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, DuLieu, Nguoi) VALUES (@Id, 'KHACPHUC', @ThongBao, @DuLieu, @u);
            COMMIT;
            SET XACT_ABORT OFF;
            EXEC dbo.sp_CL_SAISOT_Quet @DuAnId = @DuAnId, @Nguoi = @u;
            IF EXISTS (SELECT 1 FROM dbo.CL_SAISOT WHERE Id = @Id AND TrangThai = 3)
                UPDATE dbo.CL_SAISOT SET TrangThai = 1, NguoiXuLy = @u, LucXuLy = GETDATE() WHERE Id = @Id;
            ELSE
                SET @ThongBao = @ThongBao + N' Sai sót vẫn còn: ' + ISNULL((SELECT MoTa FROM dbo.CL_SAISOT WHERE Id = @Id), N'')
                              + CASE WHEN @Loai = 'THIEU_TIEN' THEN N' → khai mức công cho người/việc (Nhân sự chỉnh lý) hoặc ghi giải trình; tháng đã chốt không tự tính lại.' ELSE N'' END;
        END
    END
    ELSE IF @iLenh <> 'ss-ds' THROW 51489, N'Chức năng không hợp lệ.', 1;

    SELECT (
        SELECT @ThongBao AS ThongBao, @Q AS Quyen,
               (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE DuAnId = @DuAnId AND TrangThai = 0) AS SoMo,
               (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE DuAnId = @DuAnId AND TrangThai = 2) AS SoGiaiTrinh,
               (SELECT MAX(LucKiem) FROM dbo.CL_SAISOT WHERE DuAnId = @DuAnId) AS LucKiem,
               JSON_QUERY(ISNULL((
                   SELECT s.Id, s.Loai, CONVERT(VARCHAR(7), s.Thang, 23) AS Thang, s.MoTa, s.GiaTri1, s.GiaTri2, s.SoDong, s.TrangThai, s.GiaiTrinh,
                          s.NguoiXuLy, CONVERT(VARCHAR(16), s.LucXuLy, 120) AS LucXuLy, CONVERT(VARCHAR(16), s.LucPhatHien, 120) AS LucPhatHien, s.SoLanGap,
                          CASE WHEN s.Loai = 'LECH_CHITRA' THEN 0 WHEN s.Loai = 'THIEU_TIEN' THEN CASE WHEN @Q & 2 = 2 THEN 1 ELSE 0 END
                               ELSE CASE WHEN @Q & 8 = 8 THEN 1 ELSE 0 END END AS CoKhacPhuc,
                          -- 07/12: THIẾU THÀNH TIỀN → từng ô + lý do cụ thể (tối đa 50) để mở đúng ngày trên lưới sửa
                          CASE WHEN s.Loai = 'THIEU_TIEN' AND s.TrangThai IN (0, 2) THEN JSON_QUERY((
                              SELECT TOP 50 CONVERT(VARCHAR(10), cc.NgayChamCong, 23) AS Ngay, CAST(cc.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu,
                                     cv.TenGoi AS CongViec, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong,
                                     CASE WHEN ISNULL(cv.LoaiChamCongId, 1) <> 2 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) = 0
                                               THEN N'Việc tính theo GIỜ nhưng ô chỉ có khối lượng — nhập số giờ (hoặc đổi cách tính của việc ở danh mục)'
                                          WHEN cv.LoaiChamCongId = 2 AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) = 0
                                               THEN N'Việc tính theo KHỐI LƯỢNG nhưng ô chỉ có giờ — nhập khối lượng'
                                          WHEN ISNULL(mc.MucCong, 0) = 0 THEN N'Chưa có mức công người × việc tại ngày này — khai ở «Đơn giá»'
                                          ELSE N'Chưa tính lại thành tiền — bấm «Khắc phục»' END
                                     + CASE WHEN ISNULL(v.IsDieuChinh, 1) = 0 THEN N' (dòng đã khoá)' ELSE N'' END AS LyDo
                              FROM dbo.CHAMCONGNHANSUCHINHLY cc
                              JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                              LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = cc.NhanSuId
                              OUTER APPLY (SELECT TOP 1 m.MucCong FROM dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, v.CongViecId, cc.NgayChamCong, v.MucCong) m) mc
                              WHERE cc.DuAnId = s.DuAnId AND ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= s.Thang AND cc.NgayChamCong < DATEADD(MONTH, 1, s.Thang)
                                AND ISNULL(v.ThanhTien, 0) = 0 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0
                              ORDER BY cc.NgayChamCong, t.HoTen FOR JSON PATH))
                          -- 07/12: CHI TRẢ LỆCH CHẤM CÔNG → so từng người (chi trả HR_THOIVU_CHITRA ↔ thành tiền chấm công), lệch lớn trước
                               WHEN s.Loai = 'LECH_CHITRA' AND s.TrangThai IN (0, 2) THEN JSON_QUERY((
                              SELECT TOP 50 CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, ISNULL(t.HoTen, n.HoTen) AS HoTen, t.MaNhanSu,
                                     n.ChiTra, n.ChamCong, n.ChiTra - n.ChamCong AS Lech, n.SoO, n.NoiDung,
                                     CASE WHEN n.ChamCong = 0 AND n.SoO = 0 THEN N'Có chi trả nhưng chưa có ô chấm công nào trong tháng — bổ sung chấm công'
                                          WHEN n.ChamCong = 0 THEN N'Có ô chấm công nhưng thành tiền = 0 — xem mục «Thiếu thành tiền»'
                                          WHEN n.ChiTra = 0 THEN N'Có chấm công nhưng không có trong bảng chi trả tháng này'
                                          WHEN n.ChiTra > n.ChamCong THEN N'Chi trả nhiều hơn chấm công — thiếu ngày / khối lượng, hoặc chi khoản khác (thưởng, phụ cấp…)'
                                          ELSE N'Chi trả ít hơn chấm công — kiểm đơn giá, ô chấm dư hoặc chi ở tháng khác' END AS LyDo
                              FROM (SELECT x.NhanSuId, MAX(x.HoTen) AS HoTen, SUM(x.ChiTra) AS ChiTra, SUM(x.ChamCong) AS ChamCong, SUM(x.SoO) AS SoO, MAX(x.NoiDung) AS NoiDung
                                    FROM (SELECT h.NhanSuId, h.HoTen, CAST(ISNULL(h.ThanhTien, 0) AS DECIMAL(18, 0)) AS ChiTra, CAST(0 AS DECIMAL(18, 0)) AS ChamCong, 0 AS SoO, h.NoiDung
                                          FROM dbo.HR_THOIVU_CHITRA h
                                          WHERE h.DuAnId = s.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(s.Thang) AND h.Thang = MONTH(s.Thang)
                                          UNION ALL
                                          SELECT cc.NhanSuId, NULL, 0, CAST(ISNULL(v.ThanhTien, 0) AS DECIMAL(18, 0)), 1, NULL
                                          FROM dbo.CHAMCONGNHANSUCHINHLY cc
                                          JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          WHERE cc.DuAnId = s.DuAnId AND ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= s.Thang AND cc.NgayChamCong < DATEADD(MONTH, 1, s.Thang)) x
                                    GROUP BY x.NhanSuId) n
                              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                              WHERE ABS(n.ChiTra - n.ChamCong) >= 1000
                              ORDER BY ABS(n.ChiTra - n.ChamCong) DESC FOR JSON PATH)) END AS ChiTiet
                   FROM dbo.CL_SAISOT s
                   WHERE s.DuAnId = @DuAnId AND (@Loc = 'tat' OR (@Loc = 'mo' AND s.TrangThai IN (0, 2)) OR (@Loc = 'xong' AND s.TrangThai IN (1, 3)))
                   ORDER BY CASE s.TrangThai WHEN 0 THEN 0 WHEN 2 THEN 1 ELSE 2 END, s.Thang DESC, s.Loai
                   FOR JSON PATH), N'[]')) AS Ds
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS J;
END
GO

/* =====================================================================================================================
   10/12/2026 — THEO DÕI CHẤM CÔNG TẠI CÔNG TY · ĐỢT 2 (chủ dự án «làm tiếp» + «bảng quản lý chấm công này công khai cho mọi nhân viên công ty,
   ai chưa chấm công thì cảnh báo» + «theo ngày mà nhân viên chấm công dự án thì cũng ghi nhận vào đây, xem như có chấm công công ty»)
   Bản đầy đủ dbo.sp_CC_CongTy_TheoDoi (thay bản Đợt 1 — cc_congty_theodoi_dot1_10-12.sql), thêm:
     - Máy chấm công tự đẩy dữ liệu (không có chức năng kéo): hôm đó máy chưa gửi lượt nào → người hay chấm bằng máy = «CHOMAY» (không tính chưa chấm,
       không nhắc) + MayCuoi (lượt máy gần nhất) để quản lý biết máy ngừng gửi.
     - Ngày có chấm công dự án (quét mã dự án · điểm danh có mặt / muộn / nửa ngày · bảng công dự án CHAMCONGNHANSUCHINHLY) = đã chấm công ty (nơi «DA»).
     - ctytd-congkhai  : bảng CÔNG KHAI mọi nhân viên có tài khoản — cả công ty, chỉ trạng thái / giờ vào ra / nơi / dự án (không khoảng cách, ảnh, sai lệch)
                         + «Toi» (bản thân) để cảnh báo «Bạn chưa chấm công».
     - ctytd-nhactudong: job 30 phút (sp_CC_CongTy_NhacTuDong ← NhacVanHanh) — chuông «Chưa chấm công hôm nay» (giờ vào ca + 30′ → hết ca, trừ Chủ nhật,
                         nghỉ phép, làm từ xa, công tác, đã chấm dự án; khoá NHACCC|ngày chung nút «Nhắc») + «Chưa chấm giờ ra» (hết ca + 60′ → 23:00, NHACRA|ngày).
     - ctytd-suagio / ctytd-lichsu / ctytd-phuchoi: người quản lý sửa giờ vào / ra tại dòng (lý do bắt buộc, cấp dưới hoặc Sửa/Duyệt QLCC, không tự sửa),
                         tháng đã chốt chi trả chỉ ceo (SauChi), bản cũ vào CC_CONGTY_SUAGIO + CHAMCONG_LICHSU, phục hồi theo lần, chuông cho người được sửa.
     - ctytd-tongquan  : thêm TrangThai đã gộp dự án, CoSua, DaSua.
   Idempotent. DEV trước → kiểm → PROD (khi chủ dự án «chạy PROD») → so md5.
   Đã chạy: DEV 10/12/2026 · PROD 10/12/2026 («Chạy PROD») — md5 sp_CC_CongTy_TheoDoi 2900A219, sp_CC_CongTy_NhacTuDong 0247AA47 khớp DEV; sao lưu bản trước _bk_sp_CC_CongTy_TheoDoi_PROD_truoc_dot2_20261210.sql (phục hồi: chạy lại cc_congty_theodoi_dot1_10-12.sql)
   ===================================================================================================================== */
IF OBJECT_ID('dbo.CC_CONGTY_SUAGIO', 'U') IS NULL
CREATE TABLE dbo.CC_CONGTY_SUAGIO (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CC_CONGTY_SUAGIO PRIMARY KEY DEFAULT NEWID(),
    TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
    Ngay        DATE NOT NULL,
    ChamCongId  UNIQUEIDENTIFIER NULL,
    Loai        VARCHAR(10) NOT NULL,          -- SUA / TAO (chưa có dòng, tạo mới) / PHUCHOI
    GioVaoCu    DATETIME NULL, GioRaCu DATETIME NULL,
    GioVaoMoi   DATETIME NULL, GioRaMoi DATETIME NULL,
    LyDo        NVARCHAR(500) NULL,
    SauChi      BIT NOT NULL CONSTRAINT DF_CC_CONGTY_SUAGIO_SC DEFAULT 0,   -- sửa khi tháng đã chốt chi trả (chỉ ceo)
    NguoiSua    NVARCHAR(100) NULL,
    NgaySua     DATETIME NOT NULL CONSTRAINT DF_CC_CONGTY_SUAGIO_NS DEFAULT GETDATE(),
    TuLanId     UNIQUEIDENTIFIER NULL          -- phục hồi: lần sửa được phục hồi
);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_NHAC_TUDONG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CC_NHAC_TUDONG', N'{"BatChuaCham":true,"BatThieuRa":true}', N'Tự động nhắc (chuông) nhân viên công ty chưa chấm công / chưa chấm giờ ra trong ngày — sp_CC_CongTy_NhacTuDong mỗi 30 phút', 'claude:ctytd-dot2-1012', GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CC_CONGTY_SUAGIO_Tk' AND object_id = OBJECT_ID('dbo.CC_CONGTY_SUAGIO'))
    CREATE INDEX IX_CC_CONGTY_SUAGIO_Tk ON dbo.CC_CONGTY_SUAGIO (TaiKhoanId, Ngay);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_CongTy_TheoDoi
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(@iNguoi)), N'');
    IF @u IS NULL OR @u LIKE N'ns:%' THROW 51801, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---------- ctytd-ghi: người chấm tự ghi lượt vừa chấm (sau ChamCongTaiHienTruong/Post thành công) ---------- */
    IF @iLenh = 'ctytd-ghi'
    BEGIN
        DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @Tk IS NULL THROW 51802, N'Không tìm thấy tài khoản.', 1;
        DECLARE @Kieu VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @Vao BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1),
                @Lat DECIMAL(12, 8) = TRY_CONVERT(DECIMAL(12, 8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12, 8) = TRY_CONVERT(DECIMAL(12, 8), JSON_VALUE(@j, '$.Lon')),
                @Acc INT = TRY_CONVERT(INT, ROUND(TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')), 0)), @MayAnh BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.MayAnh')), 0);
        IF @Kieu NOT IN ('CTY', 'WFH', 'CONGTAC', 'DUAN') SET @Kieu = 'CTY';
        IF @Lat NOT BETWEEN -90 AND 90 OR @Lon NOT BETWEEN -180 AND 180 SELECT @Lat = NULL, @Lon = NULL;
        DECLARE @Cc UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @Tk AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao);
        -- chống ghi trùng: cùng người + cùng loại trong 2 phút
        IF EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN WHERE TaiKhoanId = @Tk AND Ngay = @HomNay AND Loai = CASE WHEN @Vao = 1 THEN 'VAO' ELSE 'RA' END AND ThoiGian > DATEADD(MINUTE, -2, GETDATE()))
        BEGIN SELECT (SELECT 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Kc INT, @Bk INT, @TenCty NVARCHAR(300);
        IF @Lat IS NOT NULL AND @Kieu = 'CTY'
            SELECT TOP 1 @Kc = CAST(ROUND(geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326)), 0) AS INT), @Bk = ISNULL(v.BanKinhM, 200), @TenCty = v.Ten
            FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'CONGTY' AND v.LAT IS NOT NULL AND v.LON IS NOT NULL
            ORDER BY geography::Point(@Lat, @Lon, 4326).STDistance(geography::Point(v.LAT, v.LON, 4326));
        DECLARE @Ngoai BIT = CASE WHEN @Kc IS NOT NULL AND @Kc > @Bk + ISNULL(CASE WHEN @Acc < 100 THEN @Acc END, 0) THEN 1 ELSE 0 END;
        INSERT dbo.CC_CONGTY_SUKIEN (TaiKhoanId, Ngay, Loai, Kieu, ChamCongId, Lat, Lon, DoChinhXacM, KhoangCachM, BanKinhM, NgoaiBanKinh, MayAnh, NguoiTao)
        VALUES (@Tk, @HomNay, CASE WHEN @Vao = 1 THEN 'VAO' ELSE 'RA' END, @Kieu, @Cc, @Lat, @Lon, @Acc, @Kc, @Bk, @Ngoai, @MayAnh, LEFT(@u, 100));
        SELECT (SELECT @Kc AS KhoangCachM, @Bk AS BanKinhM, @Ngoai AS NgoaiBanKinh, @TenCty AS CongTy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ctytd-tongquan: «Theo dõi hôm nay» ---------- */
    IF @iLenh IN ('ctytd-tongquan', 'ctytd-congkhai', 'ctytd-nhactudong')
    BEGIN
        /* Đợt 2 (10/12): ctytd-congkhai = bảng CÔNG KHAI cho mọi nhân viên có tài khoản (chủ dự án «công khai cho mọi nhân viên công ty») — cả công ty,
           chỉ trạng thái / giờ vào ra / nơi, KHÔNG khoảng cách, ảnh, sai lệch; ctytd-nhactudong = job nhắc tự động (chỉ «he-thong:nhac»). Cả hai đọc
           hn-tongquan với phạm vi toàn công ty (tài khoản ceo — chỉ đọc). */
        DECLARE @TkToi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @iLenh = 'ctytd-nhactudong' AND @u <> N'he-thong:nhac' THROW 51810, N'Lệnh dành cho hệ thống.', 1;
        IF @iLenh = 'ctytd-congkhai' AND @TkToi IS NULL THROW 51811, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @uXem NVARCHAR(100) = CASE WHEN @iLenh = 'ctytd-tongquan' THEN @u
                                           ELSE ISNULL((SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0), @u) END;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ctytd-nhactudong' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        DECLARE @R TABLE (Json NVARCHAR(MAX));
        DECLARE @jg NVARCHAR(MAX) = (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT @R EXEC dbo.sp_CL_CHAMNHANH @iLenh = 'hn-tongquan', @iJson = @jg, @iNguoi = @uXem;   -- cùng phạm vi + trạng thái màn «Hôm nay»
        DECLARE @G NVARCHAR(MAX) = (SELECT TOP 1 Json FROM @R);
        IF @G IS NULL OR ISJSON(@G) = 0 THROW 51803, N'Không đọc được dữ liệu chấm công hôm nay.', 1;

        -- ca (đang dùng), ca mặc định = ca bắt đầu sớm nhất (như hn-tongquan)
        DECLARE @Ca TABLE (Id UNIQUEIDENTIFIER, Ten NVARCHAR(200), KyHieu NVARCHAR(20), Bd TIME, Kt TIME);
        INSERT @Ca SELECT Id, TenCa, KyHieu, ThoiGianBatDau, ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL AND ThoiGianKetThuc IS NOT NULL;
        DECLARE @CaMd UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM @Ca ORDER BY Bd);
        DECLARE @Bay TIME = CAST(GETDATE() AS TIME);

        DECLARE @Ds TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVaoS VARCHAR(5), GioRaS VARCHAR(5), MuonHn INT, HienTruong NVARCHAR(200),
                           CcId UNIQUEIDENTIFIER, GhiChu NVARCHAR(2000), LatV DECIMAL(12, 8), LonV DECIMAL(12, 8), LatR DECIMAL(12, 8), LonR DECIMAL(12, 8), TaiHt BIT,
                           Noi VARCHAR(5), CaId UNIQUEIDENTIFIER, Muon INT, VeSom INT, ThieuRa BIT, KcV INT, KcR INT, BkV INT, NgoaiBk BIT, KhongAnh BIT, MayAnh BIT, GioLa BIT,
                           NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DuAn NVARCHAR(200), DaNhac BIT);
        INSERT @Ds (TkId, TrangThai, GioVaoS, GioRaS, MuonHn, HienTruong, NsId, HoTen, PhongBan, DaNhac)
        SELECT TkId, TrangThai, GioVao, GioRa, ISNULL(Muon, 0), HienTruong, NsId, HoTen, PhongBan, ISNULL(DaNhac, 0)
        FROM OPENJSON(@G, '$.Ds') WITH (TkId UNIQUEIDENTIFIER, TrangThai VARCHAR(10), GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, HienTruong NVARCHAR(200),
                                        NsId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), DaNhac BIT);

        UPDATE d SET CcId = c.Id, GhiChu = c.GhiChu, LatV = c.LAT, LonV = c.LON, LatR = c.LAT_RA, LonR = c.LON_RA, TaiHt = ISNULL(c.IsChamCongTaiHienTruong, 0)
        FROM @Ds d CROSS APPLY (SELECT TOP 1 x.Id, x.GhiChu, x.LAT, x.LON, x.LAT_RA, x.LON_RA, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                                WHERE x.NhanVienId = d.TkId AND CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.GioVao) c;

        -- Đợt 2 (chủ dự án 10/12): ngày nhân viên CÓ CHẤM CÔNG DỰ ÁN (quét mã dự án · điểm danh có mặt / muộn / nửa ngày · bảng công dự án)
        -- = có chấm công công ty: chưa chấm ở công ty → tính «đã chấm» (nơi DA, không muộn / thiếu ra — giờ giấc do dự án quản lý)
        UPDATE d SET DuAn = x.Ma
        FROM @Ds d CROSS APPLY (SELECT TOP 1 ISNULL(NULLIF(da.MaDuAn, N''), da.TenDuAn) AS Ma
                                FROM (SELECT l.DuAnId, 1 AS Uu FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = d.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                      UNION ALL SELECT dd.DuAnId, 2 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = d.NsId AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'M', 'NN')
                                      UNION ALL SELECT k.DuAnId, 3 FROM dbo.CHAMCONGNHANSUCHINHLY k WHERE k.NhanSuId = d.NsId AND CAST(k.NgayChamCong AS DATE) = @Ngay AND ISNULL(k.IsDeleted, 0) = 0) s
                                JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = s.DuAnId ORDER BY s.Uu) x
        WHERE d.NsId IS NOT NULL AND d.CcId IS NULL;
        UPDATE @Ds SET TrangThai = 'DU' WHERE DuAn IS NOT NULL AND TrangThai IN ('CHUA', 'VAO');

        -- Máy chấm công TỰ ĐẨY từng lượt vào hệ thống lúc chấm (api LienThongMayChamCong/check-in → sp_LienThongMayChamCong_CheckInOut, dòng không toạ độ;
        -- phần mềm KHÔNG có chức năng kéo dữ liệu từ máy). Hôm đó máy chưa gửi lượt nào (máy / kết nối ngừng) → người hay chấm bằng máy (dòng máy trong 14 ngày)
        -- là «CHOMAY» (chờ dữ liệu máy), KHÔNG tính chưa chấm, không nhắc / không hiện đỏ trên bảng công khai; máy gửi bù (có giờ chấm gốc) là tự đúng lại.
        DECLARE @DaNhapMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE CAST(x.NgayThang AS DATE) = @Ngay AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                              AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @MayCuoi DATETIME = (SELECT MAX(CASE WHEN x.GioRa > x.GioVao THEN x.GioRa ELSE x.GioVao END) FROM dbo.CHAMCONG x
                                     WHERE x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                       AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%');
        IF @DaNhapMay = 0
            UPDATE d SET TrangThai = 'CHOMAY' FROM @Ds d
            WHERE d.TrangThai = 'CHUA' AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = d.TkId AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                      AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0);

        -- nơi chấm
        UPDATE @Ds SET Noi = CASE WHEN DuAn IS NOT NULL THEN 'DA'
                                  WHEN GioVaoS IS NULL THEN NULL
                                  WHEN GhiChu LIKE N'%làm từ xa%' OR TrangThai = 'WFH' THEN 'WFH'
                                  WHEN GhiChu LIKE N'%công tác%' THEN 'CT'
                                  WHEN HienTruong IS NOT NULL OR GhiChu LIKE N'%hiện trường%' THEN 'HT'
                                  WHEN CcId IS NOT NULL AND LatV IS NULL AND ISNULL(TaiHt, 0) = 0 THEN 'MAY'
                                  ELSE 'CTY' END;

        -- ca theo giờ vào thực tế: ca bắt đầu MUỘN NHẤT mà giờ bắt đầu ≤ giờ vào + 60 phút (10:50 → ca hành chính, muộn; 12:30 → ca chiều);
        -- không ca nào → ca mặc định; chưa vào → ca mặc định
        UPDATE d SET CaId = ISNULL(k.Id, @CaMd)
        FROM @Ds d OUTER APPLY (SELECT TOP 1 c.Id FROM @Ca c WHERE d.GioVaoS IS NOT NULL AND c.Bd <= DATEADD(MINUTE, 60, TRY_CONVERT(TIME, d.GioVaoS))
                                  AND TRY_CONVERT(TIME, d.GioVaoS) < '23:00'
                                ORDER BY c.Bd DESC) k;

        UPDATE d SET
            Muon = CASE WHEN d.GioVaoS IS NULL OR d.Noi IN ('CT', 'WFH', 'DA') THEN 0
                        WHEN d.MuonHn = 0 AND c.Id = @CaMd THEN 0                       -- hn-tongquan đã miễn (ngày đi / về công tác…)
                        WHEN DATEDIFF(MINUTE, c.Bd, TRY_CONVERT(TIME, d.GioVaoS)) > 15 THEN DATEDIFF(MINUTE, c.Bd, TRY_CONVERT(TIME, d.GioVaoS)) ELSE 0 END,
            VeSom = CASE WHEN d.GioRaS IS NULL OR d.Noi IN ('CT', 'DA') OR c.Kt IS NULL THEN 0
                         WHEN DATEDIFF(MINUTE, TRY_CONVERT(TIME, d.GioRaS), c.Kt) > 15 AND TRY_CONVERT(TIME, d.GioRaS) > TRY_CONVERT(TIME, d.GioVaoS) THEN DATEDIFF(MINUTE, TRY_CONVERT(TIME, d.GioRaS), c.Kt) ELSE 0 END,
            ThieuRa = CASE WHEN d.GioVaoS IS NOT NULL AND d.GioRaS IS NULL AND ISNULL(d.Noi, '') <> 'DA' AND (@Ngay < @HomNay OR @Bay > DATEADD(MINUTE, 60, c.Kt)) THEN 1 ELSE 0 END,
            GioLa = CASE WHEN d.GioVaoS IS NOT NULL AND (TRY_CONVERT(TIME, d.GioVaoS) < '05:00' OR (TRY_CONVERT(TIME, d.GioVaoS) > '21:00' AND c.Bd < '17:00')) THEN 1 ELSE 0 END
        FROM @Ds d JOIN @Ca c ON c.Id = d.CaId;

        -- khoảng cách tới điểm công ty gần nhất (chỉ lượt chấm tại công ty bằng điện thoại)
        UPDATE d SET KcV = v.Kc, BkV = v.Bk
        FROM @Ds d CROSS APPLY (SELECT TOP 1 CAST(ROUND(geography::Point(d.LatV, d.LonV, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326)), 0) AS INT) AS Kc, ISNULL(p.BanKinhM, 200) AS Bk
                                FROM dbo.HT_VITRI_MACDINH p WHERE p.Loai = 'CONGTY' AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
                                ORDER BY geography::Point(d.LatV, d.LonV, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326))) v
        WHERE d.Noi = 'CTY' AND d.LatV IS NOT NULL AND d.LatV BETWEEN -90 AND 90 AND d.LonV BETWEEN -180 AND 180;
        UPDATE d SET KcR = v.Kc
        FROM @Ds d CROSS APPLY (SELECT TOP 1 CAST(ROUND(geography::Point(d.LatR, d.LonR, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326)), 0) AS INT) AS Kc
                                FROM dbo.HT_VITRI_MACDINH p WHERE p.Loai = 'CONGTY' AND p.LAT IS NOT NULL AND p.LON IS NOT NULL
                                ORDER BY geography::Point(d.LatR, d.LonR, 4326).STDistance(geography::Point(p.LAT, p.LON, 4326))) v
        WHERE d.Noi = 'CTY' AND d.LatR IS NOT NULL AND d.LatR BETWEEN -90 AND 90 AND d.LonR BETWEEN -180 AND 180;

        UPDATE d SET
            NgoaiBk = CASE WHEN d.KcV > d.BkV + ISNULL(sv.Acc, 0) OR d.KcR > d.BkV + ISNULL(sr.Acc, 0) THEN 1 ELSE 0 END,
            KhongAnh = CASE WHEN d.CcId IS NOT NULL AND d.LatV IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = d.CcId) THEN 1 ELSE 0 END,
            MayAnh = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.MayAnh = 1) THEN 1 ELSE 0 END
        FROM @Ds d
        OUTER APPLY (SELECT MAX(CASE WHEN s.DoChinhXacM < 100 THEN s.DoChinhXacM END) AS Acc FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.Loai = 'VAO') sv
        OUTER APPLY (SELECT MAX(CASE WHEN s.DoChinhXacM < 100 THEN s.DoChinhXacM END) AS Acc FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = d.TkId AND s.Ngay = @Ngay AND s.Loai = 'RA') sr;

        DECLARE @BoSung INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@G, '$.SoBoSungCho')), 0);
        DECLARE @CaMdBd TIME = (SELECT Bd FROM @Ca WHERE Id = @CaMd), @CaMdKt TIME = (SELECT Kt FROM @Ca WHERE Id = @CaMd);

        /* ---------- ctytd-congkhai: bảng công khai (mọi nhân viên) ---------- */
        IF @iLenh = 'ctytd-congkhai'
        BEGIN
            SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.ChuNhat')), 0) AS ChuNhat,
                    CONVERT(VARCHAR(5), @CaMdBd, 108) AS CaBd, CONVERT(VARCHAR(5), @CaMdKt, 108) AS CaKt,
                    CASE WHEN @Ngay = @HomNay AND CAST(GETDATE() AS TIME) >= DATEADD(MINUTE, 15, ISNULL(@CaMdBd, '08:00')) THEN 1 ELSE 0 END AS QuaGioVao, @DaNhapMay AS DaNhapMay, CONVERT(VARCHAR(16), @MayCuoi, 120) AS MayCuoi,
                    JSON_QUERY((SELECT TrangThai, GioVaoS AS GioVao, GioRaS AS GioRa, Muon, ThieuRa, CASE WHEN Noi = 'MAY' THEN 'CTY' ELSE Noi END AS Noi, DuAn
                                FROM @Ds WHERE TkId = @TkToi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Toi,
                    JSON_QUERY((SELECT COUNT(*) AS Tong,
                                       SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham,
                                       SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                                       SUM(CASE WHEN TrangThai = 'CHOMAY' THEN 1 ELSE 0 END) AS ChoMay,
                                       SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                                       SUM(CASE WHEN TrangThai IN ('NGHI', 'XINNGHI') THEN 1 ELSE 0 END) AS Nghi,
                                       SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 1 ELSE 0 END) AS NgoaiVP,
                                       SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa
                                FROM @Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS The,
                    JSON_QUERY(ISNULL((SELECT d.HoTen, ISNULL(d.PhongBan, N'Chưa có phòng ban') AS PhongBan, d.TrangThai, d.GioVaoS AS GioVao, d.GioRaS AS GioRa,
                                              d.Muon, d.VeSom, d.ThieuRa, CASE WHEN d.Noi = 'MAY' THEN 'CTY' ELSE d.Noi END AS Noi, d.DuAn,
                                              CASE WHEN d.TkId = @TkToi THEN 1 ELSE 0 END AS LaToi
                                       FROM @Ds d ORDER BY CASE d.TrangThai WHEN 'CHUA' THEN 0 ELSE 1 END, d.PhongBan, d.HoTen FOR JSON PATH), N'[]')) AS Ds
                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---------- ctytd-nhactudong: job 30 phút (NhacVanHanh) — CẢNH BÁO ai chưa chấm / quên giờ ra, mỗi người tối đa 1 lần / loại / ngày ----------
           Chưa chấm: từ giờ vào ca mặc định + 30 phút đến hết ca, trừ Chủ nhật, nghỉ phép / làm từ xa / công tác / đã chấm dự án (đã loại ở trên).
           Khoá «NHACCC|ngày» trùng khoá nút «Nhắc» của quản lý (hn-nhac) → không nhắc trùng. Quên giờ ra: sau hết ca + 60 phút, trước 23:00, khoá «NHACRA|ngày». */
        IF @iLenh = 'ctytd-nhactudong'
        BEGIN
            DECLARE @SoNhac INT = 0, @SoRa INT = 0, @KhoaCc NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23), @KhoaRa NVARCHAR(40) = N'NHACRA|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @CfN NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_NHAC_TUDONG');   -- bật / tắt từng loại nhắc
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@G, '$.ChuNhat')), 0) = 0
            BEGIN
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatChuaCham')), 1) = 1 AND @Bay >= DATEADD(MINUTE, 30, ISNULL(@CaMdBd, '08:00')) AND @Bay < ISNULL(@CaMdKt, '17:15')
                BEGIN
                    DECLARE @NdCc NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công hôm nay (ca bắt đầu ' + CONVERT(VARCHAR(5), ISNULL(@CaMdBd, '08:00'), 108)
                                                             + N'). Mở «Chấm công tại hiện trường» trên điện thoại để chấm (công ty, làm từ xa, công tác hoặc dự án). Nghỉ / làm ca khác thì gửi đơn để không bị tính thiếu công.',
                                                          Kieu = 'MOTLAN', Khoa = @KhoaCc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.TkId, 'NHAC', N'Chưa chấm công hôm nay', @NdCc, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM @Ds d WHERE d.TrangThai = 'CHUA'
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = d.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaCc + N'%');
                    SET @SoNhac = @@ROWCOUNT;
                END
                IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@CfN, '$.BatThieuRa')), 1) = 1 AND @Bay < '23:00'
                BEGIN
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.TkId, 'NHAC', N'Chưa chấm giờ ra hôm nay',
                           (SELECT Nd = N'Bạn đã chấm vào lúc ' + d.GioVaoS + N' nhưng chưa chấm giờ ra. Chấm ra ngay trên điện thoại; đã về mà quên thì gửi «Bổ sung công» ở Trang chủ › Công của tôi.',
                                   Kieu = 'MOTLAN', Khoa = @KhoaRa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                           N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), 'he-thong:nhac', GETDATE()
                    FROM @Ds d WHERE d.ThieuRa = 1
                      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = d.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaRa + N'%');
                    SET @SoRa = @@ROWCOUNT;
                END
            END
            SELECT (SELECT @SoNhac AS ChuaCham, @SoRa AS ThieuRa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        -- ctytd-tongquan: quyền sửa giờ theo dòng (Đợt 2) — ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; còn lại → cấp dưới (không tự sửa của mình)
        DECLARE @SuaTatCa BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkToi AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);

        -- «Vừa xảy ra»: 10 lượt vào / ra mới nhất trong phạm vi (ngày đang xem)
        DECLARE @Vxr NVARCHAR(MAX) = (
            SELECT TOP 10 CAST(e.TkId AS VARCHAR(36)) AS TkId, CAST(e.CcId AS VARCHAR(36)) AS CcId, e.Loai, CONVERT(VARCHAR(5), e.Gio, 108) AS Gio, e.Noi,
                   CASE WHEN e.Loai = 'VAO' THEN d.KcV ELSE d.KcR END AS KhoangCachM, d.BkV AS BanKinhM,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONG_DINHKEM a WHERE a.ChamCongId = e.CcId AND a.Loai = CASE WHEN e.Loai = 'VAO' THEN 1 ELSE 2 END) THEN 1 ELSE 0 END AS CoAnh,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUKIEN s WHERE s.TaiKhoanId = e.TkId AND s.Ngay = @Ngay AND s.Loai = e.Loai AND s.MayAnh = 1) THEN 1 ELSE 0 END AS MayAnh
            FROM (SELECT d.TkId, d.CcId, 'VAO' AS Loai, c.GioVao AS Gio, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioVao IS NOT NULL
                  UNION ALL
                  SELECT d.TkId, d.CcId, 'RA', c.GioRa, d.Noi FROM @Ds d JOIN dbo.CHAMCONG c ON c.Id = d.CcId WHERE c.GioRa IS NOT NULL) e
            JOIN @Ds d ON d.TkId = e.TkId
            ORDER BY e.Gio DESC FOR JSON PATH);

        SELECT (SELECT
            JSON_QUERY(@G) AS Goc,
            JSON_QUERY((SELECT
                SUM(CASE WHEN TrangThai IN ('VAO', 'DU') AND Noi IN ('CTY', 'MAY') THEN 1 ELSE 0 END) AS HienDien,
                SUM(CASE WHEN TrangThai = 'CHUA' OR Muon > 0 OR VeSom > 0 OR ThieuRa = 1 THEN 1 ELSE 0 END) AS BatThuong,
                SUM(CASE WHEN TrangThai = 'WFH' OR Noi IN ('WFH', 'CT', 'HT', 'DA') THEN 1 ELSE 0 END) AS NgoaiVanPhong,
                SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) + @BoSung AS ChoDuyet,
                SUM(CASE WHEN NgoaiBk = 1 OR KhongAnh = 1 OR MayAnh = 1 OR GioLa = 1 THEN 1 ELSE 0 END) AS SaiLech,
                SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham, SUM(CASE WHEN TrangThai = 'CHOMAY' THEN 1 ELSE 0 END) AS ChoMay, SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon,
                SUM(CASE WHEN VeSom > 0 THEN 1 ELSE 0 END) AS VeSom, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa
              FROM @Ds FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS The,
            JSON_QUERY(ISNULL((SELECT CAST(d.TkId AS VARCHAR(36)) AS TkId, CAST(d.CcId AS VARCHAR(36)) AS CcId, d.Noi, c.KyHieu AS Ca, c.Ten AS TenCa,
                                      CONVERT(VARCHAR(5), c.Bd, 108) AS CaBd, CONVERT(VARCHAR(5), c.Kt, 108) AS CaKt,
                                      d.Muon, d.VeSom, d.ThieuRa, d.KcV AS KhoangCachVao, d.KcR AS KhoangCachRa, d.BkV AS BanKinhM,
                                      d.NgoaiBk AS NgoaiBanKinh, d.KhongAnh, d.MayAnh, d.GioLa, d.TrangThai, d.DuAn, d.GioVaoS AS GioVao, d.GioRaS AS GioRa,
                                      CASE WHEN (@SuaTatCa = 1 OR d.TkId IN (SELECT Id FROM @Cap)) AND (d.TkId <> @TkToi OR dbo.fn_HT_LaCeo(@u) = 1) THEN 1 ELSE 0 END AS CoSua,
                                      (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = d.TkId AND g.Ngay = @Ngay) AS DaSua
                               FROM @Ds d LEFT JOIN @Ca c ON c.Id = d.CaId FOR JSON PATH), N'[]')) AS Them,
            JSON_QUERY(ISNULL(@Vxr, N'[]')) AS VuaXayRa,
            JSON_QUERY(ISNULL((SELECT KyHieu, Ten, CONVERT(VARCHAR(5), Bd, 108) AS Bd, CONVERT(VARCHAR(5), Kt, 108) AS Kt FROM @Ca ORDER BY Bd FOR JSON PATH), N'[]')) AS Cas,
            CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'CONGTY' AND LAT IS NOT NULL) THEN 1 ELSE 0 END AS CoViTriCongTy, @DaNhapMay AS DaNhapMay, CONVERT(VARCHAR(16), @MayCuoi, 120) AS MayCuoi
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- Đợt 2 (10/12): SỬA GIỜ VÀO / RA tại dòng — lý do bắt buộc, lưu bản cũ (CC_CONGTY_SUAGIO + CHAMCONG_LICHSU), phục hồi theo lần ----------
       Quyền: ceo / Sửa-Duyệt «Quản lý chấm công» → mọi người; người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp);
       không tự sửa giờ của mình (dùng đơn bổ sung công). Tháng đã chốt chi trả (fn_HR_LUONG_KhoaChiTra) → chỉ ceo, đánh dấu SauChi.
       Ngày tương lai không sửa. Báo chuông cho người được sửa. */
    IF @iLenh IN ('ctytd-suagio', 'ctytd-lichsu', 'ctytd-phuchoi')
    BEGIN
        DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @TkMe IS NULL THROW 51820, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @LaCeoS BIT = dbo.fn_HT_LaCeo(@u);
        DECLARE @SuaAll BIT = CASE WHEN @LaCeoS = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @CapS TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @CapS SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);

        DECLARE @SgId UNIQUEIDENTIFIER, @TkS UNIQUEIDENTIFIER, @NgS DATE, @VaoMoi DATETIME, @RaMoi DATETIME, @LyS NVARCHAR(500), @LoaiS VARCHAR(10) = 'SUA', @TuLan UNIQUEIDENTIFIER;
        IF @iLenh = 'ctytd-phuchoi'
        BEGIN
            SET @SgId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
            SELECT @TkS = TaiKhoanId, @NgS = Ngay, @VaoMoi = GioVaoCu, @RaMoi = GioRaCu, @TuLan = Id FROM dbo.CC_CONGTY_SUAGIO WHERE Id = @SgId;
            IF @TkS IS NULL THROW 51821, N'Không tìm thấy lần sửa cần phục hồi.', 1;
            SELECT @LoaiS = 'PHUCHOI', @LyS = LEFT(N'Phục hồi về trước lần sửa ' + (SELECT CONVERT(VARCHAR(16), NgaySua, 120) + N' (' + NguoiSua + N')' FROM dbo.CC_CONGTY_SUAGIO WHERE Id = @SgId)
                                                  + ISNULL(N': ' + NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), N''), 500);
        END
        ELSE
        BEGIN
            SET @TkS = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
            SET @NgS = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay'));
            IF @TkS IS NULL OR @NgS IS NULL THROW 51822, N'Thiếu người hoặc ngày.', 1;
        END
        IF NOT (@SuaAll = 1 OR @TkS IN (SELECT Id FROM @CapS) OR (@iLenh = 'ctytd-lichsu' AND (@TkS = @TkMe OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1)))
            THROW 51823, N'Bạn chỉ sửa / xem lịch sử giờ chấm công của người mình quản lý.', 1;

        IF @iLenh = 'ctytd-lichsu'
        BEGIN
            SELECT ISNULL((SELECT CAST(g.Id AS VARCHAR(36)) AS Id, g.Loai, CONVERT(VARCHAR(5), g.GioVaoCu, 108) AS VaoCu, CONVERT(VARCHAR(5), g.GioRaCu, 108) AS RaCu,
                                  CONVERT(VARCHAR(5), g.GioVaoMoi, 108) AS VaoMoi, CONVERT(VARCHAR(5), g.GioRaMoi, 108) AS RaMoi, g.LyDo, g.SauChi, g.NguoiSua,
                                  CONVERT(VARCHAR(16), g.NgaySua, 120) AS NgaySua,
                                  CASE WHEN g.Loai <> 'PHUCHOI' AND (@SuaAll = 1 OR g.TaiKhoanId IN (SELECT Id FROM @CapS)) AND (g.TaiKhoanId <> @TkMe OR @LaCeoS = 1) THEN 1 ELSE 0 END AS CoPhucHoi
                           FROM dbo.CC_CONGTY_SUAGIO g WHERE g.TaiKhoanId = @TkS AND g.Ngay = @NgS ORDER BY g.NgaySua DESC FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @TkS = @TkMe AND @LaCeoS = 0 THROW 51824, N'Không tự sửa giờ chấm công của mình — gửi «Bổ sung công» để người quản lý duyệt.', 1;
        IF @NgS > @HomNay THROW 51825, N'Không sửa giờ cho ngày chưa tới.', 1;
        DECLARE @SauChi BIT = dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgS), MONTH(@NgS));
        IF @SauChi = 1 AND @LaCeoS = 0 THROW 51826, N'Tháng này đã chốt chi trả lương — chỉ CEO được sửa giờ chấm công (có lý do, lưu lịch sử).', 1;

        IF @iLenh = 'ctytd-suagio'
        BEGIN
            DECLARE @Vs VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GioVao'))), ''), @Rs VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GioRa'))), '');
            IF (@Vs IS NOT NULL AND TRY_CONVERT(TIME, @Vs) IS NULL) OR (@Rs IS NOT NULL AND TRY_CONVERT(TIME, @Rs) IS NULL) THROW 51827, N'Giờ không hợp lệ (dạng 08:05).', 1;
            IF @Vs IS NULL THROW 51828, N'Cần có giờ vào.', 1;
            SET @VaoMoi = CAST(@NgS AS DATETIME) + CAST(TRY_CONVERT(TIME, @Vs) AS DATETIME);
            SET @RaMoi = CASE WHEN @Rs IS NOT NULL THEN CAST(@NgS AS DATETIME) + CAST(TRY_CONVERT(TIME, @Rs) AS DATETIME) END;
            IF @RaMoi IS NOT NULL AND @RaMoi <= @VaoMoi THROW 51829, N'Giờ ra phải sau giờ vào.', 1;
            IF @NgS = @HomNay AND (@VaoMoi > DATEADD(MINUTE, 5, GETDATE()) OR @RaMoi > DATEADD(MINUTE, 5, GETDATE())) THROW 51830, N'Không đặt giờ sau thời điểm hiện tại.', 1;
            SET @LyS = LEFT(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), 500);
            IF LEN(ISNULL(@LyS, N'')) < 5 THROW 51831, N'Ghi lý do sửa (ít nhất 5 ký tự).', 1;
        END

        DECLARE @CcS UNIQUEIDENTIFIER, @VaoCu DATETIME, @RaCu DATETIME, @CaS UNIQUEIDENTIFIER, @MoiTao BIT = 0;
        SELECT TOP 1 @CcS = Id, @VaoCu = GioVao, @RaCu = GioRa FROM dbo.CHAMCONG WHERE NhanVienId = @TkS AND CAST(NgayThang AS DATE) = @NgS AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
        IF @iLenh = 'ctytd-suagio' AND @CcS IS NOT NULL AND ISNULL(@VaoCu, 0) = ISNULL(@VaoMoi, 0) AND ISNULL(@RaCu, 0) = ISNULL(@RaMoi, 0) THROW 51832, N'Giờ không thay đổi.', 1;
        SELECT TOP 1 @CaS = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;

        SET XACT_ABORT ON;
        BEGIN TRAN;
        IF @CcS IS NOT NULL
        BEGIN
            INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
            SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @CcS;
            IF @VaoMoi IS NULL   -- phục hồi về «chưa có dòng chấm công» (lần sửa đã tạo dòng mới) → xoá mềm
                UPDATE dbo.CHAMCONG SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50) WHERE Id = @CcS;
            ELSE
                UPDATE dbo.CHAMCONG SET GioVao = @VaoMoi, GioRa = @RaMoi, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50),
                       GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @LoaiS = 'PHUCHOI' THEN N'Phục hồi giờ (' ELSE N'Sửa giờ (' END + @u + N'): ' + @LyS, 1000)
                WHERE Id = @CcS;
        END
        ELSE
        BEGIN
            IF @VaoMoi IS NULL THROW 51833, N'Không có dòng chấm công để phục hồi.', 1;
            SELECT @CcS = NEWID(), @MoiTao = 1;
            INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
            VALUES (@CcS, @TkS, CAST(@NgS AS DATETIME), @CaS, @VaoMoi, @RaMoi, LEFT(N'Sửa giờ (' + @u + N'): ' + @LyS, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
        END
        DECLARE @MoiId UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.CC_CONGTY_SUAGIO (Id, TaiKhoanId, Ngay, ChamCongId, Loai, GioVaoCu, GioRaCu, GioVaoMoi, GioRaMoi, LyDo, SauChi, NguoiSua, TuLanId)
        VALUES (@MoiId, @TkS, @NgS, @CcS, CASE WHEN @MoiTao = 1 THEN 'TAO' ELSE @LoaiS END, CASE WHEN @MoiTao = 1 THEN NULL ELSE @VaoCu END, CASE WHEN @MoiTao = 1 THEN NULL ELSE @RaCu END,
                @VaoMoi, @RaMoi, @LyS, @SauChi, LEFT(@u, 100), @TuLan);
        DECLARE @NdS NVARCHAR(MAX) = (SELECT Nd = N'Giờ chấm công ngày ' + CONVERT(VARCHAR(10), @NgS, 103) + N' đã được ' + @u + CASE WHEN @LoaiS = 'PHUCHOI' THEN N' phục hồi' ELSE N' sửa' END
                                                 + N': vào ' + ISNULL(CONVERT(VARCHAR(5), @VaoMoi, 108), N'—') + N', ra ' + ISNULL(CONVERT(VARCHAR(5), @RaMoi, 108), N'—') + N'. Lý do: ' + @LyS,
                                             Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @TkS, 'NHAC', N'Giờ chấm công đã được sửa', @NdS, N'/Home/Index?tab=congtoi', 'info', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
        COMMIT;
        SELECT (SELECT CAST(@MoiId AS VARCHAR(36)) AS Id, CAST(@CcS AS VARCHAR(36)) AS CcId, CONVERT(VARCHAR(5), @VaoMoi, 108) AS GioVao, CONVERT(VARCHAR(5), @RaMoi, 108) AS GioRa, @SauChi AS SauChi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51800, N'Lệnh không hợp lệ.', 1;
END
GO

/* Job nhắc tự động — NhacVanHanh (BE, mỗi 30 phút) gọi; không trả kết quả cho người dùng. */
CREATE OR ALTER PROCEDURE dbo.sp_CC_CongTy_NhacTuDong
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-nhactudong', @iJson = N'{}', @iNguoi = N'he-thong:nhac';
END
GO

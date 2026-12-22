/* 17/12/2026 — Tab 04 «Kế hoạch thực hiện»: thời gian thực hiện kế hoạch nhập riêng (chủ dự án «Cho nhập riêng», đặc tả 5).
   Cột DUAN_KHTH_THAMSO.KhTuNgay / KhDenNgay (NULL = theo thời gian dự án); sp_DUAN_KHTH_NguonLuc: DOC trả BatDau/KetThuc = thời gian kế hoạch
   + DaBatDau/DaKetThuc (thời gian dự án) + KhRieng; LUU nhận {"Kh":{"Tu":"yyyy-mm-dd","Den":"…"}}; NHANSU xét bố trí theo thời gian kế hoạch.
   Idempotent. Chạy: DEV 17/12 …; PROD … (chờ chủ dự án «chạy PROD»).
   Phục hồi: chạy lại định nghĩa trong _phuchoi_sp_DUAN_KHTH_NguonLuc_<DB>.sql (bản trước khi sửa); 2 cột để lại vô hại (NULL). */
IF COL_LENGTH('dbo.DUAN_KHTH_THAMSO', 'KhTuNgay') IS NULL ALTER TABLE dbo.DUAN_KHTH_THAMSO ADD KhTuNgay DATE NULL;
IF COL_LENGTH('dbo.DUAN_KHTH_THAMSO', 'KhDenNgay') IS NULL ALTER TABLE dbo.DUAN_KHTH_THAMSO ADD KhDenNgay DATE NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_NguonLuc
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL, @iXemHD BIT = 0, @iIm BIT = 0   -- @iIm: thủ tục khác gọi, không trả kết quả
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @u NVARCHAR(256) = ISNULL(@iNguoi, N'system'), @json NVARCHAR(MAX) = @iDanhSach, @hd VARCHAR(10) = 'LUU';
    IF @iDuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51951, N'Không tìm thấy dự án — lưu Thông tin chung trước.', 1;
    IF @lenh = 'LICHSU'
    BEGIN
        SELECT (SELECT TOP 30 Id, HanhDong, CAST(TongCu AS float) TongCu, CAST(TongMoi AS float) TongMoi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @lenh = 'NHANSU'   -- 16/12/2026 KHTH bổ sung (đặc tả 7.5): danh mục nhân sự + khả năng bố trí trong thời gian dự án (không trả mức lương từng người)
    BEGIN
        DECLARE @nsTu DATE, @nsDen DATE;
        SELECT @nsTu = CAST(COALESCE(ThoiGianBatDau, NgayBatDau, GETDATE()) AS date), @nsDen = CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao, GETDATE()) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
        SELECT @nsTu = ISNULL(KhTuNgay, @nsTu), @nsDen = ISNULL(KhDenNgay, @nsDen) FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId;   -- 17/12: theo thời gian kế hoạch nếu đã nhập
        IF @nsDen < @nsTu SET @nsDen = @nsTu;
        SELECT s.NhanSuId, MAX(d.MaDuAn) MaDuAn, COUNT(*) OVER (PARTITION BY s.NhanSuId) SoDa INTO #ban FROM dbo.HR_NHANSU_DUAN s JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = s.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
        WHERE ISNULL(s.IsDeleted, 0) = 0 AND s.DuAnId <> @iDuAnId AND ISNULL(s.TuNgay, '19000101') <= @nsDen AND ISNULL(s.DenNgay, '99991231') >= @nsTu GROUP BY s.NhanSuId, s.DuAnId;
        SELECT ISNULL((SELECT n.Id, n.MaNhanSu Ma, n.HoTen Ten, LEFT(n.MaNhanSu, 4) Nhom, cv.TenChucVu ViTri, b.SoDa, b.MaDuAn DuAn FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
            LEFT JOIN (SELECT NhanSuId, MAX(MaDuAn) MaDuAn, MAX(SoDa) SoDa FROM #ban GROUP BY NhanSuId) b ON b.NhanSuId = n.Id
            WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1 AND n.MaNhanSu LIKE 'NS0[1-4]%' AND EXISTS (SELECT 1 FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, CAST(GETDATE() AS date), CAST(GETDATE() AS date)) k WHERE k.CoLam = 1)
            ORDER BY LEFT(n.MaNhanSu, 4), n.HoTen FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    DECLARE @kh UNIQUEIDENTIFIER, @tt INT;
    SELECT TOP 1 @kh = Id, @tt = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    IF @lenh = 'PHUCHOI'
    BEGIN
        SELECT @json = N'{"PhienLuu":' + CAST(ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.PhienLuu') AS BIGINT), 0) AS NVARCHAR(20)) + N',"Dong":' + TruocKhi + N'}' FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE Id = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LsId') AS BIGINT) AND DuAnId = @iDuAnId;
        IF @json IS NULL THROW 51971, N'Không tìm thấy lần lưu cần phục hồi.', 1;
        SELECT @lenh = 'LUU', @hd = 'PHUCHOI';
    END
    IF @lenh = 'LUU'
    BEGIN
        IF ISJSON(@json) <> 1 THROW 51972, N'Dữ liệu lưu không hợp lệ.', 1;
        DECLARE @dc VARCHAR(10) = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);
        IF @iIm = 0 AND (@tt = 1 OR @dc = 'CHO') THROW 52320, N'Kế hoạch đang chờ duyệt, chưa sửa được.', 1;
        IF @tt = 2 AND @dc IS NULL THROW 52321, N'Kế hoạch đã duyệt — bấm «Lập kế hoạch điều chỉnh» (có lý do) trước khi sửa.', 1;
        CREATE TABLE #n (Id UNIQUEIDENTIFIER PRIMARY KEY, Nhom CHAR(2) NOT NULL, ThuTu INT, MaDichVu NVARCHAR(20), HangMucHdId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, KhthId UNIQUEIDENTIFIER, NhomViec NVARCHAR(200), NoiDung NVARCHAR(500),
            DVT NVARCHAR(50), KhoiLuong DECIMAL(18, 4), CachTinh VARCHAR(10), ThoiGian DECIMAL(18, 4), DvThoiGian VARCHAR(10), DonGia DECIMAL(18, 4), VAT DECIMAL(5, 2), VatKhauTru BIT, TuNgay DATE, DenNgay DATE, NhomNS VARCHAR(10), CapBacId UNIQUEIDENTIFIER,
            NhanSuId UNIQUEIDENTIFIER, Thue BIT, LoaiTaiSanId UNIQUEIDENTIFIER, NhaCungCapId UNIQUEIDENTIFIER, BenChoThue NVARCHAR(300), ChungTuThue NVARCHAR(500), LoaiChiPhiId UNIQUEIDENTIFIER, GhiChu NVARCHAR(1000), ThanhTien DECIMAL(18, 0));
        INSERT #n SELECT ISNULL(TRY_CAST(x.Id AS UNIQUEIDENTIFIER), NEWID()), UPPER(x.Nhom), ROW_NUMBER() OVER (ORDER BY TRY_CAST(o.[key] AS INT)), LEFT(UPPER(NULLIF(LTRIM(x.MaDichVu), N'')), 20), TRY_CAST(x.HangMucHdId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.CongViecId AS UNIQUEIDENTIFIER), TRY_CAST(x.KhthId AS UNIQUEIDENTIFIER), LEFT(x.NhomViec, 200), LEFT(LTRIM(RTRIM(x.NoiDung)), 500), LEFT(LTRIM(RTRIM(x.DVT)), 50), x.KhoiLuong,
               CASE WHEN UPPER(x.CachTinh) = 'THOIGIAN' THEN 'THOIGIAN' ELSE 'SANPHAM' END, x.ThoiGian, UPPER(LEFT(x.DvThoiGian, 10)), x.DonGia, x.VAT, x.VatKhauTru, TRY_CAST(NULLIF(x.TuNgay, N'') AS DATE), TRY_CAST(NULLIF(x.DenNgay, N'') AS DATE),
               LEFT(NULLIF(x.NhomNS, N''), 10), TRY_CAST(x.CapBacId AS UNIQUEIDENTIFIER), TRY_CAST(x.NhanSuId AS UNIQUEIDENTIFIER), CASE WHEN UPPER(x.Nhom) = 'MM' THEN ISNULL(x.Thue, 0) ELSE 0 END, TRY_CAST(x.LoaiTaiSanId AS UNIQUEIDENTIFIER),
               TRY_CAST(x.NhaCungCapId AS UNIQUEIDENTIFIER), LEFT(x.BenChoThue, 300), LEFT(x.ChungTuThue, 500), TRY_CAST(x.LoaiChiPhiId AS UNIQUEIDENTIFIER), LEFT(x.GhiChu, 1000), 0
        FROM OPENJSON(@json, '$.Dong') o CROSS APPLY OPENJSON(o.[value]) WITH (Id NVARCHAR(50), Nhom NVARCHAR(5), MaDichVu NVARCHAR(20), HangMucHdId NVARCHAR(50), CongViecId NVARCHAR(50), KhthId NVARCHAR(50), NhomViec NVARCHAR(200), NoiDung NVARCHAR(500),
               DVT NVARCHAR(50), KhoiLuong DECIMAL(18, 4), CachTinh NVARCHAR(10), ThoiGian DECIMAL(18, 4), DvThoiGian NVARCHAR(10), DonGia DECIMAL(18, 4), VAT DECIMAL(5, 2), VatKhauTru BIT, TuNgay NVARCHAR(30), DenNgay NVARCHAR(30), NhomNS NVARCHAR(10), CapBacId NVARCHAR(50),
               NhanSuId NVARCHAR(50), Thue BIT, LoaiTaiSanId NVARCHAR(50), NhaCungCapId NVARCHAR(50), BenChoThue NVARCHAR(300), ChungTuThue NVARCHAR(500), LoaiChiPhiId NVARCHAR(50), GhiChu NVARCHAR(1000)) x
        WHERE ISNULL(LTRIM(RTRIM(x.NoiDung)), N'') <> N'';
        IF EXISTS (SELECT 1 FROM #n WHERE Nhom NOT IN ('NS', 'MM', 'CK')) THROW 52322, N'Nhóm kế hoạch không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM #n WHERE KhoiLuong < 0 OR ThoiGian < 0 OR DonGia < 0 OR VAT < 0 OR VAT > 100) THROW 52323, N'Khối lượng, thời gian, đơn giá không âm; VAT trong khoảng 0–100.', 1;
        IF EXISTS (SELECT 1 FROM #n WHERE DenNgay < TuNgay) THROW 51975, N'Có dòng «Đến ngày» trước «Từ ngày».', 1;
        -- 17/12/2026 đặc tả 5: thời gian thực hiện kế hoạch (KhTu / KhDen trong gói lưu; không có khoá → giữ nguyên, rỗng → về thời gian dự án)
        DECLARE @coKh BIT = CASE WHEN JSON_QUERY(@json, '$.Kh') IS NOT NULL THEN 1 ELSE 0 END,
            @khTuMoi DATE = TRY_CAST(NULLIF(JSON_VALUE(@json, '$.Kh.Tu'), '') AS DATE), @khDenMoi DATE = TRY_CAST(NULLIF(JSON_VALUE(@json, '$.Kh.Den'), '') AS DATE);
        IF @coKh = 1 AND (NULLIF(JSON_VALUE(@json, '$.Kh.Tu'), '') IS NOT NULL AND @khTuMoi IS NULL OR NULLIF(JSON_VALUE(@json, '$.Kh.Den'), '') IS NOT NULL AND @khDenMoi IS NULL) THROW 52327, N'Thời gian thực hiện kế hoạch không hợp lệ.', 1;
        IF @coKh = 1 AND @khDenMoi < @khTuMoi THROW 52328, N'Thời gian thực hiện kế hoạch: «Đến ngày» trước «Từ ngày».', 1;
        DECLARE @thieuTg NVARCHAR(600) = (SELECT TOP 1 N'«' + NoiDung + N'»: đơn giá tính theo thời gian cần nhập thời gian.' FROM #n WHERE CachTinh = 'THOIGIAN' AND ISNULL(ThoiGian, 0) = 0 AND ISNULL(DonGia, 0) > 0);
        IF @thieuTg IS NOT NULL THROW 52324, @thieuTg, 1;
        -- 16/12/2026 KHTH bổ sung (đặc tả 9.3): Chi phí khác không nhập trùng khoản đã lập ở Nhân sự / Máy móc
        DECLARE @trungCk NVARCHAR(700) = (SELECT TOP 1 N'«' + c.NoiDung + N'» ở Chi phí khác trùng khoản đã lập ở ' + CASE k.Nhom WHEN 'NS' THEN N'Nhân sự' ELSE N'Máy móc' END + N' — sửa nội dung hoặc xoá một dòng.'
            FROM #n c JOIN #n k ON k.Nhom IN ('NS', 'MM') AND LTRIM(RTRIM(k.NoiDung)) COLLATE Latin1_General_CI_AI = LTRIM(RTRIM(c.NoiDung)) COLLATE Latin1_General_CI_AI WHERE c.Nhom = 'CK');
        IF @trungCk IS NOT NULL THROW 52326, @trungCk, 1;
        IF EXISTS (SELECT 1 FROM #n t JOIN dbo.DUAN_KHTH_NGUONLUC n ON n.Id = t.Id WHERE n.DuAnId <> @iDuAnId) THROW 51976, N'Dữ liệu kế hoạch không thuộc dự án này.', 1;
        -- máy chủ tính lại, không nhận thành tiền từ máy khách
        UPDATE #n SET ThanhTien = ROUND(CAST(ISNULL(KhoiLuong, 0) AS DECIMAL(28, 4)) * CASE WHEN CachTinh = 'THOIGIAN' THEN ISNULL(ThoiGian, 0) ELSE 1 END * ISNULL(DonGia, 0), 0);
        UPDATE t SET HangMucHdId = NULL FROM #n t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.Id = t.HangMucHdId AND h.DuAnId = @iDuAnId AND h.IsDeleted = 0);
        BEGIN TRAN;
            DECLARE @goc BIGINT = TRY_CAST(JSON_VALUE(@json, '$.PhienLuu') AS BIGINT), @nay BIGINT;
            SELECT @nay = ISNULL(MAX(Id), 0) FROM dbo.DUAN_KHTH_NGUONLUC_LS WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @iDuAnId;
            IF @iIm = 0 AND ISNULL(@goc, 0) <> @nay
            BEGIN
                DECLARE @ai NVARCHAR(600) = (SELECT TOP 1 N'Kế hoạch vừa được ' + ISNULL(Nguoi, N'người khác') + N' lưu lúc ' + CONVERT(varchar(5), Ngay, 108) + N' — tải lại rồi nhập tiếp để không ghi đè.' FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE Id = @nay);
                SET @ai = ISNULL(@ai, N'Kế hoạch đã thay đổi — tải lại rồi nhập tiếp để không ghi đè.');
                THROW 52325, @ai, 1;
            END
            DECLARE @truoc NVARCHAR(MAX) = ISNULL((SELECT Id, Nhom, MaDichVu, HangMucHdId, CongViecId, KhthId, NhomViec, NoiDung, DVT, KhoiLuong, CachTinh, ThoiGian, DvThoiGian, DonGia, VAT, VatKhauTru, TuNgay, DenNgay, NhomNS, CapBacId, NhanSuId, Thue,
                LoaiTaiSanId, NhaCungCapId, BenChoThue, ChungTuThue, LoaiChiPhiId, GhiChu FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH), N'[]');
            INSERT dbo.DUAN_KHTH_NGUONLUC_LS (DuAnId, HanhDong, TruocKhi, TongCu, TongMoi, Nguoi)
            VALUES (@iDuAnId, @hd, @truoc, (SELECT SUM(ThanhTien) FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId), (SELECT SUM(ThanhTien) FROM #n), @u);
            DELETE n FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId AND NOT EXISTS (SELECT 1 FROM #n t WHERE t.Id = n.Id);   -- bản trước giữ ở _LS
            UPDATE n SET Nhom = t.Nhom, ThuTu = t.ThuTu, MaDichVu = t.MaDichVu, HangMucHdId = t.HangMucHdId, CongViecId = t.CongViecId, KhthId = t.KhthId, NhomViec = t.NhomViec, NoiDung = t.NoiDung, DVT = t.DVT, KhoiLuong = t.KhoiLuong, CachTinh = t.CachTinh,
                ThoiGian = t.ThoiGian, DvThoiGian = t.DvThoiGian, DonGia = t.DonGia, ThanhTien = t.ThanhTien, VAT = t.VAT, VatKhauTru = t.VatKhauTru, TuNgay = t.TuNgay, DenNgay = t.DenNgay, NhomNS = t.NhomNS, CapBacId = t.CapBacId, NhanSuId = t.NhanSuId,
                Thue = t.Thue, LoaiTaiSanId = t.LoaiTaiSanId, NhaCungCapId = t.NhaCungCapId, BenChoThue = t.BenChoThue, ChungTuThue = t.ChungTuThue, LoaiChiPhiId = t.LoaiChiPhiId, GhiChu = t.GhiChu, NguoiSua = @u, NgaySua = GETDATE()
            FROM dbo.DUAN_KHTH_NGUONLUC n JOIN #n t ON t.Id = n.Id;
            INSERT dbo.DUAN_KHTH_NGUONLUC (Id, DuAnId, Nhom, ThuTu, MaDichVu, HangMucHdId, CongViecId, KhthId, NhomViec, NoiDung, DVT, KhoiLuong, CachTinh, ThoiGian, DvThoiGian, DonGia, ThanhTien, VAT, VatKhauTru, TuNgay, DenNgay, NhomNS, CapBacId, NhanSuId,
                Thue, LoaiTaiSanId, NhaCungCapId, BenChoThue, ChungTuThue, LoaiChiPhiId, GhiChu, NguoiSua)
            SELECT Id, @iDuAnId, Nhom, ThuTu, MaDichVu, HangMucHdId, CongViecId, KhthId, NhomViec, NoiDung, DVT, KhoiLuong, CachTinh, ThoiGian, DvThoiGian, DonGia, ThanhTien, VAT, VatKhauTru, TuNgay, DenNgay, NhomNS, CapBacId, NhanSuId,
                Thue, LoaiTaiSanId, NhaCungCapId, BenChoThue, ChungTuThue, LoaiChiPhiId, GhiChu, @u FROM #n t WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.Id = t.Id);
            IF @coKh = 1
                MERGE dbo.DUAN_KHTH_THAMSO AS t USING (SELECT @iDuAnId AS DuAnId) AS s ON t.DuAnId = s.DuAnId
                WHEN MATCHED THEN UPDATE SET KhTuNgay = @khTuMoi, KhDenNgay = @khDenMoi, NguoiSua = @u, NgaySua = GETDATE()
                WHEN NOT MATCHED THEN INSERT (DuAnId, KhTuNgay, KhDenNgay, NguoiSua) VALUES (@iDuAnId, @khTuMoi, @khDenMoi, @u);
            EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;
        COMMIT;
        IF @iIm = 1 RETURN;
        SET @lenh = 'DOC';
    END
    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;
    DECLARE @bd DATE, @kt DATE;
    SELECT @bd = CAST(COALESCE(ThoiGianBatDau, NgayBatDau) AS date), @kt = CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
    -- 17/12/2026 đặc tả 5 (chủ dự án «Cho nhập riêng»): thời gian thực hiện kế hoạch nhập riêng ở tab 04; chưa nhập → theo thời gian dự án
    DECLARE @hdBd DATE = @bd, @hdKt DATE = @kt, @khTu DATE, @khDen DATE;
    SELECT @khTu = KhTuNgay, @khDen = KhDenNgay FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId;
    SELECT @bd = ISNULL(@khTu, @bd), @kt = ISNULL(@khDen, @kt);
    SELECT (SELECT
        CONVERT(varchar(10), @bd, 23) AS BatDau, CONVERT(varchar(10), @kt, 23) AS KetThuc, CONVERT(varchar(10), @hdBd, 23) AS DaBatDau, CONVERT(varchar(10), @hdKt, 23) AS DaKetThuc, CAST(CASE WHEN @khTu IS NOT NULL OR @khDen IS NOT NULL THEN 1 ELSE 0 END AS bit) AS KhRieng,
        CASE WHEN @iXemHD = 1 THEN (SELECT CAST(GiaTriHD AS float) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) END AS GiaTriHD,
        (SELECT ISNULL(MAX(Id), 0) FROM dbo.DUAN_KHTH_NGUONLUC_LS WHERE DuAnId = @iDuAnId) AS PhienLuu,
        -- định phí chung phân bổ: lấy từ kế hoạch tài chính (TC_KEHOACH_CHI_DUAN); chưa có → NULL = «Chưa xác định»
        (SELECT CAST(SUM(t.DinhPhi) AS float) FROM dbo.TC_KEHOACH_CHI_DUAN t WHERE t.DuAnId = @iDuAnId) AS DinhPhiChung,
        JSON_QUERY(ISNULL((SELECT h.Id, h.NoiDung, h.DVT, h.SoLuong, h.MaDichVu FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND h.IsDeleted = 0 AND ISNULL(h.LaConLai, 0) = 0 ORDER BY h.ThuTu FOR JSON PATH), N'[]')) AS HangMucHd,
        JSON_QUERY(ISNULL((SELECT n.Id, n.Nhom, n.MaDichVu, n.HangMucHdId, n.CongViecId, n.KhthId, n.NhomViec, n.NoiDung, n.DVT, CAST(n.KhoiLuong AS float) KhoiLuong, n.CachTinh, CAST(n.ThoiGian AS float) ThoiGian, n.DvThoiGian, CAST(n.DonGia AS float) DonGia,
                CAST(n.ThanhTien AS float) ThanhTien, CAST(n.VAT AS float) VAT, n.VatKhauTru, CONVERT(varchar(10), n.TuNgay, 23) TuNgay, CONVERT(varchar(10), n.DenNgay, 23) DenNgay, n.NhomNS, n.CapBacId, n.NhanSuId, (SELECT h.HoTen FROM dbo.THONGTINNHANSU h WHERE h.Id = n.NhanSuId) TenNs, n.Thue, n.LoaiTaiSanId, n.NhaCungCapId,
                n.BenChoThue, n.ChungTuThue, n.LoaiChiPhiId, n.GhiChu, CAST(tt.Chi AS float) ThucTe, CAST(tt.CamKet AS float) CamKet
            FROM dbo.DUAN_KHTH_NGUONLUC n OUTER APPLY (SELECT SUM(CASE WHEN k.TrangThaiId = 1 THEN k.ThanhTienThucTe END) * tl.TyLe Chi, SUM(CASE WHEN k.TrangThaiId <> 1 THEN k.ThanhTienThucTe END) * tl.TyLe CamKet FROM (SELECT MAX(CAST(t.DongKeHoachId AS CHAR(36))) DongCv FROM dbo.DUAN_KEHOACH_THUCHIEN t WHERE t.Id = n.KhthId) cv CROSS APPLY (SELECT CASE WHEN n.KhthId IS NULL THEN 1.0 WHEN SUM(m.ThanhTien) > 0 THEN CAST(n.ThanhTien AS float) / SUM(m.ThanhTien) ELSE 1.0 / NULLIF(COUNT(*), 0) END TyLe FROM dbo.DUAN_KHTH_NGUONLUC m WHERE m.KhthId = n.KhthId) tl JOIN dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k ON k.DongKeHoachId = CASE WHEN n.KhthId IS NULL THEN n.DongKeHoachId ELSE cv.DongCv END GROUP BY tl.TyLe) tt   /* 16/12/2026 KHTH bổ sung: cam kết = khoản chi chờ duyệt; dòng gắn công việc lấy khoản chi của công việc, nhiều dòng cùng công việc chia theo tỷ lệ kế hoạch */
            WHERE n.DuAnId = @iDuAnId ORDER BY n.ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong,
        -- chưa có dòng nguồn lực: công việc đã có chi phí ở «Công việc & tiến độ» → gợi ý chuyển thành dòng (gắn công việc, tổng không đổi)
        JSON_QUERY(ISNULL((SELECT t.Id KhthId, t.CongViecId, t.TenGoi NoiDung, p.TenGoi NhomViec, ISNULL(p.MaDichVu, t.MaDichVu) MaDichVu, t.DVT, t.KhoiLuong, t.ChiPhi, CONVERT(varchar(10), t.TuNgay, 23) TuNgay, CONVERT(varchar(10), t.DenNgay, 23) DenNgay
            FROM dbo.DUAN_KEHOACH_THUCHIEN t LEFT JOIN dbo.DUAN_KEHOACH_THUCHIEN p ON p.Id = t.ChaId WHERE t.DuAnId = @iDuAnId AND ISNULL(t.ChiPhi, 0) > 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC n WHERE n.DuAnId = @iDuAnId) ORDER BY t.ThuTu FOR JSON PATH), N'[]')) AS GoiY,
        JSON_QUERY(ISNULL((SELECT t.Id, t.TenGoi, p.TenGoi Cha, ISNULL(p.MaDichVu, t.MaDichVu) MaDichVu FROM dbo.DUAN_KEHOACH_THUCHIEN t LEFT JOIN dbo.DUAN_KEHOACH_THUCHIEN p ON p.Id = t.ChaId WHERE t.DuAnId = @iDuAnId
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN c WHERE c.ChaId = t.Id) ORDER BY t.ThuTu FOR JSON PATH), N'[]')) AS CongViecKh,
        JSON_QUERY(ISNULL((SELECT UPPER(l.Ma) Ma, l.TenGoi Ten FROM dbo.DM_LOAIDUAN l WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH), N'[]')) AS PhanLoai,
        JSON_QUERY(ISNULL((SELECT l.Id, l.TenGoi Ten, l.DonViTinh DVT, l.DonGia FROM dbo.DM_LOAICHIPHI l WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.MaChiPhi FOR JSON PATH), N'[]')) AS LoaiChiPhi,
        JSON_QUERY(ISNULL((SELECT c.CapBacId Id, c.Ten, CAST(c.DonGia AS float) DonGiaGio FROM dbo.fn_DUAN_DonGiaCapBac() c ORDER BY c.ThuTu FOR JSON PATH), N'[]')) AS CapBac,
        -- tài sản công ty theo loại: tổng, đang ở dự án khác, khấu hao tham khảo / tháng, nhu cầu trùng thời gian ở kế hoạch dự án khác
        JSON_QUERY(ISNULL((SELECT l.Id, l.TenGoi Ten, x.Tong, x.Ban, x.Hong, CAST(x.KhauHao AS float) KhauHaoThang FROM dbo.DM_LOAITAISAN l
            CROSS APPLY (SELECT SUM(ISNULL(NULLIF(s.SoLuong, 0), 1)) Tong, SUM(CASE WHEN s.DuAnHienTaiId IS NOT NULL AND s.DuAnHienTaiId <> @iDuAnId THEN ISNULL(NULLIF(s.SoLuong, 0), 1) ELSE 0 END) Ban,
                         SUM(CASE WHEN ISNULL(s.TrangThaiId, 1) <> 1 AND (s.DuAnHienTaiId IS NULL OR s.DuAnHienTaiId = @iDuAnId) THEN ISNULL(NULLIF(s.SoLuong, 0), 1) ELSE 0 END) Hong,   -- 16/12/2026 KHTH bổ sung: hư hỏng / lỗi
                         ROUND(AVG(CASE WHEN s.NguyenGia > 0 AND s.TyLeKhauHao > 0 THEN s.NguyenGia * s.TyLeKhauHao / 100.0 / 12 END), 0) KhauHao
                         FROM dbo.THONGTINTAISAN s WHERE s.LoaiTaiSanId = l.Id AND ISNULL(s.IsDeleted, 0) = 0) x
            WHERE ISNULL(l.IsDeleted, 0) = 0 AND x.Tong > 0 ORDER BY x.Tong DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS TaiSan,
        JSON_QUERY(ISNULL((SELECT n.LoaiTaiSanId, CAST(n.KhoiLuong AS float) SL, CONVERT(varchar(10), n.TuNgay, 23) TuNgay, CONVERT(varchar(10), n.DenNgay, 23) DenNgay, d.MaDuAn FROM dbo.DUAN_KHTH_NGUONLUC n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE n.DuAnId <> @iDuAnId AND n.Nhom = 'MM' AND n.Thue = 0 AND n.LoaiTaiSanId IS NOT NULL AND n.DenNgay >= CAST(GETDATE() AS date) FOR JSON PATH), N'[]')) AS MayDuAnKhac,
        -- 16/12/2026 KHTH bổ sung (đặc tả 8.4): từng tài sản để xem khi chọn máy công ty — cấp phát thật làm ở Quản lý tài sản
        JSON_QUERY(ISNULL((SELECT s.LoaiTaiSanId L, s.MaTaiSan Ma, s.TenTaiSan Ten, pb.TenGoi PhongBan, d.MaDuAn DuAn, tt.TenGoi TinhTrang, ISNULL(s.TrangThaiId, 1) TT, ISNULL(NULLIF(s.SoLuong, 0), 1) SL
            FROM dbo.THONGTINTAISAN s LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = s.PhongBanQuanLyId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = s.DuAnHienTaiId LEFT JOIN dbo.SYS_TRANGTHAITAISAN tt ON tt.Id = s.TrangThaiId
            WHERE ISNULL(s.IsDeleted, 0) = 0 AND s.LoaiTaiSanId IS NOT NULL ORDER BY s.MaTaiSan FOR JSON PATH), N'[]')) AS TaiSanCt
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

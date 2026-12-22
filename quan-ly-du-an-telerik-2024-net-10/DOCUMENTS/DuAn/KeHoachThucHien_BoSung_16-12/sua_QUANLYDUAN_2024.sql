/* 16/12/2026 KHTH bổ sung — phần thêm mới (idempotent): chuông Kế toán kiểm tra kế hoạch + chức năng SYS_MENU.
   Phục hồi: phuchoi_<db>.sql (trả 3 thủ tục về bản trước rồi gỡ phần dưới). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_KeToan_Bao
    @iDuAnId UNIQUEIDENTIFIER, @iLoai VARCHAR(10), @iNguoi NVARCHAR(256) = NULL   -- TRINH: báo người có chức năng Kế toán kiểm tra · KTKIEM: Kế toán đạt → báo người duyệt
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ma NVARCHAR(255) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId),
            @ten NVARCHAR(300) = ISNULL((SELECT TOP 1 LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi), @iNguoi),
            @url NVARCHAR(300) = N'/QuanLyDuAn/Index?sua=' + CAST(@iDuAnId AS NVARCHAR(36)) + N'&kh=2', @luc VARCHAR(19) = CONVERT(VARCHAR(19), GETDATE(), 126),
            @ghiChu NVARCHAR(1000) = (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'KTKIEM' ORDER BY Id DESC);
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    IF @iLoai = 'TRINH'
        INSERT #NhacGui SELECT t.Id, N'Kế hoạch chờ Kế toán kiểm tra: ' + ISNULL(@ma, N''),
               ISNULL(@ten, N'') + N' trình kế hoạch thực hiện dự án. Kiểm tra đơn giá, nguồn chi phí, cơ chế phân bổ rồi bấm «Kế toán đã kiểm tra» hoặc «Yêu cầu điều chỉnh».',
               @url, 'warn', N'KHTHKT_CHO|' + CAST(@iDuAnId AS NVARCHAR(36)) + N'|' + @luc
        FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.UserName <> ISNULL(@iNguoi, N'') AND LOWER(t.UserName) <> 'admin'
          AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'duan_ketoankiemkhcontroller') & 1 = 1;
    ELSE IF @iLoai = 'KTKIEM'
        INSERT #NhacGui SELECT t.Id, N'Kế toán đã kiểm tra kế hoạch: ' + ISNULL(@ma, N''),
               ISNULL(@ten, N'') + N' đã kiểm tra, kế hoạch chờ bạn duyệt.' + ISNULL(N' Ghi chú: ' + NULLIF(@ghiChu, N''), N''),
               @url, 'warn', N'KHTHKT_DAT|' + CAST(@iDuAnId AS NVARCHAR(36)) + N'|' + @luc
        FROM dbo.TAIKHOAN t
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> ISNULL(@iNguoi, N'') AND EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) n WHERE n.UserId = t.Id);
    DECLARE @bo TABLE (n INT); INSERT @bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khth-ketoan', @iLoaiNhac = N'NHAC';
END
GO
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_ketoankiemkhcontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'duan_ketoankiemkhcontroller', 'duan', 'ketoankiemkh', N'Dự án · Kế toán kiểm tra kế hoạch thực hiện', g.NhomQuyenId, 10, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'ketoan_dinhmucchiphicontroller';
PRINT N'Thêm chức năng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'duan_ketoankiemkhcontroller', 1, 0, 0, 0, 0, 0
FROM dbo.VAITRO v
WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.Ma IN ('KE_TOAN', 'ADMIN_TOANQUYEN')
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'duan_ketoankiemkhcontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'duan_ketoankiemkhcontroller');
PRINT N'Cấp quyền vai trò: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'KHTH_KETOAN_KIEM';   -- công tắc của bản thử đầu, đặc tả không có
COMMIT;
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHTH_DieuChinh (@iDuAnId UNIQUEIDENTIFIER) RETURNS VARCHAR(10)
AS
BEGIN
    DECLARE @kh UNIQUEIDENTIFIER, @tt INT, @mo BIGINT, @cuoi VARCHAR(12);
    SELECT TOP 1 @kh = Id, @tt = TrangThai FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    IF ISNULL(@tt, 0) <> 2 RETURN NULL;
    SELECT @mo = MAX(Id) FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND KeHoachId = @kh AND HanhDong = 'DIEUCHINH' AND AnhKhth IS NOT NULL;
    IF @mo IS NULL OR EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND Id > @mo AND HanhDong IN ('DUYET', 'HUYDC')) RETURN NULL;
    SELECT TOP 1 @cuoi = HanhDong FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND Id >= @mo AND HanhDong <> 'KTKIEM' ORDER BY Id DESC;   -- 16/12/2026 KHTH bổ sung: Kế toán kiểm tra không đổi trạng thái
    RETURN CASE @cuoi WHEN 'TRINH' THEN 'CHO' WHEN 'TRALAI' THEN 'TRALAI' ELSE 'NHAP' END;
END
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
/* ===== 5. Dòng nguồn lực: DOC · LUU · LICHSU · PHUCHOI ===== */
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
            EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;
        COMMIT;
        IF @iIm = 1 RETURN;
        SET @lenh = 'DOC';
    END
    IF @lenh <> 'DOC' THROW 51977, N'Lệnh không hợp lệ.', 1;
    DECLARE @bd DATE, @kt DATE;
    SELECT @bd = CAST(COALESCE(ThoiGianBatDau, NgayBatDau) AS date), @kt = CAST(COALESCE(ThoiGianKetThuc, NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
    SELECT (SELECT
        CONVERT(varchar(10), @bd, 23) AS BatDau, CONVERT(varchar(10), @kt, 23) AS KetThuc,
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

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_Duyet
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL, @iLaAdmin BIT = 0, @iSuaDuoc BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, 'DOC')), @kh UNIQUEIDENTIFIER, @tt INT, @tong FLOAT, @u NVARCHAR(256) = ISNULL(@iNguoi, N'system'), @lyDo NVARCHAR(1000) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''))), 1000);
    SELECT TOP 1 @kh = Id, @tt = ISNULL(TrangThai, 0), @tong = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC, NgaySua DESC;
    DECLARE @duyetDuoc BIT = CASE WHEN @iLaAdmin = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) WHERE UserName = @u) THEN 1 ELSE 0 END;
    DECLARE @deNghi NVARCHAR(256) = (SELECT TOP 1 Nguoi FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'TRINH' ORDER BY Id DESC), @pb UNIQUEIDENTIFIER, @bao VARCHAR(10);
    DECLARE @dc VARCHAR(10) = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId), @tongHl FLOAT = @tong, @anhK NVARCHAR(MAX), @anhN NVARCHAR(MAX), @ghiPb BIT = 0;
    -- 16/12/2026 KHTH bổ sung (đặc tả 13): Kế toán kiểm tra đơn giá / nguồn chi phí trước khi duyệt — chức năng SYS_MENU do admin cấp; «Cần sửa» = trả lại có lý do
    DECLARE @ktDuoc BIT = CASE WHEN @iLaAdmin = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'duan_ketoankiemkhcontroller') & 1 = 1 THEN 1 ELSE 0 END, @ktTra BIT = 0;
    IF @lenh = 'KTKIEM' AND @ktDuoc = 0 THROW 52343, N'Bạn chưa được giao chức năng «Dự án · Kế toán kiểm tra kế hoạch».', 1;
    IF @lenh = 'KTKIEM' AND ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.Dat') AS BIT), 1) = 0
        SELECT @lenh = 'TRALAI', @ktTra = 1, @lyDo = CASE WHEN @lyDo = N'' THEN N'' ELSE LEFT(N'Kế toán: ' + @lyDo, 1000) END;
    IF @lenh <> 'DOC'
    BEGIN
        IF @kh IS NULL THROW 52330, N'Dự án chưa có kế hoạch — lập và lưu kế hoạch trước.', 1;
        IF @lenh IN ('TRINH', 'RUT', 'DIEUCHINH', 'HUYDC') AND @iSuaDuoc = 0 THROW 52331, N'Chỉ người chủ trì / quản lý dự án được trình và điều chỉnh kế hoạch.', 1;
        IF @lenh IN ('DUYET', 'TRALAI') AND @duyetDuoc = 0 AND @ktTra = 0 THROW 52332, N'Bạn không có quyền duyệt kế hoạch của dự án này.', 1;
        BEGIN TRAN;
        SELECT @tt = ISNULL(TrangThai, 0), @tong = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WITH (UPDLOCK, HOLDLOCK) WHERE Id = @kh;
        SET @dc = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);   -- đọc lại sau khi khoá
        IF @dc IS NOT NULL SET @tong = dbo.fn_DUAN_KHTH_TongDieuChinh(@iDuAnId, @kh);
        IF @lenh = 'TRINH'
        BEGIN
            IF @tt = 1 OR @dc = 'CHO' THROW 52333, N'Kế hoạch đang chờ duyệt.', 1;
            IF @tt = 2 AND @dc IS NULL THROW 52334, N'Kế hoạch đã duyệt — bấm «Điều chỉnh kế hoạch» trước.', 1;
            IF ISNULL(@tong, 0) <= 0 THROW 52335, N'Tổng dự toán bằng 0 — nhập kế hoạch nhân sự, máy móc hoặc chi phí khác trước khi trình.', 1;
            IF @dc IS NULL UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 1, LyDoKhongDuyet = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @kh;
            SET @deNghi = @u;   -- 16/12/2026 KHTH bổ sung: trình → Kế toán kiểm tra trước; người duyệt nhận chuông sau khi Kế toán kiểm tra (sp_DUAN_KHTH_KeToan_Bao)
        END
        ELSE IF @lenh = 'RUT'
        BEGIN
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52336, N'Chỉ rút lại được kế hoạch đang chờ duyệt.', 1;
            IF @dc IS NULL UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 0, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @kh;
        END
        ELSE IF @lenh = 'TRALAI'
        BEGIN
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52337, N'Kế hoạch không ở trạng thái chờ duyệt.', 1;
            IF @lyDo = N'' THROW 52338, N'Ghi nội dung cần điều chỉnh.', 1;
            IF @dc IS NULL UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 3, LyDoKhongDuyet = @lyDo, NgaySua = GETDATE() WHERE Id = @kh;
            SET @bao = 'TRALAI';
        END
        ELSE IF @lenh = 'DUYET'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'KTKIEM' AND Id > ISNULL((SELECT MAX(z.Id) FROM dbo.DUAN_KHTH_DUYET_LS z WHERE z.DuAnId = @iDuAnId AND z.HanhDong = 'TRINH'), 0))
                THROW 52344, N'Kế toán chưa kiểm tra kế hoạch này — chờ Kế toán xác nhận rồi duyệt.', 1;   -- 16/12/2026 KHTH bổ sung
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52337, N'Kế hoạch không ở trạng thái chờ duyệt.', 1;
            IF @dc IS NOT NULL
            BEGIN   -- tới đây bản điều chỉnh mới thay bản đang hiệu lực: mở khoá trong cùng giao dịch rồi ghi sang Kế hoạch chi phí
                UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 0 WHERE Id = @kh;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId) OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @kh AND IsDeleted = 0 AND GhiChu LIKE N'[[]KHTT]%')
                    EXEC dbo.sp_DUAN_KeHoachThucHien @iLenh = 'DONGBO', @iDuAnId = @iDuAnId, @iNguoi = @u, @iIm = 1;
                EXEC dbo.sp_DUAN_KHTH_NguonLuc_DongBo @iDuAnId = @iDuAnId, @iNguoi = @u;
                SELECT @tong = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh;
            END
            UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 2, NguoiDuyet = LEFT(@u, 256), NgayDuyet = GETDATE(), LyDoKhongDuyet = NULL WHERE Id = @kh;
            SELECT @bao = 'DUYET', @ghiPb = 1;
        END
        ELSE IF @lenh = 'KTKIEM'   -- 16/12/2026 KHTH bổ sung: Kế toán xác nhận đạt (chỉ ghi lịch sử, không đổi trạng thái)
        BEGIN
            IF @tt <> 1 AND ISNULL(@dc, '') <> 'CHO' THROW 52337, N'Kế hoạch không ở trạng thái chờ duyệt.', 1;
        END
        ELSE IF @lenh = 'DIEUCHINH'
        BEGIN
            IF @tt <> 2 OR @dc IS NOT NULL THROW 52339, N'Chỉ điều chỉnh kế hoạch đã duyệt — kế hoạch này đang sửa được hoặc đang chờ duyệt.', 1;
            IF @lyDo = N'' THROW 52340, N'Điều chỉnh kế hoạch cần ghi lý do.', 1;
            -- Kế hoạch chi phí giữ nguyên «đã duyệt»; chụp bản đang hiệu lực để «Bỏ điều chỉnh» quay lại đúng bản này
            SET @anhK = ISNULL((SELECT Id, ChaId, HangMucHdId, CongViecId, TenGoi, DVT, KhoiLuong, NangSuat, NhanSu, MayMoc, CONVERT(varchar(10), TuNgay, 23) TuNgay, CONVERT(varchar(10), DenNgay, 23) DenNgay, ChiPhi, GhiChu, DongKeHoachId, HopDongId, MaDichVu
                FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]');
            SET @anhN = ISNULL((SELECT * FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH), N'[]');
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) SET @ghiPb = 1;   -- duyệt ở màn khác, chưa có phiên bản gốc
        END
        ELSE IF @lenh = 'HUYDC'
        BEGIN
            IF @dc IS NULL THROW 52341, N'Không có bản điều chỉnh đang mở.', 1;
            IF @dc = 'CHO' THROW 52342, N'Bản điều chỉnh đang chờ duyệt.', 1;
            SELECT TOP 1 @anhK = AnhKhth, @anhN = AnhNl FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND KeHoachId = @kh AND HanhDong = 'DIEUCHINH' AND AnhKhth IS NOT NULL ORDER BY Id DESC;
            DECLARE @jK NVARCHAR(MAX) = N'{"Dong":' + @anhK + N'}', @jN NVARCHAR(MAX) = N'{"Dong":' + @anhN + N'}';
            -- công việc trước (dòng nguồn lực gắn vào công việc), rồi nguồn lực; không có nguồn lực thì đặt lại chi phí gõ ở công việc
            EXEC dbo.sp_DUAN_KeHoachThucHien @iLenh = 'LUU', @iDuAnId = @iDuAnId, @iDanhSach = @jK, @iNguoi = @u, @iIm = 1;
            IF @anhN <> N'[]' OR EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId)
                EXEC dbo.sp_DUAN_KHTH_NguonLuc @iLenh = 'LUU', @iDuAnId = @iDuAnId, @iDanhSach = @jN, @iNguoi = @u, @iIm = 1;
            IF @anhN = N'[]' EXEC dbo.sp_DUAN_KeHoachThucHien @iLenh = 'LUU', @iDuAnId = @iDuAnId, @iDanhSach = @jK, @iNguoi = @u, @iIm = 1;
            UPDATE n SET DongKeHoachId = j.DongKeHoachId FROM dbo.DUAN_KHTH_NGUONLUC n JOIN OPENJSON(@anhN) WITH (Id UNIQUEIDENTIFIER, DongKeHoachId UNIQUEIDENTIFIER) j ON j.Id = n.Id WHERE n.DuAnId = @iDuAnId;   -- giữ liên kết khoản chi thực tế
            SELECT @anhK = NULL, @anhN = NULL, @tong = @tongHl;
        END
        ELSE THROW 51977, N'Lệnh không hợp lệ.', 1;
        IF @ghiPb = 1
        BEGIN   -- phiên bản bất biến (cùng bảng «Phiên bản & so sánh»): lần duyệt đầu = kế hoạch gốc, các lần sau = điều chỉnh
            DECLARE @loai VARCHAR(10) = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) THEN 'DIEUCHINH' ELSE 'GOC' END;
            DECLARE @stt INT = 1 + ISNULL((SELECT MAX(SoThuTu) FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = @loai), 0);
            DECLARE @ldDc NVARCHAR(1000) = CASE WHEN @loai = 'DIEUCHINH' THEN (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'DIEUCHINH' ORDER BY Id DESC) END;
            SET @pb = NEWID();
            INSERT dbo.DUAN_KHTH_PHIENBAN (Id, DuAnId, Loai, SoThuTu, Ten, GhiChu, NoiDung, TongChiPhi, TongGiaTri, NguoiTao)
            SELECT @pb, @iDuAnId, @loai, @stt, CASE @loai WHEN 'GOC' THEN N'Kế hoạch gốc' ELSE N'Điều chỉnh ' + CAST(@stt AS NVARCHAR(10)) END, COALESCE(NULLIF(@ldDc, N''), N'Đã phê duyệt'),
                   (SELECT JSON_QUERY(ISNULL((SELECT Id, ChaId, TenGoi, CongViecId, MaDichVu, HangMucHdId, DVT, KhoiLuong, NhanSu, MayMoc, TuNgay, DenNgay, ChiPhi FROM dbo.DUAN_KEHOACH_THUCHIEN WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong,
                           JSON_QUERY(ISNULL((SELECT * FROM dbo.DUAN_KHTH_NGUONLUC WHERE DuAnId = @iDuAnId ORDER BY ThuTu FOR JSON PATH), N'[]')) AS NguonLuc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   @tong, (SELECT GiaTriHD FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId), LEFT(@u, 100);
        END
        INSERT dbo.DUAN_KHTH_DUYET_LS (DuAnId, KeHoachId, PhienBanId, HanhDong, LyDo, TongTruoc, TongSau, NguoiDeNghi, Nguoi, AnhKhth, AnhNl)
        VALUES (@iDuAnId, @kh, @pb, @lenh, NULLIF(@lyDo, N''), CASE WHEN @dc IS NOT NULL THEN @tongHl ELSE (SELECT TOP 1 TongChiPhi FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND IsDelete = 0 AND Loai <> 'DUTOAN' AND Id <> ISNULL(@pb, '00000000-0000-0000-0000-000000000000') ORDER BY NgayTao DESC) END, @tong, @deNghi, @u, @anhK, @anhN);
        COMMIT;
        IF @bao IS NOT NULL   -- chuông qua kênh sẵn có; lỗi chuông không làm hỏng việc duyệt
        BEGIN TRY
            IF @dc IS NULL OR @bao = 'DUYET'
            BEGIN DECLARE @bo TABLE (n INT); INSERT @bo EXEC dbo.sp_DUAN_KHCP_Duyet_ThongBao @iKeHoachId = @kh, @iLoai = @bao, @iNguoi = @u, @iNguoiNhan = @deNghi; END
            ELSE
            BEGIN   -- bản điều chỉnh: Kế hoạch chi phí còn giữ số đã duyệt nên báo riêng kèm tổng cũ → mới
                DECLARE @maDa NVARCHAR(255) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId), @ten NVARCHAR(300) = ISNULL((SELECT TOP 1 LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @u), @u);
                DECLARE @soTien NVARCHAR(200) = N' (tổng ' + REPLACE(FORMAT(ISNULL(@tongHl, 0), N'#,0'), N',', N'.') + N' → ' + REPLACE(FORMAT(ISNULL(@tong, 0), N'#,0'), N',', N'.') + N' đ)';
                CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
                INSERT #NhacGui SELECT t.Id, CASE @bao WHEN 'CHO' THEN N'Điều chỉnh kế hoạch chờ bạn duyệt: ' ELSE N'Điều chỉnh kế hoạch cần sửa: ' END + ISNULL(@maDa, N''),
                       LEFT(@ten + CASE @bao WHEN 'CHO' THEN N' trình bản điều chỉnh kế hoạch' ELSE N' yêu cầu sửa bản điều chỉnh kế hoạch' END + @soTien + N'. Bản đã duyệt vẫn có hiệu lực.' + CASE WHEN @bao = 'TRALAI' THEN N' Nội dung: ' + @lyDo
                            ELSE ISNULL(N' Lý do: ' + (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'DIEUCHINH' ORDER BY Id DESC), N'') END, 3000),
                       N'/QuanLyDuAn/Index?sua=' + CAST(@iDuAnId AS NVARCHAR(36)) + N'&kh=2', CASE @bao WHEN 'CHO' THEN 'warn' ELSE 'bad' END, N'KHTHDC_' + @bao + N'|' + CAST(@iDuAnId AS NVARCHAR(36)) + N'|' + CONVERT(VARCHAR(19), GETDATE(), 126)
                FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.UserName <> @u AND ((@bao = 'CHO' AND EXISTS (SELECT 1 FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) n WHERE n.UserId = t.Id)) OR (@bao = 'TRALAI' AND t.UserName = @deNghi));
                DECLARE @bo2 TABLE (n INT); INSERT @bo2 EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khcp-duyet', @iLoaiNhac = N'NHAC';
            END
        END TRY BEGIN CATCH IF XACT_STATE() = -1 ROLLBACK; END CATCH
        IF @lenh IN ('TRINH', 'KTKIEM')   -- 16/12/2026 KHTH bổ sung: trình → báo Kế toán kiểm tra; Kế toán đạt → báo người duyệt
        BEGIN TRY EXEC dbo.sp_DUAN_KHTH_KeToan_Bao @iDuAnId = @iDuAnId, @iLoai = @lenh, @iNguoi = @u; END TRY BEGIN CATCH IF XACT_STATE() = -1 ROLLBACK; END CATCH
        SELECT @tt = TrangThai, @tongHl = TongChiPhiKeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh;
        SET @dc = dbo.fn_DUAN_KHTH_DieuChinh(@iDuAnId);
    END
    SET @tong = CASE WHEN @dc IS NOT NULL THEN dbo.fn_DUAN_KHTH_TongDieuChinh(@iDuAnId, @kh) ELSE @tongHl END;
    DECLARE @cuoi VARCHAR(12) = (SELECT TOP 1 HanhDong FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong NOT IN ('TRINH', 'RUT', 'KTKIEM') ORDER BY Id DESC);
    SELECT (SELECT CASE WHEN @kh IS NULL THEN 'CHUACO' WHEN @dc = 'CHO' THEN 'CHODUYET' WHEN @dc = 'TRALAI' THEN 'YEUCAUDC' WHEN @dc = 'NHAP' THEN 'DIEUCHINH' WHEN @tt = 1 THEN 'CHODUYET' WHEN @tt = 2 THEN 'DADUYET' WHEN @tt IN (3, 4) THEN 'YEUCAUDC' WHEN @cuoi = 'DIEUCHINH' THEN 'DIEUCHINH' ELSE 'NHAP' END AS TrangThai,
        @duyetDuoc AS DuyetDuoc, @ktDuoc AS KtDuoc,
        JSON_QUERY((SELECT TOP 1 Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay, LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'KTKIEM' AND Id > ISNULL((SELECT MAX(z.Id) FROM dbo.DUAN_KHTH_DUYET_LS z WHERE z.DuAnId = @iDuAnId AND z.HanhDong = 'TRINH'), 0) ORDER BY Id DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS KeToanKiem, @iSuaDuoc AS SuaDuoc, @tong AS Tong, CAST(CASE WHEN @dc IS NULL THEN 0 ELSE 1 END AS bit) AS DangDieuChinh, @tongHl AS TongHieuLuc,
        (SELECT NguoiDuyet FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh) NguoiDuyet, (SELECT CONVERT(varchar(16), NgayDuyet, 120) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh) NgayDuyet, CASE WHEN @dc = 'TRALAI' THEN (SELECT TOP 1 LyDo FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId AND HanhDong = 'TRALAI' ORDER BY Id DESC) ELSE (SELECT LyDoKhongDuyet FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @kh AND TrangThai IN (3, 4)) END LyDoTraLai,
        JSON_QUERY(ISNULL((SELECT TOP 30 HanhDong, LyDo, CAST(TongTruoc AS float) TongTruoc, CAST(TongSau AS float) TongSau, NguoiDeNghi, Nguoi, CONVERT(varchar(16), Ngay, 120) Ngay FROM dbo.DUAN_KHTH_DUYET_LS WHERE DuAnId = @iDuAnId ORDER BY Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

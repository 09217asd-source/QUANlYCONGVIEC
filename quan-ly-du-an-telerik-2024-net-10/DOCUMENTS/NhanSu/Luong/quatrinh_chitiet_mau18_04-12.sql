/* 04/12/2026 — MẪU FIGMA 18: «Thêm chi tiết quá trình» có LOẠI HỢP ĐỒNG + PHÒNG BAN + ĐÍNH KÈM trong cùng form.
   Nâng cấp kế thừa sp_HR_QuaTrinhThamNien_Them (02/12) — mọi tham số / kết quả cũ giữ nguyên:
   • HR_QUATRINH_BACLUONG thêm cột NULL: PhongBanId (DM_PHONGBAN), LoaiHopDongId (INT như THONGTINNHANSU: 1 Thử việc · 2 XĐ thời hạn · 3 KXĐ thời hạn).
     Dòng cũ để NULL (không suy đoán).
   • GOIY trả thêm PhongBan[], LoaiHopDong[] và phòng / loại HĐ / đơn vị hiện tại của từng nhân sự.
   • XEM / GHI nhận PhongBanId, LoaiHopDongId (bỏ trống = như hồ sơ). Dòng hiện hành → đồng bộ hồ sơ (lưu giá trị gốc từng trường; PHUCHOI trả lại).
     Phòng khác đơn vị hồ sơ → từ chối (dùng Di dời nhanh). Kết quả GHI có QtId để gắn đính kèm (KT_DINHKEM RefType 'QTBL').
   CREATE OR ALTER — y hệt DEV + PROD. Script không ghi dữ liệu. */
IF COL_LENGTH('dbo.HR_QUATRINH_BACLUONG', 'PhongBanId') IS NULL ALTER TABLE dbo.HR_QUATRINH_BACLUONG ADD PhongBanId UNIQUEIDENTIFIER NULL;
GO
IF COL_LENGTH('dbo.HR_QUATRINH_BACLUONG', 'LoaiHopDongId') IS NULL ALTER TABLE dbo.HR_QUATRINH_BACLUONG ADD LoaiHopDongId INT NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_QuaTrinhThamNien_Them
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'GOIY')),
            @Ns UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER),
            @LanPH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.LanId') AS UNIQUEIDENTIFIER);

    IF @HD = 'GOIY'
    BEGIN
        SELECT (SELECT
            NhanSu = JSON_QUERY(ISNULL((SELECT NhanSuId = n.Id, n.HoTen, n.MaNhanSu, n.ChucVuId, cv.TenChucVu, n.LoaiNhanVienId, n.PhongBanId, n.LoaiHopDongId, n.DonViId,
                                               QtTu = CONVERT(VARCHAR(10), q.TuNgay, 23), QtBac = q.BacSo, QtTongBac = q.TongBac, QtHeSo = q.HeSoLuong, QtChucVuId = q.ChucVuId, QtVTVLId = q.ThangBangLuongVTVLId
                                        FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId
                                        OUTER APPLY (SELECT TOP 1 x.* FROM dbo.HR_QUATRINH_BACLUONG x WHERE x.NhanSuId = n.Id AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.TuNgay DESC, x.NgayTao DESC) q
                                        WHERE ISNULL(n.IsDeleted, 0) = 0 ORDER BY n.HoTen FOR JSON PATH), '[]')),
            ChucVu = JSON_QUERY(ISNULL((SELECT ChucVuId = c.Id, c.TenChucVu, VTVLId = v.Id, v.MaVTVL, v.TenVTVL FROM dbo.DM_CHUCVU c
                                        LEFT JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = c.ThangBangLuongVTVLId AND ISNULL(v.IsDeleted, 0) = 0
                                        WHERE ISNULL(c.IsDeleted, 0) = 0 ORDER BY v.ThuTu, c.TenChucVu FOR JSON PATH), '[]')),
            -- [04/12] mẫu 18: phòng ban (kèm đơn vị) + loại hợp đồng (giá trị như hồ sơ: 1 Thử việc · 2 XĐ thời hạn · 3 KXĐ thời hạn)
            PhongBan = JSON_QUERY(ISNULL((SELECT PhongBanId = p.Id, p.TenGoi, p.DonViId, TenDonVi = d.TenGoi FROM dbo.DM_PHONGBAN p LEFT JOIN dbo.DM_DONVI d ON d.Id = p.DonViId
                                        WHERE ISNULL(p.IsDeleted, 0) = 0 ORDER BY d.TenGoi, p.TenGoi FOR JSON PATH), '[]')),
            LoaiHopDong = JSON_QUERY((SELECT Id, Ten FROM (VALUES (1, N'Thử việc'), (2, N'Xác định thời hạn'), (3, N'Không xác định thời hạn')) x (Id, Ten) FOR JSON PATH))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'DS'
    BEGIN
        SELECT (SELECT Lan = JSON_QUERY(ISNULL((
            SELECT TOP 50 l.LanId, NhanSuId = MAX(CAST(l.NhanSuId AS CHAR(36))), HoTen = MAX(n.HoTen), Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120),
                   LyDo = MAX(l.LyDo), SoThayDoi = COUNT(*), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT),
                   TuNgay = MAX(CASE WHEN l.Bang = 'HR_QUATRINH_BACLUONG' AND l.ThaoTac = 'THEM' THEN l.GiaTriMoi END),
                   QtId = MAX(CASE WHEN l.Bang = 'HR_QUATRINH_BACLUONG' AND l.ThaoTac = 'THEM' THEN CAST(l.RefId AS CHAR(36)) END),
                   -- [02/12] dòng thêm có hiệu lực vào tháng ĐÃ CHI TRẢ → số thực chi giữ nguyên, chỉ đánh dấu
                   ThangDaChi = (SELECT STRING_AGG(CAST(k.Thang AS VARCHAR(2)) + '/' + CAST(k.Nam AS VARCHAR(4)), ', ') WITHIN GROUP (ORDER BY k.Nam, k.Thang) FROM dbo.HR_LUONG_KY_CHITRA k
                                 WHERE k.TrangThai = 1 AND EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1)) >= TRY_CAST(MAX(CASE WHEN l.Bang = 'HR_QUATRINH_BACLUONG' AND l.ThaoTac = 'THEM' THEN l.GiaTriMoi END) AS DATE))
            FROM dbo.HR_QT_THEM_LS l LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId
            WHERE @Ns IS NULL OR l.NhanSuId = @Ns GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS WHERE LanId = @LanPH AND DaPhucHoi = 0) THROW 51501, N'Không có lần thêm này (hoặc đã phục hồi).', 1;
        BEGIN TRAN;
        UPDATE q SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo.HR_QT_THEM_LS l ON l.RefId = q.Id
            WHERE l.LanId = @LanPH AND l.Bang = 'HR_QUATRINH_BACLUONG' AND l.ThaoTac = 'THEM';
        UPDATE q SET DenNgay = TRY_CAST(l.GiaTriCu AS DATE), NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_QUATRINH_BACLUONG q JOIN dbo.HR_QT_THEM_LS l ON l.RefId = q.Id
            WHERE l.LanId = @LanPH AND l.Bang = 'HR_QUATRINH_BACLUONG' AND l.ThaoTac = 'SUA' AND l.Truong = 'DenNgay';
        UPDATE t SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_QT_THEM_LS l ON l.RefId = t.Id
            WHERE l.LanId = @LanPH AND l.Bang = 'HR_LUONG_THAMSO_NHANSU' AND l.ThaoTac = 'THEM';
        UPDATE t SET LuongCB = TRY_CAST(l.GiaTriCu AS DECIMAL(18,2)), NgaySua = GETDATE(), NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_QT_THEM_LS l ON l.RefId = t.Id
            WHERE l.LanId = @LanPH AND l.Bang = 'HR_LUONG_THAMSO_NHANSU' AND l.ThaoTac = 'SUA';
        UPDATE n SET ChucVuId = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'ChucVuId')
                                     THEN (SELECT TRY_CAST(l.GiaTriCu AS UNIQUEIDENTIFIER) FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'ChucVuId') ELSE n.ChucVuId END,
                     MucLuong = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'MucLuong')
                                     THEN (SELECT TRY_CAST(l.GiaTriCu AS FLOAT) FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'MucLuong') ELSE n.MucLuong END,
                     HeSoLuong = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'HeSoLuong')
                                     THEN (SELECT TRY_CAST(l.GiaTriCu AS DECIMAL(18,4)) FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'HeSoLuong') ELSE n.HeSoLuong END,
                     BacLuong = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'BacLuong')
                                     THEN (SELECT TRY_CAST(l.GiaTriCu AS FLOAT) FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'BacLuong') ELSE n.BacLuong END,
                     PhongBanId = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'PhongBanId')
                                     THEN (SELECT TRY_CAST(l.GiaTriCu AS UNIQUEIDENTIFIER) FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'PhongBanId') ELSE n.PhongBanId END,
                     LoaiHopDongId = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'LoaiHopDongId')
                                     THEN (SELECT TRY_CAST(l.GiaTriCu AS INT) FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.Truong = 'LoaiHopDongId') ELSE n.LoaiHopDongId END
        FROM dbo.THONGTINNHANSU n WHERE EXISTS (SELECT 1 FROM dbo.HR_QT_THEM_LS l WHERE l.LanId = @LanPH AND l.RefId = n.Id AND l.Bang = 'THONGTINNHANSU' AND l.ThaoTac = 'SUA');
        -- bảng lương tháng chưa chi đã tự đồng bộ → trả bản chụp (tháng đã chi trả sau đó: giữ nguyên)
        UPDATE b SET LuongHopDong = j.LuongHopDong, LuongTinhLuong = j.LuongTinhLuong, LuongTheoNgayCong = j.LuongTheoNgayCong, BhxhNlD = j.BhxhNlD, BhytNlD = j.BhytNlD, BhtnNlD = j.BhtnNlD,
                     TongBaoHiemNlD = j.TongBaoHiemNlD, TongThuNhap = j.TongThuNhap, ThuNhapChiuThue = j.ThuNhapChiuThue, ThucLinh = j.ThucLinh, NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'qt-them'), 100)
        FROM dbo.HR_BANGLUONG_THANG b JOIN dbo.HR_QT_THEM_LS l ON l.RefId = b.Id AND l.LanId = @LanPH AND l.Bang = 'HR_BANGLUONG_THANG'
        CROSS APPLY OPENJSON(l.SnapJson) WITH (LuongHopDong DECIMAL(18,2), LuongTinhLuong DECIMAL(18,2), LuongTheoNgayCong DECIMAL(18,2), BhxhNlD DECIMAL(18,2), BhytNlD DECIMAL(18,2), BhtnNlD DECIMAL(18,2),
                                               TongBaoHiemNlD DECIMAL(18,2), TongThuNhap DECIMAL(18,2), ThuNhapChiuThue DECIMAL(18,2), ThucLinh DECIMAL(18,2)) j
        WHERE dbo.fn_HR_LUONG_KhoaChiTra(b.Nam, b.Thang) = 0;
        UPDATE n SET IsDeleted = 1, IsActived = 0 FROM dbo.THONGTINNHANSU n JOIN dbo.HR_QT_THEM_LS l ON l.RefId = n.Id
            WHERE l.LanId = @LanPH AND l.Bang = 'THONGTINNHANSU' AND l.ThaoTac = 'THEM';
        UPDATE dbo.HR_QT_THEM_LS SET DaPhucHoi = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE LanId = @LanPH;
        COMMIT;
        SELECT (SELECT PhucHoi = @LanPH FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @HD NOT IN ('XEM', 'GHI') THROW 51502, N'Thao tác không hợp lệ.', 1;
    DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE),
            @Cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.ChucVuId') AS UNIQUEIDENTIFIER),
            @Bac INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Bac') AS INT),
            @MucNhap DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.MucDong') AS DECIMAL(18,2)),
            @ApCB BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.ApLuongCB') AS BIT), 1),
            @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N''),
            @TenMoi NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.NhanSuMoi.HoTen'))), N''),
            @MaMoi NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.NhanSuMoi.MaNhanSu'))), N''),
            @LoaiMoi INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuMoi.LoaiNhanVienId') AS INT), 1),
            @LaMoi BIT = 0,
            @Pb UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@ThamSo, '$.PhongBanId'), '') AS UNIQUEIDENTIFIER),   -- [04/12] mẫu 18
            @LoaiHD INT = TRY_CAST(NULLIF(JSON_VALUE(@ThamSo, '$.LoaiHopDongId'), '') AS INT);
    IF @Ns IS NULL AND @TenMoi IS NULL THROW 51503, N'Chọn nhân sự có sẵn hoặc nhập họ tên nhân viên mới.', 1;
    IF @Ns IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @Ns AND ISNULL(IsDeleted, 0) = 0) THROW 51504, N'Không tìm thấy nhân sự.', 1;
    IF @Ns IS NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(HoTen)) COLLATE Latin1_General_CI_AI = @TenMoi COLLATE Latin1_General_CI_AI)
            THROW 51505, N'Đã có nhân sự trùng họ tên — chọn trong danh sách nhân sự có sẵn.', 1;
        IF @MaMoi IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND MaNhanSu = @MaMoi) THROW 51506, N'Mã nhân sự đã dùng.', 1;
        SELECT @LaMoi = 1, @Ns = NEWID();
    END
    IF @Tu IS NULL THROW 51507, N'Nhập «từ ngày».', 1;
    IF @Cv IS NULL SELECT @Cv = ChucVuId FROM dbo.THONGTINNHANSU WHERE Id = @Ns;
    IF @Pb IS NULL SELECT @Pb = PhongBanId FROM dbo.THONGTINNHANSU WHERE Id = @Ns;          -- bỏ trống = giữ như hồ sơ
    IF @LoaiHD IS NULL SELECT @LoaiHD = LoaiHopDongId FROM dbo.THONGTINNHANSU WHERE Id = @Ns;
    IF @Pb IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE Id = @Pb AND ISNULL(IsDeleted, 0) = 0) THROW 51512, N'Phòng ban không còn dùng.', 1;
    IF @LoaiHD IS NOT NULL AND @LoaiHD NOT IN (1, 2, 3) THROW 51513, N'Loại hợp đồng không hợp lệ.', 1;
    IF @Cv IS NULL THROW 51508, N'Chọn chức vụ / vị trí.', 1;
    IF @LaMoi = 0 AND EXISTS (SELECT 1 FROM dbo.HR_QUATRINH_BACLUONG WHERE NhanSuId = @Ns AND ISNULL(IsDeleted, 0) = 0 AND TuNgay = @Tu)
        THROW 51509, N'Đã có dòng quá trình cùng «từ ngày» — sửa dòng đó hoặc chọn ngày khác.', 1;

    DECLARE @Vt UNIQUEIDENTIFIER, @TenCv NVARCHAR(300), @TenVt NVARCHAR(300), @MaVt NVARCHAR(50),
            @B1 DECIMAL(18,4), @Tang DECIMAL(18,4), @Tang3 DECIMAL(18,4), @SoBac INT, @PbTu DATE, @Lmin DECIMAL(18,2);
    SELECT @Vt = c.ThangBangLuongVTVLId, @TenCv = c.TenChucVu FROM dbo.DM_CHUCVU c WHERE c.Id = @Cv;
    IF @Vt IS NULL THROW 51510, N'Chức vụ chưa gắn vị trí việc làm (thang bảng lương) — gắn ở danh mục chức vụ trước.', 1;
    SELECT @TenVt = v.TenVTVL, @MaVt = v.MaVTVL, @B1 = COALESCE(p.Bac1, v.Bac1, 1), @Tang = COALESCE(p.MucTangMoiBac, v.MucTangMoiBac, 0), @Tang3 = p.MucTangTuBac3,
           @SoBac = COALESCE(NULLIF(p.SoBacLuong, 0), NULLIF(v.SoBacLuong, 0), 9), @PbTu = p.TuNgay
    FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
    OUTER APPLY (SELECT TOP 1 x.* FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay <= @Tu ORDER BY x.TuNgay DESC) p
    WHERE v.Id = @Vt;
    SET @Lmin = dbo.fn_HR_MucLuongCoSo_TaiNgay(@Tu);
    -- dòng liền trước / liền sau
    DECLARE @TrId UNIQUEIDENTIFIER, @TrTu DATE, @TrDen DATE, @TrBac INT, @TrVt UNIQUEIDENTIFIER, @TrMuc DECIMAL(18,2), @SauTu DATE;
    SELECT TOP 1 @TrId = q.Id, @TrTu = q.TuNgay, @TrDen = q.DenNgay, @TrBac = q.BacSo, @TrVt = q.ThangBangLuongVTVLId, @TrMuc = COALESCE(q.MucLuongApDung, ROUND(q.HeSoLuong * q.MucLuongCoSo, 0))
    FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay < @Tu ORDER BY q.TuNgay DESC, q.NgayTao DESC;
    SELECT TOP 1 @SauTu = q.TuNgay FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = @Ns AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay > @Tu ORDER BY q.TuNgay;
    -- [04/12] dòng sẽ là dòng HIỆN HÀNH của nhân sự có sẵn → phòng ban phải cùng đơn vị hồ sơ (chuyển đơn vị: dùng «Di dời nhanh» ở Quản lý nhanh)
    IF @LaMoi = 0 AND @Pb IS NOT NULL AND @Tu <= CAST(GETDATE() AS DATE) AND @SauTu IS NULL
       AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n JOIN dbo.DM_PHONGBAN p ON p.Id = @Pb WHERE n.Id = @Ns AND n.DonViId IS NOT NULL AND p.DonViId IS NOT NULL AND p.DonViId <> n.DonViId)
        THROW 51514, N'Phòng ban thuộc đơn vị khác với hồ sơ — chuyển đơn vị bằng «Di dời nhanh» (Nhân sự › Quản lý nhanh) trước.', 1;
    IF @Bac IS NULL SET @Bac = CASE WHEN @TrVt = @Vt AND @TrBac IS NOT NULL THEN @TrBac ELSE 1 END;
    IF @Bac < 1 OR @Bac > @SoBac THROW 51511, N'Bậc vượt số bậc của thang vị trí này.', 1;
    DECLARE @HsF FLOAT = dbo.fn_HR_HeSoThang(@B1, @Tang, @Tang3, @Bac);
    DECLARE @HeSo DECIMAL(10,4) = ROUND(@HsF, 4), @MucThang DECIMAL(18,2) = ROUND(@HsF * @Lmin, 0);
    DECLARE @Muc DECIMAL(18,2) = COALESCE(@MucNhap, @MucThang), @Den DATE = DATEADD(DAY, -1, @SauTu);
    -- Lương CB (E) hiện hành tại «từ ngày» (trước khi thêm)
    DECLARE @TsCuId UNIQUEIDENTIFIER, @TsCuTu DATE, @TsCuMuc DECIMAL(18,2);
    SELECT TOP 1 @TsCuId = t.Id, @TsCuTu = t.TuNgay, @TsCuMuc = t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t
    WHERE t.NhanSuId = @Ns AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Tu ORDER BY t.TuNgay DESC;

    -- RÀ SOÁT ÁP DỤNG: các tháng từ «từ ngày» đến tháng hiện hành (hoặc đến hết dòng nếu có dòng sau)
    DECLARE @RS TABLE (Nam INT, Thang INT, DaChiTra BIT, CoBangLuong BIT, ELuu DECIMAL(18,2), EMoi DECIMAL(18,2), TrangThai NVARCHAR(200));
    DECLARE @m DATE = DATEFROMPARTS(YEAR(@Tu), MONTH(@Tu), 1), @mCuoi DATE = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    IF @SauTu IS NOT NULL AND @SauTu <= @mCuoi SET @mCuoi = DATEFROMPARTS(YEAR(@Den), MONTH(@Den), 1);
    WHILE @m <= @mCuoi
    BEGIN
        INSERT @RS (Nam, Thang, DaChiTra, CoBangLuong, ELuu, EMoi)
        SELECT YEAR(@m), MONTH(@m), dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@m), MONTH(@m)),
               CASE WHEN b.Id IS NOT NULL THEN 1 ELSE 0 END, b.LuongTinhLuong,
               CASE WHEN @ApCB = 1 THEN @Muc ELSE @TsCuMuc END
        FROM (SELECT 1 x) o OUTER APPLY (SELECT TOP 1 b.Id, b.LuongTinhLuong FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND b.Nam = YEAR(@m) AND b.Thang = MONTH(@m) AND ISNULL(b.IsDeleted, 0) = 0) b;
        SET @m = DATEADD(MONTH, 1, @m);
    END
    UPDATE @RS SET TrangThai = CASE WHEN CoBangLuong = 0 THEN N'Chưa lưu bảng lương — bảng lương dự kiến tự theo dòng mới'
                                    WHEN ABS(ISNULL(ELuu, 0) - ISNULL(EMoi, 0)) < 1 THEN N'✓ Khớp'
                                    WHEN DaChiTra = 1 THEN N'🔒 Đã chi trả — không thay đổi số thực chi — chỉ đánh dấu chênh lệch (không truy lĩnh)'
                                    ELSE N'⟳ Đã lưu, chưa chi — lưu dòng sẽ TỰ ĐỒNG BỘ LẠI bảng lương theo E mới (lưu bản gốc, phục hồi được)' END;
    DECLARE @CanhBao NVARCHAR(MAX) = CONCAT(
        CASE WHEN @Muc < @Lmin THEN N'Mức đóng thấp hơn Lmin tại ngày. ' END,
        CASE WHEN @TsCuMuc IS NOT NULL AND @Muc < @TsCuMuc THEN N'Mức mới (' + FORMAT(@Muc, 'N0', 'vi-VN') + N') THẤP hơn Lương CB đang hưởng (' + FORMAT(@TsCuMuc, 'N0', 'vi-VN') + N') — kiểm tra bậc / chức vụ. ' END,
        CASE WHEN @MucNhap IS NOT NULL AND ABS(@MucNhap - @MucThang) >= 1 THEN N'Mức đóng nhập tay khác mức theo thang (' + FORMAT(@MucThang, 'N0', 'vi-VN') + N'). ' END,
        CASE WHEN @PbTu IS NULL THEN N'VTVL chưa có phiên bản thang tại ngày — dùng giá trị hiện hành của thang. ' END,
        CASE WHEN @Lmin IS NULL OR @Lmin = 0 THEN N'Chưa có mức lương cơ sở tại ngày. ' END);

    IF @HD = 'GHI'
    BEGIN
        DECLARE @Lan UNIQUEIDENTIFIER = NEWID(), @QId UNIQUEIDENTIFIER = NEWID(), @TsId UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        IF @LaMoi = 1
        BEGIN
            INSERT dbo.THONGTINNHANSU (Id, HoTen, MaNhanSu, ChucVuId, NgayVaoCty, LoaiNhanVienId, IsChamCong, MucLuong, NgayTao, NguoiTao, IsActived, IsDeleted, PhongBanId, DonViId, LoaiHopDongId)
            VALUES (@Ns, @TenMoi, @MaMoi, @Cv, @Tu, @LoaiMoi, 1, @Muc, GETDATE(), ISNULL(@Nguoi, N'qt-them'), 1, 0, @Pb, (SELECT DonViId FROM dbo.DM_PHONGBAN WHERE Id = @Pb), @LoaiHD);
            INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriMoi, LyDo, Nguoi) VALUES (@Lan, @Ns, 'THONGTINNHANSU', @Ns, 'THEM', 'HoTen', @TenMoi, @LyDo, @Nguoi);
        END
        INSERT dbo.HR_QUATRINH_BACLUONG (Id, NhanSuId, TuNgay, DenNgay, BacLuong, HeSoLuong, MucLuongCoSo, MucLuongApDung, LoaiDieuChinh, LyDo, NgayTao, NguoiTao, IsActived, IsDeleted,
                                         BacLuongText, BacSo, TongBac, ThangBangLuongVTVLId, ChucVuId, TrangThai, TuDongTang, PhongBanId, LoaiHopDongId)
        VALUES (@QId, @Ns, @Tu, @Den, @Bac, @HeSo, @Lmin, @Muc, 1, LEFT(N'Thêm trên sheet Quá trình thâm niên' + ISNULL(N': ' + @LyDo, N''), 450), GETDATE(), ISNULL(@Nguoi, N'qt-them'), 1, 0,
                CONCAT(@Bac, '/', @SoBac), @Bac, @SoBac, @Vt, @Cv, 1, 0, @Pb, @LoaiHD);
        INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriMoi, LyDo, Nguoi) VALUES (@Lan, @Ns, 'HR_QUATRINH_BACLUONG', @QId, 'THEM', 'TuNgay', CONVERT(VARCHAR(10), @Tu, 23), @LyDo, @Nguoi);
        IF @TrId IS NOT NULL AND (@TrDen IS NULL OR @TrDen >= @Tu)
        BEGIN
            INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
            VALUES (@Lan, @Ns, 'HR_QUATRINH_BACLUONG', @TrId, 'SUA', 'DenNgay', CONVERT(VARCHAR(10), @TrDen, 23), CONVERT(VARCHAR(10), DATEADD(DAY, -1, @Tu), 23), @LyDo, @Nguoi);
            UPDATE dbo.HR_QUATRINH_BACLUONG SET DenNgay = DATEADD(DAY, -1, @Tu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @TrId;
        END
        IF @ApCB = 1
        BEGIN
            IF @TsCuId IS NOT NULL AND @TsCuTu = @Tu
            BEGIN
                INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
                VALUES (@Lan, @Ns, 'HR_LUONG_THAMSO_NHANSU', @TsCuId, 'SUA', 'LuongCB', CAST(@TsCuMuc AS NVARCHAR(40)), CAST(@Muc AS NVARCHAR(40)), @LyDo, @Nguoi);
                UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = @Muc, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @TsCuId;
            END
            ELSE IF ISNULL(@TsCuMuc, -1) <> @Muc
            BEGIN
                INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
                VALUES (@TsId, @Ns, @Tu, @Muc, LEFT(N'Theo dòng Quá trình thâm niên thêm ' + CONVERT(VARCHAR(10), GETDATE(), 103) + ISNULL(N': ' + @LyDo, N''), 500), N'qt-them', GETDATE(), @Nguoi, 0);
                INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
                VALUES (@Lan, @Ns, 'HR_LUONG_THAMSO_NHANSU', @TsId, 'THEM', 'LuongCB', CAST(@TsCuMuc AS NVARCHAR(40)), CAST(@Muc AS NVARCHAR(40)), @LyDo, @Nguoi);
            END
        END
        -- dòng mới là dòng HIỆN HÀNH → hồ sơ nhân sự theo dòng: chức vụ, mức lương, hệ số, bậc (lưu giá trị gốc từng trường → phục hồi)
        IF @LaMoi = 0 AND @Tu <= CAST(GETDATE() AS DATE) AND @SauTu IS NULL
        BEGIN
            INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi)
            SELECT @Lan, @Ns, 'THONGTINNHANSU', @Ns, 'SUA', x.Truong, x.Cu, x.Moi, @LyDo, @Nguoi
            FROM dbo.THONGTINNHANSU n
            CROSS APPLY (VALUES ('ChucVuId', CAST(n.ChucVuId AS NVARCHAR(40)), CAST(@Cv AS NVARCHAR(40))),
                                ('MucLuong', CAST(CAST(n.MucLuong AS DECIMAL(18,2)) AS NVARCHAR(40)), CAST(@Muc AS NVARCHAR(40))),
                                ('HeSoLuong', CAST(n.HeSoLuong AS NVARCHAR(40)), CAST(@HeSo AS NVARCHAR(40))),
                                ('BacLuong', CAST(CAST(n.BacLuong AS INT) AS NVARCHAR(40)), CAST(@Bac AS NVARCHAR(40))),
                                ('PhongBanId', CAST(n.PhongBanId AS NVARCHAR(40)), CAST(@Pb AS NVARCHAR(40))),
                                ('LoaiHopDongId', CAST(n.LoaiHopDongId AS NVARCHAR(40)), CAST(@LoaiHD AS NVARCHAR(40)))) x (Truong, Cu, Moi)
            WHERE n.Id = @Ns AND ISNULL(x.Cu, N'') <> ISNULL(x.Moi, N'') AND (x.Truong <> 'MucLuong' OR @ApCB = 1);
            UPDATE dbo.THONGTINNHANSU SET ChucVuId = @Cv, HeSoLuong = @HeSo, BacLuong = @Bac, MucLuong = CASE WHEN @ApCB = 1 THEN @Muc ELSE MucLuong END,
                                          PhongBanId = @Pb, LoaiHopDongId = @LoaiHD WHERE Id = @Ns;   -- [04/12] phòng ban + loại HĐ theo dòng hiện hành (đơn vị giữ nguyên: đổi đơn vị dùng Di dời nhanh)
        END
        -- [02/12] ĐỒNG BỘ LẠI BẢNG LƯƠNG tháng CHƯA chi trả đã lưu (dòng chưa duyệt): phần phụ thuộc mức lương (E) — E, lương theo ngày công = E ÷ công chuẩn × công,
        --         BHXH/BHYT/BHTN NLĐ (8% / 1,5% / 1%; dòng đang không đóng BH giữ 0), tổng thu nhập, thực lĩnh (cộng phần chênh — giữ phụ cấp / OT / tạm ứng / thuế đã lưu).
        --         Bản chụp dòng trước khi đổi → SnapJson (phục hồi). Tháng đã chi / dòng đã duyệt: không đổi, chỉ đánh dấu.
        IF @ApCB = 1
        BEGIN
            DECLARE @BL TABLE (Id UNIQUEIDENTIFIER, Nam INT, Thang INT, Snap NVARCHAR(MAX));
            INSERT @BL (Id, Nam, Thang, Snap)
            SELECT b.Id, b.Nam, b.Thang, (SELECT b.LuongHopDong, b.LuongTinhLuong, b.LuongTheoNgayCong, b.BhxhNlD, b.BhytNlD, b.BhtnNlD, b.TongBaoHiemNlD, b.TongThuNhap, b.ThuNhapChiuThue, b.ThucLinh FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
            FROM dbo.HR_BANGLUONG_THANG b JOIN @RS r ON r.Nam = b.Nam AND r.Thang = b.Thang
            WHERE b.NhanSuId = @Ns AND ISNULL(b.IsDeleted, 0) = 0 AND r.DaChiTra = 0 AND ISNULL(b.TrangThaiDuyet, 0) < 2 AND ABS(ISNULL(b.LuongTinhLuong, 0) - @Muc) >= 1;
            INSERT dbo.HR_QT_THEM_LS (LanId, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, LyDo, Nguoi, SnapJson)
            SELECT @Lan, @Ns, 'HR_BANGLUONG_THANG', x.Id, 'SUA', CONCAT('T', x.Thang, '/', x.Nam), JSON_VALUE(x.Snap, '$.LuongTinhLuong'), CAST(@Muc AS NVARCHAR(40)), @LyDo, @Nguoi, x.Snap FROM @BL x;
            UPDATE b SET LuongHopDong = @Muc, LuongTinhLuong = @Muc, LuongTheoNgayCong = v.L, BhxhNlD = v.Bx, BhytNlD = v.Byt, BhtnNlD = v.Bt, TongBaoHiemNlD = v.Bx + v.Byt + v.Bt,
                         TongThuNhap = ISNULL(b.TongThuNhap, 0) + v.L - ISNULL(b.LuongTheoNgayCong, 0), ThuNhapChiuThue = ISNULL(b.ThuNhapChiuThue, 0) + v.L - ISNULL(b.LuongTheoNgayCong, 0),
                         ThucLinh = ISNULL(b.ThucLinh, 0) + (v.L - ISNULL(b.LuongTheoNgayCong, 0)) - ((v.Bx + v.Byt + v.Bt) - ISNULL(b.TongBaoHiemNlD, 0)),
                         NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@Nguoi, N'qt-them'), 100)
            FROM dbo.HR_BANGLUONG_THANG b JOIN @BL x ON x.Id = b.Id
            CROSS APPLY (SELECT L = CASE WHEN ISNULL(b.SoNgayCongChuan, 0) > 0 THEN ROUND(@Muc / b.SoNgayCongChuan * ISNULL(b.SoNgayCongThucTe, b.SoNgayCongChuan), 0) ELSE @Muc END,
                                Bx = CASE WHEN ISNULL(b.TongBaoHiemNlD, 0) = 0 THEN 0 ELSE ROUND(@Muc * 0.08, 0) END,
                                Byt = CASE WHEN ISNULL(b.TongBaoHiemNlD, 0) = 0 THEN 0 ELSE ROUND(@Muc * 0.015, 0) END,
                                Bt = CASE WHEN ISNULL(b.TongBaoHiemNlD, 0) = 0 THEN 0 ELSE ROUND(@Muc * 0.01, 0) END) v;
            UPDATE r SET TrangThai = N'✓ Đã đồng bộ lại bảng lương (E, lương theo ngày công, BH, thực lĩnh) — phục hồi được', ELuu = @Muc
            FROM @RS r WHERE EXISTS (SELECT 1 FROM @BL x WHERE x.Nam = r.Nam AND x.Thang = r.Thang);
            UPDATE r SET TrangThai = N'🔒 Dòng bảng lương đã duyệt — không đổi, chỉ đánh dấu chênh lệch'
            FROM @RS r WHERE r.DaChiTra = 0 AND r.CoBangLuong = 1 AND ABS(ISNULL(r.ELuu, 0) - ISNULL(r.EMoi, 0)) >= 1
              AND EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = @Ns AND b.Nam = r.Nam AND b.Thang = r.Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.TrangThaiDuyet, 0) >= 2);
        END
        COMMIT;
    END

    SELECT (SELECT Ghi = CAST(CASE WHEN @HD = 'GHI' THEN 1 ELSE 0 END AS BIT), LanId = CASE WHEN @HD = 'GHI' THEN @Lan END,
            NhanSuId = @Ns, NhanSuMoi = @LaMoi, QtId = CASE WHEN @HD = 'GHI' THEN @QId END, PhongBanId = @Pb, LoaiHopDongId = @LoaiHD,
            TenPhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @Pb), HoTen = COALESCE(@TenMoi, (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns)),
            TuNgay = CONVERT(VARCHAR(10), @Tu, 23), DenNgay = CONVERT(VARCHAR(10), @Den, 23), ChucVuId = @Cv, TenChucVu = @TenCv, VTVLId = @Vt, MaVTVL = @MaVt, TenVTVL = @TenVt,
            PhienBanTu = CONVERT(VARCHAR(10), @PbTu, 23), Bac1 = @B1, MucTang = @Tang, MucTang3 = @Tang3, SoBac = @SoBac,
            Bac = @Bac, HeSo = @HeSo, Lmin = @Lmin, MucThang = @MucThang, MucDong = @Muc, ApLuongCB = @ApCB, LuongCBCu = @TsCuMuc,
            DongTruoc = JSON_QUERY(CASE WHEN @TrId IS NOT NULL THEN (SELECT TuNgay = CONVERT(VARCHAR(10), @TrTu, 23), DenNgayCu = CONVERT(VARCHAR(10), @TrDen, 23),
                                                                           DenNgayMoi = CONVERT(VARCHAR(10), CASE WHEN @TrDen IS NULL OR @TrDen >= @Tu THEN DATEADD(DAY, -1, @Tu) ELSE @TrDen END, 23), Bac = @TrBac, MucDong = @TrMuc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END),
            CanhBao = NULLIF(@CanhBao, N''),
            RaSoat = JSON_QUERY(ISNULL((SELECT Nam, Thang, DaChiTra, CoBangLuong, ELuu, EMoi, TrangThai FROM @RS ORDER BY Nam, Thang FOR JSON PATH), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* 02/12/2026 — LỊCH SỬ TÌNH HUỐNG THỰC TẾ ĐÃ CHI (người dùng: «đã chi thật thì giữ nguyên, đưa vào quản lý lịch sử theo tình huống thực tế quá khứ»).
   • HR_LUONG_TINHHUONG: mỗi dòng = 1 giải trình gắn với 1 dòng dữ liệu đã chi (RefBang + RefId), theo người · tháng; KHÔNG sửa số đã chi.
   • sp_HR_BienDong_NhanSu: thêm nhóm «Tình huống thực tế (đã chi)» vào sheet Biến động nhân sự của tháng. (Bản PROD hiện hành + 1 khối; thay bản trong biendong_taingay_01-12.sql.)
   PHẦN 1 (DEV + PROD): bảng + SP. PHẦN 2 (chỉ PROD): ghi giải trình T1–T10 — luong_tinhhuong_t1_t10_02-12.sql. */
IF OBJECT_ID('dbo.HR_LUONG_TINHHUONG') IS NULL
CREATE TABLE dbo.HR_LUONG_TINHHUONG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_LUONG_TINHHUONG PRIMARY KEY DEFAULT NEWID(),
    NhanSuId UNIQUEIDENTIFIER NULL, Nam INT NOT NULL, Thang INT NOT NULL, Ngay DATE NOT NULL,
    Loai VARCHAR(30) NOT NULL, NoiDung NVARCHAR(1000) NOT NULL, SoTien DECIMAL(18,2) NULL,
    RefBang VARCHAR(40) NULL, RefId UNIQUEIDENTIFIER NULL, Nguon NVARCHAR(120) NULL,
    NguoiTao NVARCHAR(100) NULL, NgayTao DATETIME NOT NULL DEFAULT GETDATE(), IsDeleted BIT NOT NULL DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_LUONG_TINHHUONG_Ky') CREATE INDEX IX_HR_LUONG_TINHHUONG_Ky ON dbo.HR_LUONG_TINHHUONG (Nam, Thang, NhanSuId);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_BienDong_NhanSu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT);
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50601, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @Tu DATE = DATEFROMPARTS(@Nam, @Thang, 1); DECLARE @Den DATE = EOMONTH(@Tu); DECLARE @ym INT = @Nam * 100 + @Thang;
    DECLARE @ev TABLE (Ngay DATE, NhanSuId UNIQUEIDENTIFIER NULL, Nhom NVARCHAR(60), NoiDung NVARCHAR(1500), Nguon NVARCHAR(120), Nguoi NVARCHAR(256), LoaiSuKien VARCHAR(10));
    INSERT @ev SELECT d.TuNgay, d.NhanSuId, N'Đợt làm việc', N'Vào làm' + ISNULL(N' tại ' + LTRIM(RTRIM(v.TenGoi)), N'') + ISNULL(N' · ' + d.GhiChu, N''), d.Nguon, d.NguoiTao, 'HIEULUC'
    FROM dbo.HR_NHANSU_DOTLAMVIEC d LEFT JOIN dbo.DM_DONVI v ON v.Id = d.DonViId WHERE d.IsDeleted = 0 AND d.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT d.DenNgay, d.NhanSuId, N'Đợt làm việc', N'Nghỉ việc (ngày làm cuối)' + ISNULL(N' · ' + d.LyDoNghi, N''), d.Nguon, ISNULL(d.NguoiSua, d.NguoiTao), 'HIEULUC'
    FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.IsDeleted = 0 AND d.DenNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT x.TuNgay, x.NhanSuId, N'Loại nhân viên',
        CASE x.LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập' WHEN 6 THEN N'Không trả lương'
             WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ / khoán' ELSE N'?' END + ISNULL(N' · ' + x.GhiChu, N''), x.Nguon, x.NguoiTao, 'HIEULUC'
    FROM dbo.HR_NHANSU_DIENBIEN_LOAI x WHERE x.IsDeleted = 0 AND x.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT q.TuNgay, q.NhanSuId, N'Bậc lương / chức vụ',
        ISNULL(cv.TenChucVu + N' · ', N'') + ISNULL(N'bậc ' + q.BacLuongText + N' · ', N'') + N'hệ số ' + FORMAT(q.HeSoLuong, N'0.####') + ISNULL(N' × ' + FORMAT(q.MucLuongCoSo, N'#,##0') + N' = ' + FORMAT(q.MucLuongApDung, N'#,##0'), N''),
        N'Quá trình bậc lương', q.NguoiTao, 'HIEULUC'
    FROM dbo.HR_QUATRINH_BACLUONG q LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = q.ChucVuId WHERE ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT t.TuNgay, t.NhanSuId, N'Chế độ lương',
        N'Lương CB (E) ' + ISNULL(FORMAT(t.LuongCB, N'#,##0'), N'—') + N' · cơm ' + ISNULL(FORMAT(t.MucComTruaNgay, N'#,##0'), N'—') + N'/ngày · xăng ' + ISNULL(FORMAT(t.TyLeXangXe * 100, N'0.#') + N'%', N'—') + ISNULL(N' · ' + t.GhiChu, N''),
        t.Nguon, ISNULL(t.NguoiSua, t.NguoiTao), 'HIEULUC'
    FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT DATEFROMPARTS(c.TuThang / 100, c.TuThang % 100, 1), c.NhanSuId, N'Đơn vị chi trả khác',
        N'Từ ' + RIGHT('0' + CAST(c.TuThang % 100 AS VARCHAR(2)), 2) + N'/' + CAST(c.TuThang / 100 AS VARCHAR(4)) + ISNULL(N' đến ' + RIGHT('0' + CAST(c.DenThang % 100 AS VARCHAR(2)), 2) + N'/' + CAST(c.DenThang / 100 AS VARCHAR(4)), N'') + N' do ' + ISNULL(LTRIM(RTRIM(v.TenGoi)), N'?') + N' chi trả' + ISNULL(N' · ' + c.GhiChu, N''),
        N'Đơn vị chi trả', c.NguoiTao, 'HIEULUC'
    FROM dbo.HR_LUONG_DONVI_CHITRA c LEFT JOIN dbo.DM_DONVI v ON v.Id = c.DonViId WHERE c.IsDeleted = 0 AND @ym BETWEEN c.TuThang AND ISNULL(c.DenThang, 999999) AND (c.TuThang = @ym OR c.DenThang = @ym);
    INSERT @ev SELECT m.TuNgay, NULL, N'Mức lương cơ sở', N'Mức lương cơ sở ' + FORMAT(m.MucLuongCoSo, N'#,##0') + ISNULL(N' · ' + m.CanCuPhapLy, N''), N'Toàn công ty', m.NguoiTao, 'HIEULUC'
    FROM dbo.HR_DM_MUCLUONG_COSO m WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TuNgay BETWEEN @Tu AND @Den;
    INSERT @ev SELECT l.NgayHieuLuc, l.NhanSuId, N'Hồ sơ', l.TenTruong + N': ' + ISNULL(l.HienThiCu, N'(trống)') + N' → ' + ISNULL(l.HienThiMoi, N'(trống)'), l.Nguon, l.NguoiSua, 'HIEULUC'
    FROM dbo.HR_NHANSU_LICHSU l WHERE l.Nguon <> N'khoitao' AND l.NgayHieuLuc BETWEEN @Tu AND @Den
      AND l.Truong NOT IN (N'LoaiNhanVienId', N'IsChamCong', N'NgayKetThucHopDong', N'IsActived');
    -- sửa dữ liệu đầu vào ghi trong kỳ (nhật ký trigger)
    INSERT @ev SELECT CAST(nk.LucSua AS DATE), nk.NhanSuId, N'Sửa dữ liệu',
        nk.TenBang + N': ' + CASE nk.HanhDong WHEN 'I' THEN N'thêm' WHEN 'U' THEN N'sửa' ELSE N'xoá' END + N' (lúc ' + CONVERT(NVARCHAR(16), nk.LucSua, 120) + N')',
        N'Nhật ký #' + CAST(nk.Id AS NVARCHAR(20)), nk.NguoiSua, 'SUA'
    FROM dbo.HR_NHATKY_THAMSO_LUONG nk WHERE nk.LucSua >= @Tu AND nk.LucSua < DATEADD(DAY, 1, @Den);
    -- [02/12] TÌNH HUỐNG THỰC TẾ ĐÃ CHI (giữ nguyên số đã chi, chỉ ghi lịch sử giải trình) — HR_LUONG_TINHHUONG
    INSERT @ev SELECT g.Ngay, g.NhanSuId, N'Tình huống thực tế (đã chi)', g.NoiDung + ISNULL(N' · số tiền ' + FORMAT(g.SoTien, N'#,##0'), N''), ISNULL(g.Nguon, N'Giải trình'), g.NguoiTao, 'HIEULUC'
    FROM dbo.HR_LUONG_TINHHUONG g WHERE g.IsDeleted = 0 AND g.Nam = @Nam AND g.Thang = @Thang;
    SELECT (SELECT Nam = @Nam, Thang = @Thang,
        Dong = JSON_QUERY(ISNULL((SELECT Ngay = CONVERT(VARCHAR(10), e.Ngay, 23), e.NhanSuId, HoTen = ISNULL(n.HoTen, N'(Toàn công ty)'), n.MaNhanSu, e.Nhom, e.NoiDung, e.Nguon, e.Nguoi, e.LoaiSuKien
             FROM @ev e LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = e.NhanSuId ORDER BY e.Ngay, ISNULL(n.ThuTu, 1000000), n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* [02/12] THAO TÁC cho tháng hiện tại và tương lai (cầu nối th-ds đọc / th ghi):
   DS {Nam, Thang} · THEM {Nam, Thang, NhanSuId?, Loai, NoiDung, SoTien?, RefBang?, RefId?} · XOA {Id} (xoá mềm)
   RASOAT {Nam, Thang}: tự nhận diện 4 tình huống thực tế (BL 0đ người không làm / loại ngoài bảng lương · CTV chi qua bảng lương · lương khoán của loại
   «không trả lương» · chi thời vụ chưa gán dự án) và ghi lịch sử (không trùng, không sửa số chi). */
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_TinhHuong
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @HD VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@ThamSo, '$.HanhDong'), 'DS')),
            @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.Id') AS UNIQUEIDENTIFIER), @SoMoi INT = 0;
    IF @HD IN ('DS', 'THEM', 'RASOAT') AND (@Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12) THROW 52201, N'Chọn kỳ.', 1;
    DECLARE @Cuoi DATE = CASE WHEN @Nam IS NOT NULL AND @Thang BETWEEN 1 AND 12 THEN EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)) END;
    IF @HD = 'THEM'
    BEGIN
        DECLARE @Nd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.NoiDung'))), N'');
        IF @Nd IS NULL THROW 52202, N'Nhập nội dung tình huống.', 1;
        INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
        VALUES (TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER), @Nam, @Thang, ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ngay') AS DATE), @Cuoi),
                ISNULL(NULLIF(JSON_VALUE(@ThamSo, '$.Loai'), ''), 'KHAC'), @Nd, TRY_CAST(JSON_VALUE(@ThamSo, '$.SoTien') AS DECIMAL(18,2)),
                JSON_VALUE(@ThamSo, '$.RefBang'), TRY_CAST(JSON_VALUE(@ThamSo, '$.RefId') AS UNIQUEIDENTIFIER), N'Ghi tay', @Nguoi);
        SET @HD = 'DS';
    END
    IF @HD = 'XOA'
    BEGIN
        SELECT @Nam = Nam, @Thang = Thang FROM dbo.HR_LUONG_TINHHUONG WHERE Id = @Id AND IsDeleted = 0;
        IF @Nam IS NULL THROW 52203, N'Không có tình huống này.', 1;
        UPDATE dbo.HR_LUONG_TINHHUONG SET IsDeleted = 1 WHERE Id = @Id;
        SET @HD = 'DS';
    END
    IF @HD = 'RASOAT'
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(@Nam, @Thang, 1), @Ng NVARCHAR(120) = N'Rà soát tự động ' + CONVERT(NVARCHAR(10), GETDATE(), 103);
        INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
        SELECT b.NhanSuId, b.Nam, b.Thang, @Cuoi, 'BL_0D',
               CASE WHEN l.L = 6 THEN N'Loại «Không trả lương» nhưng có dòng bảng lương 0đ trong tháng — không chi tiền; dữ liệu đã chi giữ nguyên'
                    WHEN dt.Co = 0 THEN N'Có dòng bảng lương 0đ nhưng chưa có đợt làm việc trong hồ sơ — không chi tiền; dữ liệu đã chi giữ nguyên'
                    WHEN ISNULL(lk.CoLam, 0) = 0 THEN N'Có dòng bảng lương 0đ nhưng không làm trong tháng (ngoài đợt làm việc) — không chi tiền; dữ liệu đã chi giữ nguyên'
                    ELSE N'Dòng bảng lương 0đ của người không thuộc nhóm lương chính thức, không có lương khoán — không chi tiền; dữ liệu đã chi giữ nguyên' END,
               0, 'HR_BANGLUONG_THANG', b.Id, @Ng, @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b
        OUTER APPLY (SELECT TOP 1 LoaiNhanVienId L FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, @Cuoi)) l
        OUTER APPLY (SELECT TOP 1 CoLam FROM dbo.fn_HR_NhanSu_LamTrongKy(b.NhanSuId, @Dau, @Cuoi)) lk
        OUTER APPLY (SELECT Co = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = b.NhanSuId AND d.IsDeleted = 0) THEN 1 ELSE 0 END) dt
        WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) = 0
          AND (ISNULL(lk.CoLam, 0) = 0 OR ISNULL(l.L, 0) NOT IN (1, 2, 4))
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = b.NhanSuId AND k.Nam = b.Nam AND k.Thang = b.Thang AND ISNULL(k.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = b.Id AND g.IsDeleted = 0);
        SET @SoMoi += @@ROWCOUNT;
        INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
        SELECT b.NhanSuId, b.Nam, b.Thang, @Cuoi, 'CTV_QUA_BL',
               N'CTV nhưng tháng này chi qua bảng lương (lương ' + FORMAT(ISNULL(b.LuongTinhLuong, 0), N'#,##0') + N' + cơm trưa ' + FORMAT(ISNULL(b.PhuCapAnTrua, 0), N'#,##0') + N'), không có dòng lương khoán — không hiện ở sheet Lương CTV tháng này; số đã chi giữ nguyên',
               b.ThucLinh, 'HR_BANGLUONG_THANG', b.Id, @Ng, @Nguoi
        FROM dbo.HR_BANGLUONG_THANG b OUTER APPLY (SELECT TOP 1 LoaiNhanVienId L FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(b.NhanSuId, @Cuoi)) l
        WHERE b.Nam = @Nam AND b.Thang = @Thang AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.ThucLinh, 0) > 0 AND l.L IN (3, 8)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = b.NhanSuId AND k.Nam = b.Nam AND k.Thang = b.Thang AND ISNULL(k.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = b.Id AND g.IsDeleted = 0);
        SET @SoMoi += @@ROWCOUNT;
        INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
        SELECT k.NhanSuId, k.Nam, k.Thang, @Cuoi, 'KHOAN_NGOAIBL',
               N'Loại «Không trả lương» (ngoài bảng lương) nhưng nhận tiền công qua lương khoán: ' + ISNULL(k.GhiChu, N'') + N' — không phải lương tháng; số đã chi giữ nguyên',
               k.TongThucLanh, 'HR_LUONGKHOAN_THANG', k.Id, @Ng, @Nguoi
        FROM dbo.HR_LUONGKHOAN_THANG k OUTER APPLY (SELECT TOP 1 LoaiNhanVienId L FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, @Cuoi)) l
        WHERE k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0 AND l.L IN (5, 6, 7)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = k.Id AND g.IsDeleted = 0);
        SET @SoMoi += @@ROWCOUNT;
        INSERT dbo.HR_LUONG_TINHHUONG (NhanSuId, Nam, Thang, Ngay, Loai, NoiDung, SoTien, RefBang, RefId, Nguon, NguoiTao)
        SELECT t.NhanSuId, t.Nam, t.Thang, ISNULL(t.NgayChi, @Cuoi), 'TV_CHUA_DUAN',
               CASE WHEN t.ThanhTien >= 60000000 THEN N'Chuyển gộp lớn (trưởng nhóm / tạm ứng đợt) chưa xác định dự án: ' ELSE N'Chi thời vụ chưa xác định dự án: ' END
               + ISNULL(t.NoiDung, N'') + N' — đã chi, giữ nguyên; chi phí dự án chưa phân bổ khoản này',
               t.ThanhTien, 'HR_THOIVU_CHITRA', t.Id, @Ng, @Nguoi
        FROM dbo.HR_THOIVU_CHITRA t
        WHERE t.Nam = @Nam AND t.Thang = @Thang AND t.IsDeleted = 0 AND t.DuAnId IS NULL
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_TINHHUONG g WHERE g.RefId = t.Id AND g.IsDeleted = 0);
        SET @SoMoi += @@ROWCOUNT;
        SET @HD = 'DS';
    END
    IF @HD = 'DS'
    BEGIN
        SELECT (SELECT Nam = @Nam, Thang = @Thang, SoMoi = @SoMoi,
                Dong = JSON_QUERY(ISNULL((SELECT g.Id, g.NhanSuId, HoTen = ISNULL(n.HoTen, N'(Toàn công ty)'), n.MaNhanSu, Ngay = CONVERT(VARCHAR(10), g.Ngay, 23), g.Loai, g.NoiDung, g.SoTien,
                                                 g.RefBang, g.Nguon, g.NguoiTao, NgayTao = CONVERT(VARCHAR(16), g.NgayTao, 120)
                                          FROM dbo.HR_LUONG_TINHHUONG g LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId
                                          WHERE g.IsDeleted = 0 AND g.Nam = @Nam AND g.Thang = @Thang ORDER BY g.Loai, n.HoTen FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 52204, N'Thao tác không hợp lệ.', 1;
END
GO

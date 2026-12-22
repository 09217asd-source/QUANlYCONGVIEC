/* 01/12/2026 — ĐỒNG BỘ: QUÁ TRÌNH THÂM NIÊN là nguồn chung của Lương CB (Lương chính thức) và MỨC KHOÁN (Lương CTV / khoán).
   sp_HR_LUONG_DongBoQuaTrinh {Nam, Thang, Ghi: 0 xem trước | 1 ghi} hoặc {PhucHoi: LanId}
   (0) [02/12] tự bổ sung lịch sử mức khoán CTV từ các tháng khoán đã lưu (xem chú thích bước 0). — cho mọi người ĐANG LÀM trong tháng (fn_HR_NhanSu_LamTrongKy):
   (1) Chưa có Lương CB / mức khoán hiệu lực cuối tháng trong Quá trình thâm niên (HR_LUONG_THAMSO_NHANSU.LuongCB)
       → TỰ PHÁT SINH dòng tham số từ đầu tháng, giá trị lấy theo thứ tự: tháng mới nhất (nhân viên: Lương CB bảng lương đã lưu;
         CTV / khoán: mức khoán HR_LUONGKHOAN_THANG) → ThongTinNhanSu.MucLuong.
   (2) CTV / khoán (loại tại tháng 3, 8) chưa có dòng lương khoán tháng (tháng ĐÃ KẾT THÚC, CHƯA chi trả; tháng hiện hành / tương lai: dòng DỰ KIẾN) → tự phát sinh dòng khoán = mức trong Quá trình thâm niên
       (đủ mức; ngày công / tạm ứng nhập sau).
   (3) Kiểm đồng bộ: dòng khoán ĐÃ NHẬP có mức ≠ Quá trình thâm niên → chỉ báo (khoán theo việc / theo ngày có thể khác);
       bấm khắc phục (SuaKhoan = 1, tháng chưa chi) mới đưa về mức quá trình (thành tiền giữ tỉ lệ).
       ThongTinNhanSu.MucLuong (giá trị hiện hành) trống → điền theo quá trình; kỳ hiện hành (chứa hôm nay): khác → đưa về quá trình (lưu vết).
   Mọi thay đổi ghi HR_LUONG_DONGBO_LS (bảng, trường, cũ → mới, người, giờ) — phục hồi được. Cầu nối qt-dongbo. PROD + DEV. */
IF OBJECT_ID('dbo.HR_LUONG_DONGBO_LS') IS NULL
CREATE TABLE dbo.HR_LUONG_DONGBO_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_LUONG_DONGBO_LS PRIMARY KEY,
    LanId UNIQUEIDENTIFIER NOT NULL, Nam INT NOT NULL, Thang INT NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL,
    Bang VARCHAR(40) NOT NULL, RefId UNIQUEIDENTIFIER NULL, ThaoTac VARCHAR(10) NOT NULL,   -- THEM · SUA
    Truong VARCHAR(40) NOT NULL, GiaTriCu DECIMAL(18,2) NULL, GiaTriMoi DECIMAL(18,2) NULL, Nguon NVARCHAR(200) NULL,
    Nguoi NVARCHAR(100) NULL, Ngay DATETIME NOT NULL DEFAULT GETDATE(), DaPhucHoi BIT NOT NULL DEFAULT 0);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_LUONG_DongBoQuaTrinh
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Ghi BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Ghi') AS BIT), 0),
            @SuaKhoan BIT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.SuaKhoan') AS BIT), 0);   -- 1 = khắc phục: đưa dòng khoán đã nhập về mức Quá trình thâm niên
    DECLARE @PH UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhucHoi') AS UNIQUEIDENTIFIER);
    IF @PH IS NOT NULL   -- phục hồi một lần đồng bộ (huỷ dòng tự phát sinh, trả giá trị cũ); tháng đã chi trả: dòng khoán giữ nguyên
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_DONGBO_LS WHERE LanId = @PH AND DaPhucHoi = 0) THROW 51302, N'Không có lần đồng bộ (hoặc đã phục hồi).', 1;
        BEGIN TRAN;
        UPDATE t SET t.IsDeleted = 1, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = t.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'HR_LUONG_THAMSO_NHANSU' AND l.ThaoTac = 'THEM';
        UPDATE k SET k.IsDeleted = 1, k.NgaySua = GETDATE(), k.NguoiSua = @Nguoi FROM dbo.HR_LUONGKHOAN_THANG k JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = k.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'HR_LUONGKHOAN_THANG' AND l.ThaoTac = 'THEM' AND dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0;
        UPDATE k SET k.MucTienCongKhoan = ISNULL((SELECT l.GiaTriCu FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.RefId = k.Id AND l.Truong = 'MucTienCongKhoan'), k.MucTienCongKhoan),
                     k.ThanhTien = ISNULL((SELECT l.GiaTriCu FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.RefId = k.Id AND l.Truong = 'ThanhTien'), k.ThanhTien),
                     k.TongThucLanh = ISNULL((SELECT l.GiaTriCu FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.RefId = k.Id AND l.Truong = 'TongThucLanh'), k.TongThucLanh),
                     k.NgaySua = GETDATE(), k.NguoiSua = @Nguoi
        FROM dbo.HR_LUONGKHOAN_THANG k WHERE dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 0
            AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.RefId = k.Id AND l.Bang = 'HR_LUONGKHOAN_THANG' AND l.ThaoTac = 'SUA');
        UPDATE n SET n.MucLuong = l.GiaTriCu FROM dbo.THONGTINNHANSU n JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = n.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'THONGTINNHANSU';
        UPDATE t SET t.LuongCB = l.GiaTriCu, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN dbo.HR_LUONG_DONGBO_LS l ON l.RefId = t.Id
            WHERE l.LanId = @PH AND l.DaPhucHoi = 0 AND l.Bang = 'HR_LUONG_THAMSO_NHANSU' AND l.ThaoTac = 'SUA';
        UPDATE dbo.HR_LUONG_DONGBO_LS SET DaPhucHoi = 1 WHERE LanId = @PH;
        COMMIT;
        SELECT (SELECT PhucHoi = @PH, SoDong = (SELECT COUNT(*) FROM dbo.HR_LUONG_DONGBO_LS WHERE LanId = @PH) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 51301, N'Chọn kỳ (tháng/năm).', 1;
    DECLARE @Dau DATE = DATEFROMPARTS(@Nam, @Thang, 1), @Cuoi DATE = EOMONTH(DATEFROMPARTS(@Nam, @Thang, 1)), @Khoa BIT = dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang),
            @Lan UNIQUEIDENTIFIER = NEWID(), @Ky INT = @Nam * 100 + @Thang;
    DECLARE @HienHanh BIT = CASE WHEN CAST(GETDATE() AS DATE) BETWEEN @Dau AND @Cuoi THEN 1 ELSE 0 END;
    DECLARE @Moc INT = (SELECT MIN(v) FROM (VALUES (@Nam * 12 + @Thang),
                         ((SELECT MAX(Nam * 12 + Thang) FROM dbo.HR_BANGLUONG_THANG WHERE ISNULL(IsDeleted, 0) = 0)),
                         ((SELECT MAX(Nam * 12 + Thang) FROM dbo.HR_LUONGKHOAN_THANG WHERE ISNULL(IsDeleted, 0) = 0 AND LoaiNhanVienId IN (3, 8)))) x(v));
    /* (0) [02/12] TỰ BỔ SUNG LỊCH SỬ MỨC KHOÁN CTV vào Quá trình thâm niên từ lương khoán ĐÃ LƯU (các tháng ≤ kỳ):
           mức tháng = MucTienCongKhoan (0 → TongThucLanh); chỉ coi là MỨC KHOÁN khi tròn trăm đồng hoặc lặp ≥ 2 tháng
           (số lẻ như 5.863.636 là đã chia theo ngày công → giữ mức trước); nhảy > 2 lần mức trước = khoán theo việc → bỏ qua.
           Mỗi lần đổi mức → một mốc từ ngày 1 của tháng; mốc trùng ngày dòng quá trình đã có → sửa dòng đó; trùng giá trị đang hiệu lực → bỏ. */
    CREATE TABLE #V (NhanSuId UNIQUEIDENTIFIER, Ky INT, V DECIMAL(18,2), LaMuc BIT);
    INSERT #V (NhanSuId, Ky, V, LaMuc)
    SELECT k.NhanSuId, k.Nam * 12 + k.Thang - 1, x.V, 0
    FROM dbo.HR_LUONGKHOAN_THANG k
    CROSS APPLY (SELECT V = CASE WHEN ISNULL(k.MucTienCongKhoan, 0) > 0 THEN k.MucTienCongKhoan ELSE k.TongThucLanh END) x
    CROSS APPLY (SELECT TOP 1 z.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(k.NhanSuId, EOMONTH(DATEFROMPARTS(k.Nam, k.Thang, 1))) z) lt
    WHERE ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 100 + k.Thang <= @Ky AND ISNULL(x.V, 0) > 0 AND lt.LoaiNhanVienId IN (3, 8)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = k.NhanSuId);
    UPDATE v SET LaMuc = 1 FROM #V v WHERE v.V % 100 = 0 OR (SELECT COUNT(*) FROM #V w WHERE w.NhanSuId = v.NhanSuId AND w.V = v.V) >= 2;
    CREATE TABLE #LS (NhanSuId UNIQUEIDENTIFIER, TuNgay DATE, Muc DECIMAL(18,2), MucCu DECIMAL(18,2) NULL, TsId UNIQUEIDENTIFIER NULL, ThaoTac VARCHAR(10), Thang VARCHAR(7));
    DECLARE @n UNIQUEIDENTIFIER, @kv INT, @v DECIMAL(18,2), @nTruoc UNIQUEIDENTIFIER = NULL, @cur DECIMAL(18,2) = NULL;
    DECLARE cV CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, Ky, V FROM #V WHERE LaMuc = 1 ORDER BY NhanSuId, Ky;
    OPEN cV; FETCH NEXT FROM cV INTO @n, @kv, @v;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @nTruoc IS NULL OR @n <> @nTruoc SELECT @nTruoc = @n, @cur = NULL;
        IF @cur IS NULL OR (@v <> @cur AND @v <= 2 * @cur)
        BEGIN
            -- mốc đầu tiên: người vào làm trong 2 tháng trước tháng khoán đầu (tháng vào chưa có / chỉ có khoán lẻ ngày công) → tính từ ngày vào
            INSERT #LS (NhanSuId, TuNgay, Muc, ThaoTac, Thang)
            VALUES (@n, CASE WHEN @cur IS NULL THEN ISNULL((SELECT TOP 1 d.TuNgay FROM dbo.HR_NHANSU_DOTLAMVIEC d WHERE d.NhanSuId = @n AND d.IsDeleted = 0
                                                              AND d.TuNgay < DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1) AND d.TuNgay >= DATEADD(MONTH, -2, DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1))
                                                              AND (d.DenNgay IS NULL OR d.DenNgay >= DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1))
                                                              -- giữa ngày vào và tháng khoán đầu không có tháng khoán nào khác ngoài khoán lẻ ngày công
                                                              AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG z WHERE z.NhanSuId = @n AND ISNULL(z.IsDeleted, 0) = 0
                                                                                AND z.Nam * 12 + z.Thang - 1 < @kv AND z.Nam * 12 + z.Thang - 1 >= YEAR(d.TuNgay) * 12 + MONTH(d.TuNgay) - 1
                                                                                AND NOT EXISTS (SELECT 1 FROM #V w WHERE w.NhanSuId = @n AND w.Ky = z.Nam * 12 + z.Thang - 1 AND w.LaMuc = 0))
                                                              ORDER BY d.TuNgay DESC), DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1))
                             ELSE DATEFROMPARTS(@kv / 12, @kv % 12 + 1, 1) END,
                    @v, '', CAST(@kv % 12 + 1 AS VARCHAR(2)) + '/' + CAST(@kv / 12 AS VARCHAR(4)));
            SET @cur = @v;
        END
        FETCH NEXT FROM cV INTO @n, @kv, @v;
    END
    CLOSE cV; DEALLOCATE cV;
    UPDATE l SET l.TsId = t.Id, l.MucCu = t.LuongCB, l.ThaoTac = 'SUA'
    FROM #LS l CROSS APPLY (SELECT TOP 1 t.Id, t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = l.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay = l.TuNgay AND t.LuongCB IS NOT NULL ORDER BY t.NgayTao DESC) t;
    UPDATE l SET l.MucCu = (SELECT TOP 1 t.LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = l.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay < l.TuNgay ORDER BY t.TuNgay DESC),
                 l.ThaoTac = 'THEM'
    FROM #LS l WHERE l.ThaoTac = '';
    DELETE #LS WHERE ISNULL(MucCu, -1) = Muc;   -- đã đúng
    CREATE TABLE #P (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(300), Loai INT, LaKhoan BIT, TuNgay DATE,
                     TsLuongCB DECIMAL(18,2) NULL, BlGanNhat DECIMAL(18,2) NULL, KhoanGanNhat DECIMAL(18,2) NULL, MucHoSo DECIMAL(18,2) NULL,
                     MucMoi DECIMAL(18,2) NULL, NguonMoi NVARCHAR(200) NULL);
    INSERT #P (NhanSuId, HoTen, Loai, LaKhoan, TuNgay, TsLuongCB, BlGanNhat, KhoanGanNhat, MucHoSo)
    SELECT n.Id, n.HoTen, lt.LoaiNhanVienId, CASE WHEN lt.LoaiNhanVienId IN (3, 8) THEN 1 ELSE 0 END,
           CASE WHEN lk.TuNgay > @Dau THEN lk.TuNgay ELSE @Dau END,
           (SELECT TOP 1 q.LuongCB FROM (SELECT t.LuongCB, t.TuNgay, UuTien = 1 FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.LuongCB IS NOT NULL AND t.TuNgay <= @Cuoi
                                            UNION ALL SELECT l.Muc, l.TuNgay, 0 FROM #LS l WHERE l.NhanSuId = n.Id AND l.TuNgay <= @Cuoi) q ORDER BY q.TuNgay DESC, q.UuTien),
           (SELECT TOP 1 b.LuongTinhLuong FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.LuongTinhLuong, 0) > 0 AND b.Nam * 100 + b.Thang < @Ky ORDER BY b.Nam DESC, b.Thang DESC),
           (SELECT TOP 1 k.MucTienCongKhoan FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND ISNULL(k.MucTienCongKhoan, 0) > 0 AND k.Nam * 100 + k.Thang < @Ky
                AND dbo.fn_HR_LUONG_KhoaChiTra(k.Nam, k.Thang) = 1   -- [02/12] chỉ tháng ĐÃ CHI (tháng chưa chốt có thể là số tạm / sai → không kéo vào Quá trình)
            ORDER BY k.Nam DESC, k.Thang DESC),
           CASE WHEN n.MucLuong >= 500000 THEN n.MucLuong END   -- hồ sơ < 500.000 coi như chưa nhập (số thử)
    FROM dbo.THONGTINNHANSU n
    CROSS APPLY (SELECT TOP 1 x.LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Cuoi) x) lt
    CROSS APPLY (SELECT TOP 1 x.TuNgay FROM dbo.fn_HR_NhanSu_LamTrongKy(n.Id, @Dau, @Cuoi) x WHERE x.CoLam = 1) lk
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND lt.LoaiNhanVienId IN (1, 2, 3, 4, 8)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_LINHHOAT lh WHERE lh.NhanSuId = n.Id)
      -- chỉ người thuộc sổ lương (2 sheet Lương chính thức + Lương CTV): có bảng lương / lương khoán trong 3 tháng tính tới kỳ (tháng tương lai: tới tháng cuối đã có số liệu)
      AND (EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.NhanSuId = n.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.Nam * 12 + b.Thang BETWEEN @Moc - 3 AND @Nam * 12 + @Thang)
        OR EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = n.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Nam * 12 + k.Thang BETWEEN @Moc - 3 AND @Nam * 12 + @Thang));
    -- (1) chưa có trong Quá trình thâm niên → giá trị mới theo thứ tự nguồn
    --    (đúng loại trước: khoán → mức khoán, nhân viên → Lương CB bảng lương; chưa có thì loại kia — đổi loại giữa chừng; cuối cùng hồ sơ)
    UPDATE #P SET MucMoi = CASE WHEN LaKhoan = 1 THEN COALESCE(KhoanGanNhat, BlGanNhat, MucHoSo) ELSE COALESCE(BlGanNhat, KhoanGanNhat, MucHoSo) END,
                  NguonMoi = CASE WHEN LaKhoan = 1 AND KhoanGanNhat IS NOT NULL OR LaKhoan = 0 AND BlGanNhat IS NULL AND KhoanGanNhat IS NOT NULL THEN N'mức khoán tháng gần nhất'
                                  WHEN BlGanNhat IS NOT NULL THEN N'Lương CB bảng lương tháng gần nhất'
                                  WHEN MucHoSo IS NOT NULL THEN N'ThongTinNhanSu.MucLuong' END
    WHERE TsLuongCB IS NULL;
    -- (2)(3) lương khoán tháng
    CREATE TABLE #K (NhanSuId UNIQUEIDENTIFIER, KhoanId UNIQUEIDENTIFIER NULL, MucCu DECIMAL(18,2) NULL, ThanhTienCu DECIMAL(18,2) NULL, TongCu DECIMAL(18,2) NULL, MucQT DECIMAL(18,2), ThaoTac VARCHAR(10));
    INSERT #K (NhanSuId, KhoanId, MucCu, ThanhTienCu, TongCu, MucQT, ThaoTac)
    SELECT p.NhanSuId, k.Id, k.MucTienCongKhoan, k.ThanhTien, k.TongThucLanh, COALESCE(p.TsLuongCB, p.MucMoi),
           CASE WHEN k.Id IS NULL THEN 'THEM' ELSE 'SUA' END
    FROM #P p
    OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_LUONGKHOAN_THANG k WHERE k.NhanSuId = p.NhanSuId AND k.Nam = @Nam AND k.Thang = @Thang AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao DESC) k
    WHERE p.LaKhoan = 1 AND COALESCE(p.TsLuongCB, p.MucMoi) > 0
      AND (k.Id IS NULL AND @Cuoi < CAST(GETDATE() AS DATE) OR k.Id IS NOT NULL AND ABS(ISNULL(k.MucTienCongKhoan, 0) - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1);
    IF @Ghi = 1
    BEGIN
        BEGIN TRAN;
        -- (0) lịch sử mức khoán
        DECLARE @LT TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, TuNgay DATE);
        INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
        OUTPUT inserted.Id, inserted.NhanSuId, inserted.TuNgay INTO @LT
        SELECT NEWID(), l.NhanSuId, l.TuNgay, l.Muc, NULL, NULL, N'Tự bổ sung lịch sử mức khoán từ lương khoán tháng ' + l.Thang + N' (đồng bộ 02/12)', N'dongbo-qt-lichsu', GETDATE(), @Nguoi, 0
        FROM #LS l WHERE l.ThaoTac = 'THEM';
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, t.NhanSuId, 'HR_LUONG_THAMSO_NHANSU', t.Id, 'THEM', 'LuongCB', l.MucCu, l.Muc, N'lịch sử mức khoán tháng ' + l.Thang, @Nguoi
        FROM @LT t JOIN #LS l ON l.NhanSuId = t.NhanSuId AND l.TuNgay = t.TuNgay AND l.ThaoTac = 'THEM';
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, l.NhanSuId, 'HR_LUONG_THAMSO_NHANSU', l.TsId, 'SUA', 'LuongCB', l.MucCu, l.Muc, N'lịch sử mức khoán tháng ' + l.Thang, @Nguoi FROM #LS l WHERE l.ThaoTac = 'SUA';
        UPDATE t SET t.LuongCB = l.Muc, t.NgaySua = GETDATE(), t.NguoiSua = @Nguoi FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN #LS l ON l.TsId = t.Id WHERE l.ThaoTac = 'SUA';
        -- (1) Quá trình thâm niên
        DECLARE @TS TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
        INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
        OUTPUT inserted.Id, inserted.NhanSuId INTO @TS
        SELECT NEWID(), p.NhanSuId, p.TuNgay, p.MucMoi, NULL, NULL, LEFT(N'Tự phát sinh 01/12 (đồng bộ Quá trình thâm niên) từ ' + p.NguonMoi, 500), N'dongbo-qt', GETDATE(), @Nguoi, 0
        FROM #P p WHERE p.TsLuongCB IS NULL AND p.MucMoi > 0;
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, t.NhanSuId, 'HR_LUONG_THAMSO_NHANSU', t.Id, 'THEM', 'LuongCB', NULL, p.MucMoi, p.NguonMoi, @Nguoi FROM @TS t JOIN #P p ON p.NhanSuId = t.NhanSuId;
        -- (2)(3) lương khoán (chỉ tháng chưa chi trả)
        IF @Khoa = 0
        BEGIN
            DECLARE @KM TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER);
            INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao, LoaiNhanVienId)
            OUTPUT inserted.Id, inserted.NhanSuId INTO @KM
            SELECT NEWID(), k.NhanSuId, @Nam, @Thang, k.MucQT, k.MucQT, 0, k.MucQT, N'Tự phát sinh từ Quá trình thâm niên (01/12)', 0, 1, GETDATE(), @Nguoi, p.Loai
            FROM #K k JOIN #P p ON p.NhanSuId = k.NhanSuId WHERE k.ThaoTac = 'THEM';
            INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
            SELECT @Lan, @Nam, @Thang, m.NhanSuId, 'HR_LUONGKHOAN_THANG', m.Id, 'THEM', 'MucTienCongKhoan', NULL, k.MucQT, N'Quá trình thâm niên', @Nguoi FROM @KM m JOIN #K k ON k.NhanSuId = m.NhanSuId AND k.ThaoTac = 'THEM';
            INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
            SELECT @Lan, @Nam, @Thang, k.NhanSuId, 'HR_LUONGKHOAN_THANG', k.KhoanId, 'SUA', v.Truong, v.Cu, v.Moi, N'Quá trình thâm niên', @Nguoi
            FROM #K k CROSS APPLY (VALUES ('MucTienCongKhoan', k.MucCu, k.MucQT),
                                          ('ThanhTien', k.ThanhTienCu, CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END),
                                          ('TongThucLanh', k.TongCu, k.TongCu + CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END - ISNULL(k.ThanhTienCu, 0))) v (Truong, Cu, Moi)
            WHERE k.ThaoTac = 'SUA' AND @SuaKhoan = 1;
            UPDATE l SET l.MucTienCongKhoan = k.MucQT,
                         l.ThanhTien = CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END,
                         l.TongThucLanh = ISNULL(k.TongCu, 0) + CASE WHEN ISNULL(k.MucCu, 0) > 0 THEN ROUND(k.ThanhTienCu * k.MucQT / k.MucCu, 0) ELSE k.MucQT END - ISNULL(k.ThanhTienCu, 0),
                         l.NgaySua = GETDATE(), l.NguoiSua = @Nguoi
            FROM dbo.HR_LUONGKHOAN_THANG l JOIN #K k ON k.KhoanId = l.Id WHERE k.ThaoTac = 'SUA' AND @SuaKhoan = 1 AND ISNULL(l.IsKhoaDuLieu, 0) = 0;
        END
        -- ThongTinNhanSu.MucLuong trống → điền theo Quá trình thâm niên (không ghi đè)
        INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
        SELECT @Lan, @Nam, @Thang, p.NhanSuId, 'THONGTINNHANSU', p.NhanSuId, 'SUA', 'MucLuong', p.MucHoSo, COALESCE(p.TsLuongCB, p.MucMoi), N'Quá trình thâm niên', @Nguoi
        FROM #P p WHERE @Khoa = 0 AND p.MucHoSo IS NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0;
        UPDATE n SET n.MucLuong = COALESCE(p.TsLuongCB, p.MucMoi) FROM dbo.THONGTINNHANSU n JOIN #P p ON p.NhanSuId = n.Id WHERE @Khoa = 0 AND p.MucHoSo IS NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0;
        -- [02/12] kỳ HIỆN HÀNH (chứa hôm nay): hồ sơ là giá trị hiện tại → đưa về mức Quá trình thâm niên (lưu vết, phục hồi được)
        IF @HienHanh = 1
        BEGIN
            INSERT dbo.HR_LUONG_DONGBO_LS (LanId, Nam, Thang, NhanSuId, Bang, RefId, ThaoTac, Truong, GiaTriCu, GiaTriMoi, Nguon, Nguoi)
            SELECT @Lan, @Nam, @Thang, p.NhanSuId, 'THONGTINNHANSU', p.NhanSuId, 'SUA', 'MucLuong', p.MucHoSo, COALESCE(p.TsLuongCB, p.MucMoi), N'Quá trình thâm niên (kỳ hiện hành)', @Nguoi
            FROM #P p WHERE p.MucHoSo IS NOT NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 AND ABS(p.MucHoSo - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1;
            UPDATE n SET n.MucLuong = COALESCE(p.TsLuongCB, p.MucMoi) FROM dbo.THONGTINNHANSU n JOIN #P p ON p.NhanSuId = n.Id
            WHERE p.MucHoSo IS NOT NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 AND ABS(p.MucHoSo - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1;
        END
        COMMIT;
    END
    SELECT (SELECT Nam = @Nam, Thang = @Thang, Ghi = @Ghi, DaChiTra = @Khoa, LanId = CASE WHEN @Ghi = 1 THEN @Lan END,
        LichSuKhoan = JSON_QUERY(ISNULL((SELECT n.HoTen, l.Thang, TuNgay = CONVERT(VARCHAR(10), l.TuNgay, 23), l.MucCu, MucMoi = l.Muc, l.ThaoTac FROM #LS l JOIN dbo.THONGTINNHANSU n ON n.Id = l.NhanSuId ORDER BY n.HoTen, l.TuNgay FOR JSON PATH), '[]')),
        QuaTrinhThem = JSON_QUERY(ISNULL((SELECT p.HoTen, p.NhanSuId, p.Loai, TuNgay = CONVERT(VARCHAR(10), p.TuNgay, 23), p.MucMoi, p.NguonMoi FROM #P p WHERE p.TsLuongCB IS NULL ORDER BY p.HoTen FOR JSON PATH), '[]')),
        KhoanThem = JSON_QUERY(ISNULL((SELECT p.HoTen, k.MucQT FROM #K k JOIN #P p ON p.NhanSuId = k.NhanSuId WHERE k.ThaoTac = 'THEM' ORDER BY p.HoTen FOR JSON PATH), '[]')),
        KhoanLech = JSON_QUERY(ISNULL((SELECT p.HoTen, k.MucCu, k.MucQT, k.ThanhTienCu FROM #K k JOIN #P p ON p.NhanSuId = k.NhanSuId WHERE k.ThaoTac = 'SUA' ORDER BY p.HoTen FOR JSON PATH), '[]')),
        HoSoLech = JSON_QUERY(ISNULL((SELECT p.HoTen, p.MucHoSo, MucQT = COALESCE(p.TsLuongCB, p.MucMoi) FROM #P p
                                     WHERE @HienHanh = 1 AND p.MucHoSo IS NOT NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 AND ABS(p.MucHoSo - COALESCE(p.TsLuongCB, p.MucMoi)) >= 1 ORDER BY p.HoTen FOR JSON PATH), '[]')),
        HoSoDien = JSON_QUERY(ISNULL((SELECT p.HoTen, MucQT = COALESCE(p.TsLuongCB, p.MucMoi) FROM #P p WHERE @Khoa = 0 AND p.MucHoSo IS NULL AND COALESCE(p.TsLuongCB, p.MucMoi) > 0 ORDER BY p.HoTen FOR JSON PATH), '[]')),
        LanTruoc = JSON_QUERY(ISNULL((SELECT TOP 10 l.LanId, Nguoi = MAX(l.Nguoi), Ngay = CONVERT(VARCHAR(16), MAX(l.Ngay), 120), SoDong = COUNT(*), DaPhucHoi = CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT)
                                     FROM dbo.HR_LUONG_DONGBO_LS l WHERE l.Nam = @Nam AND l.Thang = @Thang GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), '[]')),
        ThieuNguon = JSON_QUERY(ISNULL((SELECT p.HoTen, p.Loai FROM #P p WHERE p.TsLuongCB IS NULL AND ISNULL(p.MucMoi, 0) = 0 ORDER BY p.HoTen FOR JSON PATH), '[]'))
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

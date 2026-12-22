/* =====================================================================================================================
   16/12/2026 — «CHẤM THAY BẰNG QR»: giao (hoặc bỏ) cho một người lao động của dự án chấm công + cập nhật sản lượng thay người
   quản lý bằng MÃ QR CÁ NHÂN, KHÔNG cần tài khoản. Chủ dự án đã chốt 16/12/2026:
     · người có tổ chỉ chấm cho tổ mình (theo tổ hiện tại), lúc giao chưa có tổ → cả dự án;
     · số liệu GHI LUÔN vào bảng công, quản lý xem / sửa / ✓ ✗ sau; không đè ô quản lý đã nhập;
     · không hạn, có ô đặt ngày hết hạn; mọi lượt (cả lượt bị từ chối vì tháng đã chốt / đã chi) tự ghi lịch sử;
     · giao được cả người thiếu SĐT / CCCD, nhập bổ sung ngay; người chấm thay cũng điền được SĐT / CCCD còn thiếu của người trong phạm vi.
   Dùng lại: thẻ QR cá nhân + điện thoại đã xác nhận (CL_CHAMNHANH_THE), sp_CL_CHAMNHANH_Ghi (vào / ra), CL_CHAMNHANH_DIEMDANH,
   CL_CHAMNHANH_NGAY + TUKHAI + sp_CL_CHAMNHANH_GhiTuKhai / HoanTuKhai (ghi bảng công, lịch sử ô CL_CHAMCONG_O_LS), CL_CHAMNHANH_LOG
   (CachCham = 'THAY'), sp_CL_NS_LienHe, fn_CL_CHAMNHANH_Quyen. KHÔNG sửa sp_CL_CHAMNHANH.
   Mới: bảng CL_CHAMTHAY (+ lọc đơn vị), fn_CL_CHAMTHAY_Ds / _Nguoi / _Khoa, sp_CL_CHAMTHAY, chức năng SYS_MENU
   «Chấm công · Giao chấm thay bằng QR» (admin bật / tắt ở /VaiTro), sp_CL_NHANLUC thêm cột / lọc / đếm «chấm thay»
   (vá trên định nghĩa đang chạy, md5 trước vá 8839a0ac050d07e52509738fc7026068, sao lưu _saoluu_sp_CL_NHANLUC_truoc_16-12.sql).
   Đã chạy: DEV ✓ 16/12/2026 · PROD ✓ 16/12/2026 (md5 6/6 khớp). Idempotent. Phục hồi: cuối tệp.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.CL_CHAMTHAY') IS NULL
BEGIN
    CREATE TABLE dbo.CL_CHAMTHAY (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_CHAMTHAY PRIMARY KEY DEFAULT NEWID(),
        DuAnId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL,
        ToanDuAn BIT NOT NULL DEFAULT 0,               -- 1 = cả dự án (lúc giao chưa có tổ); 0 = tổ hiện tại của người được giao
        ToId UNIQUEIDENTIFIER NULL,                    -- tổ lúc giao (để xem lại lịch sử)
        NguoiGiao NVARCHAR(100) NOT NULL, NgayGiao DATETIME NOT NULL DEFAULT GETDATE(),
        HetHan DATE NULL, TrangThai TINYINT NOT NULL DEFAULT 1,   -- 1 đang giao · 0 đã bỏ
        NguoiBo NVARCHAR(100) NULL, NgayBo DATETIME NULL, LyDoBo NVARCHAR(300) NULL,
        LanId UNIQUEIDENTIFIER NOT NULL);
    CREATE UNIQUE INDEX UX_CL_CHAMTHAY_Dang ON dbo.CL_CHAMTHAY (NhanSuId, DuAnId) WHERE TrangThai = 1;
    CREATE INDEX IX_CL_CHAMTHAY_DuAn ON dbo.CL_CHAMTHAY (DuAnId, TrangThai) INCLUDE (NhanSuId, NgayGiao);
END
GO
IF NOT EXISTS (SELECT 1 FROM sys.security_predicates WHERE target_object_id = OBJECT_ID('dbo.CL_CHAMTHAY'))
   AND EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_DuAn_BoSung')
    ALTER SECURITY POLICY dbo.pol_DaDonVi_DuAn_BoSung ADD FILTER PREDICATE dbo.fn_RLS_DuAnCon_DangChon(DuAnId) ON dbo.CL_CHAMTHAY;
GO
/* người chấm được trong phạm vi (dự án / tổ) tại ngày: đúng nhân lực đang làm (trừ người đã «Nghỉ»), có ở màn Nhân lực dự án, trừ nhân viên công ty */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMTHAY_Nguoi (@DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @ToId UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN (
    SELECT n.NhanSuId, n.Id AS NclId, tn.ToId
    FROM (SELECT x.Id, x.NhanSuId, ROW_NUMBER() OVER (PARTITION BY x.NhanSuId ORDER BY x.NgayTao DESC) rn
          FROM dbo.NHANSUCHINHLY x WHERE x.DuAnId = @DuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND x.NhanSuId IS NOT NULL) n
    JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
    OUTER APPLY (SELECT TOP 1 g.ToId FROM dbo.CL_DUAN_TO_NGUOI g JOIN dbo.CL_DUAN_TO o ON o.Id = g.ToId AND o.IsDeleted = 0 AND o.DuAnId = @DuAnId WHERE g.NhanSuChinhLyId = n.Id) tn
    WHERE n.rn = 1 AND (@ToId IS NULL OR tn.ToId = @ToId)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_NGHI k WHERE k.DuAnId = @DuAnId AND k.NhanSuId = n.NhanSuId AND k.IsDeleted = 0
                        AND k.TuNgay <= @Ngay AND (k.MoTuNgay IS NULL OR k.MoTuNgay > @Ngay))
);
GO
/* các lượt ĐANG GIAO + còn hiệu lực không (LyDoNgung NULL = dùng được). Kiểm mỗi lần dùng: hết hạn · người được giao nghỉ / rời dự án / ra khỏi tổ ·
   người giao mất quyền chấm công dự án hoặc mất chức năng giao. */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMTHAY_Ds (@DuAnId UNIQUEIDENTIFIER, @NhanSuId UNIQUEIDENTIFIER)
RETURNS @r TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, ToanDuAn BIT, ToId UNIQUEIDENTIFIER NULL, TenTo NVARCHAR(200) NULL,
                  NguoiGiao NVARCHAR(100), TenGiao NVARCHAR(300), NgayGiao DATETIME, HetHan DATE NULL, LyDoNgung NVARCHAR(200) NULL)
AS
BEGIN
    DECLARE @n DATE = CAST(GETDATE() AS DATE);
    INSERT @r (Id, DuAnId, NhanSuId, ToanDuAn, ToId, TenTo, NguoiGiao, TenGiao, NgayGiao, HetHan, LyDoNgung)
    SELECT c.Id, c.DuAnId, c.NhanSuId, c.ToanDuAn, CASE WHEN c.ToanDuAn = 0 THEN p.ToId END, CASE WHEN c.ToanDuAn = 0 THEN o.TenTo END,
           c.NguoiGiao, ISNULL((SELECT TOP 1 t.HoTen FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.UserName = c.NguoiGiao), c.NguoiGiao), c.NgayGiao, c.HetHan,
           CASE WHEN c.HetHan < @n THEN N'Đã hết hạn ' + CONVERT(VARCHAR(10), c.HetHan, 103)
                WHEN p.NhanSuId IS NULL THEN N'Người này đã nghỉ hoặc không còn trong dự án'
                WHEN c.ToanDuAn = 0 AND p.ToId IS NULL THEN N'Không còn thuộc tổ nào' END
    FROM dbo.CL_CHAMTHAY c
    OUTER APPLY (SELECT TOP 1 z.NhanSuId, z.ToId FROM dbo.fn_CL_CHAMTHAY_Nguoi(c.DuAnId, @n, NULL) z WHERE z.NhanSuId = c.NhanSuId) p
    LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = p.ToId
    WHERE c.TrangThai = 1 AND (@DuAnId IS NULL OR c.DuAnId = @DuAnId) AND (@NhanSuId IS NULL OR c.NhanSuId = @NhanSuId);
    -- quyền người giao: tính một lần cho mỗi người giao × dự án
    DECLARE @g TABLE (DuAnId UNIQUEIDENTIFIER, NguoiGiao NVARCHAR(100), Dat BIT);
    INSERT @g SELECT x.DuAnId, x.NguoiGiao, CASE WHEN dbo.fn_CL_CHAMNHANH_Quyen(x.NguoiGiao, x.DuAnId) & 2 = 2 AND dbo.fn_HT_CoChucNang(x.NguoiGiao, 'chamcongchinhly_chamthaycontroller') = 1 THEN 1 ELSE 0 END
              FROM (SELECT DISTINCT DuAnId, NguoiGiao FROM @r WHERE LyDoNgung IS NULL) x;
    UPDATE r SET LyDoNgung = N'Người giao không còn quyền chấm công dự án này' FROM @r r JOIN @g g ON g.DuAnId = r.DuAnId AND g.NguoiGiao = r.NguoiGiao WHERE g.Dat = 0 AND r.LyDoNgung IS NULL;
    RETURN;
END
GO
/* lý do KHÔNG ghi được ngày này (NULL = ghi được): sổ đã chốt / tháng duyệt cuối / bảng lương đã chốt / người này đã được chi tới ngày đó */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMTHAY_Khoa (@DuAnId UNIQUEIDENTIFIER, @NhanSuId UNIQUEIDENTIFIER, @Ngay DATE)
RETURNS NVARCHAR(200)
AS
BEGIN
    DECLARE @t DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @m NVARCHAR(10) = RIGHT(CONVERT(VARCHAR(10), @Ngay, 103), 7);
    IF dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 RETURN N'Sổ chấm công tháng ' + @m + N' đã chốt';
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @t AND TrangThai = 1) RETURN N'Tháng ' + @m + N' đã duyệt cuối';
    IF EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY WHERE DuAnId = @DuAnId AND Thang >= @t AND Thang < DATEADD(MONTH, 1, @t)) RETURN N'Bảng lương tháng ' + @m + N' đã chốt';
    IF @NhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA WHERE DuAnId = @DuAnId AND NhanSuId = @NhanSuId AND Nam = YEAR(@Ngay) AND Thang = MONTH(@Ngay)
                                           AND ISNULL(IsDeleted, 0) = 0 AND (NgayChi IS NULL OR CAST(NgayChi AS DATE) >= @Ngay)) RETURN N'Tháng ' + @m + N' đã chi tiền cho người này';
    RETURN NULL;
END
GO
/* ô công do tự khai / lượt tự quét / hệ thống điền (1) hay do quản lý nhập (0) */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMTHAY_MayGhi (@NguoiSua NVARCHAR(256)) RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN @NguoiSua LIKE N'tukhai:%' OR @NguoiSua LIKE N'ns:%' OR @NguoiSua IN (N'he-thong', N'chamnhanh', N'qr', N'diem') THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMTHAY
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL, @iIP VARCHAR(64) = NULL, @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    /* Quản lý (đăng nhập): cthay-giao | cthay-bo | cthay-ct | cthay-ls.  Công khai (QR cá nhân + điện thoại đã xác nhận): cthay-qr-xem | -xacminh | -vaora | -dd | -khai | -bosung. */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END, @HomNay DATE = CAST(GETDATE() AS DATE), @Gio DATETIME = GETDATE();
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId')), @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @ma VARCHAR(60) = 'chamcongchinhly_chamthaycontroller', @Msg NVARCHAR(400);

    IF @iLenh NOT LIKE 'cthay-qr-%'
    BEGIN
        IF @u IS NULL THROW 52301, N'Vui lòng đăng nhập.', 1;
        IF @DuAnId IS NULL THROW 52302, N'Chọn dự án.', 1;
        IF dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 2 = 0 THROW 52303, N'Bạn chưa được phân công chấm công dự án này.', 1;
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;

        IF @iLenh IN ('cthay-giao', 'cthay-bo') AND dbo.fn_HT_CoChucNang(@u, @ma) = 0 THROW 52304, N'Bạn chưa được cấp chức năng «Giao chấm thay bằng QR». Liên hệ quản trị.', 1;

        IF @iLenh = 'cthay-giao'
        BEGIN
            DECLARE @HetHan DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')), @Lan UNIQUEIDENTIFIER = NEWID(), @So INT, @Bo INT;
            IF NULLIF(JSON_VALUE(@j, '$.HetHan'), N'') IS NOT NULL AND (@HetHan IS NULL OR @HetHan < @HomNay) THROW 52305, N'Ngày hết hạn phải từ hôm nay trở đi.', 1;
            IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52306, N'Chưa chọn người.', 1;
            SET @Bo = (SELECT COUNT(*) FROM @ds d WHERE d.NhanSuId NOT IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMTHAY_Nguoi(@DuAnId, @HomNay, NULL)));
            DELETE d FROM @ds d WHERE d.NhanSuId NOT IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMTHAY_Nguoi(@DuAnId, @HomNay, NULL));
            IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52307, N'Người được chọn đã nghỉ hoặc không thuộc nhân lực dự án.', 1;
            BEGIN TRAN;
            -- giao lại mà không đặt hạn (hàng loạt): giữ hạn đang có; chỉ nút «Lưu hạn» (DatHan = 1) mới đổi / bỏ hạn
            DECLARE @HanCu TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HetHan DATE);
            IF @HetHan IS NULL AND ISNULL(JSON_VALUE(@j, '$.DatHan'), '') NOT IN ('1', 'true')
                INSERT @HanCu SELECT c.NhanSuId, MAX(c.HetHan) FROM dbo.CL_CHAMTHAY c WITH (UPDLOCK, HOLDLOCK) JOIN @ds d ON d.NhanSuId = c.NhanSuId WHERE c.DuAnId = @DuAnId AND c.TrangThai = 1 AND c.HetHan >= @HomNay GROUP BY c.NhanSuId;
            UPDATE c SET TrangThai = 0, NguoiBo = @u, NgayBo = @Gio, LyDoBo = N'Giao lại' FROM dbo.CL_CHAMTHAY c WITH (UPDLOCK, HOLDLOCK) JOIN @ds d ON d.NhanSuId = c.NhanSuId WHERE c.DuAnId = @DuAnId AND c.TrangThai = 1;
            INSERT dbo.CL_CHAMTHAY (DuAnId, NhanSuId, ToanDuAn, ToId, NguoiGiao, HetHan, LanId)
            SELECT @DuAnId, d.NhanSuId, CASE WHEN p.ToId IS NULL THEN 1 ELSE 0 END, p.ToId, @u, ISNULL(@HetHan, h.HetHan), @Lan FROM @ds d JOIN dbo.fn_CL_CHAMTHAY_Nguoi(@DuAnId, @HomNay, NULL) p ON p.NhanSuId = d.NhanSuId LEFT JOIN @HanCu h ON h.NhanSuId = d.NhanSuId;
            SET @So = @@ROWCOUNT;
            -- mã QR cá nhân: có thẻ còn hạn thì dùng lại, thẻ quá hạn thì cấp lại, chưa có thì cấp
            UPDATE x SET TrangThai = 0, NgayThuHoi = @Gio, NguoiThuHoi = @u, LyDoThuHoi = N'Cấp lại (thẻ đã quá hạn)' FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1 AND x.HetHan < @HomNay;
            INSERT dbo.CL_CHAMNHANH_THE (Loai, NhanSuId, DuAnId, Token, NguoiCap) SELECT 'CANHAN', d.NhanSuId, @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u
            FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = d.NhanSuId AND x.Loai = 'CANHAN' AND x.TrangThai = 1);
            COMMIT;
        END

        IF @iLenh = 'cthay-bo'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM @ds) THROW 52306, N'Chưa chọn người.', 1;
            UPDATE c SET TrangThai = 0, NguoiBo = @u, NgayBo = @Gio, LyDoBo = LEFT(JSON_VALUE(@j, '$.LyDo'), 300) FROM dbo.CL_CHAMTHAY c JOIN @ds d ON d.NhanSuId = c.NhanSuId WHERE c.DuAnId = @DuAnId AND c.TrangThai = 1;
            SELECT (SELECT @@ROWCOUNT AS So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh IN ('cthay-giao', 'cthay-ct')
        BEGIN
            SELECT (SELECT ISNULL(@So, 0) AS So, ISNULL(@Bo, 0) AS BoQua, dbo.fn_HT_CoChucNang(@u, @ma) AS CoQuyen, da.TenDuAn, da.MaDuAn,
                           JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS Ma, p.ThieuCC, p.ThieuSD, c.ToanDuAn, c.TenTo, c.TenGiao,
                                                     CONVERT(VARCHAR(16), c.NgayGiao, 120) AS NgayGiao, CONVERT(VARCHAR(10), c.HetHan, 23) AS HetHan, c.LyDoNgung,
                                                     CASE WHEN c.Id IS NOT NULL THEN (SELECT TOP 1 x.Token FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.Loai = 'CANHAN' AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) END AS Token
                                              FROM @ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
                                              JOIN dbo.fn_CL_CHAMTHAY_Nguoi(@DuAnId, @HomNay, NULL) z ON z.NhanSuId = d.NhanSuId
                                              CROSS APPLY (SELECT CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD')) IN (9, 12) THEN 0 ELSE 1 END AS ThieuCC, CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END AS ThieuSD) p
                                              LEFT JOIN dbo.fn_CL_CHAMTHAY_Ds(@DuAnId, NULL) c ON c.NhanSuId = d.NhanSuId
                                              ORDER BY t.HoTen FOR JSON PATH), N'[]')) AS Ds
                    FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'cthay-ls'   -- lịch sử: mọi lượt chấm thay (cả bị từ chối) + lần giao / bỏ; lọc theo người chấm thay, theo ngày
        BEGIN
            DECLARE @lsNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @Tu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Tu')), DATEADD(DAY, -30, @HomNay)),
                    @Den DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Den')), @HomNay);
            SELECT (SELECT JSON_QUERY(ISNULL((SELECT TOP 500 CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian, dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) AS NguoiThay, t.HoTen AS ChoAi,
                                                     CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, l.Loai, l.KetQua, l.LyDo AS NoiDung, l.CanhBao, l.IP, l.ThietBi, l.LAT AS Lat, l.LON AS Lon, l.KhoangCachM, l.ThietBiLech
                                              FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                                              WHERE l.DuAnId = @DuAnId AND l.CachCham = 'THAY' AND l.ThoiGian >= @Tu AND l.ThoiGian < DATEADD(DAY, 1, CAST(@Den AS DATETIME))
                                                AND (@lsNs IS NULL OR l.NguoiCham = N'ns:' + LOWER(CAST(@lsNs AS VARCHAR(36))))
                                              ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Luot,
                           JSON_QUERY(ISNULL((SELECT TOP 200 t.HoTen, c.ToanDuAn, o.TenTo, c.NguoiGiao, CONVERT(VARCHAR(16), c.NgayGiao, 120) AS NgayGiao, CONVERT(VARCHAR(10), c.HetHan, 23) AS HetHan, c.TrangThai,
                                                     c.NguoiBo, CONVERT(VARCHAR(16), c.NgayBo, 120) AS NgayBo, c.LyDoBo
                                              FROM dbo.CL_CHAMTHAY c JOIN dbo.THONGTINNHANSU t ON t.Id = c.NhanSuId LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = c.ToId
                                              WHERE c.DuAnId = @DuAnId AND (@lsNs IS NULL OR c.NhanSuId = @lsNs) ORDER BY c.NgayGiao DESC FOR JSON PATH), N'[]')) AS Giao
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        ;THROW 52319, N'Lệnh không hợp lệ.', 1;
    END

    /* ================= CÔNG KHAI: mã QR cá nhân + điện thoại đã xác nhận ================= */
    DECLARE @Tok VARCHAR(64) = NULLIF(LEFT(JSON_VALUE(@j, '$.Token'), 64), ''), @Tb VARCHAR(64) = NULLIF(LEFT(JSON_VALUE(@j, '$.ThietBi'), 64), ''), @Hash VARCHAR(64) = NULLIF(LEFT(JSON_VALUE(@j, '$.Hash'), 64), '');
    DECLARE @P UNIQUEIDENTIFIER, @PTok UNIQUEIDENTIFIER, @TheId UNIQUEIDENTIFIER, @Lech BIT = 0;
    IF @Tok IS NOT NULL SELECT @PTok = NhanSuId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @Tok AND Loai = 'CANHAN' AND TrangThai = 1 AND ISNULL(HieuLucTu, '19000101') <= @HomNay AND ISNULL(HetHan, '99991231') >= @HomNay;
    IF @Tb IS NOT NULL SELECT @P = NhanSuId, @TheId = Id, @Lech = CASE WHEN @Hash IS NOT NULL AND HardwareHash IS NOT NULL AND HardwareHash <> @Hash THEN 1 ELSE 0 END
                       FROM dbo.CL_CHAMNHANH_THE WHERE Token = @Tb AND Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId IS NOT NULL;
    IF @Tok IS NOT NULL AND (@PTok IS NULL OR @PTok <> ISNULL(@P, '00000000-0000-0000-0000-000000000000')) SELECT @P = NULL, @TheId = NULL, @Lech = 0;   -- máy đang giữ người khác: mã QR của ai thì xác nhận đúng người đó

    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, ToanDuAn BIT, ToId UNIQUEIDENTIFIER NULL, TenTo NVARCHAR(200) NULL, NguoiGiao NVARCHAR(100), TenGiao NVARCHAR(300), HetHan DATE NULL);
    DECLARE @Ai UNIQUEIDENTIFIER = ISNULL(@P, @PTok);
    IF @Ai IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMTHAY WHERE NhanSuId = @Ai AND TrangThai = 1)
        INSERT @Pv SELECT Id, DuAnId, ToanDuAn, ToId, TenTo, NguoiGiao, TenGiao, HetHan FROM dbo.fn_CL_CHAMTHAY_Ds(NULL, @Ai) WHERE LyDoNgung IS NULL;
    IF NOT EXISTS (SELECT 1 FROM @Pv)
    BEGIN
        IF @iLenh = 'cthay-qr-xem' BEGIN SELECT N'{"Co":0}' AS Json; RETURN; END
        ;THROW 52320, N'Bạn không còn được giao chấm thay. Liên hệ người quản lý nếu cần.', 1;
    END

    IF @iLenh = 'cthay-qr-xacminh'
    BEGIN
        IF @PTok IS NULL THROW 52321, N'Mã QR không còn hiệu lực. Xin người quản lý gửi lại mã.', 1;
        IF (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE CachCham IN ('QR', 'DIEM') AND KetQua = 'TUCHOI' AND LyDo LIKE N'Tra cứu:%' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND (IP = @iIP OR NhanSuId = @PTok)) >= 10
            THROW 51301, N'Nhập sai quá nhiều lần. Chờ 10 phút rồi thử lại.', 1;
        DECLARE @Sdt VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @C4 VARCHAR(10) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.CCCD4'), '')));
        DECLARE @hs VARCHAR(20), @hc NVARCHAR(50);
        SELECT @hs = dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai), @hc = dbo.fn_CL_NS_ChuanSo(CCCD, 'CCCD') FROM dbo.THONGTINNHANSU WHERE Id = @PTok;
        IF LEN(ISNULL(@hs, '')) < 9 OR LEN(ISNULL(@hc, '')) < 9 THROW 52322, N'Hồ sơ của bạn còn thiếu SĐT hoặc CCCD. Nhờ người quản lý bổ sung rồi quét lại mã.', 1;
        IF LEN(ISNULL(@Sdt, '')) < 9 OR LEN(@C4) <> 4 THROW 52323, N'Nhập đủ số điện thoại và 4 số cuối CCCD.', 1;
        IF @Sdt <> @hs OR @C4 <> RIGHT(@hc, 4)
        BEGIN
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, IP, ThietBi) SELECT 'QR', 'TUCHOI', N'Tra cứu: xác nhận chấm thay không khớp', @PTok, MIN(CAST(DuAnId AS VARCHAR(36))), @iIP, @iThietBi FROM @Pv;
            THROW 52324, N'Số điện thoại hoặc 4 số cuối CCCD không khớp hồ sơ.', 1;
        END
        DECLARE @TokTB VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @TbMoi UNIQUEIDENTIFIER = NEWID(), @DaTb UNIQUEIDENTIFIER = (SELECT TOP 1 DuAnId FROM @Pv ORDER BY CASE WHEN DuAnId = @DuAnId THEN 0 ELSE 1 END, DuAnId);
        BEGIN TRAN;
        UPDATE dbo.CL_CHAMNHANH_THE WITH (UPDLOCK, HOLDLOCK) SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'kich-hoat-lai', LyDoThuHoi = N'Xác nhận lại để chấm thay' WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @PTok;
        INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, NhanSuId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbMoi, 'THIETBI', @PTok, @DaTb, @TokTB, N'tu-kich-hoat', @Hash, @Sdt);
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi) VALUES ('QR', 'OK', N'Kích hoạt điện thoại để chấm thay (SĐT + CCCD)', @PTok, @DaTb, @TbMoi, @HomNay, @iIP, @iThietBi);
        COMMIT;
        SELECT (SELECT 1 AS Ok, @TokTB AS ThietBi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    IF @P IS NULL
    BEGIN
        IF @iLenh = 'cthay-qr-xem'
        BEGIN
            SELECT (SELECT 1 AS Co, 1 AS CanXacMinh, t.HoTen, CASE WHEN LEN(ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), '')) < 9 OR LEN(ISNULL(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD'), '')) < 9 THEN 1 ELSE 0 END AS ThieuLienHe
                    FROM dbo.THONGTINNHANSU t WHERE t.Id = @PTok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        ;THROW 52325, N'Điện thoại này chưa xác nhận. Nhập số điện thoại và 4 số cuối CCCD trước.', 1;
    END

    /* ----- phạm vi: đúng dự án / tổ được giao ----- */
    IF @DuAnId IS NULL SET @DuAnId = (SELECT TOP 1 DuAnId FROM @Pv ORDER BY DuAnId);
    DECLARE @ToId UNIQUEIDENTIFIER, @ToanDa BIT, @Giver NVARCHAR(100), @TenGiver NVARCHAR(300), @TenTo NVARCHAR(200), @Ten NVARCHAR(200) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @P), @me NVARCHAR(100) = N'ns:' + LOWER(CAST(@P AS VARCHAR(36)));
    SELECT @ToId = ToId, @ToanDa = ToanDuAn, @Giver = NguoiGiao, @TenGiver = TenGiao, @TenTo = TenTo FROM @Pv WHERE DuAnId = @DuAnId;
    IF @Giver IS NULL THROW 52326, N'Bạn không được giao chấm thay ở dự án này.', 1;
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @Ngay > @HomNay OR @Ngay < DATEADD(DAY, -1, @HomNay) THROW 52327, N'Chỉ chấm thay cho hôm nay hoặc hôm qua.', 1;
    DECLARE @duoi NVARCHAR(160) = LEFT(N' — ' + @Ten + N' chấm thay, thay mặt ' + @TenGiver, 160), @ky NVARCHAR(100) = LEFT(@Ten + N' (chấm thay ' + @TenGiver + N')', 100);
    DECLARE @ng TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NclId UNIQUEIDENTIFIER, ToId UNIQUEIDENTIFIER NULL);
    INSERT @ng SELECT n.NhanSuId, n.NclId, n.ToId FROM dbo.fn_CL_CHAMTHAY_Nguoi(@DuAnId, @Ngay, CASE WHEN @ToanDa = 1 THEN NULL ELSE @ToId END) n
    WHERE n.NhanSuId <> @P AND dbo.fn_CL_CHAMNHANH_TkCongTy(n.NhanSuId) IS NULL;   -- chính mình thì tự chấm ở phần trên; nhân viên công ty có chấm công riêng

    IF @iLenh = 'cthay-qr-xem'
    BEGIN
        SELECT (SELECT 1 AS Co, @Ten AS HoTen, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, LOWER(CAST(@DuAnId AS VARCHAR(36))) AS DuAnId, dbo.fn_CL_CHAMTHAY_Khoa(@DuAnId, NULL, @Ngay) AS KhoaNgay,
                       JSON_QUERY((SELECT LOWER(CAST(s.DuAnId AS VARCHAR(36))) AS DuAnId, d.TenDuAn, d.MaDuAn, s.ToanDuAn, s.TenTo, s.TenGiao, CONVERT(VARCHAR(10), s.HetHan, 23) AS HetHan FROM @Pv s JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = s.DuAnId ORDER BY d.TenDuAn FOR JSON PATH)) AS PhamVi,
                       JSON_QUERY(ISNULL((SELECT LOWER(CAST(n.NhanSuId AS VARCHAR(36))) AS Id, t.HoTen, t.MaNhanSu AS Ma, o.TenTo, RTRIM(dd.TrangThai) AS TT,
                                                 CASE WHEN dd.NhanSuId IS NOT NULL AND ISNULL(dd.NguoiCham, N'') NOT LIKE N'ns:%' THEN 1 ELSE 0 END AS TTKhoa,
                                                 CONVERT(VARCHAR(5), g.GioVao, 108) AS Vao, CONVERT(VARCHAR(5), g.GioRa, 108) AS Ra, dbo.fn_CL_CHAMTHAY_Khoa(@DuAnId, n.NhanSuId, @Ngay) AS Khoa,
                                                 CASE WHEN ngy.TrangThai = 1 THEN 1 ELSE 0 END AS DaDuyet,
                                                 CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD')) IN (9, 12) THEN 0 ELSE 1 END AS ThieuCC, CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END AS ThieuSD,
                                                 JSON_QUERY(ISNULL((SELECT LOWER(CAST(v.CongViecId AS VARCHAR(36))) AS Id, b.TG, b.OT, b.KL, CASE WHEN b.Co = 1 AND dbo.fn_CL_CHAMTHAY_MayGhi(b.Sua) = 0 THEN 1 ELSE 0 END AS Khoa,
                                                                           CONCAT(b.TG, '|', b.OT, '|', b.KL) AS Goc
                                                                    FROM (SELECT DISTINCT c.CongViecId FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN dbo.DM_CONGVIEC m ON m.Id = c.CongViecId AND ISNULL(m.IsDeleted, 0) = 0 AND ISNULL(m.DinhMuc, N'') <> N'đồng'
                                                                          WHERE c.NhanSuChinhLyId = n.NclId AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.NgayApDung, '19000101') < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))) v
                                                                    OUTER APPLY (SELECT TOP 1 NULLIF(z.TGian, 0) AS TG, NULLIF(z.OT_TGian, 0) AS OT, NULLIF(z.KLuong, 0) AS KL, ISNULL(z.NguoiSua, N'') AS Sua,
                                                                                        CASE WHEN ISNULL(z.TGian, 0) + ISNULL(z.OT_TGian, 0) + ISNULL(z.KLuong, 0) + ISNULL(z.OT_KLuong, 0) > 0 THEN 1 ELSE 0 END AS Co
                                                                                 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = c.Id AND ISNULL(z.IsDeleted, 0) = 0
                                                                                 WHERE c.NhanSuId = n.NhanSuId AND c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND z.CongViecId = v.CongViecId ORDER BY z.NgayTao) b
                                                                    FOR JSON PATH), N'[]')) AS Viec
                                          FROM @ng n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = n.ToId
                                          LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = n.NhanSuId
                                          LEFT JOIN dbo.CL_CHAMNHANH_NGAY ngy ON ngy.DuAnId = @DuAnId AND ngy.Ngay = @Ngay AND ngy.NhanSuId = n.NhanSuId AND ngy.DangKyId IS NULL
                                          OUTER APPLY (SELECT TOP 1 k.GioVao, k.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG k WHERE k.NhanSuId = n.NhanSuId AND ISNULL(k.IsDeleted, 0) = 0 AND CAST(k.Ngay AS DATE) = @Ngay ORDER BY k.NgayTao) g
                                          ORDER BY o.ThuTu, o.TenTo, t.HoTen FOR JSON PATH), N'[]')) AS Nguoi,
                       JSON_QUERY(ISNULL((SELECT LOWER(CAST(m.Id AS VARCHAR(36))) AS Id, m.TenGoi AS Ten, ISNULL(m.LoaiChamCongId, 1) AS Loai, m.DinhMuc AS DVT FROM dbo.DM_CONGVIEC m
                                          WHERE ISNULL(m.IsDeleted, 0) = 0 AND ISNULL(m.DinhMuc, N'') <> N'đồng' /* khoản tiền: chỉ quản lý nhập */ AND m.Id IN (SELECT c.CongViecId FROM dbo.NHANSUCHINHLY_CONGVIEC c JOIN @ng n ON n.NclId = c.NhanSuChinhLyId WHERE ISNULL(c.IsDeleted, 0) = 0)
                                          ORDER BY m.TenGoi FOR JSON PATH), N'[]')) AS CongViec
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    /* ----- ghi: từng người một giao dịch; người nào không ghi được thì báo riêng + ghi lịch sử ----- */
    DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon')), @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')));
    IF ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0) SELECT @Lat = NULL, @Lon = NULL;
    DECLARE @Kc INT, @Bk INT, @Cb NVARCHAR(300);
    IF @Lat IS NOT NULL SELECT @Kc = KhoangCachM, @Bk = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DuAnId, @Lat, @Lon);
    SET @Cb = CASE WHEN @Lat IS NULL THEN N'không có vị trí GPS' WHEN @Kc > ISNULL(@Bk, 300) + CASE WHEN @DoCX > 100 THEN 100 ELSE ISNULL(@DoCX, 0) END THEN N'ngoài bán kính: cách ' + CAST(@Kc AS NVARCHAR(10)) + N' m' END;
    DECLARE @Npv BIT = CASE WHEN @Cb IS NULL THEN 0 ELSE 1 END;
    DECLARE @kq TABLE (NhanSuId UNIQUEIDENTIFIER, Ok BIT, Ly NVARCHAR(300));
    DECLARE @x UNIQUEIDENTIFIER, @Ly NVARCHAR(300), @NgId UNIQUEIDENTIFIER, @TtN TINYINT, @nd NVARCHAR(300);

    IF @iLenh = 'cthay-qr-bosung'   -- chỉ điền số ĐANG THIẾU / SAI của người trong phạm vi; không xem, không sửa số đã đúng
    BEGIN
        SET @x = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF NOT EXISTS (SELECT 1 FROM @ng WHERE NhanSuId = @x) THROW 52328, N'Người này không thuộc tổ / dự án bạn được giao.', 1;
        DECLARE @tC BIT, @tS BIT, @nC NVARCHAR(30) = dbo.fn_CL_NS_ChuanSo(JSON_VALUE(@j, '$.CCCD'), 'CCCD'), @nS NVARCHAR(30) = dbo.fn_CL_NS_ChuanSo(JSON_VALUE(@j, '$.SDT'), 'SDT');
        SELECT @tC = CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(CCCD, 'CCCD')) IN (9, 12) THEN 0 ELSE 1 END, @tS = CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END FROM dbo.THONGTINNHANSU WHERE Id = @x;
        IF (@nC IS NOT NULL AND @tC = 0) OR (@nS IS NOT NULL AND @tS = 0) THROW 52329, N'Số này đã có trong hồ sơ. Cần sửa thì báo người quản lý.', 1;
        DECLARE @jb NVARCHAR(MAX) = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, CAST(@x AS VARCHAR(36)) AS NhanSuId, @nC AS CCCD, @nS AS SDT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @t0 DATETIME = GETDATE();
        DECLARE @boT TABLE (J NVARCHAR(MAX));
        BEGIN TRY
            INSERT @boT EXEC dbo.sp_CL_NS_LienHe 'lh-luu', @jb, @Giver;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            SET @Msg = CASE WHEN ERROR_NUMBER() = 51809 THEN N'CCCD này đã có ở hồ sơ khác. Báo người quản lý kiểm tra.' ELSE ERROR_MESSAGE() END;   -- không lộ tên / mã hồ sơ khác
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, NguoiCham, IP, ThietBi) VALUES ('THAY', 'TUCHOI', LEFT(N'Bổ sung liên hệ: ' + @Msg + @duoi, 300), @x, @DuAnId, @TheId, @HomNay, @me, @iIP, @iThietBi);
            THROW 52330, @Msg, 1;
        END CATCH
        UPDATE dbo.HR_NHANSU_SUANHANH_LS SET GhiChu = LEFT(GhiChu + @duoi, 500) WHERE NhanSuId = @x AND NgaySua >= @t0 AND NguoiSua = @Giver;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, NguoiCham, IP, ThietBi, ThietBiLech)
        VALUES ('THAY', 'OK', LEFT(N'Bổ sung ' + CASE WHEN @nC IS NOT NULL AND @nS IS NOT NULL THEN N'CCCD, SĐT' WHEN @nC IS NOT NULL THEN N'CCCD' ELSE N'SĐT' END + @duoi, 300), @x, @DuAnId, @TheId, @HomNay, @me, @iIP, @iThietBi, NULLIF(@Lech, 0));
        SELECT N'{"Ok":1}' AS Json; RETURN;
    END

    IF @iLenh NOT IN ('cthay-qr-vaora', 'cthay-qr-dd', 'cthay-qr-khai') THROW 52319, N'Lệnh không hợp lệ.', 1;
    IF @iLenh = 'cthay-qr-vaora' AND @Ngay <> @HomNay THROW 52331, N'Vào / ra chỉ chấm trong ngày hôm nay.', 1;

    DECLARE @v TABLE (NhanSuId UNIQUEIDENTIFIER, TT CHAR(2) NULL, Loai VARCHAR(5) NULL, CongViecId UNIQUEIDENTIFIER NULL, TG FLOAT NULL, OT FLOAT NULL, KL FLOAT NULL, Goc VARCHAR(200) NULL);
    INSERT @v SELECT TRY_CONVERT(UNIQUEIDENTIFIER, Id), UPPER(LEFT(TT, 2)), UPPER(LEFT(Loai, 5)), TRY_CONVERT(UNIQUEIDENTIFIER, CongViecId), TG, OT, KL, Goc
    FROM OPENJSON(@j, '$.Ds') WITH (Id NVARCHAR(50), TT NVARCHAR(5), Loai NVARCHAR(5), CongViecId NVARCHAR(50), TG FLOAT, OT FLOAT, KL FLOAT, Goc VARCHAR(200));
    DELETE @v WHERE NhanSuId IS NULL;
    IF NOT EXISTS (SELECT 1 FROM @v) THROW 52332, N'Chưa có gì để lưu.', 1;
    IF (SELECT COUNT(DISTINCT NhanSuId) FROM @v) > 500 THROW 52333, N'Mỗi lần lưu tối đa 500 người.', 1;
    IF EXISTS (SELECT 1 FROM @v WHERE TG < 0 OR TG > 12 OR OT < 0 OR OT > 12 OR KL < 0 OR KL > 1000000) THROW 52334, N'Số giờ (0–12) hoặc sản lượng không hợp lệ.', 1;

    DECLARE @CaId UNIQUEIDENTIFIER, @GioCa FLOAT;
    SELECT TOP 1 @CaId = Id, @GioCa = CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END
    FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    SET @GioCa = CASE WHEN @GioCa > 0 THEN @GioCa ELSE 8 END;
    DECLARE @LogMax BIGINT, @LsMax BIGINT, @r1 VARCHAR(10), @r2 NVARCHAR(300), @r3 VARCHAR(5), @r4 DATETIME, @r5 BIGINT, @TT CHAR(2), @L VARCHAR(5), @Cu CHAR(2), @CuAi NVARCHAR(100), @cv UNIQUEIDENTIFIER;
    DECLARE @truoc TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TG FLOAT, OT FLOAT);
    DECLARE c CURSOR LOCAL STATIC FOR SELECT DISTINCT NhanSuId FROM @v;
    OPEN c; FETCH NEXT FROM c INTO @x;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @Ly = NULL, @nd = NULL, @NgId = NULL, @TtN = NULL, @Cu = NULL, @CuAi = NULL, @cv = NULL;
        IF NOT EXISTS (SELECT 1 FROM @ng WHERE NhanSuId = @x) SET @Ly = N'Không thuộc tổ / dự án được giao, hoặc đã nghỉ';
        IF @Ly IS NULL SET @Ly = dbo.fn_CL_CHAMTHAY_Khoa(@DuAnId, @x, @Ngay);
        IF @Ly IS NULL
        BEGIN
            SELECT @NgId = Id, @TtN = TrangThai FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @x AND DangKyId IS NULL;
            IF @TtN = 1 SET @Ly = N'Quản lý đã duyệt ngày này' ELSE IF @TtN = 9 SET @Ly = N'Quản lý đã từ chối ngày này';
        END
        IF @Ly IS NULL
        BEGIN TRY
            SET @LsMax = ISNULL((SELECT MAX(Id) FROM dbo.CL_CHAMCONG_O_LS), 0);
            BEGIN TRAN;
            IF @iLenh = 'cthay-qr-vaora'
            BEGIN
                SET @L = (SELECT TOP 1 CASE WHEN Loai IN ('VAO', 'RA') THEN Loai ELSE 'TU' END FROM @v WHERE NhanSuId = @x);
                DELETE @truoc;
                INSERT @truoc SELECT z.Id, z.TGian, z.OT_TGian FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id AND ISNULL(z.IsDeleted, 0) = 0
                WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));
                EXEC dbo.sp_CL_CHAMNHANH_Ghi @x, @DuAnId, @Ngay, @CaId, @L, 'THAY', @me, @TheId, @Lat, @Lon, @DoCX, @Kc, @Npv, @iIP, @iThietBi, @r1 OUTPUT, @r2 OUTPUT, @r3 OUTPUT, @r4 OUTPUT, @Lech, NULL, NULL, NULL, 0, @r5 OUTPUT;
                UPDATE dbo.CL_CHAMNHANH_LOG SET LyDo = LEFT(ISNULL(@r2, N''), 300 - LEN(@duoi)) + @duoi, CanhBao = ISNULL(CanhBao, @Cb) WHERE Id = @r5;
                -- giờ công vừa ghi: cùng nhóm «tự khai» để quản lý sửa được và không bị coi là số quản lý nhập; có lịch sử ô
                INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo, SauChi)
                SELECT z.Id, z.ChamCongId, q.Truong, q.Cu, q.Moi, @ky, N'CHAMTHAY', N'Giờ vào / ra do người chấm thay ghi', 0
                FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id AND ISNULL(z.IsDeleted, 0) = 0 LEFT JOIN @truoc o ON o.Id = z.Id
                CROSS APPLY (VALUES ('TGian', FORMAT(o.TG, '0.####'), FORMAT(z.TGian, '0.####')), ('OT_TGian', FORMAT(o.OT, '0.####'), FORMAT(z.OT_TGian, '0.####'))) q (Truong, Cu, Moi)
                WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND ISNULL(q.Cu, N'') <> ISNULL(q.Moi, N'');
                UPDATE z SET NguoiSua = 'tukhai:' + z.NguoiSua FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id
                WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND z.NguoiSua = @me;
                COMMIT;
                INSERT @kq VALUES (@x, CASE WHEN @r1 = 'OK' THEN 1 ELSE 0 END, @r2);
                SET @Ly = N'#';   -- đã có kết quả + lịch sử
            END
            ELSE
            BEGIN
                /* khoá + tạo đầu ngày khi cần ghi số */
                IF @iLenh = 'cthay-qr-dd'
                BEGIN
                    SELECT @TT = TT FROM @v WHERE NhanSuId = @x;
                    SELECT @Cu = TrangThai, @CuAi = NguoiCham FROM dbo.CL_CHAMNHANH_DIEMDANH WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @x;
                    IF ISNULL(@TT, '') NOT IN ('CM', 'NN', 'V', 'P') SET @Ly = N'Trạng thái không hợp lệ';
                    ELSE IF @Cu = @TT SET @Ly = N'=';   -- không đổi
                    ELSE IF @Cu IS NOT NULL AND ISNULL(@CuAi, N'') NOT LIKE N'ns:%' SET @Ly = N'Quản lý đã điểm danh — giữ nguyên';
                    DECLARE @coGio BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id AND ISNULL(z.IsDeleted, 0) = 0
                                                             WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND ISNULL(z.TGian, 0) + ISNULL(z.OT_TGian, 0) > 0
                                                               AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI w WHERE w.NgayId = @NgId AND w.TuDong = 1 AND w.CongViecId = z.CongViecId AND w.GhiChu LIKE N'Điểm danh thay:%' AND z.NguoiSua LIKE 'tukhai:%')) THEN 1 ELSE 0 END;
                    IF @Ly IS NULL AND @TT IN ('V', 'P') AND @coGio = 1 SET @Ly = N'Ngày này đã có giờ công — báo quản lý nếu thật sự nghỉ';
                    IF @Ly IS NULL
                    BEGIN
                        IF @Cu IS NULL INSERT dbo.CL_CHAMNHANH_DIEMDANH (DuAnId, Ngay, NhanSuId, TrangThai, SoGio, DiMuon, GioOT, NguoiCham) VALUES (@DuAnId, @Ngay, @x, @TT, CASE @TT WHEN 'CM' THEN @GioCa WHEN 'NN' THEN @GioCa / 2 ELSE 0 END, 0, 0, @me);
                        ELSE UPDATE dbo.CL_CHAMNHANH_DIEMDANH SET TrangThai = @TT, SoGio = CASE @TT WHEN 'CM' THEN @GioCa WHEN 'NN' THEN @GioCa / 2 ELSE 0 END, NguoiCham = @me, NgayCham = GETDATE() WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @x;
                        -- giờ ca vào việc tính theo giờ (giao riêng mới nhất, hoặc việc theo giờ duy nhất của dự án) — cùng quy tắc sp_CL_CHAMNHANH_Ghi; không có thì chỉ đánh dấu
                        SET @cv = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@x, @DuAnId, @Ngay) WHERE DaGan = 1 AND LoaiChamCongId = 1 ORDER BY NgayApDung DESC, Ma);
                        IF @cv IS NULL AND (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_CongViec(@x, @DuAnId, @Ngay) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1) = 1
                            SET @cv = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@x, @DuAnId, @Ngay) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1);
                        DECLARE @ghi BIT = CASE WHEN @TT IN ('CM', 'NN') AND @coGio = 0 AND @cv IS NOT NULL THEN 1 ELSE 0 END;
                        IF @ghi = 1 OR @NgId IS NOT NULL
                        BEGIN
                            IF @NgId IS NULL BEGIN SET @NgId = NEWID(); INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon) VALUES (@NgId, @DuAnId, @x, @Ngay, 0, 'THAY'); END
                            EXEC dbo.sp_CL_CHAMNHANH_HoanTuKhai @NgId, @me;
                            DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND TuDong = 1 AND GhiChu LIKE N'Điểm danh thay:%';
                            IF @ghi = 1 AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ISNULL(TGian, 0) > 0)
                            BEGIN
                                UPDATE dbo.CL_CHAMNHANH_TUKHAI SET TGian = CASE @TT WHEN 'CM' THEN @GioCa ELSE @GioCa / 2 END WHERE NgayId = @NgId AND CongViecId = @cv;
                                IF @@ROWCOUNT = 0 INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, TuDong, GhiChu) VALUES (@NgId, @cv, CASE @TT WHEN 'CM' THEN @GioCa ELSE @GioCa / 2 END, 1, LEFT(N'Điểm danh thay: ' + @ky, 300));
                            END
                            EXEC dbo.sp_CL_CHAMNHANH_GhiTuKhai @NgId, @me, 0;
                        END
                        SET @nd = N'Điểm danh: ' + ISNULL(CASE @Cu WHEN 'CM' THEN N'có mặt' WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' END + N' → ', N'')
                                + CASE @TT WHEN 'CM' THEN N'có mặt' WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' ELSE N'phép' END + CASE WHEN @TT IN ('CM', 'NN') AND @ghi = 0 AND @coGio = 0 THEN N' (chưa giao việc tính theo giờ nên chưa ghi giờ công)' ELSE N'' END;
                    END
                END
                ELSE   /* cthay-qr-khai: giờ / tăng ca / sản lượng theo việc được giao; NULL = giữ nguyên, 0 = xoá */
                BEGIN
                    DECLARE @s TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, TG FLOAT, OT FLOAT, KL FLOAT, c1 FLOAT, c2 FLOAT, c3 FLOAT, Ly NVARCHAR(200));
                    DELETE @s;
                    INSERT @s (CongViecId, TG, OT, KL, c1, c2, c3, Ly)
                    SELECT y.CongViecId, y.TG, y.OT, y.KL, b.TG, b.OT, b.KL,
                           CASE WHEN m.CongViecId IS NULL THEN N'chưa được giao việc này' WHEN EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC q WHERE q.Id = y.CongViecId AND q.DinhMuc = N'đồng') THEN N'khoản tiền — quản lý nhập' WHEN b.Co = 1 AND dbo.fn_CL_CHAMTHAY_MayGhi(b.Sua) = 0 THEN N'quản lý đã nhập — giữ nguyên'
                                WHEN y.Goc IS NOT NULL AND y.Goc <> CONCAT(b.TG, '|', b.OT, '|', b.KL) THEN N'số vừa được người khác sửa — tải lại rồi nhập' END
                    FROM (SELECT CongViecId, MAX(TG) TG, MAX(OT) OT, MAX(KL) KL, MAX(Goc) Goc FROM @v WHERE NhanSuId = @x AND CongViecId IS NOT NULL AND (TG IS NOT NULL OR OT IS NOT NULL OR KL IS NOT NULL) GROUP BY CongViecId) y
                    LEFT JOIN (SELECT CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@x, @DuAnId, @Ngay) WHERE DaGan = 1) m ON m.CongViecId = y.CongViecId
                    OUTER APPLY (SELECT TOP 1 NULLIF(z.TGian, 0) AS TG, NULLIF(z.OT_TGian, 0) AS OT, NULLIF(z.KLuong, 0) AS KL, ISNULL(z.NguoiSua, N'') AS Sua,
                                        CASE WHEN ISNULL(z.TGian, 0) + ISNULL(z.OT_TGian, 0) + ISNULL(z.KLuong, 0) + ISNULL(z.OT_KLuong, 0) > 0 THEN 1 ELSE 0 END AS Co
                                 FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id AND ISNULL(z.IsDeleted, 0) = 0
                                 WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND z.CongViecId = y.CongViecId ORDER BY z.NgayTao) b;
                    SELECT @Ly = STRING_AGG(ISNULL(m.TenGoi, N'?') + N': ' + s.Ly, N'; ') FROM @s s LEFT JOIN dbo.DM_CONGVIEC m ON m.Id = s.CongViecId WHERE s.Ly IS NOT NULL;
                    DELETE @s WHERE Ly IS NOT NULL;
                    IF EXISTS (SELECT 1 FROM @s)
                    BEGIN
                        -- tổng giờ cả ngày của người này (mọi việc, sau khi sửa) không quá 16
                        IF (SELECT ISNULL(SUM(ISNULL(TG, ISNULL(c1, 0)) + ISNULL(OT, ISNULL(c2, 0))), 0) FROM @s)
                           + (SELECT ISNULL(SUM(ISNULL(z.TGian, 0) + ISNULL(z.OT_TGian, 0)), 0) FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id AND ISNULL(z.IsDeleted, 0) = 0
                              WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND NOT EXISTS (SELECT 1 FROM @s s WHERE s.CongViecId = z.CongViecId)
                                AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI w WHERE w.NgayId = @NgId AND w.CongViecId = z.CongViecId AND w.TuDong = 1)) > 16
                            SELECT @Ly = N'Tổng giờ trong ngày vượt 16 giờ';
                        ELSE
                        BEGIN
                            IF @NgId IS NULL BEGIN SET @NgId = NEWID(); INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon) VALUES (@NgId, @DuAnId, @x, @Ngay, 0, 'THAY'); END
                            ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NgaySua = GETDATE() WHERE Id = @NgId;
                            -- giờ do hệ thống / lượt tự quét ghi (không phải quản lý): cho sửa tiếp, số cũ đã giữ ở c1..c3
                            UPDATE z SET NguoiSua = LEFT(N'tukhai:' + ISNULL(z.NguoiSua, N''), 256) FROM dbo.CHAMCONGNHANSUCHINHLY k JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC z ON z.ChamCongId = k.Id AND ISNULL(z.IsDeleted, 0) = 0 JOIN @s s ON s.CongViecId = z.CongViecId
                            WHERE k.NhanSuId = @x AND k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0 AND k.NgayChamCong >= @Ngay AND k.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME)) AND z.NguoiSua NOT LIKE N'tukhai:%' AND dbo.fn_CL_CHAMTHAY_MayGhi(z.NguoiSua) = 1;
                            EXEC dbo.sp_CL_CHAMNHANH_HoanTuKhai @NgId, @me;
                            IF EXISTS (SELECT 1 FROM @s WHERE TG > 0) DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND TuDong = 1;   -- có giờ theo việc → bỏ giờ ca tự điền, không cộng chồng
                            UPDATE w SET TGian = COALESCE(s.TG, s.c1, w.TGian), OT_TGian = COALESCE(s.OT, s.c2, w.OT_TGian), KLuong = COALESCE(s.KL, s.c3, w.KLuong), TuDong = CASE WHEN s.TG IS NOT NULL THEN 0 ELSE w.TuDong END, GhiChu = ISNULL(w.GhiChu, LEFT(N'Chấm thay: ' + @ky, 300))
                            FROM dbo.CL_CHAMNHANH_TUKHAI w JOIN @s s ON s.CongViecId = w.CongViecId WHERE w.NgayId = @NgId;
                            INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, KLuong, GhiChu)
                            SELECT @NgId, s.CongViecId, ISNULL(s.TG, s.c1), ISNULL(s.OT, s.c2), ISNULL(s.KL, s.c3), LEFT(N'Chấm thay: ' + @ky, 300) FROM @s s WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI w WHERE w.NgayId = @NgId AND w.CongViecId = s.CongViecId);
                            EXEC dbo.sp_CL_CHAMNHANH_GhiTuKhai @NgId, @me, 0;
                            SELECT @nd = LEFT(STRING_AGG(m.TenGoi + N' ' + STUFF(CONCAT(CASE WHEN s.KL IS NOT NULL THEN N', SL ' + FORMAT(ISNULL(s.c3, 0), '0.##') + N' → ' + FORMAT(s.KL, '0.##') END,
                                                          CASE WHEN s.TG IS NOT NULL THEN N', giờ ' + FORMAT(ISNULL(s.c1, 0), '0.##') + N' → ' + FORMAT(s.TG, '0.##') END, CASE WHEN s.OT IS NOT NULL THEN N', tăng ca ' + FORMAT(ISNULL(s.c2, 0), '0.##') + N' → ' + FORMAT(s.OT, '0.##') END), 1, 2, N''), N'; '), 300)
                            FROM @s s JOIN dbo.DM_CONGVIEC m ON m.Id = s.CongViecId;
                        END
                    END
                    ELSE IF @Ly IS NULL SET @Ly = N'Chưa có số để lưu';
                END
                UPDATE dbo.CL_CHAMCONG_O_LS SET Nguoi = @ky WHERE Id > @LsMax AND Nguoi IN (N'tukhai:' + @me, N'tukhai:hoan ' + @me);
                COMMIT;
                IF @nd IS NOT NULL AND @Ly <> N'=' SET @nd = LEFT(@nd + N' · không ghi: ' + @Ly, 300);   -- phần bị từ chối trong cùng lượt cũng vào lịch sử
                IF @nd IS NOT NULL
                    INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech, CanhBao)
                    VALUES ('THAY', 'OK', LEFT(@nd, 300 - LEN(@duoi)) + @duoi, @x, @DuAnId, @TheId, @Ngay, @me, @Lat, @Lon, @DoCX, @Kc, @Npv, @iIP, @iThietBi, NULLIF(@Lech, 0), @Cb);
                INSERT @kq VALUES (@x, CASE WHEN @nd IS NOT NULL OR @Ly = N'=' THEN 1 ELSE 0 END, CASE WHEN @Ly <> N'=' THEN @Ly END);
                IF @Ly IS NULL OR @Ly = N'=' SET @Ly = N'#';
            END
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            SET @Ly = LEFT(ERROR_MESSAGE(), 300); SET @nd = NULL;
        END CATCH
        IF @Ly <> N'#'
        BEGIN   -- lượt không ghi được (tháng đã chốt / đã chi, ngoài phạm vi, số quản lý…) cũng tự lưu lịch sử
            IF NOT EXISTS (SELECT 1 FROM @kq WHERE NhanSuId = @x) INSERT @kq VALUES (@x, 0, @Ly);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech)
            VALUES ('THAY', 'TUCHOI', LEFT(@Ly, 300 - LEN(@duoi)) + @duoi, CASE WHEN EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @x) THEN @x END, @DuAnId, @TheId, @Ngay, @me, @Lat, @Lon, @DoCX, @Kc, @Npv, @iIP, @iThietBi, NULLIF(@Lech, 0));
        END
        FETCH NEXT FROM c INTO @x;
    END
    CLOSE c; DEALLOCATE c;
    UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
    IF EXISTS (SELECT 1 FROM @kq WHERE Ok = 1)
    BEGIN
        BEGIN TRY EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @me; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; END CATCH   -- chi phí tạm tính như tự khai
        IF @iLenh <> 'cthay-qr-vaora'
        BEGIN
            DECLARE @Sk NVARCHAR(300) = LEFT(@Ten + N' chấm thay (' + @TenGiver + N' giao): ' + CASE WHEN @iLenh = 'cthay-qr-dd' THEN N'điểm danh ' ELSE N'sản lượng ' END + CAST((SELECT COUNT(*) FROM @kq WHERE Ok = 1) AS NVARCHAR(10)) + N' người ngày ' + CONVERT(VARCHAR(5), @Ngay, 103), 300);
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, @Sk, @me;
        END
    END
    SELECT (SELECT (SELECT COUNT(*) FROM @kq WHERE Ok = 1) AS DaGhi, (SELECT COUNT(*) FROM @kq WHERE Ok = 0) AS KhongGhi,
                   JSON_QUERY(ISNULL((SELECT LOWER(CAST(k.NhanSuId AS VARCHAR(36))) AS Id, CASE WHEN g.NhanSuId IS NOT NULL THEN t.HoTen END AS HoTen, k.Ok, k.Ly FROM @kq k LEFT JOIN @ng g ON g.NhanSuId = k.NhanSuId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = k.NhanSuId
                                      WHERE k.Ly IS NOT NULL ORDER BY k.Ok, t.HoTen FOR JSON PATH), N'[]')) AS ChiTiet
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
/* ---- chức năng admin bật / tắt ở /VaiTro; mặc định cấp cho nhóm đang có Thêm / Cập nhật ở các màn chấm công – nhân lực dự án, hoặc «toàn quyền mọi dự án» (ceo) ---- */
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongchinhly_chamthaycontroller')
BEGIN
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'chamcongchinhly_chamthaycontroller', 'chucnang', 'chamcongchinhly_chamthay', N'Chấm công sản lượng · Giao chấm thay bằng QR (không cần tài khoản)', g.NhomQuyenId, 992, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'chamcongnhansuchinhlycontroller';
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), v.Id, 'chamcongchinhly_chamthaycontroller', 1, 0, 0, 0, 0, 0 FROM dbo.VAITRO v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND (((p.IsThem = 1 OR p.IsCapNhat = 1) AND p.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller', 'nhansuchinhlycontroller')) OR (p.IsXem = 1 AND p.ControllerName = 'chamcongchinhly_moiduancontroller')))
      AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'chamcongchinhly_chamthaycontroller');
END
COMMIT;
GO
/* ---- màn Nhân lực dự án: cột + lọc + đếm «chấm thay» (vá trên định nghĩa đang chạy) ---- */
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_NHANLUC
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    /* 12/12/2026 — Nhân lực dự án quy mô lớn (Đợt 1). Xem đầu tệp nhanluc_quymolon_dot1_12-12.sql */
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @u IS NULL THROW 52001, N'Vui lòng đăng nhập.', 1;
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 52002, N'Chọn dự án.', 1;
    DECLARE @Ghi BIT = CASE WHEN @iLenh IN ('to-luu', 'to-xoa', 'hl', 'them', 'dan-luu', 'phuchoi') THEN 1 ELSE 0 END;
    IF dbo.fn_CL_PhamViChiPhanCong(@u) = 1
       AND ISNULL((SELECT x.Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId) x), 0) & CASE WHEN @Ghi = 1 THEN 2 ELSE 1 END = 0
        THROW 52003, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;
    DECLARE @u50 VARCHAR(50) = LEFT(@u, 50);

    /* ---------- tập người của dự án (mỗi hồ sơ một dòng NHANSUCHINHLY mới nhất) + cờ để lọc / đếm ---------- */
    IF @iLenh IN ('tq', 'nl-ds', 'nl-ids', 'hl')
    BEGIN
        CREATE TABLE #b (NclId UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, Ma NVARCHAR(200), HoTen NVARCHAR(400), CCCD NVARCHAR(100), SDT NVARCHAR(100),
                         ToId UNIQUEIDENTIFIER NULL, SoViec INT, SoNoi INT, ThieuCC BIT, ThieuSD BIT, NgayTao DATETIME, HeSoOT FLOAT, HeSoCN FLOAT, Khoa NVARCHAR(600), ThayId UNIQUEIDENTIFIER NULL);
        /* 16/12/2026 CHAM-THAY-QR: người đang được giao chấm thay bằng QR (ThayId) */
        INSERT #b
        SELECT n.Id, n.NhanSuId, t.MaNhanSu, t.HoTen, t.CCCD, t.SoDienThoai, tn.ToId,
               (SELECT COUNT(DISTINCT v.CongViecId) FROM dbo.NHANSUCHINHLY_CONGVIEC v WHERE v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL),
               (SELECT COUNT(*) FROM dbo.NHANSUCHINHLY_NOILAMVIEC l WHERE l.NhanSuChinhLyId = n.Id AND l.IsDeleted = 0),
               CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD')) IN (9, 12) THEN 0 ELSE 1 END,
               CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END,
               n.NgayTao, n.HeSoOT, n.HeSoCN,
               ISNULL(t.MaNhanSu, N'') + N' ' + ISNULL(t.HoTen, N'') + N' ' + ISNULL(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD'), '') + N' ' + ISNULL(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT'), ''), ct.Id
        FROM (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.NhanSuId ORDER BY x.NgayTao DESC) rn FROM dbo.NHANSUCHINHLY x
              WHERE x.DuAnId = @DuAnId AND x.IsDeleted = 0 AND x.NhanSuId IS NOT NULL) n
        JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
        LEFT JOIN dbo.CL_DUAN_TO_NGUOI tn ON tn.NhanSuChinhLyId = n.Id
              AND EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO o WHERE o.Id = tn.ToId AND o.IsDeleted = 0 AND o.DuAnId = @DuAnId)
        LEFT JOIN dbo.CL_CHAMTHAY ct ON ct.DuAnId = @DuAnId AND ct.NhanSuId = n.NhanSuId AND ct.TrangThai = 1
        WHERE n.rn = 1;

        /* bộ lọc dùng chung nl-ds / nl-ids / hl (TatCa = 1) */
        -- hl: bộ lọc nằm trong BoLoc (vì ToId của hl là tổ đích)
        DECLARE @jf NVARCHAR(MAX) = CASE WHEN @iLenh = 'hl' THEN ISNULL(JSON_QUERY(@j, '$.BoLoc'), N'{}') ELSE @j END;
        DECLARE @fTo NVARCHAR(50) = NULLIF(JSON_VALUE(@jf, '$.ToId'), N''), @fLoc VARCHAR(20) = NULLIF(JSON_VALUE(@jf, '$.Loc'), ''),
                @fTim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@jf, '$.Tim'))), N'');
        DECLARE @fTim2 NVARCHAR(200) = CASE WHEN @fTim IS NOT NULL AND @fTim NOT LIKE N'%[^0-9 .+-]%' THEN dbo.fn_CL_NS_ChuanSo(@fTim, 'SDT') END;
        CREATE TABLE #f (NclId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @iLenh <> 'tq'
            INSERT #f SELECT b.NclId FROM #b b
            WHERE (@fTo IS NULL OR (@fTo = 'chua' AND b.ToId IS NULL) OR b.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
              AND (@fLoc IS NULL
                   OR (@fLoc = 'thieu' AND (b.ThieuCC = 1 OR b.ThieuSD = 1))
                   OR (@fLoc = 'chuaviec' AND b.SoViec = 0)
                   OR (@fLoc = 'chuanoi' AND b.SoNoi = 0)
                   OR (@fLoc = 'chamthay' AND b.ThayId IS NOT NULL)
                   OR (@fLoc = 'moi' AND b.NgayTao >= DATEADD(DAY, -7, @HomNay)))
              AND (@fTim IS NULL OR b.Khoa LIKE N'%' + @fTim + N'%' COLLATE Latin1_General_CI_AI
                   OR (@fTim2 IS NOT NULL AND LEN(@fTim2) >= 3 AND b.Khoa LIKE N'%' + @fTim2 + N'%'));
    END

    /* ---------- TỔNG QUAN: số người + theo tổ + ngoại lệ + tổ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        SELECT (SELECT d.MaDuAn, d.TenDuAn,
                       (SELECT COUNT(*) FROM #b) AS Tong,
                       (SELECT COUNT(*) FROM #b WHERE ToId IS NULL) AS ChuaTo,
                       (SELECT COUNT(*) FROM #b WHERE ThieuCC = 1 OR ThieuSD = 1) AS Thieu,
                       (SELECT COUNT(*) FROM #b WHERE SoViec = 0) AS ChuaViec,
                       (SELECT COUNT(*) FROM #b WHERE SoNoi = 0) AS ChuaNoi,
                       (SELECT COUNT(*) FROM #b WHERE ThayId IS NOT NULL) AS ChamThay,
                       CASE WHEN dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_chamthaycontroller') = 1 AND dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 2 = 2 THEN 1 ELSE 0 END AS DuocGiaoThay,
                       (SELECT COUNT(*) FROM #b WHERE NgayTao >= DATEADD(DAY, -7, @HomNay)) AS Moi,
                       -- ở Phân công dự án (HR_NHANSU_DUAN) đang hiệu lực mà chưa vào nhân lực chấm công
                       (SELECT COUNT(DISTINCT h.NhanSuId) FROM dbo.HR_NHANSU_DUAN h JOIN dbo.THONGTINNHANSU t ON t.Id = h.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
                        WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.TuNgay, '19000101') <= @HomNay AND ISNULL(h.DenNgay, '99991231') >= @HomNay
                          AND NOT EXISTS (SELECT 1 FROM #b b WHERE b.NhanSuId = h.NhanSuId)) AS ChuaVaoNhanLuc,
                       JSON_QUERY(ISNULL((SELECT CAST(o.Id AS VARCHAR(36)) AS Id, o.TenTo, o.ThuTu, CAST(o.ToTruongId AS VARCHAR(36)) AS ToTruongId, tt.HoTen AS ToTruong,
                                                 (SELECT COUNT(*) FROM #b b WHERE b.ToId = o.Id) AS SoNguoi,
                                                 (SELECT COUNT(*) FROM #b b WHERE b.ToId = o.Id AND (b.ThieuCC = 1 OR b.ThieuSD = 1 OR b.SoViec = 0 OR b.SoNoi = 0)) AS SoVanDe
                                          FROM dbo.CL_DUAN_TO o LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = o.ToTruongId
                                          WHERE o.DuAnId = @DuAnId AND o.IsDeleted = 0 ORDER BY o.ThuTu, o.TenTo FOR JSON PATH), N'[]')) AS DsTo,
                       JSON_QUERY(ISNULL((SELECT CAST(l.Id AS VARCHAR(36)) AS Id, l.TenGoi FROM dbo.DM_NOILAMVIECCHINHLY l WHERE l.IsDeleted = 0
                                          AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                                                      WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND v.NoiLamViecId = l.Id)
                                          ORDER BY l.TenGoi FOR JSON PATH), N'[]')) AS NoiDuAn,
                       ISNULL((SELECT x.Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId) x), 0) AS QuyenSL,
                       (SELECT COUNT(DISTINCT LanId) FROM dbo.CL_NHANLUC_LS WHERE DuAnId = @DuAnId AND DaPhucHoi = 0) AS SoLan
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DANH SÁCH phân trang máy chủ ---------- */
    IF @iLenh = 'nl-ds'
    BEGIN
        DECLARE @Trang INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Trang')), 1), @Co INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.CoTrang')), 50),
                @Sap VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@j, '$.Sap'), ''), 'to');
        IF @Trang < 1 SET @Trang = 1; IF @Co NOT BETWEEN 10 AND 500 SET @Co = 50;
        DECLARE @TongL INT = (SELECT COUNT(*) FROM #f);
        IF (@Trang - 1) * @Co >= @TongL AND @TongL > 0 SET @Trang = (@TongL - 1) / @Co + 1;
        DECLARE @ctDs TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, ToanDuAn BIT, TenTo NVARCHAR(200), TenGiao NVARCHAR(300), HetHan DATE, LyDoNgung NVARCHAR(200));
        IF EXISTS (SELECT 1 FROM #b WHERE ThayId IS NOT NULL) INSERT @ctDs SELECT Id, ToanDuAn, TenTo, TenGiao, HetHan, LyDoNgung FROM dbo.fn_CL_CHAMTHAY_Ds(@DuAnId, NULL);
        ;WITH p AS (
            SELECT b.*, o.TenTo, o.ThuTu
            FROM #f f JOIN #b b ON b.NclId = f.NclId LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = b.ToId
            ORDER BY CASE WHEN @Sap = 'to' THEN CASE WHEN b.ToId IS NULL THEN 1 ELSE 0 END END, CASE WHEN @Sap = 'to' THEN o.ThuTu END, CASE WHEN @Sap = 'to' THEN o.TenTo END,
                     CASE WHEN @Sap = 'moi' THEN b.NgayTao END DESC, CASE WHEN @Sap = 'ma' THEN b.Ma END, b.HoTen, b.NclId
            OFFSET (@Trang - 1) * @Co ROWS FETCH NEXT @Co ROWS ONLY)
        SELECT (SELECT @TongL AS Tong, @Trang AS Trang, @Co AS CoTrang,
                       JSON_QUERY(ISNULL((
                SELECT CAST(p.NclId AS VARCHAR(36)) AS NclId, CAST(p.NhanSuId AS VARCHAR(36)) AS NhanSuId, p.Ma, p.HoTen, p.CCCD, p.SDT, p.ThieuCC, p.ThieuSD,
                       CAST(p.ToId AS VARCHAR(36)) AS ToId, p.TenTo, p.SoViec, p.SoNoi, p.HeSoOT, p.HeSoCN, CONVERT(VARCHAR(10), p.NgayTao, 23) AS NgayVao,
                       JSON_QUERY((SELECT y.ToanDuAn, y.TenTo, y.TenGiao, CONVERT(VARCHAR(10), y.HetHan, 23) AS HetHan, y.LyDoNgung FROM @ctDs y WHERE y.Id = p.ThayId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS ChamThay,
                       (SELECT STRING_AGG(c.TenGoi, N' · ') FROM (SELECT DISTINCT v.CongViecId FROM dbo.NHANSUCHINHLY_CONGVIEC v
                                                                 WHERE v.NhanSuChinhLyId = p.NclId AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL) z
                        JOIN dbo.DM_CONGVIEC c ON c.Id = z.CongViecId) AS Viec,
                       (SELECT STRING_AGG(l.TenGoi, N' · ') FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.DM_NOILAMVIECCHINHLY l ON l.Id = v.NoiLamViecId
                        WHERE v.NhanSuChinhLyId = p.NclId AND v.IsDeleted = 0) AS Noi,
                       (SELECT MIN(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = p.NhanSuId AND c.IsDeleted = 0) AS CongDau,
                       (SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = p.NhanSuId AND c.IsDeleted = 0) AS CongCuoi
                FROM p FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- id mọi người theo bộ lọc (chọn cả kết quả lọc để giao việc hàng loạt) ---------- */
    IF @iLenh = 'nl-ids'
    BEGIN
        SELECT (SELECT (SELECT COUNT(*) FROM #f) AS Tong,
                       JSON_QUERY(ISNULL((SELECT TOP 5000 CAST(b.NclId AS VARCHAR(36)) AS NclId, CAST(b.NhanSuId AS VARCHAR(36)) AS NhanSuId
                                          FROM #f f JOIN #b b ON b.NclId = f.NclId FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh mục công việc (giao việc hàng loạt qua Phân bổ nhanh «luu»): việc dự án đang dùng lên đầu + mức công hay dùng ---------- */
    IF @iLenh = 'cv-ds'
    BEGIN
        SELECT ISNULL((
            SELECT CAST(c.Id AS VARCHAR(36)) AS Id, c.Ma, c.TenGoi, c.MucCongMin, x.MucDuAn, ISNULL(x.SoNguoi, 0) AS SoNguoi
            FROM dbo.DM_CONGVIEC c
            OUTER APPLY (SELECT COUNT(DISTINCT n.Id) AS SoNguoi,
                                (SELECT TOP 1 v2.MucCong FROM dbo.NHANSUCHINHLY n2 JOIN dbo.NHANSUCHINHLY_CONGVIEC v2 ON v2.NhanSuChinhLyId = n2.Id AND v2.IsDeleted = 0
                                 WHERE n2.DuAnId = @DuAnId AND n2.IsDeleted = 0 AND v2.CongViecId = c.Id AND v2.MucCong IS NOT NULL GROUP BY v2.MucCong ORDER BY COUNT(*) DESC, v2.MucCong DESC) AS MucDuAn
                         FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                         WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND v.CongViecId = c.Id) x
            WHERE c.IsDeleted = 0
            ORDER BY CASE WHEN ISNULL(x.SoNguoi, 0) > 0 THEN 0 ELSE 1 END, ISNULL(x.SoNguoi, 0) DESC, c.TenGoi FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- tìm hồ sơ công ty chưa ở dự án (thêm từ công ty) ---------- */
    IF @iLenh = 'ns-tim'
    BEGIN
        DECLARE @Tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N'');
        IF @Tim IS NULL OR LEN(@Tim) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
        DECLARE @TimSo NVARCHAR(200) = CASE WHEN @Tim NOT LIKE N'%[^0-9 .+-]%' THEN dbo.fn_CL_NS_ChuanSo(@Tim, 'SDT') END;
        SELECT ISNULL((
            SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.MaNhanSu AS Ma, t.HoTen, t.CCCD, t.SoDienThoai AS SDT, pb.TenGoi AS PhongBan,
                   (SELECT TOP 1 d.MaDuAn FROM dbo.NHANSUCHINHLY n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId
                    WHERE n.NhanSuId = t.Id AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) AS DuAnGanNhat
            FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
            WHERE ISNULL(t.IsDeleted, 0) = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.Id AND n.IsDeleted = 0)
              AND (t.HoTen LIKE N'%' + @Tim + N'%' COLLATE Latin1_General_CI_AI OR t.MaNhanSu LIKE N'%' + @Tim + N'%' COLLATE Latin1_General_CI_AI
                   OR (@TimSo IS NOT NULL AND LEN(@TimSo) >= 3 AND (dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD') LIKE '%' + @TimSo + '%' OR dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT') LIKE '%' + @TimSo + '%')))
            ORDER BY t.HoTen FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- TỔ: thêm / đổi tên / tổ trưởng / thứ tự ---------- */
    IF @iLenh = 'to-luu'
    BEGIN
        DECLARE @ToIdL UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')),
                @TenL NVARCHAR(100) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.TenTo'), 100))), N''),
                @TtL UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId')),
                @TtuL INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.ThuTu'));
        IF @TenL IS NULL THROW 52010, N'Nhập tên tổ.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND TenTo = @TenL COLLATE Latin1_General_CI_AI AND Id <> ISNULL(@ToIdL, '00000000-0000-0000-0000-000000000000'))
            THROW 52011, N'Dự án đã có tổ cùng tên.', 1;
        IF @TtL IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TtL AND IsDeleted = 0)
            THROW 52012, N'Tổ trưởng phải là người trong nhân lực dự án.', 1;
        IF @ToIdL IS NULL
        BEGIN
            SET @ToIdL = NEWID();
            INSERT dbo.CL_DUAN_TO (Id, DuAnId, TenTo, ToTruongId, ThuTu, NguoiTao, NgaySua, NguoiSua)
            VALUES (@ToIdL, @DuAnId, @TenL, @TtL, ISNULL(@TtuL, ISNULL((SELECT MAX(ThuTu) FROM dbo.CL_DUAN_TO WHERE DuAnId = @DuAnId), 0) + 1), @u, GETDATE(), @u);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToIdL AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
            UPDATE dbo.CL_DUAN_TO SET TenTo = @TenL, ToTruongId = @TtL, ThuTu = ISNULL(@TtuL, ThuTu), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @ToIdL;
        END
        -- tổ trưởng tự vào tổ của mình nếu chưa có tổ
        IF @TtL IS NOT NULL
            INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
            SELECT TOP 1 n.Id, @ToIdL, @u FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = @TtL AND n.IsDeleted = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO_NGUOI x WHERE x.NhanSuChinhLyId = n.Id) ORDER BY n.NgayTao DESC;
        SELECT (SELECT CAST(@ToIdL AS VARCHAR(36)) AS Id, @TenL AS TenTo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'to-xoa'
    BEGIN
        DECLARE @ToX UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @LanX UNIQUEIDENTIFIER = NEWID();
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToX AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
        SELECT @LanX, @DuAnId, 'TO', tn.NhanSuChinhLyId, CAST(@ToX AS VARCHAR(36)), NULL, N'Xoá tổ', @u FROM dbo.CL_DUAN_TO_NGUOI tn WHERE tn.ToId = @ToX;
        DELETE dbo.CL_DUAN_TO_NGUOI WHERE ToId = @ToX;
        INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, RowId, MoTa, Nguoi)
        SELECT @LanX, @DuAnId, 'TOXOA', @ToX, N'Xoá tổ «' + TenTo + N'»', @u FROM dbo.CL_DUAN_TO WHERE Id = @ToX;
        UPDATE dbo.CL_DUAN_TO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @ToX;
        COMMIT;
        SELECT (SELECT CAST(@LanX AS VARCHAR(36)) AS LanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- HÀNG LOẠT: tổ · nơi làm việc · hệ số · bỏ khỏi dự án (một lần, có nhật ký phục hồi) ---------- */
    IF @iLenh = 'hl'
    BEGIN
        DECLARE @Kieu VARCHAR(10) = JSON_VALUE(@j, '$.Kieu'), @Lan UNIQUEIDENTIFIER = NEWID(), @So INT = 0, @BoQua INT = 0;
        CREATE TABLE #s (NclId UNIQUEIDENTIFIER PRIMARY KEY);
        IF ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.TatCa')), 0) = 1
            INSERT #s SELECT NclId FROM #f;
        ELSE
            INSERT #s SELECT DISTINCT b.NclId FROM OPENJSON(@j, '$.NclIds') x JOIN #b b ON b.NclId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
        IF NOT EXISTS (SELECT 1 FROM #s) THROW 52020, N'Chưa chọn người nào.', 1;
        SET XACT_ABORT ON;

        IF @Kieu = 'to'
        BEGIN
            DECLARE @ToH UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.ToId'), ''));
            IF @ToH IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToH AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
            BEGIN TRAN;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'TO', s.NclId, CAST(b.ToId AS VARCHAR(36)), CAST(@ToH AS VARCHAR(36)),
                   CASE WHEN @ToH IS NULL THEN N'Bỏ tổ' ELSE N'Chuyển tổ «' + (SELECT TenTo FROM dbo.CL_DUAN_TO WHERE Id = @ToH) + N'»' END, @u
            FROM #s s JOIN #b b ON b.NclId = s.NclId WHERE ISNULL(CAST(b.ToId AS VARCHAR(36)), '') <> ISNULL(CAST(@ToH AS VARCHAR(36)), '');
            SET @So = @@ROWCOUNT;
            DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.NclId = tn.NhanSuChinhLyId;
            IF @ToH IS NOT NULL
                INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua) SELECT l.NclId, @ToH, @u FROM dbo.CL_NHANLUC_LS l WHERE l.LanId = @Lan;
            COMMIT;
        END
        ELSE IF @Kieu = 'heso'
        BEGIN
            DECLARE @Ot FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.HeSoOT')), @Cn FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.HeSoCN'));
            IF @Ot IS NULL AND @Cn IS NULL THROW 52021, N'Nhập hệ số OT hoặc hệ số CN.', 1;
            IF (@Ot IS NOT NULL AND (@Ot < 1 OR @Ot > 5)) OR (@Cn IS NOT NULL AND (@Cn < 1 OR @Cn > 5)) THROW 52022, N'Hệ số OT / CN phải từ 1 đến 5.', 1;
            BEGIN TRAN;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'HESO', s.NclId,
                   ISNULL(CONVERT(VARCHAR(30), b.HeSoOT), '') + '|' + ISNULL(CONVERT(VARCHAR(30), b.HeSoCN), ''),
                   ISNULL(CONVERT(VARCHAR(30), ISNULL(@Ot, b.HeSoOT)), '') + '|' + ISNULL(CONVERT(VARCHAR(30), ISNULL(@Cn, b.HeSoCN)), ''), N'Hệ số OT / CN', @u
            FROM #s s JOIN #b b ON b.NclId = s.NclId
            WHERE (@Ot IS NOT NULL AND ISNULL(b.HeSoOT, -1) <> @Ot) OR (@Cn IS NOT NULL AND ISNULL(b.HeSoCN, -1) <> @Cn);
            SET @So = @@ROWCOUNT;
            UPDATE n SET HeSoOT = ISNULL(@Ot, n.HeSoOT), HeSoCN = ISNULL(@Cn, n.HeSoCN), NgaySua = GETDATE(), NguoiSua = @u50
            FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.NclId = n.Id;
            COMMIT;
        END
        ELSE IF @Kieu = 'noi'
        BEGIN
            DECLARE @Noi UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NoiLamViecId')),
                    @Thay BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.ThayNoi')), 0);
            IF @Noi IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_NOILAMVIECCHINHLY WHERE Id = @Noi AND IsDeleted = 0) THROW 52023, N'Chọn nơi làm việc hợp lệ.', 1;
            BEGIN TRAN;
            IF @Thay = 1
            BEGIN
                INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, RowId, Cu, MoTa, Nguoi)
                SELECT @Lan, @DuAnId, 'NOI-', v.NhanSuChinhLyId, v.Id, CAST(v.NoiLamViecId AS VARCHAR(36)), N'Bỏ nơi cũ', @u
                FROM #s s JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = s.NclId AND v.IsDeleted = 0 AND v.NoiLamViecId <> @Noi;
                UPDATE v SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50
                FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.Kieu = 'NOI-' AND l.RowId = v.Id;
            END
            DECLARE @Them TABLE (RowId UNIQUEIDENTIFIER, NclId UNIQUEIDENTIFIER);
            INSERT @Them SELECT NEWID(), s.NclId FROM #s s
            WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v WHERE v.NhanSuChinhLyId = s.NclId AND v.NoiLamViecId = @Noi AND v.IsDeleted = 0);
            INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
            SELECT RowId, NclId, @Noi, GETDATE(), @u50, GETDATE(), @u50, 0 FROM @Them;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, RowId, Moi, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'NOI+', NclId, RowId, CAST(@Noi AS VARCHAR(36)), N'Nơi «' + (SELECT TenGoi FROM dbo.DM_NOILAMVIECCHINHLY WHERE Id = @Noi) + N'»', @u FROM @Them;
            SET @So = (SELECT COUNT(DISTINCT NclId) FROM dbo.CL_NHANLUC_LS WHERE LanId = @Lan);
            COMMIT;
        END
        ELSE IF @Kieu = 'bo'
        BEGIN
            -- chỉ bỏ người CHƯA có chấm công ở dự án (đã có công → giữ để bảng công / tiền công không mất người)
            BEGIN TRAN;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, MoTa, Nguoi)
            SELECT @Lan, @DuAnId, 'BO', s.NclId, N'Bỏ khỏi nhân lực dự án', @u
            FROM #s s JOIN #b b ON b.NclId = s.NclId
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = b.NhanSuId AND c.IsDeleted = 0);
            SET @So = @@ROWCOUNT;
            SET @BoQua = (SELECT COUNT(*) FROM #s) - @So;
            UPDATE n SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50
            FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @Lan AND l.Kieu = 'BO' AND l.NclId = n.Id;
            COMMIT;
        END
        ELSE BEGIN; THROW 52024, N'Thao tác hàng loạt không hợp lệ.', 1; END

        SELECT (SELECT CASE WHEN @So > 0 THEN CAST(@Lan AS VARCHAR(36)) END AS LanId, @So AS So, @BoQua AS BoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THÊM hồ sơ có sẵn của công ty vào dự án ---------- */
    IF @iLenh = 'them'
    BEGIN
        DECLARE @LanT UNIQUEIDENTIFIER = NEWID(), @ToT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(JSON_VALUE(@j, '$.ToId'), ''));
        IF @ToT IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO WHERE Id = @ToT AND DuAnId = @DuAnId AND IsDeleted = 0) THROW 52013, N'Không tìm thấy tổ.', 1;
        DECLARE @NsT TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, NclId UNIQUEIDENTIFIER);
        INSERT @NsT SELECT DISTINCT t.Id, NEWID() FROM OPENJSON(@j, '$.NhanSuIds') x JOIN dbo.THONGTINNHANSU t ON t.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) AND ISNULL(t.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = t.Id AND n.IsDeleted = 0);
        IF NOT EXISTS (SELECT 1 FROM @NsT) THROW 52025, N'Những người đã chọn đều đã ở dự án.', 1;
        -- tổ (phòng ban) + nơi làm việc theo số đông dự án — cùng cách Phân bổ nhanh
        DECLARE @PbT UNIQUEIDENTIFIER = (SELECT TOP 1 PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC);
        DECLARE @NlvT UNIQUEIDENTIFIER = (SELECT TOP 1 v.NoiLamViecId FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_NOILAMVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
                                          WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 GROUP BY v.NoiLamViecId ORDER BY COUNT(*) DESC);
        SET XACT_ABORT ON;
        BEGIN TRAN;
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT m.NclId, @DuAnId, ISNULL(@PbT, t.PhongBanId), m.NhanSuId, GETDATE(), @u50, GETDATE(), @u50, 0 FROM @NsT m JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId;
        IF @NlvT IS NOT NULL
            INSERT dbo.NHANSUCHINHLY_NOILAMVIEC (Id, NhanSuChinhLyId, NoiLamViecId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
            SELECT NEWID(), m.NclId, @NlvT, GETDATE(), @u50, GETDATE(), @u50, 0 FROM @NsT m;
        IF @ToT IS NOT NULL INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua) SELECT NclId, @ToT, @u FROM @NsT;
        INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Moi, MoTa, Nguoi) SELECT @LanT, @DuAnId, 'THEM', NclId, CAST(@ToT AS VARCHAR(36)), N'Thêm vào dự án', @u FROM @NsT;
        COMMIT;
        SELECT (SELECT CAST(@LanT AS VARCHAR(36)) AS LanId, (SELECT COUNT(*) FROM @NsT) AS So FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DÁN DANH SÁCH (Excel): xem trước ---------- */
    IF @iLenh IN ('dan-xem', 'dan-luu')
    BEGIN
        CREATE TABLE #d (STT INT PRIMARY KEY, HoTen NVARCHAR(200), CCCD VARCHAR(20), SDT VARCHAR(20), NoiO NVARCHAR(500), TenTo NVARCHAR(100),
                         KQ VARCHAR(10), LyDo NVARCHAR(300), NhanSuId UNIQUEIDENTIFIER, TenCu NVARCHAR(400), ToId UNIQUEIDENTIFIER);
        INSERT #d (STT, HoTen, CCCD, SDT, NoiO, TenTo)
        SELECT TOP 2000 CAST(x.[key] AS INT) + 1,
               dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(x.value, '$.HoTen'), 200)),
               dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(x.value, '$.CCCD')),
               dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(x.value, '$.SDT')),
               NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(x.value, '$.NoiO'), 500))), N''),
               NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(x.value, '$.To'), 100))), N'')
        FROM OPENJSON(@j, '$.Dong') x ORDER BY CAST(x.[key] AS INT);
        IF NOT EXISTS (SELECT 1 FROM #d) THROW 52030, N'Chưa có dòng nào.', 1;
        -- kiểm dạng (cùng quy tắc dact-themnld)
        UPDATE #d SET KQ = 'LOI', LyDo = N'Thiếu họ và tên đầy đủ' WHERE LEN(ISNULL(HoTen, N'')) < 4 OR CHARINDEX(N' ', HoTen) = 0;
        UPDATE #d SET KQ = 'LOI', LyDo = N'SĐT phải 10–11 số' WHERE KQ IS NULL AND SDT IS NOT NULL AND LEN(SDT) NOT BETWEEN 10 AND 11;
        UPDATE #d SET KQ = 'LOI', LyDo = N'CCCD phải 12 số (CMND 9 số)' WHERE KQ IS NULL AND CCCD IS NOT NULL AND LEN(CCCD) NOT IN (9, 12);
        UPDATE d SET KQ = 'LOI', LyDo = N'Trùng CCCD với dòng ' + CAST(x.STT AS NVARCHAR(10)) FROM #d d JOIN #d x ON x.CCCD = d.CCCD AND x.STT < d.STT WHERE d.KQ IS NULL AND d.CCCD IS NOT NULL;
        UPDATE d SET KQ = 'LOI', LyDo = N'Trùng SĐT với dòng ' + CAST(x.STT AS NVARCHAR(10)) FROM #d d JOIN #d x ON x.SDT = d.SDT AND x.STT < d.STT WHERE d.KQ IS NULL AND d.SDT IS NOT NULL;
        -- khớp hồ sơ sẵn có: CCCD → SĐT (đúng 1 hồ sơ) → (không số) trùng tên trong dự án
        UPDATE d SET NhanSuId = t.Id, TenCu = t.HoTen FROM #d d
        CROSS APPLY (SELECT TOP 1 Id, HoTen FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = d.CCCD ORDER BY NgayTao) t
        WHERE d.KQ IS NULL AND d.CCCD IS NOT NULL;
        UPDATE d SET KQ = CASE WHEN s.So > 1 OR d.CCCD IS NOT NULL THEN 'LOI' END,
                     LyDo = CASE WHEN s.So > 1 OR d.CCCD IS NOT NULL THEN N'SĐT đã thuộc hồ sơ «' + s.Ten + N'»' + CASE WHEN d.CCCD IS NOT NULL THEN N' (CCCD khác)' ELSE N' và người khác' END END,
                     NhanSuId = CASE WHEN s.So = 1 AND d.CCCD IS NULL THEN s.Id END, TenCu = CASE WHEN s.So = 1 AND d.CCCD IS NULL THEN s.Ten END
        FROM #d d CROSS APPLY (SELECT COUNT(*) So, MIN(CAST(Id AS VARCHAR(36))) Id, MIN(HoTen) Ten FROM dbo.THONGTINNHANSU
                               WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = d.SDT) s
        WHERE d.KQ IS NULL AND d.NhanSuId IS NULL AND d.SDT IS NOT NULL AND s.So > 0;
        UPDATE d SET NhanSuId = t.Id, TenCu = t.HoTen FROM #d d
        CROSS APPLY (SELECT TOP 1 tt.Id, tt.HoTen FROM dbo.NHANSUCHINHLY n JOIN dbo.THONGTINNHANSU tt ON tt.Id = n.NhanSuId AND ISNULL(tt.IsDeleted, 0) = 0
                     WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND dbo.fn_CL_CHAMNHANH_ChuanTen(tt.HoTen) = d.HoTen ORDER BY n.NgayTao) t
        WHERE d.KQ IS NULL AND d.NhanSuId IS NULL AND d.CCCD IS NULL AND d.SDT IS NULL;
        UPDATE d SET KQ = CASE WHEN d.NhanSuId IS NULL THEN 'MOI'
                               WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = d.NhanSuId AND n.IsDeleted = 0) THEN 'DACO'
                               ELSE 'HOSO' END
        FROM #d d WHERE d.KQ IS NULL;
        UPDATE d SET ToId = o.Id FROM #d d JOIN dbo.CL_DUAN_TO o ON o.DuAnId = @DuAnId AND o.IsDeleted = 0 AND o.TenTo = d.TenTo COLLATE Latin1_General_CI_AI;

        IF @iLenh = 'dan-xem'
        BEGIN
            SELECT (SELECT (SELECT COUNT(*) FROM #d WHERE KQ = 'MOI') AS SoMoi, (SELECT COUNT(*) FROM #d WHERE KQ = 'HOSO') AS SoHoSo,
                           (SELECT COUNT(*) FROM #d WHERE KQ = 'DACO') AS SoDaCo, (SELECT COUNT(*) FROM #d WHERE KQ = 'LOI') AS SoLoi,
                           (SELECT COUNT(DISTINCT TenTo) FROM #d WHERE TenTo IS NOT NULL AND ToId IS NULL AND KQ <> 'LOI') AS SoToMoi,
                           JSON_QUERY(ISNULL((SELECT STT, HoTen, CCCD, SDT, TenTo, KQ, LyDo, TenCu, CASE WHEN TenTo IS NOT NULL AND ToId IS NULL THEN 1 ELSE 0 END AS ToMoi
                                              FROM #d ORDER BY STT FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS Dong
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* dan-luu: bỏ qua dòng LOI; dòng DACO chỉ xếp tổ; HOSO / MOI thêm qua dact-themnld (cùng chống trùng + quyền & 2). Tất cả hoặc không. */
        DECLARE @LanD UNIQUEIDENTIFIER = NEWID(), @i INT, @Jd NVARCHAR(MAX), @Kq NVARCHAR(MAX), @Loi NVARCHAR(400);
        DECLARE @R TABLE (Json NVARCHAR(MAX));
        SET XACT_ABORT OFF;
        BEGIN TRY
            BEGIN TRAN;
            -- tổ mới theo tên
            INSERT dbo.CL_DUAN_TO (Id, DuAnId, TenTo, ThuTu, NguoiTao, NgaySua, NguoiSua)
            SELECT NEWID(), @DuAnId, z.TenTo, ISNULL((SELECT MAX(ThuTu) FROM dbo.CL_DUAN_TO WHERE DuAnId = @DuAnId), 0) + ROW_NUMBER() OVER (ORDER BY MIN(z.STT)), @u, GETDATE(), @u
            FROM #d z WHERE z.TenTo IS NOT NULL AND z.ToId IS NULL AND z.KQ <> 'LOI' GROUP BY z.TenTo;
            UPDATE d SET ToId = o.Id FROM #d d JOIN dbo.CL_DUAN_TO o ON o.DuAnId = @DuAnId AND o.IsDeleted = 0 AND o.TenTo = d.TenTo COLLATE Latin1_General_CI_AI WHERE d.ToId IS NULL;
            DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT STT FROM #d WHERE KQ IN ('MOI', 'HOSO') ORDER BY STT;
            OPEN c; FETCH NEXT FROM c INTO @i;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                SELECT @Jd = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, HoTen, CCCD, SDT, NoiO FROM #d WHERE STT = @i FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                DELETE @R;
                BEGIN TRY
                    INSERT @R EXEC dbo.sp_CL_DUAN_CuaToi @iLenh = 'dact-themnld', @iJson = @Jd, @iNguoi = @u;
                END TRY
                BEGIN CATCH
                    SET @Loi = N'Dòng ' + CAST(@i AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
                    THROW 52031, @Loi, 1;
                END CATCH
                SELECT @Kq = Json FROM @R;
                UPDATE #d SET NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Kq, '$.NhanSuId')) WHERE STT = @i;
                FETCH NEXT FROM c INTO @i;
            END
            CLOSE c; DEALLOCATE c;
            -- nhật ký «THEM» cho người mới vào dự án lần này + xếp tổ
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Moi, MoTa, Nguoi)
            SELECT @LanD, @DuAnId, 'THEM', n.Id, CAST(d.ToId AS VARCHAR(36)), N'Dán danh sách', @u
            FROM #d d CROSS APPLY (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = d.NhanSuId AND IsDeleted = 0 ORDER BY NgayTao DESC) n
            WHERE d.KQ IN ('MOI', 'HOSO') AND d.NhanSuId IS NOT NULL;
            INSERT dbo.CL_NHANLUC_LS (LanId, DuAnId, Kieu, NclId, Cu, Moi, MoTa, Nguoi)
            SELECT @LanD, @DuAnId, 'TO', n.Id, CAST(tn.ToId AS VARCHAR(36)), CAST(d.ToId AS VARCHAR(36)), N'Dán danh sách — xếp tổ', @u
            FROM #d d CROSS APPLY (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = d.NhanSuId AND IsDeleted = 0 ORDER BY NgayTao DESC) n
            LEFT JOIN dbo.CL_DUAN_TO_NGUOI tn ON tn.NhanSuChinhLyId = n.Id
            WHERE d.KQ IN ('MOI', 'HOSO', 'DACO') AND d.ToId IS NOT NULL AND d.NhanSuId IS NOT NULL AND ISNULL(tn.ToId, '00000000-0000-0000-0000-000000000000') <> d.ToId;
            DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanD AND l.Kieu = 'TO' AND l.NclId = tn.NhanSuChinhLyId;
            INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
            SELECT l.NclId, TRY_CONVERT(UNIQUEIDENTIFIER, l.Moi), @u FROM dbo.CL_NHANLUC_LS l WHERE l.LanId = @LanD AND l.Kieu = 'TO';
            COMMIT;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK;
            IF CURSOR_STATUS('local', 'c') >= -1 BEGIN BEGIN TRY CLOSE c; END TRY BEGIN CATCH END CATCH; DEALLOCATE c; END;
            THROW;
        END CATCH
        SELECT (SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS WHERE LanId = @LanD) THEN CAST(@LanD AS VARCHAR(36)) END AS LanId,
                       (SELECT COUNT(*) FROM #d WHERE KQ = 'MOI') AS SoMoi, (SELECT COUNT(*) FROM #d WHERE KQ = 'HOSO') AS SoHoSo,
                       (SELECT COUNT(*) FROM #d WHERE KQ = 'DACO') AS SoDaCo, (SELECT COUNT(*) FROM #d WHERE KQ = 'LOI') AS SoBoQua
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- LỊCH SỬ theo lần ---------- */
    IF @iLenh = 'ls'
    BEGIN
        SELECT ISNULL((SELECT TOP 40 CAST(l.LanId AS VARCHAR(36)) AS LanId, MIN(l.Kieu) AS Kieu, MAX(l.MoTa) AS MoTa, COUNT(DISTINCT l.NclId) AS SoNguoi,
                              MAX(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), MAX(l.Ngay), 120) AS Ngay, CAST(MAX(CAST(l.DaPhucHoi AS INT)) AS BIT) AS DaPhucHoi
                       FROM dbo.CL_NHANLUC_LS l WHERE l.DuAnId = @DuAnId GROUP BY l.LanId ORDER BY MAX(l.Ngay) DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- PHỤC HỒI một lần ---------- */
    IF @iLenh = 'phuchoi'
    BEGIN
        DECLARE @LanP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.LanId'));
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS WHERE LanId = @LanP AND DuAnId = @DuAnId) THROW 52040, N'Không tìm thấy lần thao tác.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS WHERE LanId = @LanP AND DaPhucHoi = 1) THROW 52041, N'Lần này đã được phục hồi.', 1;
        -- lần sau đã đụng cùng người cùng loại → phục hồi lần sau trước
        IF EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS a JOIN dbo.CL_NHANLUC_LS b ON b.DuAnId = a.DuAnId AND b.NclId = a.NclId AND b.Id > a.Id AND b.DaPhucHoi = 0 AND b.LanId <> a.LanId
                   AND (b.Kieu = a.Kieu OR (a.Kieu IN ('NOI+', 'NOI-') AND b.Kieu IN ('NOI+', 'NOI-')) OR b.Kieu = 'BO' OR a.Kieu IN ('THEM', 'BO'))
                   WHERE a.LanId = @LanP)
            THROW 52042, N'Có người của lần này đã được sửa ở lần sau — phục hồi lần sau trước.', 1;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        -- tổ
        DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'TO' AND l.NclId = tn.NhanSuChinhLyId;
        INSERT dbo.CL_DUAN_TO_NGUOI (NhanSuChinhLyId, ToId, NguoiSua)
        SELECT l.NclId, TRY_CONVERT(UNIQUEIDENTIFIER, l.Cu), @u FROM dbo.CL_NHANLUC_LS l WHERE l.LanId = @LanP AND l.Kieu = 'TO' AND TRY_CONVERT(UNIQUEIDENTIFIER, l.Cu) IS NOT NULL;
        UPDATE o SET IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @u FROM dbo.CL_DUAN_TO o JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'TOXOA' AND l.RowId = o.Id;
        -- hệ số
        UPDATE n SET HeSoOT = TRY_CONVERT(FLOAT, NULLIF(LEFT(l.Cu, CHARINDEX('|', l.Cu) - 1), '')), HeSoCN = TRY_CONVERT(FLOAT, NULLIF(SUBSTRING(l.Cu, CHARINDEX('|', l.Cu) + 1, 30), '')),
                     NgaySua = GETDATE(), NguoiSua = @u50
        FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'HESO' AND l.NclId = n.Id;
        -- nơi làm việc
        UPDATE v SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'NOI+' AND l.RowId = v.Id;
        UPDATE v SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @u50 FROM dbo.NHANSUCHINHLY_NOILAMVIEC v JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'NOI-' AND l.RowId = v.Id;
        -- bỏ khỏi dự án → đưa lại
        UPDATE n SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @u50 FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'BO' AND l.NclId = n.Id;
        -- thêm → bỏ lại (chỉ khi chưa có chấm công)
        IF EXISTS (SELECT 1 FROM dbo.CL_NHANLUC_LS l JOIN dbo.NHANSUCHINHLY n ON n.Id = l.NclId
                   WHERE l.LanId = @LanP AND l.Kieu = 'THEM' AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = n.NhanSuId AND c.IsDeleted = 0))
            THROW 52043, N'Có người thêm ở lần này đã có chấm công — không phục hồi được.', 1;
        UPDATE n SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u50 FROM dbo.NHANSUCHINHLY n JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'THEM' AND l.NclId = n.Id;
        DELETE tn FROM dbo.CL_DUAN_TO_NGUOI tn JOIN dbo.CL_NHANLUC_LS l ON l.LanId = @LanP AND l.Kieu = 'THEM' AND l.NclId = tn.NhanSuChinhLyId;
        UPDATE dbo.CL_NHANLUC_LS SET DaPhucHoi = 1 WHERE LanId = @LanP;
        COMMIT;
        SELECT (SELECT CAST(@LanP AS VARCHAR(36)) AS LanId, 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    THROW 52099, N'Lệnh không hợp lệ.', 1;
END
GO
/* PHỤC HỒI:
   1) chạy _saoluu_sp_CL_NHANLUC_truoc_16-12.sql
   2) DELETE dbo.PHANQUYEN WHERE ControllerName = 'chamcongchinhly_chamthaycontroller'; DELETE dbo.SYS_MENU WHERE ControllerName = 'chamcongchinhly_chamthaycontroller';
   3) DROP PROCEDURE dbo.sp_CL_CHAMTHAY; DROP FUNCTION dbo.fn_CL_CHAMTHAY_Ds, dbo.fn_CL_CHAMTHAY_Khoa, dbo.fn_CL_CHAMTHAY_Nguoi, dbo.fn_CL_CHAMTHAY_MayGhi;
   4) giữ bảng CL_CHAMTHAY làm lịch sử (muốn xoá: ALTER SECURITY POLICY dbo.pol_DaDonVi_DuAn_BoSung DROP FILTER PREDICATE ON dbo.CL_CHAMTHAY; DROP TABLE dbo.CL_CHAMTHAY). */

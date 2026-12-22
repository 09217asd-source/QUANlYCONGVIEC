/* 09/12/2026 — Quản lý sản lượng: luôn hiện người lao động để người quản lý NHẬP THAY (dù người lao động có tự khai hay không)
   Chủ dự án: «trong tab này, mục tiêu là nhập sản lượng cho lao động, dù người lao động có nhập hay không, phải hiển thị nếu cần thiết người quản lý nhập thay»
   Sửa sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging (vá tại chỗ, idempotent, dấu «09/12 NHAPTHAY»):
     (1) Không chọn nơi làm việc (@iNoiLamViecId NULL) → khớp chấm công «chưa gán nơi» (trước so «= NULL» không bao giờ đúng → mất dữ liệu đã chấm)
     (2) Người CHƯA được gán sẵn công việc (NHANSUCHINHLY_CONGVIEC trống) → vẫn có dòng: việc người đó từng chấm ở dự án (90 ngày)
         → việc cả dự án đã chấm 30 ngày gần nhất → việc phân công cho người khác trong dự án. Dòng thêm IsHienThiXoa = 0 (như việc phân công chưa chấm).
   Không đổi dữ liệu, chỉ đổi cách đọc. Sao lưu định nghĩa cũ: _bk_SP_NHAPTHAY_20261209.
   Đã chạy: DEV 09/12/2026 ✓ (thử: người chưa gán việc + chưa gán nơi → có dòng; dự án thường không đổi) · PROD 09/12/2026 ✓ (md5 7ddee02f khớp DEV)
   Phục hồi: EXEC(SELECT TOP 1 DinhNghia FROM _bk_SP_NHAPTHAY_20261209 ORDER BY Id) — đổi CREATE → ALTER trước khi EXEC. */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SP_NHAPTHAY_20261209') IS NULL
    CREATE TABLE dbo._bk_SP_NHAPTHAY_20261209 (Id INT IDENTITY PRIMARY KEY, TenSP SYSNAME, DinhNghia NVARCHAR(MAX), ThoiGian DATETIME DEFAULT GETDATE());
GO
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging'));
IF @d IS NULL THROW 51000, N'Không thấy SP', 1;
IF CHARINDEX(N'09/12 NHAPTHAY', @d) > 0 BEGIN PRINT N'Đã vá — bỏ qua'; RETURN; END
INSERT dbo._bk_SP_NHAPTHAY_20261209 (TenSP, DinhNghia) VALUES (N'sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging', @d);

DECLARE @a1 NVARCHAR(400) = N'AND cc.NoiLamViecId = @iNoiLamViecId';
DECLARE @a2 NVARCHAR(400) = N'-- 05/12: mỗi việc một dòng;';
IF (LEN(@d) - LEN(REPLACE(@d, @a1, N''))) / LEN(@a1) <> 1 THROW 51001, N'Mốc 1 không đúng 1 lần', 1;
IF (LEN(@d) - LEN(REPLACE(@d, @a2, N''))) / LEN(@a2) <> 1 THROW 51002, N'Mốc 2 không đúng 1 lần', 1;

SET @d = REPLACE(@d, @a1, N'AND (cc.NoiLamViecId = @iNoiLamViecId OR (@iNoiLamViecId IS NULL AND cc.NoiLamViecId IS NULL))   -- 09/12 NHAPTHAY: không chọn nơi → chấm công «chưa gán nơi»');

SET @d = REPLACE(@d, @a2, N'-- 3.3. 09/12 NHAPTHAY: người chưa có việc nào → vẫn có dòng để người quản lý nhập thay
    --   a) việc người đó từng chấm ở dự án (90 ngày)  b) việc cả dự án đã chấm 30 ngày  c) việc phân công cho người khác trong dự án
    IF EXISTS (SELECT 1 FROM #TEMP_NHANSU n WHERE NOT EXISTS (SELECT 1 FROM #TEMP_CONGVIEC t WHERE t.NhanSuChinhLyId = n.NhanSuChinhLyId))
    BEGIN
        DECLARE @nt_Tu DATE = DATEADD(DAY, -90, CAST(ISNULL(@iNgayChamCong, GETDATE()) AS DATE)), @nt_Den DATE = DATEADD(DAY, 1, CAST(ISNULL(@iNgayChamCong, GETDATE()) AS DATE));
        ;WITH x AS (
            SELECT n.NhanSuChinhLyId, ct.CongViecId, ct.DinhMuc, ct.MucCong, ct.DonVi, ct.DonVi_GioCong,
                   ROW_NUMBER() OVER (PARTITION BY n.NhanSuChinhLyId, ct.CongViecId ORDER BY c.NgayChamCong DESC, ct.Id DESC) AS rn
            FROM #TEMP_NHANSU n
            JOIN CHAMCONGNHANSUCHINHLY c ON c.NhanSuId = n.NhanSuId AND c.DuAnId = n.DuAnId AND c.IsDeleted <> 1 AND c.NgayChamCong >= @nt_Tu AND c.NgayChamCong < @nt_Den
            JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC ct ON ct.ChamCongId = c.Id AND ct.IsDeleted <> 1 AND ct.CongViecId IS NOT NULL
            WHERE NOT EXISTS (SELECT 1 FROM #TEMP_CONGVIEC t WHERE t.NhanSuChinhLyId = n.NhanSuChinhLyId))
        INSERT INTO #TEMP_CONGVIEC (NhanSuChinhLyId, CongViecId, DinhMuc, MucCong, DonVi, DonVi_GioCong, ThuTu, IsHienThiXoa)
        SELECT NhanSuChinhLyId, CongViecId, DinhMuc, MucCong, DonVi, DonVi_GioCong, 3, CAST(0 AS BIT) FROM x WHERE rn = 1;

        DECLARE @nt_Cv TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, DinhMuc NVARCHAR(255), MucCong FLOAT, DonVi FLOAT, DonVi_GioCong FLOAT);
        ;WITH y AS (
            SELECT ct.CongViecId, ct.DinhMuc, ct.MucCong, ct.DonVi, ct.DonVi_GioCong, ROW_NUMBER() OVER (PARTITION BY ct.CongViecId ORDER BY c.NgayChamCong DESC, ct.Id DESC) AS rn
            FROM CHAMCONGNHANSUCHINHLY c JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC ct ON ct.ChamCongId = c.Id AND ct.IsDeleted <> 1 AND ct.CongViecId IS NOT NULL
            WHERE c.DuAnId = @iDuAnId AND c.IsDeleted <> 1 AND c.NgayChamCong >= DATEADD(DAY, -30, @nt_Den) AND c.NgayChamCong < @nt_Den)
        INSERT @nt_Cv SELECT CongViecId, DinhMuc, MucCong, DonVi, DonVi_GioCong FROM y WHERE rn = 1;
        IF NOT EXISTS (SELECT 1 FROM @nt_Cv)
        BEGIN
            ;WITH z AS (
                SELECT nscv.CongViecId, nscv.DinhMuc, nscv.MucCong, nscv.DonVi, nscv.DonVi_GioCong, ROW_NUMBER() OVER (PARTITION BY nscv.CongViecId ORDER BY nscv.Id) AS rn
                FROM NHANSUCHINHLY_CONGVIEC nscv JOIN NHANSUCHINHLY n2 ON n2.Id = nscv.NhanSuChinhLyId AND n2.DuAnId = @iDuAnId AND n2.IsDeleted <> 1
                WHERE nscv.IsDeleted <> 1 AND nscv.CongViecId IS NOT NULL)
            INSERT @nt_Cv SELECT CongViecId, DinhMuc, MucCong, DonVi, DonVi_GioCong FROM z WHERE rn = 1;
        END

        INSERT INTO #TEMP_CONGVIEC (NhanSuChinhLyId, CongViecId, DinhMuc, MucCong, DonVi, DonVi_GioCong, ThuTu, IsHienThiXoa)
        SELECT n.NhanSuChinhLyId, v.CongViecId, v.DinhMuc, v.MucCong, v.DonVi, v.DonVi_GioCong, 4, CAST(0 AS BIT)
        FROM #TEMP_NHANSU n CROSS JOIN @nt_Cv v
        WHERE NOT EXISTS (SELECT 1 FROM #TEMP_CONGVIEC t WHERE t.NhanSuChinhLyId = n.NhanSuChinhLyId);
    END

    ' + @a2);

-- CREATE → ALTER đúng chỗ khai báo (bỏ qua chữ «Create date» trong chú thích đầu SP)
DECLARE @q INT = CHARINDEX(N'[dbo].[sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging]', @d);
IF @q = 0 THROW 51003, N'Không thấy tên SP trong định nghĩa', 1;
DECLARE @s NVARCHAR(MAX) = LEFT(@d, @q - 1), @i INT;
SET @i = CHARINDEX(N'ETAERC', REVERSE(UPPER(@s)));
IF @i = 0 THROW 51004, N'Không thấy CREATE', 1;
DECLARE @p INT = DATALENGTH(@s) / 2 - @i - 4;
IF UPPER(SUBSTRING(@d, @p, 6)) <> N'CREATE' THROW 51005, N'Vị trí CREATE sai', 1;
SET @d = STUFF(@d, @p, 6, N'ALTER');
EXEC (@d);
PRINT N'Đã vá sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging';
GO

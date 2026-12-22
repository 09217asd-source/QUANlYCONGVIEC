/* ============================================================================
   O2 — tạo 3 phòng ban + bố trí nhân sự + miễn điểm danh Ban Giám đốc (14/12/2026)
   Chủ dự án: «Tìm đơn vị Cổ phần O2. Tạo thêm 3 Phòng: Ban Giám đốc, Phòng Kỹ thuật, Phòng Hành chính. Bố trí Dư Đăng Long,
   Tăng Thị Thanh Hường, Ceo vào Giám đốc. Những thành phần còn lại add vào Phòng Kỹ thuật. … Ban Giám đốc … không cần điểm danh.»

   Đơn vị: CÔNG TY CỔ PHẦN CÔNG NGHỆ O2 VIỆT NAM (2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B).
   1. Phòng ban qua sp_DM_Chung 'luu' (cùng đường màn Danh mục dùng chung › Phòng ban, nhật ký DM_CHUNG_LS); có rồi thì dùng lại.
   2. Ban Giám đốc: tài khoản longdd, huongttt (hồ sơ O2) + ceo (hồ sơ HINOVA → quan hệ làm việc phụ ở O2 qua sp_HR_NhanSu_DonVi
      DENGHI → DUYET → SUA, loại «Không trả lương» để không phát sinh lương O2).
      Phòng Kỹ thuật: mọi hồ sơ O2 còn lại ĐANG LÀM (người đã nghỉ giữ nguyên). Phòng Hành chính: trống.
      Đổi ở hồ sơ (THONGTINNHANSU) + tài khoản O2 (TAIKHOAN) + quan hệ chính O2 (HR_NHANSU_DONVI, ghi _LS), rồi sp_HR_NhanSu_LuuVet ghi lịch sử phòng ban.
   3. Cấu hình chung CC_MIEN_DIEMDANH: thêm phòng «Ban Giám đốc» O2 (@KemBgdHinova = 1 thì thêm cả «Ban Giám Đốc» HINOVA).
   Cần chạy cc_mien_diemdanh_14-12.sql + bộ vá trước.
   Sao lưu: dbo._bk_O2_PHONGBAN_20261214. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 14/12/2026 (DEV không có hồ sơ O2 — chỉ tạo phòng + ceo) · PROD 14/12/2026 ✓ (@KemBgdHinova = 0; BGĐ CF74C4F3…, KT F6BEA859…, HC C00E6186…)
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @O2 uniqueidentifier = '2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B', @Ng nvarchar(100) = N'claude:o2-bgd-1412',
        @KemBgdHinova bit = 0,
        @BgdHinova uniqueidentifier = 'F57439EA-AA13-4B8A-A306-7624C8D7E888';
IF NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE Id = @O2 AND ISNULL(IsDeleted, 0) = 0) THROW 50001, N'Không thấy đơn vị O2.', 1;

/* ---------- sao lưu (một lần) ---------- */
IF OBJECT_ID('dbo._bk_O2_PHONGBAN_20261214') IS NULL
BEGIN
    CREATE TABLE dbo._bk_O2_PHONGBAN_20261214 (Bang varchar(30) NOT NULL, Id uniqueidentifier NULL, PhongBanId uniqueidentifier NULL, GiaTri nvarchar(max) NULL, Luc datetime NOT NULL);
    INSERT dbo._bk_O2_PHONGBAN_20261214 SELECT 'THONGTINNHANSU', n.Id, n.PhongBanId, NULL, GETDATE() FROM dbo.THONGTINNHANSU n WHERE n.DonViId = @O2 AND ISNULL(n.IsDeleted, 0) = 0;
    INSERT dbo._bk_O2_PHONGBAN_20261214 SELECT 'TAIKHOAN', a.Id, a.PhongBanId, NULL, GETDATE() FROM dbo.TAIKHOAN a WHERE a.DonViId = @O2 OR LOWER(a.UserName) = 'ceo';
    INSERT dbo._bk_O2_PHONGBAN_20261214 SELECT 'HR_NHANSU_DONVI', q.Id, q.PhongBanId, NULL, GETDATE() FROM dbo.HR_NHANSU_DONVI q WHERE q.DonViId = @O2;
    INSERT dbo._bk_O2_PHONGBAN_20261214 SELECT 'HT_CAUHINH_CHUNG', NULL, NULL, GiaTri, GETDATE() FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_MIEN_DIEMDANH';
END

/* ---------- 1. phòng ban (kiểm trùng theo tên không dấu trong O2) ---------- */
DECLARE @Pb TABLE (Ma nvarchar(50), Ten nvarchar(200), Id uniqueidentifier);
INSERT @Pb (Ma, Ten) VALUES (N'O2-BGD', N'Ban Giám đốc'), (N'O2-KT', N'Phòng Kỹ thuật'), (N'O2-HC', N'Phòng Hành chính');
DECLARE @Ma nvarchar(50), @Ten nvarchar(200), @J nvarchar(max);
DECLARE @Kq TABLE (Kq nvarchar(max));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT Ma, Ten FROM @Pb;
OPEN cu; FETCH NEXT FROM cu INTO @Ma, @Ten;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE DonViId = @O2 AND ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(TenGoi)) COLLATE Latin1_General_CI_AI = @Ten COLLATE Latin1_General_CI_AI)
    BEGIN
        SET @J = (SELECT 'phongban' AS Ma, JSON_QUERY((SELECT CAST(@O2 AS varchar(36)) AS DonViId, @Ma AS Ma, @Ten AS TenGoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        EXEC dbo.sp_DM_Chung @Lenh = 'luu', @Json = @J, @Nguoi = @Ng;
    END
    UPDATE @Pb SET Id = (SELECT TOP 1 Id FROM dbo.DM_PHONGBAN WHERE DonViId = @O2 AND ISNULL(IsDeleted, 0) = 0
                                 AND LTRIM(RTRIM(TenGoi)) COLLATE Latin1_General_CI_AI = @Ten COLLATE Latin1_General_CI_AI ORDER BY NgayTao)
    WHERE Ma = @Ma;
    FETCH NEXT FROM cu INTO @Ma, @Ten;
END
CLOSE cu; DEALLOCATE cu;
DECLARE @BGD uniqueidentifier = (SELECT Id FROM @Pb WHERE Ma = N'O2-BGD'), @KT uniqueidentifier = (SELECT Id FROM @Pb WHERE Ma = N'O2-KT');
IF @BGD IS NULL OR @KT IS NULL THROW 50002, N'Không tạo được phòng ban O2.', 1;

/* ---------- 2. bố trí người (hồ sơ chính O2 đang làm) ---------- */
DECLARE @Ns TABLE (NhanSuId uniqueidentifier PRIMARY KEY, PbMoi uniqueidentifier);
INSERT @Ns (NhanSuId, PbMoi)
SELECT n.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = n.Id AND ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) IN ('longdd', 'huongttt')) THEN @BGD ELSE @KT END
FROM dbo.THONGTINNHANSU n
WHERE n.DonViId = @O2 AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1;

BEGIN TRAN;
    UPDATE n SET PhongBanId = s.PbMoi, NgaySua = GETDATE(), NguoiSua = @Ng
    FROM dbo.THONGTINNHANSU n JOIN @Ns s ON s.NhanSuId = n.Id WHERE ISNULL(n.PhongBanId, '00000000-0000-0000-0000-000000000000') <> s.PbMoi;
    UPDATE a SET PhongBanId = s.PbMoi, NgaySua = GETDATE(), NguoiSua = @Ng
    FROM dbo.TAIKHOAN a JOIN @Ns s ON s.NhanSuId = a.NhanSuId
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND a.DonViId = @O2 AND ISNULL(a.PhongBanId, '00000000-0000-0000-0000-000000000000') <> s.PbMoi;
    DECLARE @LsQ TABLE (QuanHeId uniqueidentifier, NhanSuId uniqueidentifier, Truoc nvarchar(max));
    UPDATE q SET PhongBanId = s.PbMoi, NgaySua = GETDATE(), NguoiSua = @Ng
    OUTPUT inserted.Id, inserted.NhanSuId, N'{"PhongBanId":' + ISNULL(N'"' + CAST(deleted.PhongBanId AS nvarchar(36)) + N'"', N'null') + N'}' INTO @LsQ
    FROM dbo.HR_NHANSU_DONVI q JOIN @Ns s ON s.NhanSuId = q.NhanSuId
    WHERE q.DonViId = @O2 AND q.IsDeleted = 0 AND ISNULL(q.PhongBanId, '00000000-0000-0000-0000-000000000000') <> s.PbMoi;
    INSERT dbo.HR_NHANSU_DONVI_LS (QuanHeId, NhanSuId, DonViId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
    SELECT l.QuanHeId, l.NhanSuId, @O2, 'SUA', l.Truoc, N'{"PhongBanId":"' + CAST(q.PhongBanId AS nvarchar(36)) + N'"}',
           N'Tổ chức lại phòng ban O2 (chủ dự án 14/12/2026)', @Ng
    FROM @LsQ l JOIN dbo.HR_NHANSU_DONVI q ON q.Id = l.QuanHeId;
COMMIT;

/* ---------- 2b. ceo: quan hệ làm việc phụ ở O2, phòng Ban Giám đốc, không trả lương (đường sẵn có sp_HR_NhanSu_DonVi) ---------- */
DECLARE @CeoNs uniqueidentifier = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE LOWER(UserName) = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
IF @CeoNs IS NOT NULL
BEGIN
    DECLARE @Qh uniqueidentifier = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @CeoNs AND DonViId = @O2 AND IsDeleted = 0);
    IF @Qh IS NULL
    BEGIN
        DECLARE @Dn uniqueidentifier;
        SET @J = (SELECT 'DENGHI' AS HanhDong, CAST(@CeoNs AS varchar(36)) AS NhanSuId, CAST(@O2 AS varchar(36)) AS DonViId,
                         N'Ban Giám đốc O2 — chủ dự án 14/12/2026 (claude:o2-bgd-1412)' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
        SET @Dn = TRY_CAST(JSON_VALUE((SELECT TOP 1 Kq FROM @Kq), '$.Id') AS uniqueidentifier);
        SET @J = (SELECT 'DUYET' AS HanhDong, CAST(@Dn AS varchar(36)) AS Id, N'Chủ dự án yêu cầu 14/12/2026' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
        SET @Qh = (SELECT TOP 1 Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @CeoNs AND DonViId = @O2 AND IsDeleted = 0);
    END
    IF @Qh IS NOT NULL AND ISNULL((SELECT PhongBanId FROM dbo.HR_NHANSU_DONVI WHERE Id = @Qh), '00000000-0000-0000-0000-000000000000') <> @BGD
    BEGIN
        SET @J = (SELECT 'SUA' AS HanhDong, CAST(@Qh AS varchar(36)) AS Id, 6 AS LoaiNhanVienId, CAST(@BGD AS varchar(36)) AS PhongBanId,
                         N'Ban Giám đốc O2 (không trả lương tại O2) — chủ dự án 14/12/2026' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
    END
END

/* ---------- 2c. lịch sử phòng ban (hồ sơ + tài khoản) ---------- */
DECLARE @x uniqueidentifier;
DECLARE cl CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId FROM @Ns;
OPEN cl; FETCH NEXT FROM cl INTO @x;
WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_NhanSu_LuuVet @NhanSuId = @x, @Nguoi = @Ng, @Nguon = N'dieu-chinh'; FETCH NEXT FROM cl INTO @x; END
CLOSE cl; DEALLOCATE cl;

/* ---------- 3. miễn điểm danh: thêm phòng Ban Giám đốc O2 (giữ các mục admin đã chọn) ---------- */
DECLARE @Cfg nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_MIEN_DIEMDANH');
IF @Cfg IS NULL OR ISJSON(@Cfg) = 0 SET @Cfg = N'{"Bat":true,"PhongBan":[],"TaiKhoan":[]}';
DECLARE @DsPb nvarchar(max) = (SELECT N'[' + STRING_AGG(N'"' + LOWER(v) + N'"', N',') + N']' FROM (
        SELECT DISTINCT LOWER(CAST(TRY_CAST(j.value AS uniqueidentifier) AS varchar(36))) v FROM OPENJSON(@Cfg, '$.PhongBan') j WHERE TRY_CAST(j.value AS uniqueidentifier) IS NOT NULL
        UNION SELECT LOWER(CAST(@BGD AS varchar(36)))
        UNION SELECT LOWER(CAST(@BgdHinova AS varchar(36))) WHERE @KemBgdHinova = 1 AND EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE Id = @BgdHinova)) x);
SET @Cfg = JSON_MODIFY(@Cfg, '$.PhongBan', JSON_QUERY(@DsPb));
EXEC dbo.sp_HT_CauHinhChung_Luu @iUserName = @Ng, @iKhoa = 'CC_MIEN_DIEMDANH', @iGiaTri = @Cfg;

/* ---------- kết quả ---------- */
SELECT p.Ma, p.Ten, CAST(p.Id AS varchar(36)) Id,
       (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.PhongBanId = p.Id AND ISNULL(n.IsDeleted, 0) = 0) SoHoSo,
       (SELECT COUNT(*) FROM dbo.HR_NHANSU_DONVI q WHERE q.PhongBanId = p.Id AND q.IsDeleted = 0 AND q.IsChinh = 0) SoQuanHePhu
FROM @Pb p;
SELECT a.UserName, CAST(a.Id AS varchar(36)) TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds() m JOIN dbo.TAIKHOAN a ON a.Id = m.TaiKhoanId ORDER BY a.UserName;
GO

/* ============================ PHỤC HỒI (chạy riêng khi cần) ============================
DECLARE @Ng nvarchar(100) = N'claude:o2-bgd-1412-phuchoi';
UPDATE n SET PhongBanId = b.PhongBanId, NgaySua = GETDATE(), NguoiSua = @Ng FROM dbo.THONGTINNHANSU n JOIN dbo._bk_O2_PHONGBAN_20261214 b ON b.Bang = 'THONGTINNHANSU' AND b.Id = n.Id;
UPDATE a SET PhongBanId = b.PhongBanId, NgaySua = GETDATE(), NguoiSua = @Ng FROM dbo.TAIKHOAN a JOIN dbo._bk_O2_PHONGBAN_20261214 b ON b.Bang = 'TAIKHOAN' AND b.Id = a.Id;
UPDATE q SET PhongBanId = b.PhongBanId, NgaySua = GETDATE(), NguoiSua = @Ng FROM dbo.HR_NHANSU_DONVI q JOIN dbo._bk_O2_PHONGBAN_20261214 b ON b.Bang = 'HR_NHANSU_DONVI' AND b.Id = q.Id;
-- quan hệ phụ của ceo ở O2: kết thúc bằng sp_HR_NhanSu_DonVi {"HanhDong":"DONG","Id":"<QuanHeId>","GhiChu":"Phục hồi"} @Nguoi='ceo'
UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = ISNULL((SELECT TOP 1 GiaTri FROM dbo._bk_O2_PHONGBAN_20261214 WHERE Bang = 'HT_CAUHINH_CHUNG'), N'{"Bat":true,"PhongBan":[],"TaiKhoan":[]}'),
       NguoiSua = @Ng, NgaySua = GETDATE() WHERE Khoa = 'CC_MIEN_DIEMDANH';
-- 3 phòng ban mới (khi không còn ai dùng): Danh mục dùng chung › Phòng ban › Xoá, hoặc UPDATE DM_PHONGBAN SET IsDeleted = 1 WHERE DonViId = '2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B' AND Ma IN (N'O2-BGD', N'O2-KT', N'O2-HC');
EXEC dbo.sp_HR_NhanSu_LuuVet @Nguoi = @Ng, @Nguon = N'dieu-chinh';   -- ghi lại lịch sử phòng ban sau phục hồi
============================================================================================ */

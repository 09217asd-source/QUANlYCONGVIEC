/* =====================================================================================================================
   NGƯỜI QUẢN LÝ CHẤM CÔNG DỰ ÁN KHÔNG CHẤM CÔNG ĐẦY ĐỦ → TRỪ ĐIỂM THÁNG (11/12/2026)
   Chủ dự án 11/12: «quản lý chấm công được phân công theo dõi chấm công người lao động từng dự án mà không chấm công đầy đủ theo thời gian
   → trừ điểm tích luỹ. Người quản lý xác định thời điểm bắt đầu / kết thúc chấm công; không cập nhật thì lấy mốc dự án (đánh dấu cảnh báo
   khi bị trừ). Trừ điểm tính theo tháng, năm.» · «Cho phép trưởng phòng cập nhật lại cho nhân viên hoặc chính mình nếu không có.»
   Đã duyệt đề xuất: từ 01/01/2026, T2–T6, −1 điểm / ngày thiếu, trần −10 / tháng, lần đầu trong năm chỉ nhắc.

   - CL_DUAN_MOC_CHAMCONG (+ _LS): mốc bắt đầu / kết thúc chấm công của TỪNG người quản lý × dự án. Ai sửa: chính người đó, trưởng phòng
     (người quản lý trực tiếp, nhiều cấp — TAIKHOAN.NguoiQuanLyId), ceo/admin. Trống → mốc dự án (ThoiGianBatDau / ThoiGianKetThuc), cờ DungMocDA.
   - CL_DUAN_NGAYNGHI: ngày dự án nghỉ (mưa, chờ hồ sơ…) có lý do → không tính thiếu. Ai sửa: người quản lý dự án, cấp trên của họ, chủ trì, ceo.
   - fn_CL_ThieuCCDuAn_QuanLy(): người quản lý chấm công dự án có tài khoản (CL_CHAMNHANH_QUANLY TrangThai=1, Quyen & 2, KHÔNG tính quyền hệ thống
     tự cấp «he-thong:*» — chủ trì / điều phối), bỏ ceo/admin.
   - fn_CL_ThieuCCDuAn_Ngay(@Tu,@Den): ngày làm việc (T2–T6, bỏ ngày lễ $.thieuChamCong.ngayLe, bỏ trước $.thieuCCDuAn.tuNgay, tới hôm qua)
     trong mốc mà dự án (có người lao động) KHÔNG có dòng chấm công nào (bảng công CHAMCONGNHANSUCHINHLY / điểm danh / chấm nhanh), không phải
     ngày nghỉ dự án, người quản lý không uỷ quyền cho người khác hôm đó.
   - fn_CL_ThieuCCDuAn_MucTru / _Thang: mức trừ thang điểm $.tru ma THIEU_CC_DUAN (thiếu mục = tắt) — mỗi ngày × điểm, trần; lần đầu trong năm
     chỉ nhắc ($.thieuCCDuAn.lanDauNhac, mặc định bật).
   - sp_CL_ThieuCCDuAn: tcda-ds (theo người × tháng của năm) · tcda-ct (ngày thiếu) · tcda-moc-ds · tcda-moc-luu · tcda-nghi-luu · tcda-ls.
     BE: tiền tố «tcda-» (ChamCongNhanVienController.ChamNhanh.cs).
   - sp_DIEMTHANG_Tinh: tiêu chí TRU «THIEU_CC_DUAN» — sinh từ định nghĩa sống: thieu_cc_duan_tru_diem_11-12_sinh.py.
   Chạy được nhiều lần. Trạng thái: DEV ✓ 11/12 (md5 fn_MucTru 155AED23 · fn_QuanLy 272D3499 · fn_Ngay 0520A3D2 · fn_Thang C49F4F00 · sp_CL_ThieuCCDuAn D6988BF4; sau đó chạy thieu_cc_duan_tru_diem_11-12_sinh.py → sp_DIEMTHANG_Tinh E6ED010E). PROD ✓ 11/12 (md5 5/5 khớp DEV; sp_DIEMTHANG_Tinh PROD B666B75E — sinh riêng từng bên, sao lưu _saoluu_*_QUANLYDUAN_2024_truoc_tcda_11-12.*; 8 phiên bản thang điểm thêm mục).
   Phục hồi: bỏ mục THIEU_CC_DUAN khỏi $.tru thang điểm (lần tính sau số như cũ); SP trước: _saoluu_sp_DIEMTHANG_Tinh_<DB>_truoc_tcda_11-12.sql
   ===================================================================================================================== */
IF OBJECT_ID('dbo.CL_DUAN_MOC_CHAMCONG') IS NULL
CREATE TABLE dbo.CL_DUAN_MOC_CHAMCONG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_DUAN_MOC_CHAMCONG PRIMARY KEY DEFAULT NEWID(),
    DuAnId UNIQUEIDENTIFIER NOT NULL, TaiKhoanId UNIQUEIDENTIFIER NOT NULL,
    BatDau DATE NULL, KetThuc DATE NULL, LyDo NVARCHAR(500) NULL,
    NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UX_CL_DUAN_MOC_CHAMCONG UNIQUE (DuAnId, TaiKhoanId));
GO
IF OBJECT_ID('dbo.CL_DUAN_MOC_CHAMCONG_LS') IS NULL
CREATE TABLE dbo.CL_DUAN_MOC_CHAMCONG_LS (
    Id BIGINT IDENTITY PRIMARY KEY, DuAnId UNIQUEIDENTIFIER NOT NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, Loai VARCHAR(10) NOT NULL,   -- MOC / NGHI
    Ngay DATE NULL, BatDauCu DATE NULL, KetThucCu DATE NULL, BatDauMoi DATE NULL, KetThucMoi DATE NULL,
    LyDo NVARCHAR(500) NULL, Nguoi NVARCHAR(100) NULL, Luc DATETIME NOT NULL DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.CL_DUAN_NGAYNGHI') IS NULL
CREATE TABLE dbo.CL_DUAN_NGAYNGHI (
    DuAnId UNIQUEIDENTIFIER NOT NULL, Ngay DATE NOT NULL, LyDo NVARCHAR(500) NULL, IsDeleted BIT NOT NULL DEFAULT 0,
    Nguoi NVARCHAR(100) NULL, Luc DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_CL_DUAN_NGAYNGHI PRIMARY KEY (DuAnId, Ngay));
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_MucTru (@iNgay date)
RETURNS TABLE AS RETURN
/* Mức trừ thiếu chấm công dự án của người quản lý: thang điểm hiệu lực tại @iNgay, $.tru ma THIEU_CC_DUAN. Thiếu mục → 0 (tắt). */
    SELECT CAST(ABS(ISNULL(x.diem, 0)) AS decimal(9,2)) DiemMoiNgay, CAST(ABS(x.[tran]) AS decimal(9,2)) TranDiem,
           ISNULL(TRY_CONVERT(date, JSON_VALUE(c.ThamSoJson, '$.thieuCCDuAn.tuNgay')), '2026-01-01') TuNgay,
           CAST(CASE WHEN JSON_VALUE(c.ThamSoJson, '$.thieuCCDuAn.lanDauNhac') = 'false' THEN 0 ELSE 1 END AS bit) LanDauNhac,
           c.ThamSoJson
    FROM (SELECT 1 a) o
    OUTER APPLY (SELECT TOP (1) ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@iNgay)) c
    OUTER APPLY (SELECT TOP (1) j.diem, j.[tran]
                 FROM OPENJSON(CASE WHEN ISJSON(c.ThamSoJson) = 1 THEN c.ThamSoJson END, '$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2)) j
                 WHERE j.ma = 'THIEU_CC_DUAN') x;
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_QuanLy ()
RETURNS TABLE AS RETURN
/* Người quản lý chấm công dự án (có tài khoản) được phân công thật — bỏ quyền hệ thống tự cấp (chủ trì / điều phối) và ceo / admin. */
    SELECT q.DuAnId, a.Id AS TaiKhoanId,
           CASE WHEN COUNT(*) > COUNT(q.HieuLucTu) THEN NULL ELSE MIN(q.HieuLucTu) END AS HieuLucTu,
           CASE WHEN COUNT(*) > COUNT(q.HetHan) THEN NULL ELSE MAX(q.HetHan) END AS HetHan
    FROM dbo.CL_CHAMNHANH_QUANLY q
    JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
    WHERE q.TrangThai = 1 AND (q.Quyen & 2) <> 0 AND ISNULL(q.NguoiCap, N'') NOT LIKE N'he-thong:%'
    GROUP BY q.DuAnId, a.Id;
GO

-- bản nội tuyến cũ (11/12 sáng, chỉ DEV) → bản nhiều câu lệnh: đổi loại hàm phải xoá trước
IF OBJECT_ID('dbo.fn_CL_ThieuCCDuAn_Ngay', 'IF') IS NOT NULL DROP FUNCTION dbo.fn_CL_ThieuCCDuAn_Ngay;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_Ngay (@iTu date, @iDen date)
RETURNS @kq TABLE (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Ngay date, DungMocDA bit)
AS
/* Từng ngày thiếu chấm công dự án theo người quản lý. DungMocDA = 1: người quản lý chưa khai mốc → đang dùng mốc dự án (cảnh báo).
   Hàm nhiều câu lệnh: đọc thang điểm MỘT lần (bản nội tuyến bị phân tích lại thang điểm cho từng ngày → chậm). */
BEGIN
    DECLARE @tuNgay date, @js nvarchar(max);
    SELECT @tuNgay = TuNgay, @js = ThamSoJson FROM dbo.fn_CL_ThieuCCDuAn_MucTru(@iDen);
    SET @tuNgay = ISNULL(@tuNgay, '2026-01-01');
    DECLARE @Tu date = CASE WHEN @iTu > @tuNgay THEN @iTu ELSE @tuNgay END;
    DECLARE @homQua date = DATEADD(DAY, -1, CAST(GETDATE() AS date));
    DECLARE @Den date = CASE WHEN @iDen < @homQua THEN @iDen ELSE @homQua END;
    IF @Den < @Tu RETURN;
    DECLARE @le TABLE (Ngay date PRIMARY KEY);
    INSERT @le SELECT DISTINCT TRY_CONVERT(date, value) FROM OPENJSON(CASE WHEN ISJSON(@js) = 1 THEN JSON_QUERY(@js, '$.thieuChamCong.ngayLe') END)
    WHERE TRY_CONVERT(date, value) IS NOT NULL;
    DECLARE @ng TABLE (Ngay date PRIMARY KEY);
    WITH d10 AS (SELECT n FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) v(n)),
    so AS (SELECT a.n + 10 * b.n + 100 * c.n AS i FROM d10 a CROSS JOIN d10 b CROSS JOIN d10 c)   -- 0..999
    INSERT @ng SELECT DATEADD(DAY, so.i, @Tu) FROM so
    WHERE DATEADD(DAY, so.i, @Tu) <= @Den
      AND DATEDIFF(DAY, '19000101', DATEADD(DAY, so.i, @Tu)) % 7 < 5   -- 01/01/1900 là thứ Hai → T2–T6
      AND NOT EXISTS (SELECT 1 FROM @le l WHERE l.Ngay = DATEADD(DAY, so.i, @Tu));
    WITH m AS (SELECT ql.DuAnId, ql.TaiKhoanId, ql.HieuLucTu, ql.HetHan,
             COALESCE(mc.BatDau, CAST(d.ThoiGianBatDau AS date)) AS BD,
             COALESCE(mc.KetThuc, CAST(d.ThoiGianKetThuc AS date)) AS KT,
             CAST(CASE WHEN mc.BatDau IS NULL OR mc.KetThuc IS NULL THEN 1 ELSE 0 END AS bit) AS DungMocDA
      FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() ql
      JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = ql.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
      LEFT JOIN dbo.CL_DUAN_MOC_CHAMCONG mc ON mc.DuAnId = ql.DuAnId AND mc.TaiKhoanId = ql.TaiKhoanId
      WHERE EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = ql.DuAnId AND ISNULL(n.IsDeleted, 0) = 0))
INSERT @kq SELECT m.TaiKhoanId, m.DuAnId, ng.Ngay, m.DungMocDA
FROM m JOIN @ng ng ON ng.Ngay >= m.BD AND (m.KT IS NULL OR ng.Ngay <= m.KT)
             AND (m.HieuLucTu IS NULL OR ng.Ngay >= m.HieuLucTu) AND (m.HetHan IS NULL OR ng.Ngay <= m.HetHan)
WHERE m.BD IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_NGAYNGHI x WHERE x.DuAnId = m.DuAnId AND x.Ngay = ng.Ngay AND x.IsDeleted = 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY h WHERE h.DuAnId = m.DuAnId AND h.NgayChamCong >= ng.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, ng.Ngay) AND ISNULL(h.IsDeleted, 0) = 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH x WHERE x.DuAnId = m.DuAnId AND x.Ngay = ng.Ngay)
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY x WHERE x.DuAnId = m.DuAnId AND x.Ngay = ng.Ngay)
  -- hôm đó đã uỷ quyền chấm công dự án này cho người khác → người nhận uỷ quyền chịu trách nhiệm
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY u JOIN dbo.CL_CHAMNHANH_QUANLY o ON o.Id = u.UyQuyenTuId
                  JOIN dbo.TAIKHOAN a ON a.NhanSuId = o.NhanSuId
                  WHERE a.Id = m.TaiKhoanId AND u.DuAnId = m.DuAnId AND u.TrangThai = 1
                    AND (u.HieuLucTu IS NULL OR ng.Ngay >= u.HieuLucTu) AND (u.HetHan IS NULL OR ng.Ngay <= u.HetHan));
    RETURN;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_Thang (@iNam int, @iThang int)
RETURNS TABLE AS RETURN
/* Tổng theo người quản lý trong tháng: SoNgay (ngày × dự án), SoNgayMocDA (đang dùng mốc dự án), LanDau (chưa thiếu ngày nào trước đó trong năm
   → chỉ nhắc), DiemTru (đã áp trần). */
WITH th AS (SELECT DATEFROMPARTS(@iNam, @iThang, 1) AS Tu, EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1)) AS Den),
mt AS (SELECT m.DiemMoiNgay, m.TranDiem, m.LanDauNhac FROM th CROSS APPLY dbo.fn_CL_ThieuCCDuAn_MucTru(th.Den) m),
f AS (SELECT f.TaiKhoanId, COUNT(*) AS SoNgay, SUM(CAST(f.DungMocDA AS int)) AS SoNgayMocDA, COUNT(DISTINCT f.DuAnId) AS SoDuAn
      FROM th CROSS APPLY dbo.fn_CL_ThieuCCDuAn_Ngay(th.Tu, th.Den) f GROUP BY f.TaiKhoanId),
tr AS (SELECT DISTINCT t.TaiKhoanId FROM th CROSS APPLY dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@iNam, 1, 1), DATEADD(DAY, -1, th.Tu)) t WHERE @iThang > 1)
SELECT f.TaiKhoanId, f.SoNgay, f.SoNgayMocDA, f.SoDuAn,
       CAST(CASE WHEN mt.LanDauNhac = 1 AND tr.TaiKhoanId IS NULL THEN 1 ELSE 0 END AS bit) AS LanDau,
       CAST(CASE WHEN ISNULL(mt.DiemMoiNgay, 0) = 0 OR (mt.LanDauNhac = 1 AND tr.TaiKhoanId IS NULL) THEN 0
                 WHEN mt.TranDiem IS NOT NULL AND f.SoNgay * mt.DiemMoiNgay > mt.TranDiem THEN mt.TranDiem
                 ELSE f.SoNgay * mt.DiemMoiNgay END AS decimal(9,2)) AS DiemTru
FROM f CROSS JOIN mt LEFT JOIN tr ON tr.TaiKhoanId = f.TaiKhoanId;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_ThieuCCDuAn
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = N'{}', @iNguoi NVARCHAR(100) = NULL
AS
/* tcda-co (có liên quan → hiện tab) · tcda-ds {Nam} · tcda-ct {Nam, Thang, TaiKhoanId} · tcda-moc-ds {DuAnId | TaiKhoanId} · tcda-moc-luu {DuAnId, TaiKhoanId, BatDau, KetThuc, LyDo}
   · tcda-nghi-luu {DuAnId, Ngay, LyDo, Xoa} · tcda-ls {DuAnId, TaiKhoanId?}.
   Xem tất cả: ceo / Duyệt «Điểm đánh giá & KPI» / Sửa-Duyệt «Quản lý chấm công» / Xem «Lương»; còn lại: chính mình + cấp dưới (NguoiQuanLyId nhiều cấp). */
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51950, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL THROW 51950, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR LOWER(@u) = N'admin' THEN 1 ELSE 0 END;
    DECLARE @XemHet BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller') & 16 <> 0
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @Tk AND ISNULL(a.IsDeleted, 0) = 0
                  UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
    INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
    DECLARE @Nam INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Nam')), YEAR(GETDATE()));
    DECLARE @DuAn UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId'));
    DECLARE @Nguoi UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.TaiKhoanId'));
    DECLARE @Diem DECIMAL(9,2), @Tran DECIMAL(9,2), @TuNgay DATE, @LanDauNhac BIT;
    SELECT @Diem = DiemMoiNgay, @Tran = TranDiem, @TuNgay = TuNgay, @LanDauNhac = LanDauNhac FROM dbo.fn_CL_ThieuCCDuAn_MucTru(DATEFROMPARTS(@Nam, 12, 31));

    /* ---------- có liên quan không (hiện / ẩn tab — nhẹ, không tính ngày thiếu) ---------- */
    IF @iLenh = 'tcda-co'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @XemHet = 1 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))
                                 THEN 1 ELSE 0 END AS BIT) AS Co, @XemHet AS XemHet
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- sửa mốc của một người quản lý ---------- */
    IF @iLenh = 'tcda-moc-luu'
    BEGIN
        IF @DuAn IS NULL OR @Nguoi IS NULL THROW 51951, N'Thiếu dự án / người quản lý.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi)
            THROW 51952, N'Người này không phải người quản lý chấm công của dự án.', 1;
        IF NOT (@LaCeo = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi))
            THROW 51953, N'Chỉ chính người quản lý, trưởng phòng của họ hoặc ceo được sửa mốc chấm công.', 1;
        DECLARE @Bd DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@iJson, '$.BatDau'), '')), @Kt DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@iJson, '$.KetThuc'), ''));
        DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @Bd IS NOT NULL AND @Kt IS NOT NULL AND @Kt < @Bd THROW 51954, N'Ngày kết thúc chấm công phải sau ngày bắt đầu.', 1;
        DECLARE @BdCu DATE, @KtCu DATE;
        SELECT @BdCu = BatDau, @KtCu = KetThuc FROM dbo.CL_DUAN_MOC_CHAMCONG WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi;
        IF @@ROWCOUNT > 0 AND (@BdCu IS NOT NULL OR @KtCu IS NOT NULL) AND @LyDo IS NULL THROW 51955, N'Sửa lại mốc đã khai cần ghi lý do.', 1;
        BEGIN TRAN;
        MERGE dbo.CL_DUAN_MOC_CHAMCONG AS t
        USING (SELECT @DuAn AS DuAnId, @Nguoi AS TaiKhoanId) s ON t.DuAnId = s.DuAnId AND t.TaiKhoanId = s.TaiKhoanId
        WHEN MATCHED THEN UPDATE SET BatDau = @Bd, KetThuc = @Kt, LyDo = @LyDo, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, TaiKhoanId, BatDau, KetThuc, LyDo, NguoiSua, NgaySua) VALUES (@DuAn, @Nguoi, @Bd, @Kt, @LyDo, @u, GETDATE());
        INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, TaiKhoanId, Loai, BatDauCu, KetThucCu, BatDauMoi, KetThucMoi, LyDo, Nguoi)
        VALUES (@DuAn, @Nguoi, 'MOC', @BdCu, @KtCu, @Bd, @Kt, @LyDo, @u);
        COMMIT;
        SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
    END

    /* ---------- ngày dự án nghỉ ---------- */
    IF @iLenh = 'tcda-nghi-luu'
    BEGIN
        DECLARE @Ngay DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Ngay'));
        DECLARE @Xoa BIT = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @LyDoN NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @DuAn IS NULL OR @Ngay IS NULL THROW 51956, N'Thiếu dự án / ngày.', 1;
        IF @Xoa = 0 AND @LyDoN IS NULL THROW 51957, N'Ghi lý do dự án nghỉ ngày này.', 1;
        IF NOT (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
            THROW 51958, N'Chỉ người quản lý chấm công dự án, trưởng phòng của họ, chủ trì hoặc ceo được khai ngày nghỉ dự án.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_NGAYNGHI WHERE DuAnId = @DuAn AND Ngay = @Ngay)
            UPDATE dbo.CL_DUAN_NGAYNGHI SET IsDeleted = @Xoa, LyDo = ISNULL(@LyDoN, LyDo), Nguoi = @u, Luc = GETDATE() WHERE DuAnId = @DuAn AND Ngay = @Ngay;
        ELSE IF @Xoa = 0
            INSERT dbo.CL_DUAN_NGAYNGHI (DuAnId, Ngay, LyDo, Nguoi) VALUES (@DuAn, @Ngay, @LyDoN, @u);
        INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, Loai, Ngay, LyDo, Nguoi)
        VALUES (@DuAn, 'NGHI', @Ngay, CASE WHEN @Xoa = 1 THEN N'Bỏ ngày nghỉ' ELSE N'Ngày nghỉ: ' + @LyDoN END, @u);
        COMMIT;
        SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
    END

    /* ---------- mốc theo dự án (mọi người quản lý) hoặc theo người (mọi dự án) ---------- */
    IF @iLenh = 'tcda-moc-ds'
    BEGIN
        IF @DuAn IS NULL AND @Nguoi IS NULL SET @Nguoi = @Tk;
        IF @Nguoi IS NOT NULL AND NOT (@XemHet = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi))
            THROW 51959, N'Không có quyền xem người này.', 1;
        DECLARE @Den DATE = CASE WHEN @Nam < YEAR(GETDATE()) THEN DATEFROMPARTS(@Nam, 12, 31) ELSE CAST(GETDATE() AS date) END;
        SELECT (SELECT @Nam AS Nam, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn,
                                  CAST(q.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen,
                                  CONVERT(VARCHAR(10), mc.BatDau, 23) AS BatDau, CONVERT(VARCHAR(10), mc.KetThuc, 23) AS KetThuc, mc.LyDo, mc.NguoiSua,
                                  CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23) AS DuAnBatDau, CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23) AS DuAnKetThuc,
                                  CAST(CASE WHEN mc.BatDau IS NULL OR mc.KetThuc IS NULL THEN 1 ELSE 0 END AS BIT) AS DungMocDA,
                                  CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = q.DuAnId AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) AS CoNLD,
                                  CAST(CASE WHEN @LaCeo = 1 OR q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap) THEN 1 ELSE 0 END AS BIT) AS SuaDuoc,
                                  (SELECT COUNT(*) FROM dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@Nam, 1, 1), @Den) f WHERE f.TaiKhoanId = q.TaiKhoanId AND f.DuAnId = q.DuAnId) AS SoNgayThieu
                           FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q
                           JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                           JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId
                           LEFT JOIN dbo.CL_DUAN_MOC_CHAMCONG mc ON mc.DuAnId = q.DuAnId AND mc.TaiKhoanId = q.TaiKhoanId
                           WHERE (@DuAn IS NULL OR q.DuAnId = @DuAn) AND (@Nguoi IS NULL OR q.TaiKhoanId = @Nguoi)
                           ORDER BY d.MaDuAn, a.UserName FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((
                           SELECT CONVERT(VARCHAR(10), x.Ngay, 23) AS Ngay, x.LyDo, x.Nguoi
                           FROM dbo.CL_DUAN_NGAYNGHI x WHERE @DuAn IS NOT NULL AND x.DuAnId = @DuAn AND x.IsDeleted = 0 AND YEAR(x.Ngay) = @Nam
                           ORDER BY x.Ngay FOR JSON PATH), N'[]')) AS NgayNghi,
                       CAST(CASE WHEN @DuAn IS NOT NULL AND (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                                 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
                            THEN 1 ELSE 0 END AS BIT) AS NghiSuaDuoc
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- tổng hợp theo người × tháng của năm ---------- */
    IF @iLenh = 'tcda-ds'
    BEGIN
        CREATE TABLE #t (TaiKhoanId UNIQUEIDENTIFIER, Thang INT, SoNgay INT, SoNgayMocDA INT, SoDuAn INT, LanDau BIT, DiemTru DECIMAL(9,2));
        DECLARE @th INT = 1, @thCuoi INT = CASE WHEN @Nam < YEAR(GETDATE()) THEN 12 WHEN @Nam > YEAR(GETDATE()) THEN 0 ELSE MONTH(GETDATE()) END;
        WHILE @th <= @thCuoi
        BEGIN
            INSERT #t SELECT TaiKhoanId, @th, SoNgay, SoNgayMocDA, SoDuAn, LanDau, DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@Nam, @th);
            SET @th += 1;
        END
        SELECT (SELECT @Nam AS Nam, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay, @LanDauNhac AS LanDauNhac,
                       @XemHet AS XemHet, CASE WHEN EXISTS (SELECT 1 FROM @Cap) THEN 1 ELSE 0 END AS LaQuanLy,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(a.Id AS VARCHAR(36)) AS TkId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, pb.TenGoi AS PhongBan,
                                  CAST(CASE WHEN a.Id = @Tk THEN 1 ELSE 0 END AS BIT) AS LaToi,
                                  SUM(t.SoNgay) AS TongNgay, SUM(t.DiemTru) AS TongDiem, SUM(t.SoNgayMocDA) AS TongMocDA,
                                  JSON_QUERY((SELECT x.Thang AS t, x.SoNgay AS n, x.SoNgayMocDA AS nda, x.SoDuAn AS da, x.LanDau AS ld, x.DiemTru AS d
                                              FROM #t x WHERE x.TaiKhoanId = a.Id ORDER BY x.Thang FOR JSON PATH)) AS Thang
                           FROM #t t JOIN dbo.TAIKHOAN a ON a.Id = t.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                           WHERE @XemHet = 1 OR a.Id = @Tk OR a.Id IN (SELECT Id FROM @Cap)
                           GROUP BY a.Id, a.UserName, a.HoLot, a.Ten, pb.TenGoi
                           ORDER BY SUM(t.DiemTru) DESC, SUM(t.SoNgay) DESC FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ngày thiếu của một người trong tháng ---------- */
    IF @iLenh = 'tcda-ct'
    BEGIN
        DECLARE @Thg INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Thang')), MONTH(GETDATE()));
        SET @Nguoi = ISNULL(@Nguoi, @Tk);
        IF NOT (@XemHet = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi)) THROW 51959, N'Không có quyền xem người này.', 1;
        SELECT (SELECT @Nam AS Nam, @Thg AS Thang,
                       JSON_QUERY(ISNULL((SELECT x.SoNgay, x.SoNgayMocDA, x.LanDau, x.DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@Nam, @Thg) x
                                          WHERE x.TaiKhoanId = @Nguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'{}')) AS TongHop,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(f.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, f.DungMocDA,
                                  STRING_AGG(CAST(DAY(f.Ngay) AS VARCHAR(2)), ',') WITHIN GROUP (ORDER BY f.Ngay) AS Ngay, COUNT(*) AS SoNgay
                           FROM dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@Nam, @Thg, 1), EOMONTH(DATEFROMPARTS(@Nam, @Thg, 1))) f
                           JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = f.DuAnId
                           WHERE f.TaiKhoanId = @Nguoi
                           GROUP BY f.DuAnId, d.MaDuAn, d.TenDuAn, f.DungMocDA ORDER BY d.MaDuAn FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- lịch sử sửa mốc / ngày nghỉ ---------- */
    IF @iLenh = 'tcda-ls'
    BEGIN
        IF @DuAn IS NULL THROW 51951, N'Thiếu dự án.', 1;
        SELECT (SELECT ISNULL((
                    SELECT l.Loai, CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, a.UserName AS NguoiQuanLy,
                           CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, CONVERT(VARCHAR(10), l.BatDauCu, 23) AS BatDauCu, CONVERT(VARCHAR(10), l.KetThucCu, 23) AS KetThucCu,
                           CONVERT(VARCHAR(10), l.BatDauMoi, 23) AS BatDauMoi, CONVERT(VARCHAR(10), l.KetThucMoi, 23) AS KetThucMoi, l.LyDo
                    FROM dbo.CL_DUAN_MOC_CHAMCONG_LS l LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.TaiKhoanId
                    WHERE l.DuAnId = @DuAn AND (@Nguoi IS NULL OR l.TaiKhoanId = @Nguoi OR l.Loai = 'NGHI')
                    ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Json;
        RETURN;
    END

    ;THROW 51960, N'Chức năng không hợp lệ.', 1;
END
GO

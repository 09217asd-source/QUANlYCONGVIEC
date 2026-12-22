/* =====================================================================================================================
   TRỪ ĐIỂM THÁNG KHI CHẤM CÔNG TẠI CÔNG TY KHÔNG ĐẦY ĐỦ + TRƯỞNG PHÒNG XÁC NHẬN (10/12/2026)
   Chủ dự án 10/12: «mỗi ngày không chấm công không đầy đủ → trừ vào điểm thưởng nhân viên» · «áp dụng từ 2026, tháng cũ dữ liệu chưa đầy đủ
   → lãnh đạo phòng xác nhận có chấm công hay không» · «mặc định các trưởng phòng cho phép tự động xác nhận luôn» (tự xác nhận THEO DỮ LIỆU) ·
   chỉ chấm công TẠI CÔNG TY, trừ CHÍNH nhân viên · tính: không chấm vào cả ngày (mã V) + thiếu chấm ra (mã TR).

   MỘT NGUỒN: bảng công tháng HR_CONG_THANG.ChiTiet (sp_HR_CongThang_TongHop — đã trừ nghỉ phép / làm tại nhà / công tác / sửa tay).
   - fn_HR_ThieuChamCong_Ngay(@Nam,@Thang): từng ngày V / TR của từng người, bỏ:
       · ngày lễ ($.thieuChamCong.ngayLe trong thang điểm) và ngày trước $.thieuChamCong.tuNgay (mặc định 2026-01-01);
       · ngày V mà có làm việc ở nơi khác (bảng công dự án / quét mã QR / ghi giờ công việc) — trừ khi trưởng phòng đã sửa tay mã ngày đó.
     XÁC NHẬN: tháng trưởng phòng đã duyệt (HR_CONG_THANG.TrangThai ≥ 1) = «TP»; chưa duyệt mà chế độ TỰ ĐỘNG của người quản lý trực tiếp đang bật
     (HT_CAUHINH_CHUNG CC_XACNHAN_TUDONG, mặc định bật) = «TUDONG»; còn lại «CHUA» → CHƯA TRỪ.
     Trưởng phòng xác nhận từng ngày bằng chức năng sẵn có «sửa mã ngày» của Chấm công tháng (bc-sua: X = có đi làm → không trừ; V = vắng → trừ).
   - fn_HR_ThieuChamCong_MucTru(@Ngay): mức trừ $.tru ma THIEU_CHAMCONG (diem, tran). THIẾU MỤC = TẮT (0 điểm) → thang điểm cũ số y như cũ.
   - sp_HR_CongThang_XacNhan: bcxn-ds (số ngày bị trừ / chờ xác nhận theo người, theo phạm vi như bảng công tháng) · bcxn-tudong (bật / tắt tự xác nhận
     cho cấp dưới của mình; ceo / kế toán đặt cho mọi người quản lý). BE: tiền tố «bcxn-» (ChamCongChinhLyController.ChamNhanh.cs).
   - sp_DIEMTHANG_Tinh: tiêu chí TRU «THIEU_CHAMCONG» — sinh riêng cho từng CSDL từ định nghĩa sống: thieu_chamcong_tru_diem_10-12_sinh.py.
   Chạy được nhiều lần. Trạng thái: ĐÃ CHẠY DEV 10/12/2026 (md5 fn_HR_ThieuChamCong_MucTru 9F6BC428 · fn_HR_ThieuChamCong_Ngay 52DAED71 · sp_HR_CongThang_XacNhan AC787D5C · sp_DIEMTHANG_Tinh DEV 30860039) · ĐÃ CHẠY PROD 10/12/2026 theo «Chạy PROD» (3 đối tượng md5 khớp DEV; sp_DIEMTHANG_Tinh PROD 11EA224B — sinh từ bản sống PROD; sao lưu _saoluu_*_QUANLYDUAN_2024_truoc_thieucc_10-12.*). Thứ tự: tệp này → _sinh.py.
   Phục hồi: tắt = xoá mục THIEU_CHAMCONG khỏi $.tru thang điểm (số trở lại như cũ ở lần tính sau); bản SP trước: _saoluu_sp_DIEMTHANG_Tinh_<DB>_truoc_thieucc_10-12.sql
   ===================================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_XACNHAN_TUDONG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CC_XACNHAN_TUDONG', N'{"MacDinh":true,"TatQuanLy":[],"BatQuanLy":[]}',
            N'Tự xác nhận bảng công tháng theo dữ liệu (thiếu chấm công → trừ điểm tháng) khi trưởng phòng chưa duyệt. MacDinh: bật cho mọi người quản lý; TatQuanLy / BatQuanLy: danh sách TAIKHOAN.Id người quản lý tắt / bật riêng.',
            N'claude:thieucc-1012', GETDATE());
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_ThieuChamCong_MucTru (@iNgay date)
RETURNS TABLE AS RETURN
/* Mức trừ thiếu chấm công tại công ty: thang điểm hiệu lực tại @iNgay, mục $.tru ma THIEU_CHAMCONG. Thiếu mục → 0 (tắt). tran trống → không trần. */
    SELECT CAST(ABS(ISNULL(x.diem, 0)) AS decimal(9,2)) DiemMoiNgay, CAST(ABS(x.[tran]) AS decimal(9,2)) TranDiem,
           ISNULL(TRY_CONVERT(date, JSON_VALUE(c.ThamSoJson, '$.thieuChamCong.tuNgay')), '2026-01-01') TuNgay,
           c.ThamSoJson
    FROM (SELECT 1 a) o
    OUTER APPLY (SELECT TOP (1) ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@iNgay)) c
    OUTER APPLY (SELECT TOP (1) j.diem, j.[tran]
                 FROM OPENJSON(CASE WHEN ISJSON(c.ThamSoJson) = 1 THEN c.ThamSoJson END, '$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2)) j
                 WHERE j.ma = 'THIEU_CHAMCONG') x;
GO

CREATE OR ALTER FUNCTION dbo.fn_HR_ThieuChamCong_Ngay (@iNam int, @iThang int)
RETURNS TABLE AS RETURN
/* Từng ngày thiếu chấm công tại công ty (V không chấm cả ngày · TR thiếu giờ ra) của tháng, theo HR_CONG_THANG.ChiTiet.
   XacNhan: TP (trưởng phòng đã duyệt tháng) · TUDONG (tự xác nhận theo dữ liệu) · CHUA (chờ trưởng phòng — chưa trừ). Tinh = 1 → tính trừ điểm. */
WITH th AS (SELECT DATEFROMPARTS(@iNam, @iThang, 1) Tu),
mt AS (SELECT m.TuNgay, m.ThamSoJson FROM th CROSS APPLY dbo.fn_HR_ThieuChamCong_MucTru(EOMONTH(th.Tu)) m),
cfg AS (SELECT CASE WHEN JSON_VALUE(g.GiaTri, '$.MacDinh') = 'false' THEN 0 ELSE 1 END MacDinh, g.GiaTri
        FROM (SELECT 1 a) o LEFT JOIN dbo.HT_CAUHINH_CHUNG g ON g.Khoa = 'CC_XACNHAN_TUDONG')
SELECT c.TaiKhoanId, c.NhanSuId, x.Ngay, d.m AS Ma, CAST(ISNULL(d.s, 0) AS bit) AS SuaTay, c.TrangThai,
       a.NguoiQuanLyId,
       CASE WHEN c.TrangThai >= 1 THEN 'TP' WHEN td.Bat = 1 THEN 'TUDONG' ELSE 'CHUA' END AS XacNhan,
       CAST(CASE WHEN c.TrangThai >= 1 OR td.Bat = 1 THEN 1 ELSE 0 END AS bit) AS Tinh
FROM th
JOIN dbo.HR_CONG_THANG c ON c.Thang = th.Tu
CROSS JOIN mt CROSS JOIN cfg
LEFT JOIN dbo.TAIKHOAN a ON a.Id = c.TaiKhoanId
CROSS APPLY OPENJSON(CASE WHEN ISJSON(c.ChiTiet) = 1 THEN c.ChiTiet END) WITH (n int '$.n', m varchar(5) '$.m', s bit '$.s') d   -- s: true khi sửa tay
CROSS APPLY (SELECT DATEFROMPARTS(@iNam, @iThang, d.n) AS Ngay) x
CROSS APPLY (SELECT CASE WHEN a.NguoiQuanLyId IS NOT NULL AND EXISTS (SELECT 1 FROM OPENJSON(cfg.GiaTri, '$.TatQuanLy') z WHERE TRY_CONVERT(uniqueidentifier, z.value) = a.NguoiQuanLyId) THEN 0
                         WHEN a.NguoiQuanLyId IS NOT NULL AND EXISTS (SELECT 1 FROM OPENJSON(cfg.GiaTri, '$.BatQuanLy') z WHERE TRY_CONVERT(uniqueidentifier, z.value) = a.NguoiQuanLyId) THEN 1
                         ELSE ISNULL(cfg.MacDinh, 1) END AS Bat) td
WHERE d.m IN ('V', 'TR') AND x.Ngay >= mt.TuNgay
  AND NOT EXISTS (SELECT 1 FROM OPENJSON(CASE WHEN ISJSON(mt.ThamSoJson) = 1 THEN mt.ThamSoJson END, '$.thieuChamCong.ngayLe') l WHERE TRY_CONVERT(date, l.value) = x.Ngay)
  -- ngày «vắng» mà có làm việc nơi khác (dự án / quét mã / giờ công việc) không tính — trừ khi trưởng phòng đã sửa tay mã ngày
  AND NOT (d.m = 'V' AND ISNULL(d.s, 0) = 0 AND (
        EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY h WHERE h.NhanSuId = c.NhanSuId AND h.NgayChamCong >= x.Ngay AND h.NgayChamCong < DATEADD(DAY, 1, x.Ngay) AND ISNULL(h.IsDeleted, 0) = 0)
     OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = c.NhanSuId AND l.Ngay = x.Ngay AND l.KetQua = 'OK')
     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET q WHERE q.NguoiTao = a.UserName AND q.NgayHoanThanh >= x.Ngay AND q.NgayHoanThanh < DATEADD(DAY, 1, x.Ngay)
                                                                AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.SoGioCong, 0) > 0)));
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_CongThang_XacNhan
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = N'{}', @iNguoi NVARCHAR(100) = NULL
AS
/* bcxn-ds {Thang:'yyyy-MM'} · bcxn-tudong {Bat:true|false, QuanLyId?} — phạm vi / quyền như bảng công tháng (sp_CL_CHAMNHANH bc-thang):
   ceo · Sửa/Duyệt «Quản lý chấm công» · Xem «Lương» → cả công ty; người quản lý → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp). */
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51900, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL THROW 51900, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @LaCeo BIT = dbo.fn_HT_LaCeo(@u);
    DECLARE @LaKt BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
    DECLARE @XemHet BIT = CASE WHEN @LaKt = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @Tk AND ISNULL(a.IsDeleted, 0) = 0
                  UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
    INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
    DECLARE @Cfg NVARCHAR(MAX) = ISNULL((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_XACNHAN_TUDONG'), N'{"MacDinh":true,"TatQuanLy":[],"BatQuanLy":[]}');
    DECLARE @MacDinh BIT = CASE WHEN JSON_VALUE(@Cfg, '$.MacDinh') = 'false' THEN 0 ELSE 1 END;

    IF @iLenh = 'bcxn-tudong'
    BEGIN
        DECLARE @Ql UNIQUEIDENTIFIER = ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.QuanLyId')), @Tk);
        DECLARE @Bat BIT = CASE WHEN JSON_VALUE(@iJson, '$.Bat') IN ('true', '1') THEN 1 ELSE 0 END;
        IF @Ql <> @Tk AND @LaKt = 0 THROW 51901, N'Chỉ ceo / kế toán (Sửa-Duyệt «Quản lý chấm công») đặt chế độ tự xác nhận cho người quản lý khác.', 1;
        IF @Ql = @Tk AND @LaKt = 0 AND NOT EXISTS (SELECT 1 FROM @Cap) THROW 51902, N'Bạn chưa quản lý nhân viên nào.', 1;
        DECLARE @Tat NVARCHAR(MAX), @BatL NVARCHAR(MAX), @s NVARCHAR(36) = LOWER(CAST(@Ql AS NVARCHAR(36)));
        SELECT @Tat = N'[' + ISNULL(STRING_AGG(N'"' + v + N'"', N','), N'') + N']'
        FROM (SELECT DISTINCT LOWER(value) v FROM OPENJSON(@Cfg, '$.TatQuanLy') WHERE LOWER(value) <> @s
              UNION SELECT @s WHERE @Bat = 0 AND @MacDinh = 1) z;
        SELECT @BatL = N'[' + ISNULL(STRING_AGG(N'"' + v + N'"', N','), N'') + N']'
        FROM (SELECT DISTINCT LOWER(value) v FROM OPENJSON(@Cfg, '$.BatQuanLy') WHERE LOWER(value) <> @s
              UNION SELECT @s WHERE @Bat = 1 AND @MacDinh = 0) z;
        DECLARE @Moi NVARCHAR(MAX) = JSON_MODIFY(JSON_MODIFY(@Cfg, '$.TatQuanLy', JSON_QUERY(@Tat)), '$.BatQuanLy', JSON_QUERY(@BatL));
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @Moi, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'CC_XACNHAN_TUDONG';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('CC_XACNHAN_TUDONG', @Moi, N'Tự xác nhận bảng công tháng theo dữ liệu', @u, GETDATE());
        INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi)
        VALUES (DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1), @Ql, 'TUDONG',
                CASE WHEN @Bat = 1 THEN N'Bật' ELSE N'Tắt' END + N' tự xác nhận theo dữ liệu cho cấp dưới của '
                + ISNULL((SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @Ql), N'?') + N' (thiếu chấm công → trừ điểm tháng khi trưởng phòng chưa duyệt).', @u);
        SET @Cfg = @Moi;
        SET @iLenh = 'bcxn-ds';
    END

    IF @iLenh <> 'bcxn-ds' THROW 51903, N'Chức năng không hợp lệ.', 1;
    DECLARE @Th DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1));
    SET @Th = DATEFROMPARTS(YEAR(@Th), MONTH(@Th), 1);
    DECLARE @Diem DECIMAL(9,2), @Tran DECIMAL(9,2), @TuNgay DATE;
    SELECT @Diem = DiemMoiNgay, @Tran = TranDiem, @TuNgay = TuNgay FROM dbo.fn_HR_ThieuChamCong_MucTru(EOMONTH(@Th));
    DECLARE @BatCuaToi BIT = CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@Cfg, '$.TatQuanLy') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) = @Tk) THEN 0
                                  WHEN EXISTS (SELECT 1 FROM OPENJSON(@Cfg, '$.BatQuanLy') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) = @Tk) THEN 1 ELSE @MacDinh END;
    SELECT (SELECT CONVERT(VARCHAR(7), @Th, 126) AS Thang, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay,
                   @MacDinh AS MacDinh, @BatCuaToi AS TuDongCuaToi, CASE WHEN EXISTS (SELECT 1 FROM @Cap) THEN 1 ELSE 0 END AS LaQuanLy, @LaKt AS LaKeToan,
                   JSON_QUERY(ISNULL((
                       SELECT CAST(f.TaiKhoanId AS VARCHAR(36)) AS TkId,
                              SUM(CASE WHEN f.Ma = 'V' THEN 1 ELSE 0 END) AS SoV, SUM(CASE WHEN f.Ma = 'TR' THEN 1 ELSE 0 END) AS SoTR,
                              SUM(CAST(f.Tinh AS INT)) AS SoTinh, MAX(f.XacNhan) AS XacNhan,
                              CAST(CASE WHEN @Diem > 0 THEN CASE WHEN @Tran IS NOT NULL AND SUM(CAST(f.Tinh AS INT)) * @Diem > @Tran THEN @Tran ELSE SUM(CAST(f.Tinh AS INT)) * @Diem END ELSE 0 END AS DECIMAL(9,2)) AS DiemTru,
                              (SELECT DAY(g.Ngay) AS n, g.Ma AS m, CAST(g.Tinh AS INT) AS t FROM dbo.fn_HR_ThieuChamCong_Ngay(YEAR(@Th), MONTH(@Th)) g
                               WHERE g.TaiKhoanId = f.TaiKhoanId ORDER BY g.Ngay FOR JSON PATH) AS Ngay
                       FROM dbo.fn_HR_ThieuChamCong_Ngay(YEAR(@Th), MONTH(@Th)) f
                       WHERE @XemHet = 1 OR f.TaiKhoanId IN (SELECT Id FROM @Cap)
                       GROUP BY f.TaiKhoanId FOR JSON PATH), N'[]')) AS Ds
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

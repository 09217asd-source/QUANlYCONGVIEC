/* =====================================================================================================================
   15/12/2026 — TÌM KIẾM TOÀN CỤC (Ctrl+K) Đợt 1: một thủ tục tìm gộp Dự án & Hợp đồng · Công việc · Nhân sự · Tệp đính kèm.
   CHỈ ĐỌC. Idempotent (CREATE OR ALTER). Không bảng mới, không quyền mới.
   Gọi: BE api/cauhinhhethong/tim-toancuc (CauHinhHeThongController.TimToanCuc.cs) — danh tính lấy từ token; mọi cờ quyền trong $.Co do BE
   tính bằng đúng hàm quyền của màn gốc, KHÔNG nhận từ trình duyệt. Đa đơn vị: RLS theo SESSION_CONTEXT (KetNoiSql.Tao).
   PHẠM VI (giống màn gốc):
     · Dự án     : $.Co.DaHet = 1 (XemToanBoDuAn) → mọi dự án; không thì fn_DUAN_PhamViCuaToi ∪ dự án quản lý chấm công.
                   Số hợp đồng chỉ tìm / hiện khi $.Co.HopDong = 1 (CanViewProjectContract). Quỹ thưởng chỉ khi $.Co.QuyThuong = 1
                   (cùng hàm fn_THUONG_* với sp_DUAN_ChiThuong_DanhSach); $.Co.QuyMoi = 0 → chỉ dự án chủ trì / được phân công.
     · Công việc : như Phân việc V3 — tôi làm / kiểm tra / AssignTo / tôi giao / tôi chủ trì dự án / nhân viên tôi quản lý; CEO đơn vị: tất cả.
     · Nhân sự   : quyền Xem «Thông tin nhân sự».
     · Tệp       : DUAN_*_TEPDINHKEM KHÔNG nằm trong RLS → luôn nối về bản ghi gốc rồi mới lọc phạm vi (công việc theo phạm vi công việc;
                   hồ sơ / văn bản theo quyền Xem màn + phạm vi dự án).
   Lệnh: 'tim' {Tu:[từ…], So, Co:{…}, DaIds, NsIds} · 'ung-vien' {Co:{…}} (tên dự án / nhân sự được thấy — BE dò gần đúng khi gõ sai chính tả).
   Đã chạy: DEV + PROD 15/12/2026 (chủ dự án «Chạy PROD», md5 50FD52B5… khớp; dòng này sửa sau khi chạy).
   Phục hồi: DROP PROCEDURE dbo.sp_HT_TimToanCuc;
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HT_TimToanCuc
    @iLenh VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @Me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    IF @Me IS NULL THROW 51950, N'Cần đăng nhập tài khoản.', 1;

    DECLARE @cDa BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.DuAn')), 0), @cDaHet BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.DaHet')), 0),
            @cHd BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.HopDong')), 0), @cQt BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.QuyThuong')), 0),
            @cQtMoi BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.QuyMoi')), 0), @cCv BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.CongViec')), 0),
            @cNs BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.NhanSu')), 0), @cHs BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.HoSo')), 0),
            @cVb BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.VanBan')), 0), @So INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.So')), 5);
    IF @So NOT BETWEEN 1 AND 20 SET @So = 5;

    DECLARE @Nhom VARCHAR(10) = NULLIF(JSON_VALUE(@j, '$.Nhom'), '');   -- da | cv | ns | hs: BE gọi song song từng nhóm (mỗi nhóm một kết nối); NULL = cả bốn
    IF @Nhom IS NOT NULL
        SELECT @cDa = CASE WHEN @Nhom = 'da' THEN @cDa ELSE 0 END, @cCv = CASE WHEN @Nhom = 'cv' THEN @cCv ELSE 0 END,
               @cNs = CASE WHEN @Nhom = 'ns' THEN @cNs ELSE 0 END, @cHs = CASE WHEN @Nhom = 'hs' THEN @cHs ELSE 0 END, @cVb = CASE WHEN @Nhom = 'hs' THEN @cVb ELSE 0 END;

    /* TỐC ĐỘ: khớp chữ TRƯỚC, xét phạm vi SAU — chỉ trên các dự án / công việc đã khớp (quét phạm vi cả bảng tốn 140–280 ms ở PROD).
       #d = dự án đang xét (đã qua RLS); sau đó xoá dòng ngoài phạm vi bằng chính fn_DUAN_PhamViCuaToi / fn_CL_CHAMNHANH_QuyenDs. */
    CREATE TABLE #d (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(200), Ten NVARCHAR(1000), Cdt NVARCHAR(1000), ChuTri UNIQUEIDENTIFIER, SoHd NVARCHAR(200), Hang INT);

    IF @iLenh = 'ung-vien'
    BEGIN
        IF @cDa = 1 INSERT #d (Id, Ma, Ten) SELECT Id, MaDuAn, TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0;
        IF @cDa = 1 AND @cDaHet = 0
            DELETE x FROM #d x WHERE x.Id NOT IN (SELECT DuAnId FROM dbo.fn_DUAN_PhamViCuaToi(@u) WHERE DuAnId IS NOT NULL)
                                 AND x.Id NOT IN (SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1 AND DuAnId IS NOT NULL);
        SELECT (SELECT Da = JSON_QUERY(ISNULL((SELECT TOP 3000 Id, Ma, Ten FROM #d FOR JSON PATH), N'[]')),
                       Ns = JSON_QUERY(ISNULL((SELECT TOP 5000 Id, HoTen AS Ten FROM dbo.THONGTINNHANSU WHERE @cNs = 1 AND ISNULL(IsDeleted, 0) = 0 ORDER BY IsActived DESC FOR JSON PATH), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh <> 'tim' THROW 51951, N'Lệnh tìm không hợp lệ.', 1;

    /* ---------- từ khoá: tối đa 6 từ, khớp đủ mọi từ, không phân biệt dấu; %, _, [ là chữ thường ---------- */
    DECLARE @T TABLE (Stt INT IDENTITY PRIMARY KEY, Tu NVARCHAR(60));
    INSERT @T SELECT TOP 6 N'%' + REPLACE(REPLACE(REPLACE(LEFT(LTRIM(RTRIM(value)), 50), N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%'
    FROM OPENJSON(@j, '$.Tu') WHERE LTRIM(RTRIM(ISNULL(value, N''))) <> N'' ORDER BY CAST([key] AS INT);
    DECLARE @p1 NVARCHAR(60), @p2 NVARCHAR(60), @p3 NVARCHAR(60), @p4 NVARCHAR(60), @p5 NVARCHAR(60), @p6 NVARCHAR(60);
    SELECT @p1 = MAX(CASE Stt WHEN 1 THEN Tu END), @p2 = MAX(CASE Stt WHEN 2 THEN Tu END), @p3 = MAX(CASE Stt WHEN 3 THEN Tu END),
           @p4 = MAX(CASE Stt WHEN 4 THEN Tu END), @p5 = MAX(CASE Stt WHEN 5 THEN Tu END), @p6 = MAX(CASE Stt WHEN 6 THEN Tu END) FROM @T;
    DECLARE @GanDa BIT = CASE WHEN JSON_QUERY(@j, '$.DaIds') IS NULL THEN 0 ELSE 1 END, @GanNs BIT = CASE WHEN JSON_QUERY(@j, '$.NsIds') IS NULL THEN 0 ELSE 1 END;
    DECLARE @Gan BIT = CASE WHEN @GanDa = 1 OR @GanNs = 1 THEN 1 ELSE 0 END;
    IF @p1 IS NULL AND @Gan = 0 THROW 51952, N'Chưa có từ khoá.', 1;
    SELECT @p1 = ISNULL(@p1, N'%'), @p2 = ISNULL(@p2, N'%'), @p3 = ISNULL(@p3, N'%'), @p4 = ISNULL(@p4, N'%'), @p5 = ISNULL(@p5, N'%'), @p6 = ISNULL(@p6, N'%');
    DECLARE @Cum NVARCHAR(400) = (SELECT STRING_AGG(SUBSTRING(Tu, 2, LEN(Tu) - 2), N' ') WITHIN GROUP (ORDER BY Stt) FROM @T);   -- cả cụm liền nhau: xếp trước
    DECLARE @SoNgan BIT = CASE WHEN EXISTS (SELECT 1 FROM @T WHERE LEN(Tu) <= 5 AND SUBSTRING(Tu, 2, LEN(Tu) - 2) NOT LIKE N'%[^0-9]%') THEN 1 ELSE 0 END;   -- số 1–3 chữ số («hợp đồng 10») không dò trong CCCD / SĐT
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---------- 1) DỰ ÁN & HỢP ĐỒNG ---------- */
    IF @cDa = 1 AND (@Gan = 0 OR @GanDa = 1)
    BEGIN
        INSERT #d
        SELECT d.Id, d.MaDuAn, d.TenDuAn, d.ChuDauTu, d.NguoiChuTriId, h.SoHopDong,
               CASE WHEN @Gan = 1 THEN 0 WHEN d.MaDuAn LIKE @Cum COLLATE Latin1_General_CI_AI OR h.SoHopDong LIKE @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0
                    WHEN d.TenDuAn LIKE @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 1 WHEN d.TenDuAn LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 2 ELSE 3 END
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 x.SoHopDong, x.TenHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG x
                     WHERE @cHd = 1 AND x.DuAnId = d.Id AND ISNULL(x.IsDeleted, 0) = 0
                     ORDER BY CASE WHEN CONCAT(x.SoHopDong, N' ', x.TenHopDong) LIKE @p1 COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, x.NgayKy DESC) h
        CROSS APPLY (SELECT CONCAT(d.MaDuAn, N' ', d.TenDuAn, N' ', d.ChuDauTu, N' ', h.SoHopDong, N' ', h.TenHopDong) COLLATE Latin1_General_CI_AI AS X) t
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ((@Gan = 1 AND d.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.DaIds')))
            OR (@Gan = 0 AND t.X LIKE @p1 AND t.X LIKE @p2 AND t.X LIKE @p3 AND t.X LIKE @p4 AND t.X LIKE @p5 AND t.X LIKE @p6));
        IF @cDaHet = 0 AND EXISTS (SELECT 1 FROM #d)
            DELETE x FROM #d x WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@u) p WHERE p.DuAnId = x.Id)
                                 AND x.Id NOT IN (SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1 AND DuAnId IS NOT NULL);
    END
    CREATE TABLE #kDa (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT #kDa SELECT TOP (@So) Id FROM #d ORDER BY Hang, Ten;
    DECLARE @jDa NVARCHAR(MAX) = (
        SELECT k.Id, d.Ma AS MaDuAn, d.Ten AS TenDuAn, d.Cdt AS ChuDauTu, d.SoHd AS SoHopDong,
               CAST(ISNULL(b.TienDo, ISNULL(g.TienDo, 0)) AS DECIMAL(9, 1)) AS TienDo,
               CAST(CASE WHEN g.TrangThaiDuAnId = 6 THEN 1 ELSE 0 END AS BIT) AS DaDong,
               q.Quy AS QuyThuong, q.TamTinh AS QuyTamTinh
        FROM #kDa k JOIN #d d ON d.Id = k.Id JOIN dbo.DUAN_QUANLYDUAN g ON g.Id = k.Id
        OUTER APPLY (SELECT TOP 1 r.TienDo FROM dbo.DUAN_BAOCAO_TIENDO r WHERE r.DuAnId = k.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL
                     ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b   -- như sp_QLDA_DanhSach
        OUTER APPLY (SELECT NULLIF(COALESCE(dbo.fn_THUONG_ChotQuyDuAn(c.Id), c.QuyA, CAST(ROUND(dbo.fn_THUONG_CoSoQuy(k.Id, @HomNay)
                               * COALESCE(c.TyLeA, dbo.fn_THUONG_TyLeTrichRieng(k.Id, @HomNay), dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @HomNay, NULL)) / 100.0, 0) AS DECIMAL(18, 0))), 0) AS Quy,
                            CAST(CASE WHEN dbo.fn_THUONG_ChotQuyDuAn(c.Id) IS NULL AND c.QuyA IS NULL THEN 1 ELSE 0 END AS BIT) AS TamTinh
                     FROM (SELECT 1 AS a) m OUTER APPLY (SELECT TOP 1 x.Id, x.QuyA, x.TyLeA FROM dbo.DUAN_CHITHUONG x WHERE x.DuAnId = k.Id AND x.IsDeleted = 0 ORDER BY x.NgayTao DESC) c
                     WHERE @cQt = 1 AND (@cQtMoi = 1 OR d.ChuTri = @Me
                           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = k.Id AND p.NhanSuId = @Me AND ISNULL(p.IsDeleted, 0) = 0))) q
        ORDER BY d.Hang, d.Ten FOR JSON PATH);

    /* ---------- 2) CÔNG VIỆC (phạm vi như Phân việc) ---------- */
    CREATE TABLE #tep (Id UNIQUEIDENTIFIER, TenFile NVARCHAR(1000), TenMoRong NVARCHAR(100), DoLon BIGINT, Url NVARCHAR(2000), Nguon NVARCHAR(30), Noi NVARCHAR(220), CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Ngay DATETIME);
    CREATE TABLE #cv (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(1000), DuAnId UNIQUEIDENTIFIER, Nguoi UNIQUEIDENTIFIER, Tt INT, Han DATETIME, Ngay DATETIME, TheoTen BIT);
    DECLARE @jCv NVARCHAR(MAX);
    IF @cCv = 1 AND @Gan = 0
    BEGIN
        INSERT #tep (Id, TenFile, TenMoRong, DoLon, Url, Nguon, CongViecId)
        SELECT TOP 1000 t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, N'Công việc', t.LienKetId FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM t
        WHERE t.TenFile LIKE @p1 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p2 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p3 COLLATE Latin1_General_CI_AI
          AND t.TenFile LIKE @p4 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p5 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p6 COLLATE Latin1_General_CI_AI;
        IF dbo.fn_HT_LaCeoDonVi(@u) = 1
        BEGIN
            INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TenCongViec LIKE @p1 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p2 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p3 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p4 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p5 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p6 COLLATE Latin1_General_CI_AI;
            INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), 0 FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.Id IN (SELECT CongViecId FROM #tep) AND v.Id NOT IN (SELECT Id FROM #cv) AND ISNULL(v.IsDeleted, 0) = 0;
        END
        ELSE
        BEGIN
            /* Việc của người tìm TRƯỚC (điều kiện cột trực tiếp, rẻ) rồi mới khớp chữ: lớp lọc đơn vị (RLS) chỉ chạy trên ít dòng. TheoTen: NULL = trong phạm vi, chưa khớp. */
            CREATE TABLE #nv (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- nhân viên tôi quản lý
            CREATE TABLE #ct (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- dự án tôi / nhân viên tôi chủ trì
            INSERT #nv SELECT Id FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @Me AND ISNULL(IsDeleted, 0) = 0
                       UNION SELECT TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY WHERE NguoiQuanLyId = @Me AND ISNULL(IsDeleted, 0) = 0 AND TaiKhoanId IS NOT NULL;
            INSERT #ct SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @Me OR NguoiChuTriId IN (SELECT Id FROM #nv);
            INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), NULL FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0
              AND (v.NguoiThucHienId = @Me OR v.NguoiKiemTraId = @Me OR v.AssignTo = @Me OR v.SenderId = @Me OR (v.SenderId IS NULL AND v.NguoiTao = @u));
            /* Danh sách mã nhân viên / dự án viết thẳng vào câu lệnh (chỉ gồm GUID đọc từ CSDL, không có chữ người dùng gõ) để lọc TRƯỚC lớp RLS: 230 ms → ~20 ms ở PROD. */
            DECLARE @l1 NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(N'''' + CAST(Id AS NCHAR(36)) + N'''' AS NVARCHAR(MAX)), N',') FROM #nv),
                    @l2 NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(N'''' + CAST(Id AS NCHAR(36)) + N'''' AS NVARCHAR(MAX)), N',') FROM #ct), @q NVARCHAR(MAX);
            IF @l1 IS NOT NULL OR @l2 IS NOT NULL
            BEGIN
                SET @q = N'INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), NULL
                    FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND (1 = 0'
                    + ISNULL(N' OR v.NguoiThucHienId IN (' + @l1 + N') OR v.NguoiKiemTraId IN (' + @l1 + N') OR v.AssignTo IN (' + @l1 + N')', N'')
                    + ISNULL(N' OR v.DuAnId IN (' + @l2 + N')', N'') + N') AND NOT EXISTS (SELECT 1 FROM #cv x WHERE x.Id = v.Id)';
                EXEC sys.sp_executesql @q;
            END
            UPDATE v SET TheoTen = 1 FROM #cv v WHERE v.Ten LIKE @p1 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p2 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p3 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p4 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p5 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p6 COLLATE Latin1_General_CI_AI;
        END
        DELETE t FROM #tep t WHERE NOT EXISTS (SELECT 1 FROM #cv v WHERE v.Id = t.CongViecId);   -- tệp của việc ngoài phạm vi: bỏ
        UPDATE t SET Noi = LEFT(v.Ten, 200), DuAnId = v.DuAnId, Ngay = v.Ngay FROM #tep t JOIN #cv v ON v.Id = t.CongViecId;
        SET @jCv = (
            SELECT v.Id, LEFT(v.Ten, 300) AS Ten, d.MaDuAn, d.TenDuAn,
                   (SELECT LTRIM(CONCAT(k.HoLot, N' ', k.Ten)) FROM dbo.TAIKHOAN k WHERE k.Id = v.Nguoi) AS Nguoi,
                   CONVERT(VARCHAR(10), v.Han, 23) AS Han, CAST(CASE WHEN v.Tt = 6 THEN 1 ELSE 0 END AS BIT) AS Xong,
                   CAST(CASE WHEN ISNULL(v.Tt, 0) <> 6 AND v.Han < @HomNay THEN 1 ELSE 0 END AS BIT) AS QuaHan,
                   (SELECT s.KetQua FROM dbo.DUAN_CONGVIEC_SAO s WHERE s.CongViecId = v.Id) AS Sao
            FROM (SELECT TOP (@So) *, CASE WHEN Ten LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END AS H FROM #cv WHERE TheoTen = 1
                  ORDER BY CASE WHEN Ten LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, CASE WHEN Tt = 6 THEN 1 ELSE 0 END, Ngay DESC) v
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
            ORDER BY v.H, CASE WHEN v.Tt = 6 THEN 1 ELSE 0 END, v.Ngay DESC FOR JSON PATH);
    END

    /* ---------- 3) NHÂN SỰ (trạng thái hôm nay: FE ghép từ bảng công khai «Ai có mặt hôm nay» — một nguồn) ---------- */
    DECLARE @jNs NVARCHAR(MAX) = CASE WHEN @cNs = 1 AND (@Gan = 0 OR @GanNs = 1) THEN (
        SELECT TOP (@So) n.Id, n.MaNhanSu, n.HoTen, cv.TenChucVu AS ChucVu, pb.TenGoi AS PhongBan, ISNULL(n.IsActived, 1) AS IsActived
        FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
        CROSS APPLY (SELECT CONCAT(n.HoTen, N' ', n.MaNhanSu, CASE WHEN @SoNgan = 0 THEN CONCAT(N' ', n.CCCD, N' ', n.SoDienThoai) END) COLLATE Latin1_General_CI_AI AS X) t
        WHERE ISNULL(n.IsDeleted, 0) = 0
          AND ((@Gan = 1 AND n.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NsIds')))
            OR (@Gan = 0 AND t.X LIKE @p1 AND t.X LIKE @p2 AND t.X LIKE @p3 AND t.X LIKE @p4 AND t.X LIKE @p5 AND t.X LIKE @p6))
        ORDER BY ISNULL(n.IsActived, 1) DESC, CASE WHEN n.HoTen LIKE N'%' + @Cum COLLATE Latin1_General_CI_AI THEN 0 WHEN n.HoTen LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 1 ELSE 2 END, n.HoTen
        FOR JSON PATH) END;

    /* ---------- 4) TỆP hồ sơ dự án · văn bản — nối bản ghi gốc, dự án trong phạm vi ---------- */
    IF @Gan = 0 AND (@cHs = 1 OR @cVb = 1)
    BEGIN
        CREATE TABLE #th (Id UNIQUEIDENTIFIER, TenFile NVARCHAR(1000), TenMoRong NVARCHAR(100), DoLon BIGINT, Url NVARCHAR(2000), Nguon NVARCHAR(30), So NVARCHAR(200), DuAnId UNIQUEIDENTIFIER, Ngay DATETIME);
        IF @cHs = 1 INSERT #th SELECT t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, N'Hồ sơ dự án', NULL, h.DuAnId, h.NgayTao
            FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t JOIN dbo.DUAN_HOSODUAN h ON h.Id = t.LienKetId
            WHERE ISNULL(h.IsDeleted, 0) = 0 AND t.TenFile LIKE @p1 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p2 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p3 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p4 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p5 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p6 COLLATE Latin1_General_CI_AI;
        IF @cVb = 1 INSERT #th SELECT t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, N'Văn bản', LEFT(b.SoVanBan, 100), b.DuAnId, b.NgayTao
            FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t JOIN dbo.DUAN_QUANLYVANBAN b ON b.Id = t.LienKetQLVBId
            WHERE ISNULL(b.isDeleted, 0) = 0 AND t.TenFile LIKE @p1 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p2 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p3 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p4 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p5 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p6 COLLATE Latin1_General_CI_AI;
        IF EXISTS (SELECT 1 FROM #th)
            INSERT #tep SELECT t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, t.Nguon, LEFT(CONCAT(t.So + N' · ', d.TenDuAn), 200), NULL, d.Id, t.Ngay
            FROM #th t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE @cDaHet = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@u) p WHERE p.DuAnId = t.DuAnId)
               OR t.DuAnId IN (SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1 AND DuAnId IS NOT NULL);
    END
    DECLARE @jTep NVARCHAR(MAX) = (SELECT TOP (@So) Id, TenFile, TenMoRong, DoLon, Url, Nguon, Noi, CongViecId, DuAnId, CONVERT(VARCHAR(19), Ngay, 126) AS Ngay,
                                          CASE WHEN TenFile LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END AS Hang
                                   FROM #tep ORDER BY Hang, Ngay DESC FOR JSON PATH);

    SELECT (SELECT DuAn = JSON_QUERY(ISNULL(@jDa, N'[]')), CongViec = JSON_QUERY(ISNULL(@jCv, N'[]')), NhanSu = JSON_QUERY(ISNULL(@jNs, N'[]')), Tep = JSON_QUERY(ISNULL(@jTep, N'[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

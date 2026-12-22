/* =====================================================================================
   04/12/2026 — «HỒ SƠ CHUNG» 5 tab (hình Drive nhóm 5: «Hồ sơ mẫu chung · Hồ sơ dự án · Hồ sơ đang quyết toán · Hồ sơ đã quyết toán · Hồ sơ lưu trữ»,
   lưới: Số ký hiệu văn bản · Ngày tháng văn bản · Ngày đến · Số đến · Loại văn bản · Trích yếu nội dung · Nơi gửi · Thao tác; «Từ ngày – Đến ngày»; «XUẤT HỒ SƠ»).
   SP MỚI CHỈ ĐỌC. Chạy giống hệt trên DEV và PROD. Quyền: dùng chung «Hồ sơ dự án» (BE XEM) — không tạo quyền mới.
   Nguồn dùng lại (giống sp_DUAN_HSQT_NguonVanBan, nhưng cho nhiều dự án):
     VANBAN (Quản lý văn bản) · HOSODUAN (Hồ sơ dự án) · PHAPLY · HOPDONG · PHULUC · NGHIEMTHU
     Hồ sơ đang / đã quyết toán = dòng «đã nộp» của phiếu giao nhận DUAN_HSQT_PHIEU (TrangThai 0–1 / 2)
     Hồ sơ lưu trữ = hồ sơ của dự án đã hoàn tất (giai đoạn GD05 hoặc tiến độ ≥ 100) — cùng quy ước sp_QCV_DuAnCuaToi
     Hồ sơ mẫu chung = biểu mẫu dùng chung (DUAN_HOSO_MAU) + danh mục hồ sơ quyết toán (DUAN_HSQT_MAU) + loại hồ sơ mẫu nghiệp vụ (NGHIEPVU_HOSOMAU)
   @iJson: {Tab: MAU|DUAN|DANGQT|DAQT|LUUTRU, DuAnId?, TuNgay?, DenNgay?, TextSearch?}
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HoSoChung
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Tab varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.Tab'), ''), 'DUAN')),
            @DuAn uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @Tu date = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date),
            @Den date = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date),
            @Q nvarchar(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TextSearch'))), N'');
    IF @Tab NOT IN ('MAU', 'DUAN', 'DANGQT', 'DAQT', 'LUUTRU') SET @Tab = 'DUAN';

    -- trạng thái dự án: phiếu quyết toán mới nhất + hoàn tất
    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn,
           TTQT = (SELECT TOP 1 p.TrangThai FROM dbo.DUAN_HSQT_PHIEU p WHERE p.DuAnId = d.Id AND p.IsDeleted = 0 ORDER BY p.NgayTao DESC),
           HoanTat = CAST(CASE WHEN ISNULL(g.Ma, '') = 'GD05' OR ISNULL(d.TienDo, 0) >= 100 THEN 1 ELSE 0 END AS bit)
    INTO #DA
    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAn IS NULL OR d.Id = @DuAn);

    DECLARE @nDang int = (SELECT COUNT(*) FROM #DA WHERE TTQT < 2), @nDa int = (SELECT COUNT(*) FROM #DA WHERE TTQT = 2), @nLuu int = (SELECT COUNT(*) FROM #DA WHERE HoanTat = 1);

    CREATE TABLE #R (Nguon varchar(20), TenNguon nvarchar(60), NguonId uniqueidentifier, DuAnId uniqueidentifier, MaDuAn nvarchar(100), TenDuAn nvarchar(500),
                     SoKyHieu nvarchar(200), NgayVanBan date, NgayDen date, SoDen nvarchar(100), LoaiVanBan nvarchar(200), TrichYeu nvarchar(max), NoiGui nvarchar(500),
                     SoTep int, Url nvarchar(1000), PhienBan nvarchar(50));

    IF @Tab = 'MAU'
    BEGIN
        INSERT #R (Nguon, TenNguon, NguonId, SoKyHieu, NgayVanBan, LoaiVanBan, TrichYeu, NoiGui, PhienBan)
        SELECT 'BIEUMAU', N'Biểu mẫu dùng chung', m.Id, NULL, CAST(ISNULL(m.NgaySua, m.NgayTao) AS date), ISNULL(m.Nhom, N'Biểu mẫu'), m.Ten + ISNULL(N' — ' + NULLIF(m.MoTa, N''), N''), NULL, m.PhienBan
        FROM dbo.DUAN_HOSO_MAU m WHERE ISNULL(m.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'MAUQT', N'Danh mục hồ sơ quyết toán', m.Id, CAST(m.ThuTu AS nvarchar(20)), CAST(m.NgayTao AS date), ISNULL(m.DVT, N'Hồ sơ') + CASE WHEN m.BatBuoc = 1 THEN N' · bắt buộc' ELSE N' · nếu có' END, m.NoiDung, NULL, NULL
        FROM dbo.DUAN_HSQT_MAU m WHERE m.IsDeleted = 0
        UNION ALL
        SELECT 'HOSOMAU', N'Hồ sơ mẫu nghiệp vụ', h.Id, NULL, CAST(ISNULL(h.NgaySua, h.NgayTao) AS date), N'Loại hồ sơ', ISNULL(l.TenGoi, N'(chưa đặt loại)'), NULL, NULL
        FROM dbo.NGHIEPVU_HOSOMAU h LEFT JOIN dbo.DM_LOAIHOSO l ON l.Id = h.LoaiHoSoId WHERE ISNULL(h.IsDeleted, 0) = 0;
    END
    ELSE IF @Tab IN ('DANGQT', 'DAQT')
    BEGIN
        INSERT #R (Nguon, TenNguon, NguonId, DuAnId, MaDuAn, TenDuAn, SoKyHieu, NgayVanBan, LoaiVanBan, TrichYeu, NoiGui, SoTep)
        SELECT 'HSQT', N'Phiếu giao nhận hồ sơ quyết toán', p.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, dg.SoKyHieu, dg.NgayVanBan,
               ISNULL(dg.DVT, N'Hồ sơ') + ISNULL(N' × ' + CAST(dg.SoLuong AS nvarchar(10)), N''), dg.NoiDung, p.BenGiao, NULL
        FROM dbo.DUAN_HSQT_PHIEU p
        JOIN #DA a ON a.DuAnId = p.DuAnId
        JOIN dbo.DUAN_HSQT_DONG dg ON dg.PhieuId = p.Id AND dg.IsDeleted = 0 AND dg.Nhom = 'NOP'
        WHERE p.IsDeleted = 0
          AND p.Id = (SELECT TOP 1 p2.Id FROM dbo.DUAN_HSQT_PHIEU p2 WHERE p2.DuAnId = p.DuAnId AND p2.IsDeleted = 0 ORDER BY p2.NgayTao DESC)
          AND ((@Tab = 'DANGQT' AND p.TrangThai < 2) OR (@Tab = 'DAQT' AND p.TrangThai = 2));
    END
    ELSE
    BEGIN
        -- DUAN: mọi hồ sơ của dự án · LUUTRU: chỉ dự án đã hoàn tất
        DELETE #DA WHERE @Tab = 'LUUTRU' AND HoanTat = 0;
        INSERT #R (Nguon, TenNguon, NguonId, DuAnId, MaDuAn, TenDuAn, SoKyHieu, NgayVanBan, NgayDen, LoaiVanBan, TrichYeu, NoiGui, SoTep, Url)
        SELECT 'VANBAN', N'Quản lý văn bản', v.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, v.SoVanBan, CAST(v.NgayPhatHanh AS date), CAST(v.NgayNhan AS date),
               ISNULL(l.TenGoi, N'Văn bản'), v.NoiDung, v.CoQuanPhatHanh,
               (SELECT COUNT(*) FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t WHERE t.LienKetQLVBId = v.Id),
               (SELECT TOP 1 t.Url FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t WHERE t.LienKetQLVBId = v.Id)
        FROM dbo.DUAN_QUANLYVANBAN v JOIN #DA a ON a.DuAnId = v.DuAnId LEFT JOIN dbo.DM_LOAIVANBAN l ON l.Id = v.LoaiVanBanId
        WHERE ISNULL(v.isDeleted, 0) = 0
        UNION ALL
        SELECT 'HOSODUAN', N'Hồ sơ dự án', h.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, NULL, CAST(h.NgayTao AS date), NULL, ISNULL(lh.TenGoi, N'Hồ sơ'), ISNULL(lh.TenGoi, N'Hồ sơ dự án'), NULL,
               (SELECT COUNT(*) FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t WHERE t.LienKetId = h.Id),
               (SELECT TOP 1 t.Url FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t WHERE t.LienKetId = h.Id)
        FROM dbo.DUAN_HOSODUAN h JOIN #DA a ON a.DuAnId = h.DuAnId LEFT JOIN dbo.DM_LOAIHOSO lh ON lh.Id = h.LoaiHoSoId
        WHERE ISNULL(h.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'PHAPLY', N'Hồ sơ pháp lý', pl.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, pl.SoVanBan, CAST(pl.NgayBanHanh AS date), NULL, N'Hồ sơ pháp lý', pl.TenHoSo, pl.CoQuanBanHanh,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = pl.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_HOSOPHAPLY pl JOIN #DA a ON a.DuAnId = pl.DuAnId WHERE ISNULL(pl.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'HOPDONG', N'Hợp đồng', hd.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, hd.SoHopDong, CAST(hd.NgayKy AS date), NULL, N'Hợp đồng', ISNULL(hd.TenHopDong, N'Hợp đồng'), hd.NhaThau,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = hd.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_HOPDONG hd JOIN #DA a ON a.DuAnId = hd.DuAnId WHERE ISNULL(hd.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'PHULUC', N'Phụ lục hợp đồng', pl.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, pl.SoPhuLuc, CAST(pl.NgayKy AS date), NULL, N'Phụ lục hợp đồng', ISNULL(pl.NoiDung, N'Phụ lục hợp đồng'), NULL,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = pl.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_PHULUCHD pl JOIN #DA a ON a.DuAnId = pl.DuAnId WHERE ISNULL(pl.IsDeleted, 0) = 0
        UNION ALL
        SELECT 'NGHIEMTHU', N'Nghiệm thu khối lượng', nt.Id, a.DuAnId, a.MaDuAn, a.TenDuAn, nt.SoBienBan, CAST(nt.NgayNghiemThu AS date), NULL, N'Biên bản nghiệm thu',
               ISNULL(N'Biên bản nghiệm thu ' + nt.TenDot, N'Biên bản nghiệm thu'), NULL,
               (SELECT COUNT(*) FROM dbo.KT_DINHKEM t WHERE t.RefId = nt.Id AND t.IsDeleted = 0), NULL
        FROM dbo.DUAN_QUANLYDUAN_NGHIEMTHU_KL nt JOIN #DA a ON a.DuAnId = nt.DuAnId WHERE ISNULL(nt.IsDeleted, 0) = 0;
    END

    -- 0: dòng (lọc ngày theo ngày văn bản, rơi về ngày đến; tìm không dấu, không phân biệt hoa thường)
    SELECT TOP 3000 Id = CAST(r.NguonId AS varchar(36)), r.Nguon, r.TenNguon, DuAnId = CAST(r.DuAnId AS varchar(36)), r.MaDuAn, r.TenDuAn,
           r.SoKyHieu, r.NgayVanBan, r.NgayDen, r.SoDen, r.LoaiVanBan, r.TrichYeu, r.NoiGui, r.SoTep, r.Url, r.PhienBan
    FROM #R r
    WHERE (@Tu IS NULL OR COALESCE(r.NgayVanBan, r.NgayDen) >= @Tu)
      AND (@Den IS NULL OR COALESCE(r.NgayVanBan, r.NgayDen) <= @Den)
      AND (@Q IS NULL OR REPLACE(CONCAT(r.SoKyHieu, N' ', r.TrichYeu, N' ', r.NoiGui, N' ', r.LoaiVanBan, N' ', r.MaDuAn, N' ', r.TenDuAn, N' ', r.TenNguon) COLLATE Latin1_General_CI_AI, N'đ', N'd')
                         LIKE N'%' + REPLACE(@Q COLLATE Latin1_General_CI_AI, N'đ', N'd') + N'%')   -- không dấu, không phân biệt hoa thường; đ = d
    ORDER BY CASE WHEN @Tab = 'MAU' THEN r.Nguon END, CASE WHEN @Tab = 'MAU' THEN TRY_CAST(r.SoKyHieu AS int) END,   -- mẫu: theo nhóm + số thứ tự
             COALESCE(r.NgayVanBan, r.NgayDen) DESC, r.MaDuAn, TRY_CAST(r.SoKyHieu AS int), r.SoKyHieu;

    -- 1: đếm dự án theo tab (huy hiệu trên tab; không theo bộ lọc ngày)
    SELECT DangQT = @nDang, DaQT = @nDa, LuuTru = @nLuu, Tab = @Tab;
END
GO

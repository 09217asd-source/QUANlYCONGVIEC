/* ============================================================================
   12/12/2026 — NHẮC DỰ ÁN QUÁ HẠN / THIẾU THÔNG TIN + BÁO CÁO TUẦN LÊN CỬA SỔ NHẮC GÓC DƯỚI PHẢI
   Chủ dự án: «Bổ sung thêm thông báo nhắc những dự án đã quá hạn, chưa đủ thông tin đến người có thẩm quyền, nhắc đến khi nào
   đủ thông tin thì thôi» · «Nhắc quá hạn và vào cập nhật. Đối với những thông tin khác không đầy đủ (cần thiết) thì nhắc thêm
   cho người chủ trì dự án» · «Các báo cáo tuần thì nhắc theo chức năng đã có và cho hiện cửa sổ nhỏ góc cuối bên phải».

   1) sp_DUAN_QuaHanThieuTT_GuiNhac (job NhacVanHanh 30′, từ NHAC_BOSUNG.GioGui giờ):
      - dự án chưa kết thúc (TrangThaiDuAnId <> 6) đã QUÁ HẠN (ThoiGianKetThuc < hôm nay) → MỌI người có thẩm quyền nội bộ
        (fn_DUAN_NguoiThamQuyen: chủ trì, quản lý chấm công, uỷ quyền, phụ trách chính; KHÔNG gửi người chỉ là đối tác;
        người đã tắt «Thông báo dự án của tôi» với dự án đó thì thôi, trừ chủ trì);
      - THIẾU THÔNG TIN cần thiết → CHỈ chủ trì: ngày bắt đầu · hạn hoàn thành · chủ đầu tư / khách hàng · phân loại dự án ·
        tỉnh / thành phố (chủ trì trống: nhắc giao chủ trì đã có ở N8 sp_DUAN_ThanhPhan_GuiNhac);
      - mỗi người MỖI NGÀY: 1 tin / dự án (bấm mở thẳng popup Cập nhật dự án /QuanLyDuAn/Index?sua=<id>), từ GopTu (4) dự án
        trở lên thì gộp 1 tin; dự án quá hạn không có ai phụ trách + dự án quá hạn trên LenCeoNgay (7) ngày → 1 tin tổng cho ceo;
      - «nhắc đến khi đủ thì thôi»: tin hôm qua / tin của dự án đã đủ tự ẩn (DaAn = 1) ở lần chạy kế tiếp (≤ 30′).
      Tắt / chỉnh: Cấu hình chung › Nhắc bổ sung › «Dự án quá hạn / thiếu thông tin» (NHAC_BOSUNG.QuaHanThieuTT.Bat/GopTu/LenCeoNgay).
   2) sp_DUAN_HanDuAn_GuiNhac (N2): khi QuaHanThieuTT bật → bỏ phần «đã quá hạn gộp tuần → chủ trì» và «quá 7 ngày → ceo»
      (đã nằm trong 1); giữ nhắc còn 7 ngày / hết hạn hôm nay. Tắt QuaHanThieuTT → N2 gửi như cũ.
   3) sp_DUAN_BaoCaoTuan_NhacGoc: KHÔNG đổi luật nhắc báo cáo tuần (sp_DUAN_BaoCao_NhacTuan vẫn tạo việc HT_HOATDONG theo thứ/giờ
      cấu hình từng dự án, người phụ trách / gộp người QLDA); thủ tục này đọc các việc nhắc đang mở tuần này → mỗi người 1 thông báo
      «warn» (hiện ở cửa sổ nhắc góc dưới phải), tự ẩn khi đã gửi báo cáo / việc nhắc đóng. Tắt: NHAC_BOSUNG.BaoCaoTuan.Bat.
   Không bảng mới, không ALTER bảng EF, không quyền mới. Idempotent (CREATE OR ALTER).
   Phục hồi: _saoluu_nhac_quahan_thieutt_truoc_12-12.sql.
   ĐÃ CHẠY: DEV + PROD ✓ 12/12 (chủ dự án «Chạy PROD»; md5 khớp — số md5 ghi trong DOCUMENTS/ClaudeMemory/nhac-quahan-thieutt-baocaotuan-1212.md;
   thử DEV: 12 tin 0,32 s, lần 2 = 0, dự án đã đủ → tin ẩn, ngày sau tin hôm trước ẩn; thử PROD huỷ: 21 tin / 13 người, báo cáo tuần 9 tin)
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QuaHanThieuTT_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE()), @nt NVARCHAR(256) = N'he-thong:nhacbs-quahanthieutt';
    IF dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.Bat', 1) = 0
    BEGIN   -- tắt: ẩn các tin còn treo
        UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaAn = 1 WHERE NguoiTao = @nt AND ISNULL(DaAn, 0) = 0;
        SELECT 0 SoChuong; RETURN;
    END
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) BEGIN SELECT 0 SoChuong; RETURN; END
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @gop INT = dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.GopTu', 4),
            @lenCeo INT = dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.LenCeoNgay', 7),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    IF @gop < 2 SET @gop = 2;

    /* dự án đang chạy: quá hạn và/hoặc thiếu thông tin cần thiết */
    SELECT da.Id, MaDuAn = ISNULL(NULLIF(LTRIM(RTRIM(da.MaDuAn)), N''), N'(chưa mã)'), TenDuAn = ISNULL(da.TenDuAn, N''), ChuTriId = ct.Id,
           QuaHan = CASE WHEN da.ThoiGianKetThuc IS NOT NULL AND CAST(da.ThoiGianKetThuc AS DATE) < @ngay THEN DATEDIFF(DAY, CAST(da.ThoiGianKetThuc AS DATE), @ngay) END,
           Han = CAST(da.ThoiGianKetThuc AS DATE),
           Thieu = NULLIF(STUFF(CONCAT(
                CASE WHEN da.ThoiGianBatDau IS NULL THEN N', ngày bắt đầu' END,
                CASE WHEN da.ThoiGianKetThuc IS NULL THEN N', hạn hoàn thành' END,
                CASE WHEN da.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(da.ChuDauTu)), N'') IS NULL THEN N', chủ đầu tư / khách hàng' END,
                CASE WHEN da.LoaiDuAnId IS NULL THEN N', phân loại dự án' END,
                CASE WHEN da.TinhThanhId IS NULL THEN N', tỉnh / thành phố' END), 1, 2, N''), N'')
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.IsActived, 1) = 1 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6;
    DELETE #da WHERE QuaHan IS NULL AND (Thieu IS NULL OR ChuTriId IS NULL);

    /* người nhận × dự án: quá hạn → người có thẩm quyền nội bộ; thiếu thông tin → chủ trì */
    SELECT DuAnId = d.Id, n.UserId, LaChuTri = CAST(CASE WHEN n.UserId = d.ChuTriId THEN 1 ELSE 0 END AS BIT)
    INTO #nhan
    FROM #da d CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(d.Id, @ngay) n
    WHERE d.QuaHan IS NOT NULL AND n.ChiDoiTac = 0
      AND (n.UserId = d.ChuTriId OR dbo.fn_DUAN_TB_CheDo(n.UserId, d.Id, 'DAYDU') <> 'TAT');
    INSERT #nhan (DuAnId, UserId, LaChuTri)
    SELECT d.Id, d.ChuTriId, 1 FROM #da d
    WHERE d.ChuTriId IS NOT NULL AND d.Thieu IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id AND x.UserId = d.ChuTriId);

    SELECT x.UserId, d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.QuaHan, d.Han, Thieu = CASE WHEN x.LaChuTri = 1 THEN d.Thieu END,
           Dong = CONCAT(N'• ', d.MaDuAn, CASE WHEN d.TenDuAn <> N'' THEN N' – ' + LEFT(d.TenDuAn, 80) END, N': ',
                         CASE WHEN d.QuaHan IS NOT NULL THEN CONCAT(N'quá hạn ', d.QuaHan, N' ngày') END,
                         CASE WHEN d.QuaHan IS NOT NULL AND x.LaChuTri = 1 AND d.Thieu IS NOT NULL THEN N'; ' END,
                         CASE WHEN x.LaChuTri = 1 AND d.Thieu IS NOT NULL THEN N'thiếu ' + d.Thieu END)
    INTO #m
    FROM #nhan x JOIN #da d ON d.Id = x.DuAnId
    WHERE d.QuaHan IS NOT NULL OR (x.LaChuTri = 1 AND d.Thieu IS NOT NULL);

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    ;WITH so AS (SELECT UserId, n = COUNT(*), nQua = SUM(CASE WHEN QuaHan IS NOT NULL THEN 1 ELSE 0 END), nThieu = SUM(CASE WHEN Thieu IS NOT NULL THEN 1 ELSE 0 END) FROM #m GROUP BY UserId)
    -- dưới @gop dự án: mỗi dự án một tin, bấm mở thẳng popup Cập nhật dự án
    INSERT #NhacGui
    SELECT m.UserId,
           CONCAT(CASE WHEN m.QuaHan IS NOT NULL THEN CONCAT(N'Dự án quá hạn ', m.QuaHan, N' ngày') ELSE N'Dự án thiếu thông tin' END, N' · ', m.MaDuAn),
           CONCAT(N'Dự án ', m.MaDuAn, CASE WHEN m.TenDuAn <> N'' THEN N' – ' + m.TenDuAn END, N'. ',
                  CASE WHEN m.QuaHan IS NOT NULL THEN CONCAT(N'Đã quá hạn hoàn thành ', CONVERT(VARCHAR(10), m.Han, 103), N' (', m.QuaHan, N' ngày): gia hạn hoặc chuyển trạng thái Kết thúc nếu đã xong. ') END,
                  CASE WHEN m.Thieu IS NOT NULL THEN N'Còn thiếu: ' + m.Thieu + N'. ' END,
                  N'Bấm để mở cập nhật dự án — nhắc mỗi ngày đến khi đủ.'),
           N'/QuanLyDuAn/Index?sua=' + LOWER(CAST(m.DuAnId AS VARCHAR(36))), 'warn',
           CONCAT(N'QHTT|', CAST(m.DuAnId AS VARCHAR(36)), N'|', @d8, N'|', CASE WHEN m.QuaHan IS NULL THEN 0 ELSE 1 END, N'|', CHECKSUM(ISNULL(m.Thieu, N'')))
    FROM #m m JOIN so ON so.UserId = m.UserId WHERE so.n < @gop;
    -- từ @gop dự án: một tin gộp / ngày
    ;WITH so AS (SELECT UserId, n = COUNT(*), nQua = SUM(CASE WHEN QuaHan IS NOT NULL THEN 1 ELSE 0 END), nThieu = SUM(CASE WHEN Thieu IS NOT NULL THEN 1 ELSE 0 END) FROM #m GROUP BY UserId)
    INSERT #NhacGui
    SELECT so.UserId,
           CONCAT(so.n, N' dự án cần cập nhật', N' (', NULLIF(CONCAT(CASE WHEN so.nQua > 0 THEN CONCAT(so.nQua, N' quá hạn') END,
                  CASE WHEN so.nQua > 0 AND so.nThieu > 0 THEN N', ' END, CASE WHEN so.nThieu > 0 THEN CONCAT(so.nThieu, N' thiếu thông tin') END), N''), N')'),
           CONCAT((SELECT STRING_AGG(CAST(z.Dong AS NVARCHAR(MAX)), NCHAR(10)) WITHIN GROUP (ORDER BY z.QuaHan DESC, z.MaDuAn)
                   FROM (SELECT TOP 15 Dong, QuaHan = ISNULL(QuaHan, -1), MaDuAn FROM #m WHERE UserId = so.UserId ORDER BY ISNULL(QuaHan, -1) DESC, MaDuAn) z),
                  CASE WHEN so.n > 15 THEN CONCAT(NCHAR(10), N'… và ', so.n - 15, N' dự án khác') END,
                  NCHAR(10), N'Gia hạn / chuyển Kết thúc dự án quá hạn, bổ sung thông tin còn thiếu — nhắc mỗi ngày đến khi đủ.'),
           CASE WHEN so.nQua > 0 THEN N'/QuanLyDuAn_QuaHan' ELSE N'/QuanLyDuAn/Index' END, 'warn',
           CONCAT(N'QHTT-GOP|', @d8, N'|', so.n, N'|', so.nQua)
    FROM so WHERE so.n >= @gop;

    -- ceo: dự án quá hạn không có ai phụ trách + quá hạn trên @lenCeo ngày — một tin tổng / ngày
    IF @ceo IS NOT NULL
    BEGIN
        DECLARE @nKoAi INT = (SELECT COUNT(*) FROM #da d WHERE d.QuaHan IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id)),
                @nLau INT = (SELECT COUNT(*) FROM #da WHERE QuaHan > @lenCeo);
        IF @nKoAi + @nLau > 0
            INSERT #NhacGui
            SELECT @ceo,
                   CONCAT(N'Dự án quá hạn: ', @nLau, N' dự án quá trên ', @lenCeo, N' ngày', CASE WHEN @nKoAi > 0 THEN CONCAT(N', ', @nKoAi, N' chưa có ai phụ trách') END),
                   CONCAT(N'Lâu nhất: ', (SELECT STRING_AGG(CAST(CONCAT(z.MaDuAn, N' (', z.QuaHan, N' ngày', CASE WHEN z.KoAi = 1 THEN N', chưa ai phụ trách' END, N')') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY z.QuaHan DESC)
                                          FROM (SELECT TOP 10 d.MaDuAn, d.QuaHan, KoAi = CASE WHEN NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id) THEN 1 ELSE 0 END
                                                FROM #da d WHERE d.QuaHan > @lenCeo OR (d.QuaHan IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id))
                                                ORDER BY d.QuaHan DESC) z),
                          N'. Gia hạn, giao chủ trì hoặc chuyển trạng thái Kết thúc ở màn Dự án quá hạn — nhắc mỗi ngày đến khi hết.'),
                   N'/QuanLyDuAn_QuaHan', 'warn', CONCAT(N'QHTT-CEO|', @d8, N'|', @nLau, N'|', @nKoAi);
    END

    -- «nhắc đến khi đủ thì thôi»: tin cũ (hôm trước / dự án đã đủ / số đã đổi) tự ẩn
    UPDATE b SET DaAn = 1
    FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.NguoiTao = @nt AND ISNULL(b.DaAn, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM #NhacGui g WHERE g.UserId = b.UserId AND ISJSON(b.NoiDung) = 1 AND g.Khoa = JSON_VALUE(b.NoiDung, '$.Khoa'));
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'quahanthieutt';
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoTuan_NhacGoc
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE()), @nt NVARCHAR(256) = N'he-thong:nhacbs-baocaotuan';
    IF dbo.fn_HT_NhacBoSung_So('$.BaoCaoTuan.Bat', 1) = 0
    BEGIN
        UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaAn = 1 WHERE NguoiTao = @nt AND ISNULL(DaAn, 0) = 0;
        SELECT 0 SoChuong; RETURN;
    END
    -- tuần như sp_DUAN_BaoCao_NhacTuan (thứ Hai, độc lập @@DATEFIRST)
    DECLARE @Today DATE = CAST(@bg AS DATE);
    DECLARE @Monday DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7), @Today);
    DECLARE @Label VARCHAR(20) = CAST(DATEPART(ISO_WEEK, @Monday) AS VARCHAR(2)) + '/' + CAST(YEAR(DATEADD(DAY, 3, @Monday)) AS VARCHAR(4));

    -- việc nhắc báo cáo tuần đang mở của tuần này (do chức năng sẵn có tạo); dự án đã có báo cáo tuần thì bỏ dù việc chưa đóng
    SELECT h.NguoiDuocGiaoId UserId, h.RefType, h.RefId, h.RefTen, h.RefUrl, h.TieuDe, h.NoiDung
    INTO #h
    FROM dbo.HT_HOATDONG h
    WHERE h.RefType IN ('DUAN_BAOCAO_NHAC', 'DUAN_BAOCAO_NHAC_GOP') AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0
      AND h.NgayTao >= @Monday AND h.NguoiDuocGiaoId IS NOT NULL;
    DELETE x FROM #h x
    WHERE x.RefType = 'DUAN_BAOCAO_NHAC'
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = x.RefId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
                     AND ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS DATE)) >= @Monday)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
                   WHERE c.DuAnId = x.RefId AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = x.RefId AND (ISNULL(d.IsDeleted, 0) = 1 OR ISNULL(d.TrangThaiDuAnId, 0) = 6)));

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    ;WITH so AS (SELECT UserId, nDa = SUM(CASE WHEN RefType = 'DUAN_BAOCAO_NHAC' THEN 1 ELSE 0 END), nGop = SUM(CASE WHEN RefType = 'DUAN_BAOCAO_NHAC_GOP' THEN 1 ELSE 0 END) FROM #h GROUP BY UserId)
    INSERT #NhacGui
    SELECT so.UserId,
           CASE WHEN so.nDa = 1 AND so.nGop = 0 THEN CONCAT(N'Lập báo cáo tuần ', @Label, N' · ', (SELECT TOP 1 LEFT(RefTen, 200) FROM #h WHERE UserId = so.UserId))
                WHEN so.nDa = 0 THEN (SELECT TOP 1 TieuDe FROM #h WHERE UserId = so.UserId AND RefType = 'DUAN_BAOCAO_NHAC_GOP')
                ELSE CONCAT(N'Lập báo cáo tuần ', @Label, N' — ', so.nDa, N' dự án', CASE WHEN so.nGop > 0 THEN N' + dự án chưa có người phụ trách' END) END,
           CASE WHEN so.nDa = 1 AND so.nGop = 0 THEN (SELECT TOP 1 NoiDung FROM #h WHERE UserId = so.UserId)
                ELSE CONCAT(N'Dự án chưa có báo cáo nhanh tuần ', @Label, N' (hạn trước 9h thứ Sáu):', NCHAR(10),
                            (SELECT STRING_AGG(CAST(N'• ' + RefTen AS NVARCHAR(MAX)), NCHAR(10)) WITHIN GROUP (ORDER BY RefTen) FROM #h WHERE UserId = so.UserId AND RefType = 'DUAN_BAOCAO_NHAC'),
                            CASE WHEN so.nGop > 0 THEN NCHAR(10) + (SELECT TOP 1 NoiDung FROM #h WHERE UserId = so.UserId AND RefType = 'DUAN_BAOCAO_NHAC_GOP') END) END,
           CASE WHEN so.nDa = 1 AND so.nGop = 0 THEN (SELECT TOP 1 RefUrl FROM #h WHERE UserId = so.UserId) ELSE N'/XuLyCongViec/Index?baocao=1' END,
           'warn', CONCAT(N'BCTUAN|', @Label, N'|', so.nDa, N'|', so.nGop)
    FROM so;

    -- đã gửi báo cáo / việc nhắc đóng / tuần mới → ẩn tin cũ
    UPDATE b SET DaAn = 1
    FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.NguoiTao = @nt AND ISNULL(b.DaAn, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM #NhacGui g WHERE g.UserId = b.UserId AND ISJSON(b.NoiDung) = 1 AND g.Khoa = JSON_VALUE(b.NoiDung, '$.Khoa'));
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'baocaotuan';
END
GO

/* 2) N2 — bỏ phần quá hạn khi QuaHanThieuTT bật (bản gốc: _saoluu_nhac_quahan_thieutt_truoc_12-12.sql) */
/* ---------- N2: hạn dự án ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HanDuAn_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HanDuAn.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @truoc INT = dbo.fn_HT_NhacBoSung_So('$.HanDuAn.TruocNgay', 7),
            @lenCeo INT = dbo.fn_HT_NhacBoSung_So('$.HanDuAn.LenCeoNgay', 7),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    SELECT da.Id, da.MaDuAn, NhanId = ISNULL(ct.Id, @ceo), CoChuTri = CAST(CASE WHEN ct.Id IS NULL THEN 0 ELSE 1 END AS BIT), ConLai = DATEDIFF(DAY, @ngay, da.ThoiGianKetThuc), Han = CAST(da.ThoiGianKetThuc AS DATE)
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.IsActived, 1) = 1 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6 AND da.ThoiGianKetThuc IS NOT NULL
      AND DATEDIFF(DAY, @ngay, da.ThoiGianKetThuc) <= @truoc;
    IF NOT EXISTS (SELECT 1 FROM #da) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    -- mốc còn @truoc ngày / hết hạn hôm nay: mỗi dự án một chuông / mốc
    INSERT #NhacGui
    SELECT d.NhanId, CASE WHEN d.ConLai = 0 THEN N'Dự án hết hạn hôm nay · ' ELSE CONCAT(N'Dự án còn ', d.ConLai, N' ngày đến hạn · ') END + ISNULL(d.MaDuAn, N''),
           CONCAT(N'Dự án ', ISNULL(d.MaDuAn, N''), N' kết thúc theo kế hoạch ngày ', CONVERT(VARCHAR(10), d.Han, 103),
                  N'. Cập nhật tiến độ, gia hạn hoặc chuyển trạng thái Kết thúc nếu đã xong.'),
           N'/QuanLyDuAn_QuaHan', CASE WHEN d.ConLai = 0 THEN 'bad' ELSE 'warn' END,
           CONCAT(N'HANDA|', CAST(d.Id AS VARCHAR(36)), N'|', CONVERT(CHAR(8), d.Han, 112), N'|', d.ConLai)
    FROM #da d WHERE d.ConLai IN (@truoc, 0);
    -- đã quá hạn: chủ trì một tin gộp / tuần
    -- 12/12/2026: khi bật «Dự án quá hạn / thiếu thông tin» (NHAC_BOSUNG.QuaHanThieuTT, mặc định bật) thì phần quá hạn do sp_DUAN_QuaHanThieuTT_GuiNhac gửi mỗi ngày → bỏ ở đây để không báo trùng
    IF dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.Bat', 1) = 0
    INSERT #NhacGui
    SELECT d.NhanId, CONCAT(COUNT(*), N' dự án bạn chủ trì đã quá hạn'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(d.MaDuAn, N'?'), N' (', -d.ConLai, N' ngày)') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY d.ConLai),
                  N'. Gia hạn ngày kết thúc hoặc chuyển trạng thái Kết thúc để hết nhắc.'),
           N'/QuanLyDuAn_QuaHan', 'bad', CONCAT(N'HANDA-QUA|', @tuan)
    FROM #da d WHERE d.ConLai < 0 AND d.CoChuTri = 1 GROUP BY d.NhanId;   -- dự án chưa chủ trì: nằm trong tin tổng của ceo
    -- quá @lenCeo ngày: ceo một tin gộp / tuần — 10 dự án lâu nhất + số chưa có chủ trì
    DECLARE @nCeo INT = (SELECT COUNT(*) FROM #da WHERE ConLai <= -@lenCeo), @nKoCt INT = (SELECT COUNT(*) FROM #da WHERE ConLai < 0 AND CoChuTri = 0);
    IF @nCeo > 0 AND @ceo IS NOT NULL AND dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.Bat', 1) = 0
        INSERT #NhacGui
        SELECT @ceo, CONCAT(@nCeo, N' dự án quá hạn trên ', @lenCeo, N' ngày', CASE WHEN @nKoCt > 0 THEN CONCAT(N' (', @nKoCt, N' chưa có chủ trì)') END),
               CONCAT(N'Lâu nhất: ', STRING_AGG(CAST(CONCAT(ISNULL(z.MaDuAn, N'?'), N' (', -z.ConLai, N' ngày', CASE WHEN z.CoChuTri = 0 THEN N', chưa chủ trì' END, N')') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY z.ConLai),
                      N'. Gia hạn, giao chủ trì hoặc chuyển trạng thái Kết thúc ở màn Dự án quá hạn.'),
               N'/QuanLyDuAn_QuaHan', 'bad', CONCAT(N'HANDA-CEO|', @tuan)
        FROM (SELECT TOP 10 MaDuAn, ConLai, CoChuTri FROM #da WHERE ConLai <= -@lenCeo ORDER BY ConLai) z;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'handuan';
END
GO

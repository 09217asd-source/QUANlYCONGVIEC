/* =====================================================================================================
   14/12/2026 — Luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán — Đ3 THÔNG BÁO
   (Đ1 + Đ2: tc_duyetphieu_4buoc_14-12.sql — chạy TRƯỚC tệp này)

   ĐÃ CHẠY: DEV (QUANLYDUAN_2024_DEV) 14/12/2026 (bản cuối 14/12 chiều: thêm người được uỷ quyền nhận tin + nhắc; md5 sp_TC_DuyetPhieu_GuiNhac 546AF7B1 ·
            fn_TC_DuyetNhac_So B2DD74F3 · sp_HT_ChoDuyet_GuiNhac 0CC04AD8 · sp_HT_SuKienNV_GuiNhac 3B29AA93; thử lại luồng với BE thật DEV đạt)
            · PROD 14/12/2026 ✓ (chủ dự án «Làm B rồi chạy PROD», sau tc_duyetphieu_4buoc_14-12.sql; md5 4/4 = DEV; xem thử lần đầu 8 tin;
              N1 gọi sp_TC_DuyetPhieu_GuiNhac nên job BE cũ vẫn gửi).

   BẢN 2 (14/12 trưa, tc_duyetphieu_nangcap_14-12.sql): link tin thêm &tcd=1 → mở thẳng khung duyệt nhanh. Chạy lại tệp an toàn (CREATE OR ALTER + chèn khi thiếu).
   BẢN 2 ĐÃ CHẠY DEV 14/12 — chỉ khối sp_TC_DuyetPhieu_GuiNhac (md5 AC7FFD25); PROD ✓ 14/12 chiều (md5 AC7FFD25, trước đó PROD 546AF7B1 = bản trước). Lên PROD: chỉ chạy khối GO chứa «PROCEDURE dbo.sp_TC_DuyetPhieu_GuiNhac» (không chạy lại cả tệp để khỏi đè N1/SuKienNV phiên khác có thể đã sửa).
            DEV … · PROD … (chưa)

   Thông báo đi qua DUAN_THONGBAO_NHACVIEC LoaiNhac 'TAICHINH' → chuông + cửa sổ nhắc + Telegram 1-1 (SYS_TELEGRAM_CONFIG.LoaiNhac
   có TAICHINH) + Zalo OA khi bật (ZALO_OA.LoaiNhac có TAICHINH). Chống trùng theo Khoa (sp_HT_Nhac_Gui).
   1) Báo ngay mỗi bước (sự kiện trong lịch sử phiếu, BE gọi ngay sau thao tác + job 30′ quét lại):
        - phiếu chuyển tới ai → người đó «chờ bạn duyệt / kiểm tra / duyệt chi» (+ người đang được người đó uỷ quyền duyệt);
        - người lập biết phiếu đã qua bước nào; trả lại / từ chối → người lập kèm lý do (mức đỏ);
        - CEO duyệt chi xong → người lập + kế toán của phiếu «chờ chi tiền».
   2) Nhắc lại: phiếu nằm ở một người ≥ NhacLaiGio giờ → cứ NhacLaiGio giờ một tin gộp (trong GioTu–GioDen);
      phiếu bị trả lại chưa gửi lại → nhắc người lập mỗi ngày.
   3) Leo thang: chờ ≥ LenQuanLyNgay ngày → quản lý trực tiếp người đang giữ (1 tin/ngày); ≥ LenCeoNgay ngày → ceo (1 tin/ngày).
   4) Bỏ 3 loại phiếu này khỏi nhắc chung N1 (sp_HT_ChoDuyet_GuiNhac) và khỏi tin cá nhân của sp_HT_SuKienNV_GuiNhac
      (tóm tắt cho lãnh đạo phòng giữ nguyên) để không nhận hai tin cùng việc.
   Cấu hình: HT_CAUHINH_CHUNG khoá TC_DUYET_NHAC (Cấu hình chung › «Duyệt phiếu tài chính: thông báo & nhắc»).

   N1 gọi luôn sp_TC_DuyetPhieu_GuiNhac (BE cũ chưa có dòng trong NhacVanHanh vẫn gửi được).
   PHỤC HỒI (cuối tệp): xoá job + cấu hình, chạy lại định nghĩa cũ N1 / SuKienNV lưu trong _bk_TC_DUYETNHAC_DINHNGHIA_20261214.
===================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo._bk_TC_DUYETNHAC_DINHNGHIA_20261214', 'U') IS NULL
    SELECT Ten = CAST(o.name AS NVARCHAR(200)), DinhNghia = OBJECT_DEFINITION(o.object_id), NgaySaoLuu = GETDATE()
    INTO dbo._bk_TC_DUYETNHAC_DINHNGHIA_20261214
    FROM sys.objects o WHERE o.name IN ('sp_HT_ChoDuyet_GuiNhac', 'sp_HT_SuKienNV_GuiNhac');
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_DUYET_NHAC')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('TC_DUYET_NHAC',
            CONCAT(N'{"Bat":true,"BaoNgay":true,"BaoNguoiLap":true,"NhacLaiGio":4,"GioTu":8,"GioDen":18,"NhacTraLai":true,"LenQuanLyNgay":2,"LenCeoNgay":4,"ApDungTu":"',
                   CONVERT(VARCHAR(19), GETDATE(), 126), N'"}'),
            N'Duyệt phiếu tạm ứng / thanh toán tạm ứng / đề nghị thanh toán: báo từng bước, nhắc lại, leo thang (tc_duyetphieu_thongbao_14-12.sql)',
            'claude:tc-duyet-1412', GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_TC_DuyetNhac_So (@iDuongDan NVARCHAR(200), @iMacDinh INT)
RETURNS INT
AS
BEGIN
    -- '$.Bat' → 1/0, '$.NhacLaiGio' → số; thiếu / sai → @iMacDinh (khoá TC_DUYET_NHAC, theo đơn vị qua vw_HT_CauHinhHieuLuc)
    DECLARE @g NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'TC_DUYET_NHAC');
    IF @g IS NULL OR ISJSON(@g) = 0 RETURN @iMacDinh;
    DECLARE @v NVARCHAR(4000) = JSON_VALUE(@g, @iDuongDan);
    RETURN CASE WHEN @v IS NULL THEN @iMacDinh WHEN @v = N'true' THEN 1 WHEN @v = N'false' THEN 0 ELSE ISNULL(TRY_CAST(@v AS INT), @iMacDinh) END;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_DuyetPhieu_GuiNhac
    @iBayGio DATETIME = NULL,
    @iXemThu BIT = 0          -- 1: chỉ trả danh sách sẽ gửi, không ghi
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_TC_DuyetNhac_So('$.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @apDung DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE((SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'TC_DUYET_NHAC'), '$.ApDungTu'), 126);
    DECLARE @tu DATETIME = DATEADD(DAY, -2, @bg), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112), @gio INT = DATEPART(HOUR, @bg),
            @baoNgay INT = dbo.fn_TC_DuyetNhac_So('$.BaoNgay', 1), @baoLap INT = dbo.fn_TC_DuyetNhac_So('$.BaoNguoiLap', 1),
            @nhacGio INT = dbo.fn_TC_DuyetNhac_So('$.NhacLaiGio', 4), @gioTu INT = dbo.fn_TC_DuyetNhac_So('$.GioTu', 8),
            @gioDen INT = dbo.fn_TC_DuyetNhac_So('$.GioDen', 18), @nhacTraLai INT = dbo.fn_TC_DuyetNhac_So('$.NhacTraLai', 1),
            @lenQl INT = dbo.fn_TC_DuyetNhac_So('$.LenQuanLyNgay', 2), @lenCeo INT = dbo.fn_TC_DuyetNhac_So('$.LenCeoNgay', 4),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    IF @apDung IS NOT NULL AND @apDung > @tu SET @tu = @apDung;
    IF @nhacGio < 1 SET @nhacGio = 1;
    DECLARE @trongGio BIT = CASE WHEN @gio >= @gioTu AND @gio < @gioDen AND DATEPART(WEEKDAY, @bg) <> 1 /* CN theo DATEFIRST 7 */ THEN 1 ELSE 0 END;

    /* phiếu + người lập + bước hiện tại */
    SELECT p.Loai, p.LoaiId, p.Id, p.SoPhieu, p.NoiDung, p.SoTien, p.Level, p.IsDuyet, p.DaChi, p.NguoiXacNhanId, p.KeToanId, p.NgayTao,
           LapId = a.Id, TenLap = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), p.NguoiLap),
           TenLoai = CASE p.Loai WHEN 'TU' THEN N'Tạm ứng' WHEN 'TT' THEN N'Thanh toán tạm ứng' ELSE N'Đề nghị thanh toán' END,
           Url = CONCAT(CASE p.Loai WHEN 'TU' THEN N'/QuanLyTamUng' WHEN 'TT' THEN N'/QuanLyThanhToanTamUng' ELSE N'/QuanLyDeNghiThanhToan' END, N'?sbXem=', p.Id, N'&tcd=1'),   -- 14/12 trưa: &tcd=1 mở khung duyệt nhanh (một chạm từ chuông / Telegram)
           UrlDs = CASE p.Loai WHEN 'TU' THEN N'/QuanLyTamUng' WHEN 'TT' THEN N'/QuanLyThanhToanTamUng' ELSE N'/QuanLyDeNghiThanhToan' END,
           TuChoi = CASE WHEN tc.RefId IS NOT NULL THEN 1 ELSE 0 END,
           ls.Action, ChoTu = ISNULL(ls.NgayTao, p.NgayTao),
           VaiTro = (SELECT TOP 1 tv.VaiTroId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.Level = p.Level ORDER BY tv.VaiTroId)
    INTO #p
    FROM dbo.vw_TC_PhieuDuyet p
    LEFT JOIN dbo.TAIKHOAN a ON a.UserName = p.NguoiLap AND ISNULL(a.IsDeleted, 0) = 0
    LEFT JOIN dbo.TC_DUYET_PHIEU_TUCHOI tc ON tc.Loai = p.Loai AND tc.RefId = p.Id
    OUTER APPLY (SELECT TOP 1 l.Action, l.NgayTao FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id ORDER BY l.NgayTao DESC) ls
    WHERE p.isDeleted = 0
      AND (p.IsDuyet = 0 OR EXISTS (SELECT 1 FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id AND l.NgayTao >= @tu));

    DECLARE @moTa NVARCHAR(20) = N'';
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));

    /* ---------- 1) báo ngay theo sự kiện lịch sử ---------- */
    IF @baoNgay = 1
    BEGIN
        SELECT l.Loai, l.RefId, LsId = l.Id, l.NgayTao, l.Action, l.NguoiThaoTacId, l.NguoiNhanId, l.LyDo,
               TenThaoTac = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(t.HoLot, N' ', t.Ten))), N''), t.UserName),
               TenNhan = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(n.HoLot, N' ', n.Ten))), N''), n.UserName),
               VaiNhan = (SELECT TOP 1 tv.VaiTroId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.UserId = l.NguoiNhanId ORDER BY tv.Level DESC)
        INTO #ev
        FROM dbo.vw_TC_PhieuDuyet_LS l
        JOIN #p p ON p.Loai = l.Loai AND p.Id = l.RefId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = l.NguoiThaoTacId
        LEFT JOIN dbo.TAIKHOAN n ON n.Id = l.NguoiNhanId
        WHERE l.NgayTao >= @tu AND l.NgayTao <= @bg AND l.Action IN (N'Gửi', N'Trả về', N'Từ chối');

        -- a) phiếu tới tay ai → người đó + người đang được người đó uỷ quyền duyệt (fn_TC_UyQuyenDuyet; chỉ khi người đó còn đang giữ phiếu)
        INSERT #NhacGui
        SELECT r.UserId,
               CONCAT(p.TenLoai, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ chờ bạn ',
                      CASE p.VaiTro WHEN 2 THEN N'kiểm tra' WHEN 3 THEN N'duyệt chi' ELSE N'duyệt' END),
               CONCAT(N'Người lập: ', p.TenLap, ISNULL(N' · Số: ' + NULLIF(p.SoPhieu, N''), N''),
                      CASE WHEN e.NguoiThaoTacId <> p.LapId THEN N' · ' + e.TenThaoTac + N' vừa chuyển tới bạn' END,
                      ISNULL(N'. Nội dung: ' + LEFT(NULLIF(p.NoiDung, N''), 200), N''),
                      CASE WHEN r.UserId <> e.NguoiNhanId THEN N'. Phiếu đến ' + e.TenNhan + N' — bạn được uỷ quyền duyệt luôn' END, N'.'),
               p.Url, 'warn', CONCAT(N'TCD|', CAST(e.LsId AS VARCHAR(36)))
        FROM #ev e JOIN #p p ON p.Loai = e.Loai AND p.Id = e.RefId
        CROSS APPLY (SELECT e.NguoiNhanId UserId UNION SELECT uq.UserId FROM dbo.fn_TC_UyQuyenDuyet(e.NguoiNhanId, e.Loai) uq) r
        WHERE e.Action = N'Gửi' AND p.IsDuyet = 0 AND p.TuChoi = 0 AND e.NguoiNhanId = p.NguoiXacNhanId
          AND e.NguoiNhanId <> ISNULL(p.LapId, '00000000-0000-0000-0000-000000000000') AND r.UserId <> ISNULL(p.LapId, '00000000-0000-0000-0000-000000000000')
          AND e.LsId = (SELECT TOP 1 x.LsId FROM #ev x WHERE x.Loai = e.Loai AND x.RefId = e.RefId ORDER BY x.NgayTao DESC);

        -- b) người lập: phiếu đã qua một bước (người khác thao tác)
        IF @baoLap = 1
            INSERT #NhacGui
            SELECT p.LapId,
                   CONCAT(p.TenLoai, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ: ', e.TenThaoTac, N' đã duyệt'),
                   CONCAT(N'Phiếu của bạn đã chuyển tới ', e.TenNhan,
                          CASE e.VaiNhan WHEN 2 THEN N' (Kế toán kiểm tra)' WHEN 3 THEN N' (CEO duyệt chi)' WHEN 1 THEN N' (Trưởng phòng duyệt)' ELSE N'' END, N'.'),
                   p.Url, 'info', CONCAT(N'TCD-LAP|', CAST(e.LsId AS VARCHAR(36)))
            FROM #ev e JOIN #p p ON p.Loai = e.Loai AND p.Id = e.RefId
            WHERE e.Action = N'Gửi' AND p.LapId IS NOT NULL AND e.NguoiThaoTacId <> p.LapId AND e.NguoiNhanId <> p.LapId
              -- duyệt thay qua popup ghi thêm một dòng «Gửi» cùng người cùng lúc → chỉ báo dòng sau cùng
              AND NOT EXISTS (SELECT 1 FROM #ev x WHERE x.Loai = e.Loai AND x.RefId = e.RefId AND x.NguoiThaoTacId = e.NguoiThaoTacId
                              AND x.NgayTao > e.NgayTao AND x.NgayTao <= DATEADD(MINUTE, 5, e.NgayTao))
              -- bước cuối (CEO duyệt chi) đã có tin «đã được duyệt chi» bên dưới
              AND NOT (p.IsDuyet = 1 AND e.LsId = (SELECT TOP 1 x.LsId FROM #ev x WHERE x.Loai = e.Loai AND x.RefId = e.RefId ORDER BY x.NgayTao DESC));

        -- c) trả lại / từ chối → người lập
        INSERT #NhacGui
        SELECT p.LapId,
               CONCAT(p.TenLoai, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ bị ', CASE e.Action WHEN N'Từ chối' THEN N'TỪ CHỐI' ELSE N'trả lại' END),
               CONCAT(e.TenThaoTac, CASE e.Action WHEN N'Từ chối' THEN N' đã từ chối phiếu' ELSE N' trả lại để bạn sửa và gửi lại' END,
                      ISNULL(N'. Lý do: ' + NULLIF(LTRIM(RTRIM(e.LyDo)), N''), N''), N'.'),
               p.Url, 'bad', CONCAT(N'TCD-TL|', CAST(e.LsId AS VARCHAR(36)))
        FROM #ev e JOIN #p p ON p.Loai = e.Loai AND p.Id = e.RefId
        WHERE e.Action IN (N'Trả về', N'Từ chối') AND p.LapId IS NOT NULL AND e.NguoiThaoTacId <> p.LapId;

        -- d) duyệt chi xong → người lập + kế toán của phiếu (chờ chi tiền)
        INSERT #NhacGui
        SELECT u.UserId,
               CONCAT(p.TenLoai, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ đã được duyệt chi'),
               CASE WHEN u.Vai = 'LAP' THEN N'Phiếu của bạn đã duyệt đủ các bước, chờ kế toán chi tiền.'
                    ELSE CONCAT(N'Phiếu của ', p.TenLap, N' đã duyệt đủ các bước — cần lập phiếu chi / chi tiền.') END,
               p.Url, 'warn', CONCAT(N'TCD-XONG|', CAST(p.Id AS VARCHAR(36)))
        FROM #p p
        -- kế toán chi tiền = người chính bước Kế toán của quy trình (người duyệt thay không phải người chi); không có thì người đã kiểm
        CROSS APPLY (SELECT 'LAP' Vai, p.LapId UserId WHERE @baoLap = 1
                     UNION SELECT 'KT', ISNULL((SELECT TOP 1 tv.UserId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.VaiTroId = 2 ORDER BY tv.IsDefaultTruongPhong DESC, tv.Level), p.KeToanId)) u
        WHERE p.IsDuyet = 1 AND p.DaChi = 0 AND p.ChoTu >= @tu AND u.UserId IS NOT NULL;
    END

    /* ---------- 2) nhắc lại người đang giữ (gộp / người / khung giờ) + phiếu bị trả lại ---------- */
    IF @trongGio = 1
    BEGIN
        DECLARE @khung CHAR(11) = CONCAT(@d8, N'-', RIGHT(CONCAT('0', (@gio - @gioTu) / @nhacGio), 2));
        SELECT p.*, Gio = DATEDIFF(MINUTE, p.ChoTu, @bg) / 60, Ngay = DATEDIFF(MINUTE, p.ChoTu, @bg) / 1440
        INTO #cho FROM #p p
        WHERE p.IsDuyet = 0 AND p.TuChoi = 0 AND p.Level > 0 AND p.NguoiXacNhanId IS NOT NULL
          AND p.NguoiXacNhanId <> ISNULL(p.LapId, '00000000-0000-0000-0000-000000000000')
          AND DATEDIFF(MINUTE, p.ChoTu, @bg) >= @nhacGio * 60;

        -- người nhận nhắc: người giữ + người được người giữ uỷ quyền duyệt
        SELECT c.*, NhanId = r.UserId INTO #choNhan FROM #cho c
        CROSS APPLY (SELECT c.NguoiXacNhanId UserId UNION SELECT uq.UserId FROM dbo.fn_TC_UyQuyenDuyet(c.NguoiXacNhanId, c.Loai) uq) r
        WHERE r.UserId <> ISNULL(c.LapId, '00000000-0000-0000-0000-000000000000');
        INSERT #NhacGui
        SELECT c.NhanId,
               CONCAT(N'Nhắc: ', COUNT(*), N' phiếu tài chính đang chờ bạn xử lý'),
               CONCAT(STRING_AGG(CAST(CONCAT(c.TenLoai, N' ', FORMAT(ISNULL(c.SoTien, 0), N'#,0', 'vi-VN'), N' đ của ', c.TenLap,
                                             N' (', CASE WHEN c.Ngay >= 1 THEN CONCAT(c.Ngay, N' ngày') ELSE CONCAT(c.Gio, N' giờ') END, N')') AS NVARCHAR(MAX)), N' · ')
                             WITHIN GROUP (ORDER BY c.ChoTu),
                      CASE WHEN MAX(c.Ngay) >= @lenQl THEN CONCAT(N'. Quá ', @lenQl, N' ngày sẽ báo quản lý trực tiếp người giữ phiếu') END, N'.'),
               CASE WHEN COUNT(*) = 1 THEN MAX(c.Url) WHEN COUNT(DISTINCT c.Loai) = 1 THEN MAX(c.UrlDs) ELSE MIN(c.UrlDs) END,
               CASE WHEN MAX(c.Ngay) >= @lenQl THEN 'bad' ELSE 'warn' END,
               CONCAT(N'TCD-NHAC|', @khung)
        FROM #choNhan c GROUP BY c.NhanId;

        -- leo thang quản lý trực tiếp (1 tin / người giữ / ngày)
        INSERT #NhacGui
        SELECT q.QlId,
               CONCAT(ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), a.UserName), N' có ', COUNT(*), N' phiếu tài chính chờ quá ', @lenQl, N' ngày'),
               CONCAT(STRING_AGG(CAST(CONCAT(c.TenLoai, N' ', FORMAT(ISNULL(c.SoTien, 0), N'#,0', 'vi-VN'), N' đ của ', c.TenLap, N' (', c.Ngay, N' ngày)') AS NVARCHAR(MAX)), N' · '),
                      N'. Nhắc người duyệt xử lý; người có quyền «Duyệt thay» có thể duyệt thay.'),
               MIN(c.UrlDs), 'bad', CONCAT(N'TCD-QL|', CAST(c.NguoiXacNhanId AS VARCHAR(36)), N'|', @d8)
        FROM #cho c JOIN dbo.TAIKHOAN a ON a.Id = c.NguoiXacNhanId
        CROSS APPLY (SELECT QlId = dbo.fn_HT_QuanLyTrucTiep(c.NguoiXacNhanId)) q
        WHERE c.Ngay >= @lenQl AND q.QlId IS NOT NULL AND q.QlId <> c.NguoiXacNhanId
          AND NOT (q.QlId = @ceo AND c.Ngay >= @lenCeo)
        GROUP BY q.QlId, c.NguoiXacNhanId, a.HoLot, a.Ten, a.UserName;

        -- leo thang ceo (1 tin / ngày)
        INSERT #NhacGui
        SELECT @ceo, CONCAT(SUM(z.N), N' phiếu tài chính chờ quá ', @lenCeo, N' ngày'),
               CONCAT(N'Đang nằm ở: ', STRING_AGG(CAST(CONCAT(z.Ten, N' (', z.N, N' phiếu, lâu nhất ', z.LauNhat, N' ngày)') AS NVARCHAR(MAX)), N', ')
                      WITHIN GROUP (ORDER BY z.N DESC), N'.'),
               N'/QuanLyDeNghiThanhToan', 'bad', CONCAT(N'TCD-CEO|', @d8)
        FROM (SELECT Ten = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), a.UserName), N = COUNT(*), LauNhat = MAX(c.Ngay)
              FROM #cho c JOIN dbo.TAIKHOAN a ON a.Id = c.NguoiXacNhanId
              WHERE c.Ngay >= @lenCeo AND c.NguoiXacNhanId <> @ceo GROUP BY a.HoLot, a.Ten, a.UserName) z
        HAVING COUNT(*) > 0 AND @ceo IS NOT NULL;

        -- phiếu bị trả lại chưa gửi lại → người lập, 1 tin / ngày
        IF @nhacTraLai = 1
            INSERT #NhacGui
            SELECT p.LapId, CONCAT(COUNT(*), N' phiếu tài chính bị trả lại chưa gửi lại'),
                   CONCAT(STRING_AGG(CAST(CONCAT(p.TenLoai, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ') AS NVARCHAR(MAX)), N' · '),
                          N'. Sửa theo lý do và gửi lại để tiếp tục duyệt.'),
                   CASE WHEN COUNT(*) = 1 THEN MAX(p.Url) ELSE MIN(p.UrlDs) END, 'warn', CONCAT(N'TCD-TLNHAC|', @d8)
            FROM #p p
            WHERE p.IsDuyet = 0 AND p.TuChoi = 0 AND p.Action = N'Trả về' AND p.LapId IS NOT NULL AND p.ChoTu <= DATEADD(HOUR, -@nhacGio, @bg)
            GROUP BY p.LapId;
    END

    IF @iXemThu = 1
    BEGIN
        SELECT g.*, a.UserName,
               DaGui = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = g.UserId AND b.NguoiTao = N'he-thong:nhacbs-tcduyet'
                                         AND b.NgayNhac >= DATEADD(DAY, -40, @bg) AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa) THEN 1 ELSE 0 END
        FROM #NhacGui g LEFT JOIN dbo.TAIKHOAN a ON a.Id = g.UserId ORDER BY a.UserName, g.Khoa;
        RETURN;
    END
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tcduyet', @iLoaiNhac = N'TAICHINH';
END
GO

/* ---------- N1: bỏ TU / TTTU / DNTT (định nghĩa DEV = PROD D0821288 trước khi sửa) ---------- */
/* ---------- N1: đơn / phiếu chờ duyệt quá hạn + leo thang ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ChoDuyet_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 14/12/2026: luồng duyệt 4 bước tạm ứng / thanh toán tạm ứng / đề nghị thanh toán báo + nhắc riêng — gọi ở đây để chạy được cả khi BE
    -- chưa có dòng sp_TC_DuyetPhieu_GuiNhac trong NhacVanHanh (BE mới gọi cả hai: chống trùng theo Khoa nên không gửi hai lần)
    IF OBJECT_ID('dbo.sp_TC_DuyetPhieu_GuiNhac', 'P') IS NOT NULL
        BEGIN TRY EXEC dbo.sp_TC_DuyetPhieu_GuiNhac; END TRY BEGIN CATCH END CATCH;
    IF dbo.fn_HT_NhacBoSung_So('$.ChoDuyet.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @sauGio INT = dbo.fn_HT_NhacBoSung_So('$.ChoDuyet.SauGio', 24),
            @lenQl INT = dbo.fn_HT_NhacBoSung_So('$.ChoDuyet.LenQuanLyNgay', 3),
            @lenCeo INT = dbo.fn_HT_NhacBoSung_So('$.ChoDuyet.LenCeoNgay', 7),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @moc DATETIME = DATEADD(HOUR, -@sauGio, @bg), @z UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';

    CREATE TABLE #cd (Loai VARCHAR(10), TenLoai NVARCHAR(60), DuyetId UNIQUEIDENTIFIER, Tu DATETIME, Url NVARCHAR(300));
    INSERT #cd SELECT 'NP', N'nghỉ phép', t.NguoiQuanLyId, ISNULL(d.NgaySua, d.NgayTao), N'/NghiPhep'
        FROM dbo.NS_NGHIPHEP d JOIN dbo.TAIKHOAN t ON t.Id = d.UserId
        WHERE d.TrangThaiDuyetId = 1 AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(t.NguoiQuanLyId, @z) <> d.UserId;
    INSERT #cd SELECT 'WFH', N'làm việc tại nhà', t.NguoiQuanLyId, ISNULL(d.NgaySua, d.NgayTao), N'/LamViecTaiNha'
        FROM dbo.NS_LAMVIECTAINHA d JOIN dbo.TAIKHOAN t ON t.Id = d.UserId
        WHERE d.TrangThaiDuyetId = 1 AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(t.NguoiQuanLyId, @z) <> d.UserId;
    IF OBJECT_ID('dbo.HR_CHAMCONG_BOSUNG', 'U') IS NOT NULL
        INSERT #cd SELECT 'BS', N'bổ sung / giải trình công', t.NguoiQuanLyId, b.NgayTao, N'/Home/Index?tab=chamcong'
            FROM dbo.HR_CHAMCONG_BOSUNG b JOIN dbo.TAIKHOAN t ON t.Id = b.TaiKhoanId
            WHERE b.TrangThai = 0 AND ISNULL(t.NguoiQuanLyId, @z) <> b.TaiKhoanId;
    -- 14/12/2026: tạm ứng / thanh toán tạm ứng / đề nghị thanh toán nhắc riêng theo luồng 4 bước (sp_TC_DuyetPhieu_GuiNhac, tc_duyetphieu_thongbao_14-12.sql)
    INSERT #cd SELECT 'CVHT', N'duyệt hoàn thành công việc', f.NguoiDuyetHTId, ISNULL(c.NgaySua, c.NgayTao), N'/XuLyCongViec'
        FROM dbo.DUAN_QUANLYCONGVIEC c CROSS APPLY dbo.fn_DG_NguoiDuyetHT(c.Id) f
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThaiId = 4 AND ISNULL(c.IsXacNhan, 0) = 1 AND ISNULL(c.NgaySua, c.NgayTao) <= @moc;

    DELETE #cd WHERE Tu IS NULL OR Tu > @moc;
    -- người duyệt đã khoá / không có → ceo
    UPDATE c SET DuyetId = @ceo FROM #cd c
    WHERE c.DuyetId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = c.DuyetId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);
    IF NOT EXISTS (SELECT 1 FROM #cd) RETURN;

    SELECT DuyetId, Loai, TenLoai, Url, SoDon = COUNT(*), LauNhat = MAX(DATEDIFF(DAY, Tu, @bg)) INTO #nh FROM #cd GROUP BY DuyetId, Loai, TenLoai, Url;

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    -- 1) người duyệt: một tin gộp / ngày
    INSERT #NhacGui
    SELECT n.DuyetId,
           CONCAT(SUM(n.SoDon), N' đơn / phiếu đang chờ bạn duyệt quá ', @sauGio, N' giờ'),
           CONCAT(STRING_AGG(CAST(CONCAT(n.SoDon, N' ', n.TenLoai, N' (lâu nhất ', n.LauNhat, N' ngày)') AS NVARCHAR(MAX)), N' · '),
                  N'. Bấm để mở và duyệt', CASE WHEN MAX(n.LauNhat) >= @lenQl THEN CONCAT(N' — quá ', @lenQl, N' ngày sẽ báo quản lý trực tiếp của bạn') END, N'.'),
           CASE WHEN COUNT(*) = 1 THEN MAX(n.Url) ELSE N'/Home/Index' END,
           CASE WHEN MAX(n.LauNhat) >= @lenQl THEN 'bad' ELSE 'warn' END,
           CONCAT(N'CHODUYET|', @d8)
    FROM #nh n GROUP BY n.DuyetId;
    -- 2) quá @lenQl ngày: quản lý trực tiếp của người duyệt
    INSERT #NhacGui
    SELECT q.QlId,
           CONCAT(ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), a.UserName), N' có ', COUNT(*), N' đơn / phiếu chờ duyệt quá ', @lenQl, N' ngày'),
           CONCAT(STRING_AGG(CAST(CONCAT(c.TenLoai, N' từ ', CONVERT(VARCHAR(10), c.Tu, 103)) AS NVARCHAR(MAX)), N' · '),
                  N'. Nhắc người duyệt xử lý hoặc chuyển người khác duyệt.'),
           CASE WHEN COUNT(DISTINCT c.Loai) = 1 THEN MAX(c.Url) ELSE N'/Home/Index' END, 'bad',
           CONCAT(N'CHODUYET-QL|', CAST(c.DuyetId AS VARCHAR(36)), N'|', @d8)
    FROM #cd c JOIN dbo.TAIKHOAN a ON a.Id = c.DuyetId
    CROSS APPLY (SELECT QlId = dbo.fn_HT_QuanLyTrucTiep(c.DuyetId)) q
    WHERE DATEDIFF(DAY, c.Tu, @bg) >= @lenQl AND q.QlId IS NOT NULL AND q.QlId <> c.DuyetId
      AND NOT (q.QlId = @ceo AND DATEDIFF(DAY, c.Tu, @bg) >= @lenCeo)   -- ceo đã nhận tin tổng bên dưới
    GROUP BY q.QlId, c.DuyetId, a.HoLot, a.Ten, a.UserName;
    -- 3) quá @lenCeo ngày: ceo một tin gộp
    INSERT #NhacGui
    SELECT @ceo, CONCAT(SUM(z.N), N' đơn / phiếu chờ duyệt quá ', @lenCeo, N' ngày ở ', COUNT(*), N' người duyệt'),
           CONCAT(N'Đang chờ: ', STRING_AGG(CAST(CONCAT(z.Ten, N' (', z.N, N')') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY z.N DESC), N'.'),
           N'/Home/Index', 'bad', CONCAT(N'CHODUYET-CEO|', @d8)
    FROM (SELECT Ten = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), a.UserName), N = COUNT(*)
          FROM #cd c JOIN dbo.TAIKHOAN a ON a.Id = c.DuyetId
          WHERE DATEDIFF(DAY, c.Tu, @bg) >= @lenCeo AND c.DuyetId <> @ceo GROUP BY a.HoLot, a.Ten, a.UserName) z
    HAVING COUNT(*) > 0 AND @ceo IS NOT NULL;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'choduyet';
END
GO

/* ---------- SuKienNV: không gửi tin cá nhân TU / TTTU / DNTT (DEV = PROD 0BC86B0A trước khi sửa) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_SuKienNV_GuiNhac
    @iBayGio DATETIME = NULL,
    @iXemThu BIT = 0          -- 1: chỉ trả danh sách sẽ gửi, không ghi (thử / rà soát)
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_SuKienNV_So('$.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @apDung DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE((SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'NHAC_SUKIEN_NV'), '$.ApDungTu'), 126);
    DECLARE @tu DATETIME = DATEADD(HOUR, -26, @bg), @homNay DATETIME = CAST(CAST(@bg AS DATE) AS DATETIME),
            @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112), @z UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000',
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    IF @apDung IS NOT NULL AND @apDung > @tu SET @tu = @apDung;
    DECLARE @cnBat INT = dbo.fn_HT_SuKienNV_So('$.CaNhan.Bat', 1), @ldBat INT = dbo.fn_HT_SuKienNV_So('$.LanhDao.Bat', 1),
            @chiTomTat INT = dbo.fn_HT_SuKienNV_So('$.LanhDao.ChiTomTat', 1),
            @qlDuyet INT = dbo.fn_HT_SuKienNV_So('$.QuanLy.NguoiDuyetHT', 1), @qlChuTri INT = dbo.fn_HT_SuKienNV_So('$.QuanLy.ChuTri', 1),
            @boCeo INT = dbo.fn_HT_SuKienNV_So('$.QuanLy.BoCeo', 1);

    -- #ev: một dòng / sự kiện. Nhom = nhóm tóm tắt (CongViec / ChuyenViec / TaiChinh / Don); NvId = nhân viên của sự kiện (người làm / người xin)
    CREATE TABLE #ev (Loai VARCHAR(10), Nhom VARCHAR(12), SkId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, NguoiGay NVARCHAR(256), GayId UNIQUEIDENTIFIER,
                      NvId UNIQUEIDENTIFIER, CnId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Luc DATETIME, Ten NVARCHAR(400), MoTa NVARCHAR(600),
                      Url NVARCHAR(500), MucDo VARCHAR(10), KhoaSk NVARCHAR(150));

    /* ---- Công việc mới (tự đăng ký / được giao) ---- */
    INSERT #ev (Loai, Nhom, SkId, CongViecId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'CVGIAO', 'CongViec', c.Id, c.Id, c.NguoiTao, c.NguoiThucHienId,
           CASE WHEN ISNULL(c.AssignTo, @z) <> c.NguoiThucHienId THEN c.NguoiThucHienId END, c.DuAnId, c.NgayTao, c.TenCongViec,
           CONCAT(CASE WHEN d.Id IS NOT NULL THEN CONCAT(N'Dự án: ', ISNULL(NULLIF(d.MaDuAn, N'') + N' — ', N''), d.TenDuAn, N' · ') END,
                  CASE WHEN c.DuKienDenNgay IS NOT NULL THEN CONCAT(N'Hạn: ', CONVERT(VARCHAR(10), c.DuKienDenNgay, 103)) ELSE N'Chưa có hạn' END),
           CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', c.Id),
           CASE WHEN c.DuKienDenNgay IS NOT NULL AND CAST(c.DuKienDenNgay AS DATE) <= CAST(@bg AS DATE) THEN 'bad' ELSE 'warn' END,
           CONCAT(N'CVGIAO|', CAST(c.Id AS VARCHAR(36)))
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN dbo.TAIKHOAN nv ON nv.Id = c.NguoiThucHienId AND ISNULL(nv.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.NgayTao >= @tu AND c.NgayTao <= @bg AND ISNULL(c.IsDeleted, 0) = 0;

    /* ---- Chuyển xử lý (AssignTo) — người nhận đã có GIAOVIEC từ C#; ở đây chỉ để lãnh đạo / quản lý biết ---- */
    INSERT #ev (Loai, Nhom, SkId, CongViecId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'CHUYEN', 'ChuyenViec', n.Id, c.Id, n.NguoiTao, n.UserId, NULL, c.DuAnId, n.NgayTao, c.TenCongViec, NULL,
           CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', c.Id), 'info',
           CONCAT(N'CHUYEN|', CAST(c.Id AS VARCHAR(36)), N'|', CAST(n.UserId AS VARCHAR(36)), N'|', CONVERT(VARCHAR(16), n.NgayTao, 120))
    FROM dbo.DUAN_THONGBAO_NHACVIEC n
    JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = n.CongViecId AND ISNULL(c.IsDeleted, 0) = 0
    WHERE n.LoaiNhac = 'GIAOVIEC' AND n.NgayTao >= @tu AND n.NgayTao <= @bg AND n.NguoiTao NOT LIKE N'he-thong%'
      AND NOT (ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') LIKE N'SKNV%')   -- GIAOVIEC do chính job ghi (giao / chờ duyệt HT)
      AND NOT (c.NgayTao >= DATEADD(MINUTE, -5, n.NgayTao) AND c.NguoiThucHienId = n.UserId);   -- giao ngay lúc tạo đã tính ở «việc mới»

    /* ---- Việc chờ duyệt hoàn thành ---- */
    INSERT #ev (Loai, Nhom, SkId, CongViecId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'CVHT', 'CongViec', c.Id, c.Id, ISNULL(c.NguoiSua, c.NguoiTao), c.NguoiThucHienId, f.NguoiDuyetHTId, c.DuAnId, ISNULL(c.NgaySua, c.NgayTao), c.TenCongViec,
           CONCAT(N'Chờ bạn duyệt hoàn thành', CASE WHEN c.DuKienDenNgay IS NOT NULL THEN CONCAT(N' · Hạn: ', CONVERT(VARCHAR(10), c.DuKienDenNgay, 103)) END),
           CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', c.Id), 'warn',
           CONCAT(N'CVHT|', CAST(c.Id AS VARCHAR(36)), N'|', CONVERT(CHAR(8), ISNULL(c.NgaySua, c.NgayTao), 112))
    FROM dbo.DUAN_QUANLYCONGVIEC c CROSS APPLY dbo.fn_DG_NguoiDuyetHT(c.Id) f
    WHERE c.TrangThaiId = 4 AND ISNULL(c.IsXacNhan, 0) = 1 AND ISNULL(c.IsDeleted, 0) = 0
      AND ISNULL(c.NgaySua, c.NgayTao) >= @tu AND ISNULL(c.NgaySua, c.NgayTao) <= @bg AND f.NguoiDuyetHTId IS NOT NULL;

    /* ---- Tài chính: phiếu mới chưa duyệt → người xác nhận ---- */
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'TU', 'TaiChinh', x.Id, x.NguoiYeuCau, a.Id, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
           CONCAT(N'Tạm ứng ', FORMAT(ISNULL(x.SoTienTamUng, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(x.LyDo, 300),
           CONCAT(N'/QuanLyTamUng?sbXem=', x.Id), 'warn', CONCAT(N'TU|', CAST(x.Id AS VARCHAR(36)))
    FROM dbo.DM_QUANLYTAMUNG x LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiYeuCau AND ISNULL(a.IsDeleted, 0) = 0
    WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'TTTU', 'TaiChinh', x.Id, x.NguoiDeNghi, a.Id, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
           CONCAT(N'Thanh toán tạm ứng ', FORMAT(ISNULL(x.SoTienThanhToanTamUng, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(ISNULL(x.LyDo, x.NoiDung), 300),
           CONCAT(N'/QuanLyThanhToanTamUng?sbXem=', x.Id), 'warn', CONCAT(N'TTTU|', CAST(x.Id AS VARCHAR(36)))
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG x LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiDeNghi AND ISNULL(a.IsDeleted, 0) = 0
    WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'DNTT', 'TaiChinh', x.Id, x.NguoiDeNghi, a.Id, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
           CONCAT(N'Đề nghị thanh toán ', FORMAT(ISNULL(x.SoTienThanhToan, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(x.LyDo, 300),
           CONCAT(N'/QuanLyDeNghiThanhToan?sbXem=', x.Id), 'warn', CONCAT(N'DNTT|', CAST(x.Id AS VARCHAR(36)))
    FROM dbo.DM_QUANLYDENGHITHANHTOAN x LEFT JOIN dbo.TAIKHOAN a ON a.UserName = x.NguoiDeNghi AND ISNULL(a.IsDeleted, 0) = 0
    WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
    IF OBJECT_ID('dbo.DM_DEXUATMUAHANG', 'U') IS NOT NULL
        INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
        SELECT 'DXMH', 'TaiChinh', x.Id, x.NguoiTao, x.NguoiDeNghiId, x.NguoiXacNhanId, x.DuAnId, x.NgayTao,
               CONCAT(N'Đề xuất mua hàng ', ISNULL(x.SoDeXuat + N' ', N''), FORMAT(ISNULL(x.TongTien, 0), N'#,0', 'vi-VN'), N' đ'), LEFT(ISNULL(x.TieuDe, x.LyDo), 300),
               CONCAT(N'/KeToan/DeXuatMuaHang?id=', x.Id), 'warn', CONCAT(N'DXMH|', CAST(x.Id AS VARCHAR(36)))
        FROM dbo.DM_DEXUATMUAHANG x
        WHERE x.NgayTao >= @tu AND x.NgayTao <= @bg AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;

    /* ---- Đơn xin: nghỉ phép (gồm nghỉ bù), làm việc tại nhà, bổ sung / giải trình công → quản lý trực tiếp ---- */
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'NP', 'Don', d.Id, d.NguoiTao, d.UserId, ISNULL(NULLIF(t.NguoiQuanLyId, d.UserId), dbo.fn_QCV_NguoiDuyetMacDinh(d.UserId)), d.NgayTao,
           CONCAT(N'Đơn ', ISNULL(NULLIF(LOWER(lp.TenGoi), N''), N'nghỉ phép'), N' ', CONVERT(VARCHAR(5), d.TuNgay, 103),
                  CASE WHEN CAST(d.DenNgay AS DATE) <> CAST(d.TuNgay AS DATE) THEN N' – ' + CONVERT(VARCHAR(5), d.DenNgay, 103) END),
           LEFT(d.LyDo, 300), CONCAT(N'/NghiPhep?sbXem=', d.Id), 'warn', CONCAT(N'NP|', CAST(d.Id AS VARCHAR(36)))
    FROM dbo.NS_NGHIPHEP d JOIN dbo.TAIKHOAN t ON t.Id = d.UserId
    LEFT JOIN dbo.DM_LOAIPHEP lp ON lp.Id = d.LoaiPhepId
    WHERE d.NgayTao >= @tu AND d.NgayTao <= @bg AND d.TrangThaiDuyetId = 1 AND ISNULL(d.IsDeleted, 0) = 0;
    INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
    SELECT 'WFH', 'Don', d.Id, d.NguoiTao, d.UserId, ISNULL(NULLIF(t.NguoiQuanLyId, d.UserId), dbo.fn_QCV_NguoiDuyetMacDinh(d.UserId)), d.NgayTao,
           CONCAT(N'Đơn làm việc tại nhà ', CONVERT(VARCHAR(5), d.ThoiGian, 103)), LEFT(d.LyDo, 300),
           CONCAT(N'/LamViecTaiNha?sbXem=', d.Id), 'warn', CONCAT(N'WFH|', CAST(d.Id AS VARCHAR(36)))
    FROM dbo.NS_LAMVIECTAINHA d JOIN dbo.TAIKHOAN t ON t.Id = d.UserId
    WHERE d.NgayTao >= @tu AND d.NgayTao <= @bg AND d.TrangThaiDuyetId = 1 AND ISNULL(d.IsDeleted, 0) = 0;
    IF OBJECT_ID('dbo.HR_CHAMCONG_BOSUNG', 'U') IS NOT NULL
        INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
        SELECT 'BS', 'Don', b.Id, b.NguoiTao, b.TaiKhoanId, ISNULL(NULLIF(t.NguoiQuanLyId, b.TaiKhoanId), dbo.fn_QCV_NguoiDuyetMacDinh(b.TaiKhoanId)), b.NgayTao,
               CONCAT(CASE WHEN b.Loai = 'GIAITRINH' THEN N'Giải trình đi muộn / về sớm ' ELSE N'Đơn bổ sung / sửa giờ chấm công ' END, CONVERT(VARCHAR(5), b.Ngay, 103)),
               LEFT(b.LyDo, 300), N'/Home/Index?tab=chamcong', 'warn', CONCAT(N'BS|', CAST(b.Id AS VARCHAR(36)))
        FROM dbo.HR_CHAMCONG_BOSUNG b JOIN dbo.TAIKHOAN t ON t.Id = b.TaiKhoanId
        WHERE b.NgayTao >= @tu AND b.NgayTao <= @bg AND b.TrangThai = 0;

    /* ---- Phiếu chờ duyệt luồng duyệt chung (12/12: chi phí tự chi / lịch công tác / chứng từ / phiếu nhập — duyet_chung_4chucnang_12-12.sql) ---- */
    IF OBJECT_ID('dbo.HT_DUYET_PHIEU', 'U') IS NOT NULL AND OBJECT_ID('dbo.sp_HT_DuyetChung', 'P') IS NOT NULL
    BEGIN
        IF @iXemThu = 0 EXEC dbo.sp_HT_DuyetChung @iLenh = 'dongbo';
        INSERT #ev (Loai, Nhom, SkId, NguoiGay, NvId, CnId, DuAnId, Luc, Ten, MoTa, Url, MucDo, KhoaSk)
        SELECT 'DC', CASE p.Loai WHEN 'LCT' THEN 'Don' ELSE 'TaiChinh' END, p.Id, p.NguoiGui, p.NguoiGuiId, p.NguoiDuyetId,
               COALESCE(tc.DuAnId, lc.DuAnId), p.NgayGui,
               ISNULL(CASE p.Loai WHEN 'TUCHI' THEN N'Chi phí tự chi ' + FORMAT(ISNULL(tc.SoTien, 0), N'#,0', 'vi-VN') + N' đ'
                                  WHEN 'LCT' THEN N'Lịch công tác ' + CONVERT(VARCHAR(5), lc.ThoiGianDi, 103)
                                  WHEN 'CHUNGTU' THEN N'Chứng từ ' + ISNULL(ct.SoChungTu, N'')
                                  ELSE N'Phiếu nhập kho ' + FORMAT(ISNULL(pn.TongTien, 0), N'#,0', 'vi-VN') + N' đ' END, N'Phiếu chờ duyệt'),
               LEFT(CASE p.Loai WHEN 'TUCHI' THEN tc.NoiDungChi WHEN 'LCT' THEN lc.NoiDung WHEN 'CHUNGTU' THEN ISNULL(NULLIF(ct.LyDo, N''), ct.NoiDung) END, 300),
               CONCAT(N'/Home/Index?sbDuyet=', CAST(p.Id AS VARCHAR(36))), 'warn',
               CONCAT(N'DC|', CAST(p.Id AS VARCHAR(36)), N'|', CONVERT(VARCHAR(16), p.NgayGui, 120))
        FROM dbo.HT_DUYET_PHIEU p
        LEFT JOIN dbo.DUAN_CHIPHI_TUCHI tc ON p.Loai = 'TUCHI' AND tc.Id = p.RefId
        LEFT JOIN dbo.DANGKYLICHCONGTAC lc ON p.Loai = 'LCT' AND lc.Id = p.RefId
        LEFT JOIN dbo.DM_QUANLYCHUNGTU ct ON p.Loai = 'CHUNGTU' AND ct.Id = p.RefId
        LEFT JOIN dbo.QLBH_PHIEUNHAP pn ON p.Loai = 'PHIEUNHAP' AND pn.Id = p.RefId
        WHERE p.TrangThai = 0 AND p.NgayGui >= @tu AND p.NgayGui <= @bg;
    END

    UPDATE e SET GayId = a.Id FROM #ev e JOIN dbo.TAIKHOAN a ON a.UserName = e.NguoiGay AND ISNULL(a.IsDeleted, 0) = 0;
    DELETE #ev WHERE NvId IS NULL;   -- không có tài khoản = không phải nhân viên công ty (người lao động dự án → phiên khác)
    IF NOT EXISTS (SELECT 1 FROM #ev) BEGIN IF @iXemThu = 1 SELECT CAST(NULL AS NVARCHAR(10)) Vai WHERE 1 = 0; RETURN; END

    /* ---- Người nhận ---- */
    CREATE TABLE #nn (UserId UNIQUEIDENTIFIER, Vai CHAR(2), KhoaSk NVARCHAR(150));   -- Vai: CN cá nhân / LD lãnh đạo phòng / QL người được giao quản lý
    IF @cnBat = 1
        INSERT #nn SELECT e.CnId, 'CN', e.KhoaSk FROM #ev e
        WHERE e.CnId IS NOT NULL
          AND dbo.fn_HT_SuKienNV_So(CASE e.Loai WHEN 'CVGIAO' THEN '$.CaNhan.CongViec' WHEN 'CVHT' THEN '$.CaNhan.ChoDuyetHT'
                                               WHEN 'NP' THEN '$.CaNhan.Don' WHEN 'WFH' THEN '$.CaNhan.Don' WHEN 'BS' THEN '$.CaNhan.Don' ELSE '$.CaNhan.TaiChinh' END, 1) = 1
          -- việc tự đăng ký (người tạo = người làm) không báo cá nhân
          AND NOT (e.Loai = 'CVGIAO' AND e.GayId = e.CnId)
          -- 14/12/2026: phiếu tạm ứng / thanh toán tạm ứng / đề nghị thanh toán báo người duyệt theo luồng 4 bước (sp_TC_DuyetPhieu_GuiNhac)
          AND e.Loai NOT IN ('TU', 'TTTU', 'DNTT')
          -- người làm đã có GIAOVIEC (chuyển xử lý / giao từ C#) → không gửi lại
          AND NOT (e.Loai = 'CVGIAO' AND EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC g WHERE g.CongViecId = e.CongViecId AND g.UserId = e.CnId AND g.LoaiNhac = 'GIAOVIEC'));
    IF @ldBat = 1
    BEGIN
        INSERT #nn SELECT dbo.fn_QCV_NguoiDuyetMacDinh(e.NvId), 'LD', e.KhoaSk FROM #ev e
        WHERE e.Loai <> 'CVHT' AND dbo.fn_HT_SuKienNV_So('$.LanhDao.' + e.Nhom, 1) = 1;   -- chờ duyệt HT: chỉ người duyệt (cá nhân)
        IF @qlDuyet = 1
            INSERT #nn SELECT f.NguoiDuyetHTId, 'QL', e.KhoaSk FROM #ev e CROSS APPLY dbo.fn_DG_NguoiDuyetHT(e.CongViecId) f
            WHERE e.CongViecId IS NOT NULL AND e.Loai IN ('CVGIAO', 'CHUYEN') AND dbo.fn_HT_SuKienNV_So('$.LanhDao.' + e.Nhom, 1) = 1;
        IF @qlChuTri = 1
            INSERT #nn SELECT d.NguoiChuTriId, 'QL', e.KhoaSk FROM #ev e JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = e.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE e.Loai <> 'CVHT' AND d.NguoiChuTriId IS NOT NULL AND (@boCeo = 0 OR d.NguoiChuTriId <> ISNULL(@ceo, @z)) AND dbo.fn_HT_SuKienNV_So('$.LanhDao.' + e.Nhom, 1) = 1;
    END
    -- bỏ: người gây sự kiện, chính nhân viên ở vai tóm tắt, tài khoản khoá; một người một vai / sự kiện (CN thắng)
    DELETE n FROM #nn n JOIN #ev e ON e.KhoaSk = n.KhoaSk WHERE n.UserId IS NULL OR n.UserId = ISNULL(e.GayId, @z) OR (n.Vai <> 'CN' AND n.UserId = e.NvId);
    DELETE n FROM #nn n WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = n.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);
    ;WITH r AS (SELECT *, rn = ROW_NUMBER() OVER (PARTITION BY UserId, KhoaSk ORDER BY CASE Vai WHEN 'CN' THEN 0 WHEN 'LD' THEN 1 ELSE 2 END) FROM #nn)
    DELETE r WHERE rn > 1;

    -- tên người
    SELECT e.*, TenNv = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(v.HoLot, N' ', v.Ten))), N''), v.UserName),
           TenGay = ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(g.HoLot, N' ', g.Ten))), N''), ISNULL(g.UserName, e.NguoiGay))
    INTO #evt FROM #ev e LEFT JOIN dbo.TAIKHOAN v ON v.Id = e.NvId LEFT JOIN dbo.TAIKHOAN g ON g.Id = e.GayId;

    /* ---- A. Cá nhân ---- */
    SELECT n.UserId, e.Loai, e.CongViecId, e.NguoiGay, e.Url, e.MucDo,
           Khoa = CONCAT(N'SKNV|', e.KhoaSk),
           TieuDe = LEFT(CASE e.Loai
                WHEN 'CVGIAO' THEN CONCAT(e.TenGay, N' giao cho bạn: ', e.Ten)
                WHEN 'CVHT'   THEN CONCAT(e.TenNv, N' xin duyệt hoàn thành: ', e.Ten)
                ELSE CONCAT(e.TenNv, N' gửi ', e.Ten, N' — chờ bạn duyệt') END, 480),
           Nd = LEFT(CONCAT(ISNULL(e.MoTa, N''), CASE WHEN e.Loai NOT IN ('CVGIAO', 'CVHT') AND e.NguoiGay IS NOT NULL AND e.GayId <> e.NvId THEN CONCAT(N' · Người lập: ', e.TenGay) END,
                            N' · Bấm để mở thẳng ', CASE WHEN e.Loai IN ('CVGIAO', 'CVHT') THEN N'công việc.' ELSE N'phiếu / đơn.' END), 900)
    INTO #cn FROM #nn n JOIN #evt e ON e.KhoaSk = n.KhoaSk WHERE n.Vai = 'CN';

    /* ---- B. Lãnh đạo / quản lý ---- */
    SELECT n.UserId, n.Vai, e.* INTO #ld FROM #nn n JOIN #evt e ON e.KhoaSk = n.KhoaSk WHERE n.Vai IN ('LD', 'QL');

    IF @iXemThu = 1
    BEGIN
        SELECT Vai = 'CN', c.UserId, a.UserName, c.TieuDe, c.Nd, c.Url, c.Khoa,
               DaGui = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = c.UserId AND b.NgayNhac >= DATEADD(DAY, -40, @bg) AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = c.Khoa) THEN 1 ELSE 0 END
        FROM #cn c JOIN dbo.TAIKHOAN a ON a.Id = c.UserId
        UNION ALL
        SELECT l.Vai, l.UserId, a.UserName, CONCAT(l.TenNv, N': ', l.Ten), l.Loai, l.Url, l.KhoaSk, 0
        FROM #ld l JOIN dbo.TAIKHOAN a ON a.Id = l.UserId
        ORDER BY 1, 3;
        RETURN;
    END

    -- A. ghi cá nhân (chống trùng Khoa 40 ngày); việc → GIAOVIEC có CongViecId (nút «Xử lý ngay»), phiếu / đơn → NHAC
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), ISNULL(c.CongViecId, @z), c.UserId, CASE WHEN c.Loai IN ('CVGIAO', 'CVHT') THEN 'GIAOVIEC' ELSE 'NHAC' END, c.TieuDe,
           (SELECT Nd = c.Nd, Kieu = 'MOTLAN', Khoa = c.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           c.Url, c.MucDo, 0, 0, @bg, LEFT(ISNULL(c.NguoiGay, N'he-thong:sknv'), 256), @bg
    FROM #cn c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = c.UserId AND b.NgayNhac >= DATEADD(DAY, -40, @bg)
                      AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = c.Khoa)
      -- việc: người nhận đã có GIAOVIEC cùng việc chưa ẩn (C# vừa ghi) → bỏ
      AND NOT (c.Loai IN ('CVGIAO', 'CVHT') AND EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC g WHERE g.CongViecId = c.CongViecId AND g.UserId = c.UserId AND g.LoaiNhac = 'GIAOVIEC' AND g.DaAn = 0 AND g.NgayTao >= DATEADD(HOUR, -1, @bg)));

    IF NOT EXISTS (SELECT 1 FROM #ld) RETURN;

    IF @chiTomTat = 0
    BEGIN
        -- mỗi sự kiện một chuông «Để biết»
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), @z, l.UserId, 'NHAC',
               LEFT(CONCAT(l.TenNv, CASE l.Loai WHEN 'CVGIAO' THEN CASE WHEN l.GayId = l.NvId THEN N' đăng ký việc: ' ELSE N' được giao việc: ' END
                                                 WHEN 'CHUYEN' THEN N' được chuyển việc: ' WHEN 'CVHT' THEN N' xin duyệt hoàn thành: ' ELSE N' gửi ' END, l.Ten), 480),
               (SELECT Nd = LEFT(CONCAT(ISNULL(l.MoTa, N''), CASE WHEN l.GayId <> l.NvId THEN CONCAT(N' · Bởi: ', l.TenGay) END), 900), Kieu = 'MOTLAN',
                       Khoa = CONCAT(N'SKNV-', l.Vai, N'|', l.KhoaSk), Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               l.Url, 'info', 0, 0, @bg, N'he-thong:sknv', @bg
        FROM #ld l
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = l.UserId AND b.NgayNhac >= DATEADD(DAY, -40, @bg)
                          AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = CONCAT(N'SKNV-', l.Vai, N'|', l.KhoaSk));
        RETURN;
    END

    /* Tóm tắt một chuông / người / ngày (sự kiện hôm nay), tự cập nhật số; có thêm sự kiện sau khi đọc → hiện lại */
    SELECT l.UserId,
           So = COUNT(*),
           SoCv = SUM(CASE WHEN l.Nhom = 'CongViec' THEN 1 ELSE 0 END), SoChuyen = SUM(CASE WHEN l.Nhom = 'ChuyenViec' THEN 1 ELSE 0 END),
           SoTc = SUM(CASE WHEN l.Nhom = 'TaiChinh' THEN 1 ELSE 0 END), SoDon = SUM(CASE WHEN l.Nhom = 'Don' THEN 1 ELSE 0 END),
           SoNguoi = COUNT(DISTINCT l.NvId), Nhom1 = MIN(l.Nhom), Nhom2 = MAX(l.Nhom), Url1 = MIN(l.Url),
           ChiTiet = CAST(NULL AS NVARCHAR(MAX))
    INTO #tt FROM #ld l WHERE l.Luc >= @homNay GROUP BY l.UserId;
    ;WITH r AS (SELECT l.UserId, l.Luc, Dong = CONCAT(N'• ', l.TenNv, N': ',
                        CASE l.Loai WHEN 'CVGIAO' THEN CASE WHEN l.GayId = l.NvId THEN N'đăng ký ' ELSE N'được giao ' END WHEN 'CHUYEN' THEN N'được chuyển ' ELSE N'' END,
                        LEFT(l.Ten, 90)), rn = ROW_NUMBER() OVER (PARTITION BY l.UserId ORDER BY l.Luc DESC)
                FROM #ld l WHERE l.Luc >= @homNay)
    UPDATE t SET ChiTiet = x.Ds FROM #tt t
    CROSS APPLY (SELECT Ds = STRING_AGG(CAST(r.Dong AS NVARCHAR(MAX)), NCHAR(10)) WITHIN GROUP (ORDER BY r.Luc DESC) FROM r WHERE r.UserId = t.UserId AND r.rn <= 8) x;

    SELECT t.UserId, t.So, Khoa = CONCAT(N'SKNV-TT|', @d8),
           TieuDe = LEFT(CONCAT(N'Hôm nay ', t.SoNguoi, N' người của bạn: ',
                    STUFF(CONCAT(CASE WHEN t.SoCv > 0 THEN CONCAT(N' · ', t.SoCv, N' việc mới') END,
                                 CASE WHEN t.SoChuyen > 0 THEN CONCAT(N' · ', t.SoChuyen, N' việc được chuyển') END,
                                 CASE WHEN t.SoTc > 0 THEN CONCAT(N' · ', t.SoTc, N' phiếu tài chính') END,
                                 CASE WHEN t.SoDon > 0 THEN CONCAT(N' · ', t.SoDon, N' đơn xin') END), 1, 3, N'')), 480),
           -- 8 dòng mới nhất, còn lại ghi «và n mục khác»
           Nd = LEFT(CONCAT(t.ChiTiet, CASE WHEN t.So > 8 THEN CONCAT(NCHAR(10), N'… và ', t.So - 8, N' mục khác') END,
                            NCHAR(10), N'Tóm tắt tự cập nhật trong ngày; tắt / đổi kiểu ở Cấu hình chung › Thông báo sự kiện nhân viên.'), 2900),
           Url = CASE WHEN t.Nhom1 = t.Nhom2 AND t.Nhom1 IN ('CongViec', 'ChuyenViec') THEN N'/QuanLyCongViec/Index?module=phanViec'
                      WHEN t.So = 1 THEN t.Url1 ELSE N'/Home/Index' END
    INTO #ttg FROM #tt t;

    -- cập nhật chuông hôm nay nếu số tăng
    UPDATE b SET TieuDe = g.TieuDe,
                 NoiDung = (SELECT Nd = g.Nd, Kieu = 'MOTLAN', Khoa = g.Khoa, So = g.So, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                 Url = g.Url, DaDoc = 0, DaAn = 0, NgayNhac = @bg
    FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN #ttg g ON g.UserId = b.UserId
    WHERE b.NguoiTao = N'he-thong:sknv' AND b.NgayNhac >= @homNay AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa
      AND ISNULL(TRY_CAST(JSON_VALUE(b.NoiDung, '$.So') AS INT), 0) < g.So;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @z, g.UserId, 'NHAC', g.TieuDe,
           (SELECT Nd = g.Nd, Kieu = 'MOTLAN', Khoa = g.Khoa, So = g.So, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           g.Url, 'info', 0, 0, @bg, N'he-thong:sknv', @bg
    FROM #ttg g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = g.UserId AND b.NguoiTao = N'he-thong:sknv' AND b.NgayNhac >= @homNay
                      AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa);
END
GO

/* ===================== PHỤC HỒI (chạy tay khi cần) =====================
-- 1) tắt thông báo mới (giữ dữ liệu): UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(GiaTri, '$.Bat', CAST(0 AS BIT)) WHERE Khoa = 'TC_DUYET_NHAC';
-- 2) trả N1 / SuKienNV về bản cũ: lấy DinhNghia trong dbo._bk_TC_DUYETNHAC_DINHNGHIA_20261214, đổi «CREATE» thành «CREATE OR ALTER» rồi chạy.
-- 3) gỡ hẳn: DROP PROCEDURE dbo.sp_TC_DuyetPhieu_GuiNhac; DROP FUNCTION dbo.fn_TC_DuyetNhac_So; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TC_DUYET_NHAC';
   (BE vẫn chạy được: NhacVanHanh / DuyetPhieuTC bỏ qua lỗi SP không có.)
========================================================================= */

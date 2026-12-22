/* =====================================================================================================
   THỐNG NHẤT THIẾT KẾ — ĐỢT 3: NHẮC CÒN THIẾU (12/12/2026) — báo cáo DOCUMENTS/HeThong/RaSoat_ThongNhatThietKe_12-12.md mục 4 + 6
   Chủ dự án «Duyệt Đợt 3» + chọn «Bật hết» (mọi loại mặc định bật, admin tắt từng loại ở Cấu hình chung › «Nhắc bổ sung»).
   ĐÃ CHẠY: DEV 12/12/2026 (thử @iBayGio 12/12 9:00: N1 10 chuông, N2 9, N5 2; N3 + N7 thử dữ liệu giả rồi hoàn tác; chuông thử đã xoá) · PROD 12/12/2026 (chủ dự án «Chạy PROD + ghi»; md5 11/11 khớp DEV; job chỉ gửi sau khi deploy BE có NhacVanHanh mới)
   SỬA 12/12 (chủ dự án «Sửa nhắc Đợt 3 lọc trạng thái 4» + «Chạy PROD»): N1 nhánh CVHT lọc TrangThaiId = 4 (Đang chờ duyệt/test) thay 5 (Lỗi) — sửa thẳng định nghĩa sống DEV + PROD, md5 sp_HT_ChoDuyet_GuiNhac D0821288 hai bên (PROD trước B1C3C8C1). PROD lúc sửa: 104 việc chờ duyệt HT > 24 giờ / 9 người duyệt. Phục hồi: đổi lại «c.TrangThaiId = 4» → «= 5» trong thủ tục.
   Cấu hình chung: HT_CAUHINH_CHUNG Khoa NHAC_BOSUNG (JSON, mỗi loại một khối {"Bat":true,…}, GioGui = giờ bắt đầu gửi).
   Thành phần chung (L5):
     · dbo.fn_HT_NhacBoSung_So(@DuongDan, @MacDinh)  — đọc số / cờ trong NHAC_BOSUNG (thiếu → mặc định)
     · dbo.fn_HT_QuanLyTrucTiep(@TaiKhoanId)          — quản lý trực tiếp (TAIKHOAN.NguoiQuanLyId → TAIKHOAN_NGUOIQUANLY), không phải chính mình
     · dbo.sp_HT_Nhac_Gui @iNguon, @iLoaiNhac          — đọc #NhacGui(UserId, TieuDe, Nd, Url, MucDo, Khoa) của thủ tục gọi → chuông
                                                         DUAN_THONGBAO_NHACVIEC, chống trùng theo Khoa (40 ngày), bỏ tài khoản đã khoá / xoá
   8 loại nhắc (job NhacVanHanh 30′ gọi, chỉ từ GioGui = 8 giờ; mỗi người MỘT chuông gộp / ngày hoặc / tuần):
     N1 sp_HT_ChoDuyet_GuiNhac   — đơn / phiếu chờ duyệt quá SauGio giờ (nghỉ phép, làm tại nhà, bổ sung công, duyệt hoàn thành công việc,
                                   tạm ứng, thanh toán tạm ứng, đề nghị thanh toán) → người duyệt mỗi ngày; quá LenQuanLyNgay ngày báo thêm
                                   quản lý trực tiếp của người duyệt; quá LenCeoNgay ngày báo ceo (một tin gộp). Người duyệt theo đúng nguồn
                                   «Đang chờ bạn» (GetCanhBaoDuyet): quản lý trực tiếp người làm đơn / NguoiXacNhanId phiếu / fn_DG_NguoiDuyetHT.
     N2 sp_DUAN_HanDuAn_GuiNhac  — dự án chưa kết thúc (TrangThaiDuAnId <> 6) còn TruocNgay ngày / hết hạn hôm nay → chủ trì; đã quá hạn →
                                   chủ trì một tin gộp / tuần; quá LenCeoNgay ngày → ceo một tin gộp / tuần.
     N3 sp_HR_HopDong_GuiNhac    — HĐLĐ (hồ sơ NgayKetThucHopDong / hợp đồng mới nhất / phụ lục gia hạn) hoặc thử việc (vào công ty + ThuViecNgay)
                                   còn TruocNgay / 7 / 0 ngày, người còn làm → HR (Sửa «Thông tin nhân sự») + ceo + quản lý trực tiếp, gộp / ngày.
     N5 sp_DUAN_CongNo_GuiNhac   — phải thu khách hàng quá hạn (đợt thanh toán hợp đồng chưa thu, cùng nguồn sheet Công nợ) → ceo + người có
                                   Sửa / Duyệt «Công nợ» + chủ trì dự án; lặp mỗi tuần khi còn quá hạn.
     N4 sp_VB_LuanChuyen_GuiNhac — văn bản chuyển đến chưa xử lý quá SauNgay ngày → người nhận / ngày; quá 2 × SauNgay → người chuyển.
     N6 sp_KH_CoHoi_GuiNhac      — cơ hội đến ngày dự kiến ký (còn TruocNgay / hôm nay) + báo giá «Đã gửi» sắp hết hiệu lực → người phụ trách / ngày;
                                   cơ hội quá ngày dự kiến ký chưa đóng → người phụ trách / tuần.
     N7 sp_TC_ThieuChungTu_GuiNhac — đề nghị thanh toán đã chi / thanh toán tạm ứng đã duyệt chưa có tệp chứng từ sau SauNgay ngày (từ ApDungTu)
                                   → người đề nghị / tuần.
     N8 sp_DUAN_ThanhPhan_GuiNhac — dự án đang chạy thiếu chủ trì, hoặc có chấm công dự án 30 ngày qua mà chưa có người quản lý chấm công
                                   (tạo quá SauNgay ngày) → chủ trì (dự án của mình) + ceo một tin gộp / tuần.
   CHỈ GHI chuông DUAN_THONGBAO_NHACVIEC + 1 dòng HT_CAUHINH_CHUNG. Không đổi dữ liệu nghiệp vụ.
   Phục hồi:
     DROP PROCEDURE dbo.sp_HT_ChoDuyet_GuiNhac, dbo.sp_DUAN_HanDuAn_GuiNhac, dbo.sp_HR_HopDong_GuiNhac, dbo.sp_DUAN_CongNo_GuiNhac,
                    dbo.sp_VB_LuanChuyen_GuiNhac, dbo.sp_KH_CoHoi_GuiNhac, dbo.sp_TC_ThieuChungTu_GuiNhac, dbo.sp_DUAN_ThanhPhan_GuiNhac, dbo.sp_HT_Nhac_Gui;
     DROP FUNCTION dbo.fn_HT_NhacBoSung_So, dbo.fn_HT_QuanLyTrucTiep;
     DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao LIKE N'he-thong:nhacbs-%'; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_BOSUNG';
   ===================================================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_BOSUNG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('NHAC_BOSUNG', N'{"GioGui":8,"ChoDuyet":{"Bat":true,"SauGio":24,"LenQuanLyNgay":3,"LenCeoNgay":7},"HanDuAn":{"Bat":true,"TruocNgay":7,"LenCeoNgay":7},"HopDong":{"Bat":true,"TruocNgay":30,"ThuViecNgay":60},"CongNo":{"Bat":true},"VanBan":{"Bat":true,"SauNgay":3},"CoHoi":{"Bat":true,"TruocNgay":3},"ChungTu":{"Bat":true,"SauNgay":7,"ApDungTu":"2026-12-01"},"ThanhPhan":{"Bat":true,"SauNgay":3}}',
            N'Nhắc bổ sung (Thống nhất thiết kế Đợt 3): chờ duyệt quá hạn, hạn dự án, hợp đồng lao động / thử việc, công nợ, văn bản, cơ hội / báo giá, thiếu chứng từ, thiếu thành phần dự án',
            N'claude:thongnhat-thietke', GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_NhacBoSung_So (@iDuongDan NVARCHAR(200), @iMacDinh INT)
RETURNS INT
AS
BEGIN
    -- '$.ChoDuyet.Bat' → 1/0 (true/false), '$.ChoDuyet.SauGio' → số; thiếu / sai → @iMacDinh
    DECLARE @g NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_BOSUNG');
    IF @g IS NULL OR ISJSON(@g) = 0 RETURN @iMacDinh;
    DECLARE @v NVARCHAR(4000) = JSON_VALUE(@g, @iDuongDan);
    RETURN CASE WHEN @v IS NULL THEN @iMacDinh WHEN @v = N'true' THEN 1 WHEN @v = N'false' THEN 0 ELSE ISNULL(TRY_CAST(@v AS INT), @iMacDinh) END;
END
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_QuanLyTrucTiep (@iTaiKhoanId UNIQUEIDENTIFIER)
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    DECLARE @q UNIQUEIDENTIFIER = (SELECT t.NguoiQuanLyId FROM dbo.TAIKHOAN t WHERE t.Id = @iTaiKhoanId AND t.NguoiQuanLyId <> t.Id);
    IF @q IS NULL
        SET @q = (SELECT TOP 1 n.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY n
                  WHERE n.TaiKhoanId = @iTaiKhoanId AND ISNULL(n.IsDeleted, 0) = 0 AND n.NguoiQuanLyId <> @iTaiKhoanId ORDER BY n.Id);
    RETURN @q;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_Nhac_Gui
    @iNguon NVARCHAR(100),                -- hậu tố NguoiTao: he-thong:nhacbs-<nguồn>
    @iLoaiNhac NVARCHAR(50) = N'NHAC'
AS
BEGIN
    -- 12/12/2026 (L5): gửi chung cho các thủ tục nhắc — thủ tục gọi tạo #NhacGui(UserId, TieuDe, Nd, Url, MucDo, Khoa) rồi EXEC.
    SET NOCOUNT ON;
    IF OBJECT_ID('tempdb..#NhacGui') IS NULL BEGIN SELECT 0 SoChuong; RETURN; END
    DECLARE @bg DATETIME = GETDATE(), @nt NVARCHAR(256) = N'he-thong:nhacbs-' + @iNguon;
    ;WITH g AS (
        SELECT UserId, TieuDe, Nd, Url, MucDo, Khoa, rn = ROW_NUMBER() OVER (PARTITION BY UserId, Khoa ORDER BY (SELECT 0))
        FROM #NhacGui WHERE UserId IS NOT NULL AND Khoa IS NOT NULL)
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, @iLoaiNhac, LEFT(g.TieuDe, 500),
           (SELECT Nd = LEFT(g.Nd, 3000), Kieu = 'MOTLAN', Khoa = g.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           LEFT(g.Url, 1000), ISNULL(g.MucDo, 'warn'), 0, 0, @bg, @nt, @bg
    FROM g JOIN dbo.TAIKHOAN a ON a.Id = g.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
    WHERE g.rn = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = g.UserId AND b.NguoiTao = @nt
                      AND b.NgayNhac >= DATEADD(DAY, -40, @bg) AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = g.Khoa);
    SELECT @@ROWCOUNT SoChuong;
END
GO
/* ---------- N1: đơn / phiếu chờ duyệt quá hạn + leo thang ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ChoDuyet_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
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
    INSERT #cd SELECT 'TU', N'tạm ứng', x.NguoiXacNhanId, ISNULL(x.NgaySua, x.NgayTao), N'/QuanLyTamUng'
        FROM dbo.DM_QUANLYTAMUNG x JOIN dbo.TAIKHOAN a ON a.Id = x.NguoiXacNhanId
        WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0 AND a.UserName <> ISNULL(x.NguoiYeuCau, N'')
          AND x.NguoiXacNhanId <> ISNULL(x.TruongPhongId, @z) AND x.NguoiXacNhanId <> ISNULL(x.TongGiamDocId, @z) AND x.NguoiXacNhanId <> ISNULL(x.KeToanId, @z);
    INSERT #cd SELECT 'TTTU', N'thanh toán tạm ứng', x.NguoiXacNhanId, ISNULL(x.NgaySua, x.NgayTao), N'/QuanLyThanhToanTamUng'
        FROM dbo.DM_QUANLYTHANHTOANTAMUNG x JOIN dbo.TAIKHOAN a ON a.Id = x.NguoiXacNhanId
        WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0 AND a.UserName <> ISNULL(x.NguoiDeNghi, N'')
          AND x.NguoiXacNhanId <> ISNULL(x.TruongPhongId, @z) AND x.NguoiXacNhanId <> ISNULL(x.TongGiamDocId, @z) AND x.NguoiXacNhanId <> ISNULL(x.KeToanId, @z);
    INSERT #cd SELECT 'DNTT', N'đề nghị thanh toán', x.NguoiXacNhanId, ISNULL(x.NgaySua, x.NgayTao), N'/QuanLyDeNghiThanhToan'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN dbo.TAIKHOAN a ON a.Id = x.NguoiXacNhanId
        WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0 AND a.UserName <> ISNULL(x.NguoiDeNghi, N'')
          AND x.NguoiXacNhanId <> ISNULL(x.TruongPhongId, @z) AND x.NguoiXacNhanId <> ISNULL(x.TongGiamDocId, @z) AND x.NguoiXacNhanId <> ISNULL(x.KeToanId, @z);
    INSERT #cd SELECT 'CVHT', N'duyệt hoàn thành công việc', f.NguoiDuyetHTId, ISNULL(c.NgaySua, c.NgayTao), N'/XuLyCongViec'
        FROM dbo.DUAN_QUANLYCONGVIEC c CROSS APPLY dbo.fn_DG_NguoiDuyetHT(c.Id) f
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThaiId = 4 AND ISNULL(c.IsXacNhan, 0) = 1   -- 12/12: 4 = «Đang chờ duyệt/test» (5 = Lỗi — bản đầu lọc nhầm) AND ISNULL(c.NgaySua, c.NgayTao) <= @moc;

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
    INSERT #NhacGui
    SELECT d.NhanId, CONCAT(COUNT(*), N' dự án bạn chủ trì đã quá hạn'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(d.MaDuAn, N'?'), N' (', -d.ConLai, N' ngày)') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY d.ConLai),
                  N'. Gia hạn ngày kết thúc hoặc chuyển trạng thái Kết thúc để hết nhắc.'),
           N'/QuanLyDuAn_QuaHan', 'bad', CONCAT(N'HANDA-QUA|', @tuan)
    FROM #da d WHERE d.ConLai < 0 AND d.CoChuTri = 1 GROUP BY d.NhanId;   -- dự án chưa chủ trì: nằm trong tin tổng của ceo
    -- quá @lenCeo ngày: ceo một tin gộp / tuần — 10 dự án lâu nhất + số chưa có chủ trì
    DECLARE @nCeo INT = (SELECT COUNT(*) FROM #da WHERE ConLai <= -@lenCeo), @nKoCt INT = (SELECT COUNT(*) FROM #da WHERE ConLai < 0 AND CoChuTri = 0);
    IF @nCeo > 0 AND @ceo IS NOT NULL
        INSERT #NhacGui
        SELECT @ceo, CONCAT(@nCeo, N' dự án quá hạn trên ', @lenCeo, N' ngày', CASE WHEN @nKoCt > 0 THEN CONCAT(N' (', @nKoCt, N' chưa có chủ trì)') END),
               CONCAT(N'Lâu nhất: ', STRING_AGG(CAST(CONCAT(ISNULL(z.MaDuAn, N'?'), N' (', -z.ConLai, N' ngày', CASE WHEN z.CoChuTri = 0 THEN N', chưa chủ trì' END, N')') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY z.ConLai),
                      N'. Gia hạn, giao chủ trì hoặc chuyển trạng thái Kết thúc ở màn Dự án quá hạn.'),
               N'/QuanLyDuAn_QuaHan', 'bad', CONCAT(N'HANDA-CEO|', @tuan)
        FROM (SELECT TOP 10 MaDuAn, ConLai, CoChuTri FROM #da WHERE ConLai <= -@lenCeo ORDER BY ConLai) z;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'handuan';
END
GO
/* ---------- N3: hợp đồng lao động / thử việc sắp hết hạn ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_HopDong_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HopDong.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @truoc INT = dbo.fn_HT_NhacBoSung_So('$.HopDong.TruocNgay', 30),
            @tv INT = dbo.fn_HT_NhacBoSung_So('$.HopDong.ThuViecNgay', 60),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    -- hạn hợp đồng hiệu lực mỗi người: lớn nhất của (hồ sơ, hợp đồng mới nhất, phụ lục gia hạn đã áp dụng); có hợp đồng không thời hạn → bỏ
    SELECT n.Id NhanSuId, n.HoTen, Loai = N'hợp đồng lao động', Han = CAST(h.Han AS DATE)
    INTO #hd
    FROM dbo.THONGTINNHANSU n
    CROSS APPLY (SELECT Han = MAX(v) FROM (VALUES (n.NgayKetThucHopDong),
                     ((SELECT MAX(q.HD_DenNgay) FROM dbo.NHANSU_QUANLYHOPDONG q WHERE q.NhanSuId = n.Id AND ISNULL(q.IsDeleted, 0) = 0)),
                     ((SELECT MAX(p.NgayKetThucMoi) FROM dbo.HR_HOPDONG_PHULUC p WHERE p.NhanSuId = n.Id AND ISNULL(p.IsDeleted, 0) = 0 AND ISNULL(p.DaApDung, 0) = 1))) x(v)) h
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1 AND h.Han IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.NHANSU_QUANLYHOPDONG q WHERE q.NhanSuId = n.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.HD_DenNgay IS NULL AND q.HD_TuNgay IS NOT NULL)
      AND DATEDIFF(DAY, @ngay, h.Han) IN (@truoc, 7, 0);
    INSERT #hd SELECT n.Id, n.HoTen, N'thử việc', CAST(DATEADD(DAY, @tv, n.NgayVaoCty) AS DATE)
    FROM dbo.THONGTINNHANSU n
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.IsActived, 1) = 1 AND n.LoaiNhanVienId = 2 AND n.NgayVaoCty IS NOT NULL
      AND DATEDIFF(DAY, @ngay, DATEADD(DAY, @tv, n.NgayVaoCty)) IN (7, 0);
    DELETE h FROM #hd h CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(h.NhanSuId, @ngay, @ngay) l WHERE l.CoLam = 0;
    IF NOT EXISTS (SELECT 1 FROM #hd) RETURN;
    -- người nhận: HR (Sửa «Thông tin nhân sự») + ceo cho mọi dòng; quản lý trực tiếp cho người của mình
    SELECT DISTINCT r.UserId, h.NhanSuId INTO #den FROM #hd h CROSS JOIN (
        SELECT a.Id UserId FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
          AND (a.Id = @ceo OR dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'thongtinnhansucontroller') & 4 <> 0)) r;
    INSERT #den SELECT DISTINCT dbo.fn_HT_QuanLyTrucTiep(a.Id), h.NhanSuId
    FROM #hd h JOIN dbo.TAIKHOAN a ON a.NhanSuId = h.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
    WHERE dbo.fn_HT_QuanLyTrucTiep(a.Id) IS NOT NULL;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT d.UserId, CONCAT(COUNT(DISTINCT h.NhanSuId), N' người sắp hết hạn hợp đồng / thử việc'),
           CONCAT(STRING_AGG(CAST(CONCAT(h.HoTen, N' — ', h.Loai, N' hết hạn ', CONVERT(VARCHAR(10), h.Han, 103),
                                         CASE WHEN h.Han = @ngay THEN N' (hôm nay)' ELSE CONCAT(N' (còn ', DATEDIFF(DAY, @ngay, h.Han), N' ngày)') END) AS NVARCHAR(MAX)), N'; '),
                  N'. Gia hạn / ký hợp đồng mới hoặc chuyển chính thức trong hồ sơ nhân sự.'),
           N'/ThongTinNhanSu/Index', CASE WHEN MIN(DATEDIFF(DAY, @ngay, h.Han)) <= 7 THEN 'bad' ELSE 'warn' END,
           CONCAT(N'HOPDONG|', @d8)
    FROM (SELECT DISTINCT UserId, NhanSuId FROM #den WHERE UserId IS NOT NULL) d JOIN #hd h ON h.NhanSuId = d.NhanSuId
    GROUP BY d.UserId;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'hopdong';
END
GO
/* ---------- N5: công nợ phải thu quá hạn (lặp mỗi tuần) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CongNo_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.CongNo.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    -- cùng điều kiện «Phải thu khách hàng» sheet Công nợ (sp_DUAN_DieuHanhTaiChinh mục 8)
    SELECT x.DuAnId, da.MaDuAn, da.NguoiChuTriId, SoTien = CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)),
           QuaHan = DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @ngay)
    INTO #no
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId AND ISNULL(da.IsDeleted, 0) = 0
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
      AND COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @ngay;
    IF NOT EXISTS (SELECT 1 FROM #no) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    -- tài chính: ceo + Sửa / Duyệt «Công nợ» — toàn công ty
    INSERT #NhacGui
    SELECT a.Id, CONCAT(s.N, N' khoản phải thu quá hạn · ', FORMAT(s.Tien, 'N0', 'vi-VN'), N' đ'),
           CONCAT(N'Lâu nhất ', s.Lau, N' ngày. Dự án: ', s.Ds, N'. Mở Công nợ › Phải thu khách hàng để nhắc khách hàng / cập nhật đã thu.'),
           N'/ChiPhiDuAn/CongNo', 'bad', CONCAT(N'CONGNO|', @tuan)
    FROM dbo.TAIKHOAN a
    CROSS JOIN (SELECT N = COUNT(*), Tien = SUM(SoTien), Lau = MAX(QuaHan),
                       Ds = (SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N', ') FROM (SELECT DISTINCT TOP 10 m = ISNULL(MaDuAn, N'?') FROM #no) t) FROM #no) s
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
      AND (a.Id = @ceo OR dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chiphiduan_congnocontroller') & 20 <> 0);
    -- chủ trì: dự án của mình
    INSERT #NhacGui
    SELECT n.NguoiChuTriId, CONCAT(COUNT(*), N' khoản phải thu quá hạn ở dự án bạn chủ trì'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(n.MaDuAn, N'?'), N': ', FORMAT(n.SoTien, 'N0', 'vi-VN'), N' đ, quá ', n.QuaHan, N' ngày') AS NVARCHAR(MAX)), N'; '),
                  N'. Đôn đốc khách hàng thanh toán / hoàn thiện hồ sơ nghiệm thu.'),
           N'/ChiPhiDuAn/CongNo', 'warn', CONCAT(N'CONGNO-CT|', @tuan)
    FROM #no n WHERE n.NguoiChuTriId IS NOT NULL GROUP BY n.NguoiChuTriId;
    DELETE g FROM #NhacGui g WHERE g.Khoa LIKE N'CONGNO-CT|%' AND EXISTS (SELECT 1 FROM #NhacGui t WHERE t.UserId = g.UserId AND t.Khoa LIKE N'CONGNO|%');
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'congno', @iLoaiNhac = N'TAICHINH';
END
GO
/* ---------- N4: văn bản chuyển đến chưa xử lý ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_VB_LuanChuyen_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.VanBan.Bat', 1) = 0 OR OBJECT_ID('dbo.DUAN_QUANLYVANBAN_LUANCHUYEN', 'U') IS NULL RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112), @sau INT = dbo.fn_HT_NhacBoSung_So('$.VanBan.SauNgay', 3);
    SELECT lc.NguoiNhanId, lc.NguoiGuiId, SoNgay = DATEDIFF(DAY, ISNULL(lc.NgayChuyen, lc.NgayTao), @bg),
           Ten = ISNULL(NULLIF(vb.SoVanBan, N''), LEFT(vb.NoiDung, 60))
    INTO #vb
    FROM dbo.DUAN_QUANLYVANBAN_LUANCHUYEN lc JOIN dbo.DUAN_QUANLYVANBAN vb ON vb.Id = lc.VanBanId AND ISNULL(vb.isDeleted, 0) = 0
    WHERE ISNULL(lc.IsDeleted, 0) = 0 AND ISNULL(lc.TrangThai, 0) < 2 AND DATEDIFF(DAY, ISNULL(lc.NgayChuyen, lc.NgayTao), @bg) >= @sau;
    IF NOT EXISTS (SELECT 1 FROM #vb) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT v.NguoiNhanId, CONCAT(COUNT(*), N' văn bản chuyển đến bạn chưa xử lý'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(v.Ten, N'?'), N' (', v.SoNgay, N' ngày)') AS NVARCHAR(MAX)), N'; '), N'. Mở văn bản, ghi ý kiến xử lý và bấm Đã xử lý.'),
           N'/QuanLyVanBanDen', CASE WHEN MAX(v.SoNgay) >= 2 * @sau THEN 'bad' ELSE 'warn' END, CONCAT(N'VANBAN|', @d8)
    FROM #vb v WHERE v.NguoiNhanId IS NOT NULL GROUP BY v.NguoiNhanId;
    INSERT #NhacGui
    SELECT v.NguoiGuiId, CONCAT(COUNT(*), N' văn bản bạn chuyển chưa được xử lý quá ', 2 * @sau, N' ngày'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(v.Ten, N'?'), N' → ', ISNULL(NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), a.UserName), N' (', v.SoNgay, N' ngày)') AS NVARCHAR(MAX)), N'; '), N'.'),
           N'/QuanLyVanBanDen', 'bad', CONCAT(N'VANBAN-GUI|', @d8)
    FROM #vb v JOIN dbo.TAIKHOAN a ON a.Id = v.NguoiNhanId
    WHERE v.SoNgay >= 2 * @sau AND v.NguoiGuiId IS NOT NULL AND v.NguoiGuiId <> v.NguoiNhanId GROUP BY v.NguoiGuiId;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'vanban';
END
GO
/* ---------- N6: cơ hội / báo giá ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_KH_CoHoi_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.CoHoi.Bat', 1) = 0 OR OBJECT_ID('dbo.KH_COHOI', 'U') IS NULL RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @truoc INT = dbo.fn_HT_NhacBoSung_So('$.CoHoi.TruocNgay', 3);
    CREATE TABLE #co (UserId UNIQUEIDENTIFIER, Dong NVARCHAR(400), ConLai INT, Tuan BIT);
    INSERT #co SELECT c.NguoiPhuTrachId, CONCAT(N'Cơ hội ', ISNULL(c.MaCoHoi, N''), N' ', LEFT(ISNULL(c.TenCoHoi, N''), 80), N' — dự kiến ký ', CONVERT(VARCHAR(10), c.NgayDuKienKy, 103)),
                      DATEDIFF(DAY, @ngay, c.NgayDuKienKy), CASE WHEN c.NgayDuKienKy < @ngay THEN 1 ELSE 0 END
    FROM dbo.KH_COHOI c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayDong IS NULL AND c.NgayDuKienKy IS NOT NULL AND c.NguoiPhuTrachId IS NOT NULL
      AND (DATEDIFF(DAY, @ngay, c.NgayDuKienKy) IN (@truoc, 0) OR c.NgayDuKienKy < @ngay);
    INSERT #co SELECT COALESCE(c.NguoiPhuTrachId, a.Id), CONCAT(N'Báo giá ', ISNULL(b.SoBaoGia, N''), N' ', LEFT(ISNULL(b.TieuDe, N''), 80), N' — hết hiệu lực ', CONVERT(VARCHAR(10), b.HieuLucDen, 103)),
                      DATEDIFF(DAY, @ngay, b.HieuLucDen), 0
    FROM dbo.KH_BAOGIA b LEFT JOIN dbo.KH_COHOI c ON c.Id = b.CoHoiId
    LEFT JOIN dbo.TAIKHOAN a ON a.UserName = b.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
    WHERE ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 2 AND b.HieuLucDen IS NOT NULL AND DATEDIFF(DAY, @ngay, b.HieuLucDen) IN (@truoc, 0);
    IF NOT EXISTS (SELECT 1 FROM #co) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT UserId, CONCAT(COUNT(*), N' cơ hội / báo giá cần theo dõi hôm nay'),
           CONCAT(STRING_AGG(CAST(Dong AS NVARCHAR(MAX)), N'; '), N'. Liên hệ khách hàng, cập nhật giai đoạn hoặc gia hạn báo giá.'),
           N'/QuanLyDuAn/CoHoi', CASE WHEN MIN(ConLai) = 0 THEN 'bad' ELSE 'warn' END, CONCAT(N'COHOI|', @d8)
    FROM #co WHERE Tuan = 0 AND UserId IS NOT NULL GROUP BY UserId;
    INSERT #NhacGui
    SELECT UserId, CONCAT(COUNT(*), N' cơ hội đã quá ngày dự kiến ký, chưa đóng'),
           CONCAT(STRING_AGG(CAST(Dong AS NVARCHAR(MAX)), N'; '), N'. Cập nhật ngày dự kiến mới hoặc đóng cơ hội (thắng / thua).'),
           N'/QuanLyDuAn/CoHoi', 'warn', CONCAT(N'COHOI-QUA|', @tuan)
    FROM #co WHERE Tuan = 1 AND UserId IS NOT NULL GROUP BY UserId;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'cohoi';
END
GO
/* ---------- N7: thiếu chứng từ sau khi chi ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_TC_ThieuChungTu_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.ChungTu.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @sau INT = dbo.fn_HT_NhacBoSung_So('$.ChungTu.SauNgay', 7),
            @tu DATE = ISNULL(TRY_CAST(JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHAC_BOSUNG'), '$.ChungTu.ApDungTu') AS DATE), '2026-12-01');
    CREATE TABLE #ct (NguoiDeNghi NVARCHAR(256), Loai NVARCHAR(60), Url NVARCHAR(300), SoTien DECIMAL(18, 0), Ngay DATE);
    INSERT #ct SELECT x.NguoiDeNghi, N'đề nghị thanh toán', N'/QuanLyDeNghiThanhToan', CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)), CAST(ISNULL(x.NgaySua, x.NgayTao) AS DATE)
    FROM dbo.DM_QUANLYDENGHITHANHTOAN x
    WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND x.TrangThaiChiId = 1
      AND CAST(ISNULL(x.NgaySua, x.NgayTao) AS DATE) BETWEEN @tu AND DATEADD(DAY, -@sau, @ngay)
      AND NOT EXISTS (SELECT 1 FROM dbo.QUANLYDENGHITHANHTOAN_DINHKEM f WHERE f.QuanLyDeNghiThanhToanId = x.Id)
      AND NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET c JOIN dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM f ON f.LienKetId = c.Id
                      WHERE c.QuanLyDeNghiThanhToanId = x.Id AND ISNULL(c.IsDeleted, 0) = 0);
    INSERT #ct SELECT x.NguoiDeNghi, N'thanh toán tạm ứng', N'/QuanLyThanhToanTamUng', CAST(ISNULL(x.SoTienThanhToanTamUng, 0) AS DECIMAL(18, 0)), CAST(ISNULL(x.NgaySua, x.NgayTao) AS DATE)
    FROM dbo.DM_QUANLYTHANHTOANTAMUNG x
    WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1
      AND CAST(ISNULL(x.NgaySua, x.NgayTao) AS DATE) BETWEEN @tu AND DATEADD(DAY, -@sau, @ngay)
      AND NOT EXISTS (SELECT 1 FROM dbo.QUANLYTHANHTOANTAMUNG_DINHKEM f WHERE f.QuanLyThanhToanTamUngId = x.Id)
      AND NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET c JOIN dbo.DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM f ON f.LienKetId = c.Id
                      WHERE c.QuanLyThanhToanTamUngId = x.Id AND ISNULL(c.IsDeleted, 0) = 0);
    IF NOT EXISTS (SELECT 1 FROM #ct) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT a.Id, CONCAT(COUNT(*), N' phiếu đã chi chưa có chứng từ đính kèm'),
           CONCAT(STRING_AGG(CAST(CONCAT(c.Loai, N' ', FORMAT(c.SoTien, 'N0', 'vi-VN'), N' đ (', CONVERT(VARCHAR(10), c.Ngay, 103), N')') AS NVARCHAR(MAX)), N'; '),
                  N'. Bấm 📎 trên phiếu để tải hoá đơn / chứng từ (chụp ảnh được).'),
           CASE WHEN COUNT(DISTINCT c.Loai) = 1 THEN MAX(c.Url) ELSE N'/QuanLyDeNghiThanhToan' END, 'warn', CONCAT(N'CHUNGTU|', @tuan)
    FROM #ct c JOIN dbo.TAIKHOAN a ON a.UserName = c.NguoiDeNghi AND ISNULL(a.IsDeleted, 0) = 0
    GROUP BY a.Id;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'chungtu', @iLoaiNhac = N'TAICHINH';
END
GO
/* ---------- N8: dự án thiếu thành phần ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ThanhPhan_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.ThanhPhan.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @sau INT = dbo.fn_HT_NhacBoSung_So('$.ThanhPhan.SauNgay', 3),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    SELECT da.Id, da.MaDuAn, ChuTri = ct.Id,
           ThieuChuTri = CAST(CASE WHEN ct.Id IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuQl = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= DATEADD(DAY, -30, @ngay))
                                AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = da.Id AND q.TrangThai = 1 AND (q.HetHan IS NULL OR q.HetHan >= @ngay))
                               THEN 1 ELSE 0 END AS BIT)
    INTO #tp
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.IsActived, 1) = 1 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6
      AND (da.ThoiGianKetThuc IS NULL OR da.ThoiGianKetThuc >= @ngay) AND da.NgayTao <= DATEADD(DAY, -@sau, @bg);
    DELETE #tp WHERE ThieuChuTri = 0 AND ThieuQl = 0;
    IF NOT EXISTS (SELECT 1 FROM #tp) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT t.ChuTri, CONCAT(COUNT(*), N' dự án bạn chủ trì chưa có người quản lý chấm công'),
           CONCAT(STRING_AGG(CAST(ISNULL(t.MaDuAn, N'?') AS NVARCHAR(MAX)), N', '), N' có chấm công 30 ngày qua nhưng chưa giao người quản lý chấm công. Mở Phân công dự án để giao.'),
           N'/PhanCongDuAn', 'warn', CONCAT(N'THANHPHAN-CT|', @tuan)
    FROM #tp t WHERE t.ThieuQl = 1 AND t.ChuTri IS NOT NULL GROUP BY t.ChuTri;
    INSERT #NhacGui
    SELECT @ceo, CONCAT(N'Dự án đang chạy thiếu thành phần: ', SUM(CAST(ThieuChuTri AS INT)), N' chưa chủ trì · ', SUM(CAST(ThieuQl AS INT)), N' chưa quản lý chấm công'),
           CONCAT(N'Chưa chủ trì: ', ISNULL((SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N', ') FROM (SELECT TOP 15 m = ISNULL(MaDuAn, N'?') FROM #tp WHERE ThieuChuTri = 1 ORDER BY MaDuAn) a), N'—'),
                  N'. Chưa quản lý chấm công: ', ISNULL((SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N', ') FROM (SELECT TOP 15 m = ISNULL(MaDuAn, N'?') FROM #tp WHERE ThieuQl = 1 ORDER BY MaDuAn) b), N'—'), N'.'),
           N'/PhanCongDuAn', 'warn', CONCAT(N'THANHPHAN-CEO|', @tuan)
    FROM #tp HAVING COUNT(*) > 0 AND @ceo IS NOT NULL;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'thanhphan';
END
GO

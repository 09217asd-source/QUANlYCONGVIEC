/* =====================================================================================================
   Chốt việc định kỳ — bản 7 (11/12/2026 khuya, chủ dự án chọn «✎ chỉ tiêu thành khung nổi»)
   Chỉ thêm lệnh đọc `chitieu-thang` vào sp_QCV_CHOTKY (chỉ tiêu từng tháng của một hạng mục). Phần còn lại GIỮ NGUYÊN bản 5 (DF392188).
   Chạy SAU qcv_chotky_ban5_lichsu_11-12.sql. Idempotent (CREATE OR ALTER). Phục hồi: chạy lại qcv_chotky_ban5_lichsu_11-12.sql.
   DEV ✓ 11/12 khuya (md5 sp_QCV_CHOTKY C29986E0; thử TBDAUCUOI-DONGNAI 8 tháng, tổng chỉ tiêu = kế hoạch 560.000, 0,05 s)   PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»; trước DF392188, sau C29986E0 = DEV; thử 26.clyshubvtau «Chỉnh lý» 3 tháng, tổng = kế hoạch 1.248, 0,06 s)
   ===================================================================================================== */
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CHOTKY
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) <> 1 THROW 50450, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @tkId uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @ceo bit = dbo.fn_HT_LaCeo(@iUserName), @homNay date = CAST(GETDATE() AS date);

    /* duan — bản 4: dự án người này có THẨM QUYỀN (fn_QCV_ChotKy_CoQuyen), đang thực hiện hoặc đã có kế hoạch (dự trù công việc);
       CoKeHoach = có hạng mục khối lượng trong Kế hoạch kinh phí */
    IF @iLenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               CAST(1 AS bit) CoChot,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI') THEN 1 ELSE 0 END AS bit) CoKeHoach,
               CAST(CASE WHEN d.NguoiChuTriId = @tkId THEN 1 ELSE 0 END AS bit) LaChuTri,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.TrangThai = 2) THEN 1 ELSE 0 END AS bit) KeHoachDaDuyet,
               (SELECT MAX(c.NgayChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id) LanChotGanNhat
        INTO #da
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ((ISNULL(d.TrangThaiDuAnId, 0) <> 6 AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @homNay))
               OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id))
          AND dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName) = 1;
        SELECT * FROM #da ORDER BY CASE WHEN CoKeHoach = 1 THEN 0 ELSE 1 END, CASE WHEN LaChuTri = 1 THEN 0 ELSE 1 END, MaDuAn;
        RETURN;
    END

    /* bản 3 (11/12): canhbao — khung «Cảnh báo» màn Cảnh báo & Nhắc việc (hình 18), xử lý ở sp_QCV_CANHBAO */
    IF @iLenh = 'canhbao' BEGIN EXEC dbo.sp_QCV_CANHBAO @iUserName, @j; RETURN; END

    DECLARE @da uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier),
            @loai varchar(6) = UPPER(ISNULL(JSON_VALUE(@j, '$.LoaiKy'), 'THANG')),
            @ngay date = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Ngay') AS date), CAST(GETDATE() AS date));
    IF @loai NOT IN ('TUAN', 'THANG', '6THANG', 'NAM') THROW 50451, N'Loại kỳ không hợp lệ (tuần / tháng / 6 tháng / năm).', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da AND ISNULL(d.IsDeleted, 0) = 0)
       OR dbo.fn_QCV_ChotKy_CoQuyen(@da, @iUserName) = 0
        THROW 50452, N'Không tìm thấy dự án hoặc bạn không có thẩm quyền với dự án này (chủ trì / quản lý / người báo cáo dự án).', 1;
    DECLARE @coChot bit = 1;   -- bản 4: đã qua kiểm thẩm quyền ở trên
    /* bám sát Kế hoạch kinh phí đã đề ra: kế hoạch hiện hành = bản ĐÃ DUYỆT (TrangThai 2) mới nhất, chưa có thì bản mới nhất (chỉ để cảnh báo) */
    DECLARE @khId uniqueidentifier, @khPb int, @khTt int, @khDuyet datetime, @khNguoiDuyet nvarchar(256);
    SELECT TOP 1 @khId = k.Id, @khPb = k.PhienBan, @khTt = k.TrangThai, @khDuyet = k.NgayDuyet, @khNguoiDuyet = CAST(k.NguoiDuyet AS nvarchar(256))
    FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @da AND ISNULL(k.IsDeleted, 0) = 0
    ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC;
    DECLARE @tu date = CASE @loai
            WHEN 'TUAN'   THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @ngay) % 7), @ngay)          -- 1900-01-01 là Thứ 2
            WHEN 'THANG'  THEN DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1)
            WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@ngay), CASE WHEN MONTH(@ngay) <= 6 THEN 1 ELSE 7 END, 1)
            ELSE DATEFROMPARTS(YEAR(@ngay), 1, 1) END;
    DECLARE @den date = CASE @loai WHEN 'TUAN' THEN DATEADD(DAY, 6, @tu) WHEN 'THANG' THEN EOMONTH(@tu)
                                   WHEN '6THANG' THEN EOMONTH(DATEADD(MONTH, 5, @tu)) ELSE DATEFROMPARTS(YEAR(@tu), 12, 31) END;

    /* bản 4: chitieu — leader đặt tay chỉ tiêu THÁNG của một hạng mục ($.DmCongViecId, $.ChiTieu rỗng = về chia đều, $.LyDo bắt buộc);
               chitieu-ph — phục hồi về giá trị TRƯỚC một lần sửa ($.LsId). Ghi _LS mỗi lần. Trả bảng của tháng vừa sửa. */
    IF @iLenh IN ('chitieu', 'chitieu-ph')
    BEGIN
        DECLARE @cv uniqueidentifier, @thang date, @ct decimal(18,3), @ctRaw nvarchar(60), @lyDo nvarchar(500), @hd varchar(8), @msg nvarchar(2048);
        IF @iLenh = 'chitieu'
        BEGIN
            IF @loai <> 'THANG' THROW 50460, N'Chỉ tiêu đặt tay theo tháng — hãy chọn loại kỳ «Tháng».', 1;
            SELECT @cv = TRY_CAST(JSON_VALUE(@j, '$.DmCongViecId') AS uniqueidentifier), @thang = @tu,
                   @ctRaw = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.ChiTieu'))), N''), @lyDo = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SET @ct = TRY_CAST(@ctRaw AS decimal(18,3));
            IF @ctRaw IS NOT NULL AND (@ct IS NULL OR @ct < 0) THROW 50461, N'Chỉ tiêu kỳ phải là số không âm.', 1;
            SET @hd = CASE WHEN @ctRaw IS NULL THEN 'BO' ELSE 'DAT' END;
        END
        ELSE
        BEGIN
            DECLARE @lsId bigint = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS bigint);
            SELECT @cv = l.DmCongViecId, @thang = l.Thang, @ct = l.GiaTriCu,
                   @lyDo = N'Phục hồi về trước lần sửa lúc ' + FORMAT(l.Ngay, 'HH:mm dd/MM/yyyy') + N' của ' + l.Nguoi
            FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l WHERE l.Id = @lsId AND l.DuAnId = @da;
            IF @cv IS NULL THROW 50466, N'Không tìm thấy lần sửa chỉ tiêu cần phục hồi.', 1;
            SELECT @hd = 'PHUCHOI', @loai = 'THANG', @tu = @thang, @den = EOMONTH(@thang);
        END
        IF @lyDo IS NULL THROW 50462, N'Hãy nhập lý do điều chỉnh chỉ tiêu kỳ.', 1;
        DECLARE @kl float = (SELECT SUM(ISNULL(p.KhoiLuong, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @da AND p.CongViecId = @cv);
        IF @cv IS NULL OR @kl IS NULL THROW 50463, N'Hạng mục không có trong Kế hoạch kinh phí (dự trù công việc) của dự án.', 1;
        IF @ct IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d
                CROSS APPLY dbo.fn_QCV_SoNgayGiao(@thang, EOMONTH(@thang), CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date)) g
                WHERE d.Id = @da AND g.SoNgay > 0)
            THROW 50464, N'Tháng này nằm ngoài thời gian dự án (ngày bắt đầu – kết thúc) — không đặt chỉ tiêu được.', 1;
        DECLARE @khac decimal(18,3) = ISNULL((SELECT SUM(ChiTieu) FROM dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang <> @thang), 0);
        IF @ct IS NOT NULL AND @khac + @ct > @kl + 0.0005
        BEGIN
            SET @msg = N'Tổng chỉ tiêu đặt tay các tháng (' + FORMAT(@khac + @ct, 'N0', 'vi-VN') + N') vượt khối lượng kế hoạch tổng (' + FORMAT(@kl, 'N0', 'vi-VN')
                     + N'). Tối đa cho tháng này: ' + FORMAT(CASE WHEN @kl - @khac > 0 THEN @kl - @khac ELSE 0 END, 'N0', 'vi-VN') + N'. Sửa khối lượng ở Kế hoạch kinh phí nếu kế hoạch đổi.';
            THROW 50465, @msg, 1;
        END
        DECLARE @cu decimal(18,3) = (SELECT ChiTieu FROM dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang);
        IF (@cu IS NULL AND @ct IS NOT NULL) OR (@cu IS NOT NULL AND @ct IS NULL) OR @cu <> @ct   -- có thay đổi (NULL = chia đều)
        BEGIN
            DECLARE @deu decimal(18,3) = (SELECT f.ChiTieuTinh FROM dbo.fn_QCV_ChotKy_Tinh(@da, @thang, EOMONTH(@thang)) f WHERE f.DmCongViecId = @cv);
            BEGIN TRAN;
            IF @ct IS NULL
                DELETE dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang;
            ELSE IF @cu IS NULL
                INSERT dbo.DUAN_CONGVIEC_CHITIEUKY (DuAnId, DmCongViecId, Thang, ChiTieu, LyDo, NguoiSua) VALUES (@da, @cv, @thang, @ct, @lyDo, @iUserName);
            ELSE
                UPDATE dbo.DUAN_CONGVIEC_CHITIEUKY SET ChiTieu = @ct, LyDo = @lyDo, NguoiSua = @iUserName, NgaySua = GETDATE()
                WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang;
            INSERT dbo.DUAN_CONGVIEC_CHITIEUKY_LS (DuAnId, DmCongViecId, Thang, GiaTriCu, GiaTriMoi, ChiTieuChiaDeu, HanhDong, LyDo, Nguoi)
            VALUES (@da, @cv, @thang, @cu, @ct, @deu, @hd, @lyDo, @iUserName);
            COMMIT;
        END
        SET @iLenh = 'bang';
    END

    /* bản 4: chitieu-ls — lịch sử điều chỉnh chỉ tiêu kỳ của dự án (mới nhất trước, 200 dòng) */
    IF @iLenh = 'chitieu-ls'
    BEGIN
        SELECT TOP 200 l.Id, CAST(l.DmCongViecId AS varchar(36)) DmCongViecId, c.Ma, c.TenGoi, l.Thang, l.GiaTriCu, l.GiaTriMoi, l.ChiTieuChiaDeu, l.HanhDong, l.LyDo,
               l.Nguoi, ISNULL(t.Ten, l.Nguoi) TenNguoi, l.Ngay
        FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l
        LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = l.DmCongViecId
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) Ten FROM dbo.TAIKHOAN x WHERE x.UserName = l.Nguoi ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE l.DuAnId = @da
        ORDER BY l.Ngay DESC, l.Id DESC;
        RETURN;
    END

    /* chot: lưu bản chốt cho mọi hạng mục của kỳ (lần mới, không đè bản cũ); @j.GhiChu = {DmCongViecId: "ghi chú"} */
    IF @iLenh = 'chot'
    BEGIN
        IF @coChot = 0 THROW 50453, N'Bạn không có thẩm quyền chốt kỳ của dự án này.', 1;
        IF @tu > CAST(GETDATE() AS date) THROW 50454, N'Kỳ này chưa bắt đầu — chưa chốt được.', 1;
        DECLARE @nx nvarchar(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NhanXet'))), N'');
        IF @nx IS NULL THROW 50456, N'Hãy nhập Nhận xét / Đề xuất trước khi chốt kết quả kỳ.', 1;
        IF ISNULL(@khTt, -1) <> 2 THROW 50458, N'Kế hoạch kinh phí của dự án chưa được duyệt — chốt kỳ phải theo kế hoạch đã duyệt. Hãy trình / duyệt kế hoạch ở «Xem kế hoạch» trước.', 1;
        /* bản 2: «Thực hiện kỳ» người chốt sửa tay ($.ThucHien = {DmCongViecId: số}) — giữ số máy tính ở ThucHienTinh, luỹ kế + đạt tính lại theo số sửa */
        IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.ThucHien') o WHERE TRY_CAST(o.[value] AS decimal(18,3)) IS NULL OR TRY_CAST(o.[value] AS decimal(18,3)) < 0)
            THROW 50457, N'Thực hiện kỳ phải là số không âm.', 1;
        DECLARE @lan int = ISNULL((SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu), 0) + 1;
        INSERT dbo.DUAN_CONGVIEC_CHOTKY (DuAnId, LoaiKy, KyTu, KyDen, DmCongViecId, LanChot, Nguon, KhoiLuongKH, ChiTieuKy, ThucHienKy, ChiTieuLuyKe, LuyKe, Dat, GhiChu, NguoiChot, ThucHienTinh, NhanXet, KeHoachId, PhienBanKH)
        SELECT @da, @loai, @tu, @den, f.DmCongViecId, @lan, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, ISNULL(o.Th, f.ThucHienKy), f.ChiTieuLuyKe, x.LuyKe,
               CAST(CASE WHEN f.ChiTieuLuyKe IS NULL THEN NULL WHEN x.LuyKe + 0.0005 >= f.ChiTieuLuyKe THEN 1 ELSE 0 END AS bit),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu."' + CAST(f.DmCongViecId AS varchar(36)) + '"'))), N''), @iUserName, f.ThucHienKy, @nx, @khId, @khPb
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        OUTER APPLY (SELECT TRY_CAST(JSON_VALUE(@j, '$.ThucHien."' + CAST(f.DmCongViecId AS varchar(36)) + '"') AS decimal(18,3)) Th) o
        CROSS APPLY (SELECT CAST(ISNULL(f.LuyKe, 0) - ISNULL(f.ThucHienKy, 0) + ISNULL(o.Th, ISNULL(f.ThucHienKy, 0)) AS decimal(18,3)) LuyKe) x;
        IF @@ROWCOUNT = 0 THROW 50455, N'Dự án chưa có hạng mục kế hoạch (Dự trù công việc) để chốt.', 1;
        SET @iLenh = 'bang';
    END

    /* bang: bảng chốt của kỳ chứa @Ngay — số tính lúc này + bản chốt gần nhất của kỳ (nếu có); bản 4: CoSuaChiTieu + cột chỉ tiêu đặt tay / chia đều */
    IF @iLenh = 'bang'
    BEGIN
        DECLARE @lanMoi int = (SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu);
        SELECT @loai LoaiKy, @tu KyTu, @den KyDen, @coChot CoChot,
               CAST(CASE WHEN @tu > CAST(GETDATE() AS date) THEN 1 ELSE 0 END AS bit) ChuaToi,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               @lanMoi LanChot,
               (SELECT TOP 1 c.NgayChot FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NgayChot,
               (SELECT TOP 1 ISNULL(t.Ten, c.NguoiChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
                WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) TenNguoiChot,
               (SELECT TOP 1 c.NhanXet FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NhanXet,
               CAST(CASE WHEN @coChot = 1 AND @loai = 'THANG' THEN 1 ELSE 0 END AS bit) CoSuaChiTieu,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l WHERE l.DuAnId = @da) SoLanSuaChiTieu,
               CAST(@khId AS varchar(36)) KeHoachId, @khPb PhienBanKH, @khTt TrangThaiKH, @khDuyet NgayDuyetKH,
               (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) FROM dbo.TAIKHOAN x WHERE x.UserName = @khNguoiDuyet OR CAST(x.Id AS nvarchar(256)) = @khNguoiDuyet) TenNguoiDuyetKH,
               (SELECT TOP 1 c.PhienBanKH FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) ChotPhienBanKH
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        SELECT CAST(f.DmCongViecId AS varchar(36)) DmCongViecId, f.Ma, f.TenGoi, f.DonVi, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, f.ThucHienKy,
               f.ChiTieuLuyKe, f.LuyKe, f.Dat,
               c.ThucHienKy ChotThucHienKy, c.LuyKe ChotLuyKe, c.Dat ChotDat, c.GhiChu ChotGhiChu, c.ThucHienTinh ChotThucHienTinh,
               f.ChiTieuTinh, f.ChiTieuTay, f.SoChiTieuTay, c.ChiTieuKy ChotChiTieuKy,
               (SELECT TOP 1 o.LyDo FROM dbo.DUAN_CONGVIEC_CHITIEUKY o WHERE o.DuAnId = @da AND o.DmCongViecId = f.DmCongViecId AND o.Thang = @tu AND @loai = 'THANG') LyDoChiTieu
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHOTKY c ON c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi AND c.DmCongViecId = f.DmCongViecId
        ORDER BY CASE WHEN f.Dat = 0 THEN 0 WHEN f.Dat IS NULL THEN 2 ELSE 1 END, f.Ma, f.TenGoi;
        RETURN;
    END

    /* bản 7: chitieu-thang — chỉ tiêu từng tháng của MỘT hạng mục trong suốt thời gian dự án (chia đều / đặt tay + lý do, thực hiện, lũy kế) cho khung ✎ sửa nhiều tháng */
    IF @iLenh = 'chitieu-thang'
    BEGIN
        DECLARE @hmT uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DmCongViecId') AS uniqueidentifier), @bdT date, @ktT date;
        SELECT @bdT = CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), @ktT = CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        IF @bdT IS NULL OR @ktT IS NULL OR @ktT < @bdT THROW 50468, N'Dự án chưa đủ ngày bắt đầu / kết thúc nên chưa chia chỉ tiêu theo tháng.', 1;
        IF DATEDIFF(MONTH, @bdT, @ktT) > 120 SET @ktT = DATEADD(MONTH, 120, @bdT);
        WITH m AS (SELECT DATEFROMPARTS(YEAR(@bdT), MONTH(@bdT), 1) Thang UNION ALL SELECT DATEADD(MONTH, 1, Thang) FROM m WHERE DATEADD(MONTH, 1, Thang) <= @ktT)
        SELECT m.Thang, f.KhoiLuongKH, f.ChiTieuKy, f.ChiTieuTinh, f.ChiTieuTay, f.ThucHienKy, f.ChiTieuLuyKe, f.LuyKe, f.Dat, o.LyDo, o.NguoiSua, o.NgaySua
        FROM m CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(@da, m.Thang, EOMONTH(m.Thang)) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHITIEUKY o ON o.DuAnId = @da AND o.DmCongViecId = @hmT AND o.Thang = m.Thang
        WHERE f.DmCongViecId = @hmT
        ORDER BY m.Thang OPTION (MAXRECURSION 200);
        RETURN;
    END

    /* bản 5: lichsu-ct — chi tiết MỘT lần chốt ($.LoaiKy + $.Ngay = ngày đầu kỳ, $.Lan) để xem lại bản đã chốt (chỉ đọc) */
    IF @iLenh = 'lichsu-ct'
    BEGIN
        DECLARE @lanXem int = TRY_CAST(JSON_VALUE(@j, '$.Lan') AS int);
        IF @lanXem IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu AND LanChot = @lanXem)
            THROW 50467, N'Không tìm thấy lần chốt này.', 1;
        SELECT c.LoaiKy, c.KyTu, c.KyDen, c.LanChot, MAX(c.NgayChot) NgayChot, MAX(ISNULL(t.Ten, c.NguoiChot)) TenNguoiChot, MAX(c.NhanXet) NhanXet, MAX(c.PhienBanKH) PhienBanKH
        FROM dbo.DUAN_CONGVIEC_CHOTKY c
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanXem
        GROUP BY c.LoaiKy, c.KyTu, c.KyDen, c.LanChot;
        SELECT CAST(c.DmCongViecId AS varchar(36)) DmCongViecId, d.Ma, d.TenGoi, d.DinhMuc DonVi, c.Nguon, c.KhoiLuongKH, c.ChiTieuKy, c.ThucHienKy, c.ThucHienTinh,
               c.ChiTieuLuyKe, c.LuyKe, c.Dat, c.GhiChu
        FROM dbo.DUAN_CONGVIEC_CHOTKY c LEFT JOIN dbo.DM_CONGVIEC d ON d.Id = c.DmCongViecId
        WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanXem
        ORDER BY CASE WHEN c.Dat = 0 THEN 0 WHEN c.Dat IS NULL THEN 2 ELSE 1 END, d.Ma, d.TenGoi;
        RETURN;
    END

    /* lichsu: các lần chốt của dự án (mới nhất trước) — tóm tắt số hạng mục đạt / chưa đạt */
    IF @iLenh = 'lichsu'
    BEGIN
        SELECT c.LoaiKy, c.KyTu, c.KyDen, c.LanChot, MAX(c.NgayChot) NgayChot, MAX(ISNULL(t.Ten, c.NguoiChot)) TenNguoiChot,
               SUM(CASE WHEN c.Dat = 1 THEN 1 ELSE 0 END) SoDat, SUM(CASE WHEN c.Dat = 0 THEN 1 ELSE 0 END) SoChuaDat, COUNT(*) SoHangMuc, MAX(c.NhanXet) NhanXet,
               SUM(CASE WHEN c.ThucHienTinh IS NOT NULL AND c.ThucHienKy <> c.ThucHienTinh THEN 1 ELSE 0 END) SoSuaTay
        FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE c.DuAnId = @da
        GROUP BY c.LoaiKy, c.KyTu, c.KyDen, c.LanChot
        ORDER BY MAX(c.NgayChot) DESC;
        RETURN;
    END;
    THROW 50459, N'Lệnh không hợp lệ.', 1;
END
GO

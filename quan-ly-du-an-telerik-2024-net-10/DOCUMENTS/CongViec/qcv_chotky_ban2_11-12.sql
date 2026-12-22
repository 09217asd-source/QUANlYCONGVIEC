/* ============================================================================
   Chốt việc định kỳ — BẢN 2 theo hình 17 «Mô tả smartbee» (11/12/2026)
   - «Thực hiện kỳ» người chốt sửa tay được: lưu số sửa ở ThucHienKy, GIỮ số máy tính ở ThucHienTinh (lịch sử / đối chiếu),
     luỹ kế + đạt của bản chốt tính lại theo số sửa. Số máy tính khi xem (lệnh bang) không đổi.
   - «Nhận xét / Đề xuất» bắt buộc khi chốt (NhanXet, chung cho lần chốt).
   - Bảng DUAN_CONGVIEC_CHOTKY là bảng SQL riêng (không EF) → thêm 2 cột NULL.
   Chạy SAU qcv_chotky_11-12.sql. Idempotent.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (thử: thiếu nhận xét chặn 50456, số âm chặn 50457, sửa tay lưu ThucHienKy + giữ ThucHienTinh; bản chốt thử đã xoá)  ·  PROD 11/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 khớp DEV ECD8BA74; PROD chưa có lần chốt nào)
   Phục hồi: chạy lại phần CREATE OR ALTER PROCEDURE trong qcv_chotky_11-12.sql (2 cột mới để NULL, không ảnh hưởng).
   ============================================================================ */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_CHOTKY', 'ThucHienTinh') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_CHOTKY ADD ThucHienTinh decimal(18,3) NULL;
GO
IF COL_LENGTH('dbo.DUAN_CONGVIEC_CHOTKY', 'NhanXet') IS NULL ALTER TABLE dbo.DUAN_CONGVIEC_CHOTKY ADD NhanXet nvarchar(1000) NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_CHOTKY
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) <> 1 THROW 50450, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @tkId uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @ceo bit = dbo.fn_HT_LaCeo(@iUserName);

    /* duan: dự án có hạng mục kế hoạch mà người này được xem (ceo · chủ trì · được phân công) */
    IF @iLenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               CAST(CASE WHEN @ceo = 1 OR d.NguoiChuTriId = @tkId THEN 1 ELSE 0 END AS bit) CoChot,
               (SELECT MAX(c.NgayChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id) LanChotGanNhat
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI')
          AND (@ceo = 1 OR d.NguoiChuTriId = @tkId
               OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = d.Id AND ISNULL(pc.IsDeleted, 0) = 0 AND pc.NhanSuId = @tkId))
        ORDER BY CASE WHEN d.NguoiChuTriId = @tkId THEN 0 ELSE 1 END, d.MaDuAn;
        RETURN;
    END

    DECLARE @da uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier),
            @loai varchar(6) = UPPER(ISNULL(JSON_VALUE(@j, '$.LoaiKy'), 'THANG')),
            @ngay date = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Ngay') AS date), CAST(GETDATE() AS date));
    IF @loai NOT IN ('TUAN', 'THANG', '6THANG', 'NAM') THROW 50451, N'Loại kỳ không hợp lệ (tuần / tháng / 6 tháng / năm).', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da AND ISNULL(d.IsDeleted, 0) = 0
            AND (@ceo = 1 OR d.NguoiChuTriId = @tkId
                 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = d.Id AND ISNULL(pc.IsDeleted, 0) = 0 AND pc.NhanSuId = @tkId)))
        THROW 50452, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @coChot bit = CASE WHEN @ceo = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @da) = 1 THEN 1 ELSE 0 END;
    DECLARE @tu date = CASE @loai
            WHEN 'TUAN'   THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @ngay) % 7), @ngay)          -- 1900-01-01 là Thứ 2
            WHEN 'THANG'  THEN DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1)
            WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@ngay), CASE WHEN MONTH(@ngay) <= 6 THEN 1 ELSE 7 END, 1)
            ELSE DATEFROMPARTS(YEAR(@ngay), 1, 1) END;
    DECLARE @den date = CASE @loai WHEN 'TUAN' THEN DATEADD(DAY, 6, @tu) WHEN 'THANG' THEN EOMONTH(@tu)
                                   WHEN '6THANG' THEN EOMONTH(DATEADD(MONTH, 5, @tu)) ELSE DATEFROMPARTS(YEAR(@tu), 12, 31) END;

    /* chot: lưu bản chốt cho mọi hạng mục của kỳ (lần mới, không đè bản cũ); @j.GhiChu = {DmCongViecId: "ghi chú"} */
    IF @iLenh = 'chot'
    BEGIN
        IF @coChot = 0 THROW 50453, N'Chỉ người chủ trì dự án (hoặc ceo) được chốt kỳ.', 1;
        IF @tu > CAST(GETDATE() AS date) THROW 50454, N'Kỳ này chưa bắt đầu — chưa chốt được.', 1;
        DECLARE @nx nvarchar(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NhanXet'))), N'');
        IF @nx IS NULL THROW 50456, N'Hãy nhập Nhận xét / Đề xuất trước khi chốt kết quả kỳ.', 1;
        /* bản 2: «Thực hiện kỳ» người chốt sửa tay ($.ThucHien = {DmCongViecId: số}) — giữ số máy tính ở ThucHienTinh, luỹ kế + đạt tính lại theo số sửa */
        IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.ThucHien') o WHERE TRY_CAST(o.[value] AS decimal(18,3)) IS NULL OR TRY_CAST(o.[value] AS decimal(18,3)) < 0)
            THROW 50457, N'Thực hiện kỳ phải là số không âm.', 1;
        DECLARE @lan int = ISNULL((SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu), 0) + 1;
        INSERT dbo.DUAN_CONGVIEC_CHOTKY (DuAnId, LoaiKy, KyTu, KyDen, DmCongViecId, LanChot, Nguon, KhoiLuongKH, ChiTieuKy, ThucHienKy, ChiTieuLuyKe, LuyKe, Dat, GhiChu, NguoiChot, ThucHienTinh, NhanXet)
        SELECT @da, @loai, @tu, @den, f.DmCongViecId, @lan, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, ISNULL(o.Th, f.ThucHienKy), f.ChiTieuLuyKe, x.LuyKe,
               CAST(CASE WHEN f.ChiTieuLuyKe IS NULL THEN NULL WHEN x.LuyKe + 0.0005 >= f.ChiTieuLuyKe THEN 1 ELSE 0 END AS bit),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu."' + CAST(f.DmCongViecId AS varchar(36)) + '"'))), N''), @iUserName, f.ThucHienKy, @nx
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        OUTER APPLY (SELECT TRY_CAST(JSON_VALUE(@j, '$.ThucHien."' + CAST(f.DmCongViecId AS varchar(36)) + '"') AS decimal(18,3)) Th) o
        CROSS APPLY (SELECT CAST(ISNULL(f.LuyKe, 0) - ISNULL(f.ThucHienKy, 0) + ISNULL(o.Th, ISNULL(f.ThucHienKy, 0)) AS decimal(18,3)) LuyKe) x;
        IF @@ROWCOUNT = 0 THROW 50455, N'Dự án chưa có hạng mục kế hoạch (Dự trù công việc) để chốt.', 1;
        SET @iLenh = 'bang';
    END

    /* bang: bảng chốt của kỳ chứa @Ngay — số tính lúc này + bản chốt gần nhất của kỳ (nếu có) */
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
               (SELECT TOP 1 c.NhanXet FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NhanXet
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        SELECT CAST(f.DmCongViecId AS varchar(36)) DmCongViecId, f.Ma, f.TenGoi, f.DonVi, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, f.ThucHienKy,
               f.ChiTieuLuyKe, f.LuyKe, f.Dat,
               c.ThucHienKy ChotThucHienKy, c.LuyKe ChotLuyKe, c.Dat ChotDat, c.GhiChu ChotGhiChu, c.ThucHienTinh ChotThucHienTinh
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHOTKY c ON c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi AND c.DmCongViecId = f.DmCongViecId
        ORDER BY CASE WHEN f.Dat = 0 THEN 0 WHEN f.Dat IS NULL THEN 2 ELSE 1 END, f.Ma, f.TenGoi;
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

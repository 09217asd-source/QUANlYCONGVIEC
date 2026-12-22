/* =====================================================================================
   04/12/2026 — «Theo hạn» (hình Hiday):
   - Dự án / Nhiệm vụ › Đang thực hiện: «Số DA x/y» (của tôi so với phòng; cả phòng so với công ty) + «Good Job!»,
     từng dự án «Hạn hoàn thành dd/mm/yyyy · việc xong/tổng · %», nhóm Trễ hạn / Sắp tới hạn (< 1 tháng) / Còn hạn (≥ 1 tháng).
   - Quản lý việc › Phòng quản lý / Việc cá nhân: «Số việc đang thực hiện x/y» (cá nhân so với phòng; phòng so với các phòng),
     việc đang mở gom theo dự án, việc đến hạn trước lên trước; chi tiết Dự án → Việc → người thực hiện → ngày hoàn thành → số giờ.
   SP MỚI CHỈ ĐỌC. Chạy y hệt trên DEV và PROD — ĐÃ CHẠY DEV + PROD 04/12/2026 (hash 23BA0FBFEEA4 khớp). Quy ước dự án như sp_QCV_DuAnCuaToi
   (hạn = ThoiGianKetThuc; hoàn thành = giai đoạn GD05 hoặc TienDo ≥ 100; duy trì = GD04 / đang bảo hành → không tính «đang thực hiện»);
   «đang thực hiện» = chưa hoàn thành, không duy trì VÀ còn ít nhất 1 việc lá chưa xong (PROD 04/12: ~180 DA chưa hoàn tất nhưng phần lớn không còn việc mở).
   Việc = việc lá (không có việc con); hoàn thành = TrangThaiId 6; hạn việc = DuKienDenNgay.
   @iJson: { Che: 'DUAN' | 'VIEC', PhamVi: 'TOI' | 'PHONG', TaiKhoanId? (quản trị xem người khác) }
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TheoHan
    @iUserName varchar(256), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Hom date = CAST(GETDATE() AS date),
            @Toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @Chon uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.TaiKhoanId') AS uniqueidentifier),
            @Che varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.Che'), ''), 'DUAN')),
            @PhamVi varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.PhamVi'), ''), 'TOI'));
    DECLARE @Tk uniqueidentifier = CASE WHEN @Chon IS NOT NULL AND dbo.fn_QCV_LaQuanTri(@iUserName) = 1 THEN @Chon ELSE @Toi END;
    DECLARE @Pb uniqueidentifier = (SELECT PhongBanId FROM dbo.TAIKHOAN WHERE Id = @Tk);
    IF @PhamVi NOT IN ('TOI', 'PHONG') OR (@PhamVi = 'PHONG' AND @Pb IS NULL) SET @PhamVi = 'TOI';
    IF @Che NOT IN ('DUAN', 'VIEC') SET @Che = 'DUAN';

    /* người trong phạm vi: tôi | cả phòng */
    SELECT t.Id INTO #NG FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.Id = @Tk OR (@PhamVi = 'PHONG' AND t.PhongBanId = @Pb));
    /* người cùng phòng (để so sánh khi xem «tôi») */
    SELECT t.Id INTO #PH FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND @Pb IS NOT NULL AND t.PhongBanId = @Pb;

    /* việc lá */
    SELECT c.Id, c.DuAnId, c.ParentId, c.CongViecGiaiDoanId, c.TenCongViec, c.NguoiThucHienId, c.TrangThaiId,
           Han = CAST(c.DuKienDenNgay AS date), c.NgayHoanThanh,
           Gio = CAST(COALESCE(c.SoGioCong, c.SoGioThucTe, c.GioCongDuKien, 0) AS float),
           Xong = CAST(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END AS bit)
    INTO #V
    FROM dbo.DUAN_QUANLYCONGVIEC c
    WHERE ISNULL(c.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC z WHERE z.ParentId = c.Id AND ISNULL(z.IsDeleted, 0) = 0);

    /* dự án đang thực hiện */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, Han = CAST(d.ThoiGianKetThuc AS date)
    INTO #DA
    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_GIAIDOANDUAN g ON g.Id = d.GiaiDoanId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(g.Ma, '') NOT IN ('GD05', 'GD04') AND ISNULL(d.TienDo, 0) < 100
      AND NOT (ISNULL(d.BaoHanh_TuNgay, '99991231') <= @Hom AND ISNULL(d.BaoHanh_DenNgay, '19000101') >= @Hom)
      AND EXISTS (SELECT 1 FROM #V v WHERE v.DuAnId = d.Id AND v.Xong = 0);   -- còn việc chưa xong

    IF @Che = 'DUAN'
    BEGIN
        /* DA của một tập người: chủ trì / được phân công / có việc */
        SELECT d.Id, Cua = CAST(CASE WHEN EXISTS (SELECT 1 FROM #NG n WHERE n.Id = d.NguoiChuTriId)
                                       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN #NG n ON n.Id = p.NhanSuId WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0)
                                       OR EXISTS (SELECT 1 FROM #V v JOIN #NG n ON n.Id = v.NguoiThucHienId WHERE v.DuAnId = d.Id) THEN 1 ELSE 0 END AS bit),
                     CuaPhong = CAST(CASE WHEN EXISTS (SELECT 1 FROM #PH n WHERE n.Id = d.NguoiChuTriId)
                                       OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p JOIN #PH n ON n.Id = p.NhanSuId WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0)
                                       OR EXISTS (SELECT 1 FROM #V v JOIN #PH n ON n.Id = v.NguoiThucHienId WHERE v.DuAnId = d.Id) THEN 1 ELSE 0 END AS bit)
        INTO #X FROM #DA d;

        -- 0: đầu
        SELECT Che = @Che, PhamVi = @PhamVi,
               So = (SELECT COUNT(*) FROM #X WHERE Cua = 1),
               Tong = CASE WHEN @PhamVi = 'TOI' AND @Pb IS NOT NULL THEN (SELECT COUNT(*) FROM #X WHERE CuaPhong = 1) ELSE (SELECT COUNT(*) FROM #X) END,
               SoSanh = CASE WHEN @PhamVi = 'TOI' AND @Pb IS NOT NULL THEN N'so với trong phòng' ELSE N'so với toàn công ty' END,
               PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @Pb),
               Nguoi = (SELECT NULLIF(LTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N'')), N'') FROM dbo.TAIKHOAN WHERE Id = @Tk);
        -- 1: dự án
        SELECT DuAnId = CAST(d.Id AS varchar(36)), d.MaDuAn, d.TenDuAn, d.Han,
               ChuTri = NULLIF(LTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N'')), N''),
               ViecTong = ISNULL(v.Tong, 0), ViecXong = ISNULL(v.SoXong, 0), GioKH = ISNULL(v.GioKH, 0), GioXong = ISNULL(v.GioXong, 0),
               NhomHan = CASE WHEN d.Han < @Hom THEN 'TRE' WHEN d.Han < DATEADD(MONTH, 1, @Hom) THEN 'SAP' ELSE 'CON' END,
               SoNgay = DATEDIFF(DAY, @Hom, d.Han)
        FROM #X x JOIN #DA d ON d.Id = x.Id
        LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
        OUTER APPLY (SELECT Tong = COUNT(*), SoXong = SUM(CASE WHEN v.Xong = 1 THEN 1 ELSE 0 END),
                            GioKH = SUM(v.Gio), GioXong = SUM(CASE WHEN v.Xong = 1 THEN v.Gio ELSE 0 END)
                     FROM #V v WHERE v.DuAnId = d.Id) v
        WHERE x.Cua = 1
        ORDER BY CASE WHEN d.Han IS NULL THEN 1 ELSE 0 END, d.Han, d.TenDuAn;
    END
    ELSE
    BEGIN
        -- 0: đầu — việc đang mở của phạm vi so với phòng (xem «tôi») / so với toàn công ty (xem «phòng»)
        SELECT Che = @Che, PhamVi = @PhamVi,
               So = (SELECT COUNT(*) FROM #V v JOIN #NG n ON n.Id = v.NguoiThucHienId WHERE v.Xong = 0),
               Tong = CASE WHEN @PhamVi = 'TOI' AND @Pb IS NOT NULL THEN (SELECT COUNT(*) FROM #V v JOIN #PH n ON n.Id = v.NguoiThucHienId WHERE v.Xong = 0)
                           ELSE (SELECT COUNT(*) FROM #V v WHERE v.Xong = 0 AND v.NguoiThucHienId IS NOT NULL) END,
               SoSanh = CASE WHEN @PhamVi = 'TOI' AND @Pb IS NOT NULL THEN N'so với trong phòng' ELSE N'so với các phòng' END,
               PhongBan = (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @Pb),
               Nguoi = (SELECT NULLIF(LTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N'')), N'') FROM dbo.TAIKHOAN WHERE Id = @Tk);

        SELECT v.* INTO #VM FROM #V v JOIN #NG n ON n.Id = v.NguoiThucHienId WHERE v.Xong = 0;
        -- 1: dự án có việc đang mở (hạn = việc đến hạn sớm nhất)
        SELECT DuAnId = CAST(v.DuAnId AS varchar(36)), MaDuAn = MAX(d.MaDuAn), TenDuAn = ISNULL(MAX(d.TenDuAn), N'(Không thuộc dự án)'),
               Han = MIN(v.Han), ViecTong = COUNT(*) + ISNULL(MAX(x.SoXong), 0), ViecXong = ISNULL(MAX(x.SoXong), 0),
               GioKH = SUM(v.Gio),
               NhomHan = CASE WHEN MIN(v.Han) < @Hom THEN 'TRE' WHEN MIN(v.Han) <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END,
               SoNgay = DATEDIFF(DAY, @Hom, MIN(v.Han))
        FROM #VM v
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
        OUTER APPLY (SELECT SoXong = COUNT(*) FROM #V z JOIN #NG n ON n.Id = z.NguoiThucHienId WHERE z.DuAnId = v.DuAnId AND z.Xong = 1) x
        GROUP BY v.DuAnId
        ORDER BY CASE WHEN MIN(v.Han) IS NULL THEN 1 ELSE 0 END, MIN(v.Han), TenDuAn;
        -- 2: việc đang mở (đến hạn trước lên trước)
        SELECT Id = CAST(v.Id AS varchar(36)), DuAnId = CAST(v.DuAnId AS varchar(36)), v.TenCongViec,
               NhomViec = COALESCE(NULLIF(LTRIM(p.TenCongViec), N''), NULLIF(LTRIM(m.TenGoi), N''), N'(Chưa phân nhóm)'),
               NguoiThucHien = NULLIF(LTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')), N''), t.UserName,
               v.Han, v.NgayHoanThanh, v.Gio, TrangThai = tt.TenGoi,
               TinhTrang = CASE WHEN v.Han < @Hom THEN 'TRE' WHEN v.Han <= DATEADD(DAY, 1, @Hom) THEN 'SAP' ELSE 'CON' END
        FROM #VM v
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC p ON p.Id = v.ParentId
        LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN m ON m.Id = v.CongViecGiaiDoanId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiThucHienId
        LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC tt ON tt.Id = v.TrangThaiId
        ORDER BY CASE WHEN v.Han IS NULL THEN 1 ELSE 0 END, v.Han, v.TenCongViec;
    END
END
GO

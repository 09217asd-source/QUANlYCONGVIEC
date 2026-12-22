/* ddhn_xemgio_moinguoi_16-12.sql — DDHN-GIO-1612: «Điểm danh hôm nay» — mọi người cùng đơn vị thấy cả giờ vào / ra (chủ dự án 16/12 «Cho thấy cả giờ»).
   Chỉ sp_CC_DiemDanh_HomNay (@XgTat = 1). Bảng công khai / màn khác vẫn theo fn_CC_XemGio_TatCa (không đổi). Quyền sửa giờ không đổi.
   Vá trên định nghĩa sống PROD = DEV md5 5185ef92. Phục hồi: đổi lại dòng DECLARE @XgTat BIT = dbo.fn_CC_XemGio_TatCa(@u);
   Đã chạy: DEV + PROD 16/12/2026 (md5 khớp). */
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CC_DiemDanh_HomNay
    @iLenh VARCHAR(40),
    @iJson NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @MeId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @CeoId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @Xem BIT = CASE WHEN @u = N'he-thong:nhac' THEN 1 ELSE dbo.fn_CC_DDHN_CoQuyen(@u) END;
    DECLARE @QuanLy BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR (@MeId IS NOT NULL AND dbo.fn_HT_UYQUYEN_LaQuanTri(@MeId) = 1) THEN 1 ELSE 0 END;

    /* ---------- ddhn-quyen: FE hiện / ẩn biểu tượng (không lỗi) ---------- */
    IF @iLenh = 'ddhn-quyen'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @MeId IS NULL THEN 0 ELSE @Xem END AS BIT) AS Xem, @QuanLy AS QuanLy, CAST(dbo.fn_HT_LaCeoDonVi(@u) AS BIT) AS LaCeo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ddhn-tongquan / ddhn-nhac: tính số liệu ---------- */
    IF @iLenh IN ('ddhn-tongquan', 'ddhn-nhac')
    BEGIN
        IF @iLenh = 'ddhn-nhac' AND @u <> N'he-thong:nhac' THROW 51960, N'Lệnh dành cho hệ thống.', 1;
        IF @Xem = 0 THROW 51961, N'Chỉ ceo hoặc người được ceo uỷ quyền xem «Điểm danh hôm nay».', 1;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ddhn-nhac' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51962, N'Chỉ xem được 31 ngày gần đây.', 1;

        -- (1) nhân viên công ty: dùng kết quả ngày của màn «Hôm nay» (tính lại hôm nay khi bản lưu cũ hơn 3 phút; ngày trước chưa có thì tính)
        DECLARE @Tinh DATETIME = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        IF @Tinh IS NULL OR (@Ngay = @HomNay AND @Tinh < DATEADD(MINUTE, -3, GETDATE()))
           OR EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.Ngay = @Ngay AND sg.NgaySua >= @Tinh)   -- DDHN-SUA-1512: vừa sửa giờ tay → tính lại ngay
           OR EXISTS (SELECT 1 FROM dbo.CHAMCONG cm WHERE cm.NgayThang >= @Ngay AND cm.NgayThang < DATEADD(DAY, 1, @Ngay)   -- DDHN-BU-1612: máy chấm công gửi bù / chấm công đổi sau lần tính → tính lại
                        AND (cm.NgayTao > @Tinh OR cm.NgaySua > @Tinh OR cm.NgayXoa > @Tinh))
        BEGIN
            DECLARE @jN NVARCHAR(100) = N'{"Ngay":"' + CONVERT(VARCHAR(10), @Ngay, 23) + N'"}';
            BEGIN TRY
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jN, @iNguoi = N'he-thong:nhac';
            END TRY
            BEGIN CATCH
                IF XACT_STATE() <> 0 ROLLBACK;
                IF NOT EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay) THROW;   -- không có bản cũ để dùng → báo lỗi
            END CATCH
            SET @Tinh = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        END

        DECLARE @Cty TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), TrangThai VARCHAR(10), Nhom VARCHAR(5),
                            GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, Noi VARCHAR(5), DuAn NVARCHAR(200), Sdt NVARCHAR(50),
                            KhongBb BIT NOT NULL DEFAULT 0, LamNgayNghi BIT NOT NULL DEFAULT 0);
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt)
        SELECT n.TaiKhoanId, n.HoTen, n.PhongBan, n.TrangThai,
               CASE WHEN n.TrangThai IN ('VAO', 'DU') THEN 'DA' WHEN n.TrangThai = 'CHUA' THEN 'CHUA' WHEN n.TrangThai = 'CHOMAY' THEN 'MAY'
                    WHEN n.TrangThai = 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               n.GioVao, n.GioRa, n.Muon, CASE WHEN n.Noi = 'MAY' THEN 'CTY' ELSE n.Noi END, n.DuAn, t.SoDienThoai
        FROM dbo.CC_CONGTY_NGAY n
        JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId
        WHERE n.Ngay = @Ngay
          AND n.TaiKhoanId NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH) — ẩn cả ngày đã lưu trước khi bật
        -- 13/12 (chủ dự án «thấy 3 người điểm danh nhưng chỉ báo 1»): người KHÔNG bắt buộc chấm công (hồ sơ IsChamCong = 0 / thời vụ) không có trong
        -- danh sách màn «Hôm nay» nhưng VẪN CHẤM ngày xem → tính «đã điểm danh» (KhongBb = 1), không bao giờ là «chưa». Chỉ thêm ở bảng này, màn khác không đổi.
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               CASE WHEN c.GioRa IS NULL THEN 'VAO' ELSE 'DU' END, 'DA',
               CONVERT(VARCHAR(5), c.GioVao, 108), CONVERT(VARCHAR(5), c.GioRa, 108), 0,
               CASE WHEN c.GhiChu LIKE N'%làm từ xa%' THEN 'WFH' WHEN c.GhiChu LIKE N'%công tác%' THEN 'CT'
                    WHEN ISNULL(c.IsChamCongTaiHienTruong, 0) = 1 OR c.GhiChu LIKE N'%hiện trường%' THEN 'HT' ELSE 'CTY' END,
               NULL, t.SoDienThoai, 1
        FROM dbo.TAIKHOAN a
        CROSS APPLY (SELECT TOP 1 x.GioVao, x.GioRa, x.GhiChu, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                     WHERE x.NhanVienId = a.Id AND x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.GioVao IS NOT NULL
                     ORDER BY x.GioVao) c
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND NOT EXISTS (SELECT 1 FROM @Cty z WHERE z.TkId = a.Id)
          AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH)

        /* 15/12/2026 DDHN-TP-1512 (chủ dự án «hiển thị điểm danh cả trưởng phòng»): trưởng phòng / người quản lý trực tiếp có hồ sơ không bắt buộc chấm công
           (IsChamCong = 0) trước đây chỉ có tên vào ngày họ có chấm → nay luôn có tên, trạng thái cùng quy tắc màn «Hôm nay».
           CHỈ HIỂN THỊ ở bảng này: không ghi CC_CONGTY_NGAY, không nhắc người đó, không trừ điểm, không đổi cờ hồ sơ / lương.
           Ngày đã qua mà không có dữ liệu thì không đưa vào (tránh ghi «Vắng chưa giải trình» cho người không bắt buộc chấm). */
        DECLARE @TpMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                          AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @TpNghi BIT = CASE WHEN (SELECT HeSo FROM dbo.fn_CC_CongTy_LichNgay(@Ngay)) = 0 THEN 1 ELSE 0 END;
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT z.Id, z.HoTen, z.PhongBan, z.Tt,
               CASE z.Tt WHEN 'DU' THEN 'DA' WHEN 'CHUA' THEN 'CHUA' WHEN 'CHOMAY' THEN 'MAY' WHEN 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               0, CASE WHEN z.Tt = 'DU' THEN 'DA' END, z.DuAn, z.Sdt, 1
        FROM (SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) AS HoTen,
                     (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                     da.Ma AS DuAn, t.SoDienThoai AS Sdt,
                     CASE WHEN da.Ma IS NOT NULL THEN 'DU' WHEN np.TrangThaiDuyetId = 2 THEN 'NGHI' WHEN wf.Id IS NOT NULL THEN 'WFH' WHEN np.Id IS NOT NULL THEN 'XINNGHI'
                          WHEN @TpNghi = 1 THEN 'NGAYNGHI'
                          WHEN @TpMay = 0 AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = a.Id AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                        AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0) THEN 'CHOMAY'
                          ELSE 'CHUA' END AS Tt
              FROM dbo.TAIKHOAN a
              JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
              CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
              OUTER APPLY (SELECT TOP 1 ISNULL(NULLIF(q.MaDuAn, N''), q.TenDuAn) AS Ma
                           FROM (SELECT l.DuAnId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                 UNION ALL SELECT dd.DuAnId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = t.Id AND dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) s
                           JOIN dbo.DUAN_QUANLYDUAN q ON q.Id = s.DuAnId) da
              OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = a.Id AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                             AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
              OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = a.Id AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
              WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND lk.CoLam = 1
                AND (dbo.fn_HR_LaLanhDao(t.ChucVuId) = 1
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN nv WHERE nv.NguoiQuanLyId = a.Id AND nv.Id <> a.Id AND ISNULL(nv.IsDeleted, 0) = 0 AND ISNULL(nv.IsActived, 1) = 1))
                AND NOT EXISTS (SELECT 1 FROM @Cty c0 WHERE c0.TkId = a.Id)
                AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())) z
        WHERE NOT (z.Tt = 'CHUA' AND @Ngay < @HomNay);

        -- (2) dự án đang làm: chưa kết thúc, có chấm công trong 7 ngày qua (tính đến ngày xem)
        DECLARE @Tu DATE = DATEADD(DAY, -7, @Ngay);
        DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, PRIMARY KEY (DuAnId, NhanSuId));   -- có điểm danh / chấm công ngày xem
        INSERT @Da
        SELECT DISTINCT x.DuAnId, x.NhanSuId FROM (
            SELECT g.DuAnId, g.NhanSuId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NOT NULL
            UNION ALL SELECT l.DuAnId, l.NhanSuId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NOT NULL
            UNION ALL SELECT dd.DuAnId, dd.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')
            UNION ALL SELECT c.DuAnId, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c
                      WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay) AND c.NhanSuId IS NOT NULL) x
        WHERE x.DuAnId IS NOT NULL;

        DECLARE @DuAn TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(200), Ten NVARCHAR(1000));
        INSERT @DuAn
        SELECT da.Id, da.MaDuAn, da.TenDuAn
        FROM dbo.DUAN_QUANLYDUAN da
        WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 9)
          AND (EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = da.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = da.Id AND g.Ngay >= @Tu AND g.Ngay <= @Ngay)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = da.Id AND dd.Ngay >= @Tu AND dd.Ngay <= @Ngay));

        DECLARE @Nl TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), Sdt NVARCHAR(50), TenTo NVARCHAR(300), Nhom VARCHAR(5), GioVao VARCHAR(5),
                           GioRa VARCHAR(5), ChoDuyet BIT NOT NULL DEFAULT 0, Nguon VARCHAR(5), CanhBao NVARCHAR(300),   -- 13/12 tối: giờ ra + người đăng ký mới + nguồn
                           PRIMARY KEY (DuAnId, NhanSuId));
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT p.Id, nl.NhanSuId, t.HoTen, t.SoDienThoai, ISNULL(tt.TenTo, pb.TenGoi),   -- DDHN-TO-1612: tổ trong dự án trước, chưa xếp tổ mới hiện phòng ban
              
               CASE WHEN EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId) THEN 'DA'
                    WHEN RTRIM(dd.TrangThai) IN ('V', 'P') THEN 'NGHI' ELSE 'CHUA' END
        FROM @DuAn p
        CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(p.Id, @Ngay) nl
        JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
        OUTER APPLY (SELECT TOP 1 NULLIF(LTRIM(RTRIM(o.TenTo)), N'') AS TenTo FROM dbo.NHANSUCHINHLY c JOIN dbo.CL_DUAN_TO_NGUOI x ON x.NhanSuChinhLyId = c.Id
                     JOIN dbo.CL_DUAN_TO o ON o.Id = x.ToId AND o.DuAnId = p.Id AND ISNULL(o.IsDeleted, 0) = 0
                     WHERE c.DuAnId = p.Id AND c.NhanSuId = nl.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY x.NgaySua DESC) tt
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = p.Id AND dd.Ngay = @Ngay AND dd.NhanSuId = nl.NhanSuId
        WHERE ISNULL(nl.Khoi, '') <> 'CHINHTHUC'
           OR EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId);
        -- người có chấm công dự án nhưng không nằm trong nhân lực (thêm nhanh tại chỗ) vẫn tính đã điểm danh
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT d.DuAnId, d.NhanSuId, t.HoTen, t.SoDienThoai, NULL, 'DA'
        FROM @Da d JOIN @DuAn p ON p.Id = d.DuAnId JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = d.DuAnId AND n.NhanSuId = d.NhanSuId);
        -- 13/12 tối: người đăng ký mới (quét QR, chưa duyệt thành hồ sơ — NhanSuId NULL) vẫn là đã điểm danh; Id = DangKyId
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom, ChoDuyet)
        SELECT x.DuAnId, x.DangKyId, k.HoTen, k.SDT, NULL, 'DA', 1
        FROM (SELECT g.DuAnId, g.DangKyId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NULL AND g.DangKyId IS NOT NULL
              UNION SELECT l.DuAnId, l.DangKyId FROM dbo.CL_CHAMNHANH_LOG l
                    WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL) x
        JOIN @DuAn p ON p.Id = x.DuAnId
        JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = x.DuAnId AND (n.NhanSuId = x.DangKyId OR n.NhanSuId = k.NhanSuId));
        -- giờ vào / ra: bản ngày CL_CHAMNHANH_NGAY (đã hậu kiểm) trước, thiếu thì lấy lượt quét VAO / RA
        UPDATE n SET GioVao = COALESCE(CONVERT(VARCHAR(5), g.Vao, 108), CONVERT(VARCHAR(5), l.Vao, 108)),
                     GioRa  = COALESCE(CONVERT(VARCHAR(5), g.Ra, 108), CONVERT(VARCHAR(5), l.Ra, 108)),
                     CanhBao = g.CanhBao,
                     Nguon = CASE WHEN g.Vao IS NOT NULL OR l.Vao IS NOT NULL OR g.Co = 1 THEN 'QR'
                                  WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = n.DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = n.NhanSuId
                                                 AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) THEN 'QL'
                                  ELSE 'CC' END
        FROM @Nl n
        OUTER APPLY (SELECT MIN(g.GioVao) AS Vao, MAX(g.GioRa) AS Ra, MAX(g.CanhBao) AS CanhBao, CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END AS Co
                     FROM dbo.CL_CHAMNHANH_NGAY g
                     WHERE g.DuAnId = n.DuAnId AND g.Ngay = @Ngay AND (g.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND g.DangKyId = n.NhanSuId))) g
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.ThoiGian END) AS Vao, MAX(CASE WHEN l.Loai = 'RA' THEN l.ThoiGian END) AS Ra
                     FROM dbo.CL_CHAMNHANH_LOG l
                     WHERE l.DuAnId = n.DuAnId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                       AND (l.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND l.DangKyId = n.NhanSuId))) l
        WHERE n.Nhom = 'DA';
        DELETE p FROM @DuAn p WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = p.Id);   -- dự án không còn nhân lực thời vụ

        DECLARE @HeSoNgay DECIMAL(4, 2), @TenNgayNghi NVARCHAR(200);
        SELECT @HeSoNgay = HeSo, @TenNgayNghi = TenNghi FROM dbo.fn_CC_CongTy_LichNgay(@Ngay);
        -- 13/12: ngày nghỉ theo lịch → ai chấm là «làm ngày nghỉ», không tính đi muộn
        IF ISNULL(@HeSoNgay, 1) = 0 UPDATE @Cty SET Muon = 0, LamNgayNghi = 1 WHERE Nhom = 'DA';
        DECLARE @CtyDa INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'DA'), @CtyChua INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'CHUA'),
                @CtyMay INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'MAY'), @CtyNghi INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'NGHI'),
                @DaDa INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'DA'), @DaChua INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'CHUA'),
                @DaNghi INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'NGHI'), @SoDuAn INT = (SELECT COUNT(*) FROM @DuAn),
                @DuAnChua INT = (SELECT COUNT(DISTINCT DuAnId) FROM @Nl WHERE Nhom = 'CHUA');

        /* ---------- ddhn-nhac: chuông tổng hợp cho ceo + người được uỷ quyền ---------- */
        IF @iLenh = 'ddhn-nhac'
        BEGIN
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_DDHN_NHAC'), '$.Bat')), 1) = 0 RETURN;
            IF @HeSoNgay = 0 AND @DaDa = 0 AND @CtyDa = 0 RETURN;   -- ngày nghỉ theo lịch, không ai đi làm
            DECLARE @CaBd TIME = (SELECT TOP 1 CAST(ThoiGianBatDau AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau),
                    @CaKt TIME = (SELECT TOP 1 CAST(ThoiGianKetThuc AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau);
            DECLARE @Bay TIME = CAST(GETDATE() AS TIME);
            IF @Bay < DATEADD(MINUTE, 60, ISNULL(@CaBd, '08:00')) OR @Bay > ISNULL(@CaKt, '17:30') RETURN;
            DECLARE @Khoa NVARCHAR(40) = N'DDHN|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @TieuDe NVARCHAR(300) = LEFT(N'Điểm danh hôm nay: công ty ' + CAST(@CtyDa AS NVARCHAR(10)) + N'/' + CAST(@CtyDa + @CtyChua + @CtyMay AS NVARCHAR(10))
                                                + N' đã chấm · ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án ' + CAST(@DaDa AS NVARCHAR(10)) + N'/' + CAST(@DaDa + @DaChua AS NVARCHAR(10)) + N' người', 300);
            DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Cập nhật ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' ' + CONVERT(VARCHAR(10), @Ngay, 103)
                                                   + N'. Nhân viên công ty: ' + CAST(@CtyDa AS NVARCHAR(10)) + N' đã chấm, ' + CAST(@CtyChua AS NVARCHAR(10)) + N' chưa chấm'
                                                   + CASE WHEN @CtyMay > 0 THEN N', ' + CAST(@CtyMay AS NVARCHAR(10)) + N' chờ dữ liệu máy chấm công' ELSE N'' END
                                                   + CASE WHEN @CtyNghi > 0 THEN N', ' + CAST(@CtyNghi AS NVARCHAR(10)) + N' nghỉ / có đơn' ELSE N'' END
                                                   + N'. Dự án: ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án đang làm, ' + CAST(@DaDa AS NVARCHAR(10)) + N' người đã điểm danh, '
                                                   + CAST(@DaChua AS NVARCHAR(10)) + N' người chưa' + CASE WHEN @DuAnChua > 0 THEN N' (ở ' + CAST(@DuAnChua AS NVARCHAR(10)) + N' dự án)' ELSE N'' END
                                                   + N'. Bấm để xem ai chưa điểm danh.',
                                                Kieu = 'MOTLAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DECLARE @Nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @Nhan SELECT DISTINCT x.Id FROM (
                SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                UNION ALL
                SELECT U.NguoiNhanId FROM dbo.fn_HT_UYQUYEN_HieuLuc() U JOIN dbo.TAIKHOAN a ON a.Id = U.NguoiUyQuyenId
                WHERE dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                  AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))) x;
            -- chuông đã có hôm nay, chưa đọc → cập nhật số mới (không chồng chuông)
            UPDATE b SET TieuDe = @TieuDe, NoiDung = @Nd, MucDo = CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN @Nhan r ON r.UserId = b.UserId
            WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn' AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa AND ISNULL(b.DaDoc, 0) = 0 AND ISNULL(b.DaAn, 0) = 0;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC', @TieuDe, @Nd, N'/Home/Index?sbddhn=1',
                   CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), N'he-thong:ddhn', GETDATE()
            FROM @Nhan r
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn'
                              AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa);
            RETURN;
        END

        /* ---------- ddhn-tongquan ---------- */
        /* 14/12 XEMGIO-1412: giờ vào / ra + muộn của từng người chỉ cho người được xem (fn_CC_XemGio_TatCa / fn_CC_XemGio_Ds), còn lại chỉ trạng thái */
        DECLARE @XgTat BIT = 1;   /* 16/12 DDHN-GIO-1612 (chủ dự án «Cho thấy cả giờ»): ai mở được màn này đều thấy giờ vào / ra của người trong phạm vi (dữ liệu đã lọc theo đơn vị đang chọn); sửa giờ vẫn theo @SuaAllSg. Trước: dbo.fn_CC_XemGio_TatCa(@u) */
        DECLARE @XgTk TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY); DECLARE @XgNs TABLE (NsId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @XgTat = 0
        BEGIN
            DECLARE @XgD TABLE (TkId UNIQUEIDENTIFIER, NsId UNIQUEIDENTIFIER);
            INSERT @XgD SELECT TkId, NsId FROM dbo.fn_CC_XemGio_Ds(@u);
            INSERT @XgTk SELECT DISTINCT TkId FROM @XgD WHERE TkId IS NOT NULL;
            INSERT @XgNs SELECT DISTINCT NsId FROM @XgD WHERE NsId IS NOT NULL;
        END
        /* 15/12/2026 DDHN-SUA-1512 (chủ dự án «trưởng phòng có thể cập nhật được cho các bạn theo thực tế»): cờ CoSua — đúng quy tắc quyền của ctytd-suagio
           (QUYEN-SUAGIO-1512: ceo hoặc chức năng «Chấm công · Sửa giờ của nhân viên»; không tự sửa của mình). Ghi vẫn qua ctytd-suagio, máy chủ kiểm lại. */
        DECLARE @LaCeoSg BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE @SuaAllSg BIT = CASE WHEN @LaCeoSg = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcong_suagiocontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @KhoaSg BIT = CASE WHEN @LaCeoSg = 0 AND dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Ngay), MONTH(@Ngay)) = 1 THEN 1
                                   WHEN @SuaAllSg = 0 AND dbo.fn_CC_BangCong_KhoaHan(@Ngay) = 1 THEN 1 ELSE 0 END;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @XgTat AS XemGioTatCa, CONVERT(VARCHAR(16), @Tinh, 120) AS LucTinh, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi,
                       @QuanLy AS QuanLy,
                       JSON_QUERY((SELECT @CtyDa + @CtyChua + @CtyMay + @CtyNghi AS Tong, @CtyDa AS Da, @CtyChua AS Chua, @CtyMay AS ChoMay, @CtyNghi AS Nghi,
                                          (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'LICH') AS NgayNghi, (SELECT COUNT(*) FROM @Cty WHERE Muon > 0) AS DiMuon,
                                          (SELECT COUNT(*) FROM @Cty WHERE KhongBb = 1) AS KhongBb, (SELECT COUNT(*) FROM @Cty WHERE LamNgayNghi = 1) AS LamNgayNghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Cty,
                       JSON_QUERY(ISNULL((SELECT CAST(c.TkId AS VARCHAR(36)) AS Id, c.HoTen, ISNULL(c.PhongBan, N'Chưa có phòng ban') AS PhongBan, c.TrangThai, c.Nhom,
                                                 CASE WHEN x.Xg = 1 THEN c.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN c.GioRa END AS GioRa, CASE WHEN x.Xg = 1 THEN c.Muon END AS Muon,
                                                 c.Noi, c.DuAn, c.Sdt, c.KhongBb, c.LamNgayNghi, x.Xg AS XemGio,
                                                 CAST(CASE WHEN @KhoaSg = 0 AND x.Xg = 1 AND ISNULL(c.Noi, '') <> 'DA' AND (c.TkId <> @MeId OR @LaCeoSg = 1)
                                                                AND @SuaAllSg = 1 THEN 1 ELSE 0 END AS BIT) AS CoSua,
                                                 (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.TaiKhoanId = c.TkId AND sg.Ngay = @Ngay) AS DaSua
                                          FROM @Cty c
                                          CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR c.TkId = @MeId OR EXISTS (SELECT 1 FROM @XgTk g WHERE g.TkId = c.TkId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                          ORDER BY CASE Nhom WHEN 'CHUA' THEN 0 WHEN 'MAY' THEN 1 WHEN 'NGHI' THEN 2 WHEN 'DA' THEN 3 ELSE 4 END, PhongBan, HoTen FOR JSON PATH), N'[]')) AS CtyDs,
                       JSON_QUERY((SELECT @SoDuAn AS SoDuAn, @DuAnChua AS DuAnChua, @DaDa + @DaChua + @DaNghi AS Tong, @DaDa AS Da, @DaChua AS Chua, @DaNghi AS Nghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAnThe,
                       JSON_QUERY(ISNULL((SELECT CAST(p.Id AS VARCHAR(36)) AS Id, p.Ma, p.Ten,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id) AS NhanLuc,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA') AS Da,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') AS Chua,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'NGHI') AS Nghi,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA' AND n.GioVao IS NOT NULL AND n.GioRa IS NULL) AS ChuaRa,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.ChoDuyet = 1) AS ChoDuyet,
                                                 (SELECT ch.Chuoi FROM dbo.fn_CL_DIEM_ChuoiNgay(p.Id, @Ngay) ch) AS ChuoiNgay,   -- DONGVIEN-1612
                                                 -- 13/12 tối (bản 2): người quản lý chấm công dự án còn hiệu lực ngày xem (★ = người phụ trách chính, Cap > 0 = uỷ quyền)
                                                 JSON_QUERY(ISNULL((SELECT t.HoTen, t.SoDienThoai AS Sdt,
                                                                           CAST(MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) AS BIT) AS Chinh,
                                                                           CAST(MIN(CASE WHEN ISNULL(q.Cap, 0) > 0 THEN 1 ELSE 0 END) AS BIT) AS UyQuyen
                                                                    FROM dbo.CL_CHAMNHANH_QUANLY q
                                                                    JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                                                    LEFT JOIN dbo.CL_DUAN_CC_CHINH c ON c.DuAnId = p.Id
                                                                         AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId AND tk.NhanSuId = q.NhanSuId)
                                                                    WHERE q.DuAnId = p.Id AND q.TrangThai = 1
                                                                      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @Ngay) = 1)
                                                                    GROUP BY t.Id, t.HoTen, t.SoDienThoai
                                                                    ORDER BY MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) DESC, MIN(ISNULL(q.Cap, 0)), t.HoTen FOR JSON PATH), N'[]')) AS QuanLy,
                                                 JSON_QUERY(ISNULL((SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS Id, n.HoTen, n.Sdt, n.TenTo, n.Nhom,
                                                                           CASE WHEN x.Xg = 1 THEN n.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN n.GioRa END AS GioRa,
                                                                           n.ChoDuyet, n.Nguon, CASE WHEN x.Xg = 1 THEN n.CanhBao END AS CanhBao, x.Xg AS XemGio
                                                                    FROM @Nl n
                                                                    CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR EXISTS (SELECT 1 FROM @XgNs g WHERE g.NsId = n.NhanSuId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                                                    WHERE n.DuAnId = p.Id
                                                                    ORDER BY CASE n.Nhom WHEN 'CHUA' THEN 0 WHEN 'NGHI' THEN 1 ELSE 2 END, n.TenTo, n.HoTen FOR JSON PATH), N'[]')) AS Ds
                                          FROM @DuAn p
                                          ORDER BY (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') DESC, p.Ma FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- UỶ QUYỀN XEM (ceo; admin thay mặt ceo) — ghi vào bảng uỷ quyền sẵn có ---------- */
    IF @iLenh IN ('ddhn-uq-ds', 'ddhn-uq-tim', 'ddhn-uq-luu', 'ddhn-uq-thuhoi')
    BEGIN
        IF @QuanLy = 0 OR @MeId IS NULL THROW 51963, N'Chỉ ceo (hoặc admin thay mặt ceo) uỷ quyền xem «Điểm danh hôm nay».', 1;
        IF @CeoId IS NULL THROW 51964, N'Không tìm thấy tài khoản ceo đang hoạt động.', 1;

        IF @iLenh = 'ddhn-uq-tim'
        BEGIN
            DECLARE @q NVARCHAR(200) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            SELECT ISNULL((SELECT TOP 20 CAST(a.Id AS VARCHAR(36)) AS Id, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) AS HoTen
                           FROM dbo.TAIKHOAN a
                           WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> @CeoId
                             AND (@q = N'' OR a.UserName LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI
                                  OR CONCAT(a.HoLot, N' ', a.Ten) LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                           ORDER BY a.Ten, a.HoLot FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @iLenh = 'ddhn-uq-luu'
        BEGIN
            DECLARE @Nhan1 UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiNhanId'));
            DECLARE @TuN DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenN DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.DenNgay'), ''));
            DECLARE @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            IF @Nhan1 IS NULL OR @Nhan1 = @CeoId THROW 51965, N'Chọn người được xem (khác ceo).', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Nhan1 AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) THROW 51966, N'Tài khoản không tồn tại hoặc đã bị khoá.', 1;
            IF @DenN IS NOT NULL AND @DenN < @TuN THROW 51967, N'Đến ngày phải sau hoặc bằng từ ngày.', 1;
            IF @DenN IS NOT NULL AND @DenN < @HomNay THROW 51968, N'Đến ngày đã qua.', 1;
            IF @LyDo IS NULL THROW 51969, N'Nhập lý do uỷ quyền.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN U JOIN dbo.HT_UYQUYEN_PHAMVI P ON P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay'
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.NguoiNhanId = @Nhan1 AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.DenNgay IS NULL OR U.DenNgay >= @HomNay))
                THROW 51970, N'Người này đang được uỷ quyền xem — thu hồi bản cũ trước khi cấp lại.', 1;
            DECLARE @IdM UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            INSERT dbo.HT_UYQUYEN (Id, NguoiUyQuyenId, NguoiNhanId, ToanBo, ChoLamThay, TuNgay, DenNgay, LyDo, TrangThai, NguoiTao, NgayTao)
            VALUES (@IdM, @CeoId, @Nhan1, 0, 0, @TuN, @DenN, @LyDo, 1, @u, GETDATE());
            INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem) VALUES (@IdM, 'diemdanhhomnay', 1);
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdM, N'TAO', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdM));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @Nhan1, N'NHAC',
                    LEFT(N'Bạn được uỷ quyền xem «Điểm danh hôm nay» (công ty + dự án) từ ' + CONVERT(NVARCHAR(10), @TuN, 103)
                         + CASE WHEN @DenN IS NULL THEN N', vĩnh viễn' ELSE N' đến ' + CONVERT(NVARCHAR(10), @DenN, 103) END, 300),
                    (SELECT Nd = @LyDo, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdM AS VARCHAR(36))), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/Home/Index?sbddhn=1', 'info', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        IF @iLenh = 'ddhn-uq-thuhoi'
        BEGIN
            DECLARE @IdT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NhanT UNIQUEIDENTIFIER;
            DECLARE @LyDoT NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SELECT @NhanT = U.NguoiNhanId FROM dbo.HT_UYQUYEN U
            WHERE U.Id = @IdT AND U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
              AND EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay');
            IF @NhanT IS NULL THROW 51971, N'Uỷ quyền không còn hiệu lực hoặc không phải uỷ quyền «Điểm danh hôm nay».', 1;
            BEGIN TRAN;
            UPDATE dbo.HT_UYQUYEN SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = @LyDoT WHERE Id = @IdT;
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdT, N'THUHOI', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdT));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @NhanT, N'NHAC', N'Đã thu hồi uỷ quyền xem «Điểm danh hôm nay»',
                    (SELECT Nd = @LyDoT, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdT AS VARCHAR(36)), '|THUHOI'), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/TaiKhoan/UyQuyen?tab=nhan', 'warn', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        -- ddhn-uq-ds: người đang xem được = uỷ quyền riêng 'diemdanhhomnay' + uỷ quyền toàn bộ của ceo (thu hồi toàn bộ ở màn Uỷ quyền)
        SELECT ISNULL((SELECT CAST(U.Id AS VARCHAR(36)) AS Id, CAST(U.NguoiNhanId AS VARCHAR(36)) AS NguoiNhanId, B.UserName,
                              LTRIM(RTRIM(CONCAT(B.HoLot, N' ', B.Ten))) AS HoTen, U.ToanBo, CONVERT(VARCHAR(10), U.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), U.DenNgay, 23) AS DenNgay,
                              U.LyDo, U.NguoiTao, CONVERT(VARCHAR(16), U.NgayTao, 120) AS NgayTao,
                              CASE WHEN U.TuNgay > @HomNay THEN 'CHUA' WHEN U.DenNgay IS NOT NULL AND U.DenNgay < @HomNay THEN 'HETHAN'
                                   WHEN B.IsActived = 0 OR B.IsDeleted = 1 THEN 'KHOA' ELSE 'HIEULUC' END AS TinhTrang
                       FROM dbo.HT_UYQUYEN U JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))
                       ORDER BY U.ToanBo, U.NgayTao DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    ;THROW 51972, N'Lệnh không hợp lệ.', 1;
END
GO

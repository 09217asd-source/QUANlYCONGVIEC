/* 10/12/2026 — lh-ds thêm trường tuỳ chọn khi gửi ChiTiet=1 (màn «Nhân lực dự án & phân bổ»): NgayCongDau / NgayVaoDS (dự án này), NgayVaoCty (hồ sơ),
   DuAnKhac [{Ma, Ten, Tu, Den, DangLam}] (dự án khác đã có trong danh sách / đã chấm công). Không gửi cờ → như cũ. DEV = PROD trước khi sửa (md5 F4F5048F…).
   Phục hồi: _saoluu_sp_CL_NS_LienHe_truoc_chitiet_10-12.sql (đổi CREATE → CREATE OR ALTER).
   Đã chạy: DEV 10/12, PROD 10/12 (chủ dự án «thử nghiệm trên PROD») */
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_NS_LienHe
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51801, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) <> 1 SET @iJson = N'{}';
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId')),
            @NhanSuId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.NhanSuId')),
            @DangKyId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DangKyId'));
    DECLARE @LaCeo BIT = ISNULL(dbo.fn_HT_LaCeo(@u), 0);
    /* quyền dùng chung */
    DECLARE @Quyen BIT = 0, @vt UNIQUEIDENTIFIER;
    IF @LaCeo = 1 SET @Quyen = 1;
    ELSE
    BEGIN
        IF (ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId), 0) & 2) = 2 SET @Quyen = 1;
        IF @Quyen = 0
        BEGIN
            SELECT TOP (1) @vt = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
            IF @vt IS NOT NULL AND (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'phancongduancontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller')) & 6 <> 0   -- 07/12: quyền hiệu lực
                SET @Quyen = 1;
        END
    END

    /* 08/12: quyen sua ho so nhan su toan cong ty (ceo hoac thongtinnhansu Them/Sua & 6) — cho bo sung CCCD/SDT nguoi CHUA thuoc du an o bang Phan cong nhanh */
    DECLARE @QuyenHoSo BIT = CASE WHEN @LaCeo = 1 THEN 1 WHEN (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansucontroller') & 6) <> 0 THEN 1 ELSE 0 END;

    IF @iLenh = 'lh-ds'
    BEGIN
        DECLARE @ChiTiet BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@iJson, '$.ChiTiet')), 0);
        DECLARE @ns TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        DECLARE @dk TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ns SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@iJson, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;
        INSERT @dk SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@iJson, '$.DangKyIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;
        ;WITH x AS (
            SELECT 'NS' AS Loai, CAST(t.Id AS VARCHAR(36)) AS Id, t.MaNhanSu AS Ma, t.HoTen, t.CCCD, t.SoDienThoai AS SDT,
                   dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD') AS c, dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT') AS s,
                   CAST(CASE WHEN @QuyenHoSo = 1 THEN 1
                             WHEN @Quyen = 1 AND (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY ncl WHERE ncl.NhanSuId = t.Id AND ncl.DuAnId = @DuAnId AND ISNULL(ncl.IsDeleted,0)=0)
                                               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY dk WHERE dk.NhanSuId = t.Id AND dk.DuAnId = @DuAnId)) THEN 1
                             ELSE 0 END AS BIT) AS Co
            FROM dbo.THONGTINNHANSU t JOIN @ns n ON n.Id = t.Id WHERE ISNULL(t.IsDeleted, 0) = 0
            UNION ALL
            SELECT 'DK', CAST(d.Id AS VARCHAR(36)), NULL, d.HoTen, d.CCCD, d.SDT, dbo.fn_CL_NS_ChuanSo(d.CCCD, 'CCCD'), dbo.fn_CL_NS_ChuanSo(d.SDT, 'SDT'), CAST(@Quyen AS BIT)
            FROM dbo.CL_CHAMNHANH_DANGKY d JOIN @dk k ON k.Id = d.Id)
        SELECT ISNULL((SELECT Loai, Id, Ma, HoTen, CCCD, SDT,
                   CAST(CASE WHEN c IS NULL THEN 1 ELSE 0 END AS BIT) AS ThieuCCCD,
                   CAST(CASE WHEN s IS NULL THEN 1 ELSE 0 END AS BIT) AS ThieuSDT,
                   CAST(CASE WHEN c IS NOT NULL AND NOT ((LEN(c) = 12 OR LEN(c) = 9) AND c NOT LIKE N'%[^0-9]%') THEN 1 ELSE 0 END AS BIT) AS SaiCCCD,
                   CAST(CASE WHEN s IS NOT NULL AND NOT (LEN(s) = 10 AND LEFT(s, 1) = N'0' AND s NOT LIKE N'%[^0-9]%') THEN 1 ELSE 0 END AS BIT) AS SaiSDT,
                   Co AS CoQuyen,
                   /* 10/12/2026 (Nhân lực dự án & phân bổ): ChiTiet=1 → ngày vào làm + dự án khác đã tham gia (màn khác không gửi cờ → NULL) */
                   CASE WHEN @ChiTiet = 1 AND Loai = 'NS' THEN (SELECT CONVERT(VARCHAR(10), MIN(CAST(cc.NgayChamCong AS DATE)), 23) FROM dbo.CHAMCONGNHANSUCHINHLY cc
                        WHERE cc.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, x.Id) AND cc.DuAnId = @DuAnId AND ISNULL(cc.IsDeleted, 0) = 0) END AS NgayCongDau,
                   CASE WHEN @ChiTiet = 1 AND Loai = 'NS' THEN (SELECT CONVERT(VARCHAR(10), MIN(n.NgayTao), 23) FROM dbo.NHANSUCHINHLY n
                        WHERE n.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, x.Id) AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0) END AS NgayVaoDS,
                   CASE WHEN @ChiTiet = 1 AND Loai = 'NS' THEN (SELECT CONVERT(VARCHAR(10), t2.NgayVaoCty, 23) FROM dbo.THONGTINNHANSU t2 WHERE t2.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.Id)) END AS NgayVaoCty,
                   JSON_QUERY(CASE WHEN @ChiTiet = 1 AND Loai = 'NS' THEN ISNULL((
                        SELECT d.MaDuAn AS Ma, d.TenDuAn AS Ten, CONVERT(VARCHAR(10), a.Tu, 23) AS Tu, CONVERT(VARCHAR(10), a.Den, 23) AS Den, CAST(a.DangLam AS BIT) AS DangLam
                        FROM (SELECT u.DuAnId, MIN(u.Tu) AS Tu, MAX(u.Den) AS Den, MAX(u.DangLam) AS DangLam FROM (
                                  SELECT cc.DuAnId, CAST(cc.NgayChamCong AS DATE) AS Tu, CAST(cc.NgayChamCong AS DATE) AS Den, 0 AS DangLam
                                    FROM dbo.CHAMCONGNHANSUCHINHLY cc WHERE cc.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, x.Id) AND ISNULL(cc.IsDeleted, 0) = 0
                                  UNION ALL
                                  SELECT n.DuAnId, NULL, NULL, CASE WHEN ISNULL(n.IsDeleted, 0) = 0 THEN 1 ELSE 0 END
                                    FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, x.Id)) u
                              WHERE u.DuAnId IS NOT NULL AND u.DuAnId <> ISNULL(@DuAnId, '00000000-0000-0000-0000-000000000000') GROUP BY u.DuAnId) a
                        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                        ORDER BY a.DangLam DESC, a.Den DESC FOR JSON PATH), N'[]') END) AS DuAnKhac
               FROM x FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]');
        RETURN;
    END

    IF @iLenh = 'lh-ls'
    BEGIN
        IF @NhanSuId IS NOT NULL
            SELECT ISNULL((SELECT TOP (30) l.Cot, l.GiaTriCu AS Cu, l.GiaTriMoi AS Moi, l.GhiChu, l.NguoiSua AS Nguoi, CONVERT(VARCHAR(16), l.NgaySua, 120) AS ThoiGian, l.DaPhucHoi
                           FROM dbo.HR_NHANSU_SUANHANH_LS l WHERE l.NhanSuId = @NhanSuId AND l.Cot IN ('CCCD', 'SoDienThoai') ORDER BY l.Id DESC FOR JSON PATH), N'[]');
        ELSE
            SELECT ISNULL((SELECT TOP (30) l.Loai AS Cot, l.NoiDung AS GhiChu, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                           FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DangKyId = @DangKyId AND l.Loai = 'LIENHE' ORDER BY l.Id DESC FOR JSON PATH), N'[]');
        RETURN;
    END

    IF @iLenh = 'lh-luu'
    BEGIN
        IF @Quyen = 0 THROW 51802, N'Bạn chưa có quyền cập nhật người lao động của dự án này (cần quyền chấm hộ / cập nhật chấm công dự án hoặc Phân công dự án).', 1;
        IF @NhanSuId IS NULL AND @DangKyId IS NULL THROW 51803, N'Chưa chọn người lao động.', 1;
        DECLARE @CCCDv NVARCHAR(100) = JSON_VALUE(@iJson, '$.CCCD'), @SDTv NVARCHAR(100) = JSON_VALUE(@iJson, '$.SDT');
        DECLARE @c NVARCHAR(30) = dbo.fn_CL_NS_ChuanSo(@CCCDv, 'CCCD'), @s NVARCHAR(30) = dbo.fn_CL_NS_ChuanSo(@SDTv, 'SDT');
        IF @c IS NULL AND @s IS NULL THROW 51804, N'Nhập CCCD hoặc số điện thoại cần bổ sung.', 1;
        IF @c IS NOT NULL AND NOT ((LEN(@c) = 12 OR LEN(@c) = 9) AND @c NOT LIKE N'%[^0-9]%') THROW 51805, N'CCCD phải đủ 12 chữ số (hoặc CMND cũ 9 chữ số).', 1;
        IF @s IS NOT NULL AND NOT (LEN(@s) = 10 AND LEFT(@s, 1) = N'0' AND @s NOT LIKE N'%[^0-9]%') THROW 51806, N'Số điện thoại phải đủ 10 chữ số, bắt đầu bằng 0.', 1;
        DECLARE @Ma NVARCHAR(100) = (SELECT TOP (1) MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);

        IF @NhanSuId IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId AND ISNULL(IsDeleted, 0) = 0) THROW 51807, N'Không tìm thấy hồ sơ người lao động.', 1;
            IF @LaCeo = 0 AND @QuyenHoSo = 0 AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
                          AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE NhanSuId = @NhanSuId AND DuAnId = @DuAnId)
                THROW 51808, N'Người này không thuộc dự án đang thao tác.', 1;
            DECLARE @trung NVARCHAR(300);
            IF @c IS NOT NULL
                SELECT TOP (1) @trung = ISNULL(t.MaNhanSu, N'') + N' – ' + ISNULL(t.HoTen, N'')
                FROM dbo.THONGTINNHANSU t WHERE t.Id <> @NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND t.CCCD IS NOT NULL AND dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD') = @c;
            IF @trung IS NOT NULL BEGIN DECLARE @mt NVARCHAR(400) = N'CCCD này đã có ở hồ sơ ' + @trung + N' — kiểm tra lại (có thể trùng người).'; THROW 51809, @mt, 1; END
            DECLARE @cuC NVARCHAR(100), @cuS NVARCHAR(100);
            SELECT @cuC = CCCD, @cuS = SoDienThoai FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId;
            DECLARE @Lo UNIQUEIDENTIFIER = NEWID(), @gc NVARCHAR(500) = LEFT(N'Bổ sung tại chỗ (chấm công / phân công dự án ' + ISNULL(@Ma, N'') + N')', 500);
            BEGIN TRAN;
            IF @c IS NOT NULL AND ISNULL(@cuC, N'') <> @c
            BEGIN
                UPDATE dbo.THONGTINNHANSU SET CCCD = @c, NguoiSua = LEFT(@u, 100), NgaySua = GETDATE() WHERE Id = @NhanSuId;
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi) VALUES (@Lo, @NhanSuId, 'CCCD', @cuC, @c, @gc, LEFT(@u, 256), GETDATE(), 0);
            END
            IF @s IS NOT NULL AND ISNULL(@cuS, N'') <> @s
            BEGIN
                UPDATE dbo.THONGTINNHANSU SET SoDienThoai = @s, NguoiSua = LEFT(@u, 100), NgaySua = GETDATE() WHERE Id = @NhanSuId;
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi) VALUES (@Lo, @NhanSuId, 'SoDienThoai', @cuS, @s, @gc, LEFT(@u, 256), GETDATE(), 0);
            END
            COMMIT;
            SELECT (SELECT CAST(@NhanSuId AS VARCHAR(36)) AS Id, (SELECT CCCD FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId) AS CCCD,
                           (SELECT SoDienThoai FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId) AS SDT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            RETURN;
        END
        /* phiếu đăng ký chưa có hồ sơ */
        DECLARE @dkDa UNIQUEIDENTIFIER, @dkC NVARCHAR(30), @dkS NVARCHAR(30), @dkNs UNIQUEIDENTIFIER;
        SELECT @dkDa = DuAnId, @dkC = CCCD, @dkS = SDT, @dkNs = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DangKyId;
        IF @dkDa IS NULL THROW 51810, N'Không tìm thấy phiếu đăng ký.', 1;
        IF @LaCeo = 0 AND (@DuAnId IS NULL OR @dkDa <> @DuAnId) THROW 51808, N'Phiếu đăng ký không thuộc dự án đang thao tác.', 1;
        BEGIN TRAN;
        UPDATE dbo.CL_CHAMNHANH_DANGKY SET CCCD = ISNULL(LEFT(@c, 20), CCCD), SDT = ISNULL(LEFT(@s, 20), SDT) WHERE Id = @DangKyId;
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, DangKyId, Loai, NoiDung, Nguoi, ThoiGian)
        VALUES (@dkDa, @dkNs, @DangKyId, 'LIENHE', LEFT(N'Bổ sung liên hệ: '
               + CASE WHEN @c IS NOT NULL AND ISNULL(@dkC, N'') <> @c THEN N'CCCD ' + ISNULL(NULLIF(@dkC, N''), N'trống') + N' → ' + @c
                    + CASE WHEN @s IS NOT NULL AND ISNULL(@dkS, N'') <> @s THEN N'; ' ELSE N'' END ELSE N'' END   -- 07/12: «; » chỉ khi có cả SĐT
               + CASE WHEN @s IS NOT NULL AND ISNULL(@dkS, N'') <> @s THEN N'SĐT ' + ISNULL(NULLIF(@dkS, N''), N'trống') + N' → ' + @s ELSE N'' END, 500), LEFT(@u, 100), GETDATE());
        /* phiếu đã gắn hồ sơ: hồ sơ còn thiếu thì bổ sung luôn (có nhật ký) */
        IF @dkNs IS NOT NULL
        BEGIN
            DECLARE @L2 UNIQUEIDENTIFIER = NEWID(), @hc NVARCHAR(100), @hs NVARCHAR(100);
            SELECT @hc = CCCD, @hs = SoDienThoai FROM dbo.THONGTINNHANSU WHERE Id = @dkNs AND ISNULL(IsDeleted, 0) = 0;
            IF @c IS NOT NULL AND NULLIF(@hc, N'') IS NULL
               AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id <> @dkNs AND ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD') = @c)
            BEGIN
                UPDATE dbo.THONGTINNHANSU SET CCCD = @c, NguoiSua = LEFT(@u, 100), NgaySua = GETDATE() WHERE Id = @dkNs;
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi) VALUES (@L2, @dkNs, 'CCCD', @hc, @c, N'Bổ sung từ phiếu đăng ký dự án', LEFT(@u, 256), GETDATE(), 0);
            END
            IF @s IS NOT NULL AND NULLIF(@hs, N'') IS NULL
            BEGIN
                UPDATE dbo.THONGTINNHANSU SET SoDienThoai = @s, NguoiSua = LEFT(@u, 100), NgaySua = GETDATE() WHERE Id = @dkNs;
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi) VALUES (@L2, @dkNs, 'SoDienThoai', @hs, @s, N'Bổ sung từ phiếu đăng ký dự án', LEFT(@u, 256), GETDATE(), 0);
            END
        END
        COMMIT;
        SELECT (SELECT CAST(@DangKyId AS VARCHAR(36)) AS Id, CCCD, SDT FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DangKyId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END;
    THROW 51800, N'Lệnh không hợp lệ.', 1;
END

GO

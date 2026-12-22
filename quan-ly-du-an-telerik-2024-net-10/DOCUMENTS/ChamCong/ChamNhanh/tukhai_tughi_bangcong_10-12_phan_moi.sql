/* 10/12/2026 — chủ dự án: «nếu người lao động có tự khai báo sản lượng thì nó tự động nhập vào, người quản lý chỉ xem xét hoặc cập nhật lại,
   nhưng có lưu lịch sử để đối chiếu» + «hãy cho ghi luôn, duyệt cũng nằm trên bảng này luôn».
   Phần MỚI (bảng + 2 SP). Phần sửa 3 SP sẵn có (sp_CL_CHAMNHANH_CaNhan / _DuyetNgay / sp_CL_CHAMNHANH) sinh từ định nghĩa sống bằng
   tukhai_tughi_bangcong_10-12_sinh.py (thay chuỗi có kiểm số lần khớp) → tukhai_tughi_bangcong_10-12_<DB>.sql.
   Quy tắc:
   - Tự khai (QR) xong → ghi NGAY vào bảng công (sp_CL_CHAMNHANH_GhiCong, người sửa «tukhai:<người>»), ngày vẫn «chờ duyệt» (TrangThai 0).
   - Dòng bảng công quản lý đã nhập / đã sửa (người sửa không phải «tukhai:») → KHÔNG ghi đè; số khai vẫn ở cột «Khai (QR)» để đối chiếu.
   - Mỗi ô đổi → CL_CHAMCONG_O_LS Nguon 'TUKHAI_GHI' (cũ → mới, LyDo chứa mã ngày) — xem / phục hồi ở «Lịch sử ô».
   - Khai lại trong ngày (khi chưa duyệt) → hoàn số tự ghi lần trước (chỉ ô quản lý chưa sửa) rồi ghi số mới.
   - ✓ Duyệt trên lưới = xác nhận (khoá ngày), giữ số quản lý đã sửa trên lưới; ✗ Trả lại = hoàn số tự ghi (ô quản lý chưa sửa) về số trước khi khai.
   - Sổ đã chốt / duyệt cuối: không tự ghi (giữ chờ duyệt như cũ).
   Đã chạy: DEV 10/12/2026 14:12 (thử 4 ca + khai thật qua sp_CL_CHAMNHANH_CaNhan, dữ liệu thử đã xoá); PROD 10/12/2026 (chủ dự án «Chạy PROD»; md5 DEV = PROD 5/5: BF39AE01 / 3D8B11D6 / 1EC2C746 / 873ED7CE / BD19F181; sao lưu _bk_*_PROD_truoc_tukhai_tughi_20261210.sql cùng thư mục). 1 ngày đang chờ duyệt lúc chạy giữ luồng cũ.
   Sao lưu định nghĩa DEV trước sửa: scratchpad bk_DEV_*_20261210.sql (DEV = PROD md5 C8CAB2D7 / 73631855 / 95018D0D trước sửa). */
IF COL_LENGTH('dbo.CL_CHAMNHANH_NGAY', 'GhiBangCong') IS NULL ALTER TABLE dbo.CL_CHAMNHANH_NGAY ADD GhiBangCong DATETIME NULL;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_GhiTuKhai
    @NgayId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100), @Duyet BIT = 0
AS
BEGIN
    /* Ghi số tự khai của một ngày vào bảng công. @Duyet = 0: tự ghi lúc người lao động gửi; @Duyet = 1: gọi từ sp_CL_CHAMNHANH_DuyetNgay (người duyệt). */
    SET NOCOUNT ON;
    DECLARE @Ns UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @Ng DATE, @Tt TINYINT, @Ghi DATETIME;
    SELECT @Ns = NhanSuId, @Da = DuAnId, @Ng = Ngay, @Tt = TrangThai, @Ghi = GhiBangCong FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK) WHERE Id = @NgayId;
    IF @Ns IS NULL OR @Tt IN (1, 9) RETURN;
    IF @Duyet = 0 AND (dbo.fn_CL_BM12_DaChot(@Da, @Ng) = 1
                       OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @Da AND Thang = DATEFROMPARTS(YEAR(@Ng), MONTH(@Ng), 1) AND TrangThai = 1)) RETURN;
    DECLARE @u NVARCHAR(100) = CASE WHEN @Duyet = 1 THEN LEFT(ISNULL(@Nguoi, N'duyet'), 100) ELSE LEFT(N'tukhai:' + ISNULL(@Nguoi, N''), 100) END;
    DECLARE @Tat BIT = CASE WHEN @Duyet = 1 AND @Ghi IS NULL THEN 1 ELSE 0 END;   -- luồng cũ (duyệt bản chưa tự ghi): ghi tất cả như trước
    -- đã điểm danh «có mặt / nửa ngày» (giờ ca ghi vào việc mặc định) mà bản tự khai có giờ theo việc khác → bỏ giờ điểm danh để không cộng chồng (chép từ DuyetNgay)
    IF (EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @Da AND Ngay = @Ng AND NhanSuId = @Ns AND TrangThai IN ('CM', 'NN'))
        OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE NhanSuId = @Ns AND DuAnId = @Da AND Ngay = @Ng AND KetQua = 'OK' AND Loai = 'RA' AND HopLe = 1))
       AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId AND ISNULL(TGian, 0) > 0)
    BEGIN
        DECLARE @CvDd UNIQUEIDENTIFIER = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @Ng) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId AND ((CongViecId = @CvDd) OR (CongViecId IS NULL AND @CvDd IS NULL)))
           AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                       WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0 AND ((v.CongViecId = @CvDd) OR (v.CongViecId IS NULL AND @CvDd IS NULL))
                         AND (@Tat = 1 OR ISNULL(v.NguoiSua, N'') LIKE N'tukhai:%' OR ISNULL(v.NguoiSua, N'') LIKE N'chamnhanh%' OR ISNULL(v.NguoiSua, N'') LIKE N'ns:%'))
            EXEC dbo.sp_CL_CHAMNHANH_GhiCong @Ns, @Da, @Ng, @CvDd, 0, NULL, NULL, NULL, NULL, @u;
    END
    DECLARE @Ly NVARCHAR(300) = CASE WHEN @Duyet = 1 THEN N'Duyệt tự khai — ghi vào bảng công #' ELSE N'Tự khai tự ghi vào bảng công #' END + CAST(@NgayId AS VARCHAR(36));
    DECLARE @Nguon NVARCHAR(20) = CASE WHEN @Duyet = 1 THEN N'TUKHAI_DUYET' ELSE N'TUKHAI_GHI' END;
    DECLARE @Xid UNIQUEIDENTIFIER, @Cv UNIQUEIDENTIFIER, @Tg FLOAT, @Otg FLOAT, @Kl FLOAT, @Okl FLOAT, @Gc NVARCHAR(300), @Ogc NVARCHAR(300),
            @VId UNIQUEIDENTIFIER, @VSua NVARCHAR(256), @VNgSua DATETIME, @VCo BIT, @c1 FLOAT, @c2 FLOAT, @c3 FLOAT, @c4 FLOAT, @Ep BIT;
    DECLARE cr CURSOR LOCAL FAST_FORWARD FOR SELECT Id, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId;
    OPEN cr; FETCH NEXT FROM cr INTO @Xid, @Cv, @Tg, @Otg, @Kl, @Okl, @Gc, @Ogc;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @Tg IS NOT NULL OR @Otg IS NOT NULL OR @Kl IS NOT NULL OR @Okl IS NOT NULL
        BEGIN
            SELECT @VId = NULL, @VSua = NULL, @VNgSua = NULL, @VCo = 0, @c1 = NULL, @c2 = NULL, @c3 = NULL, @c4 = NULL;
            SELECT TOP 1 @VId = v.Id, @VSua = v.NguoiSua, @VNgSua = v.NgaySua, @c1 = v.TGian, @c2 = v.OT_TGian, @c3 = v.KLuong, @c4 = v.OT_KLuong,
                         @VCo = CASE WHEN ISNULL(v.TGian, 0) <> 0 OR ISNULL(v.OT_TGian, 0) <> 0 OR ISNULL(v.KLuong, 0) <> 0 OR ISNULL(v.OT_KLuong, 0) <> 0 THEN 1 ELSE 0 END
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
              AND ((v.CongViecId = @Cv) OR (v.CongViecId IS NULL AND @Cv IS NULL)) ORDER BY v.NgayTao;
            -- người duyệt vừa sửa số trong ngăn kéo «Chờ duyệt» (TUKHAI_LS sau lần tự ghi) → ghi theo số đã sửa
            SET @Ep = CASE WHEN @Duyet = 1 AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI_LS l WHERE l.TuKhaiId = @Xid AND (@Ghi IS NULL OR l.ThoiGian > @Ghi)) THEN 1 ELSE 0 END;
            -- ghi khi: duyệt bản chưa tự ghi (luồng cũ) / người duyệt sửa ở ngăn kéo / chưa có dòng / dòng trống / dòng do tự khai ghi (quản lý chưa sửa)
            IF @Tat = 1 OR @Ep = 1 OR @VId IS NULL OR @VCo = 0 OR ISNULL(@VSua, N'') LIKE N'tukhai:%'
            BEGIN
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @Ns, @Da, @Ng, @Cv, @Tg, @Otg, @Kl, @Okl, @Gc, @u, @Ogc;
                INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo, SauChi)
                SELECT v.Id, v.ChamCongId, t.Truong, t.Cu, t.Moi, LEFT(@u, 100), @Nguon, @Ly, 0
                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                CROSS APPLY (VALUES ('TGian', FORMAT(@c1, '0.####'), FORMAT(v.TGian, '0.####')), ('OT_TGian', FORMAT(@c2, '0.####'), FORMAT(v.OT_TGian, '0.####')),
                                    ('KLuong', FORMAT(@c3, '0.####'), FORMAT(v.KLuong, '0.####')), ('OT_KLuong', FORMAT(@c4, '0.####'), FORMAT(v.OT_KLuong, '0.####'))) t (Truong, Cu, Moi)
                WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
                  AND ((v.CongViecId = @Cv) OR (v.CongViecId IS NULL AND @Cv IS NULL)) AND v.Id = ISNULL(@VId, v.Id)
                  AND ISNULL(t.Cu, N'\0') <> ISNULL(t.Moi, N'\0');
            END
        END
        FETCH NEXT FROM cr INTO @Xid, @Cv, @Tg, @Otg, @Kl, @Okl, @Gc, @Ogc;
    END
    CLOSE cr; DEALLOCATE cr;
    -- chứng từ tự khai (KT_DINHKEM 'CNTK') → dòng chấm công cùng việc ('CCCV') (chép từ DuyetNgay, không chép trùng)
    INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
    SELECT NEWID(), 'CCCV', r.Id, k.TenFile, k.LoaiFile, k.KichThuoc, k.NoiDung, N'CNTK:' + CAST(k.Id AS VARCHAR(36)), GETDATE(), LEFT(@u, 256), 0
    FROM dbo.KT_DINHKEM k
    CROSS APPLY (SELECT TOP 1 v.Id FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                 WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
                 ORDER BY CASE WHEN CAST(v.CongViecId AS VARCHAR(36)) = k.GhiChu THEN 0 ELSE 1 END, v.NgayTao) r
    WHERE k.RefType = 'CNTK' AND k.RefId = @NgayId AND ISNULL(k.IsDeleted, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM z WHERE z.RefType = 'CCCV' AND z.GhiChu = N'CNTK:' + CAST(k.Id AS VARCHAR(36)) AND ISNULL(z.IsDeleted, 0) = 0);
    UPDATE dbo.CL_CHAMNHANH_NGAY SET GhiBangCong = GETDATE() WHERE Id = @NgayId;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_HoanTuKhai
    @NgayId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100)
AS
BEGIN
    /* Hoàn số đã TỰ GHI từ tự khai của một ngày về số trước khi khai — chỉ ô quản lý chưa sửa (người sửa còn «tukhai:»).
       Dùng khi người lao động khai lại (trước khi ghi số mới) và khi quản lý ✗ Trả lại. */
    SET NOCOUNT ON;
    DECLARE @Ns UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @Ng DATE, @Ghi DATETIME;
    SELECT @Ns = NhanSuId, @Da = DuAnId, @Ng = Ngay, @Ghi = GhiBangCong FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK) WHERE Id = @NgayId;
    IF @Ns IS NULL OR @Ghi IS NULL RETURN;
    DECLARE @Ma NVARCHAR(40) = N'%#' + CAST(@NgayId AS VARCHAR(36)), @u NVARCHAR(100) = LEFT(N'tukhai:hoan ' + ISNULL(@Nguoi, N''), 100);
    DECLARE @g TABLE (DongId UNIQUEIDENTIFIER PRIMARY KEY, CongViecId UNIQUEIDENTIFIER, t1 FLOAT, t2 FLOAT, t3 FLOAT, t4 FLOAT, c1 FLOAT, c2 FLOAT, c3 FLOAT, c4 FLOAT);
    INSERT @g (DongId, CongViecId, c1, c2, c3, c4, t1, t2, t3, t4)
    SELECT v.Id, v.CongViecId, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong,
           CASE WHEN f.TG = 1 THEN ISNULL(TRY_CONVERT(FLOAT, f.TGc), 0) ELSE v.TGian END,
           CASE WHEN f.OTG = 1 THEN ISNULL(TRY_CONVERT(FLOAT, f.OTGc), 0) ELSE v.OT_TGian END,
           CASE WHEN f.KL = 1 THEN ISNULL(TRY_CONVERT(FLOAT, f.KLc), 0) ELSE v.KLuong END,
           CASE WHEN f.OKL = 1 THEN ISNULL(TRY_CONVERT(FLOAT, f.OKLc), 0) ELSE v.OT_KLuong END
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    CROSS APPLY (SELECT
        MAX(CASE WHEN o.Truong = 'TGian' THEN 1 ELSE 0 END) AS TG, MAX(CASE WHEN o.Truong = 'TGian' AND o.Rn = 1 THEN o.Cu END) AS TGc,
        MAX(CASE WHEN o.Truong = 'OT_TGian' THEN 1 ELSE 0 END) AS OTG, MAX(CASE WHEN o.Truong = 'OT_TGian' AND o.Rn = 1 THEN o.Cu END) AS OTGc,
        MAX(CASE WHEN o.Truong = 'KLuong' THEN 1 ELSE 0 END) AS KL, MAX(CASE WHEN o.Truong = 'KLuong' AND o.Rn = 1 THEN o.Cu END) AS KLc,
        MAX(CASE WHEN o.Truong = 'OT_KLuong' THEN 1 ELSE 0 END) AS OKL, MAX(CASE WHEN o.Truong = 'OT_KLuong' AND o.Rn = 1 THEN o.Cu END) AS OKLc
        FROM (SELECT l.Truong, l.Cu, ROW_NUMBER() OVER (PARTITION BY l.Truong ORDER BY l.ThoiGian, l.Id) AS Rn
              FROM dbo.CL_CHAMCONG_O_LS l WHERE l.DongId = v.Id AND l.Nguon = N'TUKHAI_GHI' AND l.LyDo LIKE @Ma) o) f
    WHERE c.NhanSuId = @Ns AND c.DuAnId = @Da AND CAST(c.NgayChamCong AS DATE) = @Ng AND ISNULL(c.IsDeleted, 0) = 0
      AND ISNULL(v.NguoiSua, N'') LIKE N'tukhai:%' AND (f.TG = 1 OR f.OTG = 1 OR f.KL = 1 OR f.OKL = 1);
    DECLARE @d UNIQUEIDENTIFIER, @cv UNIQUEIDENTIFIER, @t1 FLOAT, @t2 FLOAT, @t3 FLOAT, @t4 FLOAT;
    DECLARE ch CURSOR LOCAL FAST_FORWARD FOR SELECT DongId, CongViecId, t1, t2, t3, t4 FROM @g;
    OPEN ch; FETCH NEXT FROM ch INTO @d, @cv, @t1, @t2, @t3, @t4;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.sp_CL_CHAMNHANH_GhiCong @Ns, @Da, @Ng, @cv, @t1, @t2, @t3, @t4, NULL, @u, NULL;
        FETCH NEXT FROM ch INTO @d, @cv, @t1, @t2, @t3, @t4;
    END
    CLOSE ch; DEALLOCATE ch;
    INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon, LyDo, SauChi)
    SELECT g.DongId, v.ChamCongId, t.Truong, t.Cu, t.Moi, LEFT(@u, 100), N'TUKHAI_HOAN', N'Hoàn số tự khai đã tự ghi #' + CAST(@NgayId AS VARCHAR(36)), 0
    FROM @g g JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = g.DongId
    CROSS APPLY (VALUES ('TGian', FORMAT(g.c1, '0.####'), FORMAT(v.TGian, '0.####')), ('OT_TGian', FORMAT(g.c2, '0.####'), FORMAT(v.OT_TGian, '0.####')),
                        ('KLuong', FORMAT(g.c3, '0.####'), FORMAT(v.KLuong, '0.####')), ('OT_KLuong', FORMAT(g.c4, '0.####'), FORMAT(v.OT_KLuong, '0.####'))) t (Truong, Cu, Moi)
    WHERE ISNULL(t.Cu, N'\0') <> ISNULL(t.Moi, N'\0');
    -- giữ GhiBangCong (không về NULL) để lần duyệt sau vẫn biết ngày đã tự ghi → không đè số quản lý đã sửa
END
GO

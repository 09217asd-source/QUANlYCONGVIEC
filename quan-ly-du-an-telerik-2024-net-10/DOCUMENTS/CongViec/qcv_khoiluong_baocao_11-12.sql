/* ============================================================================
   Khối lượng công việc + Báo cáo tiến độ / vướng mắc / hoàn thành (11/12/2026)
   Theo «Mô tả smartbee» mục 1.2 Việc của tôi · 1.3 Giao việc · 1.4 Báo cáo nhanh
   - Bảng RIÊNG gắn 1-1 với DUAN_QUANLYCONGVIEC (không ALTER bảng EF).
   - Quyền dùng sp_QCV_XL_ChiTiet_Quyen sẵn có (CoSua = người giao/quản lý, CoGhiGio = người thực hiện).
   - Không ràng buộc nhập việc: việc chưa đặt khối lượng vẫn báo cáo được (chỉ nội dung).
   - Toàn vẹn: luỹ kế khối lượng chỉ tăng (lần sau ≥ lần trước), có lịch sử từng lần.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (bản 2 11/12: lệnh «kh» giao việc theo mục kế hoạch + sửa ĐVT danh mục)  ·  PROD 11/12/2026 ✓ (md5 khớp)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_KHOILUONG; DROP TABLE dbo.DUAN_CONGVIEC_BAOCAO; DROP TABLE dbo.DUAN_CONGVIEC_KHOILUONG;
   ============================================================================ */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_KHOILUONG') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_KHOILUONG (
    CongViecId uniqueidentifier NOT NULL PRIMARY KEY,
    DmCongViecId uniqueidentifier NULL,          -- DM_CONGVIEC (định mức, đơn vị) nếu chọn từ danh mục
    DonVi nvarchar(50) NULL,
    KhoiLuongKH decimal(18,3) NULL,
    GioMoiDonVi decimal(18,4) NULL,               -- giờ công / 1 đơn vị (đơn giá công)
    KhoiLuongDaLam decimal(18,3) NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_KHOILUONG_DaLam DEFAULT 0,
    NgayTao datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_KHOILUONG_NgayTao DEFAULT GETDATE(),
    NguoiTao varchar(256) NULL, NgaySua datetime NULL, NguoiSua varchar(256) NULL);
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_BAOCAO') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_BAOCAO (
    Id uniqueidentifier NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_BAOCAO_Id DEFAULT NEWID() PRIMARY KEY,
    CongViecId uniqueidentifier NOT NULL,
    Loai varchar(10) NOT NULL,                    -- TIENDO · VUONGMAC · HOANTHANH
    KhoiLuongLuyKe decimal(18,3) NULL, TangThem decimal(18,3) NULL, SoGio decimal(9,2) NULL,
    NoiDung nvarchar(2000) NULL, DeXuat nvarchar(2000) NULL,
    HanGiaiQuyet date NULL, DuKienHoanThanh date NULL,
    Nhap bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_BAOCAO_Nhap DEFAULT 0,
    TraLoi nvarchar(2000) NULL, NguoiTraLoi varchar(256) NULL, NgayTraLoi datetime NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_BAOCAO_NgayTao DEFAULT GETDATE(),
    NguoiTao varchar(256) NULL,
    IsDeleted bit NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_BAOCAO_Del DEFAULT 0);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CONGVIEC_BAOCAO_CV')
    CREATE INDEX IX_DUAN_CONGVIEC_BAOCAO_CV ON dbo.DUAN_CONGVIEC_BAOCAO (CongViecId, NgayTao DESC) WHERE IsDeleted = 0;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_KHOILUONG
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    /* ds: @iDuLieu = mảng JSON Id công việc → khối lượng + số báo cáo vướng mắc chưa trả lời (cột danh sách) */
    IF @iLenh = 'ds'
    BEGIN
        SELECT k.CongViecId, k.DonVi, k.KhoiLuongKH, k.GioMoiDonVi, k.KhoiLuongDaLam,
               CAST(k.KhoiLuongKH * k.GioMoiDonVi AS decimal(18,2)) GioChuan,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b WHERE b.CongViecId = j.Id AND b.Loai = 'VUONGMAC' AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.NgayTraLoi IS NULL) VuongMacMo
        FROM OPENJSON(@iDuLieu) WITH (Id uniqueidentifier '$') j
        JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = j.Id;
        RETURN;
    END
    /* dm: danh mục công việc (đơn vị + định mức) để chọn khi đặt khối lượng */
    IF @iLenh = 'dm'
    BEGIN
        -- DM_CONGVIEC: DinhMuc = ĐƠN VỊ TÍNH (chữ), DonVi = định mức / ngày (số) — tên cột di sản ngược nghĩa
        SELECT CAST(Id AS varchar(36)) Id, Ma, TenGoi, DinhMuc AS DonVi, DonVi AS DinhMucNgay,
               CASE WHEN DonVi > 0 THEN CAST(8.0 / DonVi AS decimal(18,4)) END AS GioMoiDonVi
        FROM dbo.DM_CONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi;
        RETURN;
    END

    /* khanang: khả năng tiếp nhận của người trong khoảng ngày — @iDuLieu {Nguoi:[TAIKHOAN.Id…], TuNgay, DenNgay, BoQuaId}
       khả năng = số ngày T2–T6 × 8 giờ (Thứ 7 / CN nghỉ); đã giao = giờ dự kiến các việc chưa hoàn thành chia đều theo ngày, phần rơi vào khoảng;
       chỉ để cảnh báo khi giao việc, không chặn */
    IF @iLenh = 'khanang'
    BEGIN
        DECLARE @tu date = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.TuNgay') AS date), CAST(GETDATE() AS date)),
                @den date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DenNgay') AS date),
                @bo uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.BoQuaId') AS uniqueidentifier);
        IF @den IS NULL OR @den < @tu SET @den = DATEADD(DAY, 6, @tu);
        IF DATEDIFF(DAY, @tu, @den) > 92 SET @den = DATEADD(DAY, 92, @tu);
        DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) d FROM sys.all_objects) n
                                WHERE (DATEDIFF(DAY, '19000101', n.d) % 7) < 5);   -- 1900-01-01 là Thứ 2
        SELECT CAST(tk.Id AS varchar(36)) NguoiId, tk.Ten, @ngayLam * 8 KhaNang,
               CAST(ISNULL(SUM(CASE WHEN c.Id IS NULL THEN 0 ELSE c.GioCongDuKien * (DATEDIFF(DAY, CASE WHEN CAST(c.DuKienTuNgay AS date) > @tu THEN CAST(c.DuKienTuNgay AS date) ELSE @tu END,
                    CASE WHEN CAST(c.DuKienDenNgay AS date) < @den THEN CAST(c.DuKienDenNgay AS date) ELSE @den END) + 1) * 1.0
                    / (DATEDIFF(DAY, CAST(c.DuKienTuNgay AS date), CAST(c.DuKienDenNgay AS date)) + 1) END), 0) AS decimal(9,1)) DaGiao,
               COUNT(c.Id) SoViec, @tu TuNgay, @den DenNgay
        FROM OPENJSON(@iDuLieu, '$.Nguoi') WITH (Id uniqueidentifier '$') j
        JOIN dbo.TAIKHOAN tk ON tk.Id = j.Id
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.NguoiThucHienId = tk.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
             AND c.GioCongDuKien > 0 AND c.DuKienTuNgay IS NOT NULL AND c.DuKienDenNgay IS NOT NULL AND c.DuKienDenNgay >= c.DuKienTuNgay
             AND CAST(c.DuKienTuNgay AS date) <= @den AND CAST(c.DuKienDenNgay AS date) >= @tu AND (@bo IS NULL OR c.Id <> @bo)
        GROUP BY tk.Id, tk.Ten;
        RETURN;
    END
    /* kh: «Giao việc theo mục kế hoạch» (Mô tả smartbee 1.3) — @iDuLieu {DuAnId, BoQuaId}
       mục kế hoạch = dòng Dự trù công việc của dự án (DUAN_KEHOACH_CHIPHI_DUTRU, bỏ khoản CHI PHÍ);
       đã giao = Σ khối lượng giao của các việc cùng dự án + cùng công việc danh mục (bỏ việc đang sửa);
       còn được giao = kế hoạch − đã giao (âm = giao vượt; chỉ cảnh báo, không chặn) */
    IF @iLenh = 'kh'
    BEGIN
        DECLARE @khDa uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier),
                @khBo uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.BoQuaId') AS uniqueidentifier);
        SELECT CAST(d.Id AS varchar(36)) DmCongViecId, d.Ma, d.TenGoi,
               CASE WHEN c.Nhap = 'GIO' THEN N'giờ' ELSE d.DinhMuc END DonVi, c.Nhap,
               CASE WHEN c.Nhap = 'GIO' THEN CAST(1 AS decimal(18,4)) WHEN d.DonVi > 0 THEN CAST(8.0 / d.DonVi AS decimal(18,4)) END GioMoiDonVi,
               CAST(p.KL AS decimal(18,3)) KhoiLuongKH, CAST(ISNULL(g.KL, 0) AS decimal(18,3)) DaGiao,
               CAST(p.KL - ISNULL(g.KL, 0) AS decimal(18,3)) ConDuocGiao, ISNULL(g.SoViec, 0) SoViec
        FROM (SELECT CongViecId, SUM(ISNULL(KhoiLuong, 0)) KL FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @khDa GROUP BY CongViecId) p
        JOIN dbo.DM_CONGVIEC d ON d.Id = p.CongViecId
        CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) c
        OUTER APPLY (SELECT SUM(kl.KhoiLuongKH) KL, COUNT(*) SoViec
                     FROM dbo.DUAN_CONGVIEC_KHOILUONG kl JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = kl.CongViecId
                     WHERE v.DuAnId = @khDa AND ISNULL(v.IsDeleted, 0) = 0 AND kl.DmCongViecId = d.Id AND (@khBo IS NULL OR v.Id <> @khBo)) g
        WHERE @khDa IS NOT NULL AND c.Cach <> 'CHIPHI'
        ORDER BY d.Ma, d.TenGoi;
        RETURN;
    END
    /* datkhmoi: popup giao việc vừa THÊM MỚI (API thêm không trả Id) → việc mới nhất người này tạo trong 10 phút, cùng tên + dự án, chưa có khối lượng */
    IF @iLenh = 'datkhmoi'
    BEGIN
        SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
          AND c.TenCongViec = JSON_VALUE(@iDuLieu, '$.TenCongViec')
          AND (c.DuAnId = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier) OR (c.DuAnId IS NULL AND JSON_VALUE(@iDuLieu, '$.DuAnId') IS NULL))
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG k WHERE k.CongViecId = c.Id)
        ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50414, N'Không tìm thấy việc vừa tạo để gắn khối lượng — mở việc và đặt khối lượng ở «Việc của tôi».', 1;
        SET @iLenh = 'datkh';
    END;
    DECLARE @r TABLE (Id uniqueidentifier, TrangThaiId int, DuKienTuNgay datetime, DuKienDenNgay datetime, GioCongDuKien float, CoSua bit, CoChuyen bit, CoGhiGio bit, GioDaGhi float);
    INSERT @r EXEC dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName, @iCongViecId;
    IF NOT EXISTS (SELECT 1 FROM @r) THROW 50401, N'Không tìm thấy công việc hoặc bạn không có quyền xem.', 1;
    DECLARE @coSua bit = (SELECT CoSua FROM @r), @coGhi bit = (SELECT CoGhiGio FROM @r);

    /* datkh: người giao / quản lý / người thực hiện đặt khối lượng kế hoạch */
    IF @iLenh = 'datkh'
    BEGIN
        IF ISNULL(@coSua, 0) = 0 AND ISNULL(@coGhi, 0) = 0 THROW 50402, N'Bạn không được đặt khối lượng cho việc này.', 1;
        DECLARE @dm uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DmCongViecId') AS uniqueidentifier),
                @dv nvarchar(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DonVi'))), N''),
                @kh decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongKH') AS decimal(18,3)),
                @gio decimal(18,4) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.GioMoiDonVi') AS decimal(18,4));
        IF @kh IS NOT NULL AND @kh < 0 THROW 50403, N'Khối lượng kế hoạch không được âm.', 1;
        IF @gio IS NOT NULL AND @gio < 0 THROW 50404, N'Giờ công / đơn vị không được âm.', 1;
        IF @dm IS NOT NULL
            SELECT @dv = ISNULL(@dv, d.DinhMuc) FROM dbo.DM_CONGVIEC d WHERE d.Id = @dm;
        MERGE dbo.DUAN_CONGVIEC_KHOILUONG t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
        WHEN MATCHED THEN UPDATE SET DmCongViecId = @dm, DonVi = @dv, KhoiLuongKH = @kh, GioMoiDonVi = @gio, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (CongViecId, DmCongViecId, DonVi, KhoiLuongKH, GioMoiDonVi, NguoiTao) VALUES (@iCongViecId, @dm, @dv, @kh, @gio, @iUserName);
        SET @iLenh = 'ct';
    END

    /* baocao: TIENDO / VUONGMAC / HOANTHANH (người thực hiện; người giao cũng được) */
    IF @iLenh = 'baocao'
    BEGIN
        IF ISNULL(@coGhi, 0) = 0 AND ISNULL(@coSua, 0) = 0 THROW 50405, N'Chỉ người thực hiện hoặc người giao việc mới báo cáo được.', 1;
        DECLARE @loai varchar(10) = UPPER(JSON_VALUE(@iDuLieu, '$.Loai')),
                @lk decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongLuyKe') AS decimal(18,3)),
                @sg decimal(9,2) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.SoGio') AS decimal(9,2)),
                @nd nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.NoiDung'))), N''),
                @dx nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DeXuat'))), N''),
                @han date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.HanGiaiQuyet') AS date),
                @dk date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuKienHoanThanh') AS date),
                @nhap bit = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Nhap') AS bit), 0);
        IF @loai NOT IN ('TIENDO', 'VUONGMAC', 'HOANTHANH') THROW 50406, N'Loại báo cáo không hợp lệ.', 1;
        IF @loai = 'VUONGMAC' AND @nd IS NULL THROW 50407, N'Nhập nội dung khó khăn, vướng mắc.', 1;
        IF @lk IS NOT NULL AND @lk < 0 THROW 50408, N'Khối lượng không được âm.', 1;
        DECLARE @cu decimal(18,3) = ISNULL((SELECT KhoiLuongDaLam FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId), 0);
        IF @lk IS NOT NULL AND @lk < @cu AND @nhap = 0
        BEGIN
            DECLARE @tb nvarchar(300) = N'Khối lượng báo cáo là số luỹ kế, chỉ được tăng: lần trước đã báo ' + FORMAT(@cu, 'N0', 'vi-VN') + N'.';
            THROW 50409, @tb, 1;
        END
        IF @loai IN ('TIENDO', 'HOANTHANH') AND @lk IS NULL AND @nd IS NULL THROW 50410, N'Nhập khối lượng luỹ kế hoặc nội dung báo cáo.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_BAOCAO (CongViecId, Loai, KhoiLuongLuyKe, TangThem, SoGio, NoiDung, DeXuat, HanGiaiQuyet, DuKienHoanThanh, Nhap, NguoiTao)
            VALUES (@iCongViecId, @loai, @lk, CASE WHEN @lk IS NOT NULL THEN @lk - @cu END, @sg, @nd, @dx, @han, @dk, @nhap, @iUserName);
            IF @lk IS NOT NULL AND @nhap = 0
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId)
                    UPDATE dbo.DUAN_CONGVIEC_KHOILUONG SET KhoiLuongDaLam = @lk, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE CongViecId = @iCongViecId;
                ELSE
                    INSERT dbo.DUAN_CONGVIEC_KHOILUONG (CongViecId, KhoiLuongDaLam, NguoiTao) VALUES (@iCongViecId, @lk, @iUserName);
                /* tiến độ % của việc = luỹ kế / kế hoạch (khi có kế hoạch) */
                UPDATE c SET TienDo = CASE WHEN k.KhoiLuongKH > 0 THEN CAST(CASE WHEN @lk >= k.KhoiLuongKH THEN 100 ELSE ROUND(@lk * 100.0 / k.KhoiLuongKH, 1) END AS float) ELSE c.TienDo END,
                             NgaySua = GETDATE(), NguoiSua = @iUserName
                FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
            END
        COMMIT;
        SET @iLenh = 'ct';
    END

    /* traloi: người giao / quản lý trả lời một báo cáo vướng mắc */
    IF @iLenh = 'traloi'
    BEGIN
        IF ISNULL(@coSua, 0) = 0 THROW 50411, N'Chỉ người giao việc / quản lý trả lời vướng mắc.', 1;
        DECLARE @bcId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier),
                @tl nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.TraLoi'))), N'');
        IF @tl IS NULL THROW 50412, N'Nhập nội dung trả lời.', 1;
        UPDATE dbo.DUAN_CONGVIEC_BAOCAO SET TraLoi = @tl, NguoiTraLoi = @iUserName, NgayTraLoi = GETDATE()
        WHERE Id = @bcId AND CongViecId = @iCongViecId AND IsDeleted = 0;
        IF @@ROWCOUNT = 0 THROW 50413, N'Không tìm thấy báo cáo.', 1;
        SET @iLenh = 'ct';
    END

    /* xoanhap: người tạo xoá bản nháp của mình */
    IF @iLenh = 'xoanhap'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_BAOCAO SET IsDeleted = 1
        WHERE Id = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier) AND CongViecId = @iCongViecId AND Nhap = 1 AND NguoiTao = @iUserName;
        SET @iLenh = 'ct';
    END

    /* ct: chi tiết khối lượng + quyền + lịch sử báo cáo */
    IF @iLenh = 'ct'
    BEGIN
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, CAST(k.DmCongViecId AS varchar(36)) DmCongViecId, d.TenGoi TenDanhMuc,
               k.DonVi, k.KhoiLuongKH, k.GioMoiDonVi, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam,
               CAST(k.KhoiLuongKH * k.GioMoiDonVi AS decimal(18,2)) GioChuan,
               CAST(ISNULL(k.KhoiLuongDaLam, 0) * k.GioMoiDonVi AS decimal(18,2)) GioTheoKhoiLuong,
               r.GioDaGhi, r.GioCongDuKien, r.DuKienDenNgay, r.TrangThaiId, r.CoSua, r.CoGhiGio
        FROM @r r LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = r.Id LEFT JOIN dbo.DM_CONGVIEC d ON d.Id = k.DmCongViecId;
        SELECT CAST(b.Id AS varchar(36)) Id, b.Loai, b.KhoiLuongLuyKe, b.TangThem, b.SoGio, b.NoiDung, b.DeXuat, b.HanGiaiQuyet, b.DuKienHoanThanh,
               b.Nhap, b.TraLoi, b.NguoiTraLoi, b.NgayTraLoi, b.NgayTao, b.NguoiTao, ISNULL(t.HoTen, b.NguoiTao) TenNguoiTao,
               CASE WHEN b.NguoiTao = @iUserName THEN 1 ELSE 0 END CuaToi
        FROM dbo.DUAN_CONGVIEC_BAOCAO b
        OUTER APPLY (SELECT TOP 1 tk.Ten HoTen FROM dbo.TAIKHOAN tk WHERE tk.UserName = b.NguoiTao) t
        WHERE b.CongViecId = @iCongViecId AND b.IsDeleted = 0 AND (b.Nhap = 0 OR b.NguoiTao = @iUserName)
        ORDER BY b.NgayTao DESC;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END
GO

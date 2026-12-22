/* duan_khth_tiendo_15-12.sql — Cập nhật dự án › 03. Kế hoạch thực hiện: CẬP NHẬT % TIẾN ĐỘ ĐỊNH KỲ (như MS Project «Update Tasks» / Primavera progress).
   Chủ dự án 15/12 «làm tiếp tab Kế hoạch».
   - Công việc có sản lượng chấm công (khối lượng × đã làm) vẫn tự tính như cũ; công việc KHÔNG có sản lượng (phần mềm, tư vấn, thủ tục…)
     người quản lý khai % hoàn thành theo kỳ → EVM / Gantt / cảnh báo / báo cáo dùng số này. Mỗi lần khai là một dòng (giữ lịch sử, không ghi đè).
   - Bảng DUAN_KHTH_TIENDO (DuAnId, DongId = Id dòng kế hoạch, PhanTram 0–100, GhiChu, Nguoi, Ngay).
   - sp_DUAN_KHTH_PhienBan thêm lệnh TIENDO (ghi hàng loạt, bỏ qua dòng không đổi); DS trả thêm TienDo = lần khai mới nhất mỗi dòng + số trước đó.
     THAY bản trong duan_khth_moc_15-12.sql (giữ nguyên mọi lệnh cũ, chỉ thêm).
   Idempotent. Đã chạy: DEV ✓ 15/12 (md5 sp 681618CE…, thử SQL + giao diện, đã dọn) · PROD ✓ 15/12 (chủ dự án «Chạy PROD», md5 khớp DEV).
   Phục hồi: xoá lần khai sai — DELETE DUAN_KHTH_TIENDO WHERE Id = … (lần trước đó tự trở thành số mới nhất).
*/
IF OBJECT_ID('dbo.DUAN_KHTH_TIENDO') IS NULL
CREATE TABLE dbo.DUAN_KHTH_TIENDO (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DUAN_KHTH_TIENDO_Id DEFAULT NEWID() PRIMARY KEY,
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    DongId    UNIQUEIDENTIFIER NOT NULL,
    PhanTram  DECIMAL(5, 2) NOT NULL,
    GhiChu    NVARCHAR(500) NULL,
    Nguoi     NVARCHAR(100) NULL,
    Ngay      DATETIME NOT NULL CONSTRAINT DF_DUAN_KHTH_TIENDO_Ngay DEFAULT GETDATE()
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_KHTH_TIENDO_DuAn')
    CREATE INDEX IX_DUAN_KHTH_TIENDO_DuAn ON dbo.DUAN_KHTH_TIENDO (DuAnId, DongId, Ngay DESC);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_PhienBan
    @iLenh      VARCHAR(20),                -- DS · CHUP · XOA · THAMSO · PHUTHUOC · RUIRO · RUIROXOA · LICH · MOC · MOCXOA · TIENDO
    @iDuAnId    UNIQUEIDENTIFIER,
    @iId        UNIQUEIDENTIFIER = NULL,
    @iDanhSach  NVARCHAR(MAX)    = NULL,
    @iNguoi     NVARCHAR(100)    = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDuAnId IS NULL THROW 51990, N'Lưu Thông tin chung của dự án trước.', 1;

    IF @iLenh = 'CHUP'
    BEGIN
        IF ISJSON(@iDanhSach) <> 1 THROW 51991, N'Nội dung phiên bản không hợp lệ.', 1;
        DECLARE @loai VARCHAR(10) = UPPER(JSON_VALUE(@iDanhSach, '$.Loai')),
                @dong NVARCHAR(MAX) = JSON_QUERY(@iDanhSach, '$.Dong');
        IF @loai NOT IN ('DUTOAN', 'GOC', 'DIEUCHINH') THROW 51992, N'Loại phiên bản không hợp lệ.', 1;
        IF @dong IS NULL OR NOT EXISTS (SELECT 1 FROM OPENJSON(@dong)) THROW 51993, N'Kế hoạch chưa có dòng nào để chốt.', 1;
        DECLARE @coHd BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
                                                AND ISNULL(h.LaConLai, 0) = 0 AND ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) <> 0) THEN 1 ELSE 0 END;
        DECLARE @coGoc BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'GOC' AND IsDelete = 0) THEN 1 ELSE 0 END;
        IF @loai = 'GOC' AND @coGoc = 1 THROW 51994, N'Dự án đã có kế hoạch gốc — thay đổi sau đó chốt thành «bản điều chỉnh» (có lý do).', 1;
        IF @loai = 'GOC' AND @coHd = 0 THROW 51995, N'Chưa có Bảng giá hợp đồng — trước khi ký chỉ chốt được «dự toán».', 1;
        IF @loai = 'DIEUCHINH' AND @coGoc = 0 THROW 51996, N'Chưa có kế hoạch gốc — chốt kế hoạch gốc trước.', 1;
        IF @loai = 'DIEUCHINH' AND LEN(LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.GhiChu'), ''))) = 0 THROW 51997, N'Bản điều chỉnh cần ghi lý do.', 1;
        DECLARE @stt INT = 1 + ISNULL((SELECT MAX(SoThuTu) FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = @loai), 0);
        DECLARE @moi UNIQUEIDENTIFIER = NEWID();
        INSERT dbo.DUAN_KHTH_PHIENBAN (Id, DuAnId, Loai, SoThuTu, Ten, GhiChu, NoiDung, TongChiPhi, TongGiaTri, BienLN, NguoiTao)
        VALUES (@moi, @iDuAnId, @loai, @stt,
                COALESCE(NULLIF(LTRIM(JSON_VALUE(@iDanhSach, '$.Ten')), N''),
                         CASE @loai WHEN 'DUTOAN' THEN N'Dự toán ' + CAST(@stt AS NVARCHAR(10)) WHEN 'GOC' THEN N'Kế hoạch gốc' ELSE N'Điều chỉnh ' + CAST(@stt AS NVARCHAR(10)) END),
                LEFT(JSON_VALUE(@iDanhSach, '$.GhiChu'), 1000),
                (SELECT JSON_QUERY(@dong) AS Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongChiPhi') AS DECIMAL(18, 2)),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongGiaTri') AS DECIMAL(18, 2)),
                TRY_CAST(JSON_VALUE(@iDanhSach, '$.BienLN') AS DECIMAL(9, 4)),
                @iNguoi);
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'XOA'
    BEGIN
        DECLARE @lyDo NVARCHAR(500) = LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''));
        IF LEN(@lyDo) = 0 THROW 51998, N'Huỷ phiên bản cần ghi lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE Id = @iId AND DuAnId = @iDuAnId AND IsDelete = 0) THROW 51999, N'Không tìm thấy phiên bản.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE Id = @iId AND Loai = 'GOC')
           AND EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_PHIENBAN WHERE DuAnId = @iDuAnId AND Loai = 'DIEUCHINH' AND IsDelete = 0)
            THROW 51989, N'Đã có bản điều chỉnh dựa trên kế hoạch gốc — huỷ các bản điều chỉnh trước.', 1;
        UPDATE dbo.DUAN_KHTH_PHIENBAN SET IsDelete = 1, NguoiXoa = @iNguoi, NgayXoa = GETDATE(), LyDoXoa = @lyDo WHERE Id = @iId;
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'THAMSO'
    BEGIN
        DECLARE @bien DECIMAL(9, 4) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.BienLN') AS DECIMAL(9, 4));
        IF @bien IS NULL OR @bien < 0 OR @bien >= 100 THROW 51988, N'% lợi nhuận mong muốn phải từ 0 đến dưới 100.', 1;
        MERGE dbo.DUAN_KHTH_THAMSO AS t USING (SELECT @iDuAnId AS DuAnId) AS s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET BienLN = @bien, NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, BienLN, NguoiSua) VALUES (@iDuAnId, @bien, @iNguoi);
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'PHUTHUOC'
    BEGIN
        -- 15/12: thay toàn bộ quan hệ phụ thuộc (kết thúc → bắt đầu, trễ n ngày) của dự án; bản cũ lưu vào nhật ký để phục hồi
        IF ISJSON(@iDanhSach) <> 1 THROW 51987, N'Danh sách phụ thuộc không hợp lệ.', 1;
        DECLARE @pt TABLE (DongId UNIQUEIDENTIFIER NOT NULL, TruocId UNIQUEIDENTIFIER NOT NULL, TreNgay INT NOT NULL, PRIMARY KEY (DongId, TruocId));
        INSERT @pt (DongId, TruocId, TreNgay)
        SELECT DISTINCT TRY_CAST(DongId AS UNIQUEIDENTIFIER), TRY_CAST(TruocId AS UNIQUEIDENTIFIER), ISNULL(TRY_CAST(TreNgay AS INT), 0)
        FROM OPENJSON(@iDanhSach, '$.PhuThuoc') WITH (DongId NVARCHAR(50), TruocId NVARCHAR(50), TreNgay NVARCHAR(20))
        WHERE TRY_CAST(DongId AS UNIQUEIDENTIFIER) IS NOT NULL AND TRY_CAST(TruocId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @pt WHERE DongId = TruocId) THROW 51986, N'Công việc không thể phụ thuộc chính nó.', 1;
        IF EXISTS (SELECT 1 FROM @pt WHERE TreNgay < -365 OR TreNgay > 365) THROW 51985, N'Số ngày trễ phải từ −365 đến 365.', 1;
        IF (SELECT COUNT(*) FROM @pt) > 3000 THROW 51984, N'Quá nhiều quan hệ phụ thuộc (tối đa 3.000).', 1;
        DECLARE @cu NVARCHAR(MAX) = (SELECT DongId, TruocId, TreNgay FROM dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId FOR JSON PATH);
        BEGIN TRAN;
            IF @cu IS NOT NULL INSERT dbo.DUAN_KHTH_PHUTHUOC_LS (DuAnId, NoiDungTruoc, Nguoi) VALUES (@iDuAnId, @cu, @iNguoi);
            DELETE dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId;
            INSERT dbo.DUAN_KHTH_PHUTHUOC (DuAnId, DongId, TruocId, TreNgay, NguoiTao) SELECT @iDuAnId, DongId, TruocId, TreNgay, @iNguoi FROM @pt;
        COMMIT;
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'RUIRO'
    BEGIN
        -- 15/12: thêm (Id trống) hoặc sửa một mục sổ rủi ro & vấn đề; bản trước vào nhật ký
        IF ISJSON(@iDanhSach) <> 1 THROW 51983, N'Nội dung rủi ro không hợp lệ.', 1;
        DECLARE @rId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Id') AS UNIQUEIDENTIFIER),
                @rLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iDanhSach, '$.Loai'), 'RUIRO')),
                @rTd NVARCHAR(300) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.TieuDe'), N''))),
                @rKn INT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.KhaNang') AS INT),
                @rAh INT = TRY_CAST(JSON_VALUE(@iDanhSach, '$.AnhHuong') AS INT),
                @rTt VARCHAR(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iDanhSach, '$.TrangThai'), ''), 'MO')),
                @rKq NVARCHAR(1000) = NULLIF(LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.KetQua'), N'')), N'');
        IF @rLoai NOT IN ('RUIRO', 'VANDE') THROW 51982, N'Loại phải là rủi ro hoặc vấn đề.', 1;
        IF LEN(@rTd) = 0 THROW 51981, N'Nhập tên rủi ro / vấn đề.', 1;
        IF @rAh IS NULL OR @rAh NOT BETWEEN 1 AND 5 THROW 51980, N'Mức ảnh hưởng từ 1 đến 5.', 1;
        IF @rLoai = 'RUIRO' AND (@rKn IS NULL OR @rKn NOT BETWEEN 1 AND 5) THROW 51979, N'Khả năng xảy ra từ 1 đến 5.', 1;
        IF @rLoai = 'VANDE' SET @rKn = NULL;
        IF @rTt NOT IN ('MO', 'DANGXL', 'DONG') THROW 51978, N'Trạng thái không hợp lệ.', 1;
        IF @rTt = 'DONG' AND @rKq IS NULL THROW 51977, N'Đóng mục cần ghi kết quả xử lý.', 1;
        IF @rId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @rId AND DuAnId = @iDuAnId AND IsDelete = 0)
            THROW 51976, N'Không tìm thấy mục rủi ro (có thể đã bị xoá).', 1;
        IF @rId IS NULL AND (SELECT COUNT(*) FROM dbo.DUAN_KHTH_RUIRO WHERE DuAnId = @iDuAnId AND IsDelete = 0) >= 500
            THROW 51975, N'Dự án đã có 500 mục rủi ro / vấn đề — đóng hoặc xoá bớt.', 1;
        BEGIN TRAN;
        IF @rId IS NULL
        BEGIN
            SET @rId = NEWID();
            INSERT dbo.DUAN_KHTH_RUIRO (Id, DuAnId, Loai, TieuDe, MoTa, KhaNang, AnhHuong, PhuongAn, NguoiPhuTrachId, HanXuLy, TrangThai, KetQua, DongId, NguoiTao)
            VALUES (@rId, @iDuAnId, @rLoai, @rTd, LEFT(JSON_VALUE(@iDanhSach, '$.MoTa'), 2000), @rKn, @rAh,
                    LEFT(JSON_VALUE(@iDanhSach, '$.PhuongAn'), 2000), TRY_CAST(JSON_VALUE(@iDanhSach, '$.NguoiPhuTrachId') AS UNIQUEIDENTIFIER),
                    TRY_CAST(JSON_VALUE(@iDanhSach, '$.HanXuLy') AS DATE), @rTt, @rKq,
                    TRY_CAST(JSON_VALUE(@iDanhSach, '$.DongId') AS UNIQUEIDENTIFIER), @iNguoi);
            INSERT dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, DuAnId, HanhDong, NoiDungTruoc, Nguoi) VALUES (@rId, @iDuAnId, 'THEM', NULL, @iNguoi);
        END
        ELSE
        BEGIN
            INSERT dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, DuAnId, HanhDong, NoiDungTruoc, Nguoi)
            SELECT @rId, @iDuAnId, 'SUA', (SELECT * FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @rId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iNguoi;
            UPDATE dbo.DUAN_KHTH_RUIRO SET Loai = @rLoai, TieuDe = @rTd, MoTa = LEFT(JSON_VALUE(@iDanhSach, '$.MoTa'), 2000), KhaNang = @rKn, AnhHuong = @rAh,
                   PhuongAn = LEFT(JSON_VALUE(@iDanhSach, '$.PhuongAn'), 2000), NguoiPhuTrachId = TRY_CAST(JSON_VALUE(@iDanhSach, '$.NguoiPhuTrachId') AS UNIQUEIDENTIFIER),
                   HanXuLy = TRY_CAST(JSON_VALUE(@iDanhSach, '$.HanXuLy') AS DATE), TrangThai = @rTt, KetQua = @rKq,
                   DongId = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DongId') AS UNIQUEIDENTIFIER), NguoiSua = @iNguoi, NgaySua = GETDATE()
            WHERE Id = @rId;
        END
        COMMIT;
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'RUIROXOA'
    BEGIN
        DECLARE @rLyDo NVARCHAR(500) = LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''));
        IF LEN(@rLyDo) = 0 THROW 51974, N'Xoá mục cần ghi lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @iId AND DuAnId = @iDuAnId AND IsDelete = 0) THROW 51976, N'Không tìm thấy mục rủi ro (có thể đã bị xoá).', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_KHTH_RUIRO_LS (RuiRoId, DuAnId, HanhDong, NoiDungTruoc, Nguoi)
            SELECT @iId, @iDuAnId, 'XOA', (SELECT * FROM dbo.DUAN_KHTH_RUIRO WHERE Id = @iId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iNguoi;
            UPDATE dbo.DUAN_KHTH_RUIRO SET IsDelete = 1, LyDoXoa = @rLyDo, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @iId;
        COMMIT;
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'LICH'
    BEGIN
        -- 15/12: lịch làm việc của dự án — LIEN (mặc định) · T2T6 · T2T7; NghiLe = bỏ ngày lễ
        DECLARE @lich VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iDanhSach, '$.LichLamViec'), 'LIEN')),
                @le BIT = ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.NghiLe') AS BIT), 1);
        IF @lich NOT IN ('LIEN', 'T2T6', 'T2T7') THROW 51973, N'Lịch làm việc không hợp lệ.', 1;
        MERGE dbo.DUAN_KHTH_THAMSO AS t USING (SELECT @iDuAnId AS DuAnId) AS s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET LichLamViec = @lich, NghiLe = @le, NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, LichLamViec, NghiLe, NguoiSua) VALUES (@iDuAnId, @lich, @le, @iNguoi);
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'MOC'
    BEGIN
        -- 15/12: mốc quan trọng — thêm (không Id) / sửa (có Id); lưu nội dung cũ vào _LS
        IF ISJSON(@iDanhSach) <> 1 THROW 51972, N'Nội dung mốc không hợp lệ.', 1;
        DECLARE @mId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Id') AS UNIQUEIDENTIFIER),
                @mTen NVARCHAR(200) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.Ten'), N''))),
                @mNgay DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Ngay') AS DATE),
                @mLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iDanhSach, '$.Loai'), 'KHAC')),
                @mDat DATE = TRY_CAST(NULLIF(JSON_VALUE(@iDanhSach, '$.NgayDat'), '') AS DATE),
                @mDong NVARCHAR(MAX) = JSON_QUERY(@iDanhSach, '$.DongIds');
        IF LEN(@mTen) = 0 THROW 51971, N'Nhập tên mốc.', 1;
        IF @mNgay IS NULL THROW 51970, N'Nhập ngày của mốc.', 1;
        IF @mLoai NOT IN ('NGHIEMTHU', 'BANGIAO', 'THANHTOAN', 'PHEDUYET', 'KHAC') THROW 51969, N'Loại mốc không hợp lệ.', 1;
        IF @mDat IS NOT NULL AND @mDat > CAST(GETDATE() AS DATE) THROW 51968, N'Ngày đạt thực tế không được sau hôm nay.', 1;
        IF @mDong IS NOT NULL AND (SELECT COUNT(*) FROM OPENJSON(@mDong)) > 500 THROW 51967, N'Một mốc gắn tối đa 500 công việc.', 1;
        IF @mId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_MOC WHERE Id = @mId AND DuAnId = @iDuAnId AND IsDelete = 0)
            THROW 51966, N'Không tìm thấy mốc (có thể đã bị xoá).', 1;
        IF @mId IS NULL AND (SELECT COUNT(*) FROM dbo.DUAN_KHTH_MOC WHERE DuAnId = @iDuAnId AND IsDelete = 0) >= 200
            THROW 51965, N'Dự án đã có 200 mốc — xoá bớt mốc không dùng.', 1;
        BEGIN TRAN;
        IF @mId IS NULL
        BEGIN
            SET @mId = NEWID();
            INSERT dbo.DUAN_KHTH_MOC (Id, DuAnId, Ten, Ngay, Loai, DongIds, NgayDat, GhiChu, NguoiTao)
            VALUES (@mId, @iDuAnId, @mTen, @mNgay, @mLoai, @mDong, @mDat, LEFT(JSON_VALUE(@iDanhSach, '$.GhiChu'), 1000), @iNguoi);
            INSERT dbo.DUAN_KHTH_MOC_LS (MocId, DuAnId, HanhDong, NoiDungTruoc, Nguoi) VALUES (@mId, @iDuAnId, 'THEM', NULL, @iNguoi);
        END
        ELSE
        BEGIN
            INSERT dbo.DUAN_KHTH_MOC_LS (MocId, DuAnId, HanhDong, NoiDungTruoc, Nguoi)
            SELECT @mId, @iDuAnId, 'SUA', (SELECT * FROM dbo.DUAN_KHTH_MOC WHERE Id = @mId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iNguoi;
            UPDATE dbo.DUAN_KHTH_MOC SET Ten = @mTen, Ngay = @mNgay, Loai = @mLoai, DongIds = @mDong, NgayDat = @mDat,
                   GhiChu = LEFT(JSON_VALUE(@iDanhSach, '$.GhiChu'), 1000), NguoiSua = @iNguoi, NgaySua = GETDATE()
            WHERE Id = @mId;
        END
        COMMIT;
        SET @iLenh = 'DS';
    END
    ELSE IF @iLenh = 'MOCXOA'
    BEGIN
        DECLARE @mLyDo NVARCHAR(500) = LTRIM(ISNULL(JSON_VALUE(@iDanhSach, '$.LyDo'), N''));
        IF LEN(@mLyDo) = 0 THROW 51964, N'Xoá mốc cần ghi lý do.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHTH_MOC WHERE Id = @iId AND DuAnId = @iDuAnId AND IsDelete = 0) THROW 51966, N'Không tìm thấy mốc (có thể đã bị xoá).', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_KHTH_MOC_LS (MocId, DuAnId, HanhDong, NoiDungTruoc, Nguoi)
            SELECT @iId, @iDuAnId, 'XOA', (SELECT * FROM dbo.DUAN_KHTH_MOC WHERE Id = @iId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iNguoi;
            UPDATE dbo.DUAN_KHTH_MOC SET IsDelete = 1, LyDoXoa = @mLyDo, NguoiSua = @iNguoi, NgaySua = GETDATE() WHERE Id = @iId;
        COMMIT;
        SET @iLenh = 'DS';
    END

    ELSE IF @iLenh = 'TIENDO'
    BEGIN
        -- 15/12: khai % tiến độ hàng loạt {"DanhSach":[{"DongId","PhanTram","GhiChu"}]} — chỉ ghi dòng có số khác lần khai mới nhất
        IF ISJSON(@iDanhSach) <> 1 THROW 51963, N'Danh sách tiến độ không hợp lệ.', 1;
        DECLARE @td TABLE (DongId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, PhanTram DECIMAL(9, 2) NULL, GhiChu NVARCHAR(500) NULL);
        INSERT @td (DongId, PhanTram, GhiChu)
        SELECT TRY_CAST(j.DongId AS UNIQUEIDENTIFIER), MAX(TRY_CAST(j.PhanTram AS DECIMAL(9, 2))), MAX(LEFT(j.GhiChu, 500))
        FROM OPENJSON(@iDanhSach, '$.DanhSach') WITH (DongId NVARCHAR(50), PhanTram NVARCHAR(30), GhiChu NVARCHAR(MAX)) j
        WHERE TRY_CAST(j.DongId AS UNIQUEIDENTIFIER) IS NOT NULL
        GROUP BY TRY_CAST(j.DongId AS UNIQUEIDENTIFIER);
        IF NOT EXISTS (SELECT 1 FROM @td) THROW 51962, N'Chưa có công việc nào để cập nhật tiến độ.', 1;
        IF (SELECT COUNT(*) FROM @td) > 1000 THROW 51961, N'Một lần cập nhật tối đa 1.000 công việc.', 1;
        IF EXISTS (SELECT 1 FROM @td WHERE PhanTram IS NULL OR PhanTram < 0 OR PhanTram > 100) THROW 51960, N'% tiến độ phải từ 0 đến 100.', 1;
        INSERT dbo.DUAN_KHTH_TIENDO (DuAnId, DongId, PhanTram, GhiChu, Nguoi)
        SELECT @iDuAnId, t.DongId, t.PhanTram, NULLIF(LTRIM(t.GhiChu), N''), @iNguoi
        FROM @td t
        OUTER APPLY (SELECT TOP 1 x.PhanTram FROM dbo.DUAN_KHTH_TIENDO x WHERE x.DuAnId = @iDuAnId AND x.DongId = t.DongId ORDER BY x.Ngay DESC) c
        WHERE c.PhanTram IS NULL OR c.PhanTram <> t.PhanTram OR NULLIF(LTRIM(t.GhiChu), N'') IS NOT NULL;
        SET @iLenh = 'DS';
    END

    IF @iLenh = 'DS'
    BEGIN
        DECLARE @macDinh DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(GiaTri AS DECIMAL(9, 4)) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_DUTOAN_BIENLN'), 20);
        SELECT
            CoHopDong = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_HOPDONG_HANGMUC h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0
                                                 AND ISNULL(h.LaConLai, 0) = 0 AND ISNULL(h.SoLuong, 0) * ISNULL(h.DonGia, 0) <> 0) THEN 1 ELSE 0 END AS BIT),
            BienLN = ISNULL((SELECT BienLN FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId), @macDinh),
            BienMacDinh = @macDinh,
            LichLamViec = ISNULL((SELECT LichLamViec FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId), 'LIEN'),
            NghiLe = CAST(ISNULL((SELECT NghiLe FROM dbo.DUAN_KHTH_THAMSO WHERE DuAnId = @iDuAnId), 1) AS BIT),
            NgayLe = JSON_QUERY(ISNULL((
                SELECT Ngay = CONVERT(VARCHAR(10), x.Ngay, 23), x.Ten FROM (
                    SELECT l.Ngay, Ten = l.TenNgay FROM dbo.HR_DM_NGAYNGHI_LE l
                    WHERE ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1 AND l.Ngay >= DATEFROMPARTS(YEAR(GETDATE()) - 1, 1, 1)
                    UNION
                    SELECT n.Ngay, Ten = ISNULL(NULLIF(n.LyDo, N''), N'Ngày nghỉ của dự án') FROM dbo.CL_DUAN_NGAYNGHI n
                    WHERE n.DuAnId = @iDuAnId AND ISNULL(n.IsDeleted, 0) = 0) x
                ORDER BY x.Ngay FOR JSON PATH), '[]')),
            PhienBan = JSON_QUERY(ISNULL((
                SELECT p.Id, p.Loai, p.SoThuTu, p.Ten, p.GhiChu, p.TongChiPhi, p.TongGiaTri, p.BienLN, p.NguoiTao,
                       NgayTao = CONVERT(VARCHAR(19), p.NgayTao, 126), Dong = JSON_QUERY(p.NoiDung, '$.Dong')
                FROM dbo.DUAN_KHTH_PHIENBAN p
                WHERE p.DuAnId = @iDuAnId AND p.IsDelete = 0
                ORDER BY p.NgayTao
                FOR JSON PATH), '[]')),
            PhuThuoc = JSON_QUERY(ISNULL((
                SELECT DongId, TruocId, TreNgay FROM dbo.DUAN_KHTH_PHUTHUOC WHERE DuAnId = @iDuAnId FOR JSON PATH), '[]')),
            RuiRo = JSON_QUERY(ISNULL((
                SELECT r.Id, r.Loai, r.TieuDe, r.MoTa, r.KhaNang, r.AnhHuong, r.PhuongAn, r.NguoiPhuTrachId,
                       NguoiPhuTrach = COALESCE(NULLIF(t.Ten, N''), t.UserName), HanXuLy = CONVERT(VARCHAR(10), r.HanXuLy, 23),
                       r.TrangThai, r.KetQua, r.DongId, r.NguoiTao, NgayTao = CONVERT(VARCHAR(19), r.NgayTao, 126),
                       r.NguoiSua, NgaySua = CONVERT(VARCHAR(19), r.NgaySua, 126)
                FROM dbo.DUAN_KHTH_RUIRO r LEFT JOIN dbo.TAIKHOAN t ON t.Id = r.NguoiPhuTrachId
                WHERE r.DuAnId = @iDuAnId AND r.IsDelete = 0
                ORDER BY CASE r.TrangThai WHEN 'DONG' THEN 1 ELSE 0 END, ISNULL(r.KhaNang, 5) * r.AnhHuong DESC, r.NgayTao
                FOR JSON PATH), '[]')),
            Moc = JSON_QUERY(ISNULL((
                SELECT m.Id, m.Ten, Ngay = CONVERT(VARCHAR(10), m.Ngay, 23), m.Loai, DongIds = JSON_QUERY(ISNULL(m.DongIds, '[]')),
                       NgayDat = CONVERT(VARCHAR(10), m.NgayDat, 23), m.GhiChu, m.NguoiTao, NgayTao = CONVERT(VARCHAR(19), m.NgayTao, 126),
                       m.NguoiSua, NgaySua = CONVERT(VARCHAR(19), m.NgaySua, 126)
                FROM dbo.DUAN_KHTH_MOC m WHERE m.DuAnId = @iDuAnId AND m.IsDelete = 0
                ORDER BY m.Ngay, m.NgayTao FOR JSON PATH), '[]')),
            TienDo = JSON_QUERY(ISNULL((
                SELECT DongId = CAST(x.DongId AS VARCHAR(36)), x.PhanTram, x.GhiChu, x.Nguoi, Ngay = CONVERT(VARCHAR(19), x.Ngay, 126),
                       Truoc = x.Truoc, NgayTruoc = CONVERT(VARCHAR(19), x.NgayTruoc, 126), SoLan = x.SoLan
                FROM (SELECT d.DongId, d.PhanTram, d.GhiChu, d.Nguoi, d.Ngay,
                             Truoc = LEAD(d.PhanTram) OVER (PARTITION BY d.DongId ORDER BY d.Ngay DESC),
                             NgayTruoc = LEAD(d.Ngay) OVER (PARTITION BY d.DongId ORDER BY d.Ngay DESC),
                             SoLan = COUNT(*) OVER (PARTITION BY d.DongId),
                             rn = ROW_NUMBER() OVER (PARTITION BY d.DongId ORDER BY d.Ngay DESC)
                      FROM dbo.DUAN_KHTH_TIENDO d WHERE d.DuAnId = @iDuAnId) x
                WHERE x.rn = 1 FOR JSON PATH), '[]'))
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER;
    END
END
GO

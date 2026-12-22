/* =====================================================================================================================
   15/12/2026 — BẢNG VINH DANH có thả cảm xúc + chúc mừng (cấp 3 hiệu ứng cộng điểm, phương án A — chủ dự án «Làm phương án A»)
   Đề xuất: DOCUMENTS/NhanSu/DeXuat_BangVinhDanh_CamXuc_14-12.md. Mặc định cho 4 câu hỏi (chủ dự án chưa trả lời, chỉnh được sau):
     1) chấm tay CỘNG điểm mặc định CÔNG KHAI (người chấm bỏ tick «Đăng lên bảng vinh danh» để giữ riêng) — tham số @iCongKhai = 1
     2) tự có bài «Xuất sắc tháng» (xếp loại cao nhất theo thang điểm) cho THÁNG TRƯỚC — danh sách tính sống từ HR_DIEMTHANG khi đọc
     3) bài hiện số điểm cộng
     4) cho chúc mừng một dòng (≤ 200 ký tự, tối đa 30 lời / người / ngày)
   - HR_VINHDANH (bài) · HR_VINHDANH_CAMXUC (1 cảm xúc / người / bài, 8 biểu tượng như chat) · HR_VINHDANH_CHUCMUNG (xoá mềm)
   - dbo.sp_HR_VinhDanh: ds · camxuc · chucmung · chucmung-ds · chucmung-xoa · an · hien · dang (nội bộ, từ sp_DIEMTHANG_ChamTay)
   - Ai thấy bài: theo RLS đa đơn vị sẵn có của TAIKHOAN / HR_DIEMTHANG (người được vinh danh phải thấy được); bài chấm tay bị xoá → bài tự ẩn
   - Ẩn / hiện bài, xoá lời chúc của người khác: người chấm · chính người được vinh danh (bài của mình) · ceo · admin (toàn quyền) ·
     quyền DUYỆT «Điểm đánh giá & KPI» · chức năng SYS_MENU mới «Vinh danh · Quản lý» (hr_vinhdanh_quanlycontroller, admin bật / tắt — không cấp sẵn ai)
   - Người được vinh danh nhận chuông gộp LoaiNhac VINHDANH «A và n người khác đã chúc mừng bạn» (một dòng / bài / ngày, cập nhật khi chưa đọc)
   - sp_DIEMTHANG_ChamTay: thêm @iCongKhai bit = 1 (cuối, có mặc định → BE cũ vẫn chạy) + gọi «dang»; phần chấm điểm + chuông GHINHAN giữ nguyên
   Idempotent. ĐÃ CHẠY: DEV ✓ 15/12/2026 (md5 sp_HR_VinhDanh 79C1FEB9…, fn_HR_VinhDanh_QuanLy 6DC5F831…, sp_DIEMTHANG_ChamTay F97EBE5F…; thử chấm → bài → cảm xúc → chúc mừng → chuông gộp → xoá lời chúc → ẩn, đã dọn) · PROD ✓ 15/12/2026 (chủ dự án «Chạy PROD + Có gì mới»; md5 DEV = PROD 3/3; trước đó PROD ChamTay = 080431E3…; lần đọc đầu tạo bài «Xuất sắc tháng 11/2026» 16 người)
   BẢN 2 (15/12): + @iNhanSuId (bài của một hồ sơ — tab «Vinh danh» hồ sơ nhân sự), @iCuaToi gồm cả bài Xuất sắc tháng có tên, lệnh «huyhieu» (huy hiệu 🏅 ở Điểm danh hôm nay). DEV ✓ · PROD ✓ 15/12 (md5 sp_HR_VinhDanh EE7A05B5… khớp; huyhieu PROD 16 người)
   Phục hồi: cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HR_VINHDANH') IS NULL
CREATE TABLE dbo.HR_VINHDANH (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_VINHDANH PRIMARY KEY,
    Loai varchar(10) NOT NULL,                 -- CHAMTAY | THANG
    Khoa varchar(80) NOT NULL,                 -- chamtay:<Id dòng chấm> | thang:yyyy-mm
    TaiKhoanId uniqueidentifier NULL,          -- người được vinh danh (NULL với bài tháng)
    Nam int NOT NULL, Thang int NOT NULL,
    TieuDe nvarchar(300) NOT NULL,
    NoiDung nvarchar(1000) NULL,
    Diem decimal(9,2) NULL,
    NguoiTao varchar(256) NULL, NgayTao datetime NOT NULL CONSTRAINT DF_HR_VINHDANH_NgayTao DEFAULT GETDATE(),
    An bit NOT NULL CONSTRAINT DF_HR_VINHDANH_An DEFAULT 0, NguoiAn varchar(256) NULL, NgayAn datetime NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HR_VINHDANH_Khoa')
    CREATE UNIQUE INDEX UX_HR_VINHDANH_Khoa ON dbo.HR_VINHDANH (Khoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_VINHDANH_NgayTao')
    CREATE INDEX IX_HR_VINHDANH_NgayTao ON dbo.HR_VINHDANH (NgayTao DESC) INCLUDE (An, TaiKhoanId, Loai);
IF OBJECT_ID('dbo.HR_VINHDANH_CAMXUC') IS NULL
CREATE TABLE dbo.HR_VINHDANH_CAMXUC (
    BaiId uniqueidentifier NOT NULL, TaiKhoanId uniqueidentifier NOT NULL, Ky nvarchar(8) NOT NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_HR_VINHDANH_CAMXUC_NgayTao DEFAULT GETDATE(),
    CONSTRAINT PK_HR_VINHDANH_CAMXUC PRIMARY KEY (BaiId, TaiKhoanId));
IF OBJECT_ID('dbo.HR_VINHDANH_CHUCMUNG') IS NULL
CREATE TABLE dbo.HR_VINHDANH_CHUCMUNG (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_HR_VINHDANH_CHUCMUNG PRIMARY KEY,
    BaiId uniqueidentifier NOT NULL, TaiKhoanId uniqueidentifier NOT NULL, Chu nvarchar(200) NOT NULL,
    NgayTao datetime NOT NULL CONSTRAINT DF_HR_VINHDANH_CHUCMUNG_NgayTao DEFAULT GETDATE(),
    IsDeleted bit NOT NULL CONSTRAINT DF_HR_VINHDANH_CHUCMUNG_Xoa DEFAULT 0, NguoiXoa varchar(256) NULL, NgayXoa datetime NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_VINHDANH_CHUCMUNG_Bai')
    CREATE INDEX IX_HR_VINHDANH_CHUCMUNG_Bai ON dbo.HR_VINHDANH_CHUCMUNG (BaiId, NgayTao) INCLUDE (TaiKhoanId, IsDeleted);
GO
-- Chức năng SYS_MENU «Vinh danh · Quản lý» (không hiện ở menu, không cấp sẵn; admin bật ở Phân quyền vai trò / nhóm / từng người)
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'hr_vinhdanh_quanlycontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES ('hr_vinhdanh_quanlycontroller', 'thongtinnhansu', 'vinhdanhquanly', N'Vinh danh · Quản lý (ẩn bài, xoá lời chúc)',
            ISNULL((SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller'), 'F25E1108-74FD-49D6-A990-021A638B4F01'),
            99, 1, 0, 0, 0, 0, 0, 1, 0);
GO

/* Quyền quản lý bảng vinh danh (ẩn mọi bài, xoá mọi lời chúc) */
CREATE OR ALTER FUNCTION dbo.fn_HR_VinhDanh_QuanLy (@u varchar(256))
RETURNS bit
AS
BEGIN
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 RETURN 1;
    IF dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller') & 16 = 16 RETURN 1;
    IF dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'hr_vinhdanh_quanlycontroller') & 1 = 1 RETURN 1;
    RETURN 0;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_VinhDanh
    @iNguoi varchar(256), @iLenh varchar(20), @iId uniqueidentifier = NULL, @iChu nvarchar(400) = NULL,
    @iTrang int = 1, @iSoDong int = 15, @iCuaToi bit = 0,
    @iNhanSuId uniqueidentifier = NULL   -- 15/12 bản 2: bài của một người (hồ sơ nhân sự); @iCuaToi = 1 → của tôi (gồm cả bài Xuất sắc tháng có tên)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier, @tenMe nvarchar(300);
    SELECT @me = Id, @tenMe = LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52301, N'Không xác định được tài khoản.', 1;
    DECLARE @ql bit = dbo.fn_HR_VinhDanh_QuanLy(@iNguoi);
    SET @iLenh = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @loc uniqueidentifier = CASE WHEN @iCuaToi = 1 THEN @me END;
    IF @iNhanSuId IS NOT NULL
    BEGIN
        SELECT TOP 1 @loc = a.Id FROM dbo.TAIKHOAN a WHERE a.NhanSuId = @iNhanSuId AND ISNULL(a.IsDeleted, 0) = 0 ORDER BY ISNULL(a.IsActived, 0) DESC;
        IF @loc IS NULL SELECT TOP 1 @loc = a.Id FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU n ON n.Id = @iNhanSuId AND n.MaNhanSu IN (a.MaNV, a.UserName) WHERE ISNULL(a.IsDeleted, 0) = 0;
        IF @loc IS NULL SET @loc = '00000000-0000-0000-0000-000000000001';   -- không có tài khoản → không có bài
    END

    /* ---------- dang: bài từ một dòng chấm tay cộng điểm (gọi từ sp_DIEMTHANG_ChamTay; @iChu = tên tiêu chí) ---------- */
    IF @iLenh = 'dang'
    BEGIN
        INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, Diem, NguoiTao, NgayTao)
        SELECT NEWID(), 'CHAMTAY', CONCAT('chamtay:', CAST(c.Id AS varchar(36))), c.TaiKhoanId, c.Nam, c.Thang,
               LEFT(ISNULL(NULLIF(LTRIM(@iChu), N''), c.TieuChi), 300), NULLIF(LTRIM(c.GhiChu), N''), c.Diem, c.NguoiCham, GETDATE()
        FROM dbo.HR_DIEMTHANG_CHAMTAY c
        WHERE c.Id = @iId AND ISNULL(c.IsDeleted, 0) = 0 AND c.Diem > 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))));
        RETURN;
    END

    /* Bài đang thấy được (dùng cho mọi lệnh đọc / ghi theo bài) */
    DECLARE @bai TABLE (Id uniqueidentifier PRIMARY KEY, Loai varchar(10), TaiKhoanId uniqueidentifier, NguoiTao varchar(256), An bit);
    IF @iId IS NOT NULL
        INSERT @bai SELECT v.Id, v.Loai, v.TaiKhoanId, v.NguoiTao, v.An FROM dbo.HR_VINHDANH v
        WHERE v.Id = @iId
          AND (v.TaiKhoanId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TaiKhoanId))
          AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0));

    /* ---------- camxuc: bấm lại cùng biểu tượng = bỏ ---------- */
    IF @iLenh = 'camxuc'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai WHERE An = 0) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        IF @iChu IS NULL OR @iChu COLLATE Latin1_General_BIN2 NOT IN (N'👍', N'❤️', N'😂', N'🎉', N'😮', N'😢', N'🙏', N'✅') THROW 52303, N'Biểu cảm không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId = @me AND Ky COLLATE Latin1_General_BIN2 = @iChu COLLATE Latin1_General_BIN2)
            DELETE dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId = @me;
        ELSE
        BEGIN
            DELETE dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId = @me;
            INSERT dbo.HR_VINHDANH_CAMXUC (BaiId, TaiKhoanId, Ky) VALUES (@iId, @me, @iChu);
            SET @iLenh = 'bao';
        END
        IF @iLenh <> 'bao' BEGIN SET @iLenh = 'mot'; GOTO DOC; END
    END

    /* ---------- chucmung ---------- */
    IF @iLenh = 'chucmung'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai WHERE An = 0) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        SET @iChu = LTRIM(RTRIM(REPLACE(REPLACE(@iChu, CHAR(13), N' '), CHAR(10), N' ')));
        IF ISNULL(@iChu, N'') = N'' THROW 52304, N'Nhập lời chúc mừng.', 1;
        IF LEN(@iChu) > 200 THROW 52305, N'Lời chúc tối đa 200 ký tự.', 1;
        IF (SELECT COUNT(*) FROM dbo.HR_VINHDANH_CHUCMUNG WHERE TaiKhoanId = @me AND NgayTao >= CAST(GETDATE() AS date)) >= 30
            THROW 52306, N'Bạn đã gửi đủ 30 lời chúc hôm nay.', 1;
        INSERT dbo.HR_VINHDANH_CHUCMUNG (Id, BaiId, TaiKhoanId, Chu) VALUES (NEWID(), @iId, @me, @iChu);
        SET @iLenh = 'bao';
    END

    /* chuông gộp cho người được vinh danh (không tự báo cho mình) — lỗi gửi chuông không chặn thao tác */
    IF @iLenh = 'bao'
    BEGIN
        BEGIN TRY
            DECLARE @nhan uniqueidentifier = (SELECT TaiKhoanId FROM @bai);
            IF @nhan IS NOT NULL AND @nhan <> @me
            BEGIN
                DECLARE @k varchar(80) = CONCAT('vinhdanh:', CAST(@iId AS varchar(36)), ':', CONVERT(char(8), GETDATE(), 112));
                DECLARE @so int = (SELECT COUNT(*) FROM (SELECT TaiKhoanId FROM dbo.HR_VINHDANH_CAMXUC WHERE BaiId = @iId AND TaiKhoanId <> @nhan
                                                         UNION SELECT TaiKhoanId FROM dbo.HR_VINHDANH_CHUCMUNG WHERE BaiId = @iId AND IsDeleted = 0 AND TaiKhoanId <> @nhan) x);
                DECLARE @td nvarchar(500) = LEFT(CONCAT(@tenMe, CASE WHEN @so > 1 THEN CONCAT(N' và ', @so - 1, N' người khác') ELSE N'' END,
                                                        N' đã chúc mừng bài vinh danh của bạn'), 500);
                DECLARE @tb uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DUAN_THONGBAO_NHACVIEC
                                                WHERE UserId = @nhan AND LoaiNhac = N'VINHDANH' AND DaDoc = 0 AND NoiDung LIKE CONCAT(N'%"Khoa":"', @k, N'"%'));   -- LIKE: NoiDung bảng chung có dòng không phải JSON
                IF @tb IS NOT NULL
                    UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET TieuDe = @td, NguoiTao = @iNguoi, NgayNhac = GETDATE(), DaAn = 0,
                           NoiDung = JSON_MODIFY(NoiDung, '$.Nd', ISNULL(LEFT(@iChu, 200), N'')) WHERE Id = @tb;
                ELSE
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @nhan, N'VINHDANH', @td,
                            (SELECT Nd = ISNULL(LEFT(@iChu, 200), N''), Kieu = 'MOTLAN', Khoa = @k, Gui = CONVERT(varchar(19), GETDATE(), 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                            CONCAT(N'/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(@iId AS varchar(36))), N'info', 0, 0, GETDATE(), @iNguoi, GETDATE());
            END
        END TRY
        BEGIN CATCH
            SET @iChu = NULL;   -- lỗi gửi chuông không chặn thao tác
        END CATCH
        SET @iLenh = 'mot'; GOTO DOC;
    END

    /* ---------- chucmung-xoa: lời của mình hoặc người quản lý / người được vinh danh ---------- */
    IF @iLenh = 'chucmung-xoa'
    BEGIN
        DECLARE @baiCm uniqueidentifier, @cmCua uniqueidentifier;
        SELECT @baiCm = BaiId, @cmCua = TaiKhoanId FROM dbo.HR_VINHDANH_CHUCMUNG WHERE Id = @iId AND IsDeleted = 0;
        IF @baiCm IS NULL THROW 52307, N'Không tìm thấy lời chúc.', 1;
        IF NOT (@cmCua = @me OR @ql = 1 OR EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE Id = @baiCm AND TaiKhoanId = @me))
            THROW 52308, N'Bạn không xoá được lời chúc này.', 1;
        UPDATE dbo.HR_VINHDANH_CHUCMUNG SET IsDeleted = 1, NguoiXoa = @iNguoi, NgayXoa = GETDATE() WHERE Id = @iId;
        SET @iId = @baiCm; DELETE @bai;
        INSERT @bai SELECT v.Id, v.Loai, v.TaiKhoanId, v.NguoiTao, v.An FROM dbo.HR_VINHDANH v WHERE v.Id = @iId;
        SET @iLenh = 'mot'; GOTO DOC;
    END

    /* ---------- an / hien ---------- */
    IF @iLenh IN ('an', 'hien')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        IF NOT (@ql = 1 OR EXISTS (SELECT 1 FROM @bai WHERE TaiKhoanId = @me OR NguoiTao = @iNguoi))
            THROW 52309, N'Bạn không ẩn / hiện được bài này.', 1;
        UPDATE dbo.HR_VINHDANH SET An = CASE WHEN @iLenh = 'an' THEN 1 ELSE 0 END, NguoiAn = @iNguoi, NgayAn = GETDATE() WHERE Id = @iId;
        SET @iLenh = 'mot'; GOTO DOC;
    END

    /* ---------- chucmung-ds: mọi lời chúc của một bài ---------- */
    IF @iLenh = 'chucmung-ds'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM @bai) THROW 52302, N'Không tìm thấy bài vinh danh.', 1;
        SELECT m.Id, m.TaiKhoanId, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, NULLIF(a.AnhDaiDien, N'') Anh, m.Chu, m.NgayTao,
               CAST(CASE WHEN m.TaiKhoanId = @me OR @ql = 1 OR b.TaiKhoanId = @me THEN 1 ELSE 0 END AS bit) DuocXoa
        FROM dbo.HR_VINHDANH_CHUCMUNG m JOIN @bai b ON b.Id = m.BaiId JOIN dbo.TAIKHOAN a ON a.Id = m.TaiKhoanId
        WHERE m.IsDeleted = 0 ORDER BY m.NgayTao;
        RETURN;
    END

    /* ---------- huyhieu (15/12 bản 2): người được vinh danh 30 ngày qua → huy hiệu 🏅 cạnh tên (Điểm danh hôm nay…) ---------- */
    IF @iLenh = 'huyhieu'
    BEGIN
        DECLARE @tu30 datetime = DATEADD(day, -30, GETDATE());
        ;WITH b AS (
            SELECT v.Id, v.TaiKhoanId, v.TieuDe, v.NgayTao FROM dbo.HR_VINHDANH v
            WHERE v.An = 0 AND v.Loai <> 'THANG' AND v.NgayTao >= @tu30 AND v.TaiKhoanId IS NOT NULL
              AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0))
            UNION ALL
            SELECT v.Id, d.TaiKhoanId, v.TieuDe, v.NgayTao FROM dbo.HR_VINHDANH v
            CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
                         FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(v.Nam, v.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
            JOIN dbo.HR_DIEMTHANG d ON d.Nam = v.Nam AND d.Thang = v.Thang AND d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0
            WHERE v.Loai = 'THANG' AND v.An = 0 AND v.NgayTao >= @tu30
        ), x AS (SELECT b.*, ROW_NUMBER() OVER (PARTITION BY b.TaiKhoanId ORDER BY b.NgayTao DESC) r, COUNT(*) OVER (PARTITION BY b.TaiKhoanId) So FROM b)
        SELECT x.TaiKhoanId, a.NhanSuId, x.Id BaiId, x.TieuDe, x.So
        FROM x JOIN dbo.TAIKHOAN a ON a.Id = x.TaiKhoanId WHERE x.r = 1;
        RETURN;
    END

    IF @iLenh NOT IN ('ds', 'mot') THROW 52310, N'Lệnh không hợp lệ.', 1;

    /* ---------- ds: tự tạo bài «Xuất sắc tháng» của THÁNG TRƯỚC (một lần, danh sách tính sống khi đọc) ---------- */
    IF @iLenh = 'ds'
    BEGIN
        DECLARE @dt date = DATEADD(month, -1, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1));
        DECLARE @kT varchar(80) = CONCAT('thang:', FORMAT(@dt, 'yyyy-MM'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE Khoa = @kT)
        BEGIN
        BEGIN TRY
            INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
            VALUES (NEWID(), 'THANG', @kT, NULL, YEAR(@dt), MONTH(@dt), CONCAT(N'Xuất sắc tháng ', MONTH(@dt), N'/', YEAR(@dt)),
                    N'Những đồng nghiệp đạt xếp loại cao nhất theo thang điểm KPI tháng.', 'he-thong', DATEADD(day, 1, EOMONTH(@dt)));
        END TRY
        BEGIN CATCH
            SET @kT = NULL;   -- trùng khoá khi hai người mở cùng lúc
        END CATCH
        END
    END

DOC:
    /* trang bài */
    DECLARE @tu int = (ISNULL(NULLIF(@iTrang, 0), 1) - 1) * ISNULL(NULLIF(@iSoDong, 0), 15), @n int = ISNULL(NULLIF(@iSoDong, 0), 15);
    IF @n > 50 SET @n = 50;

    ;WITH v AS (
        SELECT v.* FROM dbo.HR_VINHDANH v
        WHERE (@iLenh = 'ds' OR v.Id = @iId)
          AND (v.An = 0 OR @ql = 1 OR v.TaiKhoanId = @me OR v.NguoiTao = @iNguoi)
          AND (v.TaiKhoanId IS NULL OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TaiKhoanId))
          AND (v.Loai <> 'CHAMTAY' OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY c WHERE v.Khoa = CONCAT('chamtay:', CAST(c.Id AS varchar(36))) AND ISNULL(c.IsDeleted, 0) = 0))
    ), dsT AS (   -- người đạt mốc cao nhất của bài tháng (thang điểm hiệu lực tháng đó, không dính điểm liệt)
        SELECT v.Id BaiId, d.TaiKhoanId, d.Diem, d.XepLoai
        FROM v CROSS APPLY (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2))) Moc
                            FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(v.Nam, v.Thang, 1))) ch CROSS APPLY OPENJSON(ch.ThamSoJson, '$.xepLoai') x) m
        JOIN dbo.HR_DIEMTHANG d ON d.Nam = v.Nam AND d.Thang = v.Thang AND d.Diem >= m.Moc AND ISNULL(d.DiemLiet, 0) = 0
        WHERE v.Loai = 'THANG'
    ), vv AS (
        SELECT v.* FROM v WHERE (v.Loai <> 'THANG' OR EXISTS (SELECT 1 FROM dsT JOIN dbo.TAIKHOAN a ON a.Id = dsT.TaiKhoanId WHERE dsT.BaiId = v.Id))
          AND (@loc IS NULL OR v.TaiKhoanId = @loc OR (v.Loai = 'THANG' AND EXISTS (SELECT 1 FROM dsT WHERE dsT.BaiId = v.Id AND dsT.TaiKhoanId = @loc)))
    ), trang AS (
        SELECT vv.*, COUNT(*) OVER () Tong FROM vv ORDER BY vv.NgayTao DESC OFFSET @tu ROWS FETCH NEXT @n ROWS ONLY
    )
    SELECT t.Id, t.Loai, t.TaiKhoanId, t.Nam, t.Thang, t.TieuDe, t.NoiDung, t.Diem, t.NgayTao, t.An, t.Tong,
           a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) HoTen, NULLIF(a.AnhDaiDien, N'') Anh, pb.TenGoi PhongBan,
           t.NguoiTao, CASE WHEN t.NguoiTao = 'he-thong' THEN N'SmartBee' ELSE LTRIM(RTRIM(CONCAT(g.HoLot, N' ', g.Ten))) END NguoiTaoTen,
           (SELECT Ky = Ky COLLATE Latin1_General_BIN2, COUNT(*) So FROM dbo.HR_VINHDANH_CAMXUC c WHERE c.BaiId = t.Id GROUP BY Ky COLLATE Latin1_General_BIN2 ORDER BY COUNT(*) DESC, MIN(c.NgayTao) FOR JSON PATH) CamXucJson,
           (SELECT Ky FROM dbo.HR_VINHDANH_CAMXUC c WHERE c.BaiId = t.Id AND c.TaiKhoanId = @me) CuaToi,
           (SELECT COUNT(*) FROM dbo.HR_VINHDANH_CHUCMUNG m WHERE m.BaiId = t.Id AND m.IsDeleted = 0) SoChucMung,
           (SELECT TOP 3 m.Id, a2.UserName, LTRIM(RTRIM(CONCAT(a2.HoLot, N' ', a2.Ten))) HoTen, m.Chu, m.NgayTao,
                   CAST(CASE WHEN m.TaiKhoanId = @me OR @ql = 1 OR t.TaiKhoanId = @me THEN 1 ELSE 0 END AS bit) DuocXoa
            FROM dbo.HR_VINHDANH_CHUCMUNG m JOIN dbo.TAIKHOAN a2 ON a2.Id = m.TaiKhoanId
            WHERE m.BaiId = t.Id AND m.IsDeleted = 0 ORDER BY m.NgayTao DESC FOR JSON PATH) ChucMungJson,
           (SELECT a3.Id, a3.UserName, LTRIM(RTRIM(CONCAT(a3.HoLot, N' ', a3.Ten))) HoTen, NULLIF(a3.AnhDaiDien, N'') Anh, d.Diem, d.XepLoai
            FROM dsT d JOIN dbo.TAIKHOAN a3 ON a3.Id = d.TaiKhoanId WHERE d.BaiId = t.Id ORDER BY d.Diem DESC FOR JSON PATH) DsJson,
           CAST(CASE WHEN @ql = 1 OR t.TaiKhoanId = @me OR t.NguoiTao = @iNguoi THEN 1 ELSE 0 END AS bit) DuocAn
    FROM trang t
    LEFT JOIN dbo.TAIKHOAN a ON a.Id = t.TaiKhoanId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
    LEFT JOIN dbo.TAIKHOAN g ON g.UserName = t.NguoiTao AND ISNULL(g.IsDeleted, 0) = 0
    ORDER BY t.NgayTao DESC;

    SELECT QuanLy = @ql, ToiId = @me;
END
GO

/* ---------- sp_DIEMTHANG_ChamTay: + @iCongKhai (mặc định 1) và đăng bài vinh danh; phần còn lại giữ nguyên bản 14/12 (md5 080431E3…) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_ChamTay
    @iUserNameId uniqueidentifier, @iXemTatCa bit, @iTaiKhoanId uniqueidentifier, @iNam int, @iThang int,
    @iLoai varchar(10), @iTieuChi varchar(30), @iSoLan int = 1, @iBac tinyint = NULL, @iCongViecId uniqueidentifier = NULL, @iGhiChu nvarchar(1000) = NULL,
    @iCongKhai bit = 1
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    IF @u IS NULL THROW 52011, N'Không xác định người chấm.', 1;
    IF @iTaiKhoanId = @iUserNameId AND @iXemTatCa = 0 THROW 52012, N'Không tự chấm điểm cho mình.', 1;
    IF @iXemTatCa = 0 AND dbo.fn_DG_LaQuanLyCua(@iUserNameId, @iTaiKhoanId) = 0 THROW 52013, N'Chỉ quản lý của nhân viên này mới được chấm.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang AND TrangThai = 1) THROW 52014, N'Tháng này đã chốt điểm.', 1;
    IF @iSoLan IS NULL OR @iSoLan < 1 OR @iSoLan > 100 SET @iSoLan = 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1))));
    IF @js IS NULL THROW 52015, N'Chưa có thang điểm hiệu lực.', 1;
    DECLARE @diem decimal(9,2) = NULL, @ten nvarchar(300);
    IF @iLoai IN ('CONG','TRU','MIEN')
        SELECT @diem = TRY_CAST(JSON_VALUE(value,'$.diem') AS decimal(9,2)) * @iSoLan, @ten = JSON_VALUE(value,'$.ten')
        FROM OPENJSON(@js, CASE WHEN @iLoai = 'CONG' THEN '$.cong' ELSE '$.tru' END) WHERE JSON_VALUE(value,'$.ma') = @iTieuChi;
    ELSE IF @iLoai = 'PL'
    BEGIN
        -- bậc → số lần cộng/trừ theo "bacSoLan" (mặc định Bậc I 90–100%: +1 lần · II, III: 0 · IV: −1 lần · V 10–20%: −2 lần); hoặc nhập thẳng số lần (+/−) qua @iSoLan với @iBac NULL
        DECLARE @c decimal(9,2), @t decimal(9,2), @k int;
        SELECT @c = TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)), @t = TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)), @ten = JSON_VALUE(value,'$.ten')
        FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = @iTieuChi;
        SET @k = CASE WHEN @iBac IS NULL THEN @iSoLan ELSE TRY_CAST(JSON_VALUE(@js, CONCAT('$.bacSoLan."', @iBac, '"')) AS int) END;
        SET @diem = CASE WHEN @k > 0 THEN @c * @k WHEN @k < 0 THEN @t * @k ELSE 0 END;
    END
    ELSE IF @iLoai = 'LIET' SELECT @diem = 0, @ten = N'Điểm liệt';
    IF @diem IS NULL OR @ten IS NULL THROW 52016, N'Tiêu chí không có trong thang điểm.', 1;
    DECLARE @idCt uniqueidentifier = NEWID();   -- 14/12/2026: giữ Id để làm khoá chống trùng thông báo ghi nhận
    INSERT INTO dbo.HR_DIEMTHANG_CHAMTAY (Id, TaiKhoanId, Nam, Thang, Loai, TieuChi, SoLan, Bac, Diem, CongViecId, GhiChu, NguoiCham)
    VALUES (@idCt, @iTaiKhoanId, @iNam, @iThang, @iLoai, @iTieuChi, @iSoLan, @iBac, CASE WHEN @iLoai = 'TRU' THEN -ABS(@diem) ELSE @diem END, @iCongViecId, @iGhiChu, @u);
    EXEC dbo.sp_DIEMTHANG_Tinh @iNam, @iThang, @iTaiKhoanId, 1;
    /* 14/12/2026 — Cấp 3 «ghi nhận / thưởng nóng»: chấm CỘNG điểm (tiêu chí cộng / phụ lục số lần dương) → chuông riêng cho người được chấm
       (DUAN_THONGBAO_NHACVIEC loại GHINHAN, người gửi = người chấm, một lần, mở điểm của tôi). Lỗi gửi chuông không chặn việc chấm. */
    DECLARE @loiGn int = 0;
    IF @iLoai IN ('CONG','PL') AND @diem > 0
    BEGIN
    BEGIN TRY
        DECLARE @dThang decimal(9,2) = (SELECT Diem FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang);
        DECLARE @ndGn nvarchar(3000) = CONCAT(N'Tháng ', @iThang, N'/', @iNam, N' · tiêu chí «', @ten, N'»', CASE WHEN @iSoLan > 1 AND @iLoai = 'CONG' THEN CONCAT(N' × ', @iSoLan) ELSE N'' END,
                                             CASE WHEN NULLIF(LTRIM(@iGhiChu), N'') IS NOT NULL THEN CONCAT(N' — ', LEFT(@iGhiChu, 1000)) ELSE N'' END,
                                             CASE WHEN @dThang IS NOT NULL THEN CONCAT(N'. Điểm tháng hiện tại: ', FORMAT(@dThang, '0.##')) ELSE N'' END, N'.');
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', @iTaiKhoanId, N'GHINHAN',
               LEFT(CONCAT(N'Bạn được ghi nhận +', FORMAT(@diem, '0.##'), N' điểm: ', @ten), 500),
               (SELECT Nd = @ndGn, Kieu = 'MOTLAN', Khoa = CONCAT('ghinhan:', CAST(@idCt AS varchar(36))), Gui = CONVERT(varchar(19), GETDATE(), 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'/?tab=diem', N'info', 0, 0, GETDATE(), @u, GETDATE()
        FROM dbo.TAIKHOAN a WHERE a.Id = @iTaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    END TRY
    BEGIN CATCH
        SET @loiGn = ERROR_NUMBER();
    END CATCH
    /* 15/12/2026 — đăng lên bảng vinh danh (mặc định công khai; người chấm bỏ tick thì giữ riêng). Lỗi không chặn việc chấm. */
    IF ISNULL(@iCongKhai, 1) = 1
    BEGIN
    BEGIN TRY
        EXEC dbo.sp_HR_VinhDanh @iNguoi = @u, @iLenh = 'dang', @iId = @idCt, @iChu = @ten;
    END TRY
    BEGIN CATCH
        SET @loiGn = ERROR_NUMBER();
    END CATCH
    END
    END
END
GO

/* ===== PHỤC HỒI =====
-- 1) sp_DIEMTHANG_ChamTay về bản 14/12: chạy DOCUMENTS/NhanSu/Luong/diemthang_chamtay_ghinhan_chuong_14-12.sql (BE gửi @iCongKhai thì phải deploy lại BE cũ trước)
-- 2) DROP PROCEDURE dbo.sp_HR_VinhDanh; DROP FUNCTION dbo.fn_HR_VinhDanh_QuanLy;
-- 3) DELETE dbo.PHANQUYEN WHERE ControllerName = 'hr_vinhdanh_quanlycontroller'; DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'hr_vinhdanh_quanlycontroller';
--    DELETE dbo.SYS_MENU WHERE ControllerName = 'hr_vinhdanh_quanlycontroller';
-- 4) (mất bài / cảm xúc / lời chúc) DROP TABLE dbo.HR_VINHDANH_CHUCMUNG, dbo.HR_VINHDANH_CAMXUC, dbo.HR_VINHDANH;
-- 5) chuông đã gửi: DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE LoaiNhac = N'VINHDANH';
*/

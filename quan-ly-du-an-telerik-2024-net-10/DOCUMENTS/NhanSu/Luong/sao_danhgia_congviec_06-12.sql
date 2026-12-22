/* =====================================================================================================================
   06/12/2026 — CHẤM SAO CÔNG VIỆC: Độ khó + Kết quả (1–5★) → cộng/trừ Điểm tháng + hệ số giờ tích luỹ
   Chủ dự án chọn (06/12): sao Kết quả = cộng/trừ điểm tháng; sao Độ khó = hệ số nhân giờ tích luỹ; người duyệt HT chấm khi duyệt,
   người thực hiện đề xuất độ khó khi trình duyệt; lãnh đạo/ceo sửa được; mọi lần chấm có lịch sử + phục hồi theo lần.
   Quy đổi mặc định (sửa ở thang điểm DIEMTHANG mục "saoDanhGia" — tạo PHIÊN BẢN MỚI, không sửa phiên bản đã dùng tính điểm):
     "saoDanhGia": {"bat": true, "ketQua": {"1":-5,"2":-2,"3":0,"4":2,"5":5}, "doKho": {"1":0.8,"2":0.9,"3":1,"4":1.2,"5":1.5}}
     - Kết quả: bình quân sao các việc hoàn thành trong tháng, trọng số = giờ người thực hiện đã ghi cho việc; nội suy giữa 2 mức
       (vd 4,5★ → +3,5). Dương vào nhóm cộng (chung trần tranCong 20), âm vào nhóm trừ. Tiêu chí KETQUA_SAO trong ChiTietJson.
     - Độ khó: giờ công của việc × hệ số → GioQD; Điểm tích luỹ = GioQD × điểm/giờ × hệ số điểm. GioCong vẫn là giờ thật.
     - Việc chưa chấm: không cộng/trừ, hệ số ×1 → số y như trước.
   Quyền: CHẤM = người có quyền duyệt hoàn thành (fn_QCV_CoQuyenDuyet: người duyệt HT / quản lý / ceo) hoặc quản trị, KHÁC người thực hiện
          (không tự chấm mình), việc đang chờ duyệt / hoàn thành (TrangThaiId 4,5,6). ĐỀ XUẤT độ khó = người thực hiện, khi chưa có ai chấm.
          Tháng điểm của người thực hiện đã chốt (HR_DIEMTHANG.TrangThai = 1, tháng hoàn thành việc) → không sửa sao.
   Idempotent (CREATE OR ALTER / IF NOT EXISTS). Chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 4/4 khớp DEV; điểm 214 dòng × 12 tháng không đổi).
   Bản sao lưu sp_DIEMTHANG_Tinh trước khi sửa: DOCUMENTS/NhanSu/Luong/_saoluu_sp_DIEMTHANG_Tinh_truoc_06-12.sql
   ===================================================================================================================== */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_SAO', 'U') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_SAO (
    CongViecId   uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_SAO PRIMARY KEY,
    DoKhoDeXuat  tinyint NULL, LyDoDeXuat nvarchar(500) NULL, NguoiDeXuat varchar(256) NULL, NgayDeXuat datetime NULL,
    DoKho        tinyint NULL, KetQua tinyint NULL, NhanXet nvarchar(1000) NULL, NguoiCham varchar(256) NULL, NgayCham datetime NULL,
    CONSTRAINT CK_DUAN_CONGVIEC_SAO CHECK (ISNULL(DoKhoDeXuat,1) BETWEEN 1 AND 5 AND ISNULL(DoKho,1) BETWEEN 1 AND 5 AND ISNULL(KetQua,1) BETWEEN 1 AND 5)
);
GO
IF OBJECT_ID('dbo.DUAN_CONGVIEC_SAO_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_CONGVIEC_SAO_LS (
        Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_SAO_LS PRIMARY KEY,
        CongViecId uniqueidentifier NOT NULL, ThaoTac varchar(10) NOT NULL,          -- DEXUAT · CHAM · PHUCHOI
        DoKhoDeXuat tinyint NULL, DoKho tinyint NULL, KetQua tinyint NULL,           -- trạng thái SAU thao tác (phục hồi = quay về dòng này)
        NhanXet nvarchar(1000) NULL, LyDo nvarchar(500) NULL, TuLanId bigint NULL,
        Nguoi varchar(256) NOT NULL, Ngay datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_SAO_LS_Ngay DEFAULT GETDATE()
    );
    CREATE INDEX IX_DUAN_CONGVIEC_SAO_LS_CV ON dbo.DUAN_CONGVIEC_SAO_LS (CongViecId, Id DESC);
END
GO
/* Bảng quy đổi sao: lấy từ thang điểm ($.saoDanhGia), thiếu mức nào dùng mặc định mức đó */
CREATE OR ALTER FUNCTION dbo.fn_QCV_SAO_Bang (@js nvarchar(max))
RETURNS TABLE AS RETURN
    SELECT d.Loai, d.Sao, CAST(ISNULL(TRY_CAST(j.value AS decimal(9,4)), d.MacDinh) AS decimal(9,4)) GiaTri
    FROM (VALUES ('ketQua',1,-5.0),('ketQua',2,-2.0),('ketQua',3,0.0),('ketQua',4,2.0),('ketQua',5,5.0),
                 ('doKho',1,0.8),('doKho',2,0.9),('doKho',3,1.0),('doKho',4,1.2),('doKho',5,1.5)) d(Loai, Sao, MacDinh)
    LEFT JOIN (SELECT 'ketQua' Loai, [key], value FROM OPENJSON(CASE WHEN ISJSON(@js) = 1 THEN @js END, '$.saoDanhGia.ketQua')
               UNION ALL SELECT 'doKho', [key], value FROM OPENJSON(CASE WHEN ISJSON(@js) = 1 THEN @js END, '$.saoDanhGia.doKho')) j
           ON j.Loai = d.Loai AND j.[key] = CAST(d.Sao AS varchar(2));
GO
/* Lấy sao của một việc + quyền của người đăng nhập + bảng quy đổi (tập 1) và lịch sử (tập 2) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_SAO_Lay
    @iCongViecId uniqueidentifier, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted,0) = 0);
    DECLARE @nth uniqueidentifier, @tt int, @xong date, @co bit = 0;
    SELECT @nth = NguoiThucHienId, @tt = TrangThaiId, @xong = CAST(ISNULL(ThucTeDenNgay, NgayHoanThanh) AS date)
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted,0) = 0;
    IF @tt IS NULL THROW 52101, N'Không tìm thấy công việc.', 1;
    DECLARE @chot bit = CASE WHEN @tt = 6 AND EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = @nth AND d.Nam = YEAR(@xong) AND d.Thang = MONTH(@xong) AND d.TrangThai = 1) THEN 1 ELSE 0 END;
    DECLARE @laNth bit = CASE WHEN @me IS NOT NULL AND @me = @nth THEN 1 ELSE 0 END;
    DECLARE @quyen bit = CASE WHEN @me IS NULL OR @laNth = 1 THEN 0
                              WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 1 THEN 1 ELSE 0 END;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(ISNULL(@xong, CAST(GETDATE() AS date))));
    SELECT @iCongViecId CongViecId, s.DoKhoDeXuat, s.LyDoDeXuat, s.NguoiDeXuat, s.NgayDeXuat, s.DoKho, s.KetQua, s.NhanXet, s.NguoiCham, s.NgayCham,
           LTRIM(CONCAT(tc.HoLot, N' ', tc.Ten)) TenNguoiCham, LTRIM(CONCAT(td.HoLot, N' ', td.Ten)) TenNguoiDeXuat,
           @tt TrangThaiId, @laNth LaNTH, @chot ThangDaChot,
           CAST(CASE WHEN @quyen = 1 AND @chot = 0 AND @tt IN (4,5,6) THEN 1 ELSE 0 END AS bit) CoCham,
           CAST(CASE WHEN @laNth = 1 AND @chot = 0 AND @tt <> 6 AND s.NguoiCham IS NULL THEN 1 ELSE 0 END AS bit) CoDeXuat,
           CAST(CASE WHEN JSON_VALUE(@js,'$.saoDanhGia.bat') = 'false' THEN 0 ELSE 1 END AS bit) SaoBat,
           (SELECT Loai, Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) FOR JSON PATH) BangQuyDoi
    FROM (SELECT 1 x) o LEFT JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = @iCongViecId
    LEFT JOIN dbo.TAIKHOAN tc ON tc.UserName = s.NguoiCham LEFT JOIN dbo.TAIKHOAN td ON td.UserName = s.NguoiDeXuat;
    SELECT TOP (30) l.Id, l.ThaoTac, l.DoKhoDeXuat, l.DoKho, l.KetQua, l.NhanXet, l.LyDo, l.TuLanId, l.Nguoi, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) TenNguoi, l.Ngay
    FROM dbo.DUAN_CONGVIEC_SAO_LS l LEFT JOIN dbo.TAIKHOAN t ON t.UserName = l.Nguoi
    WHERE l.CongViecId = @iCongViecId ORDER BY l.Id DESC;
END
GO
/* Lưu: @iThaoTac = CHAM (người duyệt/lãnh đạo: độ khó + kết quả; NULL = giữ, 0 = xoá) · DEXUAT (người thực hiện: độ khó đề xuất)
        · PHUCHOI (người có quyền chấm: quay về trạng thái của lần @iLichSuId) */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_SAO_Luu
    @iCongViecId uniqueidentifier, @iUserName varchar(256), @iThaoTac varchar(10),
    @iDoKho tinyint = NULL, @iKetQua tinyint = NULL, @iNhanXet nvarchar(1000) = NULL, @iLyDo nvarchar(500) = NULL, @iLichSuId bigint = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted,0) = 0);
    DECLARE @nth uniqueidentifier, @tt int, @xong date;
    SELECT @nth = NguoiThucHienId, @tt = TrangThaiId, @xong = CAST(ISNULL(ThucTeDenNgay, NgayHoanThanh) AS date)
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted,0) = 0;
    IF @tt IS NULL THROW 52101, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL THROW 52102, N'Không xác định được người đăng nhập.', 1;
    IF @tt = 6 AND EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = @nth AND d.Nam = YEAR(@xong) AND d.Thang = MONTH(@xong) AND d.TrangThai = 1)
        THROW 52103, N'Điểm tháng của người thực hiện đã chốt — không sửa sao được nữa (mở lại điểm tháng trước).', 1;
    DECLARE @laNth bit = CASE WHEN @me = @nth THEN 1 ELSE 0 END;
    DECLARE @quyen bit = CASE WHEN @laNth = 1 THEN 0 WHEN dbo.fn_QCV_LaQuanTri(@iUserName) = 1 OR dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 1 THEN 1 ELSE 0 END;
    SET @iThaoTac = UPPER(LTRIM(RTRIM(ISNULL(@iThaoTac, ''))));
    SET @iNhanXet = NULLIF(LTRIM(RTRIM(@iNhanXet)), N''); SET @iLyDo = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');

    DECLARE @dx tinyint, @dk tinyint, @kq tinyint, @nx nvarchar(1000), @nguoiCham varchar(256);
    SELECT @dx = DoKhoDeXuat, @dk = DoKho, @kq = KetQua, @nx = NhanXet, @nguoiCham = NguoiCham FROM dbo.DUAN_CONGVIEC_SAO WHERE CongViecId = @iCongViecId;

    IF @iThaoTac = 'DEXUAT'
    BEGIN
        IF @laNth = 0 THROW 52104, N'Chỉ người thực hiện mới đề xuất độ khó.', 1;
        IF @tt = 6 OR @nguoiCham IS NOT NULL THROW 52105, N'Việc đã được chấm sao — người duyệt quyết định độ khó.', 1;
        IF ISNULL(@iDoKho, 0) NOT BETWEEN 1 AND 5 THROW 52106, N'Độ khó đề xuất phải từ 1 đến 5 sao.', 1;
        BEGIN TRAN;
        MERGE dbo.DUAN_CONGVIEC_SAO t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
        WHEN MATCHED THEN UPDATE SET DoKhoDeXuat = @iDoKho, LyDoDeXuat = @iLyDo, NguoiDeXuat = @iUserName, NgayDeXuat = GETDATE()
        WHEN NOT MATCHED THEN INSERT (CongViecId, DoKhoDeXuat, LyDoDeXuat, NguoiDeXuat, NgayDeXuat) VALUES (@iCongViecId, @iDoKho, @iLyDo, @iUserName, GETDATE());
        INSERT INTO dbo.DUAN_CONGVIEC_SAO_LS (CongViecId, ThaoTac, DoKhoDeXuat, DoKho, KetQua, NhanXet, LyDo, Nguoi) VALUES (@iCongViecId, 'DEXUAT', @iDoKho, @dk, @kq, @nx, @iLyDo, @iUserName);
        COMMIT;
    END
    ELSE IF @iThaoTac IN ('CHAM', 'PHUCHOI')
    BEGIN
        IF @laNth = 1 THROW 52107, N'Không tự chấm sao việc của mình — người duyệt hoàn thành / lãnh đạo chấm.', 1;
        IF @quyen = 0 THROW 52108, N'Bạn không có quyền chấm sao việc này (phải là người duyệt hoàn thành, quản lý của người thực hiện, lãnh đạo hoặc ceo).', 1;
        IF @tt NOT IN (4, 5, 6) THROW 52109, N'Chỉ chấm sao khi việc đang chờ duyệt hoặc đã hoàn thành.', 1;
        DECLARE @mDk tinyint, @mKq tinyint, @mNx nvarchar(1000), @tuLan bigint = NULL;
        IF @iThaoTac = 'CHAM'
        BEGIN
            IF @iDoKho IS NOT NULL AND @iDoKho NOT BETWEEN 0 AND 5 THROW 52110, N'Độ khó phải từ 1 đến 5 sao.', 1;
            IF @iKetQua IS NOT NULL AND @iKetQua NOT BETWEEN 0 AND 5 THROW 52111, N'Kết quả phải từ 1 đến 5 sao.', 1;
            IF @iDoKho IS NULL AND @iKetQua IS NULL AND @iNhanXet IS NULL THROW 52112, N'Chưa chọn sao.', 1;
            SELECT @mDk = CASE WHEN @iDoKho IS NULL THEN @dk ELSE NULLIF(@iDoKho, 0) END,
                   @mKq = CASE WHEN @iKetQua IS NULL THEN @kq ELSE NULLIF(@iKetQua, 0) END,
                   @mNx = ISNULL(@iNhanXet, @nx);
        END
        ELSE
        BEGIN
            SELECT @mDk = DoKho, @mKq = KetQua, @mNx = NhanXet, @tuLan = Id FROM dbo.DUAN_CONGVIEC_SAO_LS WHERE Id = @iLichSuId AND CongViecId = @iCongViecId;
            IF @tuLan IS NULL THROW 52113, N'Không tìm thấy lần chấm cần phục hồi.', 1;
        END
        BEGIN TRAN;
        MERGE dbo.DUAN_CONGVIEC_SAO t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
        WHEN MATCHED THEN UPDATE SET DoKho = @mDk, KetQua = @mKq, NhanXet = @mNx, NguoiCham = @iUserName, NgayCham = GETDATE()
        WHEN NOT MATCHED THEN INSERT (CongViecId, DoKho, KetQua, NhanXet, NguoiCham, NgayCham) VALUES (@iCongViecId, @mDk, @mKq, @mNx, @iUserName, GETDATE());
        INSERT INTO dbo.DUAN_CONGVIEC_SAO_LS (CongViecId, ThaoTac, DoKhoDeXuat, DoKho, KetQua, NhanXet, LyDo, TuLanId, Nguoi)
        VALUES (@iCongViecId, @iThaoTac, @dx, @mDk, @mKq, @mNx, @iLyDo, @tuLan, @iUserName);
        COMMIT;
    END
    ELSE THROW 52114, N'Thao tác không hợp lệ (CHAM / DEXUAT / PHUCHOI).', 1;

    EXEC dbo.sp_QCV_SAO_Lay @iCongViecId, @iUserName;
END
GO

/* 06/12/2026 — thêm CHẤM SAO công việc (DUAN_CONGVIEC_SAO, fn_QCV_SAO_Bang): sao Kết quả → tiêu chí KETQUA_SAO (bình quân theo giờ, nội suy,
   cộng trong trần tranCong / trừ thẳng); sao Độ khó → hệ số nhân giờ tích luỹ (GioQD). Không có sao → số y như bản cũ. Bản cũ: _saoluu_sp_DIEMTHANG_Tinh_truoc_06-12.sql
   ---------- 4. Tính điểm tháng (tất cả hoặc 1 người). Tháng đã chốt thì không tính lại. @iGhi = 0 chỉ xem trước. ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_Tinh
    @iNam int, @iThang int, @iTaiKhoanId uniqueidentifier = NULL, @iGhi bit = 1
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tu date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @den date = EOMONTH(@tu), @denEx datetime = DATEADD(DAY, 1, CAST(EOMONTH(@tu) AS datetime));
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @chId uniqueidentifier, @pb int, @js nvarchar(max);
    SELECT @chId = Id, @pb = PhienBan, @js = ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den);
    IF @js IS NULL THROW 52001, N'Chưa có thang điểm DIEMTHANG hiệu lực cho tháng này.', 1;

    DECLARE @goc decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemGoc'),100), @tranCong decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tranCong'),20),
            @min decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemToiThieu'),0), @tyLe bit = CASE WHEN JSON_VALUE(@js,'$.chuanHoa') = 'TYLE' THEN 1 ELSE 0 END,
            @dmg decimal(9,4) = ISNULL(JSON_VALUE(@js,'$.tichLuy.diemMoiGio'),1), @nhan bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.nhanHeSo') = 'false' THEN 0 ELSE 1 END,
            @chiDuyet bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.chiGioDaDuyet') = 'false' THEN 0 ELSE 1 END,
            @knNgay int = ISNULL(JSON_VALUE(@js,'$.khieuNaiNgay'),5);
    DECLARE @tc TABLE (Nhom varchar(4), Ma varchar(30), Diem decimal(9,2), TranDiem decimal(9,2) NULL, Nguon varchar(20));
    INSERT INTO @tc SELECT 'CONG', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.cong') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    INSERT INTO @tc SELECT 'TRU', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    DECLARE @loi1 decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tru[2].diemMucDo."1"'), 3);
    SELECT @loi1 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."1"') AS decimal(9,2)), 3) FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    DECLARE @loi2 decimal(9,2) = 2, @loi3 decimal(9,2) = 1;
    SELECT @loi2 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."2"') AS decimal(9,2)), 2), @loi3 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."3"') AS decimal(9,2)), 1)
    FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    -- 06/12/2026: bảng quy đổi sao (thang điểm $.saoDanhGia, thiếu thì mặc định); $.saoDanhGia.bat = false để tắt
    DECLARE @saoBat bit = CASE WHEN JSON_VALUE(@js,'$.saoDanhGia.bat') = 'false' THEN 0 ELSE 1 END;
    DECLARE @saoKQ TABLE (Sao int PRIMARY KEY, Diem decimal(9,4)); DECLARE @saoDK TABLE (Sao int PRIMARY KEY, HeSo decimal(9,4));
    INSERT INTO @saoKQ SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'ketQua';
    INSERT INTO @saoDK SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'doKho';

    /* Người được tính: có việc hoàn thành / giờ công / chấm tay trong tháng (hoặc chỉ 1 người) */
    CREATE TABLE #ng (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256), NhanSuId uniqueidentifier);
    INSERT INTO #ng
    SELECT t.Id, t.UserName, t.NhanSuId FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted,0) = 0 AND (@iTaiKhoanId IS NULL OR t.Id = @iTaiKhoanId)
      AND (@iTaiKhoanId IS NOT NULL
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = t.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0)
        OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY m WHERE m.TaiKhoanId = t.Id AND m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0));
    -- tháng đã chốt: bỏ qua
    DELETE n FROM #ng n JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = n.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 1;

    /* Việc hoàn thành trong tháng (không tính việc "Nhập liệu" tự sinh — luôn đúng hạn) */
    CREATE TABLE #cv (TaiKhoanId uniqueidentifier, CongViecId uniqueidentifier, Tre int NULL, CoLoi bit, CoOT bit, SaoKQ tinyint NULL, TrongSo decimal(12,2) NULL);
    INSERT INTO #cv (TaiKhoanId, CongViecId, Tre, CoLoi, CoOT)
    SELECT c.NguoiThucHienId, c.Id,
           CASE WHEN c.DuKienDenNgay IS NULL THEN NULL ELSE DATEDIFF(DAY, CAST(c.DuKienDenNgay AS date), CAST(ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) AS date)) END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0) THEN 1 ELSE 0 END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.IsOT = 1 AND ISNULL(d.SoGioCong,0) > 0) THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ng n ON n.TaiKhoanId = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6
      AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);
    -- 06/12/2026: sao Kết quả của việc + trọng số = giờ người thực hiện đã ghi cho việc (không có giờ → 1)
    UPDATE x SET SaoKQ = s.KetQua,
           TrongSo = ISNULL(NULLIF((SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ng n ON n.UserName = d.NguoiTao
                                    WHERE d.CongViecId = x.CongViecId AND n.TaiKhoanId = x.TaiKhoanId AND ISNULL(d.IsDeleted,0) = 0), 0), 1)
    FROM #cv x JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = x.CongViecId
    WHERE @saoBat = 1 AND s.KetQua BETWEEN 1 AND 5;

    /* Số liệu tự động theo người */
    CREATE TABLE #sl (TaiKhoanId uniqueidentifier PRIMARY KEY, SoViec int, SoCoHan int, DungHan int, SomHan int, Tre13 int, Tre3 int, KhongLoi int, OT int,
                      Loi1 int, Loi2 int, Loi3 int, TraVe int, QuaHan int, NoiQuy int, NgayNghi decimal(9,2) NULL, GioChoDuyet decimal(12,2) NULL,
                      SoViecSao int NULL, SaoKQTB decimal(9,2) NULL);
    INSERT INTO #sl (TaiKhoanId, SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet)
    SELECT n.TaiKhoanId,
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre IS NOT NULL),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre < 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre BETWEEN 1 AND 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre > 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoLoi = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoOT = 1),
        -- lỗi ghi nhận trong tháng trên việc của người này, theo mức độ (1 nghiêm trọng · 2 bình thường · 3 không nghiêm trọng)
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND l.MucDoId = 1),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND ISNULL(l.MucDoId,2) = 2),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND l.MucDoId = 3),
        -- trả về: chờ duyệt (4) → đang làm/đã giao/lỗi (2,3,5) trong lịch sử
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2,3,5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx),
        -- quá hạn không báo cáo: việc chưa hoàn thành, hạn rơi trong tháng (đã qua), không có dòng báo cáo nào từ ngày hạn
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId NOT IN (6) AND c.DuKienDenNgay IS NOT NULL
            AND CAST(c.DuKienDenNgay AS date) BETWEEN @tu AND CASE WHEN @den < @homNay THEN @den ELSE DATEADD(DAY,-1,@homNay) END
            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayTao >= CAST(c.DuKienDenNgay AS date))),
        -- nội quy: bảng chấm công tháng
        ISNULL((SELECT TOP 1 CASE WHEN b.CoViPhamNoiQuy = 1 THEN 1 ELSE 0 END FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0), 0),
        (SELECT TOP 1 ISNULL(b.SoNgayPhepNam,0) + ISNULL(b.SoNgayPhepKhongLuong,0) FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0),
        -- giờ công chưa duyệt trong tháng (chưa vào điểm tích luỹ khi cấu hình chỉ tính giờ đã duyệt)
        (SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = n.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.DuyetGio,0) <> 1 AND ISNULL(d.SoGioCong,0) > 0)
    FROM #ng n;
    UPDATE s SET SoViecSao = a.n, SaoKQTB = a.tb
    FROM #sl s JOIN (SELECT TaiKhoanId, COUNT(*) n, CAST(SUM(SaoKQ * TrongSo) / SUM(TrongSo) AS decimal(9,2)) tb FROM #cv WHERE SaoKQ IS NOT NULL GROUP BY TaiKhoanId) a ON a.TaiKhoanId = s.TaiKhoanId;

    /* Điểm từng tiêu chí tự động. TYLE: nhóm cộng = tỷ lệ việc đạt × trần; nhóm trừ: theo lần × điểm, có trần. */
    CREATE TABLE #d (TaiKhoanId uniqueidentifier, Nhom varchar(4), Ma varchar(30), SoLan decimal(9,2), Diem decimal(9,2));
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'CONG', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0
                WHEN @tyLe = 1 THEN ROUND(CASE WHEN v.MauSo > 0 THEN v.SoLan * 1.0 / v.MauSo ELSE 0 END * ISNULL(t.TranDiem, t.Diem * v.SoLan), 2)
                ELSE CASE WHEN t.TranDiem IS NULL THEN t.Diem * v.SoLan WHEN t.Diem * v.SoLan > t.TranDiem THEN t.TranDiem ELSE t.Diem * v.SoLan END END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'DUNGHAN' THEN s.DungHan WHEN 'SOMHAN' THEN s.SomHan WHEN 'KHONGLOI' THEN s.KhongLoi WHEN 'OT' THEN s.OT ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'DUNGHAN' THEN s.SoCoHan WHEN 'SOMHAN' THEN s.SoCoHan ELSE s.SoViec END MauSo) v
    WHERE t.Nhom = 'CONG' AND t.Nguon = 'TUDONG';
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'TRU', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0 WHEN t.TranDiem IS NOT NULL AND v.Diem > t.TranDiem THEN t.TranDiem ELSE v.Diem END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'TRE13' THEN s.Tre13 WHEN 'TRE3' THEN s.Tre3 WHEN 'LOI' THEN s.Loi1 + s.Loi2 + s.Loi3 WHEN 'TRAVE' THEN s.TraVe WHEN 'QUAHAN' THEN s.QuaHan WHEN 'NOIQUY' THEN s.NoiQuy ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'LOI' THEN s.Loi1 * @loi1 + s.Loi2 * @loi2 + s.Loi3 * @loi3
                                  WHEN 'TRE13' THEN s.Tre13 * t.Diem WHEN 'TRE3' THEN s.Tre3 * t.Diem WHEN 'TRAVE' THEN s.TraVe * t.Diem
                                  WHEN 'QUAHAN' THEN s.QuaHan * t.Diem WHEN 'NOIQUY' THEN s.NoiQuy * t.Diem ELSE 0 END Diem) v
    WHERE t.Nhom = 'TRU' AND t.Nguon IN ('TUDONG','CHAMCONG');
    -- 06/12/2026: KETQUA_SAO — sao Kết quả bình quân theo giờ, nội suy giữa 2 mức sao (vd 4,5★ = giữa +2 và +5); dương vào nhóm cộng (chung trần), âm vào nhóm trừ
    INSERT INTO #d
    SELECT s.TaiKhoanId, CASE WHEN v.Diem < 0 THEN 'TRU' ELSE 'CONG' END, 'KETQUA_SAO', s.SoViecSao, ABS(v.Diem)
    FROM #sl s JOIN @saoKQ a ON a.Sao = FLOOR(s.SaoKQTB) LEFT JOIN @saoKQ b ON b.Sao = a.Sao + 1
    CROSS APPLY (SELECT CAST(ROUND(a.Diem + (s.SaoKQTB - a.Sao) * (ISNULL(b.Diem, a.Diem) - a.Diem), 2) AS decimal(9,2)) Diem) v
    WHERE s.SoViecSao > 0;

    /* Chấm tay trong tháng: CONG/TRU (áp trần theo tiêu chí), MIEN (hoàn điểm trừ), PL (Phụ lục I), LIET */
    CREATE TABLE #m (TaiKhoanId uniqueidentifier, Loai varchar(10), TieuChi varchar(30), SoLan int, Diem decimal(9,2));
    INSERT INTO #m SELECT m.TaiKhoanId, m.Loai, m.TieuChi, SUM(m.SoLan), SUM(m.Diem) FROM dbo.HR_DIEMTHANG_CHAMTAY m JOIN #ng n ON n.TaiKhoanId = m.TaiKhoanId
    WHERE m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0 GROUP BY m.TaiKhoanId, m.Loai, m.TieuChi;
    INSERT INTO #d
    SELECT m.TaiKhoanId, CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END, m.TieuChi, m.SoLan,
           CASE WHEN t.TranDiem IS NOT NULL AND ABS(m.Diem) > t.TranDiem THEN t.TranDiem ELSE ABS(m.Diem) END
    FROM #m m LEFT JOIN @tc t ON t.Ma = m.TieuChi AND t.Nhom = CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END
    WHERE m.Loai IN ('CONG','TRU');
    -- miễn trừ: giảm điểm trừ tự động của tiêu chí tương ứng (không âm)
    UPDATE d SET Diem = CASE WHEN d.Diem - m.Diem < 0 THEN 0 ELSE d.Diem - m.Diem END
    FROM #d d JOIN #m m ON m.TaiKhoanId = d.TaiKhoanId AND m.Loai = 'MIEN' AND m.TieuChi = d.Ma AND d.Nhom = 'TRU';

    /* Điều chỉnh của lãnh đạo phòng (đang áp dụng): ghi đè điểm từng tiêu chí; giữ số hệ thống tính trong cột Goc */
    CREATE TABLE #dc (TaiKhoanId uniqueidentifier, Truong varchar(60), GiaTri decimal(14,2), Nguoi varchar(256), Ngay datetime, LyDo nvarchar(1000));
    INSERT INTO #dc SELECT c.TaiKhoanId, c.Truong, c.GiaTriMoi, c.NguoiSua, c.NgaySua, c.LyDo FROM dbo.HR_DIEMTHANG_DIEUCHINH c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
    WHERE c.Nam = @iNam AND c.Thang = @iThang AND c.TrangThai = 1;
    ALTER TABLE #d ADD Goc decimal(9,2) NULL;
    UPDATE #d SET Goc = Diem;
    INSERT INTO #d (TaiKhoanId, Nhom, Ma, SoLan, Diem, Goc)
    SELECT c.TaiKhoanId, PARSENAME(REPLACE(c.Truong, ':', '.'), 2), PARSENAME(REPLACE(c.Truong, ':', '.'), 1), 0, 0, 0
    FROM #dc c WHERE c.Truong LIKE 'TC:%' AND NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = c.TaiKhoanId AND 'TC:' + d.Nhom + ':' + d.Ma = c.Truong);
    UPDATE d SET Diem = ABS(c.GiaTri) FROM #d d JOIN #dc c ON c.TaiKhoanId = d.TaiKhoanId AND c.Truong = 'TC:' + d.Nhom + ':' + d.Ma;

    /* Phụ lục I: tự động từ bảng chấm công (nghỉ phép) khi có dữ liệu và quản lý chưa chấm tiêu chí này */
    CREATE TABLE #pl (TaiKhoanId uniqueidentifier, TieuChi varchar(30), Diem decimal(9,2));
    INSERT INTO #pl SELECT m.TaiKhoanId, m.TieuChi, m.Diem FROM #m m WHERE m.Loai = 'PL';
    DECLARE @plNghiCong decimal(9,2) = 4, @plNghiTru decimal(9,2) = 5;
    SELECT @plNghiCong = ISNULL(TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)),4), @plNghiTru = ISNULL(TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)),5)
    FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = 'PL_NGHIPHEP';
    INSERT INTO #pl
    SELECT s.TaiKhoanId, 'PL_NGHIPHEP', CASE WHEN s.NgayNghi = 0 THEN @plNghiCong WHEN s.NgayNghi > 1 THEN -@plNghiTru * CEILING(s.NgayNghi - 1) ELSE 0 END
    FROM #sl s WHERE s.NgayNghi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #m m WHERE m.TaiKhoanId = s.TaiKhoanId AND m.Loai = 'PL' AND m.TieuChi = 'PL_NGHIPHEP');

    /* Giờ công trong tháng theo dự án (chỉ giờ đã duyệt nếu cấu hình) */
    -- 06/12/2026: GioQD = giờ × hệ số sao Độ khó của việc (chưa chấm = ×1) — dùng tính điểm tích luỹ; GioCong vẫn là giờ thật
    CREATE TABLE #gio (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Gio decimal(12,2), GioQD decimal(12,2));
    INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD)
    SELECT n.TaiKhoanId, c.DuAnId, SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))),
           ROUND(SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2)) * ISNULL(h.HeSo, 1)), 2)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
    LEFT JOIN dbo.DUAN_CONGVIEC_SAO sk ON sk.CongViecId = c.Id AND @saoBat = 1
    LEFT JOIN @saoDK h ON h.Sao = sk.DoKho
    JOIN #ng n ON n.UserName = d.NguoiTao
    WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
      AND (@chiDuyet = 0 OR d.DuyetGio = 1)
    GROUP BY n.TaiKhoanId, c.DuAnId;

    /* Tổng hợp */
    CREATE TABLE #kq (TaiKhoanId uniqueidentifier PRIMARY KEY, Cong decimal(9,2), Tru decimal(9,2), PL decimal(9,2), Diem decimal(9,2), XepLoai varchar(2), Liet bit, SoViec int, Gio decimal(12,2), HeSo decimal(9,4), TichLuy decimal(14,2), ChiTiet nvarchar(max), GioQD decimal(12,2) NULL);
    INSERT INTO #kq (TaiKhoanId, Cong, Tru, PL, Liet, SoViec, Gio, GioQD)
    SELECT n.TaiKhoanId,
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'CONG'), 0),
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'TRU'), 0),
        ISNULL((SELECT SUM(Diem) FROM #pl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        CASE WHEN EXISTS (SELECT 1 FROM #m WHERE TaiKhoanId = n.TaiKhoanId AND Loai = 'LIET') THEN 1 ELSE 0 END,
        ISNULL((SELECT SoViec FROM #sl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(Gio) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(GioQD) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0)
    FROM #ng n;
    -- điều chỉnh giờ công tính tích luỹ: chia lại theo tỷ lệ giờ từng dự án
    ALTER TABLE #kq ADD GioGoc decimal(12,2) NULL, DiemGocTinh decimal(9,2) NULL;
    UPDATE #kq SET GioGoc = Gio;
    UPDATE k SET Gio = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'GIOCONG';
    UPDATE #kq SET GioQD = CASE WHEN GioGoc > 0 THEN ROUND(GioQD * Gio / GioGoc, 2) ELSE Gio END WHERE Gio <> GioGoc;
    UPDATE g SET Gio = ROUND(g.Gio * k.Gio / NULLIF(k.GioGoc, 0), 2), GioQD = ROUND(g.GioQD * k.Gio / NULLIF(k.GioGoc, 0), 2) FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId WHERE k.Gio <> k.GioGoc AND k.GioGoc > 0;
    -- phần cộng (tiêu chí cộng + Phụ lục dương) chung trần tranCong; Phụ lục âm trừ thẳng
    UPDATE #kq SET Diem = @goc
        + CASE WHEN Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END > @tranCong THEN @tranCong ELSE Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END END
        - Tru + CASE WHEN PL < 0 THEN PL ELSE 0 END;
    UPDATE #kq SET Diem = CASE WHEN Diem < @min THEN @min ELSE Diem END;
    -- điều chỉnh điểm cuối tháng (ghi đè sau cùng)
    UPDATE #kq SET DiemGocTinh = Diem;
    UPDATE k SET Diem = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'DIEM';
    UPDATE k SET XepLoai = CASE WHEN k.Liet = 1 THEN 'F' ELSE x.ma END
    FROM #kq k OUTER APPLY (SELECT TOP 1 ma FROM OPENJSON(@js,'$.xepLoai') WITH (tu decimal(9,2), ma varchar(2)) WHERE k.Diem >= tu ORDER BY tu DESC) x;
    UPDATE #kq SET HeSo = CASE WHEN @nhan = 1 THEN Diem / 100.0 ELSE 1 END;
    UPDATE #kq SET TichLuy = ROUND(GioQD * @dmg * HeSo, 2);
    UPDATE k SET ChiTiet = (SELECT
            JSON_QUERY((SELECT Nhom, Ma, SoLan, Diem, Goc, CAST(CASE WHEN EXISTS (SELECT 1 FROM #dc c WHERE c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'TC:' + #d.Nhom + ':' + #d.Ma) THEN 1 ELSE 0 END AS bit) DaSua
                        FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND (Diem <> 0 OR SoLan <> 0 OR Goc <> 0) FOR JSON PATH)) AS TieuChi,
            JSON_QUERY((SELECT Truong, GiaTri, Nguoi, Ngay, LyDo FROM #dc WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS DieuChinh,
            k.GioGoc, k.DiemGocTinh, k.GioQD,
            JSON_QUERY((SELECT TieuChi, Diem FROM #pl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS PhuLuc,
            JSON_QUERY((SELECT SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet, SoViecSao, SaoKQTB FROM #sl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS SoLieu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM #kq k;

    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        MERGE dbo.HR_DIEMTHANG AS t
        USING #kq AS s ON t.TaiKhoanId = s.TaiKhoanId AND t.Nam = @iNam AND t.Thang = @iThang
        WHEN MATCHED AND t.TrangThai = 0 THEN UPDATE SET CauHinhId = @chId, PhienBan = @pb, DiemGoc = @goc, DiemCong = s.Cong, DiemTru = s.Tru, DiemPhuLuc = s.PL, Diem = s.Diem,
             XepLoai = s.XepLoai, DiemLiet = s.Liet, SoViecHT = s.SoViec, GioCong = s.Gio, HeSo = s.HeSo, DiemTichLuy = s.TichLuy, ChiTietJson = s.ChiTiet, NgayTinh = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Id, TaiKhoanId, Nam, Thang, CauHinhId, PhienBan, DiemGoc, DiemCong, DiemTru, DiemPhuLuc, Diem, XepLoai, DiemLiet, SoViecHT, GioCong, HeSo, DiemTichLuy, ChiTietJson, TrangThai, NgayTinh)
             VALUES (NEWID(), s.TaiKhoanId, @iNam, @iThang, @chId, @pb, @goc, s.Cong, s.Tru, s.PL, s.Diem, s.XepLoai, s.Liet, s.SoViec, s.Gio, s.HeSo, s.TichLuy, s.ChiTiet, 0, GETDATE());
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN #kq k ON k.TaiKhoanId = d.TaiKhoanId
        WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        INSERT INTO dbo.HR_DIEMTHANG_DUAN (DiemThangId, DuAnId, GioCong, DiemTichLuy)
        SELECT d.Id, g.DuAnId, g.Gio, ROUND(g.GioQD * @dmg * k.HeSo, 2)
        FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = g.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        COMMIT;
    END
    SELECT k.TaiKhoanId, n.UserName, k.Cong DiemCong, k.Tru DiemTru, k.PL DiemPhuLuc, k.Diem, k.XepLoai, k.Liet DiemLiet, k.SoViec, k.Gio GioCong, k.HeSo, k.TichLuy DiemTichLuy, k.ChiTiet ChiTietJson
    FROM #kq k JOIN #ng n ON n.TaiKhoanId = k.TaiKhoanId ORDER BY k.Diem DESC;
END
GO

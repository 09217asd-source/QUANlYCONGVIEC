/* =====================================================================================================================
   13/12/2026 — ĐỐI TƯỢNG CHI PHÍ — Đợt D gọn: DỰ ÁN TIỀM NĂNG + SẢN PHẨM (chủ dự án chọn «D gọn: dự án tiềm năng» 13/12)
   Dữ liệu PROD lúc làm: KH_COHOI 0 dòng, chưa có danh mục sản phẩm → không dựa vào màn Cơ hội.
   1) Dự án tiềm năng (đang xúc tiến, chưa ký): Kế toán / chủ trì đánh dấu một dự án là TIEMNANG. Trong bộ phân bổ Đợt C (sp_DUAN_PhanBoTT_Tinh):
        · TIEMNANG / HUY → mọi lương + chi phí của dự án vào quỹ «Kinh doanh – xúc tiến» (XUCTIEN), dự án không nhận phân bổ;
        · DAKY (đã ký) không có dự án đích / đích = chính nó → dự án thành hợp đồng bình thường (chi phí trực tiếp);
        · DAKY có dự án đích khác (ký thành hợp đồng ở dự án khác) → chi phí xúc tiến chuyển về dự án hợp đồng đó (GAN).
        Tháng đã chốt giữ nguyên ảnh chụp — muốn đưa chi phí xúc tiến tháng cũ vào hợp đồng thì mở chốt tháng đó rồi chốt lại.
   2) Sản phẩm: danh mục DM_DUAN_SANPHAM + gắn hợp đồng ↔ sản phẩm (DUAN_SANPHAM_HD); việc chung gán trung tâm «Phát triển sản phẩm»
      chọn thêm sản phẩm (DUAN_CONGVIEC_DOITUONG.SanPhamMa) → quỹ riêng «Sản phẩm · …» chỉ phân bổ vào hợp đồng dùng sản phẩm đó
      (tháng không có hợp đồng nào như vậy nhận phân bổ thì vào mọi dự án nhận theo giờ, như cũ).
   sp_DUAN_DoiTuongCP_D (@iLenh, @iJson, @iNguoi → JSON) qua /ChamCongNhanVien/ChamNhanhApi/dtd-*:
     dtd-ds · dtd-tn-luu {DuAnId, TrangThai TIEMNANG|DAKY|HUY, DichDuAnId, GhiChu} · dtd-tn-xoa {DuAnId}
     dtd-sp-luu {Ma, TenGoi, IsActived} · dtd-sp-gan {DuAnId, SanPhamMa, Bo} · dtd-sp-viec {CongViecId, SanPhamMa}
   Quyền: Xem = ceo / Xem «Kế toán · Định mức chi phí dự án» / Xem «Dự án · Đối tượng chi phí»; Sửa = ceo / Sửa «Kế toán · Định mức chi phí dự án»
          (dtd-tn-luu thêm: người chủ trì của dự án đó). Mọi thay đổi ghi DUAN_DTD_LS (dữ liệu cũ + mới).
   Chạy: DEV 13/12/2026 (md5 sp_DUAN_DoiTuongCP_D AE10B9C1 · sp_DUAN_PhanBoTT_Tinh 4C41B086 · sp_DUAN_PhanBoTT 98DF75B1; thử 14 ca lỗi / quyền đạt, đã dọn bảng)
        · PROD ✓ 13/12/2026 khuya (chủ dự án «Chạy PROD»; md5 3/3 khớp DEV; pbt-thang T10 1,1 s · T11 2,4 s lệch 0; bảng mới 0 dòng). Trước đó đã thử chỉ đọc trên PROD (thủ tục tạm + bảng tạm): T10 chưa đánh dấu gì = Đợt C (1.385 tr, lệch 0); giả lập tiềm năng / đã ký / sản phẩm gắn hợp đồng đều lệch 0.
   Phục hồi: chạy lại duan_doituong_chiphi_dotC_13-12.sql (đưa sp_DUAN_PhanBoTT_Tinh / sp_DUAN_PhanBoTT về bản C);
             DROP PROCEDURE dbo.sp_DUAN_DoiTuongCP_D; ALTER TABLE dbo.DUAN_CONGVIEC_DOITUONG DROP COLUMN SanPhamMa;
             DROP TABLE dbo.DUAN_DTD_LS, dbo.DUAN_SANPHAM_HD, dbo.DM_DUAN_SANPHAM, dbo.DUAN_TIEMNANG.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_TIEMNANG') IS NULL
CREATE TABLE dbo.DUAN_TIEMNANG (
    DuAnId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_TIEMNANG PRIMARY KEY,
    TrangThai  VARCHAR(10) NOT NULL CONSTRAINT CK_DUAN_TIEMNANG_TT CHECK (TrangThai IN ('TIEMNANG', 'DAKY', 'HUY')),
    DichDuAnId UNIQUEIDENTIFIER NULL,
    GhiChu     NVARCHAR(500) NULL,
    NguoiTao   NVARCHAR(256) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_DUAN_TIEMNANG_NT DEFAULT GETDATE(),
    NguoiSua   NVARCHAR(256) NULL, NgaySua DATETIME NULL);
GO
IF OBJECT_ID('dbo.DM_DUAN_SANPHAM') IS NULL
CREATE TABLE dbo.DM_DUAN_SANPHAM (
    Ma        VARCHAR(16) NOT NULL CONSTRAINT PK_DM_DUAN_SANPHAM PRIMARY KEY,
    TenGoi    NVARCHAR(200) NOT NULL,
    IsActived BIT NOT NULL CONSTRAINT DF_DM_DUAN_SANPHAM_A DEFAULT 1,
    ThuTu     INT NOT NULL CONSTRAINT DF_DM_DUAN_SANPHAM_TT DEFAULT 100,
    NguoiTao  NVARCHAR(256) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_DM_DUAN_SANPHAM_N DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_SANPHAM_HD') IS NULL
CREATE TABLE dbo.DUAN_SANPHAM_HD (
    DuAnId    UNIQUEIDENTIFIER NOT NULL,
    SanPhamMa VARCHAR(16) NOT NULL,
    NguoiTao  NVARCHAR(256) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_DUAN_SANPHAM_HD_N DEFAULT GETDATE(),
    CONSTRAINT PK_DUAN_SANPHAM_HD PRIMARY KEY (DuAnId, SanPhamMa));
GO
IF OBJECT_ID('dbo.DUAN_DTD_LS') IS NULL
CREATE TABLE dbo.DUAN_DTD_LS (
    Id        BIGINT IDENTITY(1,1) CONSTRAINT PK_DUAN_DTD_LS PRIMARY KEY,
    Lenh      VARCHAR(20) NOT NULL,
    Khoa      NVARCHAR(100) NULL,
    DuLieuCu  NVARCHAR(MAX) NULL,
    DuLieuMoi NVARCHAR(MAX) NULL,
    Nguoi     NVARCHAR(256) NULL,
    Ngay      DATETIME NOT NULL CONSTRAINT DF_DUAN_DTD_LS_N DEFAULT GETDATE());
GO
IF COL_LENGTH('dbo.DUAN_CONGVIEC_DOITUONG', 'SanPhamMa') IS NULL
    ALTER TABLE dbo.DUAN_CONGVIEC_DOITUONG ADD SanPhamMa VARCHAR(16) NULL;
GO
/* ---------- quản lý dự án tiềm năng + sản phẩm ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DoiTuongCP_D
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0) THROW 52801, N'Chưa đăng nhập.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;
    DECLARE @laCeo BIT = CASE WHEN @u = 'ceo' OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @qKt INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'ketoan_dinhmucchiphicontroller'), @qCn INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'duan_doituongchiphicontroller');
    DECLARE @xem BIT = CASE WHEN @laCeo = 1 OR @qKt & 1 = 1 OR @qCn & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @sua BIT = CASE WHEN @laCeo = 1 OR @qKt & 4 = 4 THEN 1 ELSE 0 END;
    DECLARE @duAn UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
    DECLARE @chuTri BIT = CASE WHEN @duAn IS NOT NULL AND ISNULL(dbo.fn_DUAN_LaChuTri(@u, @duAn), 0) = 1 THEN 1 ELSE 0 END;

    IF @iLenh = 'dtd-ds'
    BEGIN
        IF @xem = 0 THROW 52830, N'Cần quyền Xem «Kế toán · Định mức chi phí dự án» hoặc «Dự án · Đối tượng chi phí».', 1;
        SELECT @kq = (SELECT Quyen = JSON_QUERY((SELECT @xem Xem, @sua Sua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            TiemNang = (SELECT CAST(t.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, t.TrangThai, CAST(t.DichDuAnId AS VARCHAR(36)) DichDuAnId,
                               DichMa = dd.MaDuAn, DichTen = dd.TenDuAn, t.GhiChu, NguoiSua = ISNULL(t.NguoiSua, t.NguoiTao), NgaySua = ISNULL(t.NgaySua, t.NgayTao),
                               Gio = (SELECT SUM(ct.SoGioCong) FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0
                                      WHERE cv.DuAnId = t.DuAnId AND ISNULL(cv.IsDeleted, 0) = 0)
                        FROM dbo.DUAN_TIEMNANG t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId LEFT JOIN dbo.DUAN_QUANLYDUAN dd ON dd.Id = t.DichDuAnId
                        ORDER BY CASE t.TrangThai WHEN 'TIEMNANG' THEN 0 WHEN 'DAKY' THEN 1 ELSE 2 END, ISNULL(t.NgaySua, t.NgayTao) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            SanPham = (SELECT s.Ma, s.TenGoi, s.IsActived, s.ThuTu,
                              HopDong = (SELECT CAST(h.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_SANPHAM_HD h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId
                                         WHERE h.SanPhamMa = s.Ma ORDER BY d.MaDuAn FOR JSON PATH),
                              SoViec = (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_DOITUONG x WHERE x.SanPhamMa = s.Ma)
                       FROM dbo.DM_DUAN_SANPHAM s ORDER BY s.IsActived DESC, s.ThuTu, s.TenGoi FOR JSON PATH, INCLUDE_NULL_VALUES),
            ViecSanPham = (SELECT TOP 200 CAST(x.CongViecId AS VARCHAR(36)) CongViecId, cv.TenCongViec, x.SanPhamMa, da.MaDuAn DuAnChung
                           FROM dbo.DUAN_CONGVIEC_DOITUONG x JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = x.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = cv.DuAnId
                           WHERE x.TrungTamMa = 'SANPHAM' ORDER BY CASE WHEN x.SanPhamMa IS NULL THEN 0 ELSE 1 END, cv.TenCongViec FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh IN ('dtd-tn-luu', 'dtd-tn-xoa')
    BEGIN
        IF @sua = 0 AND @chuTri = 0 THROW 52831, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án» hoặc là người chủ trì dự án.', 1;
        IF @duAn IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @duAn AND ISNULL(IsDeleted, 0) = 0) THROW 52832, N'Không tìm thấy dự án.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO WHERE DuAnId = @duAn AND LaNoiBo = 1) THROW 52833, N'Dự án nội bộ / dự án chung không đánh dấu tiềm năng — dùng trung tâm «Kinh doanh – xúc tiến».', 1;
        DECLARE @cu NVARCHAR(MAX) = (SELECT TrangThai, CAST(DichDuAnId AS VARCHAR(36)) DichDuAnId, GhiChu FROM dbo.DUAN_TIEMNANG WHERE DuAnId = @duAn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @iLenh = 'dtd-tn-xoa'
        BEGIN
            BEGIN TRAN;
            DELETE dbo.DUAN_TIEMNANG WHERE DuAnId = @duAn;
            INSERT dbo.DUAN_DTD_LS (Lenh, Khoa, DuLieuCu, Nguoi) VALUES (@iLenh, CAST(@duAn AS VARCHAR(36)), @cu, @u);
            COMMIT;
            SELECT '{"Ok":1}'; RETURN;
        END
        DECLARE @tt VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.TrangThai'), 'TIEMNANG')), @dich UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DichDuAnId') AS UNIQUEIDENTIFIER),
                @gc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GhiChu'))), N'');
        IF @tt NOT IN ('TIEMNANG', 'DAKY', 'HUY') THROW 52834, N'Trạng thái không hợp lệ.', 1;
        IF @tt <> 'DAKY' SET @dich = NULL;
        IF @dich = @duAn SET @dich = NULL;
        IF @dich IS NOT NULL AND (NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @dich AND ISNULL(IsDeleted, 0) = 0)
                                  OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO WHERE DuAnId = @dich AND LaNoiBo = 1)
                                  OR EXISTS (SELECT 1 FROM dbo.DUAN_TIEMNANG WHERE DuAnId = @dich AND (TrangThai <> 'DAKY' OR DichDuAnId IS NOT NULL)))
            THROW 52835, N'Dự án hợp đồng đích phải là dự án có hợp đồng (không nội bộ, không còn tiềm năng, không chuyển tiếp sang dự án khác).', 1;
        IF @dich IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_TIEMNANG WHERE DichDuAnId = @duAn)
            THROW 52841, N'Đã có dự án tiềm năng chuyển chi phí về dự án này — không chuyển tiếp tiếp sang dự án khác.', 1;
        BEGIN TRAN;
        MERGE dbo.DUAN_TIEMNANG AS t USING (SELECT @duAn DuAnId) s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET TrangThai = @tt, DichDuAnId = @dich, GhiChu = @gc, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, TrangThai, DichDuAnId, GhiChu, NguoiTao) VALUES (@duAn, @tt, @dich, @gc, @u);
        INSERT dbo.DUAN_DTD_LS (Lenh, Khoa, DuLieuCu, DuLieuMoi, Nguoi)
        VALUES (@iLenh, CAST(@duAn AS VARCHAR(36)), @cu, (SELECT @tt TrangThai, CAST(@dich AS VARCHAR(36)) DichDuAnId, @gc GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u);
        COMMIT;
        SELECT '{"Ok":1}'; RETURN;
    END

    IF @iLenh NOT IN ('dtd-sp-luu', 'dtd-sp-gan', 'dtd-sp-viec') THROW 52811, N'Lệnh không hợp lệ.', 1;
    IF @sua = 0 THROW 52836, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
    DECLARE @ma VARCHAR(16) = UPPER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, CASE WHEN @iLenh = 'dtd-sp-luu' THEN '$.Ma' ELSE '$.SanPhamMa' END), ''))));
    IF @iLenh = 'dtd-sp-luu'
    BEGIN
        DECLARE @ten NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TenGoi'))), N''), @act BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.IsActived') AS BIT), 1);
        IF @ma = '' OR @ma LIKE '%[^A-Z0-9_-]%' THROW 52837, N'Mã sản phẩm chỉ gồm chữ không dấu, số, «-», «_» (tối đa 16 ký tự).', 1;
        IF @ten IS NULL THROW 52838, N'Nhập tên sản phẩm.', 1;
        DECLARE @spCu NVARCHAR(MAX) = (SELECT TenGoi, IsActived FROM dbo.DM_DUAN_SANPHAM WHERE Ma = @ma FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRAN;
        MERGE dbo.DM_DUAN_SANPHAM AS t USING (SELECT @ma Ma) s ON t.Ma = s.Ma
        WHEN MATCHED THEN UPDATE SET TenGoi = @ten, IsActived = @act
        WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, IsActived, NguoiTao) VALUES (@ma, @ten, @act, @u);
        INSERT dbo.DUAN_DTD_LS (Lenh, Khoa, DuLieuCu, DuLieuMoi, Nguoi) VALUES (@iLenh, @ma, @spCu, (SELECT @ten TenGoi, @act IsActived FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u);
        COMMIT;
        SELECT '{"Ok":1}'; RETURN;
    END
    IF @ma <> '' AND NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_SANPHAM WHERE Ma = @ma) THROW 52839, N'Không có sản phẩm này.', 1;
    IF @iLenh = 'dtd-sp-gan'
    BEGIN
        IF @ma = '' THROW 52839, N'Chọn sản phẩm.', 1;
        IF @duAn IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @duAn AND ISNULL(IsDeleted, 0) = 0) THROW 52832, N'Không tìm thấy dự án.', 1;
        DECLARE @bo BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Bo') AS BIT), 0);
        BEGIN TRAN;
        IF @bo = 1 DELETE dbo.DUAN_SANPHAM_HD WHERE DuAnId = @duAn AND SanPhamMa = @ma;
        ELSE IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_SANPHAM_HD WHERE DuAnId = @duAn AND SanPhamMa = @ma)
            INSERT dbo.DUAN_SANPHAM_HD (DuAnId, SanPhamMa, NguoiTao) VALUES (@duAn, @ma, @u);
        INSERT dbo.DUAN_DTD_LS (Lenh, Khoa, DuLieuMoi, Nguoi) VALUES (@iLenh, @ma + '|' + CAST(@duAn AS VARCHAR(36)), CASE WHEN @bo = 1 THEN N'{"Bo":1}' ELSE N'{"Gan":1}' END, @u);
        COMMIT;
        SELECT '{"Ok":1}'; RETURN;
    END
    /* dtd-sp-viec: chọn sản phẩm cho việc đã gán trung tâm «Phát triển sản phẩm» (SanPhamMa rỗng = bỏ chọn) */
    DECLARE @cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.CongViecId') AS UNIQUEIDENTIFIER);
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG WHERE CongViecId = @cv AND TrungTamMa = 'SANPHAM')
        THROW 52840, N'Việc này chưa gán trung tâm «Phát triển sản phẩm».', 1;
    BEGIN TRAN;
    INSERT dbo.DUAN_DTD_LS (Lenh, Khoa, DuLieuCu, DuLieuMoi, Nguoi)
    SELECT @iLenh, CAST(@cv AS VARCHAR(36)), SanPhamMa, NULLIF(@ma, ''), @u FROM dbo.DUAN_CONGVIEC_DOITUONG WHERE CongViecId = @cv;
    UPDATE dbo.DUAN_CONGVIEC_DOITUONG SET SanPhamMa = NULLIF(@ma, '') WHERE CongViecId = @cv;
    COMMIT;
    SELECT '{"Ok":1}';
END
GO
/* ---------- Đợt D: bộ phân bổ Đợt C có thêm dự án tiềm năng + quỹ theo sản phẩm (bản sửa từ duan_doituong_chiphi_dotC_13-12.sql) ---------- */
/* ---------- tính một tháng vào bảng tạm #ptt_kq của nơi gọi ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PhanBoTT_Tinh
    @iNam INT, @iThang INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @d1 DATE = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @d2 DATE = EOMONTH(@d1);
    /* 1) lương theo người × dự án: tháng đã khoá đọc bảng ghi nhận; còn lại tính như màn «Lương → chi phí dự án» */
    CREATE TABLE #ptt_l (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(10), SoGio FLOAT, ChiPhi DECIMAL(18,0));
    IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0 AND IsKhoa = 1)
        INSERT #ptt_l SELECT NhanSuId, DuAnId, Loai, SoGio, ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @iNam AND Thang = @iThang AND IsDeleted = 0;
    ELSE
    BEGIN
        CREATE TABLE #lda_ng (NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(255), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), Loai VARCHAR(10), SoGio FLOAT, DonGiaGio DECIMAL(18,2), ChiPhi DECIMAL(18,0), Nguon VARCHAR(20));
        CREATE TABLE #lda_kq (Nam INT, Thang INT, TrangThai VARCHAR(10), TrangThaiCu VARCHAR(10), KetQua VARCHAR(20), TongDuAn DECIMAL(18,0), TongDuAnCu DECIMAL(18,0),
                              TongBench DECIMAL(18,0), SoDuAn INT, SoNguoi INT, ThangDonGia VARCHAR(10), DaKhoa BIT);
        EXEC dbo.sp_DUAN_LuongDuAn_GhiNhan @iNam = @iNam, @iThang = @iThang, @iGhi = 0;
        INSERT #ptt_l SELECT NhanSuId, DuAnId, Loai, SoGio, ChiPhi FROM #lda_ng;
        UPDATE #ptt_kq_tt SET LuongTrangThai = (SELECT TOP 1 TrangThai FROM #lda_kq);
    END
    DELETE #ptt_l WHERE ISNULL(ChiPhi, 0) = 0;

    /* dự án nội bộ: có trung tâm / giỏ chung */
    CREATE TABLE #ptt_nb (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, TrungTamMa VARCHAR(20));
    INSERT #ptt_nb SELECT DuAnId, TrungTamMa FROM dbo.DUAN_QUANTRI_CO WHERE LaNoiBo = 1;

    /* 2) lương ở giỏ chung → tách theo giờ từng việc của từng người trong tháng */
    CREATE TABLE #ptt_gv (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, DichDuAn UNIQUEIDENTIFIER, DichTT VARCHAR(20), Gio FLOAT);
    INSERT #ptt_gv
    SELECT tk.NhanSuId, cv.DuAnId, dt.DuAnId, CASE WHEN dt.TrungTamMa = 'SANPHAM' AND dt.SanPhamMa IS NOT NULL THEN 'SP:' + dt.SanPhamMa ELSE dt.TrungTamMa END, SUM(ct.SoGioCong)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    JOIN #ptt_nb nb ON nb.DuAnId = cv.DuAnId AND nb.TrungTamMa IS NULL
    JOIN (SELECT UserName, MAX(CAST(NhanSuId AS VARCHAR(36))) NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() WHERE NhanSuId IS NOT NULL GROUP BY UserName) tk0 ON tk0.UserName = ct.NguoiTao
    CROSS APPLY (SELECT CAST(tk0.NhanSuId AS UNIQUEIDENTIFIER) NhanSuId) tk
    LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG dt ON dt.CongViecId = cv.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @d1 AND ct.NgayHoanThanh < DATEADD(DAY, 1, @d2)
    GROUP BY tk.NhanSuId, cv.DuAnId, dt.DuAnId, CASE WHEN dt.TrungTamMa = 'SANPHAM' AND dt.SanPhamMa IS NOT NULL THEN 'SP:' + dt.SanPhamMa ELSE dt.TrungTamMa END;
    /* bỏ đích là dự án vừa thành nội bộ */
    UPDATE g SET DichDuAn = NULL FROM #ptt_gv g WHERE g.DichDuAn IN (SELECT DuAnId FROM #ptt_nb);

    /* phần rã chi tiết (trước khi gộp): Loai, DuAnId, Nguon, LaLuong, ChiPhi (thập phân), Gio, NhanSuId */
    CREATE TABLE #ptt_r (Loai VARCHAR(10), DuAnId UNIQUEIDENTIFIER, Nguon VARCHAR(20), LaLuong BIT, ChiPhi DECIMAL(24,6), Gio FLOAT, NhanSuId UNIQUEIDENTIFIER);
    -- lương ngoài giờ khai báo (BENCH) / không dự án
    INSERT #ptt_r SELECT 'POOL', NULL, 'NGOAIGIO', 1, l.ChiPhi, l.SoGio, l.NhanSuId FROM #ptt_l l WHERE l.Loai <> 'DUAN' OR l.DuAnId IS NULL;
    -- dự án có hợp đồng
    INSERT #ptt_r SELECT 'TRUCTIEP', l.DuAnId, NULL, 1, l.ChiPhi, l.SoGio, l.NhanSuId FROM #ptt_l l
    WHERE l.Loai = 'DUAN' AND l.DuAnId IS NOT NULL AND l.DuAnId NOT IN (SELECT DuAnId FROM #ptt_nb);
    -- nội bộ gắn trung tâm
    INSERT #ptt_r SELECT 'POOL', NULL, nb.TrungTamMa, 1, l.ChiPhi, l.SoGio, l.NhanSuId FROM #ptt_l l JOIN #ptt_nb nb ON nb.DuAnId = l.DuAnId AND nb.TrungTamMa IS NOT NULL
    WHERE l.Loai = 'DUAN';
    -- giỏ chung: theo tỷ lệ giờ việc của chính người đó trong dự án đó
    ;WITH tong AS (SELECT NhanSuId, DuAnId, SUM(Gio) G FROM #ptt_gv GROUP BY NhanSuId, DuAnId)
    INSERT #ptt_r
    SELECT CASE WHEN g.DichDuAn IS NOT NULL THEN 'GAN' ELSE 'POOL' END, g.DichDuAn,
           CASE WHEN g.DichDuAn IS NOT NULL THEN NULL WHEN g.DichTT IS NOT NULL THEN g.DichTT ELSE 'CHUAGAN' END,
           1, l.ChiPhi * g.Gio / t.G, l.SoGio * g.Gio / t.G, l.NhanSuId
    FROM #ptt_l l JOIN #ptt_nb nb ON nb.DuAnId = l.DuAnId AND nb.TrungTamMa IS NULL
    JOIN tong t ON t.NhanSuId = l.NhanSuId AND t.DuAnId = l.DuAnId AND t.G > 0
    JOIN #ptt_gv g ON g.NhanSuId = l.NhanSuId AND g.DuAnId = l.DuAnId
    WHERE l.Loai = 'DUAN';
    -- giỏ chung mà người đó không có dòng giờ đọc được (không có tài khoản ↔ hồ sơ…) → chưa gán
    INSERT #ptt_r SELECT 'POOL', NULL, 'CHUAGAN', 1, l.ChiPhi, l.SoGio, l.NhanSuId
    FROM #ptt_l l JOIN #ptt_nb nb ON nb.DuAnId = l.DuAnId AND nb.TrungTamMa IS NULL
    WHERE l.Loai = 'DUAN' AND NOT EXISTS (SELECT 1 FROM #ptt_gv g WHERE g.NhanSuId = l.NhanSuId AND g.DuAnId = l.DuAnId);

    /* 3) chi phí khác (một nguồn fn_DUAN_ChiPhiThucTe) */
    SELECT f.DuAnId, SUM(f.SoTien) SoTien INTO #ptt_k FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f WHERE f.TinhVao = 1 GROUP BY f.DuAnId OPTION (MAXRECURSION 1000);
    INSERT #ptt_r SELECT 'KHAC', k.DuAnId, NULL, 0, k.SoTien, NULL, NULL FROM #ptt_k k WHERE k.DuAnId IS NOT NULL AND k.DuAnId NOT IN (SELECT DuAnId FROM #ptt_nb);
    INSERT #ptt_r SELECT 'POOL', NULL, ISNULL(nb.TrungTamMa, 'KHACCHUNG'), 0, k.SoTien, NULL, NULL
    FROM #ptt_k k LEFT JOIN #ptt_nb nb ON nb.DuAnId = k.DuAnId WHERE k.DuAnId IS NULL OR nb.DuAnId IS NOT NULL;

    /* 4) thu thực tế tháng */
    INSERT #ptt_r SELECT 'THU', t.DuAnId, NULL, 0, SUM(ISNULL(t.TongThu, 0)), NULL, NULL
    FROM dbo.TAICHINH_QUANLYTHU t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.DuAnId IS NOT NULL AND t.DuAnId NOT IN (SELECT DuAnId FROM #ptt_nb)
      AND COALESCE(t.NgayChungTu, t.NgayTao) >= @d1 AND COALESCE(t.NgayChungTu, t.NgayTao) < DATEADD(DAY, 1, @d2)
    GROUP BY t.DuAnId;

    /* 4b) Đợt D — dự án tiềm năng (đang xúc tiến): chưa ký / huỷ → mọi chi phí vào quỹ XUCTIEN; đã ký sang dự án hợp đồng khác → chuyển về dự án đó */
    CREATE TABLE #ptt_tn (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), DichDuAnId UNIQUEIDENTIFIER);
    INSERT #ptt_tn SELECT DuAnId, TrangThai, DichDuAnId FROM dbo.DUAN_TIEMNANG;
    UPDATE r SET Loai = CASE WHEN r.Loai = 'THU' THEN 'THU' ELSE 'POOL' END, Nguon = CASE WHEN r.Loai = 'THU' THEN NULL ELSE 'XUCTIEN' END,
                 DuAnId = CASE WHEN r.Loai = 'THU' THEN r.DuAnId END
    FROM #ptt_r r JOIN #ptt_tn t ON t.DuAnId = r.DuAnId
    WHERE r.Loai IN ('TRUCTIEP', 'GAN', 'KHAC') AND t.TrangThai <> 'DAKY';
    UPDATE r SET Loai = CASE r.Loai WHEN 'TRUCTIEP' THEN 'GAN' ELSE r.Loai END, DuAnId = t.DichDuAnId
    FROM #ptt_r r JOIN #ptt_tn t ON t.DuAnId = r.DuAnId
    WHERE r.Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'THU') AND t.TrangThai = 'DAKY' AND t.DichDuAnId IS NOT NULL AND t.DichDuAnId <> t.DuAnId;
    DELETE #ptt_r WHERE Loai = 'THU' AND DuAnId IS NULL;

    /* 5) dự án nhận + trọng số */
    CREATE TABLE #ptt_nhan (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, SoNguoi INT, GiaTriHD DECIMAL(19,0), Thu DECIMAL(19,0));
    INSERT #ptt_nhan (DuAnId, Gio, SoNguoi)
    SELECT DuAnId, SUM(ISNULL(Gio, 0)), COUNT(DISTINCT NhanSuId) FROM #ptt_r WHERE Loai IN ('TRUCTIEP', 'GAN') AND DuAnId IS NOT NULL GROUP BY DuAnId HAVING SUM(ISNULL(Gio, 0)) > 0;
    UPDATE n SET GiaTriHD = ISNULL(d.GiaTriHD, 0) FROM #ptt_nhan n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId;
    UPDATE n SET Thu = ISNULL((SELECT SUM(ChiPhi) FROM #ptt_r r WHERE r.Loai = 'THU' AND r.DuAnId = n.DuAnId), 0) FROM #ptt_nhan n;

    /* 6) quỹ → cấu hình (trung tâm theo danh mục; CHUAGAN / NGOAIGIO / KHACCHUNG = giờ, tầng 2) */
    SELECT Nguon, LaLuong, SUM(ChiPhi) ChiPhi, SUM(Gio) Gio INTO #ptt_q FROM #ptt_r WHERE Loai = 'POOL' GROUP BY Nguon, LaLuong;
    SELECT q.*, TieuThuc = CASE WHEN q.Nguon IN ('CHUAGAN', 'NGOAIGIO', 'KHACCHUNG') THEN 'GIO' ELSE ISNULL(t.TieuThuc, 'GIO') END,
           Tang = CASE WHEN q.Nguon IN ('CHUAGAN', 'NGOAIGIO', 'KHACCHUNG') OR t.ChiQuanTri = 1 THEN 2 ELSE 1 END
    INTO #ptt_q2 FROM #ptt_q q LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = CASE WHEN q.Nguon LIKE 'SP:%' THEN 'SANPHAM' ELSE q.Nguon END;
    /* trọng số theo tiêu thức; tổng 0 → lùi về giờ */
    SELECT q.Nguon, q.LaLuong, q.ChiPhi, q.Tang, q.TieuThuc, n.DuAnId,
           W = CAST(CASE q.TieuThuc WHEN 'NGUOI' THEN n.SoNguoi WHEN 'GIATRIHD' THEN n.GiaTriHD WHEN 'DOANHTHU' THEN n.Thu ELSE n.Gio END AS FLOAT)
    INTO #ptt_w FROM #ptt_q2 q CROSS JOIN #ptt_nhan n WHERE q.TieuThuc <> 'KHONG';
    UPDATE w SET W = n.Gio, TieuThuc = w.TieuThuc + '>GIO' FROM #ptt_w w JOIN #ptt_nhan n ON n.DuAnId = w.DuAnId
    WHERE NOT EXISTS (SELECT 1 FROM #ptt_w x WHERE x.Nguon = w.Nguon AND x.LaLuong = w.LaLuong AND x.W > 0);
    DELETE #ptt_w WHERE ISNULL(W, 0) <= 0;
    /* Đợt D — quỹ một sản phẩm chỉ vào hợp đồng dùng sản phẩm đó (nếu tháng này có hợp đồng như vậy nhận phân bổ) */
    DELETE w FROM #ptt_w w
    WHERE w.Nguon LIKE 'SP:%'
      AND EXISTS (SELECT 1 FROM dbo.DUAN_SANPHAM_HD h JOIN #ptt_w x ON x.DuAnId = h.DuAnId AND x.Nguon = w.Nguon WHERE h.SanPhamMa = SUBSTRING(w.Nguon, 4, 20))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_SANPHAM_HD h WHERE h.DuAnId = w.DuAnId AND h.SanPhamMa = SUBSTRING(w.Nguon, 4, 20));
    ;WITH s AS (SELECT Nguon, LaLuong, SUM(W) SW FROM #ptt_w GROUP BY Nguon, LaLuong)
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT 'PB', w.DuAnId, w.Nguon, w.LaLuong, w.Tang, w.TieuThuc, ROUND(w.ChiPhi * w.W / s.SW, 0), NULL
    FROM #ptt_w w JOIN s ON s.Nguon = w.Nguon AND s.LaLuong = w.LaLuong;
    /* quỹ không phân bổ được (KHONG / không có dự án nhận) */
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT 'DERIENG', NULL, q.Nguon, q.LaLuong, NULL, q.TieuThuc, ROUND(q.ChiPhi, 0), q.Gio FROM #ptt_q2 q
    WHERE NOT EXISTS (SELECT 1 FROM #ptt_w w WHERE w.Nguon = q.Nguon AND w.LaLuong = q.LaLuong);
    /* quỹ (để xem) + phần trực tiếp / gán / khác / thu gộp theo dự án */
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT 'POOL', NULL, Nguon, LaLuong, Tang, TieuThuc, ROUND(ChiPhi, 0), Gio FROM #ptt_q2;
    INSERT #ptt_kq (Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio)
    SELECT Loai, DuAnId, NULL, LaLuong, NULL, NULL, ROUND(SUM(ChiPhi), 0), SUM(Gio) FROM #ptt_r WHERE Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'THU') GROUP BY Loai, DuAnId, LaLuong;
    /* làm tròn: phần lệch mỗi quỹ dồn vào dự án nhận phần lớn nhất */
    ;WITH lech AS (SELECT q.Nguon, q.LaLuong, ROUND(q.ChiPhi, 0) - SUM(k.ChiPhi) L FROM #ptt_q2 q JOIN #ptt_kq k ON k.Loai = 'PB' AND k.Nguon = q.Nguon AND k.LaLuong = q.LaLuong
                   GROUP BY q.Nguon, q.LaLuong, q.ChiPhi HAVING ROUND(q.ChiPhi, 0) - SUM(k.ChiPhi) <> 0),
          lon AS (SELECT k.*, rn = ROW_NUMBER() OVER (PARTITION BY k.Nguon, k.LaLuong ORDER BY k.ChiPhi DESC) FROM #ptt_kq k WHERE k.Loai = 'PB')
    UPDATE lon SET ChiPhi = lon.ChiPhi + lech.L FROM lon JOIN lech ON lech.Nguon = lon.Nguon AND lech.LaLuong = lon.LaLuong WHERE lon.rn = 1;
    UPDATE #ptt_kq_tt SET TongNguon = ROUND((SELECT SUM(ChiPhi) FROM #ptt_l), 0) + ROUND(ISNULL((SELECT SUM(SoTien) FROM #ptt_k), 0), 0),
                          TongLuong = ROUND((SELECT SUM(ChiPhi) FROM #ptt_l), 0);
END
GO
/* ---------- cổng lệnh ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PhanBoTT
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX), @bg DATETIME = GETDATE();
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0) THROW 52801, N'Chưa đăng nhập.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;
    DECLARE @laCeo BIT = CASE WHEN @u = 'ceo' OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @qKt INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'ketoan_dinhmucchiphicontroller'), @qCn INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'duan_doituongchiphicontroller');
    DECLARE @xem BIT = CASE WHEN @laCeo = 1 OR @qKt & 1 = 1 OR @qCn & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @chot BIT = CASE WHEN @laCeo = 1 OR @qKt & 4 = 4 THEN 1 ELSE 0 END;
    IF @xem = 0 THROW 52820, N'Cần quyền Xem «Kế toán · Định mức chi phí dự án» hoặc «Dự án · Đối tượng chi phí».', 1;
    DECLARE @nam INT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(@bg)), @thang INT = TRY_CAST(JSON_VALUE(@iJson, '$.Thang') AS INT);
    IF @nam < 2020 OR @nam > 2100 THROW 52821, N'Năm không hợp lệ.', 1;

    /* ===================== báo cáo năm (ảnh chụp các tháng đã chốt) ===================== */
    IF @iLenh = 'pbt-nam'
    BEGIN
        SELECT @kq = (SELECT Nam = @nam, Quyen = JSON_QUERY((SELECT @xem Xem, @chot Chot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Thang = (SELECT m.Thang, DaChot = CASE WHEN s.Thang IS NULL THEN 0 ELSE 1 END, s.NguoiChot, s.NgayChot,
                            DaQua = CASE WHEN EOMONTH(DATEFROMPARTS(@nam, m.Thang, 1)) < CAST(@bg AS DATE) THEN 1 ELSE 0 END,
                            s.TongNguon, s.TrucTiep, s.Gan, s.PB1, s.PB2, s.DeRieng, s.ChuaGan, s.NgoaiGio
                     FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) m(Thang)
                     LEFT JOIN (SELECT Thang, MAX(NguoiChot) NguoiChot, MAX(NgayChot) NgayChot,
                                       SUM(CASE WHEN Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'PB', 'DERIENG') THEN ChiPhi ELSE 0 END) TongNguon,
                                       SUM(CASE WHEN Loai IN ('TRUCTIEP', 'KHAC') THEN ChiPhi ELSE 0 END) TrucTiep, SUM(CASE WHEN Loai = 'GAN' THEN ChiPhi ELSE 0 END) Gan,
                                       SUM(CASE WHEN Loai = 'PB' AND Tang = 1 THEN ChiPhi ELSE 0 END) PB1, SUM(CASE WHEN Loai = 'PB' AND Tang = 2 THEN ChiPhi ELSE 0 END) PB2,
                                       SUM(CASE WHEN Loai = 'DERIENG' THEN ChiPhi ELSE 0 END) DeRieng,
                                       SUM(CASE WHEN Loai = 'POOL' AND Nguon = 'CHUAGAN' THEN ChiPhi ELSE 0 END) ChuaGan,
                                       SUM(CASE WHEN Loai = 'POOL' AND Nguon = 'NGOAIGIO' THEN ChiPhi ELSE 0 END) NgoaiGio
                                FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam GROUP BY Thang) s ON s.Thang = m.Thang
                     ORDER BY m.Thang FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAn = (SELECT CAST(p.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, d.GiaTriHD,
                           Thu = SUM(CASE WHEN p.Loai = 'THU' THEN p.ChiPhi ELSE 0 END),
                           LuongTT = SUM(CASE WHEN p.Loai = 'TRUCTIEP' THEN p.ChiPhi ELSE 0 END),
                           Gan = SUM(CASE WHEN p.Loai = 'GAN' THEN p.ChiPhi ELSE 0 END),
                           Khac = SUM(CASE WHEN p.Loai = 'KHAC' THEN p.ChiPhi ELSE 0 END),
                           PB1 = SUM(CASE WHEN p.Loai = 'PB' AND p.Tang = 1 THEN p.ChiPhi ELSE 0 END),
                           PB2 = SUM(CASE WHEN p.Loai = 'PB' AND p.Tang = 2 THEN p.ChiPhi ELSE 0 END),
                           Gio = SUM(CASE WHEN p.Loai IN ('TRUCTIEP', 'GAN') THEN ISNULL(p.Gio, 0) ELSE 0 END)
                    FROM dbo.DUAN_PHANBO_TT p LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                    WHERE p.Nam = @nam AND p.DuAnId IS NOT NULL
                    GROUP BY p.DuAnId, d.MaDuAn, d.TenDuAn, d.GiaTriHD
                    ORDER BY SUM(CASE WHEN p.Loai <> 'THU' THEN p.ChiPhi ELSE 0 END) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            Nguon = (SELECT p.Nguon, TenGoi = COALESCE(N'Sản phẩm · ' + sp.TenGoi, t.TenGoi), p.Tang, MAX(p.TieuThuc) TieuThuc, SUM(p.ChiPhi) ChiPhi
                     FROM dbo.DUAN_PHANBO_TT p LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = p.Nguon LEFT JOIN dbo.DM_DUAN_SANPHAM sp ON 'SP:' + sp.Ma = p.Nguon
                     WHERE p.Nam = @nam AND p.Loai = 'POOL' GROUP BY p.Nguon, t.TenGoi, sp.TenGoi, p.Tang ORDER BY SUM(p.ChiPhi) DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @thang IS NULL OR @thang NOT BETWEEN 1 AND 12 THROW 52822, N'Chọn tháng.', 1;
    DECLARE @daChot BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang) THEN 1 ELSE 0 END;

    /* ===================== mở chốt ===================== */
    IF @iLenh = 'pbt-mo'
    BEGIN
        IF @chot = 0 THROW 52823, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @lyDo IS NULL THROW 52824, N'Nhập lý do mở chốt.', 1;
        IF @daChot = 0 THROW 52825, N'Tháng chưa chốt.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_PHANBO_TT_LS (Nam, Thang, HanhDong, TongNguon, DuLieuCu, LyDo, Nguoi)
        SELECT @nam, @thang, 'MO', (SELECT SUM(ChiPhi) FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang AND Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'PB', 'DERIENG')),
               (SELECT Loai, CAST(DuAnId AS VARCHAR(36)) DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio, NguoiChot, CONVERT(VARCHAR(19), NgayChot, 120) NgayChot
                FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang FOR JSON PATH), @lyDo, @u;
        DELETE dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang;
        COMMIT;
        SELECT '{"Ok":1}'; RETURN;
    END

    IF @iLenh NOT IN ('pbt-thang', 'pbt-chot') THROW 52811, N'Lệnh không hợp lệ.', 1;
    IF @iLenh = 'pbt-chot'
    BEGIN
        IF @chot = 0 THROW 52823, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF @daChot = 1 THROW 52826, N'Tháng đã chốt — mở chốt trước nếu cần tính lại.', 1;
        IF EOMONTH(DATEFROMPARTS(@nam, @thang, 1)) >= CAST(@bg AS DATE) THROW 52827, N'Tháng chưa kết thúc — chỉ chốt tháng đã qua.', 1;
    END

    CREATE TABLE #ptt_kq (Loai VARCHAR(10), DuAnId UNIQUEIDENTIFIER, Nguon VARCHAR(20), LaLuong BIT, Tang TINYINT, TieuThuc VARCHAR(20), ChiPhi DECIMAL(19,0), Gio DECIMAL(14,2));
    CREATE TABLE #ptt_kq_tt (TongNguon DECIMAL(19,0), TongLuong DECIMAL(19,0), LuongTrangThai VARCHAR(10));
    INSERT #ptt_kq_tt (LuongTrangThai) VALUES ('DACHI');
    IF @daChot = 1
    BEGIN
        INSERT #ptt_kq SELECT Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang;
        UPDATE #ptt_kq_tt SET LuongTrangThai = NULL;
    END
    ELSE
        EXEC dbo.sp_DUAN_PhanBoTT_Tinh @iNam = @nam, @iThang = @thang;

    IF @iLenh = 'pbt-chot'
    BEGIN
        BEGIN TRAN;
        INSERT dbo.DUAN_PHANBO_TT (Nam, Thang, Loai, DuAnId, Nguon, LaLuong, Tang, TieuThuc, ChiPhi, Gio, NguoiChot, NgayChot)
        SELECT @nam, @thang, Loai, DuAnId, Nguon, ISNULL(LaLuong, 0), Tang, TieuThuc, ISNULL(ChiPhi, 0), Gio, @u, @bg FROM #ptt_kq;
        INSERT dbo.DUAN_PHANBO_TT_LS (Nam, Thang, HanhDong, TongNguon, Nguoi) SELECT @nam, @thang, 'CHOT', TongNguon, @u FROM #ptt_kq_tt;
        COMMIT;
        SET @daChot = 1;
    END

    DECLARE @tongPhanRa DECIMAL(19,0) = ISNULL((SELECT SUM(ChiPhi) FROM #ptt_kq WHERE Loai IN ('TRUCTIEP', 'GAN', 'KHAC', 'PB', 'DERIENG')), 0);
    SELECT @kq = (SELECT Nam = @nam, Thang = @thang, DaChot = @daChot,
        Quyen = JSON_QUERY((SELECT @xem Xem, @chot Chot FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        ChotBoi = (SELECT TOP 1 NguoiChot FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang), NgayChot = (SELECT TOP 1 NgayChot FROM dbo.DUAN_PHANBO_TT WHERE Nam = @nam AND Thang = @thang),
        LuongTrangThai = (SELECT LuongTrangThai FROM #ptt_kq_tt),
        DoiChieu = JSON_QUERY((SELECT TongNguon = COALESCE(t.TongNguon, @tongPhanRa), TongLuong = t.TongLuong, TongPhanRa = @tongPhanRa,
                                      Lech = COALESCE(t.TongNguon, @tongPhanRa) - @tongPhanRa,
                                      LuongPhanRa = (SELECT SUM(ChiPhi) FROM #ptt_kq WHERE LaLuong = 1 AND Loai IN ('TRUCTIEP', 'GAN', 'PB', 'DERIENG')),
                                      TrucTiep = (SELECT SUM(ChiPhi) FROM #ptt_kq WHERE Loai IN ('TRUCTIEP', 'KHAC')),
                                      Gan = (SELECT SUM(ChiPhi) FROM #ptt_kq WHERE Loai = 'GAN'),
                                      PB1 = (SELECT SUM(ChiPhi) FROM #ptt_kq WHERE Loai = 'PB' AND Tang = 1), PB2 = (SELECT SUM(ChiPhi) FROM #ptt_kq WHERE Loai = 'PB' AND Tang = 2),
                                      DeRieng = (SELECT SUM(ChiPhi) FROM #ptt_kq WHERE Loai = 'DERIENG')
                               FROM #ptt_kq_tt t FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        Nguon = (SELECT k.Nguon, TenGoi = CASE k.Nguon WHEN 'CHUAGAN' THEN N'Việc chung chưa gán' WHEN 'NGOAIGIO' THEN N'Lương ngoài giờ khai báo' WHEN 'KHACCHUNG' THEN N'Chi phí khác ở dự án chung' ELSE COALESCE(N'Sản phẩm · ' + sp.TenGoi, t.TenGoi) END,
                        k.Tang, k.TieuThuc, ChiPhi = SUM(k.ChiPhi), Luong = SUM(CASE WHEN k.LaLuong = 1 THEN k.ChiPhi ELSE 0 END), Gio = SUM(k.Gio),
                        DaPhanBo = (SELECT SUM(x.ChiPhi) FROM #ptt_kq x WHERE x.Loai = 'PB' AND x.Nguon = k.Nguon),
                        SoDuAn = (SELECT COUNT(DISTINCT x.DuAnId) FROM #ptt_kq x WHERE x.Loai = 'PB' AND x.Nguon = k.Nguon)
                 FROM #ptt_kq k LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = k.Nguon LEFT JOIN dbo.DM_DUAN_SANPHAM sp ON 'SP:' + sp.Ma = k.Nguon
                 WHERE k.Loai = 'POOL' GROUP BY k.Nguon, t.TenGoi, sp.TenGoi, t.ThuTu, k.Tang, k.TieuThuc ORDER BY k.Tang, SUM(k.ChiPhi) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        DuAn = (SELECT CAST(k.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn,
                       Thu = SUM(CASE WHEN k.Loai = 'THU' THEN k.ChiPhi ELSE 0 END),
                       LuongTT = SUM(CASE WHEN k.Loai = 'TRUCTIEP' THEN k.ChiPhi ELSE 0 END), Gan = SUM(CASE WHEN k.Loai = 'GAN' THEN k.ChiPhi ELSE 0 END),
                       Khac = SUM(CASE WHEN k.Loai = 'KHAC' THEN k.ChiPhi ELSE 0 END),
                       PB1 = SUM(CASE WHEN k.Loai = 'PB' AND k.Tang = 1 THEN k.ChiPhi ELSE 0 END), PB2 = SUM(CASE WHEN k.Loai = 'PB' AND k.Tang = 2 THEN k.ChiPhi ELSE 0 END),
                       Gio = SUM(CASE WHEN k.Loai IN ('TRUCTIEP', 'GAN') THEN ISNULL(k.Gio, 0) ELSE 0 END)
                FROM #ptt_kq k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId
                WHERE k.DuAnId IS NOT NULL GROUP BY k.DuAnId, d.MaDuAn, d.TenDuAn
                ORDER BY SUM(CASE WHEN k.Loai <> 'THU' THEN k.ChiPhi ELSE 0 END) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
        LichSu = (SELECT TOP 10 HanhDong, TongNguon, LyDo, Nguoi, Ngay FROM dbo.DUAN_PHANBO_TT_LS WHERE Nam = @nam AND Thang = @thang ORDER BY Id DESC FOR JSON PATH)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    SELECT @kq;
END
GO

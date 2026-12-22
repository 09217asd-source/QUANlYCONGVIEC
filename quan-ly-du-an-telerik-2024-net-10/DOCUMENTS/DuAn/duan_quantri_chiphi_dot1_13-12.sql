/* =====================================================================================================================
   QUẢN TRỊ CHI PHÍ · QUỸ GIỜ · LỜI/LỖ DỰ ÁN — ĐỢT 1 (13/12/2026)
   Đặc tả chủ dự án 13/12 + đề xuất DOCUMENTS/DuAn/DeXuat_QuanTriChiPhi_QuyGio_LoiLo_13-12.md (Đ1):
     · Cờ «Dự án nội bộ / chi phí chung» — Kế toán tick từng dự án (không banner «chưa dự trù», giờ vẫn vào chi phí chung).
     · Sức khoẻ dự án (chỉ đọc, tính sống — không lưu cờ «chờ đối chiếu»): giờ đã làm + số của KẾ HOẠCH CHI PHÍ
       (chủ dự án 13/12 «Đồng bộ với chức năng Kế hoạch chi phí và lập kế hoạch chi phí»): dự trù = kế hoạch chi phí phiên bản mới nhất,
       chi phí thực tế / % dùng / tình trạng lấy thẳng sp_DUAN_KHCP_TheoDoi 'TATCA' (cùng số màn Kế hoạch chi phí, Chi phí dự án, khoản treo);
       đèn = tình trạng KHCP: TRONG_NS / CHUA_PS xanh · SAP_VUOT (≥ 80%) vàng · VUOT (> 100%) đỏ; «chưa dự trù» = chưa lập kế hoạch chi phí
       (CHUA_KH / PS_KHONG_KH). Kèm trần theo định mức hạng mục (fn_DUAN_DuTruTrienKhai) để so kế hoạch với định mức.
       Khi PM / Kế toán nhập giá trị dự án, giờ + chi phí cũ tự vào phép tính ngay (không đối soát, không sửa dữ liệu).
     · Nhắc lập dự trù 1 chạm: chuông tới chủ trì + người có Sửa «Kế toán · Định mức chi phí dự án», tối đa 1 lần / ngày / dự án;
       chuông mở thẳng «Lập kế hoạch chi phí» chọn sẵn dự án (/KeHoachChiPhi/Index?lap=<DuAnId>).
   Đối tượng: bảng DUAN_QUANTRI_CO (+ _LS) · hàm fn_DUAN_SucKhoe · thủ tục sp_DUAN_QuanTriChiPhi
     lệnh DUAN (một dự án) · NHAC (nhắc dự trù) · NOIBO_DS (danh sách cho Kế toán) · NOIBO_LUU (tick / bỏ, cần @iSuaKT = 1).
   Tiền chỉ trả khi @iMucXem >= 1 (BE: quyền xem Chi phí dự án / chủ trì / Kế toán); nhân viên thường chỉ thấy giờ + %.
   Không sửa bảng / thủ tục có sẵn. Idempotent.
   PHỤC HỒI: DROP PROCEDURE dbo.sp_DUAN_QuanTriChiPhi; DROP FUNCTION dbo.fn_DUAN_SucKhoe;
             DROP TABLE dbo.DUAN_QUANTRI_CO_LS; DROP TABLE dbo.DUAN_QUANTRI_CO;
             DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-dutru';
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (chủ dự án «Chạy PROD», md5 DEV = PROD)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_QUANTRI_CO') IS NULL
CREATE TABLE dbo.DUAN_QUANTRI_CO (
    DuAnId     UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_QUANTRI_CO PRIMARY KEY,
    LaNoiBo    BIT NOT NULL CONSTRAINT DF_DUAN_QUANTRI_CO_NoiBo DEFAULT 0,
    GhiChu     NVARCHAR(500) NULL,
    NguoiSua   NVARCHAR(256) NULL,
    NgaySua    DATETIME NOT NULL CONSTRAINT DF_DUAN_QUANTRI_CO_Ngay DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.DUAN_QUANTRI_CO_LS') IS NULL
CREATE TABLE dbo.DUAN_QUANTRI_CO_LS (
    Id         BIGINT IDENTITY(1,1) CONSTRAINT PK_DUAN_QUANTRI_CO_LS PRIMARY KEY,
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    Truong     VARCHAR(50) NOT NULL,
    GiaTriCu   NVARCHAR(500) NULL,
    GiaTriMoi  NVARCHAR(500) NULL,
    NguoiSua   NVARCHAR(256) NULL,
    NgaySua    DATETIME NOT NULL CONSTRAINT DF_DUAN_QUANTRI_CO_LS_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_QUANTRI_CO_LS_DuAn')
    CREATE INDEX IX_DUAN_QUANTRI_CO_LS_DuAn ON dbo.DUAN_QUANTRI_CO_LS (DuAnId, NgaySua DESC);
GO
/* Phần riêng của sức khoẻ dự án (giờ công QLCV + trần định mức + cờ nội bộ) — số tiền kế hoạch / thực tế lấy ở sp_DUAN_KHCP_TheoDoi. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_SucKhoe (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
WITH hm AS (SELECT SUM(ISNULL(V, 0)) V, SUM(C) C, COUNT(*) SoHm, SUM(CASE WHEN C IS NULL THEN 1 ELSE 0 END) HmChuaLoai
            FROM dbo.fn_DUAN_DuTruTrienKhai(@DuAnId)),
g AS (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, COUNT(DISTINCT v.NguoiThucHienId) SoNguoi,
             SUM(CASE WHEN c.NgayHoanThanh >= DATEADD(DAY, -7, CAST(GETDATE() AS DATE)) THEN CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2)) ELSE 0 END) Gio7Ngay
      FROM dbo.DUAN_QUANLYCONGVIEC v
      JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
      WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0)
SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, ISNULL(d.TienDo, 0) TienDo,
       CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo,
       CASE WHEN ISNULL(hm.V, 0) > 0 THEN hm.V ELSE ISNULL(d.GiaTriHD, 0) END GiaTri,
       NULLIF(ISNULL(hm.C, 0), 0) TranDinhMuc, ISNULL(hm.SoHm, 0) SoHangMuc, ISNULL(hm.HmChuaLoai, 0) HangMucChuaLoai,
       ISNULL(g.Gio, 0) GioDaLam, ISNULL(g.Gio7Ngay, 0) Gio7Ngay, ISNULL(g.SoNguoi, 0) SoNguoi
FROM dbo.DUAN_QUANLYDUAN d
CROSS JOIN hm CROSS JOIN g
LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
WHERE d.Id = @DuAnId;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QuanTriChiPhi
    @iLenh      VARCHAR(20),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iUserName  NVARCHAR(256) = NULL,
    @iMucXem    INT = 0,          -- 0: chỉ giờ + %, >= 1: kèm số tiền
    @iSuaKT     BIT = 0,          -- quyền Sửa «Kế toán · Định mức chi phí dự án»
    @iDanhSach  NVARCHAR(MAX) = NULL   -- NOIBO_LUU: [{"DuAnId":"…","LaNoiBo":1,"GhiChu":"…"}]
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tien BIT = CASE WHEN @iMucXem >= 1 OR @iSuaKT = 1 THEN 1 ELSE 0 END;

    IF @iLenh IN ('DUAN', 'NHAC')
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        -- số Kế hoạch chi phí của đúng dự án (cùng nguồn màn Kế hoạch chi phí / Chi phí dự án); quyền tiền xét ở @tien bên dưới
        CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                             KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = 2;
        SELECT s.*, k.TinhTrang TinhTrangKH, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ChiPhiThucTe,
               CAST(k.TyLeDung AS DECIMAL(9, 1)) PhanTramDung,
               TrangThai = CASE WHEN s.LaNoiBo = 1 THEN 'NOIBO' WHEN ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN 'CHUADUTRU' ELSE 'CODUTRU' END,
               Den = CASE WHEN s.LaNoiBo = 1 OR ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN NULL
                          WHEN k.TinhTrang = 'VUOT' THEN 'DO' WHEN k.TinhTrang IN ('SAP_VUOT', 'SE_VUOT') THEN 'VANG' ELSE 'XANH' END
        INTO #sk
        FROM dbo.fn_DUAN_SucKhoe(@iDuAnId) s LEFT JOIN #tatca k ON k.DuAnId = CAST(s.DuAnId AS VARCHAR(36));
        IF NOT EXISTS (SELECT 1 FROM #sk) THROW 52202, N'Không tìm thấy dự án.', 1;
        DECLARE @khoa NVARCHAR(200) = 'dutru|' + LOWER(CAST(@iDuAnId AS VARCHAR(36))) + '|' + CONVERT(VARCHAR(10), GETDATE(), 23);

        IF @iLenh = 'DUAN'
        BEGIN
            IF @iMucXem < 0   -- ngoài phạm vi dự án: chỉ có / chưa dự trù
                SELECT (SELECT DuAnId, MaDuAn, TenDuAn, TrangThai, XemTien = CAST(0 AS BIT), ChiTrangThai = CAST(1 AS BIT) FROM #sk FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            ELSE
                SELECT (SELECT s.DuAnId, s.MaDuAn, s.TenDuAn, s.TrangThai, s.TinhTrangKH, s.LaNoiBo, s.Den, s.PhanTramDung, s.TienDo,
                               s.GioDaLam, s.Gio7Ngay, s.SoNguoi, s.SoHangMuc, s.HangMucChuaLoai, XemTien = @tien,
                               GiaTri = CASE WHEN @tien = 1 THEN s.GiaTri END, KeHoach = CASE WHEN @tien = 1 THEN s.KeHoach END,
                               ChiPhiThucTe = CASE WHEN @tien = 1 THEN s.ChiPhiThucTe END,
                               ConLai = CASE WHEN @tien = 1 AND s.KeHoach > 0 THEN s.KeHoach - s.ChiPhiThucTe END,
                               TranDinhMuc = CASE WHEN @tien = 1 THEN s.TranDinhMuc END,
                               KeHoachVuotDinhMuc = CAST(CASE WHEN s.TranDinhMuc > 0 AND s.KeHoach > s.TranDinhMuc THEN 1 ELSE 0 END AS BIT),
                               DaNhacHomNay = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.NguoiTao = N'he-thong:nhacbs-dutru'
                                                 AND n.NgayNhac >= CAST(GETDATE() AS DATE) AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa) THEN 1 ELSE 0 END AS BIT)
                        FROM #sk s FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END

        -- NHAC
        DECLARE @ma NVARCHAR(255), @ten NVARCHAR(MAX), @ct UNIQUEIDENTIFIER, @tt VARCHAR(20), @gio DECIMAL(18, 2), @cp DECIMAL(19, 0), @nguoiTen NVARCHAR(256);
        SELECT @ma = MaDuAn, @ten = TenDuAn, @ct = NguoiChuTriId, @tt = TrangThai, @gio = GioDaLam, @cp = ChiPhiThucTe FROM #sk;
        IF @tt <> 'CHUADUTRU' THROW 52203, N'Dự án đã có kế hoạch chi phí (hoặc là dự án nội bộ) — không cần nhắc.', 1;
        SELECT @nguoiTen = ISNULL(NULLIF(Ten, N''), UserName) FROM dbo.TAIKHOAN WHERE UserName = @iUserName;
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT DISTINCT u.Id,
               N'Dự án «' + ISNULL(@ma, N'') + N'» chưa lập kế hoạch chi phí (dự trù)',
               ISNULL(@nguoiTen, @iUserName) + N' nhắc: dự án «' + LEFT(ISNULL(@ten, N''), 300) + N'» chưa có kế hoạch chi phí. Đã ghi '
                 + FORMAT(@gio, 'N1', 'vi-VN') + N' giờ công' + CASE WHEN @cp > 0 THEN N', đã phát sinh chi phí' ELSE N'' END
                 + N' — sẽ tự vào so sánh kế hoạch / thực tế ngay khi lập kế hoạch.',
               N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(@iDuAnId AS VARCHAR(36))), 'warn', @khoa
        FROM (SELECT @ct Id WHERE @ct IS NOT NULL
              UNION SELECT q.TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q
                    WHERE q.ControllerName = 'ketoan_dinhmucchiphicontroller' AND q.Ma & 4 = 4 AND LOWER(q.UserName) <> 'admin') u
        JOIN dbo.TAIKHOAN a ON a.Id = u.Id
        WHERE a.UserName <> ISNULL(@iUserName, N'');
        IF NOT EXISTS (SELECT 1 FROM #NhacGui) THROW 52204, N'Dự án chưa có người chủ trì và chưa ai được giao «Kế toán · Định mức chi phí dự án» — báo admin phân công.', 1;
        DECLARE @kq TABLE (SoChuong INT);
        INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'dutru', @iLoaiNhac = N'NHAC';
        SELECT (SELECT SoChuong = (SELECT TOP 1 SoChuong FROM @kq), SoNguoiNhan = (SELECT COUNT(DISTINCT UserId) FROM #NhacGui)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_DS'
    BEGIN
        IF @iSuaKT = 0 AND @iMucXem < 1 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        ;WITH g AS (SELECT v.DuAnId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, MAX(c.NgayHoanThanh) GioCuoi
                    FROM dbo.DUAN_QUANLYCONGVIEC v
                    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
                    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL GROUP BY v.DuAnId)
        SELECT (SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo, q.GhiChu, q.NguoiSua, q.NgaySua,
                       -- «có dự trù» = đã lập kế hoạch chi phí (cùng tiêu chí CHUA_KH / PS_KHONG_KH của sp_DUAN_KHCP_TheoDoi)
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) CoDuTru,
                       ISNULL(g.Gio, 0) GioDaLam, g.GioCuoi
                FROM dbo.DUAN_QUANLYDUAN d
                LEFT JOIN g ON g.DuAnId = d.Id
                LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
                WHERE ISNULL(d.IsDeleted, 0) = 0
                ORDER BY CASE WHEN ISNULL(q.LaNoiBo, 0) = 1 THEN 0 ELSE 1 END, ISNULL(g.Gio, 0) DESC, d.MaDuAn
                FOR JSON PATH) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Danh sách không hợp lệ.', 1;
        DECLARE @ds TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, LaNoiBo BIT, GhiChu NVARCHAR(500));
        INSERT @ds SELECT DISTINCT j.DuAnId, ISNULL(j.LaNoiBo, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iDanhSach) WITH (DuAnId UNIQUEIDENTIFIER, LaNoiBo BIT, GhiChu NVARCHAR(500)) j
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = j.DuAnId;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT s.DuAnId, 'LaNoiBo', CAST(ISNULL(q.LaNoiBo, 0) AS NVARCHAR(5)), CAST(s.LaNoiBo AS NVARCHAR(5)), @iUserName
            FROM @ds s LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = s.DuAnId
            WHERE ISNULL(q.LaNoiBo, 0) <> s.LaNoiBo OR ISNULL(q.GhiChu, N'') <> ISNULL(s.GhiChu, N'');
            MERGE dbo.DUAN_QUANTRI_CO t USING @ds s ON t.DuAnId = s.DuAnId
            WHEN MATCHED AND (t.LaNoiBo <> s.LaNoiBo OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
                THEN UPDATE SET LaNoiBo = s.LaNoiBo, GhiChu = s.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, LaNoiBo, GhiChu, NguoiSua) VALUES (s.DuAnId, s.LaNoiBo, s.GhiChu, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @ds) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 52200, N'Lệnh không hợp lệ.', 1;
END
GO
/* KIỂM (chỉ đọc):
   EXEC dbo.sp_DUAN_QuanTriChiPhi 'DUAN', '<DuAnId>', 'ceo', 1;
*/

/* =====================================================================================================================
   QUẢN TRỊ CHI PHÍ · QUỸ GIỜ · LỜI/LỖ DỰ ÁN — ĐỢT 3 (13/12/2026): cảnh báo mềm khi ghi giờ + mã nguyên nhân vượt + tiến độ / EAC
   Đề xuất DOCUMENTS/DuAn/DeXuat_QuanTriChiPhi_QuyGio_LoiLo_13-12.md (Đ3 + Đ4), quyết định chủ dự án:
     · mã nguyên nhân do NHÂN VIÊN chọn khi lưu giờ vượt quỹ (hộp thoại đỏ, bắt buộc mã + ghi chú, VẪN LƯU — không chặn ở BE: «nhập việc không ràng buộc»);
       đường ghi giờ khác (không hỏi) → dòng vượt chưa có lý do hiện ở «Giải trình vượt giờ» cho chủ trì / Kế toán bổ sung.
     · tiến độ cho EAC: tự tính (sản lượng chấm công ÷ khối lượng kế hoạch, trọng số tiền kế hoạch; không có thì việc lá xong theo giờ dự kiến) + PM ghi đè.
   · DM_LYDO_VUOTGIO (4 mã mẫu) — vào bộ máy danh mục chung (DM_CHUNG_CAUHINH 'lydovuotgio', quyền theo «Kế toán · Định mức chi phí dự án»).
   · DUAN_GIO_VUOT (lý do gắn dòng giờ DUAN_QUANLYCONGVIEC_CHITIET — bảng phụ, không ALTER bảng EF) · DUAN_QUANTRI_TIENDO (PM ghi đè, lịch sử ở DUAN_QUANTRI_CO_LS).
   · fn_DUAN_GioVuot (giờ luỹ kế theo thời điểm ghi → phần vượt quỹ của từng dòng) · fn_DUAN_TienDoEAC.
   · sp_DUAN_QuanTriChiPhi: DUAN thêm TienDo / EAC / dự báo vượt / số dòng vượt chưa lý do; lệnh mới KIEM_GIO · LYDO_LUU · GIAITRINH_DS · GIAITRINH_LUU · LYDO_BAOCAO · TIENDO_LUU.
   PHỤC HỒI: chạy lại duan_quantri_chiphi_dot2_13-12.sql (thủ tục về Đợt 2) rồi
             DROP FUNCTION dbo.fn_DUAN_GioVuot, dbo.fn_DUAN_TienDoEAC; DELETE dbo.DM_CHUNG_CAUHINH WHERE Ma = 'lydovuotgio';
             DROP TABLE dbo.DUAN_GIO_VUOT, dbo.DUAN_QUANTRI_TIENDO, dbo.DM_LYDO_VUOTGIO;
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (md5 khớp)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DM_LYDO_VUOTGIO') IS NULL
CREATE TABLE dbo.DM_LYDO_VUOTGIO (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DM_LYDO_VUOTGIO PRIMARY KEY CONSTRAINT DF_DM_LYDO_VUOTGIO_Id DEFAULT NEWID(),
    Ma        VARCHAR(30) NOT NULL,
    TenGoi    NVARCHAR(200) NOT NULL,
    MoTa      NVARCHAR(500) NULL,
    ThuTu     INT NOT NULL CONSTRAINT DF_DM_LYDO_VUOTGIO_ThuTu DEFAULT 0,
    IsActived BIT NOT NULL CONSTRAINT DF_DM_LYDO_VUOTGIO_Dung DEFAULT 1,
    IsDeleted BIT NOT NULL CONSTRAINT DF_DM_LYDO_VUOTGIO_Xoa DEFAULT 0,
    NgayTao   DATETIME NOT NULL CONSTRAINT DF_DM_LYDO_VUOTGIO_NgayTao DEFAULT GETDATE(), NguoiTao NVARCHAR(256) NULL,
    NgaySua   DATETIME NULL, NguoiSua NVARCHAR(256) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.DM_LYDO_VUOTGIO)
    INSERT dbo.DM_LYDO_VUOTGIO (Ma, TenGoi, MoTa, ThuTu, NguoiTao) VALUES
    ('KH_THAY_DOI', N'Khách hàng thay đổi yêu cầu', N'Phạm vi / yêu cầu đổi sau khi lập kế hoạch', 1, N'claude:quantri-chiphi-3'),
    ('UOC_LUONG_THIEU', N'Ước lượng ban đầu thiếu', N'Kế hoạch giờ / chi phí thấp hơn thực tế', 2, N'claude:quantri-chiphi-3'),
    ('LAM_LAI_LOI', N'Làm lại do lỗi', N'Sửa lỗi, làm lại sản phẩm chưa đạt', 3, N'claude:quantri-chiphi-3'),
    ('PHAT_SINH_KHAC', N'Phát sinh khác', N'Ghi rõ trong ghi chú', 4, N'claude:quantri-chiphi-3');
GO
IF OBJECT_ID('dbo.DUAN_GIO_VUOT') IS NULL
CREATE TABLE dbo.DUAN_GIO_VUOT (
    Id         BIGINT IDENTITY(1, 1) CONSTRAINT PK_DUAN_GIO_VUOT PRIMARY KEY,
    DuAnId     UNIQUEIDENTIFIER NOT NULL,
    CongViecId UNIQUEIDENTIFIER NULL,
    ChiTietId  UNIQUEIDENTIFIER NULL,          -- dòng giờ DUAN_QUANLYCONGVIEC_CHITIET (NULL khi chưa gắn được)
    SoGio      DECIMAL(18, 2) NULL,
    GioVuot    DECIMAL(18, 2) NOT NULL CONSTRAINT DF_DUAN_GIO_VUOT_GioVuot DEFAULT 0,
    TienVuot   DECIMAL(19, 0) NULL,            -- ≈ giờ vượt × đơn giá giờ bình quân kế hoạch lúc ghi
    QuyGioLuc  DECIMAL(18, 1) NULL,
    LyDoId     UNIQUEIDENTIFIER NOT NULL,
    GhiChu     NVARCHAR(1000) NOT NULL,
    Nguon      VARCHAR(20) NOT NULL,           -- NHANVIEN (khi lưu giờ) | GIAITRINH (chủ trì / Kế toán bổ sung)
    NguoiTao   NVARCHAR(256) NULL, NgayTao DATETIME NOT NULL CONSTRAINT DF_DUAN_GIO_VUOT_Ngay DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_GIO_VUOT_DuAn') CREATE INDEX IX_DUAN_GIO_VUOT_DuAn ON dbo.DUAN_GIO_VUOT (DuAnId, NgayTao);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_GIO_VUOT_ChiTiet') CREATE INDEX IX_DUAN_GIO_VUOT_ChiTiet ON dbo.DUAN_GIO_VUOT (ChiTietId) WHERE ChiTietId IS NOT NULL;
GO
IF OBJECT_ID('dbo.DUAN_QUANTRI_TIENDO') IS NULL
CREATE TABLE dbo.DUAN_QUANTRI_TIENDO (
    DuAnId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_QUANTRI_TIENDO PRIMARY KEY,
    TienDo   DECIMAL(9, 2) NOT NULL CONSTRAINT CK_DUAN_QUANTRI_TIENDO CHECK (TienDo BETWEEN 0 AND 100),
    GhiChu   NVARCHAR(500) NULL,
    NguoiSua NVARCHAR(256) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_DUAN_QUANTRI_TIENDO_Ngay DEFAULT GETDATE());
GO
/* Danh mục vào bộ máy chung (03. Danh mục dùng chung) — quyền theo «Kế toán · Định mức chi phí dự án» (QUYEN_THEO ở BE + FE) */
MERGE dbo.DM_CHUNG_CAUHINH t USING (SELECT 'lydovuotgio' Ma, N'Lý do vượt giờ dự án' TenGoi, 'DM_LYDO_VUOTGIO' Bang,
      N'[{"Cot":"Ma","Nhan":"Mã","Vai":"ma","BatBuoc":true,"KhoaKhiSua":true},{"Cot":"TenGoi","Nhan":"Nguyên nhân","Vai":"ten","BatBuoc":true},{"Cot":"MoTa","Nhan":"Mô tả"},{"Cot":"ThuTu","Nhan":"Thứ tự","Kieu":"nguyen","Vai":"thutu"}]' Cot,
      N'[{"Bang":"DUAN_GIO_VUOT","Cot":"LyDoId"}]' ThamChieu, 290 ThuTu) s ON t.Ma = s.Ma
WHEN MATCHED THEN UPDATE SET TenGoi = s.TenGoi, Bang = s.Bang, Cot = s.Cot, ThamChieu = s.ThamChieu, NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, Bang, Cot, ThamChieu, ThuTu) VALUES (s.Ma, s.TenGoi, s.Bang, s.Cot, s.ThamChieu, s.ThuTu);
GO
/* Giờ luỹ kế theo thời điểm ghi → phần vượt quỹ của từng dòng giờ (dòng làm luỹ kế vượt quỹ chỉ tính phần vượt) + lý do đã ghi. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_GioVuot (@DuAnId UNIQUEIDENTIFIER, @QuyGio DECIMAL(18, 1))
RETURNS TABLE
AS RETURN
SELECT x.ChiTietId, x.CongViecId, x.Ngay, x.NguoiTao, x.TenViec, x.TenChiTiet, x.SoGio, x.LuyKe,
       GioVuot = CAST(CASE WHEN ISNULL(@QuyGio, 0) <= 0 OR x.LuyKe <= @QuyGio THEN 0
                           WHEN x.LuyKe - x.SoGio >= @QuyGio THEN x.SoGio ELSE x.LuyKe - @QuyGio END AS DECIMAL(18, 2)),
       g.LyDoId, LyDoGhiChu = g.GhiChu, LyDoNguon = g.Nguon
FROM (SELECT c.Id ChiTietId, c.CongViecId, c.NgayTao Ngay, c.NguoiTao, v.TenCongViec TenViec, c.TenCongViecCon TenChiTiet,
             CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2)) SoGio,
             SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) OVER (ORDER BY c.NgayTao, c.Id ROWS UNBOUNDED PRECEDING) LuyKe
      FROM dbo.DUAN_QUANLYCONGVIEC v
      JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
      WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(c.SoGioCong, 0) > 0) x
OUTER APPLY (SELECT TOP 1 g.LyDoId, g.GhiChu, g.Nguon FROM dbo.DUAN_GIO_VUOT g WHERE g.ChiTietId = x.ChiTietId ORDER BY g.NgayTao DESC) g;
GO
/* Tiến độ dự án cho EAC: PM ghi đè > (a) sản lượng chấm công ÷ khối lượng kế hoạch dự trù (trọng số tiền kế hoạch) > (b) việc lá xong theo giờ dự kiến. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_TienDoEAC (@DuAnId UNIQUEIDENTIFIER)
RETURNS @kq TABLE (TienDo DECIMAL(9, 2) NULL, TienDoTu VARCHAR(20) NULL, TienDoTuDong DECIMAL(9, 2) NULL, TuDongTu VARCHAR(20) NULL, GhiChu NVARCHAR(500) NULL)
AS
BEGIN
    DECLARE @a DECIMAL(9, 2), @b DECIMAL(9, 2);
    DECLARE @kh TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, KL FLOAT, Tien FLOAT);
    INSERT @kh SELECT CongViecId, SUM(KhoiLuong), SUM(ISNULL(ThanhTien, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU
    WHERE DuAnId = @DuAnId AND CongViecId IS NOT NULL GROUP BY CongViecId HAVING SUM(KhoiLuong) > 0;
    IF EXISTS (SELECT 1 FROM @kh)
    BEGIN
        DECLARE @tt TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, KL FLOAT);
        INSERT @tt SELECT v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0))
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND v.CongViecId IN (SELECT CongViecId FROM @kh) GROUP BY v.CongViecId;
        SELECT @a = CAST(ROUND(100.0 * SUM(CASE WHEN k.Tien > 0 THEN k.Tien ELSE 1 END * CASE WHEN ISNULL(t.KL, 0) >= k.KL THEN 1.0 ELSE ISNULL(t.KL, 0) / k.KL END)
                               / NULLIF(SUM(CASE WHEN k.Tien > 0 THEN k.Tien ELSE 1 END), 0), 2) AS DECIMAL(9, 2))
        FROM @kh k LEFT JOIN @tt t ON t.CongViecId = k.CongViecId;
        IF NOT EXISTS (SELECT 1 FROM @tt WHERE KL > 0) SET @a = NULL;
    END
    IF @a IS NULL
        SELECT @b = CAST(ROUND(100.0 * SUM(CASE WHEN v.TrangThaiId = 6 THEN v.GioCongDuKien ELSE 0 END) / NULLIF(SUM(v.GioCongDuKien), 0), 2) AS DECIMAL(9, 2))
        FROM dbo.DUAN_QUANLYCONGVIEC v
        WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0 AND v.GioCongDuKien > 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.ParentId = v.Id AND ISNULL(c.IsDeleted, 0) = 0);
    INSERT @kq (TienDo, TienDoTu, TienDoTuDong, TuDongTu, GhiChu)
    SELECT COALESCE(p.TienDo, @a, @b), CASE WHEN p.TienDo IS NOT NULL THEN 'PM' WHEN @a IS NOT NULL THEN 'SANLUONG' WHEN @b IS NOT NULL THEN 'VIEC' END,
           COALESCE(@a, @b), CASE WHEN @a IS NOT NULL THEN 'SANLUONG' WHEN @b IS NOT NULL THEN 'VIEC' END, p.GhiChu
    FROM (SELECT 1 x) o LEFT JOIN dbo.DUAN_QUANTRI_TIENDO p ON p.DuAnId = @DuAnId;
    RETURN;
END
GO
/* sp_DUAN_QuanTriChiPhi = bản Đợt 2 + EAC trong DUAN + lệnh Đợt 3 */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QuanTriChiPhi
    @iLenh      VARCHAR(20),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iUserName  NVARCHAR(256) = NULL,
    @iMucXem    INT = 0,          -- 0: chỉ giờ + %, >= 1: kèm số tiền
    @iSuaKT     BIT = 0,          -- quyền Sửa «Kế toán · Định mức chi phí dự án»
    @iDanhSach  NVARCHAR(MAX) = NULL   -- NOIBO_LUU / CAPBAC_LUU / RNC_LUU / KIEM_GIO / LYDO_LUU / GIAITRINH_LUU / TIENDO_LUU: JSON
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
            -- Đợt 2: quỹ giờ theo hạng mục + cả dự án (fn_DUAN_QuyGio — đơn giá cấp bậc chỉ cho kế hoạch)
            SELECT * INTO #qg FROM dbo.fn_DUAN_QuyGio(@iDuAnId, (SELECT KeHoach FROM #sk));
            DECLARE @quy DECIMAL(18, 1) = (SELECT QuyGio FROM #qg WHERE LaTong = 1), @daLam DECIMAL(18, 2) = (SELECT GioDaLam FROM #sk);
            -- Đợt 3: tiến độ (PM ghi đè > sản lượng / khối lượng kế hoạch > việc xong theo giờ dự kiến) → EAC; < 10% không dự báo
            SELECT * INTO #td FROM dbo.fn_DUAN_TienDoEAC(@iDuAnId);
            DECLARE @td DECIMAL(9, 2) = (SELECT TienDo FROM #td),
                    @suaTd BIT = CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END;
            DECLARE @eacGio DECIMAL(18, 1) = CASE WHEN @td >= 10 AND @daLam > 0 THEN ROUND(@daLam * 100.0 / @td, 1) END,
                    @eacTien DECIMAL(19, 0) = CASE WHEN @td >= 10 AND (SELECT ChiPhiThucTe FROM #sk) > 0 THEN ROUND((SELECT ChiPhiThucTe FROM #sk) * 100.0 / @td, 0) END;
            DECLARE @vuotChua INT = (SELECT COUNT(*) FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @quy) v WHERE v.GioVuot > 0 AND v.LyDoId IS NULL);
            IF @iMucXem < 0   -- ngoài phạm vi dự án: chỉ có / chưa dự trù
                SELECT (SELECT DuAnId, MaDuAn, TenDuAn, TrangThai, XemTien = CAST(0 AS BIT), ChiTrangThai = CAST(1 AS BIT) FROM #sk FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            ELSE
                SELECT (SELECT s.DuAnId, s.MaDuAn, s.TenDuAn, s.TrangThai, s.TinhTrangKH, s.LaNoiBo, s.Den, s.PhanTramDung,   -- s.TienDo (cột dự án) thay bằng tiến độ EAC bên dưới
                               s.GioDaLam, s.Gio7Ngay, s.SoNguoi, s.SoHangMuc, s.HangMucChuaLoai, XemTien = @tien,
                               GiaTri = CASE WHEN @tien = 1 THEN s.GiaTri END, KeHoach = CASE WHEN @tien = 1 THEN s.KeHoach END,
                               ChiPhiThucTe = CASE WHEN @tien = 1 THEN s.ChiPhiThucTe END,
                               ConLai = CASE WHEN @tien = 1 AND s.KeHoach > 0 THEN s.KeHoach - s.ChiPhiThucTe END,
                               TranDinhMuc = CASE WHEN @tien = 1 THEN s.TranDinhMuc END,
                               KeHoachVuotDinhMuc = CAST(CASE WHEN s.TranDinhMuc > 0 AND s.KeHoach > s.TranDinhMuc THEN 1 ELSE 0 END AS BIT),
                               QuyGio = @quy, GioConLai = CASE WHEN @quy > 0 THEN @quy - @daLam END,
                               PhanTramGio = CASE WHEN @quy > 0 THEN CAST(ROUND(@daLam * 100.0 / @quy, 1) AS DECIMAL(9, 1)) END,
                               DenGio = CASE WHEN ISNULL(@quy, 0) <= 0 THEN NULL WHEN @daLam > @quy THEN 'DO' WHEN @daLam >= @quy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                               NguonQuy = (SELECT RNCTu FROM #qg WHERE LaTong = 1), PTBTu = (SELECT PTBTu FROM #qg WHERE LaTong = 1),
                               PTB = CASE WHEN @tien = 1 THEN (SELECT PTB FROM #qg WHERE LaTong = 1) END,
                               RNCChung = (SELECT RNC FROM #qg WHERE LaTong = 1), SuaKT = @iSuaKT,
                               TienDo = @td, TienDoTu = (SELECT TienDoTu FROM #td), TienDoTuDong = (SELECT TienDoTuDong FROM #td), TienDoTuDongTu = (SELECT TuDongTu FROM #td),
                               TienDoGhiChu = (SELECT GhiChu FROM #td), SuaTienDo = @suaTd,
                               EACGio = @eacGio, DuBaoVuotGio = CASE WHEN @eacGio > @quy AND @quy > 0 THEN @eacGio - @quy END,
                               EACTien = CASE WHEN @tien = 1 THEN @eacTien END,
                               DuBaoVuotTien = CASE WHEN @tien = 1 AND @eacTien > s.KeHoach AND s.KeHoach > 0 THEN @eacTien - s.KeHoach END,
                               DenDuBao = CASE WHEN (@eacGio > @quy AND @quy > 0) OR (@eacTien > s.KeHoach AND s.KeHoach > 0) THEN 'VANG' END,
                               SoDongVuotChuaLyDo = @vuotChua,
                               HangMuc = (SELECT q.KhoanLoaiId, q.TenLoai, C = CASE WHEN @tien = 1 THEN q.C END, q.RNC, q.RNCTu, q.QuyGio
                                          FROM #qg q WHERE q.LaTong = 0 ORDER BY q.ThuTu, q.TenLoai FOR JSON PATH),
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

    /* ---------- Đợt 2: bảng đơn giá giờ nội bộ theo cấp bậc (chỉ kế hoạch / dự báo) ---------- */
    IF @iLenh = 'CAPBAC_DS'
    BEGIN
        IF @tien = 0 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        SELECT (SELECT CapBac = (SELECT d.CapBacId Id, d.Ma, d.Ten, d.Nguon, d.MacDinh, d.ThuTu, d.DonGiaNhap, d.DonGiaBangLuong, d.SoNguoiBangLuong,
                                        d.DonGia, d.DonGiaTu, d.SoChucVu, d.BinhQuanCongTy
                                 FROM dbo.fn_DUAN_DonGiaCapBac() d ORDER BY d.ThuTu, d.Ten FOR JSON PATH),
                       ChucVu = (SELECT c.Id, c.TenChucVu Ten, m.CapBacId,
                                        SoNguoi = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0)
                                 FROM dbo.DM_CHUCVU c LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = c.Id
                                 WHERE ISNULL(c.IsDeleted, 0) = 0
                                 ORDER BY (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0) DESC, c.TenChucVu FOR JSON PATH),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'CAPBAC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @cb TABLE (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT);
        INSERT @cb SELECT ISNULL(j.Id, NEWID()), UPPER(LTRIM(RTRIM(j.Ma))), LTRIM(RTRIM(j.Ten)), ISNULL(NULLIF(j.Nguon, ''), 'BANGLUONG'),
                          CASE WHEN j.DonGiaGio > 0 THEN j.DonGiaGio END, ISNULL(j.MacDinh, 0), ISNULL(j.ThuTu, 0), ISNULL(j.Xoa, 0)
        FROM OPENJSON(@iDanhSach, '$.CapBac') WITH (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT) j;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND (ISNULL(Ma, '') = '' OR ISNULL(Ten, N'') = N'')) THROW 52207, N'Mỗi cấp bậc cần mã và tên.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon NOT IN ('NHAP', 'BANGLUONG')) THROW 52207, N'Nguồn đơn giá không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon = 'NHAP' AND DonGiaGio IS NULL) THROW 52207, N'Cấp bậc «nhập tay» cần đơn giá giờ.', 1;
        IF EXISTS (SELECT Ma FROM (SELECT Ma FROM @cb WHERE Xoa = 0 UNION ALL SELECT c.Ma FROM dbo.DUAN_DONGIA_CAPBAC c WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM @cb x WHERE x.Id = c.Id)) m GROUP BY Ma HAVING COUNT(*) > 1)
            THROW 52207, N'Mã cấp bậc bị trùng.', 1;
        DECLARE @cv TABLE (ChucVuId UNIQUEIDENTIFIER PRIMARY KEY, CapBacId UNIQUEIDENTIFIER);
        INSERT @cv SELECT DISTINCT j.ChucVuId, j.CapBacId FROM OPENJSON(@iDanhSach, '$.ChucVu') WITH (ChucVuId UNIQUEIDENTIFIER, CapBacId UNIQUEIDENTIFIER) j
        JOIN dbo.DM_CHUCVU c ON c.Id = j.ChucVuId;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CAPBAC', s.Id, 'CapBac',
                   (SELECT c.Ma, c.Ten, c.Nguon, c.DonGiaGio, c.MacDinh, c.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, IsDeleted = s.Xoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName
            FROM @cb s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = s.Id
            WHERE c.Id IS NULL OR c.Ma <> s.Ma OR c.Ten <> s.Ten OR c.Nguon <> s.Nguon OR ISNULL(c.DonGiaGio, -1) <> ISNULL(s.DonGiaGio, -1) OR c.MacDinh <> s.MacDinh OR c.IsDeleted <> s.Xoa;
            MERGE dbo.DUAN_DONGIA_CAPBAC t USING @cb s ON t.Id = s.Id
            WHEN MATCHED THEN UPDATE SET Ma = s.Ma, Ten = s.Ten, Nguon = s.Nguon, DonGiaGio = s.DonGiaGio, MacDinh = s.MacDinh, ThuTu = s.ThuTu,
                                         IsDeleted = s.Xoa, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED AND s.Xoa = 0 THEN INSERT (Id, Ma, Ten, Nguon, DonGiaGio, MacDinh, ThuTu, NguoiSua) VALUES (s.Id, s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, s.ThuTu, @iUserName);
            -- một cấp mặc định
            IF (SELECT COUNT(*) FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1) > 1
                UPDATE dbo.DUAN_DONGIA_CAPBAC SET MacDinh = 0
                WHERE IsDeleted = 0 AND MacDinh = 1 AND Id <> (SELECT TOP 1 Id FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1 ORDER BY NgaySua DESC, ThuTu);
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CHUCVU', s.ChucVuId, 'CapBacId', CAST(m.CapBacId AS NVARCHAR(36)), CAST(s.CapBacId AS NVARCHAR(36)), @iUserName
            FROM @cv s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = s.ChucVuId
            WHERE ISNULL(CAST(m.CapBacId AS VARCHAR(36)), '') <> ISNULL(CAST(s.CapBacId AS VARCHAR(36)), '');
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN @cv s ON s.ChucVuId = m.ChucVuId WHERE s.CapBacId IS NULL;
            MERGE dbo.DUAN_DONGIA_CAPBAC_CV t USING (SELECT * FROM @cv WHERE CapBacId IS NOT NULL) s ON t.ChucVuId = s.ChucVuId
            WHEN MATCHED AND t.CapBacId <> s.CapBacId THEN UPDATE SET CapBacId = s.CapBacId, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (ChucVuId, CapBacId, NguoiSua) VALUES (s.ChucVuId, s.CapBacId, @iUserName);
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = m.CapBacId WHERE c.IsDeleted = 1;
        COMMIT;
        SELECT (SELECT SoCapBac = (SELECT COUNT(*) FROM @cb), SoChucVu = (SELECT COUNT(*) FROM @cv) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: tỷ trọng nhân công trực tiếp R_NC (tầng 1 theo loại dự án · tầng 2 theo hạng mục dự án) ---------- */
    IF @iLenh = 'RNC_DS'
    BEGIN
        IF @tien = 0 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        SELECT (SELECT Loai = (SELECT x.LoaiDuAnId, x.Ma, x.Ten, x.TyLeDinhMuc, n.TyLeNhanCong
                               FROM (SELECT CAST('00000000-0000-0000-0000-000000000000' AS UNIQUEIDENTIFIER) LoaiDuAnId, '' Ma, N'Mặc định chung (khi loại chưa đặt)' Ten,
                                            CAST(NULL AS FLOAT) TyLeDinhMuc, 0 Th
                                     UNION ALL
                                     SELECT d.Id, d.Ma, d.TenGoi, y.TyLe, 1 FROM dbo.DM_LOAIDUAN d LEFT JOIN dbo.DUAN_KHOAN_TYLE y ON y.LoaiDuAnId = d.Id
                                     WHERE ISNULL(d.IsDeleted, 0) = 0) x
                               LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC n ON n.LoaiDuAnId = x.LoaiDuAnId
                               ORDER BY x.Th, x.Ma FOR JSON PATH, INCLUDE_NULL_VALUES),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'RNC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @rl TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TyLe DECIMAL(5, 2), LaHangMuc BIT, DuAnId UNIQUEIDENTIFIER);
        INSERT @rl SELECT j.LoaiDuAnId, j.TyLeNhanCong, 0, NULL FROM OPENJSON(@iDanhSach, '$.Loai') WITH (LoaiDuAnId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        WHERE j.LoaiDuAnId = '00000000-0000-0000-0000-000000000000' OR EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN d WHERE d.Id = j.LoaiDuAnId);
        INSERT @rl SELECT j.KhoanLoaiId, j.TyLeNhanCong, 1, l.DuAnId FROM OPENJSON(@iDanhSach, '$.HangMuc') WITH (KhoanLoaiId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = j.KhoanLoaiId AND l.IsDeleted = 0;
        IF EXISTS (SELECT 1 FROM @rl WHERE TyLe < 0 OR TyLe > 100) THROW 52207, N'Tỷ trọng nhân công phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT CASE r.LaHangMuc WHEN 1 THEN 'RNC_HANGMUC' ELSE 'RNC_LOAI' END, r.Id, r.DuAnId, 'TyLeNhanCong',
                   CAST(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong) AS NVARCHAR(20)), CAST(r.TyLe AS NVARCHAR(20)), @iUserName
            FROM @rl r
            LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC a ON r.LaHangMuc = 0 AND a.LoaiDuAnId = r.Id
            LEFT JOIN dbo.DUAN_KHOAN_LOAI_NC b ON r.LaHangMuc = 1 AND b.KhoanLoaiId = r.Id
            WHERE ISNULL(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong), -1) <> ISNULL(r.TyLe, -1);
            DELETE a FROM dbo.DUAN_KHOAN_TYLE_NC a JOIN @rl r ON r.LaHangMuc = 0 AND r.Id = a.LoaiDuAnId WHERE r.TyLe IS NULL;
            DELETE b FROM dbo.DUAN_KHOAN_LOAI_NC b JOIN @rl r ON r.LaHangMuc = 1 AND r.Id = b.KhoanLoaiId WHERE r.TyLe IS NULL;
            MERGE dbo.DUAN_KHOAN_TYLE_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 0 AND TyLe IS NOT NULL) s ON t.LoaiDuAnId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (LoaiDuAnId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
            MERGE dbo.DUAN_KHOAN_LOAI_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 1 AND TyLe IS NOT NULL) s ON t.KhoanLoaiId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (KhoanLoaiId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @rl) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ================= Đợt 3: cảnh báo mềm khi ghi giờ + mã nguyên nhân vượt + tiến độ / EAC ================= */
    IF @iLenh IN ('KIEM_GIO', 'LYDO_LUU') AND @iDuAnId IS NULL AND ISJSON(@iDanhSach) = 1   -- đường ghi giờ chỉ biết công việc
        SELECT @iDuAnId = v.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.Id = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER);

    IF @iLenh = 'KIEM_GIO'   -- trước khi lưu giờ: {SoGio, CongViecId?} → mức XANH / VANG / DO, giờ vượt, danh sách lý do (chỉ đọc, không chặn; tiền theo @tien)
    BEGIN
        IF @iDuAnId IS NULL BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kgSo DECIMAL(18, 2) = ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoGio') AS DECIMAL(18, 2)), 0),
                @kgTong DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongMoi') AS DECIMAL(18, 2)),   -- popup gửi cả bảng chi tiết: tổng mới − tổng đang lưu
                @kgCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER);
        IF @kgTong IS NOT NULL
            SET @kgSo = @kgTong - ISNULL((SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                         WHERE @kgCv IS NOT NULL AND c.CongViecId = @kgCv AND ISNULL(c.IsDeleted, 0) = 0), 0);
        IF @kgSo <= 0 BEGIN SELECT (SELECT Muc = 'XANH', SoGio = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kgKH DECIMAL(19, 0) = (SELECT TOP 1 k.KeHoach FROM (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) KeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) k);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO WHERE DuAnId = @iDuAnId AND LaNoiBo = 1) BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        SELECT * INTO #kq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @kgKH) WHERE LaTong = 1;
        DECLARE @kgQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #kq), @kgPtb DECIMAL(18, 0) = (SELECT PTB FROM #kq),
                @kgDa DECIMAL(18, 2) = (SELECT GioDaLam FROM dbo.fn_DUAN_SucKhoe(@iDuAnId));
        DECLARE @kgSau DECIMAL(18, 2) = ISNULL(@kgDa, 0) + @kgSo;
        DECLARE @kgVuot DECIMAL(18, 2) = CASE WHEN @kgQuy > 0 AND @kgSau > @kgQuy THEN CASE WHEN @kgSau - @kgQuy > @kgSo THEN @kgSo ELSE @kgSau - @kgQuy END ELSE 0 END;
        SELECT (SELECT SoGio = @kgSo, Muc = CASE WHEN ISNULL(@kgQuy, 0) <= 0 THEN 'XANH' WHEN @kgSau > @kgQuy THEN 'DO' WHEN @kgSau >= @kgQuy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                       QuyGio = @kgQuy, GioDaLam = @kgDa, GioSauKhi = @kgSau, GioConLai = CASE WHEN @kgQuy > 0 THEN @kgQuy - @kgSau END, GioVuot = @kgVuot,
                       TienVuot = CASE WHEN @tien = 1 AND @kgVuot > 0 THEN CAST(ROUND(@kgVuot * @kgPtb, 0) AS DECIMAL(19, 0)) END,
                       LyDo = JSON_QUERY(CASE WHEN @kgQuy > 0 AND @kgSau > @kgQuy THEN (SELECT l.Id, l.Ma, l.TenGoi FROM dbo.DM_LYDO_VUOTGIO l WHERE l.IsDeleted = 0 AND l.IsActived = 1 ORDER BY l.ThuTu, l.TenGoi FOR JSON PATH) END)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('LYDO_LUU', 'GIAITRINH_LUU')   -- nhân viên ghi lý do ngay khi lưu giờ vượt / chủ trì – Kế toán giải trình dòng chưa có lý do
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @lyId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LyDoId') AS UNIQUEIDENTIFIER),
                @lyGc NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N''),
                @lyCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER),
                @lyCt UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.ChiTietId') AS UNIQUEIDENTIFIER),
                @lySo DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoGio') AS DECIMAL(18, 2));
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_LYDO_VUOTGIO WHERE Id = @lyId AND IsDeleted = 0 AND IsActived = 1) THROW 52208, N'Chọn mã nguyên nhân vượt giờ.', 1;
        IF @lyGc IS NULL THROW 52208, N'Ghi rõ nguyên nhân (ghi chú bắt buộc).', 1;
        IF @iLenh = 'GIAITRINH_LUU'
        BEGIN
            IF @iSuaKT = 0 AND dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán giải trình.', 1;
            IF @lyCt IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
                                            WHERE c.Id = @lyCt AND v.DuAnId = @iDuAnId) THROW 52206, N'Dòng giờ không thuộc dự án.', 1;
            SELECT @lyCv = c.CongViecId, @lySo = c.SoGioCong FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.Id = @lyCt;
        END
        ELSE IF @lyCt IS NULL AND @lyCv IS NOT NULL   -- gắn dòng giờ vừa lưu (cùng người, cùng số giờ, trong 30 phút)
            SELECT TOP 1 @lyCt = c.Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            WHERE c.CongViecId = @lyCv AND ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -30, GETDATE())
              AND (@lySo IS NULL OR ABS(ISNULL(c.SoGioCong, 0) - @lySo) < 0.01)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GIO_VUOT g WHERE g.ChiTietId = c.Id)
            ORDER BY c.NgayTao DESC;
        DECLARE @lyKH DECIMAL(19, 0) = (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0);
        SELECT * INTO #lq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @lyKH) WHERE LaTong = 1;
        DECLARE @lyQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #lq), @lyPtb DECIMAL(18, 0) = (SELECT PTB FROM #lq), @lyVuot DECIMAL(18, 2);
        IF @lyCt IS NOT NULL SELECT @lyVuot = GioVuot FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @lyQuy) WHERE ChiTietId = @lyCt;
        IF @lyVuot IS NULL SET @lyVuot = CASE WHEN @lyQuy > 0 THEN (SELECT CASE WHEN x.Da - @lyQuy > ISNULL(@lySo, 0) THEN ISNULL(@lySo, 0) WHEN x.Da > @lyQuy THEN x.Da - @lyQuy ELSE 0 END
                                                                     FROM (SELECT GioDaLam Da FROM dbo.fn_DUAN_SucKhoe(@iDuAnId)) x) END;
        BEGIN TRAN;
            IF @lyCt IS NOT NULL DELETE dbo.DUAN_GIO_VUOT WHERE ChiTietId = @lyCt AND @iLenh = 'GIAITRINH_LUU';
            INSERT dbo.DUAN_GIO_VUOT (DuAnId, CongViecId, ChiTietId, SoGio, GioVuot, TienVuot, QuyGioLuc, LyDoId, GhiChu, Nguon, NguoiTao)
            VALUES (@iDuAnId, @lyCv, @lyCt, @lySo, ISNULL(@lyVuot, 0), CAST(ROUND(ISNULL(@lyVuot, 0) * ISNULL(@lyPtb, 0), 0) AS DECIMAL(19, 0)), @lyQuy,
                    @lyId, @lyGc, CASE @iLenh WHEN 'LYDO_LUU' THEN 'NHANVIEN' ELSE 'GIAITRINH' END, @iUserName);
        COMMIT;
        SELECT (SELECT Id = SCOPE_IDENTITY(), GanDong = CAST(CASE WHEN @lyCt IS NULL THEN 0 ELSE 1 END AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'GIAITRINH_DS'   -- dòng giờ ghi sau khi đã vượt quỹ giờ của một dự án (+ lý do nếu có)
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @iMucXem < 0 THROW 52205, N'Không có quyền xem dự án này.', 1;
        DECLARE @gtKH DECIMAL(19, 0) = (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0);
        SELECT * INTO #gq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @gtKH) WHERE LaTong = 1;
        DECLARE @gtQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #gq), @gtPtb DECIMAL(18, 0) = (SELECT PTB FROM #gq);
        SELECT (SELECT QuyGio = @gtQuy, SuaGiaiTrinh = CAST(CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END AS BIT), XemTien = @tien,
                       LyDo = (SELECT l.Id, l.Ma, l.TenGoi FROM dbo.DM_LYDO_VUOTGIO l WHERE l.IsDeleted = 0 AND l.IsActived = 1 ORDER BY l.ThuTu, l.TenGoi FOR JSON PATH),
                       Dong = (SELECT TOP 300 v.ChiTietId, v.Ngay, v.NguoiTao, NguoiTen = ISNULL(NULLIF(t.Ten, N''), v.NguoiTao), v.TenViec, v.TenChiTiet, v.SoGio, v.GioVuot,
                                      TienVuot = CASE WHEN @tien = 1 THEN CAST(ROUND(v.GioVuot * ISNULL(@gtPtb, 0), 0) AS DECIMAL(19, 0)) END,
                                      v.LyDoId, LyDo = l.TenGoi, v.LyDoGhiChu, v.LyDoNguon
                               FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @gtQuy) v
                               LEFT JOIN dbo.TAIKHOAN t ON t.UserName = v.NguoiTao
                               LEFT JOIN dbo.DM_LYDO_VUOTGIO l ON l.Id = v.LyDoId
                               WHERE v.GioVuot > 0 ORDER BY CASE WHEN v.LyDoId IS NULL THEN 0 ELSE 1 END, v.Ngay DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'LYDO_BAOCAO'   -- Kế toán: nguyên nhân vượt giờ theo dự án × mã (đã ghi)
    BEGIN
        IF @tien = 0 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        DECLARE @bcTu DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TuNgay') AS DATE), @bcDen DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DenNgay') AS DATE);
        SELECT (SELECT Ma = (SELECT l.Id, l.Ma, l.TenGoi, SoLan = COUNT(g.Id), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0))
                             FROM dbo.DM_LYDO_VUOTGIO l LEFT JOIN dbo.DUAN_GIO_VUOT g ON g.LyDoId = l.Id
                                  AND (@bcTu IS NULL OR g.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @bcDen))
                             WHERE l.IsDeleted = 0 GROUP BY l.Id, l.Ma, l.TenGoi, l.ThuTu ORDER BY l.ThuTu FOR JSON PATH),
                       DuAn = (SELECT TOP 200 g.DuAnId, d.MaDuAn, d.TenDuAn, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0)),
                                      ChiTiet = (SELECT l2.TenGoi, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g2.GioVuot, 0)) FROM dbo.DUAN_GIO_VUOT g2 JOIN dbo.DM_LYDO_VUOTGIO l2 ON l2.Id = g2.LyDoId
                                                 WHERE g2.DuAnId = g.DuAnId AND (@bcTu IS NULL OR g2.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g2.NgayTao < DATEADD(DAY, 1, @bcDen))
                                                 GROUP BY l2.TenGoi, l2.ThuTu ORDER BY l2.ThuTu FOR JSON PATH)
                               FROM dbo.DUAN_GIO_VUOT g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
                               WHERE (@bcTu IS NULL OR g.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @bcDen))
                               GROUP BY g.DuAnId, d.MaDuAn, d.TenDuAn ORDER BY SUM(ISNULL(g.GioVuot, 0)) DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'TIENDO_LUU'   -- chủ trì / Kế toán ghi đè % tiến độ (để trống = tự tính)
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @iSuaKT = 0 AND dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán sửa tiến độ.', 1;
        DECLARE @tdMoi DECIMAL(9, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TienDo') AS DECIMAL(9, 2)),
                @tdGc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N'');
        IF @tdMoi < 0 OR @tdMoi > 100 THROW 52207, N'Tiến độ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT @iDuAnId, 'TienDo', CAST((SELECT TienDo FROM dbo.DUAN_QUANTRI_TIENDO WHERE DuAnId = @iDuAnId) AS NVARCHAR(20)), CAST(@tdMoi AS NVARCHAR(20)), @iUserName;
            IF @tdMoi IS NULL DELETE dbo.DUAN_QUANTRI_TIENDO WHERE DuAnId = @iDuAnId;
            ELSE MERGE dbo.DUAN_QUANTRI_TIENDO t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
                 WHEN MATCHED THEN UPDATE SET TienDo = @tdMoi, GhiChu = @tdGc, NguoiSua = @iUserName, NgaySua = GETDATE()
                 WHEN NOT MATCHED THEN INSERT (DuAnId, TienDo, GhiChu, NguoiSua) VALUES (@iDuAnId, @tdMoi, @tdGc, @iUserName);
        COMMIT;
        SELECT (SELECT TienDo = @tdMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 52200, N'Lệnh không hợp lệ.', 1;
END
GO

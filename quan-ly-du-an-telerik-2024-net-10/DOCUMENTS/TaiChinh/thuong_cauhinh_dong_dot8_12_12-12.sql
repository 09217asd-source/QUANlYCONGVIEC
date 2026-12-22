/* =====================================================================================================================
   CẤU HÌNH THƯỞNG ĐỘNG — ĐỢT 8–12 (12/12/2026, chủ dự án «Duyệt cả đợt 8–12» sau bảng đối chiếu đặc tả «Tính thưởng động»)
   Đợt 8  hệ số vai trò dự án (PM / Dev / Triển khai / Thời vụ + vai trò sẵn có) — VAITRO.HESO.<Ma>, mặc định 1 = không đổi số
   Đợt 9  cơ sở trích quỹ chi thưởng dự án: THUCTHU (đang chạy) / DOANHTHUTHUAN / LOINHUANGOP (sàn 0); thưởng năm: LAILO / DOANHTHUTHUAN
   Đợt 10 giải ngân phần giữ lại theo điều kiện (số ngày / thu đủ công nợ) + quy tắc người nghỉ việc — bảng THUONG_GIULAI (mới, không đụng EF)
   Đợt 11 Q1: thưởng cuối năm trừ khoản chi thưởng dự án đã nhận trong năm (khoá QUY.TRU_THUONGDUAN_NAM)
   Đợt 12 giả lập chi thưởng dự án THEO CẤP + THẨM QUYỀN QUẢN LÝ (chủ dự án 12/12: «Các cấp cho chức năng giả lập riêng theo thẩm quyền quản lý»)
          · Hệ thống / Loại dự án: ceo hoặc Duyệt «Điểm đánh giá & KPI»  · Phòng ban: thêm lãnh đạo phòng đó
          · Dự án: thêm kế toán (Duyệt Lương), chủ trì, lãnh đạo phòng của dự án
          Cấp trên: quỹ từng dự án (cơ sở × tỷ lệ, giữ lại); cấp dự án: chia từng người (đủ tham số). CHỈ ĐỌC.
   Chạy tệp này TRƯỚC rồi `thuong_cauhinh_dong_dot8_12_sinh.py <DB> --chay` (sửa SP đang chạy từ định nghĩa sống).
   Idempotent (MERGE / CREATE OR ALTER / IF OBJECT_ID). Mã lỗi 52940–52949.
   ĐÃ CHẠY: DEV 12/12/2026 (+ sinh.py, chụp 229 nhóm trước = sau) · PROD 12/12/2026 sau «Chạy PROD» (+ sinh.py; md5 23/25 khớp, 2 SP chỉ khác dòng chú thích đầu bản DEV; chụp 392 nhóm trước = sau)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
/* ---------- 1. Vai trò dự án bổ sung (danh mục Vị trí việc làm › Vai trò dự án; cờ tính công / chi phí tắt) ---------- */
MERGE dbo.DM_DUAN_VAITRO AS d
USING (VALUES ('PM', N'Quản lý dự án (PM)', N'Quản lý', 'MOT', 1),
              ('DEV', N'Lập trình (Dev)', N'Kỹ thuật', 'NHIEU', 5),
              ('TRIENKHAI', N'Triển khai', N'Triển khai', 'NHIEU', 40),
              ('THOIVU', N'Thời vụ', N'Lao động', 'NHIEU', 50)) s (Ma, Ten, Nhom, LoaiChon, ThuTu)
ON d.Ma = s.Ma
WHEN NOT MATCHED THEN INSERT (Id, Ma, Ten, MoTa, NhomVaiTro, LoaiChon, ThuTu, TinhCong, TinhChiPhi, IsHeThong, IsActived, NguoiTao, NgayTao)
    VALUES (NEWID(), s.Ma, s.Ten, N'Hệ số thưởng dự án: VAITRO.HESO.' + s.Ma + N' (tab Chính sách thưởng)', s.Nhom, s.LoaiChon, s.ThuTu, 0, 0, 1, 1, 'claude:thuong-dot8-1212', GETDATE());
GO
/* ---------- 2. Khoá ---------- */
MERGE dbo.THUONG_KHOA AS d
USING (VALUES
  ('VAITRO.HESO.PM', 'VAITRO', N'Hệ số vai trò: Quản lý dự án (PM)', 'SO', 0, 10, NULL, 1, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', N'Nhân vào điểm (giờ × mức phức tạp) khi chia chi thưởng dự án. Người nhiều vai trò lấy hệ số cao nhất. Gán vai trò ở Quản lý dự án › Người tham gia.', 'DM_DUAN_VAITRO', 51),
  ('VAITRO.HESO.DEV', 'VAITRO', N'Hệ số vai trò: Lập trình (Dev)', 'SO', 0, 10, NULL, 1, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', N'Nhân vào điểm (giờ × mức phức tạp) khi chia chi thưởng dự án. Người nhiều vai trò lấy hệ số cao nhất. Gán vai trò ở Quản lý dự án › Người tham gia.', 'DM_DUAN_VAITRO', 51),
  ('VAITRO.HESO.TRIENKHAI', 'VAITRO', N'Hệ số vai trò: Triển khai', 'SO', 0, 10, NULL, 1, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', N'Nhân vào điểm (giờ × mức phức tạp) khi chia chi thưởng dự án. Người nhiều vai trò lấy hệ số cao nhất. Gán vai trò ở Quản lý dự án › Người tham gia.', 'DM_DUAN_VAITRO', 51),
  ('VAITRO.HESO.THOIVU', 'VAITRO', N'Hệ số vai trò: Thời vụ', 'SO', 0, 10, NULL, 1, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', N'Áp cho người được gán vai trò Thời vụ, hoặc hồ sơ loại nhân viên Thời vụ chưa gán vai trò nào.', 'DM_DUAN_VAITRO', 51),
  ('QUY.GIULAI_DIEUKIEN', 'QUY', N'Điều kiện giải ngân phần giữ lại', 'CHUOI', NULL, NULL, 'NGAY,THUDU,THUDU_HOAC_NGAY', NULL, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', N'NGAY = đủ số ngày từ ngày chốt (mặc định) · THUDU = dự án thu đủ công nợ (thực thu ≥ max(nghiệm thu, giá trị HĐ)) · THUDU_HOAC_NGAY = điều kiện nào đến trước.', NULL, 17),
  ('QUY.GIULAI_NGHIVIEC', 'QUY', N'Người nghỉ việc trước khi giải ngân phần giữ lại', 'CHUOI', NULL, NULL, 'GIU,HUY,TRANGAY', NULL, 'HETHONG,LOAIDUAN,PHONGBAN,DUAN', N'GIU = vẫn trả khi đủ điều kiện (mặc định) · HUY = không trả phần giữ lại (ceo vẫn giải ngân được, có lý do) · TRANGAY = trả ngay khi nghỉ.', NULL, 18),
  ('QUY.TRU_THUONGDUAN_NAM', 'QUY', N'Thưởng cuối năm trừ chi thưởng dự án đã nhận', 'CHUOI', NULL, NULL, 'CO,KHONG', NULL, 'HETHONG', N'Chi thưởng dự án = tạm ứng thưởng, trừ vào thưởng cuối năm của cùng người trong năm. CO (mặc định) · KHONG.', NULL, 19)
) s (Khoa, Nhom, Ten, Kieu, Mn, Mx, Chon, MacDinh, PhamVi, MoTa, NguonCu, ThuTu)
ON d.Khoa = s.Khoa
WHEN MATCHED THEN UPDATE SET Ten = s.Ten, MoTa = s.MoTa, GiaTriChon = s.Chon
WHEN NOT MATCHED THEN INSERT (Khoa, Nhom, Ten, TenBien, KieuGiaTri, GiaTriMin, GiaTriMax, GiaTriChon, MacDinhAnToan, ChoPhepPhamVi, LaBien, MoTa, NguonCu, ThuTu)
    VALUES (s.Khoa, s.Nhom, s.Ten, NULL, s.Kieu, s.Mn, s.Mx, s.Chon, s.MacDinh, s.PhamVi, 0, s.MoTa, s.NguonCu, s.ThuTu);
UPDATE dbo.THUONG_KHOA SET GiaTriChon = 'THUCTHU,DOANHTHUTHUAN,LOINHUANGOP', ChoPhepPhamVi = 'HETHONG,LOAIDUAN,PHONGBAN,DUAN',
       MoTa = N'THUCTHU = tiền đã thu (mặc định, như trước) · DOANHTHUTHUAN = doanh thu nghiệm thu luỹ kế (quy VND, theo số đợt thanh toán) · LOINHUANGOP = doanh thu nghiệm thu − chi phí thực tế (sàn 0).'
WHERE Khoa = 'QUY.CO_SO_DUAN';
UPDATE dbo.THUONG_KHOA SET GiaTriChon = 'LAILO,DOANHTHUTHUAN',
       MoTa = N'LAILO = lãi dự án cả năm, lỗ = 0 (mặc định) · DOANHTHUTHUAN = doanh thu nghiệm thu trong năm.'
WHERE Khoa = 'QUY.CO_SO_NAM';
UPDATE dbo.THUONG_KHOA SET MoTa = N'Hệ số vai trò dự án mặc định (người chưa gán vai trò).' WHERE Khoa = 'VAITRO.HESO.MACDINH';
GO
/* ---------- 3. Giả lập: giá trị đè trong phiên (SESSION_CONTEXT 'THUONG_DE' = {"Khoá": giá trị}) — chỉ đặt trong sp_THUONG_GiaLapDuAn, xoá ngay sau ---------- */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_De (@Khoa varchar(60))
RETURNS nvarchar(400)
AS
BEGIN
    DECLARE @j nvarchar(4000) = CAST(SESSION_CONTEXT(N'THUONG_DE') AS nvarchar(4000));
    IF @j IS NULL RETURN NULL;
    RETURN JSON_VALUE(@j, '$."' + @Khoa + '"');
END
GO
/* fn_THUONG_So: thêm đường giả lập (không có SESSION_CONTEXT = như cũ) */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_So (@Khoa varchar(60), @Ngay date, @DuAnId uniqueidentifier)
RETURNS decimal(19,4)
AS
BEGIN
    IF SESSION_CONTEXT(N'THUONG_DE') IS NOT NULL
    BEGIN
        DECLARE @de decimal(19,4) = TRY_CAST(dbo.fn_THUONG_De(@Khoa) AS decimal(19,4));
        IF @de IS NOT NULL RETURN @de;
    END
    -- đường nhanh: khoá không có nguồn chính → chỉ đọc bảng mới (cùng thứ tự cấp như fn_THUONG_ThamSo); gọi theo từng dòng trong SP đang chạy
    IF EXISTS (SELECT 1 FROM dbo.THUONG_KHOA WHERE Khoa = @Khoa AND PhamViNguonChinh IS NULL)
    BEGIN
        DECLARE @loai uniqueidentifier, @dv uniqueidentifier, @v decimal(19,4), @co bit = 0;
        IF @DuAnId IS NOT NULL SELECT @loai = LoaiDuAnId, @dv = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT TOP (1) @v = t.GiaTri, @co = 1
        FROM dbo.THUONG_THAMSO t
        WHERE t.Khoa = @Khoa AND t.TrangThai = 1 AND t.HieuLucTu <= @Ngay AND t.HieuLucDenX >= @Ngay
          AND (t.PhamVi = 'HETHONG' OR (t.PhamVi = 'DUAN' AND t.PhamViId = @DuAnId) OR (t.PhamVi = 'LOAIDUAN' AND t.PhamViId = @loai) OR (t.PhamVi = 'PHONGBAN' AND t.PhamViId = @dv))
        ORDER BY CASE t.PhamVi WHEN 'DUAN' THEN 1 WHEN 'LOAIDUAN' THEN 2 WHEN 'PHONGBAN' THEN 3 ELSE 4 END;
        IF @co = 1 RETURN @v;
        RETURN (SELECT MacDinhAnToan FROM dbo.THUONG_KHOA WHERE Khoa = @Khoa);
    END
    RETURN (SELECT GiaTri FROM dbo.fn_THUONG_ThamSo(@Khoa, @Ngay, @DuAnId));
END
GO
CREATE OR ALTER FUNCTION dbo.fn_THUONG_Chuoi (@Khoa varchar(60), @Ngay date, @DuAnId uniqueidentifier)
RETURNS nvarchar(400)
AS
BEGIN
    IF SESSION_CONTEXT(N'THUONG_DE') IS NOT NULL AND dbo.fn_THUONG_De(@Khoa) IS NOT NULL RETURN dbo.fn_THUONG_De(@Khoa);
    RETURN (SELECT GiaTriChuoi FROM dbo.fn_THUONG_ThamSo(@Khoa, @Ngay, @DuAnId));
END
GO
/* tỷ lệ trích riêng: giả lập đè tỷ lệ trích → coi như riêng */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_TyLeTrichRieng (@DuAnId uniqueidentifier, @Ngay date)
RETURNS decimal(19,4)
AS
BEGIN
    IF SESSION_CONTEXT(N'THUONG_DE') IS NOT NULL AND TRY_CAST(dbo.fn_THUONG_De('QUY.TRICH_DUAN_PCT') AS decimal(19,4)) IS NOT NULL
        RETURN TRY_CAST(dbo.fn_THUONG_De('QUY.TRICH_DUAN_PCT') AS decimal(19,4));
    RETURN (SELECT CASE WHEN Nguon IN ('HETHONG', 'MACDINH') THEN NULL ELSE GiaTri END FROM dbo.fn_THUONG_ThamSo('QUY.TRICH_DUAN_PCT', @Ngay, @DuAnId));
END
GO
/* ---------- 4. Đợt 8: hệ số vai trò của một người trong dự án ---------- */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_HeSoVaiTro (@DuAnId uniqueidentifier, @TaiKhoanId uniqueidentifier, @Ngay date)
RETURNS decimal(9,4)
AS
BEGIN
    IF @TaiKhoanId IS NULL RETURN 1;
    DECLARE @h decimal(19,4) = (
        SELECT MAX(dbo.fn_THUONG_So('VAITRO.HESO.' + v.Ma, @Ngay, @DuAnId))
        FROM dbo.DUAN_QUANLYDUAN_VAITRO r JOIN dbo.DM_DUAN_VAITRO v ON v.Id = r.VaiTroId OR (r.VaiTroId IS NULL AND v.Ma = r.VaiTro)
        WHERE r.DuAnId = @DuAnId AND r.TaiKhoanId = @TaiKhoanId AND EXISTS (SELECT 1 FROM dbo.THUONG_KHOA k WHERE k.Khoa = 'VAITRO.HESO.' + v.Ma));
    IF @h IS NULL AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.Id = @TaiKhoanId AND n.LoaiNhanVienId = 9)
        SET @h = dbo.fn_THUONG_So('VAITRO.HESO.THOIVU', @Ngay, @DuAnId);
    RETURN ISNULL(@h, ISNULL(dbo.fn_THUONG_So('VAITRO.HESO.MACDINH', @Ngay, @DuAnId), 1));
END
GO
/* ---------- 5. Đợt 9: cơ sở quỹ ---------- */
-- doanh thu nghiệm thu (quy VND) — cùng định nghĩa «doanh thu ghi nhận» của sp_QLDA_TongQuan / sp_TC_VanHanh_TinhThang
CREATE OR ALTER FUNCTION dbo.fn_THUONG_DoanhThuNT (@DuAnId uniqueidentifier, @Tu date, @Den date)
RETURNS decimal(18,0)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(CAST(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1) AS decimal(18,0)))
                   FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
                   WHERE d.DuAnId = @DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) IS NOT NULL
                     AND CAST(COALESCE(d.NgayNghiemThu, d.NgayThucTe) AS date) BETWEEN ISNULL(@Tu, '20000101') AND @Den), 0);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_THUONG_CoSoLoai (@DuAnId uniqueidentifier, @Ngay date)
RETURNS varchar(20)
AS
BEGIN
    DECLARE @c varchar(20) = UPPER(ISNULL(dbo.fn_THUONG_Chuoi('QUY.CO_SO_DUAN', @Ngay, @DuAnId), 'THUCTHU'));
    RETURN CASE WHEN @c IN ('DOANHTHUTHUAN', 'LOINHUANGOP') THEN @c WHEN @c = 'LAILO' THEN 'LOINHUANGOP' ELSE 'THUCTHU' END;
END
GO
-- cơ sở trích quỹ chi thưởng dự án (THUCTHU mặc định = fn_DUAN_ThucThu như trước, không đổi số)
CREATE OR ALTER FUNCTION dbo.fn_THUONG_CoSoQuy (@DuAnId uniqueidentifier, @Ngay date)
RETURNS decimal(18,0)
AS
BEGIN
    DECLARE @c varchar(20) = dbo.fn_THUONG_CoSoLoai(@DuAnId, @Ngay);
    IF @c = 'THUCTHU' RETURN dbo.fn_DUAN_ThucThu(@DuAnId);
    DECLARE @dt decimal(18,0) = dbo.fn_THUONG_DoanhThuNT(@DuAnId, NULL, @Ngay);
    IF @c = 'DOANHTHUTHUAN' RETURN @dt;
    DECLARE @cp decimal(18,0) = ISNULL((SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @Ngay) f WHERE f.DuAnId = @DuAnId AND f.TinhVao = 1), 0);
    RETURN CASE WHEN @dt - @cp > 0 THEN @dt - @cp ELSE 0 END;
END
GO
/* fn_THUONG_Dot7Bat (tên giữ nguyên): dự án chia khác cách cũ → sp_TaiChinhCaNhan lấy số từ màn chi tiết. Thêm: hệ số vai trò ≠ 1 (đợt 8) */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_Dot7Bat (@DuAnId uniqueidentifier, @Ngay date)
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN ISNULL(dbo.fn_THUONG_So('NANGSUAT.TRONGSO_GIO_PCT', @Ngay, @DuAnId), 100) <> 100
                  OR ISNULL(dbo.fn_THUONG_So('NANGSUAT.TRONGSO_DIEM_PCT', @Ngay, @DuAnId), 0) <> 0
                  OR ISNULL(dbo.fn_THUONG_So('MERIT.LOI_NGHIEMTRONG_TRU_PCT', @Ngay, @DuAnId), 0) <> 0
                  OR EXISTS (SELECT 1 FROM dbo.THUONG_KHOA k WHERE k.Khoa LIKE 'VAITRO.HESO.%' AND k.IsActived = 1
                               AND ISNULL(dbo.fn_THUONG_So(k.Khoa, @Ngay, @DuAnId), 1) <> 1) THEN 1 ELSE 0 END;
END
GO
/* ---------- 6. Đợt 10: giải ngân phần giữ lại ---------- */
IF OBJECT_ID('dbo.THUONG_GIULAI') IS NULL
CREATE TABLE dbo.THUONG_GIULAI (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_THUONG_GIULAI PRIMARY KEY DEFAULT NEWID(),
    ChiThuongId uniqueidentifier NOT NULL, DongId uniqueidentifier NOT NULL, DuAnId uniqueidentifier NOT NULL, TaiKhoanId uniqueidentifier NULL,
    SoTien decimal(18,0) NOT NULL,                     -- phần giữ lại lúc giải ngân / huỷ (theo ảnh chụp chốt)
    TrangThai tinyint NOT NULL,                        -- 1 đã giải ngân · 2 không trả (nghỉ việc / quyết định)
    DuDieuKien bit NOT NULL, LyDo nvarchar(500) NULL,
    Nguoi varchar(256) NOT NULL, Ngay datetime NOT NULL DEFAULT GETDATE(),
    IsDeleted bit NOT NULL DEFAULT 0, NguoiHoanTac varchar(256) NULL, NgayHoanTac datetime NULL, LyDoHoanTac nvarchar(500) NULL);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_THUONG_GIULAI_Dong')
    CREATE UNIQUE INDEX UX_THUONG_GIULAI_Dong ON dbo.THUONG_GIULAI (DongId) WHERE IsDeleted = 0;
GO
-- thu đủ công nợ: thực thu ≥ max(doanh thu nghiệm thu, giá trị HĐ) − 1.000đ (và có doanh thu)
CREATE OR ALTER FUNCTION dbo.fn_THUONG_ThuDu (@DuAnId uniqueidentifier, @Ngay date)
RETURNS bit
AS
BEGIN
    DECLARE @thu decimal(18,0) = dbo.fn_DUAN_ThucThu(@DuAnId), @nt decimal(18,0) = dbo.fn_THUONG_DoanhThuNT(@DuAnId, NULL, @Ngay),
            @hd decimal(18,0) = (SELECT CAST(ISNULL(GiaTriHD, 0) AS decimal(18,0)) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);
    DECLARE @can decimal(18,0) = CASE WHEN ISNULL(@hd, 0) > @nt THEN @hd ELSE @nt END;
    RETURN CASE WHEN @can > 0 AND @thu >= @can - 1000 THEN 1 ELSE 0 END;
END
GO
-- tình trạng giữ lại theo từng dòng người của phiếu chi thưởng đã chốt
CREATE OR ALTER FUNCTION dbo.fn_THUONG_GiuLai_TinhTrang (@ChiThuongId uniqueidentifier)
RETURNS @kq TABLE (DongId uniqueidentifier, TaiKhoanId uniqueidentifier, HoTen nvarchar(255), ThanhTien decimal(18,0), GiuLai decimal(18,0),
                   NghiViec bit, DuDieuKien bit, LyDoDieuKien nvarchar(300), Han date, TrangThai tinyint, NgayGN datetime, NguoiGN varchar(256), LyDoGN nvarchar(500))
AS
BEGIN
    DECLARE @da uniqueidentifier, @chot date;
    -- ngày chốt: cột NgayChot (lập mới thẳng «đã chốt» không ghi cột này) → ảnh chụp chốt gần nhất
    SELECT @da = DuAnId, @chot = CAST(COALESCE(NgayChot, (SELECT TOP (1) x.NgayChot FROM dbo.THUONG_CHOT x WHERE x.NguonId = @ChiThuongId AND x.Loai = 'CHITHUONG_DUAN' AND x.TrangThai = 1 ORDER BY x.LanChot DESC)) AS date)
    FROM dbo.DUAN_CHITHUONG WHERE Id = @ChiThuongId AND IsDeleted = 0 AND TrangThai >= 1;
    IF @da IS NULL OR @chot IS NULL RETURN;
    DECLARE @pct decimal(19,4) = ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_PCT', @chot, @da), 0);
    IF @pct <= 0 RETURN;
    DECLARE @hn date = CAST(GETDATE() AS date);
    DECLARE @han date = DATEADD(day, CAST(ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_NGAY', @chot, @da), 90) AS int), @chot);
    DECLARE @dk varchar(20) = UPPER(ISNULL(dbo.fn_THUONG_Chuoi('QUY.GIULAI_DIEUKIEN', @chot, @da), 'NGAY')),
            @nv varchar(20) = UPPER(ISNULL(dbo.fn_THUONG_Chuoi('QUY.GIULAI_NGHIVIEC', @chot, @da), 'GIU'));
    DECLARE @duNgay bit = CASE WHEN @hn >= @han THEN 1 ELSE 0 END, @thuDu bit = dbo.fn_THUONG_ThuDu(@da, @hn);
    DECLARE @kqJ nvarchar(max) = (SELECT TOP (1) KetQuaJson FROM dbo.THUONG_CHOT WHERE NguonId = @ChiThuongId AND Loai = 'CHITHUONG_DUAN' AND TrangThai = 1 ORDER BY LanChot DESC);
    INSERT @kq (DongId, TaiKhoanId, HoTen, ThanhTien, GiuLai, NghiViec)
    SELECT n.Id, n.TaiKhoanId, n.HoTen, j.ThanhTien, ISNULL(j.GiuLai, j.ThanhTien - CAST(ROUND(j.ThanhTien * (100 - @pct) / 100.0, 0) AS decimal(18,0))),
           CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = n.TaiKhoanId AND ISNULL(t.IsActived, 1) = 0) THEN 1 ELSE 0 END
    FROM dbo.DUAN_CHITHUONG_NGUOI n
    JOIN OPENJSON(ISNULL(@kqJ, N'{}'), '$.R') WITH (DongId uniqueidentifier, ThanhTien decimal(18,0), GiuLai decimal(18,0)) j ON j.DongId = n.Id
    WHERE n.ChiThuongId = @ChiThuongId AND n.IsDeleted = 0 AND ISNULL(j.ThanhTien, 0) > 0;
    UPDATE @kq SET Han = @han,
        DuDieuKien = CASE WHEN NghiViec = 1 AND @nv = 'HUY' THEN 0 WHEN NghiViec = 1 AND @nv = 'TRANGAY' THEN 1
                          WHEN @dk = 'THUDU' THEN @thuDu WHEN @dk = 'THUDU_HOAC_NGAY' THEN CASE WHEN @thuDu = 1 OR @duNgay = 1 THEN 1 ELSE 0 END ELSE @duNgay END,
        LyDoDieuKien = CASE WHEN NghiViec = 1 AND @nv = 'HUY' THEN N'Đã nghỉ việc — chính sách: không trả phần giữ lại'
                            WHEN NghiViec = 1 AND @nv = 'TRANGAY' THEN N'Đã nghỉ việc — chính sách: trả ngay'
                            WHEN @dk = 'THUDU' THEN CASE WHEN @thuDu = 1 THEN N'Dự án đã thu đủ công nợ' ELSE N'Chờ dự án thu đủ công nợ' END
                            WHEN @dk = 'THUDU_HOAC_NGAY' THEN CASE WHEN @thuDu = 1 THEN N'Dự án đã thu đủ công nợ' WHEN @duNgay = 1 THEN N'Đã đến hạn ' + CONVERT(nvarchar(10), @han, 103)
                                                                   ELSE N'Chờ thu đủ công nợ hoặc đến ' + CONVERT(nvarchar(10), @han, 103) END
                            ELSE CASE WHEN @duNgay = 1 THEN N'Đã đến hạn ' + CONVERT(nvarchar(10), @han, 103) ELSE N'Chờ đến ' + CONVERT(nvarchar(10), @han, 103) END END;
    UPDATE k SET TrangThai = g.TrangThai, NgayGN = g.Ngay, NguoiGN = g.Nguoi, LyDoGN = g.LyDo
    FROM @kq k JOIN dbo.THUONG_GIULAI g ON g.DongId = k.DongId AND g.IsDeleted = 0;
    RETURN;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_GiuLai
    @iLenh varchar(10), @iDuAnId uniqueidentifier, @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    -- DOC · GIAINGAN {DongIds:[…], LyDo} · KHONGTRA {DongIds, LyDo} · HOANTAC {DongIds, LyDo}
    -- Ghi: ceo, hoặc kế toán / Duyệt KPI (fn_THUONG_Quyen DUAN = 2). Chưa đủ điều kiện / hoàn tác: chỉ ceo + lý do.
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(@iJson, N'{}');
    IF ISJSON(@iJson) = 0 THROW 52940, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @q tinyint = dbo.fn_THUONG_Quyen(@iUserName, 'DUAN', @iDuAnId), @ceo bit = ISNULL(dbo.fn_HT_LaCeoDonVi(@iUserName), 0);
    IF @q = 0 THROW 52941, N'Bạn không có quyền xem chi thưởng dự án này.', 1;
    DECLARE @ct uniqueidentifier = (SELECT TOP 1 Id FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC);
    SELECT * INTO #t FROM dbo.fn_THUONG_GiuLai_TinhTrang(@ct);
    IF @iLenh <> 'DOC'
    BEGIN
        IF @q < 2 THROW 52942, N'Chỉ ceo hoặc kế toán được giải ngân phần thưởng giữ lại.', 1;
        DECLARE @ly nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        SELECT TRY_CAST(value AS uniqueidentifier) DongId INTO #ds FROM OPENJSON(@iJson, '$.DongIds');
        DELETE FROM #ds WHERE DongId IS NULL OR DongId NOT IN (SELECT DongId FROM #t);
        IF NOT EXISTS (SELECT 1 FROM #ds) THROW 52943, N'Không có dòng giữ lại nào hợp lệ (phiếu chưa chốt hoặc không giữ lại).', 1;
        IF @iLenh IN ('GIAINGAN', 'KHONGTRA')
        BEGIN
            IF EXISTS (SELECT 1 FROM #t t JOIN #ds d ON d.DongId = t.DongId WHERE t.TrangThai IS NOT NULL) THROW 52944, N'Có dòng đã xử lý phần giữ lại — hoàn tác trước.', 1;
            IF @iLenh = 'GIAINGAN' AND EXISTS (SELECT 1 FROM #t t JOIN #ds d ON d.DongId = t.DongId WHERE t.DuDieuKien = 0) AND (@ceo = 0 OR @ly IS NULL)
                THROW 52945, N'Có người chưa đủ điều kiện giải ngân — chỉ ceo giải ngân trước điều kiện, cần lý do.', 1;
            IF @iLenh = 'KHONGTRA' AND @ly IS NULL THROW 52946, N'Cần lý do không trả phần giữ lại.', 1;
            INSERT dbo.THUONG_GIULAI (ChiThuongId, DongId, DuAnId, TaiKhoanId, SoTien, TrangThai, DuDieuKien, LyDo, Nguoi)
            SELECT @ct, t.DongId, @iDuAnId, t.TaiKhoanId, t.GiuLai, CASE WHEN @iLenh = 'GIAINGAN' THEN 1 ELSE 2 END, t.DuDieuKien, @ly, @iUserName
            FROM #t t JOIN #ds d ON d.DongId = t.DongId;
        END
        ELSE IF @iLenh = 'HOANTAC'
        BEGIN
            IF @ceo = 0 OR @ly IS NULL THROW 52947, N'Chỉ ceo hoàn tác giải ngân, cần lý do.', 1;
            UPDATE g SET IsDeleted = 1, NguoiHoanTac = @iUserName, NgayHoanTac = GETDATE(), LyDoHoanTac = @ly
            FROM dbo.THUONG_GIULAI g JOIN #ds d ON d.DongId = g.DongId WHERE g.IsDeleted = 0;
        END
        ELSE THROW 52940, N'Lệnh không hợp lệ.', 1;
        DELETE FROM #t; INSERT #t SELECT * FROM dbo.fn_THUONG_GiuLai_TinhTrang(@ct);
    END
    SELECT CAST(@q AS int) Quyen, @ceo LaCeo, @ct ChiThuongId,
           (SELECT * FROM #t ORDER BY GiuLai DESC FOR JSON PATH, INCLUDE_NULL_VALUES) Dong,
           (SELECT g.DongId, g.SoTien, g.TrangThai, g.LyDo, g.Nguoi, g.Ngay, g.IsDeleted, g.NguoiHoanTac, g.NgayHoanTac, g.LyDoHoanTac
              FROM dbo.THUONG_GIULAI g WHERE g.ChiThuongId = @ct ORDER BY g.Ngay DESC FOR JSON PATH) LichSu;
END
GO
/* nhắc giữ lại: theo điều kiện (đợt 10) — chỉ khi còn dòng đủ điều kiện mà chưa xử lý */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_GiuLai_GuiNhac
AS
BEGIN
    SET NOCOUNT ON;
    IF OBJECT_ID('dbo.sp_HT_Nhac_Gui') IS NULL RETURN;
    CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(3000), Url nvarchar(1000), MucDo varchar(20), Khoa nvarchar(200));
    SELECT ch.Id, ch.DuAnId, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId INTO #c
    FROM dbo.DUAN_CHITHUONG ch JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ch.DuAnId
    WHERE ch.IsDeleted = 0 AND ch.TrangThai >= 1 AND ISNULL(ch.NgaySua, ch.NgayTao) > DATEADD(year, -3, GETDATE())
      AND EXISTS (SELECT 1 FROM dbo.THUONG_CHOT x WHERE x.NguonId = ch.Id AND x.Loai = 'CHITHUONG_DUAN' AND x.TrangThai = 1);   -- hàm tình trạng tự lọc % giữ lại = 0
    SELECT c.Id, c.DuAnId, c.MaDuAn, c.TenDuAn, c.NguoiChuTriId, COUNT(*) SoNguoi, SUM(t.GiuLai) Tien INTO #h
    FROM #c c CROSS APPLY dbo.fn_THUONG_GiuLai_TinhTrang(c.Id) t
    WHERE t.TrangThai IS NULL AND t.DuDieuKien = 1 GROUP BY c.Id, c.DuAnId, c.MaDuAn, c.TenDuAn, c.NguoiChuTriId;
    INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
    SELECT u.Id, N'Đủ điều kiện trả phần thưởng giữ lại: ' + ISNULL(h.MaDuAn, N''),
           ISNULL(h.TenDuAn, N'') + N' — ' + CAST(h.SoNguoi AS nvarchar(10)) + N' người, ' + FORMAT(h.Tien, '#,0', 'vi-VN') + N' đ giữ lại đã đủ điều kiện giải ngân.',
           N'/DashBoardTaiChinh?duan=' + CAST(h.DuAnId AS varchar(36)) + N'#tai-chinh-du-an', 'warn', 'THUONGGL|' + CAST(h.Id AS varchar(36))
    FROM #h h CROSS APPLY (SELECT h.NguoiChuTriId Id WHERE h.NguoiChuTriId IS NOT NULL
                           UNION SELECT t.Id FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeoDonVi(t.UserName) = 1) u;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'thuong-giulai';
END
GO
/* ---------- 7. Đợt 11: chi thưởng dự án đã nhận trong năm theo người (đã chuyển khoản theo số chốt; chưa chuyển = phần tạm ứng ghi ở dòng) ---------- */
CREATE OR ALTER FUNCTION dbo.fn_THUONG_DuAnDaNhan (@Nam int)
RETURNS TABLE AS RETURN
SELECT n.TaiKhoanId, SUM(CASE WHEN n.TrangThaiCK = 1 THEN ISNULL(dbo.fn_THUONG_ChotTienDong(ch.Id, n.Id), ISNULL(n.SoTien, 0)) ELSE ISNULL(n.DaTamUng, 0) END) SoTien,
       COUNT(DISTINCT ch.DuAnId) SoDuAn
FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN dbo.DUAN_CHITHUONG ch ON ch.Id = n.ChiThuongId AND ch.IsDeleted = 0
WHERE n.IsDeleted = 0 AND n.TaiKhoanId IS NOT NULL
  AND YEAR(COALESCE(CASE WHEN n.TrangThaiCK = 1 THEN n.NgayCK END, ch.NgayChot, ch.NgayTao)) = @Nam
GROUP BY n.TaiKhoanId
HAVING SUM(CASE WHEN n.TrangThaiCK = 1 THEN ISNULL(dbo.fn_THUONG_ChotTienDong(ch.Id, n.Id), ISNULL(n.SoTien, 0)) ELSE ISNULL(n.DaTamUng, 0) END) > 0;
GO
/* ---------- 8. Đợt 12: quyền giả lập theo cấp + thẩm quyền quản lý ---------- */
-- lãnh đạo phòng: hồ sơ thuộc phòng (PhongBanId hoặc DonViId) và chức vụ lãnh đạo (fn_HR_LaLanhDao)
CREATE OR ALTER FUNCTION dbo.fn_THUONG_LaLanhDaoPhong (@u varchar(256), @PhongBanId uniqueidentifier)
RETURNS bit
AS
BEGIN
    IF @PhongBanId IS NULL RETURN 0;
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                             WHERE t.UserName = @u AND ISNULL(t.IsActived, 1) = 1 AND (n.PhongBanId = @PhongBanId OR n.DonViId = @PhongBanId)
                               AND dbo.fn_HR_LaLanhDao(n.ChucVuId) = 1) THEN 1 ELSE 0 END;
END
GO
-- 0 không · 1 được giả lập. HETHONG/LOAIDUAN: ceo hoặc Duyệt KPI · PHONGBAN: + lãnh đạo phòng · DUAN: + kế toán, chủ trì, lãnh đạo phòng của dự án
CREATE OR ALTER FUNCTION dbo.fn_THUONG_QuyenGiaLap (@u varchar(256), @PhamVi varchar(10), @PhamViId uniqueidentifier)
RETURNS bit
AS
BEGIN
    IF dbo.fn_THUONG_Quyen(@u, 'HETHONG', NULL) = 2 RETURN 1;
    IF @PhamVi = 'PHONGBAN' RETURN dbo.fn_THUONG_LaLanhDaoPhong(@u, @PhamViId);
    IF @PhamVi = 'DUAN'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@u, 'DUAN', @PhamViId) >= 1 RETURN 1;
        RETURN dbo.fn_THUONG_LaLanhDaoPhong(@u, (SELECT DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @PhamViId));
    END
    RETURN 0;
END
GO
/* Giả lập chi thưởng dự án — CHỈ ĐỌC.
   QUYEN: các cấp người dùng giả lập được + danh sách chọn (loại dự án, phòng ban, dự án trong phạm vi)
   CHAY {PhamVi, PhamViId, Ngay, De:{"Khoá": giá trị}}:
     · DUAN → chạy sp_DUAN_ChiThuong_ChiTiet 2 lần (hiện tại / giả lập), trả từng người
     · PHONGBAN / LOAIDUAN / HETHONG → quỹ từng dự án có chi thưởng hoặc giờ công trong năm (cơ sở × tỷ lệ, giữ lại) */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_GiaLapDuAn
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    SET @iJson = ISNULL(@iJson, N'{}');
    IF ISJSON(@iJson) = 0 THROW 52940, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @PhamVi varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.PhamVi'), ''), 'DUAN')),
            @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhamViId') AS uniqueidentifier),
            @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS date), CAST(GETDATE() AS date)),
            @De nvarchar(max) = JSON_QUERY(@iJson, '$.De');
    DECLARE @sep bit = CASE WHEN dbo.fn_THUONG_Quyen(@iUserName, 'HETHONG', NULL) = 2 THEN 1 ELSE 0 END;
    DECLARE @DeS nvarchar(4000) = CASE WHEN LEN(@De) <= 3500 THEN CAST(@De AS nvarchar(4000)) END;   -- SESSION_CONTEXT không nhận nvarchar(max)
    IF @iLenh = 'QUYEN'
    BEGIN
        SELECT @sep CapTren,
               (SELECT CAST(p.Id AS varchar(36)) Id, p.TenGoi Ten FROM dbo.DM_PHONGBAN p
                 WHERE ISNULL(p.IsDeleted, 0) = 0 AND ISNULL(p.IsActived, 1) = 1 AND (@sep = 1 OR dbo.fn_THUONG_LaLanhDaoPhong(@iUserName, p.Id) = 1)
                 ORDER BY p.TenGoi FOR JSON PATH) PhongBan,
               CASE WHEN @sep = 1 THEN (SELECT CAST(l.Id AS varchar(36)) Id, l.TenGoi Ten FROM dbo.DM_LOAIDUAN l WHERE ISNULL(l.IsDeleted, 0) = 0 ORDER BY l.TenGoi FOR JSON PATH) END LoaiDuAn;
        RETURN;
    END
    IF @iLenh <> 'CHAY' THROW 52940, N'Lệnh không hợp lệ.', 1;
    IF @PhamVi NOT IN ('HETHONG', 'LOAIDUAN', 'PHONGBAN', 'DUAN') THROW 52940, N'Cấp giả lập không hợp lệ.', 1;
    IF ISNULL(dbo.fn_THUONG_QuyenGiaLap(@iUserName, @PhamVi, @Id), 0) = 0 THROW 52948, N'Bạn không có thẩm quyền giả lập ở cấp này.', 1;
    IF @De IS NOT NULL AND LEN(@De) > 3500 THROW 52949, N'Quá nhiều tham số giả lập.', 1;
    -- khoá đè phải là khoá thật, không phải biến đầu vào
    IF EXISTS (SELECT 1 FROM OPENJSON(ISNULL(@De, N'{}')) j WHERE NOT EXISTS (SELECT 1 FROM dbo.THUONG_KHOA k WHERE k.Khoa = j.[key] COLLATE DATABASE_DEFAULT AND k.Nhom <> 'DAUVAO'))
        THROW 52949, N'Có tham số giả lập không tồn tại.', 1;

    IF @PhamVi = 'DUAN'
    BEGIN
        DECLARE @kq0 nvarchar(max), @kq1 nvarchar(max), @dv nvarchar(max), @tu date = '2025-01-01';
        BEGIN TRY
            EXEC sys.sp_set_session_context N'THUONG_DE', NULL;
            EXEC dbo.sp_DUAN_ChiThuong_ChiTiet @iDuAnId = @Id, @iTuNgay = @tu, @iDenNgay = @Ngay, @iChiJson = 1, @oKetQuaJson = @kq0 OUTPUT, @oDauVaoJson = @dv OUTPUT;
            EXEC sys.sp_set_session_context N'THUONG_DE', @DeS;
            EXEC dbo.sp_DUAN_ChiThuong_ChiTiet @iDuAnId = @Id, @iTuNgay = @tu, @iDenNgay = @Ngay, @iChiJson = 1, @oKetQuaJson = @kq1 OUTPUT, @oDauVaoJson = @dv OUTPUT;
            EXEC sys.sp_set_session_context N'THUONG_DE', NULL;
        END TRY
        BEGIN CATCH
            EXEC sys.sp_set_session_context N'THUONG_DE', NULL;
            THROW;
        END CATCH
        SELECT 'DUAN' PhamVi, @kq0 HienTai, @kq1 GiaLap,
               (SELECT TOP 1 CAST(Id AS varchar(36)) FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @Id AND IsDeleted = 0 AND TrangThai >= 1) DaChot;
        RETURN;
    END
    -- cấp trên: dự án trong phạm vi có phiếu chi thưởng hoặc giờ công trong năm
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.LoaiDuAnId, da.DonViId INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE ISNULL(da.IsDeleted, 0) = 0
      AND (@PhamVi = 'HETHONG' OR (@PhamVi = 'LOAIDUAN' AND da.LoaiDuAnId = @Id) OR (@PhamVi = 'PHONGBAN' AND da.DonViId = @Id))
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = da.Id AND c.IsDeleted = 0)
           OR da.Id IN (SELECT g.DuAnId FROM dbo.fn_DUAN_GioCong_ThongKe(DATEFROMPARTS(YEAR(@Ngay), 1, 1), @Ngay) g WHERE g.DuAnId IS NOT NULL));
    CREATE TABLE #kq (DuAnId uniqueidentifier, Lan tinyint, CoSoLoai varchar(20), CoSo decimal(18,0), TyLe decimal(19,4), QuyNhapTay bit, Quy decimal(18,0), GiuLaiPct decimal(19,4), GiuLai decimal(18,0), DaChot bit);
    DECLARE @lan tinyint = 0;
    BEGIN TRY
        WHILE @lan <= 1
        BEGIN
            EXEC sys.sp_set_session_context N'THUONG_DE', NULL;
            IF @lan = 1 EXEC sys.sp_set_session_context N'THUONG_DE', @DeS;
            INSERT #kq
            SELECT d.Id, @lan, x.Loai, x.CoSo, x.TyLe, CASE WHEN ch.QuyA IS NOT NULL AND @lan = 0 THEN 1 ELSE 0 END, 0, x.GL, 0,
                   CASE WHEN ISNULL(ch.TrangThai, 0) >= 1 THEN 1 ELSE 0 END
            FROM #da d
            OUTER APPLY (SELECT TOP 1 c.QuyA, c.TyLeA, c.TrangThai FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = d.Id AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
            CROSS APPLY (SELECT dbo.fn_THUONG_CoSoLoai(d.Id, @Ngay) Loai, dbo.fn_THUONG_CoSoQuy(d.Id, @Ngay) CoSo,
                                CASE WHEN @lan = 1 AND dbo.fn_THUONG_De('QUY.TRICH_DUAN_PCT') IS NOT NULL THEN dbo.fn_THUONG_TyLeTrichRieng(d.Id, @Ngay)
                                     ELSE COALESCE(ch.TyLeA, dbo.fn_THUONG_TyLeTrichRieng(d.Id, @Ngay), dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @Ngay, NULL)) END TyLe,
                                ISNULL(dbo.fn_THUONG_So('QUY.GIULAI_PCT', @Ngay, d.Id), 0) GL) x;
            -- quỹ nhập tay: hiện tại giữ; giả lập chỉ thay khi đè tỷ lệ trích hoặc cơ sở
            UPDATE k SET Quy = CASE WHEN ch.QuyA IS NOT NULL AND (k.Lan = 0 OR (dbo.fn_THUONG_De('QUY.TRICH_DUAN_PCT') IS NULL AND dbo.fn_THUONG_De('QUY.CO_SO_DUAN') IS NULL))
                                    THEN ch.QuyA ELSE CAST(ROUND(k.CoSo * k.TyLe / 100.0, 0) AS decimal(18,0)) END
            FROM #kq k OUTER APPLY (SELECT TOP 1 c.QuyA FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = k.DuAnId AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
            WHERE k.Lan = @lan;
            UPDATE #kq SET GiuLai = Quy - CAST(ROUND(Quy * (100 - GiuLaiPct) / 100.0, 0) AS decimal(18,0)) WHERE Lan = @lan;
            SET @lan += 1;
        END
        EXEC sys.sp_set_session_context N'THUONG_DE', NULL;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context N'THUONG_DE', NULL;
        THROW;
    END CATCH
    SELECT @PhamVi PhamVi,
           (SELECT CAST(d.Id AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn, a.CoSoLoai CoSoLoai0, a.CoSo CoSo0, a.TyLe TyLe0, a.Quy Quy0, a.GiuLai GiuLai0, a.QuyNhapTay,
                   b.CoSoLoai CoSoLoai1, b.CoSo CoSo1, b.TyLe TyLe1, b.Quy Quy1, b.GiuLai GiuLai1, a.DaChot
            FROM #da d JOIN #kq a ON a.DuAnId = d.Id AND a.Lan = 0 JOIN #kq b ON b.DuAnId = d.Id AND b.Lan = 1
            ORDER BY ABS(b.Quy - a.Quy) DESC, a.Quy DESC FOR JSON PATH) DuAn;
END
GO

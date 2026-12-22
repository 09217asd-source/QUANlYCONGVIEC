/* =====================================================================================================================
   13/12/2026 — ĐỐI TƯỢNG CHI PHÍ — Đợt E: MẪU NGÀNH + KHỞI TẠO (chủ dự án «làm tiếp» sau Đợt D)
   1) Mẫu ngành: DM_DUAN_TRUNGTAM_MAU — bộ trung tâm chi phí + tiêu thức phân bổ gợi ý theo ngành (Phần mềm – CNTT, Số hoá – chỉnh lý,
      Tư vấn – xây dựng, Dịch vụ – tư vấn). «Áp mẫu» CHỈ THÊM trung tâm còn thiếu (theo mã); trung tâm đã có giữ nguyên tên, tiêu thức,
      bật / tắt — không đè thiết lập công ty đã chỉnh. Mỗi lần áp ghi DUAN_DTD_LS (Lenh dtk-mau-ap, danh sách mã đã thêm).
   2) Khởi tạo: danh sách các bước thiết lập quản trị chi phí, tình trạng đọc từ dữ liệu thật (chỉ đọc):
      trung tâm · bộ định mức theo loại dự án · cơ cấu xúc tiến / vận hành · tỷ trọng nhân công (R_NC) · đơn giá giờ cấp bậc ·
      dự án nội bộ / giỏ chung · dự án đang làm thiếu loại · đang làm thiếu giá trị HĐ · việc chung tháng trước đã gán ·
      phân loại chi phí thực tế · chốt tháng trước · danh mục lý do vượt giờ. Mỗi bước có liên kết tới khối xử lý.
   sp_DUAN_DoiTuongCP_E (@iLenh, @iJson, @iNguoi → JSON) qua /ChamCongNhanVien/ChamNhanhApi/dtk-*:
     dtk-ds → { Quyen, Buoc[], Mau[] } · dtk-mau-ap {Nganh} → { Them[], BoQua[] }
   Quyền: Xem = ceo / Xem «Kế toán · Định mức chi phí dự án» / Xem «Dự án · Đối tượng chi phí»; áp mẫu = ceo / Sửa «Kế toán · Định mức chi phí dự án».
   Chạy: DEV 13/12/2026 (md5 sp_DUAN_DoiTuongCP_E 9006F8B1; thử lỗi / quyền / áp mẫu không đè trung tâm có sẵn; đã dọn) · PROD ✓ 13/12/2026 khuya (chủ dự án «Chạy PROD»; md5 khớp DEV; DM_DUAN_TRUNGTAM_MAU 31 dòng, DM_DUAN_TRUNGTAM giữ 7; dtk-ds 0,35 s). Trước đó thử chỉ đọc trên PROD 0,34 s (12 bước, 4 xong / 3 thiếu).
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_DoiTuongCP_E; DROP TABLE dbo.DM_DUAN_TRUNGTAM_MAU;
             trung tâm đã thêm do áp mẫu: xem DUAN_DTD_LS (Lenh = 'dtk-mau-ap', DuLieuMoi = mã đã thêm) rồi tắt (IsActived = 0) ở màn Định mức chi phí.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DM_DUAN_TRUNGTAM_MAU') IS NULL
CREATE TABLE dbo.DM_DUAN_TRUNGTAM_MAU (
    Nganh      VARCHAR(20)   NOT NULL,
    TenNganh   NVARCHAR(100) NOT NULL,
    Ma         VARCHAR(20)   NOT NULL,
    TenGoi     NVARCHAR(200) NOT NULL,
    MoTa       NVARCHAR(500) NULL,
    TieuThuc   VARCHAR(20)   NOT NULL,
    ChiQuanTri BIT           NOT NULL CONSTRAINT DF_DM_DUAN_TTMAU_QT DEFAULT 0,
    ThuTu      INT           NOT NULL CONSTRAINT DF_DM_DUAN_TTMAU_TT DEFAULT 0,
    CONSTRAINT PK_DM_DUAN_TRUNGTAM_MAU PRIMARY KEY (Nganh, Ma));
GO
MERGE dbo.DM_DUAN_TRUNGTAM_MAU t
USING (VALUES
 ('CNTT', N'Phần mềm – CNTT', 'XUCTIEN',  N'Kinh doanh – xúc tiến', N'Tìm khách, demo, hồ sơ năng lực, dự thầu chưa ký', 'DOANHTHU', 0, 10),
 ('CNTT', N'Phần mềm – CNTT', 'SANPHAM',  N'Phát triển sản phẩm', N'Xây dựng sản phẩm dùng lại cho nhiều hợp đồng (chọn sản phẩm để phân bổ đúng hợp đồng)', 'GIO', 0, 20),
 ('CNTT', N'Phần mềm – CNTT', 'HATANG',   N'Hạ tầng – máy chủ – bản quyền', N'Máy chủ, tên miền, bản quyền phần mềm dùng chung', 'GIO', 0, 30),
 ('CNTT', N'Phần mềm – CNTT', 'QLSX',     N'Quản lý sản xuất', N'Điều phối, kiểm thử chung, quản lý chất lượng', 'GIO', 0, 40),
 ('CNTT', N'Phần mềm – CNTT', 'QLDN',     N'Quản lý doanh nghiệp', N'Ban giám đốc, kế toán, hành chính – nhân sự', 'DOANHTHU', 1, 50),
 ('CNTT', N'Phần mềm – CNTT', 'DAOTAO',   N'Đào tạo', N'Đào tạo nội bộ, học công nghệ mới', 'NGUOI', 0, 60),
 ('CNTT', N'Phần mềm – CNTT', 'NGHI',     N'Nghỉ phép – lễ – sự kiện', NULL, 'NGUOI', 0, 70),
 ('CNTT', N'Phần mềm – CNTT', 'CHOVIEC',  N'Chờ việc', N'Để riêng — không phân bổ, theo dõi năng lực thừa', 'KHONG', 0, 80),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'XUCTIEN', N'Kinh doanh – xúc tiến', N'Khảo sát kho, lập phương án, dự thầu chưa ký', 'GIATRIHD', 0, 10),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'QLSX',    N'Điều phối hiện trường', N'Tổ trưởng, quản lý chấm công, điều phối nhân lực nhiều dự án', 'NGUOI', 0, 20),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'THIETBI', N'Máy scan – thiết bị dùng chung', N'Máy scan, máy tính, vận chuyển thiết bị giữa các dự án', 'GIO', 0, 30),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'SANPHAM', N'Phát triển sản phẩm', N'Phần mềm số hoá / quy trình dùng lại', 'GIO', 0, 40),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'QLDN',    N'Quản lý doanh nghiệp', NULL, 'DOANHTHU', 1, 50),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'DAOTAO',  N'Đào tạo', N'Đào tạo người lao động thời vụ mới', 'NGUOI', 0, 60),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'NGHI',    N'Nghỉ phép – lễ – sự kiện', NULL, 'NGUOI', 0, 70),
 ('SOHOA', N'Số hoá – chỉnh lý tài liệu', 'CHOVIEC', N'Chờ việc', N'Để riêng — không phân bổ', 'KHONG', 0, 80),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'XUCTIEN', N'Kinh doanh – xúc tiến', NULL, 'GIATRIHD', 0, 10),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'DUTHAU',  N'Đấu thầu – hồ sơ dự thầu', N'Lập hồ sơ dự thầu, bảo lãnh dự thầu', 'GIATRIHD', 0, 20),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'THIETBI', N'Máy móc – thiết bị dùng chung', NULL, 'GIO', 0, 30),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'ATLD',    N'An toàn lao động', N'Huấn luyện, bảo hộ, kiểm định', 'NGUOI', 0, 40),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'QLSX',    N'Quản lý sản xuất', N'Chỉ huy trưởng, kỹ thuật chung', 'GIO', 0, 50),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'QLDN',    N'Quản lý doanh nghiệp', NULL, 'DOANHTHU', 1, 60),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'NGHI',    N'Nghỉ phép – lễ – sự kiện', NULL, 'NGUOI', 0, 70),
 ('XAYDUNG', N'Tư vấn – xây dựng', 'CHOVIEC', N'Chờ việc', NULL, 'KHONG', 0, 80),
 ('DICHVU', N'Dịch vụ – tư vấn', 'XUCTIEN', N'Kinh doanh – xúc tiến', NULL, 'DOANHTHU', 0, 10),
 ('DICHVU', N'Dịch vụ – tư vấn', 'CSKH',    N'Chăm sóc khách hàng', N'Hỗ trợ sau bán, bảo hành chung', 'DOANHTHU', 0, 20),
 ('DICHVU', N'Dịch vụ – tư vấn', 'QLSX',    N'Quản lý chuyên môn', NULL, 'GIO', 0, 30),
 ('DICHVU', N'Dịch vụ – tư vấn', 'QLDN',    N'Quản lý doanh nghiệp', NULL, 'DOANHTHU', 1, 40),
 ('DICHVU', N'Dịch vụ – tư vấn', 'DAOTAO',  N'Đào tạo', NULL, 'NGUOI', 0, 50),
 ('DICHVU', N'Dịch vụ – tư vấn', 'NGHI',    N'Nghỉ phép – lễ – sự kiện', NULL, 'NGUOI', 0, 60),
 ('DICHVU', N'Dịch vụ – tư vấn', 'CHOVIEC', N'Chờ việc', NULL, 'KHONG', 0, 70)
) s (Nganh, TenNganh, Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu)
ON t.Nganh = s.Nganh AND t.Ma = s.Ma
WHEN MATCHED THEN UPDATE SET TenNganh = s.TenNganh, TenGoi = s.TenGoi, MoTa = s.MoTa, TieuThuc = s.TieuThuc, ChiQuanTri = s.ChiQuanTri, ThuTu = s.ThuTu
WHEN NOT MATCHED THEN INSERT (Nganh, TenNganh, Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu) VALUES (s.Nganh, s.TenNganh, s.Ma, s.TenGoi, s.MoTa, s.TieuThuc, s.ChiQuanTri, s.ThuTu);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DoiTuongCP_E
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
    IF @xem = 0 THROW 52850, N'Cần quyền Xem «Kế toán · Định mức chi phí dự án» hoặc «Dự án · Đối tượng chi phí».', 1;

    IF @iLenh = 'dtk-mau-ap'
    BEGIN
        IF @sua = 0 THROW 52851, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        DECLARE @ng VARCHAR(20) = UPPER(ISNULL(JSON_VALUE(@iJson, '$.Nganh'), ''));
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM_MAU WHERE Nganh = @ng) THROW 52852, N'Không có mẫu ngành này.', 1;
        DECLARE @them TABLE (Ma VARCHAR(20));
        BEGIN TRAN;
        INSERT dbo.DM_DUAN_TRUNGTAM (Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu, IsActived, NguoiSua)
        OUTPUT inserted.Ma INTO @them
        SELECT m.Ma, m.TenGoi, m.MoTa, m.TieuThuc, m.ChiQuanTri, m.ThuTu, 1, @u
        FROM dbo.DM_DUAN_TRUNGTAM_MAU m WITH (HOLDLOCK)
        WHERE m.Nganh = @ng AND NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM t WITH (UPDLOCK, HOLDLOCK) WHERE t.Ma = m.Ma);
        INSERT dbo.DUAN_DTD_LS (Lenh, Khoa, DuLieuMoi, Nguoi)
        VALUES (@iLenh, @ng, (SELECT STRING_AGG(Ma, ',') FROM @them), @u);
        COMMIT;
        SELECT @kq = (SELECT Them = (SELECT t.Ma, m.TenGoi FROM @them t JOIN dbo.DM_DUAN_TRUNGTAM_MAU m ON m.Nganh = @ng AND m.Ma = t.Ma FOR JSON PATH),
                             BoQua = (SELECT m.Ma, m.TenGoi FROM dbo.DM_DUAN_TRUNGTAM_MAU m WHERE m.Nganh = @ng AND m.Ma NOT IN (SELECT Ma FROM @them) FOR JSON PATH)
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh <> 'dtk-ds' THROW 52811, N'Lệnh không hợp lệ.', 1;

    /* ---------- khởi tạo: tình trạng từng bước (chỉ đọc) ---------- */
    DECLARE @hn DATE = CAST(GETDATE() AS DATE);
    DECLARE @tdTu DATE = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@hn), MONTH(@hn), 1)), @tdDen DATE = DATEFROMPARTS(YEAR(@hn), MONTH(@hn), 1);
    DECLARE @n90 DATE = DATEADD(DAY, -90, @hn);
    DECLARE @buoc TABLE (ThuTu INT, Ma VARCHAR(20), Ten NVARCHAR(200), TrangThai VARCHAR(10), SoLieu NVARCHAR(300), HuongDan NVARCHAR(500), Link NVARCHAR(200));

    /* dự án đang làm = có giờ khai 90 ngày qua, không nội bộ, không tiềm năng */
    CREATE TABLE #dl (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT #dl SELECT DISTINCT cv.DuAnId
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= @n90 AND cv.DuAnId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = cv.DuAnId AND q.LaNoiBo = 1)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_TIEMNANG t WHERE t.DuAnId = cv.DuAnId AND t.TrangThai <> 'DAKY');

    DECLARE @a INT, @b INT, @c DECIMAL(14,2), @d DECIMAL(14,2);
    SELECT @a = COUNT(*) FROM dbo.DM_DUAN_TRUNGTAM WHERE IsActived = 1;
    INSERT @buoc VALUES (10, 'TRUNGTAM', N'Trung tâm chi phí', CASE WHEN @a >= 3 THEN 'OK' WHEN @a > 0 THEN 'NEN' ELSE 'THIEU' END,
        CAST(@a AS NVARCHAR(10)) + N' trung tâm đang dùng', N'Chọn mẫu ngành rồi «Áp mẫu» (chỉ thêm trung tâm còn thiếu), sau đó chỉnh tiêu thức ở bảng trung tâm.', '#dmDoiTuong');

    SELECT @a = COUNT(*) FROM dbo.DM_LOAIDUAN l WHERE ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1;
    SELECT @b = COUNT(*) FROM dbo.DM_LOAIDUAN l WHERE ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1
        AND EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_TYLE y WHERE y.LoaiDuAnId = l.Id AND y.TyLe > 0);
    INSERT @buoc VALUES (20, 'DINHMUC', N'Tỷ lệ chi phí chuẩn theo loại dự án', CASE WHEN @a > 0 AND @b = @a THEN 'OK' WHEN @b > 0 THEN 'NEN' ELSE 'THIEU' END,
        CAST(@b AS NVARCHAR(10)) + N' / ' + CAST(@a AS NVARCHAR(10)) + N' loại dự án có tỷ lệ', N'Nhập % chi phí triển khai chuẩn cho từng loại dự án.', '#dmMau');

    SELECT @a = COUNT(*) FROM dbo.DUAN_COCAU_CHUAN WHERE TyLe > 0;
    INSERT @buoc VALUES (30, 'COCAU', N'Xúc tiến thương mại · vận hành (% chuẩn)', CASE WHEN @a > 0 THEN 'OK' ELSE 'THIEU' END,
        CAST(@a AS NVARCHAR(10)) + N' khoản có % chuẩn', N'Đặt % chuẩn xúc tiến / vận hành để dự trù cơ cấu tài chính dự án.', '#dmCoCau');

    SELECT @a = COUNT(*) FROM dbo.DUAN_KHOAN_TYLE_NC WHERE TyLeNhanCong > 0;
    INSERT @buoc VALUES (40, 'RNC', N'Tỷ trọng nhân công (R_NC)', CASE WHEN @a > 0 THEN 'OK' ELSE 'THIEU' END,
        CASE WHEN @a > 0 THEN CAST(@a AS NVARCHAR(10)) + N' loại dự án có R_NC' ELSE N'Chưa nhập — dự án chưa có quỹ giờ' END,
        N'Nhập tỷ trọng nhân công theo loại dự án để tính quỹ giờ và cảnh báo vượt giờ.', '#dmRnc');

    SELECT @a = COUNT(*), @b = SUM(CASE WHEN MacDinh = 1 THEN 1 ELSE 0 END) FROM dbo.DUAN_DONGIA_CAPBAC WHERE ISNULL(IsDeleted, 0) = 0;
    INSERT @buoc VALUES (50, 'CAPBAC', N'Đơn giá giờ theo cấp bậc', CASE WHEN @a > 0 AND ISNULL(@b, 0) > 0 THEN 'OK' WHEN @a > 0 THEN 'NEN' ELSE 'THIEU' END,
        CAST(@a AS NVARCHAR(10)) + N' cấp bậc' + CASE WHEN ISNULL(@b, 0) = 0 AND @a > 0 THEN N', chưa chọn cấp mặc định' ELSE N'' END,
        N'Đơn giá giờ dùng để đổi ngân sách nhân công thành quỹ giờ.', '#dmCapBac');

    SELECT @a = COUNT(*), @b = SUM(CASE WHEN TrungTamMa IS NULL THEN 1 ELSE 0 END) FROM dbo.DUAN_QUANTRI_CO WHERE LaNoiBo = 1;
    INSERT @buoc VALUES (60, 'NOIBO', N'Dự án nội bộ / giỏ chung', CASE WHEN @a > 0 THEN 'OK' ELSE 'THIEU' END,
        CAST(@a AS NVARCHAR(10)) + N' dự án nội bộ (' + CAST(ISNULL(@b, 0) AS NVARCHAR(10)) + N' giỏ chung)',
        N'Đánh dấu dự án dùng để ghi việc chung (họp, hỗ trợ, hành chính…) — không cần dự trù.', '#dmNoiBo');

    SELECT @a = COUNT(*) FROM #dl;
    SELECT @b = COUNT(*) FROM #dl x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId WHERE d.LoaiDuAnId IS NULL;
    INSERT @buoc VALUES (70, 'LOAIDUAN', N'Dự án đang làm có loại dự án', CASE WHEN @b = 0 THEN 'OK' ELSE 'NEN' END,
        CAST(@b AS NVARCHAR(10)) + N' / ' + CAST(@a AS NVARCHAR(10)) + N' dự án có giờ 90 ngày qua chưa chọn loại',
        N'Chọn loại dự án ở popup Cập nhật dự án để áp tỷ lệ chuẩn.', '/QuanLyDuAn/Index');

    SELECT @b = COUNT(*) FROM #dl x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId WHERE ISNULL(d.GiaTriHD, 0) = 0;
    INSERT @buoc VALUES (80, 'GIATRIHD', N'Dự án đang làm có giá trị hợp đồng', CASE WHEN @b = 0 THEN 'OK' ELSE 'NEN' END,
        CAST(@b AS NVARCHAR(10)) + N' / ' + CAST(@a AS NVARCHAR(10)) + N' dự án có giờ 90 ngày qua chưa nhập giá trị HĐ',
        N'Không có giá trị HĐ thì tiêu thức «giá trị HĐ» và lời / lỗ dự án không tính được. Dự án chưa ký thì đánh dấu «dự án tiềm năng».', '/QuanLyDuAn/Index');

    SELECT @c = SUM(ct.SoGioCong),
           @d = SUM(CASE WHEN g.CongViecId IS NOT NULL THEN ct.SoGioCong ELSE 0 END)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
    JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = cv.DuAnId AND q.LaNoiBo = 1 AND q.TrungTamMa IS NULL
    LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG g ON g.CongViecId = cv.Id
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= @tdTu AND ct.NgayHoanThanh < @tdDen;
    INSERT @buoc VALUES (90, 'VIECCHUNG', N'Việc chung tháng ' + CAST(MONTH(@tdTu) AS NVARCHAR(2)) + N' đã gán đối tượng',
        CASE WHEN ISNULL(@c, 0) = 0 OR @d >= 0.8 * @c THEN 'OK' WHEN @d > 0 THEN 'NEN' ELSE 'THIEU' END,
        CASE WHEN ISNULL(@c, 0) = 0 THEN N'Không có giờ ở giỏ chung' ELSE FORMAT(@d, 'N0', 'vi-VN') + N' / ' + FORMAT(@c, 'N0', 'vi-VN') + N' giờ (' + FORMAT(100 * @d / @c, 'N0', 'vi-VN') + N'%)' END,
        N'Gán việc ở giỏ chung về hợp đồng hoặc trung tâm (nên ≥ 80% giờ) trước khi chốt tháng.', '#dmDoiTuong');

    SELECT @a = COUNT(*) FROM dbo.DUAN_CHIPHI_PHANLOAI;
    INSERT @buoc VALUES (100, 'PHANLOAI', N'Phân loại chi phí thực tế', CASE WHEN @a > 0 THEN 'OK' ELSE 'NEN' END,
        CAST(@a AS NVARCHAR(10)) + N' khoản chi đã phân loại', N'Gán khoản chi vào thuê ngoài / vật tư / xúc tiến / vận hành để lời / lỗ đúng cơ cấu.', '#dmPhanLoai');

    SELECT @a = COUNT(*) FROM dbo.DUAN_PHANBO_TT WHERE Nam = YEAR(@tdTu) AND Thang = MONTH(@tdTu);
    INSERT @buoc VALUES (110, 'CHOT', N'Chốt phân bổ tháng ' + CAST(MONTH(@tdTu) AS NVARCHAR(2)) + N'/' + CAST(YEAR(@tdTu) AS NVARCHAR(4)),
        CASE WHEN @a > 0 THEN 'OK' ELSE 'NEN' END, CASE WHEN @a > 0 THEN N'Đã chốt' ELSE N'Chưa chốt' END,
        N'Chốt tháng sau khi đã gán việc chung và phân loại chi phí — báo cáo năm giữ nguyên số.', '#dmPhanBo');

    SELECT @a = COUNT(*) FROM dbo.DM_LYDO_VUOTGIO WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
    INSERT @buoc VALUES (120, 'LYDO', N'Danh mục lý do vượt giờ', CASE WHEN @a > 0 THEN 'OK' ELSE 'THIEU' END,
        CAST(@a AS NVARCHAR(10)) + N' lý do', N'Người ghi giờ vượt quỹ chọn lý do từ danh mục này.', '#dmLyDo');

    SELECT @kq = (SELECT Quyen = JSON_QUERY((SELECT @xem Xem, @sua Sua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
        Buoc = (SELECT Ma, Ten, TrangThai, SoLieu, HuongDan, Link FROM @buoc ORDER BY ThuTu FOR JSON PATH, INCLUDE_NULL_VALUES),
        Mau = (SELECT n.Nganh, n.TenNganh,
                      SoTrungTam = (SELECT COUNT(*) FROM dbo.DM_DUAN_TRUNGTAM_MAU m WHERE m.Nganh = n.Nganh),
                      TrungTam = (SELECT m.Ma, m.TenGoi, m.MoTa, m.TieuThuc, m.ChiQuanTri,
                                         DaCo = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM t WHERE t.Ma = m.Ma) THEN 1 ELSE 0 END AS BIT)
                                  FROM dbo.DM_DUAN_TRUNGTAM_MAU m WHERE m.Nganh = n.Nganh ORDER BY m.ThuTu FOR JSON PATH)
               FROM (SELECT Nganh, MIN(TenNganh) TenNganh FROM dbo.DM_DUAN_TRUNGTAM_MAU GROUP BY Nganh) n ORDER BY n.Nganh FOR JSON PATH)
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
    SELECT @kq;
END
GO

/* =====================================================================================================
   06/12/2026 — «Báo cáo dự án» (mẫu Báo cáo & Thống kê trong popup Xem dự án + màn Thống kê dự án)
   MỞ RỘNG bảng/SP SẴN CÓ của «Báo cáo tiến độ tuần» (DOCUMENTS/DuAn/baocao_mau_hinhdrive_04-12.sql) — một nguồn,
   tab cũ «Báo cáo tiến độ tuần» (Tiến độ dự án) vẫn đọc/ghi như trước.
     + Loai        : NGAY | TUAN | DOTXUAT (báo cáo ngày / tuần / đột xuất; cũ = NULL → coi là TUAN)
     + DanhGia     : DUNG | CHAM | RUIRO (đúng tiến độ / chậm tiến độ / có rủi ro)
     + KeHoachTiep : kế hoạch thực hiện kỳ tiếp theo
     + KhoiLuong   : JSON [{Id, Ten, DVT, KH, Ky}] — khối lượng hoàn thành kỳ này theo dòng kế hoạch chi phí (Id = DUAN_KEHOACH_CHIPHI_CHITIET.Id)
     + TrangThai   : 0 nháp (chỉ người lập thấy) · 1 đã gửi (mặc định, dữ liệu cũ = 1)
     + NgayXem/NguoiXem : lần đầu người KHÁC người lập mở báo cáo đã gửi («Đã xem» / «Chờ xem»)
   SP: DS trả thêm cột (theo tên, không đổi thứ tự cột cũ); LUU nhận thêm trường; XEM (mới) đánh dấu đã xem.
   Nội dung dài đọc bằng OPENJSON … nvarchar(max) (JSON_VALUE cắt ở 4000 ký tự).
   Kiến nghị / phát sinh + ý kiến chỉ đạo: KHÔNG thêm bảng — dùng HT_HOATDONG (RefType 'DUAN_BAOCAO', RefId = dự án;
   Loai VIEC = kiến nghị có hạn + người xử lý, GHICHU = ý kiến chỉ đạo) qua /Home/HdApi sẵn có.
   Idempotent. Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 SP DEV = PROD A4DC989F…; sao lưu SP cũ _saoluu_sp_DUAN_BaoCaoTienDo_PROD_truoc_06-12.sql)
   BẢN SAU (06/12 tối, DEV + PROD — chủ dự án «Chạy PROD»; md5 SP DEV = PROD C07F395C…; sao lưu SP trước đó _saoluu_sp_DUAN_BaoCaoTienDo_PROD_truoc_klcc_06-12.sql): sửa LUU giữ trường không gửi (tab cũ không xoá DanhGia/KeHoachTiep/KhoiLuong/TrangThai),
     chặn TrangThai lạ (51217); KhoiLuong thêm Nguon CC|TAY + TuDong; bảng DUAN_BAOCAO_TIENDO_KL_LS (lịch sử sửa khối lượng: người, ngày, cũ → mới, số tự động);
     [06/12 khuya — DEV + PROD («Chạy PROD»), md5 SP DEV = PROD 45EB4685…; sao lưu _saoluu_sp_DUAN_BaoCaoTienDo_PROD_truoc_ccTuan_06-12.sql] DS tổng hợp (không DuAnId) + CCTuNgay/CCDenNgay trả thêm bảng 2: chấm công từng dự án trong tuần (số người, số ngày, ngày cuối, KL).
     thao tác KLCC (khối lượng từ chấm công CHAMCONGNHANSUCHINHLY(_CONGVIEC) trong kỳ → dòng kế hoạch: liên kết DUAN_KEHOACH_CHIPHI_CONGVIEC, không có thì trùng tên) + LS (đọc lịch sử).
   ===================================================================================================== */
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'Loai') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD Loai varchar(10) NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'DanhGia') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD DanhGia varchar(10) NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'KeHoachTiep') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD KeHoachTiep nvarchar(max) NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'KhoiLuong') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD KhoiLuong nvarchar(max) NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'TrangThai') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD TrangThai tinyint NOT NULL CONSTRAINT DF_DUAN_BAOCAO_TIENDO_TrangThai DEFAULT 1;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'NgayXem') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD NgayXem datetime NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'NguoiXem') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD NguoiXem varchar(256) NULL;
-- [06/12 tối] «Kỳ này» tự lấy từ chấm công (KLCC) + sửa tay có đánh dấu (KhoiLuong[].Nguon = 'CC' tự động | 'TAY' sửa tay, TuDong = số chấm công)
-- Lịch sử từng ô do SP tự ghi khi LUU (người sửa = @iUserName, ngày sửa = giờ máy chủ), đọc bằng thao tác LS.
IF OBJECT_ID('dbo.DUAN_BAOCAO_TIENDO_KL_LS') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_BAOCAO_TIENDO_KL_LS (
        Id uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_BAOCAO_TIENDO_KL_LS PRIMARY KEY DEFAULT NEWID(),
        BaoCaoId uniqueidentifier NOT NULL, DuAnId uniqueidentifier NULL,
        HangMucId varchar(64) NOT NULL, TenHangMuc nvarchar(500) NULL,
        GiaTriCu decimal(18, 3) NULL, GiaTriMoi decimal(18, 3) NULL, TuDong decimal(18, 3) NULL,
        NguonCu varchar(10) NULL, NguonMoi varchar(10) NULL,
        NguoiSua varchar(256) NOT NULL, NgaySua datetime NOT NULL CONSTRAINT DF_DUAN_BAOCAO_TIENDO_KL_LS_NgaySua DEFAULT GETDATE());
    CREATE INDEX IX_DUAN_BAOCAO_TIENDO_KL_LS_BaoCao ON dbo.DUAN_BAOCAO_TIENDO_KL_LS (BaoCaoId, HangMucId, NgaySua DESC);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoTienDo
    @iUserName varchar(256), @iThaoTac varchar(20), @iJson nvarchar(max) = N'{}'
AS
BEGIN
    SET NOCOUNT ON;
    SET @iJson = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier),
            @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS uniqueidentifier),
            @TuNgay date = TRY_CAST(JSON_VALUE(@iJson, '$.TuNgay') AS date),
            @DenNgay date = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS date),
            @QuanTri bit = dbo.fn_QCV_LaQuanTri(@iUserName);

    IF @iThaoTac = 'DS'
    BEGIN
        -- 0: báo cáo (nháp chỉ người lập thấy)
        SELECT CAST(b.Id AS varchar(36)) Id, CAST(b.DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn,
               CAST(b.LeaderId AS varchar(36)) LeaderId, LTRIM(RTRIM(ISNULL(l.HoLot, '') + ' ' + ISNULL(l.Ten, ''))) Leader,
               b.TuNgay, b.DenNgay, b.NoiDung, b.KhoKhan, b.TienDo, b.NgayTao, b.NguoiTao,
               LTRIM(RTRIM(ISNULL(n.HoLot, '') + ' ' + ISNULL(n.Ten, ''))) NguoiBaoCao,
               CAST(CASE WHEN b.NguoiTao = @iUserName OR @QuanTri = 1 THEN 1 ELSE 0 END AS bit) CoSua,
               ISNULL(b.Loai, 'TUAN') Loai, b.DanhGia, b.KeHoachTiep, b.KhoiLuong, b.TrangThai, b.NgayXem, b.NguoiXem, b.NgaySua
        FROM dbo.DUAN_BAOCAO_TIENDO b
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = b.DuAnId
        LEFT JOIN dbo.TAIKHOAN l ON l.Id = b.LeaderId
        LEFT JOIN dbo.TAIKHOAN n ON n.UserName = b.NguoiTao AND ISNULL(n.IsDeleted, 0) = 0
        WHERE b.IsDeleted = 0
          AND (b.TrangThai = 1 OR b.NguoiTao = @iUserName)
          AND (@DuAnId IS NULL OR b.DuAnId = @DuAnId)
          AND (@TuNgay IS NULL OR ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @TuNgay)
          AND (@DenNgay IS NULL OR ISNULL(b.TuNgay, CAST(b.NgayTao AS date)) <= @DenNgay)
        ORDER BY ISNULL(b.DenNgay, b.NgayTao) DESC, b.NgayTao DESC;

        -- 1: dự án đang theo dõi (có báo cáo trong kỳ hoặc chưa kết thúc) — cột trái dòng thời gian
        SELECT TOP 500 CAST(d.Id AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn, d.TienDo, d.KhoKhanVuongMac,
               d.ThoiGianBatDau, d.ThoiGianKetThuc, CAST(d.NguoiChuTriId AS varchar(36)) LeaderId,
               LTRIM(RTRIM(ISNULL(l.HoLot, '') + ' ' + ISNULL(l.Ten, ''))) Leader,
               (SELECT COUNT(*) FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0 AND b.TrangThai = 1) SoBaoCao,
               (SELECT MAX(ISNULL(b.DenNgay, CAST(b.NgayTao AS date))) FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0 AND b.TrangThai = 1) BaoCaoCuoi
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN dbo.TAIKHOAN l ON l.Id = d.NguoiChuTriId
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId)
        ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0) THEN 0 ELSE 1 END,
                 d.ThoiGianKetThuc DESC, d.TenDuAn;

        -- [06/12 khuya] 2: chấm công dự án trong tuần đang xem (chỉ khi xem tổng hợp mọi dự án + có CCTuNgay/CCDenNgay)
        --    → bảng tổng hợp thấy ngay dự án có người làm mà chủ trì chưa báo cáo. Cùng nguồn với KLCC.
        DECLARE @CCTu date = TRY_CAST(JSON_VALUE(@iJson, '$.CCTuNgay') AS date), @CCDen date = TRY_CAST(JSON_VALUE(@iJson, '$.CCDenNgay') AS date);
        IF @DuAnId IS NULL AND @CCTu IS NOT NULL AND @CCDen IS NOT NULL
            SELECT CAST(c.DuAnId AS varchar(36)) DuAnId, COUNT(DISTINCT c.NhanSuId) SoNguoi, COUNT(DISTINCT CAST(c.NgayChamCong AS date)) SoNgay,
                   MAX(CAST(c.NgayChamCong AS date)) NgayCuoi, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) KL
            FROM dbo.CHAMCONGNHANSUCHINHLY c
            LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND v.IsDeleted = 0
            WHERE c.IsDeleted = 0 AND c.DuAnId IS NOT NULL AND CAST(c.NgayChamCong AS date) BETWEEN @CCTu AND @CCDen
            GROUP BY c.DuAnId;
        RETURN;
    END

    IF @iThaoTac = 'LUU'
    BEGIN
        DECLARE @NoiDung nvarchar(max), @KhoKhan nvarchar(max), @KeHoachTiep nvarchar(max), @KhoiLuong nvarchar(max),
                @Loai varchar(10), @DanhGia varchar(10), @TrangThai tinyint;
        SELECT @NoiDung = NoiDung, @KhoKhan = KhoKhan, @KeHoachTiep = KeHoachTiep, @KhoiLuong = KhoiLuong,
               @Loai = UPPER(NULLIF(LTRIM(Loai), '')), @DanhGia = UPPER(NULLIF(LTRIM(DanhGia), '')), @TrangThai = ISNULL(TrangThai, 1)
        FROM OPENJSON(@iJson) WITH (NoiDung nvarchar(max) '$.NoiDung', KhoKhan nvarchar(max) '$.KhoKhan', KeHoachTiep nvarchar(max) '$.KeHoachTiep',
                                    KhoiLuong nvarchar(max) '$.KhoiLuong' AS JSON, Loai varchar(10) '$.Loai', DanhGia varchar(10) '$.DanhGia', TrangThai tinyint '$.TrangThai');
        IF @DuAnId IS NULL BEGIN THROW 51211, N'Chọn dự án.', 1; END
        IF @TrangThai = 1 AND NULLIF(LTRIM(@NoiDung), N'') IS NULL BEGIN THROW 51212, N'Nhập nội dung báo cáo.', 1; END
        IF @Loai IS NOT NULL AND @Loai NOT IN ('NGAY', 'TUAN', 'DOTXUAT') BEGIN THROW 51215, N'Loại báo cáo không hợp lệ.', 1; END
        IF @DanhGia IS NOT NULL AND @DanhGia NOT IN ('DUNG', 'CHAM', 'RUIRO') BEGIN THROW 51216, N'Đánh giá tiến độ không hợp lệ.', 1; END
        IF @KhoiLuong IS NOT NULL AND ISJSON(@KhoiLuong) = 0 SET @KhoiLuong = NULL;
        IF @TrangThai NOT IN (0, 1) BEGIN THROW 51217, N'Trạng thái báo cáo không hợp lệ.', 1; END
        -- [06/12 rà lỗi] tab cũ «Báo cáo tiến độ tuần» (sb-baocao-mau.js) LUU không gửi các trường mới → trường KHÔNG có trong JSON thì GIỮ giá trị cũ
        DECLARE @KLCu nvarchar(max) = NULL;
        DECLARE @CoDanhGia bit = 0, @CoKeHoachTiep bit = 0, @CoKhoiLuong bit = 0, @CoTrangThai bit = 0;
        SELECT @CoDanhGia = MAX(CASE WHEN [key] = 'DanhGia' THEN 1 ELSE 0 END), @CoKeHoachTiep = MAX(CASE WHEN [key] = 'KeHoachTiep' THEN 1 ELSE 0 END),
               @CoKhoiLuong = MAX(CASE WHEN [key] = 'KhoiLuong' THEN 1 ELSE 0 END), @CoTrangThai = MAX(CASE WHEN [key] = 'TrangThai' THEN 1 ELSE 0 END)
        FROM OPENJSON(@iJson);
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND IsDeleted = 0)
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND (NguoiTao = @iUserName OR @QuanTri = 1))
                BEGIN THROW 51213, N'Chỉ người lập hoặc quản trị được sửa báo cáo.', 1; END
            IF @CoTrangThai = 0 SELECT @TrangThai = TrangThai FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id;   -- tab cũ sửa nháp: vẫn là nháp
            SELECT @KLCu = KhoiLuong FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id;
            UPDATE dbo.DUAN_BAOCAO_TIENDO SET DuAnId = @DuAnId,
                LeaderId = COALESCE(TRY_CAST(JSON_VALUE(@iJson, '$.LeaderId') AS uniqueidentifier), LeaderId),
                TuNgay = @TuNgay, DenNgay = @DenNgay, NoiDung = @NoiDung, KhoKhan = @KhoKhan,
                TienDo = TRY_CAST(JSON_VALUE(@iJson, '$.TienDo') AS float),
                Loai = COALESCE(@Loai, Loai),
                DanhGia = CASE WHEN @CoDanhGia = 1 THEN @DanhGia ELSE DanhGia END,
                KeHoachTiep = CASE WHEN @CoKeHoachTiep = 1 THEN @KeHoachTiep ELSE KeHoachTiep END,
                KhoiLuong = CASE WHEN @CoKhoiLuong = 1 THEN @KhoiLuong ELSE KhoiLuong END,
                -- đã gửi thì không quay về nháp; gửi lại sau khi sửa → xoá dấu «đã xem»
                TrangThai = CASE WHEN TrangThai = 1 THEN 1 ELSE @TrangThai END,
                NgayXem = CASE WHEN TrangThai = 1 OR @TrangThai = 1 THEN NULL ELSE NgayXem END,
                NguoiXem = CASE WHEN TrangThai = 1 OR @TrangThai = 1 THEN NULL ELSE NguoiXem END,
                NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE Id = @Id;
        END
        ELSE
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.DUAN_BAOCAO_TIENDO (Id, DuAnId, LeaderId, TuNgay, DenNgay, NoiDung, KhoKhan, TienDo, NguoiTao, Loai, DanhGia, KeHoachTiep, KhoiLuong, TrangThai)
            VALUES (@Id, @DuAnId, COALESCE(TRY_CAST(JSON_VALUE(@iJson, '$.LeaderId') AS uniqueidentifier), (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)),
                    @TuNgay, @DenNgay, @NoiDung, @KhoKhan, TRY_CAST(JSON_VALUE(@iJson, '$.TienDo') AS float), @iUserName,
                    @Loai, @DanhGia, @KeHoachTiep, @KhoiLuong, @TrangThai);
        END
        -- lịch sử khối lượng từng hạng mục: chỉ khi lần lưu này có gửi KhoiLuong; ô đổi số hoặc đổi nguồn (tự động ↔ sửa tay)
        IF @CoKhoiLuong = 1 AND @KhoiLuong IS NOT NULL
            INSERT dbo.DUAN_BAOCAO_TIENDO_KL_LS (BaoCaoId, DuAnId, HangMucId, TenHangMuc, GiaTriCu, GiaTriMoi, TuDong, NguonCu, NguonMoi, NguoiSua)
            SELECT @Id, @DuAnId, n.Id, LEFT(n.Ten, 500), c.Ky, n.Ky, n.TuDong, c.Nguon, n.Nguon, @iUserName
            FROM OPENJSON(@KhoiLuong) WITH (Id varchar(64) '$.Id', Ten nvarchar(500) '$.Ten', Ky decimal(18, 3) '$.Ky', TuDong decimal(18, 3) '$.TuDong', Nguon varchar(10) '$.Nguon') n
            LEFT JOIN OPENJSON(ISNULL(@KLCu, N'[]')) WITH (Id varchar(64) '$.Id', Ky decimal(18, 3) '$.Ky', Nguon varchar(10) '$.Nguon') c ON c.Id = n.Id
            WHERE n.Id IS NOT NULL
              AND (ISNULL(n.Ky, -1) <> ISNULL(c.Ky, -1) OR ISNULL(n.Nguon, '') <> ISNULL(c.Nguon, ''))
              AND NOT (c.Id IS NULL AND ISNULL(n.Ky, 0) = 0);
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    -- [06/12 tối] KLCC: khối lượng hoàn thành theo CHẤM CÔNG (chấm công nhân sự chỉnh lý, gồm chấm nhanh/QR đã duyệt) của dự án trong kỳ,
    -- theo công việc; nối dòng kế hoạch: liên kết tường minh DUAN_KEHOACH_CHIPHI_CONGVIEC trước, không có thì trùng tên DM_CONGVIEC.TenGoi = NoiDungChi
    IF @iThaoTac = 'KLCC'
    BEGIN
        DECLARE @KeHoachId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.KeHoachId') AS uniqueidentifier);
        IF @DuAnId IS NULL OR @TuNgay IS NULL OR @DenNgay IS NULL BEGIN THROW 51218, N'Thiếu dự án hoặc kỳ báo cáo.', 1; END
        ;WITH cc AS (
            SELECT v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) KL,
                   COUNT(DISTINCT c.NhanSuId) SoNguoi, COUNT(DISTINCT CAST(c.NgayChamCong AS date)) SoNgay
            FROM dbo.CHAMCONGNHANSUCHINHLY c
            JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND v.IsDeleted = 0
            WHERE c.IsDeleted = 0 AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS date) BETWEEN @TuNgay AND @DenNgay
            GROUP BY v.CongViecId)
        SELECT CAST(cc.CongViecId AS varchar(36)) CongViecId, dm.Ma, LTRIM(RTRIM(dm.TenGoi)) TenGoi, cc.KL, cc.SoNguoi, cc.SoNgay,
               CAST(COALESCE(lk.DongKeHoachId, ten.Id) AS varchar(36)) DongKeHoachId, CAST(ISNULL(lk.HeSo, 1) AS float) HeSo,
               CASE WHEN lk.DongKeHoachId IS NOT NULL THEN 'LIENKET' WHEN ten.Id IS NOT NULL THEN 'TEN' END CachNoi
        FROM cc
        LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = cc.CongViecId
        OUTER APPLY (SELECT l.DongKeHoachId, l.HeSo FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l WHERE @KeHoachId IS NOT NULL AND l.KeHoachId = @KeHoachId AND l.CongViecId = cc.CongViecId) lk
        OUTER APPLY (SELECT TOP 1 ct.Id FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET ct
                     WHERE lk.DongKeHoachId IS NULL AND @KeHoachId IS NOT NULL AND ct.KeHoachId = @KeHoachId AND ct.IsDeleted = 0
                       AND LTRIM(RTRIM(ct.NoiDungChi)) = LTRIM(RTRIM(dm.TenGoi))
                     ORDER BY ct.IsDauRa DESC, ct.NgayTao) ten
        ORDER BY dm.TenGoi;
        RETURN;
    END

    -- [06/12 tối] LS: lịch sử khối lượng của một báo cáo (người xem được báo cáo thì xem được lịch sử)
    IF @iThaoTac = 'LS'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND IsDeleted = 0 AND (TrangThai = 1 OR NguoiTao = @iUserName OR @QuanTri = 1))
            BEGIN THROW 51219, N'Không tìm thấy báo cáo.', 1; END
        SELECT CAST(l.Id AS varchar(36)) Id, l.HangMucId, l.TenHangMuc, l.GiaTriCu, l.GiaTriMoi, l.TuDong, l.NguonCu, l.NguonMoi, l.NguoiSua,
               LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) TenNguoiSua, l.NgaySua
        FROM dbo.DUAN_BAOCAO_TIENDO_KL_LS l
        LEFT JOIN dbo.TAIKHOAN t ON t.UserName = l.NguoiSua AND ISNULL(t.IsDeleted, 0) = 0
        WHERE l.BaoCaoId = @Id AND (NULLIF(JSON_VALUE(@iJson, '$.HangMucId'), '') IS NULL OR l.HangMucId = JSON_VALUE(@iJson, '$.HangMucId'))
        ORDER BY l.NgaySua DESC;
        RETURN;
    END

    IF @iThaoTac = 'XEM'
    BEGIN
        -- người KHÁC người lập mở báo cáo đã gửi lần đầu → «Đã xem»
        UPDATE dbo.DUAN_BAOCAO_TIENDO SET NgayXem = GETDATE(), NguoiXem = @iUserName
        WHERE Id = @Id AND IsDeleted = 0 AND TrangThai = 1 AND NgayXem IS NULL AND NguoiTao <> @iUserName;
        SELECT CAST(@Id AS varchar(36)) Id, @@ROWCOUNT SoDong;
        RETURN;
    END

    IF @iThaoTac = 'XOA'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @Id AND IsDeleted = 0 AND (NguoiTao = @iUserName OR @QuanTri = 1))
            BEGIN THROW 51214, N'Chỉ người lập hoặc quản trị được xoá báo cáo.', 1; END
        UPDATE dbo.DUAN_BAOCAO_TIENDO SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @Id;
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    ;THROW 51210, N'Thao tác không hợp lệ.', 1;
END
GO

/* ============================================================================
   «Báo cáo nhanh» = mẫu «Tạo báo cáo dự án» (11/12/2026 khuya — chủ dự án gửi hình, «theo form này»; chọn «Dùng chung mẫu mới» +
   hộp báo cáo theo việc đổi thành «Báo cáo khối lượng»).
   Một nguồn dữ liệu với báo cáo dự án sẵn có: DUAN_BAOCAO_TIENDO + sp_DUAN_BaoCaoTienDo (LUU) — không bảng song song.
   1) DUAN_BAOCAO_TIENDO (bảng SQL, không EF) + DeXuat · ThoiHanMongMuon · CanChiDao.
   2) sp_DUAN_BaoCaoTienDo: Loai thêm THANG (kỳ Ngày / Tuần / Tháng của mẫu).
   3) sp_DUAN_BaoCaoNhanh (gọi qua sp_QCV_KHOILUONG lệnh bcn-*, thẩm quyền fn_DUAN_BaoCaoNhanh_CoQuyen):
      bcn-bc: kỳ + Nhân sự (người chấm công trong kỳ / người lao động dự án) + Giờ công + bản báo cáo của tôi trong kỳ
              + Kế hoạch chi phí hiện hành (bản đã duyệt mới nhất) + hạng mục theo Kế hoạch chi phí — không có kế hoạch thì không có hạng mục (chủ dự án) (fn_QCV_ChotKy_Tinh — cùng cách tính với Chốt việc định kỳ: kế hoạch kỳ, thực hiện, luỹ kế)
      bcn-bc-luu: nháp / gửi (một bản / người / dự án / kỳ); gửi → đóng nhắc tuần; «Cần Ban Giám đốc chỉ đạo» → việc cho Ban Giám đốc (HT_HOATDONG DUAN_BAOCAO).
   4) sp_DUAN_BaoCao_NhacTuan: báo cáo ngày / tháng gửi trong tuần cũng tính là đã báo cáo; lời nhắc mở /XuLyCongViec/BaoCaoNhanh.
   Idempotent. ĐÃ CHẠY: DEV ✓ 11/12/2026 khuya (thử rollback: bcn-bc Ngày/Tuần/Tháng ra kỳ 10/12 · 07–13/12 · 01–31/12 + kế hoạch đã duyệt; lưu gửi → một bản / kỳ, gửi lại cùng Id; Cần chỉ đạo → việc cho Ban Giám đốc; thiếu kế hoạch tiếp bị chặn) · PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»)
   Phục hồi: _saoluu_baocao_nhanh_mau_truoc_11-12.sql
   ============================================================================ */
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'DeXuat') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD DeXuat nvarchar(max) NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'ThoiHanMongMuon') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD ThoiHanMongMuon date NULL;
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'CanChiDao') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD CanChiDao bit NULL;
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
        IF @Loai IS NOT NULL AND @Loai NOT IN ('NGAY', 'TUAN', 'THANG', 'DOTXUAT')   /* 11/12 khuya: + THANG (mẫu Tạo báo cáo dự án) */ BEGIN THROW 51215, N'Loại báo cáo không hợp lệ.', 1; END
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
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoNhanh
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Today date = CAST(GETDATE() AS date);
    DECLARE @Monday date = DATEADD(DAY, -((DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7), @Today);
    DECLARE @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier);
    IF @iCongViecId IS NOT NULL
        SELECT @DuAnId = DuAnId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;

    /* bcn-da: dự án đang thực hiện mà người này được báo cáo nhanh */
    IF @iLenh = 'bcn-da'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
                                 WHERE c.DuAnId = d.Id AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
                    THEN 1 ELSE 0 END DaBaoCaoTuan,
               ISNULL(nb.HoTen, N'') NguoiPhuTrach
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) HoTen FROM dbo.TAIKHOAN t WHERE t.Id = dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id)) nb
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)
          AND dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(d.Id, @iUserName) = 1
        ORDER BY DaBaoCaoTuan, d.TenDuAn;
        RETURN;
    END;

    IF @DuAnId IS NULL THROW 50451, N'Chọn dự án cần báo cáo.', 1;

    /* ===== 11/12/2026 khuya — mẫu «Tạo báo cáo dự án» (hình chủ dự án): kỳ Ngày / Tuần / Tháng ===== */
    DECLARE @Loai varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iDuLieu, '$.Loai'), ''), 'NGAY')),
            @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Ngay') AS date), @Today), @Tu date, @Den date;
    IF @iLenh IN ('bcn-bc', 'bcn-bc-luu')
    BEGIN
        IF @Loai NOT IN ('NGAY', 'TUAN', 'THANG') THROW 50456, N'Kỳ báo cáo: Ngày, Tuần hoặc Tháng.', 1;
        IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
            THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;
        SELECT @Tu = CASE @Loai WHEN 'NGAY' THEN @Ngay
                                WHEN 'TUAN' THEN DATEADD(DAY, -((DATEPART(WEEKDAY, @Ngay) + @@DATEFIRST - 2) % 7), @Ngay)
                                ELSE DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) END;
        SET @Den = CASE @Loai WHEN 'NGAY' THEN @Ngay WHEN 'TUAN' THEN DATEADD(DAY, 6, @Tu) ELSE EOMONTH(@Ngay) END;
    END

    IF @iLenh = 'bcn-bc-luu'
    BEGIN
        DECLARE @Tt tinyint = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.TrangThai') AS tinyint), 0),
                @BcId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier),
                @DeXuat nvarchar(max) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DeXuat'))), N''),
                @Han date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.ThoiHanMongMuon') AS date),
                @ChiDao bit = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.CanChiDao') AS bit), 0);
        IF @Tt = 1 AND NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.KeHoachTiep'))), N'') IS NULL THROW 50457, N'Nhập «Kế hoạch tiếp theo».', 1;
        IF @Tt = 1 AND @ChiDao = 1 AND @DeXuat IS NULL THROW 50458, N'Cần Ban Giám đốc chỉ đạo: nhập «Đề xuất, kiến nghị».', 1;
        IF @Han IS NOT NULL AND @Han < @Tu THROW 50459, N'Thời hạn mong muốn không được trước kỳ báo cáo.', 1;
        -- một báo cáo / người / dự án / kỳ: gửi lại là sửa bản đó
        IF @BcId IS NULL
            SELECT TOP 1 @BcId = Id FROM dbo.DUAN_BAOCAO_TIENDO
            WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND NguoiTao = @iUserName AND Loai = @Loai AND TuNgay = @Tu AND DenNgay = @Den ORDER BY NgayTao DESC;
        DECLARE @j nvarchar(max) = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@iDuLieu,
                    '$.Id', CAST(@BcId AS varchar(36))), '$.Loai', @Loai), '$.TuNgay', CONVERT(varchar(10), @Tu, 23)), '$.DenNgay', CONVERT(varchar(10), @Den, 23)), '$.DuAnId', CAST(@DuAnId AS varchar(36)));
        DECLARE @kq TABLE (Id varchar(36));
        INSERT @kq EXEC dbo.sp_DUAN_BaoCaoTienDo @iUserName, 'LUU', @j;
        SELECT @BcId = Id FROM @kq;
        UPDATE dbo.DUAN_BAOCAO_TIENDO SET DeXuat = @DeXuat, ThoiHanMongMuon = @Han, CanChiDao = @ChiDao WHERE Id = @BcId;
        IF @Tt = 1
        BEGIN
            -- gửi xong: đóng lời nhắc báo cáo tuần này của dự án
            UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Đã gửi báo cáo dự án.', NgayXong = GETDATE(), NguoiXong = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE RefType = 'DUAN_BAOCAO_NHAC' AND RefId = @DuAnId AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;
            -- «Cần Ban Giám đốc chỉ đạo»: việc cho từng người Ban Giám đốc (một lần mỗi báo cáo)
            IF @ChiDao = 1
                INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
                SELECT 'DUAN_BAOCAO', @DuAnId, LEFT(ISNULL(d.MaDuAn + N' · ', N'') + ISNULL(d.TenDuAn, N''), 500),
                       '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(@DuAnId AS varchar(36))) + '&tab=baocao', 'VIEC',
                       LEFT(N'[Cần chỉ đạo] ' + ISNULL(d.MaDuAn, N'') + N' — ' + @DeXuat, 300),
                       N'Báo cáo ' + CASE @Loai WHEN 'NGAY' THEN N'ngày ' + CONVERT(varchar(10), @Tu, 103) WHEN 'TUAN' THEN N'tuần ' + CONVERT(varchar(5), @Tu, 103) + N'–' + CONVERT(varchar(10), @Den, 103) ELSE N'tháng ' + RIGHT(CONVERT(varchar(10), @Tu, 103), 7) END
                         + N' đề nghị Ban Giám đốc chỉ đạo:' + NCHAR(10) + @DeXuat
                         + ISNULL(NCHAR(10) + N'Khó khăn: ' + NULLIF(JSON_VALUE(@iDuLieu, '$.KhoKhan'), N''), N''),
                       ISNULL(@Han, DATEADD(DAY, 3, @Today)), t.Id, 1, GETDATE(), @iUserName
                FROM dbo.DUAN_QUANLYDUAN d CROSS JOIN dbo.TAIKHOAN t
                WHERE d.Id = @DuAnId AND t.IsActived = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_QCV_LaBanGiamDoc(t.UserName) = 1
                  AND NOT EXISTS (SELECT 1 FROM dbo.HT_HOATDONG h WHERE h.RefType = 'DUAN_BAOCAO' AND h.RefId = @DuAnId AND h.NguoiDuocGiaoId = t.Id
                                    AND h.TieuDe LIKE N'[[]Cần chỉ đạo]%' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0
                                    AND h.NgayTao >= (SELECT x.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO x WHERE x.Id = @BcId));   -- một việc chỉ đạo đang mở / báo cáo
        END
        SET @iLenh = 'bcn-bc';
        SET @iDuLieu = JSON_MODIFY(@iDuLieu, '$.Id', CAST(@BcId AS varchar(36)));
    END

    IF @iLenh = 'bcn-bc'
    BEGIN
        DECLARE @NguoiCC int, @NguoiDA int, @Gio decimal(18,2);
        SELECT @NguoiCC = COUNT(DISTINCT c.NhanSuId), @Gio = SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0))
        FROM dbo.CHAMCONGNHANSUCHINHLY c LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @Tu AND @Den;
        SELECT @NguoiDA = COUNT(DISTINCT n.NhanSuId) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND (n.TuNgay IS NULL OR n.TuNgay <= @Den) AND (n.DenNgay IS NULL OR n.DenNgay >= @Tu);
        DECLARE @BcHt uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier);
        -- 0: kỳ + chỉ số chung + bản báo cáo của tôi cho kỳ này (nháp hoặc đã gửi)
        SELECT @Loai Loai, @Tu TuNgay, @Den DenNgay, CAST(@DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn,
               ISNULL(@NguoiCC, 0) NhanSuLam, CASE WHEN ISNULL(@NguoiDA, 0) < ISNULL(@NguoiCC, 0) THEN ISNULL(@NguoiCC, 0) ELSE ISNULL(@NguoiDA, 0) END NhanSuTong,
               ISNULL(@Gio, 0) GioCong,
               (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @DuAnId) SoDongKH,
               -- gắn Kế hoạch chi phí: bản ĐÃ DUYỆT mới nhất (như Chốt việc định kỳ); không có kế hoạch → màn ẩn phần hạng mục
               CAST(kh.Id AS varchar(36)) KeHoachId, kh.PhienBan PhienBanKH, kh.TrangThai TrangThaiKH, kh.NgayDuyet NgayDuyetKH, CAST(kh.NguoiDuyet AS nvarchar(256)) NguoiDuyetKH,
               CAST(b.Id AS varchar(36)) Id, b.TrangThai, b.NoiDung, b.KhoKhan, b.DeXuat, b.KeHoachTiep, b.ThoiHanMongMuon, b.CanChiDao, b.KhoiLuong, b.NgaySua, b.NgayTao
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 k.Id, k.PhienBan, k.TrangThai, k.NgayDuyet, k.NguoiDuyet FROM dbo.DUAN_KEHOACH_CHIPHI k
                     WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                     ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC) kh
        OUTER APPLY (SELECT TOP 1 * FROM dbo.DUAN_BAOCAO_TIENDO x
                     WHERE x.DuAnId = d.Id AND x.IsDeleted = 0 AND x.NguoiTao = @iUserName
                       AND ((@BcHt IS NOT NULL AND x.Id = @BcHt) OR (@BcHt IS NULL AND x.Loai = @Loai AND x.TuNgay = @Tu AND x.DenNgay = @Den))
                     ORDER BY x.NgayTao DESC) b
        WHERE d.Id = @DuAnId;
        -- 1: hạng mục theo Kế hoạch kinh phí (dự trù công việc) — cùng cách tính với «Chốt việc định kỳ»
        SELECT CAST(t.DmCongViecId AS varchar(36)) Id, t.TenGoi Ten, t.DonVi, t.KhoiLuongKH, t.ChiTieuKy, t.ThucHienKy, t.ChiTieuLuyKe, t.LuyKe, t.Nguon
        FROM dbo.fn_QCV_ChotKy_Tinh(@DuAnId, @Tu, @Den) t
        WHERE EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0)
        ORDER BY t.TenGoi;
        -- 2: các lần báo cáo đã gửi gần đây của dự án (mọi người)
        SELECT TOP 8 CAST(x.Id AS varchar(36)) Id, x.Loai, x.TuNgay, x.DenNgay, x.TienDo, x.NgayTao, x.NguoiTao, x.CanChiDao,
               LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiBaoCao
        FROM dbo.DUAN_BAOCAO_TIENDO x LEFT JOIN dbo.TAIKHOAN t ON t.UserName = x.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE x.DuAnId = @DuAnId AND x.IsDeleted = 0 AND x.TrangThai = 1
        ORDER BY x.NgayTao DESC;
        RETURN;
    END
    IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
        THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;

    /* bcn-cv: công việc của dự án (chưa xoá) — việc có khối lượng kế hoạch lên trước */
    IF @iLenh = 'bcn-cv'
    BEGIN
        SELECT CAST(c.Id AS varchar(36)) Id, c.TenCongViec, c.TrangThaiId, k.DonVi, k.KhoiLuongKH, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam,
               LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiThucHien
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND (k.KhoiLuongKH > 0 OR c.TrangThaiId <> 6)
        ORDER BY CASE WHEN k.KhoiLuongKH > 0 THEN 0 ELSE 1 END, c.TenCongViec;
        RETURN;
    END;

    IF @iCongViecId IS NULL THROW 50453, N'Chọn công việc cần báo cáo.', 1;

    /* bcn-gui: luỹ kế chỉ tăng; cập nhật tiến độ; đóng lời nhắc báo cáo tuần này của dự án */
    IF @iLenh = 'bcn-gui'
    BEGIN
        DECLARE @lk decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongLuyKe') AS decimal(18,3)),
                @nd nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.NoiDung'))), N'');
        IF @nd IS NULL THROW 50454, N'Nhập nội dung báo cáo.', 1;
        IF @lk IS NOT NULL AND @lk < 0 THROW 50408, N'Khối lượng không được âm.', 1;
        DECLARE @cu decimal(18,3) = ISNULL((SELECT KhoiLuongDaLam FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId), 0);
        IF @lk IS NOT NULL AND @lk < @cu
        BEGIN
            DECLARE @tb nvarchar(300) = N'Khối lượng báo cáo là số luỹ kế, chỉ được tăng: lần trước đã báo ' + FORMAT(@cu, 'N0', 'vi-VN') + N'.';
            THROW 50409, @tb, 1;
        END
        BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_BAOCAO (CongViecId, Loai, KhoiLuongLuyKe, TangThem, NoiDung, Nhap, NguoiTao)
            VALUES (@iCongViecId, 'TIENDO', @lk, CASE WHEN @lk IS NOT NULL THEN @lk - @cu END, @nd, 0, @iUserName);
            IF @lk IS NOT NULL
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId)
                    UPDATE dbo.DUAN_CONGVIEC_KHOILUONG SET KhoiLuongDaLam = @lk, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE CongViecId = @iCongViecId;
                ELSE
                    INSERT dbo.DUAN_CONGVIEC_KHOILUONG (CongViecId, KhoiLuongDaLam, NguoiTao) VALUES (@iCongViecId, @lk, @iUserName);
                UPDATE c SET TienDo = CASE WHEN k.KhoiLuongKH > 0 THEN CAST(CASE WHEN @lk >= k.KhoiLuongKH THEN 100 ELSE ROUND(@lk * 100.0 / k.KhoiLuongKH, 1) END AS float) ELSE c.TienDo END,
                             NgaySua = GETDATE(), NguoiSua = @iUserName
                FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
            END
            UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Đã gửi báo cáo nhanh.', NgayXong = GETDATE(), NguoiXong = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE RefType = 'DUAN_BAOCAO_NHAC' AND RefId = @DuAnId AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;
        COMMIT;
        SET @iLenh = 'bcn-ls';
    END;

    /* bcn-ls: khối lượng + lịch sử các lần báo cáo (đã gửi) của công việc */
    IF @iLenh = 'bcn-ls'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND DuAnId = @DuAnId) THROW 50455, N'Công việc không thuộc dự án.', 1;
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, k.DonVi, k.KhoiLuongKH, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam
        FROM (SELECT 1 x) o LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = @iCongViecId;
        SELECT CAST(b.Id AS varchar(36)) Id, b.Loai, b.KhoiLuongLuyKe, b.TangThem, b.NoiDung, b.Nhap, b.NgayTao, b.NguoiTao
        FROM dbo.DUAN_CONGVIEC_BAOCAO b
        WHERE b.CongViecId = @iCongViecId AND b.IsDeleted = 0 AND b.Nhap = 0
        ORDER BY b.NgayTao DESC;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END
GO
/* 4) SP JOB — nhắc TUẦN tự động (gọi hằng giờ bởi ChuaChiScheduler, guard BaoCaoTuan:Bat).
      Mỗi dự án đang thực hiện + Bat=1: nếu đã tới thời điểm nhắc (thứ/giờ) của TUẦN hiện tại,
      chưa có báo cáo TUẦN tuần này, và chưa có lời nhắc tuần này đang mở → tạo HT_HOATDONG VIEC
      giao người phụ trách (fn_DUAN_BaoCao_NguoiPhuTrach). Chống trùng theo TieuDe tuần.  */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCao_NhacTuan
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @Today date = CAST(@Now AS date);
    -- thứ Hai đầu tuần (độc lập @@DATEFIRST): 0=T2..6=CN
    DECLARE @Dow int = (DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7;
    DECLARE @Monday date = DATEADD(DAY, -@Dow, @Today);
    DECLARE @Label varchar(20) = CAST(DATEPART(ISO_WEEK, @Monday) AS varchar(2)) + '/' + CAST(YEAR(DATEADD(DAY, 3, @Monday)) AS varchar(4));
    DECLARE @TieuDe nvarchar(300) = N'Lập báo cáo tuần ' + @Label;
    DECLARE @HanXuLy datetime = DATEADD(DAY, 6, CAST(@Monday AS datetime));   -- cuối tuần (CN)

    DECLARE @Url0 varchar(200) = '/XuLyCongViec/BaoCaoNhanh?duan=';
    DECLARE @NoiDung nvarchar(500) = N'Dự án chưa có báo cáo nhanh tuần ' + @Label + N' (hạn trước 9h thứ Sáu). Mở «Báo cáo nhanh» để lập báo cáo dự án (kết quả thực hiện, khó khăn, đề xuất, kế hoạch tiếp theo).';
    ;WITH da AS (
        SELECT d.Id AS DuAnId, d.MaDuAn, d.TenDuAn,
               ISNULL(c.ThuNhac, 6) AS ThuNhac, ISNULL(c.GioNhac, 8) AS GioNhac
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ISNULL(c.Bat, 1) = 1
          AND ISNULL(d.TrangThaiDuAnId, 0) <> 6                 -- 6 = Hoàn thành
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)   -- chưa kết thúc
    )
    , ng AS (   -- 11/12/2026 khuya: người nhận = người phụ trách (phân công → quản lý → chủ trì); không có ai → MỌI người có quyền Cập nhật Quản lý dự án
        SELECT da.*, dbo.fn_DUAN_BaoCao_NguoiPhuTrach(da.DuAnId) AS PhuTrach FROM da
    ), nhan AS (
        SELECT ng.*, ng.PhuTrach AS NguoiNhan FROM ng WHERE ng.PhuTrach IS NOT NULL   -- dự án không ai phụ trách: nhắc GỘP ở dưới
    )
    INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
    SELECT 'DUAN_BAOCAO_NHAC', da.DuAnId,
           LEFT(ISNULL(da.MaDuAn + N' · ', N'') + ISNULL(da.TenDuAn, N''), 500),
           @Url0 + LOWER(CAST(da.DuAnId AS varchar(36))),
           'VIEC', @TieuDe, @NoiDung,
           @HanXuLy, da.NguoiNhan, 1, @Now, N'[hệ thống]'
    FROM nhan da
    WHERE 1 = 1
      -- đã tới thời điểm nhắc của tuần này (thứ + giờ cấu hình)
      AND @Now >= DATEADD(HOUR, da.GioNhac, DATEADD(DAY, CASE WHEN da.ThuNhac = 1 THEN 6 ELSE da.ThuNhac - 2 END, CAST(@Monday AS datetime)))
      -- chưa có báo cáo TUẦN tuần này (Loai TUAN hoặc cũ NULL, đã gửi)
      AND NOT EXISTS (
            SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b
            WHERE b.DuAnId = da.DuAnId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
              AND ((ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
                   OR (b.Loai IN ('NGAY', 'THANG', 'DOTXUAT') AND b.NgayTao >= @Monday)))   -- 11/12 khuya: báo cáo dự án mẫu mới (ngày / tháng) gửi trong tuần cũng tính
      -- 11/12/2026 khuya: đã có «Báo cáo nhanh» tuần này (báo cáo khối lượng một công việc bất kỳ của dự án) = đã báo cáo
      AND NOT EXISTS (
            SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
            WHERE c.DuAnId = da.DuAnId AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
      -- chưa có lời nhắc tuần này (của CHÍNH người nhận; chống trùng)
      AND NOT EXISTS (
            SELECT 1 FROM dbo.HT_HOATDONG h
            WHERE h.RefType = 'DUAN_BAOCAO_NHAC' AND h.RefId = da.DuAnId
              AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0
              AND h.TieuDe = @TieuDe AND h.NguoiDuocGiaoId = da.NguoiNhan);

    DECLARE @SoMoi int = @@ROWCOUNT;

    /* 11/12/2026 khuya (chủ dự án «Gộp mỗi người một»): dự án KHÔNG có người phụ trách (không phân công / không quản lý / không chủ trì)
       → MỖI người có quyền Cập nhật QLDA nhận MỘT lời nhắc tuần (RefType DUAN_BAOCAO_NHAC_GOP, RefId = chính người nhận) liệt kê các dự án đó.
       Lần chạy sau cập nhật lại danh sách; khi không còn dự án nào thiếu báo cáo thì tự đóng. */
    DECLARE @Gop TABLE (DuAnId uniqueidentifier, Ten nvarchar(600));
    INSERT @Gop
    SELECT d.Id, ISNULL(d.MaDuAn + N' · ', N'') + ISNULL(d.TenDuAn, N'')
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(c.Bat, 1) = 1 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
      AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)
      AND dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id) IS NULL
      AND @Now >= DATEADD(HOUR, ISNULL(c.GioNhac, 8), DATEADD(DAY, CASE WHEN ISNULL(c.ThuNhac, 6) = 1 THEN 6 ELSE ISNULL(c.ThuNhac, 6) - 2 END, CAST(@Monday AS datetime)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
                        AND ((ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
                             OR (b.Loai IN ('NGAY', 'THANG', 'DOTXUAT') AND b.NgayTao >= @Monday)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = b.CongViecId
                      WHERE cv.DuAnId = d.Id AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday);
    DECLARE @n int = (SELECT COUNT(*) FROM @Gop);
    DECLARE @DsGop nvarchar(max) = (SELECT STRING_AGG(CAST(N'• ' + Ten AS nvarchar(max)), NCHAR(10)) WITHIN GROUP (ORDER BY Ten) FROM @Gop);
    DECLARE @TieuDeGop nvarchar(300) = N'Lập báo cáo tuần ' + @Label + N' — ' + CAST(@n AS nvarchar(10)) + N' dự án chưa có người phụ trách';
    DECLARE @NdGop nvarchar(max) = N'Các dự án chưa có người phụ trách báo cáo (chủ trì / quản lý / người được phân công) và chưa có báo cáo tuần ' + @Label
        + N'. Bạn có quyền Quản lý dự án nên được nhắc: báo cáo nhanh hoặc phân công người báo cáo ở popup Phân công dự án.' + NCHAR(10) + ISNULL(@DsGop, N'');
    IF @n > 0
    BEGIN
        -- cập nhật lời nhắc gộp đang mở của tuần này (danh sách mới)
        UPDATE h SET TieuDe = @TieuDeGop, NoiDung = @NdGop, NgaySua = @Now, NguoiSua = N'[hệ thống]'
        FROM dbo.HT_HOATDONG h
        WHERE h.RefType = 'DUAN_BAOCAO_NHAC_GOP' AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday;
        INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
        SELECT 'DUAN_BAOCAO_NHAC_GOP', q.TaiKhoanId, N'Báo cáo nhanh tuần ' + @Label, '/XuLyCongViec/BaoCaoNhanh', 'VIEC',
               @TieuDeGop, @NdGop, @HanXuLy, q.TaiKhoanId, 1, @Now, N'[hệ thống]'
        FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() q
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_HOATDONG h WHERE h.RefType = 'DUAN_BAOCAO_NHAC_GOP' AND h.RefId = q.TaiKhoanId
                            AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday);
        SET @SoMoi += @@ROWCOUNT;
    END
    ELSE
        UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Các dự án đã có báo cáo tuần.', NgayXong = @Now, NguoiXong = N'[hệ thống]', NgaySua = @Now, NguoiSua = N'[hệ thống]'
        WHERE RefType = 'DUAN_BAOCAO_NHAC_GOP' AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;

    SELECT @SoMoi AS SoNhacMoi, @Label AS Tuan;
END
GO

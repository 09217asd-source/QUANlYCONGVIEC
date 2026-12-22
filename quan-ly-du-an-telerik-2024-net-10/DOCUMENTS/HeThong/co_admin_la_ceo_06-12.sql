/* 06/12/2026 — CHUẨN BỊ CỜ «ADMIN_LA_CEO» (chủ dự án: «Chuẩn bị cờ, chưa tách quyền admin»).
   Mục đích: các SP/function trước đây viết cứng «ceo hoặc admin = toàn quyền» nay hỏi qua MỘT hàm dbo.fn_HT_LaCeo(@u).
   - MỚI  HT_CAUHINH_CHUNG Khoa 'ADMIN_LA_CEO' = {"Bat":true} (chỉ thêm nếu chưa có) → admin VẪN như ceo, hành vi KHÔNG đổi.
   - MỚI  dbo.fn_HT_LaCeo.
   - SỬA  10 đối tượng: chỉ thay biểu thức «ceo/admin» bằng dbo.fn_HT_LaCeo(...) (= 1 / = 0); không đổi logic khác.
   GIỮ NGUYÊN (không phải đặc quyền): dòng loại tài khoản ceo/admin khỏi danh sách nhân sự trong sp_CL_CHAMNHANH, danh sách loại trừ
   sp_ThongKe_SoGioCongNhanVien_TuyChinh, chú thích sp_HOME_GetListLichCongTac / sp_DANGKYLICHCONGTAC_THANHPHAN_GetListPaging,
   fn_HT_UYQUYEN_LaQuanTri (quản trị uỷ quyền = việc hệ thống, admin giữ).
   KHI TÁCH THẬT: UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'{"Bat":false}' WHERE Khoa = 'ADMIN_LA_CEO'; + đổi vai trò admin
   (PHANQUYEN) + C#/FE còn viết cứng — xem DOCUMENTS/ClaudeMemory/co-admin-la-ceo-0612.md.
   md5 (UTF-16LE) TRƯỚC khi sửa:
     fn_CL_CHAMNHANH_Quyen              DEV 703CE4BE7393B9547FCF54B10BA13BB3  PROD 703CE4BE7393B9547FCF54B10BA13BB3  (khớp)
     fn_CL_CHAMNHANH_TtNguoiDuyet       DEV EFC8F3722B26986564EFAEA775F2EF9A  PROD EFC8F3722B26986564EFAEA775F2EF9A  (khớp)
     fn_DUAN_PhanCong_Quyen             DEV 712ED12CD2332D2630D25B9937CE8290  PROD 712ED12CD2332D2630D25B9937CE8290  (khớp)
     sp_CL_CHAMNHANH                    DEV E4EFFE187C47F0EDC92FA3FDC7BEAC19  PROD E4EFFE187C47F0EDC92FA3FDC7BEAC19  (khớp)
     sp_CV_CUOITHANG                    DEV BEEE4E47A90267E6332A9E5A6F2F7F7C  PROD BEEE4E47A90267E6332A9E5A6F2F7F7C  (khớp)
     sp_DUAN_LAODONG                    DEV 42DF7A0E78C20D1A4ADC04A23A3A84CA  PROD 42DF7A0E78C20D1A4ADC04A23A3A84CA  (khớp)
     sp_DUAN_PHANCONG                   DEV EC48DF255EE68AEA082BE5C0D23D45F4  PROD EC48DF255EE68AEA082BE5C0D23D45F4  (khớp)
     sp_HR_ChiPhiNhanCong_Thang         DEV 855208343449870B960815AB01DBCC93  PROD 855208343449870B960815AB01DBCC93  (khớp)
     sp_HR_NhanSu_NgayLamViec_MoKhoa    DEV E8203BB71C798696BA29A3AADE6CAA3E  PROD E8203BB71C798696BA29A3AADE6CAA3E  (khớp)
     sp_TC_VanHanh                      DEV 9DC12AC8A8801B2864A5B2D3828CCFDE  PROD 9DC12AC8A8801B2864A5B2D3828CCFDE  (khớp)
   - DEV: ĐÃ CHẠY 06/12/2026. Kiểm: cờ bật → fn_HT_LaCeo admin=1, ceo=1, hieutc/NULL=0; fn_CL_CHAMNHANH_Quyen(admin)=15, fn_DUAN_PhanCong_Quyen(admin)=3 (như cũ);
     thử tắt trong giao dịch (rollback) → admin=0/0, ceo vẫn 15. md5 SAU (DEV): fn_HT_LaCeo CD6F4A7F… · fn_CL_CHAMNHANH_Quyen ED40E190… ·
     fn_CL_CHAMNHANH_TtNguoiDuyet 77E61670… · fn_DUAN_PhanCong_Quyen 3ED927FD… · sp_CL_CHAMNHANH 4C18BF95… · sp_CV_CUOITHANG 2B2C4D42… ·
     sp_DUAN_LAODONG 5A7E5496… · sp_DUAN_PHANCONG F4E02C14… · sp_HR_ChiPhiNhanCong_Thang 4F7FDBAE… · sp_HR_NhanSu_NgayLamViec_MoKhoa 34A88E6A… · sp_TC_VanHanh AEE0F675…
   - PROD: ĐÃ CHẠY 06/12/2026 (chủ dự án «Chạy lên PROD») bằng co_admin_la_ceo_PROD_06-12.sql (sinh từ DEV lúc chạy, sao lưu _saoluu_co_admin_la_ceo_PROD_truoc_06-12.sql); md5 DEV = PROD 11/11; PROD admin vẫn = ceo (Quyen 15, PhanCong 3).
   - Phục hồi: _saoluu_co_admin_la_ceo_truoc_06-12.sql, rồi DROP FUNCTION dbo.fn_HT_LaCeo; DELETE dbo.HT_CAUHINH_CHUNG WHERE Khoa='ADMIN_LA_CEO'. */
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'ADMIN_LA_CEO')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('ADMIN_LA_CEO', N'{"Bat":true}', N'Tài khoản admin có quyền như ceo trong các SP (dbo.fn_HT_LaCeo). false = tách quyền admin.', 'ceo', GETDATE());
GO
CREATE OR ALTER FUNCTION dbo.fn_HT_LaCeo (@u NVARCHAR(256))
RETURNS BIT
AS
BEGIN
    /* 06/12/2026 — một nơi duy nhất trả lời «tài khoản này có quyền như ceo không».
       ceo → 1. admin → theo cờ HT_CAUHINH_CHUNG 'ADMIN_LA_CEO' ($.Bat, thiếu dòng/thiếu khoá = bật, giữ hành vi cũ). Khác → 0.
       Tách quyền admin sau này: đặt {"Bat":false} (KHÔNG cần sửa lại các SP). */
    DECLARE @t NVARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@u, N''))));
    IF @t = N'ceo' RETURN 1;
    IF @t = N'admin'
        RETURN CASE WHEN ISNULL((SELECT TOP 1 CASE LOWER(JSON_VALUE(GiaTri, '$.Bat')) WHEN 'false' THEN 0 WHEN '0' THEN 0 ELSE 1 END
                                 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'ADMIN_LA_CEO' AND ISJSON(GiaTri) = 1), 1) = 1 THEN 1 ELSE 0 END;
    RETURN 0;
END
GO


/* QUYỀN chấm công nhanh trên 1 dự án — mặt nạ bit: 1 = Xem, 2 = chấm hộ / điểm danh / thẻ (Thêm hoặc Cập nhật), 4 = Duyệt,
   8 = DUYỆT CUỐI (ra chi phí, ghi «Ghi nhận chi phí thực tế dự án») — chỉ ceo / admin hoặc người CEO ủy quyền CÓ TÀI KHOẢN. ceo / admin = 15.
   Người KHÔNG tài khoản ('ns:'): bit 4 chỉ là KIỂM TRA / XÁC NHẬN (không chốt), không bao giờ có bit 8.
   Nguồn quyền: (a) PHÂN QUYỀN CHỨC NĂNG màn «Chấm công chỉnh lý» / «Chấm công NS chỉnh lý» theo vai trò tài khoản (mọi dự án);
                (b) PHÂN CÔNG của CEO (CL_CHAMNHANH_QUANLY) cho người trong ThongTinNhanSu — theo dự án hoặc tất cả dự án.
   @iNguoi = tên tài khoản, hoặc 'ns:<NhanSuId>' cho người quét mã không có tài khoản. @iDuAnId NULL = chỉ phân công «tất cả dự án». */
CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_Quyen (@iNguoi NVARCHAR(100), @iDuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN 0;
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 15;
    DECLARE @ns UNIQUEIDENTIFIER, @vt UNIQUEIDENTIFIER, @m TINYINT = 0;
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE
    BEGIN
        SELECT TOP 1 @vt = VaiTroId, @ns = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
        IF @vt IS NOT NULL
            SELECT @m = @m | MAX(CASE WHEN p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsDuyet = 1 THEN 1 ELSE 0 END)
                           | MAX(CASE WHEN p.IsThem = 1 OR p.IsCapNhat = 1 THEN 2 ELSE 0 END) | MAX(CASE WHEN p.IsDuyet = 1 THEN 4 ELSE 0 END)
            FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @vt AND p.ControllerName IN ('chamcongchinhlycontroller', 'chamcongnhansuchinhlycontroller');
    END
    /* 04/12: CHỈ người được CEO PHÂN CÔNG (CL_CHAMNHANH_QUANLY: từng dự án hoặc tất cả dự án) mới thấy dự án.
       Phân quyền chức năng (PHANQUYEN) chỉ quyết định thao tác (chấm hộ / duyệt) trên dự án đã được phân công. */
    IF @ns IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1
                                    AND (@iDuAnId IS NULL OR q.DuAnId IS NULL OR q.DuAnId = @iDuAnId)) RETURN 0;
    SELECT @m = ISNULL(@m, 0) | ISNULL(MAX(CASE WHEN q.Quyen & 2 = 2 THEN 3 ELSE 1 END), 0) | ISNULL(MAX(q.Quyen & 4), 0)
              | CASE WHEN @u LIKE N'ns:%' THEN 0 ELSE ISNULL(MAX(q.Quyen & 8), 0) END
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = @iDuAnId OR @iDuAnId IS NULL);
    RETURN ISNULL(@m, 0);
END
GO


CREATE OR ALTER FUNCTION dbo.fn_CL_CHAMNHANH_TtNguoiDuyet (@iNguoi NVARCHAR(256), @iDuAnId UNIQUEIDENTIFIER)
RETURNS NVARCHAR(400)
AS
BEGIN
    DECLARE @u NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' RETURN NULL;
    DECLARE @ns UNIQUEIDENTIFIER, @tk UNIQUEIDENTIFIER, @ten NVARCHAR(200), @cv NVARCHAR(200), @pb NVARCHAR(200), @sdt VARCHAR(20), @vt NVARCHAR(200);
    IF @u LIKE N'ns:%' SET @ns = TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36));
    ELSE SELECT TOP 1 @tk = a.Id, @ns = a.NhanSuId, @ten = NULLIF(LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))), N''), @sdt = dbo.fn_CL_CHAMNHANH_SoDT(a.SoDienThoai),
                      @pb = (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = a.PhongBanId)
         FROM dbo.TAIKHOAN a WHERE a.UserName = @u ORDER BY ISNULL(a.IsDeleted, 0);
    IF @ns IS NOT NULL
        SELECT @ten = ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), @ten), @cv = c.TenChucVu,
               @pb = ISNULL((SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = t.PhongBanId), @pb),
               @sdt = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), @sdt)
        FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_CHUCVU c ON c.Id = t.ChucVuId WHERE t.Id = @ns;
    SET @vt = CASE
        WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN N'CEO / quản trị'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId)
            THEN N'Quản lý chấm công dự án' + (SELECT TOP 1 CASE WHEN q.Quyen & 8 = 8 AND @u NOT LIKE N'ns:%' THEN N' (duyệt cuối)' WHEN q.Quyen & 4 = 4 THEN N' (duyệt)' ELSE N'' END
                                               + N', giao ' + CONVERT(VARCHAR(5), q.NgayCap, 103) + N' bởi ' + ISNULL(q.NguoiCap, N'?')
                                               FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId = @iDuAnId ORDER BY q.NgayCap DESC)
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @ns AND q.TrangThai = 1 AND q.DuAnId IS NULL) THEN N'Quản lý chấm công mọi dự án'
        WHEN @tk IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND d.NguoiChuTriId = @tk) THEN N'Chủ trì dự án'
        ELSE NULL END;
    RETURN NULLIF(CONCAT_WS(N' · ', ISNULL(@ten, @u) + CASE WHEN @u LIKE N'ns:%' THEN N' (quét mã)' WHEN @ten IS NOT NULL AND @ten <> @u THEN N' (' + @u + N')' ELSE N'' END,
                            @cv, @pb, @vt, CASE WHEN LEN(@sdt) >= 9 THEN N'SĐT ' + @sdt END), N'');
END
GO


/* Quyền một tài khoản trên một dự án: 1 = phân công được · 2 = giao lại quyền phân công được (ceo/admin = 3) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_PhanCong_Quyen (@u NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 3;
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL RETURN 0;
    DECLARE @q TINYINT = 0;
    IF @DuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @Tk) SET @q = 1;
    SELECT @q = @q | MAX(CASE WHEN DuocCapLai = 1 THEN 3 ELSE 1 END)
    FROM dbo.DUAN_PHANCONG_QUYEN
    WHERE TaiKhoanId = @Tk AND TrangThai = 1 AND (DenNgay IS NULL OR DenNgay >= CAST(GETDATE() AS DATE))
      AND (DuAnId IS NULL OR DuAnId = @DuAnId);
    RETURN ISNULL(@q, 0);
END
GO


/* 06/12/2026 — ĐỢT 2 nút «Zalo»: thêm cột SDT (số đầy đủ) cạnh SDT3 ở pq-ds / pq-tim (Phân công người quản lý chấm công — chỉ ceo / uỷ quyền)
   và theo-doi Kieu=dangky (Theo dõi người đăng ký — chặn ns:). Bản này = định nghĩa DEV/PROD lúc 06/12 (md5 c8c6469aa49a31a211cae2881c97b2a0) + 3 cột.
   ĐÃ CHẠY: DEV 06/12. PROD: CHƯA (chỉ khi chủ dự án nói «chạy PROD»).
   PHỤC HỒI: chạy lại chamnhanh_sdt_zalo_06-12.sql (đợt 1). */
/* 06/12/2026 — NÚT «ZALO» CÁ NHÂN Ở DANH SÁCH NHÂN SỰ CHẤM CÔNG DỰ ÁN (TichHop_Zalo_06-12.md, mục 16c)
   sp_CL_CHAMNHANH: thêm cột SDT (chuẩn hoá fn_CL_CHAMNHANH_SoDT) vào 3 danh sách ds (chấm hộ) · dd-ds (điểm danh) · the-ds (thẻ QR)
   — CHỈ khi người gọi là tài khoản đăng nhập (@u không bắt đầu 'ns:'), trang QR công khai / tổ trưởng quét mã vẫn không thấy số.
   Bản này = định nghĩa DEV lúc 06/12 (md5 DEV = PROD 778865254471a02ee41d1a4ec5740052) + 3 dòng «AS SDT». Không đổi logic khác.
   ĐÃ CHẠY: DEV 06/12, PROD 06/12 (md5 c8c6469a…).
   PHỤC HỒI: chạy lại bản sao lưu _saoluu_sp_CL_CHAMNHANH_truoc_sdt_zalo_06-12.sql (cùng thư mục). */
/* CỔNG JSON: @iNguoi = tài khoản đăng nhập (trống = trang công khai). Lệnh:
   CÔNG KHAI (chỉ bằng token):  qr-xem | qr-cham | qr-khai           (Token = thẻ QR cá nhân, hoặc ThietBi = điện thoại đã khoá + Hash)
                                diem-xem | diem-tim | diem-kichhoat | diem-dangky   (Diem = QR điểm chấm công dự án)
   CÁ NHÂN (tài khoản):         toi | toi-cham | toi-khai
   NGƯỜI CÓ THẨM QUYỀN:         duan | ds | cham | vitri | the-ds | the-cap | the-thuhoi | diem-the | log
                                dd-ds | dd-luu (điểm danh nhanh cả tổ) | tk-ds | tk-ct (chứng từ tự khai) | tk-duyet | tk-tuchoi (duyệt tự chấm / tự khai)
                                dk-ds | dk-anh | dk-duyet | dk-tuchoi (nhân sự mới đăng ký) | tb-go (gỡ khoá điện thoại) */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH
    @iLenh    VARCHAR(30),
    @iJson    NVARCHAR(MAX) = NULL,
    @iNguoi   NVARCHAR(100) = NULL,
    @iIP      VARCHAR(64) = NULL,
    @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    DECLARE @CaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CaId'));
    DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
    DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')));
    IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
    SET @iIP = LEFT(@iIP, 64); SET @iThietBi = LEFT(@iThietBi, 400);
    IF @CaId IS NULL SELECT TOP 1 @CaId = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @Hash VARCHAR(64) = LEFT(LOWER(ISNULL(JSON_VALUE(@j, '$.Hash'), '')), 64);

    /* =============================== CÔNG KHAI =============================== */
    IF @iLenh LIKE 'qr-%' OR (@iLenh LIKE 'diem-%' AND @iLenh <> 'diem-the') OR @iLenh LIKE 'ql-%'   -- ql-*: người quản lý được CEO phân công, quét mã (không tài khoản)
    BEGIN
        -- chặn dò mã: IP có ≥ 10 lần mã sai / tra cứu sai trong 10 phút
        IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                 AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM')) >= 10
            THROW 51301, N'Thao tác quá nhiều lần. Vui lòng thử lại sau ít phút.', 1;
        DECLARE @tok VARCHAR(64), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER, @Lech BIT = 0, @Cach VARCHAR(10) = 'QR';
        DECLARE @DiemId UNIQUEIDENTIFIER, @DaDiem UNIQUEIDENTIFIER;
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @iLenh LIKE 'diem-%' OR (@iLenh LIKE 'ql-%' AND @tok <> '')
        BEGIN
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%' SELECT @DiemId = Id, @DaDiem = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'DIEM';
            IF @DiemId IS NULL
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', N'Mã điểm chấm công không hợp lệ', @iIP, @iThietBi, @u);
                THROW 51307, N'Mã QR điểm chấm công không hợp lệ hoặc đã đổi. Hỏi tổ trưởng mã mới.', 1;
            END
            SET @Cach = 'DIEM';
        END
        -- danh tính: thẻ QR cá nhân (Token) hoặc điện thoại đã khoá (ThietBi)
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), ''))));
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId,
                       @Lech = CASE WHEN ISNULL(HardwareHash, '') <> '' AND HardwareHash <> @Hash THEN 1 ELSE 0 END
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
            IF @TheId IS NOT NULL AND @Cach = 'QR' SET @Cach = 'DIEM';
        END
        IF @DaDiem IS NOT NULL SET @DaQ = @DaDiem;   -- quét QR điểm của dự án nào thì chấm vào dự án đó
        -- CHỐNG CHẤM HỘ: điện thoại này (mã phần cứng) đã chấm / kích hoạt cho NGƯỜI KHÁC trong 12 giờ qua → chặn
        IF @iLenh LIKE '%cham' AND @NsQ IS NOT NULL AND @Hash <> '' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.HardwareHash = @Hash
                     AND x.NhanSuId <> @NsQ AND ISNULL(x.LanDungCuoi, x.NgayCap) > DATEADD(HOUR, -12, GETDATE()))
            THROW 51338, N'Điện thoại này vừa chấm công cho người khác trong 12 giờ qua. Mỗi người chấm bằng điện thoại của mình — nhờ tổ trưởng chấm hộ nếu hết pin / hỏng máy.', 1;
        -- người quản lý (đang đăng nhập, có phân quyền) quét mã chung: kèm lối mở Điểm danh / Duyệt của dự án này
        --   (có tài khoản đang đăng nhập → mở popup hệ thống; không tài khoản nhưng được CEO phân công → mở quản lý ngay trên trang quét mã)
        DECLARE @QL TINYINT = CASE WHEN @DaDiem IS NULL THEN 0 WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaDiem)
                                   WHEN @NsQ IS NOT NULL AND @TheId IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaDiem) ELSE 0 END;
        DECLARE @ThemQL NVARCHAR(MAX) = CASE WHEN @QL > 0 THEN (SELECT @QL AS QuanLy, LOWER(CAST(@DaDiem AS VARCHAR(36))) AS DuAnId, CASE WHEN @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        IF @TheId IS NOT NULL AND @DkQ IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ AND TrangThai IN (0, 3) AND DuAnId = @DaQ)
            SELECT @TheId = NULL, @DkQ = NULL;
        -- điện thoại của người đã bị TỪ CHỐI tham gia: báo lý do mỗi lần quét (không cho chấm, không đăng ký lại)
        IF @TheId IS NULL AND LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
        BEGIN
            DECLARE @TcTen NVARCHAR(200), @TcLyDo NVARCHAR(300), @TcDa UNIQUEIDENTIFIER, @TcLuc DATETIME;
            SELECT TOP 1 @TcTen = k.HoTen, @TcLyDo = k.LyDo, @TcDa = k.DuAnId, @TcLuc = k.NgayDuyet
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
            WHERE x.Token = @tok AND x.Loai = 'THIETBI' AND k.TrangThai = 9 AND (@DaDiem IS NULL OR k.DuAnId = @DaDiem);
            IF @TcTen IS NOT NULL
            BEGIN
                SELECT (SELECT 1 AS TuChoi, @TcTen AS HoTen, @TcLyDo AS LyDo, CONVERT(VARCHAR(10), @TcLuc, 103) AS Ngay, d.TenDuAn, d.MaDuAn
                        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @TcDa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
        END
        IF @TheId IS NOT NULL AND @NsQ IS NOT NULL AND @DaDiem IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsQ)
           AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaQ) = 0
            THROW 51308, N'Bạn chưa có trong danh sách nhân lực của dự án này. Liên hệ tổ trưởng.', 1;

        /* ---- NGƯỜI QUẢN LÝ KHÔNG TÀI KHOẢN (CEO phân công) — điện thoại đã khoá với hồ sơ: dùng lệnh quản lý của dự án theo đúng quyền được giao ---- */
        IF @iLenh LIKE 'ql-%'
        BEGIN
            IF @TheId IS NULL OR @NsQ IS NULL THROW 51380, N'Điện thoại chưa xác nhận người quản lý — quét mã dự án và xác nhận SĐT + 4 số cuối CCCD trước.', 1;
            SET @iLenh = SUBSTRING(@iLenh, 4, 30);
            IF @iLenh NOT IN ('duan', 'tq', 'dd-ds', 'dd-luu', 'ds', 'cham', 'vitri', 'tk-ds', 'tk-ct', 'tk-duyet', 'tk-tuchoi', 'dk-ds', 'dk-anh', 'dk-duyet', 'dk-tuchoi', 'anh-ngay', 'anh-log', 'anh-bat', 'log', 'hau-kiem', 'chot-ds')
                THROW 51319, N'Lệnh không hợp lệ.', 1;
            SET @u = N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36)));
            IF @DuAnId IS NULL SET @DuAnId = @DaDiem;
            GOTO CanTaiKhoan;
        END

        /* ---- QR điểm: chưa định danh → trả danh sách tổ trưởng cho bước đăng ký ---- */
        IF @iLenh = 'diem-xem' AND @TheId IS NULL
        BEGIN
            SELECT (SELECT 1 AS CanDinhDanh, d.TenDuAn, d.MaDuAn, JSON_QUERY(@ThemQL) AS Them,
                           JSON_QUERY(ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                                              WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE dd.Id = @DaQ
                                              ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]')) AS ToTruong
                    FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---- LUỒNG 1: tra SĐT + 4 số cuối CCCD (định danh kép) ---- */
        IF @iLenh IN ('diem-tim', 'diem-kichhoat')
        BEGIN
            DECLARE @Sdt VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @C4 VARCHAR(4) = RIGHT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.CCCD4'), ''))), 4);
            IF @Sdt IS NULL OR LEN(@Sdt) < 9 OR LEN(@C4) <> 4 THROW 51330, N'Nhập đủ số điện thoại và 4 số cuối CCCD.', 1;
            DECLARE @NsT UNIQUEIDENTIFIER, @SoKhop INT;
            -- khớp cả hai; nhiều hồ sơ khớp thì ưu tiên người có trong nhân lực dự án này
            DECLARE @khop TABLE (Id UNIQUEIDENTIFIER, TrongDA BIT);
            INSERT @khop SELECT t.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                                             OR dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DaQ) > 0
                                             OR dbo.fn_CL_CHAMNHANH_TkCongTy(t.Id) IS NOT NULL THEN 1 ELSE 0 END   -- nhân viên công ty: quét mã mọi dự án
            FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) = @Sdt AND RIGHT(LTRIM(RTRIM(t.CCCD)), 4) = @C4;
            IF (SELECT COUNT(*) FROM @khop WHERE TrongDA = 1) >= 1 DELETE @khop WHERE TrongDA = 0;
            SELECT @SoKhop = COUNT(*), @NsT = MAX(CAST(Id AS VARCHAR(36))) FROM @khop;
            IF ISNULL(@SoKhop, 0) = 0
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, IP, ThietBi) VALUES ('DIEM', 'TUCHOI', N'Tra cứu: không khớp SĐT ' + RIGHT(@Sdt, 3), @DaQ, @iIP, @iThietBi);
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE SDT = @Sdt AND TrangThai IN (0, 3)) THROW 51331, N'Số điện thoại này đã đăng ký và đang chờ tổ trưởng duyệt.', 1;
                IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @Sdt)
                    THROW 51332, N'Số điện thoại và 4 số cuối CCCD không khớp hồ sơ.', 1;
                SELECT (SELECT 1 AS ChuaCo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            IF @SoKhop > 1 THROW 51333, N'Có nhiều hồ sơ trùng thông tin. Liên hệ tổ trưởng.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsT) AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) = 0
               AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsT) IS NULL
                THROW 51334, N'Hồ sơ của bạn chưa được phân vào dự án này. Liên hệ tổ trưởng.', 1;
            -- đổi điện thoại / xoá lịch sử trình duyệt: KHÔNG chặn — cho kích hoạt lại, gắn cờ «Đổi thiết bị» để tổ trưởng kiểm tra 1 lần
            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT) THEN 1 ELSE 0 END;
            -- chống chấm hộ: điện thoại này vừa dùng cho người khác trong 12 giờ
            IF @Hash <> '' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.HardwareHash = @Hash AND x.NhanSuId <> @NsT
                                       AND ISNULL(x.LanDungCuoi, x.NgayCap) > DATEADD(HOUR, -12, GETDATE()))
                THROW 51338, N'Điện thoại này vừa dùng chấm công cho người khác trong 12 giờ qua. Mỗi người dùng điện thoại của mình.', 1;
            IF @iLenh = 'diem-tim'
            BEGIN
                SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, (SELECT TOP 1 nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id) AS VaiTro, d.TenDuAn, d.MaDuAn FROM dbo.THONGTINNHANSU t, dbo.DUAN_QUANLYDUAN d WHERE t.Id = @NsT AND d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            -- xác nhận + ảnh chân dung gốc → khoá vào điện thoại này
            DECLARE @j2 VARCHAR(MAX) = (SELECT AnhMat FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat'));   -- JSON_VALUE cắt ở 4000 ký tự
            DECLARE @AnhMat VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@j2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhMat) < 3000 SET @AnhMat = NULL;   -- kích hoạt nhanh: không bắt chụp ảnh (mỗi lượt chấm đã chụp ảnh tại chỗ)
            IF DATALENGTH(@AnhMat) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @TokTB VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @TbMoi UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            IF @DoiTB = 1 UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'doi-thiet-bi', LyDoThuHoi = N'Kích hoạt lại trên điện thoại khác'
                          WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, NhanSuId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbMoi, 'THIETBI', @NsT, @DaQ, @TokTB, N'tu-kich-hoat', NULLIF(@Hash, ''), @Sdt);
            IF @AnhMat IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, Data) VALUES ('CHANDUNG', @NsT, @TbMoi, @AnhMat);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, CanhBao)
            VALUES ('DIEM', 'OK', CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị: kích hoạt lại (SĐT + CCCD)' ELSE N'Kích hoạt điện thoại (định danh SĐT + CCCD)' END, @NsT, @DaQ, @TbMoi, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị' END);
            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsT) + N' ĐỔI THIẾT BỊ (kích hoạt lại trên điện thoại khác) — kiểm tra lại 1 lần';
                EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkTB, @u;
            END
            DECLARE @QL1 TINYINT = CASE WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaQ) ELSE dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) END;
            DECLARE @Them1 NVARCHAR(MAX) = (SELECT @TokTB AS ThietBi, NULLIF(@QL1, 0) AS QuanLy, CASE WHEN @QL1 > 0 THEN LOWER(CAST(@DaQ AS VARCHAR(36))) END AS DuAnId,
                                                   CASE WHEN @QL1 > 0 AND @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', @NsT, NULL, @DaQ, @TbMoi, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them1;
            RETURN;
        END

        /* ---- LUỒNG 2: đăng ký nhân sự mới (tạm duyệt) ---- */
        IF @iLenh = 'diem-dangky'
        BEGIN
            DECLARE @HoTenDk NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdtDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CccdDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @ToTr UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HoTenDk) < 4 OR CHARINDEX(N' ', @HoTenDk) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdtDk IS NULL OR LEN(@SdtDk) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CccdDk IS NULL OR LEN(@CccdDk) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF @ToTr IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ToTr AND ISNULL(IsDeleted, 0) = 0) THROW 51343, N'Tổ trưởng không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdtDk OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CccdDk))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai IN (0, 3) AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã đăng ký, đang chờ duyệt.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai = 9 AND DuAnId = @DaQ AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51348, N'Đăng ký với số điện thoại / CCCD này đã bị từ chối tham gia dự án. Liên hệ tổ trưởng nếu có nhầm lẫn.', 1;
            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= 5
                THROW 51346, N'Thiết bị này đăng ký quá nhiều lần. Thử lại sau.', 1;
            DECLARE @b1 VARCHAR(MAX), @b2 VARCHAR(MAX);
            SELECT @b1 = AnhMat, @b2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b1"))', 'VARBINARY(MAX)'),
                    @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b2"))', 'VARBINARY(MAX)');
            IF ISNULL(DATALENGTH(@AnhM), 0) < 3000 OR ISNULL(DATALENGTH(@AnhC), 0) < 3000 THROW 51347, N'Cần chụp ảnh mặt trước CCCD và ảnh chân dung.', 1;
            IF DATALENGTH(@AnhM) > 1500000 OR DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @DkMoi UNIQUEIDENTIFIER = NEWID(), @TbDk UNIQUEIDENTIFIER = NEWID(), @TokDk VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
            BEGIN TRAN;
            INSERT dbo.CL_CHAMNHANH_DANGKY (Id, DuAnId, HoTen, SDT, CCCD, ToTruongId, IP, ThietBi, MaXacNhan, LAT, LON, DoChinhXacM)
            VALUES (@DkMoi, @DaQ, @HoTenDk, @SdtDk, @CccdDk, @ToTr, @iIP, @iThietBi, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @Lat, @Lon, @DoCX);
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DangKyId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbDk, 'THIETBI', @DkMoi, @DaQ, @TokDk, N'tu-dang-ky', NULLIF(@Hash, ''), @SdtDk);
            INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkMoi, @TbDk, @AnhM), ('CCCD', @DkMoi, @TbDk, @AnhC);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, KhoangCachM)
            VALUES ('DIEM', 'OK', N'Đăng ký nhân sự mới (tạm duyệt)', @DkMoi, @DaQ, @TbDk, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), @Lat, @Lon));
            COMMIT;
            DECLARE @SkDk NVARCHAR(300) = N'Nhân sự mới đăng ký: ' + @HoTenDk + N' (SĐT ' + @SdtDk + N') — cần đối chiếu ảnh CCCD';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkDk, @u, @ToTr, 1;
            DECLARE @Them2 NVARCHAR(MAX) = (SELECT @TokDk AS ThietBi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkMoi, @DaQ, @TbDk, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them2;
            RETURN;
        END

        /* ---- người đăng ký SỬA LẠI đăng ký bị trả về (hoặc đang chờ) — chỉ bằng điện thoại đã khoá với đăng ký đó ---- */
        IF @iLenh = 'diem-sua'
        BEGIN
            IF @TheId IS NULL OR @DkQ IS NULL THROW 51349, N'Không tìm thấy đăng ký trên điện thoại này.', 1;
            DECLARE @HtS NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CcS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @TtS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HtS) < 4 OR CHARINDEX(N' ', @HtS) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdS IS NULL OR LEN(@SdS) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CcS IS NULL OR LEN(@CcS) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdS OR dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcS))
                THROW 51344, N'Số điện thoại hoặc CCCD đã có trên hệ thống — dùng «Xác nhận hồ sơ» thay vì đăng ký mới.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id <> @DkQ AND TrangThai IN (0, 3) AND (SDT = @SdS OR CCCD = @CcS))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã có đăng ký khác đang chờ duyệt.', 1;
            DECLARE @s1 VARCHAR(MAX), @s2 VARCHAR(MAX);
            SELECT @s1 = AnhMat, @s2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s1"))', 'VARBINARY(MAX)'),
                    @AnhC2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhM2) > 1500000 OR DATALENGTH(@AnhC2) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            BEGIN TRAN;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET HoTen = @HtS, SDT = @SdS, CCCD = @CcS, ToTruongId = ISNULL(@TtS, ToTruongId), TrangThai = 0, LyDo = NULL, NguoiDuyet = NULL, NgayDuyet = NULL,
                   LAT = ISNULL(@Lat, LAT), LON = ISNULL(@Lon, LON), DoChinhXacM = CASE WHEN @Lat IS NULL THEN DoChinhXacM ELSE @DoCX END,
                   MaXacNhan = ISNULL(MaXacNhan, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)))
            WHERE Id = @DkQ;
            IF DATALENGTH(@AnhM2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CHANDUNG'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkQ, @TheId, @AnhM2); END
            IF DATALENGTH(@AnhC2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CCCD'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CCCD', @DkQ, @TheId, @AnhC2); END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi) VALUES ('DIEM', 'OK', N'Sửa và gửi lại đăng ký', @DkQ, @DaQ, @TheId, @HomNay, @iIP, @iThietBi);
            COMMIT;
            DECLARE @SkS NVARCHAR(300) = N'Nhân sự mới gửi lại đăng ký đã sửa: ' + @HtS + N' (SĐT ' + @SdS + N')';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkS, @u, @TtS, 1;
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkQ, @DaQ, @TheId, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @ThemQL;
            RETURN;
        END

        IF @TheId IS NULL
        BEGIN
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES (@Cach, 'TUCHOI', N'Thẻ / thiết bị không hợp lệ hoặc đã thu hồi', @iIP, @iThietBi, @u);
            THROW 51302, N'Thẻ chấm công không hợp lệ hoặc đã bị thu hồi. Liên hệ tổ trưởng để cấp lại.', 1;
        END
        DECLARE @Mode VARCHAR(10) = CASE WHEN @iLenh IN ('qr-cham', 'diem-cham') THEN 'cham' WHEN @iLenh IN ('qr-khai', 'diem-khai') THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        RETURN;
    END

    /* =============================== CẦN TÀI KHOẢN (hoặc người quản lý quét mã: @u = 'ns:<NhanSuId>') =============================== */
    CanTaiKhoan:
    IF @u IS NULL THROW 51310, N'Vui lòng đăng nhập.', 1;

    /* ---------- cá nhân có tài khoản: bảng chấm công của mình + tự chấm / tự khai ---------- */
    IF @iLenh IN ('toi', 'toi-cham', 'toi-khai')
    BEGIN
        DECLARE @NsTk UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @NsTk IS NULL THROW 51350, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
        DECLARE @dsDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @dsDa SELECT DISTINCT n.DuAnId FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
        UNION SELECT n.DuAnId FROM dbo.HR_NHANSU_DUAN n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
              AND ISNULL(n.TuNgay, '1900-01-01') <= @HomNay AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay;
        -- nhân viên công ty: chấm ở dự án vừa quét mã dù không có trong nhân lực dự án
        IF @DuAnId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsTk) IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
            INSERT @dsDa SELECT @DuAnId WHERE NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId);
        IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId)
            SET @DuAnId = (SELECT TOP 1 x.Id FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY dbo.fn_CL_BM12_LaSoHoa(d.Id) DESC, d.MaDuAn);
        IF @DuAnId IS NULL THROW 51351, N'Bạn chưa thuộc dự án số hoá – chỉnh lý nào.', 1;
        DECLARE @ThemTk NVARCHAR(MAX) = (SELECT JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY d.MaDuAn FOR JSON PATH)) AS DuAn,
                                                CAST(@DuAnId AS VARCHAR(36)) AS DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ModeTk VARCHAR(10) = CASE @iLenh WHEN 'toi-cham' THEN 'cham' WHEN 'toi-khai' THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @ModeTk, @NsTk, NULL, @DuAnId, NULL, 'TK', @u, @iIP, @iThietBi, @j, 0, @ThemTk;
        RETURN;
    END

    /* ---------- 05/12: BẢNG CÔNG THÁNG (đợt 3) — bc-thang · bc-sua · bc-chot · bc-mokhoa ----------
       Phạm vi như «Hôm nay»: ceo / quản trị / quyền xem «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (nhiều cấp).
       Chốt 3 cấp: 1 trưởng phòng (người quản lý của người đó) · 2 kế toán (quyền Duyệt / Cập nhật «Quản lý chấm công») · 3 ceo (khoá). Sửa tay ngày (có lý do) → bỏ duyệt dòng đó, ghi nhật ký. */
    /* 05/12 đợt 4: CHI PHÍ NHÂN CÔNG TẠM TÍNH (chỉ đọc) — quyền kiểm trong sp_HR_ChiPhiNhanCong_Thang (ceo / quyền xem Lương hoặc Dashboard tài chính) */
    /* 05/12 đợt 5: VẬN HÀNH THÁNG — chi phí chung công ty + nhập doanh thu nhanh (quyền kiểm trong sp_TC_VanHanh: ceo / Dashboard tài chính / Lương) */
    IF @iLenh LIKE 'vh-%'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        EXEC dbo.sp_TC_VanHanh @iLenh, @j, @u;
        RETURN;
    END
    IF @iLenh = 'bc-chiphi'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThCp DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        EXEC dbo.sp_HR_ChiPhiNhanCong_Thang @ThCp, @u;
        RETURN;
    END
    IF @iLenh IN ('bc-thang', 'bc-sua', 'bc-chot', 'bc-mokhoa')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkC3 UNIQUEIDENTIFIER, @VtC3 UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC3 = Id, @VtC3 = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @LaCeo3 BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @LaKt3 BIT = CASE WHEN @LaCeo3 = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtC3 AND p.ControllerName = 'quanlychamcongcontroller' AND (p.IsDuyet = 1 OR p.IsCapNhat = 1)) THEN 1 ELSE 0 END;
        DECLARE @XemHet3 BIT = CASE WHEN @LaKt3 = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtC3 AND p.ControllerName = 'quanlychamcongcontroller' AND p.IsXem = 1) THEN 1 ELSE 0 END;
        DECLARE @Th3 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @Th3 = DATEFROMPARTS(YEAR(@Th3), MONTH(@Th3), 1);
        DECLARE @Th3b DATE = EOMONTH(@Th3);
        -- người trong phạm vi (NV công ty, có làm trong tháng, thuộc diện chấm công)
        DECLARE @Pv3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, LaCapDuoi BIT);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkC3 AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv3
        SELECT a.Id, CASE WHEN a.Id IN (SELECT Id FROM cap) THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Th3, @Th3b) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@XemHet3 = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        IF NOT EXISTS (SELECT 1 FROM @Pv3) THROW 51381, N'Bạn chưa quản lý nhân viên công ty nào (không có cấp dưới, không có quyền xem «Quản lý chấm công»).', 1;
        DECLARE @Ids3 NVARCHAR(MAX);

        IF @iLenh = 'bc-sua'
        BEGIN
            DECLARE @TkS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')), @NgS DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')),
                    @MaS VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Ma'), '')), @LyS NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF NOT EXISTS (SELECT 1 FROM @Pv3 WHERE TkId = @TkS) THROW 51382, N'Người này không thuộc phạm vi bạn quản lý.', 1;
            IF @TkS = @TkC3 AND @LaCeo3 = 0 THROW 51383, N'Không tự sửa công của mình — gửi đơn bổ sung công.', 1;
            IF @LaKt3 = 0 AND dbo.fn_HR_LaQuanLyCua(@u, @TkS) = 0 THROW 51384, N'Chỉ người quản lý trực tiếp / kế toán / ceo được sửa.', 1;
            IF @NgS IS NULL OR @NgS < @Th3 OR @NgS > @Th3b THROW 51385, N'Ngày không thuộc tháng đang xem.', 1;
            IF @MaS NOT IN ('X', 'NP', 'KL', 'WFH', 'CT', 'V', 'BO') THROW 51386, N'Mã không hợp lệ (X đủ công · NP nghỉ phép · KL không lương · WFH tại nhà · CT công tác · V vắng · BO bỏ sửa tay).', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai = 3) THROW 51387, N'Tháng của người này đã ceo chốt (khoá) — cần ceo mở khoá.', 1;
            IF @MaS <> 'BO' AND LEN(@LyS) < 5 THROW 51389, N'Ghi rõ lý do sửa (ít nhất 5 ký tự).', 1;
            UPDATE dbo.HR_CONG_THANG_SUA SET DaHuy = 1, NguoiHuy = @u, NgayHuy = GETDATE() WHERE TaiKhoanId = @TkS AND Ngay = @NgS AND DaHuy = 0;
            IF @MaS <> 'BO' INSERT dbo.HR_CONG_THANG_SUA (TaiKhoanId, Ngay, Ma, LyDo, NguoiSua) VALUES (@TkS, @NgS, @MaS, @LyS, @u);
            UPDATE dbo.HR_CONG_THANG SET TrangThai = 0, NguoiDuyet1 = NULL, NgayDuyet1 = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai IN (1, 2);
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi) VALUES (@Th3, @TkS, 'SUA', CONVERT(VARCHAR(10), @NgS, 103) + N' → ' + @MaS + ISNULL(N': ' + NULLIF(@LyS, N''), N''), @u);
            SET @Ids3 = (SELECT JSON_QUERY('["' + CAST(@TkS AS VARCHAR(36)) + '"]'));
            EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh IN ('bc-chot', 'bc-mokhoa')
        BEGIN
            DECLARE @Chon3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @Chon3 SELECT TkId FROM @Pv3;
            ELSE INSERT @Chon3 SELECT DISTINCT p.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Pv3 p ON p.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
            DECLARE @SoC3 INT = 0;
            IF @iLenh = 'bc-mokhoa'
            BEGIN
                IF @LaCeo3 = 0 THROW 51379, N'Chỉ ceo mở khoá bảng công đã chốt.', 1;
                UPDATE c SET TrangThai = 0, NguoiChot = NULL, NgayChot = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL, NguoiDuyet1 = NULL, NgayDuyet1 = NULL
                FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai > 0;
                SET @SoC3 = @@ROWCOUNT;
                INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, 'MOKHOA', CAST(@SoC3 AS NVARCHAR(10)) + N' người — ' + ISNULL(LEFT(JSON_VALUE(@j, '$.LyDo'), 300), N''), @u);
                SELECT (SELECT @SoC3 AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            -- tổng hợp lại trước khi chốt (dòng tạm tính lấy số mới nhất)
            SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Chon3);
            IF @Ids3 IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            IF @LaCeo3 = 1
                UPDATE c SET TrangThai = 3, NguoiChot = @u, NgayChot = GETDATE(), LechSauChot = 0 FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 3;
            ELSE IF @LaKt3 = 1
                UPDATE c SET TrangThai = 2, NguoiDuyet2 = @u, NgayDuyet2 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 2 AND c.TaiKhoanId <> @TkC3;
            ELSE
                UPDATE c SET TrangThai = 1, NguoiDuyet1 = @u, NgayDuyet1 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId
                WHERE c.Thang = @Th3 AND c.TrangThai = 0 AND c.TaiKhoanId <> @TkC3 AND dbo.fn_HR_LaQuanLyCua(@u, c.TaiKhoanId) = 1;
            SET @SoC3 = @@ROWCOUNT;
            INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, CASE WHEN @LaCeo3 = 1 THEN 'CHOT' WHEN @LaKt3 = 1 THEN 'DUYET_KT' ELSE 'DUYET_TP' END, CAST(@SoC3 AS NVARCHAR(10)) + N' người', @u);
            SELECT (SELECT @SoC3 AS SoXuLy, CASE WHEN @LaCeo3 = 1 THEN 3 WHEN @LaKt3 = 1 THEN 2 ELSE 1 END AS Cap FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- bc-thang: tổng hợp lại dòng tạm tính rồi trả bảng
        SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Pv3);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.KhongTongHop')), 0) = 0 EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
        SELECT (SELECT CONVERT(VARCHAR(7), @Th3, 126) AS Thang, @LaCeo3 AS LaCeo, @LaKt3 AS LaKeToan,
                       CASE WHEN @LaCeo3 = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtC3 AND p.IsXem = 1 AND p.ControllerName IN ('payrollcontroller', 'dashboardtaichinhcontroller')) THEN 1 ELSE 0 END AS XemChiPhi,
                       (SELECT TOP 1 CongChuan FROM dbo.HR_CONG_THANG WHERE Thang = @Th3) AS CongChuan,
                       JSON_QUERY(ISNULL((SELECT CAST(c.TaiKhoanId AS VARCHAR(36)) AS TkId, c.HoTen, c.PhongBan, c.CongChuan, c.NgayCong, c.GioCong, c.GioOT, c.SoMuon, c.PhutMuon, c.ThieuRa, c.Vang,
                                                 c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac, c.TrangThai, c.LechSauChot, c.NguoiDuyet1, c.NguoiDuyet2, c.NguoiChot,
                                                 p.LaCapDuoi, CASE WHEN c.TaiKhoanId = @TkC3 THEN 1 ELSE 0 END AS LaToi, JSON_QUERY(c.ChiTiet) AS Ngay
                                          FROM dbo.HR_CONG_THANG c JOIN @Pv3 p ON p.TkId = c.TaiKhoanId WHERE c.Thang = @Th3
                                          ORDER BY c.PhongBan, c.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT TOP 30 CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, l.HanhDong, l.NoiDung, (SELECT TOP 1 HoTen FROM dbo.HR_CONG_THANG x WHERE x.Thang = @Th3 AND x.TaiKhoanId = l.TaiKhoanId) AS HoTen
                                          FROM dbo.HR_CONG_THANG_LS l WHERE l.Thang = @Th3 AND (l.TaiKhoanId IS NULL OR l.TaiKhoanId IN (SELECT TkId FROM @Pv3)) ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS NhatKy
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 05/12: CHẤM CÔNG CỦA TÔI (nhân viên tự phục vụ) + ĐƠN BỔ SUNG CÔNG ----------
       ct-thang       : lịch tháng của tôi (Thang = 'yyyy-MM'): giờ vào / ra (công ty hoặc mã QR dự án), muộn, thiếu ra, nghỉ phép, làm tại nhà, đơn bổ sung.
       ct-bosung      : gửi / sửa đơn bổ sung công một ngày (quên vào / ra, công tác…) → báo người quản lý trực tiếp.
       ct-bosung-huy  : tự huỷ đơn đang chờ.
       hn-bosung      : (người quản lý) đơn chờ duyệt trong phạm vi.  hn-bosung-duyet: duyệt / từ chối nhiều đơn → ghi CHAMCONG (bản cũ vào CHAMCONG_LICHSU), báo người gửi. */
    IF @iLenh IN ('ct-thang', 'ct-bosung', 'ct-bosung-huy', 'hn-bosung', 'hn-bosung-duyet')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51392, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkB UNIQUEIDENTIFIER, @NsB UNIQUEIDENTIFIER, @VtB UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkB = a.Id, @VtB = a.VaiTroId, @NsB = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0))
        FROM dbo.TAIKHOAN a WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0;
        DECLARE @CaB UNIQUEIDENTIFIER, @CaBdB TIME, @CaKtB TIME;
        SELECT TOP 1 @CaB = Id, @CaBdB = ThoiGianBatDau, @CaKtB = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        DECLARE @LaSep BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtB AND p.ControllerName = 'quanlychamcongcontroller' AND (p.IsDuyet = 1 OR p.IsCapNhat = 1)) THEN 1 ELSE 0 END;

        IF @iLenh = 'ct-thang'
        BEGIN
            DECLARE @T1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            SET @T1 = DATEFROMPARTS(YEAR(@T1), MONTH(@T1), 1);
            DECLARE @T2 DATE = EOMONTH(@T1);
            DECLARE @Ng TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @Ng SELECT DATEADD(DAY, i, @T1) FROM n WHERE DATEADD(DAY, i, @T1) <= @T2;
            DECLARE @NgKq NVARCHAR(MAX) = (
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, DATEPART(WEEKDAY, g.Ngay) AS Thu, (DATEDIFF(DAY, '19000101', g.Ngay) % 7) AS T0,   -- T0: 0 = thứ Hai … 6 = Chủ nhật
                       CASE WHEN g.Ngay > @HomNay THEN 1 ELSE 0 END AS TuongLai,
                       CONVERT(VARCHAR(5), cc.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), cc.GioRa, 108) AS GioRa, cc.Nguon,
                       CASE WHEN cc.GioVao IS NOT NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(@CaBdB, '08:00')) THEN DATEDIFF(MINUTE, ISNULL(@CaBdB, '08:00'), CAST(cc.GioVao AS TIME)) ELSE 0 END AS Muon,
                       CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND (g.Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, ISNULL(@CaKtB, '17:15'))) THEN 1 ELSE 0 END AS ThieuRa,
                       np.TrangThaiDuyetId AS Nghi, CAST(np.Id AS VARCHAR(36)) AS NghiId, wf.TrangThaiDuyetId AS Wfh,
                       bs.TrangThai AS BoSung, CAST(bs.Id AS VARCHAR(36)) AS BoSungId, CONVERT(VARCHAR(5), bs.GioVao, 108) AS BsVao, CONVERT(VARCHAR(5), bs.GioRa, 108) AS BsRa, bs.LyDo AS BsLyDo, bs.GhiChuDuyet AS BsGhiChu
                FROM @Ng g
                OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, 'CTY' AS Nguon FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkB AND CAST(c.NgayThang AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
                OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa
                             FROM dbo.CL_CHAMNHANH_LOG l WHERE c0.GioVao IS NULL AND @NsB IS NOT NULL AND l.NhanSuId = @NsB AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
                CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                                    CASE WHEN c0.GioVao IS NOT NULL THEN 'CTY' WHEN c1.GioVao IS NOT NULL THEN 'DUAN' END AS Nguon) cc
                OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = @TkB AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (0, 1, 2)
                               AND CAST(n.TuNgay AS DATE) <= g.Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= g.Ngay ORDER BY n.TrangThaiDuyetId DESC) np
                OUTER APPLY (SELECT TOP 1 w.TrangThaiDuyetId FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = @TkB AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId IN (0, 1, 2) AND CAST(w.ThoiGian AS DATE) = g.Ngay ORDER BY w.TrangThaiDuyetId DESC) wf
                OUTER APPLY (SELECT TOP 1 b.Id, b.TrangThai, b.GioVao, b.GioRa, b.LyDo, b.GhiChuDuyet FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkB AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC) bs
                ORDER BY g.Ngay FOR JSON PATH);
            SELECT (SELECT CONVERT(VARCHAR(7), @T1, 126) AS Thang, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, CONVERT(VARCHAR(5), @CaBdB, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKtB, 108) AS CaKetThuc,
                           (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB) AS HoTen,
                           (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS QuanLy,
                           JSON_QUERY(ISNULL(@NgKq, N'[]')) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'ct-bosung'
        BEGIN
            DECLARE @NgB DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @VaoB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioVao'), '')), @RaB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioRa'), ''));
            DECLARE @LoaiB VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'KHAC')), @LyDoB NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF @TkB IS NULL THROW 51393, N'Không tìm thấy tài khoản.', 1;
            IF @NgB IS NULL OR @NgB > @HomNay THROW 51394, N'Chọn ngày cần bổ sung (không quá hôm nay).', 1;
            IF @NgB < DATEADD(DAY, -35, @HomNay) THROW 51395, N'Chỉ xin bổ sung công trong vòng 35 ngày.', 1;
            IF @VaoB IS NULL AND @RaB IS NULL THROW 51396, N'Nhập giờ vào hoặc giờ ra cần bổ sung.', 1;
            IF @VaoB IS NOT NULL AND @RaB IS NOT NULL AND @RaB <= @VaoB THROW 51397, N'Giờ ra phải sau giờ vào.', 1;
            IF LEN(@LyDoB) < 5 THROW 51398, N'Ghi rõ lý do (ít nhất 5 ký tự).', 1;
            IF @LoaiB NOT IN ('QUENVAO', 'QUENRA', 'CONGTAC', 'KHAC') SET @LoaiB = 'KHAC';
            DECLARE @IdB UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.HR_CHAMCONG_BOSUNG WHERE TaiKhoanId = @TkB AND Ngay = @NgB AND TrangThai = 0);
            IF @IdB IS NOT NULL UPDATE dbo.HR_CHAMCONG_BOSUNG SET GioVao = @VaoB, GioRa = @RaB, Loai = @LoaiB, LyDo = @LyDoB, NgayTao = GETDATE() WHERE Id = @IdB;
            ELSE BEGIN SET @IdB = NEWID(); INSERT dbo.HR_CHAMCONG_BOSUNG (Id, TaiKhoanId, Ngay, GioVao, GioRa, Loai, LyDo, NguoiTao) VALUES (@IdB, @TkB, @NgB, @VaoB, @RaB, @LoaiB, @LyDoB, @u); END
            DECLARE @TenB NVARCHAR(200) = ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB), @u);
            DECLARE @TdB NVARCHAR(300) = LEFT(@TenB + N' xin bổ sung công ngày ' + CONVERT(VARCHAR(10), @NgB, 103), 300);
            DECLARE @NdBs NVARCHAR(600) = LEFT(ISNULL(N'Vào ' + CONVERT(VARCHAR(5), @VaoB, 108), N'') + ISNULL(N' · ra ' + CONVERT(VARCHAR(5), @RaB, 108), N'') + N' — ' + @LyDoB, 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkB, @TdB, @NdBs, N'/Home/Index?tab=chamcong', @u, 'warn';
            SELECT (SELECT CAST(@IdB AS VARCHAR(36)) AS Id, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS GuiToi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh = 'ct-bosung-huy'
        BEGIN
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = 8, NgayDuyet = GETDATE(), NguoiDuyet = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TaiKhoanId = @TkB AND TrangThai = 0;
            SELECT (SELECT @@ROWCOUNT AS SoHuy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- người quản lý: đơn trong phạm vi = ceo / quyền duyệt Quản lý chấm công → tất cả; còn lại → đơn của cấp dưới (nhiều cấp)
        DECLARE @DsB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @DsB SELECT b.Id FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkB, '00000000-0000-0000-0000-000000000000')
            AND (@LaSep = 1 OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1);
        IF @iLenh = 'hn-bosung'
        BEGIN
            SET @kq = (SELECT CAST(b.Id AS VARCHAR(36)) AS Id, CAST(b.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, ISNULL(t.HoTen, a.UserName) AS HoTen,
                              (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                              CONVERT(VARCHAR(10), b.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), b.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), b.GioRa, 108) AS GioRa, b.Loai, b.LyDo,
                              CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                              (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) + ISNULL(N' – ' + CONVERT(VARCHAR(5), c.GioRa, 108), N' – ?') FROM dbo.CHAMCONG c WHERE c.NhanVienId = b.TaiKhoanId AND CAST(c.NgayThang AS DATE) = b.Ngay AND ISNULL(c.IsDeleted, 0) = 0) AS HienCo
                       FROM @DsB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id JOIN dbo.TAIKHOAN a ON a.Id = b.TaiKhoanId
                       LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 y.Id FROM dbo.THONGTINNHANSU y WHERE y.MaNhanSu = a.UserName AND ISNULL(y.IsDeleted, 0) = 0))
                       ORDER BY b.Ngay DESC, b.NgayTao FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        -- hn-bosung-duyet
        DECLARE @DuyetB BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Duyet')), 1), @GcB NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500);
        IF @DuyetB = 0 AND LEN(ISNULL(@GcB, N'')) < 3 THROW 51399, N'Từ chối cần ghi lý do.', 1;
        DECLARE @ChonB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ChonB SELECT DISTINCT x.Id FROM OPENJSON(@j, '$.Ids') j JOIN @DsB x ON x.Id = TRY_CONVERT(UNIQUEIDENTIFIER, j.value);
        IF NOT EXISTS (SELECT 1 FROM @ChonB) THROW 51388, N'Không có đơn nào bạn được duyệt (đã xử lý, hoặc không thuộc người bạn quản lý).', 1;
        DECLARE @bId UNIQUEIDENTIFIER, @bTk UNIQUEIDENTIFIER, @bNg DATE, @bV TIME, @bR TIME, @bLy NVARCHAR(500), @ccId UNIQUEIDENTIFIER, @SoB INT = 0;
        DECLARE cb CURSOR LOCAL FAST_FORWARD FOR SELECT b.Id, b.TaiKhoanId, b.Ngay, b.GioVao, b.GioRa, b.LyDo FROM @ChonB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id;
        OPEN cb; FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            BEGIN TRAN;
            SET @ccId = NULL;
            IF @DuyetB = 1
            BEGIN
                SELECT TOP 1 @ccId = Id FROM dbo.CHAMCONG WHERE NhanVienId = @bTk AND CAST(NgayThang AS DATE) = @bNg AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
                IF @ccId IS NOT NULL
                BEGIN
                    INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
                    SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @ccId;
                    UPDATE dbo.CHAMCONG SET GioVao = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME), GioVao), GioRa = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME), GioRa),
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
                    WHERE Id = @ccId;
                END
                ELSE
                BEGIN
                    SET @ccId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@ccId, @bTk, CAST(@bNg AS DATETIME), @CaB, CASE WHEN @bV IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME) END, CASE WHEN @bR IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME) END,
                            LEFT(N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
                END
            END
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = CASE WHEN @DuyetB = 1 THEN 1 ELSE 9 END, NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcB, ChamCongId = @ccId WHERE Id = @bId;
            DECLARE @NdKq NVARCHAR(MAX) = (SELECT Nd = N'Đơn bổ sung công ngày ' + CONVERT(VARCHAR(10), @bNg, 103) + CASE WHEN @DuyetB = 1 THEN N' đã được duyệt.' ELSE N' bị từ chối: ' + ISNULL(@GcB, N'') END, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @bTk, 'NHAC', CASE WHEN @DuyetB = 1 THEN N'Bổ sung công đã duyệt' ELSE N'Bổ sung công bị từ chối' END, @NdKq, N'/Home/Index?tab=congtoi', CASE WHEN @DuyetB = 1 THEN 'info' ELSE 'bad' END, 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
            COMMIT;
            SET @SoB += 1;
            FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy;
        END
        CLOSE cb; DEALLOCATE cb;
        SELECT (SELECT @SoB AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 05/12: BẢNG ĐIỀU HÀNH CHẤM CÔNG HÔM NAY (người quản lý / ceo) ----------
       hn-tongquan: một màn gom NV công ty (CHAMCONG) + nghỉ phép (NS_NGHIPHEP) + làm tại nhà (NS_LAMVIECTAINHA) + thời vụ theo dự án (CL_CHAMNHANH_*).
         Phạm vi: ceo / quản trị / có quyền XEM «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp).
         Trạng thái mỗi người: CHUA chưa chấm · VAO đã vào (chưa ra) · DU đủ vào/ra · NGHI nghỉ phép đã duyệt · XINNGHI xin nghỉ chờ duyệt · WFH làm tại nhà.
         Đi muộn: giờ vào > giờ bắt đầu ca + 15 phút. Thiếu ra: chưa ra khi đã qua giờ kết thúc ca + 60 phút (hoặc ngày đã qua).
       hn-nhac: nhắc người CHƯA chấm (Ids = tài khoản, hoặc TatCa = 1) — chuông thông báo, mỗi người tối đa 1 lần / ngày. */
    IF @iLenh IN ('hn-tongquan', 'hn-nhac')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51390, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkH UNIQUEIDENTIFIER, @VtH UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkH = Id, @VtH = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @HnTatCa BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtH AND p.ControllerName = 'quanlychamcongcontroller' AND p.IsXem = 1) THEN 1 ELSE 0 END;
        DECLARE @CaBd TIME, @CaKt TIME;
        SELECT TOP 1 @CaBd = ThoiGianBatDau, @CaKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        SELECT @CaBd = ISNULL(@CaBd, '08:00'), @CaKt = ISNULL(@CaKt, '17:15');
        DECLARE @QuaRa BIT = CASE WHEN @Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, @CaKt) THEN 1 ELSE 0 END;
        DECLARE @KhoaNhac NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23);
        -- người trong phạm vi
        DECLARE @Pv TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NsId UNIQUEIDENTIFIER, UserName NVARCHAR(100), HoTen NVARCHAR(200), PhongBan NVARCHAR(300), QuanLy NVARCHAR(100));
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkH AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv
        SELECT a.Id, t.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN q WHERE q.Id = a.NguoiQuanLyId)
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0   -- TK chưa gắn hồ sơ: khớp mã
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@HnTatCa = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        DECLARE @Hn TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVao DATETIME, GioRa DATETIME, Muon INT, ThieuRa BIT, HienTruong NVARCHAR(200), NghiId UNIQUEIDENTIFIER, WfhId UNIQUEIDENTIFIER, DaNhac BIT);
        INSERT @Hn
        SELECT p.TkId,
               CASE WHEN np.Id IS NOT NULL AND np.TrangThaiDuyetId = 2 AND cc.GioVao IS NULL THEN 'NGHI'
                    WHEN wf.Id IS NOT NULL AND cc.GioVao IS NULL THEN 'WFH'
                    WHEN cc.GioVao IS NULL AND np.Id IS NOT NULL THEN 'XINNGHI'
                    WHEN cc.GioVao IS NULL THEN 'CHUA'
                    WHEN cc.GioRa IS NULL THEN 'VAO' ELSE 'DU' END,
               cc.GioVao, cc.GioRa,
               CASE WHEN cc.GioVao IS NOT NULL AND ctx.Loai IS NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(ca.ThoiGianBatDau, @CaBd)) THEN DATEDIFF(MINUTE, ISNULL(ca.ThoiGianBatDau, @CaBd), CAST(cc.GioVao AS TIME)) ELSE 0 END,
               CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND @QuaRa = 1 THEN 1 ELSE 0 END,
               CASE WHEN cc.GhiChu LIKE N'%hiện trường%' OR cc.GhiChu LIKE N'%Quét mã dự án%' OR cc.GhiChu LIKE N'Dự án %' THEN LEFT(cc.GhiChu, 200) WHEN cc.IsChamCongTaiHienTruong = 1 THEN N'tại hiện trường' END,
               CASE WHEN np.Id IS NOT NULL THEN np.Id END, wf.Id,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = p.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaNhac + N'%') THEN 1 ELSE 0 END
        FROM @Pv p
        OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, c.GhiChu, c.IsChamCongTaiHienTruong, c.CaLamViecId FROM dbo.CHAMCONG c WHERE c.NhanVienId = p.TkId AND CAST(c.NgayThang AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
        -- 05/12: CTV / nhân viên chấm bằng mã QR dự án (chấm công nhanh) — không có dòng CHAMCONG → lấy giờ vào / ra từ nhật ký dự án
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa,
                            N'Dự án ' + MAX(d.MaDuAn) AS GhiChu
                     FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId
                     WHERE c0.GioVao IS NULL AND l.NhanSuId = p.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
        CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.GhiChu ELSE c1.GhiChu END AS GhiChu,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.IsChamCongTaiHienTruong WHEN c1.GioVao IS NOT NULL THEN 1 END AS IsChamCongTaiHienTruong, c0.CaLamViecId) cc
        LEFT JOIN dbo.DM_CALAMVIEC ca ON ca.Id = cc.CaLamViecId
        OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = p.TkId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                       AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
        OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = p.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
        -- 06/12/2026: ngày đi / về công tác đã duyệt không tính đi muộn
        OUTER APPLY (SELECT TOP 1 x.Loai FROM dbo.fn_CC_DangKyNgay(p.TkId, @Ngay) x WHERE x.Loai = 'CONGTAC' AND x.NgayDiVe = 1) ctx;

        IF @iLenh = 'hn-nhac'
        BEGIN
            DECLARE @NhacIds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @NhacIds SELECT TkId FROM @Hn WHERE TrangThai = 'CHUA' AND DaNhac = 0;
            ELSE INSERT @NhacIds SELECT DISTINCT h.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Hn h ON h.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) WHERE h.TrangThai IN ('CHUA', 'VAO') AND h.DaNhac = 0;
            DECLARE @NdN NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công ' + CASE WHEN @Ngay = @HomNay THEN N'hôm nay' ELSE N'ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) END
                                                  + N'. Mở «Chấm công tại hiện trường» trên điện thoại (công ty hoặc hiện trường dự án) để chấm.', Kieu = 'MOTLAN', Khoa = @KhoaNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', Id, 'NHAC', N'Nhắc chấm công ' + CONVERT(VARCHAR(5), @Ngay, 103), @NdN, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @NhacIds;
            SELECT (SELECT @@ROWCOUNT AS SoNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- thời vụ theo dự án được phân công (cùng quyền Chấm công nhanh)
        DECLARE @HnDa NVARCHAR(MAX) = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, nl.SoNhanLuc AS NhanLuc,
                   (SELECT COUNT(DISTINCT ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS DaVao,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = d.Id AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'NN')) AS DiemDanh,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.HopLe = 0) AS GanCo,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT COUNT(*) AS SoNhanLuc FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @Ngay)) nl
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1
              AND (nl.SoNhanLuc > 0 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay) OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)))
            ORDER BY d.MaDuAn FOR JSON PATH);
        IF @HnTatCa = 0 AND NOT EXISTS (SELECT 1 FROM @Pv) AND @HnDa IS NULL
            THROW 51391, N'Bạn chưa quản lý nhân sự nào (chưa là người quản lý trực tiếp, chưa được giao quản lý chấm công dự án).', 1;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @HnTatCa AS TatCa, CONVERT(VARCHAR(5), @CaBd, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKt, 108) AS CaKetThuc,
                       CASE WHEN DATEPART(WEEKDAY, @Ngay) = 1 OR (@@DATEFIRST = 7 AND DATEPART(WEEKDAY, @Ngay) = 1) THEN 1 ELSE 0 END AS ChuNhat,
                       JSON_QUERY((SELECT COUNT(*) AS NhanVien, SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham, SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                               SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                               SUM(CASE WHEN TrangThai = 'NGHI' THEN 1 ELSE 0 END) AS NghiPhep, SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                               SUM(CASE WHEN TrangThai = 'WFH' THEN 1 ELSE 0 END) AS LamTaiNha, SUM(CASE WHEN HienTruong IS NOT NULL THEN 1 ELSE 0 END) AS HienTruong
                        FROM @Hn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
                       JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, CAST(p.NsId AS VARCHAR(36)) AS NsId, p.UserName, p.HoTen, p.PhongBan, p.QuanLy, h.TrangThai,
                                                 CONVERT(VARCHAR(5), h.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), h.GioRa, 108) AS GioRa, h.Muon, h.ThieuRa, h.HienTruong,
                                                 CAST(h.NghiId AS VARCHAR(36)) AS NghiId, CAST(h.WfhId AS VARCHAR(36)) AS WfhId, h.DaNhac
                                          FROM @Pv p JOIN @Hn h ON h.TkId = p.TkId
                                          ORDER BY CASE h.TrangThai WHEN 'CHUA' THEN 0 WHEN 'XINNGHI' THEN 1 WHEN 'VAO' THEN 2 ELSE 3 END, h.ThieuRa DESC, h.Muon DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL(@HnDa, N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkH, '00000000-0000-0000-0000-000000000000')
                          AND (dbo.fn_HT_LaCeo(@u) = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtH AND p.ControllerName = 'quanlychamcongcontroller' AND (p.IsDuyet = 1 OR p.IsCapNhat = 1))
                               OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1)) AS SoBoSungCho
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 04/12: CHẤM CÔNG BẰNG ĐIỆN THOẠI (tài khoản, Chấm công tại hiện trường): TH1 công ty · TH2 hiện trường dự án ---------- */
    IF @iLenh IN ('cty-duan', 'cty-cham')
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @TkC UNIQUEIDENTIFIER, @NsC UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC = Id, @NsC = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        IF @TkC IS NULL THROW 51350, N'Không tìm thấy tài khoản.', 1;
        -- dự án ĐƯỢC PHÂN CÔNG: nhân lực dự án (thời vụ / nhân sự chỉnh lý / HR_NHANSU_DUAN), phân công nhân sự dự án, chủ trì, người quản lý chấm công
        DECLARE @ctyDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ctyDa SELECT DISTINCT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (
              d.NguoiChuTriId = @TkC
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @TkC AND ISNULL(p.IsDeleted, 0) = 0)
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsC AND q.TrangThai = 1 AND q.DuAnId = d.Id)));
        IF @iLenh = 'cty-duan'
        BEGIN
            SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM
                       FROM @ctyDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
                       ORDER BY d.MaDuAn FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkC) AS QuanLy,
                           (SELECT x.Loai, x.DiaDiem, x.NgayDiVe, CONVERT(VARCHAR(10), x.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 23) AS DenNgay, x.NoiDung FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x FOR JSON PATH) AS DangKy
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- cty-cham: gọi NGAY SAU khi lượt chấm (ảnh + GPS) đã ghi CHAMCONG theo cách cũ thành công
        DECLARE @KieuC VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @VaoC BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1);
        DECLARE @TenC NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsC), @u), @GioC DATETIME = GETDATE();
        DECLARE @CcC UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @TkC AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
        -- 06/12/2026: TH3 LÀM TỪ XA (đơn «Làm việc tại nhà» đã duyệt, bắt buộc tóm tắt đầu việc) · TH4 CÔNG TÁC (lịch công tác lãnh đạo đã duyệt, có tên trong thành phần)
        IF @KieuC IN ('WFH', 'CONGTAC')
        BEGIN
            DECLARE @DkC NVARCHAR(500) = (SELECT TOP 1 ISNULL(x.DiaDiem, N'') FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x WHERE x.Loai = @KieuC);
            IF @DkC IS NULL THROW 51353, N'Hôm nay bạn chưa có đơn đã duyệt cho hình thức này (Làm việc tại nhà / Lịch công tác).', 1;
            DECLARE @TtC NVARCHAR(800) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.TomTat'), N''))), 800);
            IF @KieuC = 'WFH' AND LEN(@TtC) < 5 THROW 51354, N'Ghi tóm tắt đầu việc (ít nhất 5 ký tự) để trưởng phòng đối soát.', 1;
            DECLARE @NhC NVARCHAR(200) = CASE WHEN @KieuC = 'WFH' THEN N'làm từ xa' ELSE N'công tác' + CASE WHEN @DkC <> N'' THEN N' ' + @DkC ELSE N'' END END;
            IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': ' + @NhC + CASE WHEN @TtC <> N'' THEN N' — ' + @TtC ELSE N'' END, 2000) WHERE Id = @CcC;
            DECLARE @Td3 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · ' + @NhC, 300);
            DECLARE @Nd3 NVARCHAR(600) = LEFT(CASE WHEN @TtC <> N'' THEN N'Đầu việc: ' + @TtC + N'. ' ELSE N'' END + N'Chấm công bằng điện thoại (ảnh + vị trí) theo đơn đã duyệt. Đối soát ở Quản lý chấm công.', 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td3, @Nd3, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã ghi nhận ' + @NhC + N' và báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @KieuC <> 'DUAN'
        BEGIN   -- TH1 LÀM VIỆC CÔNG TY: dữ liệu như cũ, chỉ báo trưởng phòng / quản lý trực tiếp
            DECLARE @Td1 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · làm việc công ty', 300);
            DECLARE @Nd1 NVARCHAR(600) = N'Chấm công bằng điện thoại tại công ty (ảnh + vị trí). Xem ở Quản lý chấm công.';
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td1, @Nd1, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- TH2 TẠI HIỆN TRƯỜNG DỰ ÁN: chịu quản lý như lao động thời vụ của dự án (nhật ký chấm, so bán kính, gắn cờ, theo dõi + thông báo tức thì)
        DECLARE @DaC UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        IF @DaC IS NULL OR NOT EXISTS (SELECT 1 FROM @ctyDa WHERE Id = @DaC) THROW 51352, N'Chọn dự án bạn được phân công.', 1;
        DECLARE @LatC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @LonC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
        DECLARE @DoC INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @VLatC FLOAT, @VLonC FLOAT, @BkC INT, @MaC NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaC);
        SELECT TOP 1 @VLatC = LAT, @VLonC = LON, @BkC = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaC;
        DECLARE @KcC INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLatC, @VLonC, @LatC, @LonC), @CbC NVARCHAR(300) = NULL;
        IF @LatC IS NULL SET @CbC = N'không có vị trí GPS';
        ELSE IF @KcC IS NOT NULL AND @KcC > @BkC + CASE WHEN ISNULL(@DoC, 0) > 100 THEN 100 ELSE ISNULL(@DoC, 0) END SET @CbC = N'ngoài bán kính: cách ' + FORMAT(@KcC, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BkC AS NVARCHAR(10)) + N' m)';
        ELSE IF @DoC > 100 SET @CbC = N'sai số GPS ±' + CAST(@DoC AS NVARCHAR(10)) + N' m';
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
        VALUES ('TK', 'OK', LEFT(CASE WHEN @VaoC = 1 THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioC, 108) + N' — chấm công bằng điện thoại tại hiện trường (NV công ty)', 300), @NsC, @DaC, @HomNay,
                CASE WHEN @VaoC = 1 THEN 'VAO' ELSE 'RA' END, @GioC, @u, @LatC, @LonC, @DoC, @KcC, CASE WHEN @CbC LIKE N'ngoài%' OR @CbC LIKE N'không có vị trí%' THEN 1 ELSE 0 END,
                @iIP, @iThietBi, 1, CASE WHEN @CbC IS NULL THEN 1 ELSE 0 END, @CbC, @CcC);
        IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': hiện trường ' + ISNULL(@MaC, N'') + CASE WHEN @CbC IS NOT NULL THEN N' ⚠ ' + @CbC ELSE N'' END, 500) WHERE Id = @CcC;
        DECLARE @Td2 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' tại hiện trường ' + ISNULL(@MaC, N''), 300);
        DECLARE @Nd2 NVARCHAR(600) = LEFT(N'Chấm công bằng điện thoại tại hiện trường dự án ' + ISNULL(@MaC, N'') + CASE WHEN @KcC IS NOT NULL THEN N' (cách công trường ' + CAST(@KcC AS NVARCHAR(10)) + N' m)' ELSE N'' END
                                         + CASE WHEN @CbC IS NOT NULL THEN N'. ⚠ ' + @CbC ELSE N'' END + N'.', 600);
        DECLARE @Url2 NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@DaC AS VARCHAR(36))), @Md2 VARCHAR(10) = CASE WHEN @CbC IS NOT NULL THEN 'bad' ELSE 'info' END;
        EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td2, @Nd2, @Url2, @u, @Md2, @DaC;   -- trưởng phòng / quản lý trực tiếp + người quản lý dự án
        SELECT (SELECT 1 AS Ok, CASE WHEN @CbC IS NULL THEN N'Đã ghi nhận tại hiện trường ' + ISNULL(@MaC, N'') ELSE N'Đã ghi nhận — ⚠ ' + @CbC END AS ThongBao, @KcC AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dự án được chấm hộ / duyệt ---------- */
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @Q0 TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL);
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai = 0 AND g.NhanSuId IS NOT NULL) AS SoChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS SoDangKy,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(DISTINCT l.NhanSuId) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS NguoiVaoHomNay,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) AS Quyen,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id) THEN 1 ELSE 0 END AS BatAnhDuAn
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1   -- mọi dự án công ty (dự án có nhân lực lên đầu)
              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1   -- chỉ dự án được CEO phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) THEN 0 ELSE 1 END, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn,
                       (SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS KetThuc
                        FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau FOR JSON PATH) AS Ca,
                       @Q0 AS Quyen, CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END AS KhongTaiKhoan, CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END AS LaCeo,
                       -- 05/12: người quản lý nhân sự công ty (ceo / quản trị / quyền xem «Quản lý chấm công» / có cấp dưới) → thấy «Chấm công hôm nay»
                       CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeo(@u) = 1
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.PHANQUYEN p ON p.VaiTroId = a.VaiTroId AND p.ControllerName = 'quanlychamcongcontroller' AND p.IsXem = 1 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0)
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN c ON c.NguoiQuanLyId = a.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0))
                            THEN 1 ELSE 0 END AS QuanLyNs,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.NHANSUCHINHLY n ON n.NhanSuId = a.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS CaNhan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- CEO PHÂN CÔNG người theo dõi / quản lý chấm công (người trong ThongTinNhanSu, không cần tài khoản) ---------- */
    IF @iLenh LIKE 'pq-%'
    BEGIN
        -- ceo / quản trị: mọi dự án. NGƯỜI ĐƯỢC CEO UỶ QUYỀN (quyền Duyệt cuối — bit 8, có tài khoản): chỉ phân công trong dự án mình được uỷ quyền
        DECLARE @pqCeo BIT = CASE WHEN @u NOT LIKE N'ns:%' AND dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @pqUq BIT = CASE WHEN @pqCeo = 0 AND @u NOT LIKE N'ns:%' AND @DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 8) = 8 THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-thuhoi' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND q.DuAnId IS NOT NULL
                                                                     AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, q.DuAnId) & 8) = 8) THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-tim' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0
                                                                     WHERE q.TrangThai = 1 AND q.Quyen & 8 = 8) THEN 1 ELSE 0 END;
        IF @pqCeo = 0 AND @pqUq = 0 THROW 51371, N'Chỉ ceo / quản trị hoặc người được CEO uỷ quyền (duyệt cuối) của dự án mới phân công người quản lý chấm công.', 1;
        IF @pqCeo = 0 AND (ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1) THROW 51374, N'Chỉ ceo / quản trị phân công «mọi dự án» hoặc xem phân công mọi dự án.', 1;
        IF @iLenh = 'pq-ds'
        BEGIN
            SET @kq = (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(q.NhanSuId), N'') AS ThieuTTNS,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                              CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.Quyen, q.GhiChu, CONVERT(VARCHAR(10), q.NgayCap, 23) AS NgayCap, q.NguoiCap
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                       WHERE q.TrangThai = 1 AND (@DuAnId IS NULL OR ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 OR q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
                       ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-tim'
        BEGIN
            DECLARE @tk2 NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            IF LEN(@tk2) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD hoặc SĐT).', 1;
            SET @kq = (SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id), N'') AS ThieuTTNS,   -- 04/12: chỉ hồ sơ đủ thông tin mới được giao
                              (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan
                       FROM dbo.THONGTINNHANSU t
                       -- 04/12: tìm KHÔNG DẤU, nhiều chữ theo thứ tự («ho huu hieu», «hieu»), CCCD / SĐT / mã NV; trả 20 người khớp nhất (đủ nhanh với hàng chục nghìn hồ sơ)   -- 04/12 tối: Latin1_General_CI_AI (Vietnamese_CI_AI coi â ư ơ ă ê ô đ là chữ riêng → «xuan» không ra «Xuân»)
                       WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk2, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                              OR t.CCCD LIKE N'%' + @tk2 + N'%' OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk2, N' ', N'') + N'%' OR t.MaNhanSu LIKE N'%' + @tk2 + N'%')
                       -- 04/12: ƯU TIÊN người của công ty (có tài khoản hoặc khối chính thức), rồi hồ sơ đủ thông tin, rồi khớp tên liền
                       ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) OR dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN 0 ELSE 1 END,
                                CASE WHEN dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id) = N'' THEN 0 ELSE 1 END,
                                CASE WHEN t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @tk2 + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-cap'
        BEGIN
            DECLARE @NsP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @QP TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 2);
            DECLARE @TatCaDA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0);
            IF @NsP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsP AND ISNULL(IsDeleted, 0) = 0) THROW 51373, N'Chọn người trong Thông tin nhân sự.', 1;
            IF @TatCaDA = 0 AND (@DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)) THROW 51311, N'Chưa chọn dự án.', 1;
            -- 04/12: chỉ người có hồ sơ ĐẦY ĐỦ trong Thông tin nhân sự mới được giao quản lý chấm công dự án
            DECLARE @thieuP NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ThieuTTNS(@NsP);
            IF @thieuP <> N'' BEGIN DECLARE @mThieu NVARCHAR(400) = N'Hồ sơ chưa đủ thông tin (thiếu ' + @thieuP + N'). Bổ sung trong Thông tin nhân sự rồi giao lại.'; THROW 51375, @mThieu, 1; END
            -- 04/12: THAY người (ThayId = phân công cũ cùng phạm vi): người mới nhận quyền của người cũ, người cũ bị thu hồi. Dữ liệu chấm công / duyệt đã ghi giữ nguyên.
            DECLARE @ThayId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ThayId')), @QCu TINYINT;
            IF @ThayId IS NOT NULL
            BEGIN
                SELECT @QCu = Quyen FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @ThayId AND TrangThai = 1
                   AND ((@TatCaDA = 0 AND DuAnId = @DuAnId) OR (@TatCaDA = 1 AND DuAnId IS NULL));
                IF @QCu IS NULL THROW 51376, N'Phân công cần thay không còn hiệu lực (đã thu hồi / khác dự án).', 1;
                IF JSON_VALUE(@j, '$.Quyen') IS NULL SET @QP = @QCu;
            END
            SET @QP = @QP & 30; IF @QP = 0 SET @QP = 2;   -- 2 chấm hộ/điểm danh · 4 duyệt (không TK: chỉ kiểm tra) · 8 duyệt cuối (cần TK) · 16 theo dõi chi phí
            DECLARE @DaP UNIQUEIDENTIFIER = CASE WHEN @TatCaDA = 1 THEN NULL ELSE @DuAnId END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL)))
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET Quyen = @QP, GhiChu = ISNULL(LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), GhiChu), NgayCap = GETDATE(), NguoiCap = @u
                WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL));
            ELSE INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap) VALUES (@NsP, @DaP, @QP, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u);
            IF @ThayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u
                WHERE Id = @ThayId AND TrangThai = 1 AND NhanSuId <> @NsP;
            SELECT (SELECT 1 AS Ok, CASE WHEN @ThayId IS NOT NULL THEN 1 ELSE 0 END AS DaThay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'pq-thuhoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TrangThai = 1;
            SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        ;THROW 51319, N'Lệnh không hợp lệ.', 1;
    END

    /* ---------- HẬU KIỂM chạy tay bất cứ lúc nào (quyền Duyệt); BackgroundService BE cũng chạy định kỳ ---------- */
    IF @iLenh = 'hau-kiem'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 4) = 0 OR @u LIKE N'ns:%' THROW 51370, N'Cần tài khoản có quyền Duyệt «Chấm công chỉnh lý» để chạy hậu kiểm.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_HauKiem @Ngay, @u, @DuAnId;   -- bất cứ lúc nào; có dự án thì chỉ dự án đó
        RETURN;
    END

    /* ---------- QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN CÔNG TY: mọi dự án đang hoạt động + tình trạng mã chung / vị trí / nhân lực ---------- */
    IF @iLenh = 'ma-ds'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công chỉnh lý». Liên hệ quản trị phân quyền.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu NULL, NULL;   -- dự án mới tạo: tự phát sinh mã
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   m.Token, CONVERT(VARCHAR(10), m.NgayCap, 23) AS NgayCap, m.NguoiCap,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = d.Id) AS SoDienThoai,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho,
                   -- người quản lý được CEO phân công riêng cho dự án (không tính người phân công «tất cả dự án»)
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.TrangThai = 1) AS SoQuanLy,
                   STUFF((SELECT TOP 3 N', ' + t.HoTen FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                          WHERE q.DuAnId = d.Id AND q.TrangThai = 1 ORDER BY q.NgayCap FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS TenQuanLy
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) m
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
              AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1   -- chỉ dự án được phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN m.Token IS NOT NULL THEN 0 ELSE 1 END, (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) DESC, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL) AS Quyen,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1) AS SoQuanLyTatCa,
                       CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END AS LaCeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- quét MÃ XÁC NHẬN của người đăng ký (tổ trưởng / quản lý duyệt tại chỗ) ---------- */
    IF @iLenh = 'dk-ma'
    BEGIN
        DECLARE @MaXn VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Ma'), '')))), @DkXn UNIQUEIDENTIFIER, @DaXn UNIQUEIDENTIFIER;
        IF LEN(@MaXn) = 40 AND @MaXn NOT LIKE '%[^0-9a-f]%' SELECT @DkXn = Id, @DaXn = DuAnId FROM dbo.CL_CHAMNHANH_DANGKY WHERE MaXacNhan = @MaXn;
        IF @DkXn IS NULL THROW 51365, N'Mã xác nhận không hợp lệ.', 1;
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaXn) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công chỉnh lý». Liên hệ quản trị phân quyền.', 1;
        SELECT (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, LOWER(CAST(k.DuAnId AS VARCHAR(36))) AS DuAnId, d.TenDuAn, d.MaDuAn, k.HoTen, k.SDT, k.CCCD, k.TrangThai, k.LyDo, k.NguoiDuyet,
                       CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, tt.HoTen AS ToTruong,
                       k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                       dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                       (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                       dbo.fn_CL_CHAMNHANH_Quyen(@u, k.DuAnId) AS Quyen,
                       JSON_QUERY(ISNULL((SELECT a.Loai, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                                          FROM dbo.CL_CHAMNHANH_ANH a WHERE a.DangKyId = k.Id AND a.Data IS NOT NULL ORDER BY a.Loai FOR JSON PATH), N'[]')) AS Anh
                FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                WHERE k.Id = @DkXn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THEO DÕI (04/12): gắn ở Thông tin nhân sự + Trang chủ — mọi dự án người dùng được phân công (ceo / quản trị: tất cả)
         Kieu 'cham'  : người VỪA CHẤM CÔNG trong ngày (mới nhất trước) + tổng theo dự án
         Kieu 'dangky': người ĐĂNG KÝ LÀM VIỆC (người mới chưa có hồ sơ) — chờ xác nhận / trả lại / đã duyệt / từ chối ---------- */
    IF @iLenh = 'theo-doi'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(500));
        INSERT @tdDa SELECT d.Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId) AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) & 1) = 1;
        DECLARE @tdKieu VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'cham'));
        -- 'moi': THÔNG BÁO TỨC THÌ trên màn hình quản lý / ceo — chỉ các lượt chấm MỚI hơn lượt đã thấy (TuLogId); lần đầu chỉ trả mốc MaxId
        IF @tdKieu = 'moi'
        BEGIN
            DECLARE @tuLog BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.TuLogId'));
            SELECT (SELECT (SELECT MAX(l.Id) FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId WHERE l.Ngay >= DATEADD(DAY, -1, @HomNay) AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS MaxId,
                           JSON_QUERY(CASE WHEN @tuLog IS NULL THEN N'[]' ELSE ISNULL((SELECT TOP 20 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                                                 CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.CachCham, CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END AS GanCo, CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                                          WHERE l.Id > @tuLog AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND (@u <> l.NguoiCham OR l.NguoiCham IS NULL)
                                          ORDER BY l.Id DESC FOR JSON PATH), N'[]') END) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0 AND (@tuLog IS NOT NULL AND k.NgayTao > DATEADD(MINUTE, -2, GETDATE()))) AS DangKyMoi
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @tdKieu = 'dangky'
        BEGIN
            DECLARE @tdTT INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = mọi trạng thái (30 ngày gần nhất + mọi đăng ký còn chờ)
            SET @kq = (SELECT TOP 300 CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn, k.HoTen,
                              CASE WHEN LEN(k.SDT) >= 9 THEN N'…' + RIGHT(k.SDT, 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(k.SDT) AS SDT,   /* 06/12: nút «Zalo» (theo-doi chặn ns:) */ RIGHT(k.CCCD, 4) AS CCCD4, k.TrangThai, k.LyDo,
                              CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet) AS NguoiDuyet,
                              ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                              tt.HoTen AS ToTruong, CASE WHEN k.LAT IS NOT NULL THEN 1 ELSE 0 END AS CoViTri,
                              (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay
                       FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                       WHERE (@tdTT IS NULL AND (k.TrangThai IN (0, 3) OR k.NgayTao >= DATEADD(DAY, -30, GETDATE()))) OR k.TrangThai = @tdTT
                       ORDER BY CASE WHEN k.TrangThai = 0 THEN 0 WHEN k.TrangThai = 3 THEN 1 ELSE 2 END, k.NgayTao DESC FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoCho,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 3) AS SoTraLai
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SET @kq = (SELECT TOP 500 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                          CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(5), l.ThoiGian, 108) AS LucGui, l.CachCham,
                          CASE WHEN l.CachCham = 'HO' THEN dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) END AS NguoiChamHo,
                          CAST(l.HopLe AS INT) AS HopLe, l.CanhBao, l.KhoangCachM, l.NgoaiPhamVi,
                          CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi, CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 1 ELSE 0 END AS CongTy,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh,
                          -- ngày công (đầu ngày) để DUYỆT / TỪ CHỐI NHIỀU ngay trên danh sách: TrangThai 0 chờ kiểm tra, 2 tạm tính (người mới), 1 đã duyệt, 9 từ chối
                          CASE WHEN l.ChamCongCtyId IS NULL THEN CAST(ng.Id AS VARCHAR(36)) END AS NgayId, CASE WHEN l.ChamCongCtyId IS NULL THEN ng.TrangThai END AS NgayTT,
                          -- 04/12: ai duyệt / kiểm tra ngày công này (thông tin chốt lúc duyệt)
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN ISNULL(ng.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(ng.NguoiDuyet, l.DuAnId)) END AS NguoiDuyetTT,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN CONVERT(VARCHAR(16), ng.NgayDuyet, 120) END AS NgayDuyet,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai NOT IN (1, 9) THEN ng.NguoiKiemTraTT END AS NguoiKiemTraTT
                   FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                   LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                   OUTER APPLY (SELECT TOP 1 g.Id, g.TrangThai, g.NguoiDuyet, g.NguoiDuyetTT, g.NgayDuyet, g.NguoiKiemTraTT FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = l.DuAnId AND g.Ngay = l.Ngay
                                  AND ((l.NhanSuId IS NOT NULL AND g.NhanSuId = l.NhanSuId AND g.DangKyId IS NULL) OR (l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL AND g.DangKyId = l.DangKyId AND g.NhanSuId IS NULL))) ng
                   WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                   ORDER BY l.Id DESC FOR JSON PATH);
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'VAO' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoVao,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'RA' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoRa,
                                                 SUM(CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END) AS SoCo, COUNT(*) AS SoLuot
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                                          WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                                          GROUP BY x.Id, x.MaDuAn, x.TenDuAn ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoDangKyCho,
                       (SELECT COUNT(*) FROM @tdDa) AS SoDuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51311, N'Chưa chọn dự án.', 1;
    EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu @DuAnId, NULL;   -- mã chung tự phát sinh nếu dự án chưa có
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    -- quyền theo PHÂN QUYỀN CHỨC NĂNG: xem (1) / chấm hộ – điểm danh – thẻ (2) / duyệt (4)
    /* ---------- DUYỆT CUỐI THÁNG (ra chi phí, thanh toán): người CEO uỷ quyền (bit 8) hoặc ceo; cần tài khoản ---------- */
    IF @iLenh LIKE 'chot-%'
    BEGIN
        DECLARE @ThC DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1);
        IF @iLenh IN ('chot-duyet', 'chot-huy') AND ((@Q & 8) = 0 OR @u LIKE N'ns:%') THROW 51391, N'Chỉ người được CEO uỷ quyền duyệt cuối (hoặc ceo) mới duyệt cuối / hủy duyệt cuối.', 1;
        IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân công dự án này.', 1;
        IF @iLenh = 'chot-duyet'
        BEGIN
            DECLARE @ConCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC));
            IF @ConCho > 0 AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoQuaCho')), 0) = 0
                THROW 51392, N'Tháng này còn ngày công chờ duyệt — duyệt / từ chối hết trước, hoặc chọn «Vẫn duyệt cuối» (bỏ qua ngày chờ).', 1;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_CHOT (DuAnId, Thang, TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, GhiChu, NguoiChot)
            SELECT @DuAnId, @ThC, 1, SUM(ISNULL(v.ThanhTien, 0)), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)),
                   LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME));
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET SoKhoanChi = (SELECT COUNT(*) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI h ON h.Id = k.KeHoachId
                                                          WHERE h.DuAnId = @DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @ThC, 23) + N':%')
            WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        IF @iLenh = 'chot-huy'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Hủy duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        -- chot-ds (và kết quả sau duyệt / hủy): tổng hợp tháng theo công việc + trạng thái
        SELECT (SELECT CONVERT(VARCHAR(7), @ThC, 23) AS Thang, CAST(CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N'ns:%' THEN 1 ELSE 0 END AS BIT) AS DuocChot,
                       JSON_QUERY((SELECT TOP 1 TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, SoKhoanChi, NguoiChot, CONVERT(VARCHAR(16), NgayChot, 120) AS NgayChot
                                   FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @ThC ORDER BY NgayChot DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chot,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC)) AS SoCho,
                       JSON_QUERY(ISNULL((SELECT MAX(cv.TenGoi) AS CongViec, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio,
                                                 SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KLuong, SUM(ISNULL(v.ThanhTien, 0)) AS ThanhTien
                                          FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME))
                                          GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS CongViec,
                       (SELECT TOP 1 CanhBao FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @ThC) AS CanhBaoChiPhi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công chỉnh lý». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND (@iLenh IN ('cham', 'dd-luu', 'vitri', 'the-cap', 'the-thuhoi', 'tb-go') OR (@iLenh = 'diem-the' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1)
                         OR (@iLenh = 'diem-the' AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)))
        THROW 51317, N'Bạn chưa có quyền Thêm / Cập nhật «Chấm công chỉnh lý» (chấm hộ, điểm danh, thẻ QR). Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 4) = 0 AND @iLenh IN ('tk-duyet', 'tk-tuchoi', 'dk-duyet', 'dk-tuchoi')
        THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công chỉnh lý». Liên hệ quản trị phân quyền.', 1;
    -- người quản lý KHÔNG tài khoản: được kiểm tra / xác nhận điểm danh và khối lượng, KHÔNG chốt (từ chối, duyệt người mới cần người có tài khoản)
    IF @u LIKE N'ns:%' AND @iLenh IN ('tk-tuchoi', 'dk-duyet', 'dk-tuchoi')
        THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;

    /* ---------- TỔNG QUAN cho người quản lý: từng ngày trong tháng (của ngày đang chọn) + số liệu đang chờ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay);
        IF @Cuoi > @HomNay SET @Cuoi = @HomNay;
        DECLARE @tqNgay TABLE (Ngay DATE PRIMARY KEY);
        INSERT @tqNgay SELECT DATEADD(DAY, v.number, @Dau) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND DATEDIFF(DAY, @Dau, @Cuoi);
        DECLARE @tq TABLE (Ngay DATE PRIMARY KEY, NhanLuc INT, CoMat INT, NuaNgay INT, Vang INT, Phep INT, GhiNhan INT, ChoDuyet INT, TuChoi INT, XaCT INT, KhongGps INT, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT);
        INSERT @tq
        SELECT g.Ngay,
               (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'CM'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'NN'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'V'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'P'),
               -- có ghi nhận làm việc: điểm danh có mặt / nửa ngày, giờ vào trong dữ liệu chấm công chỉnh lý, hoặc có giờ trong bảng công
               (SELECT COUNT(DISTINCT x.NhanSuId) FROM (
                    SELECT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai IN ('CM', 'NN')
                    UNION SELECT c.NhanSuId FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay) nl ON nl.NhanSuId = c.NhanSuId
                          WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioVao IS NOT NULL
                    UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) x),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai IN (0, 2)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai = 9),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.NgoaiPhamVi = 1 AND l.LAT IS NOT NULL),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.LAT IS NULL),
               b.Gio, b.GioOT, b.SL, b.Tien
        FROM @tqNgay g
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) b;
        SELECT (SELECT CONVERT(VARCHAR(7), @Dau, 23) AS Thang, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayChon,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS DangKyCho,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 3) AS DangKyTraLai,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTong,
                       (SELECT MIN(CONVERT(VARCHAR(10), n.Ngay, 23)) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTuNgay,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = @DuAnId) AS DienThoaiKhoa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl ON nl.NhanSuId = x.NhanSuId WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1) AS TheRieng,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId) THEN 1 ELSE 0 END AS CoViTri,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1) THEN 1 ELSE 0 END AS CoMaChung,
                       JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, NhanLuc, CoMat, NuaNgay, Vang, Phep, GhiNhan,
                                                 CASE WHEN NhanLuc - GhiNhan - Vang - Phep > 0 THEN NhanLuc - GhiNhan - Vang - Phep ELSE 0 END AS ChuaCham,
                                                 ChoDuyet, TuChoi, XaCT, KhongGps, Gio, GioOT, SL, Tien
                                          FROM @tq ORDER BY Ngay DESC FOR JSON PATH), N'[]')) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh sách người + trạng thái ngày (chấm hộ vào / ra) ---------- */
    /* ---------- 04/12: BẮT / BỎ CHỤP ẢNH khi chấm công cho từng người (quản lý có quyền chấm hộ) ---------- */
    IF @iLenh = 'anh-bat'
    BEGIN
        IF (@Q & 2) = 0 THROW 51312, N'Cần quyền chấm hộ / điểm danh của dự án này.', 1;
        DECLARE @BatA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Bat')), 1), @SoA INT = 0;
        DECLARE @dsBatA TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CaDuAn')), 0) = 1
        BEGIN   -- CẤU HÌNH CẢ DỰ ÁN: bắt buộc mọi người chụp ảnh khi chấm công (NhanSuId NULL)
            UPDATE dbo.CL_CHAMNHANH_BATANH SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId;
            IF @BatA = 1 INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat) VALUES (NULL, @DuAnId, LEFT(JSON_VALUE(@j, '$.LyDo'), 300), @u);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', CASE WHEN @BatA = 1 THEN N'Cấu hình dự án: BẮT BUỘC chụp ảnh khi chấm công' ELSE N'Cấu hình dự án: không bắt buộc chụp ảnh (chỉ cần vị trí)' END, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            SELECT (SELECT 1 AS CaDuAn, @BatA AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        INSERT @dsBatA SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        UPDATE b SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() FROM dbo.CL_CHAMNHANH_BATANH b JOIN @dsBatA x ON x.Id = b.NhanSuId WHERE b.TrangThai = 1 AND b.DuAnId = @DuAnId;
        IF @BatA = 1 INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat) SELECT Id, @DuAnId, LEFT(JSON_VALUE(@j, '$.LyDo'), 300), @u FROM @dsBatA;
        SET @SoA = (SELECT COUNT(*) FROM @dsBatA);
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', CASE WHEN @BatA = 1 THEN N'Yêu cầu chụp ảnh khi chấm công: ' ELSE N'Bỏ yêu cầu chụp ảnh: ' END + CAST(@SoA AS NVARCHAR(10)) + N' người', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        SELECT (SELECT @SoA AS SoNguoi, @BatA AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa,
                   lg.CachCham, dbo.fn_CL_CHAMNHANH_TenNguoi(lg.NguoiCham) AS NguoiCham, lg.NgoaiPhamVi, lg.KhoangCachM,
                   CASE WHEN th.Id IS NULL THEN 0 ELSE 1 END AS CoThe, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCapThe, dbo.fn_CL_CHAMNHANH_BatAnh(t.Id, @DuAnId) AS BatAnh
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                         WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = @Ngay
                           AND (c.NhanSuId = t.Id OR (c.NhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND c.CCCD = LTRIM(RTRIM(t.CCCD))))
                         ORDER BY CASE WHEN c.NhanSuId = t.Id THEN 0 ELSE 1 END, c.NgayTao) dl
            OUTER APPLY (SELECT TOP 1 l.CachCham, l.NguoiCham, l.NgoaiPhamVi, l.KhoangCachM FROM dbo.CL_CHAMNHANH_LOG l
                         WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL ORDER BY l.Id DESC) lg
            OUTER APPLY (SELECT TOP 1 x.Id, x.NgayCap FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- chấm hộ vào / ra: nhiều người, 1 lần chạm ---------- */
    IF @iLenh = 'cham'
    BEGIN
        DECLARE @LoaiH VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'TU'));
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ chấm hộ trong vòng 31 ngày.', 1;
        DECLARE @VLat FLOAT, @VLon FLOAT, @BK INT;
        SELECT TOP 1 @VLat = LAT, @VLon = LON, @BK = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        DECLARE @KcH INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLat, @VLon, @Lat, @Lon);
        DECLARE @NpvH BIT = CASE WHEN @KcH > @BK THEN 1 ELSE 0 END;
        -- ẢNH TẠI CHỖ khi tổ trưởng chấm hộ hôm nay (người / nhóm đứng tại nơi làm việc, có in giờ + toạ độ) — gắn vào lượt chấm của từng người
        DECLARE @b64H VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhH VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64H"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhH) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhH) < 3000 SET @AnhH = NULL;
        -- 04/12: chấm hộ KHÔNG bắt chụp ảnh (chỉ cần toạ độ vị trí); ảnh gửi kèm (nếu có) vẫn lưu theo lượt
        DECLARE @CoAnhH BIT = CASE WHEN @AnhH IS NULL THEN 0 ELSE 1 END, @LogH BIGINT;
        DECLARE @kqH TABLE (NhanSuId UNIQUEIDENTIFIER, Ok BIT, ThongBao NVARCHAR(300), Loai VARCHAR(5), Gio VARCHAR(5));
        DECLARE @ns UNIQUEIDENTIFIER, @k1 VARCHAR(10), @l1 NVARCHAR(300), @lo1 VARCHAR(5), @g1 DATETIME;
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        OPEN cur; FETCH NEXT FROM cur INTO @ns;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) WHERE NhanSuId = @ns)
                INSERT @kqH VALUES (@ns, 0, N'Không thuộc nhân lực dự án ngày này.', NULL, NULL);
            ELSE
            BEGIN
                BEGIN TRAN;
                SET @LogH = NULL;
                EXEC dbo.sp_CL_CHAMNHANH_Ghi @ns, @DuAnId, @Ngay, @CaId, @LoaiH, 'HO', @u, NULL, @Lat, @Lon, @DoCX, @KcH, @NpvH, @iIP, @iThietBi, @k1 OUTPUT, @l1 OUTPUT, @lo1 OUTPUT, @g1 OUTPUT,
                     @CoAnh = @CoAnhH, @oLogId = @LogH OUTPUT;
                IF @k1 = 'OK' AND @AnhH IS NOT NULL AND @LogH IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, LogId, Data) VALUES ('CHAM', @ns, @LogH, @AnhH);
                COMMIT;
                INSERT @kqH VALUES (@ns, CASE WHEN @k1 = 'OK' THEN 1 ELSE 0 END, @l1, @lo1, CONVERT(VARCHAR(5), @g1, 108));
            END
            FETCH NEXT FROM cur INTO @ns;
        END
        CLOSE cur; DEALLOCATE cur;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, Ok, ThongBao, Loai, Gio FROM @kqH FOR JSON PATH) AS KetQua,
                       (SELECT COUNT(*) FROM @kqH WHERE Ok = 1) AS SoOk, (SELECT COUNT(*) FROM @kqH WHERE Ok = 0) AS SoLoi,
                       @KcH AS KhoangCachM, @NpvH AS NgoaiPhamVi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ĐIỂM DANH NHANH: mặc định cả tổ có mặt, chỉ chạm người vắng / nghỉ ---------- */
    IF @iLenh = 'dd-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro, nl.Khoi, nl.ToId, pb.TenGoi AS TenTo,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   RTRIM(dd.TrangThai) AS TT, dd.SoGio, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) AS NguoiCham, CONVERT(VARCHAR(5), dd.NgayCham, 108) AS LucCham,
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa, ng.TrangThai AS TuCham,
                   dc.CcVao, dc.CcRa, dc.CcHienTruong, dc.TaiNha
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = t.Id
            LEFT JOIN dbo.CL_CHAMNHANH_NGAY ng ON ng.DuAnId = @DuAnId AND ng.Ngay = @Ngay AND ng.NhanSuId = t.Id AND ng.DangKyId IS NULL
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = t.Id AND CAST(c.Ngay AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            OUTER APPLY dbo.fn_CL_CHAMNHANH_DoiChieu(t.Id, @DuAnId, @Ngay) dc
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END
                        FROM dbo.DM_CALAMVIEC WHERE Id = @CaId) AS SoGioCa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay = @Ngay) AS DaLuu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'dd-luu'
    BEGIN
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ điểm danh trong vòng 31 ngày.', 1;
        DECLARE @GioCa FLOAT = (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId);
        SET @GioCa = ISNULL(NULLIF(@GioCa, 0), 8);
        DECLARE @dd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2), SoGio FLOAT, Cu CHAR(2) NULL);
        INSERT @dd (NhanSuId, TT, SoGio)
        SELECT x.Id, x.TT, CASE x.TT WHEN 'CM' THEN @GioCa WHEN 'NN' THEN @GioCa / 2 ELSE 0 END
        FROM (SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, Id) AS Id, UPPER(LEFT(TT, 2)) AS TT FROM OPENJSON(@j, '$.Ds') WITH (Id NVARCHAR(50), TT NVARCHAR(5))) x
        WHERE x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay)) AND x.TT IN ('CM', 'NN', 'V', 'P');
        IF NOT EXISTS (SELECT 1 FROM @dd) THROW 51360, N'Danh sách điểm danh trống.', 1;
        UPDATE d SET Cu = o.TrangThai FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId;
        DECLARE @nsD UNIQUEIDENTIFIER, @ttD CHAR(2), @sgD FLOAT, @cuD CHAR(2), @cvD UNIQUEIDENTIFIER, @SoGhi INT = 0;
        BEGIN TRAN;
        MERGE dbo.CL_CHAMNHANH_DIEMDANH AS o USING @dd AS s ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = s.NhanSuId
        WHEN MATCHED AND (o.TrangThai <> s.TT) THEN UPDATE SET TrangThai = s.TT, SoGio = s.SoGio, NguoiCham = @u, NgayCham = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, NhanSuId, TrangThai, SoGio, NguoiCham) VALUES (@DuAnId, @Ngay, s.NhanSuId, s.TT, s.SoGio, @u);
        -- ghi giờ công vào bảng công: người mới điểm danh / đổi trạng thái (không đụng người giữ nguyên để khỏi đè số đã sửa tay)
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, TT, SoGio, Cu FROM @dd WHERE Cu IS NULL OR Cu <> TT;
        OPEN cd; FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @cvD = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsD, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
            IF @u LIKE N'ns:%'
            BEGIN   -- điểm danh bởi người quản lý KHÔNG tài khoản: chỉ là xác nhận cấp 1 → ngày công chờ người có tài khoản duyệt (chưa vào bảng công)
                DECLARE @ngP UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @nsD AND DangKyId IS NULL);
                IF @ngP IS NULL
                BEGIN
                    SET @ngP = NEWID();
                    INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon, NguoiKiemTra, NgayKiemTra, CanhBao)
                    VALUES (@ngP, @DuAnId, @nsD, @Ngay, 0, 'DIEMDANH', @u, GETDATE(), N'điểm danh bởi người quản lý quét mã — chờ duyệt');
                END
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE(), TrangThai = CASE WHEN TrangThai IN (1, 9) THEN TrangThai ELSE 0 END WHERE Id = @ngP;
                IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @ngP AND TrangThai = 1)
                BEGIN
                    DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND TuDong = 1;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND ISNULL(TGian, 0) > 0)
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, TuDong, GhiChu) VALUES (@ngP, @cvD, @sgD, 1, N'Điểm danh: ' + RTRIM(@ttD));
                END
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
                CONTINUE;
            END
            -- có mặt / nửa ngày: chỉ ghi giờ ca khi trong ngày CHƯA có giờ nào (giờ đã chấm vào–ra / đã duyệt tự khai thì giữ nguyên, không cộng chồng)
            IF @ttD IN ('CM', 'NN')
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                               WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                                 AND ISNULL(v.TGian, 0) > 0 AND NOT (@cuD IN ('CM', 'NN') AND v.CongViecId = @cvD))
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvD, @sgD, NULL, NULL, NULL, NULL, @u;
            END
            ELSE
            BEGIN   -- vắng / nghỉ: mọi dòng việc trong ngày về 0 giờ, giữ sản lượng đã khai
                DECLARE @cvV UNIQUEIDENTIFIER;
                DECLARE cv0 CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cv0; FETCH NEXT FROM cv0 INTO @cvV;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvV, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cv0 INTO @cvV; END
                CLOSE cv0; DEALLOCATE cv0;
            END
            SET @SoGhi = @SoGhi + 1;
            FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        END
        CLOSE cd; DEALLOCATE cd;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
        VALUES ('HO', 'OK', N'Điểm danh nhanh: ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS NVARCHAR(10)) + N' có mặt, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NVARCHAR(10)) + N' nửa ngày, '
                + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS NVARCHAR(10)) + N' vắng, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS NVARCHAR(10)) + N' nghỉ phép', @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi);
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT COUNT(*) FROM @dd) AS SoNguoi, @SoGhi AS SoGhi,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS CM, (SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NN,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS V, (SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS P FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DUYỆT tự chấm / tự khai ---------- */
    IF @iLenh = 'tk-ct'   -- 05/12/2026: chứng từ người lao động gửi kèm tự khai (KT_DINHKEM 'CNTK') của 1 ngày — xem trước khi duyệt
    BEGIN
        DECLARE @NgCt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NgayId')), @DaCt UNIQUEIDENTIFIER;
        SELECT @DaCt = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgCt;
        IF @DaCt IS NULL OR @u IS NULL OR (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaCt) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công chỉnh lý». Liên hệ quản trị phân quyền.', 1;
        SELECT ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.LoaiFile AS Loai, k.KichThuoc, cv.TenGoi AS CongViec, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, k.NoiDung AS Data
                       FROM dbo.KT_DINHKEM k LEFT JOIN dbo.DM_CONGVIEC cv ON CAST(cv.Id AS VARCHAR(36)) = k.GhiChu
                       WHERE k.RefType = 'CNTK' AND k.RefId = @NgCt AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    IF @iLenh = 'tk-ds'
    BEGIN
        DECLARE @TTloc INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = chờ kiểm tra
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEADD(DAY, -31, @HomNay));
        SET @kq = (
            SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, COALESCE(t.HoTen, k.HoTen) AS HoTen, n.NhanSuId, n.DangKyId,
                   CASE WHEN n.NhanSuId IS NULL THEN 'THOIVU' ELSE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi,
                   n.CanhBao, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                   ISNULL(n.NguoiKiemTraTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiKiemTra, n.DuAnId)) AS NguoiKiemTraTT,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId WHERE a.Loai = 'CHAM' AND a.Data IS NOT NULL AND l.Ngay = n.Ngay AND l.DuAnId = n.DuAnId
                      AND ((n.NhanSuId IS NOT NULL AND l.NhanSuId = n.NhanSuId) OR (n.NhanSuId IS NULL AND l.DangKyId = n.DangKyId))) AS SoAnh,
                   CONVERT(VARCHAR(5), COALESCE(n.GioVao, dl.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(n.GioRa, dl.GioRa), 108) AS GioRa, n.TrangThai, n.Nguon, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet) AS NguoiDuyet, n.LyDo,
                   (SELECT TOP 1 CAST(l.ThietBiLech AS INT) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId)) AND l.ThietBiLech = 1) AS ThietBiLech,
                   (SELECT MAX(l.KhoangCachM) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhoangCachM,
                   (SELECT MAX(CAST(l.NgoaiPhamVi AS INT)) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS NgoaiPhamVi,
                   (SELECT MAX(CASE WHEN l.LAT IS NULL THEN 1 ELSE 0 END) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhongGps,
                   (SELECT TOP 1 BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = n.DuAnId) AS BanKinhM,
                   JSON_QUERY((SELECT d.* FROM dbo.fn_CL_CHAMNHANH_DoiChieu(n.NhanSuId, n.DuAnId, n.Ngay) d WHERE n.NhanSuId IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DoiChieu,
                   JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS Id, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, cv.DinhMuc AS DonViTinh, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong,
                                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0) AS SoChungTu,
                                             (SELECT q.ChungTu FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = x.CongViecId) AS ChungTu,
                                             ps.PhatSinh   -- 06/12/2026: việc phát sinh ngoài dự kiến (đề xuất) — fn_CL_CHAMNHANH_PhatSinh
                                      FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
            FROM dbo.CL_CHAMNHANH_NGAY n
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = n.DangKyId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE n.NhanSuId IS NOT NULL AND c.NhanSuId = n.NhanSuId AND CAST(c.Ngay AS DATE) = n.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            WHERE n.DuAnId = @DuAnId AND n.Ngay >= @TuNgay AND ((@TTloc IS NULL AND n.TrangThai IN (0, 2)) OR n.TrangThai = @TTloc)
            ORDER BY n.Ngay DESC, COALESCE(t.HoTen, k.HoTen) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('tk-duyet', 'tk-tuchoi')
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT n.Id FROM OPENJSON(@j, '$.Ids') o JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = TRY_CONVERT(UNIQUEIDENTIFIER, o.value)
        WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2);
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51361, N'Chưa chọn bản ghi chờ kiểm tra.', 1;
        DECLARE @SoDuyet INT = 0, @SoBoQua INT = 0, @nid UNIQUEIDENTIFIER;
        BEGIN TRAN;
        -- người duyệt sửa giờ / sản lượng ngay trên dòng trước khi duyệt
        UPDATE x SET TGian = s.TGian, OT_TGian = s.OT_TGian, KLuong = s.KLuong, OT_KLuong = s.OT_KLuong, CongViecId = ISNULL(s.CongViecId, x.CongViecId)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        WHERE x.NgayId IN (SELECT Id FROM @ids);
        IF @u LIKE N'ns:%'
        BEGIN   -- cấp 1: KIỂM TRA / XÁC NHẬN (đã áp số sửa ở trên) — chờ người có tài khoản duyệt
            UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE() WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', N'Kiểm tra / xác nhận ' + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày công (chờ duyệt)', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            COMMIT;
            SELECT (SELECT @SoDuyet AS SoKiemTra, 0 AS SoDuyet, 0 AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'tk-tuchoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(JSON_VALUE(@j, '$.LyDo'), 300) WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
        END
        ELSE
        BEGIN
            DECLARE cn CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL;
            OPEN cn; FETCH NEXT FROM cn INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nid, @u; SET @SoDuyet = @SoDuyet + 1; FETCH NEXT FROM cn INTO @nid; END
            CLOSE cn; DEALLOCATE cn;
            SET @SoBoQua = (SELECT COUNT(*) FROM @ids) - @SoDuyet;   -- người mới chưa duyệt hồ sơ: phải duyệt ở «Nhân sự mới»
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', CASE WHEN @iLenh = 'tk-duyet' THEN N'Duyệt ' ELSE N'Từ chối ' END + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày tự chấm / tự khai', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT @SoDuyet AS SoDuyet, @SoBoQua AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHÂN SỰ MỚI đăng ký qua QR điểm ---------- */
    IF @iLenh = 'dk-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.HoTen, k.SDT, k.CCCD, k.TrangThai, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, tt.HoTen AS ToTruong, k.LyDo, k.NguoiDuyet, ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                   k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                   dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                   (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong
            FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
            WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3) OR k.NgayTao > DATEADD(DAY, -30, GETDATE()))
            ORDER BY k.TrangThai, k.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'anh-log'   -- ảnh của 1 lượt chấm (nhật ký): chấm hộ có ảnh người được chấm tại chỗ
    BEGIN
        SELECT (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId
                WHERE a.LogId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')) AND l.DuAnId = @DuAnId AND a.Data IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'anh-ngay'   -- ảnh chụp thực tế + vị trí từng lượt chấm của 1 ngày (để duyệt bản gắn cờ)
    BEGIN
        DECLARE @NgA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA2 UNIQUEIDENTIFIER, @DkA2 UNIQUEIDENTIFIER, @NgayA DATE;
        SELECT @NsA2 = NhanSuId, @DkA2 = DangKyId, @NgayA = Ngay FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgA AND DuAnId = @DuAnId;
        IF @NgayA IS NULL THROW 51366, N'Không tìm thấy ngày công.', 1;
        SET @kq = (SELECT l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS LucGui, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe,
                          (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id AND a.Data IS NOT NULL) AS B64
                   FROM dbo.CL_CHAMNHANH_LOG l
                   WHERE l.DuAnId = @DuAnId AND l.Ngay = @NgayA AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((@NsA2 IS NOT NULL AND l.NhanSuId = @NsA2) OR (@NsA2 IS NULL AND l.DangKyId = @DkA2))
                   ORDER BY l.GioGhi FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'dk-anh'
    BEGIN
        DECLARE @DkA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @DkA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkA AND DuAnId = @DuAnId) THROW 51362, N'Không tìm thấy đăng ký.', 1;
        IF @NsA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsA) THROW 51362, N'Không thuộc dự án.', 1;
        SET @kq = (SELECT a.Loai, CONVERT(VARCHAR(16), a.NgayTao, 120) AS NgayTao, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                   FROM dbo.CL_CHAMNHANH_ANH a WHERE a.Data IS NOT NULL AND ((@DkA IS NOT NULL AND a.DangKyId = @DkA) OR (@NsA IS NOT NULL AND a.NhanSuId = @NsA)) ORDER BY a.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('dk-duyet', 'dk-tuchoi')
    BEGIN
        DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @HT NVARCHAR(200), @SD VARCHAR(20), @CC VARCHAR(20), @TTr UNIQUEIDENTIFIER;
        SELECT @HT = HoTen, @SD = SDT, @CC = CCCD, @TTr = ToTruongId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId AND TrangThai IN (0, 3);
        IF @HT IS NULL THROW 51363, N'Đăng ký không còn ở trạng thái chờ duyệt.', 1;
        BEGIN TRAN;
        -- TRẢ LẠI ĐỂ SỬA: người đăng ký quét mã sẽ thấy lý do + nút sửa; vẫn chấm công tạm tính được
        IF @iLenh = 'dk-tuchoi' AND UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), '')) = 'SUA'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 3, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Thông tin chưa đúng, cần sửa lại'), 300) WHERE Id = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 3 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'dk-tuchoi'
        BEGIN   -- KHÔNG CHO THAM GIA (đăng ký ảo / sai người): huỷ toàn bộ dữ liệu; điện thoại quét lại sẽ thấy lý do
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N'Từ chối'), 300) WHERE Id = @DkId;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Từ chối đăng ký' WHERE DangKyId = @DkId AND TrangThai = 1;
            DELETE x FROM dbo.CL_CHAMNHANH_TUKHAI x JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = x.NgayId WHERE g.DangKyId = @DkId;
            DELETE dbo.CL_CHAMNHANH_NGAY WHERE DangKyId = @DkId;
            UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 0 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- duyệt chính thức: người duyệt sửa chính tả họ tên / SĐT / CCCD nếu cần
        SET @HT = ISNULL(NULLIF(dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), N''), @HT);
        SET @SD = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @SD);
        SET @CC = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @CC);
        IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND (dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CC OR dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SD))
        BEGIN ROLLBACK; THROW 51364, N'SĐT hoặc CCCD đã có hồ sơ — kiểm tra trùng trước khi duyệt.', 1; END
        DECLARE @NsMoi UNIQUEIDENTIFIER = NEWID(), @ToMoi UNIQUEIDENTIFIER, @DvMoi UNIQUEIDENTIFIER;
        SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TTr AND ISNULL(IsDeleted, 0) = 0;
        IF @ToMoi IS NULL SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        SELECT @DvMoi = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        VALUES (@NsMoi, 'CTV-' + @CC, @HT, @CC, @SD, 9, @ToMoi, @DvMoi, GETDATE(), @u, GETDATE(), @u, 1, 0);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToMoi, @NsMoi, GETDATE(), @u, GETDATE(), @u, 0);
        UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NhanSuId = @NsMoi, HoTen = @HT, SDT = @SD, CCCD = @CC, NguoiDuyet = @u, NgayDuyet = GETDATE() WHERE Id = @DkId;
        UPDATE dbo.CL_CHAMNHANH_THE SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_ANH SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_LOG SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        -- công / sản lượng tạm tính → hợp lệ (ghi bảng công)
        UPDATE dbo.CL_CHAMNHANH_NGAY SET NhanSuId = @NsMoi, DangKyId = NULL, TrangThai = 0 WHERE DangKyId = @DkId AND TrangThai = 2;
        DECLARE @nd UNIQUEIDENTIFIER, @SoNgayDuyet INT = 0;
        DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsMoi AND DuAnId = @DuAnId AND TrangThai = 0;
        OPEN cg; FETCH NEXT FROM cg INTO @nd;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nd, @u; SET @SoNgayDuyet = @SoNgayDuyet + 1; FETCH NEXT FROM cg INTO @nd; END
        CLOSE cg; DEALLOCATE cg;
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT 1 AS Duyet, CAST(@NsMoi AS VARCHAR(36)) AS NhanSuId, @HT AS HoTen, @SoNgayDuyet AS SoNgay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'tb-go'   -- gỡ khoá điện thoại để người đó kích hoạt lại trên máy mới
    BEGIN
        UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Gỡ khoá điện thoại'
        FROM dbo.CL_CHAMNHANH_THE x
        WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds'))
          AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        SELECT (SELECT @@ROWCOUNT AS SoGo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- đặt vị trí dự án (điểm chấm công tại hiện trường) ---------- */
    IF @iLenh = 'vitri'
    BEGIN
        DECLARE @BKm INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKm < 50 SET @BKm = 50; IF @BKm > 5000 SET @BKm = 5000;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BKm, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @Lat, @Lon, @BKm, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BKm AS BanKinhM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- QR điểm chấm công của dự án (in dán tại công trường) ---------- */
    IF @iLenh = 'diem-the'
    BEGIN
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đổi mã (bảo mật)'), 300) WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)
            INSERT dbo.CL_CHAMNHANH_THE (Loai, DuAnId, Token, NguoiCap) VALUES ('DIEM', @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u);
        SELECT (SELECT TOP 1 x.Token, CONVERT(VARCHAR(10), x.NgayCap, 23) AS NgayCap, x.NguoiCap,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.Loai = 'THIETBI' AND z.TrangThai = 1 AND z.DuAnId = @DuAnId) AS SoThietBi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thẻ QR cá nhân: danh sách (kèm token để in) ---------- */
    IF @iLenh = 'the-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   th.Token, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCap, th.NguoiCap, CONVERT(VARCHAR(16), th.LanDungCuoi, 120) AS LanDungCuoi, th.SoLanDung,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 0 AND z.Loai = 'CANHAN') AS SoTheDaThuHoi,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayCap, 23) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 1 AND z.Loai = 'THIETBI') AS DienThoaiTu
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.LanDungCuoi, x.SoLanDung FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- thẻ QR cá nhân: phát / cấp lại / thu hồi ---------- */
    IF @iLenh IN ('the-cap', 'the-thuhoi')
    BEGIN
        DECLARE @CapLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0), @LyDoTH NVARCHAR(300) = LEFT(JSON_VALUE(@j, '$.LyDo'), 300);
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT x.NhanSuId FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS NhanSuId) x
            WHERE x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51316, N'Chưa chọn người thuộc nhân lực dự án.', 1;
        DECLARE @SoThuHoi INT = 0, @SoCap INT = 0;
        BEGIN TRAN;
        IF @iLenh = 'the-thuhoi' OR @CapLai = 1
        BEGIN
            UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = ISNULL(@LyDoTH, CASE WHEN @CapLai = 1 THEN N'Cấp lại thẻ' ELSE N'Thu hồi' END)
            FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN';
            SET @SoThuHoi = @@ROWCOUNT;
        END
        IF @iLenh = 'the-cap'
        BEGIN
            INSERT dbo.CL_CHAMNHANH_THE (Loai, NhanSuId, DuAnId, Token, NguoiCap)
            SELECT 'CANHAN', d.NhanSuId, @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u
            FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN');
            SET @SoCap = @@ROWCOUNT;
            UPDATE x SET DuAnId = @DuAnId FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN' AND ISNULL(x.DuAnId, '00000000-0000-0000-0000-000000000000') <> @DuAnId;
        END
        COMMIT;
        SELECT (SELECT @SoCap AS SoCap, @SoThuHoi AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- nhật ký chấm (kiểm soát gian lận) ---------- */
    IF @iLenh = 'log'
    BEGIN
        SET @kq = (
            SELECT TOP 300 l.Id, CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian, l.CachCham, l.KetQua, l.LyDo, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS GioGhi,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) AS NguoiCham, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.NgoaiPhamVi, l.ThietBiLech, l.IP, l.ThietBi,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh
            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
            WHERE l.DuAnId = @DuAnId AND (l.Ngay = @Ngay OR (l.Ngay IS NULL AND CAST(l.ThoiGian AS DATE) = @Ngay))
            ORDER BY l.Id DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END
GO


CREATE OR ALTER PROCEDURE dbo.sp_CV_CUOITHANG
    @iLenh   VARCHAR(30),
    @iJson   NVARCHAR(MAX) = N'{}',
    @iNguoi  NVARCHAR(100) = NULL,
    @iQuanLy BIT = 0                  -- 1: BE đã kiểm quyền Duyệt «Quản lý công việc» (hoặc ceo/admin)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0);
    IF dbo.fn_HT_LaCeo(@iNguoi) = 1 SET @iQuanLy = 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Ky CHAR(7) = JSON_VALUE(@iJson, '$.Ky');
    IF @Ky IS NULL OR TRY_CAST(@Ky + '-01' AS DATE) IS NULL
        SET @Ky = CONVERT(CHAR(7), CASE WHEN DAY(@HomNay) <= 20 THEN DATEADD(MONTH, -1, @HomNay) ELSE @HomNay END, 126);
    DECLARE @d1 DATE = CAST(@Ky + '-01' AS DATE);
    DECLARE @KyBatDau CHAR(7) = ISNULL((SELECT JSON_VALUE(GiaTri, '$.KyBatDau') FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_CUOITHANG' AND ISJSON(GiaTri) = 1), '2026-12');
    DECLARE @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
    DECLARE @old NVARCHAR(MAX);

    IF @lenh = 'ds'
    BEGIN
        /* sinh kỳ (chỉ kỳ hiện tại / đã qua, không sinh trước cho tương lai xa) */
        IF @d1 <= DATEADD(MONTH, 1, @HomNay) AND @Ky >= @KyBatDau
            INSERT dbo.CV_CUOITHANG_KQ (MauId, Ky, NguoiId, NoiDung, HanChot, LoaiTre)
            SELECT m.Id, @Ky, m.NguoiId, m.NoiDung,
                   CASE WHEN m.HanNgay IS NULL THEN EOMONTH(@d1)
                        ELSE DATEADD(DAY, CASE WHEN m.HanNgay > DAY(EOMONTH(DATEADD(MONTH, CAST(m.HanThangSau AS INT), @d1))) THEN DAY(EOMONTH(DATEADD(MONTH, CAST(m.HanThangSau AS INT), @d1))) ELSE m.HanNgay END - 1,
                                     DATEADD(MONTH, CAST(m.HanThangSau AS INT), @d1)) END,
                   m.LoaiTre
            FROM dbo.CV_CUOITHANG_MAU m
            WHERE m.DangDung = 1 AND (m.ChuKy = 'THANG' OR (m.ChuKy = 'QUY' AND MONTH(@d1) IN (3, 6, 9, 12)))
              AND NOT EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_KQ k WHERE k.MauId = m.Id AND k.Ky = @Ky);

        DECLARE @cuaToi BIT = CASE WHEN JSON_VALUE(@iJson, '$.CuaToi') IN ('true', '1') OR @iQuanLy = 0 THEN 1 ELSE 0 END;
        DECLARE @nam INT = YEAR(@d1), @nuaDau BIT = CASE WHEN MONTH(@d1) <= 6 THEN 1 ELSE 0 END;
        ;WITH k AS (
            SELECT k.*, m.TenNguoi, m.Stt, m.ChuKy, m.XuLyTre, m.LienKet, m.NguoiId MauNguoiId,
                   Tre = CASE WHEN (k.TrangThai = 0 AND k.HanChot < @HomNay) OR (k.TrangThai = 1 AND CAST(k.NgayXong AS DATE) > k.HanChot) THEN 1 ELSE 0 END
            FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId)
        SELECT (SELECT
            Ky = @Ky, LaQuanLy = @iQuanLy, KyBatDau = @KyBatDau,
            Dong = (SELECT k.Id, k.MauId, k.Ky, CAST(ISNULL(k.NguoiId, k.MauNguoiId) AS VARCHAR(36)) NguoiId,
                        COALESCE(NULLIF(LTRIM(CONCAT(t.HoLot, N' ', t.Ten)), N''), k.TenNguoi, N'(chưa gán)') TenNguoi, t.UserName,
                        k.Stt, k.NoiDung, k.ChuKy, k.HanChot, DATEDIFF(DAY, @HomNay, k.HanChot) ConNgay, k.LoaiTre, k.XuLyTre, k.LienKet,
                        k.TrangThai, k.NgayXong, k.NguoiXong, k.MinhChung, k.GhiChu, k.Tre,
                        TinhLoi = CASE WHEN k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END,
                        k.BoLoi, k.LyDoBoLoi, k.NguoiBoLoi,
                        CuaToi = CASE WHEN ISNULL(k.NguoiId, k.MauNguoiId) = @TkId THEN 1 ELSE 0 END
                    FROM k LEFT JOIN dbo.TAIKHOAN t ON t.Id = ISNULL(k.NguoiId, k.MauNguoiId)
                    WHERE k.Ky = @Ky AND (@cuaToi = 0 OR ISNULL(k.NguoiId, k.MauNguoiId) = @TkId)
                    ORDER BY COALESCE(t.Ten, k.TenNguoi), k.Stt FOR JSON PATH, INCLUDE_NULL_VALUES),
            /* tổng lỗi theo người: kỳ này, nửa năm của kỳ, cả năm (chỉ đếm — không tự trừ thưởng) */
            Loi = (SELECT CAST(ISNULL(k.NguoiId, k.MauNguoiId) AS VARCHAR(36)) NguoiId,
                       COALESCE(NULLIF(MAX(LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), N''), MAX(k.TenNguoi), N'(chưa gán)') TenNguoi,
                       SUM(CASE WHEN k.Ky = @Ky THEN 1 ELSE 0 END) TongKy,
                       SUM(CASE WHEN k.Ky = @Ky AND k.TrangThai IN (1, 3) THEN 1 ELSE 0 END) XongKy,
                       SUM(CASE WHEN k.Ky = @Ky AND k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END) LoiKy,
                       SUM(CASE WHEN LEFT(k.Ky, 4) = CAST(@nam AS CHAR(4)) AND ((@nuaDau = 1 AND RIGHT(k.Ky, 2) <= '06') OR (@nuaDau = 0 AND RIGHT(k.Ky, 2) > '06'))
                                 AND k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END) LoiNuaNam,
                       SUM(CASE WHEN LEFT(k.Ky, 4) = CAST(@nam AS CHAR(4)) AND k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END) LoiNam
                   FROM k LEFT JOIN dbo.TAIKHOAN t ON t.Id = ISNULL(k.NguoiId, k.MauNguoiId)
                   WHERE LEFT(k.Ky, 4) = CAST(@nam AS CHAR(4)) AND k.Ky <= @Ky AND (@cuaToi = 0 OR ISNULL(k.NguoiId, k.MauNguoiId) = @TkId)
                   GROUP BY ISNULL(k.NguoiId, k.MauNguoiId), CASE WHEN ISNULL(k.NguoiId, k.MauNguoiId) IS NULL THEN k.TenNguoi END
                   HAVING SUM(CASE WHEN k.Ky = @Ky THEN 1 ELSE 0 END) > 0
                   FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'xong'     -- đánh dấu xong / không phát sinh / mở lại (TrangThai 1 | 3 | 0)
    BEGIN
        DECLARE @chu UNIQUEIDENTIFIER, @mn UNIQUEIDENTIFIER;
        SELECT @chu = k.NguoiId, @mn = m.NguoiId FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId WHERE k.Id = @Id;
        IF @@ROWCOUNT = 0 THROW 51801, N'Không tìm thấy việc.', 1;
        IF @iQuanLy = 0 AND ISNULL(ISNULL(@chu, @mn), '00000000-0000-0000-0000-000000000000') <> ISNULL(@TkId, '00000000-0000-0000-0000-000000000001')
            THROW 51802, N'Chỉ người được giao hoặc người có quyền duyệt Quản lý công việc mới đánh dấu việc này.', 1;
        DECLARE @tt TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT), 1);
        IF @tt NOT IN (0, 1, 3) THROW 51803, N'Trạng thái không hợp lệ.', 1;
        SET @old = (SELECT * FROM dbo.CV_CUOITHANG_KQ WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRAN;
        UPDATE dbo.CV_CUOITHANG_KQ SET TrangThai = @tt,
            NgayXong = CASE WHEN @tt = 0 THEN NULL WHEN TrangThai = 0 THEN GETDATE() ELSE NgayXong END,
            NguoiXong = CASE WHEN @tt = 0 THEN NULL WHEN TrangThai = 0 THEN @iNguoi ELSE NguoiXong END,
            MinhChung = JSON_VALUE(@iJson, '$.MinhChung'), GhiChu = JSON_VALUE(@iJson, '$.GhiChu')
        WHERE Id = @Id;
        INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('KQ', @Id, CASE WHEN @tt = 0 THEN 'MO' ELSE 'XONG' END, @old, @iNguoi);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'boloi'    -- quản lý bỏ lỗi / tính lại lỗi (bắt buộc lý do khi bỏ)
    BEGIN
        IF @iQuanLy = 0 THROW 51804, N'Cần quyền duyệt Quản lý công việc.', 1;
        DECLARE @bo BIT = CASE WHEN JSON_VALUE(@iJson, '$.BoLoi') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), '');
        IF @bo = 1 AND @lyDo IS NULL THROW 51805, N'Nhập lý do bỏ lỗi.', 1;
        SET @old = (SELECT * FROM dbo.CV_CUOITHANG_KQ WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51801, N'Không tìm thấy việc.', 1;
        BEGIN TRAN;
        UPDATE dbo.CV_CUOITHANG_KQ SET BoLoi = @bo, LyDoBoLoi = @lyDo, NguoiBoLoi = @iNguoi, NgayBoLoi = GETDATE() WHERE Id = @Id;
        INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('KQ', @Id, CASE WHEN @bo = 1 THEN 'BOLOI' ELSE 'TINHLOI' END, @old, @iNguoi);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'mau-ds'
    BEGIN
        SELECT (SELECT KyBatDau = @KyBatDau,
            Mau = (SELECT m.Id, CAST(m.NguoiId AS VARCHAR(36)) NguoiId, m.TenNguoi, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen,
                          m.Stt, m.NoiDung, m.ChuKy, m.HanNgay, m.HanThangSau, m.LoaiTre, m.XuLyTre, m.LienKet, m.DangDung, m.NguoiSua, m.NgaySua
                   FROM dbo.CV_CUOITHANG_MAU m LEFT JOIN dbo.TAIKHOAN t ON t.Id = m.NguoiId
                   ORDER BY m.DangDung DESC, COALESCE(t.Ten, m.TenNguoi), m.Stt FOR JSON PATH, INCLUDE_NULL_VALUES),
            TaiKhoan = (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen FROM dbo.TAIKHOAN t
                        WHERE t.IsDeleted = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY t.Ten, t.HoLot FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'mau-luu'
    BEGIN
        IF @iQuanLy = 0 THROW 51804, N'Cần quyền duyệt Quản lý công việc.', 1;
        DECLARE @Nd NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), '');
        IF @Nd IS NULL THROW 51806, N'Chưa nhập nội dung việc.', 1;
        DECLARE @Ck VARCHAR(10) = ISNULL(UPPER(JSON_VALUE(@iJson, '$.ChuKy')), 'THANG');
        IF @Ck NOT IN ('THANG', 'QUY') THROW 51807, N'Chu kỳ không hợp lệ.', 1;
        DECLARE @Han INT = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.HanNgay'), '') AS INT);
        IF @Han IS NOT NULL AND @Han NOT BETWEEN 1 AND 31 THROW 51808, N'Hạn ngày phải từ 1 đến 31 (để trống = cuối tháng).', 1;
        DECLARE @Lt VARCHAR(10) = NULLIF(UPPER(JSON_VALUE(@iJson, '$.LoaiTre')), '');
        IF @Lt IS NOT NULL AND @Lt NOT IN ('LOI', 'GOM', 'CHAN') THROW 51809, N'Cách xử lý trễ không hợp lệ.', 1;
        DECLARE @Ng UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NguoiId') AS UNIQUEIDENTIFIER);
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_MAU WHERE Id = @Id)
        BEGIN
            INSERT dbo.CV_CUOITHANG_MAU (NoiDung, NguoiSua) VALUES (@Nd, @iNguoi);
            SET @Id = SCOPE_IDENTITY();
            INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, Nguoi) VALUES ('MAU', @Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.CV_CUOITHANG_MAU WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('MAU', @Id, 'SUA', @old, @iNguoi);
        END
        UPDATE dbo.CV_CUOITHANG_MAU SET NguoiId = @Ng,
            TenNguoi = COALESCE(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TenNguoi'))), ''), (SELECT Ten FROM dbo.TAIKHOAN WHERE Id = @Ng), TenNguoi),
            Stt = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Stt') AS INT), Stt), NoiDung = @Nd, ChuKy = @Ck, HanNgay = @Han,
            HanThangSau = CASE WHEN JSON_VALUE(@iJson, '$.HanThangSau') IN ('false', '0') THEN 0 ELSE 1 END,
            LoaiTre = @Lt, XuLyTre = JSON_VALUE(@iJson, '$.XuLyTre'), LienKet = JSON_VALUE(@iJson, '$.LienKet'),
            DangDung = CASE WHEN JSON_VALUE(@iJson, '$.DangDung') IN ('false', '0') THEN 0 ELSE 1 END,
            NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        -- kỳ chưa chốt (việc chưa xong) của mẫu này nhận người mới — kỳ đã xong giữ nguyên bản chụp
        UPDATE dbo.CV_CUOITHANG_KQ SET NguoiId = @Ng WHERE MauId = @Id AND TrangThai = 0;
        COMMIT;
        SELECT (SELECT @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'cauhinh-luu'     -- kỳ bắt đầu theo dõi
    BEGIN
        IF @iQuanLy = 0 THROW 51804, N'Cần quyền duyệt Quản lý công việc.', 1;
        DECLARE @kbd CHAR(7) = JSON_VALUE(@iJson, '$.KyBatDau');
        IF @kbd IS NULL OR TRY_CAST(@kbd + '-01' AS DATE) IS NULL THROW 51810, N'Kỳ bắt đầu dạng yyyy-MM.', 1;
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri ELSE N'{}' END, '$.KyBatDau', @kbd), NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Khoa = 'CV_CUOITHANG';
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'ls'       -- lịch sử: {Bang: MAU|KQ, Id}
    BEGIN
        SELECT (SELECT TOP 200 l.HanhDong, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CV_CUOITHANG_LS l
                WHERE l.Bang = ISNULL(JSON_VALUE(@iJson, '$.Bang'), 'KQ') AND l.RefId = @Id ORDER BY l.ThoiGian DESC, l.Id DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    ;THROW 51800, N'Lệnh không hợp lệ.', 1;
END
GO


/* CỔNG JSON (1 cột Json). @iNguoi = tài khoản đăng nhập; trống = trang quét mã của người lao động (chỉ lệnh cong-*).
   QUẢN LÝ:  tq (các dự án của tôi + số chờ duyệt / trả lại / đang làm / tin mới) · ds (danh sách người lao động 1 dự án)
             ls (dòng thời gian 1 người) · tim (tìm hồ sơ để bổ sung) · them · nghi · nhanlai · tn-ds · tn-gui
   CÔNG KHAI (Token thẻ QR cá nhân hoặc ThietBi điện thoại đã khoá): cong-xem · cong-gui */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LAODONG
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL,
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @NsId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
    DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
    DECLARE @Rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    SET @iIP = LEFT(@iIP, 64);

    /* =============================== CÔNG KHAI: người lao động xem / gửi ý kiến =============================== */
    IF @iLenh LIKE 'cong-%'
    BEGIN
        DECLARE @tok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), '')))), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER;
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
        END
        -- thẻ điện thoại chung nhiều dự án (DuAnId trống): lấy dự án đang quét (mã điểm) hoặc dự án gần nhất đang làm
        DECLARE @DiemTok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @TheId IS NOT NULL AND LEN(@DiemTok) = 40 AND @DiemTok NOT LIKE '%[^0-9a-f]%'
            SELECT @DaQ = ISNULL((SELECT TOP 1 DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @DiemTok AND TrangThai = 1 AND Loai = 'DIEM'), @DaQ);
        IF @TheId IS NOT NULL AND @DaQ IS NULL AND @NsQ IS NOT NULL
            SELECT TOP 1 @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsQ ORDER BY Ngay DESC;
        IF @TheId IS NULL OR @DaQ IS NULL OR (@NsQ IS NULL AND @DkQ IS NULL)
            THROW 51601, N'Chưa xác định được người lao động (thẻ QR đã thu hồi hoặc điện thoại chưa kích hoạt).', 1;

        IF @iLenh = 'cong-gui'
        BEGIN
            DECLARE @NdL NVARCHAR(1000) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 1000)));
            IF LEN(@NdL) < 2 THROW 51602, N'Nhập nội dung ý kiến.', 1;
            IF (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN WHERE Chieu = 'LD' AND DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@NsQ IS NULL AND DangKyId = @DkQ))
                  AND ThoiGian > DATEADD(HOUR, -1, GETDATE())) >= 10
                THROW 51603, N'Bạn đã gửi nhiều ý kiến trong 1 giờ qua. Vui lòng chờ người quản lý trả lời.', 1;
            DECLARE @TenL NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsQ), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ), N'Người lao động');
            INSERT dbo.CL_DUAN_TINNHAN (DuAnId, NhanSuId, DangKyId, Chieu, NoiDung, NguoiGui, IP) VALUES (@DaQ, @NsQ, @DkQ, 'LD', @NdL, @TenL, @iIP);
            -- báo người quản lý dự án: chủ trì + người được CEO phân công quản lý chấm công dự án (có tài khoản); không ai thì ceo
            BEGIN TRY
                DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
                INSERT @Den SELECT DISTINCT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ AND d.NguoiChuTriId IS NOT NULL;
                INSERT @Den SELECT DISTINCT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE q.TrangThai = 1 AND q.DuAnId = @DaQ AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = a.Id);
                IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
                DECLARE @MaL NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaQ);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), @Rong, UserId, 'NHAC', LEFT(N'Ý kiến người lao động · ' + @TenL + N' · ' + ISNULL(@MaL, N''), 300),
                       (SELECT Nd = LEFT(@NdL, 500), Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/PhanCongDuAn/Index?ld=' + LOWER(CAST(@DaQ AS VARCHAR(36))), 'info', 0, 0, GETDATE(), N'laodong', GETDATE() FROM @Den;
            END TRY BEGIN CATCH END CATCH   -- lỗi thông báo không chặn việc gửi ý kiến
        END
        -- tin nhắn riêng của người quản lý gửi mình → đã xem
        UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
        WHERE Chieu = 'QL' AND DaXem = 0 AND DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@NsQ IS NULL AND DangKyId = @DkQ));
        SET @kq = (SELECT TOP 50 t.Id, t.Chieu, t.NoiDung, CASE WHEN t.Chieu = 'QL' THEN t.NguoiGui END AS NguoiGui, CONVERT(VARCHAR(16), t.ThoiGian, 120) AS ThoiGian,
                          CASE WHEN t.NhanSuId IS NULL AND t.DangKyId IS NULL THEN 1 ELSE 0 END AS CaDuAn, CAST(t.DaXem AS INT) AS DaXem
                   FROM dbo.CL_DUAN_TINNHAN t
                   WHERE t.DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND t.NhanSuId = @NsQ) OR (@NsQ IS NULL AND t.DangKyId = @DkQ)
                                              OR (t.Chieu = 'QL' AND t.NhanSuId IS NULL AND t.DangKyId IS NULL))
                   ORDER BY t.ThoiGian DESC FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, JSON_QUERY(ISNULL(@kq, N'[]')) AS Tin FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* =============================== NGƯỜI QUẢN LÝ (đăng nhập) =============================== */
    IF @u IS NULL THROW 51610, N'Vui lòng đăng nhập.', 1;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;

    /* ---------- TỔNG QUAN các dự án của tôi ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Da TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Q TINYINT);
        INSERT @Da
        SELECT d.Id, dbo.fn_CL_CHAMNHANH_Quyen(@u, d.Id) | CASE WHEN d.NguoiChuTriId = @TkId THEN 3 ELSE 0 END
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND (d.NguoiChuTriId = @TkId OR @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @TkId AND q.TrangThai = 1 AND (q.DuAnId IS NULL OR q.DuAnId = d.Id)))
          AND (EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0)
               OR EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE t WHERE t.DuAnId = d.Id AND t.Loai = 'DIEM' AND t.TrangThai = 1)
               OR d.NguoiChuTriId = @TkId);
        DELETE @Da WHERE Q = 0;
        SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, x.Q AS Quyen,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS ChoDuyet,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 3) AS TraLai,
                          (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS DangLam,
                          (SELECT COUNT(DISTINCT ISNULL(CAST(g.NhanSuId AS VARCHAR(36)), CAST(g.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.Ngay = @HomNay) AS ChamHomNay,
                          (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN t WHERE t.DuAnId = d.Id AND t.Chieu = 'LD' AND t.DaXem = 0) AS TinMoi,
                          CONVERT(VARCHAR(16), (SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id), 120) AS DangKyGanNhat
                   FROM @Da x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
                   ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai IN (0, 3))
                                   OR EXISTS (SELECT 1 FROM dbo.CL_DUAN_TINNHAN t WHERE t.DuAnId = d.Id AND t.Chieu = 'LD' AND t.DaXem = 0) THEN 0 ELSE 1 END, d.MaDuAn
                   FOR JSON PATH);
        -- dòng mới nhất mọi dự án (đăng ký / duyệt / trả lại / từ chối / thêm / cho nghỉ / ý kiến) — 30 ngày
        DECLARE @Moi NVARCHAR(MAX) = (
            SELECT TOP 40 e.Loai, e.HoTen, e.NoiDung, e.Nguoi, CONVERT(VARCHAR(16), e.ThoiGian, 120) AS ThoiGian, CAST(e.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn
            FROM (
                SELECT k.DuAnId, 'DANGKY' AS Loai, k.HoTen, CAST(NULL AS NVARCHAR(500)) AS NoiDung, CAST(NULL AS NVARCHAR(200)) AS Nguoi, k.NgayTao AS ThoiGian FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Da x ON x.Id = k.DuAnId WHERE k.NgayTao > DATEADD(DAY, -30, GETDATE())
                UNION ALL
                SELECT k.DuAnId, CASE k.TrangThai WHEN 1 THEN 'DUYET' WHEN 3 THEN 'TRALAI' WHEN 9 THEN 'TUCHOI' END, k.HoTen, k.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet), k.NgayDuyet
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Da x ON x.Id = k.DuAnId WHERE k.NgayDuyet > DATEADD(DAY, -30, GETDATE()) AND k.TrangThai IN (1, 3, 9)
                UNION ALL
                SELECT l.DuAnId, l.Loai, t.HoTen, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CL_DUAN_LAODONG_LS l JOIN @Da x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId WHERE l.ThoiGian > DATEADD(DAY, -30, GETDATE())
                UNION ALL
                SELECT m.DuAnId, 'YKIEN', m.NguoiGui, LEFT(m.NoiDung, 200), NULL, m.ThoiGian FROM dbo.CL_DUAN_TINNHAN m JOIN @Da x ON x.Id = m.DuAnId WHERE m.Chieu = 'LD' AND m.ThoiGian > DATEADD(DAY, -30, GETDATE())
            ) e JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = e.DuAnId
            ORDER BY e.ThoiGian DESC FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, JSON_QUERY(ISNULL(@Moi, N'[]')) AS MoiNhat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 51611, N'Chọn dự án.', 1;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) | CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @TkId) THEN 3 ELSE 0 END;
    IF @Q = 0 THROW 51612, N'Bạn chưa được phân công quản lý người lao động của dự án này (chủ trì dự án hoặc CEO phân công ở tab Chấm công).', 1;
    IF (@Q & 2) = 0 AND @iLenh IN ('them', 'nghi', 'nhanlai', 'tn-gui')
        THROW 51613, N'Bạn chỉ có quyền xem người lao động của dự án này.', 1;

    /* ---------- DANH SÁCH NGƯỜI LAO ĐỘNG (mọi trạng thái) ---------- */
    IF @iLenh = 'ds'
    BEGIN
        CREATE TABLE #r (Kieu CHAR(2), NhanSuId UNIQUEIDENTIFIER NULL, DangKyId UNIQUEIDENTIFIER NULL, TrangThai VARCHAR(10), NgayVao DATETIME NULL, DenNgay DATE NULL, VaiTro NVARCHAR(200) NULL, ToId UNIQUEIDENTIFIER NULL);
        INSERT #r (Kieu, NhanSuId, TrangThai, VaiTro, ToId)
        SELECT 'NS', nl.NhanSuId, 'DANGLAM', nl.VaiTro, TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl;
        -- sắp vào (đợt làm việc bắt đầu sau hôm nay)
        INSERT #r (Kieu, NhanSuId, TrangThai, NgayVao, DenNgay, VaiTro)
        SELECT 'NS', n.NhanSuId, 'SAPVAO', MIN(n.TuNgay), MAX(n.DenNgay), MAX(n.VaiTro) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TuNgay > @HomNay AND NOT EXISTS (SELECT 1 FROM #r r WHERE r.NhanSuId = n.NhanSuId) GROUP BY n.NhanSuId;
        -- đã nghỉ / hết đợt trong 365 ngày
        INSERT #r (Kieu, NhanSuId, TrangThai)
        SELECT DISTINCT 'NS', x.NhanSuId, 'DANGHI' FROM (
            SELECT n.NhanSuId FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 1 AND n.NhanSuId IS NOT NULL AND ISNULL(n.NgayXoa, n.NgaySua) > DATEADD(DAY, -365, GETDATE())
            UNION SELECT n.NhanSuId FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND n.DenNgay < @HomNay AND n.DenNgay > DATEADD(DAY, -365, @HomNay)
        ) x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM #r r WHERE r.NhanSuId = x.NhanSuId);
        -- vừa CHO NGHỈ (làm đến hết hôm nay): hiện ngay là «Đã nghỉ» dù đợt còn hiệu lực trong ngày
        UPDATE r SET TrangThai = 'DANGHI' FROM #r r
        WHERE r.TrangThai <> 'DANGHI' AND 'NGHI' = (SELECT TOP 1 l.Loai FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = r.NhanSuId AND l.Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY l.ThoiGian DESC, l.Id DESC);
        -- đăng ký chưa thành hồ sơ: chờ duyệt / trả lại sửa / từ chối (90 ngày)
        INSERT #r (Kieu, DangKyId, TrangThai, NgayVao)
        SELECT 'DK', k.Id, CASE k.TrangThai WHEN 0 THEN 'CHO' WHEN 3 THEN 'TRALAI' ELSE 'TUCHOI' END, k.NgayTao
        FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3) OR (k.TrangThai = 9 AND k.NgayDuyet > DATEADD(DAY, -90, GETDATE())));

        SET @kq = (
            SELECT r.Kieu, CAST(r.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(ISNULL(r.DangKyId, dk.Id) AS VARCHAR(36)) AS DangKyId, r.TrangThai,
                   ISNULL(t.HoTen, k0.HoTen) AS HoTen, t.MaNhanSu AS MaNV, ISNULL(t.SoDienThoai, k0.SDT) AS SDT,
                   CASE WHEN r.Kieu = 'NS' THEN dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi, r.VaiTro,
                   ISNULL(pb.TenGoi, pt.HoTen) AS ToTen,
                   CONVERT(VARCHAR(16), COALESCE(r.NgayVao, nc.NgayTao, CAST(hd.TuNgay AS DATETIME)), 120) AS NgayVao,
                   CONVERT(VARCHAR(10), ISNULL(r.DenNgay, hd.DenNgay), 120) AS DenNgay,
                   CONVERT(VARCHAR(16), ISNULL(k0.NgayTao, dk.NgayTao), 120) AS NgayDangKy,
                   CONVERT(VARCHAR(16), ISNULL(k0.NgayDuyet, dk.NgayDuyet), 120) AS NgayDuyet,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(ISNULL(k0.NguoiDuyet, dk.NguoiDuyet)) AS NguoiDuyet, ISNULL(k0.LyDo, ls.NoiDung) AS LyDo,
                   ls.Loai AS SuKien, CONVERT(VARCHAR(16), ls.ThoiGian, 120) AS SuKienLuc, ls.Nguoi AS SuKienNguoi,
                   CONVERT(VARCHAR(10), g.NgayCuoi, 120) AS NgayCuoi, ISNULL(g.So30, 0) AS SoNgay30,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.TrangThai = 1 AND x.Loai IN ('CANHAN', 'THIETBI')
                                     AND ((r.NhanSuId IS NOT NULL AND x.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND x.DangKyId = r.DangKyId))) THEN 1 ELSE 0 END AS CoThe,
                   (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN m WHERE m.DuAnId = @DuAnId AND m.Chieu = 'LD' AND m.DaXem = 0
                      AND ((r.NhanSuId IS NOT NULL AND m.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND m.DangKyId = r.DangKyId))) AS TinMoi
            FROM #r r
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = r.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k0 ON k0.Id = r.DangKyId
            LEFT JOIN dbo.THONGTINNHANSU pt ON pt.Id = k0.ToTruongId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = r.ToId
            OUTER APPLY (SELECT TOP 1 * FROM dbo.CL_CHAMNHANH_DANGKY k WHERE r.NhanSuId IS NOT NULL AND k.NhanSuId = r.NhanSuId AND k.DuAnId = @DuAnId ORDER BY k.NgayTao DESC) dk
            OUTER APPLY (SELECT TOP 1 n.NgayTao FROM dbo.NHANSUCHINHLY n WHERE r.NhanSuId IS NOT NULL AND n.NhanSuId = r.NhanSuId AND n.DuAnId = @DuAnId ORDER BY ISNULL(n.IsDeleted, 0), n.NgayTao) nc
            OUTER APPLY (SELECT TOP 1 n.TuNgay, n.DenNgay FROM dbo.HR_NHANSU_DUAN n WHERE r.NhanSuId IS NOT NULL AND n.NhanSuId = r.NhanSuId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 ORDER BY n.TuNgay DESC) hd
            OUTER APPLY (SELECT TOP 1 l.Loai, l.ThoiGian, l.Nguoi, l.NoiDung FROM dbo.CL_DUAN_LAODONG_LS l WHERE r.NhanSuId IS NOT NULL AND l.NhanSuId = r.NhanSuId AND l.DuAnId = @DuAnId ORDER BY l.ThoiGian DESC) ls
            OUTER APPLY (SELECT MAX(x.Ngay) AS NgayCuoi, SUM(CASE WHEN x.Ngay > DATEADD(DAY, -30, @HomNay) THEN 1 ELSE 0 END) AS So30 FROM dbo.CL_CHAMNHANH_NGAY x
                         WHERE x.DuAnId = @DuAnId AND ((r.NhanSuId IS NOT NULL AND x.NhanSuId = r.NhanSuId) OR (r.DangKyId IS NOT NULL AND x.DangKyId = r.DangKyId))) g
            ORDER BY CASE r.TrangThai WHEN 'CHO' THEN 0 WHEN 'TRALAI' THEN 1 WHEN 'DANGLAM' THEN 2 WHEN 'SAPVAO' THEN 3 WHEN 'DANGHI' THEN 4 ELSE 5 END,
                     ISNULL(k0.NgayTao, '19000101') DESC, ISNULL(t.HoTen, k0.HoTen)
            FOR JSON PATH);
        SELECT (SELECT d.MaDuAn, d.TenDuAn, @Q AS Quyen, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       (SELECT COUNT(*) FROM dbo.CL_DUAN_TINNHAN m WHERE m.DuAnId = @DuAnId AND m.Chieu = 'LD' AND m.DaXem = 0) AS TinMoi,
                       (SELECT TOP 1 Token FROM dbo.CL_CHAMNHANH_THE WHERE DuAnId = @DuAnId AND Loai = 'DIEM' AND TrangThai = 1 ORDER BY NgayCap DESC) AS MaDiem
                FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DÒNG THỜI GIAN 1 người (hồ sơ hoặc đăng ký) ---------- */
    IF @iLenh = 'ls'
    BEGIN
        IF @NsId IS NULL AND @DkId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        DECLARE @Dks TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Dks SELECT Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND ((@DkId IS NOT NULL AND Id = @DkId) OR (@NsId IS NOT NULL AND NhanSuId = @NsId));
        IF @NsId IS NULL SELECT @NsId = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        SET @kq = (
            SELECT e.Loai, e.NoiDung, e.Nguoi, CONVERT(VARCHAR(16), e.ThoiGian, 120) AS ThoiGian FROM (
                SELECT 'DANGKY' AS Loai, N'Tự đăng ký tham gia qua mã QR' + ISNULL(N' · SĐT ' + k.SDT, N'') + ISNULL(N' · tổ trưởng ' + tt.HoTen, N'') AS NoiDung, CAST(NULL AS NVARCHAR(200)) AS Nguoi, k.NgayTao AS ThoiGian
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Dks x ON x.Id = k.Id LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                UNION ALL
                SELECT CASE k.TrangThai WHEN 1 THEN 'DUYET' WHEN 3 THEN 'TRALAI' WHEN 9 THEN 'TUCHOI' END,
                       CASE k.TrangThai WHEN 1 THEN N'Duyệt — tạo hồ sơ, vào danh sách làm việc' WHEN 3 THEN N'Trả lại để sửa: ' + ISNULL(k.LyDo, N'') ELSE N'Không cho tham gia: ' + ISNULL(k.LyDo, N'') END,
                       dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet), k.NgayDuyet
                FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @Dks x ON x.Id = k.Id WHERE k.NgayDuyet IS NOT NULL AND k.TrangThai IN (1, 3, 9)
                UNION ALL
                SELECT 'THEM', N'Vào danh sách nhân lực dự án', n.NguoiTao, n.NgayTao FROM dbo.NHANSUCHINHLY n WHERE @NsId IS NOT NULL AND n.NhanSuId = @NsId AND n.DuAnId = @DuAnId
                UNION ALL
                SELECT 'DOT', N'Đợt làm việc ' + CONVERT(VARCHAR(10), n.TuNgay, 103) + N' → ' + ISNULL(CONVERT(VARCHAR(10), n.DenNgay, 103), N'…') + ISNULL(N' · ' + n.VaiTro, N''), n.NguoiTao, ISNULL(CAST(n.TuNgay AS DATETIME), n.NgayTao)
                FROM dbo.HR_NHANSU_DUAN n WHERE @NsId IS NOT NULL AND n.NhanSuId = @NsId AND n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0
                UNION ALL
                SELECT 'THE', CASE x.Loai WHEN 'CANHAN' THEN N'Cấp thẻ QR cá nhân' ELSE N'Kích hoạt điện thoại chấm công' END, x.NguoiCap, x.NgayCap
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai IN ('CANHAN', 'THIETBI') AND (x.DuAnId = @DuAnId OR x.DuAnId IS NULL)
                  AND ((@NsId IS NOT NULL AND x.NhanSuId = @NsId) OR x.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT 'THUHOI', N'Thu hồi ' + CASE x.Loai WHEN 'CANHAN' THEN N'thẻ QR' ELSE N'điện thoại' END + ISNULL(N': ' + x.LyDoThuHoi, N''), x.NguoiThuHoi, x.NgayThuHoi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai IN ('CANHAN', 'THIETBI') AND x.NgayThuHoi IS NOT NULL AND (x.DuAnId = @DuAnId OR x.DuAnId IS NULL)
                  AND ((@NsId IS NOT NULL AND x.NhanSuId = @NsId) OR x.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT 'CHAM', N'Ngày công đầu tiên ' + CONVERT(VARCHAR(10), MIN(g.Ngay), 103) + N' · tổng ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' ngày', NULL, CAST(MIN(g.Ngay) AS DATETIME)
                FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND g.NhanSuId = @NsId) OR g.DangKyId IN (SELECT Id FROM @Dks)) HAVING COUNT(*) > 0
                UNION ALL
                SELECT 'CHAM', N'Ngày công gần nhất ' + CONVERT(VARCHAR(10), MAX(g.Ngay), 103), NULL, DATEADD(HOUR, 23, CAST(MAX(g.Ngay) AS DATETIME))
                FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND g.NhanSuId = @NsId) OR g.DangKyId IN (SELECT Id FROM @Dks)) HAVING COUNT(*) > 1
                UNION ALL
                SELECT l.Loai, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CL_DUAN_LAODONG_LS l WHERE l.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND l.NhanSuId = @NsId) OR l.DangKyId IN (SELECT Id FROM @Dks))
                UNION ALL
                SELECT CASE m.Chieu WHEN 'LD' THEN 'YKIEN' ELSE 'TINQL' END, m.NoiDung, m.NguoiGui, m.ThoiGian FROM dbo.CL_DUAN_TINNHAN m
                WHERE m.DuAnId = @DuAnId AND ((@NsId IS NOT NULL AND m.NhanSuId = @NsId) OR m.DangKyId IN (SELECT Id FROM @Dks))
            ) e WHERE e.ThoiGian IS NOT NULL ORDER BY e.ThoiGian DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- TÌM HỒ SƠ để bổ sung (chưa đang làm trong dự án) ---------- */
    IF @iLenh = 'tim'
    BEGIN
        DECLARE @Tu NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Tu'), N'')));
        IF LEN(@Tu) < 2 BEGIN SELECT N'[]' AS Json; RETURN; END
        SET @kq = (SELECT TOP 30 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu AS MaNV, t.SoDienThoai AS SDT, dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi, pb.TenGoi AS PhongBan
                   FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                   WHERE ISNULL(t.IsDeleted, 0) = 0
                     AND (t.HoTen LIKE N'%' + @Tu + N'%' OR t.MaNhanSu LIKE @Tu + N'%' OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(@Tu), N'#') + N'%')
                     AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                   ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- BỔ SUNG người lao động vào dự án ----------
       thời vụ / CTV → NHANSUCHINHLY (nhân lực chỉnh lý: điểm danh, sổ SHSL); nhân viên chính thức → đợt làm việc HR_NHANSU_DUAN (từ ngày, vai trò) */
    IF @iLenh = 'them'
    BEGIN
        DECLARE @Ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Ds SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;
        IF @NsId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Ds WHERE Id = @NsId) INSERT @Ds VALUES (@NsId);
        DELETE d FROM @Ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0)
                              OR EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl WHERE nl.NhanSuId = d.Id);
        IF NOT EXISTS (SELECT 1 FROM @Ds) THROW 51615, N'Không có người mới để bổ sung (đã có trong dự án hoặc hồ sơ không hợp lệ).', 1;
        DECLARE @ToId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToId'));
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenNgayT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.DenNgay'));
        DECLARE @VaiTro NVARCHAR(200) = NULLIF(LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.VaiTro'), N''), 200))), N'');
        IF @DenNgayT IS NOT NULL AND @DenNgayT < @TuNgay THROW 51616, N'Đến ngày phải sau từ ngày.', 1;
        IF @ToId IS NULL SELECT TOP 1 @ToId = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        BEGIN TRAN;
        -- chính thức: đợt làm việc
        INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, NgayTao, IsDeleted, VaiTro)
        SELECT NEWID(), d.Id, @DuAnId, @TuNgay, @DenNgayT, N'Bổ sung từ Phân công dự án', LEFT(@u, 50), GETDATE(), 0, @VaiTro
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id WHERE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC';
        -- thời vụ / CTV: khôi phục dòng cũ đã xoá, chưa có thì thêm
        UPDATE n SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50), PhongBanId = ISNULL(n.PhongBanId, @ToId)
        FROM dbo.NHANSUCHINHLY n JOIN @Ds d ON d.Id = n.NhanSuId JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id
        WHERE n.DuAnId = @DuAnId AND dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) <> 'CHINHTHUC'
          AND n.Id = (SELECT TOP 1 z.Id FROM dbo.NHANSUCHINHLY z WHERE z.DuAnId = @DuAnId AND z.NhanSuId = d.Id ORDER BY z.NgayTao DESC);
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT NEWID(), @DuAnId, @ToId, d.Id, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id
        WHERE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) <> 'CHINHTHUC' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = d.Id);
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        SELECT @DuAnId, d.Id, 'THEM', N'Người quản lý bổ sung vào dự án' + CASE WHEN dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN N' (đợt từ ' + CONVERT(VARCHAR(10), @TuNgay, 103) + ISNULL(N' đến ' + CONVERT(VARCHAR(10), @DenNgayT, 103), N'') + N')' ELSE N'' END + ISNULL(N' · ' + @VaiTro, N''), @u
        FROM @Ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id;
        COMMIT;
        SELECT (SELECT (SELECT COUNT(*) FROM @Ds) AS SoNguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- CHO NGHỈ (không cho làm nữa) — giữ toàn bộ lịch sử công; thu hồi thẻ QR / điện thoại của dự án ---------- */
    IF @iLenh = 'nghi'
    BEGIN
        IF @NsId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        DECLARE @LyDo NVARCHAR(300) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300)));
        IF LEN(@LyDo) < 3 THROW 51617, N'Nhập lý do cho nghỉ.', 1;
        DECLARE @LamDen DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.LamDen')), @HomNay);
        IF @LamDen > @HomNay OR @LamDen < DATEADD(DAY, -31, @HomNay) THROW 51618, N'«Làm đến hết ngày» phải trong 31 ngày qua đến hôm nay.', 1;
        DECLARE @SkCuoi VARCHAR(20) = (SELECT TOP 1 Loai FROM dbo.CL_DUAN_LAODONG_LS WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY ThoiGian DESC, Id DESC);
        IF @SkCuoi = 'NGHI' AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0)
            THROW 51624, N'Người này đã được cho nghỉ.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsId)
           AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > @HomNay)
            THROW 51619, N'Người này không còn trong danh sách làm việc của dự án.', 1;
        DECLARE @Tu0 DATE = (SELECT MIN(x) FROM (SELECT CAST(MIN(NgayTao) AS DATE) x FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0
                                                 UNION ALL SELECT MIN(Ngay) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId) z);
        BEGIN TRAN;
        -- nhân lực chỉnh lý: giữ lịch sử «đã ở dự án đến ngày …» bằng 1 đợt đã khép (danh sách các ngày cũ vẫn đúng), rồi xoá mềm
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0)
        BEGIN
            IF @Tu0 IS NOT NULL AND @Tu0 <= @LamDen
                INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, DenNgay, GhiChu, NguoiTao, NgayTao, IsDeleted)
                VALUES (NEWID(), @NsId, @DuAnId, @Tu0, @LamDen, N'Lịch sử khi cho nghỉ (Phân công dự án): ' + LEFT(@LyDo, 200), LEFT(@u, 50), GETDATE(), 0);
            UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(@u, 50), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0;
        END
        -- đợt làm việc: khép lại; đợt chưa bắt đầu thì huỷ
        UPDATE dbo.HR_NHANSU_DUAN SET DenNgay = @LamDen
        WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(TuNgay, '19000101') <= @LamDen AND ISNULL(DenNgay, '99991231') > @LamDen;
        UPDATE dbo.HR_NHANSU_DUAN SET IsDeleted = 1, NguoiXoa = LEFT(@u, 50), NgayXoa = GETDATE()
        WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND ISNULL(IsDeleted, 0) = 0 AND TuNgay > @LamDen;
        -- thu hồi thẻ QR cá nhân / điện thoại đã khoá của dự án này
        DECLARE @SoThe INT;
        UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(N'Cho nghỉ: ' + @LyDo, 300)
        WHERE NhanSuId = @NsId AND DuAnId = @DuAnId AND Loai IN ('CANHAN', 'THIETBI') AND TrangThai = 1;
        SET @SoThe = @@ROWCOUNT;
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        VALUES (@DuAnId, @NsId, 'NGHI', N'Cho nghỉ — làm đến hết ' + CONVERT(VARCHAR(10), @LamDen, 103) + N'. Lý do: ' + @LyDo + CASE WHEN @SoThe > 0 THEN N' · thu hồi ' + CAST(@SoThe AS NVARCHAR(5)) + N' thẻ/điện thoại' ELSE N'' END, @u);
        COMMIT;
        SELECT (SELECT 1 AS Ok, @SoThe AS SoThe FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHẬN LẠI người đã cho nghỉ / hết đợt ---------- */
    IF @iLenh = 'nhanlai'
    BEGIN
        IF @NsId IS NULL THROW 51614, N'Chọn người lao động.', 1;
        IF EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsId)
           AND ISNULL((SELECT TOP 1 Loai FROM dbo.CL_DUAN_LAODONG_LS WHERE DuAnId = @DuAnId AND NhanSuId = @NsId AND Loai IN ('THEM', 'NGHI', 'NHANLAI') ORDER BY ThoiGian DESC, Id DESC), '') <> 'NGHI'
            THROW 51620, N'Người này đang trong danh sách làm việc.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsId AND ISNULL(IsDeleted, 0) = 0) THROW 51621, N'Hồ sơ nhân sự không còn.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId)
            UPDATE dbo.NHANSUCHINHLY SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = (SELECT TOP 1 Id FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsId ORDER BY NgayTao DESC);
        ELSE
            INSERT dbo.HR_NHANSU_DUAN (Id, NhanSuId, DuAnId, TuNgay, GhiChu, NguoiTao, NgayTao, IsDeleted)
            VALUES (NEWID(), @NsId, @DuAnId, @HomNay, N'Nhận lại (Phân công dự án)', LEFT(@u, 50), GETDATE(), 0);
        INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)
        VALUES (@DuAnId, @NsId, 'NHANLAI', N'Nhận lại vào dự án' + ISNULL(N' · ' + NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 200))), N''), N''), @u);
        COMMIT;
        SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- TIN NHẮN: người quản lý ↔ người lao động ---------- */
    IF @iLenh = 'tn-gui'
    BEGIN
        DECLARE @Nd NVARCHAR(1000) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.NoiDung'), N''), 1000)));
        IF LEN(@Nd) < 2 THROW 51622, N'Nhập nội dung thông báo.', 1;
        IF @DkId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId) THROW 51623, N'Không tìm thấy đăng ký.', 1;
        IF @DkId IS NOT NULL SELECT @NsId = ISNULL(@NsId, NhanSuId) FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        IF @NsId IS NOT NULL SET @DkId = NULL;
        DECLARE @TenQ NVARCHAR(200) = ISNULL((SELECT TOP 1 t.HoTen FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.Id = @TkId), @u);
        INSERT dbo.CL_DUAN_TINNHAN (DuAnId, NhanSuId, DangKyId, Chieu, NoiDung, NguoiGui, IP) VALUES (@DuAnId, @NsId, @DkId, 'QL', @Nd, @TenQ, @iIP);
        -- trả lời người nào thì ý kiến của người đó coi như đã xem
        UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
        WHERE DuAnId = @DuAnId AND Chieu = 'LD' AND DaXem = 0 AND ((@NsId IS NOT NULL AND NhanSuId = @NsId) OR (@DkId IS NOT NULL AND DangKyId = @DkId));
        SET @iLenh = 'tn-ds';
    END
    IF @iLenh = 'tn-ds'
    BEGIN
        IF @DkId IS NOT NULL SELECT @NsId = ISNULL(@NsId, NhanSuId) FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId;
        -- người quản lý mở hội thoại của 1 người → ý kiến của người đó đã xem
        IF @NsId IS NOT NULL OR @DkId IS NOT NULL
            UPDATE dbo.CL_DUAN_TINNHAN SET DaXem = 1, NgayXem = GETDATE()
            WHERE DuAnId = @DuAnId AND Chieu = 'LD' AND DaXem = 0 AND ((@NsId IS NOT NULL AND NhanSuId = @NsId) OR (@DkId IS NOT NULL AND DangKyId = @DkId));
        SET @kq = (SELECT TOP 300 m.Id, m.Chieu, m.NoiDung, m.NguoiGui, CONVERT(VARCHAR(16), m.ThoiGian, 120) AS ThoiGian, CAST(m.DaXem AS INT) AS DaXem,
                          CONVERT(VARCHAR(16), m.NgayXem, 120) AS NgayXem, CAST(m.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(m.DangKyId AS VARCHAR(36)) AS DangKyId,
                          CASE WHEN m.NhanSuId IS NULL AND m.DangKyId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, k.HoTen) END AS Nguoi
                   FROM dbo.CL_DUAN_TINNHAN m LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = m.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = m.DangKyId
                   WHERE m.DuAnId = @DuAnId AND (( @NsId IS NULL AND @DkId IS NULL)
                         OR (@NsId IS NOT NULL AND (m.NhanSuId = @NsId OR m.DangKyId IN (SELECT Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE NhanSuId = @NsId AND DuAnId = @DuAnId)))
                         OR (@NsId IS NULL AND @DkId IS NOT NULL AND m.DangKyId = @DkId)
                         OR (m.NhanSuId IS NULL AND m.DangKyId IS NULL))
                   ORDER BY m.ThoiGian DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END;

    THROW 51699, N'Lệnh không hợp lệ.', 1;
END
GO


CREATE OR ALTER PROCEDURE dbo.sp_DUAN_PHANCONG
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL,
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51801, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) = 0 SET @iJson = N'{}';
    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @BatBuoc BIT = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(GiaTri, '$.BatBuoc') AS BIT) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'PHANCONG_QUYEN'), 0);
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---- kiemtra: BE gọi trước khi lưu phân công ---- */
    IF @iLenh = 'kiemtra'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @BatBuoc = 0 OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DuAnId) & 1) = 1 THEN 1 ELSE 0 END AS BIT) AS Duoc,
                       @BatBuoc AS BatBuoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- quyen: tình trạng quyền của người đang đăng nhập (để FE ẩn / hiện nút) ---- */
    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @LaCeo AS LaCeo, @BatBuoc AS BatBuoc,
                       CAST(CASE WHEN @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuAnId IS NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)) THEN 1 ELSE 0 END AS BIT) AS TatCa,
                       CAST(CASE WHEN @LaCeo = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1 AND (DenNgay IS NULL OR DenNgay >= @HomNay)) THEN 1 ELSE 0 END AS BIT) AS CoCapLai,
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(x.DuAnId AS VARCHAR(36)) + '"', ',') + ']' FROM (
                            SELECT DuAnId FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuAnId IS NOT NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)
                            UNION SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @TkId AND ISNULL(IsDeleted, 0) = 0) x), '[]')) AS DuAn,
                       JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(DuAnId AS VARCHAR(36)) + '"', ',') + ']' FROM dbo.DUAN_PHANCONG_QUYEN
                            WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1 AND DuAnId IS NOT NULL AND (DenNgay IS NULL OR DenNgay >= @HomNay)), '[]')) AS CapLai
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- ls: lịch sử ngày giờ phân công / cho nghỉ của một dự án + cấp / thu hồi quyền phân công ---- */
    IF @iLenh = 'ls'
    BEGIN
        IF @DuAnId IS NULL THROW 51802, N'Thiếu dự án.', 1;
        ;WITH ev AS (
            SELECT p.NgayTao AS ThoiGian, 'THEM' AS Loai, p.NhanSuId AS TkId, p.NguoiTao AS Nguoi FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.NgayTao IS NOT NULL
            UNION ALL
            SELECT p.NgayXoa, 'NGHI', p.NhanSuId, p.NguoiXoa FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = @DuAnId AND p.IsDeleted = 1 AND p.NgayXoa IS NOT NULL
            UNION ALL
            SELECT q.NgayCap, CASE WHEN q.DuocCapLai = 1 THEN 'CAPQ2' ELSE 'CAPQ' END, q.TaiKhoanId, q.NguoiCap FROM dbo.DUAN_PHANCONG_QUYEN q WHERE q.DuAnId = @DuAnId
            UNION ALL
            SELECT q.NgayThu, 'THUQ', q.TaiKhoanId, q.NguoiThu FROM dbo.DUAN_PHANCONG_QUYEN q WHERE q.DuAnId = @DuAnId AND q.TrangThai = 0 AND q.NgayThu IS NOT NULL
        )
        SELECT ISNULL((SELECT TOP 1000 CONVERT(VARCHAR(19), ev.ThoiGian, 126) AS ThoiGian, ev.Loai,
                       COALESCE(t.HoTen, a.UserName, CAST(ev.TkId AS VARCHAR(36))) AS HoTen, a.UserName AS MaNV,
                       COALESCE(tn.HoTen, ev.Nguoi) AS Nguoi
                FROM ev
                LEFT JOIN dbo.TAIKHOAN a ON a.Id = ev.TkId
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                LEFT JOIN dbo.TAIKHOAN an ON an.UserName = ev.Nguoi
                LEFT JOIN dbo.THONGTINNHANSU tn ON tn.Id = an.NhanSuId
                ORDER BY ev.ThoiGian DESC
                FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- q-ds: ai được phân công dự án (hoặc mọi dự án nếu không truyền DuAnId — chỉ ceo / người có quyền giao lại) ---- */
    IF @iLenh = 'q-ds'
    BEGIN
        IF @LaCeo = 0 AND (@DuAnId IS NULL OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DuAnId) & 2) = 0) AND NOT (@DuAnId IS NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1))
            THROW 51803, N'Bạn chưa được giao quyền phân quyền phân công dự án này.', 1;
        SELECT ISNULL((SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId, COALESCE(t.HoTen, a.UserName) AS HoTen, a.UserName AS MaNV,
                       CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.DuocCapLai, CONVERT(VARCHAR(10), q.DenNgay, 126) AS DenNgay, q.GhiChu,
                       COALESCE(tc.HoTen, q.NguoiCap) AS NguoiCap, CONVERT(VARCHAR(19), q.NgayCap, 126) AS NgayCap,
                       CAST(CASE WHEN q.DenNgay IS NOT NULL AND q.DenNgay < @HomNay THEN 1 ELSE 0 END AS BIT) AS HetHan
                FROM dbo.DUAN_PHANCONG_QUYEN q
                LEFT JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                LEFT JOIN dbo.TAIKHOAN ac ON ac.UserName = q.NguoiCap LEFT JOIN dbo.THONGTINNHANSU tc ON tc.Id = ac.NhanSuId
                WHERE q.TrangThai = 1
                  AND (@DuAnId IS NULL OR q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                  AND (@LaCeo = 1 OR @DuAnId IS NOT NULL OR q.DuAnId IN (SELECT DuAnId FROM dbo.DUAN_PHANCONG_QUYEN WHERE TaiKhoanId = @TkId AND TrangThai = 1 AND DuocCapLai = 1))
                ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen
                FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- tk: tìm tài khoản để cấp quyền ---- */
    IF @iLenh = 'tk'
    BEGIN
        DECLARE @Q NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N'')));
        SELECT ISNULL((SELECT TOP 30 CAST(a.Id AS VARCHAR(36)) AS Id, COALESCE(t.HoTen, a.UserName) AS HoTen, a.UserName AS MaNV
                FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
                WHERE ISNULL(a.IsDeleted, 0) = 0 AND (@Q = N'' OR a.UserName LIKE N'%' + @Q + N'%' OR t.HoTen LIKE N'%' + @Q + N'%')
                ORDER BY t.HoTen FOR JSON PATH), '[]');
        RETURN;
    END

    /* ---- q-cap: cấp quyền phân công {TaiKhoanIds:[], DuAnIds:[] | TatCa:1, DuocCapLai, DenNgay, GhiChu} ---- */
    IF @iLenh = 'q-cap'
    BEGIN
        DECLARE @TatCa BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TatCa') AS BIT), 0),
                @CapLai BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DuocCapLai') AS BIT), 0),
                @DenNgay DATE = TRY_CAST(JSON_VALUE(@iJson, '$.DenNgay') AS DATE),
                @GhiChu NVARCHAR(300) = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 300);
        DECLARE @Tk TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Tk SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.TaiKhoanIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @Da TABLE (Id UNIQUEIDENTIFIER NULL);
        IF @TatCa = 1 INSERT @Da VALUES (NULL);
        ELSE INSERT @Da SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DuAnIds') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @Tk) THROW 51804, N'Chưa chọn tài khoản.', 1;
        IF NOT EXISTS (SELECT 1 FROM @Da) THROW 51805, N'Chưa chọn dự án.', 1;
        -- chỉ ceo / admin: cấp «mọi dự án» và cấp quyền GIAO LẠI (không bắc cầu)
        IF @LaCeo = 0 AND (@TatCa = 1 OR @CapLai = 1) THROW 51806, N'Chỉ CEO cấp quyền cho mọi dự án hoặc quyền giao lại.', 1;
        IF @LaCeo = 0 AND EXISTS (SELECT 1 FROM @Da d WHERE (dbo.fn_DUAN_PhanCong_Quyen(@u, d.Id) & 2) = 0)
            THROW 51807, N'Bạn chưa được giao quyền phân quyền phân công ở một số dự án đã chọn.', 1;
        BEGIN TRAN;
            -- cấp lại cùng tài khoản × dự án: khép dòng cũ (giữ lịch sử), thêm dòng mới
            UPDATE q SET TrangThai = 0, NguoiThu = @u, NgayThu = GETDATE()
            FROM dbo.DUAN_PHANCONG_QUYEN q JOIN @Tk k ON k.Id = q.TaiKhoanId JOIN @Da d ON (d.Id = q.DuAnId OR (d.Id IS NULL AND q.DuAnId IS NULL))
            WHERE q.TrangThai = 1;
            INSERT dbo.DUAN_PHANCONG_QUYEN (TaiKhoanId, DuAnId, DuocCapLai, DenNgay, GhiChu, NguoiCap)
            SELECT k.Id, d.Id, @CapLai, @DenNgay, @GhiChu, @u FROM @Tk k CROSS JOIN @Da d;
            DECLARE @SoDong INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @SoDong AS SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- q-thu: thu hồi {Id} ---- */
    IF @iLenh = 'q-thu'
    BEGIN
        DECLARE @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER), @DaThu UNIQUEIDENTIFIER, @CL BIT;
        SELECT @DaThu = DuAnId, @CL = DuocCapLai FROM dbo.DUAN_PHANCONG_QUYEN WHERE Id = @Id AND TrangThai = 1;
        IF @@ROWCOUNT = 0 THROW 51808, N'Không tìm thấy quyền đang hiệu lực.', 1;
        IF @LaCeo = 0 AND (@DaThu IS NULL OR @CL = 1 OR (dbo.fn_DUAN_PhanCong_Quyen(@u, @DaThu) & 2) = 0)
            THROW 51809, N'Bạn không thu hồi được quyền này.', 1;
        UPDATE dbo.DUAN_PHANCONG_QUYEN SET TrangThai = 0, NguoiThu = @u, NgayThu = GETDATE() WHERE Id = @Id;
        SELECT N'{"Ok":1}';
        RETURN;
    END

    /* ---- batbuoc: ceo bật / tắt kiểm soát {Bat:0|1} ---- */
    IF @iLenh = 'batbuoc'
    BEGIN
        IF @LaCeo = 0 THROW 51810, N'Chỉ CEO bật / tắt kiểm soát quyền phân công.', 1;
        DECLARE @Bat BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Bat') AS BIT), 0);
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'{"BatBuoc":' + CAST(@Bat AS NVARCHAR(1)) + N'}', NguoiSua = LEFT(@u, 50), NgaySua = GETDATE() WHERE Khoa = 'PHANCONG_QUYEN';
        IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('PHANCONG_QUYEN', N'{"BatBuoc":' + CAST(@Bat AS NVARCHAR(1)) + N'}', N'Phân công dự án: kiểm soát quyền phân công theo dự án', LEFT(@u, 50), GETDATE());
        SELECT (SELECT @Bat AS BatBuoc FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    /* ---- bando (06/12): bản đồ người lao động trong ngày — ai, ở đâu, đang làm gì, dự án nào ----
       {Ngay:'yyyy-MM-dd', DuAnIds:[...]} (rỗng = mọi dự án). Nguồn vị trí: chấm công vào/ra (CHAMCONG LAT/LON, LAT_RA/LON_RA),
       chấm nhanh QR / chấm hộ (CL_CHAMNHANH_LOG, có dự án), cập nhật tiến độ công việc có GPS (DUAN_QUANLYCONGVIEC_CHITIET).
       Người: phân công dự án (TAIKHOAN.Id) + người có vị trí trong ngày (thời vụ không tài khoản: khoá 'ns:<THONGTINNHANSU.Id>').
       CHỈ ĐỌC. */
    IF @iLenh = 'bando'
    BEGIN
        DECLARE @Ngay DATE = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @HomNay), @Sau DATETIME;
        SET @Sau = DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));
        DECLARE @BdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @BdDa SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.DuAnIds') WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
        DECLARE @MoiDa BIT = CASE WHEN EXISTS (SELECT 1 FROM @BdDa) THEN 0 ELSE 1 END;

        CREATE TABLE #pc (TkId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER);
        INSERT #pc SELECT DISTINCT p.NhanSuId, p.DuAnId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p
         WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId IS NOT NULL AND (@MoiDa = 1 OR p.DuAnId IN (SELECT Id FROM @BdDa));

        /* Sự kiện vị trí trong ngày */
        CREATE TABLE #ev (TkId UNIQUEIDENTIFIER NULL, NsId UNIQUEIDENTIFIER NULL, Lat DECIMAL(12,8), Lon DECIMAL(12,8), TG DATETIME, Nguon VARCHAR(6),
                          DuAnId UNIQUEIDENTIFIER NULL, CongViecId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(300) NULL, SaiSoM INT NULL);
        INSERT #ev (TkId, Lat, Lon, TG, Nguon)
        SELECT c.NhanVienId, c.LAT, c.LON, ISNULL(c.GioVao, c.NgayThang), 'VAO' FROM dbo.CHAMCONG c
         WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Ngay AND c.NgayThang < @Sau AND c.LAT IS NOT NULL AND c.LON IS NOT NULL;
        INSERT #ev (TkId, Lat, Lon, TG, Nguon)
        SELECT c.NhanVienId, c.LAT_RA, c.LON_RA, c.GioRa, 'RA' FROM dbo.CHAMCONG c
         WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= @Ngay AND c.NgayThang < @Sau AND c.GioRa IS NOT NULL AND c.LAT_RA IS NOT NULL AND c.LON_RA IS NOT NULL;
        INSERT #ev (TkId, NsId, Lat, Lon, TG, Nguon, DuAnId, NoiDung, SaiSoM)
        SELECT t.Id, l.NhanSuId, l.LAT, l.LON, l.ThoiGian, CASE WHEN l.Loai = 'RA' THEN 'RA' ELSE 'QR' END, l.DuAnId,
               CASE l.CachCham WHEN 'HO' THEN N'Chấm hộ' + ISNULL(N' bởi ' + l.NguoiCham, N'') WHEN 'DIEM' THEN N'Quét QR điểm chung' ELSE N'Quét thẻ QR' END, l.DoChinhXacM
          FROM dbo.CL_CHAMNHANH_LOG l
          OUTER APPLY (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE NhanSuId = l.NhanSuId AND ISNULL(IsDeleted, 0) = 0) t
         WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.LAT IS NOT NULL AND l.LON IS NOT NULL AND l.NhanSuId IS NOT NULL;
        INSERT #ev (TkId, Lat, Lon, TG, Nguon, DuAnId, CongViecId, NoiDung)
        SELECT t.Id, ct.LAT, ct.LON, ct.NgayTao, 'VIEC', cv.DuAnId, cv.Id, LEFT(ISNULL(ct.TenCongViecCon, cv.TenCongViec), 300)
          FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
          JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
          JOIN dbo.TAIKHOAN t ON t.UserName = ct.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
         WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayTao >= @Ngay AND ct.NgayTao < @Sau AND ct.LAT IS NOT NULL AND ct.LON IS NOT NULL;
        UPDATE #ev SET NsId = t.NhanSuId FROM #ev JOIN dbo.TAIKHOAN t ON t.Id = #ev.TkId WHERE #ev.NsId IS NULL;

        /* Có lọc dự án: chỉ giữ người được phân công dự án đó hoặc có sự kiện gắn dự án đó */
        IF @MoiDa = 0
            DELETE e FROM #ev e WHERE NOT (e.DuAnId IN (SELECT Id FROM @BdDa) OR (e.DuAnId IS NULL AND e.TkId IN (SELECT TkId FROM #pc)));

        CREATE TABLE #ng (K NVARCHAR(40) PRIMARY KEY, TkId UNIQUEIDENTIFIER NULL, NsId UNIQUEIDENTIFIER NULL);
        INSERT #ng (K, TkId) SELECT DISTINCT LOWER(CAST(TkId AS VARCHAR(36))), TkId FROM #pc;
        INSERT #ng (K, TkId, NsId) SELECT k.K, MAX(e.TkId), MAX(e.NsId) FROM #ev e
          CROSS APPLY (SELECT CASE WHEN e.TkId IS NOT NULL THEN LOWER(CAST(e.TkId AS VARCHAR(36))) ELSE 'ns:' + LOWER(CAST(e.NsId AS VARCHAR(36))) END AS K) k
         WHERE NOT EXISTS (SELECT 1 FROM #ng n WHERE n.K = k.K) GROUP BY k.K;
        UPDATE n SET NsId = t.NhanSuId FROM #ng n JOIN dbo.TAIKHOAN t ON t.Id = n.TkId WHERE n.NsId IS NULL;
        ALTER TABLE #ev ADD K NVARCHAR(40) NULL;
        UPDATE #ev SET K = CASE WHEN TkId IS NOT NULL THEN LOWER(CAST(TkId AS VARCHAR(36))) ELSE 'ns:' + LOWER(CAST(NsId AS VARCHAR(36))) END;

        SELECT (
        SELECT
          (SELECT CONVERT(CHAR(10), @Ngay, 23)) AS Ngay,
          (SELECT n.K,
                  COALESCE(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), ns.HoTen, t.UserName) AS HoTen,
                  COALESCE(NULLIF(t.MaNV, N''), t.UserName, ns.MaNhanSu) AS MaNV,
                  COALESCE(NULLIF(t.AnhDaiDien, N''), ns.HinhAnh) AS Anh,
                  COALESCE(NULLIF(t.SoDienThoai, N''), ns.SoDienThoai) AS SDT,
                  CASE WHEN t.Id IS NULL THEN 1 ELSE 0 END AS ThoiVu,
                  cu.Lat, cu.Lon, cu.TG AS ThoiGian, cu.Nguon, cu.NoiDung, cu.SaiSoM,
                  (SELECT MIN(TG) FROM #ev WHERE K = n.K AND Nguon IN ('VAO', 'QR')) AS GioVao,
                  (SELECT MAX(TG) FROM #ev WHERE K = n.K AND Nguon = 'RA') AS GioRa,
                  CASE WHEN cu.Nguon IS NULL THEN 'CHUA' WHEN cu.Nguon = 'RA' THEN 'VE' ELSE 'DANG' END AS TrangThai,
                  /* dự án trong ngày: sự kiện gần nhất có dự án, không có thì dự án phân công (một) */
                  COALESCE((SELECT TOP 1 DuAnId FROM #ev WHERE K = n.K AND DuAnId IS NOT NULL ORDER BY TG DESC),
                           (SELECT TOP 1 DuAnId FROM #pc WHERE TkId = n.TkId GROUP BY DuAnId ORDER BY DuAnId)) AS DuAnId,
                  (SELECT COUNT(DISTINCT DuAnId) FROM #pc WHERE TkId = n.TkId) AS SoDuAnPC,
                  vi.Id AS ViecId, vi.TenCongViec AS Viec, vi.TienDo AS ViecTienDo, vi.DuAnId AS ViecDuAnId, vi.DuKienDenNgay AS ViecHan,
                  (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC w WHERE w.NguoiThucHienId = n.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.NgayHoanThanh IS NULL
                      AND ISNULL(w.TienDo, 0) < 100 AND (w.DuKienTuNgay IS NULL OR w.DuKienTuNgay < @Sau)) AS SoViecMo,
                  cuoi.Lat AS CuLat, cuoi.Lon AS CuLon, cuoi.TG AS CuThoiGian,
                  (SELECT e.Lat, e.Lon, e.TG, e.Nguon, e.NoiDung FROM #ev e WHERE e.K = n.K ORDER BY e.TG FOR JSON PATH) AS Diem
             FROM #ng n
             LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TkId
             LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = n.NsId
             OUTER APPLY (SELECT TOP 1 e.Lat, e.Lon, e.TG, e.Nguon, e.NoiDung, e.SaiSoM FROM #ev e WHERE e.K = n.K ORDER BY e.TG DESC) cu
             /* đang làm gì: việc vừa cập nhật có GPS trong ngày, không có thì việc đang mở gần nhất */
             OUTER APPLY (SELECT TOP 1 w.Id, w.TenCongViec, w.TienDo, w.DuAnId, w.DuKienDenNgay FROM dbo.DUAN_QUANLYCONGVIEC w
                           WHERE ISNULL(w.IsDeleted, 0) = 0 AND (w.Id = (SELECT TOP 1 CongViecId FROM #ev WHERE K = n.K AND CongViecId IS NOT NULL ORDER BY TG DESC)
                              OR (w.NguoiThucHienId = n.TkId AND w.NgayHoanThanh IS NULL AND ISNULL(w.TienDo, 0) < 100 AND (w.DuKienTuNgay IS NULL OR w.DuKienTuNgay < @Sau)
                                  AND (@MoiDa = 1 OR w.DuAnId IN (SELECT Id FROM @BdDa))))
                           ORDER BY CASE WHEN w.Id = (SELECT TOP 1 CongViecId FROM #ev WHERE K = n.K AND CongViecId IS NOT NULL ORDER BY TG DESC) THEN 0 ELSE 1 END,
                                    ISNULL(w.NgaySua, w.NgayTao) DESC) vi
             /* chưa có vị trí trong ngày: vị trí chấm công gần nhất trong 30 ngày trước */
             OUTER APPLY (SELECT TOP 1 c.LAT AS Lat, c.LON AS Lon, ISNULL(c.GioRa, c.GioVao) AS TG FROM dbo.CHAMCONG c
                           WHERE cu.Nguon IS NULL AND c.NhanVienId = n.TkId AND ISNULL(c.IsDeleted, 0) = 0 AND c.LAT IS NOT NULL
                             AND c.NgayThang < @Ngay AND c.NgayThang >= DATEADD(DAY, -30, @Ngay) ORDER BY c.NgayThang DESC) cuoi
            FOR JSON PATH) AS Nguoi,
          (SELECT d.Id, d.MaDuAn AS Ma, d.TenDuAn AS Ten FROM dbo.DUAN_QUANLYDUAN d
            WHERE d.Id IN (SELECT DuAnId FROM #pc UNION SELECT DuAnId FROM #ev WHERE DuAnId IS NOT NULL
                           UNION SELECT w.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC w JOIN #ng n ON n.TkId = w.NguoiThucHienId
                            WHERE ISNULL(w.IsDeleted, 0) = 0 AND w.NgayHoanThanh IS NULL AND ISNULL(w.TienDo, 0) < 100)
            FOR JSON PATH) AS DuAn
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        RETURN;
    END

    ;THROW 51800, N'Chức năng không hợp lệ.', 1;
END
GO

/* 05/12/2026 — CHI PHÍ NHÂN CÔNG TẠM TÍNH (đợt 4 «Tổng hợp công · chi phí nhân công · lời lãi», DOCUMENTS/HeThong/THIETKE_TongHopCong_ChiPhiNhanCong_LaiLo_05-12.md)
   CHỈ ĐỌC — không ghi bảng nào. Không làm nguồn mới: lấy đúng kết quả sp_DUAN_PhanBoChiPhiNhanSu_Tinh (một nguồn chi phí nhân sự cho P&L / Lãi lỗ dự án):
     · NV công ty: HR_BANGLUONG_THANG (tổng thu nhập − tạm ứng dự án) + BH công ty 21,5%;
     · khoán / CTV / thời vụ: HR_LUONGKHOAN_THANG; chỉnh lý gắn thẳng dự án (bảng lương chỉnh lý);
     · phân bổ dự án theo giờ công việc; phần dư = BENCH; tạm ứng dự án (N) tách riêng (chi phí dự án, không phải lương).
   Thêm cho THÁNG ĐANG CHẠY: «đến hôm nay» = dự kiến cả tháng × (ngày làm việc T2–T6 đã qua ÷ ngày làm việc của tháng); chỉnh lý tính theo công đã chấm nên giữ nguyên.
   Trạng thái số: «Đã chi» (TrangThaiDuyet 3) / «Đã duyệt» (2) / «Tạm tính» (còn lại) theo bảng lương tháng của người đó.
   Đối chiếu ngày công thực tế từ bảng công tháng (HR_CONG_THANG, đợt 3) → cảnh báo.
   Quyền: ceo / admin / quyền Xem «Lương» (payrollcontroller) hoặc «Dashboard tài chính» — người khác không xem được chi phí từng người.
   Gọi qua sp_CL_CHAMNHANH lệnh 'bc-chiphi' (JSON {Thang:'yyyy-mm'}).
   Trạng thái: DEV đã chạy 05/12/2026 · PROD CHỜ «Chạy PROD» (chạy tệp này TRƯỚC chamnhanh_thoivu_04-12.sql — lệnh bc-chiphi gọi SP này). Đã thử logic trên PROD bằng thủ tục tạm (#proc, không ghi). */
CREATE OR ALTER PROCEDURE dbo.sp_HR_ChiPhiNhanCong_Thang
    @Thang DATE,
    @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));
    DECLARE @Vt UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF dbo.fn_HT_LaCeo(@u) = 0
       AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsXem = 1 AND p.ControllerName IN ('payrollcontroller', 'dashboardtaichinhcontroller'))
        THROW 51390, N'Chi phí nhân công từng người chỉ dành cho ceo / người có quyền xem «Lương» hoặc «Dashboard tài chính».', 1;

    DECLARE @d1 DATE = DATEFROMPARTS(YEAR(@Thang), MONTH(@Thang), 1);
    DECLARE @d2 DATE = EOMONTH(@d1);
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    IF @d1 > @HomNay THROW 51391, N'Tháng chưa tới.', 1;
    DECLARE @Nam INT = YEAR(@d1), @Th INT = MONTH(@d1);

    -- tiến độ tháng theo ngày làm việc T2–T6 (1900-01-01 là thứ Hai)
    DECLARE @NgayLV INT = 0, @NgayQua INT = 0;
    SELECT @NgayLV = COUNT(*), @NgayQua = SUM(CASE WHEN d <= @HomNay THEN 1 ELSE 0 END)
    FROM (SELECT TOP (DAY(@d2)) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @d1) d FROM sys.all_objects) x
    WHERE DATEDIFF(DAY, '19000101', d) % 7 < 5;
    DECLARE @TienDo DECIMAL(9, 4) = CASE WHEN @d2 < @HomNay OR @NgayLV = 0 THEN 1 ELSE CAST(@NgayQua AS DECIMAL(9, 4)) / @NgayLV END;

    -- kết quả phân bổ sống (nơi gọi tạo #pb → SP ghi thẳng, không INSERT…EXEC lồng)
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(300), DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(1000),
                      Loai VARCHAR(20), SoGio FLOAT, TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0), TongChiPhiThang DECIMAL(18, 0),
                      DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @Nam, @iThang = @Th, @iGhi = 0;

    -- theo người: chi phí nhân công (không gồm tạm ứng dự án), phần vào dự án theo giờ đã ghi, phần gắn thẳng (chỉnh lý)
    SELECT p.NhanSuId, MAX(p.TaiKhoanId) TaiKhoanId, MAX(p.HoTen) HoTen,
           MAX(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.NguonChiPhi END) Nguon,
           SUM(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) CaThang,
           SUM(CASE WHEN p.NguonChiPhi = 'CHINHLY' THEN p.ChiPhiPhanBo ELSE 0 END) ChinhLy,
           SUM(CASE WHEN p.NguonChiPhi NOT IN ('TAMUNG_DA', 'CHINHLY') AND p.Loai = 'DUAN' THEN p.ChiPhiPhanBo ELSE 0 END) DuAnTheoGio,
           SUM(CASE WHEN p.NguonChiPhi NOT IN ('TAMUNG_DA', 'CHINHLY') AND p.Loai = 'NOIBO' THEN p.ChiPhiPhanBo ELSE 0 END) NoiBo,
           SUM(CASE WHEN p.NguonChiPhi = 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) TamUngDuAn,
           MAX(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.TongGioThang END) GioViec,
           MAX(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.GioChuan END) GioChuan,
           MAX(p.ChiPhiLuong) ChiPhiLuong, MAX(p.ChiPhiBHCongTy) ChiPhiBH
    INTO #ng
    FROM #pb p
    GROUP BY p.NhanSuId, CASE WHEN p.NhanSuId IS NULL THEN p.TaiKhoanId END;

    ALTER TABLE #ng ADD DenNay DECIMAL(18, 0), BenchDenNay DECIMAL(18, 0), TrangThai TINYINT, PhongBan NVARCHAR(300), DonVi NVARCHAR(300),
                        NgayCong DECIMAL(6, 2), CongChuan DECIMAL(6, 2), Vang INT, CanhBao NVARCHAR(400);
    UPDATE #ng SET DenNay = CASE WHEN Nguon = 'CHINHLY' THEN CaThang ELSE ChinhLy + ROUND((CaThang - ChinhLy) * @TienDo, 0) END;
    -- bench đến nay = phần chưa vào dự án / nội bộ (không âm)
    UPDATE #ng SET BenchDenNay = CASE WHEN DenNay - ChinhLy - DuAnTheoGio - NoiBo > 0 THEN DenNay - ChinhLy - DuAnTheoGio - NoiBo ELSE 0 END;
    UPDATE n SET TrangThai = ISNULL((SELECT MAX(b.TrangThaiDuyet) FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = @Nam AND b.Thang = @Th AND b.NhanSuId = n.NhanSuId AND b.TrangThaiDuyet IN (2, 3)), 0)
    FROM #ng n;
    UPDATE n SET PhongBan = (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId),
                 DonVi = (SELECT TOP 1 dv.TenGoi FROM dbo.DM_DONVI dv WHERE dv.Id = t.DonViId)
    FROM #ng n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId;
    UPDATE n SET NgayCong = c.NgayCong, CongChuan = c.CongChuan, Vang = c.Vang, PhongBan = ISNULL(n.PhongBan, c.PhongBan)
    FROM #ng n JOIN dbo.HR_CONG_THANG c ON c.Thang = @d1 AND (c.TaiKhoanId = n.TaiKhoanId OR c.NhanSuId = n.NhanSuId);
    -- cảnh báo để số liệu đúng
    UPDATE #ng SET CanhBao = NULLIF(CONCAT(
            CASE WHEN ISNULL(Nguon, 'KHONG_CO') = 'KHONG_CO' AND ISNULL(GioViec, 0) > 0 THEN N'Có giờ việc nhưng chưa có lương/khoán tháng · ' END,
            CASE WHEN Nguon = 'BANGLUONG' AND NgayCong IS NOT NULL AND NgayCong = 0 AND @NgayQua >= 3 THEN N'Có lương nhưng 0 ngày công chấm · ' END,
            CASE WHEN Nguon = 'BANGLUONG' AND ISNULL(GioViec, 0) < 0.5 * ISNULL(GioChuan, 0) * @TienDo AND @NgayQua >= 3 THEN N'Ghi giờ việc dưới 50% → chi phí rơi vào chờ việc (BENCH) · ' END,
            CASE WHEN Nguon = 'BANGLUONG' AND ISNULL(NgayCong, 0) > 0 AND ISNULL(GioViec, 0) > NgayCong * 8 * 1.2 THEN N'Giờ việc vượt ngày công chấm · ' END), N'');

    -- theo dự án (đến nay: giờ đã ghi là số thật; chỉnh lý theo công đã chấm)
    SELECT p.DuAnId, MAX(p.MaDuAn) MaDuAn, MAX(p.TenDuAn) TenDuAn,
           SUM(CASE WHEN p.NguonChiPhi <> 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) NhanCong,
           SUM(CASE WHEN p.NguonChiPhi = 'TAMUNG_DA' THEN p.ChiPhiPhanBo ELSE 0 END) TamUng,
           SUM(ISNULL(p.SoGio, 0)) SoGio, COUNT(DISTINCT ISNULL(p.NhanSuId, p.TaiKhoanId)) SoNguoi
    INTO #da
    FROM #pb p WHERE p.Loai = 'DUAN' AND p.DuAnId IS NOT NULL
    GROUP BY p.DuAnId;

    DECLARE @SoTamTinh INT = (SELECT COUNT(*) FROM #ng WHERE TrangThai < 2 AND CaThang > 0);
    SELECT (SELECT CONVERT(VARCHAR(7), @d1, 126) AS Thang, @NgayLV AS NgayLV, @NgayQua AS NgayQua, @TienDo AS TienDo,
                   CASE WHEN @SoTamTinh = 0 AND EXISTS (SELECT 1 FROM #ng WHERE CaThang > 0) THEN 1 ELSE 0 END AS DaChotHet, @SoTamTinh AS SoTamTinh,
                   (SELECT SUM(CaThang) FROM #ng) AS CaThang, (SELECT SUM(DenNay) FROM #ng) AS DenNay,
                   (SELECT SUM(ChinhLy + DuAnTheoGio) FROM #ng) AS VaoDuAn, (SELECT SUM(NoiBo) FROM #ng) AS NoiBo,
                   (SELECT SUM(BenchDenNay) FROM #ng) AS Bench, (SELECT SUM(TamUngDuAn) FROM #ng) AS TamUngDuAn,
                   JSON_QUERY(ISNULL((SELECT ISNULL(Nguon, 'KHONG_CO') AS Nguon, COUNT(*) AS SoNguoi, SUM(CaThang) AS CaThang, SUM(DenNay) AS DenNay FROM #ng GROUP BY ISNULL(Nguon, 'KHONG_CO') FOR JSON PATH), '[]')) AS TheoNguon,
                   JSON_QUERY(ISNULL((SELECT ISNULL(DonVi, N'(Chưa gán đơn vị)') AS DonVi, COUNT(*) AS SoNguoi, SUM(CaThang) AS CaThang, SUM(DenNay) AS DenNay, SUM(ChinhLy + DuAnTheoGio) AS VaoDuAn, SUM(BenchDenNay) AS Bench
                                      FROM #ng GROUP BY ISNULL(DonVi, N'(Chưa gán đơn vị)') ORDER BY SUM(DenNay) DESC FOR JSON PATH), '[]')) AS TheoDonVi,
                   JSON_QUERY(ISNULL((SELECT CAST(DuAnId AS VARCHAR(36)) AS DuAnId, MaDuAn, TenDuAn, NhanCong, TamUng, CAST(SoGio AS DECIMAL(10, 1)) AS SoGio, SoNguoi
                                      FROM #da ORDER BY NhanCong + TamUng DESC FOR JSON PATH), '[]')) AS DuAn,
                   JSON_QUERY(ISNULL((SELECT CAST(NhanSuId AS VARCHAR(36)) AS NsId, CAST(TaiKhoanId AS VARCHAR(36)) AS TkId, HoTen, PhongBan, DonVi, ISNULL(Nguon, 'KHONG_CO') AS Nguon, TrangThai,
                                             ChiPhiLuong, ChiPhiBH, CaThang, DenNay, ChinhLy + DuAnTheoGio AS VaoDuAn, NoiBo, BenchDenNay AS Bench, TamUngDuAn,
                                             CAST(GioViec AS DECIMAL(10, 1)) AS GioViec, CAST(GioChuan AS DECIMAL(10, 1)) AS GioChuan, NgayCong, CongChuan, Vang, CanhBao
                                      FROM #ng ORDER BY DenNay DESC FOR JSON PATH), '[]')) AS Nguoi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

/* =========================================================
   PROCEDURE: sp_HR_NhanSu_NgayLamViec_MoKhoa
   Author      : Hinova / Smartbee
   Create date : 08/05/2026
   Description :
       Mở khóa dữ liệu ngày làm việc nhân sự.
       Chỉ tài khoản có quyền mới được mở khóa.

       Bản mẫu hiện tại:
       - Cho phép userName = ceo hoặc admin mở khóa.
       - Có thể thay bằng bảng phân quyền thật sau.

   Parameters:
       @Id             : Id bản ghi
       @LyDoMoKhoa     : Lý do mở khóa
       @NguoiThucHien  : Người mở khóa

   Output:
       Success, Message
   ========================================================= */

CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_NgayLamViec_MoKhoa
(
    @Id UNIQUEIDENTIFIER,
    @LyDoMoKhoa NVARCHAR(1000),
    @NguoiThucHien NVARCHAR(256)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_HT_LaCeo(@NguoiThucHien) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS Success, N'Bạn không có quyền mở khóa dữ liệu.' AS Message;
        RETURN;
    END

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG
        WHERE Id = @Id
          AND ISNULL(IsDeleted, 0) = 0
    )
    BEGIN
        SELECT CAST(0 AS BIT) AS Success, N'Không tìm thấy dữ liệu ngày làm việc.' AS Message;
        RETURN;
    END

    UPDATE dbo.HR_NHANSU_NGAYLAMVIEC_THANG
    SET IsKhoa = 0,
        TrangThaiChot = 0,
        NgayMoKhoa = GETDATE(),
        NguoiMoKhoa = @NguoiThucHien,
        LyDoMoKhoa = @LyDoMoKhoa,
        NgaySua = GETDATE(),
        NguoiSua = @NguoiThucHien
    WHERE Id = @Id
      AND ISNULL(IsDeleted, 0) = 0;

    SELECT CAST(1 AS BIT) AS Success, N'Mở khóa dữ liệu thành công.' AS Message;
END
GO


CREATE OR ALTER PROCEDURE dbo.sp_TC_VanHanh
    @Lenh VARCHAR(40),
    @Json NVARCHAR(MAX),
    @Nguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LOWER(LTRIM(RTRIM(ISNULL(@Nguoi, N''))));
    DECLARE @j NVARCHAR(MAX) = ISNULL(@Json, N'{}');
    DECLARE @Vt UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Ceo BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @Xem BIT = CASE WHEN @Ceo = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsXem = 1 AND p.ControllerName IN ('dashboardtaichinhcontroller', 'payrollcontroller')) THEN 1 ELSE 0 END;
    DECLARE @Sua BIT = CASE WHEN @Ceo = 1 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @Vt AND p.IsCapNhat = 1 AND p.ControllerName = 'dashboardtaichinhcontroller') THEN 1 ELSE 0 END;
    IF @Xem = 0 THROW 51400, N'Vận hành tháng chỉ dành cho ceo / người có quyền xem «Dashboard tài chính» hoặc «Lương».', 1;
    IF @Lenh IN ('vh-cpc-luu', 'vh-cpc-xoa', 'vh-cpc-chep', 'vh-dt-luu', 'vh-phuchoi') AND @Sua = 0
        THROW 51401, N'Cần quyền Cập nhật «Dashboard tài chính» để sửa chi phí chung / doanh thu.', 1;

    DECLARE @Th DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
    IF @Th IS NULL SET @Th = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @Th2 DATE = DATEADD(MONTH, 1, @Th);
    DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
    DECLARE @Id UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
    DECLARE @Cu NVARCHAR(MAX), @Moi NVARCHAR(MAX);

    /* ================= CHI PHÍ CHUNG ================= */
    IF @Lenh = 'vh-cpc-luu'
    BEGIN
        DECLARE @Khoan NVARCHAR(150) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Khoan'))), N'');
        DECLARE @SoTien DECIMAL(18, 0) = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@j, '$.SoTien'));
        IF @Khoan IS NULL THROW 51402, N'Chưa nhập khoản chi phí.', 1;
        IF @SoTien IS NULL OR @SoTien < 0 THROW 51403, N'Số tiền không hợp lệ.', 1;
        DECLARE @Dv UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DonViId'));
        IF @Id IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id)
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.TC_CHIPHICHUNG SET DonViId = @Dv, Khoan = @Khoan, NoiDung = JSON_VALUE(@j, '$.NoiDung'), SoTien = @SoTien,
                   GhiChu = JSON_VALUE(@j, '$.GhiChu'), IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        END
        ELSE
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguoiTao)
            VALUES (@Id, @Th, @Dv, @Khoan, JSON_VALUE(@j, '$.NoiDung'), @SoTien, JSON_VALUE(@j, '$.GhiChu'), @u);
        END
        SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-xoa'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id AND IsDeleted = 0) THROW 51404, N'Không tìm thấy dòng chi phí chung.', 1;
        SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Id;
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', @Id, Thang, 'XOA', @Cu, NULL, @LyDo, @u FROM dbo.TC_CHIPHICHUNG WHERE Id = @Id;
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cpc-chep'   -- chép các khoản tháng trước (khoản định kỳ) sang tháng đang xem, bỏ qua khoản đã có (cùng Khoản + Nội dung + Đơn vị)
    BEGIN
        DECLARE @Tr DATE = DATEADD(MONTH, -1, @Th);
        DECLARE @chep TABLE (Id UNIQUEIDENTIFIER, Nguon UNIQUEIDENTIFIER);
        INSERT dbo.TC_CHIPHICHUNG (Id, Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, NguonChep, NguoiTao)
        OUTPUT inserted.Id, inserted.NguonChep INTO @chep
        SELECT NEWID(), @Th, c.DonViId, c.Khoan, c.NoiDung, c.SoTien, c.GhiChu, c.Id, @u
        FROM dbo.TC_CHIPHICHUNG c
        WHERE c.Thang = @Tr AND c.IsDeleted = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.TC_CHIPHICHUNG d WHERE d.Thang = @Th AND d.IsDeleted = 0 AND d.Khoan = c.Khoan
                          AND ISNULL(d.NoiDung, N'') = ISNULL(c.NoiDung, N'') AND ISNULL(d.DonViId, '00000000-0000-0000-0000-000000000000') = ISNULL(c.DonViId, '00000000-0000-0000-0000-000000000000'));
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        SELECT 'CPC', c.Id, @Th, 'CHEP', NULL,
               (SELECT x.Id, CONVERT(CHAR(7), x.Thang, 120) Thang, x.DonViId, x.Khoan, x.NoiDung, x.SoTien, x.GhiChu, x.IsDeleted FROM dbo.TC_CHIPHICHUNG x WHERE x.Id = c.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'Chép từ tháng ' + CONVERT(CHAR(7), @Tr, 120), @u
        FROM @chep c;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM @chep) SoDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-cauhinh'   -- đọc (không có CachPhanBo) / lưu cách phân bổ (chỉ ceo/admin)
    BEGIN
        DECLARE @Cach VARCHAR(20) = UPPER(JSON_VALUE(@j, '$.CachPhanBo'));
        IF @Cach IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51405, N'Chỉ ceo đổi được cách phân bổ chi phí chung.', 1;
            IF @Cach NOT IN ('GIO', 'NHANCONG', 'DOANHTHU') THROW 51406, N'Cách phân bổ không hợp lệ.', 1;
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(ISNULL(GiaTri, N'{}'), '$.CachPhanBo', @Cach), NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_PHANBO_CPC';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_PHANBO_CPC', N'{"CachPhanBo":"' + @Cach + N'"}', N'Vận hành tháng: cơ sở phân bổ chi phí chung', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
            SELECT 'CAUHINH', NULL, NULL, 'CAUHINH', @Cu, GiaTri, @LyDo, @u FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC';
        END
        SELECT (SELECT ISNULL(JSON_VALUE(GiaTri, '$.CachPhanBo'), 'GIO') CachPhanBo, @Ceo LaCeo FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_PHANBO_CPC' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- doanh thu tháng theo dự án (cùng quy tắc «Điều hành»): dùng cho vh-cpc-ds (cơ sở DOANHTHU) và vh-dt-ds ---------- */
    /* ---------- số của tháng: MỘT nơi tính (sp_TC_VanHanh_TinhThang) cho chi phí chung / doanh thu / lời lãi ---------- */
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds', 'vh-xuhuong')   -- vh-lailo / báo cáo tự tạo bảng riêng trong sp_TC_VanHanh_LaiLoJson (không trùng tên lồng nhau)
    BEGIN
    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    END
    IF @Lenh IN ('vh-cpc-ds', 'vh-dt-ds')
        EXEC dbo.sp_TC_VanHanh_TinhThang @Th;

    IF @Lenh = 'vh-cpc-ds'
    BEGIN
        DECLARE @Tong DECIMAL(18, 0), @DaPB DECIMAL(18, 0), @CachPB VARCHAR(20), @ThCs DATE;
        SELECT @Tong = CpChungTong, @DaPB = CpChungDaPB, @CachPB = CachPhanBo, @ThCs = ThangCoSo FROM #vhTong;
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @CachPB CachPhanBo, CONVERT(CHAR(7), @ThCs, 120) ThangCoSo, @Sua QuyenSua, @Ceo LaCeo,
                       @Tong Tong, @DaPB DaPhanBo, @Tong - @DaPB ChuaPhanBo,
                       ISNULL((SELECT SUM(SoTien) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0), 0) ThangTruoc,
                       (SELECT COUNT(*) FROM dbo.TC_CHIPHICHUNG WHERE Thang = DATEADD(MONTH, -1, @Th) AND IsDeleted = 0) SoDongThangTruoc,
                       (SELECT c.Id, c.Khoan, c.NoiDung, c.SoTien, c.DonViId, dv.TenGoi TenDonVi, c.GhiChu, ISNULL(c.NguoiSua, c.NguoiTao) NguoiSua,
                               CONVERT(VARCHAR(16), ISNULL(c.NgaySua, c.NgayTao), 120) NgaySua, CASE WHEN c.NguonChep IS NULL THEN 0 ELSE 1 END DaChep
                        FROM dbo.TC_CHIPHICHUNG c LEFT JOIN dbo.DM_DONVI dv ON dv.Id = c.DonViId
                        WHERE c.Thang = @Th AND c.IsDeleted = 0 ORDER BY c.Khoan, c.NoiDung FOR JSON PATH) Dong,
                       (SELECT Khoan, SUM(SoTien) SoTien, COUNT(*) SoDong FROM dbo.TC_CHIPHICHUNG WHERE Thang = @Th AND IsDeleted = 0 GROUP BY Khoan ORDER BY SUM(SoTien) DESC FOR JSON PATH) TheoKhoan,
                       (SELECT p.DuAnId, d.MaDuAn, d.TenDuAn, ROUND(p.CoSo, 2) CoSo,
                               CAST(ROUND(100.0 * p.CpChung / NULLIF(@Tong, 0), 1) AS DECIMAL(6, 1)) TyLe, CAST(ROUND(p.CpChung, 0) AS DECIMAL(18, 0)) SoTien
                        FROM #vhDa p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                        WHERE p.CpChung > 0 ORDER BY p.CpChung DESC FOR JSON PATH) PhanBo,
                       (SELECT Id, TenGoi FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi FOR JSON PATH) DonVi,
                       (SELECT DISTINCT TOP 50 Khoan FROM dbo.TC_CHIPHICHUNG WHERE IsDeleted = 0 ORDER BY Khoan FOR JSON PATH) KhoanDaDung
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= DOANH THU ================= */
    IF @Lenh = 'vh-dt-ds'
    BEGIN
        SELECT (SELECT CONVERT(CHAR(7), @Th, 120) Thang, @Sua QuyenSua,
                       ISNULL((SELECT SUM(NghiemThu) FROM #vhDa), 0) NghiemThu, ISNULL((SELECT SUM(ThucThu) FROM #vhDa), 0) ThucThu, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0) DoanhThu,
                       (SELECT x.Id, x.DuAnId, d.MaDuAn, d.TenDuAn, x.HopDongId, h.SoHopDong, h.TenHopDong, x.SoDot, x.TenDot,
                               CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, ISNULL(x.MaTienTe, h.MaTienTe) MaTienTe,
                               CONVERT(CHAR(10), x.NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), x.NgayNghiemThu, 120) NgayNghiemThu, CONVERT(CHAR(10), x.NgayThucTe, 120) NgayThucTe,
                               x.DaThanhToan, CONVERT(CHAR(10), x.NgayXuatHoaDon, 120) NgayXuatHoaDon, x.SoHoaDon, x.GhiChu,
                               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu'
                                    WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu'
                                    WHEN x.NgayDuKien < CAST(GETDATE() AS DATE) THEN N'Quá hạn' ELSE N'Chưa đến hạn' END TrangThai,
                               CASE WHEN COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2 THEN 1
                                    WHEN x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2 THEN 1 ELSE 0 END TrongThang,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.PhieuThuId IS NOT NULL) THEN 1 ELSE 0 END CoPhieuThu
                        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
                        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
                        WHERE ISNULL(x.IsDeleted, 0) = 0
                          AND ((COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @Th AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @Th2)
                               OR (x.NgayThucTe >= @Th AND x.NgayThucTe < @Th2)
                               OR (ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND (x.NgayDuKien IS NULL OR x.NgayDuKien < @Th2)))
                        ORDER BY CASE WHEN ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL THEN 0 ELSE 1 END, x.NgayDuKien, d.MaDuAn, x.SoDot FOR JSON PATH) Dot,
                       (SELECT t.Id, d.MaDuAn, d.TenDuAn, CONVERT(CHAR(10), COALESCE(t.NgayChungTu, t.NgayTao), 120) Ngay, ISNULL(t.TongThu, 0) SoTien, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 300) NoiDung
                        FROM dbo.TAICHINH_QUANLYTHU t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId
                        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @Th AND COALESCE(t.NgayChungTu, t.NgayTao) < @Th2
                        ORDER BY COALESCE(t.NgayChungTu, t.NgayTao) FOR JSON PATH) PhieuThu,
                       (SELECT h.Id, h.DuAnId, d.MaDuAn, d.TenDuAn, h.SoHopDong, h.TenHopDong, CAST(ISNULL(h.GiaTriHopDong, 0) AS DECIMAL(18, 0)) GiaTri, h.MaTienTe,
                               ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.HopDongId = h.Id AND ISNULL(x.IsDeleted, 0) = 0), 0) DotCuoi
                        FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                        WHERE ISNULL(h.IsDeleted, 0) = 0 ORDER BY d.MaDuAn, h.SoHopDong FOR JSON PATH) HopDong,
                       -- dự án có chi phí trong tháng (trực tiếp hoặc nhân công) nhưng CHƯA có doanh thu nào (đợt thanh toán / phiếu thu) → gợi ý nhập
                       (SELECT c.DuAnId, d.MaDuAn, d.TenDuAn, CAST(c.CpTrucTiep + c.NhanCong AS DECIMAL(18, 0)) ChiPhi,
                               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = c.DuAnId AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END CoHopDong
                        FROM #vhDa c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                        WHERE c.CpTrucTiep + c.NhanCong > 0
                          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = c.DuAnId AND ISNULL(x.IsDeleted, 0) = 0)
                          AND NOT EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYTHU t WHERE t.DuAnId = c.DuAnId AND ISNULL(t.IsDeleted, 0) = 0)
                        ORDER BY c.CpTrucTiep + c.NhanCong DESC FOR JSON PATH) ThieuDoanhThu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= ĐỢT 6: LỜI LÃI VẬN HÀNH · XU HƯỚNG · BÁO CÁO ĐỊNH KỲ ================= */
    IF @Lenh = 'vh-lailo'
    BEGIN
        DECLARE @LL NVARCHAR(MAX);
        EXEC dbo.sp_TC_VanHanh_LaiLoJson @Th, @LL OUTPUT;
        SELECT JSON_MODIFY(JSON_MODIFY(@LL, '$.LaCeo', CAST(@Ceo AS BIT)), '$.QuyenSua', CAST(@Sua AS BIT)) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-xuhuong'   -- tính theo nút (nặng: mỗi tháng một lượt tính) — N tháng kết thúc ở tháng đang xem
    BEGIN
        DECLARE @SoTh INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoThang')), 6), @k INT, @Tk DATE;
        IF @SoTh < 2 SET @SoTh = 2; IF @SoTh > 12 SET @SoTh = 12;
        CREATE TABLE #xh (Thang DATE, DoanhThu DECIMAL(18, 0), CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), CpChung DECIMAL(18, 0), SoTamTinh INT);
        SET @k = @SoTh - 1;
        WHILE @k >= 0
        BEGIN
            SET @Tk = DATEADD(MONTH, -@k, @Th);
            TRUNCATE TABLE #vhDa; TRUNCATE TABLE #vhTong;
            EXEC dbo.sp_TC_VanHanh_TinhThang @Tk;
            INSERT #xh SELECT @Tk, ISNULL((SELECT SUM(DoanhThu) FROM #vhDa), 0), ISNULL((SELECT SUM(CpTrucTiep) FROM #vhDa), 0),
                              t.NcDuAn + t.NcNoiBo + t.NcBench, t.CpChungTong, t.SoTamTinh FROM #vhTong t;
            SET @k -= 1;
        END
        SELECT (SELECT CONVERT(CHAR(7), Thang, 120) Thang, DoanhThu, CpTrucTiep, NhanCong, CpChung, DoanhThu - CpTrucTiep - NhanCong - CpChung LoiNhuan, SoTamTinh
                FROM #xh ORDER BY Thang FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-cauhinh'   -- đọc / lưu cấu hình báo cáo định kỳ (lưu: chỉ ceo)
    BEGIN
        IF JSON_QUERY(@j, '$.CauHinh') IS NOT NULL
        BEGIN
            IF @Ceo = 0 THROW 51412, N'Chỉ ceo đổi được cấu hình báo cáo định kỳ.', 1;
            DECLARE @ch NVARCHAR(MAX) = JSON_QUERY(@j, '$.CauHinh');
            DECLARE @chMoi NVARCHAR(MAX) = (SELECT CAST(CASE WHEN JSON_VALUE(@ch, '$.Bat') = 'false' THEN 0 ELSE 1 END AS BIT) Bat,
                                                   JSON_QUERY(ISNULL((SELECT '[' + STRING_AGG('"' + CAST(t.Id AS VARCHAR(36)) + '"', ',') + ']'
                                                                      FROM OPENJSON(@ch, '$.NguoiNhan') x JOIN dbo.TAIKHOAN t ON t.Id = TRY_CAST(x.value AS UNIQUEIDENTIFIER)), '[]')) NguoiNhan,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) BETWEEN 1 AND 28 THEN TRY_CAST(JSON_VALUE(@ch, '$.NgayThang') AS INT) ELSE 5 END NgayThang,
                                                   CASE WHEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) BETWEEN 0 AND 23 THEN TRY_CAST(JSON_VALUE(@ch, '$.Gio') AS INT) ELSE 8 END Gio,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.HangTuan') = 'false' THEN 0 ELSE 1 END AS BIT) HangTuan,
                                                   CAST(CASE WHEN JSON_VALUE(@ch, '$.Email') = 'false' THEN 0 ELSE 1 END AS BIT) Email
                                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            SELECT @Cu = GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO';
            UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @chMoi, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'VH_BAOCAO';
            IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('VH_BAOCAO', @chMoi, N'Vận hành tháng: báo cáo lời lãi định kỳ', @u, GETDATE());
            INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi) VALUES ('CAUHINH', NULL, NULL, 'CAUHINH', @Cu, @chMoi, N'Báo cáo định kỳ', @u);
        END
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VH_BAOCAO' AND ISJSON(GiaTri) = 1), N'{}')) CauHinh, @Ceo LaCeo,
                       (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, CASE WHEN NULLIF(LTRIM(t.Email), '') IS NULL THEN 0 ELSE 1 END CoEmail
                        FROM dbo.TAIKHOAN t WHERE @Ceo = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.UserName NOT LIKE N'ns:%'
                        ORDER BY t.Ten, t.HoLot FOR JSON PATH) TaiKhoan,
                       (SELECT TOP 10 g.Khoa, CONVERT(VARCHAR(16), MAX(g.NgayGui), 120) NgayGui, COUNT(*) SoNguoi, SUM(CASE WHEN g.NgayEmail IS NOT NULL AND g.EmailLoi IS NULL THEN 1 ELSE 0 END) SoThu,
                               MAX(g.EmailLoi) EmailLoi
                        FROM dbo.TC_VANHANH_GUI g GROUP BY g.Khoa ORDER BY MAX(g.NgayGui) DESC FOR JSON PATH) LanGui
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-baocao-gui'   -- «Gửi ngay» báo cáo tháng đang xem cho người nhận (chuông ngay; thư gửi ở lượt BE kế tiếp)
    BEGIN
        IF @Ceo = 0 THROW 51413, N'Chỉ ceo gửi được báo cáo định kỳ.', 1;
        EXEC dbo.sp_TC_VanHanh_BaoCao_Gui @iCheDo = 'GUINGAY', @iChiGhi = 1, @iNguoi = @u, @iThang = @Th;
        SELECT (SELECT CAST(1 AS BIT) Ok, (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan()) SoNguoi,
                       (SELECT COUNT(*) FROM dbo.fn_TC_VanHanh_NguoiNhan() WHERE Email IS NOT NULL) SoCoEmail FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-dt-luu'   -- sửa đợt thanh toán có sẵn (Id) hoặc thêm đợt mới vào hợp đồng (HopDongId)
    BEGIN
        DECLARE @Hd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.HopDongId'));
        DECLARE @DtTien FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.SoTien'));
        DECLARE @NNT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayNghiemThu'), '')),
                @NTT DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayThucTe'), '')),
                @NDK DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayDuKien'), '')),
                @NHD DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.NgayXuatHoaDon'), ''));
        DECLARE @DaTT BIT = CASE WHEN @NTT IS NOT NULL THEN 1 ELSE ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.DaThanhToan')), 0) END;
        IF @DtTien IS NULL OR @DtTien < 0 THROW 51407, N'Số tiền đợt thanh toán không hợp lệ.', 1;
        IF @Id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id AND ISNULL(IsDeleted, 0) = 0) THROW 51408, N'Không tìm thấy đợt thanh toán.', 1;
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), TenDot), SoTien = @DtTien, NgayDuKien = @NDK, NgayNghiemThu = @NNT, NgayThucTe = @NTT,
                DaThanhToan = @DaTT, NgayXuatHoaDon = @NHD, SoHoaDon = NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), GhiChu = JSON_VALUE(@j, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Id;
        END
        ELSE
        BEGIN
            DECLARE @HdDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @Hd AND ISNULL(IsDeleted, 0) = 0);
            IF @HdDa IS NULL THROW 51409, N'Chọn hợp đồng để thêm đợt thanh toán.', 1;
            SET @Id = NEWID();
            INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, NgayDuKien, NgayNghiemThu, NgayThucTe, DaThanhToan, NgayXuatHoaDon, SoHoaDon, GhiChu, NguoiTao)
            VALUES (@Id, @Hd, @HdDa, ISNULL((SELECT MAX(SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE HopDongId = @Hd AND ISNULL(IsDeleted, 0) = 0), 0) + 1,
                    ISNULL(NULLIF(JSON_VALUE(@j, '$.TenDot'), N''), N'Đợt thanh toán'), @DtTien, @NDK, @NNT, @NTT, @DaTT, @NHD, NULLIF(JSON_VALUE(@j, '$.SoHoaDon'), N''), JSON_VALUE(@j, '$.GhiChu'), LEFT(@u, 50));
        END
        SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                              CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                       FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES ('DT', @Id, @Th, CASE WHEN @Cu IS NULL THEN 'THEM' ELSE 'SUA' END, @Cu, @Moi, @LyDo, @u);
        SELECT (SELECT CAST(1 AS BIT) Ok, @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ================= LỊCH SỬ + PHỤC HỒI THEO LẦN ================= */
    IF @Lenh = 'vh-ls'
    BEGIN
        SELECT (SELECT TOP 300 l.Id, l.Bang, l.BanGhiId, CONVERT(CHAR(7), l.Thang, 120) Thang, l.HanhDong, l.DuLieuCu, l.DuLieuMoi, l.LyDo, l.Nguoi,
                       CONVERT(VARCHAR(16), l.Ngay, 120) Ngay
                FROM dbo.TC_VANHANH_LS l
                WHERE (@Id IS NOT NULL AND l.BanGhiId = @Id)
                   OR (@Id IS NULL AND (l.Thang = @Th OR l.Bang = 'CAUHINH') AND (JSON_VALUE(@j, '$.Bang') IS NULL OR l.Bang = JSON_VALUE(@j, '$.Bang')))
                ORDER BY l.Id DESC FOR JSON PATH) AS Json;
        RETURN;
    END

    IF @Lenh = 'vh-phuchoi'   -- đưa bản ghi về trạng thái TRƯỚC lần thay đổi LsId (DuLieuCu); lần THEM/CHEP → xoá mềm (CPC)
    BEGIN
        DECLARE @Ls BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.LsId'));
        DECLARE @Bang VARCHAR(20), @Bg UNIQUEIDENTIFIER, @Old NVARCHAR(MAX), @Hdg VARCHAR(20), @LsTh DATE;
        SELECT @Bang = Bang, @Bg = BanGhiId, @Old = DuLieuCu, @Hdg = HanhDong, @LsTh = Thang FROM dbo.TC_VANHANH_LS WHERE Id = @Ls;
        IF @Bang IS NULL OR @Bang NOT IN ('CPC', 'DT') THROW 51410, N'Không tìm thấy lần thay đổi để phục hồi.', 1;
        IF @Bang = 'DT' AND @Old IS NULL THROW 51411, N'Đợt thanh toán thêm mới không phục hồi về «chưa có» tại đây — xoá đợt ở màn Hợp đồng.', 1;
        IF @Bang = 'CPC'
        BEGIN
            SELECT @Cu = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            IF @Old IS NULL
                UPDATE dbo.TC_CHIPHICHUNG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @Bg;
            ELSE
                UPDATE dbo.TC_CHIPHICHUNG SET DonViId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@Old, '$.DonViId')), Khoan = JSON_VALUE(@Old, '$.Khoan'),
                       NoiDung = JSON_VALUE(@Old, '$.NoiDung'), SoTien = TRY_CONVERT(DECIMAL(18, 0), JSON_VALUE(@Old, '$.SoTien')), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                       IsDeleted = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.IsDeleted')), 0), NgaySua = GETDATE(), NguoiSua = @u
                WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, CONVERT(CHAR(7), Thang, 120) Thang, DonViId, Khoan, NoiDung, SoTien, GhiChu, IsDeleted FROM dbo.TC_CHIPHICHUNG WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        ELSE
        BEGIN
            SELECT @Cu = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                 CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                          FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            UPDATE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
            SET TenDot = JSON_VALUE(@Old, '$.TenDot'), SoTien = TRY_CONVERT(FLOAT, JSON_VALUE(@Old, '$.SoTien')),
                NgayDuKien = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayDuKien')), NgayNghiemThu = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayNghiemThu')),
                NgayThucTe = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayThucTe')), DaThanhToan = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Old, '$.DaThanhToan')), 0),
                NgayXuatHoaDon = TRY_CONVERT(DATE, JSON_VALUE(@Old, '$.NgayXuatHoaDon')), SoHoaDon = JSON_VALUE(@Old, '$.SoHoaDon'), GhiChu = JSON_VALUE(@Old, '$.GhiChu'),
                NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
            WHERE Id = @Bg;
            SELECT @Moi = (SELECT Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, CONVERT(CHAR(10), NgayDuKien, 120) NgayDuKien, CONVERT(CHAR(10), NgayNghiemThu, 120) NgayNghiemThu,
                                  CONVERT(CHAR(10), NgayThucTe, 120) NgayThucTe, DaThanhToan, CONVERT(CHAR(10), NgayXuatHoaDon, 120) NgayXuatHoaDon, SoHoaDon, GhiChu
                           FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN WHERE Id = @Bg FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        END
        INSERT dbo.TC_VANHANH_LS (Bang, BanGhiId, Thang, HanhDong, DuLieuCu, DuLieuMoi, LyDo, Nguoi)
        VALUES (@Bang, @Bg, @LsTh, 'PHUCHOI', @Cu, @Moi, ISNULL(@LyDo, N'Phục hồi về trước lần #' + CAST(@Ls AS NVARCHAR(20))), @u);
        SELECT (SELECT CAST(1 AS BIT) Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    ;THROW 51499, N'Lệnh vận hành không hợp lệ.', 1;
END
GO


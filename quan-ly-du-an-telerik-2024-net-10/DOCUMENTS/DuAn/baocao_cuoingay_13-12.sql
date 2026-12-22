/* ============================================================================
   «Tóm tắt cuối ngày» trong Báo cáo nhanh kỳ Ngày (13/12/2026 tối) — chủ dự án: «Cuối ngày cho tóm tắt nhanh kết quả dự án kiểu như sau»
   (mẫu tay của người quản lý 26.cly.dhdn: số người sáng / chiều / tối · khối «KL VV» / «KL CTH» tổng hộp · công đoạn đã làm / tổng ~ % · Khó khăn)
   + «gắn tip từ dự án trong bảng Điểm danh hôm nay và gọi tóm tắt nội dung báo cáo của dự án».
   KHÔNG bảng song song: một nguồn DUAN_BAOCAO_TIENDO (Loai NGAY) lưu qua bcn-bc-luu sẵn có;
     - khối / công đoạn = phần tử KhoiLuong JSON có CongDoan = 1 (Khoi, KhoiTong, Ten, DonVi, KH = tổng, LuyKe, Ky = LuyKe − luỹ kế hôm trước)
       → tab Báo cáo của Xem dự án vẫn đọc được (luỹ kế = cộng Ky các báo cáo đã gửi);
     - số người theo buổi + tên gọi trong báo cáo = cột mới TomTatNgay (JSON {S,C,T,Ten,Tu:{S,C,T},Text}).
   1) DUAN_BAOCAO_TIENDO + TomTatNgay (bảng SQL, không EF).
   2) sp_DUAN_BaoCaoCuoiNgay (gọi qua sp_DUAN_BaoCaoNhanh lệnh bcn-cn-*, route /QuanLyCongViec/KhoiLuong sẵn có — không route / quyền mới):
        bcn-cn-doc {DuAnId,Ngay}  : số người tự đếm theo buổi + báo cáo ngày đã gửi gần nhất trước ngày (để chép khối / công đoạn, so sánh)
        bcn-cn-ghi {Id,TomTat,Gui}: ghi TomTatNgay cho báo cáo vừa lưu; Gui = 1 và báo cáo đã gửi → chuông người có thẩm quyền dự án
                                    (fn_DUAN_NguoiThamQuyen trừ đối tác, trừ người gửi) — Telegram tự lấy từ DUAN_THONGBAO_NHACVIEC
        bcn-cn-tom {DuAnId,Ngay}  : báo cáo ngày đã gửi ≤ ngày (2 bản mới nhất: hôm nay + hôm trước) — tip ở «Điểm danh hôm nay»
      Buổi: có giờ vào/ra (CL_CHAMNHANH_NGAY, thiếu thì lượt LOG VAO/RA): sáng = vào trước 12:00 · chiều = vào trước 17:00 và (chưa ra hoặc ra sau 13:30)
            · tối = ra từ 18:30 (hoặc vào từ 18:00); điểm danh không giờ = sáng + chiều; dự án không dùng QR (không dòng ngày) → người có chấm công = sáng + chiều.
   3) sp_DUAN_BaoCaoCuoiNgay_Nhac (NhacVanHanh, không tham số) — phạm vi: dự án có chấm công hoặc có phát sinh sản lượng trong ngày (chủ dự án 13/12):
      a) từ Gio (18h) chưa có báo cáo ngày đã gửi → chuông người phụ trách báo cáo (fn_DUAN_BaoCao_NguoiPhuTrach), một lần / dự án / ngày;
      b) từ GioGui (21h) → tóm tắt cuối ngày tới người quản lý chấm công + người được uỷ quyền chấm công (fn_DUAN_NguoiThamQuyen LaQuanLy / LaUyQuyen,
         trừ đối tác), chuông NHAC → Telegram tự gửi: có báo cáo đã gửi = văn bản tóm tắt của báo cáo; chưa có = bản tự tổng hợp (người theo buổi + sản lượng
         hôm nay theo công việc); một lần / người / dự án / ngày (Khoa BCCN-21).
      Cấu hình HT_CAUHINH_CHUNG DUAN_BC_CUOINGAY {"Bat":0|1,"Gio":18,"GioGui":21,"GuiQuanLy":0|1}.
   4) sp_DUAN_BaoCaoNhanh: thêm một dòng chuyển lệnh bcn-cn-* (phần còn lại giữ nguyên định nghĩa PROD md5 AC7E625F…).
   Idempotent. ĐÃ CHẠY: DEV ✓ 13/12/2026 tối (md5 fn_Buoi 0C94F0ED · sp_DUAN_BaoCaoCuoiNgay 62F824B7 · _Nhac A52F247A (bản 21h) · sp_DUAN_BaoCaoNhanh 808B1A5D; thử rollback lưu + gửi + tom + nhắc 18h + gửi 21h một lần) · PROD ✓ 13/12/2026 tối (chủ dự án «Chạy PROD»; trước khi chạy sp_DUAN_BaoCaoNhanh PROD = AC7E625F đúng bản sao lưu; md5 4/4 = DEV; thử rollback: bcn-cn-doc 26.cly.dhdn 13/12 = 7/6/4, mô phỏng 21h 16 tóm tắt / 9 người quản lý + 3 nhắc / 2 người phụ trách, đã hoàn tác)
   Bản 2 (13/12 khuya, «làm tiếp»): bcn-cn-ghi — báo cáo hôm nay gửi TRƯỚC giờ gửi tóm tắt (21h) thì người quản lý / uỷ quyền chấm công (không phải chủ trì)
      không nhận chuông ngay, chỉ nhận một lần lúc 21h (tránh báo trùng); gửi sau 21h báo ngay như cũ. DEV ✓ (md5 sp_DUAN_BaoCaoCuoiNgay E8C2C361; thử rollback
      trước 21h 0 chuông / sau 21h 1 chuông / 21h gửi đúng văn bản báo cáo) · PROD ✓ bản 2 13/12 khuya (chủ dự án «Chạy PROD»; trước đó PROD = bản 1 62F824B7; sau chạy md5 4/4 = DEV).
   Bản 4 (14/12, chủ dự án «Khi gửi nhanh là sẵn gửi luôn telegram cho mọi người liên quan đến dự án (Chủ trì, quản lý, chấm công, báo cáo)»):
      bcn-cn-ghi gửi NGAY (bỏ hoãn tới 21h của bản 2) cho chủ trì / quản lý / uỷ quyền chấm công / người chính + người phụ trách báo cáo, trừ đối tác và người gửi;
      chuông NHAC → Telegram tự nhắn; 21h bỏ người đã nhận báo cáo của dự án trong ngày. DEV ✓ 14/12 (md5 sp_DUAN_BaoCaoCuoiNgay E43A7746 · _Nhac 63A93FF7; thử rollback: quản lý chấm công nhận ngay khi gửi, 21h không gửi lại, chưa gửi thì 21h vẫn gửi) · PROD ✓ 14/12 (chủ dự án «Chạy PROD»; trước đó PROD = bản 2 E8C2C361 / A52F247A; sau chạy md5 4/4 = DEV; 26.cly.dhdn khi gửi báo caotvt, hoadt, tramttb, thaoltt88)
   Phục hồi: _saoluu_baocao_cuoingay_truoc_13-12.sql (sp_DUAN_BaoCaoNhanh cũ); cột TomTatNgay để lại vô hại.
   ============================================================================ */
IF COL_LENGTH('dbo.DUAN_BAOCAO_TIENDO', 'TomTatNgay') IS NULL ALTER TABLE dbo.DUAN_BAOCAO_TIENDO ADD TomTatNgay nvarchar(max) NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_BaoCaoCuoiNgay_Buoi (@DuAnId uniqueidentifier, @Ngay date)
RETURNS TABLE
AS RETURN
(
    WITH n AS (   -- người điểm danh trong ngày (cả đăng ký mới chưa có hồ sơ)
        SELECT Ai = ISNULL(x.NhanSuId, x.DangKyId),
               GioVao = COALESCE(x.GioVao, (SELECT MIN(l.ThoiGian) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = x.DuAnId AND l.Ngay = x.Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO'
                                            AND ISNULL(l.NhanSuId, l.DangKyId) = ISNULL(x.NhanSuId, x.DangKyId))),
               GioRa = COALESCE(x.GioRa, (SELECT MAX(l.ThoiGian) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = x.DuAnId AND l.Ngay = x.Ngay AND l.KetQua = 'OK' AND l.Loai = 'RA'
                                            AND ISNULL(l.NhanSuId, l.DangKyId) = ISNULL(x.NhanSuId, x.DangKyId)))
        FROM dbo.CL_CHAMNHANH_NGAY x
        WHERE x.DuAnId = @DuAnId AND x.Ngay = @Ngay AND ISNULL(x.NhanSuId, x.DangKyId) IS NOT NULL
    ), cc AS (    -- người có chấm công dự án trong ngày
        SELECT DISTINCT c.NhanSuId Ai FROM dbo.CHAMCONGNHANSUCHINHLY c
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay)
    ), p AS (
        SELECT Ai,
               S = CASE WHEN GioVao IS NULL OR CAST(GioVao AS time) < '12:00' THEN 1 ELSE 0 END,
               C = CASE WHEN GioVao IS NULL OR (CAST(GioVao AS time) < '17:00' AND (GioRa IS NULL OR CAST(GioRa AS time) > '13:30')) THEN 1 ELSE 0 END,
               T = CASE WHEN CAST(GioRa AS time) >= '18:30' OR CAST(GioVao AS time) >= '18:00' THEN 1 ELSE 0 END
        FROM (SELECT Ai, MIN(GioVao) GioVao, MAX(GioRa) GioRa FROM n GROUP BY Ai) g
    )
    SELECT S = ISNULL(SUM(S), 0), C = ISNULL(SUM(C), 0), T = ISNULL(SUM(T), 0),
           SoDiemDanh = COUNT(*), SoChamCong = (SELECT COUNT(*) FROM cc), Nguon = 'QR'
    FROM p
    HAVING COUNT(*) > 0
    UNION ALL
    SELECT COUNT(*), COUNT(*), 0, 0, COUNT(*), 'CC' FROM cc
    WHERE NOT EXISTS (SELECT 1 FROM n)
    HAVING COUNT(*) > 0
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoCuoiNgay
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @iDuLieu = ISNULL(NULLIF(@iDuLieu, N''), N'{}');
    DECLARE @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier),
            @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Ngay') AS date), CAST(GETDATE() AS date)),
            @BcId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier);

    IF @iLenh = 'bcn-cn-ghi'
    BEGIN
        DECLARE @tt tinyint, @nt varchar(256);
        SELECT @DuAnId = DuAnId, @Ngay = TuNgay, @tt = TrangThai, @nt = NguoiTao FROM dbo.DUAN_BAOCAO_TIENDO WHERE Id = @BcId AND IsDeleted = 0 AND Loai = 'NGAY';
        IF @DuAnId IS NULL THROW 50461, N'Không tìm thấy báo cáo ngày cần ghi tóm tắt.', 1;
        IF @nt <> @iUserName AND dbo.fn_QCV_LaQuanTri(@iUserName) = 0 THROW 50462, N'Chỉ người lập báo cáo được sửa tóm tắt.', 1;
        DECLARE @tom nvarchar(max) = JSON_QUERY(@iDuLieu, '$.TomTat');
        IF @tom IS NOT NULL UPDATE dbo.DUAN_BAOCAO_TIENDO SET TomTatNgay = @tom WHERE Id = @BcId;
        DECLARE @so int = 0;
        IF ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Gui') AS bit), 0) = 1 AND @tt = 1
        BEGIN
            DECLARE @ma nvarchar(100), @ten nvarchar(500), @txt nvarchar(max) = JSON_VALUE(@tom, '$.Text');
            DECLARE @cfgCn nvarchar(max) = (SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_BC_CUOINGAY');
            DECLARE @hoan bit = CASE WHEN @Ngay = CAST(GETDATE() AS date)
                                      AND ISNULL(TRY_CAST(JSON_VALUE(@cfgCn, '$.Bat') AS bit), 1) = 1
                                      AND ISNULL(TRY_CAST(JSON_VALUE(@cfgCn, '$.GuiQuanLy') AS bit), 1) = 1
                                      AND DATEPART(HOUR, GETDATE()) < ISNULL(TRY_CAST(JSON_VALUE(@cfgCn, '$.GioGui') AS int), 21) THEN 1 ELSE 0 END;
            SELECT @ma = MaDuAn, @ten = TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
            CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(max), Url nvarchar(1000), MucDo varchar(20), Khoa nvarchar(300));
            INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
            SELECT q.UserId, N'Báo cáo cuối ngày ' + CONVERT(varchar(5), @Ngay, 103) + N' · ' + ISNULL(@ma, N''),
                   ISNULL(@txt, ISNULL(@ten, N'')), '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(@DuAnId AS varchar(36))) + '&tab=baocao', 'info',
                   N'BCCN|' + CAST(@DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @Ngay, 112)
                     + N'|' + CONVERT(varchar(32), HASHBYTES('MD5', ISNULL(@txt, N'')), 2)   -- gửi lại có nội dung mới thì báo lại
            -- bản 4 (14/12 chủ dự án «Khi gửi nhanh là sẵn gửi luôn telegram cho mọi người liên quan đến dự án (Chủ trì, quản lý, chấm công, báo cáo)»):
            -- gửi NGAY cho chủ trì / quản lý chấm công / uỷ quyền / người chính + người phụ trách báo cáo (trừ đối tác, trừ người gửi);
            -- chuông NHAC → hàng đợi Telegram tự nhắn. 21h không gửi lại cho người đã nhận (xem _Nhac).
            FROM (SELECT q.UserId, q.UserName FROM dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @Ngay) q WHERE q.ChiDoiTac = 0 AND q.UserId IS NOT NULL
                  UNION
                  SELECT t.Id, t.UserName FROM dbo.TAIKHOAN t WHERE t.Id = dbo.fn_DUAN_BaoCao_NguoiPhuTrach(@DuAnId) AND t.IsActived = 1 AND ISNULL(t.IsDeleted, 0) = 0) q
            WHERE q.UserName <> @iUserName AND @hoan IN (0, 1);   -- @hoan (bản 2) không còn dùng để hoãn
            DECLARE @r TABLE (SoChuong int);
            INSERT @r EXEC dbo.sp_HT_Nhac_Gui N'baocao-cuoingay', N'NHAC';
            SELECT @so = SoChuong FROM @r;
        END
        SELECT CAST(@BcId AS varchar(36)) Id, @so SoChuong;
        RETURN;
    END;

    IF @DuAnId IS NULL THROW 50451, N'Chọn dự án cần báo cáo.', 1;

    IF @iLenh = 'bcn-cn-doc'
    BEGIN
        IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
            THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;
        -- 0: số người tự đếm theo buổi
        SELECT S, C, T, SoDiemDanh, SoChamCong, Nguon FROM dbo.fn_DUAN_BaoCaoCuoiNgay_Buoi(@DuAnId, @Ngay);
        -- 1: báo cáo ngày đã gửi gần nhất TRƯỚC ngày này (mọi người) — chép khối / công đoạn + so sánh
        SELECT TOP 1 CAST(b.Id AS varchar(36)) Id, b.TuNgay, b.KhoiLuong, b.TomTatNgay, b.KhoKhan, b.NguoiTao
        FROM dbo.DUAN_BAOCAO_TIENDO b
        WHERE b.DuAnId = @DuAnId AND b.IsDeleted = 0 AND b.TrangThai = 1 AND b.Loai = 'NGAY' AND b.TuNgay < @Ngay
        ORDER BY b.TuNgay DESC, b.NgaySua DESC;
        -- 2: tóm tắt đã ghi của chính bản hôm nay (của tôi)
        SELECT TOP 1 CAST(b.Id AS varchar(36)) Id, b.TomTatNgay, b.TrangThai
        FROM dbo.DUAN_BAOCAO_TIENDO b
        WHERE b.DuAnId = @DuAnId AND b.IsDeleted = 0 AND b.Loai = 'NGAY' AND b.TuNgay = @Ngay AND b.NguoiTao = @iUserName
        ORDER BY b.NgayTao DESC;
        RETURN;
    END

    IF @iLenh = 'bcn-cn-tom'
    BEGIN
        IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0 AND dbo.fn_HT_LaCeo(@iUserName) = 0 AND dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 0
           AND dbo.fn_QCV_LaQuanTri(@iUserName) = 0
           AND NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @Ngay) q WHERE q.UserName = @iUserName)
            THROW 50463, N'Bạn không có thẩm quyền xem báo cáo dự án này.', 1;
        SELECT TOP 2 CAST(b.Id AS varchar(36)) Id, b.TuNgay, b.KhoiLuong, b.TomTatNgay, b.KhoKhan, b.NoiDung, b.NgaySua, b.NgayTao,
               d.MaDuAn, d.TenDuAn, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiBaoCao
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = b.DuAnId
        LEFT JOIN dbo.TAIKHOAN t ON t.UserName = b.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE b.DuAnId = @DuAnId AND b.IsDeleted = 0 AND b.TrangThai = 1 AND b.Loai = 'NGAY' AND b.TuNgay <= @Ngay
        ORDER BY b.TuNgay DESC, b.NgaySua DESC;
        RETURN;
    END;
    THROW 50460, N'Lệnh tóm tắt cuối ngày không hợp lệ.', 1;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoCuoiNgay_Nhac
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON;
    /* Phạm vi (chủ dự án 13/12): dự án có chấm công hoặc có phát sinh sản lượng trong ngày
       (điểm danh QR CL_CHAMNHANH_NGAY hoặc dòng chấm công CHAMCONGNHANSUCHINHLY — sản lượng nằm trong dòng chấm công).
       1) Từ Gio (mặc định 18h): nhắc người phụ trách báo cáo khi chưa gửi báo cáo ngày.
       2) Từ GioGui (mặc định 21h): gửi tóm tắt cuối ngày tới người quản lý chấm công dự án (chuông NHAC → Telegram):
          có báo cáo đã gửi → văn bản tóm tắt của báo cáo; chưa có → bản tự tổng hợp (người theo buổi + sản lượng hôm nay). */
    DECLARE @cfg nvarchar(max) = (SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_BC_CUOINGAY');
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS bit), 1) = 0 RETURN;
    DECLARE @bg datetime = ISNULL(@iBayGio, GETDATE()),
            @gio int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Gio') AS int), 18),
            @gioGui int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.GioGui') AS int), 21),
            @bat21 bit = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.GuiQuanLy') AS bit), 1);
    DECLARE @ngay date = CAST(@bg AS date), @h int = DATEPART(HOUR, @bg);
    IF @h < @gio AND (@bat21 = 0 OR @h < @gioGui) RETURN;

    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0 AND b.TrangThai = 1 AND b.Loai = 'NGAY' AND b.TuNgay = @ngay) THEN 1 ELSE 0 END DaGui
    INTO #duan
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
      AND (EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.Ngay = @ngay)
           OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ngay AND c.NgayChamCong < DATEADD(DAY, 1, @ngay)));
    IF NOT EXISTS (SELECT 1 FROM #duan) RETURN;

    CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(max), Url nvarchar(1000), MucDo varchar(20), Khoa nvarchar(300));

    -- 1) nhắc người phụ trách (18h–23h)
    IF @h >= @gio AND @h < 23 AND EXISTS (SELECT 1 FROM #duan WHERE DaGui = 0)
    BEGIN
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT dbo.fn_DUAN_BaoCao_NguoiPhuTrach(x.DuAnId),
               N'Chưa gửi báo cáo cuối ngày ' + CONVERT(varchar(5), @ngay, 103) + N' · ' + ISNULL(x.MaDuAn, N''),
               N'Hôm nay dự án có chấm công / sản lượng. Mở «Báo cáo nhanh» kỳ Ngày — số người theo buổi tự điền, khối lượng chép từ hôm trước, sửa số rồi Gửi / Sao chép.'
                 + CASE WHEN @bat21 = 1 THEN N' Lúc ' + CAST(@gioGui AS nvarchar(2)) + N'h tóm tắt sẽ gửi tới người quản lý chấm công.' ELSE N'' END,
               '/XuLyCongViec/BaoCaoNhanh?duan=' + LOWER(CAST(x.DuAnId AS varchar(36))) + '&loai=NGAY&ngay=' + CONVERT(varchar(10), @ngay, 23),
               'warn', N'BCCN-NHAC|' + CAST(x.DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @ngay, 112)
        FROM #duan x WHERE x.DaGui = 0 AND dbo.fn_DUAN_BaoCao_NguoiPhuTrach(x.DuAnId) IS NOT NULL;
        EXEC dbo.sp_HT_Nhac_Gui N'baocao-cuoingay-nhac', N'NHAC';
        DELETE #NhacGui;
    END

    -- 2) 21h: tóm tắt tới người quản lý chấm công (một lần / người / dự án / ngày — Khoa chống trùng)
    IF @bat21 = 1 AND @h >= @gioGui
    BEGIN
        SELECT x.DuAnId, x.MaDuAn, x.DaGui,
               COALESCE(
                 (SELECT TOP 1 NULLIF(JSON_VALUE(b.TomTatNgay, '$.Text'), N'') FROM dbo.DUAN_BAOCAO_TIENDO b
                  WHERE b.DuAnId = x.DuAnId AND b.IsDeleted = 0 AND b.TrangThai = 1 AND b.Loai = 'NGAY' AND b.TuNgay = @ngay
                  ORDER BY CASE WHEN b.TomTatNgay IS NULL THEN 1 ELSE 0 END, b.NgaySua DESC),
                 N'Báo cáo ' + ISNULL(x.TenDuAn, x.MaDuAn) + N' ngày ' + CONVERT(varchar(10), @ngay, 103)
                 + N' (tự tổng hợp — ' + CASE WHEN x.DaGui = 1 THEN N'báo cáo đã gửi không có tóm tắt' ELSE N'chưa có báo cáo của người phụ trách' END + N')'
                 + NCHAR(10) + N'Sáng: ' + CAST(ISNULL(f.S, 0) AS nvarchar(10)) + NCHAR(10) + N'Chiều: ' + CAST(ISNULL(f.C, 0) AS nvarchar(10))
                 + NCHAR(10) + N'Tối: ' + CAST(ISNULL(f.T, 0) AS nvarchar(10))
                 + ISNULL(NCHAR(10) + N'Sản lượng hôm nay:' + (
                     SELECT NCHAR(10) + N'- ' + ISNULL(dm.TenGoi, N'Việc khác') + N': '
                            + FORMAT(SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), '#,##0.##', 'vi-VN')
                     FROM dbo.CHAMCONGNHANSUCHINHLY c
                     JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId
                     WHERE c.DuAnId = x.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ngay AND c.NgayChamCong < DATEADD(DAY, 1, @ngay)
                     GROUP BY dm.TenGoi HAVING SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0
                     ORDER BY dm.TenGoi FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), N'')) Nd
        INTO #tom
        FROM #duan x
        OUTER APPLY dbo.fn_DUAN_BaoCaoCuoiNgay_Buoi(x.DuAnId, @ngay) f;

        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT DISTINCT q.UserId,
               N'Tóm tắt cuối ngày ' + CONVERT(varchar(5), @ngay, 103) + N' · ' + ISNULL(t.MaDuAn, N''),
               t.Nd,
               CASE WHEN t.DaGui = 1 THEN '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(t.DuAnId AS varchar(36))) + '&tab=baocao'
                    ELSE '/XuLyCongViec/BaoCaoNhanh?duan=' + LOWER(CAST(t.DuAnId AS varchar(36))) + '&loai=NGAY&ngay=' + CONVERT(varchar(10), @ngay, 23) END,
               'info', N'BCCN-21|' + CAST(t.DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @ngay, 112)
        FROM #tom t
        CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(t.DuAnId, @ngay) q
        WHERE (q.LaQuanLy = 1 OR q.LaUyQuyen = 1) AND q.ChiDoiTac = 0 AND q.UserId IS NOT NULL
          -- bản 4: đã nhận báo cáo lúc người lập bấm Gửi (Khoa BCCN|dự án|ngày|…) thì 21h không gửi lại
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = q.UserId AND n.LoaiNhac = 'NHAC' AND n.NgayNhac >= @ngay
                            AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') LIKE N'BCCN|' + CAST(t.DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @ngay, 112) + N'|%');
        IF EXISTS (SELECT 1 FROM #NhacGui) EXEC dbo.sp_HT_Nhac_Gui N'baocao-cuoingay-21h', N'NHAC';
    END
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoNhanh
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 13/12/2026: «Tóm tắt cuối ngày» — DOCUMENTS/DuAn/baocao_cuoingay_13-12.sql
    IF @iLenh LIKE 'bcn-cn-%' BEGIN EXEC dbo.sp_DUAN_BaoCaoCuoiNgay @iUserName, @iLenh, @iDuLieu; RETURN; END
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

/* =====================================================================================================
   THÔNG BÁO CHO NGƯỜI CÓ THẨM QUYỀN DỰ ÁN (12/12/2026) — DOCUMENTS/ClaudeMemory/thongbao-thamquyen-duan-1212.md
   Chủ dự án: «Những ai có thẩm quyền với các dự án (Chủ trì, quản lý, Đối tác, chấm công): có người điểm danh,
   chấm công, xin đăng ký tham gia dự án, có báo sản lượng, duyệt sản lượng… là gửi thông báo đến người đó».
   Chủ dự án chọn (12/12): «Đồng ý đề xuất» + «Gộp vào tóm tắt» (lượt NV công ty quét mã tại dự án).

   KHÔNG làm luồng song song — bổ sung vào kênh chung DUAN_THONGBAO_NHACVIEC:
   1) fn_DUAN_NguoiThamQuyen(@DuAnId, @Ngay): chủ trì · người quản lý chấm công đúng dự án (cả uỷ quyền còn hạn)
      · người phụ trách chính ★ (CL_DUAN_CC_CHINH) · đối tác có tài khoản (DUAN_DOITAC còn hạn). Một nguồn duy nhất.
   2) DUAN_TB_TQ_TUYCHON: mỗi người tự chọn cách nhận (DAYDU / TOMTAT / XULY / TAT), chung hoặc riêng từng dự án.
      Mặc định thông minh: người nội bộ DAYDU, đối tác TOMTAT (khoá cấu hình chung DUAN_TB_THAMQUYEN.MacDinhDoiTac).
   3) sp_CL_CHAMNHANH_ThongBao (việc CẦN XỬ LÝ: đăng ký mới, tự khai / phát sinh chờ duyệt, lượt chấm gắn cờ, đổi thiết bị,
      hậu kiểm): người nhận cũ giữ nguyên + chủ trì + phụ trách chính + mọi người quản lý chấm công đúng dự án;
      bỏ chính người làm; bỏ người chọn TOMTAT / TAT.
   4) sp_CL_CHAMNHANH_BaoQuanLy: NV công ty quét mã tại dự án, lượt KHÔNG gắn cờ → chỉ trưởng phòng nhận từng lượt
      như cũ; chủ trì / quản lý chấm công dự án xem trong tin tóm tắt (lượt gắn cờ vẫn báo riêng).
   5) sp_DUAN_TB_ThamQuyen_TomTat (job NhacVanHanh 30′): mỗi người × dự án × ngày MỘT tin «info» cập nhật số
      (vào / ra ca, chấm hộ, điểm danh nhanh, tự khai, đăng ký, duyệt / trả lại, nhập sản lượng), không tính việc
      của chính người nhận; không bật lên (mức info), chỉ hiện lại chưa đọc khi số đổi. Khoá chống trùng TQDA|<dự án>|<ngày>.
   6) sp_DUAN_TB_ThamQuyen: lệnh tc-doc / tc-luu cho hộp «Thông báo dự án của tôi» (chính người đăng nhập).

   Chạy được nhiều lần (CREATE OR ALTER / IF NOT EXISTS). Không ALTER bảng EF. Không tạo quyền mới.
   DEV: ĐÃ CHẠY 12/12/2026 — md5 fn_DUAN_NguoiThamQuyen 47BCC90B…, fn_DUAN_TB_CheDo DB3B1E35…, sp_CL_CHAMNHANH_ThongBao 40444BE9…,
   sp_CL_CHAMNHANH_BaoQuanLy 4DE22A69…, sp_DUAN_TB_ThamQuyen_TomTat E5E323D5…, sp_DUAN_TB_ThamQuyen DB41548F….   PROD: ĐÃ CHẠY 12/12 (chủ dự án «Chạy PROD»), md5 6/6 khớp DEV.
   Phục hồi: _saoluu_thongbao_thamquyen_truoc_12-12.sql (2 SP cũ, md5 DEV = PROD: ThongBao 5A25FAA4…, BaoQuanLy 8686B20C…)
   ===================================================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.DUAN_TB_TQ_TUYCHON', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_TB_TQ_TUYCHON (
        UserId   UNIQUEIDENTIFIER NOT NULL,
        DuAnId   UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_DUAN_TB_TQ_TUYCHON_DuAn DEFAULT ('00000000-0000-0000-0000-000000000000'),   -- GUID rỗng = mọi dự án
        CheDo    VARCHAR(10) NOT NULL CONSTRAINT CK_DUAN_TB_TQ_TUYCHON_CheDo CHECK (CheDo IN ('DAYDU', 'TOMTAT', 'XULY', 'TAT')),
        NguoiSua NVARCHAR(100) NULL,
        NgaySua  DATETIME NOT NULL CONSTRAINT DF_DUAN_TB_TQ_TUYCHON_Ngay DEFAULT (GETDATE()),
        CONSTRAINT PK_DUAN_TB_TQ_TUYCHON PRIMARY KEY (UserId, DuAnId)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_TB_THAMQUYEN')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('DUAN_TB_THAMQUYEN', N'{"Bat":true,"TomTat":true,"TuGio":6,"DenGio":22,"MacDinhDoiTac":"TOMTAT","NvCongTyGopTomTat":true}',
            N'Thông báo cho người có thẩm quyền dự án (chủ trì, quản lý chấm công, phụ trách chính, đối tác có tài khoản): tóm tắt theo dự án × ngày + việc cần xử lý', N'claude:tb-thamquyen', GETDATE());
GO

/* Chỉ mục theo thời gian cho job tóm tắt (đọc sự kiện hôm nay, không quét cả bảng) — bảng do script tạo, không phải bảng EF */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_LOG_ThoiGian' AND object_id = OBJECT_ID('dbo.CL_CHAMNHANH_LOG'))
    CREATE INDEX IX_CL_CHAMNHANH_LOG_ThoiGian ON dbo.CL_CHAMNHANH_LOG (ThoiGian) INCLUDE (DuAnId, KetQua, Loai, CachCham, NhanSuId, DangKyId, NguoiCham, ChamCongCtyId, LyDo);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMCONG_O_LS_ThoiGian' AND object_id = OBJECT_ID('dbo.CL_CHAMCONG_O_LS'))
    CREATE INDEX IX_CL_CHAMCONG_O_LS_ThoiGian ON dbo.CL_CHAMCONG_O_LS (ThoiGian) INCLUDE (ChamCongId, Nguoi, Nguon);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_NGAY_NgayDuyet' AND object_id = OBJECT_ID('dbo.CL_CHAMNHANH_NGAY'))
    CREATE INDEX IX_CL_CHAMNHANH_NGAY_NgayDuyet ON dbo.CL_CHAMNHANH_NGAY (NgayDuyet) INCLUDE (DuAnId, TrangThai, NguoiDuyet);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CL_CHAMNHANH_DANGKY_NgayDuyet' AND object_id = OBJECT_ID('dbo.CL_CHAMNHANH_DANGKY'))
    CREATE INDEX IX_CL_CHAMNHANH_DANGKY_NgayDuyet ON dbo.CL_CHAMNHANH_DANGKY (NgayDuyet) INCLUDE (DuAnId, TrangThai, NguoiDuyet);
GO

/* Người có thẩm quyền với một dự án tại một ngày — MỘT nguồn cho mọi thông báo dự án */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_NguoiThamQuyen (@DuAnId UNIQUEIDENTIFIER, @Ngay DATE)
RETURNS TABLE
AS RETURN
(
    SELECT x.UserId, a.UserName,
           LaChuTri = CAST(MAX(x.ChuTri) AS BIT), LaQuanLy = CAST(MAX(x.QuanLy) AS BIT), LaUyQuyen = CAST(MAX(x.UyQuyen) AS BIT),
           LaChinh = CAST(MAX(x.Chinh) AS BIT), LaDoiTac = CAST(MAX(x.DoiTac) AS BIT), CoDuyet = CAST(MAX(x.Duyet) AS BIT),
           -- chỉ là đối tác (không có vai trò nội bộ nào) → mặc định chỉ nhận tóm tắt
           ChiDoiTac = CAST(CASE WHEN MAX(x.ChuTri) + MAX(x.QuanLy) + MAX(x.Chinh) = 0 THEN 1 ELSE 0 END AS BIT)
    FROM (
        SELECT d.NguoiChuTriId AS UserId, 1 ChuTri, 0 QuanLy, 0 UyQuyen, 0 Chinh, 0 DoiTac, 1 Duyet
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.NguoiChuTriId IS NOT NULL
        UNION ALL
        SELECT ta.Id, 0, 1, CASE WHEN q.UyQuyenTuId IS NOT NULL THEN 1 ELSE 0 END, 0, 0, CASE WHEN q.Quyen & 4 = 4 THEN 1 ELSE 0 END
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN ta ON ta.NhanSuId = q.NhanSuId
        WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1
          AND ISNULL(CAST(q.HieuLucTu AS DATE), '19000101') <= @Ngay AND ISNULL(CAST(q.HetHan AS DATE), '99991231') >= @Ngay
        UNION ALL
        SELECT c.TaiKhoanId, 0, 0, 0, 1, 0, 1 FROM dbo.CL_DUAN_CC_CHINH c WHERE c.DuAnId = @DuAnId
        UNION ALL
        SELECT ta.Id, 0, 0, 0, 0, 1, 0
        FROM dbo.DUAN_DOITAC o JOIN dbo.TAIKHOAN ta ON ta.NhanSuId = o.NhanSuId
        WHERE o.DuAnId = @DuAnId AND o.TrangThai = 1
          AND ISNULL(CAST(o.HieuLucTu AS DATE), '19000101') <= @Ngay AND ISNULL(CAST(o.HetHan AS DATE), '99991231') >= @Ngay
    ) x
    JOIN dbo.TAIKHOAN a ON a.Id = x.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
    GROUP BY x.UserId, a.UserName
);
GO

/* Cách nhận hiệu lực của một người với một dự án: riêng dự án → chung → mặc định */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_TB_CheDo (@UserId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @MacDinh VARCHAR(10))
RETURNS VARCHAR(10)
AS
BEGIN
    RETURN COALESCE((SELECT CheDo FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @UserId AND DuAnId = @DuAnId),
                    (SELECT CheDo FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @UserId AND DuAnId = '00000000-0000-0000-0000-000000000000'),
                    @MacDinh);
END
GO

/* 12/12/2026 thongbao_thamquyen_duan: + chủ trì / phụ trách chính / mọi quản lý chấm công đúng dự án, bỏ chính người làm, tôn trọng cách nhận
   09/12/2026 gộp lại (hồi quy 08/12): sp_CL_CHAMNHANH_ThongBao ← quyen_hieuluc_sp_nghiepvu_07-12 */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_ThongBao
    @DuAnId UNIQUEIDENTIFIER, @SuKien NVARCHAR(300), @Nguoi NVARCHAR(100) = NULL, @ToTruongNsId UNIQUEIDENTIFIER = NULL, @MoiDangKy BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Ma NVARCHAR(200), @Url NVARCHAR(400);
        SELECT @Ma = MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SET @Url = N'/ChamCongChinhLy?chamnhanh=1&tab=duyet&duAnId=' + LOWER(CAST(@DuAnId AS VARCHAR(36)));
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY, MacDinh VARCHAR(10) NOT NULL DEFAULT ('XULY'));
        -- người nhận = tài khoản được PHÂN QUYỀN Duyệt «Chấm công chỉnh lý» (+ tổ trưởng người đăng ký chọn, nếu có tài khoản và có quyền xem)
        INSERT @Den (UserId) SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a   -- 07/12: theo quyền hiệu lực (vai trò ∪ nhóm ∪ cấp thêm − hạn chế)
        CROSS APPLY (SELECT dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongchinhlycontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'chamcongnhansuchinhlycontroller') AS q) p
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
          AND (p.q & 16 = 16 OR (a.NhanSuId IS NOT NULL AND a.NhanSuId = @ToTruongNsId AND p.q & 1 = 1));
        -- + người được CEO phân công duyệt dự án này (hoặc tất cả dự án) có tài khoản
        INSERT @Den (UserId) SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.NhanSuId = a.NhanSuId AND q.TrangThai = 1 AND q.Quyen & 4 = 4 AND (q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND NOT EXISTS (SELECT 1 FROM @Den d WHERE d.UserId = a.Id);
        -- 12/12/2026: + người có thẩm quyền ĐÚNG DỰ ÁN (chủ trì, phụ trách chính, mọi người quản lý chấm công còn hạn kể cả uỷ quyền) — không gồm đối tác (không duyệt được)
        UPDATE d SET MacDinh = 'DAYDU' FROM @Den d JOIN dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @HomNay) t ON t.UserId = d.UserId WHERE t.ChiDoiTac = 0;
        INSERT @Den (UserId, MacDinh) SELECT t.UserId, 'DAYDU' FROM dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @HomNay) t
        WHERE t.ChiDoiTac = 0 AND NOT EXISTS (SELECT 1 FROM @Den d WHERE d.UserId = t.UserId);
        IF NOT EXISTS (SELECT 1 FROM @Den) INSERT @Den (UserId) SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
        -- 12/12/2026: không gửi cho chính người gây ra sự kiện; bỏ người tự chọn «chỉ tóm tắt» / «tắt» (Thông báo dự án của tôi)
        DELETE d FROM @Den d JOIN dbo.TAIKHOAN a ON a.Id = d.UserId WHERE @Nguoi IS NOT NULL AND a.UserName = @Nguoi;
        DELETE FROM @Den WHERE dbo.fn_DUAN_TB_CheDo(UserId, @DuAnId, MacDinh) IN ('TOMTAT', 'TAT');
        DECLARE @SoCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2));
        DECLARE @SoMoi INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND TrangThai = 0);
        DECLARE @TieuDe NVARCHAR(300) = N'Chấm công thời vụ ' + ISNULL(@Ma, N'') + N': ' + CAST(@SoCho AS NVARCHAR(10)) + N' ngày chờ kiểm tra'
                                       + CASE WHEN @SoMoi > 0 THEN N', ' + CAST(@SoMoi AS NVARCHAR(10)) + N' nhân sự mới cần xác nhận' ELSE N'' END;
        IF @SuKien IS NULL   -- sau khi duyệt: hết việc thì ẩn thông báo, còn thì cập nhật số
        BEGIN
            UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaAn = CASE WHEN @SoCho + @SoMoi = 0 THEN 1 ELSE DaAn END, TieuDe = CASE WHEN @SoCho + @SoMoi = 0 THEN TieuDe ELSE @TieuDe END
            WHERE LoaiNhac = 'NHAC' AND Url = @Url AND ISNULL(DaAn, 0) = 0;
            RETURN;
        END
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Mới nhất: ' + @SuKien + N' (' + CONVERT(VARCHAR(5), GETDATE(), 108) + N'). Bấm Mở để kiểm tra / duyệt.', Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        -- đã có thông báo chưa đọc hôm nay cho dự án này → cập nhật (giữ 1 dòng)
        UPDATE n SET TieuDe = @TieuDe, NoiDung = @Nd, NgayNhac = GETDATE(), MucDo = CASE WHEN @SoMoi > 0 THEN 'bad' ELSE 'info' END
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Den d ON d.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND ISNULL(n.DaDoc, 0) = 0 AND ISNULL(n.DaAn, 0) = 0 AND n.NgayTao >= CAST(@HomNay AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, CASE WHEN @SoMoi > 0 THEN 'bad' ELSE 'info' END, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamnhanh'), GETDATE()
        FROM @Den d WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                                       AND ISNULL(n.DaDoc, 0) = 0 AND ISNULL(n.DaAn, 0) = 0 AND n.NgayTao >= CAST(@HomNay AS DATETIME));
    END TRY
    BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lần chấm công
END
GO

/* 04/12: BÁO NGƯỜI QUẢN LÝ TRỰC TIẾP (trưởng phòng — TAIKHOAN.NguoiQuanLyId; chưa khai báo thì ceo) khi nhân viên công ty chấm công
   (Chấm công bằng điện thoại: TH1 công ty / TH2 hiện trường dự án; hoặc quét mã chung dự án). Nhắc việc hiện 1 lần (MOTLAN), mỗi lượt chấm 1 tin.
   12/12/2026 thongbao_thamquyen_duan: lượt tại dự án KHÔNG gắn cờ (MucDo info) → chủ trì / quản lý chấm công dự án xem trong tin tóm tắt
   (sp_DUAN_TB_ThamQuyen_TomTat), không nhận từng lượt; trưởng phòng vẫn nhận từng lượt. Tắt: DUAN_TB_THAMQUYEN.NvCongTyGopTomTat = false. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkNv UNIQUEIDENTIFIER, @TieuDe NVARCHAR(300), @NoiDung NVARCHAR(600), @Url NVARCHAR(400), @Nguoi NVARCHAR(100) = NULL, @MucDo VARCHAR(10) = 'info', @DuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        -- 10/12 Đợt 4: chấm tại công ty → mở Trang chủ › tab Chấm công «Hôm nay» (theo dõi + sai lệch + ảnh), không mở danh sách Quản lý chấm công
        IF @DuAnId IS NULL AND @Url = N'/QuanLyChamCong/Index' SET @Url = N'/Home/Index?tab=chamcong';
        DECLARE @Den TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        DECLARE @Ql UNIQUEIDENTIFIER = (SELECT TOP 1 q.Id FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId AND ISNULL(q.IsDeleted, 0) = 0 AND ISNULL(q.IsActived, 1) = 1 WHERE a.Id = @TkNv);
        IF @Ql IS NOT NULL AND @Ql <> @TkNv INSERT @Den VALUES (@Ql);
        -- 12/12/2026: lượt hợp lệ tại dự án → người quản lý dự án xem trong tin tóm tắt (không ngập tin)
        DECLARE @GopTT BIT = CASE WHEN @DuAnId IS NOT NULL AND ISNULL(@MucDo, 'info') = 'info'
                                   AND ISNULL(TRY_CAST(JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_TB_THAMQUYEN'), '$.NvCongTyGopTomTat') AS BIT), 1) = 1
                                   AND ISNULL(TRY_CAST(JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_TB_THAMQUYEN'), '$.Bat') AS BIT), 1) = 1
                                  THEN 1 ELSE 0 END;
        -- tại hiện trường dự án: + NGƯỜI QUẢN LÝ DỰ ÁN (chủ trì dự án, người được CEO phân công quản lý chấm công dự án có tài khoản)
        IF @DuAnId IS NOT NULL AND @GopTT = 0
        BEGIN
            INSERT @Den SELECT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.NguoiChuTriId IS NOT NULL AND d.NguoiChuTriId <> @TkNv AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = d.NguoiChuTriId);
            INSERT @Den SELECT DISTINCT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
            WHERE q.TrangThai = 1 AND q.DuAnId = @DuAnId AND a.Id <> @TkNv AND NOT EXISTS (SELECT 1 FROM @Den x WHERE x.UserId = a.Id);
        END
        IF NOT EXISTS (SELECT 1 FROM @Den) AND @GopTT = 0 INSERT @Den SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0 AND Id <> @TkNv;
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = @NoiDung, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', UserId, 'NHAC', LEFT(@TieuDe, 300), @Nd, @Url, @MucDo, 0, 0, GETDATE(), ISNULL(@Nguoi, N'chamcong'), GETDATE() FROM @Den;
    END TRY
    BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lần chấm công
END
GO

/* TIN TÓM TẮT theo dự án × ngày cho người có thẩm quyền — job NhacVanHanh (30′). Không bật lên (info), cập nhật số tại chỗ.
   @iBayGio / @iDuAnId: thử. Trả SoMoi (dòng thêm) + SoSua (dòng cập nhật). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_TB_ThamQuyen_TomTat
    @iBayGio DATETIME = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_TB_THAMQUYEN');
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS BIT), 1) = 0 OR ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.TomTat') AS BIT), 1) = 0 BEGIN SELECT 0 SoMoi, 0 SoSua; RETURN; END
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE), @gio INT = DATEPART(HOUR, @bg);
    DECLARE @tuGio INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.TuGio') AS INT), 6), @denGio INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.DenGio') AS INT), 22);
    DECLARE @mdDt VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@cfg, '$.MacDinhDoiTac'), ''), 'TOMTAT');
    IF @mdDt NOT IN ('DAYDU', 'TOMTAT', 'XULY', 'TAT') SET @mdDt = 'TOMTAT';
    IF @iBayGio IS NULL AND (@gio < @tuGio OR @gio >= @denGio) BEGIN SELECT 0 SoMoi, 0 SoSua; RETURN; END
    DECLARE @tu DATETIME = CAST(@ngay AS DATETIME), @den DATETIME = DATEADD(DAY, 1, CAST(@ngay AS DATETIME));
    DECLARE @nt NVARCHAR(100) = N'he-thong:tb-duan';

    /* Sự kiện hôm nay: Loai · khoá đếm (người / dòng) · người làm (UserName hoặc ns:… / rỗng = người lao động tự làm) */
    CREATE TABLE #ev (DuAnId UNIQUEIDENTIFIER NOT NULL, Loai VARCHAR(10) NOT NULL, K NVARCHAR(80) NULL, Actor NVARCHAR(100) NULL, Sl INT NOT NULL DEFAULT (1), TG DATETIME NULL);
    INSERT #ev (DuAnId, Loai, K, Actor, TG)
    SELECT l.DuAnId,
           CASE WHEN l.Loai IN ('VAO', 'RA') AND l.CachCham = 'HO' THEN 'HO'
                WHEN l.Loai = 'VAO' THEN CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 'CTY' ELSE 'VAO' END
                WHEN l.Loai = 'RA' THEN CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 'CTY' ELSE 'RA' END
                WHEN l.LyDo LIKE N'Tự khai %' THEN 'TUKHAI'
                WHEN l.LyDo LIKE N'Đăng ký nhân sự mới%' OR l.LyDo LIKE N'Sửa và gửi lại đăng ký%' THEN 'DANGKY' END,
           ISNULL(CAST(l.NhanSuId AS NVARCHAR(36)), CAST(l.DangKyId AS NVARCHAR(36))),
           l.NguoiCham, l.ThoiGian
    FROM dbo.CL_CHAMNHANH_LOG l
    WHERE l.ThoiGian >= @tu AND l.ThoiGian < @den AND l.KetQua = 'OK' AND l.DuAnId IS NOT NULL
      AND (@iDuAnId IS NULL OR l.DuAnId = @iDuAnId)
      AND (l.Loai IN ('VAO', 'RA') OR l.LyDo LIKE N'Tự khai %' OR l.LyDo LIKE N'Đăng ký nhân sự mới%' OR l.LyDo LIKE N'Sửa và gửi lại đăng ký%');
    -- điểm danh nhanh của người quản lý (có mặt)
    INSERT #ev (DuAnId, Loai, K, Actor, TG)
    SELECT d.DuAnId, 'DIEMDANH', CAST(d.NhanSuId AS NVARCHAR(36)), d.NguoiCham, d.NgayCham
    FROM dbo.CL_CHAMNHANH_DIEMDANH d
    WHERE d.Ngay = @ngay AND d.TrangThai = 'CM' AND (@iDuAnId IS NULL OR d.DuAnId = @iDuAnId);
    -- duyệt / trả lại ngày tự chấm – tự khai hôm nay
    INSERT #ev (DuAnId, Loai, K, Actor, TG)
    SELECT n.DuAnId, CASE WHEN n.TrangThai = 1 THEN 'DUYET' ELSE 'TRALAI' END, CAST(n.Id AS NVARCHAR(36)), n.NguoiDuyet, n.NgayDuyet
    FROM dbo.CL_CHAMNHANH_NGAY n
    WHERE n.NgayDuyet >= @tu AND n.NgayDuyet < @den AND n.TrangThai IN (1, 9) AND (@iDuAnId IS NULL OR n.DuAnId = @iDuAnId);
    -- duyệt / không cho tham gia đăng ký mới hôm nay
    INSERT #ev (DuAnId, Loai, K, Actor, TG)
    SELECT g.DuAnId, CASE WHEN g.TrangThai IN (1, 2) THEN 'DKDUYET' ELSE 'DKTRA' END, CAST(g.Id AS NVARCHAR(36)), g.NguoiDuyet, g.NgayDuyet
    FROM dbo.CL_CHAMNHANH_DANGKY g
    WHERE g.NgayDuyet >= @tu AND g.NgayDuyet < @den AND g.TrangThai IN (1, 2, 3, 9) AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId);
    -- người quản lý nhập / sửa sản lượng – giờ công trên bảng công (Nhập nhanh sản lượng, lưới, sửa sau chi)
    INSERT #ev (DuAnId, Loai, K, Actor, TG)
    SELECT c.DuAnId, 'SANLUONG', CAST(s.ChamCongId AS NVARCHAR(36)), MAX(s.Nguoi), MAX(s.ThoiGian)
    FROM dbo.CL_CHAMCONG_O_LS s JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = s.ChamCongId
    WHERE s.ThoiGian >= @tu AND s.ThoiGian < @den AND ISNULL(s.Nguon, '') NOT LIKE 'TUKHAI%' AND c.DuAnId IS NOT NULL
      AND (@iDuAnId IS NULL OR c.DuAnId = @iDuAnId)
    GROUP BY c.DuAnId, s.ChamCongId, s.Nguoi;
    DELETE FROM #ev WHERE Loai IS NULL;
    IF NOT EXISTS (SELECT 1 FROM #ev) BEGIN SELECT 0 SoMoi, 0 SoSua; RETURN; END

    /* Người nhận: người có thẩm quyền từng dự án có sự kiện, theo cách nhận (DAYDU / TOMTAT nhận tóm tắt) */
    SELECT DISTINCT e.DuAnId INTO #da FROM #ev e;
    SELECT d.DuAnId, t.UserId, t.UserName, t.ChiDoiTac,
           CheDo = dbo.fn_DUAN_TB_CheDo(t.UserId, d.DuAnId, CASE WHEN t.ChiDoiTac = 1 THEN @mdDt ELSE 'DAYDU' END)
    INTO #den FROM #da d CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(d.DuAnId, @ngay) t;
    DELETE FROM #den WHERE CheDo NOT IN ('DAYDU', 'TOMTAT');
    IF NOT EXISTS (SELECT 1 FROM #den) BEGIN SELECT 0 SoMoi, 0 SoSua; RETURN; END

    /* Số đếm theo người nhận — bỏ việc do chính người nhận làm */
    SELECT r.DuAnId, r.UserId, r.ChiDoiTac,
           VAO      = COUNT(DISTINCT CASE WHEN e.Loai = 'VAO' THEN e.K END),
           RA       = COUNT(DISTINCT CASE WHEN e.Loai = 'RA' THEN e.K END),
           HO       = COUNT(DISTINCT CASE WHEN e.Loai = 'HO' THEN e.K END),
           CTY      = COUNT(DISTINCT CASE WHEN e.Loai = 'CTY' THEN e.K END),
           DIEMDANH = COUNT(DISTINCT CASE WHEN e.Loai = 'DIEMDANH' THEN e.K END),
           TUKHAI   = COUNT(DISTINCT CASE WHEN e.Loai = 'TUKHAI' THEN e.K END),
           DANGKY   = COUNT(DISTINCT CASE WHEN e.Loai = 'DANGKY' THEN e.K END),
           DUYET    = COUNT(DISTINCT CASE WHEN e.Loai = 'DUYET' THEN e.K END),
           TRALAI   = COUNT(DISTINCT CASE WHEN e.Loai = 'TRALAI' THEN e.K END),
           DKDUYET  = COUNT(DISTINCT CASE WHEN e.Loai = 'DKDUYET' THEN e.K END),
           DKTRA    = COUNT(DISTINCT CASE WHEN e.Loai = 'DKTRA' THEN e.K END),
           SANLUONG = COUNT(DISTINCT CASE WHEN e.Loai = 'SANLUONG' THEN e.K END),
           CoMat    = COUNT(DISTINCT CASE WHEN e.Loai IN ('VAO', 'HO', 'CTY', 'DIEMDANH') THEN e.K END),
           Cuoi     = MAX(e.TG)
    INTO #so
    FROM #den r JOIN #ev e ON e.DuAnId = r.DuAnId AND ISNULL(e.Actor, N'') <> r.UserName
    GROUP BY r.DuAnId, r.UserId, r.ChiDoiTac;
    DELETE FROM #so WHERE VAO + RA + HO + CTY + DIEMDANH + TUKHAI + DANGKY + DUYET + TRALAI + DKDUYET + DKTRA + SANLUONG = 0;

    /* Nội dung */
    SELECT s.DuAnId, s.UserId, s.ChiDoiTac,
           Khoa = N'TQDA|' + LOWER(CAST(s.DuAnId AS VARCHAR(36))) + N'|' + CONVERT(VARCHAR(8), @ngay, 112),
           Sig = CONCAT(s.VAO, '.', s.RA, '.', s.HO, '.', s.CTY, '.', s.DIEMDANH, '.', s.TUKHAI, '.', s.DANGKY, '.', s.DUYET, '.', s.TRALAI, '.', s.DKDUYET, '.', s.DKTRA, '.', s.SANLUONG,
                        '.', CASE WHEN s.ChiDoiTac = 1 THEN 0 ELSE ISNULL(c.SoCho, 0) END, '.', CASE WHEN s.ChiDoiTac = 1 THEN 0 ELSE ISNULL(g.SoMoi, 0) END),
           TieuDe = LEFT(ISNULL(da.MaDuAn, N'Dự án') + N' hôm nay: '
                   + STUFF(CONCAT(
                       CASE WHEN s.CoMat > 0 THEN N' · ' + CAST(s.CoMat AS NVARCHAR(10)) + N' người có mặt' END,
                       CASE WHEN s.RA > 0 THEN N' · ' + CAST(s.RA AS NVARCHAR(10)) + N' ra ca' END,
                       CASE WHEN s.TUKHAI > 0 THEN N' · ' + CAST(s.TUKHAI AS NVARCHAR(10)) + N' báo sản lượng' END,
                       CASE WHEN s.SANLUONG > 0 THEN N' · ' + CAST(s.SANLUONG AS NVARCHAR(10)) + N' dòng công nhập' END,
                       CASE WHEN s.DUYET + s.TRALAI > 0 THEN N' · ' + CAST(s.DUYET AS NVARCHAR(10)) + N' duyệt' + CASE WHEN s.TRALAI > 0 THEN N', ' + CAST(s.TRALAI AS NVARCHAR(10)) + N' trả lại' ELSE N'' END END,
                       CASE WHEN s.DANGKY > 0 THEN N' · ' + CAST(s.DANGKY AS NVARCHAR(10)) + N' đăng ký mới' END), 1, 3, N''), 300),
           Nd = N'Dự án ' + ISNULL(da.MaDuAn, N'') + ISNULL(N' – ' + da.TenDuAn, N'') + N', ngày ' + CONVERT(VARCHAR(10), @ngay, 103) + N' (không tính việc bạn tự làm):'
                + CASE WHEN s.VAO > 0 THEN NCHAR(10) + N'• ' + CAST(s.VAO AS NVARCHAR(10)) + N' người tự chấm vào ca (QR / điện thoại)' ELSE N'' END
                + CASE WHEN s.RA > 0 THEN NCHAR(10) + N'• ' + CAST(s.RA AS NVARCHAR(10)) + N' người chấm ra ca' ELSE N'' END
                + CASE WHEN s.HO > 0 THEN NCHAR(10) + N'• ' + CAST(s.HO AS NVARCHAR(10)) + N' người được chấm hộ' ELSE N'' END
                + CASE WHEN s.CTY > 0 THEN NCHAR(10) + N'• ' + CAST(s.CTY AS NVARCHAR(10)) + N' nhân viên công ty quét mã tại dự án' ELSE N'' END
                + CASE WHEN s.DIEMDANH > 0 THEN NCHAR(10) + N'• ' + CAST(s.DIEMDANH AS NVARCHAR(10)) + N' người được điểm danh có mặt' ELSE N'' END
                + CASE WHEN s.TUKHAI > 0 THEN NCHAR(10) + N'• ' + CAST(s.TUKHAI AS NVARCHAR(10)) + N' người tự báo sản lượng' ELSE N'' END
                + CASE WHEN s.SANLUONG > 0 THEN NCHAR(10) + N'• ' + CAST(s.SANLUONG AS NVARCHAR(10)) + N' dòng công được nhập / sửa sản lượng' ELSE N'' END
                + CASE WHEN s.DUYET + s.TRALAI > 0 THEN NCHAR(10) + N'• Duyệt ' + CAST(s.DUYET AS NVARCHAR(10)) + N' ngày công, trả lại / từ chối ' + CAST(s.TRALAI AS NVARCHAR(10)) ELSE N'' END
                + CASE WHEN s.DANGKY > 0 THEN NCHAR(10) + N'• ' + CAST(s.DANGKY AS NVARCHAR(10)) + N' người xin đăng ký tham gia dự án' ELSE N'' END
                + CASE WHEN s.DKDUYET + s.DKTRA > 0 THEN NCHAR(10) + N'• Đăng ký: nhận ' + CAST(s.DKDUYET AS NVARCHAR(10)) + N', trả lại / không nhận ' + CAST(s.DKTRA AS NVARCHAR(10)) ELSE N'' END
                + CASE WHEN s.ChiDoiTac = 0 AND ISNULL(c.SoCho, 0) + ISNULL(g.SoMoi, 0) > 0
                       THEN NCHAR(10) + N'⚑ Đang chờ duyệt: ' + CAST(ISNULL(c.SoCho, 0) AS NVARCHAR(10)) + N' ngày công, ' + CAST(ISNULL(g.SoMoi, 0) AS NVARCHAR(10)) + N' đăng ký' ELSE N'' END
                + NCHAR(10) + N'Cập nhật ' + CONVERT(VARCHAR(5), @bg, 108) + N'. Tin tóm tắt không bật lên; đổi cách nhận: chuông › «Thông báo dự án của tôi».',
           Url = CASE WHEN s.ChiDoiTac = 1
                      THEN ISNULL(N'/QuanLyDuAn/DoiTac?t=' + (SELECT TOP 1 m.Token FROM dbo.DUAN_DOITAC_MA m JOIN dbo.TAIKHOAN a ON a.NhanSuId = m.NhanSuId WHERE a.Id = s.UserId AND ISNULL(m.Khoa, 0) = 0), N'/Home/Index')
                      ELSE N'/ChamCongChinhLy?chamnhanh=1&tab=' + CASE WHEN ISNULL(c.SoCho, 0) + ISNULL(g.SoMoi, 0) > 0 THEN N'duyet' ELSE N'tq' END + N'&duAnId=' + LOWER(CAST(s.DuAnId AS VARCHAR(36))) END
    INTO #nd
    FROM #so s JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = s.DuAnId
    OUTER APPLY (SELECT COUNT(*) SoCho FROM dbo.CL_CHAMNHANH_NGAY x WHERE x.DuAnId = s.DuAnId AND x.TrangThai IN (0, 2)) c
    OUTER APPLY (SELECT COUNT(*) SoMoi FROM dbo.CL_CHAMNHANH_DANGKY x WHERE x.DuAnId = s.DuAnId AND x.TrangThai = 0) g;

    /* Cập nhật tin đã có (cùng khoá) khi số đổi: hiện lại là chưa đọc nhưng KHÔNG bật lên (info) */
    DECLARE @sua INT = 0, @moi INT = 0;
    UPDATE b SET TieuDe = n.TieuDe, Url = n.Url, MucDo = 'info', DaDoc = 0, DaAn = 0, NgayDoc = NULL,
                 NoiDung = (SELECT Nd = LEFT(n.Nd, 3000), Kieu = 'MOTLAN', Khoa = n.Khoa, Sig = n.Sig, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN #nd n ON n.UserId = b.UserId
    WHERE b.NguoiTao = @nt AND b.NgayTao >= @tu AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = n.Khoa
      AND ISNULL(JSON_VALUE(b.NoiDung, '$.Sig'), '') <> n.Sig;
    SET @sua = @@ROWCOUNT;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.UserId, 'NHAC', n.TieuDe,
           (SELECT Nd = LEFT(n.Nd, 3000), Kieu = 'MOTLAN', Khoa = n.Khoa, Sig = n.Sig, Gui = CONVERT(VARCHAR(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           n.Url, 'info', 0, 0, @bg, @nt, @bg
    FROM #nd n
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = n.UserId AND b.NguoiTao = @nt AND b.NgayTao >= @tu
                      AND ISJSON(b.NoiDung) = 1 AND JSON_VALUE(b.NoiDung, '$.Khoa') = n.Khoa);
    SET @moi = @@ROWCOUNT;
    SELECT @moi SoMoi, @sua SoSua;
END
GO

/* Hộp «Thông báo dự án của tôi»: chính người đăng nhập (@iUserName từ token BE).
   tc-doc → { CheDoChung, DuAn:[{DuAnId, MaDuAn, TenDuAn, VaiTro…, CheDo (riêng hoặc null), HieuLuc}] }
   tc-luu → @iJson {DuAnId (null = chung), CheDo (null = bỏ chọn riêng / về mặc định)} */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_TB_ThamQuyen
    @iLenh VARCHAR(20), @iUserName NVARCHAR(100), @iJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @uid UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @uid IS NULL THROW 51960, N'Không xác định được tài khoản.', 1;
    DECLARE @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000', @ngay DATE = CAST(GETDATE() AS DATE);
    DECLARE @mdDt VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE((SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DUAN_TB_THAMQUYEN'), '$.MacDinhDoiTac'), ''), 'TOMTAT');
    IF @iLenh = 'tc-luu'
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER = ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId')), @rong);
        DECLARE @cd VARCHAR(10) = NULLIF(UPPER(JSON_VALUE(@iJson, '$.CheDo')), '');
        IF @cd IS NOT NULL AND @cd NOT IN ('DAYDU', 'TOMTAT', 'XULY', 'TAT') THROW 51961, N'Cách nhận không hợp lệ.', 1;
        IF @da <> @rong AND NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@da, @ngay) WHERE UserId = @uid)
            THROW 51962, N'Bạn không còn thẩm quyền với dự án này.', 1;
        IF @cd IS NULL DELETE FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = @da;
        ELSE IF EXISTS (SELECT 1 FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = @da)
            UPDATE dbo.DUAN_TB_TQ_TUYCHON SET CheDo = @cd, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE UserId = @uid AND DuAnId = @da;
        ELSE INSERT dbo.DUAN_TB_TQ_TUYCHON (UserId, DuAnId, CheDo, NguoiSua) VALUES (@uid, @da, @cd, @iUserName);
        SET @iLenh = 'tc-doc';
    END
    IF @iLenh = 'tc-doc'
    BEGIN
        -- dự án đang có thẩm quyền: chủ trì / quản lý chấm công / phụ trách chính / đối tác (dự án chưa kết thúc)
        SELECT DISTINCT x.DuAnId INTO #cua FROM (
            SELECT d.Id DuAnId FROM dbo.DUAN_QUANLYDUAN d WHERE d.NguoiChuTriId = @uid AND ISNULL(d.IsDeleted, 0) = 0
            UNION ALL SELECT q.DuAnId FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @uid AND q.TrangThai = 1 AND q.DuAnId IS NOT NULL
            UNION ALL SELECT c.DuAnId FROM dbo.CL_DUAN_CC_CHINH c WHERE c.TaiKhoanId = @uid
            UNION ALL SELECT o.DuAnId FROM dbo.DUAN_DOITAC o JOIN dbo.TAIKHOAN a ON a.NhanSuId = o.NhanSuId WHERE a.Id = @uid AND o.TrangThai = 1) x;
        SELECT (SELECT CheDoChung = (SELECT CheDo FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = @rong),
                       MacDinhDoiTac = @mdDt,
                       DuAn = (SELECT da.Id AS DuAnId, da.MaDuAn, da.TenDuAn, t.LaChuTri, t.LaQuanLy, t.LaUyQuyen, t.LaChinh, t.LaDoiTac, t.ChiDoiTac,
                                      CheDo = (SELECT CheDo FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = da.Id),
                                      HieuLuc = dbo.fn_DUAN_TB_CheDo(@uid, da.Id, CASE WHEN t.ChiDoiTac = 1 THEN @mdDt ELSE 'DAYDU' END)
                               FROM #cua c JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId AND ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6
                               CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(da.Id, @ngay) t
                               WHERE t.UserId = @uid
                               ORDER BY da.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 51963, N'Lệnh không hợp lệ.', 1;
END
GO

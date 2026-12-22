/* =====================================================================================================
   14/12/2026 trưa — NÂNG CẤP luồng duyệt 4 bước Tạm ứng (TU) · Thanh toán tạm ứng (TT) · Đề nghị thanh toán (DN)
   Chủ dự án: «làm luôn đi (thay gửi zalo bằng telegram nhưng theo nguyên tắc của hệ thống)» + «Duyệt theo hạn mức số tiền, mặc định cho đi mọi phiếu».
   Chạy SAU tc_duyetphieu_4buoc_14-12.sql + tc_duyetphieu_thongbao_14-12.sql. Bản sp_TC_DuyetPhieu ở tệp này thay bản trong tệp 4buoc.

   ĐÃ CHẠY: DEV (QUANLYDUAN_2024_DEV) 14/12/2026 (md5 sp_TC_DuyetPhieu A709B678 · sp_TC_DuyetPhieu_Them E8416C93 · fn_TC_HanMuc_BoQua F1EB35BF; test BE thật 10/10 + 16/16 cũ)
            PROD (QUANLYDUAN_2024) 14/12/2026 chiều (chủ dự án «chạy PROD»; md5 = DEV 3/3; trước khi chạy PROD sp_TC_DuyetPhieu 5420B6F2 = bản sao lưu DEV)

   1) HẠN MỨC CEO DUYỆT CHI theo số tiền (TC_DUYET_HANMUC): mỗi loại phiếu một mức «CEO duyệt chi khi số tiền từ … đ».
        MẶC ĐỊNH KHÔNG CÓ DÒNG = MỌI PHIẾU ĐI ĐỦ 4 BƯỚC (như trước). Phiếu dưới mức: Kế toán kiểm tra xong là duyệt xong,
        bước CEO ghi «Không cần — dưới hạn mức» (TC_DUYET_HANMUC_LS), người lập / kế toán nhận tin «chờ chi» như thường.
        Ai sửa: ceo / admin (fn_HT_LaCeo) hoặc có quyền Cập nhật «Quy trình xử lý phiếu tài chính» (quytrinhxulyphieutaichinhcontroller)
        — admin phân công ở /VaiTro, không viết cứng. Mỗi lần sửa ghi nhật ký TC_DUYET_HANMUC_NK (ai / khi / cũ → mới).
   2) NGÂN SÁCH DỰ ÁN khi duyệt (sp_TC_DuyetPhieu_Them 'ngansach'): kế hoạch chi phí · đã dùng · phiếu này · còn lại, cảnh báo vượt
        (một nguồn sp_DUAN_KHCP_TheoDoi TATCA, mức xem 1 — không lộ lương / lợi nhuận).
   3) ĐIỂM NGHẼN ('nghen'): phiếu đang chờ theo từng người giữ (số phiếu, tiền, chờ lâu nhất) + thời gian xử lý trung bình
        90 ngày theo người. Xem: kế toán / «Xem phiếu của mọi người» / «Duyệt thay» / ceo.
   4) Duyệt một chạm: link thông báo (chuông + Telegram 1-1 theo nguyên tắc Telegram của hệ thống: người được admin cho phép gửi,
        LoaiNhac TAICHINH) thêm &tcd=1 → mở thẳng khung duyệt nhanh (tệp tc_duyetphieu_thongbao_14-12.sql bản 2).
   Không ALTER bảng EF. Idempotent. Phục hồi: khối cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo._bk_TC_DUYETPHIEU_DINHNGHIA_NC_20261214', 'U') IS NULL
    SELECT Ten = CAST(o.name AS NVARCHAR(200)), DinhNghia = OBJECT_DEFINITION(o.object_id), NgaySaoLuu = GETDATE()
    INTO dbo._bk_TC_DUYETPHIEU_DINHNGHIA_NC_20261214
    FROM sys.objects o WHERE o.name IN ('sp_TC_DuyetPhieu');
GO
IF OBJECT_ID('dbo.TC_DUYET_HANMUC') IS NULL
CREATE TABLE dbo.TC_DUYET_HANMUC (
    Loai     CHAR(2)        NOT NULL,             -- TU / TT / DN
    VaiTroId INT            NOT NULL,             -- 3 = CEO duyệt chi (bước bỏ qua được)
    TuSoTien DECIMAL(18, 0) NOT NULL,             -- bước cần khi số tiền >= TuSoTien
    NguoiSua VARCHAR(256)   NULL,
    NgaySua  DATETIME       NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_TC_DUYET_HANMUC PRIMARY KEY (Loai, VaiTroId));
IF OBJECT_ID('dbo.TC_DUYET_HANMUC_NK') IS NULL
CREATE TABLE dbo.TC_DUYET_HANMUC_NK (
    Id INT IDENTITY(1, 1) PRIMARY KEY, Loai CHAR(2) NOT NULL, VaiTroId INT NOT NULL,
    TuSoTienCu DECIMAL(18, 0) NULL, TuSoTienMoi DECIMAL(18, 0) NULL, Nguoi VARCHAR(256) NULL, ThoiGian DATETIME NOT NULL DEFAULT GETDATE());
IF OBJECT_ID('dbo.TC_DUYET_HANMUC_LS') IS NULL
CREATE TABLE dbo.TC_DUYET_HANMUC_LS (
    Loai CHAR(2) NOT NULL, RefId UNIQUEIDENTIFIER NOT NULL, VaiTroId INT NOT NULL,
    SoTien DECIMAL(18, 0) NULL, TuSoTien DECIMAL(18, 0) NULL, NguoiDuyetCuoiId UNIQUEIDENTIFIER NULL, ThoiGian DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_TC_DUYET_HANMUC_LS PRIMARY KEY (Loai, RefId, VaiTroId));
GO

-- Phiếu đang chờ bước CEO mà số tiền dưới hạn mức → trả về hạn mức (BE bỏ qua bước, ghi người duyệt cuối vào ô CEO + nhật ký).
CREATE OR ALTER FUNCTION dbo.fn_TC_HanMuc_BoQua (@Loai CHAR(2), @Id UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    -- 14/12/2026 trưa: hạn mức CEO duyệt chi (TC_DUYET_HANMUC). Không có dòng hạn mức → không trả gì (mọi phiếu đi đủ bước).
    SELECT p.Loai, p.Id, p.SoTien, h.TuSoTien
    FROM dbo.vw_TC_PhieuDuyet p
    JOIN dbo.TC_DUYET_HANMUC h ON h.Loai = p.Loai AND h.VaiTroId = 3 AND h.TuSoTien > 0
    WHERE p.Loai = @Loai AND p.Id = @Id AND p.isDeleted = 0 AND p.IsDuyet = 0 AND p.Level > 0
      AND ISNULL(p.TongGiamDocId, '00000000-0000-0000-0000-000000000000') = '00000000-0000-0000-0000-000000000000'
      AND ISNULL(p.SoTien, 0) < h.TuSoTien
      AND NOT EXISTS (SELECT 1 FROM dbo.TC_DUYET_PHIEU_TUCHOI tc WHERE tc.Loai = p.Loai AND tc.RefId = p.Id)
      AND (SELECT TOP 1 tv.VaiTroId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.Level = p.Level ORDER BY tv.VaiTroId) = 3;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_DuyetPhieu
    @iLenh  VARCHAR(20),                 -- trangthai | ls | tuchoi | cho-toi | ds | dem
    @iUser  VARCHAR(256),
    @iLoai  CHAR(2) = NULL,              -- TU / TT / DN
    @iId    UNIQUEIDENTIFIER = NULL,
    @iIds   NVARCHAR(MAX) = NULL,        -- trangthai: JSON ["guid", …]
    @iLyDo  NVARCHAR(1000) = NULL,
    @iBuoc  VARCHAR(20) = NULL,          -- ds: CHO_TOI | CHO_TP | CHO_KT | CHO_CEO | TRALAI | NHAP | TUCHOI | DADUYET | DACHI | DANGCHO (mọi bước chờ) | NULL = tất cả
    @iTim   NVARCHAR(200) = NULL         -- ds: tìm số phiếu / nội dung / người lập
AS
BEGIN
    -- 14/12/2026 trưa: bản nâng cấp (tc_duyetphieu_nangcap_14-12.sql) — hiện «Không cần — dưới hạn mức» ở bước CEO.
    -- 14/12/2026: luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán
    -- (Lập → Trưởng phòng → Kế toán kiểm tra → CEO duyệt chi). Bước = vai trò của thành viên quy trình ở Level hiện tại của phiếu.
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54110, N'Vui lòng đăng nhập.', 1;
    DECLARE @duyetThay BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_duyetthayphieucontroller') & 1 = 1 THEN 1 ELSE 0 END;

    CREATE TABLE #P (Loai CHAR(2), LoaiId INT, Id UNIQUEIDENTIFIER, NguoiLap NVARCHAR(256), SoPhieu NVARCHAR(100), NoiDung NVARCHAR(MAX), SoTien DECIMAL(18, 0),
                     Level INT, IsDuyet BIT, TruongPhongId UNIQUEIDENTIFIER, KeToanId UNIQUEIDENTIFIER, TongGiamDocId UNIQUEIDENTIFIER,
                     NguoiXacNhanId UNIQUEIDENTIFIER, DaChi BIT, NgayTao DATETIME);

    IF @iLenh = 'cho-toi'
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet
        WHERE isDeleted = 0 AND IsDuyet = 0 AND Level > 0 AND (@iLoai IS NULL OR Loai = @iLoai)
          AND (NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(NguoiXacNhanId, Loai) uq WHERE uq.UserId = @toi));
    ELSE IF @iLenh = 'trangthai'
        INSERT #P SELECT v.Loai, v.LoaiId, v.Id, v.NguoiLap, v.SoPhieu, v.NoiDung, v.SoTien, v.Level, v.IsDuyet, v.TruongPhongId, v.KeToanId, v.TongGiamDocId, v.NguoiXacNhanId, v.DaChi, v.NgayTao
        FROM dbo.vw_TC_PhieuDuyet v
        WHERE v.Loai = @iLoai AND v.isDeleted = 0
          AND v.Id IN (SELECT TRY_CAST(j.value AS UNIQUEIDENTIFIER) FROM OPENJSON(ISNULL(@iIds, N'[]')) j);
    ELSE IF @iLenh IN ('ds', 'dem')
    BEGIN
        -- Phạm vi thấy phiếu như danh sách gốc (sp_DM_QUANLY…_GetListPaging): người lập / người đang giữ / người đã duyệt / có trong lịch sử;
        -- tài khoản kế toán, «Xem phiếu của mọi người» (taichinh_xemmoiphongcontroller) hoặc «Duyệt thay» thấy hết.
        DECLARE @xemHet BIT = CASE WHEN @duyetThay = 1
                                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @toi AND ISNULL(IsTaiKhoanKeToan, 0) = 1)
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
        INSERT #P SELECT v.Loai, v.LoaiId, v.Id, v.NguoiLap, v.SoPhieu, v.NoiDung, v.SoTien, v.Level, v.IsDuyet, v.TruongPhongId, v.KeToanId, v.TongGiamDocId, v.NguoiXacNhanId, v.DaChi, v.NgayTao
        FROM dbo.vw_TC_PhieuDuyet v
        WHERE v.Loai = @iLoai AND v.isDeleted = 0
          AND (@xemHet = 1 OR v.NguoiLap = @iUser OR v.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(v.NguoiXacNhanId, v.Loai) uq WHERE uq.UserId = @toi) OR v.TruongPhongId = @toi OR v.KeToanId = @toi OR v.TongGiamDocId = @toi
               OR EXISTS (SELECT 1 FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = v.Loai AND l.RefId = v.Id AND (l.NguoiThaoTacId = @toi OR l.NguoiNhanId = @toi)))
          AND (@tim IS NULL OR v.SoPhieu LIKE @tim COLLATE Latin1_General_CI_AI OR v.NoiDung LIKE @tim COLLATE Latin1_General_CI_AI
               OR v.NguoiLap LIKE @tim COLLATE Latin1_General_CI_AI
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.UserName = v.NguoiLap AND ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, '') LIKE @tim COLLATE Latin1_General_CI_AI));
    END
    ELSE
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet WHERE Loai = @iLoai AND Id = @iId AND isDeleted = 0;

    -- Bước hiện tại
    SELECT p.*,
           VaiTroBuoc = (SELECT TOP 1 tv.VaiTroId FROM dbo.fn_TC_QuyTrinh_ThanhVien(p.LoaiId) tv WHERE tv.Level = p.Level ORDER BY tv.VaiTroId),
           TuChoi = CAST(CASE WHEN tc.RefId IS NULL THEN 0 ELSE 1 END AS BIT), tc.LyDo LyDoTuChoi,
           HanhDongCuoi = ls.Action, LyDoCuoi = ls.LyDo, ChoTu = ISNULL(ls.NgayTao, p.NgayTao)
    INTO #B
    FROM #P p
    LEFT JOIN dbo.TC_DUYET_PHIEU_TUCHOI tc ON tc.Loai = p.Loai AND tc.RefId = p.Id
    OUTER APPLY (SELECT TOP 1 l.Action, l.LyDo, l.NgayTao FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id ORDER BY l.NgayTao DESC) ls;

    SELECT b.Loai, b.Id, b.SoPhieu, b.NoiDung, b.SoTien, b.NguoiLap,
           TenNguoiLap = LTRIM(RTRIM(ISNULL(nl.HoLot, '') + ' ' + ISNULL(nl.Ten, ''))),
           Buoc = CASE WHEN b.TuChoi = 1 THEN 'TUCHOI'
                       WHEN b.IsDuyet = 1 AND b.DaChi = 1 THEN 'DACHI'
                       WHEN b.IsDuyet = 1 THEN 'DADUYET'
                       WHEN b.Level <= 0 AND b.HanhDongCuoi = N'Trả về' THEN 'TRALAI'
                       WHEN b.Level <= 0 THEN 'NHAP'
                       WHEN b.VaiTroBuoc = 1 THEN 'CHO_TP' WHEN b.VaiTroBuoc = 2 THEN 'CHO_KT' WHEN b.VaiTroBuoc = 3 THEN 'CHO_CEO'
                       ELSE 'DANGXULY' END,
           BuocSo = CASE WHEN b.IsDuyet = 1 THEN 5 WHEN b.TuChoi = 1 OR b.Level <= 0 THEN 1
                         WHEN b.VaiTroBuoc = 1 THEN 2 WHEN b.VaiTroBuoc = 2 THEN 3 WHEN b.VaiTroBuoc = 3 THEN 4 ELSE 2 END,
           NguoiGiu = CASE WHEN b.IsDuyet = 1 OR b.TuChoi = 1 THEN NULL ELSE g.UserName END,
           TenNguoiGiu = CASE WHEN b.IsDuyet = 1 OR b.TuChoi = 1 THEN NULL ELSE LTRIM(RTRIM(ISNULL(g.HoLot, '') + ' ' + ISNULL(g.Ten, ''))) END,
           b.ChoTu, SoGioCho = DATEDIFF(HOUR, b.ChoTu, GETDATE()),
           LaToi = CAST(CASE WHEN b.IsDuyet = 0 AND b.TuChoi = 0 AND b.Level > 0
                             AND (b.NguoiXacNhanId = @toi OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(b.NguoiXacNhanId, b.Loai) uq WHERE uq.UserId = @toi)) THEN 1 ELSE 0 END AS BIT),
           DuocDuyetThay = CAST(CASE WHEN b.IsDuyet = 0 AND b.TuChoi = 0 AND b.Level > 0 AND @duyetThay = 1 THEN 1 ELSE 0 END AS BIT),
           TenTruongPhong = LTRIM(RTRIM(ISNULL(tp.HoLot, '') + ' ' + ISNULL(tp.Ten, ''))),
           TenKeToan      = LTRIM(RTRIM(ISNULL(kt.HoLot, '') + ' ' + ISNULL(kt.Ten, ''))),
           TenCeo         = CASE WHEN hm.RefId IS NOT NULL THEN N'Không cần — dưới hạn mức' ELSE LTRIM(RTRIM(ISNULL(gd.HoLot, '') + ' ' + ISNULL(gd.Ten, ''))) END,
           BoQuaCeo       = CAST(CASE WHEN hm.RefId IS NOT NULL THEN 1 ELSE 0 END AS BIT), HanMucCeo = hm.TuSoTien,
           b.LyDoTuChoi, LyDoTraLai = CASE WHEN b.HanhDongCuoi = N'Trả về' THEN b.LyDoCuoi END, b.NgayTao
    INTO #KQ
    FROM #B b
    LEFT JOIN dbo.TAIKHOAN nl ON nl.UserName = b.NguoiLap
    LEFT JOIN dbo.TAIKHOAN g  ON g.Id = b.NguoiXacNhanId
    LEFT JOIN dbo.TAIKHOAN tp ON tp.Id = NULLIF(b.TruongPhongId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = NULLIF(b.KeToanId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TAIKHOAN gd ON gd.Id = NULLIF(b.TongGiamDocId, '00000000-0000-0000-0000-000000000000')
    LEFT JOIN dbo.TC_DUYET_HANMUC_LS hm ON hm.Loai = b.Loai AND hm.RefId = b.Id AND hm.VaiTroId = 3 AND hm.NguoiDuyetCuoiId = b.TongGiamDocId;   -- bỏ qua bước CEO theo hạn mức

    IF @iLenh IN ('trangthai', 'cho-toi')
    BEGIN
        SELECT * FROM #KQ ORDER BY ChoTu;
        RETURN;
    END;

    IF @iLenh = 'dem'
    BEGIN
        SELECT Buoc, SoPhieu = COUNT(*), SoTien = SUM(ISNULL(SoTien, 0)) FROM #KQ GROUP BY Buoc
        UNION ALL
        SELECT 'CHO_TOI', COUNT(*), SUM(ISNULL(SoTien, 0)) FROM #KQ WHERE LaToi = 1;
        RETURN;
    END;

    IF @iLenh = 'ds'
    BEGIN
        SELECT TOP (300) * FROM #KQ
        WHERE @iBuoc IS NULL
           OR (@iBuoc = 'CHO_TOI' AND LaToi = 1)
           OR (@iBuoc = 'DANGCHO' AND Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY'))
           OR Buoc = @iBuoc
        ORDER BY CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN 0 ELSE 1 END,
                 CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN SoGioCho END DESC, NgayTao DESC;
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM #KQ) THROW 54111, N'Không tìm thấy phiếu.', 1;

    IF @iLenh = 'ls'
    BEGIN
        SELECT * FROM #KQ;
        SELECT l.NgayTao, l.Action,
               NguoiThaoTac = LTRIM(RTRIM(ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, ''))), NguoiThaoTacUser = a.UserName,
               NguoiNhan    = LTRIM(RTRIM(ISNULL(n.HoLot, '') + ' ' + ISNULL(n.Ten, ''))), NguoiNhanUser = n.UserName,
               l.LyDo
        FROM dbo.vw_TC_PhieuDuyet_LS l
        LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.NguoiThaoTacId
        LEFT JOIN dbo.TAIKHOAN n ON n.Id = l.NguoiNhanId
        WHERE l.Loai = @iLoai AND l.RefId = @iId
        ORDER BY l.NgayTao;
        RETURN;
    END

    IF @iLenh = 'tuchoi'
    BEGIN
        DECLARE @lyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
        IF @lyDo IS NULL THROW 54112, N'Vui lòng nhập lý do từ chối.', 1;
        DECLARE @buoc VARCHAR(20), @laToi BIT, @dt BIT, @lap NVARCHAR(256);
        SELECT @buoc = Buoc, @laToi = LaToi, @dt = DuocDuyetThay, @lap = NguoiLap FROM #KQ;
        IF @buoc NOT IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THROW 54113, N'Chỉ từ chối được phiếu đang chờ duyệt.', 1;
        IF @laToi = 0 AND @dt = 0 THROW 54114, N'Phiếu đang chờ người khác xử lý — bạn không từ chối được.', 1;
        DECLARE @lapId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @lap);
        DECLARE @ghi NVARCHAR(1000) = LEFT(@lyDo + CASE WHEN @laToi = 0 THEN N' (duyệt thay)' ELSE N'' END, 1000);

        BEGIN TRAN;
        IF @iLoai = 'TU'
        BEGIN
            UPDATE dbo.DM_QUANLYTAMUNG SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE IF @iLoai = 'TT'
        BEGIN
            UPDATE dbo.DM_QUANLYTHANHTOANTAMUNG SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE IF @iLoai = 'DN'
        BEGIN
            UPDATE dbo.DM_QUANLYDENGHITHANHTOAN SET Level = 0, IsDuyet = 0, TruongPhongId = NULL, KeToanId = NULL, TongGiamDocId = NULL,
                   NguoiXacNhanId = ISNULL(@lapId, NguoiXacNhanId), NguoiSua = @iUser, NgaySua = GETDATE() WHERE Id = @iId;
            INSERT dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyDeNghiThanhToanId, Action, NguoiThaoTacId, LyDoTraVe)
            VALUES (NEWID(), GETDATE(), @lapId, @iId, N'Từ chối', @toi, @ghi);
        END
        ELSE BEGIN; THROW 54115, N'Loại phiếu không hợp lệ.', 1; END
        INSERT dbo.TC_DUYET_PHIEU_TUCHOI (Loai, RefId, LyDo, NguoiId, ThoiGian, Buoc) VALUES (@iLoai, @iId, @ghi, @toi, GETDATE(), @buoc);
        COMMIT;

        SELECT Loai = @iLoai, Id = @iId, Buoc = 'TUCHOI', LyDo = @ghi;
        RETURN;
    END;

    THROW 54119, N'Lệnh không hợp lệ.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_DuyetPhieu_Them
    @iLenh   VARCHAR(20),                -- ngansach | nghen | hanmuc-doc | hanmuc-luu | hanmuc-ghi
    @iUser   VARCHAR(256),
    @iLoai   CHAR(2) = NULL,
    @iId     UNIQUEIDENTIFIER = NULL,
    @iSoTien DECIMAL(18, 0) = NULL       -- hanmuc-luu: CEO duyệt chi khi số tiền từ … (NULL / 0 = mọi phiếu)
AS
BEGIN
    -- 14/12/2026 trưa: lệnh nâng cấp luồng duyệt 4 bước (tc_duyetphieu_nangcap_14-12.sql). Người = token (BE truyền).
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54130, N'Vui lòng đăng nhập.', 1;
    DECLARE @ceo BIT = CASE WHEN dbo.fn_HT_LaCeo(@iUser) = 1 THEN 1 ELSE 0 END;
    DECLARE @xemHet BIT = CASE WHEN @ceo = 1
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_duyetthayphieucontroller') & 1 = 1
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @toi AND ISNULL(IsTaiKhoanKeToan, 0) = 1)
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'taichinh_xemmoiphongcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @suaHM BIT = CASE WHEN @ceo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUser, 'quytrinhxulyphieutaichinhcontroller') & 4 = 4 THEN 1 ELSE 0 END;

    /* ---------------- hạn mức: đọc ---------------- */
    IF @iLenh = 'hanmuc-doc'
    BEGIN
        SELECT l.Loai, l.TenLoai, VaiTroId = 3, TuSoTien = h.TuSoTien, h.NguoiSua, h.NgaySua, DuocSua = @suaHM,
               SoPhieuBoQua90 = (SELECT COUNT(*) FROM dbo.TC_DUYET_HANMUC_LS s WHERE s.Loai = l.Loai AND s.ThoiGian >= DATEADD(DAY, -90, GETDATE())),
               LanSuaCuoi = (SELECT TOP 1 CONCAT(n.Nguoi, N' · ', CONVERT(VARCHAR(16), n.ThoiGian, 120), N' · ',
                                   ISNULL(FORMAT(n.TuSoTienCu, 'N0', 'vi-VN'), N'mọi phiếu'), N' → ', ISNULL(FORMAT(n.TuSoTienMoi, 'N0', 'vi-VN'), N'mọi phiếu'))
                             FROM dbo.TC_DUYET_HANMUC_NK n WHERE n.Loai = l.Loai ORDER BY n.Id DESC)
        FROM (VALUES ('TU', N'Tạm ứng', 1), ('TT', N'Thanh toán tạm ứng', 2), ('DN', N'Đề nghị thanh toán', 3)) l (Loai, TenLoai, ThuTu)
        LEFT JOIN dbo.TC_DUYET_HANMUC h ON h.Loai = l.Loai AND h.VaiTroId = 3
        WHERE @iLoai IS NULL OR l.Loai = @iLoai
        ORDER BY l.ThuTu;
        RETURN;
    END

    /* ---------------- hạn mức: lưu ---------------- */
    IF @iLenh = 'hanmuc-luu'
    BEGIN
        IF @suaHM = 0 THROW 54131, N'Chỉ CEO / admin hoặc người có quyền Cập nhật «Quy trình xử lý phiếu tài chính» đổi hạn mức duyệt.', 1;
        IF @iLoai NOT IN ('TU', 'TT', 'DN') THROW 54132, N'Loại phiếu không hợp lệ.', 1;
        IF @iSoTien < 0 OR @iSoTien > 1000000000000 THROW 54133, N'Hạn mức không hợp lệ.', 1;
        DECLARE @moi DECIMAL(18, 0) = NULLIF(@iSoTien, 0),
                @cu  DECIMAL(18, 0) = (SELECT TuSoTien FROM dbo.TC_DUYET_HANMUC WHERE Loai = @iLoai AND VaiTroId = 3);
        IF ISNULL(@cu, -1) <> ISNULL(@moi, -1)
        BEGIN
            BEGIN TRAN;
            IF @moi IS NULL DELETE dbo.TC_DUYET_HANMUC WHERE Loai = @iLoai AND VaiTroId = 3;
            ELSE IF @cu IS NULL INSERT dbo.TC_DUYET_HANMUC (Loai, VaiTroId, TuSoTien, NguoiSua, NgaySua) VALUES (@iLoai, 3, @moi, @iUser, GETDATE());
            ELSE UPDATE dbo.TC_DUYET_HANMUC SET TuSoTien = @moi, NguoiSua = @iUser, NgaySua = GETDATE() WHERE Loai = @iLoai AND VaiTroId = 3;
            INSERT dbo.TC_DUYET_HANMUC_NK (Loai, VaiTroId, TuSoTienCu, TuSoTienMoi, Nguoi) VALUES (@iLoai, 3, @cu, @moi, @iUser);
            COMMIT;
        END
        EXEC dbo.sp_TC_DuyetPhieu_Them @iLenh = 'hanmuc-doc', @iUser = @iUser, @iLoai = @iLoai;
        RETURN;
    END

    /* ---------------- hạn mức: ghi nhật ký phiếu đã bỏ qua bước CEO (BE gọi sau khi ghi ô CEO = người duyệt cuối) ---------------- */
    IF @iLenh = 'hanmuc-ghi'
    BEGIN
        DECLARE @st DECIMAL(18, 0), @hm DECIMAL(18, 0);
        SELECT @st = p.SoTien, @hm = h.TuSoTien
        FROM dbo.vw_TC_PhieuDuyet p JOIN dbo.TC_DUYET_HANMUC h ON h.Loai = p.Loai AND h.VaiTroId = 3
        WHERE p.Loai = @iLoai AND p.Id = @iId AND p.TongGiamDocId = @toi AND ISNULL(p.SoTien, 0) < h.TuSoTien;
        IF @hm IS NULL BEGIN SELECT Ghi = 0; RETURN; END
        MERGE dbo.TC_DUYET_HANMUC_LS AS t
        USING (SELECT @iLoai Loai, @iId RefId) s ON t.Loai = s.Loai AND t.RefId = s.RefId AND t.VaiTroId = 3
        WHEN MATCHED THEN UPDATE SET SoTien = @st, TuSoTien = @hm, NguoiDuyetCuoiId = @toi, ThoiGian = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Loai, RefId, VaiTroId, SoTien, TuSoTien, NguoiDuyetCuoiId) VALUES (@iLoai, @iId, 3, @st, @hm, @toi);
        SELECT Ghi = 1;
        RETURN;
    END

    /* ---------------- ngân sách dự án của phiếu ---------------- */
    IF @iLenh = 'ngansach'
    BEGIN
        DECLARE @duAn UNIQUEIDENTIFIER, @soTien DECIMAL(18, 0), @daDuyet BIT, @thay BIT = 0;
        SELECT @duAn = p.DuAnId, @soTien = p.SoTien, @daDuyet = p.IsDuyet,
               @thay = CASE WHEN @xemHet = 1 OR p.NguoiLap = @iUser OR p.NguoiXacNhanId = @toi OR p.TruongPhongId = @toi OR p.KeToanId = @toi OR p.TongGiamDocId = @toi
                              OR EXISTS (SELECT 1 FROM dbo.fn_TC_UyQuyenDuyet(p.NguoiXacNhanId, p.Loai) uq WHERE uq.UserId = @toi)
                              OR EXISTS (SELECT 1 FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id AND (l.NguoiThaoTacId = @toi OR l.NguoiNhanId = @toi))
                         THEN 1 ELSE 0 END
        FROM dbo.vw_TC_PhieuDuyet p WHERE p.Loai = @iLoai AND p.Id = @iId AND p.isDeleted = 0;
        IF @thay = 0 THROW 54134, N'Không tìm thấy phiếu hoặc bạn không xem được phiếu này.', 1;

        DECLARE @hmCeo DECIMAL(18, 0) = (SELECT TuSoTien FROM dbo.TC_DUYET_HANMUC WHERE Loai = @iLoai AND VaiTroId = 3);
        IF @duAn IS NULL OR @duAn = '00000000-0000-0000-0000-000000000000'
        BEGIN
            SELECT CoDuAn = CAST(0 AS BIT), SoTienPhieu = @soTien, HanMucCeo = @hmCeo,
                   CanCeo = CAST(CASE WHEN @hmCeo IS NULL OR ISNULL(@soTien, 0) >= @hmCeo THEN 1 ELSE 0 END AS BIT);
            RETURN;
        END
        CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                             KeHoach DECIMAL(18, 0), TongThucTe DECIMAL(18, 0), TyLeDung DECIMAL(18, 1), LoiNhuanUoc DECIMAL(18, 0));
        BEGIN TRY
            EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @duAn, @iMucXem = 1, @iUserName = @iUser;
        END TRY
        BEGIN CATCH
            DELETE #tatca;   -- không đọc được ngân sách thì vẫn duyệt được — chỉ báo không có số
        END CATCH;
        DECLARE @kh DECIMAL(18, 0), @dd DECIMAL(18, 0), @ma NVARCHAR(255), @ten NVARCHAR(MAX);
        SELECT TOP 1 @kh = KeHoach, @dd = TongThucTe, @ma = MaDuAn, @ten = TenDuAn FROM #tatca;
        IF @ten IS NULL SELECT @ma = MaDuAn, @ten = TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @duAn;
        DECLARE @sau DECIMAL(18, 0) = ISNULL(@dd, 0) + CASE WHEN @daDuyet = 1 THEN 0 ELSE ISNULL(@soTien, 0) END;
        SELECT CoDuAn = CAST(1 AS BIT), DuAnId = @duAn, MaDuAn = @ma, TenDuAn = @ten,
               KeHoach = @kh, DaDung = @dd, SoTienPhieu = @soTien, SauDuyet = @sau,
               ConLai = CASE WHEN ISNULL(@kh, 0) > 0 THEN @kh - @sau END,
               TyLeSau = CASE WHEN ISNULL(@kh, 0) > 0 THEN CAST(@sau * 100.0 / @kh AS DECIMAL(18, 1)) END,
               TinhTrang = CASE WHEN ISNULL(@kh, 0) = 0 THEN 'CHUA_KH'
                                WHEN ISNULL(@dd, 0) > @kh THEN 'DA_VUOT'
                                WHEN @sau > @kh THEN 'SE_VUOT'
                                WHEN @sau >= 0.8 * @kh THEN 'SAP_VUOT' ELSE 'TRONG_NS' END,
               HanMucCeo = @hmCeo,
               CanCeo = CAST(CASE WHEN @hmCeo IS NULL OR ISNULL(@soTien, 0) >= @hmCeo THEN 1 ELSE 0 END AS BIT);
        RETURN;
    END

    /* ---------------- điểm nghẽn ---------------- */
    IF @iLenh = 'nghen'
    BEGIN
        IF @xemHet = 0 THROW 54135, N'Báo cáo điểm nghẽn dành cho kế toán, CEO và người được phân công xem phiếu của mọi người.', 1;
        -- 1) đang chờ theo người giữ (3 loại phiếu)
        SELECT NguoiGiu = g.UserName, TenNguoiGiu = LTRIM(RTRIM(ISNULL(g.HoLot, '') + ' ' + ISNULL(g.Ten, ''))),
               SoPhieu = COUNT(*), SoTien = SUM(ISNULL(p.SoTien, 0)),
               SoTU = SUM(CASE WHEN p.Loai = 'TU' THEN 1 ELSE 0 END), SoTT = SUM(CASE WHEN p.Loai = 'TT' THEN 1 ELSE 0 END), SoDN = SUM(CASE WHEN p.Loai = 'DN' THEN 1 ELSE 0 END),
               ChoLauNhatGio = MAX(DATEDIFF(HOUR, ISNULL(ls.NgayTao, p.NgayTao), GETDATE())),
               ChoTBGio = AVG(CAST(DATEDIFF(HOUR, ISNULL(ls.NgayTao, p.NgayTao), GETDATE()) AS DECIMAL(18, 1))),
               QuaHan2Ngay = SUM(CASE WHEN DATEDIFF(HOUR, ISNULL(ls.NgayTao, p.NgayTao), GETDATE()) >= 48 THEN 1 ELSE 0 END)
        FROM dbo.vw_TC_PhieuDuyet p
        JOIN dbo.TAIKHOAN g ON g.Id = p.NguoiXacNhanId
        OUTER APPLY (SELECT TOP 1 l.NgayTao FROM dbo.vw_TC_PhieuDuyet_LS l WHERE l.Loai = p.Loai AND l.RefId = p.Id ORDER BY l.NgayTao DESC) ls
        WHERE p.isDeleted = 0 AND p.IsDuyet = 0 AND p.Level > 0 AND (@iLoai IS NULL OR p.Loai = @iLoai)
          AND NOT EXISTS (SELECT 1 FROM dbo.TC_DUYET_PHIEU_TUCHOI tc WHERE tc.Loai = p.Loai AND tc.RefId = p.Id)
        GROUP BY g.UserName, g.HoLot, g.Ten
        ORDER BY MAX(DATEDIFF(HOUR, ISNULL(ls.NgayTao, p.NgayTao), GETDATE())) DESC;

        -- 2) thời gian xử lý 90 ngày theo người: từ lúc phiếu đến người đó (Gửi) tới thao tác kế tiếp của chính người đó
        SELECT Nguoi = a.UserName, TenNguoi = LTRIM(RTRIM(ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, ''))),
               SoLanXuLy = COUNT(*),
               XuLyTBGio = CAST(AVG(CAST(DATEDIFF(MINUTE, l.NgayTao, nx.NgayTao) AS DECIMAL(18, 2))) / 60.0 AS DECIMAL(18, 2)),
               XuLyLauNhatGio = CAST(MAX(DATEDIFF(MINUTE, l.NgayTao, nx.NgayTao)) / 60.0 AS DECIMAL(18, 2)),
               SoTraLai = SUM(CASE WHEN nx.Action IN (N'Trả về', N'Từ chối') THEN 1 ELSE 0 END)
        FROM dbo.vw_TC_PhieuDuyet_LS l
        JOIN dbo.TAIKHOAN a ON a.Id = l.NguoiNhanId
        CROSS APPLY (SELECT TOP 1 n.NgayTao, n.Action FROM dbo.vw_TC_PhieuDuyet_LS n
                     WHERE n.Loai = l.Loai AND n.RefId = l.RefId AND n.NgayTao > l.NgayTao AND n.NguoiThaoTacId = l.NguoiNhanId ORDER BY n.NgayTao) nx
        WHERE l.Action = N'Gửi' AND l.NgayTao >= DATEADD(DAY, -90, GETDATE()) AND (@iLoai IS NULL OR l.Loai = @iLoai)
          AND l.NguoiNhanId <> ISNULL(l.NguoiThaoTacId, '00000000-0000-0000-0000-000000000000')
        GROUP BY a.UserName, a.HoLot, a.Ten
        ORDER BY AVG(CAST(DATEDIFF(MINUTE, l.NgayTao, nx.NgayTao) AS DECIMAL(18, 2))) DESC;
        RETURN;
    END;

    THROW 54139, N'Lệnh không hợp lệ.', 1;
END
GO

/* ===================== PHỤC HỒI (chạy tay khi cần) =====================
-- a) bỏ hạn mức (mọi phiếu về đủ 4 bước):  DELETE dbo.TC_DUYET_HANMUC;
-- b) quay sp_TC_DuyetPhieu về bản trước:   chạy lại DinhNghia trong dbo._bk_TC_DUYETPHIEU_DINHNGHIA_NC_20261214 (Ten = 'sp_TC_DuyetPhieu')
--    (bản trước tham chiếu không có TC_DUYET_HANMUC_LS — chạy được kể cả khi còn bảng).
-- c) gỡ hẳn: DROP PROCEDURE dbo.sp_TC_DuyetPhieu_Them; DROP FUNCTION dbo.fn_TC_HanMuc_BoQua;
--    (bảng TC_DUYET_HANMUC / _NK / _LS giữ làm nhật ký; xoá khi chắc chắn không cần)
========================================================================= */

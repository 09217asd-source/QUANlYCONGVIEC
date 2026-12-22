-- 16/12/2026 — «ĐỀ NGHỊ CHI»: một màn thay ba màn Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán (chủ dự án: «Làm cho giống công ty lớn,
-- bỏ các màn hình dư thừa» · «làm lại chức năng hoàn toàn mới và phân quyền lại cho hienltt và mọi người liên quan, ẩn chức năng cũ, khi cần admin phân lại»).
-- Tệp 1/2: sp_TC_DuyetPhieu lệnh «ds» trả thêm dự án, ngày phiếu, số tiền đề nghị chi, đã hoàn ứng. Chỉ THÊM cột, các lệnh khác giữ nguyên.
-- Chạy SAU tc_denghichi_dachi_16-12.sql (cần fn_TC_LaNguoiChi).
-- Đã chạy: DEV 16/12/2026 (trưa chạy lại: hiện nội dung phiếu hoàn ứng). PROD ✓ 16/12 13:47 (md5 khớp DEV; bản PROD trước: DOCUMENTS/HeThong/TrienKhaiTuClaude/goi-denghichi-1616/).
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER   PROCEDURE dbo.sp_TC_DuyetPhieu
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
               OR (v.Loai = 'TT' AND EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG h WHERE h.Id = v.Id AND h.LyDo LIKE @tim COLLATE Latin1_General_CI_AI))
               OR v.NguoiLap LIKE @tim COLLATE Latin1_General_CI_AI
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.UserName = v.NguoiLap AND ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, '') LIKE @tim COLLATE Latin1_General_CI_AI));
    END
    ELSE
        INSERT #P SELECT Loai, LoaiId, Id, NguoiLap, SoPhieu, NoiDung, SoTien, Level, IsDuyet, TruongPhongId, KeToanId, TongGiamDocId, NguoiXacNhanId, DaChi, NgayTao
        FROM dbo.vw_TC_PhieuDuyet WHERE Loai = @iLoai AND Id = @iId AND isDeleted = 0;

    -- 16/12/2026: phiếu hoàn ứng lưu nội dung ở cột LyDo (NoiDung luôn trống) → trước đây danh sách, hộp duyệt, tìm kiếm không thấy nội dung người lập ghi
    UPDATE p SET NoiDung = tt.LyDo FROM #P p JOIN dbo.DM_QUANLYTHANHTOANTAMUNG tt ON tt.Id = p.Id WHERE p.Loai = 'TT' AND NULLIF(p.NoiDung, N'') IS NULL;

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
        DECLARE @nguoiChi BIT = dbo.fn_TC_LaNguoiChi(@iUser);   -- tc_denghichi_dachi_16-12.sql (chạy trước tệp này)
        -- 16/12/2026 «Đề nghị chi»: thêm dự án, ngày phiếu, số tiền thật sự đề nghị chi (hoàn ứng = thực chi − đã tạm ứng), tạm ứng đã hoàn ứng chưa
        SELECT TOP (1000) k.*, v.DuAnId, v.NgayPhieu, da.MaDuAn, da.TenDuAn,
               TienDeNghi = CASE WHEN k.Loai = 'TT' THEN CAST(ISNULL(tt.SoTienThanhToanTamUngDeNghi, 0) AS DECIMAL(18, 0)) ELSE k.SoTien END,
               TienTamUngTruoc = CAST(tt.SoTienTamUngKyTruoc AS DECIMAL(18, 0)), TienHoanLai = CAST(tt.SoTienThanhToanTamUngThua AS DECIMAL(18, 0)),
               LyDoTamUng = (SELECT u.LyDo FROM dbo.DM_QUANLYTAMUNG u WHERE u.Id = tt.TamUngId),
               DaHoanUng = CAST(CASE WHEN k.Loai = 'TU' AND EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG h WHERE h.TamUngId = k.Id AND ISNULL(h.isDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT),
               -- 16/12/2026: kế toán / ceo đánh dấu đã chi, bỏ đánh dấu (sp_TC_DanhDauChi kiểm lại khi ghi)
               DuocChi = CAST(CASE WHEN k.Buoc IN ('DADUYET', 'DACHI') AND @nguoiChi = 1 THEN 1 ELSE 0 END AS BIT)
        FROM #KQ k
        JOIN dbo.vw_TC_PhieuDuyet v ON v.Loai = k.Loai AND v.Id = k.Id
        LEFT JOIN dbo.DM_QUANLYTHANHTOANTAMUNG tt ON k.Loai = 'TT' AND tt.Id = k.Id
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
        WHERE @iBuoc IS NULL
           OR (@iBuoc = 'CHO_TOI' AND LaToi = 1)
           OR (@iBuoc = 'DANGCHO' AND Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY'))
           OR Buoc = @iBuoc
        ORDER BY CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN 0 ELSE 1 END,
                 CASE WHEN Buoc IN ('CHO_TP', 'CHO_KT', 'CHO_CEO', 'DANGXULY') THEN SoGioCho END DESC, k.NgayTao DESC;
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

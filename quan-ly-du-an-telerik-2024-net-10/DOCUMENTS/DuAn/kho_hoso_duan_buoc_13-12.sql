/* ============================================================================
   KHO HỒ SƠ DỰ ÁN — BƯỚC THỰC HIỆN + XẾP TÀI LIỆU CÔNG VIỆC THEO TÊN TỆP — 13/12/2026
   Chủ dự án 13/12: «lọc ra không đúng», «các tài liệu liên quan đến dự án trong DUAN_QUANLYCONGVIEC đính kèm file nhiều lắm — truy lục lại»,
   «các công việc có nằm trong các bước thực hiện».
   1) sp_DUAN_KhoHS lệnh 'doc' thêm bảng 5: công việc → bước thực hiện (DM_GIAIDOANDUAN qua DUAN_QUANLYCONGVIEC.GiaiDoanId)
      + công việc trong giai đoạn (DM_CONGVIECTRONGGIAIDOAN); JSON TatCa=1 (khi @XemTatCa=1) = mọi dự án. FE lọc «Bước thực hiện».
   2) Luật tự xếp «*~từ» (mọi nguồn, xét theo TÊN TỆP, khớp trọn từ — FE sb-khohs.js 13/12): trước đây mọi tệp công việc
      (VIEC) rơi vào «2. Tài liệu kỹ thuật» bất kể tên (hợp đồng, quyết định, biên bản…). Chỉ thêm khi danh mục chưa có luật «*~»;
      admin vẫn sửa ở «Danh mục hồ sơ (cấu hình)». Không đổi tệp nào, không đổi danh mục người dùng đã chọn tay.
   Idempotent. Sao lưu cột TuXep: _bk_DUAN_KHOHS_DANHMUC_buoc_20261213. Phục hồi: cuối tệp.
   ĐÃ CHẠY: DEV ✓ 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 sp_DUAN_KhoHS DEV = PROD E3F1BFE2; 6 danh mục có luật «*~»; sao lưu 12 dòng)
   ============================================================================ */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_DUAN_KHOHS_DANHMUC_buoc_20261213') IS NULL
    SELECT Id, Ten, TuXep, GETDATE() AS NgaySaoLuu INTO dbo._bk_DUAN_KHOHS_DANHMUC_buoc_20261213 FROM dbo.DUAN_KHOHS_DANHMUC;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KhoHS
    @Lenh varchar(20), @Json nvarchar(max) = NULL, @Nguoi nvarchar(256) = NULL, @XemTatCa bit = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @Json = ISNULL(NULLIF(@Json, ''), '{}');
    DECLARE @DuAnId uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@Json, '$.DuAnId'));
    DECLARE @Lo uniqueidentifier = NEWID();

    -- dự án người dùng được thấy trong kho
    IF @Lenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) AS Id, d.MaDuAn, d.TenDuAn,
               SoTepPhanLoai = (SELECT COUNT(*) FROM dbo.DUAN_KHOHS_TEP t WHERE t.DuAnId = d.Id)
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND (@XemTatCa = 1
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = d.NguoiChuTriId AND t.UserName = @Nguoi)
               OR ISNULL(dbo.fn_DUAN_PhanCong_Quyen(@Nguoi, d.Id), 0) > 0
               OR (CAST(ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@Nguoi, d.Id), 0) AS int) & 1) = 1)
        ORDER BY d.NgayTao DESC;
        RETURN;
    END

    -- danh mục + thông tin lưu trữ của dự án
    IF @Lenh = 'doc'
    BEGIN
        SELECT CAST(Id AS varchar(36)) AS Id, CAST(ChaId AS varchar(36)) AS ChaId, Ma, Ten, ThuTu, Nhom, TuXep
        FROM dbo.DUAN_KHOHS_DANHMUC WHERE IsDeleted = 0 ORDER BY ThuTu, Ten;
        SELECT t.Nguon, CAST(t.TepId AS varchar(36)) AS TepId, CAST(t.DanhMucId AS varchar(36)) AS DanhMucId, t.LoaiHoSo, t.SoHieu,
               CONVERT(varchar(10), t.NgayBanHanh, 23) AS NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu, t.NguoiSua, t.NgaySua
        FROM dbo.DUAN_KHOHS_TEP t WHERE t.DuAnId = @DuAnId;
        SELECT CAST(d.Id AS varchar(36)) AS Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId;
        -- bảng 4 (chủ dự án 13/12 «hồ sơ đã có sẵn, đồng bộ nâng cấp từ đó»): thông tin GỐC đọc thẳng từ chứng từ sẵn có
        -- (không chép, luôn khớp nguồn) — số hiệu, ngày ban hành, loại hồ sơ, đã duyệt. Thông tin lưu ở kho (bảng 2) ghi đè khi có.
        SELECT g.Nguon, CAST(g.TepId AS varchar(36)) AS TepId, NULLIF(LTRIM(RTRIM(g.SoHieu)), N'') AS SoHieu,
               CONVERT(varchar(10), g.Ngay, 23) AS NgayBanHanh, NULLIF(LTRIM(RTRIM(g.LoaiHoSo)), N'') AS LoaiHoSo, g.DaDuyet, g.TrangThai
        FROM (
            -- Hồ sơ dự án: theo dõi giấy tờ sẵn có (Xem dự án › tab Hồ sơ — DUAN_HOSO_THEODOI, khoá giấy tờ = BieuMauId) + loại hồ sơ cũ
            SELECT 'HOSO' AS Nguon, t.Id AS TepId, CAST(td.SoVanBan AS nvarchar(100)) AS SoHieu, CAST(td.NgayVanBan AS date) AS Ngay,
                   CAST(LEFT(COALESCE(NULLIF(td.LoaiHoSo, N''), l.TenGoi), 100) AS nvarchar(100)) AS LoaiHoSo,
                   CAST(CASE WHEN td.TrangThai = 'HT' THEN 1 END AS bit) AS DaDuyet,
                   CAST(CASE td.TrangThai WHEN 'HT' THEN 'DADUYET' WHEN 'CD' THEN 'DUTHAO' WHEN 'DTH' THEN 'DANGSOAN' WHEN 'CBS' THEN 'DANGSOAN' END AS varchar(20)) AS TrangThai
            FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t JOIN dbo.DUAN_HOSODUAN h ON h.Id = t.LienKetId AND h.IsDeleted = 0 AND h.DuAnId = @DuAnId
            LEFT JOIN dbo.DM_LOAIHOSO l ON l.Id = h.LoaiHoSoId AND l.MaLoaiHoSo <> 'KHOHS'
            OUTER APPLY (SELECT TOP 1 x.SoVanBan, x.NgayVanBan, x.LoaiHoSo, x.TrangThai FROM dbo.DUAN_HOSO_THEODOI x
                         WHERE x.DuAnId = h.DuAnId AND t.BieuMauId IS NOT NULL AND t.BieuMauId <> '00000000-0000-0000-0000-000000000000'
                           AND TRY_CONVERT(uniqueidentifier, x.KhoaMuc) = t.BieuMauId) td
            UNION ALL
            SELECT 'VANBAN', t.Id, v.SoVanBan, CAST(COALESCE(v.NgayPhatHanh, v.NgayNhan) AS date), lv.TenGoi, NULL, NULL
            FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t JOIN dbo.DUAN_QUANLYVANBAN v ON v.Id = t.LienKetQLVBId AND v.isDeleted = 0 AND v.DuAnId = @DuAnId
            LEFT JOIN dbo.DM_LOAIVANBAN lv ON lv.Id = v.LoaiVanBanId
            UNION ALL
            SELECT 'PHIEUCHI', t.Id, p.SoPhieu, CAST(p.NgayChungTu AS date), N'Phiếu chi', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.TAICHINH_QUANLYCHI_DINHKEM t JOIN dbo.TAICHINH_QUANLYCHI p ON p.Id = t.QuanLyChiId AND p.IsDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'PHIEUTHU', t.Id, COALESCE(p.SoPhieu, p.SoHopDong), CAST(COALESCE(p.NgayChungTu, p.NgayKy) AS date), N'Phiếu thu', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.TAICHINH_QUANLYTHU_DINHKEM t JOIN dbo.TAICHINH_QUANLYTHU p ON p.Id = t.QuanLyThuId AND p.IsDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'TAMUNG', t.Id, p.SoTamUng, CAST(p.NgayTamUng AS date), N'Tạm ứng', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.QUANLYTAMUNG_DINHKEM t JOIN dbo.DM_QUANLYTAMUNG p ON p.Id = t.QuanLyTamUngId AND p.isDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'TTTAMUNG', t.Id, p.SoThanhToanTamUng, CAST(p.NgayThanhToanTamUng AS date), N'Thanh toán tạm ứng', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.QUANLYTHANHTOANTAMUNG_DINHKEM t JOIN dbo.DM_QUANLYTHANHTOANTAMUNG p ON p.Id = t.QuanLyThanhToanTamUngId AND p.isDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'DENGHI', t.Id, NULL, CAST(p.NgayDeNghi AS date), N'Đề nghị thanh toán', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.QUANLYDENGHITHANHTOAN_DINHKEM t JOIN dbo.DM_QUANLYDENGHITHANHTOAN p ON p.Id = t.QuanLyDeNghiThanhToanId AND p.isDeleted = 0 AND p.DuAnId = @DuAnId
            UNION ALL
            SELECT 'DEXUAT', t.Id, p.SoDeXuat, CAST(p.NgayDeXuat AS date), N'Đề xuất mua hàng', p.IsDuyet, CASE WHEN p.IsDuyet = 1 THEN 'DADUYET' END
            FROM dbo.DM_DEXUATMUAHANG_DINHKEM t JOIN dbo.DM_DEXUATMUAHANG p ON p.Id = t.DeXuatId AND p.IsDeleted = 0 AND p.DuAnId = @DuAnId
        ) g;
        -- bảng 5 (13/12 chủ dự án «các công việc nằm trong các bước thực hiện»): công việc → bước thực hiện (giai đoạn dự án)
        -- + công việc trong giai đoạn, để lọc / nhóm tài liệu công việc theo bước. JSON TatCa=1 (chỉ khi @XemTatCa=1): mọi dự án.
        SELECT CAST(v.Id AS varchar(36)) AS ViecId, CAST(v.DuAnId AS varchar(36)) AS DuAnId,
               CAST(gd.Id AS varchar(36)) AS GiaiDoanId, gd.TenGoi AS GiaiDoan, ISNULL(gd.Sort, 999) AS GiaiDoanThuTu,
               cg.TenGoi AS CongViecGiaiDoan
        FROM dbo.DUAN_QUANLYCONGVIEC v
        LEFT JOIN dbo.DM_GIAIDOANDUAN gd ON gd.Id = v.GiaiDoanId AND ISNULL(gd.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CONGVIECTRONGGIAIDOAN cg ON cg.Id = v.CongViecGiaiDoanId AND ISNULL(cg.IsDeleted, 0) = 0
        WHERE v.IsDeleted = 0 AND (gd.Id IS NOT NULL OR cg.Id IS NOT NULL)
          AND (v.DuAnId = @DuAnId OR (@XemTatCa = 1 AND JSON_VALUE(@Json, '$.TatCa') = '1'));
        RETURN;
    END

    -- lưu thông tin lưu trữ (một hoặc nhiều tệp — hàng loạt): {DuAnId, LyDo, Teps:[{Nguon,TepId,DanhMucId,LoaiHoSo,SoHieu,NgayBanHanh,TrangThai,QuanTrong,GhiChu}]}
    IF @Lenh = 'luu'
    BEGIN
        IF @DuAnId IS NULL THROW 51901, N'Chưa chọn dự án.', 1;
        DECLARE @m TABLE (Nguon varchar(20), TepId uniqueidentifier, DanhMucId uniqueidentifier, LoaiHoSo nvarchar(100), SoHieu nvarchar(100),
                          NgayBanHanh date, TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000));
        INSERT @m
        SELECT UPPER(LEFT(j.Nguon, 20)), TRY_CONVERT(uniqueidentifier, j.TepId), TRY_CONVERT(uniqueidentifier, NULLIF(j.DanhMucId, '')),
               NULLIF(LTRIM(RTRIM(j.LoaiHoSo)), ''), NULLIF(LTRIM(RTRIM(j.SoHieu)), ''), TRY_CONVERT(date, NULLIF(j.NgayBanHanh, '')),
               CASE WHEN j.TrangThai IN ('DUTHAO', 'DANGSOAN', 'DADUYET', 'HETHIEULUC') THEN j.TrangThai END, ISNULL(j.QuanTrong, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), '')
        FROM OPENJSON(@Json, '$.Teps') WITH (Nguon varchar(20), TepId varchar(36), DanhMucId varchar(36), LoaiHoSo nvarchar(100), SoHieu nvarchar(100),
             NgayBanHanh varchar(10), TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000)) j;
        DELETE @m WHERE TepId IS NULL OR ISNULL(Nguon, '') = '';
        IF NOT EXISTS (SELECT 1 FROM @m) THROW 51902, N'Không có tệp nào để lưu.', 1;
        IF EXISTS (SELECT 1 FROM @m m WHERE m.DanhMucId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC d WHERE d.Id = m.DanhMucId AND d.IsDeleted = 0))
            THROW 51903, N'Danh mục hồ sơ không còn — tải lại trang.', 1;
        -- tệp đã gắn dự án khác (cùng khoá) → không ghi đè
        IF EXISTS (SELECT 1 FROM @m m JOIN dbo.DUAN_KHOHS_TEP t ON t.Nguon = m.Nguon AND t.TepId = m.TepId WHERE t.DuAnId <> @DuAnId)
            THROW 51904, N'Có tệp đang được phân loại ở dự án khác.', 1;
        BEGIN TRAN;
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        SELECT @Lo, 'TEP', @DuAnId, m.Nguon + '|' + CAST(m.TepId AS varchar(36)), CASE WHEN (SELECT COUNT(*) FROM @m) > 1 THEN N'Sửa hàng loạt' ELSE N'Sửa' END,
               (SELECT t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FROM dbo.DUAN_KHOHS_TEP t WHERE t.Nguon = m.Nguon AND t.TepId = m.TepId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT m.DanhMucId, m.LoaiHoSo, m.SoHieu, m.NgayBanHanh, m.TrangThai, m.QuanTrong, m.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi
        FROM @m m;
        UPDATE t SET DanhMucId = m.DanhMucId, LoaiHoSo = m.LoaiHoSo, SoHieu = m.SoHieu, NgayBanHanh = m.NgayBanHanh, TrangThai = m.TrangThai,
                     QuanTrong = m.QuanTrong, GhiChu = m.GhiChu, NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DUAN_KHOHS_TEP t JOIN @m m ON m.Nguon = t.Nguon AND m.TepId = t.TepId;
        INSERT dbo.DUAN_KHOHS_TEP (DuAnId, Nguon, TepId, DanhMucId, LoaiHoSo, SoHieu, NgayBanHanh, TrangThai, QuanTrong, GhiChu, NguoiTao, NgaySua, NguoiSua)
        SELECT @DuAnId, m.Nguon, m.TepId, m.DanhMucId, m.LoaiHoSo, m.SoHieu, m.NgayBanHanh, m.TrangThai, m.QuanTrong, m.GhiChu, @Nguoi, GETDATE(), @Nguoi
        FROM @m m WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_TEP t WHERE t.Nguon = m.Nguon AND t.TepId = m.TepId);
        COMMIT;
        SELECT CAST(@Lo AS varchar(36)) AS Lo, (SELECT COUNT(*) FROM @m) AS SoTep;
        RETURN;
    END

    -- lịch sử: {Nguon, TepId} một tệp · {DuAnId} các lô của dự án (50 gần nhất)
    IF @Lenh = 'ls'
    BEGIN
        DECLARE @Khoa nvarchar(80) = JSON_VALUE(@Json, '$.Nguon') + '|' + JSON_VALUE(@Json, '$.TepId');
        IF @Khoa IS NOT NULL
            SELECT CAST(Lo AS varchar(36)) AS Lo, ThaoTac, Truoc, Sau, Nguoi, Luc, DaPhucHoi FROM dbo.DUAN_KHOHS_LS WHERE Khoa = @Khoa ORDER BY Luc DESC, Id DESC;
        ELSE
            SELECT TOP 50 CAST(Lo AS varchar(36)) AS Lo, MIN(ThaoTac) AS ThaoTac, COUNT(*) AS SoTep, MIN(Nguoi) AS Nguoi, MIN(Luc) AS Luc, MIN(CAST(DaPhucHoi AS int)) AS DaPhucHoi
            FROM dbo.DUAN_KHOHS_LS WHERE DuAnId = @DuAnId AND Bang = 'TEP' GROUP BY Lo ORDER BY MIN(Luc) DESC;
        RETURN;
    END

    -- phục hồi một lô sửa thông tin tệp (trả về trạng thái trước lô; lô thêm tệp không phục hồi ở đây — xoá tệp dùng thùng rác hồ sơ sẵn có)
    IF @Lenh = 'phuchoi'
    BEGIN
        DECLARE @LoPH uniqueidentifier = TRY_CONVERT(uniqueidentifier, JSON_VALUE(@Json, '$.Lo'));
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_LS WHERE Lo = @LoPH AND Bang = 'TEP' AND DaPhucHoi = 0 AND ThaoTac <> N'Thêm tệp')
            THROW 51905, N'Lô không còn để phục hồi.', 1;
        BEGIN TRAN;
        DECLARE @r TABLE (Khoa nvarchar(80), DuAnId uniqueidentifier, Truoc nvarchar(max));
        INSERT @r SELECT Khoa, DuAnId, Truoc FROM dbo.DUAN_KHOHS_LS WHERE Lo = @LoPH AND Bang = 'TEP';
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        SELECT @Lo, 'TEP', r.DuAnId, r.Khoa, N'Phục hồi',
               (SELECT t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FROM dbo.DUAN_KHOHS_TEP t
                WHERE t.Nguon + '|' + CAST(t.TepId AS varchar(36)) = r.Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), r.Truoc, @Nguoi
        FROM @r r;
        DELETE t FROM dbo.DUAN_KHOHS_TEP t JOIN @r r ON t.Nguon + '|' + CAST(t.TepId AS varchar(36)) = r.Khoa WHERE r.Truoc IS NULL;
        UPDATE t SET DanhMucId = TRY_CONVERT(uniqueidentifier, JSON_VALUE(r.Truoc, '$.DanhMucId')), LoaiHoSo = JSON_VALUE(r.Truoc, '$.LoaiHoSo'),
                     SoHieu = JSON_VALUE(r.Truoc, '$.SoHieu'), NgayBanHanh = TRY_CONVERT(date, JSON_VALUE(r.Truoc, '$.NgayBanHanh')),
                     TrangThai = JSON_VALUE(r.Truoc, '$.TrangThai'), QuanTrong = ISNULL(TRY_CONVERT(bit, JSON_VALUE(r.Truoc, '$.QuanTrong')), 0),
                     GhiChu = JSON_VALUE(r.Truoc, '$.GhiChu'), NgaySua = GETDATE(), NguoiSua = @Nguoi
        FROM dbo.DUAN_KHOHS_TEP t JOIN @r r ON t.Nguon + '|' + CAST(t.TepId AS varchar(36)) = r.Khoa WHERE r.Truoc IS NOT NULL;
        UPDATE dbo.DUAN_KHOHS_LS SET DaPhucHoi = 1 WHERE Lo = @LoPH;
        COMMIT;
        SELECT CAST(@Lo AS varchar(36)) AS Lo, (SELECT COUNT(*) FROM @r) AS SoTep;
        RETURN;
    END

    -- danh mục: thêm / sửa / xoá mềm {Id?, ChaId?, Ten, ThuTu, Nhom, TuXep, Xoa}
    IF @Lenh = 'dm-luu'
    BEGIN
        DECLARE @Id uniqueidentifier = TRY_CONVERT(uniqueidentifier, NULLIF(JSON_VALUE(@Json, '$.Id'), '')),
                @Cha uniqueidentifier = TRY_CONVERT(uniqueidentifier, NULLIF(JSON_VALUE(@Json, '$.ChaId'), '')),
                @Ten nvarchar(200) = LTRIM(RTRIM(JSON_VALUE(@Json, '$.Ten'))), @ThuTu int = ISNULL(TRY_CONVERT(int, JSON_VALUE(@Json, '$.ThuTu')), 0),
                @Nhom varchar(20) = NULLIF(JSON_VALUE(@Json, '$.Nhom'), ''), @TuXep nvarchar(500) = NULLIF(JSON_VALUE(@Json, '$.TuXep'), ''),
                @Xoa bit = ISNULL(TRY_CONVERT(bit, JSON_VALUE(@Json, '$.Xoa')), 0);
        IF @Xoa = 0 AND ISNULL(@Ten, '') = '' THROW 51906, N'Nhập tên danh mục.', 1;
        IF @Cha IS NOT NULL AND (@Cha = @Id OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Cha AND IsDeleted = 0)) THROW 51907, N'Danh mục cha không hợp lệ.', 1;
        IF @Xoa = 1 AND EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC WHERE ChaId = @Id AND IsDeleted = 0) THROW 51908, N'Danh mục còn danh mục con — xoá con trước.', 1;
        BEGIN TRAN;
        DECLARE @Truoc nvarchar(max) = (SELECT ChaId, Ten, ThuTu, Nhom, TuXep, IsDeleted FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Id)
        BEGIN
            SET @Id = ISNULL(@Id, NEWID());
            INSERT dbo.DUAN_KHOHS_DANHMUC (Id, ChaId, Ten, ThuTu, Nhom, TuXep, NguoiTao) VALUES (@Id, @Cha, @Ten, @ThuTu, @Nhom, @TuXep, @Nguoi);
        END
        ELSE IF @Xoa = 1
        BEGIN
            UPDATE dbo.DUAN_KHOHS_DANHMUC SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
            -- tệp đang ở danh mục này trở về «tự xếp» (có lịch sử để phục hồi)
            INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
            SELECT @Lo, 'TEP', t.DuAnId, t.Nguon + '|' + CAST(t.TepId AS varchar(36)), N'Xoá danh mục',
                   (SELECT t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT NULL AS DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi
            FROM dbo.DUAN_KHOHS_TEP t WHERE t.DanhMucId = @Id;
            UPDATE dbo.DUAN_KHOHS_TEP SET DanhMucId = NULL, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE DanhMucId = @Id;
        END
        ELSE
            UPDATE dbo.DUAN_KHOHS_DANHMUC SET ChaId = @Cha, Ten = @Ten, ThuTu = @ThuTu, Nhom = @Nhom, TuXep = @TuXep, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id;
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        VALUES (@Lo, 'DANHMUC', NULL, CAST(@Id AS varchar(36)), CASE WHEN @Xoa = 1 THEN N'Xoá danh mục' WHEN @Truoc IS NULL THEN N'Thêm danh mục' ELSE N'Sửa danh mục' END,
                @Truoc, (SELECT ChaId, Ten, ThuTu, Nhom, TuXep, IsDeleted FROM dbo.DUAN_KHOHS_DANHMUC WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi);
        COMMIT;
        SELECT CAST(@Id AS varchar(36)) AS Id;
        RETURN;
    END

    -- thêm tệp (BE đã chuyển tệp khỏi thư mục tạm): {DuAnId, Teps:[{Id,TenFile,TenMoRong,DoLon,Url, DanhMucId,LoaiHoSo,SoHieu,NgayBanHanh,TrangThai,QuanTrong,GhiChu}]}
    -- → bảng Hồ sơ dự án sẵn có (DUAN_HOSODUAN loại «Kho hồ sơ dự án» + _TEPDINHKEM) + thông tin lưu trữ
    IF @Lenh = 'them'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51909, N'Không tìm thấy dự án.', 1;
        DECLARE @Loai uniqueidentifier = 'B7E1C0DE-4B1A-4E5F-9C3D-130C2026AA01', @HoSo uniqueidentifier;
        DECLARE @t TABLE (Id uniqueidentifier, TenFile nvarchar(500), TenMoRong nvarchar(50), DoLon float, Url nvarchar(1000), DanhMucId uniqueidentifier,
                          LoaiHoSo nvarchar(100), SoHieu nvarchar(100), NgayBanHanh date, TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000));
        INSERT @t
        SELECT TRY_CONVERT(uniqueidentifier, j.Id), j.TenFile, j.TenMoRong, ISNULL(j.DoLon, 0), j.Url, TRY_CONVERT(uniqueidentifier, NULLIF(j.DanhMucId, '')),
               NULLIF(LTRIM(RTRIM(j.LoaiHoSo)), ''), NULLIF(LTRIM(RTRIM(j.SoHieu)), ''), TRY_CONVERT(date, NULLIF(j.NgayBanHanh, '')),
               CASE WHEN j.TrangThai IN ('DUTHAO', 'DANGSOAN', 'DADUYET', 'HETHIEULUC') THEN j.TrangThai END, ISNULL(j.QuanTrong, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), '')
        FROM OPENJSON(@Json, '$.Teps') WITH (Id varchar(36), TenFile nvarchar(500), TenMoRong nvarchar(50), DoLon float, Url nvarchar(1000), DanhMucId varchar(36),
             LoaiHoSo nvarchar(100), SoHieu nvarchar(100), NgayBanHanh varchar(10), TrangThai varchar(20), QuanTrong bit, GhiChu nvarchar(1000)) j;
        DELETE @t WHERE Id IS NULL OR ISNULL(Url, '') = '';
        IF NOT EXISTS (SELECT 1 FROM @t) THROW 51910, N'Chưa có tệp nào được tải lên.', 1;
        BEGIN TRAN;
        SELECT TOP 1 @HoSo = Id FROM dbo.DUAN_HOSODUAN WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @DuAnId AND LoaiHoSoId = @Loai AND IsDeleted = 0 ORDER BY NgayTao;
        IF @HoSo IS NULL
        BEGIN
            SET @HoSo = NEWID();
            INSERT dbo.DUAN_HOSODUAN (Id, DuAnId, LoaiHoSoId, NgayTao, NguoiTao, IsActived, IsDeleted, DonViId)
            SELECT @HoSo, @DuAnId, @Loai, GETDATE(), ISNULL(@Nguoi, 'he-thong'), 1, 0, d.DonViId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId;
        END
        INSERT dbo.DUAN_HOSODUAN_TEPDINHKEM (Id, LienKetId, BieuMauId, GhiChu, TenFile, TenMoRong, DoLon, Url)
        SELECT t.Id, @HoSo, '00000000-0000-0000-0000-000000000000', t.GhiChu, t.TenFile, t.TenMoRong, t.DoLon, t.Url FROM @t t;
        INSERT dbo.DUAN_KHOHS_TEP (DuAnId, Nguon, TepId, DanhMucId, LoaiHoSo, SoHieu, NgayBanHanh, TrangThai, QuanTrong, GhiChu, NguoiTao, NgaySua, NguoiSua)
        SELECT @DuAnId, 'HOSO', t.Id, t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong, t.GhiChu, @Nguoi, GETDATE(), @Nguoi FROM @t t;
        INSERT dbo.DUAN_KHOHS_LS (Lo, Bang, DuAnId, Khoa, ThaoTac, Truoc, Sau, Nguoi)
        SELECT @Lo, 'TEP', @DuAnId, 'HOSO|' + CAST(t.Id AS varchar(36)), N'Thêm tệp', NULL,
               (SELECT t.TenFile, t.TenMoRong, t.DanhMucId, t.LoaiHoSo, t.SoHieu, t.NgayBanHanh, t.TrangThai, t.QuanTrong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @Nguoi FROM @t t;
        COMMIT;
        SELECT CAST(@Lo AS varchar(36)) AS Lo, (SELECT COUNT(*) FROM @t) AS SoTep;
        RETURN;
    END

    ;THROW 51900, N'Lệnh không hợp lệ.', 1;
END

GO
UPDATE dbo.DUAN_KHOHS_DANHMUC SET TuXep = LEFT(CONCAT(TuXep, CASE WHEN ISNULL(TuXep, N'') = N'' THEN N'' ELSE N';' END, N'*~quyết định;*~qđ;*~pháp lý;*~giấy phép;*~chủ trương;*~điều lệ'), 500)
WHERE IsDeleted = 0 AND Ten = N'1. Pháp lý dự án' AND ISNULL(TuXep, N'') NOT LIKE N'%*~%';
UPDATE dbo.DUAN_KHOHS_DANHMUC SET TuXep = LEFT(CONCAT(TuXep, CASE WHEN ISNULL(TuXep, N'') = N'' THEN N'' ELSE N';' END, N'*~hợp đồng;*~hđ;*~phụ lục;*~thỏa thuận;*~thoả thuận'), 500)
WHERE IsDeleted = 0 AND Ten = N'2. Hợp đồng' AND ISNULL(TuXep, N'') NOT LIKE N'%*~%';
UPDATE dbo.DUAN_KHOHS_DANHMUC SET TuXep = LEFT(CONCAT(TuXep, CASE WHEN ISNULL(TuXep, N'') = N'' THEN N'' ELSE N';' END, N'*~thanh toán;*~tạm ứng;*~hóa đơn;*~hoá đơn;*~dự toán;*~báo giá;*~đề nghị;*~chi phí'), 500)
WHERE IsDeleted = 0 AND Ten = N'3. Tài chính - Thanh toán' AND ISNULL(TuXep, N'') NOT LIKE N'%*~%';
UPDATE dbo.DUAN_KHOHS_DANHMUC SET TuXep = LEFT(CONCAT(TuXep, CASE WHEN ISNULL(TuXep, N'') = N'' THEN N'' ELSE N';' END, N'*~nghiệm thu;*~quyết toán;*~bàn giao;*~thanh lý'), 500)
WHERE IsDeleted = 0 AND Ten = N'4. Nghiệm thu' AND ISNULL(TuXep, N'') NOT LIKE N'%*~%';
UPDATE dbo.DUAN_KHOHS_DANHMUC SET TuXep = LEFT(CONCAT(TuXep, CASE WHEN ISNULL(TuXep, N'') = N'' THEN N'' ELSE N';' END, N'*~biên bản;*~kiểm tra'), 500)
WHERE IsDeleted = 0 AND Ten = N'3. Biên bản, kiểm tra CL' AND ISNULL(TuXep, N'') NOT LIKE N'%*~%';
UPDATE dbo.DUAN_KHOHS_DANHMUC SET TuXep = LEFT(CONCAT(TuXep, CASE WHEN ISNULL(TuXep, N'') = N'' THEN N'' ELSE N';' END, N'*~quy trình;*~quy định;*~kế hoạch'), 500)
WHERE IsDeleted = 0 AND Ten = N'1. Quy trình, quy định' AND ISNULL(TuXep, N'') NOT LIKE N'%*~%';
GO
SELECT Ten, TuXep FROM dbo.DUAN_KHOHS_DANHMUC WHERE IsDeleted = 0 ORDER BY ThuTu, Ten;
GO
/* PHỤC HỒI luật tự xếp:
UPDATE d SET d.TuXep = b.TuXep FROM dbo.DUAN_KHOHS_DANHMUC d JOIN dbo._bk_DUAN_KHOHS_DANHMUC_buoc_20261213 b ON b.Id = d.Id;
   (SP: chạy lại khối CREATE OR ALTER trong kho_hoso_duan_13-12.sql bản trước — bảng 5 không ảnh hưởng FE cũ) */

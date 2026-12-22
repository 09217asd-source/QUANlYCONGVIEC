/* =====================================================================================================================
   TOÀN QUYỀN NHÓM «CHẤM CÔNG – SẢN LƯỢNG DỰ ÁN» CHO NGƯỜI QUẢN LÝ CHẤM CÔNG / ĐIỀU PHỐI DỰ ÁN / CHỦ TRÌ / hienltt (07/12/2026)
   Chủ dự án: «hienltt (xem được tất cả dự án), người được phân công theo dõi chấm công dự án, người có quyền dự án được phép full quyền
   trong nhóm chức năng này» · chốt: phân công → ĐÚNG dự án được phân công; người có quyền dự án → CẢ HAI (Điều phối mọi dự án + chủ trì
   dự án mình chủ trì) · «quyền của hienltt có thể cập nhật điều chỉnh lại trong phân quyền như những tài khoản khác» → KHÔNG gắn cứng
   tên tài khoản trong hàm: mọi thứ đi qua nhóm quyền / quyền riêng / dòng phân công chấm công (sửa / thu hồi ở màn như mọi người).
   Hai lớp quyền (giữ nguyên cơ chế):
     (1) MÀN (PHANQUYEN theo vai trò / nhóm): 7 màn gốc + 4 lối vào menu.
     (2) DỰ ÁN (CL_CHAMNHANH_QUANLY, fn_CL_CHAMNHANH_Quyen): DuAnId NULL = mọi dự án; Quyen 30 = chấm hộ + duyệt + duyệt cuối + đủ chức năng
         «Dự án của tôi» (như dòng ceo giao đủ). Người không tài khoản: duyệt cuối tự bỏ (fn).
   A. «Nhóm · Dự án – Điều phối»: 63 cả 7 màn + Xem 4 lối vào. «Nhóm · Quản lý chấm công dự án»: 63 các màn đã có (Bảng tiền công sản lượng
      KHÔNG thêm — màn cũ chọn được mọi dự án, trái phạm vi «đúng dự án được phân công»). Chỉ CỘNG bit.
   B. Phân công chấm công trực tiếp (không phải dòng uỷ quyền) còn hiệu lực → Quyen 30 (đúng dự án đã giao).
   C. Thành viên Điều phối (có hồ sơ nhân sự) → dòng phân công «tất cả dự án» Quyen 30, NguoiCap = 'he-thong:dieuphoi', ĐI THEO NHÓM (sp_CL_CHAMNHANH_DongBoDieuPhoi,
      gọi khi admin lưu / phục hồi nhóm ở Phân quyền từng người): bỏ nhóm → thu hồi, thêm lại → bật lại; thu hồi tay ở màn phân công thì giữ.
      hienltt thuộc Điều phối → mọi dự án; chủ dự án 07/12 «quyền thêm cho hienltt có thể vào chức năng phân quyền phân lại» → bỏ nhóm / hạn chế riêng ở /VaiTro.
   D. sp_CL_CHAMNHANH_DongBoChuTri: người chủ trì (DUAN_QUANLYDUAN.NguoiChuTriId, có hồ sơ) → dòng phân công dự án đó Quyen 30, NguoiCap = 'he-thong:chutri' (cột Kenh giữ nghĩa TK/QR của uỷ quyền);
      hết chủ trì → tự thu hồi; chủ trì lại → bật lại; đã bị thu hồi TAY (hoặc giao lại ở màn phân công) thì không đụng. Gọi trong sp_CL_CHAMNHANH_TaoMaThieu (mỗi lần mở danh sách
      mã / tổng quan / dự án) → chủ trì mới tự có quyền.
   E. hienltt: gỡ hạn chế riêng (sp_HT_QuyenRieng_Luu, lịch sử theo lô) ở Dữ liệu chấm công lao động + Nơi làm việc.
   Idempotent. Sao lưu: _bk_PHANQUYEN_ccsl_tq_20261207, _bk_CL_QUANLY_ccsl_tq_20261207. Phục hồi: khối cuối tệp.
   Đã chạy: DEV 07/12/2026 ✓ (PHANQUYEN sửa 10 + thêm 5; phân công nâng 3; Điều phối mọi dự án 1 (sontc — hienltt DEV chưa có NhanSuId); chủ trì DEV 0 dự án → thử trong giao dịch huỷ: cấp / hết chủ trì thu hồi / chủ trì lại bật lại / thu hồi tay giữ nguyên ✓; hienltt lô 866A0330-3669-406D-BF3A-AA5C0603B0A1; chạy lại 0; lượt 2: phạm vi Điều phối theo nhóm — thử trong giao dịch huỷ: bỏ nhóm qua sp_HT_NhomQuyen_Luu → mọi dự án 0, phục hồi lô → 15, thu hồi tay giữ nguyên ✓) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD»; PHANQUYEN sửa 10 + thêm 5; phân công nâng 4; Điều phối mọi dự án 6: caotvt, vietlq, thaoltt, sontc, hieutc, hienltt; chủ trì 103 dòng; hienltt lô D272F1A6-69C0-4EB6-B02F-3FD23F6F275B; 0 tài khoản mất quyền, 6 được nâng; chạy lại 0; md5 DEV = PROD 5/5)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoChuTri
AS
BEGIN
    SET NOCOUNT ON;
    -- chủ trì hiện tại (tài khoản có hồ sơ, không phải ceo — ceo đã toàn quyền)
    DECLARE @ct TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, PRIMARY KEY (DuAnId, NhanSuId));
    INSERT @ct SELECT DISTINCT d.Id, t.NhanSuId
    FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId AND ISNULL(t.IsDeleted, 0) = 0 AND t.NhanSuId IS NOT NULL
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(t.UserName) = 0;

    -- hết chủ trì → thu hồi dòng do hệ thống cấp
    UPDATE q SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'he-thong', LyDoThuHoi = N'Không còn chủ trì dự án'
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NguoiCap = N'he-thong:chutri' AND q.TrangThai = 1 AND NOT EXISTS (SELECT 1 FROM @ct c WHERE c.DuAnId = q.DuAnId AND c.NhanSuId = q.NhanSuId);

    -- chủ trì lại: bật lại dòng do hệ thống thu hồi
    UPDATE q SET TrangThai = 1, NgayThuHoi = NULL, NguoiThuHoi = NULL, LyDoThuHoi = NULL, NgayCap = GETDATE(), Quyen = 30
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @ct c ON c.DuAnId = q.DuAnId AND c.NhanSuId = q.NhanSuId
    WHERE q.NguoiCap = N'he-thong:chutri' AND q.TrangThai = 0 AND q.NguoiThuHoi = N'he-thong'
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY x WHERE x.NhanSuId = q.NhanSuId AND x.DuAnId = q.DuAnId AND x.TrangThai = 1 AND x.UyQuyenTuId IS NULL);
    -- chủ trì chưa có dòng hệ thống nào (kể cả đã thu hồi tay) và chưa có phân công còn hiệu lực ở dự án đó → cấp
    INSERT dbo.CL_CHAMNHANH_QUANLY (Id, NhanSuId, DuAnId, Quyen, TrangThai, GhiChu, NgayCap, NguoiCap, Cap)
    SELECT NEWID(), c.NhanSuId, c.DuAnId, 30, 1, N'Tự cấp: người chủ trì dự án được toàn quyền chấm công – sản lượng (07/12)', GETDATE(), N'he-thong:chutri', 0
    FROM @ct c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = c.NhanSuId AND q.DuAnId = c.DuAnId AND (q.NguoiCap = N'he-thong:chutri' OR (q.TrangThai = 1 AND q.UyQuyenTuId IS NULL)));
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi
AS
BEGIN
    /* 07/12: phạm vi «mọi dự án» chấm công – sản lượng đi theo nhóm «Nhóm · Dự án – Điều phối» → admin thêm / bỏ nhóm ở Phân quyền từng người là phạm vi đổi theo
       (gọi trong sp_HT_NhomQuyen_Luu / _PhucHoi và sp_CL_CHAMNHANH_TaoMaThieu). Dòng NguoiCap 'he-thong:dieuphoi': hết nhóm → thu hồi; vào lại → bật lại;
       thu hồi TAY ở màn phân công (NguoiThuHoi khác 'he-thong') thì giữ nguyên. Thu hẹp thao tác: hạn chế riêng ở Phân quyền (fn_CL_CHAMNHANH_Quyen lấy bit theo quyền hiệu lực). */
    SET NOCOUNT ON;
    DECLARE @dp UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Điều phối' AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tv TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
    IF @dp IS NOT NULL
        INSERT @tv SELECT DISTINCT t.NhanSuId FROM dbo.HT_TAIKHOAN_NHOMQUYEN h JOIN dbo.TAIKHOAN t ON t.Id = h.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0 AND t.NhanSuId IS NOT NULL
        WHERE h.VaiTroId = @dp AND dbo.fn_HT_LaCeo(t.UserName) = 0;

    UPDATE q SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'he-thong', LyDoThuHoi = N'Không còn trong nhóm Dự án – Điều phối'
    FROM dbo.CL_CHAMNHANH_QUANLY q
    WHERE q.NguoiCap = N'he-thong:dieuphoi' AND q.DuAnId IS NULL AND q.TrangThai = 1 AND NOT EXISTS (SELECT 1 FROM @tv x WHERE x.NhanSuId = q.NhanSuId);

    UPDATE q SET TrangThai = 1, NgayThuHoi = NULL, NguoiThuHoi = NULL, LyDoThuHoi = NULL, NgayCap = GETDATE(), Quyen = 30
    FROM dbo.CL_CHAMNHANH_QUANLY q JOIN @tv x ON x.NhanSuId = q.NhanSuId
    WHERE q.NguoiCap = N'he-thong:dieuphoi' AND q.DuAnId IS NULL AND q.TrangThai = 0 AND q.NguoiThuHoi = N'he-thong'
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY y WHERE y.NhanSuId = q.NhanSuId AND y.DuAnId IS NULL AND y.TrangThai = 1 AND y.UyQuyenTuId IS NULL);

    INSERT dbo.CL_CHAMNHANH_QUANLY (Id, NhanSuId, DuAnId, Quyen, TrangThai, GhiChu, NgayCap, NguoiCap, Cap)
    SELECT NEWID(), x.NhanSuId, NULL, 30, 1, N'Nhóm Dự án – Điều phối: toàn quyền chấm công – sản lượng mọi dự án (chủ dự án 07/12)', GETDATE(), N'he-thong:dieuphoi', 0
    FROM @tv x
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = x.NhanSuId AND q.DuAnId IS NULL AND (q.NguoiCap = N'he-thong:dieuphoi' OR (q.TrangThai = 1 AND q.UyQuyenTuId IS NULL)));
END
GO

/* MÃ CHUNG TỰ PHÁT SINH cho mọi dự án đang hoạt động chưa có mã (không dùng trigger trên DUAN_QUANLYDUAN — EF ghi bảng có trigger sẽ lỗi).
   Gọi khi chạy script (cấp cho dự án hiện có) và mỗi lần mở danh sách mã / tổng quan / dự án → dự án mới tạo tự có mã ngay. @iDuAnId NULL = tất cả.
   07/12: kèm đồng bộ phân công chấm công cho người chủ trì + nhóm Điều phối (sp_CL_CHAMNHANH_DongBoChuTri / _DongBoDieuPhoi) khi gọi cho tất cả dự án. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_TaoMaThieu @iDuAnId UNIQUEIDENTIFIER = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.CL_CHAMNHANH_THE (Loai, DuAnId, Token, NguoiCap)
    SELECT 'DIEM', d.Id, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), ISNULL(@iNguoi, N'tu-dong')
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (@iDuAnId IS NULL OR d.Id = @iDuAnId)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1);
    IF @iDuAnId IS NULL BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChuTri; EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi; END   -- 07/12
END
GO

-- 07/12: gán / bỏ nhóm ở Phân quyền từng người → đồng bộ phạm vi «mọi dự án» ngay (thêm 1 dòng gọi, phần còn lại y bản PROD md5 175F7581… / 0EFAAEA2…)
/* 07/12 lượt 4: gán vai trò chính / nhóm quyền cộng dồn cho MỘT HOẶC NHIỀU người (chỉ admin, lý do bắt buộc, lịch sử theo lô).
   @iTaiKhoanJson = ["<TaiKhoanId>",…]   @iVaiTroChinhId = NULL → giữ vai trò chính
   @iCheDo: DAT (nhóm = đúng @iNhomJson) · THEM (thêm các nhóm) · BO (bỏ các nhóm)     @iNhomJson = ["<VaiTroId>",…]
   Trả: 1) SoThayDoi, Lo   2) tài khoản bị đổi (Id, UserName) để FE/BE xoá bộ nhớ quyền */
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomQuyen_Luu
    @iNguoi VARCHAR(256), @iTaiKhoanJson NVARCHAR(MAX), @iVaiTroChinhId UNIQUEIDENTIFIER = NULL,
    @iCheDo VARCHAR(10) = 'DAT', @iNhomJson NVARCHAR(MAX) = N'[]', @iLyDo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID(),
            @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @cheDo VARCHAR(10) = UPPER(ISNULL(@iCheDo, 'DAT'));
    IF @nguoi <> 'admin' THROW 52160, N'Chỉ tài khoản admin được gán vai trò / nhóm quyền.', 1;
    IF @lyDo IS NULL THROW 52161, N'Nhập lý do thay đổi.', 1;
    IF @cheDo NOT IN ('DAT', 'THEM', 'BO') THROW 52162, N'Chế độ không hợp lệ.', 1;
    IF ISJSON(@iTaiKhoanJson) = 0 OR ISJSON(ISNULL(@iNhomJson, N'[]')) = 0 THROW 52163, N'Dữ liệu không hợp lệ.', 1;
    IF @iVaiTroChinhId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE Id = @iVaiTroChinhId AND ISNULL(IsDeleted, 0) = 0)
        THROW 52164, N'Vai trò chính không tồn tại.', 1;

    DECLARE @tk TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), VaiTroCu UNIQUEIDENTIFIER);
    INSERT @tk SELECT DISTINCT T.Id, T.UserName, T.VaiTroId
    FROM OPENJSON(@iTaiKhoanJson) J JOIN dbo.TAIKHOAN T ON T.Id = TRY_CAST(J.value AS UNIQUEIDENTIFIER) AND ISNULL(T.IsDeleted, 0) = 0;
    IF NOT EXISTS (SELECT 1 FROM @tk) THROW 52165, N'Chưa chọn tài khoản.', 1;
    IF EXISTS (SELECT 1 FROM @tk WHERE LOWER(UserName) = 'admin') THROW 52166, N'Tài khoản admin luôn toàn quyền — không gán vai trò / nhóm.', 1;

    DECLARE @nhom TABLE (VaiTroId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @nhom SELECT DISTINCT V.Id FROM OPENJSON(ISNULL(@iNhomJson, N'[]')) J JOIN dbo.VAITRO V ON V.Id = TRY_CAST(J.value AS UNIQUEIDENTIFIER) AND ISNULL(V.IsDeleted, 0) = 0;

    DECLARE @cu TABLE (TaiKhoanId UNIQUEIDENTIFIER, VaiTroId UNIQUEIDENTIFIER);
    INSERT @cu SELECT N.TaiKhoanId, N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN @tk K ON K.Id = N.TaiKhoanId;
    DECLARE @moi TABLE (TaiKhoanId UNIQUEIDENTIFIER, VaiTroId UNIQUEIDENTIFIER);
    INSERT @moi
    SELECT K.Id, X.VaiTroId FROM @tk K CROSS APPLY (
        SELECT VaiTroId FROM @nhom WHERE @cheDo = 'DAT'
        UNION SELECT VaiTroId FROM @cu C WHERE C.TaiKhoanId = K.Id AND @cheDo IN ('THEM', 'BO') AND (@cheDo = 'THEM' OR C.VaiTroId NOT IN (SELECT VaiTroId FROM @nhom))
        UNION SELECT VaiTroId FROM @nhom WHERE @cheDo = 'THEM') X
    WHERE X.VaiTroId <> ISNULL(ISNULL(@iVaiTroChinhId, K.VaiTroCu), '00000000-0000-0000-0000-000000000000');   -- nhóm trùng vai trò chính thì bỏ

    DECLARE @doi TABLE (TaiKhoanId UNIQUEIDENTIFIER PRIMARY KEY, VaiTroCu UNIQUEIDENTIFIER, VaiTroMoi UNIQUEIDENTIFIER, NhomCu NVARCHAR(MAX), NhomMoi NVARCHAR(MAX));
    INSERT @doi
    SELECT K.Id, K.VaiTroCu, ISNULL(@iVaiTroChinhId, K.VaiTroCu),
           (SELECT '[' + STRING_AGG('"' + CAST(C.VaiTroId AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY C.VaiTroId) + ']' FROM @cu C WHERE C.TaiKhoanId = K.Id),
           (SELECT '[' + STRING_AGG('"' + CAST(M.VaiTroId AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY M.VaiTroId) + ']' FROM @moi M WHERE M.TaiKhoanId = K.Id)
    FROM @tk K;
    DELETE FROM @doi WHERE ISNULL(CAST(VaiTroCu AS VARCHAR(36)), '') = ISNULL(CAST(VaiTroMoi AS VARCHAR(36)), '') AND ISNULL(NhomCu, '') = ISNULL(NhomMoi, '');

    IF EXISTS (SELECT 1 FROM @doi)
    BEGIN
        BEGIN TRAN;
            INSERT dbo.HT_TAIKHOAN_NHOMQUYEN_LS (Lo, TaiKhoanId, VaiTroCu, VaiTroMoi, NhomCu, NhomMoi, LyDo, Nguoi)
            SELECT @lo, TaiKhoanId, VaiTroCu, VaiTroMoi, NhomCu, NhomMoi, @lyDo, @nguoi FROM @doi;
            UPDATE T SET VaiTroId = D.VaiTroMoi, NgaySua = GETDATE(), NguoiSua = @nguoi
            FROM dbo.TAIKHOAN T JOIN @doi D ON D.TaiKhoanId = T.Id WHERE ISNULL(CAST(D.VaiTroCu AS VARCHAR(36)), '') <> ISNULL(CAST(D.VaiTroMoi AS VARCHAR(36)), '');
            DELETE N FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN @doi D ON D.TaiKhoanId = N.TaiKhoanId;
            INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua) SELECT M.TaiKhoanId, M.VaiTroId, @nguoi FROM @moi M JOIN @doi D ON D.TaiKhoanId = M.TaiKhoanId;
        COMMIT;
    END
    IF EXISTS (SELECT 1 FROM @doi) BEGIN TRY IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi') IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi; END TRY BEGIN CATCH END CATCH;   -- 07/12: phạm vi «mọi dự án» chấm công theo nhóm Dự án – Điều phối
    SELECT (SELECT COUNT(*) FROM @doi) SoThayDoi, CASE WHEN EXISTS (SELECT 1 FROM @doi) THEN CAST(@lo AS VARCHAR(36)) END Lo;
    SELECT CAST(K.Id AS VARCHAR(36)) Id, K.UserName FROM @tk K JOIN @doi D ON D.TaiKhoanId = K.Id;
END
GO

/* 07/12 lượt 4: phục hồi một lô gán vai trò / nhóm (chỉ dòng còn đúng trạng thái sau lô đó) — chỉ admin */
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomQuyen_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF @nguoi <> 'admin' THROW 52167, N'Chỉ tài khoản admin được phục hồi.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS WHERE Lo = @iLo AND DaPhucHoi = 0) THROW 52168, N'Lô không tồn tại hoặc đã phục hồi.', 1;
    DECLARE @tra TABLE (LsId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, VaiTroCu UNIQUEIDENTIFIER, NhomCu NVARCHAR(MAX), Duoc BIT);
    INSERT @tra
    SELECT L.Id, L.TaiKhoanId, L.VaiTroCu, L.NhomCu,
           CASE WHEN ISNULL(CAST(T.VaiTroId AS VARCHAR(36)), '') = ISNULL(CAST(L.VaiTroMoi AS VARCHAR(36)), '')
                 AND ISNULL((SELECT '[' + STRING_AGG('"' + CAST(N.VaiTroId AS VARCHAR(36)) + '"', ',') WITHIN GROUP (ORDER BY N.VaiTroId) + ']'
                             FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = L.TaiKhoanId), '') = ISNULL(L.NhomMoi, '') THEN 1 ELSE 0 END
    FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS L JOIN dbo.TAIKHOAN T ON T.Id = L.TaiKhoanId
    WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;
    BEGIN TRAN;
        UPDATE T SET VaiTroId = R.VaiTroCu, NgaySua = GETDATE(), NguoiSua = @nguoi
        FROM dbo.TAIKHOAN T JOIN @tra R ON R.TaiKhoanId = T.Id WHERE R.Duoc = 1;
        DELETE N FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN @tra R ON R.TaiKhoanId = N.TaiKhoanId WHERE R.Duoc = 1;
        INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua)
        SELECT R.TaiKhoanId, TRY_CAST(J.value AS UNIQUEIDENTIFIER), @nguoi FROM @tra R CROSS APPLY OPENJSON(ISNULL(R.NhomCu, N'[]')) J
        WHERE R.Duoc = 1 AND TRY_CAST(J.value AS UNIQUEIDENTIFIER) IS NOT NULL;
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE()
        FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS L JOIN @tra R ON R.LsId = L.Id WHERE R.Duoc = 1;
    COMMIT;
    BEGIN TRY IF OBJECT_ID('dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi') IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi; END TRY BEGIN CATCH END CATCH;   -- 07/12: phạm vi «mọi dự án» chấm công theo nhóm Dự án – Điều phối
    SELECT (SELECT COUNT(*) FROM @tra WHERE Duoc = 1) DaPhucHoi, (SELECT COUNT(*) FROM @tra WHERE Duoc = 0) BoQua;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T JOIN @tra R ON R.TaiKhoanId = T.Id WHERE R.Duoc = 1;
END
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @c TABLE (C VARCHAR(100) PRIMARY KEY, Goc BIT);
INSERT @c VALUES ('nhansuchinhlycontroller',1),('chamcongnhansuchinhlycontroller',1),('bangcongcontroller',1),('bangluongchinhlycontroller',1),
 ('chamcongchinhlycontroller',1),('noilamviecchinhlycontroller',1),('congvieccontroller',1),
 ('chamcongchinhly_menuduancuatoicontroller',0),('chamcongchinhly_menuchamnhanhcontroller',0),('chamcongnhansuchinhly_menusanluongnhanhcontroller',0),('chamcongnhansuchinhly_menusochamcongcontroller',0);
DELETE @c WHERE C NOT IN (SELECT ControllerName FROM dbo.SYS_MENU WHERE IsActived = 1);
DECLARE @dp UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Điều phối' AND ISNULL(IsDeleted, 0) = 0);
DECLARE @ql UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Quản lý chấm công dự án' AND ISNULL(IsDeleted, 0) = 0);
IF @dp IS NULL OR @ql IS NULL THROW 50001, N'Thiếu nhóm «Dự án – Điều phối» hoặc «Quản lý chấm công dự án».', 1;
-- mã đích: Điều phối 63 mọi màn; QL chấm công 63 các màn đã có dòng (trừ Bảng tiền công); lối vào menu chỉ Xem
DECLARE @dich TABLE (VaiTroId UNIQUEIDENTIFIER, C VARCHAR(100), Ma INT, PRIMARY KEY (VaiTroId, C));
INSERT @dich SELECT @dp, C, CASE WHEN Goc = 1 THEN 63 ELSE 1 END FROM @c;
INSERT @dich SELECT @ql, c.C, CASE WHEN c.Goc = 1 THEN 63 ELSE 1 END FROM @c c
WHERE c.C <> 'bangluongchinhlycontroller'
  AND (c.Goc = 0 OR EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @ql AND p.ControllerName = c.C));

DECLARE @pq1 INT, @pq2 INT, @b INT, @dpn INT;
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_PHANQUYEN_ccsl_tq_20261207') IS NULL
        SELECT p.*, NgaySaoLuu = GETDATE() INTO dbo._bk_PHANQUYEN_ccsl_tq_20261207 FROM dbo.PHANQUYEN p JOIN @dich d ON d.VaiTroId = p.VaiTroId AND d.C = p.ControllerName;
    IF OBJECT_ID('dbo._bk_CL_QUANLY_ccsl_tq_20261207') IS NULL
        SELECT q.*, NgaySaoLuu = GETDATE() INTO dbo._bk_CL_QUANLY_ccsl_tq_20261207 FROM dbo.CL_CHAMNHANH_QUANLY q;

    -- A. quyền màn (chỉ cộng bit)
    UPDATE p SET IsXem = ISNULL(p.IsXem,0) | CAST(d.Ma & 1 AS BIT), IsThem = ISNULL(p.IsThem,0) | CAST(d.Ma & 2 AS BIT), IsCapNhat = ISNULL(p.IsCapNhat,0) | CAST(d.Ma & 4 AS BIT),
                 IsXoa = ISNULL(p.IsXoa,0) | CAST(d.Ma & 8 AS BIT), IsDuyet = ISNULL(p.IsDuyet,0) | CAST(d.Ma & 16 AS BIT), IsThongKe = ISNULL(p.IsThongKe,0) | CAST(d.Ma & 32 AS BIT)
    FROM dbo.PHANQUYEN p JOIN @dich d ON d.VaiTroId = p.VaiTroId AND d.C = p.ControllerName
    WHERE (ISNULL(CAST(p.IsXem AS INT),0) + 2 * ISNULL(CAST(p.IsThem AS INT),0) + 4 * ISNULL(CAST(p.IsCapNhat AS INT),0) + 8 * ISNULL(CAST(p.IsXoa AS INT),0) + 16 * ISNULL(CAST(p.IsDuyet AS INT),0) + 32 * ISNULL(CAST(p.IsThongKe AS INT),0)) & d.Ma <> d.Ma;
    SET @pq1 = @@ROWCOUNT;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), d.VaiTroId, d.C, CAST(d.Ma & 1 AS BIT), CAST(d.Ma & 2 AS BIT), CAST(d.Ma & 4 AS BIT), CAST(d.Ma & 8 AS BIT), CAST(d.Ma & 16 AS BIT), CAST(d.Ma & 32 AS BIT)
    FROM @dich d WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = d.VaiTroId AND p.ControllerName = d.C);
    SET @pq2 = @@ROWCOUNT;

    -- B. phân công trực tiếp còn hiệu lực → đủ quyền ở đúng dự án đã giao
    UPDATE dbo.CL_CHAMNHANH_QUANLY SET Quyen = Quyen | 30 WHERE TrangThai = 1 AND UyQuyenTuId IS NULL AND Quyen & 30 <> 30;
    SET @b = @@ROWCOUNT;

    SET @dpn = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE NguoiCap = N'he-thong:dieuphoi' AND TrangThai = 1);
COMMIT;

-- C + D. Điều phối mọi dự án (theo nhóm) + chủ trì
EXEC dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi;
EXEC dbo.sp_CL_CHAMNHANH_DongBoChuTri;
SET @dpn = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE NguoiCap = N'he-thong:dieuphoi' AND TrangThai = 1) - @dpn;

-- E. hienltt: gỡ hạn chế riêng trong nhóm này (lô in ra = phục hồi)
DECLARE @hl UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt' AND ISNULL(IsDeleted, 0) = 0), @j NVARCHAR(MAX);
SELECT @j = N'[' + STUFF((SELECT N',{"c":"' + r.ControllerName + N'","b":0,"t":0}' FROM dbo.HT_QUYEN_RIENG r JOIN @c c ON c.C = r.ControllerName
                          WHERE r.TaiKhoanId = @hl AND ISNULL(r.MaBo, 0) <> 0 FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N'') + N']';
IF @j IS NOT NULL EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @hl, @iJson = @j,
    @iLyDo = N'Chủ dự án 07/12: hienltt toàn quyền nhóm Chấm công – Sản lượng dự án (xem mọi dự án)';

SELECT PhanQuyenSua = @pq1, PhanQuyenThem = @pq2, PhanCongNangQuyen = @b, DieuPhoiMoiDuAn = @dpn,
       ChuTri = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY WHERE NguoiCap = N'he-thong:chutri' AND TrangThai = 1);
SELECT t.UserName, NhomManHinh = dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'chamcongchinhlycontroller'), TienCong = dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'bangluongchinhlycontroller'),
       MoiDuAn = dbo.fn_CL_CHAMNHANH_Quyen(t.UserName, NULL)
FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0
  AND (t.Id IN (SELECT TaiKhoanId FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE VaiTroId IN (@dp, @ql)) OR t.NhanSuId IN (SELECT NhanSuId FROM dbo.CL_CHAMNHANH_QUANLY WHERE TrangThai = 1))
ORDER BY t.UserName;

/* ===== PHỤC HỒI =====
BEGIN TRAN;
  DELETE p FROM dbo.PHANQUYEN p WHERE p.ControllerName IN (SELECT ControllerName FROM dbo._bk_PHANQUYEN_ccsl_tq_20261207) AND p.VaiTroId IN
     (SELECT Id FROM dbo.VAITRO WHERE TenGoi IN (N'Nhóm · Dự án – Điều phối', N'Nhóm · Quản lý chấm công dự án'))
     AND NOT EXISTS (SELECT 1 FROM dbo._bk_PHANQUYEN_ccsl_tq_20261207 b WHERE b.Id = p.Id);   -- (dòng mới thêm; xem kỹ trước khi chạy)
  UPDATE p SET IsXem = b.IsXem, IsThem = b.IsThem, IsCapNhat = b.IsCapNhat, IsXoa = b.IsXoa, IsDuyet = b.IsDuyet, IsThongKe = b.IsThongKe
  FROM dbo.PHANQUYEN p JOIN dbo._bk_PHANQUYEN_ccsl_tq_20261207 b ON b.Id = p.Id;
  UPDATE q SET Quyen = b.Quyen FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo._bk_CL_QUANLY_ccsl_tq_20261207 b ON b.Id = q.Id;
  DELETE q FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NguoiCap IN (N'he-thong:dieuphoi', N'he-thong:chutri') AND NOT EXISTS (SELECT 1 FROM dbo._bk_CL_QUANLY_ccsl_tq_20261207 b WHERE b.Id = q.Id);
COMMIT;
-- hienltt: EXEC dbo.sp_HT_QuyenRieng_PhucHoi @iNguoi = 'admin', @iLo = '<lô ghi ở dòng Đã chạy>';
-- 3 SP bản trước: chạy _saoluu_PROD_truoc_ccsl_toanquyen_07-12.sql (sp_HT_NhomQuyen_Luu / _PhucHoi / sp_CL_CHAMNHANH_TaoMaThieu);
-- DROP PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoChuTri; DROP PROCEDURE dbo.sp_CL_CHAMNHANH_DongBoDieuPhoi;
*/

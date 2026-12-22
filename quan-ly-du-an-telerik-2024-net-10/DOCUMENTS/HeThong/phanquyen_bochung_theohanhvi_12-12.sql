/* =====================================================================================================================
   12/12/2026 — BỘ PHÂN QUYỀN CHUNG THEO HÀNH VI (chủ dự án «Đồng ý đề xuất phân quyền, làm trên DEV»)
   Đề xuất: DOCUMENTS/HeThong/DeXuat_BoPhanQuyenChung_TheoHanhVi_12-12.md (+ .xlsx)
   Đã chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Chạy PROD»; chạy từng lô bằng kết nối autocommit — chạy cả tệp trong một giao dịch pymssql bị ngắt; md5 fn_HT_NhomQuyen_MacDinh DEV = PROD FCEC9C9C)

   Làm gì (chạy MỘT lần; chạy lại vẫn an toàn — bộ dựng lại từ vai trò nguồn, người đã đúng bộ không đổi):
     1. Vai trò nền mới «Cá nhân (tối giản)» (bộ A, 20 màn = 19 màn cá nhân + Trang chủ) — chép cờ quyền từ «Nhân viên (cơ bản)».
        Nhóm mới «Nhóm · Quản lý công việc phòng» = phần còn lại của «Nhân viên (cơ bản)» (giao việc, thống kê phòng, văn bản, danh mục…) cho bộ D / F.
        Nhóm mới «Nhóm · Dự án – Thực hiện (gọn)» = 12 màn dự án cần cho người thực hiện (chép từ «Nhóm · Dự án – Thực hiện»).
     2. fn_HT_NhomQuyen_MacDinh đọc tên vai trò mặc định ở Cấu hình chung (khoá NHOMQUYEN_MACDINH); không có / sai tên → «Nhân viên (cơ bản)» như cũ.
     3. 7 mẫu vị trí «Bộ A … Bộ F» (HT_MAU_VITRI) — 10 mẫu cũ giữ nguyên.
     4. Áp mẫu theo danh sách tài khoản (sp_HT_MauViTri_Ap — có lô + lịch sử HT_TAIKHOAN_NHOMQUYEN_LS, lý do chứa «bochung-1212»).
        Tài khoản không có trong cơ sở dữ liệu thì bỏ qua. admin / ceo / hienltt / lienthongchamcong giữ nguyên (thêm nhóm «Nhân viên (cơ bản)»
        cho người không mang vai trò đó làm vai trò chính, để không mất màn khi đổi vai trò mặc định).
     5. Bật vai trò mặc định = «Cá nhân (tối giản)».
   Mặc định khi chủ dự án chưa trả lời 5 câu hỏi của đề xuất: (1) vai trò nền mới · (2) bỏ đủ 22 màn (giữ Trang chủ) · (3) datnt / hoadt / linhnat → A,
   khuyendm → E · (4) nhân viên hiện trường → A · (5) rà soát quý: chưa làm.
   Ngoại lệ riêng (HT_QUYEN_RIENG) giữ nguyên. Ai thiếu màn → «Xin cấp quyền» (HT_XIN_QUYEN) hoặc admin cấp riêng.

   PHỤC HỒI (khối cuối tệp, đang để chú thích): trả vai trò chính + nhóm từng người về như trước lần áp đầu tiên, xoá khoá mặc định.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @sql NVARCHAR(MAX);
-- 0. Sao lưu (một lần mỗi ngày)
IF OBJECT_ID('dbo._bk_TAIKHOAN_VaiTro_bochung_' + @ngay) IS NULL
BEGIN
    SET @sql = N'SELECT Id, UserName, VaiTroId INTO dbo._bk_TAIKHOAN_VaiTro_bochung_' + @ngay + N' FROM dbo.TAIKHOAN;
                 SELECT * INTO dbo._bk_HT_TAIKHOAN_NHOMQUYEN_bochung_' + @ngay + N' FROM dbo.HT_TAIKHOAN_NHOMQUYEN;
                 SELECT * INTO dbo._bk_HT_MAU_VITRI_bochung_' + @ngay + N' FROM dbo.HT_MAU_VITRI;';
    EXEC sp_executesql @sql;
END
GO

/* 1. Vai trò nền + 2 nhóm mới ------------------------------------------------------------------------------------ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @nv UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhân viên (cơ bản)' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao),
        @dath UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Thực hiện' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
IF @nv IS NULL OR @dath IS NULL THROW 52700, N'Thiếu vai trò nguồn «Nhân viên (cơ bản)» / «Nhóm · Dự án – Thực hiện».', 1;

DECLARE @ten TABLE (Ten NVARCHAR(200) PRIMARY KEY);
INSERT @ten VALUES (N'Cá nhân (tối giản)'), (N'Nhóm · Quản lý công việc phòng'), (N'Nhóm · Dự án – Thực hiện (gọn)');
INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted)
SELECT NEWID(), T.Ten, GETDATE(), 'claude:bochung-1212', 1, 0 FROM @ten T
WHERE NOT EXISTS (SELECT 1 FROM dbo.VAITRO V WHERE V.TenGoi = T.Ten AND ISNULL(V.IsDeleted, 0) = 0);

DECLARE @a UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Cá nhân (tối giản)' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao),
        @ql UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Quản lý công việc phòng' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao),
        @dg UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Thực hiện (gọn)' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);

-- Bộ A: 19 màn cá nhân + Trang chủ (homecontroller — nạp quyền Trang chủ / dashboard, không bỏ)
DECLARE @mA TABLE (C VARCHAR(200) PRIMARY KEY);
INSERT @mA VALUES ('chamcongtaihientruongcontroller'), ('dangkylichcongtac_thanhphancontroller'), ('dangkylichcongtaccontroller'), ('dulieuchamcongcontroller'),
    ('homecongvieccontroller'), ('lamviectainhacontroller'), ('nghiphepcontroller'), ('phanhoi_congvieccontroller'), ('quanlycongviec_vieccuoithangcontroller'),
    ('quanlycongvieccontroller'), ('quanlydenghithanhtoancontroller'), ('quanlytamungcontroller'), ('quanlythanhtoantamungcontroller'), ('taisandangquanlycontroller'),
    ('thongbaocontroller'), ('thongkebaocaocongvieccanhancontroller'), ('thongkeketquacongvieccontroller'), ('trangthaicongvieccontroller'), ('xulycongvieccontroller'),
    ('homecontroller');
-- Dự án – Thực hiện (gọn): 12 màn
DECLARE @mD TABLE (C VARCHAR(200) PRIMARY KEY);
INSERT @mD VALUES ('cayduancontroller'), ('hosoduancontroller'), ('hosokythuatcontroller'), ('hosomaucontroller'), ('phancongduancontroller'),
    ('quanlyduan_dieukientrienkhaicontroller'), ('quanlyduancontroller'), ('thanhphanthamgiacontroller'), ('theodoiduancontroller'),
    ('thongkeketquacongviecduancontroller'), ('thongkesogiocongtheoduancontroller'), ('tiendoduancontroller');

BEGIN TRAN;
    DELETE FROM dbo.PHANQUYEN WHERE VaiTroId IN (@a, @ql, @dg);
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @a, P.ControllerName, P.IsXem, P.IsThem, P.IsCapNhat, P.IsXoa, P.IsDuyet, P.IsThongKe
    FROM dbo.PHANQUYEN P WHERE P.VaiTroId = @nv AND P.ControllerName IN (SELECT C FROM @mA);
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @ql, P.ControllerName, P.IsXem, P.IsThem, P.IsCapNhat, P.IsXoa, P.IsDuyet, P.IsThongKe
    FROM dbo.PHANQUYEN P WHERE P.VaiTroId = @nv AND P.ControllerName NOT IN (SELECT C FROM @mA);
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @dg, P.ControllerName, P.IsXem, P.IsThem, P.IsCapNhat, P.IsXoa, P.IsDuyet, P.IsThongKe
    FROM dbo.PHANQUYEN P WHERE P.VaiTroId = @dath AND P.ControllerName IN (SELECT C FROM @mD);
COMMIT;
GO

/* 2. Vai trò mặc định đọc ở Cấu hình chung ---------------------------------------------------------------------- */
/* 07/12 lượt 4: vai trò «Nhân viên (cơ bản)» (đang bật) là NHÓM MẶC ĐỊNH cộng dồn cho MỌI tài khoản còn hoạt động (trừ admin).
   12/12: tên vai trò mặc định đọc ở HT_CAUHINH_CHUNG khoá NHOMQUYEN_MACDINH (bộ phân quyền chung: «Cá nhân (tối giản)»);
   chưa có khoá / vai trò đó chưa tạo → «Nhân viên (cơ bản)» như cũ. */
CREATE OR ALTER FUNCTION dbo.fn_HT_NhomQuyen_MacDinh()
RETURNS TABLE
AS RETURN
    SELECT TOP 1 V.Id VaiTroId FROM dbo.VAITRO V
    OUTER APPLY (SELECT NULLIF(LTRIM(RTRIM(C.GiaTri)), N'') Ten FROM dbo.HT_CAUHINH_CHUNG C WHERE C.Khoa = 'NHOMQUYEN_MACDINH') K
    WHERE (V.TenGoi = K.Ten OR V.TenGoi = N'Nhân viên (cơ bản)') AND ISNULL(V.IsDeleted, 0) = 0 AND V.IsActived = 1
    ORDER BY CASE WHEN V.TenGoi = K.Ten THEN 0 ELSE 1 END, V.NgayTao;
GO

/* 3. Mẫu vị trí Bộ A–F --------------------------------------------------------------------------------------------- */
SET NOCOUNT ON;
DECLARE @mau TABLE (Ten NVARCHAR(100), Nhom NVARCHAR(MAX), MoTa NVARCHAR(500), Sort INT);
INSERT @mau VALUES
 (N'Bộ A · Cá nhân (tối giản)', N'[]', N'Việc của tôi, chấm công, đơn từ, tạm ứng, tài sản mình giữ — mọi nhân viên; nhân viên triển khai hiện trường chỉ cần bộ này', 101),
 (N'Bộ B · Thực hiện dự án / kỹ thuật', N'["Nhóm · Dự án – Thực hiện (gọn)"]', N'A + theo dõi / tiến độ / hồ sơ dự án, phân công (xem), giờ công theo dự án', 102),
 (N'Bộ C · Quản lý chấm công dự án', N'["Nhóm · Quản lý chấm công dự án"]', N'A + quản lý chấm công các dự án được giao', 103),
 (N'Bộ B + C · Thực hiện + quản lý chấm công dự án', N'["Nhóm · Dự án – Thực hiện (gọn)","Nhóm · Quản lý chấm công dự án"]', N'Người vừa thực hiện dự án vừa quản lý chấm công', 104),
 (N'Bộ D · Trưởng phòng / điều phối dự án', N'["Nhóm · Quản lý công việc phòng","Nhóm · Dự án – Điều phối","Nhóm · Chấm công","Nhóm · Tài sản (xem)"]', N'A + giao việc / thống kê phòng + điều phối dự án + chấm công', 105),
 (N'Bộ E · Hành chính – Tài sản – Văn bản', N'["Nhóm · Tài sản","Nhóm · Văn bản"]', N'A + tài sản + văn bản', 106),
 (N'Bộ F · Trưởng phòng HCNS', N'["Nhóm · Quản lý công việc phòng","Nhóm · Nhân sự","Nhóm · Chấm công","Nhóm · Tài sản","Nhóm · Văn bản","Nhóm · Lương","Nhóm · Tài chính – Kế toán (xem)"]', N'A + nhân sự, chấm công, tài sản, văn bản, lương (như mẫu Trưởng phòng HCTH)', 107);
UPDATE M SET VaiTroChinh = N'Cá nhân (tối giản)', Nhom = X.Nhom, MoTa = X.MoTa, Sort = X.Sort, NguoiSua = 'claude:bochung-1212', NgaySua = GETDATE()
FROM dbo.HT_MAU_VITRI M JOIN @mau X ON X.Ten = M.Ten;
INSERT dbo.HT_MAU_VITRI (Id, Ten, VaiTroChinh, Nhom, MoTa, Sort, NguoiSua, NgaySua)
SELECT NEWID(), X.Ten, N'Cá nhân (tối giản)', X.Nhom, X.MoTa, X.Sort, 'claude:bochung-1212', GETDATE() FROM @mau X
WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_MAU_VITRI M WHERE M.Ten = X.Ten);
GO

/* 4. Áp theo danh sách (theo hành vi PROD 01/03–12/12/2026, xem đề xuất mục 3) -------------------------------------- */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @gan TABLE (U VARCHAR(256) PRIMARY KEY, Mau NVARCHAR(100));
INSERT @gan (U, Mau) SELECT value, N'Bộ A · Cá nhân (tối giản)' FROM STRING_SPLIT('loctq,anptt,nghiant,phatnm,cuongnm,anhptm,quanla,chuonglv,truongnt,tamnt,tiennp,thuongnt,kieunt,vittd,vinhhs,trinm,truonglc,nhipt,tinnt,thaont,hoadt1,phongdt,duyl,tuonglm,nguyentd,thinhmd,anhvt,truongpm,khoanhd,anhtnh,vunh,nhidhy,tramtlb,datldt,vilnk,datnt,hoadt,linhnat', ',');
INSERT @gan (U, Mau) SELECT value, N'Bộ B · Thực hiện dự án / kỹ thuật' FROM STRING_SPLIT('tuantm,haibd,vunx,thanglv,hoangpx,vuhn,dangcn,nghiadt,tannd,kiendt,vunht,nhidh,tuanpq,huongttt,longdd', ',');
INSERT @gan (U, Mau) SELECT value, N'Bộ C · Quản lý chấm công dự án' FROM STRING_SPLIT('kimnta,Giangnth,quypx,thaoltt88,thoinv', ',');
INSERT @gan (U, Mau) VALUES ('tramttb', N'Bộ B + C · Thực hiện + quản lý chấm công dự án');
INSERT @gan (U, Mau) SELECT value, N'Bộ D · Trưởng phòng / điều phối dự án' FROM STRING_SPLIT('caotvt,vietlq,thaoltt,sontc,hieutc', ',');
INSERT @gan (U, Mau) SELECT value, N'Bộ E · Hành chính – Tài sản – Văn bản' FROM STRING_SPLIT('huongltt,hoantt,khuyendm', ',');
INSERT @gan (U, Mau) VALUES ('hailq', N'Bộ F · Trưởng phòng HCNS');

DECLARE @m NVARCHAR(100), @js NVARCHAR(MAX), @ly NVARCHAR(200) = N'bochung-1212: bộ phân quyền chung theo hành vi (DeXuat_BoPhanQuyenChung_TheoHanhVi_12-12.md)';
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT Mau FROM @gan;
OPEN c; FETCH NEXT FROM c INTO @m;
WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT @js = '[' + STRING_AGG('"' + CAST(T.Id AS VARCHAR(36)) + '"', ',') + ']'
    FROM @gan G JOIN dbo.TAIKHOAN T ON T.UserName = G.U AND T.IsDeleted = 0 AND T.IsActived = 1 AND LOWER(T.UserName) <> 'admin'
    WHERE G.Mau = @m;
    IF @js IS NOT NULL EXEC dbo.sp_HT_MauViTri_Ap @iNguoi = 'admin', @iTaiKhoanJson = @js, @iMau = @m, @iLyDo = @ly;
    FETCH NEXT FROM c INTO @m;
END
CLOSE c; DEALLOCATE c;

-- hieutc giữ thêm «Hỗ trợ quản lý (như admin)»
DECLARE @ht NVARCHAR(MAX) = (SELECT '["' + CAST(Id AS VARCHAR(36)) + '"]' FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Hỗ trợ quản lý (như admin)' AND ISNULL(IsDeleted, 0) = 0),
        @tk NVARCHAR(MAX) = (SELECT '["' + CAST(Id AS VARCHAR(36)) + '"]' FROM dbo.TAIKHOAN WHERE UserName = 'hieutc' AND IsDeleted = 0 AND IsActived = 1);
IF @ht IS NOT NULL AND @tk IS NOT NULL EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @tk, @iCheDo = 'THEM', @iNhomJson = @ht, @iLyDo = @ly;

-- Giữ nguyên ceo / hienltt / lienthongchamcong: ai không mang «Nhân viên (cơ bản)» làm vai trò chính → thêm thành nhóm (không mất màn khi đổi mặc định)
DECLARE @nv UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhân viên (cơ bản)' AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
SELECT @tk = '[' + STRING_AGG('"' + CAST(T.Id AS VARCHAR(36)) + '"', ',') + ']'
FROM dbo.TAIKHOAN T WHERE T.UserName IN ('ceo', 'hienltt', 'lienthongchamcong') AND T.IsDeleted = 0 AND T.IsActived = 1 AND ISNULL(T.VaiTroId, '00000000-0000-0000-0000-000000000000') <> @nv;
IF @tk IS NOT NULL
BEGIN
    DECLARE @nvj NVARCHAR(MAX) = '["' + CAST(@nv AS VARCHAR(36)) + '"]';
    EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = 'admin', @iTaiKhoanJson = @tk, @iCheDo = 'THEM', @iNhomJson = @nvj, @iLyDo = @ly;
END
GO

/* 5. Bật vai trò mặc định mới -------------------------------------------------------------------------------------- */
IF EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH')
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = N'Cá nhân (tối giản)', NguoiSua = 'claude:bochung-1212', NgaySua = GETDATE() WHERE Khoa = 'NHOMQUYEN_MACDINH';
ELSE
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('NHOMQUYEN_MACDINH', N'Cá nhân (tối giản)', N'Vai trò cộng dồn mặc định cho mọi tài khoản (bộ phân quyền chung 12/12). Xoá khoá = «Nhân viên (cơ bản)» như cũ.', 'claude:bochung-1212', GETDATE());
GO

/* ===== PHỤC HỒI (bỏ chú thích để chạy) =====
SET XACT_ABORT ON;
BEGIN TRAN;
    DELETE FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'NHOMQUYEN_MACDINH';            -- vai trò mặc định về «Nhân viên (cơ bản)»
    ;WITH L AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY TaiKhoanId ORDER BY Luc, Id) rn FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS WHERE LyDo LIKE N'%bochung-1212%')
    SELECT TaiKhoanId, VaiTroCu, NhomCu INTO #ph FROM L WHERE rn = 1;               -- trạng thái trước lần áp đầu tiên
    UPDATE T SET VaiTroId = P.VaiTroCu, NgaySua = GETDATE(), NguoiSua = 'phuchoi:bochung-1212' FROM dbo.TAIKHOAN T JOIN #ph P ON P.TaiKhoanId = T.Id;
    DELETE N FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN #ph P ON P.TaiKhoanId = N.TaiKhoanId;
    INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua)
    SELECT P.TaiKhoanId, TRY_CAST(J.value AS UNIQUEIDENTIFIER), 'phuchoi:bochung-1212' FROM #ph P CROSS APPLY OPENJSON(ISNULL(P.NhomCu, N'[]')) J;
    UPDATE dbo.HT_TAIKHOAN_NHOMQUYEN_LS SET DaPhucHoi = 1, NguoiPhucHoi = 'phuchoi:bochung-1212', LucPhucHoi = GETDATE() WHERE LyDo LIKE N'%bochung-1212%';
COMMIT;
-- (tuỳ chọn) xoá 7 mẫu «Bộ …» + 3 vai trò mới: DELETE HT_MAU_VITRI WHERE NguoiSua='claude:bochung-1212' AND Ten LIKE N'Bộ %';
--   DELETE PHANQUYEN WHERE VaiTroId IN (SELECT Id FROM VAITRO WHERE NguoiTao='claude:bochung-1212'); UPDATE VAITRO SET IsDeleted=1 WHERE NguoiTao='claude:bochung-1212';
-- Sau phục hồi: người dùng đăng nhập lại (hoặc admin lưu quyền) để FE xoá bộ nhớ quyền.
*/

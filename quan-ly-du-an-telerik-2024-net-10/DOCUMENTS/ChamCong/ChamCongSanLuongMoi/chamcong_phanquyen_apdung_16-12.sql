/* 16/12/2026 — ÁP BẢNG PHÂN QUYỀN chấm công sản lượng (chủ dự án 16/12: «Đồng ý bảng quyền», bảng ở Trinh_BoCuc_PhanQuyen_16-12.html).
   Chạy SAU chamcong_sanluong_moi_16-12.sql. Chạy lại được (idempotent).
   1) Dòng SYS_MENU mới «Chấm công sản lượng · Chốt tháng»: chốt / huỷ chốt tháng = bit 8 ở dự án VÀ (có dòng này HOẶC chủ trì dự án).
      Bit 8 trong CL_CHAMNHANH_QUANLY GIỮ NGUYÊN vì còn dùng để phân công / uỷ quyền chấm công (vd sontc → kimnta) → không ai mất việc uỷ quyền.
      Cấp: hienltt, vietlq (riêng), Admin · Toàn quyền (admin, hieutc), Điều hành (CEO).
   2) «· Xem tiền công» của màn mới: chỉ Nhóm Dự án – Điều phối, Admin · Toàn quyền, Quản trị, CEO + thaoltt88, hailq.
   3) hailq chỉ xem, mọi dự án.   4) khuyendm, hoadt, hoadt1 mở được màn chấm công (phạm vi = dự án đã giao, KHÔNG cấp Duyệt ở màn gốc vì cấp riêng Duyệt = mọi dự án).
   CHƯA làm: ẩn tiền ở màn cũ (6 người đang có quyền cả nhóm «Tiền công» do chủ dự án cấp 13–14/12 → chờ quyết).
   Sao lưu: _bk_PHANQUYEN_ccslq_20261216, _bk_HT_QUYEN_RIENG_ccslq_20261216, _saoluu_sp_CL_CHAMNHANH_truoc_16-12.sql. Phục hồi: cuối tệp.
   Đã chạy: DEV 16/12/2026 · PROD 16/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 khớp DEV). */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhly_sanluongmoicontroller') THROW 52290, N'Chạy chamcong_sanluong_moi_16-12.sql trước.', 1;
IF OBJECT_ID('dbo._bk_PHANQUYEN_ccslq_20261216') IS NULL SELECT * INTO dbo._bk_PHANQUYEN_ccslq_20261216 FROM dbo.PHANQUYEN WHERE ControllerName LIKE 'chamcongnhansuchinhly%' OR ControllerName = 'chamcongchinhlycontroller';
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_ccslq_20261216') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_ccslq_20261216 FROM dbo.HT_QUYEN_RIENG WHERE ControllerName LIKE 'chamcongnhansuchinhly%' OR ControllerName = 'chamcongchinhlycontroller';
GO
INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
SELECT 'chamcongnhansuchinhly_chotthangcontroller', 'chucnang', 'chotthang', N'Chấm công sản lượng · Chốt tháng', g.NhomQuyenId, g.Sort, 1, 0, 0, 0, 0, 0, 1, 0
FROM dbo.SYS_MENU g WHERE g.ControllerName = 'chamcongnhansuchinhlycontroller' AND NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = 'chamcongnhansuchinhly_chotthangcontroller');
GO
/* Thủ tục chấm công nhanh: chỉ đổi điều kiện CHỐT THÁNG (2 chỗ), sửa trên chính định nghĩa đang chạy; không khớp mẫu thì dừng. */
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CL_CHAMNHANH')), @n NVARCHAR(MAX), @p INT;
IF CHARINDEX(N'chamcongnhansuchinhly_chotthangcontroller', @d) = 0
BEGIN
    DECLARE @a1 NVARCHAR(400) = N'IF @iLenh IN (''chot-duyet'', ''chot-huy'') AND ((@Q & 8) = 0 OR @u LIKE N''ns:%'') THROW 51391, N''Chỉ người được CEO uỷ quyền duyệt cuối (hoặc ceo) mới duyệt cuối / hủy duyệt cuối.'', 1;',
            @a2 NVARCHAR(400) = N'CAST(CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N''ns:%'' THEN 1 ELSE 0 END AS BIT) AS DuocChot';
    IF (LEN(@d) - LEN(REPLACE(@d, @a1, N''))) <> LEN(@a1) OR (LEN(@d) - LEN(REPLACE(@d, @a2, N''))) <> LEN(@a2) THROW 52291, N'sp_CL_CHAMNHANH khác bản đã rà, dừng.', 1;
    SET @n = REPLACE(@d, @a1, N'/* 16/12 chốt tháng: chức năng «Chốt tháng» (admin bật / tắt) hoặc chủ trì dự án */
        DECLARE @DuocChot BIT = CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N''ns:%'' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 OR dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1
                                          OR ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, ''chamcongnhansuchinhly_chotthangcontroller''), 0) & 1 = 1) THEN 1 ELSE 0 END;
        IF @iLenh IN (''chot-duyet'', ''chot-huy'') AND @DuocChot = 0 THROW 51391, N''Chỉ Ban Giám đốc hoặc chủ trì dự án được chốt / hủy chốt tháng.'', 1;');
    SET @n = REPLACE(@n, @a2, N'@DuocChot AS DuocChot');
    SET @p = CHARINDEX(N'CREATE', @n);
    WHILE SUBSTRING(@n, @p, 60) NOT LIKE N'CREATE%PROCEDURE%' AND @p > 0 SET @p = CHARINDEX(N'CREATE', @n, @p + 6);
    IF @p = 0 THROW 52292, N'Không tìm thấy CREATE PROCEDURE.', 1;
    IF SUBSTRING(@n, @p, 60) NOT LIKE N'CREATE OR ALTER%' SET @n = STUFF(@n, @p, 6, N'CREATE OR ALTER');
    EXEC sp_executesql @n;
END
GO
SET XACT_ABORT ON;
DECLARE @GOC VARCHAR(100) = 'chamcongnhansuchinhlycontroller', @MOI VARCHAR(100) = 'chamcongnhansuchinhly_sanluongmoicontroller',
        @TIEN VARCHAR(100) = 'chamcongnhansuchinhly_sanluongmoi_tiencontroller', @CHOT VARCHAR(100) = 'chamcongnhansuchinhly_chotthangcontroller';
BEGIN TRAN;
/* vai trò: ai có dòng nào */
DECLARE @vt TABLE (VaiTroId UNIQUEIDENTIFIER, C VARCHAR(100));
INSERT @vt SELECT Id, @TIEN FROM dbo.VAITRO WHERE ISNULL(IsDeleted, 0) = 0 AND (Ma IN ('ADMIN_TOANQUYEN', 'ADMIN', 'QUAN_LY_DU_AN') OR TenGoi = N'Điều hành (CEO)')
UNION ALL SELECT Id, @CHOT FROM dbo.VAITRO WHERE ISNULL(IsDeleted, 0) = 0 AND (Ma = 'ADMIN_TOANQUYEN' OR TenGoi = N'Điều hành (CEO)');
DELETE p FROM dbo.PHANQUYEN p WHERE p.ControllerName IN (@TIEN, @CHOT) AND NOT EXISTS (SELECT 1 FROM @vt v WHERE v.VaiTroId = p.VaiTroId AND v.C = p.ControllerName);
INSERT dbo.PHANQUYEN (VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT v.VaiTroId, v.C, 1, 0, 0, 0, 0, 0 FROM @vt v WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.VaiTroId AND p.ControllerName = v.C);

/* từng người: qua sp_HT_QuyenRieng_Luu (có nhật ký, phục hồi theo lô). b = bỏ, t = cấp thêm */
DECLARE @ng TABLE (U VARCHAR(100), J NVARCHAR(MAX));
INSERT @ng VALUES
 ('hienltt',   N'[{"c":"' + @CHOT + N'","b":0,"t":1}]'), ('vietlq', N'[{"c":"' + @CHOT + N'","b":0,"t":1}]'),
 ('thaoltt88', N'[{"c":"' + @TIEN + N'","b":0,"t":1}]'),
 ('hailq',     N'[{"c":"' + @TIEN + N'","b":0,"t":1},{"c":"' + @GOC + N'","b":30},{"c":"chamcongchinhlycontroller","b":30},{"c":"' + @MOI + N'","b":22}]'),
 ('huongltt',  N'[{"c":"' + @TIEN + N'","b":0,"t":0}]'), ('vunx', N'[{"c":"' + @TIEN + N'","b":0,"t":0}]'),
 ('khuyendm',  N'[{"c":"' + @GOC + N'","b":0,"t":7},{"c":"' + @MOI + N'","b":0,"t":23}]'),
 ('hoadt',     N'[{"c":"' + @GOC + N'","b":0,"t":7},{"c":"' + @MOI + N'","b":0,"t":23}]'),
 ('hoadt1',    N'[{"c":"' + @GOC + N'","b":0,"t":7},{"c":"' + @MOI + N'","b":0,"t":23}]');
DECLARE @id UNIQUEIDENTIFIER, @js NVARCHAR(MAX);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT t.Id, n.J FROM @ng n JOIN dbo.TAIKHOAN t ON t.UserName = n.U AND ISNULL(t.IsDeleted, 0) = 0;
OPEN c; FETCH NEXT FROM c INTO @id, @js;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC dbo.sp_HT_QuyenRieng_Luu 'admin', @id, @js, N'16/12/2026 chủ dự án «Đồng ý bảng quyền» chấm công sản lượng [ccslq-1612]';
    FETCH NEXT FROM c INTO @id, @js;
END
CLOSE c; DEALLOCATE c;

/* hailq xem mọi dự án: phân công «chỉ xem» (Quyen = 1), không chấm / duyệt / uỷ quyền */
INSERT dbo.CL_CHAMNHANH_QUANLY (Id, NhanSuId, DuAnId, Quyen, TrangThai, GhiChu, NgayCap, NguoiCap, Cap)
SELECT NEWID(), t.NhanSuId, NULL, 1, 1, N'Chỉ xem mọi dự án (chủ dự án 16/12, bảng quyền chấm công sản lượng)', GETDATE(), N'claude:ccslq-1612', 0
FROM dbo.TAIKHOAN t WHERE t.UserName = 'hailq' AND ISNULL(t.IsDeleted, 0) = 0 AND t.NhanSuId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = t.NhanSuId AND q.DuAnId IS NULL AND q.TrangThai = 1);
COMMIT;
GO
/* PHỤC HỒI:
DELETE dbo.CL_CHAMNHANH_QUANLY WHERE NguoiCap = N'claude:ccslq-1612';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName LIKE 'chamcongnhansuchinhly%' OR ControllerName = 'chamcongchinhlycontroller';
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_ccslq_20261216;
DELETE dbo.PHANQUYEN WHERE ControllerName LIKE 'chamcongnhansuchinhly%' OR ControllerName = 'chamcongchinhlycontroller';
INSERT dbo.PHANQUYEN SELECT * FROM dbo._bk_PHANQUYEN_ccslq_20261216;   -- nếu PHANQUYEN có cột tự tăng thì liệt kê cột
DELETE dbo.SYS_MENU WHERE ControllerName = 'chamcongnhansuchinhly_chotthangcontroller';
Chạy lại _saoluu_sp_CL_CHAMNHANH_truoc_16-12.sql. (Chỉ dùng khi chưa có ai chỉnh quyền hai màn này sau 16/12.) */

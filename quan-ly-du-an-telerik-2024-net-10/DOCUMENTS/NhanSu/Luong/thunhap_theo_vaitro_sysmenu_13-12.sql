/* ============================================================================
   «Thu nhập» theo vai trò — 3 chức năng SYS_MENU (13/12/2026)
   Chủ dự án 13/12: «trong nhóm Quản lý nhân sự thêm chức năng Thu nhập, chia các loại: NS01_NS cố định có tính lương, BHXH → hình 1;
   NS01 là Trưởng phòng, BGĐ, quản lý tài chính → hình 2; Ban giám đốc → hình 3».
   Màn DÙNG LẠI (không màn mới): /Luong/ChamCongThuNhap (11/12, sb-cc-thunhap.js) — nay thêm lối vào /Luong/ThuNhap (FE LuongController.ThuNhap.cs).
   Theo nguyên tắc 12/12 «mọi quyền do admin phân công» — 3 dòng SYS_MENU, admin bật / tắt ở /VaiTro (vai trò / nhóm / từng người):
     1) luong_thunhapcontroller          «Thu nhập»                                        luong/thunhap   IsShowMenu = 1, chỉ Xem
        = hình 1 (thu nhập của CHÍNH MÌNH — BE lọc theo token, pl-toi). Cấp sẵn vai trò nền «Cá nhân (tối giản)» (NHAN_VIEN) → mọi người có lối vào.
        KHÔNG cho xem số người khác (khác luong_tongthunhapcontroller — dòng đó nằm trong danh sách màn lương của BE, ai có Xem là đọc mọi số lương).
     2) luong_thunhap_phongcontroller    «Thu nhập · Xem theo phòng (người quản lý trực tiếp)»   IsShowMenu = 0
        = hình 2: BE ThuNhapPhamVi chỉ mở khi có Xem dòng này VÀ là người quản lý trực tiếp (phạm vi = phòng mình + phòng người mình quản lý).
        Cấp sẵn vai trò nền (giữ nguyên tắc cũ 11/12: ai quản lý trực tiếp người khác thì có) — admin tắt từng người ở Phân quyền từng người.
     3) luong_thunhap_toancongtycontroller «Thu nhập · Toàn công ty (Ban Giám đốc)»            IsShowMenu = 0
        = hình 3: chi nhân sự toàn công ty theo nhóm NS01–NS04. Trước = fn_QCV_LaBanGiamDoc (Cấu hình chung) — nay theo quyền Xem dòng này;
        cấp sẵn (HT_QUYEN_RIENG.MaThem qua sp_HT_QuyenRieng_Luu, có lô phục hồi) cho Ban Giám đốc hiện tại trừ admin (toàn quyền sẵn).
     «Quản lý tài chính» giữ như cũ: quyền Xem một màn lương sẵn có (BE ThueTncnController.MAN_QUYEN).
   BE: dòng 2 / 3 CHƯA có trong CSDL → giữ cách cũ (người quản lý trực tiếp / fn_QCV_LaBanGiamDoc) — deploy BE trước SQL không ai mất quyền.
   Cấp sẵn CHỈ khi dòng vừa thêm (chạy lại không cấp lại cho người admin đã tắt). Admin · Toàn quyền (ADMIN_TOANQUYEN) được cấp như mọi dòng mới.
   Nhóm menu: dòng 1 đặt CÙNG NHÓM với luong_tongthunhapcontroller («Quản lý Nhân sự › 03. Chấm công – Thu nhập»), Sort 1 — phiên cha gom menu.
   Idempotent. Sao lưu _bk_HT_QUYEN_RIENG_thunhap_20261213.
   ĐÃ CHẠY DEV 13/12 · PROD ✓ 13/12 (chủ dự án «Chạy PROD») — Thu nhập 72/72 TK, toàn công ty: admin, ceo, hienltt
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
DECLARE @VtNen uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'NHAN_VIEN');
DECLARE @VtAdmin uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN');
IF @Nhom IS NULL THROW 50001, N'Không thấy dòng luong_tongthunhapcontroller (nhóm Chấm công – Thu nhập).', 1;

IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_thunhap_20261213') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_thunhap_20261213 FROM dbo.HT_QUYEN_RIENG;

DECLARE @Moi TABLE (Ma varchar(100));
BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhapcontroller')
    BEGIN
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES ('luong_thunhapcontroller', 'luong', 'thunhap', N'Thu nhập', @Nhom, 1, 1, 0, 0, 0, 0, 0, 1, 1);
        INSERT @Moi VALUES ('luong_thunhapcontroller');
    END
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_phongcontroller')
    BEGIN
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES ('luong_thunhap_phongcontroller', 'luong', 'thunhapphong', N'Thu nhập · Xem theo phòng (người quản lý trực tiếp)', @Nhom, 90, 1, 0, 0, 0, 0, 0, 1, 0);
        INSERT @Moi VALUES ('luong_thunhap_phongcontroller');
    END
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_toancongtycontroller')
    BEGIN
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES ('luong_thunhap_toancongtycontroller', 'luong', 'thunhaptoancongty', N'Thu nhập · Toàn công ty (Ban Giám đốc)', @Nhom, 91, 1, 0, 0, 0, 0, 0, 1, 0);
        INSERT @Moi VALUES ('luong_thunhap_toancongtycontroller');
    END

    -- vai trò nền «Cá nhân (tối giản)»: dòng 1 + 2 (chỉ Xem)
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @VtNen, m.Ma, 1, 0, 0, 0, 0, 0 FROM @Moi m
    WHERE @VtNen IS NOT NULL AND m.Ma IN ('luong_thunhapcontroller', 'luong_thunhap_phongcontroller')
      AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtNen AND p.ControllerName = m.Ma);
    -- Admin · Toàn quyền: cả 3
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @VtAdmin, m.Ma, 1, 1, 1, 1, 1, 1 FROM @Moi m
    WHERE @VtAdmin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtAdmin AND p.ControllerName = m.Ma);
COMMIT;

-- dòng 3: Ban Giám đốc hiện tại (Cấu hình chung) trừ admin — qua sp_HT_QuyenRieng_Luu (nhật ký _LS, lô phục hồi)
DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256));
INSERT @Cap
SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a
WHERE EXISTS (SELECT 1 FROM @Moi WHERE Ma = 'luong_thunhap_toancongtycontroller')
  AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL
  AND dbo.fn_HT_QuyenRieng_MienTru(a.UserName) = 0 AND dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1;
DECLARE @Id uniqueidentifier, @Json nvarchar(max);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT c.TaiKhoanId, (SELECT 'luong_thunhap_toancongtycontroller' AS c, 1 | ISNULL(r.MaThem, 0) AS t FOR JSON PATH)
    FROM @Cap c LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c.TaiKhoanId AND r.ControllerName = 'luong_thunhap_toancongtycontroller';
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'13/12/2026 chủ dự án: «Thu nhập» theo vai trò — Ban Giám đốc xem chi nhân sự toàn công ty (cấp sẵn Xem)';
    FETCH NEXT FROM cu INTO @Id, @Json;
END
CLOSE cu; DEALLOCATE cu;
SELECT DongMoi = (SELECT STRING_AGG(Ma, ', ') FROM @Moi), BgdCap = (SELECT STRING_AGG(UserName, ', ') FROM @Cap), SoLo = (SELECT COUNT(*) FROM @KQ WHERE SoThayDoi > 0);
GO

-- Kiểm: ai có dạng 2 / 3 theo chức năng mới
SELECT a.UserName,
       Mot = dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_thunhapcontroller') & 1,
       Phong = dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_thunhap_phongcontroller') & 1,
       ToanCty = dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_thunhap_toancongtycontroller') & 1,
       MienTru = dbo.fn_HT_QuyenRieng_MienTru(a.UserName)
FROM dbo.TAIKHOAN a
WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
  AND (dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_thunhap_toancongtycontroller') & 1 = 1 OR dbo.fn_HT_QuyenRieng_MienTru(a.UserName) = 1);
SELECT CoDong1 = SUM(CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(a.UserName, 'luong_thunhapcontroller') & 1 = 1 THEN 1 ELSE 0 END), TongTK = COUNT(*)
FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IS NOT NULL;
GO

/* ===== PHỤC HỒI =====
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN ('luong_thunhapcontroller', 'luong_thunhap_phongcontroller', 'luong_thunhap_toancongtycontroller');
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName IN ('luong_thunhapcontroller', 'luong_thunhap_phongcontroller', 'luong_thunhap_toancongtycontroller');
DELETE FROM dbo.SYS_MENU       WHERE ControllerName IN ('luong_thunhapcontroller', 'luong_thunhap_phongcontroller', 'luong_thunhap_toancongtycontroller');
-- BE tự quay về cách cũ (người quản lý trực tiếp / fn_QCV_LaBanGiamDoc) khi không còn dòng SYS_MENU.
*/

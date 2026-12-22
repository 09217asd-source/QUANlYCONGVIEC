/* =====================================================================================================================
   TÁCH «Nhóm · Dự án» THÀNH 2 NHÓM THEO TRÁCH NHIỆM (07/12/2026 khuya) — chủ dự án «Tách 2 nhóm»
   (sau kiểm tra «ai có quyền khởi tạo dự án và bố trí phân công đầu tiên?»: 24 tài khoản cùng toàn quyền qua «Nhóm · Dự án»).
   · «Nhóm · Dự án» (giữ nguyên Id + PHANQUYEN) đổi tên → «Nhóm · Dự án – Điều phối»: KHỞI TẠO dự án, phân công đầu tiên, lập kế hoạch, duyệt.
     Thành viên giữ: thaoltt, caotvt, vietlq, sontc, hieutc (5 người đang đủ cả Duyệt).
   · Tạo «Nhóm · Dự án – Thực hiện»: XEM dự án / kế hoạch / phân công / cây dự án; cập nhật tiến độ theo dõi, hồ sơ dự án, điều kiện triển khai,
     thành phần tham gia, ghi nhận chi phí thực tế; KHÔNG tạo / xoá dự án, KHÔNG phân công toàn công ty (phân công trong dự án mình quản lý
     đi qua «Dự án của tôi» — ngoại lệ theo dự án sẵn có, BE/Helper/DaCuaToiQuyen.cs).
     Chuyển sang: 18 người đang bị bỏ Duyệt + hienltt (chủ dự án: kế toán chỉ xem dự án/kế hoạch/phân công).
   · Quyền riêng từng người (HT_QUYEN_RIENG) giữ nguyên. Nhóm «Nhóm · Dự án (xem)» không đổi.
   · LƯU Ý: script `phanquyen_nhomchucnang_07-12.sql` đặt lại PHANQUYEN theo TÊN «Nhóm · Dự án» — chạy lại script đó sẽ tạo một nhóm «Nhóm · Dự án»
     mới KHÔNG thành viên (vô hại); đừng gán người vào nhóm đó.
   Idempotent (chạy lại không đổi thêm). Sao lưu: _bk_NHOMQUYEN_DUAN_20261207 (thành viên trước tách). Phục hồi: khối cuối tệp.
   Mã: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê.
   Đã chạy: DEV 07/12/2026 ✓ (chạy 2 lần, lần 2 không đổi) · PROD 07/12/2026 ✓ (chủ dự án «Chạy PROD cả hai»; 5 Điều phối + 19 Thực hiện, chạy lại không đổi)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @tenCu NVARCHAR(100) = N'Nhóm · Dự án', @tenDp NVARCHAR(100) = N'Nhóm · Dự án – Điều phối', @tenTh NVARCHAR(100) = N'Nhóm · Dự án – Thực hiện';

DECLARE @m TABLE (C VARCHAR(256) PRIMARY KEY, Ma INT);
INSERT @m VALUES
 ('dashboardduancontroller',33),('quanlyduancontroller',33),('theodoiduancontroller',37),('cayduancontroller',33),('tiendoduancontroller',33),
 ('quanlyduan_quahancontroller',5),('quanlyduan_cohoicontroller',1),('chudautucontroller',1),('hosoduancontroller',15),('hosomaucontroller',1),
 ('hosokythuatcontroller',33),('kehoachcontroller',33),('phancongduancontroller',33),('quanlyduan_dieukientrienkhaicontroller',5),('thanhphanthamgiacontroller',7),
 ('giaidoanduancontroller',1),('congviectronggiaidoancontroller',1),('kehoachmaucontroller',1),('kehoachmau_chitietcontroller',1),
 ('thongkeketquacongviecduancontroller',33),('nhansuchinhlycontroller',1),('noilamviecchinhlycontroller',1),('congvieccontroller',1),('chamcongchinhlycontroller',33),
 ('kehoachchiphicontroller',1),('chiphiduancontroller',33),('ghinhanchiphithucteduancontroller',7),('loaiduancontroller',1),
 ('thongkesogiocongtheoduancontroller',33),('dashboardcongvieccontroller',33);
DECLARE @dp TABLE (U VARCHAR(256) PRIMARY KEY);
INSERT @dp VALUES ('thaoltt'),('caotvt'),('vietlq'),('sontc'),('hieutc');

BEGIN TRAN;
    DECLARE @idDp UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi IN (@tenCu, @tenDp) AND ISNULL(IsDeleted, 0) = 0 ORDER BY CASE WHEN TenGoi = @tenDp THEN 0 ELSE 1 END);
    IF @idDp IS NULL THROW 50001, N'Không thấy «Nhóm · Dự án».', 1;

    IF OBJECT_ID('dbo._bk_NHOMQUYEN_DUAN_20261207') IS NULL
        SELECT g.*, NgaySaoLuu = GETDATE() INTO dbo._bk_NHOMQUYEN_DUAN_20261207 FROM dbo.HT_TAIKHOAN_NHOMQUYEN g WHERE g.VaiTroId = @idDp;

    UPDATE dbo.VAITRO SET TenGoi = @tenDp, NgaySua = GETDATE(), NguoiSua = 'claude:tach-duan' WHERE Id = @idDp AND TenGoi <> @tenDp;

    IF NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE TenGoi = @tenTh AND ISNULL(IsDeleted, 0) = 0)
        INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (NEWID(), @tenTh, GETDATE(), 'claude:tach-duan', 1, 0);
    DECLARE @idTh UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @tenTh AND ISNULL(IsDeleted, 0) = 0);

    DELETE FROM dbo.PHANQUYEN WHERE VaiTroId = @idTh;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @idTh, m.C, CAST(m.Ma & 1 AS BIT), CAST(m.Ma & 2 AS BIT), CAST(m.Ma & 4 AS BIT), CAST(m.Ma & 8 AS BIT), CAST(m.Ma & 16 AS BIT), CAST(m.Ma & 32 AS BIT)
    FROM @m m WHERE EXISTS (SELECT 1 FROM dbo.SYS_MENU S WHERE S.ControllerName = m.C AND S.IsActived = 1);

    -- thành viên «Điều phối» không thuộc 5 người → chuyển sang «Thực hiện»
    INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua, NgaySua)
    SELECT g.TaiKhoanId, @idTh, 'claude:tach-duan', GETDATE()
    FROM dbo.HT_TAIKHOAN_NHOMQUYEN g JOIN dbo.TAIKHOAN t ON t.Id = g.TaiKhoanId
    WHERE g.VaiTroId = @idDp AND LOWER(t.UserName) NOT IN (SELECT U FROM @dp)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN x WHERE x.TaiKhoanId = g.TaiKhoanId AND x.VaiTroId = @idTh);
    DELETE g FROM dbo.HT_TAIKHOAN_NHOMQUYEN g JOIN dbo.TAIKHOAN t ON t.Id = g.TaiKhoanId
    WHERE g.VaiTroId = @idDp AND LOWER(t.UserName) NOT IN (SELECT U FROM @dp);
COMMIT;

SELECT v.TenGoi, (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id) SoChucNang,
       (SELECT STRING_AGG(t.UserName, ',') FROM dbo.HT_TAIKHOAN_NHOMQUYEN g JOIN dbo.TAIKHOAN t ON t.Id = g.TaiKhoanId WHERE g.VaiTroId = v.Id) ThanhVien
FROM dbo.VAITRO v WHERE v.TenGoi IN (@tenDp, @tenTh) AND ISNULL(v.IsDeleted, 0) = 0;

/* ===== PHỤC HỒI (về như trước tách) =====
DECLARE @idDp UNIQUEIDENTIFIER = (SELECT TOP 1 VaiTroId FROM dbo._bk_NHOMQUYEN_DUAN_20261207);
DECLARE @idTh UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = N'Nhóm · Dự án – Thực hiện' AND ISNULL(IsDeleted, 0) = 0);
BEGIN TRAN;
  UPDATE dbo.VAITRO SET TenGoi = N'Nhóm · Dự án' WHERE Id = @idDp;
  INSERT dbo.HT_TAIKHOAN_NHOMQUYEN (TaiKhoanId, VaiTroId, NguoiSua, NgaySua)
  SELECT b.TaiKhoanId, b.VaiTroId, b.NguoiSua, b.NgaySua FROM dbo._bk_NHOMQUYEN_DUAN_20261207 b
  WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_NHOMQUYEN x WHERE x.TaiKhoanId = b.TaiKhoanId AND x.VaiTroId = b.VaiTroId);
  DELETE FROM dbo.HT_TAIKHOAN_NHOMQUYEN WHERE VaiTroId = @idTh;
  DELETE FROM dbo.PHANQUYEN WHERE VaiTroId = @idTh;
  DELETE FROM dbo.VAITRO WHERE Id = @idTh;
COMMIT;
*/

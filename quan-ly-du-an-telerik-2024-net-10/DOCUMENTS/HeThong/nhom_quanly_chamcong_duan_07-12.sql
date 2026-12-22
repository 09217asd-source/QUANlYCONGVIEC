/* =====================================================================================================================
   NHÓM QUYỀN «Nhóm · Quản lý chấm công dự án» (07/12/2026)
   Chủ dự án: «tạo cho tôi nhóm quyền mặc định quản lý chấm công dự án trong PROD để cấu hình nhanh cho các tài khoản».
   · Dành cho người được CEO phân công quản lý chấm công / sản lượng tại dự án (CL_CHAMNHANH_QUANLY). Khác «Nhóm · Chấm công»
     (chấm công VĂN PHÒNG: máy chấm công, ngày công, duyệt nghỉ phép / WFH toàn công ty, loại phép) — nhóm này KHÔNG gồm phần đó.
   · Phạm vi dữ liệu theo DỰ ÁN vẫn do CL_CHAMNHANH_QUANLY + fn_CL_DACT_ChucNang quyết định (Chấm công nhanh, Nhập nhanh sản lượng,
     «Dự án của tôi» xét trong SQL); nhóm này chỉ mở các MÀN / menu «Chấm công – Sản lượng dự án» + xem dự án để vào làm việc.
   · Không có: Xoá dữ liệu chấm công, Bảng tiền công sản lượng (số tiền lương), chi phí / kế hoạch chi phí (mở qua «Dự án của tôi»
     theo chức năng từng người), sửa dự án.
   · Gán cho tài khoản: /VaiTro › «Phân quyền từng người» (nhóm cộng dồn) hoặc EXEC sp_HT_NhomQuyen_Luu @iCheDo='THEM'.
   · Idempotent: tạo vai trò nếu chưa có (theo TÊN), đặt lại PHANQUYEN của RIÊNG vai trò này. Chỉ chức năng có trong SYS_MENU đang bật.
   Mã: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê.
   Phục hồi: DELETE PHANQUYEN + HT_TAIKHOAN_NHOMQUYEN của vai trò rồi xoá mềm VAITRO (UPDATE IsDeleted=1) — vai trò mới, không đè gì cũ.
   Đã chạy: DEV 07/12 (13 chức năng — DEV không có menu theodoiduan) · PROD 07/12 (chủ dự án «tạo … trong PROD»; 14 chức năng, VaiTroId 848FD354-B946-4059-A09A-A0C5C15D31A5)
   ===================================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @ten NVARCHAR(100) = N'Nhóm · Quản lý chấm công dự án';
DECLARE @m TABLE (C VARCHAR(256) PRIMARY KEY, Ma INT);
INSERT @m VALUES
 -- menu «Chấm công – Sản lượng dự án»
 ('chamcongchinhlycontroller', 63),          -- Dữ liệu chấm công lao động: toàn quyền (07/12 quyen_chamcong_sanluong_toanquyen, trước 55)
 ('chamcongnhansuchinhlycontroller', 63),    -- Chấm công sản lượng: toàn quyền (07/12, trước 55)
 ('bangcongcontroller', 63),                 -- Bảng công dự án: toàn quyền (07/12, trước 53)
 ('nhansuchinhlycontroller', 63),            -- Nhân lực dự án & phân bổ: toàn quyền (07/12, trước 7)
 ('noilamviecchinhlycontroller', 63),        -- Nơi làm việc: toàn quyền (07/12, trước 1)
 ('congvieccontroller', 63),                 -- Công việc dự án & quy đổi: toàn quyền (07/12 toàn quyền nhóm; trước 7, trước nữa 3)
 -- chấm công hiện trường của người trong dự án (duyệt)
 ('chamcongtaihientruongcontroller', 49),
 -- xem dự án để làm việc (không sửa)
 ('theodoiduancontroller', 1), ('quanlyduancontroller', 1), ('phancongduancontroller', 1), ('tiendoduancontroller', 33),
 -- thống kê giờ công / OT theo dự án
 ('thongkesogiocongtheoduancontroller', 33), ('sogiocongnhanviensovoiduancontroller', 33), ('thongkecongviecotcontroller', 33);

BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0)
        INSERT dbo.VAITRO (Id, TenGoi, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (NEWID(), @ten, GETDATE(), 'claude:nhom-qlcc-duan-0712', 1, 0);
    DECLARE @vt UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE TenGoi = @ten AND ISNULL(IsDeleted, 0) = 0);
    DELETE dbo.PHANQUYEN WHERE VaiTroId = @vt;
    INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
    SELECT NEWID(), @vt, M.C,
           CAST(M.Ma & 1 AS BIT), CAST(M.Ma & 2 AS BIT), CAST(M.Ma & 4 AS BIT), CAST(M.Ma & 8 AS BIT), CAST(M.Ma & 16 AS BIT), CAST(M.Ma & 32 AS BIT)
    FROM @m M JOIN (SELECT DISTINCT ControllerName FROM dbo.SYS_MENU WHERE IsActived = 1) S ON S.ControllerName = M.C;
COMMIT;

SELECT V.TenGoi, CAST(V.Id AS VARCHAR(36)) Id, COUNT(P.Id) SoChucNang
FROM dbo.VAITRO V LEFT JOIN dbo.PHANQUYEN P ON P.VaiTroId = V.Id
WHERE V.TenGoi = @ten AND ISNULL(V.IsDeleted, 0) = 0 GROUP BY V.TenGoi, V.Id;

/* 15/12/2026 — «Kho lưu trữ & Hiệu năng máy chủ» · CẤT KHO · DỌN · PHỤC HỒI (BE/Helper/LuuTru/CatKhoDonDep.cs)
   Chủ dự án: «cái nào cất kho thì cho admin cất kho và xoá luôn khi cất» · «đóng gói tuần tự từng năm cũ nhất» · «khi nào cần thì phục hồi lại».
   1. Bảng lịch sử HT_LUUTRU_LICHSU (mọi lần cất / xoá / tải về / tải lên / phục hồi / xoá gói — ai, khi nào, gói nào, SHA-256).
   2. Chức năng cauhinhhethong_kholuutrucontroller bật thêm thao tác: Xoá (cất + xoá trên máy chủ), Cập nhật (tải gói lên + phục hồi),
      Thống kê (tải gói về). Admin bật / tắt từng thao tác ở Phân quyền; vai trò ADMIN_TOANQUYEN đã có đủ 6 quyền từ kholuutru_quyen_15-12.sql.
   Idempotent. Đã chạy: DEV 15/12/2026 · PROD 15/12/2026 (chủ dự án «Chạy PROD»).
   PHỤC HỒI: UPDATE dbo.SYS_MENU SET CoXoa = 0, CoCapNhat = 0, CoThongKe = 0 WHERE ControllerName = 'cauhinhhethong_kholuutrucontroller';
             (bảng lịch sử giữ lại — chỉ ghi thêm) */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_LUUTRU_LICHSU', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_LUUTRU_LICHSU (
        Id            BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_LUUTRU_LICHSU PRIMARY KEY,
        Luc           DATETIME2(0)   NOT NULL CONSTRAINT DF_HT_LUUTRU_LICHSU_Luc DEFAULT (SYSDATETIME()),
        Ma            VARCHAR(20)    NOT NULL,      -- LOG / JOB / CHUPANH / TEP / BK / TEMP / GOI / PHUCHOI
        Nam           INT            NULL,
        TenGoi        NVARCHAR(200)  NULL,
        TrangThai     VARCHAR(20)    NOT NULL,      -- DA_CAT / DA_XOA / TAI_VE / TAI_LEN / DA_PHUCHOI / XOA_GOI / LOI
        SoDong        BIGINT         NOT NULL CONSTRAINT DF_HT_LUUTRU_LICHSU_SoDong DEFAULT (0),
        KichThuoc     BIGINT         NOT NULL CONSTRAINT DF_HT_LUUTRU_LICHSU_KT DEFAULT (0),
        Sha256        VARCHAR(64)    NULL,
        ChiTiet       NVARCHAR(2000) NULL,
        NguoiThucHien NVARCHAR(100)  NOT NULL,
        Ip            VARCHAR(64)    NULL,
        MayChu        NVARCHAR(100)  NULL
    );
    CREATE INDEX IX_HT_LUUTRU_LICHSU_Goi ON dbo.HT_LUUTRU_LICHSU (TenGoi);
END
GO
UPDATE dbo.SYS_MENU SET CoXoa = 1, CoCapNhat = 1, CoThongKe = 1
WHERE ControllerName = 'cauhinhhethong_kholuutrucontroller' AND (CoXoa = 0 OR CoCapNhat = 0 OR CoThongKe = 0);
-- quyền vai trò Admin · Toàn quyền (đã có từ bản quyền 15/12; bảo đảm đủ 6)
UPDATE P SET IsXem = 1, IsThem = 1, IsCapNhat = 1, IsXoa = 1, IsDuyet = 1, IsThongKe = 1
FROM dbo.PHANQUYEN P JOIN dbo.VAITRO V ON V.Id = P.VaiTroId AND V.Ma = 'ADMIN_TOANQUYEN'
WHERE P.ControllerName = 'cauhinhhethong_kholuutrucontroller';
SELECT m.ControllerName, m.CoXem, m.CoCapNhat, m.CoXoa, m.CoThongKe,
       (SELECT COUNT(*) FROM dbo.PHANQUYEN p WHERE p.ControllerName = m.ControllerName AND p.IsXoa = 1) AS SoVaiTroXoa,
       CASE WHEN OBJECT_ID('dbo.HT_LUUTRU_LICHSU','U') IS NULL THEN 0 ELSE 1 END AS CoBangLichSu
FROM dbo.SYS_MENU m WHERE m.ControllerName = 'cauhinhhethong_kholuutrucontroller';

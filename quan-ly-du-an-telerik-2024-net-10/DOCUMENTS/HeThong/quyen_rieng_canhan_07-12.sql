/* =====================================================================================================================
   07/12/2026 — PHÂN QUYỀN RIÊNG TỪNG NGƯỜI (THU HẸP)
   Chủ dự án: «thêm chức năng phân quyền cho từng cá nhân: thao tác chỉ được phép những quyền nào dù đã có trong nhóm quyền».
   Vai trò cho Xem + Thêm + Sửa + Xoá ở một màn, riêng người A chỉ Xem + Thêm  →  dòng HT_QUYEN_RIENG (A, màn, MaBo = 4|8).
   CHỈ THU HẸP (bỏ bớt thao tác), không cấp thêm. MaBo = bit thao tác BỊ BỎ: 1 Xem · 2 Thêm · 4 Sửa · 8 Xoá · 16 Duyệt · 32 Thống kê
   (bỏ Xem = bỏ hết 63 — không cho thao tác trên màn không được xem).

   Áp ở đâu (một chỗ, BE + FE cùng thấy):
     • dbo.fn_HT_UYQUYEN_QuyenVaiTro  — quyền vai trò của MỘT tài khoản đã trừ phần thu hẹp của chính người đó
       ⇒ dùng chung bởi quyền hiệu lực, menu, uỷ quyền (người bị thu hẹp không uỷ được thao tác đã bị bỏ), menu thông báo,
         fn_VITRI_QuyenNhanSu, fn_TS_LaQuanLyTS, sp_HT_UYQUYEN_QuyenCuaToi / _Luu.
     • dbo.sp_HT_UYQUYEN_QuyenHieuLuc — BE AttributePermission + FE GetPhanQuyen đọc SP này: trừ thêm lần cuối theo NGƯỜI THẬT
       (@UserId) ⇒ thu hẹp áp cả lên quyền nhận qua uỷ quyền. «Làm thay» (@LamThayChoId): quyền = quyền vai trò người uỷ quyền
       (đã trừ thu hẹp của người uỷ quyền) ∩ phạm vi, rồi trừ thu hẹp của người thật đang thao tác ⇒ lấy phần chặt hơn của cả hai.
     • dbo.sp_HT_UYQUYEN_Menu — màn bị bỏ Xem biến khỏi menu.
     Không thu hẹp nào → hai SP trả ĐÚNG SP cũ như trước (không đổi quyền của ai).
   Miễn trừ (07/12 chủ dự án «mặc định cho phép admin hoặc ceo được thao tác»): dbo.fn_HT_QuyenRieng_MienTru = 1 khi UserName là
     'ceo' hoặc 'admin' (luôn, KHÔNG phụ thuộc cờ ADMIN_LA_CEO) hoặc dbo.fn_HT_LaCeo = 1 → toàn quyền mặc định, không bị thu hẹp (cả khi lỡ có dòng).
   Hạn chế riêng THẮNG mọi nguồn quyền (07/12 «… ràng buộc theo nguyên tắc này dù có quyền thuộc nhóm chung nào đó»):
     sp_HT_UYQUYEN_QuyenHieuLuc trả thêm dòng đánh dấu ControllerName = 'qr:<controller>' (cột Is* = 1 là thao tác BỊ BỎ, gộp người thật
     + người được làm thay) — chỉ khi có thu hẹp, không có thì trả y như cũ. BE AttributePermission chặn trước cả đường phân hệ (X-SB-PH)
     và ngoại lệ «Dự án của tôi» (DaCuaToiQuyen); FE GetPhanQuyen trừ đúng các bit đó khi xét theo quyền phân hệ.
   Kiểm soát: mỗi lần lưu = một «lô» trong HT_QUYEN_RIENG_LS (cũ → mới, lý do bắt buộc, ai, khi) + PHỤC HỒI theo lô
     (chỉ trả ô mà giá trị hiện vẫn là giá trị của lô đó).
     AI ĐƯỢC SỬA (07/12 chủ dự án «chỉ có admin hoặc ceo mặc định được thực hiện thao tác phân quyền này»): CHỈ tài khoản ceo / admin
     (lưu + phục hồi chặn 52130 / 52140 trong SP; FE chỉ hiện nút cho ceo / admin). Admin không tự sửa chính mình (trừ khi như CEO).
     Route: BE api/vaitro/tracuu-quyenrieng* (đọc: Xem trang Vai trò; lưu/phục hồi: Cập nhật trang Vai trò + ceo/admin trong SP), không quyền mới.
   Hiệu lực: lưu / phục hồi xoá ngay bộ nhớ quyền BE («quyen:<Id>») + FE (<user>_role*, _menu*) của người đó → lần mở trang kế tiếp đã đúng.
     Đang «làm thay» cho người bị thu hẹp: bộ nhớ làm thay tự hết sau vài phút (BE) / theo giờ nhớ FE.
   07/12 (lượt 3 — chủ dự án «nâng cấp chức năng phân quyền … kiểm soát phân quyền toàn diện đến từng cá nhân»; chọn mô hình
     «vai trò làm mẫu ± riêng»): thêm cột MaThem = thao tác CẤP THÊM riêng (vai trò không có). Quyền vai trò của một người =
     (vai trò | MaThem) & ~MaBo — thu hẹp luôn thắng. Màn quản lý: /VaiTro › tab «Phân quyền từng người» (sb-quyen-canhan.js).
     Danh sách người + số ô riêng: dbo.sp_HT_QuyenRieng_DanhSach.
   07/12 (lượt 4 — chủ dự án «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra» + «Thiết lập bổ sung những nhóm
     quyền chấm công, quyền tài chính… và phân bổ các bộ phận lại»):
     · MIỄN TRỪ / AI ĐƯỢC SỬA: CHỈ tài khoản admin (ceo KHÔNG còn toàn quyền mặc định — ceo theo vai trò «Điều hành (CEO)» ± riêng như mọi người).
     · NHÓM QUYỀN CỘNG DỒN: bảng HT_TAIKHOAN_NHOMQUYEN — ngoài vai trò chính (TAIKHOAN.VaiTroId) mỗi người có thể thêm các nhóm quyền chức năng
       (VAITRO «Nhóm · Chấm công», «Nhóm · Tài chính – Kế toán»…). Quyền vai trò = OR mọi vai trò/nhóm → | MaThem → & ~MaBo.
       Gán/bỏ nhóm + đổi vai trò chính: sp_HT_NhomQuyen_Luu (nhiều người một lần, lý do, lịch sử) / sp_HT_NhomQuyen_PhucHoi.
   Idempotent (bảng IF NOT EXISTS, CREATE OR ALTER). Sao lưu định nghĩa cũ: _saoluu_quyen_hieuluc_truoc_quyenrieng_07-12.sql
   Đã chạy: DEV 07/12/2026  ·  PROD 07/12/2026 (chủ dự án «Chạy lên PROD»; md5 OBJECT_DEFINITION DEV = PROD 22/22 đối tượng; quyền hiệu lực 25 TK PROD y hệt trước; sao lưu _saoluu_quyen_rieng_PROD_truoc_chay_07-12.sql)
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HT_QUYEN_RIENG', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_QUYEN_RIENG (
        TaiKhoanId     UNIQUEIDENTIFIER NOT NULL,
        ControllerName VARCHAR(256)     NOT NULL,
        MaBo           INT              NOT NULL,
        LyDo           NVARCHAR(500)    NULL,
        NguoiSua       VARCHAR(256)     NULL,
        NgaySua        DATETIME         NOT NULL CONSTRAINT DF_HT_QUYEN_RIENG_NgaySua DEFAULT GETDATE(),
        CONSTRAINT PK_HT_QUYEN_RIENG PRIMARY KEY (TaiKhoanId, ControllerName)
    );
END
GO
IF OBJECT_ID('dbo.HT_QUYEN_RIENG_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HT_QUYEN_RIENG_LS (
        Id             UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_QUYEN_RIENG_LS PRIMARY KEY DEFAULT NEWID(),
        Lo             UNIQUEIDENTIFIER NOT NULL,
        TaiKhoanId     UNIQUEIDENTIFIER NOT NULL,
        ControllerName VARCHAR(256)     NOT NULL,
        MaBoCu         INT              NOT NULL,
        MaBoMoi        INT              NOT NULL,
        LyDo           NVARCHAR(500)    NULL,
        Nguoi          VARCHAR(256)     NOT NULL,
        Luc            DATETIME         NOT NULL CONSTRAINT DF_HT_QUYEN_RIENG_LS_Luc DEFAULT GETDATE(),
        DaPhucHoi      BIT              NOT NULL CONSTRAINT DF_HT_QUYEN_RIENG_LS_PH DEFAULT 0,
        NguoiPhucHoi   VARCHAR(256)     NULL,
        LucPhucHoi     DATETIME         NULL
    );
    CREATE INDEX IX_HT_QUYEN_RIENG_LS_TK ON dbo.HT_QUYEN_RIENG_LS (TaiKhoanId, Luc DESC);
    CREATE INDEX IX_HT_QUYEN_RIENG_LS_Lo ON dbo.HT_QUYEN_RIENG_LS (Lo);
END
GO

-- 07/12 lượt 3: cấp thêm riêng
IF COL_LENGTH('dbo.HT_QUYEN_RIENG', 'MaThem') IS NULL
    ALTER TABLE dbo.HT_QUYEN_RIENG ADD MaThem INT NOT NULL CONSTRAINT DF_HT_QUYEN_RIENG_MaThem DEFAULT 0;
GO
IF COL_LENGTH('dbo.HT_QUYEN_RIENG_LS', 'MaThemCu') IS NULL
    ALTER TABLE dbo.HT_QUYEN_RIENG_LS ADD MaThemCu INT NOT NULL CONSTRAINT DF_HT_QUYEN_RIENG_LS_ThemCu DEFAULT 0,
                                          MaThemMoi INT NOT NULL CONSTRAINT DF_HT_QUYEN_RIENG_LS_ThemMoi DEFAULT 0;
GO

-- 07/12 lượt 4: nhóm quyền cộng dồn (ngoài vai trò chính) + lịch sử gán
IF OBJECT_ID('dbo.HT_TAIKHOAN_NHOMQUYEN', 'U') IS NULL
    CREATE TABLE dbo.HT_TAIKHOAN_NHOMQUYEN (
        TaiKhoanId UNIQUEIDENTIFIER NOT NULL,
        VaiTroId   UNIQUEIDENTIFIER NOT NULL,
        NguoiSua   VARCHAR(256) NULL,
        NgaySua    DATETIME NOT NULL CONSTRAINT DF_HT_TAIKHOAN_NHOMQUYEN_NgaySua DEFAULT GETDATE(),
        CONSTRAINT PK_HT_TAIKHOAN_NHOMQUYEN PRIMARY KEY (TaiKhoanId, VaiTroId));
GO
IF OBJECT_ID('dbo.HT_TAIKHOAN_NHOMQUYEN_LS', 'U') IS NULL
    CREATE TABLE dbo.HT_TAIKHOAN_NHOMQUYEN_LS (
        Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HT_TAIKHOAN_NHOMQUYEN_LS_Id DEFAULT NEWID() PRIMARY KEY,
        Lo          UNIQUEIDENTIFIER NOT NULL,
        TaiKhoanId  UNIQUEIDENTIFIER NOT NULL,
        VaiTroCu    UNIQUEIDENTIFIER NULL,     -- vai trò chính trước / sau
        VaiTroMoi   UNIQUEIDENTIFIER NULL,
        NhomCu      NVARCHAR(MAX) NULL,        -- JSON mảng VaiTroId nhóm cộng dồn trước / sau
        NhomMoi     NVARCHAR(MAX) NULL,
        LyDo        NVARCHAR(500) NULL,
        Nguoi       VARCHAR(256) NULL,
        Luc         DATETIME NOT NULL CONSTRAINT DF_HT_TAIKHOAN_NHOMQUYEN_LS_Luc DEFAULT GETDATE(),
        DaPhucHoi   BIT NOT NULL CONSTRAINT DF_HT_TAIKHOAN_NHOMQUYEN_LS_PH DEFAULT 0,
        NguoiPhucHoi VARCHAR(256) NULL,
        LucPhucHoi  DATETIME NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HT_TAIKHOAN_NHOMQUYEN_LS_Tk')
    CREATE INDEX IX_HT_TAIKHOAN_NHOMQUYEN_LS_Tk ON dbo.HT_TAIKHOAN_NHOMQUYEN_LS (TaiKhoanId, Luc DESC);
GO

/* 07/12 lượt 4 (chủ dự án «mặc định các tài khoản được xử lý và thực hiện các công việc, các chức năng thống kê riêng cho các cá nhân, trong
   phòng để theo dõi kết quả, các chức năng thông báo đến mình… muốn có quyền thêm thì bổ sung lại»): vai trò «Nhân viên (cơ bản)» (đang bật)
   là NHÓM MẶC ĐỊNH cộng dồn cho MỌI tài khoản còn hoạt động (trừ admin). Chưa có vai trò này (chưa chạy phanquyen_nhomchucnang_07-12.sql)
   → không áp gì, quyền mọi người như cũ. */
CREATE OR ALTER FUNCTION dbo.fn_HT_NhomQuyen_MacDinh()
RETURNS TABLE
AS RETURN
    SELECT TOP 1 V.Id VaiTroId FROM dbo.VAITRO V
    WHERE V.TenGoi = N'Nhân viên (cơ bản)' AND ISNULL(V.IsDeleted, 0) = 0 AND V.IsActived = 1 ORDER BY V.NgayTao;
GO

/* 07/12 lượt 4: nhóm quyền cộng dồn còn hiệu lực của một tài khoản (gán riêng + nhóm mặc định; đang bật, khác vai trò chính) */
CREATE OR ALTER FUNCTION dbo.fn_HT_NhomQuyen_CongDon(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT N.VaiTroId
    FROM dbo.HT_TAIKHOAN_NHOMQUYEN N
    JOIN dbo.VAITRO V ON V.Id = N.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0 AND V.IsActived = 1
    JOIN dbo.TAIKHOAN T ON T.Id = N.TaiKhoanId AND T.IsDeleted = 0 AND T.IsActived = 1
    WHERE N.TaiKhoanId = @UserId AND (T.VaiTroId IS NULL OR T.VaiTroId <> N.VaiTroId)
    UNION
    SELECT M.VaiTroId
    FROM dbo.fn_HT_NhomQuyen_MacDinh() M
    JOIN dbo.TAIKHOAN T ON T.Id = @UserId AND T.IsDeleted = 0 AND T.IsActived = 1 AND LOWER(T.UserName) <> 'admin'
    WHERE T.VaiTroId IS NULL OR T.VaiTroId <> M.VaiTroId;
GO

/* 07/12 lượt 4 (chủ dự án «admin … toàn quyền hệ thống, bỏ quyền của ceo ra»): CHỈ admin = toàn quyền mặc định, không thu hẹp.
   (trước đó: ceo / admin / như CEO) */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenRieng_MienTru(@UserName VARCHAR(256))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(@UserName, '')))) = 'admin' THEN 1 ELSE 0 END;
END
GO

/* Phần thu hẹp đang có hiệu lực của một tài khoản (bỏ qua ceo / admin / như CEO) */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenRieng_Bo(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT R.ControllerName, R.MaBo
    FROM dbo.HT_QUYEN_RIENG R
    JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId
    WHERE R.TaiKhoanId = @UserId AND R.MaBo <> 0 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 0;
GO

/* 07/12 lượt 3: phần CẤP THÊM riêng đang có hiệu lực (bỏ qua ceo / admin / như CEO — họ đã toàn quyền) */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenRieng_Them(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    SELECT R.ControllerName, R.MaThem
    FROM dbo.HT_QUYEN_RIENG R
    JOIN dbo.TAIKHOAN T ON T.Id = R.TaiKhoanId
    WHERE R.TaiKhoanId = @UserId AND R.MaThem <> 0 AND dbo.fn_HT_QuyenRieng_MienTru(T.UserName) = 0;
GO

/* Quyền VAI TRÒ của một tài khoản đang hoạt động (đúng như sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser khi không có quyền riêng)
   07/12: trừ phần thu hẹp riêng · 07/12 lượt 3: cộng phần cấp thêm riêng — (vai trò | MaThem) & ~MaBo */
CREATE OR ALTER FUNCTION dbo.fn_HT_UYQUYEN_QuyenVaiTro(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    WITH VT0 AS (
        SELECT PQ.ControllerName,
               CASE WHEN PQ.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN PQ.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN PQ.IsCapNhat = 1 THEN 4 ELSE 0 END
             + CASE WHEN PQ.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN PQ.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN PQ.IsThongKe = 1 THEN 32 ELSE 0 END Ma
        FROM dbo.TAIKHOAN TK
        JOIN dbo.PHANQUYEN PQ ON PQ.VaiTroId = TK.VaiTroId
        WHERE TK.Id = @UserId AND TK.IsDeleted = 0 AND TK.IsActived = 1
        UNION ALL   -- 07/12 lượt 4: nhóm quyền cộng dồn
        SELECT PQ.ControllerName,
               CASE WHEN PQ.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN PQ.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN PQ.IsCapNhat = 1 THEN 4 ELSE 0 END
             + CASE WHEN PQ.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN PQ.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN PQ.IsThongKe = 1 THEN 32 ELSE 0 END
        FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId) N JOIN dbo.PHANQUYEN PQ ON PQ.VaiTroId = N.VaiTroId),
    VT AS (
        SELECT ControllerName, MAX(Ma & 1) | MAX(Ma & 2) | MAX(Ma & 4) | MAX(Ma & 8) | MAX(Ma & 16) | MAX(Ma & 32) Ma
        FROM VT0 GROUP BY ControllerName),
    TH AS (
        SELECT H.ControllerName, H.MaThem
        FROM dbo.fn_HT_QuyenRieng_Them(@UserId) H
        WHERE EXISTS (SELECT 1 FROM dbo.TAIKHOAN TK WHERE TK.Id = @UserId AND TK.IsDeleted = 0 AND TK.IsActived = 1)),
    G AS (
        SELECT COALESCE(VT.ControllerName, TH.ControllerName) ControllerName,
               (ISNULL(VT.Ma, 0) | ISNULL(TH.MaThem, 0)) & ~ISNULL(B.MaBo, 0) Ma
        FROM VT FULL JOIN TH ON TH.ControllerName = VT.ControllerName
        LEFT JOIN dbo.fn_HT_QuyenRieng_Bo(@UserId) B ON B.ControllerName = COALESCE(VT.ControllerName, TH.ControllerName))
    SELECT ControllerName,
           CAST(Ma & 1 AS BIT) IsXem, CAST(Ma & 2 AS BIT) IsThem, CAST(Ma & 4 AS BIT) IsCapNhat,
           CAST(Ma & 8 AS BIT) IsXoa, CAST(Ma & 16 AS BIT) IsDuyet, CAST(Ma & 32 AS BIT) IsThongKe
    FROM G;
GO

/* Quyền HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser (BE TAIKHOANService.GetPhanQuyen gọi SP này).
   Bình thường: quyền vai trò ∪ quyền nhận.   Làm thay (@LamThayChoId): CHỈ quyền nhận từ người đó (không cộng quyền mình).
   07/12: cuối cùng trừ phần thu hẹp riêng của @UserId (người thật) — áp cả lên quyền nhận / làm thay. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_QuyenHieuLuc
    @UserId UNIQUEIDENTIFIER,
    @LamThayChoId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 06/12 (lượt 2, khi chạy PROD): không làm thay + không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (kể cả dòng trùng do PHANQUYEN
    -- có 2 dòng cùng vai trò × màn — PROD 3 màn / 23 tài khoản; FE/BE lấy dòng đầu). Không đổi quyền của ai khi chưa dùng uỷ quyền.
    -- 07/12: … và không có thu hẹp riêng
    IF @LamThayChoId IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Bo(@UserId))
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(@UserId))   -- 07/12 lượt 3
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId)) -- 07/12 lượt 4
    BEGIN
        EXEC dbo.sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser @UserId = @UserId;
        RETURN;
    END
    ;WITH Nguon AS
    (
        SELECT ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe
        FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@UserId) WHERE @LamThayChoId IS NULL
        UNION ALL
        SELECT ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe
        FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, @LamThayChoId)
    ), Gop AS
    (
        SELECT ControllerName,
               MAX(CAST(IsXem AS INT)) IsXem, MAX(CAST(IsThem AS INT)) IsThem, MAX(CAST(IsCapNhat AS INT)) IsCapNhat,
               MAX(CAST(IsXoa AS INT)) IsXoa, MAX(CAST(IsDuyet AS INT)) IsDuyet, MAX(CAST(IsThongKe AS INT)) IsThongKe
        FROM Nguon GROUP BY ControllerName
    )
    SELECT QU.ControllerName,
           CAST(CASE WHEN ISNULL(G.IsXem, 0) = 1     AND ISNULL(B.MaBo, 0) & 1  = 0 THEN 1 ELSE 0 END AS BIT) IsXem,
           CAST(CASE WHEN ISNULL(G.IsThem, 0) = 1    AND ISNULL(B.MaBo, 0) & 2  = 0 THEN 1 ELSE 0 END AS BIT) IsThem,
           CAST(CASE WHEN ISNULL(G.IsCapNhat, 0) = 1 AND ISNULL(B.MaBo, 0) & 4  = 0 THEN 1 ELSE 0 END AS BIT) IsCapNhat,
           CAST(CASE WHEN ISNULL(G.IsXoa, 0) = 1     AND ISNULL(B.MaBo, 0) & 8  = 0 THEN 1 ELSE 0 END AS BIT) IsXoa,
           CAST(CASE WHEN ISNULL(G.IsDuyet, 0) = 1   AND ISNULL(B.MaBo, 0) & 16 = 0 THEN 1 ELSE 0 END AS BIT) IsDuyet,
           CAST(CASE WHEN ISNULL(G.IsThongKe, 0) = 1 AND ISNULL(B.MaBo, 0) & 32 = 0 THEN 1 ELSE 0 END AS BIT) IsThongKe
    FROM dbo.SYS_MENU QU
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON QU.NhomQuyenId = NQ.Id AND NQ.IsActived = 1
    LEFT JOIN Gop G ON G.ControllerName = QU.ControllerName
    LEFT JOIN dbo.fn_HT_QuyenRieng_Bo(@UserId) B ON B.ControllerName = QU.ControllerName
    WHERE QU.IsActived = 1
    UNION ALL   -- 07/12: dòng đánh dấu hạn chế riêng (thắng quyền phân hệ / ngoại lệ dự án): người thật + người được làm thay
    SELECT 'qr:' + LOWER(X.ControllerName),
           CAST(MAX(X.MaBo & 1)  AS BIT), CAST(MAX(X.MaBo & 2) / 2 AS BIT), CAST(MAX(X.MaBo & 4) / 4 AS BIT),
           CAST(MAX(X.MaBo & 8) / 8 AS BIT), CAST(MAX(X.MaBo & 16) / 16 AS BIT), CAST(MAX(X.MaBo & 32) / 32 AS BIT)
    FROM (SELECT ControllerName, MaBo FROM dbo.fn_HT_QuyenRieng_Bo(@UserId)
          UNION ALL SELECT ControllerName, MaBo FROM dbo.fn_HT_QuyenRieng_Bo(@LamThayChoId) WHERE @LamThayChoId IS NOT NULL) X
    GROUP BY LOWER(X.ControllerName);
END
GO

/* Menu HIỆU LỰC — cùng cột với sp_TaiKhoan_LayDanhSachMenu: màn có quyền Xem của vai trò mình hoặc được uỷ quyền Xem.
   07/12: màn bị thu hẹp bỏ Xem (riêng người này) không hiện. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_UYQUYEN_Menu
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    -- 06/12 (lượt 2): không nhận uỷ quyền nào còn hiệu lực → trả ĐÚNG SP cũ (giữ cả mục trùng do PHANQUYEN trùng dòng); 07/12: và không bị bỏ Xem màn nào
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = @UserId)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1)
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1)   -- 07/12 lượt 3
       AND NOT EXISTS (SELECT 1 FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId))                       -- 07/12 lượt 4
    BEGIN
        EXEC dbo.sp_TaiKhoan_LayDanhSachMenu @UserId = @UserId;
        RETURN;
    END
    SELECT SM.*, NQ.TenGoi AS TenNhom, NQ.Sort AS NhomSort
    FROM dbo.SYS_MENU SM
    JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = SM.NhomQuyenId AND NQ.IsActived = 1
    WHERE SM.IsActived = 1
      AND SM.ControllerName IN (SELECT Q.ControllerName FROM dbo.PHANQUYEN Q                       -- phần của mình: đúng như sp_TaiKhoan_LayDanhSachMenu
                                JOIN dbo.VAITRO VT ON VT.Id = Q.VaiTroId AND VT.IsDeleted = 0 AND VT.IsActived = 1
                                JOIN dbo.TAIKHOAN TK ON TK.VaiTroId = VT.Id AND TK.IsActived = 1 AND TK.IsDeleted = 0
                                WHERE TK.Id = @UserId AND Q.IsXem = 1
                                UNION
                                SELECT ControllerName FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@UserId, NULL) WHERE IsXem = 1
                                UNION   -- 07/12 lượt 3: cấp thêm Xem riêng
                                SELECT ControllerName FROM dbo.fn_HT_QuyenRieng_Them(@UserId) WHERE MaThem & 1 = 1
                                UNION   -- 07/12 lượt 4: nhóm quyền cộng dồn
                                SELECT Q.ControllerName FROM dbo.fn_HT_NhomQuyen_CongDon(@UserId) N JOIN dbo.PHANQUYEN Q ON Q.VaiTroId = N.VaiTroId WHERE Q.IsXem = 1)
      AND SM.ControllerName NOT IN (SELECT ControllerName FROM dbo.fn_HT_QuyenRieng_Bo(@UserId) WHERE MaBo & 1 = 1);
END
GO

/* 07/12 lượt 4: mã quyền theo VAI TRÒ CHÍNH (MaChinh) và theo NHÓM CỘNG DỒN (MaNhom) của một tài khoản, từng chức năng
   (không xét tài khoản còn hoạt động — dùng cho màn quản lý / lưu) */
CREATE OR ALTER FUNCTION dbo.fn_HT_QuyenRieng_MaVaiTro(@UserId UNIQUEIDENTIFIER)
RETURNS TABLE
AS RETURN
    WITH X AS (
        SELECT PQ.ControllerName, CASE WHEN PQ.VaiTroId = T.VaiTroId THEN 1 ELSE 0 END LaChinh,
               CASE WHEN PQ.IsXem = 1 THEN 1 ELSE 0 END + CASE WHEN PQ.IsThem = 1 THEN 2 ELSE 0 END + CASE WHEN PQ.IsCapNhat = 1 THEN 4 ELSE 0 END
             + CASE WHEN PQ.IsXoa = 1 THEN 8 ELSE 0 END + CASE WHEN PQ.IsDuyet = 1 THEN 16 ELSE 0 END + CASE WHEN PQ.IsThongKe = 1 THEN 32 ELSE 0 END Ma
        FROM dbo.TAIKHOAN T
        JOIN dbo.PHANQUYEN PQ ON PQ.VaiTroId = T.VaiTroId
                              OR PQ.VaiTroId IN (SELECT N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N
                                                 JOIN dbo.VAITRO V ON V.Id = N.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0 AND V.IsActived = 1
                                                 WHERE N.TaiKhoanId = T.Id
                                                 UNION SELECT VaiTroId FROM dbo.fn_HT_NhomQuyen_MacDinh() WHERE LOWER(T.UserName) <> 'admin')   -- nhóm mặc định
        WHERE T.Id = @UserId)
    SELECT ControllerName,
           MAX(CASE WHEN LaChinh = 1 THEN Ma & 1 ELSE 0 END) | MAX(CASE WHEN LaChinh = 1 THEN Ma & 2 ELSE 0 END) | MAX(CASE WHEN LaChinh = 1 THEN Ma & 4 ELSE 0 END)
         | MAX(CASE WHEN LaChinh = 1 THEN Ma & 8 ELSE 0 END) | MAX(CASE WHEN LaChinh = 1 THEN Ma & 16 ELSE 0 END) | MAX(CASE WHEN LaChinh = 1 THEN Ma & 32 ELSE 0 END) MaChinh,
           MAX(CASE WHEN LaChinh = 0 THEN Ma & 1 ELSE 0 END) | MAX(CASE WHEN LaChinh = 0 THEN Ma & 2 ELSE 0 END) | MAX(CASE WHEN LaChinh = 0 THEN Ma & 4 ELSE 0 END)
         | MAX(CASE WHEN LaChinh = 0 THEN Ma & 8 ELSE 0 END) | MAX(CASE WHEN LaChinh = 0 THEN Ma & 16 ELSE 0 END) | MAX(CASE WHEN LaChinh = 0 THEN Ma & 32 ELSE 0 END) MaNhom
    FROM X GROUP BY ControllerName;
GO

/* Đọc quyền riêng của một người: 1) tài khoản 2) từng chức năng vai trò cho (MaVaiTro) + thu hẹp (MaBo) 3) lịch sử 40 dòng gần nhất */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_Doc
    @iTaiKhoanId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName, LTRIM(CONCAT(T.HoLot, N' ', T.Ten)) HoTen, CAST(T.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro,
           CAST(dbo.fn_HT_QuyenRieng_MienTru(T.UserName) AS INT) LaCeo,   -- 07/12: = toàn quyền mặc định (lượt 4: chỉ admin)
           (SELECT STRING_AGG(CAST(N.VaiTroId AS VARCHAR(36)), ',') FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id) NhomIds,
           (SELECT STRING_AGG(V2.TenGoi, N', ') FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.VAITRO V2 ON V2.Id = N.VaiTroId WHERE N.TaiKhoanId = T.Id) NhomTen,
           (SELECT COUNT(*) FROM dbo.fn_HT_UYQUYEN_HieuLuc() H WHERE H.NguoiNhanId = T.Id) SoUyQuyenNhan,
           (SELECT COUNT(*) FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = T.Id AND R.MaThem <> 0) SoThem,
           (SELECT COUNT(*) FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = T.Id AND R.MaBo <> 0) SoBo
    FROM dbo.TAIKHOAN T LEFT JOIN dbo.VAITRO V ON V.Id = T.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
    WHERE T.Id = @iTaiKhoanId;

    ;WITH VT AS (SELECT ControllerName, MaChinh, MaNhom, MaChinh | MaNhom Ma FROM dbo.fn_HT_QuyenRieng_MaVaiTro(@iTaiKhoanId))
    SELECT M.ControllerName, M.TenGoi, NQ.TenGoi NhomQuyen, NCHA.TenGoi NhomCha,
           ISNULL(VT.Ma, 0) MaVaiTro, ISNULL(VT.MaChinh, 0) MaChinh, ISNULL(VT.MaNhom, 0) MaNhom, ISNULL(R.MaBo, 0) MaBo, ISNULL(R.MaThem, 0) MaThem, R.LyDo, R.NguoiSua, R.NgaySua
    FROM dbo.SYS_MENU M
    LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NQ ON NQ.Id = M.NhomQuyenId
    LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN NCHA ON NCHA.Id = NQ.ParentId
    LEFT JOIN VT ON VT.ControllerName = M.ControllerName
    LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = M.ControllerName
    WHERE ISNULL(M.IsActived, 1) = 1   -- 07/12 chủ dự án «toàn bộ chức năng phân quyền từng tính năng được hiển thị ra hết»: mọi chức năng, kể cả vai trò không cho
    ORDER BY ISNULL(NQ.Sort, 9999), NQ.TenGoi, ISNULL(M.Sort, 9999), M.TenGoi;

    SELECT TOP 60 CAST(L.Lo AS VARCHAR(36)) Lo, L.ControllerName, M.TenGoi, L.MaBoCu, L.MaBoMoi, L.MaThemCu, L.MaThemMoi, L.LyDo, L.Nguoi, L.Luc, L.DaPhucHoi, L.NguoiPhucHoi, L.LucPhucHoi
    FROM dbo.HT_QUYEN_RIENG_LS L
    OUTER APPLY (SELECT TOP 1 TenGoi FROM dbo.SYS_MENU S WHERE S.ControllerName = L.ControllerName) M
    WHERE L.TaiKhoanId = @iTaiKhoanId
    ORDER BY L.Luc DESC;
END
GO

/* Lưu quyền riêng: @iJson = [{"c":"<ControllerName>","b":<MaBo bỏ>,"t":<MaThem cấp thêm>}, …] — chỉ các chức năng gửi lên (thiếu "t" = giữ phần cấp thêm cũ);
   b = t = 0 → về đúng vai trò. Chuẩn hoá: bỏ Xem → b = 63, t = 0; t chỉ giữ bit vai trò KHÔNG có; có t mà không có Xem → thêm Xem.
   Lý do bắt buộc. Trả: SoThayDoi, Lo (NULL khi không đổi gì), UserName. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_Luu
    @iNguoi VARCHAR(256), @iTaiKhoanId UNIQUEIDENTIFIER, @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID(), @ten VARCHAR(256), @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
    SELECT @ten = LOWER(UserName) FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId AND ISNULL(IsDeleted, 0) = 0;
    -- 07/12 lượt 4 chủ dự án: «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra»
    IF @nguoi <> 'admin' THROW 52130, N'Chỉ tài khoản admin được phân quyền riêng từng người.', 1;
    IF @ten IS NULL THROW 52131, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_QuyenRieng_MienTru(@ten) = 1 THROW 52132, N'Tài khoản admin luôn toàn quyền — không thu hẹp.', 1;
    IF @lyDo IS NULL THROW 52135, N'Nhập lý do thay đổi quyền riêng.', 1;
    IF ISJSON(@iJson) = 0 THROW 52136, N'Dữ liệu không hợp lệ.', 1;

    DECLARE @vt TABLE (ControllerName VARCHAR(256) PRIMARY KEY, Ma INT);   -- vai trò chính + nhóm cộng dồn (lượt 4)
    INSERT @vt SELECT ControllerName, MaChinh | MaNhom FROM dbo.fn_HT_QuyenRieng_MaVaiTro(@iTaiKhoanId);

    DECLARE @moi TABLE (ControllerName VARCHAR(256) PRIMARY KEY, MaBo INT, MaThem INT);
    INSERT @moi (ControllerName, MaBo, MaThem)
    SELECT S.ControllerName, MAX(B.b), MAX(B.t)
    FROM OPENJSON(@iJson) WITH (c VARCHAR(256) '$.c', b INT '$.b', t INT '$.t') X
    JOIN dbo.SYS_MENU S ON S.ControllerName = X.c
    LEFT JOIN @vt V ON V.ControllerName = S.ControllerName
    LEFT JOIN dbo.HT_QUYEN_RIENG R0 ON R0.TaiKhoanId = @iTaiKhoanId AND R0.ControllerName = S.ControllerName   -- không gửi "t" → giữ phần cấp thêm đang có
    CROSS APPLY (SELECT CASE WHEN ISNULL(X.b, 0) & 1 = 1 THEN 63 ELSE ISNULL(X.b, 0) & 63 END b0, ISNULL(X.t, ISNULL(R0.MaThem, 0)) & 63 & ~ISNULL(V.Ma, 0) t0) N
    CROSS APPLY (SELECT N.b0 b, CASE WHEN N.b0 & 1 = 1 OR N.t0 = 0 THEN 0
                                     WHEN (ISNULL(V.Ma, 0) | N.t0) & 1 = 0 THEN N.t0 | 1 ELSE N.t0 END t) B
    WHERE NULLIF(LTRIM(RTRIM(X.c)), '') IS NOT NULL
    GROUP BY S.ControllerName;

    DECLARE @doi TABLE (ControllerName VARCHAR(256), Cu INT, Moi INT, ThemCu INT, ThemMoi INT);
    INSERT @doi SELECT M.ControllerName, ISNULL(R.MaBo, 0), M.MaBo, ISNULL(R.MaThem, 0), M.MaThem
    FROM @moi M LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = M.ControllerName
    WHERE ISNULL(R.MaBo, 0) <> M.MaBo OR ISNULL(R.MaThem, 0) <> M.MaThem;

    IF EXISTS (SELECT 1 FROM @doi)
    BEGIN
        BEGIN TRAN;
            INSERT dbo.HT_QUYEN_RIENG_LS (Lo, TaiKhoanId, ControllerName, MaBoCu, MaBoMoi, MaThemCu, MaThemMoi, LyDo, Nguoi)
            SELECT @lo, @iTaiKhoanId, ControllerName, Cu, Moi, ThemCu, ThemMoi, @lyDo, @nguoi FROM @doi;
            DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN @doi D ON D.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @iTaiKhoanId AND D.Moi = 0 AND D.ThemMoi = 0;
            UPDATE R SET MaBo = D.Moi, MaThem = D.ThemMoi, LyDo = @lyDo, NguoiSua = @nguoi, NgaySua = GETDATE()
            FROM dbo.HT_QUYEN_RIENG R JOIN @doi D ON D.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @iTaiKhoanId AND (D.Moi <> 0 OR D.ThemMoi <> 0);
            INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua)
            SELECT @iTaiKhoanId, D.ControllerName, D.Moi, D.ThemMoi, @lyDo, @nguoi FROM @doi D
            WHERE (D.Moi <> 0 OR D.ThemMoi <> 0) AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = @iTaiKhoanId AND R.ControllerName = D.ControllerName);
        COMMIT;
    END
    SELECT (SELECT COUNT(*) FROM @doi) SoThayDoi, CASE WHEN EXISTS (SELECT 1 FROM @doi) THEN CAST(@lo AS VARCHAR(36)) END Lo, @ten UserName;
END
GO

/* Phục hồi một lô: chỉ ô mà thu hẹp hiện vẫn đúng giá trị lô đã đặt (đã đổi tiếp thì bỏ qua) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @tk UNIQUEIDENTIFIER, @ten VARCHAR(256);
    SELECT TOP 1 @tk = TaiKhoanId FROM dbo.HT_QUYEN_RIENG_LS WHERE Lo = @iLo AND DaPhucHoi = 0;
    IF @tk IS NULL THROW 52141, N'Lần thay đổi này không còn gì để phục hồi.', 1;
    SELECT @ten = LOWER(UserName) FROM dbo.TAIKHOAN WHERE Id = @tk;
    IF @nguoi <> 'admin' THROW 52140, N'Chỉ tài khoản admin được phân quyền riêng từng người.', 1;
    IF @ten = @nguoi AND dbo.fn_HT_LaCeo(@nguoi) = 0 THROW 52142, N'Không tự phục hồi quyền riêng của chính mình.', 1;

    DECLARE @tra TABLE (LsId UNIQUEIDENTIFIER, ControllerName VARCHAR(256), Cu INT, ThemCu INT, Duoc BIT);
    INSERT @tra SELECT L.Id, L.ControllerName, L.MaBoCu, L.MaThemCu, CASE WHEN ISNULL(R.MaBo, 0) = L.MaBoMoi AND ISNULL(R.MaThem, 0) = L.MaThemMoi THEN 1 ELSE 0 END
    FROM dbo.HT_QUYEN_RIENG_LS L LEFT JOIN dbo.HT_QUYEN_RIENG R ON R.TaiKhoanId = L.TaiKhoanId AND R.ControllerName = L.ControllerName
    WHERE L.Lo = @iLo AND L.DaPhucHoi = 0;

    BEGIN TRAN;
        DELETE R FROM dbo.HT_QUYEN_RIENG R JOIN @tra T ON T.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @tk AND T.Duoc = 1 AND T.Cu = 0 AND T.ThemCu = 0;
        UPDATE R SET MaBo = T.Cu, MaThem = T.ThemCu, LyDo = N'Phục hồi', NguoiSua = @nguoi, NgaySua = GETDATE()
        FROM dbo.HT_QUYEN_RIENG R JOIN @tra T ON T.ControllerName = R.ControllerName WHERE R.TaiKhoanId = @tk AND T.Duoc = 1 AND (T.Cu <> 0 OR T.ThemCu <> 0);
        INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua)
        SELECT @tk, T.ControllerName, T.Cu, T.ThemCu, N'Phục hồi', @nguoi FROM @tra T
        WHERE T.Duoc = 1 AND (T.Cu <> 0 OR T.ThemCu <> 0) AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG R WHERE R.TaiKhoanId = @tk AND R.ControllerName = T.ControllerName);
        UPDATE L SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE() FROM dbo.HT_QUYEN_RIENG_LS L JOIN @tra T ON T.LsId = L.Id AND T.Duoc = 1;
    COMMIT;
    SELECT SUM(CASE WHEN Duoc = 1 THEN 1 ELSE 0 END) DaPhucHoi, SUM(CASE WHEN Duoc = 0 THEN 1 ELSE 0 END) BoQua, CAST(@tk AS VARCHAR(36)) TaiKhoanId, @ten UserName FROM @tra;
END
GO

/* 07/12 lượt 3–4: danh sách người cho màn /VaiTro › «Phân quyền từng người»:
   1) tài khoản còn hoạt động + vai trò chính + nhóm cộng dồn + số ô riêng   2) vai trò / nhóm quyền (LaNhom = tên bắt đầu «Nhóm ·») */
CREATE OR ALTER PROCEDURE dbo.sp_HT_QuyenRieng_DanhSach
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName, LTRIM(CONCAT(T.HoLot, N' ', T.Ten)) HoTen, CAST(T.VaiTroId AS VARCHAR(36)) VaiTroId, V.TenGoi VaiTro,
           LTRIM(RTRIM(DV.TenGoi)) DonVi, PB.TenGoi PhongBan, CAST(PB.Id AS VARCHAR(36)) PhongBanId,
           CAST(dbo.fn_HT_QuyenRieng_MienTru(T.UserName) AS INT) MienTru,
           ISNULL(R.SoThem, 0) SoThem, ISNULL(R.SoBo, 0) SoBo, ISNULL(U.SoUq, 0) SoUyQuyenNhan,
           NQ.NhomIds, NQ.NhomTen
    FROM dbo.TAIKHOAN T
    LEFT JOIN dbo.VAITRO V ON V.Id = T.VaiTroId AND ISNULL(V.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_DONVI DV ON DV.Id = T.DonViId
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = T.PhongBanId
    LEFT JOIN (SELECT TaiKhoanId, SUM(CASE WHEN MaThem <> 0 THEN 1 ELSE 0 END) SoThem, SUM(CASE WHEN MaBo <> 0 THEN 1 ELSE 0 END) SoBo
               FROM dbo.HT_QUYEN_RIENG GROUP BY TaiKhoanId) R ON R.TaiKhoanId = T.Id
    LEFT JOIN (SELECT NguoiNhanId, COUNT(*) SoUq FROM dbo.fn_HT_UYQUYEN_HieuLuc() GROUP BY NguoiNhanId) U ON U.NguoiNhanId = T.Id
    OUTER APPLY (SELECT STRING_AGG(CAST(N.VaiTroId AS VARCHAR(36)), ',') NhomIds, STRING_AGG(V2.TenGoi, N', ') NhomTen
                 FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.VAITRO V2 ON V2.Id = N.VaiTroId AND ISNULL(V2.IsDeleted, 0) = 0
                 WHERE N.TaiKhoanId = T.Id) NQ
    WHERE ISNULL(T.IsDeleted, 0) = 0 AND ISNULL(T.IsActived, 1) = 1
    ORDER BY LTRIM(CONCAT(T.HoLot, N' ', T.Ten)), T.UserName;

    SELECT CAST(V.Id AS VARCHAR(36)) Id, V.TenGoi, CAST(ISNULL(V.IsActived, 1) AS BIT) IsActived,
           CAST(CASE WHEN V.TenGoi LIKE N'Nhóm ·%' THEN 1 ELSE 0 END AS BIT) LaNhom,
           (SELECT COUNT(*) FROM dbo.PHANQUYEN P WHERE P.VaiTroId = V.Id AND P.IsXem = 1) SoChucNang,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN T WHERE T.VaiTroId = V.Id AND T.IsActived = 1 AND ISNULL(T.IsDeleted, 0) = 0) SoChinh,
           (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_NHOMQUYEN N JOIN dbo.TAIKHOAN T ON T.Id = N.TaiKhoanId AND T.IsActived = 1 AND ISNULL(T.IsDeleted, 0) = 0
            WHERE N.VaiTroId = V.Id) SoCongDon
    FROM dbo.VAITRO V WHERE ISNULL(V.IsDeleted, 0) = 0 ORDER BY CASE WHEN V.TenGoi LIKE N'Nhóm ·%' THEN 1 ELSE 0 END, V.TenGoi;
END
GO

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
    SELECT (SELECT COUNT(*) FROM @tra WHERE Duoc = 1) DaPhucHoi, (SELECT COUNT(*) FROM @tra WHERE Duoc = 0) BoQua;
    SELECT CAST(T.Id AS VARCHAR(36)) Id, T.UserName FROM dbo.TAIKHOAN T JOIN @tra R ON R.TaiKhoanId = T.Id WHERE R.Duoc = 1;
END
GO

/* 07/12 lượt 4: lịch sử gán vai trò / nhóm (60 lô gần nhất, mọi người hoặc một người) */
CREATE OR ALTER PROCEDURE dbo.sp_HT_NhomQuyen_LichSu
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 200 CAST(L.Lo AS VARCHAR(36)) Lo, CAST(L.TaiKhoanId AS VARCHAR(36)) TaiKhoanId, T.UserName,
           VC.TenGoi VaiTroCu, VM.TenGoi VaiTroMoi,
           (SELECT STRING_AGG(V.TenGoi, N', ') FROM OPENJSON(ISNULL(L.NhomCu, N'[]')) J JOIN dbo.VAITRO V ON V.Id = TRY_CAST(J.value AS UNIQUEIDENTIFIER)) NhomCu,
           (SELECT STRING_AGG(V.TenGoi, N', ') FROM OPENJSON(ISNULL(L.NhomMoi, N'[]')) J JOIN dbo.VAITRO V ON V.Id = TRY_CAST(J.value AS UNIQUEIDENTIFIER)) NhomMoi,
           L.LyDo, L.Nguoi, L.Luc, L.DaPhucHoi, L.NguoiPhucHoi, L.LucPhucHoi
    FROM dbo.HT_TAIKHOAN_NHOMQUYEN_LS L
    LEFT JOIN dbo.TAIKHOAN T ON T.Id = L.TaiKhoanId
    LEFT JOIN dbo.VAITRO VC ON VC.Id = L.VaiTroCu
    LEFT JOIN dbo.VAITRO VM ON VM.Id = L.VaiTroMoi
    WHERE @iTaiKhoanId IS NULL OR L.TaiKhoanId = @iTaiKhoanId
    ORDER BY L.Luc DESC;
END
GO

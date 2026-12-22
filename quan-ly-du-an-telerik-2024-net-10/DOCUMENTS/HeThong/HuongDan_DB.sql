/* =====================================================================
   TÀI LIỆU HƯỚNG DẪN SỬ DỤNG — lưu trên DB (thay cho tệp App_Data/HuongDan)
   - HETHONG_HUONGDAN           : bản đang dùng của mỗi tài liệu (1 dòng / tài liệu)
   - HETHONG_HUONGDAN_PHIENBAN  : MỌI phiên bản (kể cả bản đang dùng) — số hiệu vX.Y
   Chạy lại nhiều lần an toàn (IF OBJECT_ID IS NULL + CREATE OR ALTER).
   Quyền ghi (chỉ admin/ceo) kiểm tra ở BE; SP chỉ lo dữ liệu.
   ===================================================================== */
IF OBJECT_ID('dbo.HETHONG_HUONGDAN') IS NULL
CREATE TABLE dbo.HETHONG_HUONGDAN (
    Id        UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HETHONG_HUONGDAN PRIMARY KEY DEFAULT NEWID(),
    Ma        NVARCHAR(100)  NOT NULL,          -- mã duy nhất, dùng trong liên kết (?ma=)
    TieuDe    NVARCHAR(300)  NOT NULL,
    Nhom      NVARCHAR(150)  NULL,
    ViTri     NVARCHAR(1000) NULL,              -- màn hình gắn tài liệu, cách nhau dấu phẩy: controller | /duong/dan | *
    TuKhoa    NVARCHAR(1000) NULL,
    MoTa      NVARCHAR(1000) NULL,
    ThuTu     INT            NOT NULL DEFAULT 100,
    NoiDung   NVARCHAR(MAX)  NULL,              -- Markdown
    SoChinh   INT            NOT NULL DEFAULT 1, -- số hiệu phiên bản đang dùng vSoChinh.SoPhu
    SoPhu     INT            NOT NULL DEFAULT 0,
    GhiChu    NVARCHAR(500)  NULL,              -- ghi chú thay đổi của phiên bản đang dùng
    NgayTao   DATETIME       NOT NULL DEFAULT GETDATE(),
    NguoiTao  VARCHAR(256)   NOT NULL,
    NgaySua   DATETIME       NULL,
    NguoiSua  VARCHAR(256)   NULL,
    NgayXoa   DATETIME       NULL,
    NguoiXoa  VARCHAR(256)   NULL,
    IsActived BIT            NOT NULL DEFAULT 1,
    IsDeleted BIT            NOT NULL DEFAULT 0
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_HETHONG_HUONGDAN_Ma')
    CREATE UNIQUE INDEX UX_HETHONG_HUONGDAN_Ma ON dbo.HETHONG_HUONGDAN(Ma);

IF OBJECT_ID('dbo.HETHONG_HUONGDAN_PHIENBAN') IS NULL
CREATE TABLE dbo.HETHONG_HUONGDAN_PHIENBAN (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HETHONG_HUONGDAN_PHIENBAN PRIMARY KEY DEFAULT NEWID(),
    HuongDanId  UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_HUONGDAN_PHIENBAN_HUONGDAN REFERENCES dbo.HETHONG_HUONGDAN(Id),
    SoChinh     INT            NOT NULL,
    SoPhu       INT            NOT NULL,
    LoaiThayDoi NVARCHAR(20)   NOT NULL,        -- TAO | SUA | KHOIPHUC
    Ma          NVARCHAR(100)  NOT NULL,
    TieuDe      NVARCHAR(300)  NOT NULL,
    Nhom        NVARCHAR(150)  NULL,
    ViTri       NVARCHAR(1000) NULL,
    TuKhoa      NVARCHAR(1000) NULL,
    MoTa        NVARCHAR(1000) NULL,
    ThuTu       INT            NOT NULL,
    NoiDung     NVARCHAR(MAX)  NULL,
    GhiChu      NVARCHAR(500)  NULL,
    NgayTao     DATETIME       NOT NULL DEFAULT GETDATE(),
    NguoiTao    VARCHAR(256)   NOT NULL
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HETHONG_HUONGDAN_PHIENBAN_HuongDan')
    CREATE INDEX IX_HETHONG_HUONGDAN_PHIENBAN_HuongDan ON dbo.HETHONG_HUONGDAN_PHIENBAN(HuongDanId, SoChinh, SoPhu);
GO

/* Cột chung mà mọi SP tài liệu trả về (cùng một DTO MODELHuongDan) */
CREATE OR ALTER VIEW dbo.vw_HETHONG_HUONGDAN AS
SELECT h.Id, h.Ma, h.TieuDe, h.Nhom, h.ViTri, h.TuKhoa, h.MoTa, h.ThuTu, h.NoiDung, h.SoChinh, h.SoPhu,
       CAST(CONCAT('v', h.SoChinh, '.', h.SoPhu) AS VARCHAR(20)) AS PhienBan, h.GhiChu,
       COALESCE(h.NgaySua, h.NgayTao) AS NgayCapNhat, COALESCE(h.NguoiSua, h.NguoiTao) AS NguoiCapNhat,
       h.NgayXoa, h.NguoiXoa, h.IsDeleted, h.IsActived,
       (SELECT COUNT(*) FROM dbo.HETHONG_HUONGDAN_PHIENBAN p WHERE p.HuongDanId = h.Id) AS SoPhienBan
FROM dbo.HETHONG_HUONGDAN h;
GO

/* Danh sách tài liệu. @DaXoa = 1: tài liệu đã xóa (để khôi phục). @CoNoiDung = 0 bỏ cột NoiDung cho nhẹ */
CREATE OR ALTER PROCEDURE dbo.sp_HETHONG_HuongDan_GetList
    @DaXoa BIT = 0, @CoNoiDung BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.Id, v.Ma, v.TieuDe, v.Nhom, v.ViTri, v.TuKhoa, v.MoTa, v.ThuTu, CASE WHEN @CoNoiDung = 1 THEN v.NoiDung END AS NoiDung, v.SoChinh, v.SoPhu, v.PhienBan, v.GhiChu,
           v.NgayCapNhat, v.NguoiCapNhat, v.NgayXoa, v.NguoiXoa, v.IsDeleted, v.SoPhienBan, CAST(0 AS BIT) AS KhongDoi
    FROM dbo.vw_HETHONG_HUONGDAN v
    WHERE v.IsDeleted = @DaXoa AND v.IsActived = 1
    ORDER BY v.ThuTu, v.TieuDe;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HETHONG_HuongDan_GetByMa
    @Ma NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.Id, v.Ma, v.TieuDe, v.Nhom, v.ViTri, v.TuKhoa, v.MoTa, v.ThuTu, v.NoiDung AS NoiDung, v.SoChinh, v.SoPhu, v.PhienBan, v.GhiChu,
           v.NgayCapNhat, v.NguoiCapNhat, v.NgayXoa, v.NguoiXoa, v.IsDeleted, v.SoPhienBan, CAST(0 AS BIT) AS KhongDoi
    FROM dbo.vw_HETHONG_HUONGDAN v
    WHERE v.Ma = @Ma AND v.IsDeleted = 0 AND v.IsActived = 1;
END
GO

/* Thêm / sửa. @MaCu rỗng = thêm mới (v1.0). Sửa: không đổi gì -> KhongDoi = 1 (không sinh phiên bản);
   có đổi -> tăng số phụ, @ThayDoiLon = 1 -> tăng số chính. Đổi mã: lịch sử đi theo (gắn theo Id). */
CREATE OR ALTER PROCEDURE dbo.sp_HETHONG_HuongDan_Save
    @MaCu NVARCHAR(100) = NULL, @Ma NVARCHAR(100), @TieuDe NVARCHAR(300), @Nhom NVARCHAR(150) = NULL,
    @ViTri NVARCHAR(1000) = NULL, @TuKhoa NVARCHAR(1000) = NULL, @MoTa NVARCHAR(1000) = NULL, @ThuTu INT = 100,
    @NoiDung NVARCHAR(MAX) = NULL, @GhiChu NVARCHAR(500) = NULL, @ThayDoiLon BIT = 0, @NguoiSua VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Id UNIQUEIDENTIFIER, @SoChinh INT, @SoPhu INT, @KhongDoi BIT = 0, @Loai NVARCHAR(20);
    SET @NoiDung = REPLACE(ISNULL(@NoiDung, N''), CHAR(13) + CHAR(10), CHAR(10));
    SET @MaCu = NULLIF(LTRIM(RTRIM(@MaCu)), N'');
    BEGIN TRAN;
    IF @MaCu IS NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WITH (UPDLOCK, HOLDLOCK) WHERE Ma = @Ma)
            THROW 50001, N'Mã tài liệu đã được dùng (có thể ở một tài liệu đã xóa).', 1;
        SELECT @Id = NEWID(), @SoChinh = 1, @SoPhu = 0, @Loai = N'TAO';
        INSERT dbo.HETHONG_HUONGDAN (Id, Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, SoChinh, SoPhu, GhiChu, NguoiTao)
        VALUES (@Id, @Ma, @TieuDe, @Nhom, @ViTri, @TuKhoa, @MoTa, @ThuTu, @NoiDung, 1, 0, ISNULL(NULLIF(@GhiChu, N''), N'Tạo mới'), @NguoiSua);
    END
    ELSE
    BEGIN
        SELECT @Id = Id, @SoChinh = SoChinh, @SoPhu = SoPhu,
               @KhongDoi = CASE WHEN Ma = @Ma AND TieuDe = @TieuDe AND ISNULL(Nhom, N'') = ISNULL(@Nhom, N'') AND ISNULL(ViTri, N'') = ISNULL(@ViTri, N'')
                                 AND ISNULL(TuKhoa, N'') = ISNULL(@TuKhoa, N'') AND ISNULL(MoTa, N'') = ISNULL(@MoTa, N'') AND ThuTu = @ThuTu
                                 AND ISNULL(NoiDung, N'') = @NoiDung THEN 1 ELSE 0 END
        FROM dbo.HETHONG_HUONGDAN WITH (UPDLOCK, HOLDLOCK) WHERE Ma = @MaCu AND IsDeleted = 0;
        IF @Id IS NULL THROW 50002, N'Không tìm thấy tài liệu cần sửa.', 1;
        IF @Ma <> @MaCu AND EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma)
            THROW 50001, N'Mã tài liệu đã được dùng (có thể ở một tài liệu đã xóa).', 1;
        IF @KhongDoi = 0
        BEGIN
            IF @ThayDoiLon = 1 SELECT @SoChinh = @SoChinh + 1, @SoPhu = 0; ELSE SET @SoPhu = @SoPhu + 1;
            SET @Loai = N'SUA';
            UPDATE dbo.HETHONG_HUONGDAN
               SET Ma = @Ma, TieuDe = @TieuDe, Nhom = @Nhom, ViTri = @ViTri, TuKhoa = @TuKhoa, MoTa = @MoTa, ThuTu = @ThuTu,
                   NoiDung = @NoiDung, SoChinh = @SoChinh, SoPhu = @SoPhu, GhiChu = ISNULL(NULLIF(@GhiChu, N''), N'Cập nhật nội dung'),
                   NgaySua = GETDATE(), NguoiSua = @NguoiSua
             WHERE Id = @Id;
        END
    END
    IF @KhongDoi = 0
        INSERT dbo.HETHONG_HUONGDAN_PHIENBAN (HuongDanId, SoChinh, SoPhu, LoaiThayDoi, Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, GhiChu, NguoiTao)
        SELECT Id, SoChinh, SoPhu, @Loai, Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, GhiChu, @NguoiSua
        FROM dbo.HETHONG_HUONGDAN WHERE Id = @Id;
    COMMIT;
    SELECT v.Id, v.Ma, v.TieuDe, v.Nhom, v.ViTri, v.TuKhoa, v.MoTa, v.ThuTu, CAST(NULL AS NVARCHAR(MAX)) AS NoiDung, v.SoChinh, v.SoPhu, v.PhienBan, v.GhiChu,
           v.NgayCapNhat, v.NguoiCapNhat, v.NgayXoa, v.NguoiXoa, v.IsDeleted, v.SoPhienBan, @KhongDoi AS KhongDoi
    FROM dbo.vw_HETHONG_HUONGDAN v WHERE v.Id = @Id;
END
GO

/* Xóa mềm (vẫn khôi phục được) */
CREATE OR ALTER PROCEDURE dbo.sp_HETHONG_HuongDan_Delete
    @Ma NVARCHAR(100), @NguoiXoa VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id UNIQUEIDENTIFIER = (SELECT Id FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma AND IsDeleted = 0);
    IF @Id IS NULL THROW 50002, N'Không tìm thấy tài liệu.', 1;
    UPDATE dbo.HETHONG_HUONGDAN SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @NguoiXoa WHERE Id = @Id;
    SELECT v.Id, v.Ma, v.TieuDe, v.Nhom, v.ViTri, v.TuKhoa, v.MoTa, v.ThuTu, CAST(NULL AS NVARCHAR(MAX)) AS NoiDung, v.SoChinh, v.SoPhu, v.PhienBan, v.GhiChu,
           v.NgayCapNhat, v.NguoiCapNhat, v.NgayXoa, v.NguoiXoa, v.IsDeleted, v.SoPhienBan, CAST(0 AS BIT) AS KhongDoi
    FROM dbo.vw_HETHONG_HUONGDAN v WHERE v.Id = @Id;
END
GO

/* Khôi phục: @PhienBanId NULL = khôi phục tài liệu đã xóa; có @PhienBanId = đưa phiên bản cũ thành bản đang dùng (số hiệu mới, tăng số phụ) */
CREATE OR ALTER PROCEDURE dbo.sp_HETHONG_HuongDan_KhoiPhuc
    @Ma NVARCHAR(100), @PhienBanId UNIQUEIDENTIFIER = NULL, @NguoiSua VARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Id UNIQUEIDENTIFIER;
    BEGIN TRAN;
    IF @PhienBanId IS NULL
    BEGIN
        UPDATE dbo.HETHONG_HUONGDAN SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = GETDATE(), NguoiSua = @NguoiSua
        WHERE Ma = @Ma AND IsDeleted = 1;
        IF @@ROWCOUNT = 0 THROW 50002, N'Không tìm thấy tài liệu đã xóa.', 1;
        SELECT @Id = Id FROM dbo.HETHONG_HUONGDAN WHERE Ma = @Ma;
    END
    ELSE
    BEGIN
        DECLARE @Cu INT, @Phu INT, @SoChinh INT, @SoPhu INT;
        SELECT @Id = h.Id, @SoChinh = h.SoChinh, @SoPhu = h.SoPhu + 1, @Cu = p.SoChinh, @Phu = p.SoPhu
        FROM dbo.HETHONG_HUONGDAN h WITH (UPDLOCK, HOLDLOCK) JOIN dbo.HETHONG_HUONGDAN_PHIENBAN p ON p.HuongDanId = h.Id
        WHERE h.Ma = @Ma AND h.IsDeleted = 0 AND p.Id = @PhienBanId;
        IF @Id IS NULL THROW 50002, N'Không tìm thấy phiên bản.', 1;
        UPDATE h SET TieuDe = p.TieuDe, Nhom = p.Nhom, ViTri = p.ViTri, TuKhoa = p.TuKhoa, MoTa = p.MoTa, ThuTu = p.ThuTu, NoiDung = p.NoiDung,
                     SoChinh = @SoChinh, SoPhu = @SoPhu, GhiChu = CONCAT(N'Khôi phục từ v', @Cu, '.', @Phu), NgaySua = GETDATE(), NguoiSua = @NguoiSua
        FROM dbo.HETHONG_HUONGDAN h JOIN dbo.HETHONG_HUONGDAN_PHIENBAN p ON p.Id = @PhienBanId WHERE h.Id = @Id;
        INSERT dbo.HETHONG_HUONGDAN_PHIENBAN (HuongDanId, SoChinh, SoPhu, LoaiThayDoi, Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, GhiChu, NguoiTao)
        SELECT Id, SoChinh, SoPhu, N'KHOIPHUC', Ma, TieuDe, Nhom, ViTri, TuKhoa, MoTa, ThuTu, NoiDung, GhiChu, @NguoiSua FROM dbo.HETHONG_HUONGDAN WHERE Id = @Id;
    END
    COMMIT;
    SELECT v.Id, v.Ma, v.TieuDe, v.Nhom, v.ViTri, v.TuKhoa, v.MoTa, v.ThuTu, CAST(NULL AS NVARCHAR(MAX)) AS NoiDung, v.SoChinh, v.SoPhu, v.PhienBan, v.GhiChu,
           v.NgayCapNhat, v.NguoiCapNhat, v.NgayXoa, v.NguoiXoa, v.IsDeleted, v.SoPhienBan, CAST(0 AS BIT) AS KhongDoi
    FROM dbo.vw_HETHONG_HUONGDAN v WHERE v.Id = @Id;
END
GO

/* Lịch sử phiên bản của một tài liệu (mới nhất trước). @Id: lấy đúng 1 phiên bản kèm nội dung */
CREATE OR ALTER PROCEDURE dbo.sp_HETHONG_HuongDan_PhienBan
    @Ma NVARCHAR(100), @Id UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.HuongDanId, p.SoChinh, p.SoPhu, CAST(CONCAT('v', p.SoChinh, '.', p.SoPhu) AS VARCHAR(20)) AS PhienBan, p.LoaiThayDoi,
           p.Ma, p.TieuDe, p.Nhom, p.ViTri, p.TuKhoa, p.MoTa, p.ThuTu,
           CASE WHEN @Id IS NOT NULL THEN p.NoiDung END AS NoiDung, LEN(p.NoiDung) AS SoKyTu,
           p.GhiChu, p.NgayTao, p.NguoiTao,
           CAST(CASE WHEN p.SoChinh = h.SoChinh AND p.SoPhu = h.SoPhu THEN 1 ELSE 0 END AS BIT) AS HienTai
    FROM dbo.HETHONG_HUONGDAN h JOIN dbo.HETHONG_HUONGDAN_PHIENBAN p ON p.HuongDanId = h.Id
    WHERE h.Ma = @Ma AND (@Id IS NULL OR p.Id = @Id)
    ORDER BY p.SoChinh DESC, p.SoPhu DESC, p.NgayTao DESC;
END
GO

/* ===== DỮ LIỆU BAN ĐẦU: chỉ thêm tài liệu chưa có (theo Ma) ===== */
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'bang-luong')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'bang-luong', @TieuDe = N'Bảng lương tháng', @Nhom = N'Nhân sự & lương',
        @ViTri = N'BangLuong, Payroll, PayrollConfig', @TuKhoa = N'lương, bảng lương, tính lương, chốt kỳ, phiếu lương, điều chỉnh lương, phục hồi, xuất excel, quỹ lương', @MoTa = N'Tính, rà soát, điều chỉnh, chốt kỳ và xuất bảng lương', @ThuTu = 20,
        @NoiDung = N'## Quy trình một kỳ lương

1. Chọn **kỳ lương tháng** → bấm **Tính** (lần sau là **Tính lại**). Trạng thái kỳ hiện *Đang tính (nháp)*.
2. **Rà soát** danh sách: tổng nhân sự, tổng lương cơ bản, tổng thực lĩnh.
3. Nếu cần sửa: dùng **Sửa tay số liệu lương** → nhập số và lý do → **Lưu điều chỉnh**. Ô đã sửa được đánh dấu, hiển thị cả *Số tính (nguyên tắc)* và *Số điều chỉnh*.
4. Muốn bỏ sửa tay: bấm **Phục hồi** để quay về số tính theo nguyên tắc.
5. Kiểm tra xong → **Chốt kỳ** (khóa, không tính lại được nữa).
6. **In / Xuất** hoặc **Xuất Excel**.

## Lương được tính thế nào (tóm tắt)

- **Lương cơ bản** = Hệ số (theo bậc lương hiệu lực trong tháng) × Lương tối thiểu vùng (cấu hình lương của tháng).
- Phụ cấp xăng xe theo % chức vụ; cơm trưa theo thâm niên; chia theo ngày công thực tế.
- Nhân viên chính thức tính theo hệ số; cộng tác viên/khoán theo cấu hình lương khoán tháng.

> **Lưu ý:** Số sai thường do **dữ liệu gốc** (cấu hình lương tối thiểu tháng, bậc lương, chức vụ, chấm công) chứ không phải công thức — kiểm tra các mục đó trước khi sửa tay.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'bat-dau-su-dung')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'bat-dau-su-dung', @TieuDe = N'Bắt đầu sử dụng SmartBee', @Nhom = N'Chung',
        @ViTri = N'/, /Home/Index, /Home/Index2', @TuKhoa = N'đăng nhập, trang chủ, tổ ong, menu, tìm chức năng, bắt đầu, làm quen', @MoTa = N'Làm quen màn hình chính, cách tìm chức năng và xem hướng dẫn', @ThuTu = 1,
        @NoiDung = N'## Màn hình chính

- **Trang chủ** hiển thị các ô chức năng dạng tổ ong, nhắc việc và các tab tổng quan (trong đó có *Sơ đồ tư duy*).
- **Menu trái** liệt kê các chức năng bạn được cấp quyền xem. Không thấy chức năng nào thì nghĩa là bạn chưa được cấp quyền — liên hệ quản trị.
- Trên điện thoại, bấm biểu tượng **nhà** trên thanh đầu trang để về trang chủ.

## Xem hướng dẫn ở bất kỳ đâu

1. Bấm nút **Hướng dẫn** trên thanh đầu trang (con số bên cạnh là số tài liệu dành riêng cho trang đang mở), hoặc nhấn phím **F1**.
2. Ngăn hướng dẫn mở bên phải: chọn tài liệu, hoặc gõ từ khóa vào ô tìm (không cần gõ dấu).
3. Biểu tượng **?** cạnh tiêu đề trang cũng mở hướng dẫn của trang đó.

## Hỏi trợ lý AI

Gõ câu hỏi vào ô **Hỏi AI** đầu trang rồi nhấn Enter. Xem [[tro-ly-ai]].

> **Lưu ý:** Toàn bộ tài liệu nằm ở trang **Tài liệu hướng dẫn** (/Home/HuongDan).', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'cham-cong')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'cham-cong', @TieuDe = N'Chấm công tại hiện trường', @Nhom = N'Nhân sự & lương',
        @ViTri = N'CHAMCONGTAIHIENTRUONG, QuanLyChamCong, DuLieuChamCong, BangCong', @TuKhoa = N'chấm công, vào ca, ra ca, gps, vị trí, chụp ảnh, điện thoại, bảng công', @MoTa = N'Chấm công vào/ra ca bằng điện thoại kèm vị trí và ảnh', @ThuTu = 22,
        @NoiDung = N'## Chấm công bằng điện thoại

1. Từ trang chủ bấm ô **Chấm công** (hoặc mở chức năng Chấm công tại hiện trường).
2. Bấm nút chấm công nhanh ở đầu trang.
3. Chọn **Vào ca** hoặc **Ra ca**.
4. Cho phép trình duyệt dùng **vị trí** và **camera** khi được hỏi.
5. Chụp ảnh → gửi. Ảnh có ghi giờ và tọa độ.

> **Lưu ý:** Hiện "Chưa có vị trí" nghĩa là trình duyệt bị chặn quyền vị trí — bật lại trong cài đặt trình duyệt rồi tải lại trang.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'nghi-phep')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'nghi-phep', @TieuDe = N'Nghỉ phép', @Nhom = N'Nhân sự & lương',
        @ViTri = N'NghiPhep, KhoanNgayNghiTangThem', @TuKhoa = N'nghỉ phép, xin nghỉ, đơn nghỉ, duyệt phép, ngày phép', @MoTa = N'Tạo đơn nghỉ, duyệt và xuất đơn', @ThuTu = 23,
        @NoiDung = N'## Xin nghỉ

1. Mở **Nghỉ phép** → **Tạo đơn**.
2. Chọn loại phép, thời gian nghỉ, lý do → lưu.

## Duyệt (người quản lý)

Chọn đơn → **Duyệt**. **Xuất đơn** để in.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'phan-quyen')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'phan-quyen', @TieuDe = N'Tài khoản và phân quyền', @Nhom = N'Hệ thống',
        @ViTri = N'TaiKhoan, NhomQuyen, VaiTro, Menu', @TuKhoa = N'phân quyền, cấp quyền, cấp quyền cho nhân viên, cấp tài khoản, quyền, tài khoản, nhóm quyền, vai trò, không thấy chức năng, menu', @MoTa = N'Tạo tài khoản, gán nhóm quyền và quyền theo chức năng', @ThuTu = 80,
        @NoiDung = N'## Quyền theo chức năng

Mỗi chức năng có các quyền: **Xem, Thêm, Cập nhật, Xóa, Duyệt, Thống kê**. Không có quyền Xem thì chức năng không hiện trong menu.

## Cấp quyền

1. **Nhóm quyền**: tạo nhóm và tích các quyền cho từng chức năng.
2. **Tài khoản**: tạo tài khoản, gán nhóm quyền/vai trò.
3. Người dùng đăng nhập lại (hoặc chờ bộ nhớ tạm làm mới) để thấy quyền mới.

> **Lưu ý:** Tài liệu hướng dẫn chỉ tài khoản **admin** và **ceo** được thêm/sửa; các tài khoản khác chỉ xem — xem [[quan-ly-tai-lieu-huong-dan]].', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'quan-ly-cong-viec')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'quan-ly-cong-viec', @TieuDe = N'Quản lý công việc', @Nhom = N'Dự án & công việc',
        @ViTri = N'QuanLyCongViec, QuanLyCongViecPro, XuLyCongViec, KeHoach', @TuKhoa = N'công việc, giao việc, phân công, kanban, tiến độ, hạn, task, tạo việc', @MoTa = N'Tạo, giao, theo dõi công việc; bảng Kanban theo trạng thái', @ThuTu = 10,
        @NoiDung = N'## Tạo công việc

1. Mở **Quản lý công việc** → nút thêm mới.
2. Nhập tên, mô tả, người thực hiện, hạn hoàn thành, mức ưu tiên → lưu.
3. Cách nhanh: gõ vào ô **Hỏi AI** "tạo công việc <tên việc>" → bấm **Mở form tạo việc đã điền**.

## Theo dõi

- Tab **Bảng Kanban**: công việc chia cột theo trạng thái; mỗi thẻ có người làm, hạn, ưu tiên, tiến độ, cờ bị chặn. Bấm thẻ để mở chi tiết.
- Trang chủ hiển thị nhắc việc (sắp đến hạn, quá hạn) của bạn.

## Lập kế hoạch & phân công nhanh

Trong **Kế hoạch**, dùng *phân công nhanh* để gán một người thực hiện cho tất cả công việc của một bước.

> **Lưu ý:** Bạn chỉ thấy công việc trong phạm vi quyền được cấp.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'quan-ly-tai-lieu-huong-dan')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'quan-ly-tai-lieu-huong-dan', @TieuDe = N'Quản lý tài liệu hướng dẫn sử dụng', @Nhom = N'Hệ thống',
        @ViTri = N'/Home/HuongDan, CauHinhHeThong', @TuKhoa = N'tài liệu, hướng dẫn, phiên bản, số hiệu phiên bản, lịch sử, khôi phục, so sánh, soạn tài liệu, markdown, gắn vị trí, trợ giúp, help, f1', @MoTa = N'Thêm, sửa, gắn tài liệu vào từng màn hình, quản lý phiên bản; người dùng và AI cùng đọc', @ThuTu = 90,
        @NoiDung = N'## Ai được sửa

- Chỉ tài khoản **admin** và **ceo** được **thêm, sửa, xóa, khôi phục** tài liệu và xem lịch sử phiên bản.
- Mọi tài khoản khác **chỉ xem** (trang hiện nhãn *Chế độ chỉ xem*).

## Thêm / sửa tài liệu

1. Mở **Tài liệu hướng dẫn** (/Home/HuongDan) → nút **Thêm tài liệu** cuối cột trái (hoặc mở tài liệu → biểu tượng **bút** *Sửa tài liệu* trên thanh trên cùng).
2. Nhập **Tiêu đề**; **Mã** để trống sẽ tự tạo theo tiêu đề.
3. **Gắn vào vị trí**: liệt kê nơi tài liệu xuất hiện, cách nhau dấu phẩy:
   - tên chức năng (controller), ví dụ `BangLuong`, `QuanLyCongViec`;
   - đường dẫn bắt đầu bằng `/`, ví dụ `/Home/DanhMuc`;
   - `*` = mọi trang.
4. Viết nội dung bằng Markdown (thanh công cụ có sẵn mẫu: tiêu đề, các bước, lưu ý, bảng, liên kết). Chọn chế độ **Soạn / Song song / Xem trước** để xem tài liệu sẽ hiển thị thế nào.
5. Điền **Ghi chú thay đổi** (vd: "bổ sung bước chốt kỳ") để dễ tra lại trong lịch sử.
6. **Lưu**. Mỗi lần lưu có thay đổi sẽ tạo **một phiên bản mới**; lưu mà không đổi gì thì giữ nguyên. Tài liệu hiện ngay ở nút **Hướng dẫn**/phím **F1** của các trang đã gắn.

## Viết sao cho AI trả lời đúng

- Mỗi tài liệu một chủ đề; tiêu đề rõ ràng.
- Ghi **tên nút đúng như trên màn hình** và các bước đánh số.
- Điền **Từ khóa** gồm cách gọi khác mà người dùng hay hỏi (ví dụ: "phiếu lương, payslip").
- Liên kết sang tài liệu khác bằng `[[ma-tai-lieu]]`.

## Quản lý phiên bản

- Mỗi phiên bản có **số hiệu** dạng **vX.Y**: tài liệu mới là **v1.0**; mỗi lần lưu có thay đổi tăng số phụ (v1.0 → v1.1 → v1.2); tick **Thay đổi lớn** khi lưu để tăng số chính (v1.2 → v2.0). Khôi phục bản cũ cũng tạo số hiệu mới, ghi chú "Khôi phục từ v…".
- Số hiệu đang dùng hiện ở đầu mỗi tài liệu cho mọi người xem.

1. Mở tài liệu → biểu tượng **đồng hồ** *Lịch sử phiên bản* trên thanh trên cùng: bảng các bản theo số hiệu (mới nhất ở trên, bản *Đang dùng* có nhãn xanh), thời gian, người sửa, ghi chú thay đổi.
2. Bấm một phiên bản → khung bên phải hiện **Nội dung** (chỉ đọc).
3. **So sánh**: so từng dòng bản đó với bản đang dùng — dòng xanh `+` là thêm, dòng đỏ `−` là bỏ.
4. **Khôi phục vX.Y**: đưa bản cũ trở thành bản đang dùng. Bản hiện tại không mất — nó được giữ lại thành một phiên bản trong lịch sử.
5. Tài liệu bị xóa nằm ở mục **Đã xóa** cuối cột trái → bấm **Khôi phục**.

## Lưu trữ

| Nội dung | Nơi lưu |
|---|---|
| Tài liệu đang dùng | bảng `HETHONG_HUONGDAN` trên CSDL |
| Mọi phiên bản (kể cả bản đang dùng), số hiệu vX.Y, người sửa, ghi chú | bảng `HETHONG_HUONGDAN_PHIENBAN` |
| Xóa | xóa mềm — tài liệu vẫn nằm trên CSDL, khôi phục ở mục **Đã xóa** |
| Bản gộp cho AI/công cụ ngoài | `/Home/HuongDanAI` (thêm `?trang=/BangLuong/Index` để lọc theo trang) |

> **Lưu ý:** tài liệu nằm trên CSDL nên cập nhật phần mềm không ảnh hưởng nội dung đã soạn; sao lưu CSDL là sao lưu luôn tài liệu.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'tam-ung-chi-phi')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'tam-ung-chi-phi', @TieuDe = N'Tạm ứng và chi phí dự án', @Nhom = N'Tài chính',
        @ViTri = N'QuanLyTamUng, QuanLyThanhToanTamUng, QuanLyDeNghiThanhToan, ChiPhiDuAn, GhiNhanChiPhiThucTeDuAn, QuanLyChi', @TuKhoa = N'tạm ứng, đề nghị tạm ứng, thanh toán tạm ứng, chi phí, chi phí dự án, phiếu chi, đề nghị thanh toán', @MoTa = N'Lập đề nghị tạm ứng, thanh toán và theo dõi chi phí theo dự án', @ThuTu = 30,
        @NoiDung = N'## Tạm ứng

1. Mở **Quản lý tạm ứng** → **Thêm đề nghị**, nhập số tiền, dự án, nội dung → lưu, chờ duyệt.
2. Sau khi chi xong, lập **Thanh toán tạm ứng** để quyết toán khoản đã ứng.

## Chi phí dự án

- Ghi nhận chi phí thực tế theo dự án và tháng.
- Trang chủ → tab **Sơ đồ tư duy** → *Chi phí chi*: xem chi phí theo cây dự án → nhóm → khoản.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'thong-tin-nhan-su')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'thong-tin-nhan-su', @TieuDe = N'Thông tin nhân sự', @Nhom = N'Nhân sự & lương',
        @ViTri = N'ThongTinNhanSu, DashboardNhanSu, QuaTrinhLuong', @TuKhoa = N'nhân sự, hồ sơ nhân viên, thêm nhân sự, import nhân sự, hết hạn hợp đồng, nâng lương, trình độ', @MoTa = N'Quản lý hồ sơ nhân sự, nhập từ Excel, theo dõi đến hạn và cơ cấu trình độ', @ThuTu = 21,
        @NoiDung = N'## Thêm nhân sự

- **Thêm nhân sự**: nhập từng hồ sơ.
- **Import nhân sự**: nhập hàng loạt từ tệp Excel theo mẫu.
- **Xuất Excel**: tải danh sách đang lọc.

## Các tab

- **Đến hạn**: nhân sự sắp hết hợp đồng và đến kỳ xem xét nâng lương, sắp theo mức độ gấp; bấm để mở hồ sơ.
- **Trình độ**: thống kê cơ cấu nhân sự theo trình độ chuyên môn.

> **Lưu ý:** Chức vụ, bậc lương và loại nhân viên trong hồ sơ ảnh hưởng trực tiếp tới [[bang-luong]].', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = N'tro-ly-ai')
    EXEC dbo.sp_HETHONG_HuongDan_Save @MaCu = NULL, @Ma = N'tro-ly-ai', @TieuDe = N'Trợ lý AI SmartBee', @Nhom = N'Chung',
        @ViTri = N'*', @TuKhoa = N'hỏi ai, trợ lý, chatbot, hỏi đáp, tạo việc nhanh, đính kèm', @MoTa = N'Hỏi cách dùng phần mềm, tra dữ liệu, tạo công việc nhanh bằng câu lệnh', @ThuTu = 2,
        @NoiDung = N'## Trợ lý làm được gì

- Trả lời **cách sử dụng phần mềm** — dựa trên chính các tài liệu hướng dẫn trong hệ thống; cuối câu trả lời có mục *Tài liệu hướng dẫn liên quan* để mở đọc đầy đủ.
- Tra cứu **số liệu** trong phạm vi quyền của bạn (nhân sự, dự án, lương, chi phí…).
- **Tạo mới nhanh**: gõ "tạo công việc Kiểm tra hồ sơ thầu" → trợ lý chuẩn bị form tạo việc đã điền sẵn.

## Cách dùng

1. Gõ câu hỏi vào ô **Hỏi AI** đầu trang → Enter.
2. Bấm các gợi ý dưới khung chat để hỏi tiếp.
3. Bấm **📎** để đính kèm tệp (.txt, .csv, .md sẽ được đọc nội dung) và tạo công việc từ tệp.
4. Gõ "hướng dẫn trang này" để mở tài liệu của trang đang xem.

> **Lưu ý:** Nếu chưa kết nối được trợ lý dữ liệu, trợ lý vẫn trả lời theo tài liệu hướng dẫn.', @GhiChu = N'Nhập bộ tài liệu ban đầu', @ThayDoiLon = 0, @NguoiSua = 'system';
GO

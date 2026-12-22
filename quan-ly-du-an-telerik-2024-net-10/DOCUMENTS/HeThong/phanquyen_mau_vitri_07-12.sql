/* =====================================================================================================================
   MẪU VỊ TRÍ (07/12/2026) — áp quyền cho nhiều người bằng MỘT thao tác
   Chủ dự án: «Hiện tại có gần hơn 100 chức năng, hãy đề xuất cách tổ chức phân quyền dễ kiểm soát nhất, triển khai cho từng cá nhân nhanh nhất,
              ít thao tác nhất» → bảng DeXuat_PhanQuyen_79TK_07-12.md → «Theo đề xuất».
   Mô hình 3 tầng: (1) nhóm quyền theo mảng, mỗi mảng 2 mức «Nhóm · X» (đủ quyền) / «Nhóm · X (xem)» (Xem + Thống kê)
                   (2) MẪU VỊ TRÍ = vai trò chính + danh sách nhóm  (bảng HT_MAU_VITRI — sửa mẫu ở một chỗ)
                   (3) ngoại lệ từng người (HT_QUYEN_RIENG MaThem / MaBo).
   Áp mẫu = sp_HT_NhomQuyen_Luu chế độ DAT → có lô + lịch sử + Phục hồi như mọi lần sửa nhóm.
   Điều kiện: đã chạy quyen_rieng_canhan_07-12.sql + phanquyen_nhomchucnang_07-12.sql (bản có nhóm «(xem)»).
   Idempotent: bảng IF NOT EXISTS, mẫu MERGE theo tên, SP CREATE OR ALTER. KHÔNG tự đổi quyền của ai — chỉ khi gọi sp_HT_MauViTri_Ap.
   Đã chạy: DEV 07/12 · PROD 07/12/2026 (chủ dự án «Chạy PROD»; md5 SP khớp; áp 75 TK 8 lô — MauViTri_ApPROD_07-12.md)
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo.HT_MAU_VITRI', 'U') IS NULL
CREATE TABLE dbo.HT_MAU_VITRI (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_HT_MAU_VITRI_Id DEFAULT NEWID() CONSTRAINT PK_HT_MAU_VITRI PRIMARY KEY,
    Ten NVARCHAR(100) NOT NULL CONSTRAINT UX_HT_MAU_VITRI_Ten UNIQUE,
    VaiTroChinh NVARCHAR(200) NOT NULL,          -- tên VAITRO làm vai trò chính
    Nhom NVARCHAR(MAX) NOT NULL,                 -- JSON mảng tên VAITRO «Nhóm · …»
    MoTa NVARCHAR(500) NULL, Sort INT NOT NULL CONSTRAINT DF_HT_MAU_VITRI_Sort DEFAULT 0,
    NguoiSua VARCHAR(256) NULL, NgaySua DATETIME NULL);
GO
MERGE dbo.HT_MAU_VITRI AS T
USING (VALUES
 (N'Nhân viên', N'Nhân viên (cơ bản)', N'[]', N'Xử lý công việc, thống kê cá nhân/phòng, thông báo, đơn từ, tạm ứng — thực tập, tạp vụ, marketing…', 10),
 (N'Triển khai hiện trường', N'Nhân viên (cơ bản)', N'["Nhóm · Dự án (xem)","Nhóm · Chấm công (xem)","Nhóm · Tài sản (xem)"]', N'Nhân viên triển khai / chỉnh lý tại dự án', 20),
 (N'Leader triển khai', N'Nhân viên (cơ bản)', N'["Nhóm · Chấm công","Nhóm · Dự án","Nhóm · Tài sản (xem)","Nhóm · Nhân sự (xem)"]', N'Leader / quản lý số hoá – chỉnh lý: chấm công, sản lượng, phân công', 30),
 (N'Lập trình viên', N'Nhân viên (cơ bản)', N'["Nhóm · Dự án","Nhóm · Chấm công (xem)","Nhóm · Tài sản (xem)"]', N'Phòng Kỹ thuật / R&D', 40),
 (N'Nhân viên dự án', N'Nhân viên (cơ bản)', N'["Nhóm · Dự án","Nhóm · Chấm công (xem)","Nhóm · Tài sản (xem)"]', N'Phòng Dự án', 50),
 (N'Trưởng phòng dự án / kỹ thuật', N'Nhân viên (cơ bản)', N'["Nhóm · Dự án","Nhóm · Chấm công","Nhóm · Tài sản (xem)","Nhóm · Nhân sự (xem)","Nhóm · Tài chính – Kế toán (xem)"]', N'Trưởng phòng Dự án / Kỹ thuật / Leader triển khai', 60),
 (N'Hành chính – Nhân sự', N'Nhân viên (cơ bản)', N'["Nhóm · Nhân sự","Nhóm · Chấm công","Nhóm · Tài sản","Nhóm · Văn bản","Nhóm · Dự án (xem)"]', N'Nhân viên hành chính – nhân sự', 70),
 (N'Trưởng phòng HCTH', N'Nhân viên (cơ bản)', N'["Nhóm · Nhân sự","Nhóm · Chấm công","Nhóm · Tài sản","Nhóm · Văn bản","Nhóm · Lương","Nhóm · Dự án (xem)","Nhóm · Tài chính – Kế toán (xem)"]', N'Trưởng phòng hành chính tổng hợp', 80),
 (N'Tài chính – Kế toán', N'Nhân viên (cơ bản)', N'["Nhóm · Tài chính – Kế toán","Nhóm · Lương","Nhóm · Nhân sự","Nhóm · Dự án"]', N'Kế toán, tài chính, lương, hoá đơn (như hienltt 07/12)', 90),
 (N'Điều hành', N'Điều hành (CEO)', N'[]', N'Ban giám đốc: xem + duyệt toàn bộ nghiệp vụ, không quản trị hệ thống', 100)
) AS S (Ten, VaiTroChinh, Nhom, MoTa, Sort) ON T.Ten = S.Ten
WHEN MATCHED THEN UPDATE SET VaiTroChinh = S.VaiTroChinh, Nhom = S.Nhom, MoTa = S.MoTa, Sort = S.Sort, NguoiSua = 'claude:mau-vitri-0712', NgaySua = GETDATE()
WHEN NOT MATCHED THEN INSERT (Ten, VaiTroChinh, Nhom, MoTa, Sort, NguoiSua, NgaySua) VALUES (S.Ten, S.VaiTroChinh, S.Nhom, S.MoTa, S.Sort, 'claude:mau-vitri-0712', GETDATE());
GO
/* Danh sách mẫu + id vai trò chính + id nhóm (JSON) + số người đang khớp đúng mẫu */
CREATE OR ALTER PROCEDURE dbo.sp_HT_MauViTri_DanhSach
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH M AS (
        SELECT M.Id, M.Ten, M.VaiTroChinh, M.MoTa, M.Sort, M.Nhom,
               (SELECT TOP 1 V.Id FROM dbo.VAITRO V WHERE V.TenGoi = M.VaiTroChinh AND ISNULL(V.IsDeleted, 0) = 0 ORDER BY V.NgayTao) VaiTroChinhId
        FROM dbo.HT_MAU_VITRI M)
    SELECT CAST(M.Id AS VARCHAR(36)) Id, M.Ten, M.MoTa, M.Sort, M.VaiTroChinh, CAST(M.VaiTroChinhId AS VARCHAR(36)) VaiTroChinhId,
           (SELECT CAST(V.Id AS VARCHAR(36)) Id, V.TenGoi FROM OPENJSON(M.Nhom) J
              JOIN dbo.VAITRO V ON V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0 FOR JSON PATH) NhomJson,
           (SELECT COUNT(*) FROM OPENJSON(M.Nhom) J WHERE NOT EXISTS (SELECT 1 FROM dbo.VAITRO V WHERE V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0)) SoNhomThieu,
           (SELECT COUNT(*) FROM dbo.TAIKHOAN T
             WHERE ISNULL(T.IsDeleted, 0) = 0 AND T.IsActived = 1 AND T.VaiTroId = M.VaiTroChinhId
               AND NOT EXISTS (SELECT V.Id FROM OPENJSON(M.Nhom) J JOIN dbo.VAITRO V ON V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0
                               EXCEPT SELECT N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id)
               AND NOT EXISTS (SELECT N.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN N WHERE N.TaiKhoanId = T.Id
                               EXCEPT SELECT V.Id FROM OPENJSON(M.Nhom) J JOIN dbo.VAITRO V ON V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0)) SoNguoi
    FROM M ORDER BY M.Sort, M.Ten;
END
GO
/* Áp mẫu cho nhiều người: vai trò chính + ĐẶT đúng danh sách nhóm của mẫu (thay nhóm cũ). Ngoại lệ riêng (HT_QUYEN_RIENG) giữ nguyên.
   Chỉ admin (kiểm trong sp_HT_NhomQuyen_Luu). Trả như sp_HT_NhomQuyen_Luu: (SoThayDoi, Lo) + danh sách tài khoản đã đổi. */
CREATE OR ALTER PROCEDURE dbo.sp_HT_MauViTri_Ap
    @iNguoi VARCHAR(256), @iTaiKhoanJson NVARCHAR(MAX), @iMau NVARCHAR(100), @iLyDo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @vt UNIQUEIDENTIFIER, @nhom NVARCHAR(MAX), @ten NVARCHAR(100);
    SELECT @ten = M.Ten,
           @vt = (SELECT TOP 1 V.Id FROM dbo.VAITRO V WHERE V.TenGoi = M.VaiTroChinh AND ISNULL(V.IsDeleted, 0) = 0 ORDER BY V.NgayTao),
           @nhom = (SELECT '[' + ISNULL(STRING_AGG('"' + CAST(V.Id AS VARCHAR(36)) + '"', ','), '') + ']'
                      FROM OPENJSON(M.Nhom) J JOIN dbo.VAITRO V ON V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0)
    FROM dbo.HT_MAU_VITRI M WHERE M.Ten = @iMau OR CAST(M.Id AS VARCHAR(36)) = @iMau;
    IF @ten IS NULL THROW 52170, N'Không tìm thấy mẫu vị trí.', 1;
    IF @vt IS NULL THROW 52171, N'Mẫu chưa có vai trò chính trên hệ thống.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HT_MAU_VITRI M CROSS APPLY OPENJSON(M.Nhom) J
               WHERE M.Ten = @ten AND NOT EXISTS (SELECT 1 FROM dbo.VAITRO V WHERE V.TenGoi = J.[value] AND ISNULL(V.IsDeleted, 0) = 0))
        THROW 52172, N'Mẫu có nhóm quyền chưa tạo — chạy phanquyen_nhomchucnang_07-12.sql.', 1;
    DECLARE @ly NVARCHAR(500) = LEFT(N'Áp mẫu «' + @ten + N'»' + ISNULL(N': ' + NULLIF(LTRIM(RTRIM(@iLyDo)), N''), N''), 500);
    EXEC dbo.sp_HT_NhomQuyen_Luu @iNguoi = @iNguoi, @iTaiKhoanJson = @iTaiKhoanJson, @iVaiTroChinhId = @vt, @iCheDo = 'DAT', @iNhomJson = @nhom, @iLyDo = @ly;
END
GO
EXEC dbo.sp_HT_MauViTri_DanhSach;

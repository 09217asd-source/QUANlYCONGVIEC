/* ============================================================================
   sp_DUAN_NguoiThamGia_ChiTiet — chi tiết người tham gia cho màn Quản lý dự án (Index 2 cột)
   Trả 1 chuỗi JSON: { "ThanhVien":[...], "QuanLyCC":[...] }
     ThanhVien = DUAN_QUANLYDUAN_PHANCONGNHANSU (NhanSuId = TAIKHOAN.Id)
     QuanLyCC  = CL_CHAMNHANH_QUANLY còn hiệu lực (quản lý chấm công dự án)
   Mỗi người: Id (TAIKHOAN.Id), Ten, PhongBan, Sdt, Cccd, TaiKhoan (@UserName).
   Chỉ ĐỌC. Đối tác đọc riêng qua /QuanLyDuAn/DoiTacApi/ds (sp_DUAN_DOITAC) nên không gộp ở đây.
   -- Đã chạy DEV + PROD 09/12/2026 (md5 OBJECT_DEFINITION khớp 1aadccb4519a26a59cd034bfcf0de855).
   -- Kiểm PROD: VCT-Hiday 36 TV đủ phòng ban/SĐT/CCCD/@tk; dự án IB2600446273 có 3 quản lý chấm công thật.
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_NguoiThamGia_ChiTiet
    @iDuAnId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    -- Gom vào 1 biến NVARCHAR(MAX) rồi SELECT scalar: tránh FOR JSON bị cắt ~2033 ký tự/dòng
    -- (ExecuteScalar bên BE chỉ lấy mảnh đầu → JSON đứt với dự án nhiều người).
    DECLARE @json NVARCHAR(MAX) = (
    SELECT
        NgayTao = CONVERT(VARCHAR(19), d.NgayTao, 126),
        NguoiTao = d.NguoiTao,
        ThanhVien = ISNULL(JSON_QUERY((
            SELECT CAST(a.Id AS VARCHAR(36)) AS Id,
                   COALESCE(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.Ten, a.UserName) AS Ten,
                   pb.TenGoi AS PhongBan,
                   NULLIF(LTRIM(RTRIM(COALESCE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), a.SoDienThoai))), N'') AS Sdt,
                   NULLIF(LTRIM(RTRIM(t.CCCD)), N'') AS Cccd,
                   a.UserName AS TaiKhoan
              FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc
              JOIN dbo.TAIKHOAN a ON a.Id = pc.NhanSuId
              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
              LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = COALESCE(t.PhongBanId, a.PhongBanId)
             WHERE pc.DuAnId = @iDuAnId AND ISNULL(pc.IsDeleted, 0) = 0
             ORDER BY Ten
             FOR JSON PATH)), N'[]'),
        /* CL_CHAMNHANH_QUANLY.NhanSuId = THONGTINNHANSU.Id (KHÔNG phải TAIKHOAN.Id);
           tài khoản nối qua TAIKHOAN.NhanSuId. DISTINCT theo người (có thể nhiều dòng uỷ quyền). */
        QuanLyCC = ISNULL(JSON_QUERY((
            SELECT CAST(COALESCE(a.Id, dn.NhanSuId) AS VARCHAR(36)) AS Id,
                   COALESCE(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.Ten, a.UserName) AS Ten,
                   pb.TenGoi AS PhongBan,
                   NULLIF(LTRIM(RTRIM(COALESCE(NULLIF(LTRIM(RTRIM(t.SoDienThoai)), N''), a.SoDienThoai))), N'') AS Sdt,
                   NULLIF(LTRIM(RTRIM(t.CCCD)), N'') AS Cccd,
                   a.UserName AS TaiKhoan
              FROM (SELECT DISTINCT q.NhanSuId
                      FROM dbo.CL_CHAMNHANH_QUANLY q
                     WHERE q.DuAnId = @iDuAnId AND ISNULL(q.TrangThai, 1) = 1 AND q.NgayThuHoi IS NULL) dn
              JOIN dbo.THONGTINNHANSU t ON t.Id = dn.NhanSuId
              LEFT JOIN dbo.TAIKHOAN a ON a.NhanSuId = dn.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
              LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
             ORDER BY Ten
             FOR JSON PATH)), N'[]')
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE d.Id = @iDuAnId
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    SELECT @json AS Json;
END

/* =====================================================================================================================
   09/12/2026 — Sửa quyền ghi VAI TRÒ DỰ ÁN cho khớp nguyên tắc «chỉ người được PHÂN QUYỀN chức năng này mới toàn quyền».
   Trước: sp_DUAN_VaiTro (LUU) chỉ cho ghi với quản trị / người tạo / người chủ trì (THROW 51304)
          → người CHỈ có quyền CẬP NHẬT màn «Quản lý dự án» (FE hiện nút, pjSua=Model.IsCapNhat) bị SP từ chối khi lưu.
   Sau : thêm 1 vế OR — cho ghi nếu quyền hiệu lực &4 (SỬA) trên 'quanlyduancontroller'
          (dbo.fn_HT_QuyenHieuLuc_Ma = vai trò ∪ nhóm ∪ cấp thêm − hạn chế riêng; bit: 1 Xem·2 Thêm·4 Sửa·8 Xoá·16 Duyệt·32 TK).
   Chỉ ĐỔI khối kiểm quyền; phần còn lại của SP giữ nguyên. Không tạo quyền mới, không đụng C#/FE (attribute vaitro-ghi vẫn XEM;
   người chủ trì vẫn qua như cũ vì SP tự kiểm chủ trì — AttributePermission không đọc được DuAnId trong chuỗi json).
   Đồng bộ: DOCUMENTS/DuAn/duan_vaitro_danhmuc_09-12.sql (bản gốc SP).
   Idempotent (CREATE OR ALTER). PHỤ THUỘC: dbo.fn_HT_QuyenHieuLuc_Ma (đã có DEV + PROD 07/12).
   Đã chạy: DEV 09/12/2026 (ok 2 batch; SP có vế quyền; mẫu anlv/annv Ma=15 không quản trị → nay qua) · PROD 09/12/2026 (chủ dự án «Chạy PROD»; md5 OBJECT_DEFINITION DEV = PROD = 57686666099e6b336aff833a02af20f1).
   PHỤC HỒI: chạy lại DOCUMENTS/DuAn/duan_vaitro_danhmuc_09-12.sql (khối sp_DUAN_VaiTro) để quay về bản cũ.
   ===================================================================================================================== */

-- Chặn chạy nếu thiếu hàm quyền hiệu lực (tránh ALTER SP rồi lỗi runtime)
IF OBJECT_ID('dbo.fn_HT_QuyenHieuLuc_Ma') IS NULL
    THROW 51399, N'Thiếu dbo.fn_HT_QuyenHieuLuc_Ma — chạy manhinh_drive_phamvi_quyen_07-12.sql trước.', 1;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_VaiTro
    @iUserName NVARCHAR(100), @iThaoTac VARCHAR(10), @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tt VARCHAR(10) = UPPER(ISNULL(@iThaoTac,'DOC'));
    IF ISJSON(ISNULL(@iJson,'{}')) = 0 THROW 51301, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.DuAnId'),'') AS UNIQUEIDENTIFIER);
    DECLARE @ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson,'$.MaDuAn'))),'');
    IF @da IS NULL AND @ma IS NOT NULL
        SELECT TOP 1 @da = Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted,0) = 0 ORDER BY NgayTao DESC;

    IF @tt = 'DOC'
    BEGIN
        -- Shape giữ nguyên để BE/FE cũ chạy; VaiTro = Ma danh mục (động, không chỉ 3)
        SELECT v.VaiTro, CAST(v.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId,
               LTRIM(RTRIM(ISNULL(tk.HoLot,'') + ' ' + ISNULL(tk.Ten,''))) AS Ten
        FROM dbo.DUAN_QUANLYDUAN_VAITRO v LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = v.TaiKhoanId
        WHERE v.DuAnId = @da
        ORDER BY v.VaiTro, v.ThuTu;
        RETURN;
    END
    IF @tt <> 'LUU' THROW 51302, N'Thao tác không hợp lệ.', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND ISNULL(IsDeleted,0) = 0)
        THROW 51303, N'Không tìm thấy dự án.', 1;
    -- 09/12: cho ghi với người CÓ QUYỀN CẬP NHẬT màn Quản lý dự án (quyền hiệu lực &4), ngoài quản trị / chủ trì / người tạo.
    IF dbo.fn_QCV_LaQuanTri(@iUserName) = 0
       AND dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlyduancontroller') & 4 <> 4
       AND NOT EXISTS (
        SELECT 1 FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
        WHERE d.Id = @da AND (d.NguoiTao = @iUserName OR ct.UserName = @iUserName))
        THROW 51304, N'Chỉ người có quyền Cập nhật dự án, người chủ trì, người tạo hoặc quản trị được đổi vai trò dự án.', 1;

    DECLARE @moi TABLE (Ma VARCHAR(30), VaiTroId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, ThuTu INT, LoaiChon VARCHAR(5));

    IF JSON_QUERY(@iJson,'$.Items') IS NOT NULL
    BEGIN
        -- Mới (động): Items:[{Ma, TaiKhoanIds:[...]}] — thay TOÀN BỘ bộ vai trò của dự án
        INSERT @moi(Ma, TaiKhoanId, ThuTu)
        SELECT UPPER(i.Ma), TRY_CAST(tk.[value] AS UNIQUEIDENTIFIER), CAST(tk.[key] AS INT)
        FROM OPENJSON(@iJson,'$.Items') WITH (Ma VARCHAR(30) '$.Ma', TaiKhoanIds NVARCHAR(MAX) '$.TaiKhoanIds' AS JSON) i
        CROSS APPLY OPENJSON(i.TaiKhoanIds) tk;
    END
    ELSE
    BEGIN
        -- Cũ (tương thích): Tester / CodePH / TestPH
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'TESTER', TRY_CAST(NULLIF(JSON_VALUE(@iJson,'$.Tester'),'') AS UNIQUEIDENTIFIER), 0;
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'CODE_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.CodePH');
        INSERT @moi(Ma,TaiKhoanId,ThuTu) SELECT 'TEST_PH', TRY_CAST([value] AS UNIQUEIDENTIFIER), CAST([key] AS INT) FROM OPENJSON(@iJson,'$.TestPH');
    END

    -- Gắn VaiTroId + LoaiChon từ danh mục (chỉ vai trò còn hiệu lực); loại Ma lạ / người không tồn tại
    UPDATE m SET m.VaiTroId = d.Id, m.LoaiChon = d.LoaiChon
    FROM @moi m JOIN dbo.DM_DUAN_VAITRO d ON d.Ma = m.Ma AND d.IsActived = 1;
    DELETE FROM @moi WHERE VaiTroId IS NULL OR TaiKhoanId IS NULL
        OR NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = TaiKhoanId);
    -- Bỏ trùng trong cùng vai trò
    ;WITH x AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma, TaiKhoanId ORDER BY ThuTu) rn FROM @moi) DELETE FROM x WHERE rn > 1;
    -- LoaiChon = MOT → chỉ giữ 1 người
    ;WITH y AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY Ma ORDER BY ThuTu) rn FROM @moi WHERE LoaiChon='MOT') DELETE FROM y WHERE rn > 1;

    DECLARE @truoc NVARCHAR(MAX) = (SELECT VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da ORDER BY VaiTro, ThuTu FOR JSON PATH);
    DECLARE @sau   NVARCHAR(MAX) = (SELECT Ma AS VaiTro, CAST(TaiKhoanId AS VARCHAR(36)) TaiKhoanId FROM @moi ORDER BY Ma, ThuTu FOR JSON PATH);
    IF ISNULL(@truoc,'') <> ISNULL(@sau,'')
    BEGIN
        BEGIN TRAN;
        DELETE dbo.DUAN_QUANLYDUAN_VAITRO WHERE DuAnId = @da;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO(DuAnId, VaiTro, VaiTroId, TaiKhoanId, ThuTu, NguoiTao)
        SELECT @da, Ma, VaiTroId, TaiKhoanId, ThuTu, @iUserName FROM @moi;
        INSERT dbo.DUAN_QUANLYDUAN_VAITRO_LS(DuAnId, Truoc, Sau, NguoiSua) VALUES (@da, @truoc, @sau, @iUserName);
        COMMIT;
    END
    SELECT CAST(@da AS VARCHAR(36)) AS DuAnId, CASE WHEN ISNULL(@truoc,'') <> ISNULL(@sau,'') THEN 1 ELSE 0 END AS DaDoi;
END
GO

/* =====================================================================================================================
   03/12/2026 — HỢP NHẤT «ThongTinNhanSu › Bậc lương & đãi ngộ › Lương cơ bản» VỚI «Quá trình thâm niên» (chức năng Lương)
   MỘT NGUỒN DUY NHẤT: HR_LUONG_THAMSO_NHANSU (TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe…).
   - DOC : tab Bậc lương đọc thẳng QT (dòng đang dùng) → sửa ở Sổ lương / Quá trình thâm niên thì hồ sơ thấy ngay.
   - GHI : lưu hồ sơ → thay các dòng QT của người đó theo đúng danh sách trên tab:
           dòng không còn → IsDeleted = 1; dòng giữ Id → cập nhật từ ngày / lương / ghi chú; dòng mới → thêm
           (cơm trưa / tỷ lệ xăng xe lấy theo dòng đang hiệu lực tại ngày đó). MucLuong hồ sơ = LuongCB hiệu lực hôm nay.
           Bảng lương các tháng đã chi KHÔNG bị ghi. Mỗi lần ghi lưu nhật ký trước/sau (HR_LUONGCB_TTNS_LS) để phục hồi.
   - PHUCHOI: @iJson = {"LanId":"…"} → trả QT + MucLuong về trạng thái trước lần ghi đó.
   Bảng NHANSU_LUONGCOBAN vẫn được BE ghi song song (bản sao), không còn là nguồn đọc.
   CREATE OR ALTER / IF NOT EXISTS — y hệt PROD + DEV.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_LUONGCB_TTNS_LS') IS NULL
CREATE TABLE dbo.HR_LUONGCB_TTNS_LS (
    LanId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_LUONGCB_TTNS_LS PRIMARY KEY,
    NhanSuId UNIQUEIDENTIFIER NOT NULL, HanhDong VARCHAR(20) NOT NULL,
    TruocJson NVARCHAR(MAX) NULL, MucLuongTruoc FLOAT NULL, SauJson NVARCHAR(MAX) NULL,
    NguoiSua VARCHAR(256) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE()
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_LuongCB_TTNS
    @iHanhDong VARCHAR(20), @iNhanSuId UNIQUEIDENTIFIER, @iUserName VARCHAR(256) = NULL, @iJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HD VARCHAR(20) = UPPER(ISNULL(@iHanhDong, 'DOC')), @Nguoi VARCHAR(256) = ISNULL(@iUserName, 'system');

    IF @HD = 'GHI'
    BEGIN
        IF @iJson IS NULL OR ISJSON(@iJson) = 0 THROW 51801, N'Danh sách lương cơ bản không hợp lệ.', 1;
        DECLARE @Ds TABLE (Id UNIQUEIDENTIFIER NULL, TuNgay DATE NOT NULL, LuongCB DECIMAL(18, 2) NOT NULL, GhiChu NVARCHAR(500) NULL);
        INSERT @Ds
        SELECT TRY_CAST(JSON_VALUE(j.value, '$.Id') AS UNIQUEIDENTIFIER),
               CAST(TRY_CAST(JSON_VALUE(j.value, '$.NgayApDung') AS DATETIME2) AS DATE),
               TRY_CAST(JSON_VALUE(j.value, '$.LuongCoBan') AS DECIMAL(18, 2)),
               JSON_VALUE(j.value, '$.GhiChu')
        FROM OPENJSON(@iJson) j
        WHERE TRY_CAST(JSON_VALUE(j.value, '$.NgayApDung') AS DATETIME2) IS NOT NULL AND TRY_CAST(JSON_VALUE(j.value, '$.LuongCoBan') AS DECIMAL(18, 2)) IS NOT NULL;
        IF EXISTS (SELECT TuNgay FROM @Ds GROUP BY TuNgay HAVING COUNT(*) > 1) THROW 51802, N'Hai dòng lương cơ bản trùng ngày áp dụng.', 1;
        -- 04/12/2026: danh sách rỗng = nơi gọi không gửi dữ liệu thật (lưới ẩn / chưa khởi tạo) → KHÔNG đổi gì, tuyệt đối không xoá cả quá trình
        IF NOT EXISTS (SELECT 1 FROM @Ds) BEGIN SELECT CAST(NULL AS UNIQUEIDENTIFIER) LanId, 0 SoDoi; RETURN; END

        DECLARE @Lan UNIQUEIDENTIFIER = NEWID();
        DECLARE @Truoc NVARCHAR(MAX) = (SELECT CAST(Id AS VARCHAR(36)) Id, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NguoiSua, NgaySua
                                        FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0 FOR JSON PATH);
        DECLARE @MlTruoc FLOAT = (SELECT MucLuong FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId);
        -- không đổi gì → không ghi nhật ký
        IF NOT EXISTS (SELECT TuNgay, LuongCB FROM @Ds EXCEPT SELECT TuNgay, CAST(LuongCB AS DECIMAL(18, 2)) FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0)
           AND NOT EXISTS (SELECT TuNgay, CAST(LuongCB AS DECIMAL(18, 2)) FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0 EXCEPT SELECT TuNgay, LuongCB FROM @Ds)
        BEGIN SELECT CAST(NULL AS UNIQUEIDENTIFIER) LanId, 0 SoDoi; RETURN; END

        DECLARE @Cu TABLE (Id UNIQUEIDENTIFIER, TuNgay DATE, Com DECIMAL(18, 2), Xang DECIMAL(18, 4));
        INSERT @Cu SELECT Id, TuNgay, MucComTruaNgay, TyLeXangXe FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @iNhanSuId AND ISNULL(IsDeleted, 0) = 0;

        BEGIN TRAN;
        -- dòng không còn trên tab (khớp theo Id, hoặc theo ngày khi Id không thuộc QT) → ẩn
        UPDATE q SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_LUONG_THAMSO_NHANSU q
        WHERE q.NhanSuId = @iNhanSuId AND ISNULL(q.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM @Ds d WHERE d.Id = q.Id)
          AND NOT EXISTS (SELECT 1 FROM @Ds d WHERE d.TuNgay = q.TuNgay AND (d.Id IS NULL OR NOT EXISTS (SELECT 1 FROM @Cu c WHERE c.Id = d.Id)));
        -- dòng giữ Id hoặc cùng ngày → cập nhật
        UPDATE q SET TuNgay = d.TuNgay, LuongCB = d.LuongCB, GhiChu = ISNULL(d.GhiChu, q.GhiChu), NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_LUONG_THAMSO_NHANSU q
        JOIN @Ds d ON d.Id = q.Id OR (d.TuNgay = q.TuNgay AND (d.Id IS NULL OR NOT EXISTS (SELECT 1 FROM @Cu c WHERE c.Id = d.Id)))
        WHERE q.NhanSuId = @iNhanSuId AND ISNULL(q.IsDeleted, 0) = 0 AND (q.TuNgay <> d.TuNgay OR CAST(q.LuongCB AS DECIMAL(18, 2)) <> d.LuongCB OR ISNULL(q.GhiChu, N'') <> ISNULL(d.GhiChu, ISNULL(q.GhiChu, N'')));
        -- dòng mới
        INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        SELECT CASE WHEN d.Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU x WHERE x.Id = d.Id) THEN d.Id ELSE NEWID() END,
               @iNhanSuId, d.TuNgay, d.LuongCB,
               COALESCE(tr.Com, dau.Com), COALESCE(tr.Xang, dau.Xang), d.GhiChu, 'ho-so', GETDATE(), @Nguoi, GETDATE(), @Nguoi, 0
        FROM @Ds d
        OUTER APPLY (SELECT TOP 1 c.Com, c.Xang FROM @Cu c WHERE c.TuNgay <= d.TuNgay ORDER BY c.TuNgay DESC) tr
        OUTER APPLY (SELECT TOP 1 c.Com, c.Xang FROM @Cu c ORDER BY c.TuNgay) dau
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU q WHERE q.NhanSuId = @iNhanSuId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay = d.TuNgay);
        -- mức lương hồ sơ = dòng hiệu lực hôm nay
        UPDATE ns SET MucLuong = x.LuongCB
        FROM dbo.THONGTINNHANSU ns
        CROSS APPLY (SELECT TOP 1 LuongCB FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = ns.Id AND ISNULL(IsDeleted, 0) = 0 AND TuNgay <= CAST(GETDATE() AS DATE) ORDER BY TuNgay DESC) x
        WHERE ns.Id = @iNhanSuId;
        INSERT dbo.HR_LUONGCB_TTNS_LS (LanId, NhanSuId, HanhDong, TruocJson, MucLuongTruoc, SauJson, NguoiSua)
        VALUES (@Lan, @iNhanSuId, 'GHI', @Truoc, @MlTruoc, @iJson, @Nguoi);
        COMMIT;
        SELECT @Lan LanId, 1 SoDoi; RETURN;
    END

    IF @HD = 'PHUCHOI'
    BEGIN
        DECLARE @L UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LanId') AS UNIQUEIDENTIFIER), @Tr NVARCHAR(MAX), @Ml FLOAT, @Ns UNIQUEIDENTIFIER;
        SELECT @Tr = TruocJson, @Ml = MucLuongTruoc, @Ns = NhanSuId FROM dbo.HR_LUONGCB_TTNS_LS WHERE LanId = @L;
        IF @Ns IS NULL THROW 51803, N'Không tìm thấy lần ghi cần phục hồi.', 1;
        BEGIN TRAN;
        UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE() WHERE NhanSuId = @Ns AND ISNULL(IsDeleted, 0) = 0;
        UPDATE q SET IsDeleted = 0, TuNgay = j.TuNgay, LuongCB = j.LuongCB, GhiChu = j.GhiChu, NguoiSua = @Nguoi, NgaySua = GETDATE()
        FROM dbo.HR_LUONG_THAMSO_NHANSU q
        JOIN OPENJSON(@Tr) WITH (Id UNIQUEIDENTIFIER, TuNgay DATE, LuongCB DECIMAL(18, 2), GhiChu NVARCHAR(500)) j ON j.Id = q.Id;
        UPDATE dbo.THONGTINNHANSU SET MucLuong = @Ml WHERE Id = @Ns;
        INSERT dbo.HR_LUONGCB_TTNS_LS (LanId, NhanSuId, HanhDong, TruocJson, SauJson, NguoiSua) VALUES (NEWID(), @Ns, 'PHUCHOI', NULL, @iJson, @Nguoi);
        COMMIT;
        SELECT @L LanId, 1 SoDoi; RETURN;
    END

    -- DOC: danh sách lương cơ bản = Quá trình thâm niên (dòng đang dùng), mới nhất trước
    SELECT q.Id, q.NhanSuId, CAST(q.LuongCB AS FLOAT) LuongCoBan, CAST(q.TuNgay AS DATETIME) NgayApDung, q.GhiChu
    FROM dbo.HR_LUONG_THAMSO_NHANSU q
    WHERE q.NhanSuId = @iNhanSuId AND ISNULL(q.IsDeleted, 0) = 0
    ORDER BY q.TuNgay DESC;
END
GO

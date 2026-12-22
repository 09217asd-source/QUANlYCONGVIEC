/* THÊM 5 NGƯỜI HINOVA VÀO O2 (16/12/2026) — chủ dự án: «thêm tailt, tramttb và tannd vào O2 vào phòng dự án của O2; thêm sontc, kimta [kimnta] vào O2 vào phòng kỹ thuật của O2».
   1. O2 chưa có Phòng Dự án → tạo (mã O2-DA) qua sp_DM_Chung 'luu'.
   2. Gắn quan hệ làm việc phụ ở O2 qua sp_HR_NhanSu_DonVi DENGHI → DUYET → SUA, loại 6 «Không trả lương» (như vietlq / hieutc 15/12) → tài khoản tự có O2 trong danh sách chuyển đơn vị.
   Hồ sơ chính, phòng ban và lương ở HINOVA không đổi. Chạy lại không đổi gì thêm; người không có trong CSDL thì bỏ qua.
   Đã chạy: xem DOCUMENTS/ClaudeMemory/duan-theo-donvi-1612.md. Phục hồi: cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @O2 uniqueidentifier = '2F0EB54E-3FE2-4AD7-A6C8-9F35D4A1A55B', @Ng nvarchar(100) = N'claude:o2-5nguoi-1612', @J nvarchar(max), @Dn uniqueidentifier, @Qh uniqueidentifier, @Ns uniqueidentifier, @Pb uniqueidentifier, @U nvarchar(50), @MaPb nvarchar(50), @TenPb nvarchar(200);
DECLARE @Kq TABLE (Kq nvarchar(max));
IF NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE DonViId = @O2 AND ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(TenGoi)) COLLATE Latin1_General_CI_AI = N'Phòng Dự án' COLLATE Latin1_General_CI_AI)
BEGIN
    SET @J = (SELECT 'phongban' AS Ma, JSON_QUERY((SELECT CAST(@O2 AS varchar(36)) AS DonViId, N'O2-DA' AS Ma, N'Phòng Dự án' AS TenGoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Dong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_DM_Chung @Lenh = 'luu', @Json = @J, @Nguoi = @Ng;
END
DECLARE cu CURSOR LOCAL STATIC FOR SELECT * FROM (VALUES (N'tailt', N'Phòng Dự án'), (N'tramttb', N'Phòng Dự án'), (N'tannd', N'Phòng Dự án'), (N'sontc', N'Phòng Kỹ thuật'), (N'kimnta', N'Phòng Kỹ thuật')) v(U, Pb);
OPEN cu; FETCH NEXT FROM cu INTO @U, @TenPb;
WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT @Pb = NULL, @Ns = NULL, @Qh = NULL, @Dn = NULL;
    SELECT TOP 1 @Pb = Id FROM dbo.DM_PHONGBAN WHERE DonViId = @O2 AND ISNULL(IsDeleted, 0) = 0 AND LTRIM(RTRIM(TenGoi)) COLLATE Latin1_General_CI_AI = @TenPb COLLATE Latin1_General_CI_AI;
    IF @Pb IS NULL THROW 50002, N'Không thấy phòng ban O2.', 1;
    SELECT TOP 1 @Ns = t.NhanSuId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId WHERE t.UserName = @U AND ISNULL(t.IsDeleted, 0) = 0;
    IF @Ns IS NOT NULL
    BEGIN
        SELECT @Qh = Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @Ns AND DonViId = @O2 AND IsDeleted = 0;
        IF @Qh IS NULL
        BEGIN
            SET @J = (SELECT 'DENGHI' AS HanhDong, CAST(@Ns AS varchar(36)) AS NhanSuId, CAST(@O2 AS varchar(36)) AS DonViId, @TenPb + N' — làm thêm tại đơn vị, không trả lương tại đây (chủ dự án 16/12/2026)' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
            SET @Dn = TRY_CAST(JSON_VALUE((SELECT TOP 1 Kq FROM @Kq), '$.Id') AS uniqueidentifier);
            SET @J = (SELECT 'DUYET' AS HanhDong, CAST(@Dn AS varchar(36)) AS Id, N'Chủ dự án yêu cầu 16/12/2026 (claude:o2-5nguoi-1612)' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
            SELECT @Qh = Id FROM dbo.HR_NHANSU_DONVI WHERE NhanSuId = @Ns AND DonViId = @O2 AND IsDeleted = 0;
            SET @J = (SELECT 'SUA' AS HanhDong, CAST(@Qh AS varchar(36)) AS Id, 6 AS LoaiNhanVienId, CAST(@Pb AS varchar(36)) AS PhongBanId, N'Chủ dự án yêu cầu 16/12/2026 (claude:o2-5nguoi-1612)' AS GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DELETE @Kq; INSERT @Kq EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = @J, @Nguoi = N'ceo';
        END
    END
    FETCH NEXT FROM cu INTO @U, @TenPb;
END
CLOSE cu; DEALLOCATE cu;
GO
/* PHỤC HỒI: mỗi người EXEC dbo.sp_HR_NhanSu_DonVi @ThamSo = N'{"HanhDong":"DONG","Id":"<HR_NHANSU_DONVI.Id ở O2>","GhiChu":"Phục hồi"}', @Nguoi = N'ceo' (tự tắt O2 trong tài khoản);
   phòng O2-DA khi không còn ai: Danh mục dùng chung › Phòng ban › Xoá. */

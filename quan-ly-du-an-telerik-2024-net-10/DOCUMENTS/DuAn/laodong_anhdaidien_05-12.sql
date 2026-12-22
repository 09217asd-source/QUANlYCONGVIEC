/* =====================================================================================================
   NGƯỜI LAO ĐỘNG TỰ GẮN ẢNH ĐẠI DIỆN TỪ ĐIỆN THOẠI (05/12/2026)
   Trang quét mã chấm công (/ChamCongChinhLy/ChamNhanhQr ?t=<thẻ> | ?d=<điểm> + điện thoại đã khoá): người lao động tự do chụp / chọn ảnh
   → BE lưu tệp vào Files\HINHANH\<NhanSuId>\ (cùng thư mục màn Nhân sự dùng) → SP này ghi THONGTINNHANSU.HinhAnh.
   - Chỉ bằng token thẻ QR cá nhân / điện thoại đã khoá (như cong-xem của sp_DUAN_LAODONG); người mới đăng ký chưa có hồ sơ → chưa gắn được.
   - KIỂM SOÁT: mỗi lần đổi ghi CL_DUAN_LAODONG_LS (Loai = 'ANH', NoiDung giữ đường dẫn ảnh cũ) → thấy ở dòng thời gian «Người lao động»
     của Phân công dự án; tối đa 5 lần / người / ngày; đường dẫn chỉ nhận đúng thư mục của chính người đó.
   - SP mới, KHÔNG sửa sp_DUAN_LAODONG (đã chạy PROD). Không bảng mới. Idempotent.
   Đã chạy: DEV + PROD 05/12/2026 (chủ dự án duyệt «Chạy lên PROD»; md5 SP DEV = PROD).
   Phục hồi: DROP PROCEDURE dbo.sp_CL_LAODONG_ANH;  (ảnh cũ từng người: CL_DUAN_LAODONG_LS WHERE Loai = 'ANH')
   ===================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CL_LAODONG_ANH
    @iLenh  VARCHAR(10),            -- ai (ai đang cầm thẻ / điện thoại + ảnh hiện tại) · luu (ghi đường dẫn ảnh BE vừa lưu)
    @iJson  NVARCHAR(MAX) = NULL,   -- {Token | ThietBi + Diem, HinhAnh}
    @iIP    VARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}');
    DECLARE @tok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), '')))), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER;
    IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
        SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
    IF @TheId IS NULL
    BEGIN
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
    END
    DECLARE @DiemTok VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
    IF @TheId IS NOT NULL AND LEN(@DiemTok) = 40 AND @DiemTok NOT LIKE '%[^0-9a-f]%'
        SELECT @DaQ = ISNULL((SELECT TOP 1 DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @DiemTok AND TrangThai = 1 AND Loai = 'DIEM'), @DaQ);
    IF @TheId IS NOT NULL AND @DaQ IS NULL AND @NsQ IS NOT NULL
        SELECT TOP 1 @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsQ ORDER BY Ngay DESC;
    IF @TheId IS NULL THROW 51651, N'Chưa xác định được người lao động (thẻ QR đã thu hồi hoặc điện thoại chưa kích hoạt).', 1;
    IF @NsQ IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsQ)
        THROW 51652, N'Đăng ký của bạn đang chờ tổ trưởng duyệt — duyệt xong mới gắn được ảnh đại diện.', 1;

    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @SoLan INT = (SELECT COUNT(*) FROM dbo.CL_DUAN_LAODONG_LS WHERE NhanSuId = @NsQ AND Loai = 'ANH' AND ThoiGian >= @HomNay);

    IF @iLenh = 'ai'
    BEGIN
        SELECT (SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.HinhAnh, 5 - @SoLan AS ConLan
                FROM dbo.THONGTINNHANSU t WHERE t.Id = @NsQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'luu'
    BEGIN
        DECLARE @Anh NVARCHAR(500) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.HinhAnh'), N'')));
        DECLARE @Tien NVARCHAR(100) = N'Files\HINHANH\' + LOWER(CAST(@NsQ AS VARCHAR(36))) + N'\tu_';
        IF LEFT(LOWER(@Anh), LEN(@Tien)) <> LOWER(@Tien) OR @Anh LIKE N'%..%' OR @Anh LIKE N'%/%' OR LEN(@Anh) > 200
            THROW 51653, N'Đường dẫn ảnh không hợp lệ.', 1;
        IF @SoLan >= 5 THROW 51654, N'Hôm nay bạn đã đổi ảnh 5 lần — vui lòng thử lại ngày mai.', 1;
        DECLARE @Cu NVARCHAR(500), @Ten NVARCHAR(200);
        SELECT @Cu = HinhAnh, @Ten = HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsQ;
        BEGIN TRAN;
            UPDATE dbo.THONGTINNHANSU SET HinhAnh = @Anh WHERE Id = @NsQ;
            INSERT dbo.CL_DUAN_LAODONG_LS (DuAnId, NhanSuId, Loai, NoiDung, Nguoi)   -- không rõ dự án: GUID rỗng (vẫn tính giới hạn / lịch sử)
            VALUES (ISNULL(@DaQ, '00000000-0000-0000-0000-000000000000'), @NsQ, 'ANH', LEFT(N'Tự đổi ảnh đại diện từ điện thoại' + ISNULL(N' (IP ' + LEFT(@iIP, 64) + N')', N'') + N'|cũ: ' + ISNULL(@Cu, N'(chưa có)'), 500), @Ten);
        COMMIT;
        SELECT (SELECT @Anh AS HinhAnh, 4 - @SoLan AS ConLan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    THROW 51659, N'Lệnh không hợp lệ.', 1;
END
GO

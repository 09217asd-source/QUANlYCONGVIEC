-- 16/12/2026 — «Đề nghị chi»: kế toán đánh dấu phiếu đã duyệt đủ là «Đã chi» (hoàn ứng: «Đã quyết toán»), bỏ đánh dấu khi nhầm (chủ dự án: «Thêm nút»).
-- Vì sao: quy tắc khoá phiếu 10/12 chặn mọi sửa đổi sau khi duyệt đủ nên không ai ghi được «Đã chi», người xin tạm ứng không thấy nút «Hoàn ứng».
-- Chỉ đổi TrangThaiChiId (TU, DN) / TrangThaiThuHoiId (TT); số tiền, nội dung, người duyệt vẫn khoá. Mỗi lần ghi một dòng lịch sử (ai, lúc nào, lý do).
-- Ai: tài khoản kế toán (TAIKHOAN.IsTaiKhoanKeToan — admin đặt ở Người dùng), ceo / admin. Người duyệt thay bước kế toán KHÔNG được.
-- Thứ tự chạy: tệp này → tc_denghichi_ds_16-12.sql (lệnh «ds» gọi fn_TC_LaNguoiChi) → tc_denghichi_quyen_16-12.sql.
-- Đã chạy: DEV 16/12/2026. PROD ✓ 16/12 13:47 (md5 khớp DEV).
-- Phục hồi: DROP PROCEDURE dbo.sp_TC_DanhDauChi; chạy lại ds bản cũ rồi DROP FUNCTION dbo.fn_TC_LaNguoiChi.
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_TC_LaNguoiChi (@u NVARCHAR(256))
RETURNS BIT
AS
BEGIN
    IF dbo.fn_HT_LaCeo(@u) = 1 RETURN 1;
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsTaiKhoanKeToan, 0) = 1) THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_TC_DanhDauChi
    @iUser VARCHAR(256),
    @iLoai CHAR(2),                 -- TU / TT / DN
    @iIds  NVARCHAR(MAX),           -- JSON ["guid", …]
    @iBo   BIT = 0,                 -- 1 = bỏ đánh dấu (nhầm) — bắt buộc lý do
    @iLyDo NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUser AND ISNULL(IsDeleted, 0) = 0);
    IF @toi IS NULL THROW 54140, N'Vui lòng đăng nhập.', 1;
    IF @iLoai NOT IN ('TU', 'TT', 'DN') THROW 54141, N'Loại phiếu không hợp lệ.', 1;
    SET @iLyDo = NULLIF(LTRIM(RTRIM(@iLyDo)), N'');
    IF @iBo = 1 AND @iLyDo IS NULL THROW 54142, N'Vui lòng nhập lý do bỏ đánh dấu.', 1;
    DECLARE @laChi BIT = dbo.fn_TC_LaNguoiChi(@iUser), @n INT, @loi NVARCHAR(500);

    SELECT DISTINCT Id = TRY_CAST(j.value AS UNIQUEIDENTIFIER) INTO #Id FROM OPENJSON(ISNULL(@iIds, N'[]')) j WHERE TRY_CAST(j.value AS UNIQUEIDENTIFIER) IS NOT NULL;
    SET @n = (SELECT COUNT(*) FROM #Id);
    IF @n = 0 THROW 54143, N'Chưa chọn phiếu nào.', 1;
    IF @n > 200 THROW 54144, N'Mỗi lần tối đa 200 phiếu.', 1;

    BEGIN TRAN;
    SELECT v.Id, v.NguoiLap, v.SoTien, v.IsDuyet, v.DaChi, LapId = a.Id
    INTO #P
    FROM #Id i JOIN dbo.vw_TC_PhieuDuyet v ON v.Loai = @iLoai AND v.Id = i.Id AND v.isDeleted = 0
    LEFT JOIN dbo.TAIKHOAN a ON a.UserName = v.NguoiLap AND ISNULL(a.IsDeleted, 0) = 0;

    -- một phiếu không hợp lệ thì cả lô dừng, không ghi dở
    IF (SELECT COUNT(DISTINCT Id) FROM #P) < @n SET @loi = N'Có phiếu không tìm thấy hoặc đã xoá. Tải lại danh sách rồi thử lại.';
    ELSE IF @laChi = 0 SET @loi = N'Chỉ kế toán hoặc CEO được đánh dấu đã chi.';
    ELSE IF EXISTS (SELECT 1 FROM #P WHERE IsDuyet = 0) SET @loi = N'Có phiếu chưa duyệt đủ các bước nên chưa đánh dấu được.';
    ELSE IF @iBo = 0 AND EXISTS (SELECT 1 FROM #P WHERE DaChi = 1) SET @loi = N'Có phiếu đã được đánh dấu trước đó. Tải lại danh sách rồi thử lại.';
    ELSE IF @iBo = 1 AND EXISTS (SELECT 1 FROM #P WHERE DaChi = 0) SET @loi = N'Có phiếu chưa đánh dấu đã chi. Tải lại danh sách rồi thử lại.';
    ELSE IF @iBo = 1 AND @iLoai = 'TU' AND EXISTS (SELECT 1 FROM #P p JOIN dbo.DM_QUANLYTHANHTOANTAMUNG h ON h.TamUngId = p.Id AND ISNULL(h.isDeleted, 0) = 0)
        SET @loi = N'Tạm ứng này đã có phiếu hoàn ứng nên không bỏ đánh dấu đã chi được.';
    IF @loi IS NOT NULL BEGIN ROLLBACK; THROW 54145, @loi, 1; END

    DECLARE @moi INT = CASE WHEN @iBo = 1 THEN 0 ELSE 1 END, @bg DATETIME = GETDATE(), @sua INT,
            @viec NVARCHAR(100) = CASE WHEN @iLoai = 'TT' THEN CASE WHEN @iBo = 1 THEN N'Bỏ đánh dấu đã quyết toán' ELSE N'Đã quyết toán' END
                                       ELSE CASE WHEN @iBo = 1 THEN N'Bỏ đánh dấu đã chi' ELSE N'Đã chi' END END;
    IF @iLoai = 'TU'
    BEGIN
        UPDATE t SET TrangThaiChiId = @moi, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYTAMUNG t JOIN #P p ON p.Id = t.Id WHERE t.IsDuyet = 1 AND ISNULL(t.TrangThaiChiId, 0) <> @moi; SET @sua = @@ROWCOUNT;
        INSERT dbo.DM_QUANLYTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyTamUngId, Action, NguoiThaoTacId, LyDoTraVe) SELECT NEWID(), @bg, p.LapId, p.Id, @viec, @toi, @iLyDo FROM #P p;
    END
    ELSE IF @iLoai = 'DN'
    BEGIN
        UPDATE t SET TrangThaiChiId = @moi, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYDENGHITHANHTOAN t JOIN #P p ON p.Id = t.Id WHERE t.IsDuyet = 1 AND ISNULL(t.TrangThaiChiId, 0) <> @moi; SET @sua = @@ROWCOUNT;
        INSERT dbo.DM_QUANLYDENGHITHANHTOAN_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyDeNghiThanhToanId, Action, NguoiThaoTacId, LyDoTraVe) SELECT NEWID(), @bg, p.LapId, p.Id, @viec, @toi, @iLyDo FROM #P p;
    END
    ELSE
    BEGIN
        UPDATE t SET TrangThaiThuHoiId = @moi, NguoiSua = @iUser, NgaySua = @bg FROM dbo.DM_QUANLYTHANHTOANTAMUNG t JOIN #P p ON p.Id = t.Id WHERE t.IsDuyet = 1 AND ISNULL(t.TrangThaiThuHoiId, 0) <> @moi; SET @sua = @@ROWCOUNT;
        INSERT dbo.DM_QUANLYTHANHTOANTAMUNG_LICHSU (Id, NgayTao, NguoiNhanId, QuanLyThanhToanTamUngId, Action, NguoiThaoTacId, LyDoTraVe) SELECT NEWID(), @bg, p.LapId, p.Id, @viec, @toi, @iLyDo FROM #P p;
    END
    IF @sua <> @n BEGIN ROLLBACK; THROW 54146, N'Phiếu vừa được người khác cập nhật. Tải lại danh sách rồi thử lại.', 1; END   -- hai người bấm cùng lúc
    COMMIT;

    -- báo người lập qua chuông (theo công tắc «Báo người lập» ở Cấu hình chung); lỗi báo tin không làm hỏng việc đánh dấu
    BEGIN TRY
        IF dbo.fn_TC_DuyetNhac_So('$.Bat', 1) = 1 AND dbo.fn_TC_DuyetNhac_So('$.BaoNguoiLap', 1) = 1
        BEGIN
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
            CREATE TABLE #Bo (SoChuong INT);
            INSERT #NhacGui
            SELECT p.LapId,
                   CONCAT(CASE @iLoai WHEN 'TU' THEN N'Tạm ứng' WHEN 'TT' THEN N'Hoàn ứng' ELSE N'Đề nghị thanh toán' END, N' ', FORMAT(ISNULL(p.SoTien, 0), N'#,0', 'vi-VN'), N' đ: ', LOWER(LEFT(@viec, 1)), SUBSTRING(@viec, 2, 100)),
                   CASE WHEN @iBo = 1 THEN CONCAT(N'Kế toán bỏ đánh dấu vì: ', @iLyDo)
                        WHEN @iLoai = 'TU' THEN N'Kế toán đã chi tiền. Chi xong việc thì bấm «Hoàn ứng» ở phiếu này để báo số thực chi.'
                        WHEN @iLoai = 'TT' THEN N'Kế toán đã quyết toán phiếu hoàn ứng của bạn.' ELSE N'Kế toán đã chi tiền cho đề nghị của bạn.' END,
                   CONCAT(N'/QuanLyTamUng/DeNghiChi?loai=', @iLoai, N'&phieu=', LOWER(CAST(p.Id AS VARCHAR(36)))), 'info',
                   CONCAT(N'TCD-CHI|', CAST(p.Id AS VARCHAR(36)), N'|', CONVERT(VARCHAR(19), @bg, 126))
            FROM #P p WHERE p.LapId IS NOT NULL AND p.LapId <> @toi;
            INSERT #Bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tcduyet', @iLoaiNhac = N'TAICHINH';
        END
    END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; END CATCH

    SELECT So = @n, Bo = @iBo;
END
GO

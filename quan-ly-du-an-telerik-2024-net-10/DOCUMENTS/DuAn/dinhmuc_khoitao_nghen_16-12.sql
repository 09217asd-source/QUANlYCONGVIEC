/* 16/12/2026 tối — SỬA LỖI nghẽn khi mở định mức hợp đồng (phát hiện khi thử PROD «Cập nhật dự án» vòng 1–2):
   - Nhiều người / nhiều tab mở định mức cùng lúc → deadlock (1205) bị ném thành lỗi 500 cho người dùng.
   - Kiểm «đã khởi tạo chưa» nằm ngoài giao dịch → hai lần mở cùng lúc một dự án có thể chép bộ chuẩn 2 lần.
   Sửa: mọi lần khởi tạo xếp hàng qua một khoá chung (sp_getapplock) + kiểm lại trong giao dịch; deadlock tự thử lại tối đa 3 lần, vẫn hỏng thì bỏ qua
   (lần mở sau khởi tạo tiếp — không báo lỗi). Kết quả khởi tạo không đổi.
   Chỉ tạo lại thủ tục dbo.sp_DUAN_DinhMuc_KhoiTao, không đụng dữ liệu. DEV và PROD trước khi sửa cùng md5 1ee39dca.
   Trạng thái chạy: DEV ✓ 16/12 tối (8 luồng cùng một dự án + 8 dự án khác cùng lúc, có / không giao dịch ngoài: 0 lỗi, mỗi dự án khởi tạo đúng 1 lần) · PROD ✓ 16/12 tối (chủ dự án «Chạy PROD»; md5 DEV = PROD AAC96141 — tính khi dòng này còn ghi «chờ», sửa chú thích không chạy lại).
   Phục hồi: dinhmuc_khoitao_nghen_16-12_phuchoi.sql (định nghĩa cũ). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DinhMuc_KhoiTao @DuAnId UNIQUEIDENTIFIER, @u NVARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @DuAnId IS NULL OR EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI WHERE DuAnId = @DuAnId) RETURN;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) RETURN;
    DECLARE @thue FLOAT = ISNULL((SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17), @lan UNIQUEIDENTIFIER = NEWID(),
            @lanThu INT = 0, @khoa NVARCHAR(255) = N'DINHMUC_KHOITAO', @kq INT, @ngoai INT = @@TRANCOUNT;
    -- @khoa: một khoá chung — khởi tạo hiếm và nhanh (~0,1 s), xếp hàng thì các dự án không còn nghẽn lẫn nhau
    WHILE @lanThu < 3
    BEGIN
        SET @lanThu += 1;
        BEGIN TRY
            IF @ngoai = 0 BEGIN TRAN; ELSE SAVE TRAN dm_khoitao;   -- gọi trong giao dịch có sẵn: chỉ lùi phần của mình
            EXEC @kq = sp_getapplock @Resource = @khoa, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
            IF @kq >= 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI WHERE DuAnId = @DuAnId)   -- giữ khoá rồi kiểm lại: bên kia có thể vừa tạo xong
            BEGIN
                INSERT dbo.DUAN_KHOAN_LOAI (Id, DuAnId, LoaiDuAnId, TenLoai, TyLe, ThuTu, NguoiSua)
                SELECT NEWID(), @DuAnId, l.Id, l.TenGoi, t.TyLe, ROW_NUMBER() OVER (ORDER BY CASE WHEN t.TyLe IS NULL THEN 1 ELSE 0 END, t.TyLe DESC, l.TenGoi), @u
                FROM dbo.DM_LOAIDUAN l LEFT JOIN dbo.DUAN_KHOAN_TYLE t ON t.LoaiDuAnId = l.Id
                WHERE ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1;
                INSERT dbo.DUAN_KHOAN_LOAI_CV (KhoanLoaiId, CongViecId, ThuTu)
                SELECT k.Id, m.CongViecId, m.ThuTu FROM dbo.DUAN_KHOAN_LOAI k JOIN dbo.DM_LOAIDUAN_CONGVIEC m ON m.LoaiDuAnId = k.LoaiDuAnId WHERE k.DuAnId = @DuAnId;
                IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN WHERE DuAnId = @DuAnId)
                    INSERT dbo.DUAN_KHOAN (DuAnId, TyLeDuPhongThue, NguoiSua) VALUES (@DuAnId, @thue, @u);
                ELSE UPDATE dbo.DUAN_KHOAN SET TyLeDuPhongThue = @thue WHERE DuAnId = @DuAnId AND TyLeDuPhongThue IS NULL;
                INSERT dbo.DUAN_KHOAN_LS (LanId, DuAnId, Khoa, Cu, Moi, LyDo, Nguoi)
                VALUES (@lan, @DuAnId, 'KHOITAO', NULL, N'Sao chép bộ định mức chuẩn', N'Tự động khi mở định mức hợp đồng lần đầu', @u);
            END
            IF @ngoai = 0 COMMIT;   -- (có giao dịch ngoài: để bên gọi chốt; khoá applock nhả theo giao dịch đó)
            RETURN;
        END TRY
        BEGIN CATCH
            DECLARE @so INT = ERROR_NUMBER();
            IF @ngoai = 0 BEGIN IF @@TRANCOUNT > 0 ROLLBACK; END
            ELSE IF XACT_STATE() = 1 ROLLBACK TRAN dm_khoitao;
            IF @so IN (2601, 2627) RETURN;                                    -- hai người mở cùng lúc: bên kia đã tạo
            IF @so = 1205 AND @ngoai = 0                                      -- nghẽn: chờ ngắn rồi thử lại; hết lượt thì bỏ qua, lần mở sau khởi tạo tiếp
            BEGIN
                IF @lanThu >= 3 RETURN;
                WAITFOR DELAY '00:00:00.200';
                CONTINUE;
            END;
            THROW;
        END CATCH
    END
END
GO

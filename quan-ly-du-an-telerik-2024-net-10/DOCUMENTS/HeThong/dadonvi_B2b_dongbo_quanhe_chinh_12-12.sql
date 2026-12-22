/* =====================================================================
   ĐA ĐƠN VỊ CÁCH B — B2b (12/12/2026): tự đồng bộ QUAN HỆ ĐƠN VỊ CHÍNH (HR_NHANSU_DONVI.IsChinh = 1) theo hồ sơ.
   Lỗi tìm thấy khi test lại PROD 12/12: B2 chỉ khởi tạo quan hệ chính một lần → hồ sơ tạo sau (3 hồ sơ NS04_ của thoinv 12/12 10:45)
   không có quan hệ chính; hồ sơ đổi đơn vị thì quan hệ chính không theo.
   THONGTINNHANSU là bảng EF ghi → KHÔNG đặt trigger (quy tắc: chỉ bật trigger sau khi BE có HasTrigger). Thay vào đó:
   - dbo.sp_HR_NhanSu_DonVi_DongBoChinh: theo hồ sơ (DonViId) — (a) quan hệ chính đang ở đơn vị khác hồ sơ → hạ thành quan hệ đã kết thúc
     (IsChinh = 0, DenNgay = hôm qua nếu chưa có); (b) đã có quan hệ phụ ở đơn vị hồ sơ → nâng thành chính (mở lại); (c) chưa có → thêm.
     Mọi thay đổi ghi HR_NHANSU_DONVI_LS (HanhDong DONGBO). Chạy theo phạm vi người gọi (RLS); NULL phiên (job / SSMS) = toàn bộ.
   - Gọi đầu sp_HR_NhanSu_DonVi, sp_HR_LUONG_TinhDonViPhu, sp_HR_NhanSu_DaDonVi_TongHop (bọc TRY: lỗi đồng bộ không làm hỏng thao tác chính).
   - Chạy một lần cuối script cho toàn bộ (sửa ngay 3 hồ sơ PROD).
   Không đổi lương / quyền. Idempotent.
   Chạy: DEV 12/12/2026 · PROD 12/12/2026 (chủ dự án «Sửa DEV rồi PROD»).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo._bk_B2b_DinhNghia_20261212') IS NULL
    SELECT OBJECT_NAME(object_id) AS Ten, definition AS DinhNghia, GETDATE() AS Ngay INTO dbo._bk_B2b_DinhNghia_20261212
    FROM sys.sql_modules WHERE object_id IN (OBJECT_ID('dbo.sp_HR_NhanSu_DonVi'), OBJECT_ID('dbo.sp_HR_LUONG_TinhDonViPhu'), OBJECT_ID('dbo.sp_HR_NhanSu_DaDonVi_TongHop'));
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_DonVi_DongBoChinh
    @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Hom date = CAST(GETDATE() AS date), @Ng nvarchar(100) = ISNULL(@Nguoi, N'he-thong:dongbo-B2b');
    DECLARE @Ls TABLE (QuanHeId uniqueidentifier, NhanSuId uniqueidentifier, DonViId uniqueidentifier, Truoc nvarchar(max), LyDo nvarchar(200));

    -- hồ sơ cần xử lý: còn hiệu lực, có đơn vị, quan hệ chính thiếu hoặc lệch đơn vị
    DECLARE @Ns TABLE (NhanSuId uniqueidentifier PRIMARY KEY, DonViId uniqueidentifier, Ma nvarchar(80), TuNgay date, Loai int, Pb uniqueidentifier, Cv uniqueidentifier);
    INSERT @Ns
    SELECT n.Id, n.DonViId, n.MaNhanSu, CAST(COALESCE(n.NgayVaoCty, n.NgayTao, GETDATE()) AS date), n.LoaiNhanVienId, n.PhongBanId, n.ChucVuId
    FROM dbo.THONGTINNHANSU n
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.DonViId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = n.DonViId)
      AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = n.Id AND q.DonViId = n.DonViId AND q.IsChinh = 1 AND q.IsDeleted = 0);
    IF NOT EXISTS (SELECT 1 FROM @Ns) RETURN;

    BEGIN TRAN;
        -- (a) quan hệ chính ở đơn vị khác hồ sơ → đã kết thúc (giữ lịch sử)
        UPDATE q SET IsChinh = 0, DenNgay = ISNULL(q.DenNgay, DATEADD(DAY, -1, @Hom)), NgaySua = GETDATE(), NguoiSua = @Ng
        OUTPUT inserted.Id, inserted.NhanSuId, inserted.DonViId,
               N'{"IsChinh":' + CAST(deleted.IsChinh AS nvarchar(1)) + N',"DenNgay":' + ISNULL(N'"' + CONVERT(nchar(10), deleted.DenNgay, 23) + N'"', N'null') + N'}',
               N'Hồ sơ đổi đơn vị — quan hệ chính cũ kết thúc' INTO @Ls
        FROM dbo.HR_NHANSU_DONVI q JOIN @Ns s ON s.NhanSuId = q.NhanSuId
        WHERE q.IsChinh = 1 AND q.IsDeleted = 0 AND q.DonViId <> s.DonViId;

        -- (b) đã có quan hệ (phụ) ở đơn vị hồ sơ → thành chính, mở lại
        UPDATE q SET IsChinh = 1, DenNgay = NULL, NgaySua = GETDATE(), NguoiSua = @Ng
        OUTPUT inserted.Id, inserted.NhanSuId, inserted.DonViId,
               N'{"IsChinh":' + CAST(deleted.IsChinh AS nvarchar(1)) + N',"DenNgay":' + ISNULL(N'"' + CONVERT(nchar(10), deleted.DenNgay, 23) + N'"', N'null') + N'}',
               N'Đơn vị hồ sơ — quan hệ thành chính' INTO @Ls
        FROM dbo.HR_NHANSU_DONVI q JOIN @Ns s ON s.NhanSuId = q.NhanSuId AND s.DonViId = q.DonViId
        WHERE q.IsChinh = 0 AND q.IsDeleted = 0;

        -- (c) chưa có → thêm quan hệ chính (như khởi tạo B2)
        INSERT dbo.HR_NHANSU_DONVI (NhanSuId, DonViId, SoQuanHe, IsChinh, TuNgay, LoaiNhanVienId, PhongBanId, ChucVuId, NguoiTao)
        OUTPUT inserted.Id, inserted.NhanSuId, inserted.DonViId, NULL, N'Hồ sơ mới — thêm quan hệ chính' INTO @Ls
        SELECT s.NhanSuId, s.DonViId, s.Ma, 1, s.TuNgay, s.Loai, s.Pb, s.Cv, @Ng
        FROM @Ns s
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = s.NhanSuId AND q.DonViId = s.DonViId AND q.IsDeleted = 0);

        INSERT dbo.HR_NHANSU_DONVI_LS (QuanHeId, NhanSuId, DonViId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT l.QuanHeId, l.NhanSuId, l.DonViId, 'DONGBO', l.Truoc,
               (SELECT x.* FROM dbo.HR_NHANSU_DONVI x WHERE x.Id = l.QuanHeId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), l.LyDo, @Ng
        FROM @Ls l;
    COMMIT;
END
GO
/* Gọi đồng bộ ở đầu 3 thủ tục đa đơn vị (bọc TRY, không làm hỏng thao tác chính) */
DECLARE @Goi nvarchar(400) = N'
    BEGIN TRY EXEC dbo.sp_HR_NhanSu_DonVi_DongBoChinh; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 AND XACT_STATE() = -1 ROLLBACK; END CATCH;   -- B2b';
DECLARE @t sysname, @d nvarchar(max), @i int, @j int;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT v FROM (VALUES ('sp_HR_NhanSu_DonVi'), ('sp_HR_LUONG_TinhDonViPhu'), ('sp_HR_NhanSu_DaDonVi_TongHop')) x(v);
OPEN c; FETCH NEXT FROM c INTO @t;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = OBJECT_DEFINITION(OBJECT_ID('dbo.' + @t));
    IF @d NOT LIKE '%sp_HR_NhanSu_DonVi_DongBoChinh%'
    BEGIN
        SET @i = PATINDEX('%SET NOCOUNT ON%', @d);
        IF @i = 0 THROW 52471, N'Không tìm thấy SET NOCOUNT ON để chèn đồng bộ.', 1;
        SET @j = CHARINDEX(';', @d, @i);                       -- hết câu SET NOCOUNT ON; (có thể kèm SET XACT_ABORT ON; cùng dòng)
        SET @j = CHARINDEX(CHAR(10), @d, @j);                  -- chèn sau hết dòng
        SET @d = STUFF(@d, @j + 1, 0, @Goi + CHAR(13) + CHAR(10));
        SET @i = PATINDEX('%CREATE%PROC%', @d);
        SET @d = STUFF(@d, @i, 6, 'ALTER');
        EXEC (@d);
    END
    FETCH NEXT FROM c INTO @t;
END
CLOSE c; DEALLOCATE c;
GO
/* Sửa ngay toàn bộ (không phiên = mọi hồ sơ) */
EXEC dbo.sp_HR_NhanSu_DonVi_DongBoChinh @Nguoi = N'he-thong:dongbo-B2b';
SELECT N'Hồ sơ còn thiếu / lệch quan hệ chính' AS Muc, COUNT(*) AS SoDong
FROM dbo.THONGTINNHANSU n
WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.DonViId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DONVI q WHERE q.NhanSuId = n.Id AND q.DonViId = n.DonViId AND q.IsChinh = 1 AND q.IsDeleted = 0);
GO
/* PHỤC HỒI: ALTER lại 3 thủ tục từ dbo._bk_B2b_DinhNghia_20261212; DROP PROCEDURE dbo.sp_HR_NhanSu_DonVi_DongBoChinh;
   dòng đã đồng bộ: HR_NHANSU_DONVI_LS HanhDong = 'DONGBO' (TruocJson = trạng thái cũ; dòng thêm mới TruocJson NULL → xoá mềm IsDeleted = 1). */

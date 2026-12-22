/* 02/12/2026 — Đính kèm tệp cho công việc NGAY TRÊN DANH SÁCH (Phân việc), cùng bảng DUAN_QUANLYCONGVIEC_TEPDINHKEM mà PopupDetail dùng.
   CHỈ người đang được chuyển xử lý (AssignTo) mới đính kèm; việc chưa hoàn thành.
   Gọi 2 lần từ BE (QcvViTriDuyetService.XlDinhKem):
     1) @iTep = NULL  → chỉ kiểm quyền (trước khi chuyển tệp từ thư mục tạm sang Files/QUANLYCONGVIEC/{Id}, như CommonFunc.UploadData)
     2) @iTep = JSON [{Id,TenFile,TenMoRong,DoLon,Url}] → ghi dòng tệp + lịch sử [DINHKEM]
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_DinhKem
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iTep nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @nth uniqueidentifier, @kt uniqueidentifier, @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50441, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50442, N'Chỉ người đang được chuyển xử lý (AssignTo) mới đính kèm tệp cho việc này.', 1;
    IF @tt = 6 THROW 50443, N'Công việc đã hoàn thành — không đính kèm thêm.', 1;
    IF @iTep IS NULL BEGIN SELECT CAST(1 AS bit) Ok, 0 SoTep; RETURN; END
    IF ISJSON(@iTep) <> 1 THROW 50444, N'Danh sách tệp không hợp lệ.', 1;
    DECLARE @t TABLE (Id uniqueidentifier, TenFile nvarchar(500), TenMoRong nvarchar(50), DoLon float, Url nvarchar(1000));
    INSERT @t SELECT Id, TenFile, TenMoRong, ISNULL(DoLon, 0), Url
    FROM OPENJSON(@iTep) WITH (Id uniqueidentifier '$.Id', TenFile nvarchar(500) '$.TenFile', TenMoRong nvarchar(50) '$.TenMoRong', DoLon float '$.DoLon', Url nvarchar(1000) '$.Url')
    WHERE Id IS NOT NULL AND NULLIF(Url, N'') IS NOT NULL
      AND Url LIKE N'Files/QUANLYCONGVIEC/' + CAST(@iCongViecId AS nvarchar(36)) + N'/%';   -- chỉ tệp nằm trong thư mục của chính việc này
    DECLARE @n int = (SELECT COUNT(*) FROM @t);
    IF @n = 0 BEGIN SELECT CAST(1 AS bit) Ok, 0 SoTep; RETURN; END
    BEGIN TRAN;
    INSERT dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM (Id, LienKetId, TenFile, TenMoRong, DoLon, Url)
    SELECT t.Id, @iCongViecId, ISNULL(t.TenFile, N''), ISNULL(t.TenMoRong, N''), t.DoLon, t.Url FROM @t t
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM x WHERE x.Id = t.Id);
    SET @n = @@ROWCOUNT;
    UPDATE dbo.DUAN_QUANLYCONGVIEC SET NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
    VALUES (NEWID(), @iCongViecId, @tt, @tt, @nth, @kt,
            CONCAT(N'[DINHKEM] Đính kèm ', @n, N' tệp (trên danh sách) bởi ', @iUserName, N': ', LEFT((SELECT STRING_AGG(TenFile + TenMoRong, N', ') FROM @t), 800)), @me, GETDATE());
    COMMIT;
    SELECT CAST(1 AS bit) Ok, @n SoTep;
END
GO

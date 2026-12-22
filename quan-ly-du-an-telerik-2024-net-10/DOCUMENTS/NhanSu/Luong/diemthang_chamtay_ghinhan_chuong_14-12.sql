/* =====================================================================================================================
   14/12/2026 — Chấm tay CỘNG điểm tháng → chuông «Ghi nhận – cộng điểm» (LoaiNhac GHINHAN) cho người được chấm
   (cấp 3 phản hồi KPI — chủ dự án chọn «Gửi chuông + toast vinh danh»; FE: wwwroot/js/sb-kpi-thuong.js, site.js thẻ .nh-ghinhan).
   Chỉ thêm khối gửi chuông cuối SP + giữ Id dòng chấm làm khoá; phần chấm điểm giữ nguyên bản DEV = PROD (md5 cũ 67D93AD3E2D93CDD45DADEAF3518DD24).
   Phục hồi: chạy lại định nghĩa cũ ở DOCUMENTS/NhanSu/Luong/_saoluu_sp_DIEMTHANG_ChamTay_truoc_ghinhan_14-12.sql
   Đã chạy: DEV 14/12/2026 · PROD 14/12/2026 (chủ dự án «Chạy PROD»; md5 DEV = PROD 080431E316D6C8505CC079C1D07EC159)
   ===================================================================================================================== */
/* ---------- 7. Chấm tay (quản lý trực tiếp/gián tiếp hoặc người xem tất cả); điểm quy theo thang điểm hiệu lực của tháng ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_ChamTay
    @iUserNameId uniqueidentifier, @iXemTatCa bit, @iTaiKhoanId uniqueidentifier, @iNam int, @iThang int,
    @iLoai varchar(10), @iTieuChi varchar(30), @iSoLan int = 1, @iBac tinyint = NULL, @iCongViecId uniqueidentifier = NULL, @iGhiChu nvarchar(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    IF @u IS NULL THROW 52011, N'Không xác định người chấm.', 1;
    IF @iTaiKhoanId = @iUserNameId AND @iXemTatCa = 0 THROW 52012, N'Không tự chấm điểm cho mình.', 1;
    IF @iXemTatCa = 0 AND dbo.fn_DG_LaQuanLyCua(@iUserNameId, @iTaiKhoanId) = 0 THROW 52013, N'Chỉ quản lý của nhân viên này mới được chấm.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang AND TrangThai = 1) THROW 52014, N'Tháng này đã chốt điểm.', 1;
    IF @iSoLan IS NULL OR @iSoLan < 1 OR @iSoLan > 100 SET @iSoLan = 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(DATEFROMPARTS(@iNam, @iThang, 1))));
    IF @js IS NULL THROW 52015, N'Chưa có thang điểm hiệu lực.', 1;
    DECLARE @diem decimal(9,2) = NULL, @ten nvarchar(300);
    IF @iLoai IN ('CONG','TRU','MIEN')
        SELECT @diem = TRY_CAST(JSON_VALUE(value,'$.diem') AS decimal(9,2)) * @iSoLan, @ten = JSON_VALUE(value,'$.ten')
        FROM OPENJSON(@js, CASE WHEN @iLoai = 'CONG' THEN '$.cong' ELSE '$.tru' END) WHERE JSON_VALUE(value,'$.ma') = @iTieuChi;
    ELSE IF @iLoai = 'PL'
    BEGIN
        -- bậc → số lần cộng/trừ theo "bacSoLan" (mặc định Bậc I 90–100%: +1 lần · II, III: 0 · IV: −1 lần · V 10–20%: −2 lần); hoặc nhập thẳng số lần (+/−) qua @iSoLan với @iBac NULL
        DECLARE @c decimal(9,2), @t decimal(9,2), @k int;
        SELECT @c = TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)), @t = TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)), @ten = JSON_VALUE(value,'$.ten')
        FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = @iTieuChi;
        SET @k = CASE WHEN @iBac IS NULL THEN @iSoLan ELSE TRY_CAST(JSON_VALUE(@js, CONCAT('$.bacSoLan."', @iBac, '"')) AS int) END;
        SET @diem = CASE WHEN @k > 0 THEN @c * @k WHEN @k < 0 THEN @t * @k ELSE 0 END;
    END
    ELSE IF @iLoai = 'LIET' SELECT @diem = 0, @ten = N'Điểm liệt';
    IF @diem IS NULL OR @ten IS NULL THROW 52016, N'Tiêu chí không có trong thang điểm.', 1;
    DECLARE @idCt uniqueidentifier = NEWID();   -- 14/12/2026: giữ Id để làm khoá chống trùng thông báo ghi nhận
    INSERT INTO dbo.HR_DIEMTHANG_CHAMTAY (Id, TaiKhoanId, Nam, Thang, Loai, TieuChi, SoLan, Bac, Diem, CongViecId, GhiChu, NguoiCham)
    VALUES (@idCt, @iTaiKhoanId, @iNam, @iThang, @iLoai, @iTieuChi, @iSoLan, @iBac, CASE WHEN @iLoai = 'TRU' THEN -ABS(@diem) ELSE @diem END, @iCongViecId, @iGhiChu, @u);
    EXEC dbo.sp_DIEMTHANG_Tinh @iNam, @iThang, @iTaiKhoanId, 1;
    /* 14/12/2026 — Cấp 3 «ghi nhận / thưởng nóng»: chấm CỘNG điểm (tiêu chí cộng / phụ lục số lần dương) → chuông riêng cho người được chấm
       (DUAN_THONGBAO_NHACVIEC loại GHINHAN, người gửi = người chấm, một lần, mở điểm của tôi). Lỗi gửi chuông không chặn việc chấm. */
    DECLARE @loiGn int = 0;
    IF @iLoai IN ('CONG','PL') AND @diem > 0
    BEGIN
    BEGIN TRY
        DECLARE @dThang decimal(9,2) = (SELECT Diem FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @iTaiKhoanId AND Nam = @iNam AND Thang = @iThang);
        DECLARE @ndGn nvarchar(3000) = CONCAT(N'Tháng ', @iThang, N'/', @iNam, N' · tiêu chí «', @ten, N'»', CASE WHEN @iSoLan > 1 AND @iLoai = 'CONG' THEN CONCAT(N' × ', @iSoLan) ELSE N'' END,
                                             CASE WHEN NULLIF(LTRIM(@iGhiChu), N'') IS NOT NULL THEN CONCAT(N' — ', LEFT(@iGhiChu, 1000)) ELSE N'' END,
                                             CASE WHEN @dThang IS NOT NULL THEN CONCAT(N'. Điểm tháng hiện tại: ', FORMAT(@dThang, '0.##')) ELSE N'' END, N'.');
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', @iTaiKhoanId, N'GHINHAN',
               LEFT(CONCAT(N'Bạn được ghi nhận +', FORMAT(@diem, '0.##'), N' điểm: ', @ten), 500),
               (SELECT Nd = @ndGn, Kieu = 'MOTLAN', Khoa = CONCAT('ghinhan:', CAST(@idCt AS varchar(36))), Gui = CONVERT(varchar(19), GETDATE(), 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               N'/?tab=diem', N'info', 0, 0, GETDATE(), @u, GETDATE()
        FROM dbo.TAIKHOAN a WHERE a.Id = @iTaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    END TRY
    BEGIN CATCH
        SET @loiGn = ERROR_NUMBER();
    END CATCH
    END
END

GO

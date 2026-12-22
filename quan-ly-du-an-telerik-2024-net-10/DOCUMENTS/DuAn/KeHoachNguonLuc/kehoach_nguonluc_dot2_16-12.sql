/* 16/12/2026 — Màn «Kế hoạch thực hiện dự án» — Đợt 2: trình duyệt / phê duyệt / yêu cầu điều chỉnh, nối Nhân sự + Tài sản, nhu cầu thiết bị sang Quản lý tài sản.
   Chạy SAU kehoach_nguonluc_dot1_16-12.sql. Chỉ thêm 3 thủ tục mới, không sửa đối tượng cũ.
   DUYỆT mới ghi vào kế hoạch chi phí đang dùng (DUAN_KEHOACH_CHIPHI + _CHITIET + _CONGVIEC): bản đang dùng được chép vào lịch sử trước; Id dòng giữ nguyên nên khoản chi thực tế vẫn nối đúng.
   Idempotent. Phục hồi: kehoach_nguonluc_dot2_phuchoi_16-12.sql. Trạng thái: DEV ✓ 16/12 · PROD CHƯA chạy. */
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
/* TRINH (quyền Sửa) · DUYET | TRALAI (quyền Duyệt, BE kiểm CoQuyenDuyetKeHoach). @iDanhSach = {RowVer, LyDo}. Trả dữ liệu màn như lệnh DOC. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHNL_Duyet
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iChiDuAnDuocPhanCong BIT = 0, @iXemHD BIT = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(ISNULL(@iLenh, '')), @u NVARCHAR(256) = LEFT(ISNULL(NULLIF(@iNguoi, N''), N'system'), 256), @luc DATETIME = GETDATE(),
            @lyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.LyDo'))), N'');
    IF @lenh NOT IN ('TRINH', 'DUYET', 'TRALAI') THROW 52101, N'Lệnh không hợp lệ.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 52100, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    IF @lenh = 'TRALAI' AND @lyDo IS NULL THROW 52130, N'Nhập nội dung cần điều chỉnh.', 1;

    DECLARE @khoa NVARCHAR(100) = N'KHNL_' + CAST(@iDuAnId AS NVARCHAR(36)), @kq INT, @ban UNIQUEIDENTIFIER, @tt TINYINT, @rv VARBINARY(8), @pb INT, @banNgay DATETIME, @trinh NVARCHAR(256), @tong DECIMAL(18,2), @soDong INT, @loi NVARCHAR(500);
    BEGIN TRAN;
    EXEC @kq = sp_getapplock @Resource = @khoa, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
    IF @kq < 0 THROW 52102, N'Kế hoạch đang được người khác lưu, thử lại sau ít giây.', 1;
    SELECT TOP 1 @ban = Id, @tt = TrangThai, @rv = RowVer, @pb = PhienBan, @banNgay = NgayTao, @trinh = NguoiTrinh FROM dbo.DUAN_KHNL_BAN WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY PhienBan DESC;
    IF @ban IS NULL THROW 52131, N'Chưa có bản kế hoạch nào được lưu.', 1;
    IF ISNULL(TRY_CONVERT(VARBINARY(8), JSON_VALUE(@iDanhSach, '$.RowVer'), 1), 0x) <> @rv THROW 52104, N'Kế hoạch vừa được người khác thay đổi. Tải lại để xem bản mới trước khi tiếp tục.', 1;
    IF @lenh = 'TRINH' AND @tt NOT IN (0, 2, 4) THROW 52132, N'Bản này đã trình hoặc đã duyệt.', 1;
    IF @lenh <> 'TRINH' AND @tt <> 1 THROW 52133, N'Bản này không ở trạng thái chờ duyệt.', 1;
    SELECT @tong = ISNULL(SUM(ThanhTien), 0), @soDong = COUNT(*) FROM dbo.DUAN_KHNL_DONG WHERE BanId = @ban;

    DECLARE @khId UNIQUEIDENTIFIER, @khTT INT, @khPB INT, @pt FLOAT, @thuong FLOAT;
    SELECT TOP 1 @khId = Id, @khTT = TrangThai, @khPB = PhienBan, @pt = PhanTramThuong, @thuong = ChiPhiThuong FROM dbo.DUAN_KEHOACH_CHIPHI WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0 ORDER BY PhienBan DESC, NgaySua DESC;

    IF @lenh IN ('TRINH', 'DUYET')
    BEGIN
        IF @tong <= 0 THROW 52134, N'Kế hoạch chưa có chi phí nào để duyệt.', 1;
        -- dòng đã có khoản chi thực tế mà bị bỏ khỏi bản mới: khoản chi sẽ mất kế hoạch đối chiếu
        SELECT TOP 1 @loi = N'Dòng «' + LEFT(c.NoiDungChi, 80) + N'» đã có khoản chi thực tế nên không bỏ được. Sửa khối lượng hoặc đơn giá thay vì xóa.'
        FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = @khId AND ISNULL(c.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG d WHERE d.BanId = @ban AND d.DongId = c.Id)
          AND c.NgayTao <= @banNgay AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = c.Id AND ISNULL(k.ThanhTienThucTe, 0) <> 0);
        IF @loi IS NOT NULL THROW 52135, @loi, 1;
        SELECT TOP 1 @loi = N'Kế hoạch đang dùng vừa có thêm dòng «' + LEFT(c.NoiDungChi, 80) + N'» có số tiền mà bản này chưa có. Bỏ bản này và lập lại từ kế hoạch mới nhất.'
        FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = @khId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao > @banNgay AND ISNULL(c.ThanhTien, 0) <> 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG d WHERE d.BanId = @ban AND d.DongId = c.Id);
        IF @loi IS NOT NULL THROW 52136, @loi, 1;
    END

    IF @lenh = 'TRINH'
    BEGIN
        UPDATE dbo.DUAN_KHNL_BAN SET TrangThai = 1, NguoiTrinh = @u, NgayTrinh = @luc, NguoiDuyet = NULL, NgayDuyet = NULL WHERE Id = @ban;
        SET @trinh = @u;
    END
    IF @lenh = 'TRALAI' UPDATE dbo.DUAN_KHNL_BAN SET TrangThai = 2, LyDo = @lyDo WHERE Id = @ban;
    IF @lenh = 'DUYET'
    BEGIN
        DECLARE @ls UNIQUEIDENTIFIER = NEWID(), @v VARCHAR(256) = LEFT(@u, 256), @pbMoi INT, @donVi UNIQUEIDENTIFIER, @lan UNIQUEIDENTIFIER = NEWID();
        IF @khId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @khId AND ISNULL(IsDeleted, 0) = 0)
        BEGIN   -- chụp bản đang dùng vào lịch sử, cùng cách KeHoachChiPhiService.DeNghiDieuChinh
            INSERT dbo.DUAN_KEHOACH_CHIPHI_LICHSU (Id, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, NguoiDuyet, NgayDuyet, LyDoDieuChinh, PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            SELECT @ls, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, NguoiDuyet, NgayDuyet, N'Duyệt bản kế hoạch thực hiện dự án mới', PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, 0 FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @khId;
            INSERT dbo.DUAN_KEHOACH_CHIPHI_CHITIET (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi, DonViThoiGian)
            SELECT NEWID(), @ls, NhomViecId, NoiDungChi, CachTinhId, SoNhanSu, KhoiLuong, DonGia, ThanhTien, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, 1, 0, DVT, SoLuong, ThoiGian, IsDauRa, HeSoQuyDoi, DonViThoiGian
            FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @khId AND ISNULL(IsDeleted, 0) = 0;
            INSERT dbo.DUAN_KEHOACH_TIENDO (Id, KeHoachId, STT, NoiDungCongViec, DVT, SoLuong, TocDo, SoTram, SoNgay, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            SELECT NEWID(), @ls, STT, NoiDungCongViec, DVT, SoLuong, TocDo, SoTram, SoNgay, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, 1, 0 FROM dbo.DUAN_KEHOACH_TIENDO WHERE KeHoachId = @khId AND ISNULL(IsDeleted, 0) = 0;
        END
        -- thưởng dự án để dòng riêng: có tỷ lệ thì theo tỷ lệ trên chi phí triển khai (như màn cũ), không thì giữ số đang có
        SET @thuong = CASE WHEN ISNULL(@pt, 0) > 0 THEN ROUND(@tong * @pt / 100.0, 2) ELSE ISNULL(@thuong, 0) END;
        SET @pbMoi = CASE WHEN @khId IS NULL THEN @pb WHEN @khTT = 2 AND @khPB + 1 > @pb THEN @khPB + 1 WHEN @khPB > @pb THEN @khPB ELSE @pb END;
        SELECT @donVi = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId;
        IF @khId IS NULL
        BEGIN
            SET @khId = NEWID();
            INSERT dbo.DUAN_KEHOACH_CHIPHI (Id, DuAnId, NgayKeHoach, TongChiPhiKeHoach, SoNhomViec, TrangThai, PhienBan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted, DonViId)
            VALUES (@khId, @iDuAnId, @luc, 0, 0, 0, @pbMoi, @luc, @v, @luc, @v, 1, 0, @donVi);
        END
        -- nhóm việc của màn cũ cho dòng mới (bắt buộc có): theo tab, thiếu tên thì lấy nhóm đang dùng nhiều nhất
        DECLARE @nhom TABLE (Tab TINYINT PRIMARY KEY, Id UNIQUEIDENTIFIER);
        INSERT @nhom SELECT t.Tab, COALESCE((SELECT TOP 1 g.Id FROM dbo.DM_CONGVIECTRONGGIAIDOAN g WHERE ISNULL(g.IsDeleted, 0) = 0 AND g.TenGoi LIKE t.Ten ORDER BY g.TenGoi),
                                       (SELECT TOP 1 c.NhomViecId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = @khId GROUP BY c.NhomViecId ORDER BY COUNT(*) DESC),
                                       (SELECT TOP 1 g.Id FROM dbo.DM_CONGVIECTRONGGIAIDOAN g WHERE ISNULL(g.IsDeleted, 0) = 0 ORDER BY g.TenGoi))
        FROM (VALUES (1, N'Nhân sự%thi công%'), (2, N'Chi phí thuê, mua%'), (3, N'Chi phí khác')) t (Tab, Ten);

        UPDATE c SET IsDeleted = 1, NgayXoa = @luc, NguoiXoa = @v
        FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.KeHoachId = @khId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao <= @banNgay AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG d WHERE d.BanId = @ban AND d.DongId = c.Id);
        UPDATE c SET NoiDungChi = d.NoiDung, DVT = d.DVT, SoLuong = d.KhoiLuong, ThoiGian = d.ThoiGian, DonViThoiGian = d.DonViTG, DonGia = d.DonGia, ThanhTien = d.ThanhTien,
               -- nhãn [..] do phân hệ khác đặt trong ghi chú phải còn
               GhiChu = CASE WHEN c.GhiChu LIKE N'%![KH%]%' ESCAPE N'!' AND ISNULL(d.GhiChu, N'') NOT LIKE N'%![KH%]%' ESCAPE N'!' THEN LEFT(c.GhiChu + ISNULL(N' ' + d.GhiChu, N''), 2000) ELSE d.GhiChu END,
               IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL, NgaySua = @luc, NguoiSua = @v
        FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN dbo.DUAN_KHNL_DONG d ON d.DongId = c.Id AND d.BanId = @ban WHERE c.KeHoachId = @khId;
        INSERT dbo.DUAN_KEHOACH_CHIPHI_CHITIET (Id, KeHoachId, NhomViecId, NoiDungChi, CachTinhId, DVT, SoLuong, ThoiGian, DonViThoiGian, DonGia, ThanhTien, GhiChu, IsDauRa, HeSoQuyDoi, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        SELECT d.DongId, @khId, n.Id, d.NoiDung, 0, d.DVT, d.KhoiLuong, d.ThoiGian, d.DonViTG, d.DonGia, d.ThanhTien, d.GhiChu, 0, 1, @luc, @v, @luc, @v, 1, 0
        FROM dbo.DUAN_KHNL_DONG d JOIN @nhom n ON n.Tab = d.Tab WHERE d.BanId = @ban AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.Id = d.DongId);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_KHNL_DONG d WHERE d.BanId = @ban AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.Id = d.DongId AND c.KeHoachId = @khId AND c.IsDeleted = 0))
            THROW 52137, N'Có dòng thuộc kế hoạch khác của dự án. Bỏ bản này và lập lại từ kế hoạch mới nhất.', 1;
        -- dòng kế hoạch ↔ công việc danh mục chung (chấm công sản lượng đối chiếu theo đây)
        INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (Id, LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua, NgaySua)
        SELECT NEWID(), @lan, d.DongId, @khId, l.CongViecId, d.CongViecId, l.HeSo, CASE WHEN d.CongViecId IS NOT NULL THEN ISNULL(l.HeSo, 1) END, @v, @luc
        FROM dbo.DUAN_KHNL_DONG d LEFT JOIN dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = d.DongId WHERE d.BanId = @ban AND ISNULL(l.CongViecId, 0x) <> ISNULL(d.CongViecId, 0x);
        DELETE l FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l JOIN dbo.DUAN_KHNL_DONG d ON d.DongId = l.DongKeHoachId AND d.BanId = @ban WHERE d.CongViecId IS NULL;
        UPDATE l SET CongViecId = d.CongViecId, NguoiSua = @v, NgaySua = @luc FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l JOIN dbo.DUAN_KHNL_DONG d ON d.DongId = l.DongKeHoachId AND d.BanId = @ban WHERE l.CongViecId <> d.CongViecId;
        INSERT dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua, NgaySua)
        SELECT d.DongId, @khId, d.CongViecId, 1, @v, @luc FROM dbo.DUAN_KHNL_DONG d WHERE d.BanId = @ban AND d.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_CONGVIEC l WHERE l.DongKeHoachId = d.DongId);

        UPDATE dbo.DUAN_KEHOACH_CHIPHI SET TrangThai = 2, PhienBan = @pbMoi, ChiPhiTrienKhai = @tong, ChiPhiThuong = @thuong, TongChiPhiKeHoach = @tong + @thuong, NguoiDuyet = @v, NgayDuyet = @luc, LyDoKhongDuyet = NULL, NgaySua = @luc, NguoiSua = @v,
               SoNhomViec = (SELECT COUNT(DISTINCT NhomViecId) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @khId AND ISNULL(IsDeleted, 0) = 0) WHERE Id = @khId;
        -- tổng ở kế hoạch tài chính phải đúng bằng bản vừa duyệt
        IF (SELECT CAST(ISNULL(SUM(ThanhTien), 0) AS DECIMAL(18,2)) FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET WHERE KeHoachId = @khId AND ISNULL(IsDeleted, 0) = 0) <> @tong THROW 52138, N'Tổng chi phí chuyển sang kế hoạch tài chính không khớp, chưa duyệt. Thử lại hoặc báo quản trị.', 1;
        UPDATE dbo.DUAN_KHNL_BAN SET TrangThai = 3, PhienBan = @pbMoi, KeHoachId = @khId, NguonNgaySua = (SELECT NgaySua FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @khId), NguoiDuyet = @u, NgayDuyet = @luc, LyDo = NULL WHERE Id = @ban;
    END
    INSERT dbo.DUAN_KHNL_LS (DuAnId, BanId, HanhDong, SoDong, TongCu, TongMoi, Nguoi, TruocKhi) VALUES (@iDuAnId, @ban, @lenh, @soDong, NULL, @tong, @u, CASE WHEN @lyDo IS NOT NULL THEN (SELECT @lyDo LyDo FOR JSON PATH) END);
    COMMIT;

    BEGIN TRY   -- chuông: trình → người có quyền duyệt; kết quả → người trình + chủ trì. Lỗi chuông không làm hỏng việc duyệt
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
        DECLARE @ma NVARCHAR(300) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId); DECLARE @bo TABLE (n INT);
        INSERT #NhacGui
        SELECT n.UserId, CASE @lenh WHEN 'TRINH' THEN N'Chờ duyệt kế hoạch thực hiện dự án ' WHEN 'DUYET' THEN N'Đã duyệt kế hoạch thực hiện dự án ' ELSE N'Cần điều chỉnh kế hoạch thực hiện dự án ' END + ISNULL(@ma, N''),
               CASE WHEN @lenh = 'TRALAI' THEN @lyDo ELSE N'Bản ' + CAST(@pb AS NVARCHAR(10)) + N', tổng dự toán ' + FORMAT(@tong, 'N0', 'vi-VN') + N' đ. Người thực hiện: ' + @u END,
               N'/KeHoachChiPhi/ThucHien?duAnId=' + CAST(@iDuAnId AS NVARCHAR(36)), CASE @lenh WHEN 'DUYET' THEN 'info' ELSE 'warn' END, N'KHNL|' + CAST(@ban AS NVARCHAR(36)) + N'|' + @lenh + N'|' + CONVERT(NVARCHAR(19), @luc, 120)
        FROM (SELECT UserId FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@iDuAnId) WHERE @lenh = 'TRINH'
              UNION SELECT Id FROM dbo.TAIKHOAN WHERE @lenh <> 'TRINH' AND UserName = @trinh UNION SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE @lenh <> 'TRINH' AND Id = @iDuAnId) n
        WHERE n.UserId IS NOT NULL AND n.UserId <> ISNULL(@iTaiKhoanId, 0x);
        INSERT @bo EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khnl', @iLoaiNhac = N'NHAC';
    END TRY BEGIN CATCH IF XACT_STATE() <> 0 ROLLBACK; END CATCH
    EXEC dbo.sp_DUAN_KeHoachNguonLuc @iLenh = 'DOC', @iDuAnId = @iDuAnId, @iNguoi = @iNguoi, @iTaiKhoanId = @iTaiKhoanId, @iChiDuAnDuocPhanCong = @iChiDuAnDuocPhanCong, @iXemHD = @iXemHD;
END
GO
/* Nguồn lực công ty để chọn khi lập kế hoạch: TAISAN · NHANSU. @iDanhSach = {TuNgay, DenNgay}. Chỉ đọc. Không trả nguyên giá tài sản, không trả lương từng người. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHNL_Nguon
    @iLenh VARCHAR(20), @iDuAnId UNIQUEIDENTIFIER, @iDanhSach NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(256) = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iChiDuAnDuocPhanCong BIT = 0, @iXemHD BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @iDuAnId AND ISNULL(da.IsDeleted, 0) = 0
           AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
                OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId)))
        THROW 52100, N'Không tìm thấy dự án hoặc bạn không được phân công dự án này.', 1;
    DECLARE @tu DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@iDanhSach, '$.TuNgay'), 23), CAST(GETDATE() AS DATE)), @den DATE = TRY_CONVERT(DATE, JSON_VALUE(@iDanhSach, '$.DenNgay'), 23), @nay DATE = CAST(GETDATE() AS DATE);
    IF @den IS NULL OR @den < @tu SET @den = DATEADD(MONTH, 3, @tu);

    -- bản kế hoạch mới nhất của các dự án KHÁC (đã duyệt hoặc đang chờ duyệt) trùng thời gian
    SELECT d.DongId, d.Tab, d.NhanSuId, d.TaiSanDs, da.MaDuAn INTO #khac
    FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY DuAnId ORDER BY PhienBan DESC) r FROM dbo.DUAN_KHNL_BAN WHERE IsDeleted = 0 AND DuAnId <> @iDuAnId AND TrangThai IN (1, 3)) b
    JOIN dbo.DUAN_KHNL_DONG d ON d.BanId = b.Id AND (d.NhanSuId IS NOT NULL OR d.TaiSanDs IS NOT NULL) JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = b.DuAnId
    WHERE b.r = 1 AND ISNULL(COALESCE(d.TuNgay, b.TuNgay), @tu) <= @den AND ISNULL(COALESCE(d.DenNgay, b.DenNgay), @den) >= @tu;

    IF UPPER(@iLenh) = 'TAISAN'
    BEGIN
        SELECT ISNULL((SELECT s.Id, s.MaTaiSan Ma, s.TenTaiSan Ten, ISNULL(cl.TenGoi, l.TenGoi) Loai, pb.TenGoi Phong, CASE WHEN ISNULL(s.SoLuong, 0) < 1 THEN 1 ELSE s.SoLuong END SoLuong,
                CASE WHEN s.TrangThaiLC = 'DANGCHUYEN' THEN N'Đang luân chuyển' WHEN da.Id IS NOT NULL THEN N'Dự án ' + da.MaDuAn WHEN s.TrangThaiLC = 'TRONGKHO' THEN N'Trong kho' ELSE N'Tại công ty' END ViTri,
                CASE WHEN s.TrangThaiLC = 'THANHLY' THEN N'Đã thanh lý' WHEN s.TrangThaiLC = 'BAOTRI' THEN N'Đang bảo trì, sửa chữa' ELSE ISNULL(tt.TenGoi, N'Chưa rõ') END TinhTrang,
                CAST(CASE WHEN s.TrangThaiId = 1 AND ISNULL(s.TrangThaiLC, '') NOT IN ('THANHLY', 'BAOTRI') THEN 0 ELSE 1 END AS BIT) Hong,
                -- ở dự án khác mà ngày thu hồi dự kiến chưa có hoặc rơi vào / sau kỳ kế hoạch
                CASE WHEN da.Id IS NOT NULL AND da.Id <> @iDuAnId AND (s.NgayThuHoiDuKien IS NULL OR s.NgayThuHoiDuKien >= @tu) THEN da.MaDuAn END DuAnKhac, CONVERT(VARCHAR(10), s.NgayThuHoiDuKien, 23) NgayThuHoi,
                (SELECT STRING_AGG(x.MaDuAn, N', ') FROM (SELECT DISTINCT k.MaDuAn FROM #khac k WHERE k.TaiSanDs LIKE '%' + CAST(s.Id AS VARCHAR(36)) + '%') x) KeHoachKhac,
                -- khấu hao một tháng = nguyên giá × tỷ lệ năm ÷ 12; hết thời gian khấu hao thì 0; thiếu số liệu thì để trống
                CASE WHEN s.NguyenGia > 0 AND s.TyLeKhauHao > 0 THEN CASE WHEN DATEADD(DAY, 36500.0 / s.TyLeKhauHao, COALESCE(s.NgaySuDung, s.NgayMua)) < @tu THEN 0 ELSE ROUND(s.NguyenGia * s.TyLeKhauHao / 1200.0 / CASE WHEN ISNULL(s.SoLuong, 0) < 1 THEN 1 ELSE s.SoLuong END, 0) END END KhauHaoThang
            FROM dbo.THONGTINTAISAN s LEFT JOIN dbo.DM_LOAITAISAN l ON l.Id = s.LoaiTaiSanId LEFT JOIN dbo.DM_CHUNGLOAITAISAN cl ON cl.Id = s.ChungLoaiTaiSanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = s.PhongBanQuanLyId
            LEFT JOIN dbo.SYS_TRANGTHAITAISAN tt ON tt.Id = s.TrangThaiId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = s.DuAnHienTaiId AND ISNULL(da.IsDeleted, 0) = 0
            WHERE ISNULL(s.IsDeleted, 0) = 0 ORDER BY ISNULL(cl.TenGoi, l.TenGoi), s.TenTaiSan, s.MaTaiSan FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]') AS Json;
        RETURN;
    END
    IF UPPER(@iLenh) = 'NHANSU'
    BEGIN
        SELECT n.Id, n.MaNhanSu, n.HoTen, n.ChucVuId, n.LoaiNhanVienId INTO #ns FROM dbo.THONGTINNHANSU n CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(n.Id, CASE WHEN @tu > @nay THEN @nay ELSE @tu END, @den) k WHERE ISNULL(n.IsDeleted, 0) = 0 AND k.CoLam = 1;
        SELECT DISTINCT q.NhanSuId, q.Ma INTO #ban FROM (
            SELECT x.NhanSuId, da.MaDuAn Ma FROM dbo.HR_NHANSU_DUAN x JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId AND ISNULL(da.IsDeleted, 0) = 0
            WHERE x.IsDeleted = 0 AND x.DuAnId <> @iDuAnId AND ISNULL(x.TuNgay, @tu) <= @den AND ISNULL(x.DenNgay, @den) >= @tu AND (x.DenNgay IS NOT NULL OR ISNULL(da.ThoiGianKetThuc, @den) >= @tu)
            UNION ALL SELECT NhanSuId, MaDuAn FROM #khac WHERE NhanSuId IS NOT NULL) q;
        SELECT cv.Id, cv.TenChucVu Ten, CAST(cb.DonGia AS DECIMAL(18,0)) DonGiaGio, cb.Ten CapBac INTO #cv FROM dbo.DM_CHUCVU cv LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = cv.Id LEFT JOIN dbo.fn_DUAN_DonGiaCapBac() cb ON cb.CapBacId = m.CapBacId WHERE ISNULL(cv.IsDeleted, 0) = 0;
        SELECT (SELECT JSON_QUERY(ISNULL((SELECT * FROM #cv ORDER BY Ten FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) ViTri,
            JSON_QUERY(ISNULL((SELECT n.Id, n.MaNhanSu Ma, n.HoTen Ten, dbo.fn_HR_NhomNS_HoSo(n.LoaiNhanVienId, n.ChucVuId) NhomNS, n.ChucVuId, cv.TenChucVu ViTri,
                    (SELECT COUNT(*) FROM #ban b WHERE b.NhanSuId = n.Id) SoDuAnKhac, (SELECT STRING_AGG(y.Ma, N', ') FROM (SELECT TOP 4 b.Ma FROM #ban b WHERE b.NhanSuId = n.Id ORDER BY b.Ma) y) DuAnKhac,
                    -- tiền công một ngày của người thời vụ đã khai ở dự án này
                    CASE WHEN n.LoaiNhanVienId IN (7, 9) THEN (SELECT TOP 1 CAST(c.MucCong AS DECIMAL(18,0)) FROM dbo.NHANSUCHINHLY q JOIN dbo.NHANSUCHINHLY_CONGVIEC c ON c.NhanSuChinhLyId = q.Id AND ISNULL(c.IsDeleted, 0) = 0
                        WHERE q.NhanSuId = n.Id AND q.DuAnId = @iDuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND c.MucCong > 0 ORDER BY c.NgayApDung DESC) END TienCongNgay
                FROM #ns n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId ORDER BY n.HoTen FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Nguoi,
            -- chi phí nhân sự công ty Kế toán đã phân bổ cho dự án (chỉ người xem được hợp đồng): đối chiếu để không lập trùng
            CASE WHEN @iXemHD = 1 THEN (SELECT CAST(ISNULL(SUM(p.ChiPhiPhanBo), 0) AS DECIMAL(18,0)) FROM dbo.DUAN_PHANBO_CHIPHINHANSU p WHERE p.DuAnId = @iDuAnId AND ISNULL(p.IsDeleted, 0) = 0 AND ISNULL(p.NguonChiPhi, '') <> 'UOCTINH') END DaPhanBo
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 52101, N'Lệnh không hợp lệ.', 1;
END
GO
/* Quản lý tài sản › «Nhu cầu từ kế hoạch»: dòng máy móc của các kế hoạch ĐÃ DUYỆT. Chỉ đọc; duyệt kế hoạch không tự cấp phát. Cùng chữ ký sp_TS_QUANLY. */
CREATE OR ALTER PROCEDURE dbo.sp_TS_NhuCauKeHoach @iLenh VARCHAR(30) = NULL, @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nay DATE = CAST(GETDATE() AS DATE);
    SELECT d.DongId, b.DuAnId, da.MaDuAn, da.TenDuAn, d.NoiDung, d.DVT, d.KhoiLuong, d.ThoiGian, d.DonViTG, d.DonGia, d.ThanhTien, d.Thue, d.BenChoThue, ISNULL(d.TuNgay, b.TuNgay) TuNgay, ISNULL(d.DenNgay, b.DenNgay) DenNgay, d.TaiSanDs, d.GhiChu, b.NgayDuyet
    INTO #d FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY DuAnId ORDER BY PhienBan DESC) r FROM dbo.DUAN_KHNL_BAN WHERE IsDeleted = 0 AND TrangThai = 3) b
    JOIN dbo.DUAN_KHNL_DONG d ON d.BanId = b.Id AND d.Tab = 2 JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = b.DuAnId AND ISNULL(da.IsDeleted, 0) = 0 WHERE b.r = 1;
    SELECT d.DongId, s.Id, s.MaTaiSan, s.TenTaiSan, s.QrToken, CAST(CASE WHEN s.DuAnHienTaiId = d.DuAnId AND ISNULL(s.TrangThaiLC, '') <> 'DANGCHUYEN' THEN 1 ELSE 0 END AS BIT) DaCo,
           CASE WHEN s.TrangThaiLC = 'DANGCHUYEN' THEN N'Đang chuyển' WHEN x.Id IS NULL THEN N'Tại công ty' ELSE N'Dự án ' + x.MaDuAn END ViTri, CASE WHEN s.TrangThaiId <> 1 THEN tt.TenGoi END HuHong
    INTO #t FROM #d d CROSS APPLY OPENJSON(d.TaiSanDs) j JOIN dbo.THONGTINTAISAN s ON s.Id = TRY_CAST(j.[value] AS UNIQUEIDENTIFIER) LEFT JOIN dbo.DUAN_QUANLYDUAN x ON x.Id = s.DuAnHienTaiId LEFT JOIN dbo.SYS_TRANGTHAITAISAN tt ON tt.Id = s.TrangThaiId WHERE d.TaiSanDs IS NOT NULL;
    SELECT ISNULL((SELECT d.DongId, d.DuAnId, d.MaDuAn, d.TenDuAn, d.NoiDung, d.DVT, d.KhoiLuong, d.ThoiGian, d.DonViTG, d.DonGia, d.ThanhTien, d.Thue, d.BenChoThue, CONVERT(VARCHAR(10), d.TuNgay, 23) TuNgay, CONVERT(VARCHAR(10), d.DenNgay, 23) DenNgay, d.GhiChu,
            DATEDIFF(DAY, @nay, d.DenNgay) ConNgay, tc.ThucTe, CASE WHEN tc.ThucTe > 0 AND d.KhoiLuong > 0 THEN CAST(tc.ThucTe / d.KhoiLuong / CASE WHEN d.DonViTG IS NOT NULL AND d.ThoiGian > 0 THEN d.ThoiGian ELSE 1 END AS DECIMAL(18,0)) END DonGiaThucTe,
            (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'KHNLT' AND k.RefId = d.DongId AND k.IsDeleted = 0) SoTep,
            JSON_QUERY(ISNULL((SELECT t.Id, t.MaTaiSan Ma, t.TenTaiSan Ten, t.QrToken, t.DaCo, t.ViTri, t.HuHong FROM #t t WHERE t.DongId = d.DongId ORDER BY t.MaTaiSan FOR JSON PATH), N'[]')) TaiSan
        FROM #d d OUTER APPLY (SELECT CAST(SUM(k.ThanhTienThucTe) AS DECIMAL(18,0)) ThucTe FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k WHERE k.DongKeHoachId = d.DongId) tc
        ORDER BY CASE WHEN d.DenNgay < @nay THEN 1 ELSE 0 END, d.TuNgay, d.MaDuAn, d.NoiDung FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]') AS Kq;
END
GO

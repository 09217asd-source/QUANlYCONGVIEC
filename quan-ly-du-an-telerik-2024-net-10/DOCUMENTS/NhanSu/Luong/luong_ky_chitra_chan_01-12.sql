/* 01/12/2026 — CHẶN GHI Ở THÁNG ĐÃ CHI TRẢ (fn_HR_LUONG_KhoaChiTra): bản hiện hành của các SP lấy từ PROD + chèn 1 dòng kiểm tra trước BEGIN TRAN.
   Chạy SAU luong_ky_chitra_khoa_01-12.sql. PROD + DEV. */

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = JSON_VALUE(@ThamSo, '$.Sheet'),
            @KhoaDong NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.KhoaDong'),
            @Cot NVARCHAR(100) = JSON_VALUE(@ThamSo, '$.Cot'),
            @TenCot NVARCHAR(200) = JSON_VALUE(@ThamSo, '$.TenCot'),
            @Goc NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriGoc'),
            @Moi NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GiaTriMoi'),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 OR ISNULL(@Sheet, '') = '' OR ISNULL(@KhoaDong, '') = '' OR ISNULL(@Cot, '') = ''
        THROW 50001, N'Thiếu kỳ, sheet, dòng hoặc cột cần sửa.', 1;

    DECLARE @Id UNIQUEIDENTIFIER, @GocCu NVARCHAR(500), @Truoc NVARCHAR(500);
    SELECT @Id = Id, @GocCu = GiaTriGoc, @Truoc = GiaTriMoi FROM dbo.HR_SOLUONG_DIEUCHINH
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot;
    DECLARE @GocDung NVARCHAR(500) = ISNULL(@GocCu, @Goc);
    DECLARE @Lan INT = 1 + (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH_LS WHERE Nam = @Nam AND Thang = @Thang AND Sheet = @Sheet AND KhoaDong = @KhoaDong AND Cot = @Cot);
    IF ISNULL(@Moi, N'') <> ISNULL(@GocDung, N'') AND @LyDo IS NULL
        THROW 50002, N'Nhập ghi chú (lý do / căn cứ) cho lần sửa này — comment sẽ hiện tại ô.', 1;

    IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá (không sửa / phục hồi). Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
    BEGIN TRAN;
    IF ISNULL(@Moi, N'') = ISNULL(@GocDung, N'')
    BEGIN   -- sửa về đúng số gốc = phục hồi
        IF @Id IS NOT NULL
        BEGIN
            UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE() WHERE Id = @Id;
            INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
            VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Lan, 'PHUCHOI', @GocDung, @Truoc, @GocDung, ISNULL(@LyDo, N'Về số theo công thức'), @Nguoi);
        END
    END
    ELSE
    BEGIN
        IF @Id IS NULL
            INSERT dbo.HR_SOLUONG_DIEUCHINH (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, GiaTriGoc, GiaTriMoi, LyDo, NguoiSua, SoLan)
            VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Goc, @Moi, @LyDo, @Nguoi, @Lan);
        ELSE
            UPDATE dbo.HR_SOLUONG_DIEUCHINH   -- giữ GiaTriGoc của lần sửa đầu; trạng thái hiện tại = lần mới nhất
            SET GiaTriMoi = @Moi, LyDo = @LyDo, TenCot = ISNULL(@TenCot, TenCot), NguoiSua = @Nguoi, NgaySua = GETDATE(), SoLan = @Lan
            WHERE Id = @Id;
        INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
        VALUES (@Nam, @Thang, @Sheet, @KhoaDong, @Cot, @TenCot, @Lan, 'SUA', @GocDung, ISNULL(@Truoc, @GocDung), @Moi, @LyDo, @Nguoi);
    END
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_DieuChinh_PhucHoi
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    -- Sheet/KhoaDong/Cot để trống = phục hồi tất cả trong phạm vi (cả kỳ, hoặc cả sheet) — mỗi ô phục hồi ghi 1 dòng lịch sử
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT),
            @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Sheet VARCHAR(30) = NULLIF(JSON_VALUE(@ThamSo, '$.Sheet'), ''),
            @KhoaDong NVARCHAR(200) = NULLIF(JSON_VALUE(@ThamSo, '$.KhoaDong'), ''),
            @Cot NVARCHAR(100) = NULLIF(JSON_VALUE(@ThamSo, '$.Cot'), ''),
            @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.LyDo'))), N'');
    IF @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50001, N'Thiếu kỳ cần phục hồi.', 1;
    IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá (không sửa / phục hồi). Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
    BEGIN TRAN;
    INSERT dbo.HR_SOLUONG_DIEUCHINH_LS (Nam, Thang, Sheet, KhoaDong, Cot, TenCot, Lan, HanhDong, GiaTriGoc, GiaTriTruoc, GiaTriSau, GhiChu, NguoiSua)
    SELECT d.Nam, d.Thang, d.Sheet, d.KhoaDong, d.Cot, d.TenCot,
           1 + (SELECT COUNT(*) FROM dbo.HR_SOLUONG_DIEUCHINH_LS l WHERE l.Nam = d.Nam AND l.Thang = d.Thang AND l.Sheet = d.Sheet AND l.KhoaDong = d.KhoaDong AND l.Cot = d.Cot),
           'PHUCHOI', d.GiaTriGoc, d.GiaTriMoi, d.GiaTriGoc, ISNULL(@LyDo, N'Phục hồi số theo công thức'), @Nguoi
    FROM dbo.HR_SOLUONG_DIEUCHINH d
    WHERE d.IsDeleted = 0 AND d.Nam = @Nam AND d.Thang = @Thang
      AND (@Sheet IS NULL OR d.Sheet = @Sheet) AND (@KhoaDong IS NULL OR d.KhoaDong = @KhoaDong) AND (@Cot IS NULL OR d.Cot = @Cot);
    UPDATE dbo.HR_SOLUONG_DIEUCHINH SET IsDeleted = 1, NguoiPhucHoi = @Nguoi, NgayPhucHoi = GETDATE()
    WHERE IsDeleted = 0 AND Nam = @Nam AND Thang = @Thang
      AND (@Sheet IS NULL OR Sheet = @Sheet) AND (@KhoaDong IS NULL OR KhoaDong = @KhoaDong) AND (@Cot IS NULL OR Cot = @Cot);
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_DieuChinh_DS @ThamSo, @Nguoi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_SOLUONG_CheDo_Luu
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Nam') AS INT), @Thang INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.Thang') AS INT),
            @Id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.NhanSuId') AS UNIQUEIDENTIFIER);
    IF @Id IS NULL OR @Nam IS NULL OR @Thang NOT BETWEEN 1 AND 12 THROW 50001, N'Thiếu nhân sự hoặc kỳ lương.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 AND TrangThaiDuyet >= 2)
        THROW 50002, N'Lương tháng này của nhân sự đã chốt — mở chốt trước khi sửa chế độ.', 1;
    SET @Nguoi = ISNULL(@Nguoi, N'system');
    IF dbo.fn_HR_LUONG_KhoaChiTra(@Nam, @Thang) = 1 THROW 51101, N'Tháng đã chi trả — số liệu thực tế đã khoá (không sửa / phục hồi). Chỉ ceo mới mở khoá sửa được.', 1;   -- [01/12] khoá kỳ đã chi
    BEGIN TRAN;
    -- 1) Tham số lương (hiệu lực từ ngày): cùng TuNgay → cập nhật, khác → thêm mốc mới
    IF JSON_QUERY(@ThamSo, '$.ThamSo') IS NOT NULL
    BEGIN
        DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.TuNgay') AS DATE),
                @LCB DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.LuongCB') AS DECIMAL(18,2)),
                @Com DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.MucComTruaNgay') AS DECIMAL(18,2)),
                @Xang DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.ThamSo.TyLeXangXe') AS DECIMAL(18,4)),
                @GC NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.ThamSo.GhiChu');
        IF @Tu IS NULL THROW 50003, N'Chưa nhập ngày áp dụng của chế độ lương.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU WHERE NhanSuId = @Id AND TuNgay = @Tu AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.HR_LUONG_THAMSO_NHANSU SET LuongCB = @LCB, MucComTruaNgay = @Com, TyLeXangXe = @Xang, GhiChu = ISNULL(@GC, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE NhanSuId = @Id AND TuNgay = @Tu AND ISNULL(IsDeleted, 0) = 0;
        ELSE
            INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
            VALUES (NEWID(), @Id, @Tu, @LCB, @Com, @Xang, @GC, N'so-luong', GETDATE(), @Nguoi, 0);
    END
    -- 2) Khoản trong kỳ: Thêm giờ/Mừng SN (K), Tạm ứng dự án (N), Tạm ứng lương (P)
    IF JSON_QUERY(@ThamSo, '$.Khoan') IS NOT NULL
    BEGIN
        DECLARE @K DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Khoan.ThemGio') AS DECIMAL(18,2)), 0),
                @N DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Khoan.TamUngDuAn') AS DECIMAL(18,2)), 0),
                @P DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Khoan.TamUngLuong') AS DECIMAL(18,2)), 0),
                @KGC NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.Khoan.GhiChu'), @KId UNIQUEIDENTIFIER;
        SELECT TOP 1 @KId = Id FROM dbo.HR_PHUCAP_KY WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
        IF @KId IS NULL
            INSERT dbo.HR_PHUCAP_KY (Id, NhanSuId, Nam, Thang, SoTien, ThemGio, TamUngLuong, LoaiPhuCap, GhiChu, NgayTao, NguoiTao, IsDeleted)
            VALUES (NEWID(), @Id, @Nam, @Thang, @K + @N, @K, @P, N'KHOAN_KY', @KGC, GETDATE(), @Nguoi, 0);
        ELSE
            UPDATE dbo.HR_PHUCAP_KY SET SoTien = @K + @N, ThemGio = @K, TamUngLuong = @P, GhiChu = ISNULL(@KGC, GhiChu), NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @KId;
    END
    -- 3) Ngày công điều chỉnh (để trống = theo chấm công)
    IF JSON_QUERY(@ThamSo, '$.NgayCong') IS NOT NULL
    BEGIN
        DECLARE @NC DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.NgayCong.SoNgayDieuChinh') AS DECIMAL(18,2)), @NCL NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.NgayCong.LyDoDieuChinh');
        IF EXISTS (SELECT 1 FROM dbo.HR_NHANSU_NGAYLAMVIEC_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.HR_NHANSU_NGAYLAMVIEC_THANG SET SoNgayDieuChinh = @NC, LyDoDieuChinh = @NCL, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0;
        ELSE IF @NC IS NOT NULL
            INSERT dbo.HR_NHANSU_NGAYLAMVIEC_THANG (Id, NhanSuId, Nam, Thang, SoNgayDieuChinh, LyDoDieuChinh, IsDeleted, NgayTao, NguoiTao)
            VALUES (NEWID(), @Id, @Nam, @Thang, @NC, @NCL, 0, GETDATE(), @Nguoi);
    END
    -- 4) Lương khoán CTV: mức khoán (ThanhTien) + ngày nghỉ/tăng thêm
    IF JSON_QUERY(@ThamSo, '$.LuongKhoan') IS NOT NULL
    BEGIN
        DECLARE @MK DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.LuongKhoan.ThanhTien') AS DECIMAL(18,2)), 0),
                @TT DECIMAL(18,2) = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.LuongKhoan.NgayNghiTangThem') AS DECIMAL(18,2)), 0);
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsKhoaDuLieu, 0) = 1)
            THROW 50004, N'Lương khoán tháng này đã khoá dữ liệu.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HR_LUONGKHOAN_THANG WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0)
            UPDATE dbo.HR_LUONGKHOAN_THANG SET MucTienCongKhoan = @MK, ThanhTien = @MK, NgayNghiTangThem = @TT, NgaySua = GETDATE(), NguoiSua = @Nguoi
            WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND ISNULL(IsDeleted, 0) = 0;
        ELSE
            INSERT dbo.HR_LUONGKHOAN_THANG (Id, NhanSuId, Nam, Thang, MucTienCongKhoan, ThanhTien, NgayNghiTangThem, TongThucLanh, GhiChu, IsDeleted, IsActived, NgayTao, NguoiTao,
                                            LoaiNhanVienId, IsDaTinhLuong, IsKhoaDuLieu, IsDieuChinhTay, IsXacNhanTinhLuong)
            SELECT NEWID(), @Id, @Nam, @Thang, @MK, @MK, @TT, @MK + @TT, N'Nhập trên Sổ lương', 0, 1, GETDATE(), @Nguoi, NS.LoaiNhanVienId, 0, 0, 0, 0
            FROM dbo.THONGTINNHANSU NS WHERE NS.Id = @Id;
    END
    -- 5) Điều chỉnh có đánh dấu: Thanh toán (ThucLinh) — để trống = phục hồi theo công thức
    IF JSON_QUERY(@ThamSo, '$.DieuChinhThanhToan') IS NOT NULL
    BEGIN
        DECLARE @DC DECIMAL(18,2) = TRY_CAST(JSON_VALUE(@ThamSo, '$.DieuChinhThanhToan.GiaTri') AS DECIMAL(18,2)), @DCL NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.DieuChinhThanhToan.LyDo');
        IF @DC IS NULL
            UPDATE dbo.HR_LUONG_DIEUCHINH SET IsDeleted = 1, NguoiSua = @Nguoi, NgaySua = GETDATE()
            WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND TenChiTieu = N'ThucLinh' AND ISNULL(IsDeleted, 0) = 0;
        ELSE
            EXEC dbo.sp_HR_LuongDieuChinh_Save @NhanSuId = @Id, @Nam = @Nam, @Thang = @Thang, @TenChiTieu = N'ThucLinh', @GiaTriGoc = NULL, @GiaTriDieuChinh = @DC, @LyDo = @DCL, @NguoiSua = @Nguoi;
    END
    -- 6) Gắn dự án: thay toàn bộ dòng gắn của người × tháng bằng danh sách gửi lên (mảng rỗng = bỏ gắn)
    IF JSON_QUERY(@ThamSo, '$.GanDuAn') IS NOT NULL
    BEGIN
        UPDATE dbo.HR_CHIPHI_DUAN_NHANSU SET IsDeleted = 1 WHERE NhanSuId = @Id AND Nam = @Nam AND Thang = @Thang AND IsDeleted = 0;
        INSERT dbo.HR_CHIPHI_DUAN_NHANSU (NhanSuId, Nam, Thang, Khoan, DuAnId, SoTien, GhiChu, Nguon, NguoiTao)
        SELECT @Id, @Nam, @Thang, j.Khoan, j.DuAnId, j.SoTien, j.GhiChu, N'so-luong', @Nguoi
        FROM OPENJSON(@ThamSo, '$.GanDuAn') WITH (Khoan VARCHAR(20), DuAnId UNIQUEIDENTIFIER, SoTien DECIMAL(18,2), GhiChu NVARCHAR(500)) j
        WHERE j.DuAnId IS NOT NULL AND ISNULL(j.SoTien, 0) <> 0 AND j.Khoan IN ('TAMUNG_DA', 'TIENCONG');
    END
    EXEC dbo.sp_HR_LuongKhoan_TinhCongThuc @Nam, @Thang, @Id, @Nguoi;
    IF OBJECT_ID('dbo.sp_HR_NhanSu_LuuVet') IS NOT NULL EXEC dbo.sp_HR_NhanSu_LuuVet @Id, @Nguoi, N'so-luong';
    COMMIT;
    EXEC dbo.sp_HR_SOLUONG_CheDo @ThamSo, @Nguoi;
END
GO

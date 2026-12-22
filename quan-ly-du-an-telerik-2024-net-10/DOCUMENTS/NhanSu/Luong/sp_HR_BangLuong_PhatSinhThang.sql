CREATE OR ALTER PROCEDURE [dbo].[sp_HR_BangLuong_PhatSinhThang]
(
    @iNam INT,
    @iThang INT,
    @iNguoiThucHien NVARCHAR(256) = N'system',
    @iTraKetQua BIT = 1,              -- 1: tra result set (goi doc lap); 0: im lang (goi tu SP khac)
    @oSoDong INT = NULL OUTPUT         -- so dong nhom B da phat sinh/cap nhat
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Phat sinh ban ghi luong NHAP (TrangThaiDuyet=0) cho NHOM B (CTV/khoan/theo ngay) vao HR_BANGLUONG_THANG.
    -- Nhom A chinh thuc da co engine rieng (sp_HR_TinhLuongTatCaNhanSu). KHONG dung ban ghi DA DUYET.
    -- Idempotent: ky da co ban NHAP thi cap nhat; da duyet thi bo qua; chua co thi them.

    DECLARE @ThangNam DATETIME = DATEFROMPARTS(@iNam, @iThang, 1);

    ;WITH NB AS
    (
        SELECT
            NS.Id AS NhanSuId,
            NS.LoaiNhanVienId AS Loai,
            CAST(ISNULL(GC.SoNgayLamViec, 0) AS DECIMAL(18,2)) AS NgayCong,
            CAST(
                CASE
                    WHEN NS.LoaiNhanVienId IN (3, 8)
                        THEN ISNULL((
                            SELECT SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien))
                            FROM dbo.HR_LUONGKHOAN_THANG LK
                            WHERE LK.NhanSuId = NS.Id AND ISNULL(LK.IsDeleted, 0) = 0
                              AND LK.Nam = @iNam AND LK.Thang = @iThang), 0)
                    WHEN NS.LoaiNhanVienId = 7
                        THEN ROUND(ISNULL(NS.MucLuong, 0) * ISNULL(GC.SoNgayLamViec, 0), 0)
                    ELSE 0
                END
                AS DECIMAL(18,2)
            ) AS Base
        FROM dbo.THONGTINNHANSU NS
        OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @ThangNam) GC
        WHERE ISNULL(NS.IsDeleted, 0) = 0
          AND NS.LoaiNhanVienId IN (3, 7, 8)
          AND (NS.NgayVaoCty IS NULL OR NS.NgayVaoCty <= EOMONTH(@ThangNam))
          AND (NS.NgayKetThucHopDong IS NULL OR NS.NgayKetThucHopDong >= DATEFROMPARTS(@iNam, @iThang, 1))
    )
    MERGE dbo.HR_BANGLUONG_THANG AS t
    USING (SELECT * FROM NB WHERE Base > 0) AS s
        ON t.NhanSuId = s.NhanSuId AND t.Nam = @iNam AND t.Thang = @iThang AND ISNULL(t.IsDeleted, 0) = 0
    WHEN MATCHED AND ISNULL(t.TrangThaiDuyet, 0) = 0 THEN
        UPDATE SET
            t.LuongTinhLuong = s.Base,
            t.LuongTheoNgayCong = s.Base,
            t.TongThuNhap = s.Base,
            t.TongBaoHiemNlD = 0,
            t.ThucLinh = s.Base,
            t.SoNgayCongThucTe = s.NgayCong,
            t.GhiChu = N'Phát sinh tự động (nhóm B: CTV/khoán/theo ngày)',
            t.NgaySua = GETDATE(),
            t.NguoiSua = @iNguoiThucHien
    WHEN NOT MATCHED THEN
        INSERT (Id, NhanSuId, Nam, Thang, LuongTinhLuong, LuongTheoNgayCong, TongThuNhap,
                TongBaoHiemNlD, ThucLinh, SoNgayCongThucTe, TrangThaiDuyet, GhiChu,
                NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (NEWID(), s.NhanSuId, @iNam, @iThang, s.Base, s.Base, s.Base,
                0, s.Base, s.NgayCong, 0, N'Phát sinh tự động (nhóm B: CTV/khoán/theo ngày)',
                GETDATE(), @iNguoiThucHien, 1, 0);

    SET @oSoDong = @@ROWCOUNT;
    IF @iTraKetQua = 1
        SELECT @oSoDong AS SoDongPhatSinh;
END


-- =============================================
-- Author:		nhidh
-- Create date: 08-12-2025
-- Description:	Chuyển xử lý lấy danh sách dự án từ store sang function

-- Author:		nhidh
-- Update date: 13-11-2026
-- Description:	Điều chỉnh filter dự án bằng trạng thái
-- Update date: 19-11-2026
-- Description:	Lọc theo TRẠNG THÁI HIỆU LỰC (TrangThaiDuAnId, chưa gán thì suy ra) để khớp thống kê;
--              bổ sung cột TrangThaiHieuLuc; áp dụng @iTuNgay/@iDenNgay giống sp thống kê.
-- =============================================
CREATE OR ALTER   FUNCTION [dbo].[fn_DUAN_QUANLYDUAN_GetListPaging]
(	
	@TrangThaiId INT,
    @iGiaiDoanId UNIQUEIDENTIFIER,
	@iChuDauTuId UNIQUEIDENTIFIER = NULL,
	@iNguoiChuTriId UNIQUEIDENTIFIER = NULL,
	@iTinhThanhId UNIQUEIDENTIFIER = NULL,
    @iTuNgay DATETIME,
    @iDenNgay DATETIME,
    @iTextSearch NVARCHAR(4000)
)
RETURNS TABLE 
AS
RETURN 
(
	SELECT 
        DA.Id,
		DA.MaDuAn,
		DA.TenDuAn,
		DA.ThoiGianBatDau,
		DA.ThoiGianKetThuc,
		DA.ChiPhiHoSo,
		DA.ChiPhiTrienKhai,
		DA.ChiPhiCode,
		DA.IsActived,
		DA.LoaiDuAn,
		DA.NgayTao,
		DA.NgaySua,
		DA.GiaTriHD,
		DA.DonViKyHD,
		DA.TinhThanhId,
		DA.GiaiDoanId,
		DA.LoaiHopDongId,
		DA.ChuDauTuId,

		(CASE 
			WHEN DP.Ten LIKE N'Tỉnh %' 
				THEN STUFF(DP.Ten, 1, LEN(N'Tỉnh '), '')
			WHEN DP.Ten LIKE N'Thành phố %'
				THEN STUFF(DP.Ten, 1, LEN(N'Thành phố '), '')
			ELSE DP.Ten
		END) AS [TinhThanh],

		LHD.TenGoi as LoaiHD,
        GD.TenGoi AS [GiaiDoan],
        CAST(DA.QuyThoiGianThucHien AS VARCHAR) + N' giờ' AS QuyThoiGian,

        -- ✅ BỔ SUNG 2 CỘT TRẢ VỀ
        tk.UserName AS UserName,
        tk.AnhDaiDien   AS Avatar,

        -- (anh đang dùng NguoiChuTri để hiển thị tên user, giữ lại nếu cần)
        tk.UserName AS NguoiChuTri,

        CAST(ISNULL(TongCV.TongSo, 0) as float) AS TongCV,
        CAST(ISNULL(GioHoanThanh.TongGio, 0) as float) AS TongGioCongHoanThanh,
        CAST(ISNULL(TongGio.TongTG, 0) as float) AS TongGioCong,

		CAST(ISNULL(0, 0) as float) AS VATHoaDon,

        CASE 
            WHEN ISNULL(TongGio.TongTG, 0) = 0 THEN 0
            ELSE ROUND(ISNULL(GioHoanThanh.TongGio, 0) * 100.0 / TongGio.TongTG, 2)
        END AS TyLeHoanThanh,

		CASE
			WHEN CAST(GETDATE() AS DATE) > CAST(DA.ThoiGianKetThuc AS DATE) 
				THEN N'Hết thời gian'
			WHEN CAST(GETDATE() AS DATE) = CAST(DA.ThoiGianKetThuc AS DATE) 
				THEN N'Hạn chót hôm nay'
			WHEN CAST(GETDATE() AS DATE) < CAST(DA.ThoiGianKetThuc AS DATE) 
				THEN N'Còn ' + CAST(DATEDIFF(DAY, GETDATE(), DA.ThoiGianKetThuc) AS nvarchar(256)) + N' ngày'
			ELSE N'Chưa xác định'
		END AS ThoiGianConLai,

		CDT.MaToChuc AS ChuDauTu,

        CAST(ISNULL(TongChi.TongChiDuAn, 0) AS FLOAT) AS SoTienThuChi,
		DA.LoaiDuAnId,
		DA.TrangThaiDuAnId,
		TT.TrangThaiHieuLuc                       -- trạng thái hiệu lực (1..7), dùng cho tab & thống kê

    FROM dbo.DUAN_QUANLYDUAN DA
    LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON DA.GiaiDoanId = GD.Id
	LEFT JOIN dbo.DM_LOAIHOPDONG LHD ON LHD.Id = DA.LoaiHopDongId
	LEFT JOIN dbo.SYS_TINHTHANH DP ON DP.Id = DA.TinhThanhId

    -- ✅ JOIN TAIKHOAN đã có, chỉ cần đảm bảo có cột Avatar
    LEFT JOIN dbo.TAIKHOAN tk 
           ON tk.Id = DA.NguoiChuTriId 
          AND tk.IsActived = 1 
          AND tk.IsDeleted = 0

	LEFT JOIN dbo.DM_CHUDAUTU CDT ON DA.ChuDauTuId = CDT.Id AND CDT.IsDeleted = 0

    -- Trạng thái hiệu lực: mã danh mục nếu đã gán, chưa gán thì suy từ IsActived / giai đoạn / hạn
    -- (1 Đang lập hồ sơ · 2 Đang thực hiện · 3 Bảo hành · 4 Duy trì · 5 Quá hạn · 6 Kết thúc · 7 Chưa xác định)
    CROSS APPLY (
        SELECT TrangThaiHieuLuc = CASE
                WHEN DA.TrangThaiDuAnId BETWEEN 1 AND 9 THEN DA.TrangThaiDuAnId              -- đã gán trạng thái
                WHEN DA.IsActived = 0 THEN 6                                                   -- Kết thúc
                WHEN GD.TenGoi LIKE N'%bảo hành%' THEN 3                                       -- Bảo hành
                WHEN GD.TenGoi LIKE N'%duy trì%' OR LHD.TenGoi LIKE N'%duy trì%' THEN 4        -- Duy trì
                WHEN GD.TenGoi LIKE N'lập hồ sơ%'       OR GD.TenGoi LIKE N'đang lập hồ sơ%'
                  OR GD.TenGoi LIKE N'chuẩn bị hồ sơ%'  OR GD.TenGoi LIKE N'xây dựng hồ sơ%'
                  OR GD.TenGoi LIKE N'hoàn thiện hồ sơ%' THEN 1                                -- Đang lập hồ sơ
                WHEN CAST(DA.ThoiGianKetThuc AS DATE) < CAST(GETDATE() AS DATE) THEN 5        -- Quá hạn
                ELSE 2                                                                         -- Đang thực hiện
            END
    ) AS TT

    OUTER APPLY (
        SELECT COUNT(*) AS TongSo
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id
    ) AS TongCV

    OUTER APPLY (
        SELECT SUM(ISNULL(C.SoGioThucTe, 0)) AS TongGio
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id AND C.TrangThaiId = 6
    ) AS GioHoanThanh

    OUTER APPLY (
        SELECT SUM(ISNULL(C.TongThoiGianThucHien, 0)) AS TongTG
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.DuAnId = DA.Id
    ) AS TongGio

    OUTER APPLY (
        SELECT
            TongChiDuAn =
                ISNULL(TamUng.TongTamUng, 0)
              + ISNULL(TTUTong.TongThanhToanTamUng, 0)
              + ISNULL(DNTT.TongDeNghiThanhToan, 0)
        FROM (SELECT 1 AS X) Z
        OUTER APPLY (
            SELECT
                TongTamUng = SUM(
                    CAST(ISNULL(cttu.SoLuong, 0) AS DECIMAL(18,2))
                  * CAST(ISNULL(cttu.DonGia, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYTAMUNG tu
            LEFT JOIN dbo.DM_QUANLYTAMUNG_CHITIET cttu
                   ON cttu.QuanLyTamUngId = tu.Id
            WHERE tu.isDeleted = 0
              AND tu.isActived = 1
              AND tu.DuAnId = DA.Id
        ) TamUng
        OUTER APPLY (
            SELECT
                TongThanhToanTamUng = SUM(
                    CAST(ISNULL(ttu.SoTienThanhToanTamUng, 0) AS DECIMAL(18,2))
                  - CAST(ISNULL(ttu.SoTienTamUngKyTruoc, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYTHANHTOANTAMUNG ttu
            WHERE ttu.isDeleted = 0
              AND ttu.isActived = 1
              AND ttu.DuAnId = DA.Id
        ) TTUTong
        OUTER APPLY (
            SELECT
                TongDeNghiThanhToan = SUM(
                    CAST(ISNULL(ctdn.SoLuong, 0) AS DECIMAL(18,2))
                  * CAST(ISNULL(ctdn.DonGia, 0)  AS DECIMAL(18,2))
                )
            FROM dbo.DM_QUANLYDENGHITHANHTOAN dn
            LEFT JOIN dbo.DM_QUANLYDENGHITHANHTOAN_CHITIET ctdn
                   ON ctdn.QuanLyDeNghiThanhToanId = dn.Id AND ISNULL(ctdn.IsDeleted, 0) = 0
            WHERE dn.isDeleted = 0
              AND dn.isActived = 1
              AND dn.DuAnId = DA.Id
        ) DNTT
    ) AS TongChi

    WHERE 
		DA.IsDeleted = 0
		AND (ISNULL(@iGiaiDoanId, 0x0) = 0x0 OR DA.GiaiDoanId = @iGiaiDoanId)
		--AND (
  --          @TrangThaiId IS NULL OR @TrangThaiId = 0 
  --          OR (@TrangThaiId = 2 AND DA.IsActived = 1 AND DA.ThoiGianKetThuc < GETDATE())
  --          OR (@TrangThaiId = 6 AND DA.IsActived = 0)
  --          OR (@TrangThaiId = 1 AND DA.IsActived = 1 AND DA.ThoiGianKetThuc >= GETDATE())
  --      )
		AND (
			@TrangThaiId IS NULL OR @TrangThaiId = 0
			OR TT.TrangThaiHieuLuc = @TrangThaiId
		)
		-- Đồng bộ với sp_DUAN_ThongKeTrangThaiDuAn (trước đây function bỏ qua 2 tham số ngày)
		AND (@iTuNgay IS NULL OR DA.ThoiGianBatDau >= @iTuNgay)
		AND (@iDenNgay IS NULL OR DA.ThoiGianBatDau <= @iDenNgay)
		AND (
            ISNULL(@iTextSearch, '') = '' OR 
            DA.MaDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DA.TenDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            GD.TenGoi LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR
            DA.ChuDauTu LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
        )
		AND (@iNguoiChuTriId IS NULL OR DA.NguoiChuTriId = @iNguoiChuTriId)
		AND (@iChuDauTuId IS NULL OR DA.ChuDauTuId = @iChuDauTuId)
		AND (@iTinhThanhId IS NULL OR CDT.TinhThanhId = @iTinhThanhId)
);

GO

CREATE OR ALTER   FUNCTION dbo.fn_QCV_ChotKy_CoMenu (@TaiKhoanId uniqueidentifier)
RETURNS bit
AS
BEGIN
    /* menu «Chốt việc định kỳ»: có thẩm quyền ở ít nhất một dự án đang thực hiện hoặc đã có kế hoạch (dự trù công việc).
       14/12: viết lại dạng tập hợp, cùng kết quả bản 12/12 (fn_QCV_ChotKy_CoQuyen từng dự án) — xem đầu tệp menu_chotky_tocdo_14-12.sql */
    DECLARE @u nvarchar(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId AND ISNULL(IsDeleted, 0) = 0);
    IF @u IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@u) = 1 RETURN 1;
    -- tài khoản như fn_DUAN_BaoCaoNhanh_CoQuyen (theo UserName)
    DECLARE @tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @DA TABLE (Id uniqueidentifier PRIMARY KEY, NguoiChuTriId uniqueidentifier);
    INSERT @DA (Id, NguoiChuTriId)
    SELECT d.Id, d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND ((ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9) AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= CAST(GETDATE() AS date)))
           OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id));
    -- fn_DUAN_LaChuTri: chủ trì (tài khoản chủ trì cùng UserName, chưa xoá)
    IF EXISTS (SELECT 1 FROM @DA d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0) RETURN 1;
    IF @tk IS NULL RETURN 0;
    -- fn_DUAN_BaoCaoNhanh_CoQuyen: người báo cáo · quản lý chấm công (Quyen & 2) · chủ trì
    IF EXISTS (SELECT 1 FROM @DA d WHERE d.NguoiChuTriId = @tk) RETURN 1;
    IF EXISTS (SELECT 1 FROM @DA d JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id WHERE c.NguoiBaoCaoId = @tk) RETURN 1;
    IF EXISTS (SELECT 1 FROM @DA d JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.DuAnId = d.Id JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId
               WHERE q.TrangThai = 1 AND (q.Quyen & 2) > 0 AND t.Id = @tk) RETURN 1;
    -- … và dự án chưa có người phụ trách báo cáo → người QLDA (chỉ xét từng dự án khi người này thuộc danh sách QLDA)
    IF EXISTS (SELECT 1 FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() WHERE TaiKhoanId = @tk)
       AND EXISTS (SELECT 1 FROM @DA d WHERE dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id) IS NULL) RETURN 1;
    RETURN 0;
END

GO

CREATE OR ALTER   PROCEDURE dbo.sp_CC_DiemDanh_HomNay
    @iLenh VARCHAR(40),
    @iJson NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @MeId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @CeoId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE LOWER(UserName) = N'ceo' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    DECLARE @Xem BIT = CASE WHEN @u = N'he-thong:nhac' THEN 1 ELSE dbo.fn_CC_DDHN_CoQuyen(@u) END;
    DECLARE @QuanLy BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR (@MeId IS NOT NULL AND dbo.fn_HT_UYQUYEN_LaQuanTri(@MeId) = 1) THEN 1 ELSE 0 END;

    /* ---------- ddhn-quyen: FE hiện / ẩn biểu tượng (không lỗi) ---------- */
    IF @iLenh = 'ddhn-quyen'
    BEGIN
        SELECT (SELECT CAST(CASE WHEN @MeId IS NULL THEN 0 ELSE @Xem END AS BIT) AS Xem, @QuanLy AS QuanLy, CAST(dbo.fn_HT_LaCeoDonVi(@u) AS BIT) AS LaCeo
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ddhn-tongquan / ddhn-nhac: tính số liệu ---------- */
    IF @iLenh IN ('ddhn-tongquan', 'ddhn-nhac')
    BEGIN
        IF @iLenh = 'ddhn-nhac' AND @u <> N'he-thong:nhac' THROW 51960, N'Lệnh dành cho hệ thống.', 1;
        IF @Xem = 0 THROW 51961, N'Chỉ ceo hoặc người được ceo uỷ quyền xem «Điểm danh hôm nay».', 1;
        DECLARE @Ngay DATE = CASE WHEN @iLenh = 'ddhn-nhac' THEN @HomNay ELSE ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay) END;
        IF @Ngay > @HomNay SET @Ngay = @HomNay;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51962, N'Chỉ xem được 31 ngày gần đây.', 1;

        -- (1) nhân viên công ty: dùng kết quả ngày của màn «Hôm nay» (tính lại hôm nay khi bản lưu cũ hơn 3 phút; ngày trước chưa có thì tính)
        DECLARE @Tinh DATETIME = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        IF @Tinh IS NULL OR (@Ngay = @HomNay AND @Tinh < DATEADD(MINUTE, -3, GETDATE()))
           OR EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.Ngay = @Ngay AND sg.NgaySua >= @Tinh)   -- DDHN-SUA-1512: vừa sửa giờ tay → tính lại ngay
           OR EXISTS (SELECT 1 FROM dbo.CHAMCONG cm WHERE cm.NgayThang >= @Ngay AND cm.NgayThang < DATEADD(DAY, 1, @Ngay)   -- DDHN-BU-1612: máy chấm công gửi bù / chấm công đổi sau lần tính → tính lại
                        AND (cm.NgayTao > @Tinh OR cm.NgaySua > @Tinh OR cm.NgayXoa > @Tinh))
        BEGIN
            DECLARE @jN NVARCHAR(100) = N'{"Ngay":"' + CONVERT(VARCHAR(10), @Ngay, 23) + N'"}';
            BEGIN TRY
                EXEC dbo.sp_CC_CongTy_TheoDoi @iLenh = 'ctytd-chotngay', @iJson = @jN, @iNguoi = N'he-thong:nhac';
            END TRY
            BEGIN CATCH
                IF XACT_STATE() <> 0 ROLLBACK;
                IF NOT EXISTS (SELECT 1 FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay) THROW;   -- không có bản cũ để dùng → báo lỗi
            END CATCH
            SET @Tinh = (SELECT MIN(NgayTinh) FROM dbo.CC_CONGTY_NGAY WHERE Ngay = @Ngay);
        END

        DECLARE @Cty TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), PhongBan NVARCHAR(300), TrangThai VARCHAR(10), Nhom VARCHAR(5),
                            GioVao VARCHAR(5), GioRa VARCHAR(5), Muon INT, Noi VARCHAR(5), DuAn NVARCHAR(200), Sdt NVARCHAR(50),
                            KhongBb BIT NOT NULL DEFAULT 0, LamNgayNghi BIT NOT NULL DEFAULT 0);
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt)
        SELECT n.TaiKhoanId, n.HoTen, n.PhongBan, n.TrangThai,
               CASE WHEN n.TrangThai IN ('VAO', 'DU') THEN 'DA' WHEN n.TrangThai = 'CHUA' THEN 'CHUA' WHEN n.TrangThai = 'CHOMAY' THEN 'MAY'
                    WHEN n.TrangThai = 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               n.GioVao, n.GioRa, n.Muon, CASE WHEN n.Noi = 'MAY' THEN 'CTY' ELSE n.Noi END, n.DuAn, t.SoDienThoai
        FROM dbo.CC_CONGTY_NGAY n
        JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NsId
        WHERE n.Ngay = @Ngay
          AND n.TaiKhoanId NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH) — ẩn cả ngày đã lưu trước khi bật
        -- 13/12 (chủ dự án «thấy 3 người điểm danh nhưng chỉ báo 1»): người KHÔNG bắt buộc chấm công (hồ sơ IsChamCong = 0 / thời vụ) không có trong
        -- danh sách màn «Hôm nay» nhưng VẪN CHẤM ngày xem → tính «đã điểm danh» (KhongBb = 1), không bao giờ là «chưa». Chỉ thêm ở bảng này, màn khác không đổi.
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, GioVao, GioRa, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten)))),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               CASE WHEN c.GioRa IS NULL THEN 'VAO' ELSE 'DU' END, 'DA',
               CONVERT(VARCHAR(5), c.GioVao, 108), CONVERT(VARCHAR(5), c.GioRa, 108), 0,
               CASE WHEN c.GhiChu LIKE N'%làm từ xa%' THEN 'WFH' WHEN c.GhiChu LIKE N'%công tác%' THEN 'CT'
                    WHEN ISNULL(c.IsChamCongTaiHienTruong, 0) = 1 OR c.GhiChu LIKE N'%hiện trường%' THEN 'HT' ELSE 'CTY' END,
               NULL, t.SoDienThoai, 1
        FROM dbo.TAIKHOAN a
        CROSS APPLY (SELECT TOP 1 x.GioVao, x.GioRa, x.GhiChu, x.IsChamCongTaiHienTruong FROM dbo.CHAMCONG x
                     WHERE x.NhanVienId = a.Id AND x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.GioVao IS NOT NULL
                     ORDER BY x.GioVao) c
        LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND NOT EXISTS (SELECT 1 FROM @Cty z WHERE z.TkId = a.Id)
          AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds());   -- 14/12/2026 miễn điểm danh (CC_MIEN_DIEMDANH)

        /* 15/12/2026 DDHN-TP-1512 (chủ dự án «hiển thị điểm danh cả trưởng phòng»): trưởng phòng / người quản lý trực tiếp có hồ sơ không bắt buộc chấm công
           (IsChamCong = 0) trước đây chỉ có tên vào ngày họ có chấm → nay luôn có tên, trạng thái cùng quy tắc màn «Hôm nay».
           CHỈ HIỂN THỊ ở bảng này: không ghi CC_CONGTY_NGAY, không nhắc người đó, không trừ điểm, không đổi cờ hồ sơ / lương.
           Ngày đã qua mà không có dữ liệu thì không đưa vào (tránh ghi «Vắng chưa giải trình» cho người không bắt buộc chấm). */
        DECLARE @TpMay BIT = CASE WHEN (SELECT COUNT(*) FROM dbo.CHAMCONG x WHERE x.NgayThang >= @Ngay AND x.NgayThang < DATEADD(DAY, 1, @Ngay) AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL
                                          AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0 AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Bổ sung công%' AND ISNULL(x.GhiChu, N'') NOT LIKE N'%Sửa giờ%') >= 3 THEN 1 ELSE 0 END;
        DECLARE @TpNghi BIT = CASE WHEN (SELECT HeSo FROM dbo.fn_CC_CongTy_LichNgay(@Ngay)) = 0 THEN 1 ELSE 0 END;
        INSERT @Cty (TkId, HoTen, PhongBan, TrangThai, Nhom, Muon, Noi, DuAn, Sdt, KhongBb)
        SELECT z.Id, z.HoTen, z.PhongBan, z.Tt,
               CASE z.Tt WHEN 'DU' THEN 'DA' WHEN 'CHUA' THEN 'CHUA' WHEN 'CHOMAY' THEN 'MAY' WHEN 'NGAYNGHI' THEN 'LICH' ELSE 'NGHI' END,
               0, CASE WHEN z.Tt = 'DU' THEN 'DA' END, z.DuAn, z.Sdt, 1
        FROM (SELECT a.Id, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName) AS HoTen,
                     (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                     da.Ma AS DuAn, t.SoDienThoai AS Sdt,
                     CASE WHEN da.Ma IS NOT NULL THEN 'DU' WHEN np.TrangThaiDuyetId = 2 THEN 'NGHI' WHEN wf.Id IS NOT NULL THEN 'WFH' WHEN np.Id IS NOT NULL THEN 'XINNGHI'
                          WHEN @TpNghi = 1 THEN 'NGAYNGHI'
                          WHEN @TpMay = 0 AND EXISTS (SELECT 1 FROM dbo.CHAMCONG x WHERE x.NhanVienId = a.Id AND x.NgayThang >= DATEADD(DAY, -14, @Ngay) AND x.NgayThang < @Ngay
                                                        AND ISNULL(x.IsDeleted, 0) = 0 AND x.LAT IS NULL AND ISNULL(x.IsChamCongTaiHienTruong, 0) = 0) THEN 'CHOMAY'
                          ELSE 'CHUA' END AS Tt
              FROM dbo.TAIKHOAN a
              JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
              CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
              OUTER APPLY (SELECT TOP 1 ISNULL(NULLIF(q.MaDuAn, N''), q.TenDuAn) AS Ma
                           FROM (SELECT l.DuAnId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                                 UNION ALL SELECT dd.DuAnId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.NhanSuId = t.Id AND dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) s
                           JOIN dbo.DUAN_QUANLYDUAN q ON q.Id = s.DuAnId) da
              OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = a.Id AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                             AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
              OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = a.Id AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
              WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND lk.CoLam = 1
                AND (dbo.fn_HR_LaLanhDao(t.ChucVuId) = 1
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN nv WHERE nv.NguoiQuanLyId = a.Id AND nv.Id <> a.Id AND ISNULL(nv.IsDeleted, 0) = 0 AND ISNULL(nv.IsActived, 1) = 1))
                AND NOT EXISTS (SELECT 1 FROM @Cty c0 WHERE c0.TkId = a.Id)
                AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())) z
        WHERE NOT (z.Tt = 'CHUA' AND @Ngay < @HomNay);

        -- (2) dự án đang làm: chưa kết thúc, có chấm công trong 7 ngày qua (tính đến ngày xem)
        DECLARE @Tu DATE = DATEADD(DAY, -7, @Ngay);
        DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, PRIMARY KEY (DuAnId, NhanSuId));   -- có điểm danh / chấm công ngày xem
        INSERT @Da
        SELECT DISTINCT x.DuAnId, x.NhanSuId FROM (
            SELECT g.DuAnId, g.NhanSuId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NOT NULL
            UNION ALL SELECT l.DuAnId, l.NhanSuId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NOT NULL
            UNION ALL SELECT dd.DuAnId, dd.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.Ngay = @Ngay AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')
            UNION ALL SELECT c.DuAnId, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c
                      WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay) AND c.NhanSuId IS NOT NULL) x
        WHERE x.DuAnId IS NOT NULL;

        DECLARE @DuAn TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(200), Ten NVARCHAR(1000));
        INSERT @DuAn
        SELECT da.Id, da.MaDuAn, da.TenDuAn
        FROM dbo.DUAN_QUANLYDUAN da
        WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 9)
          AND (EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = da.Id)
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = da.Id AND g.Ngay >= @Tu AND g.Ngay <= @Ngay)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = da.Id AND dd.Ngay >= @Tu AND dd.Ngay <= @Ngay));

        DECLARE @Nl TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(200), Sdt NVARCHAR(50), TenTo NVARCHAR(300), Nhom VARCHAR(5), GioVao VARCHAR(5),
                           GioRa VARCHAR(5), ChoDuyet BIT NOT NULL DEFAULT 0, Nguon VARCHAR(5), CanhBao NVARCHAR(300),   -- 13/12 tối: giờ ra + người đăng ký mới + nguồn
                           PRIMARY KEY (DuAnId, NhanSuId));
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT p.Id, nl.NhanSuId, t.HoTen, t.SoDienThoai, ISNULL(tt.TenTo, pb.TenGoi),   -- DDHN-TO-1612: tổ trong dự án trước, chưa xếp tổ mới hiện phòng ban
              
               CASE WHEN EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId) THEN 'DA'
                    WHEN RTRIM(dd.TrangThai) IN ('V', 'P') THEN 'NGHI' ELSE 'CHUA' END
        FROM @DuAn p
        CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(p.Id, @Ngay) nl
        JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
        OUTER APPLY (SELECT TOP 1 NULLIF(LTRIM(RTRIM(o.TenTo)), N'') AS TenTo FROM dbo.NHANSUCHINHLY c JOIN dbo.CL_DUAN_TO_NGUOI x ON x.NhanSuChinhLyId = c.Id
                     JOIN dbo.CL_DUAN_TO o ON o.Id = x.ToId AND o.DuAnId = p.Id AND ISNULL(o.IsDeleted, 0) = 0
                     WHERE c.DuAnId = p.Id AND c.NhanSuId = nl.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY x.NgaySua DESC) tt
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = p.Id AND dd.Ngay = @Ngay AND dd.NhanSuId = nl.NhanSuId
        WHERE ISNULL(nl.Khoi, '') <> 'CHINHTHUC'
           OR EXISTS (SELECT 1 FROM @Da d WHERE d.DuAnId = p.Id AND d.NhanSuId = nl.NhanSuId);
        -- người có chấm công dự án nhưng không nằm trong nhân lực (thêm nhanh tại chỗ) vẫn tính đã điểm danh
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom)
        SELECT d.DuAnId, d.NhanSuId, t.HoTen, t.SoDienThoai, NULL, 'DA'
        FROM @Da d JOIN @DuAn p ON p.Id = d.DuAnId JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = d.DuAnId AND n.NhanSuId = d.NhanSuId);
        -- 13/12 tối: người đăng ký mới (quét QR, chưa duyệt thành hồ sơ — NhanSuId NULL) vẫn là đã điểm danh; Id = DangKyId
        INSERT @Nl (DuAnId, NhanSuId, HoTen, Sdt, TenTo, Nhom, ChoDuyet)
        SELECT x.DuAnId, x.DangKyId, k.HoTen, k.SDT, NULL, 'DA', 1
        FROM (SELECT g.DuAnId, g.DangKyId FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.Ngay = @Ngay AND g.NhanSuId IS NULL AND g.DangKyId IS NOT NULL
              UNION SELECT l.DuAnId, l.DangKyId FROM dbo.CL_CHAMNHANH_LOG l
                    WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL) x
        JOIN @DuAn p ON p.Id = x.DuAnId
        JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
        WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = x.DuAnId AND (n.NhanSuId = x.DangKyId OR n.NhanSuId = k.NhanSuId));
        -- giờ vào / ra: bản ngày CL_CHAMNHANH_NGAY (đã hậu kiểm) trước, thiếu thì lấy lượt quét VAO / RA
        UPDATE n SET GioVao = COALESCE(CONVERT(VARCHAR(5), g.Vao, 108), CONVERT(VARCHAR(5), l.Vao, 108)),
                     GioRa  = COALESCE(CONVERT(VARCHAR(5), g.Ra, 108), CONVERT(VARCHAR(5), l.Ra, 108)),
                     CanhBao = g.CanhBao,
                     Nguon = CASE WHEN g.Vao IS NOT NULL OR l.Vao IS NOT NULL OR g.Co = 1 THEN 'QR'
                                  WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = n.DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = n.NhanSuId
                                                 AND RTRIM(dd.TrangThai) IN ('CM', 'M', 'NN')) THEN 'QL'
                                  ELSE 'CC' END
        FROM @Nl n
        OUTER APPLY (SELECT MIN(g.GioVao) AS Vao, MAX(g.GioRa) AS Ra, MAX(g.CanhBao) AS CanhBao, CASE WHEN COUNT(*) > 0 THEN 1 ELSE 0 END AS Co
                     FROM dbo.CL_CHAMNHANH_NGAY g
                     WHERE g.DuAnId = n.DuAnId AND g.Ngay = @Ngay AND (g.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND g.DangKyId = n.NhanSuId))) g
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.ThoiGian END) AS Vao, MAX(CASE WHEN l.Loai = 'RA' THEN l.ThoiGian END) AS Ra
                     FROM dbo.CL_CHAMNHANH_LOG l
                     WHERE l.DuAnId = n.DuAnId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                       AND (l.NhanSuId = n.NhanSuId OR (n.ChoDuyet = 1 AND l.DangKyId = n.NhanSuId))) l
        WHERE n.Nhom = 'DA';
        DELETE p FROM @DuAn p WHERE NOT EXISTS (SELECT 1 FROM @Nl n WHERE n.DuAnId = p.Id);   -- dự án không còn nhân lực thời vụ

        DECLARE @HeSoNgay DECIMAL(4, 2), @TenNgayNghi NVARCHAR(200);
        SELECT @HeSoNgay = HeSo, @TenNgayNghi = TenNghi FROM dbo.fn_CC_CongTy_LichNgay(@Ngay);
        -- 13/12: ngày nghỉ theo lịch → ai chấm là «làm ngày nghỉ», không tính đi muộn
        IF ISNULL(@HeSoNgay, 1) = 0 UPDATE @Cty SET Muon = 0, LamNgayNghi = 1 WHERE Nhom = 'DA';
        DECLARE @CtyDa INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'DA'), @CtyChua INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'CHUA'),
                @CtyMay INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'MAY'), @CtyNghi INT = (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'NGHI'),
                @DaDa INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'DA'), @DaChua INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'CHUA'),
                @DaNghi INT = (SELECT COUNT(*) FROM @Nl WHERE Nhom = 'NGHI'), @SoDuAn INT = (SELECT COUNT(*) FROM @DuAn),
                @DuAnChua INT = (SELECT COUNT(DISTINCT DuAnId) FROM @Nl WHERE Nhom = 'CHUA');

        /* ---------- ddhn-nhac: chuông tổng hợp cho ceo + người được uỷ quyền ---------- */
        IF @iLenh = 'ddhn-nhac'
        BEGIN
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_DDHN_NHAC'), '$.Bat')), 1) = 0 RETURN;
            IF @HeSoNgay = 0 AND @DaDa = 0 AND @CtyDa = 0 RETURN;   -- ngày nghỉ theo lịch, không ai đi làm
            DECLARE @CaBd TIME = (SELECT TOP 1 CAST(ThoiGianBatDau AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau),
                    @CaKt TIME = (SELECT TOP 1 CAST(ThoiGianKetThuc AS TIME) FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND ThoiGianBatDau IS NOT NULL ORDER BY ThoiGianBatDau);
            DECLARE @Bay TIME = CAST(GETDATE() AS TIME);
            IF @Bay < DATEADD(MINUTE, 60, ISNULL(@CaBd, '08:00')) OR @Bay > ISNULL(@CaKt, '17:30') RETURN;
            DECLARE @Khoa NVARCHAR(40) = N'DDHN|' + CONVERT(VARCHAR(10), @Ngay, 23);
            DECLARE @TieuDe NVARCHAR(300) = LEFT(N'Điểm danh hôm nay: công ty ' + CAST(@CtyDa AS NVARCHAR(10)) + N'/' + CAST(@CtyDa + @CtyChua + @CtyMay AS NVARCHAR(10))
                                                + N' đã chấm · ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án ' + CAST(@DaDa AS NVARCHAR(10)) + N'/' + CAST(@DaDa + @DaChua AS NVARCHAR(10)) + N' người', 300);
            DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Cập nhật ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' ' + CONVERT(VARCHAR(10), @Ngay, 103)
                                                   + N'. Nhân viên công ty: ' + CAST(@CtyDa AS NVARCHAR(10)) + N' đã chấm, ' + CAST(@CtyChua AS NVARCHAR(10)) + N' chưa chấm'
                                                   + CASE WHEN @CtyMay > 0 THEN N', ' + CAST(@CtyMay AS NVARCHAR(10)) + N' chờ dữ liệu máy chấm công' ELSE N'' END
                                                   + CASE WHEN @CtyNghi > 0 THEN N', ' + CAST(@CtyNghi AS NVARCHAR(10)) + N' nghỉ / có đơn' ELSE N'' END
                                                   + N'. Dự án: ' + CAST(@SoDuAn AS NVARCHAR(10)) + N' dự án đang làm, ' + CAST(@DaDa AS NVARCHAR(10)) + N' người đã điểm danh, '
                                                   + CAST(@DaChua AS NVARCHAR(10)) + N' người chưa' + CASE WHEN @DuAnChua > 0 THEN N' (ở ' + CAST(@DuAnChua AS NVARCHAR(10)) + N' dự án)' ELSE N'' END
                                                   + N'. Bấm để xem ai chưa điểm danh.',
                                                Kieu = 'MOTLAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            DECLARE @Nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @Nhan SELECT DISTINCT x.Id FROM (
                SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                UNION ALL
                SELECT U.NguoiNhanId FROM dbo.fn_HT_UYQUYEN_HieuLuc() U JOIN dbo.TAIKHOAN a ON a.Id = U.NguoiUyQuyenId
                WHERE dbo.fn_HT_LaCeoDonVi(a.UserName) = 1
                  AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))) x;
            -- chuông đã có hôm nay, chưa đọc → cập nhật số mới (không chồng chuông)
            UPDATE b SET TieuDe = @TieuDe, NoiDung = @Nd, MucDo = CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END
            FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN @Nhan r ON r.UserId = b.UserId
            WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn' AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa AND ISNULL(b.DaDoc, 0) = 0 AND ISNULL(b.DaAn, 0) = 0;
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC', @TieuDe, @Nd, N'/Home/Index?sbddhn=1',
                   CASE WHEN @CtyChua + @DaChua > 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), N'he-thong:ddhn', GETDATE()
            FROM @Nhan r
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:ddhn'
                              AND b.NgayNhac >= @Ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa);
            RETURN;
        END

        /* ---------- ddhn-tongquan ---------- */
        /* 14/12 XEMGIO-1412: giờ vào / ra + muộn của từng người chỉ cho người được xem (fn_CC_XemGio_TatCa / fn_CC_XemGio_Ds), còn lại chỉ trạng thái */
        DECLARE @XgTat BIT = dbo.fn_CC_XemGio_TatCa(@u);
        DECLARE @XgTk TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY); DECLARE @XgNs TABLE (NsId UNIQUEIDENTIFIER PRIMARY KEY);
        IF @XgTat = 0
        BEGIN
            DECLARE @XgD TABLE (TkId UNIQUEIDENTIFIER, NsId UNIQUEIDENTIFIER);
            INSERT @XgD SELECT TkId, NsId FROM dbo.fn_CC_XemGio_Ds(@u);
            INSERT @XgTk SELECT DISTINCT TkId FROM @XgD WHERE TkId IS NOT NULL;
            INSERT @XgNs SELECT DISTINCT NsId FROM @XgD WHERE NsId IS NOT NULL;
        END
        /* 15/12/2026 DDHN-SUA-1512 (chủ dự án «trưởng phòng có thể cập nhật được cho các bạn theo thực tế»): cờ CoSua — đúng quy tắc quyền của ctytd-suagio
           (QUYEN-SUAGIO-1512: ceo hoặc chức năng «Chấm công · Sửa giờ của nhân viên»; không tự sửa của mình). Ghi vẫn qua ctytd-suagio, máy chủ kiểm lại. */
        DECLARE @LaCeoSg BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE @SuaAllSg BIT = CASE WHEN @LaCeoSg = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcong_suagiocontroller') & 1 = 1 THEN 1 ELSE 0 END;
        DECLARE @KhoaSg BIT = CASE WHEN @LaCeoSg = 0 AND dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Ngay), MONTH(@Ngay)) = 1 THEN 1
                                   WHEN @SuaAllSg = 0 AND dbo.fn_CC_BangCong_KhoaHan(@Ngay) = 1 THEN 1 ELSE 0 END;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @XgTat AS XemGioTatCa, CONVERT(VARCHAR(16), @Tinh, 120) AS LucTinh, @HeSoNgay AS HeSoNgay, @TenNgayNghi AS TenNgayNghi,
                       @QuanLy AS QuanLy,
                       JSON_QUERY((SELECT @CtyDa + @CtyChua + @CtyMay + @CtyNghi AS Tong, @CtyDa AS Da, @CtyChua AS Chua, @CtyMay AS ChoMay, @CtyNghi AS Nghi,
                                          (SELECT COUNT(*) FROM @Cty WHERE Nhom = 'LICH') AS NgayNghi, (SELECT COUNT(*) FROM @Cty WHERE Muon > 0) AS DiMuon,
                                          (SELECT COUNT(*) FROM @Cty WHERE KhongBb = 1) AS KhongBb, (SELECT COUNT(*) FROM @Cty WHERE LamNgayNghi = 1) AS LamNgayNghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Cty,
                       JSON_QUERY(ISNULL((SELECT CAST(c.TkId AS VARCHAR(36)) AS Id, c.HoTen, ISNULL(c.PhongBan, N'Chưa có phòng ban') AS PhongBan, c.TrangThai, c.Nhom,
                                                 CASE WHEN x.Xg = 1 THEN c.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN c.GioRa END AS GioRa, CASE WHEN x.Xg = 1 THEN c.Muon END AS Muon,
                                                 c.Noi, c.DuAn, c.Sdt, c.KhongBb, c.LamNgayNghi, x.Xg AS XemGio,
                                                 CAST(CASE WHEN @KhoaSg = 0 AND x.Xg = 1 AND ISNULL(c.Noi, '') <> 'DA' AND (c.TkId <> @MeId OR @LaCeoSg = 1)
                                                                AND @SuaAllSg = 1 THEN 1 ELSE 0 END AS BIT) AS CoSua,
                                                 (SELECT COUNT(*) FROM dbo.CC_CONGTY_SUAGIO sg WHERE sg.TaiKhoanId = c.TkId AND sg.Ngay = @Ngay) AS DaSua
                                          FROM @Cty c
                                          CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR c.TkId = @MeId OR EXISTS (SELECT 1 FROM @XgTk g WHERE g.TkId = c.TkId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                          ORDER BY CASE Nhom WHEN 'CHUA' THEN 0 WHEN 'MAY' THEN 1 WHEN 'NGHI' THEN 2 WHEN 'DA' THEN 3 ELSE 4 END, PhongBan, HoTen FOR JSON PATH), N'[]')) AS CtyDs,
                       JSON_QUERY((SELECT @SoDuAn AS SoDuAn, @DuAnChua AS DuAnChua, @DaDa + @DaChua + @DaNghi AS Tong, @DaDa AS Da, @DaChua AS Chua, @DaNghi AS Nghi
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DuAnThe,
                       JSON_QUERY(ISNULL((SELECT CAST(p.Id AS VARCHAR(36)) AS Id, p.Ma, p.Ten,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id) AS NhanLuc,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA') AS Da,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') AS Chua,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'NGHI') AS Nghi,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'DA' AND n.GioVao IS NOT NULL AND n.GioRa IS NULL) AS ChuaRa,
                                                 (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.ChoDuyet = 1) AS ChoDuyet,
                                                 (SELECT ch.Chuoi FROM dbo.fn_CL_DIEM_ChuoiNgay(p.Id, @Ngay) ch) AS ChuoiNgay,   -- DONGVIEN-1612
                                                 -- 13/12 tối (bản 2): người quản lý chấm công dự án còn hiệu lực ngày xem (★ = người phụ trách chính, Cap > 0 = uỷ quyền)
                                                 JSON_QUERY(ISNULL((SELECT t.HoTen, t.SoDienThoai AS Sdt,
                                                                           CAST(MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) AS BIT) AS Chinh,
                                                                           CAST(MIN(CASE WHEN ISNULL(q.Cap, 0) > 0 THEN 1 ELSE 0 END) AS BIT) AS UyQuyen
                                                                    FROM dbo.CL_CHAMNHANH_QUANLY q
                                                                    JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                                                    LEFT JOIN dbo.CL_DUAN_CC_CHINH c ON c.DuAnId = p.Id
                                                                         AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId AND tk.NhanSuId = q.NhanSuId)
                                                                    WHERE q.DuAnId = p.Id AND q.TrangThai = 1
                                                                      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @Ngay) = 1)
                                                                    GROUP BY t.Id, t.HoTen, t.SoDienThoai
                                                                    ORDER BY MAX(CASE WHEN c.DuAnId IS NOT NULL THEN 1 ELSE 0 END) DESC, MIN(ISNULL(q.Cap, 0)), t.HoTen FOR JSON PATH), N'[]')) AS QuanLy,
                                                 JSON_QUERY(ISNULL((SELECT CAST(n.NhanSuId AS VARCHAR(36)) AS Id, n.HoTen, n.Sdt, n.TenTo, n.Nhom,
                                                                           CASE WHEN x.Xg = 1 THEN n.GioVao END AS GioVao, CASE WHEN x.Xg = 1 THEN n.GioRa END AS GioRa,
                                                                           n.ChoDuyet, n.Nguon, CASE WHEN x.Xg = 1 THEN n.CanhBao END AS CanhBao, x.Xg AS XemGio
                                                                    FROM @Nl n
                                                                    CROSS APPLY (SELECT CAST(CASE WHEN @XgTat = 1 OR EXISTS (SELECT 1 FROM @XgNs g WHERE g.NsId = n.NhanSuId) THEN 1 ELSE 0 END AS BIT) AS Xg) x
                                                                    WHERE n.DuAnId = p.Id
                                                                    ORDER BY CASE n.Nhom WHEN 'CHUA' THEN 0 WHEN 'NGHI' THEN 1 ELSE 2 END, n.TenTo, n.HoTen FOR JSON PATH), N'[]')) AS Ds
                                          FROM @DuAn p
                                          ORDER BY (SELECT COUNT(*) FROM @Nl n WHERE n.DuAnId = p.Id AND n.Nhom = 'CHUA') DESC, p.Ma FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- UỶ QUYỀN XEM (ceo; admin thay mặt ceo) — ghi vào bảng uỷ quyền sẵn có ---------- */
    IF @iLenh IN ('ddhn-uq-ds', 'ddhn-uq-tim', 'ddhn-uq-luu', 'ddhn-uq-thuhoi')
    BEGIN
        IF @QuanLy = 0 OR @MeId IS NULL THROW 51963, N'Chỉ ceo (hoặc admin thay mặt ceo) uỷ quyền xem «Điểm danh hôm nay».', 1;
        IF @CeoId IS NULL THROW 51964, N'Không tìm thấy tài khoản ceo đang hoạt động.', 1;

        IF @iLenh = 'ddhn-uq-tim'
        BEGIN
            DECLARE @q NVARCHAR(200) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            SELECT ISNULL((SELECT TOP 20 CAST(a.Id AS VARCHAR(36)) AS Id, a.UserName, LTRIM(RTRIM(CONCAT(a.HoLot, N' ', a.Ten))) AS HoTen
                           FROM dbo.TAIKHOAN a
                           WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> @CeoId
                             AND (@q = N'' OR a.UserName LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI
                                  OR CONCAT(a.HoLot, N' ', a.Ten) LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                           ORDER BY a.Ten, a.HoLot FOR JSON PATH), N'[]') AS Json;
            RETURN;
        END

        IF @iLenh = 'ddhn-uq-luu'
        BEGIN
            DECLARE @Nhan1 UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NguoiNhanId'));
            DECLARE @TuN DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), @HomNay), @DenN DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@j, '$.DenNgay'), ''));
            DECLARE @LyDo NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            IF @Nhan1 IS NULL OR @Nhan1 = @CeoId THROW 51965, N'Chọn người được xem (khác ceo).', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Nhan1 AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) THROW 51966, N'Tài khoản không tồn tại hoặc đã bị khoá.', 1;
            IF @DenN IS NOT NULL AND @DenN < @TuN THROW 51967, N'Đến ngày phải sau hoặc bằng từ ngày.', 1;
            IF @DenN IS NOT NULL AND @DenN < @HomNay THROW 51968, N'Đến ngày đã qua.', 1;
            IF @LyDo IS NULL THROW 51969, N'Nhập lý do uỷ quyền.', 1;
            IF EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN U JOIN dbo.HT_UYQUYEN_PHAMVI P ON P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay'
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.NguoiNhanId = @Nhan1 AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.DenNgay IS NULL OR U.DenNgay >= @HomNay))
                THROW 51970, N'Người này đang được uỷ quyền xem — thu hồi bản cũ trước khi cấp lại.', 1;
            DECLARE @IdM UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            INSERT dbo.HT_UYQUYEN (Id, NguoiUyQuyenId, NguoiNhanId, ToanBo, ChoLamThay, TuNgay, DenNgay, LyDo, TrangThai, NguoiTao, NgayTao)
            VALUES (@IdM, @CeoId, @Nhan1, 0, 0, @TuN, @DenN, @LyDo, 1, @u, GETDATE());
            INSERT dbo.HT_UYQUYEN_PHAMVI (UyQuyenId, ControllerName, IsXem) VALUES (@IdM, 'diemdanhhomnay', 1);
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdM, N'TAO', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdM));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @Nhan1, N'NHAC',
                    LEFT(N'Bạn được uỷ quyền xem «Điểm danh hôm nay» (công ty + dự án) từ ' + CONVERT(NVARCHAR(10), @TuN, 103)
                         + CASE WHEN @DenN IS NULL THEN N', vĩnh viễn' ELSE N' đến ' + CONVERT(NVARCHAR(10), @DenN, 103) END, 300),
                    (SELECT Nd = @LyDo, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdM AS VARCHAR(36))), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/Home/Index?sbddhn=1', 'info', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        IF @iLenh = 'ddhn-uq-thuhoi'
        BEGIN
            DECLARE @IdT UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NhanT UNIQUEIDENTIFIER;
            DECLARE @LyDoT NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SELECT @NhanT = U.NguoiNhanId FROM dbo.HT_UYQUYEN U
            WHERE U.Id = @IdT AND U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
              AND EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay');
            IF @NhanT IS NULL THROW 51971, N'Uỷ quyền không còn hiệu lực hoặc không phải uỷ quyền «Điểm danh hôm nay».', 1;
            BEGIN TRAN;
            UPDATE dbo.HT_UYQUYEN SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = @LyDoT WHERE Id = @IdT;
            INSERT dbo.HT_UYQUYEN_LICHSU (UyQuyenId, HanhDong, NguoiThucHienId, NguoiThucHien, NoiDung)
            VALUES (@IdT, N'THUHOI', @MeId, @u, dbo.fn_HT_UYQUYEN_AnhChup(@IdT));
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @NhanT, N'NHAC', N'Đã thu hồi uỷ quyền xem «Điểm danh hôm nay»',
                    (SELECT Nd = @LyDoT, Kieu = 'MOTLAN', Khoa = CONCAT('UYQUYEN|', CAST(@IdT AS VARCHAR(36)), '|THUHOI'), Gui = @u FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                    N'/TaiKhoan/UyQuyen?tab=nhan', 'warn', 0, 0, GETDATE(), @u, GETDATE());
            COMMIT;
            SET @iLenh = 'ddhn-uq-ds';
        END

        -- ddhn-uq-ds: người đang xem được = uỷ quyền riêng 'diemdanhhomnay' + uỷ quyền toàn bộ của ceo (thu hồi toàn bộ ở màn Uỷ quyền)
        SELECT ISNULL((SELECT CAST(U.Id AS VARCHAR(36)) AS Id, CAST(U.NguoiNhanId AS VARCHAR(36)) AS NguoiNhanId, B.UserName,
                              LTRIM(RTRIM(CONCAT(B.HoLot, N' ', B.Ten))) AS HoTen, U.ToanBo, CONVERT(VARCHAR(10), U.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), U.DenNgay, 23) AS DenNgay,
                              U.LyDo, U.NguoiTao, CONVERT(VARCHAR(16), U.NgayTao, 120) AS NgayTao,
                              CASE WHEN U.TuNgay > @HomNay THEN 'CHUA' WHEN U.DenNgay IS NOT NULL AND U.DenNgay < @HomNay THEN 'HETHAN'
                                   WHEN B.IsActived = 0 OR B.IsDeleted = 1 THEN 'KHOA' ELSE 'HIEULUC' END AS TinhTrang
                       FROM dbo.HT_UYQUYEN U JOIN dbo.TAIKHOAN B ON B.Id = U.NguoiNhanId
                       WHERE U.NguoiUyQuyenId = @CeoId AND U.IsDeleted = 0 AND U.TrangThai = 1
                         AND (U.ToanBo = 1 OR EXISTS (SELECT 1 FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id AND P.ControllerName = 'diemdanhhomnay' AND P.IsXem = 1))
                       ORDER BY U.ToanBo, U.NgayTao DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    ;THROW 51972, N'Lệnh không hợp lệ.', 1;
END

GO

CREATE OR ALTER   PROCEDURE dbo.sp_CL_CHAMCONG_MOI
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END, @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 52201, N'Vui lòng đăng nhập bằng tài khoản.', 1;

    /* ---------- duan: dự án được vào, dự án có việc mới nhất lên đầu ---------- */
    IF @iLenh = 'duan'
    BEGIN
        IF ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhly_sanluongmoicontroller'), 0) & 1 = 0 AND dbo.fn_HT_LaCeoDonVi(@u) = 0 AND dbo.fn_HT_QuyenRieng_MienTru(@u) = 0
            THROW 52202, N'Bạn chưa được cấp quyền xem chấm công sản lượng.', 1;
        DECLARE @d TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @d SELECT q.DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) q WHERE q.Quyen & 1 = 1;
        SELECT ISNULL((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, n.So AS SoNguoi, CONVERT(VARCHAR(10), m.Ngay, 23) AS NgayCuoi
            FROM dbo.DUAN_QUANLYDUAN d JOIN @d q ON q.Id = d.Id
            JOIN (SELECT x.DuAnId, COUNT(DISTINCT x.NhanSuId) AS So FROM dbo.NHANSUCHINHLY x WHERE ISNULL(x.IsDeleted, 0) = 0 GROUP BY x.DuAnId) n ON n.DuAnId = d.Id
            LEFT JOIN (SELECT c.DuAnId, MAX(ISNULL(v.NgaySua, v.NgayTao)) AS Luc, MAX(CAST(c.NgayChamCong AS DATE)) AS Ngay
                       FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                       WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong > DATEADD(DAY, -62, @HomNay) AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay) GROUP BY c.DuAnId) m ON m.DuAnId = d.Id
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9)
            ORDER BY m.Luc DESC, d.MaDuAn FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId')), @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @DuAnId IS NULL THROW 52203, N'Chọn dự án.', 1;
    DECLARE @Xem BIT, @Cham BIT, @Sua BIT, @Duyet BIT, @Tien BIT;
    SELECT @Xem = Xem, @Cham = Cham, @Sua = Sua, @Duyet = Duyet, @Tien = Tien FROM dbo.fn_CL_CCMOI_Quyen(@u, @DuAnId);
    IF ISNULL(@Xem, 0) = 0 THROW 52204, N'Bạn chưa được giao chấm công dự án này.', 1;

    /* Tháng khoá: duyệt cuối · sổ BM12 đã chốt · đã chốt bảng tiền công · tháng trước đã có danh sách chi trả (từ ngày 10 tháng sau) → màn mới không ghi. */
    DECLARE @Th DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Khoa NVARCHAR(300);
    SET @Khoa = CASE
        WHEN @Ngay > @HomNay THEN N'Chưa tới ngày này nên chưa chấm được.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = @Th AND h.TrangThai = 1) THEN N'Tháng này đã duyệt cuối. Cần huỷ duyệt cuối trước khi sửa.'
        WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Th AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN N'Sổ chấm công tháng này đã chốt.'
        WHEN EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY b WHERE b.DuAnId = @DuAnId AND b.Thang >= @Th AND b.Thang < DATEADD(MONTH, 1, @Th)) THEN N'Tháng này đã chốt bảng tiền công.'
        WHEN @HomNay >= DATEADD(DAY, 9, DATEADD(MONTH, 1, @Th))
             AND EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA t WHERE t.DuAnId = @DuAnId AND t.Nam = YEAR(@Th) AND t.Thang = MONTH(@Th) AND t.IsDeleted = 0) THEN N'Tháng này đã chi trả.'
        END;

    IF @iLenh = 'quyen'
    BEGIN
        SELECT (SELECT @Cham AS Cham, @Sua AS Sua, @Duyet AS Duyet, @Tien AS Tien, @Khoa AS Khoa, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay,
            JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), c.Ngay, 23) AS Ngay, COUNT(DISTINCT c.NhanSuId) AS So
                FROM (SELECT CAST(c.NgayChamCong AS DATE) AS Ngay, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                      WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= DATEADD(DAY, -6, @HomNay) AND c.NgayChamCong < DATEADD(DAY, 1, @HomNay)
                        AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0) c GROUP BY c.Ngay FOR JSON PATH), N'[]')) AS Ngay7
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END

    /* ---------- ls: lịch sử sửa của một người trong ngày ---------- */
    IF @iLenh = 'ls'
    BEGIN
        DECLARE @ns UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        SELECT ISNULL((SELECT TOP 60 CONVERT(VARCHAR(19), s.ThoiGian, 126) AS Luc, CAST(v.CongViecId AS VARCHAR(36)) AS V, cv.TenGoi AS Viec, s.Truong, s.Cu, s.Moi, s.Nguon, s.LyDo,
                   COALESCE(n.HoTen, CASE WHEN s.Nguoi LIKE N'tukhai:%' THEN N'Người lao động tự khai' ELSE s.Nguoi END) AS Nguoi
            FROM dbo.CL_CHAMCONG_O_LS s JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = s.DongId JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId
            LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
            LEFT JOIN dbo.TAIKHOAN a ON a.UserName = s.Nguoi AND ISNULL(a.IsDeleted, 0) = 0 LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = a.NhanSuId
            WHERE c.DuAnId = @DuAnId AND c.NhanSuId = @ns AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
              AND s.Truong IN ('TGian', 'OT_TGian', 'KLuong', 'OT_KLuong')
            ORDER BY s.ThoiGian DESC, s.Id DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    /* ---------- kiem-*: chặn trước khi ghi (BE gọi ngay trước thủ tục ghi sẵn có) ---------- */
    IF @iLenh = 'kiem-duyet' BEGIN IF @Duyet = 0 THROW 52205, N'Bạn chưa có quyền duyệt chấm công dự án này.', 1; SELECT N'{"Ok":1}' AS Json; RETURN; END
    IF @iLenh IN ('kiem-ghi', 'kiem-dd')
    BEGIN
        IF @Cham = 0 THROW 52206, N'Bạn chỉ có quyền xem chấm công dự án này.', 1;
        IF @Khoa IS NOT NULL THROW 52207, @Khoa, 1;
        DECLARE @nguoiKhac NVARCHAR(1000);
        IF @iLenh = 'kiem-ghi'
        BEGIN
            IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Dong') WITH (Ngay DATE '$.Ngay') x WHERE x.Ngay IS NULL OR x.Ngay <> @Ngay) THROW 52208, N'Mỗi lần lưu chỉ gồm một ngày.', 1;
            IF @Sua = 0
                SELECT @nguoiKhac = STRING_AGG(z.Ten, N', ') FROM (SELECT DISTINCT TOP 8 t.HoTen AS Ten
                    FROM OPENJSON(@j, '$.Dong') WITH (N UNIQUEIDENTIFIER '$.NhanSuId', V UNIQUEIDENTIFIER '$.CongViecId', a FLOAT '$.TGian', b FLOAT '$.OT_TGian', c FLOAT '$.KLuong', e FLOAT '$.OT_KLuong') x
                    JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = @DuAnId AND h.NhanSuId = x.N AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
                    JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND v.CongViecId = x.V AND ISNULL(v.IsDeleted, 0) = 0
                    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                    WHERE ISNULL(v.NguoiSua, ISNULL(v.NguoiTao, N'')) <> @u AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0
                      AND (ISNULL(v.TGian, 0) <> ISNULL(x.a, 0) OR ISNULL(v.OT_TGian, 0) <> ISNULL(x.b, 0) OR ISNULL(v.KLuong, 0) <> ISNULL(x.c, 0) OR ISNULL(v.OT_KLuong, 0) <> ISNULL(x.e, 0))) z;
        END
        ELSE IF @Sua = 0
            SELECT @nguoiKhac = STRING_AGG(z.Ten, N', ') FROM (SELECT DISTINCT TOP 8 t.HoTen AS Ten
                FROM OPENJSON(@j, '$.Ds') WITH (N UNIQUEIDENTIFIER '$.Id', TT VARCHAR(5) '$.TT') x
                JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = x.N LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                WHERE ISNULL(o.NguoiCham, N'') <> @u AND RTRIM(o.TrangThai) <> x.TT
                UNION   -- vắng / phép / xoá đưa giờ về 0 → giờ người khác nhập cũng tính là sửa số của họ
                SELECT t.HoTen FROM OPENJSON(@j, '$.Ds') WITH (N UNIQUEIDENTIFIER '$.Id', TT VARCHAR(5) '$.TT') x
                JOIN dbo.CHAMCONGNHANSUCHINHLY h ON h.DuAnId = @DuAnId AND h.NhanSuId = x.N AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Ngay AND h.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))
                JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = h.Id AND ISNULL(v.IsDeleted, 0) = 0
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.N
                WHERE x.TT IN ('V', 'P', 'X') AND ISNULL(v.NguoiSua, ISNULL(v.NguoiTao, N'')) <> @u AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) z;
        IF @nguoiKhac IS NOT NULL
        BEGIN
            DECLARE @ml NVARCHAR(1300) = N'Số này do người khác nhập, bạn chưa có quyền sửa: ' + @nguoiKhac + N'.';
            THROW 52209, @ml, 1;
        END
        SELECT N'{"Ok":1}' AS Json; RETURN;
    END;
    THROW 52299, N'Lệnh không hợp lệ.', 1;
END

GO

CREATE OR ALTER    PROCEDURE dbo.sp_CL_CHAMNHANH_NhacThieuBuoi
    @iBayGio DATETIME = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL      -- thử một dự án
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(TRY_CAST(JSON_VALUE((SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CL_NHAC_THIEUBUOI'), '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE), @phut INT = DATEPART(HOUR, @bg) * 60 + DATEPART(MINUTE, @bg);
    DECLARE @buoi CHAR(1) = CASE WHEN @phut >= 600 AND @phut < 810 THEN 'S' WHEN @phut >= 900 AND @phut < 1200 THEN 'C' END;
    IF @buoi IS NULL RETURN;
    DECLARE @tenBuoi NVARCHAR(10) = CASE @buoi WHEN 'S' THEN N'sáng' ELSE N'chiều' END;

    /* người đã chấm hôm nay theo dự án */
    SELECT DISTINCT DuAnId, NhanSuId INTO #da FROM (
        SELECT n.DuAnId, n.NhanSuId FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.Ngay = @ngay AND n.NhanSuId IS NOT NULL
        UNION ALL
        SELECT c.DuAnId, c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ngay AND c.NgayChamCong < DATEADD(DAY, 1, @ngay) AND c.NhanSuId IS NOT NULL) x
    WHERE (@iDuAnId IS NULL OR x.DuAnId = @iDuAnId);

    /* dự án hôm nay đang làm */
    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId INTO #duan
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 9)
      AND EXISTS (SELECT 1 FROM #da d WHERE d.DuAnId = da.Id);

    /* người lao động chưa chấm */
    SELECT d.DuAnId, l.NhanSuId, t.HoTen INTO #thieu
    FROM #duan d CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(d.DuAnId, @ngay) l
    JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
    WHERE ISNULL(l.Khoi, '') <> 'CHINHTHUC'
      AND NOT EXISTS (SELECT 1 FROM #da x WHERE x.DuAnId = d.DuAnId AND x.NhanSuId = l.NhanSuId);
    IF NOT EXISTS (SELECT 1 FROM #thieu) RETURN;

    /* người nhận: chủ trì + quản lý chấm công dự án còn hiệu lực */
    SELECT DISTINCT r.DuAnId, r.UserId INTO #den FROM (
        SELECT d.DuAnId, d.NguoiChuTriId UserId FROM #duan d JOIN dbo.TAIKHOAN a ON a.Id = d.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        UNION ALL
        SELECT q.DuAnId, a.Id FROM dbo.CL_CHAMNHANH_QUANLY q
        JOIN #duan d ON d.DuAnId = q.DuAnId
        JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        WHERE q.TrangThai = 1 AND ISNULL(q.HieuLucTu, '1900-01-01') <= @bg AND ISNULL(q.HetHan, '9999-12-31') >= @ngay) r
    WHERE EXISTS (SELECT 1 FROM #thieu t WHERE t.DuAnId = r.DuAnId);
    INSERT #den SELECT DISTINCT t.DuAnId, (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0)
    FROM #thieu t WHERE NOT EXISTS (SELECT 1 FROM #den x WHERE x.DuAnId = t.DuAnId);

    /* nội dung theo dự án */
    SELECT d.DuAnId, d.MaDuAn,
           Khoa = N'NHACBUOI|' + CAST(d.DuAnId AS VARCHAR(36)) + N'|' + CONVERT(VARCHAR(8), @ngay, 112) + N'|' + @buoi,
           SoThieu = (SELECT COUNT(*) FROM #thieu t WHERE t.DuAnId = d.DuAnId),
           SoDa = (SELECT COUNT(*) FROM #da x WHERE x.DuAnId = d.DuAnId),
           Ten = (SELECT STRING_AGG(CAST(z.HoTen AS NVARCHAR(MAX)), N', ') FROM (SELECT TOP 8 t.HoTen FROM #thieu t WHERE t.DuAnId = d.DuAnId ORDER BY t.HoTen) z)
    INTO #nd FROM #duan d WHERE EXISTS (SELECT 1 FROM #thieu t WHERE t.DuAnId = d.DuAnId);

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', r.UserId, 'NHAC',
           LEFT(N'Buổi ' + @tenBuoi + N': ' + CAST(n.SoThieu AS NVARCHAR(10)) + N' người lao động chưa chấm công · ' + ISNULL(n.MaDuAn, N''), 300),
           (SELECT Nd = N'Dự án ' + ISNULL(n.MaDuAn, N'') + N' hôm nay ' + CONVERT(VARCHAR(10), @ngay, 103) + N': đã chấm ' + CAST(n.SoDa AS NVARCHAR(10))
                        + N' người, còn ' + CAST(n.SoThieu AS NVARCHAR(10)) + N' người chưa chấm công: ' + ISNULL(n.Ten, N'')
                        + CASE WHEN n.SoThieu > 8 THEN N'… (+' + CAST(n.SoThieu - 8 AS NVARCHAR(10)) + N')' ELSE N'' END
                        + N'. Nhắc người lao động chấm công hoặc điểm danh / ghi công giúp nếu họ có đi làm.',
                   Kieu = 'MOTLAN', Khoa = n.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ChamCongChinhLy?chamnhanh=1&duAnId=' + LOWER(CAST(n.DuAnId AS VARCHAR(36))),
           CASE WHEN @buoi = 'C' THEN 'bad' ELSE 'warn' END, 0, 0, @bg, N'he-thong:nhac-buoi', GETDATE()
    FROM #nd n JOIN #den r ON r.DuAnId = n.DuAnId
    WHERE r.UserId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = r.UserId AND b.LoaiNhac = 'NHAC'
                      AND b.NguoiTao = N'he-thong:nhac-buoi' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = n.Khoa);
    SELECT @@ROWCOUNT AS SoChuong;
END

GO

CREATE OR ALTER   PROCEDURE dbo.sp_CL_PHANVIEC_NHOM
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    /* 16/12/2026 — phạm vi việc theo nhóm của dự án. Xem đầu tệp DOCUMENTS/ChamCong/PhanViecNhom/phanviec_theonhom_16-12.sql.
       Quyền màn do BE xét (Nhân lực dự án: xem = Xem, ghi = Thêm); SP xét phạm vi dự án như sp_CL_NHANLUC. */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    IF @u IS NULL THROW 52101, N'Vui lòng đăng nhập.', 1;
    DECLARE @ChiPc BIT = dbo.fn_CL_PhamViChiPhanCong(@u);

    /* ---------- dự án để chọn: cả dự án chưa có người (bước đưa người vào) ---------- */
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @d TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(MAX), SoNguoi INT);
        INSERT @d
        SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(n.So, 0)
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN (SELECT x.DuAnId, COUNT(DISTINCT x.NhanSuId) So FROM dbo.NHANSUCHINHLY x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 WHERE x.IsDeleted = 0 GROUP BY x.DuAnId) n ON n.DuAnId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (n.So > 0 OR NOT (ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (d.TrangThaiDuAnId IS NULL AND ISNULL(d.IsActived, 1) = 0)));
        IF @ChiPc = 1
        BEGIN   -- phần chung của quyền chỉ tính một lần (như fn_CL_SL_Quyen, không lặp theo từng dự án)
            DECLARE @nNs UNIQUEIDENTIFIER, @nCeo INT, @nLd INT;
            SELECT @nNs = n.NhanSuId, @nCeo = n.Ceo, @nLd = n.LanhDao FROM dbo.fn_CL_SL_QuyenNen(@u) n;
            DELETE x FROM @d x WHERE ISNULL((SELECT t.Quyen FROM dbo.fn_CL_SL_QuyenTinh(@nNs, x.Id, @nCeo, @nLd) t), 0) & 1 = 0;
        END
        SELECT ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, MaDuAn, TenDuAn, SoNguoi FROM @d ORDER BY CASE WHEN SoNguoi > 0 THEN 0 ELSE 1 END, MaDuAn FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END

    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 52102, N'Chọn dự án.', 1;
    DECLARE @Ghi BIT = CASE WHEN @iLenh IN ('nhom-luu', 'viec-luu', 'phuchoi') THEN 1 ELSE 0 END;
    IF @ChiPc = 1 AND ISNULL((SELECT x.Quyen FROM dbo.fn_CL_SL_Quyen(@u, @DuAnId) x), 0) & CASE WHEN @Ghi = 1 THEN 2 ELSE 1 END = 0
        THROW 52103, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;

    /* ---------- nhóm + việc của dự án ---------- */
    IF @iLenh = 'xem'
    BEGIN
        DECLARE @Nguon VARCHAR(5) = '';
        DECLARE @chon TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @chon SELECT p.RefId FROM dbo.CL_DUAN_PHAMVIVIEC p JOIN dbo.DM_LOAIDUAN l ON l.Id = p.RefId AND ISNULL(l.IsDeleted, 0) = 0 WHERE p.DuAnId = @DuAnId AND p.Loai = 'NHOM';
        IF @@ROWCOUNT > 0 SET @Nguon = 'RIENG';
        ELSE
        BEGIN
            INSERT @chon
            SELECT DISTINCT l.Id
            FROM dbo.DUAN_QUANLYDUAN_THONGTINTHEM t CROSS APPLY STRING_SPLIT(ISNULL(t.DichVu, N''), N',') s
            CROSS APPLY (SELECT UPPER(LTRIM(RTRIM(s.value))) AS m) k
            JOIN dbo.DM_LOAIDUAN l ON ISNULL(l.IsDeleted, 0) = 0
                 AND UPPER(LTRIM(RTRIM(l.Ma))) = CASE k.m WHEN N'PHANMEM' THEN N'PM' WHEN N'CHINHLY' THEN N'CL' WHEN N'PHANCUNG' THEN N'PC' WHEN N'SOHOA' THEN N'SH' WHEN N'TUVAN' THEN N'TV' WHEN N'TRIENKHAI' THEN N'TK' ELSE k.m END
            WHERE t.DuAnId = @DuAnId AND k.m <> N'';
            IF @@ROWCOUNT > 0 SET @Nguon = 'DUAN';
        END
        -- việc dự án đang dùng: đã giao hoặc đã có chấm công (luôn phải hiện, dù ngoài nhóm)
        DECLARE @dung TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Cong BIT);
        DECLARE @cong TABLE (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, PRIMARY KEY (NhanSuId, CongViecId));
        INSERT @cong
        SELECT DISTINCT c.NhanSuId, v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL AND v.CongViecId IS NOT NULL;
        INSERT @dung
        SELECT x.CongViecId, MAX(x.Cong) FROM (
            SELECT CongViecId, 1 AS Cong FROM @cong
            UNION ALL
            SELECT v.CongViecId, 0 FROM dbo.NHANSUCHINHLY n JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0
            WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND v.CongViecId IS NOT NULL) x GROUP BY x.CongViecId;

        SELECT (SELECT d.MaDuAn, d.TenDuAn, @Nguon AS NguonNhom,
            JSON_QUERY(ISNULL((SELECT CAST(l.Id AS VARCHAR(36)) AS Id, UPPER(LTRIM(RTRIM(l.Ma))) AS Ma, l.TenGoi, CAST(CASE WHEN c.Id IS NULL THEN 0 ELSE 1 END AS BIT) AS Chon,
                        (SELECT COUNT(*) FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN dbo.DM_CONGVIEC v ON v.Id = m.CongViecId AND v.IsDeleted = 0 WHERE m.LoaiDuAnId = l.Id AND ISNULL(v.Ma, N'') NOT LIKE N'cp-%') AS SoViec,
                        (SELECT COUNT(*) FROM dbo.DM_LOAIDUAN_CONGVIEC m JOIN @dung g ON g.CongViecId = m.CongViecId WHERE m.LoaiDuAnId = l.Id) AS DangDung
                    FROM dbo.DM_LOAIDUAN l LEFT JOIN @chon c ON c.Id = l.Id WHERE ISNULL(l.IsDeleted, 0) = 0 AND (ISNULL(l.IsActived, 1) = 1 OR c.Id IS NOT NULL)
                    ORDER BY l.TenGoi FOR JSON PATH), N'[]')) AS Nhom,
            JSON_QUERY(ISNULL((SELECT CAST(m.CongViecId AS VARCHAR(36)) AS CongViecId, CAST(m.LoaiDuAnId AS VARCHAR(36)) AS NhomId FROM dbo.DM_LOAIDUAN_CONGVIEC m
                    JOIN dbo.DM_LOAIDUAN l ON l.Id = m.LoaiDuAnId AND ISNULL(l.IsDeleted, 0) = 0 ORDER BY m.ThuTu FOR JSON PATH), N'[]')) AS ViecNhom,
            JSON_QUERY(ISNULL((SELECT CAST(p.RefId AS VARCHAR(36)) AS Id FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = @DuAnId AND p.Loai = 'VIEC' FOR JSON PATH), N'[]')) AS PhatSinh,
            JSON_QUERY(ISNULL((SELECT CAST(g.CongViecId AS VARCHAR(36)) AS Id, g.Cong FROM @dung g FOR JSON PATH), N'[]')) AS DangDung,
            JSON_QUERY(ISNULL((SELECT CAST(g.NhanSuId AS VARCHAR(36)) AS NhanSuId, CAST(g.CongViecId AS VARCHAR(36)) AS CongViecId FROM @cong g FOR JSON PATH), N'[]')) AS DaCong
            FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- lưu: nhom-luu {Ds:[]} thay cả tập nhóm · viec-luu {Them:[], Bo:[]} việc phát sinh. Ds rỗng ở nhom-luu = dùng lại ô «Dịch vụ / Hạng mục chính» của dự án ---------- */
    IF @iLenh IN ('nhom-luu', 'viec-luu', 'phuchoi')
    BEGIN
        DECLARE @Loai VARCHAR(5) = CASE @iLenh WHEN 'nhom-luu' THEN 'NHOM' WHEN 'viec-luu' THEN 'VIEC' END, @Ds NVARCHAR(MAX) = ISNULL(JSON_QUERY(@j, '$.Ds'), N'[]'), @LsId BIGINT = NULL;
        DECLARE @moi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        BEGIN TRAN;
        -- khoá theo dự án: hai người lưu cùng lúc thì lần lượt
        DECLARE @khoa NVARCHAR(100) = N'CL_PHAMVIVIEC_' + CAST(@DuAnId AS NVARCHAR(36)), @rk INT;
        EXEC @rk = sp_getapplock @Resource = @khoa, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
        IF @rk < 0 THROW 52110, N'Dự án đang được người khác lưu — thử lại.', 1;
        IF @iLenh = 'phuchoi'
        BEGIN
            SET @LsId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id'));
            SELECT @Loai = Loai, @Ds = ISNULL(Cu, N'[]') FROM dbo.CL_DUAN_PHAMVIVIEC_LS WHERE Id = @LsId AND DuAnId = @DuAnId AND DaPhucHoi = 0;
            IF @Loai IS NULL THROW 52111, N'Không tìm thấy lần đổi này hoặc đã phục hồi.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_PHAMVIVIEC_LS WHERE DuAnId = @DuAnId AND Loai = @Loai AND Id > @LsId AND DaPhucHoi = 0)
                THROW 52112, N'Đã có lần đổi sau — phục hồi lần sau trước.', 1;
        END
        IF @iLenh = 'viec-luu'   -- việc phát sinh: thêm / bớt từng việc trên tập ĐANG CÓ (trong khoá) → hai người cùng thêm không đè nhau
            INSERT @moi
            SELECT x.Id FROM (SELECT RefId AS Id FROM dbo.CL_DUAN_PHAMVIVIEC WHERE DuAnId = @DuAnId AND Loai = 'VIEC'
                              UNION SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.Them')) x
            WHERE x.Id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Bo') b WHERE TRY_CONVERT(UNIQUEIDENTIFIER, b.value) = x.Id)
              AND (EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = x.Id AND c.IsDeleted = 0) OR EXISTS (SELECT 1 FROM OPENJSON(@j, '$.Them') t WHERE TRY_CONVERT(UNIQUEIDENTIFIER, t.value) = x.Id));
        ELSE
            INSERT @moi SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@Ds) WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        IF @iLenh = 'nhom-luu' AND (SELECT COUNT(*) FROM OPENJSON(@Ds)) <> (SELECT COUNT(*) FROM @moi) THROW 52113, N'Danh sách gửi lên không hợp lệ.', 1;
        IF @iLenh = 'phuchoi'   -- mục đã xoá khỏi danh mục từ lần đó đến nay thì bỏ qua
            DELETE m FROM @moi m WHERE (@Loai = 'NHOM' AND NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN l WHERE l.Id = m.Id AND ISNULL(l.IsDeleted, 0) = 0))
                                    OR (@Loai = 'VIEC' AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = m.Id AND c.IsDeleted = 0));
        IF @Loai = 'NHOM' AND EXISTS (SELECT 1 FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN l WHERE l.Id = m.Id AND ISNULL(l.IsDeleted, 0) = 0)) THROW 52114, N'Có nhóm việc không còn trong danh mục.', 1;
        IF @Loai = 'VIEC' AND EXISTS (SELECT 1 FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = m.Id AND c.IsDeleted = 0)) THROW 52115, N'Có công việc không còn trong danh mục.', 1;
        DECLARE @Cu NVARCHAR(MAX) = (SELECT N'[' + ISNULL(STRING_AGG(CAST(N'"' + CAST(RefId AS NVARCHAR(36)) + N'"' AS NVARCHAR(MAX)), N',') WITHIN GROUP (ORDER BY RefId), N'') + N']' FROM dbo.CL_DUAN_PHAMVIVIEC WHERE DuAnId = @DuAnId AND Loai = @Loai);
        DECLARE @Moi2 NVARCHAR(MAX) = (SELECT N'[' + ISNULL(STRING_AGG(CAST(N'"' + CAST(Id AS NVARCHAR(36)) + N'"' AS NVARCHAR(MAX)), N',') WITHIN GROUP (ORDER BY Id), N'') + N']' FROM @moi);
        IF @Cu <> @Moi2
        BEGIN
            DELETE p FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = @DuAnId AND p.Loai = @Loai AND NOT EXISTS (SELECT 1 FROM @moi m WHERE m.Id = p.RefId);
            INSERT dbo.CL_DUAN_PHAMVIVIEC (DuAnId, Loai, RefId, NguoiTao)
            SELECT @DuAnId, @Loai, m.Id, @u FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_PHAMVIVIEC p WHERE p.DuAnId = @DuAnId AND p.Loai = @Loai AND p.RefId = m.Id);
            IF @LsId IS NULL INSERT dbo.CL_DUAN_PHAMVIVIEC_LS (DuAnId, Loai, Cu, Moi, Nguoi) VALUES (@DuAnId, @Loai, @Cu, @Moi2, @u);
        END
        IF @LsId IS NOT NULL UPDATE dbo.CL_DUAN_PHAMVIVIEC_LS SET DaPhucHoi = 1 WHERE Id = @LsId;
        COMMIT;
        SELECT (SELECT CAST(CASE WHEN @Cu <> @Moi2 THEN 1 ELSE 0 END AS BIT) AS DaDoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'ls'
    BEGIN
        SELECT ISNULL((SELECT TOP 30 s.Id, s.Loai, s.Nguoi, CONVERT(VARCHAR(16), s.ThoiGian, 120) AS ThoiGian, s.DaPhucHoi,
                   ISNULL((SELECT STRING_AGG(ISNULL(l.TenGoi, c.TenGoi), N', ') FROM OPENJSON(s.Cu) x LEFT JOIN dbo.DM_LOAIDUAN l ON s.Loai = 'NHOM' AND l.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) LEFT JOIN dbo.DM_CONGVIEC c ON s.Loai = 'VIEC' AND c.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value)), N'') AS Cu,
                   ISNULL((SELECT STRING_AGG(ISNULL(l.TenGoi, c.TenGoi), N', ') FROM OPENJSON(s.Moi) x LEFT JOIN dbo.DM_LOAIDUAN l ON s.Loai = 'NHOM' AND l.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) LEFT JOIN dbo.DM_CONGVIEC c ON s.Loai = 'VIEC' AND c.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.value)), N'') AS Moi
            FROM dbo.CL_DUAN_PHAMVIVIEC_LS s WHERE s.DuAnId = @DuAnId ORDER BY s.Id DESC FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END;
    THROW 52199, N'Lệnh không hợp lệ.', 1;
END

GO
/* =====================================================================================================================
   CẢNH BÁO NGƯỜI LAO ĐỘNG THIẾU THÔNG TIN HỒ SƠ CHO NGƯỜI QUẢN LÝ DỰ ÁN (07/12/2026)
   Chủ dự án 07/12: «nếu thiếu thông tin mà có trong dự án thì cảnh báo cho người quản lý dự án» + «hoặc cao hơn».
   - sp_CL_SAISOT_Quet: loại sai sót mới THIEU_TTNS (một mục / dự án): người thuộc nhân lực dự án (fn_CL_CHAMNHANH_NhanLuc) mà
     fn_CL_CHAMNHANH_ThieuTTNS <> '' (họ tên / CCCD / SĐT / ngày sinh / phòng ban). Đủ hết → «Tự hết»; thêm người thiếu → lịch sử TANG.
     Báo chuông (DUAN_THONGBAO_NHACVIEC, Url …&ttns=1, một nhắc / người / ngày): người chủ trì dự án (NguoiChuTriId) + quản lý chấm công
     dự án có quyền chấm hộ và có tài khoản — khi mới / tăng / mở lại. CAO HƠN: dự án không có ai trong hai nhóm đó, hoặc mục mở quá 3 ngày
     chưa bổ sung → báo THÊM ceo (người quản lý vẫn được nhắc; mỗi ngày tới khi đủ). Mục THIEU_TTNS không nằm trong nhắc «Sai sót chấm công – chi phí» (người theo dõi chi phí).
   - sp_CL_SAISOT: ss-ds trả ChiTiet từng người thiếu (≤100); không có «Khắc phục» (bổ sung tại chip «⚠ Thiếu» / hồ sơ) — chỉ giải trình.
   Quét chạy theo job hậu kiểm sẵn có (ChamNhanhHauKiemService.QuetSaiSot) — không đổi C#.
   Sao lưu bản trước: _saoluu_sp_CL_SAISOT_truoc_thieuttns_07-12.sql (md5 Quet 8C8EFC03…, sp D3FD5177… — DEV = PROD).
   Phục hồi: chạy tệp sao lưu; UPDATE dbo.CL_SAISOT SET TrangThai = 3 WHERE Loai = 'THIEU_TTNS';
   Đã chạy: DEV 07/12 ✓ (thử rollback: phát hiện, chi tiết, khắc phục bị chặn 51490, tự hết, nhắc chủ trì + quản lý, quá 3 ngày thêm ceo, quét lại không nhắc trùng) · PROD 07/12 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD)
   ===================================================================================================================== */
CREATE OR ALTER   PROCEDURE dbo.sp_CL_SAISOT_Quet
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @Nguoi  NVARCHAR(100) = N'tu-dong',
    @Tu     DATE = '2026-01-01'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Den DATE = DATEADD(DAY, 1, EOMONTH(GETDATE())), @Luc DATETIME = GETDATE();
    -- chấm công theo dự án·tháng
    SELECT cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AS T,
           SUM(CAST(ISNULL(v.ThanhTien, 0) AS DECIMAL(18, 0))) AS Tien,
           SUM(CASE WHEN ISNULL(v.ThanhTien, 0) = 0 AND (ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0 THEN 1 ELSE 0 END) AS ThieuTien
    INTO #cc
    FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId)
    GROUP BY cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1);
    -- chi trả thời vụ (cùng điều kiện «đã chi trả» của fn_DUAN_ChiPhiThucTe / sp_CL_CHAMNHANH_DongBoChiPhi)
    SELECT x.DuAnId, x.T, SUM(x.Tien) AS Tien, MAX(x.CoBang) AS CoBang
    INTO #ct
    FROM (SELECT h.DuAnId, DATEFROMPARTS(h.Nam, h.Thang, 1) AS T, CAST(ISNULL(h.ThanhTien, 0) AS DECIMAL(18, 0)) AS Tien, 1 AS CoBang
          FROM dbo.HR_THOIVU_CHITRA h WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL AND (@DuAnId IS NULL OR h.DuAnId = @DuAnId)
          UNION ALL
          SELECT t.DuAnId, DATEFROMPARTS(YEAR(t.NgayChi), MONTH(t.NgayChi), 1), 0, 0
          FROM dbo.DUAN_CHIPHI_TUCHI t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu = 'thoivu-chitra' AND t.DuAnId IS NOT NULL AND (@DuAnId IS NULL OR t.DuAnId = @DuAnId)) x
    WHERE x.T >= @Tu AND x.T < @Den
    GROUP BY x.DuAnId, x.T;
    -- khoản [chamnhanh:yyyy-MM:…] ở «Ghi nhận chi phí thực tế»
    SELECT kh.DuAnId, CAST(SUBSTRING(k.GhiChu, 12, 7) + '-01' AS DATE) AS T,
           SUM(CASE WHEN k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' THEN CAST(ISNULL(k.ThanhTienThucTe, 0) AS DECIMAL(18, 0)) ELSE 0 END) AS Tien,
           SUM(CASE WHEN k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' AND ISNULL(k.ThanhTienThucTe, 0) <> 0 THEN 1 ELSE 0 END) AS SoKhoan,
           MAX(CASE WHEN k.GhiChu LIKE N'%] ĐÃ BỎ (%' THEN 1 ELSE 0 END) AS DaBo
    INTO #kc
    FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
    WHERE k.GhiChu LIKE N'[[]chamnhanh:2[0-9][0-9][0-9]-[01][0-9]:%' AND (@DuAnId IS NULL OR kh.DuAnId = @DuAnId)
    GROUP BY kh.DuAnId, CAST(SUBSTRING(k.GhiChu, 12, 7) + '-01' AS DATE);
    DELETE #kc WHERE T < @Tu OR T >= @Den;

    CREATE TABLE #f (Khoa NVARCHAR(120) PRIMARY KEY, Loai VARCHAR(30), DuAnId UNIQUEIDENTIFIER, Thang DATE, MoTa NVARCHAR(1000), GT1 DECIMAL(18, 0), GT2 DECIMAL(18, 0), SoDong INT);
    -- 1. tính trùng: đã chi trả mà còn khoản ghi nhận theo chấm công
    INSERT #f SELECT 'TRUNG_CHITRA:' + LOWER(CAST(k.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), k.T, 23), 'TRUNG_CHITRA', k.DuAnId, k.T,
           N'Tháng đã chi trả thời vụ nhưng «Ghi nhận chi phí thực tế» còn ' + CAST(k.SoKhoan AS NVARCHAR(10)) + N' khoản tạm tính theo chấm công ('
           + FORMAT(k.Tien, 'N0', 'vi-VN') + N' đ) → chi phí dự án bị tính 2 lần.', ISNULL(c.Tien, 0), k.Tien, k.SoKhoan
    FROM #kc k JOIN #ct c ON c.DuAnId = k.DuAnId AND c.T = k.T
    WHERE k.Tien <> 0;
    -- 2. ghi nhận lệch chấm công (tháng chưa chi trả, không bị bỏ, dự án có kế hoạch chi phí)
    INSERT #f SELECT 'LECH_GHINHAN:' + LOWER(CAST(x.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), x.T, 23), 'LECH_GHINHAN', x.DuAnId, x.T,
           N'«Ghi nhận chi phí thực tế» theo chấm công ' + FORMAT(x.KC, 'N0', 'vi-VN') + N' đ khác thành tiền chấm công ' + FORMAT(x.CC, 'N0', 'vi-VN')
           + N' đ (lệch ' + FORMAT(x.KC - x.CC, '+#,0;-#,0', 'vi-VN') + N' đ) — chưa đồng bộ chi phí.', x.KC, x.CC, NULL
    -- chỉ tháng ĐÃ có khoản [chamnhanh:] (tháng chưa có khoản nào thì fn_DUAN_ChiPhiThucTe đã tạm tính đúng theo chấm công)
    FROM (SELECT k.DuAnId, k.T, k.Tien KC, ISNULL(c.Tien, 0) CC, k.DaBo
          FROM #kc k LEFT JOIN #cc c ON c.DuAnId = k.DuAnId AND c.T = k.T) x
    WHERE x.DaBo = 0 AND ABS(x.KC - x.CC) >= 1000
      AND NOT EXISTS (SELECT 1 FROM #ct t WHERE t.DuAnId = x.DuAnId AND t.T = x.T)
      AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI kh WHERE kh.DuAnId = x.DuAnId AND ISNULL(kh.IsDeleted, 0) = 0);
    -- 3. ô có giờ / khối lượng mà chưa có thành tiền
    INSERT #f SELECT 'THIEU_TIEN:' + LOWER(CAST(c.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), c.T, 23), 'THIEU_TIEN', c.DuAnId, c.T,
           CAST(c.ThieuTien AS NVARCHAR(10)) + N' ô chấm công có giờ / khối lượng nhưng thành tiền = 0 (thiếu mức công, đơn vị hoặc chưa tính lại).', NULL, c.Tien, c.ThieuTien
    FROM #cc c WHERE c.ThieuTien > 0;
    -- 4. chi trả lệch chấm công
    INSERT #f SELECT 'LECH_CHITRA:' + LOWER(CAST(c.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), c.T, 23), 'LECH_CHITRA', c.DuAnId, c.T,
           N'Đã chi trả thời vụ ' + FORMAT(t.Tien, 'N0', 'vi-VN') + N' đ nhưng thành tiền chấm công ' + FORMAT(c.Tien, 'N0', 'vi-VN') + N' đ (lệch '
           + FORMAT(t.Tien - c.Tien, '+#,0;-#,0', 'vi-VN') + N' đ) — thiếu chấm công, thiếu người hoặc chi khoản khác.', t.Tien, c.Tien, NULL
    FROM #cc c JOIN #ct t ON t.DuAnId = c.DuAnId AND t.T = c.T
    WHERE t.CoBang = 1 AND c.Tien > 0
      AND ABS(t.Tien - c.Tien) > CASE WHEN 1000000 > 0.1 * CASE WHEN t.Tien > c.Tien THEN t.Tien ELSE c.Tien END THEN 1000000
                                      ELSE 0.1 * CASE WHEN t.Tien > c.Tien THEN t.Tien ELSE c.Tien END END;

    -- 5. 07/12: người lao động thuộc nhân lực dự án thiếu thông tin hồ sơ (họ tên / CCCD / SĐT / ngày sinh / phòng ban — fn_CL_CHAMNHANH_ThieuTTNS)
    --    một mục / dự án (khoá không theo tháng); hết thiếu → «Tự hết»; báo người chủ trì + quản lý chấm công dự án, quá 3 ngày báo ceo
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Thang0 DATE = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    SELECT da.Id AS DuAnId, COUNT(*) AS SoNguoi, SUM(CASE WHEN x.T <> N'' THEN 1 ELSE 0 END) AS Thieu,
           SUM(CASE WHEN x.T LIKE N'%CCCD%' THEN 1 ELSE 0 END) AS CCCD, SUM(CASE WHEN x.T LIKE N'%SĐT%' THEN 1 ELSE 0 END) AS SDT,
           SUM(CASE WHEN x.T LIKE N'%ngày sinh%' THEN 1 ELSE 0 END) AS NgaySinh,
           SUM(CASE WHEN x.T LIKE N'%họ tên%' OR x.T LIKE N'%phòng ban%' THEN 1 ELSE 0 END) AS Khac
    INTO #tt
    FROM dbo.DUAN_QUANLYDUAN da
    CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(da.Id, @HomNay) l
    CROSS APPLY (SELECT dbo.fn_CL_CHAMNHANH_ThieuTTNS(l.NhanSuId) AS T) x
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR da.Id = @DuAnId)
    GROUP BY da.Id;
    INSERT #f SELECT 'THIEU_TTNS:' + LOWER(CAST(t.DuAnId AS VARCHAR(36))), 'THIEU_TTNS', t.DuAnId, @Thang0,
           CAST(t.Thieu AS NVARCHAR(10)) + N'/' + CAST(t.SoNguoi AS NVARCHAR(10)) + N' người lao động của dự án thiếu thông tin hồ sơ ('
           + STUFF(CONCAT(CASE WHEN t.CCCD > 0 THEN N', CCCD ' + CAST(t.CCCD AS NVARCHAR(10)) END, CASE WHEN t.SDT > 0 THEN N', SĐT ' + CAST(t.SDT AS NVARCHAR(10)) END,
                          CASE WHEN t.NgaySinh > 0 THEN N', ngày sinh ' + CAST(t.NgaySinh AS NVARCHAR(10)) END, CASE WHEN t.Khac > 0 THEN N', khác ' + CAST(t.Khac AS NVARCHAR(10)) END), 1, 2, N'')
           + N') — bổ sung ngay ở danh sách (chip «⚠ Thiếu») hoặc hồ sơ nhân sự.', t.Thieu, t.SoNguoi, t.Thieu
    FROM #tt t WHERE t.Thieu > 0;

    -- 6. 12/12: dòng chấm công có NGÀY SAU HÔM NAY (nhập nhầm năm / tháng) — một mục / dự án, khoá không theo tháng; sửa ngày ở lưới → «Tự hết»
    INSERT #f SELECT 'NGAY_TUONGLAI:' + LOWER(CAST(h.DuAnId AS VARCHAR(36))), 'NGAY_TUONGLAI', h.DuAnId, @Thang0,
           CAST(SUM(h.SoDong) AS NVARCHAR(10)) + N' dòng chấm công có ngày sau hôm nay (' + STRING_AGG(CONVERT(VARCHAR(10), h.Ngay, 103), ', ') WITHIN GROUP (ORDER BY h.Ngay)
           + N') — kiểm tra nhập nhầm ngày, sửa ở lưới chấm công.', NULL, NULL, SUM(h.SoDong)
    FROM (SELECT cc.DuAnId, CAST(cc.NgayChamCong AS DATE) AS Ngay, COUNT(*) AS SoDong
          FROM dbo.CHAMCONGNHANSUCHINHLY cc
          WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL AND cc.NgayChamCong >= DATEADD(DAY, 1, @HomNay)
            AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId)
          GROUP BY cc.DuAnId, CAST(cc.NgayChamCong AS DATE)) h
    GROUP BY h.DuAnId;

    -- ghi bảng: mới / mở lại / cập nhật / tự hết
    DECLARE @ls TABLE (Id BIGINT, HanhDong VARCHAR(20));
    UPDATE s SET MoTa = f.MoTa, GiaTri1 = f.GT1, GiaTri2 = f.GT2, SoDong = f.SoDong, LucKiem = @Luc,
           TrangThai = CASE WHEN s.TrangThai = 2 AND ISNULL(f.GT1, -1) = ISNULL(s.GT1_GiaiTrinh, -1) AND ISNULL(f.GT2, -1) = ISNULL(s.GT2_GiaiTrinh, -1) THEN 2 ELSE 0 END,
           LucPhatHien = CASE WHEN s.TrangThai IN (1, 3) THEN @Luc ELSE s.LucPhatHien END,
           SoLanGap = s.SoLanGap + CASE WHEN s.TrangThai IN (1, 3) THEN 1 ELSE 0 END
    OUTPUT inserted.Id, CASE WHEN deleted.TrangThai IN (1, 2, 3) AND inserted.TrangThai = 0 THEN 'MOLAI'
                              WHEN inserted.Loai = 'THIEU_TTNS' AND inserted.TrangThai = 0 AND inserted.SoDong > deleted.SoDong THEN 'TANG' END INTO @ls
    FROM dbo.CL_SAISOT s JOIN #f f ON f.Khoa = s.Khoa;
    INSERT dbo.CL_SAISOT (Khoa, Loai, DuAnId, Thang, MoTa, GiaTri1, GiaTri2, SoDong, TrangThai, LucPhatHien, LucKiem)
    OUTPUT inserted.Id, 'PHATHIEN' INTO @ls
    SELECT f.Khoa, f.Loai, f.DuAnId, f.Thang, f.MoTa, f.GT1, f.GT2, f.SoDong, 0, @Luc, @Luc FROM #f f
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SAISOT s WHERE s.Khoa = f.Khoa);
    UPDATE s SET TrangThai = 3, LucXuLy = @Luc, LucKiem = @Luc
    OUTPUT inserted.Id, 'TUHET' INTO @ls
    FROM dbo.CL_SAISOT s
    WHERE s.TrangThai IN (0, 2) AND (@DuAnId IS NULL OR s.DuAnId = @DuAnId) AND s.Thang >= @Tu AND s.Thang < @Den
      AND s.Loai <> 'KIEMTRA_NHAP'   -- 11/12: mục «Cần quyết định khi nhập» chỉ người quản lý đóng
      AND NOT EXISTS (SELECT 1 FROM #f f WHERE f.Khoa = s.Khoa);
    INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi)
    SELECT l.Id, l.HanhDong, CASE l.HanhDong WHEN 'TUHET' THEN N'Lần quét sau không còn sai sót.' WHEN 'MOLAI' THEN N'Số liệu đổi / sai sót xuất hiện lại.' WHEN 'TANG' THEN N'Thêm người thiếu thông tin: ' + s.MoTa ELSE s.MoTa END, @Nguoi
    FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IS NOT NULL;

    -- báo người theo dõi chi phí (bit 16 phân công CEO; không có thì ceo): một nhắc việc / người / ngày, cộng dồn số mục mới
    DECLARE @Moi INT = (SELECT COUNT(*) FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IN ('PHATHIEN', 'MOLAI') AND s.Loai <> 'THIEU_TTNS');
    IF @Moi > 0
    BEGIN
        DECLARE @Den2 TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Den2 SELECT DISTINCT a.Id
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
        WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16
          AND (q.DuAnId IS NULL OR q.DuAnId IN (SELECT s.DuAnId FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IN ('PHATHIEN', 'MOLAI') AND s.Loai <> 'THIEU_TTNS'));
        IF NOT EXISTS (SELECT 1 FROM @Den2) INSERT @Den2 SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @Url NVARCHAR(200) = N'/ChamCongNhanSuChinhLy?slnhanh=1&saisot=1';
        DECLARE @TongMo INT = (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE TrangThai = 0 AND Loai <> 'THIEU_TTNS');
        DECLARE @TieuDe NVARCHAR(300) = N'Sai sót chấm công – chi phí: ' + CAST(@TongMo AS NVARCHAR(10)) + N' mục cần khắc phục / giải trình';
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = CAST(@Moi AS NVARCHAR(10)) + N' sai sót mới (tính trùng chi phí, lệch ghi nhận, thiếu thành tiền, chi trả lệch chấm công). Mở «Nhập nhanh sản lượng › Sai sót» để khắc phục hoặc giải trình.', Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE n SET TieuDe = @TieuDe, NoiDung = @Nd, NgayNhac = GETDATE(), MucDo = 'bad'
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Den2 d ON d.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, 'bad', 0, 0, GETDATE(), ISNULL(@Nguoi, N'tu-dong'), GETDATE()
        FROM @Den2 d WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                                       AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
    END

    -- 07/12: THIẾU THÔNG TIN NGƯỜI LAO ĐỘNG → người quản lý dự án (chủ trì) + quản lý chấm công dự án (quyền chấm hộ, có tài khoản) khi mới / tăng / mở lại;
    --        dự án không có ai trong hai nhóm đó, hoặc mục mở quá 3 ngày chưa bổ sung → báo lên ceo. Một nhắc / người / ngày (cập nhật nội dung).
    DECLARE @Tt TABLE (UserId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, PRIMARY KEY (UserId, DuAnId));
    DECLARE @TtDa TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, LenCeo BIT);
    INSERT @TtDa SELECT s.DuAnId, MAX(CASE WHEN l.Id IS NULL THEN 1 ELSE 0 END)
    FROM dbo.CL_SAISOT s LEFT JOIN @ls l ON l.Id = s.Id AND l.HanhDong IN ('PHATHIEN', 'MOLAI', 'TANG')
    WHERE s.Loai = 'THIEU_TTNS' AND s.TrangThai = 0 AND (@DuAnId IS NULL OR s.DuAnId = @DuAnId)
      AND (l.Id IS NOT NULL OR s.LucPhatHien <= DATEADD(DAY, -3, @Luc))
    GROUP BY s.DuAnId;
    INSERT @Tt SELECT DISTINCT u.UserId, d.DuAnId
    FROM @TtDa d
    CROSS APPLY (SELECT p.NguoiChuTriId AS UserId FROM dbo.DUAN_QUANLYDUAN p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0
                 WHERE p.Id = d.DuAnId
                 UNION
                 SELECT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
                 WHERE q.DuAnId = d.DuAnId AND q.TrangThai = 1 AND q.Quyen & 2 = 2
                   AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)) u;
    INSERT @Tt SELECT a.Id, d.DuAnId FROM @TtDa d CROSS JOIN dbo.TAIKHOAN a
    WHERE a.UserName = 'ceo' AND ISNULL(a.IsDeleted, 0) = 0 AND (d.LenCeo = 1 OR NOT EXISTS (SELECT 1 FROM @Tt t WHERE t.DuAnId = d.DuAnId))
      AND NOT EXISTS (SELECT 1 FROM @Tt t WHERE t.DuAnId = d.DuAnId AND t.UserId = a.Id);
    IF EXISTS (SELECT 1 FROM @Tt)
    BEGIN
        DECLARE @UrlTt NVARCHAR(200) = N'/ChamCongNhanSuChinhLy?slnhanh=1&saisot=1&ttns=1';
        DECLARE @Gui TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY, TieuDe NVARCHAR(300), Nd NVARCHAR(MAX));
        INSERT @Gui SELECT g.UserId,
               N'Người lao động thiếu thông tin: ' + CAST(SUM(s.SoDong) AS NVARCHAR(10)) + N' người ở ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' dự án',
               (SELECT Nd = STRING_AGG(CAST(p.MaDuAn + N': ' + s2.MoTa
                                + CASE WHEN s2.LucPhatHien <= DATEADD(DAY, -3, @Luc) THEN N' (quá ' + CAST(DATEDIFF(DAY, s2.LucPhatHien, @Luc) AS NVARCHAR(10)) + N' ngày chưa bổ sung)' ELSE N'' END AS NVARCHAR(MAX)), NCHAR(10))
                       + NCHAR(10) + N'Mở «Nhập nhanh sản lượng › Sai sót» hoặc danh sách Người lao động để bổ sung.', Kieu = 'MOTLAN'
                FROM @Tt t2 JOIN dbo.CL_SAISOT s2 ON s2.DuAnId = t2.DuAnId AND s2.Loai = 'THIEU_TTNS' AND s2.TrangThai = 0
                JOIN dbo.DUAN_QUANLYDUAN p ON p.Id = s2.DuAnId WHERE t2.UserId = g.UserId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM @Tt g JOIN dbo.CL_SAISOT s ON s.DuAnId = g.DuAnId AND s.Loai = 'THIEU_TTNS' AND s.TrangThai = 0
        GROUP BY g.UserId;
        UPDATE n SET TieuDe = g.TieuDe, NoiDung = g.Nd, NgayNhac = GETDATE(), MucDo = 'warn'
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Gui g ON g.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @UrlTt AND n.NgayTao >= CAST(@HomNay AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC', g.TieuDe, g.Nd, @UrlTt, 'warn', 0, 0, GETDATE(), ISNULL(@Nguoi, N'tu-dong'), GETDATE()
        FROM @Gui g WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = g.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @UrlTt
                                      AND n.NgayTao >= CAST(@HomNay AS DATETIME));
    END
    -- 10/12 nhac-hoatdong: NHẮC NGƯỜI QUẢN LÝ VỀ HOẠT ĐỘNG CHẤM CÔNG — (a) có người lao động tự chấm chờ xem; (b) dự án đang chạy không ai chấm công
    BEGIN TRY
        DECLARE @hdGio INT = DATEPART(HOUR, GETDATE()),
                @hdHqua DATE = DATEADD(DAY, CASE WHEN DATEDIFF(DAY, '19000107', DATEADD(DAY, -1, @HomNay)) % 7 = 0 THEN -2 ELSE -1 END, @HomNay);   -- bỏ Chủ nhật
        DECLARE @hdDa TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(100), ChoXem INT, NgayTrong NVARCHAR(100), SoNguoi INT);
        -- dự án chưa kết thúc (như màn Quản lý dự án: TrangThaiDuAnId 6, hoặc chưa gán mà ngừng hoạt động)
        DECLARE @hdMo TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(100));
        INSERT @hdMo SELECT p.Id, p.MaDuAn FROM dbo.DUAN_QUANLYDUAN p
        WHERE ISNULL(p.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR p.Id = @DuAnId)
          AND NOT (ISNULL(p.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(p.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(p.IsActived, 1) = 0));
        -- (a) tự chấm / tự khai chờ quản lý xem
        INSERT @hdDa (DuAnId, MaDuAn, ChoXem)
        SELECT m.DuAnId, m.MaDuAn, COUNT(DISTINCT g.NhanSuId) FROM @hdMo m JOIN dbo.CL_CHAMNHANH_NGAY g ON g.DuAnId = m.DuAnId
        WHERE g.TrangThai IN (0, 2) AND g.Ngay >= DATEADD(DAY, -7, @HomNay) AND g.Ngay <= @HomNay
        GROUP BY m.DuAnId, m.MaDuAn;
        -- (b) không ai chấm công ở ngày kiểm (hôm trước; hôm nay chỉ tính sau 10:00)
        DECLARE @hdNgay TABLE (Ngay DATE PRIMARY KEY);
        INSERT @hdNgay VALUES (@hdHqua);
        IF @hdGio >= 10 AND DATEDIFF(DAY, '19000107', @HomNay) % 7 <> 0 INSERT @hdNgay VALUES (@HomNay);
        DECLARE @hdTrong TABLE (DuAnId UNIQUEIDENTIFIER, Ngay DATE, SoNguoi INT, PRIMARY KEY (DuAnId, Ngay));
        INSERT @hdTrong
        SELECT m.DuAnId, n.Ngay, nl.SoNguoi
        FROM @hdMo m CROSS JOIN @hdNgay n
        CROSS APPLY (SELECT COUNT(*) AS SoNguoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(m.DuAnId, n.Ngay)) nl
        WHERE nl.SoNguoi > 0
          AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cc WHERE cc.DuAnId = m.DuAnId AND ISNULL(cc.IsDeleted, 0) = 0
                      AND cc.NgayChamCong >= DATEADD(DAY, -14, n.Ngay) AND cc.NgayChamCong < n.Ngay)          -- dự án đang hoạt động
          AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cc WHERE cc.DuAnId = m.DuAnId AND ISNULL(cc.IsDeleted, 0) = 0
                          AND cc.NgayChamCong >= n.Ngay AND cc.NgayChamCong < DATEADD(DAY, 1, n.Ngay))
          AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = m.DuAnId AND d.Ngay = n.Ngay)
          AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = m.DuAnId AND g.Ngay = n.Ngay);
        MERGE @hdDa AS t
        USING (SELECT x.DuAnId, m.MaDuAn, MAX(x.SoNguoi) AS SoNguoi,
                      STRING_AGG(CASE WHEN x.Ngay = @HomNay THEN N'hôm nay' ELSE FORMAT(x.Ngay, 'dd/MM') END, N', ') WITHIN GROUP (ORDER BY x.Ngay) AS NgayTrong
               FROM @hdTrong x JOIN @hdMo m ON m.DuAnId = x.DuAnId GROUP BY x.DuAnId, m.MaDuAn) s ON t.DuAnId = s.DuAnId
        WHEN MATCHED THEN UPDATE SET NgayTrong = s.NgayTrong, SoNguoi = s.SoNguoi
        WHEN NOT MATCHED THEN INSERT (DuAnId, MaDuAn, NgayTrong, SoNguoi) VALUES (s.DuAnId, s.MaDuAn, s.NgayTrong, s.SoNguoi);

        IF EXISTS (SELECT 1 FROM @hdDa)
        BEGIN
            DECLARE @hdNhan TABLE (UserId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, PRIMARY KEY (UserId, DuAnId));
            INSERT @hdNhan SELECT DISTINCT u.UserId, d.DuAnId
            FROM @hdDa d
            CROSS APPLY (SELECT p.NguoiChuTriId AS UserId FROM dbo.DUAN_QUANLYDUAN p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0
                         WHERE p.Id = d.DuAnId
                         UNION
                         SELECT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
                         WHERE q.DuAnId = d.DuAnId AND q.TrangThai = 1 AND q.Quyen & 2 = 2
                           AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)) u
            WHERE u.UserId IS NOT NULL;
            -- 10/12 nhac-hoatdong b2: dự án đã có người quản lý (chủ trì / quản lý chấm công) chấm công, điểm danh, duyệt hoặc kiểm tra hôm nay → không nhắc ai của dự án đó
            DELETE n FROM @hdNhan n
            WHERE EXISTS (SELECT 1 FROM @hdNhan q JOIN dbo.TAIKHOAN a ON a.Id = q.UserId
                          WHERE q.DuAnId = n.DuAnId AND (
                             EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cc WHERE cc.DuAnId = q.DuAnId
                                     AND ((cc.NguoiTao = a.UserName AND cc.NgayTao >= CAST(@HomNay AS DATETIME)) OR (cc.NguoiSua = a.UserName AND cc.NgaySua >= CAST(@HomNay AS DATETIME))))
                          OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = q.DuAnId AND d.NguoiCham = a.UserName AND d.NgayCham >= CAST(@HomNay AS DATETIME))
                          OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = q.DuAnId
                                     AND ((g.NguoiDuyet = a.UserName AND g.NgayDuyet >= CAST(@HomNay AS DATETIME)) OR (g.NguoiKiemTra = a.UserName AND g.NgayKiemTra >= CAST(@HomNay AS DATETIME))))));
            DELETE d FROM @hdDa d WHERE NOT EXISTS (SELECT 1 FROM @hdNhan n WHERE n.DuAnId = d.DuAnId);
            DECLARE @hdUrl NVARCHAR(200) = N'/ChamCongNhanSuDuAn?nhac=hoatdong';
            DECLARE @hdGui TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY, TieuDe NVARCHAR(300), Nd NVARCHAR(MAX), MucDo VARCHAR(10));
            INSERT @hdGui
            SELECT n.UserId,
                   LEFT(CONCAT(N'Chấm công dự án: ',
                        CASE WHEN SUM(ISNULL(d.ChoXem, 0)) > 0 THEN CAST(SUM(ISNULL(d.ChoXem, 0)) AS NVARCHAR(10)) + N' người tự chấm chờ xem' END,
                        CASE WHEN SUM(ISNULL(d.ChoXem, 0)) > 0 AND SUM(CASE WHEN d.NgayTrong IS NOT NULL THEN 1 ELSE 0 END) > 0 THEN N' · ' END,
                        CASE WHEN SUM(CASE WHEN d.NgayTrong IS NOT NULL THEN 1 ELSE 0 END) > 0 THEN CAST(SUM(CASE WHEN d.NgayTrong IS NOT NULL THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' dự án chưa ai chấm công' END), 300),
                   (SELECT Nd = STRING_AGG(CAST(d2.MaDuAn + N': '
                                    + CONCAT_WS(N'; ',
                                        CASE WHEN d2.ChoXem > 0 THEN CAST(d2.ChoXem AS NVARCHAR(10)) + N' người lao động tự chấm công / tự khai đang chờ bạn xem' END,
                                        CASE WHEN d2.NgayTrong IS NOT NULL THEN N'không có ai chấm công ngày ' + d2.NgayTrong + N' (' + CAST(d2.SoNguoi AS NVARCHAR(10)) + N' người trong nhân lực)' END) AS NVARCHAR(MAX)), NCHAR(10))
                           + NCHAR(10) + N'Mở «Chấm công sản lượng» để xem / duyệt hoặc chấm công cho người lao động.', Kieu = 'MOTLAN'
                    FROM @hdNhan n2 JOIN @hdDa d2 ON d2.DuAnId = n2.DuAnId WHERE n2.UserId = n.UserId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   CASE WHEN SUM(CASE WHEN d.NgayTrong IS NOT NULL THEN 1 ELSE 0 END) > 0 THEN 'warn' ELSE 'info' END
            FROM @hdNhan n JOIN @hdDa d ON d.DuAnId = n.DuAnId
            GROUP BY n.UserId;
            UPDATE x SET TieuDe = g.TieuDe, NoiDung = g.Nd, NgayNhac = GETDATE(), MucDo = g.MucDo
            FROM dbo.DUAN_THONGBAO_NHACVIEC x JOIN @hdGui g ON g.UserId = x.UserId
            WHERE x.LoaiNhac = 'NHAC' AND x.Url = @hdUrl AND ISNULL(x.DaDoc, 0) = 0 AND x.NgayTao >= CAST(@HomNay AS DATETIME);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC', g.TieuDe, g.Nd, @hdUrl, g.MucDo, 0, 0, GETDATE(), ISNULL(@Nguoi, N'tu-dong'), GETDATE()
            FROM @hdGui g WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = g.UserId AND x.LoaiNhac = 'NHAC' AND x.Url = @hdUrl
                                            AND x.NgayTao >= CAST(@HomNay AS DATETIME));   -- đã đọc hôm nay thì thôi
        END
        -- 10/12 nhac-hoatdong b2: nhắc hôm nay chưa đọc của người không còn gì cần nhắc (quản lý khác đã chấm) → ẩn
        IF @DuAnId IS NULL
            UPDATE x SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x
            WHERE x.LoaiNhac = 'NHAC' AND x.Url = N'/ChamCongNhanSuDuAn?nhac=hoatdong' AND ISNULL(x.DaDoc, 0) = 0 AND ISNULL(x.DaAn, 0) = 0
              AND x.NgayTao >= CAST(@HomNay AS DATETIME) AND NOT EXISTS (SELECT 1 FROM @hdGui g WHERE g.UserId = x.UserId);
    END TRY
    BEGIN CATCH
        -- nhắc là phụ: lỗi ở đây không được làm hỏng lần quét sai sót
        PRINT N'nhac-hoatdong: ' + ERROR_MESSAGE();
    END CATCH

    SELECT @Moi AS Moi, (SELECT COUNT(*) FROM #f) AS DangCo;
END
GO

CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_BaoCaoCuoiNgay_Nhac
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON;
    /* Phạm vi (chủ dự án 13/12): dự án có chấm công hoặc có phát sinh sản lượng trong ngày
       (điểm danh QR CL_CHAMNHANH_NGAY hoặc dòng chấm công CHAMCONGNHANSUCHINHLY — sản lượng nằm trong dòng chấm công).
       1) Từ Gio (mặc định 18h): nhắc người phụ trách báo cáo khi chưa gửi báo cáo ngày.
       2) Từ GioGui (mặc định 21h): gửi tóm tắt cuối ngày tới người quản lý chấm công dự án (chuông NHAC → Telegram):
          có báo cáo đã gửi → văn bản tóm tắt của báo cáo; chưa có → bản tự tổng hợp (người theo buổi + sản lượng hôm nay). */
    DECLARE @cfg nvarchar(max) = (SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_BC_CUOINGAY');
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS bit), 1) = 0 RETURN;
    DECLARE @bg datetime = ISNULL(@iBayGio, GETDATE()),
            @gio int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Gio') AS int), 18),
            @gioGui int = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.GioGui') AS int), 21),
            @bat21 bit = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.GuiQuanLy') AS bit), 1);
    DECLARE @ngay date = CAST(@bg AS date), @h int = DATEPART(HOUR, @bg);
    IF @h < @gio AND (@bat21 = 0 OR @h < @gioGui) RETURN;

    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND b.IsDeleted = 0 AND b.TrangThai = 1 AND b.Loai = 'NGAY' AND b.TuNgay = @ngay) THEN 1 ELSE 0 END DaGui
    INTO #duan
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9)
      AND (EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.Ngay = @ngay)
           OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ngay AND c.NgayChamCong < DATEADD(DAY, 1, @ngay)));
    IF NOT EXISTS (SELECT 1 FROM #duan) RETURN;

    CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(max), Url nvarchar(1000), MucDo varchar(20), Khoa nvarchar(300));

    -- 1) nhắc người phụ trách (18h–23h)
    IF @h >= @gio AND @h < 23 AND EXISTS (SELECT 1 FROM #duan WHERE DaGui = 0)
    BEGIN
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT dbo.fn_DUAN_BaoCao_NguoiPhuTrach(x.DuAnId),
               N'Chưa gửi báo cáo cuối ngày ' + CONVERT(varchar(5), @ngay, 103) + N' · ' + ISNULL(x.MaDuAn, N''),
               N'Hôm nay dự án có chấm công / sản lượng. Mở «Báo cáo nhanh» kỳ Ngày — số người theo buổi tự điền, khối lượng chép từ hôm trước, sửa số rồi Gửi / Sao chép.'
                 + CASE WHEN @bat21 = 1 THEN N' Lúc ' + CAST(@gioGui AS nvarchar(2)) + N'h tóm tắt sẽ gửi tới người quản lý chấm công.' ELSE N'' END,
               '/XuLyCongViec/BaoCaoNhanh?duan=' + LOWER(CAST(x.DuAnId AS varchar(36))) + '&loai=NGAY&ngay=' + CONVERT(varchar(10), @ngay, 23),
               'warn', N'BCCN-NHAC|' + CAST(x.DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @ngay, 112)
        FROM #duan x WHERE x.DaGui = 0 AND dbo.fn_DUAN_BaoCao_NguoiPhuTrach(x.DuAnId) IS NOT NULL;
        EXEC dbo.sp_HT_Nhac_Gui N'baocao-cuoingay-nhac', N'NHAC';
        DELETE #NhacGui;
    END

    -- 2) 21h: tóm tắt tới người quản lý chấm công (một lần / người / dự án / ngày — Khoa chống trùng)
    IF @bat21 = 1 AND @h >= @gioGui
    BEGIN
        SELECT x.DuAnId, x.MaDuAn, x.DaGui,
               COALESCE(
                 (SELECT TOP 1 NULLIF(JSON_VALUE(b.TomTatNgay, '$.Text'), N'') FROM dbo.DUAN_BAOCAO_TIENDO b
                  WHERE b.DuAnId = x.DuAnId AND b.IsDeleted = 0 AND b.TrangThai = 1 AND b.Loai = 'NGAY' AND b.TuNgay = @ngay
                  ORDER BY CASE WHEN b.TomTatNgay IS NULL THEN 1 ELSE 0 END, b.NgaySua DESC),
                 N'Báo cáo ' + ISNULL(x.TenDuAn, x.MaDuAn) + N' ngày ' + CONVERT(varchar(10), @ngay, 103)
                 + N' (tự tổng hợp — ' + CASE WHEN x.DaGui = 1 THEN N'báo cáo đã gửi không có tóm tắt' ELSE N'chưa có báo cáo của người phụ trách' END + N')'
                 + NCHAR(10) + N'Sáng: ' + CAST(ISNULL(f.S, 0) AS nvarchar(10)) + NCHAR(10) + N'Chiều: ' + CAST(ISNULL(f.C, 0) AS nvarchar(10))
                 + NCHAR(10) + N'Tối: ' + CAST(ISNULL(f.T, 0) AS nvarchar(10))
                 + ISNULL(NCHAR(10) + N'Sản lượng hôm nay:' + (
                     SELECT NCHAR(10) + N'- ' + ISNULL(dm.TenGoi, N'Việc khác') + N': '
                            + FORMAT(SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), '#,##0.##', 'vi-VN')
                     FROM dbo.CHAMCONGNHANSUCHINHLY c
                     JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId
                     WHERE c.DuAnId = x.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ngay AND c.NgayChamCong < DATEADD(DAY, 1, @ngay)
                     GROUP BY dm.TenGoi HAVING SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0
                     ORDER BY dm.TenGoi FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), N'')) Nd
        INTO #tom
        FROM #duan x
        OUTER APPLY dbo.fn_DUAN_BaoCaoCuoiNgay_Buoi(x.DuAnId, @ngay) f;

        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT DISTINCT q.UserId,
               N'Tóm tắt cuối ngày ' + CONVERT(varchar(5), @ngay, 103) + N' · ' + ISNULL(t.MaDuAn, N''),
               t.Nd,
               CASE WHEN t.DaGui = 1 THEN '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(t.DuAnId AS varchar(36))) + '&tab=baocao'
                    ELSE '/XuLyCongViec/BaoCaoNhanh?duan=' + LOWER(CAST(t.DuAnId AS varchar(36))) + '&loai=NGAY&ngay=' + CONVERT(varchar(10), @ngay, 23) END,
               'info', N'BCCN-21|' + CAST(t.DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @ngay, 112)
        FROM #tom t
        CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(t.DuAnId, @ngay) q
        WHERE (q.LaQuanLy = 1 OR q.LaUyQuyen = 1) AND q.ChiDoiTac = 0 AND q.UserId IS NOT NULL
          -- bản 4: đã nhận báo cáo lúc người lập bấm Gửi (Khoa BCCN|dự án|ngày|…) thì 21h không gửi lại
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = q.UserId AND n.LoaiNhac = 'NHAC' AND n.NgayNhac >= @ngay
                            AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') LIKE N'BCCN|' + CAST(t.DuAnId AS varchar(36)) + N'|' + CONVERT(varchar(8), @ngay, 112) + N'|%');
        IF EXISTS (SELECT 1 FROM #NhacGui) EXEC dbo.sp_HT_Nhac_Gui N'baocao-cuoingay-21h', N'NHAC';
    END
END

GO

CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_BaoCaoNhanh
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 13/12/2026: «Tóm tắt cuối ngày» — DOCUMENTS/DuAn/baocao_cuoingay_13-12.sql
    IF @iLenh LIKE 'bcn-cn-%' BEGIN EXEC dbo.sp_DUAN_BaoCaoCuoiNgay @iUserName, @iLenh, @iDuLieu; RETURN; END
    DECLARE @Today date = CAST(GETDATE() AS date);
    DECLARE @Monday date = DATEADD(DAY, -((DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7), @Today);
    DECLARE @DuAnId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier);
    IF @iCongViecId IS NOT NULL
        SELECT @DuAnId = DuAnId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;

    /* bcn-da: dự án đang thực hiện mà người này được báo cáo nhanh */
    IF @iLenh = 'bcn-da'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
                                 WHERE c.DuAnId = d.Id AND b.IsDeleted = 0 AND ISNULL(c.IsDeleted, 0) = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
                    THEN 1 ELSE 0 END DaBaoCaoTuan,
               ISNULL(nb.HoTen, N'') NguoiPhuTrach
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) HoTen FROM dbo.TAIKHOAN t WHERE t.Id = dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id)) nb
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9)
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)
          AND dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(d.Id, @iUserName) = 1
        ORDER BY DaBaoCaoTuan, d.TenDuAn;
        RETURN;
    END;

    IF @DuAnId IS NULL THROW 50451, N'Chọn dự án cần báo cáo.', 1;

    /* ===== 11/12/2026 khuya — mẫu «Tạo báo cáo dự án» (hình chủ dự án): kỳ Ngày / Tuần / Tháng ===== */
    DECLARE @Loai varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iDuLieu, '$.Loai'), ''), 'NGAY')),
            @Ngay date = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Ngay') AS date), @Today), @Tu date, @Den date;
    IF @iLenh IN ('bcn-bc', 'bcn-bc-luu')
    BEGIN
        IF @Loai NOT IN ('NGAY', 'TUAN', 'THANG') THROW 50456, N'Kỳ báo cáo: Ngày, Tuần hoặc Tháng.', 1;
        IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
            THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;
        SELECT @Tu = CASE @Loai WHEN 'NGAY' THEN @Ngay
                                WHEN 'TUAN' THEN DATEADD(DAY, -((DATEPART(WEEKDAY, @Ngay) + @@DATEFIRST - 2) % 7), @Ngay)
                                ELSE DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) END;
        SET @Den = CASE @Loai WHEN 'NGAY' THEN @Ngay WHEN 'TUAN' THEN DATEADD(DAY, 6, @Tu) ELSE EOMONTH(@Ngay) END;
    END

    IF @iLenh = 'bcn-bc-luu'
    BEGIN
        DECLARE @Tt tinyint = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.TrangThai') AS tinyint), 0),
                @BcId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier),
                @DeXuat nvarchar(max) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DeXuat'))), N''),
                @Han date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.ThoiHanMongMuon') AS date),
                @ChiDao bit = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.CanChiDao') AS bit), 0);
        IF @Tt = 1 AND NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.KeHoachTiep'))), N'') IS NULL THROW 50457, N'Nhập «Kế hoạch tiếp theo».', 1;
        IF @Tt = 1 AND @ChiDao = 1 AND @DeXuat IS NULL THROW 50458, N'Cần Ban Giám đốc chỉ đạo: nhập «Đề xuất, kiến nghị».', 1;
        IF @Han IS NOT NULL AND @Han < @Tu THROW 50459, N'Thời hạn mong muốn không được trước kỳ báo cáo.', 1;
        -- một báo cáo / người / dự án / kỳ: gửi lại là sửa bản đó
        IF @BcId IS NULL
            SELECT TOP 1 @BcId = Id FROM dbo.DUAN_BAOCAO_TIENDO
            WHERE DuAnId = @DuAnId AND IsDeleted = 0 AND NguoiTao = @iUserName AND Loai = @Loai AND TuNgay = @Tu AND DenNgay = @Den ORDER BY NgayTao DESC;
        DECLARE @j nvarchar(max) = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(@iDuLieu,
                    '$.Id', CAST(@BcId AS varchar(36))), '$.Loai', @Loai), '$.TuNgay', CONVERT(varchar(10), @Tu, 23)), '$.DenNgay', CONVERT(varchar(10), @Den, 23)), '$.DuAnId', CAST(@DuAnId AS varchar(36)));
        DECLARE @kq TABLE (Id varchar(36));
        INSERT @kq EXEC dbo.sp_DUAN_BaoCaoTienDo @iUserName, 'LUU', @j;
        SELECT @BcId = Id FROM @kq;
        UPDATE dbo.DUAN_BAOCAO_TIENDO SET DeXuat = @DeXuat, ThoiHanMongMuon = @Han, CanChiDao = @ChiDao WHERE Id = @BcId;
        IF @Tt = 1
        BEGIN
            -- gửi xong: đóng lời nhắc báo cáo tuần này của dự án
            UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Đã gửi báo cáo dự án.', NgayXong = GETDATE(), NguoiXong = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE RefType = 'DUAN_BAOCAO_NHAC' AND RefId = @DuAnId AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;
            -- «Cần Ban Giám đốc chỉ đạo»: việc cho từng người Ban Giám đốc (một lần mỗi báo cáo)
            IF @ChiDao = 1
                INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
                SELECT 'DUAN_BAOCAO', @DuAnId, LEFT(ISNULL(d.MaDuAn + N' · ', N'') + ISNULL(d.TenDuAn, N''), 500),
                       '/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(@DuAnId AS varchar(36))) + '&tab=baocao', 'VIEC',
                       LEFT(N'[Cần chỉ đạo] ' + ISNULL(d.MaDuAn, N'') + N' — ' + @DeXuat, 300),
                       N'Báo cáo ' + CASE @Loai WHEN 'NGAY' THEN N'ngày ' + CONVERT(varchar(10), @Tu, 103) WHEN 'TUAN' THEN N'tuần ' + CONVERT(varchar(5), @Tu, 103) + N'–' + CONVERT(varchar(10), @Den, 103) ELSE N'tháng ' + RIGHT(CONVERT(varchar(10), @Tu, 103), 7) END
                         + N' đề nghị Ban Giám đốc chỉ đạo:' + NCHAR(10) + @DeXuat
                         + ISNULL(NCHAR(10) + N'Khó khăn: ' + NULLIF(JSON_VALUE(@iDuLieu, '$.KhoKhan'), N''), N''),
                       ISNULL(@Han, DATEADD(DAY, 3, @Today)), t.Id, 1, GETDATE(), @iUserName
                FROM dbo.DUAN_QUANLYDUAN d CROSS JOIN dbo.TAIKHOAN t
                WHERE d.Id = @DuAnId AND t.IsActived = 1 AND ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_QCV_LaBanGiamDoc(t.UserName) = 1
                  AND NOT EXISTS (SELECT 1 FROM dbo.HT_HOATDONG h WHERE h.RefType = 'DUAN_BAOCAO' AND h.RefId = @DuAnId AND h.NguoiDuocGiaoId = t.Id
                                    AND h.TieuDe LIKE N'[[]Cần chỉ đạo]%' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0
                                    AND h.NgayTao >= (SELECT x.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO x WHERE x.Id = @BcId));   -- một việc chỉ đạo đang mở / báo cáo
        END
        SET @iLenh = 'bcn-bc';
        SET @iDuLieu = JSON_MODIFY(@iDuLieu, '$.Id', CAST(@BcId AS varchar(36)));
    END

    IF @iLenh = 'bcn-bc'
    BEGIN
        DECLARE @NguoiCC int, @NguoiDA int, @Gio decimal(18,2);
        SELECT @NguoiCC = COUNT(DISTINCT c.NhanSuId), @Gio = SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0))
        FROM dbo.CHAMCONGNHANSUCHINHLY c LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @Tu AND @Den;
        SELECT @NguoiDA = COUNT(DISTINCT n.NhanSuId) FROM dbo.HR_NHANSU_DUAN n
        WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND (n.TuNgay IS NULL OR n.TuNgay <= @Den) AND (n.DenNgay IS NULL OR n.DenNgay >= @Tu);
        DECLARE @BcHt uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier);
        -- 0: kỳ + chỉ số chung + bản báo cáo của tôi cho kỳ này (nháp hoặc đã gửi)
        SELECT @Loai Loai, @Tu TuNgay, @Den DenNgay, CAST(@DuAnId AS varchar(36)) DuAnId, d.MaDuAn, d.TenDuAn,
               ISNULL(@NguoiCC, 0) NhanSuLam, CASE WHEN ISNULL(@NguoiDA, 0) < ISNULL(@NguoiCC, 0) THEN ISNULL(@NguoiCC, 0) ELSE ISNULL(@NguoiDA, 0) END NhanSuTong,
               ISNULL(@Gio, 0) GioCong,
               (SELECT COUNT(*) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @DuAnId) SoDongKH,
               -- gắn Kế hoạch chi phí: bản ĐÃ DUYỆT mới nhất (như Chốt việc định kỳ); không có kế hoạch → màn ẩn phần hạng mục
               CAST(kh.Id AS varchar(36)) KeHoachId, kh.PhienBan PhienBanKH, kh.TrangThai TrangThaiKH, kh.NgayDuyet NgayDuyetKH, CAST(kh.NguoiDuyet AS nvarchar(256)) NguoiDuyetKH,
               CAST(b.Id AS varchar(36)) Id, b.TrangThai, b.NoiDung, b.KhoKhan, b.DeXuat, b.KeHoachTiep, b.ThoiHanMongMuon, b.CanChiDao, b.KhoiLuong, b.NgaySua, b.NgayTao
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 k.Id, k.PhienBan, k.TrangThai, k.NgayDuyet, k.NguoiDuyet FROM dbo.DUAN_KEHOACH_CHIPHI k
                     WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0
                     ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC) kh
        OUTER APPLY (SELECT TOP 1 * FROM dbo.DUAN_BAOCAO_TIENDO x
                     WHERE x.DuAnId = d.Id AND x.IsDeleted = 0 AND x.NguoiTao = @iUserName
                       AND ((@BcHt IS NOT NULL AND x.Id = @BcHt) OR (@BcHt IS NULL AND x.Loai = @Loai AND x.TuNgay = @Tu AND x.DenNgay = @Den))
                     ORDER BY x.NgayTao DESC) b
        WHERE d.Id = @DuAnId;
        -- 1: hạng mục theo Kế hoạch kinh phí (dự trù công việc) — cùng cách tính với «Chốt việc định kỳ»
        SELECT CAST(t.DmCongViecId AS varchar(36)) Id, t.TenGoi Ten, t.DonVi, t.KhoiLuongKH, t.ChiTieuKy, t.ThucHienKy, t.ChiTieuLuyKe, t.LuyKe, t.Nguon
        FROM dbo.fn_QCV_ChotKy_Tinh(@DuAnId, @Tu, @Den) t
        WHERE EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @DuAnId AND ISNULL(k.IsDeleted, 0) = 0)
        ORDER BY t.TenGoi;
        -- 2: các lần báo cáo đã gửi gần đây của dự án (mọi người)
        SELECT TOP 8 CAST(x.Id AS varchar(36)) Id, x.Loai, x.TuNgay, x.DenNgay, x.TienDo, x.NgayTao, x.NguoiTao, x.CanChiDao,
               LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiBaoCao
        FROM dbo.DUAN_BAOCAO_TIENDO x LEFT JOIN dbo.TAIKHOAN t ON t.UserName = x.NguoiTao AND ISNULL(t.IsDeleted, 0) = 0
        WHERE x.DuAnId = @DuAnId AND x.IsDeleted = 0 AND x.TrangThai = 1
        ORDER BY x.NgayTao DESC;
        RETURN;
    END
    IF dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @iUserName) = 0
        THROW 50452, N'Bạn không được phân công báo cáo dự án này (người báo cáo / quản lý / chủ trì).', 1;

    /* bcn-cv: công việc của dự án (chưa xoá) — việc có khối lượng kế hoạch lên trước */
    IF @iLenh = 'bcn-cv'
    BEGIN
        SELECT CAST(c.Id AS varchar(36)) Id, c.TenCongViec, c.TrangThaiId, k.DonVi, k.KhoiLuongKH, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam,
               LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) NguoiThucHien
        FROM dbo.DUAN_QUANLYCONGVIEC c
        LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0
          AND (k.KhoiLuongKH > 0 OR c.TrangThaiId <> 6)
        ORDER BY CASE WHEN k.KhoiLuongKH > 0 THEN 0 ELSE 1 END, c.TenCongViec;
        RETURN;
    END;

    IF @iCongViecId IS NULL THROW 50453, N'Chọn công việc cần báo cáo.', 1;

    /* bcn-gui: luỹ kế chỉ tăng; cập nhật tiến độ; đóng lời nhắc báo cáo tuần này của dự án */
    IF @iLenh = 'bcn-gui'
    BEGIN
        DECLARE @lk decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongLuyKe') AS decimal(18,3)),
                @nd nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.NoiDung'))), N'');
        IF @nd IS NULL THROW 50454, N'Nhập nội dung báo cáo.', 1;
        IF @lk IS NOT NULL AND @lk < 0 THROW 50408, N'Khối lượng không được âm.', 1;
        DECLARE @cu decimal(18,3) = ISNULL((SELECT KhoiLuongDaLam FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId), 0);
        IF @lk IS NOT NULL AND @lk < @cu
        BEGIN
            DECLARE @tb nvarchar(300) = N'Khối lượng báo cáo là số luỹ kế, chỉ được tăng: lần trước đã báo ' + FORMAT(@cu, 'N0', 'vi-VN') + N'.';
            THROW 50409, @tb, 1;
        END
        BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_BAOCAO (CongViecId, Loai, KhoiLuongLuyKe, TangThem, NoiDung, Nhap, NguoiTao)
            VALUES (@iCongViecId, 'TIENDO', @lk, CASE WHEN @lk IS NOT NULL THEN @lk - @cu END, @nd, 0, @iUserName);
            IF @lk IS NOT NULL
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId)
                    UPDATE dbo.DUAN_CONGVIEC_KHOILUONG SET KhoiLuongDaLam = @lk, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE CongViecId = @iCongViecId;
                ELSE
                    INSERT dbo.DUAN_CONGVIEC_KHOILUONG (CongViecId, KhoiLuongDaLam, NguoiTao) VALUES (@iCongViecId, @lk, @iUserName);
                UPDATE c SET TienDo = CASE WHEN k.KhoiLuongKH > 0 THEN CAST(CASE WHEN @lk >= k.KhoiLuongKH THEN 100 ELSE ROUND(@lk * 100.0 / k.KhoiLuongKH, 1) END AS float) ELSE c.TienDo END,
                             NgaySua = GETDATE(), NguoiSua = @iUserName
                FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
            END
            UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Đã gửi báo cáo nhanh.', NgayXong = GETDATE(), NguoiXong = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            WHERE RefType = 'DUAN_BAOCAO_NHAC' AND RefId = @DuAnId AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;
        COMMIT;
        SET @iLenh = 'bcn-ls';
    END;

    /* bcn-ls: khối lượng + lịch sử các lần báo cáo (đã gửi) của công việc */
    IF @iLenh = 'bcn-ls'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND DuAnId = @DuAnId) THROW 50455, N'Công việc không thuộc dự án.', 1;
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, k.DonVi, k.KhoiLuongKH, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam
        FROM (SELECT 1 x) o LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = @iCongViecId;
        SELECT CAST(b.Id AS varchar(36)) Id, b.Loai, b.KhoiLuongLuyKe, b.TangThem, b.NoiDung, b.Nhap, b.NgayTao, b.NguoiTao
        FROM dbo.DUAN_CONGVIEC_BAOCAO b
        WHERE b.CongViecId = @iCongViecId AND b.IsDeleted = 0 AND b.Nhap = 0
        ORDER BY b.NgayTao DESC;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END

GO

CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_BaoCaoTuan_NhacGoc
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE()), @nt NVARCHAR(256) = N'he-thong:nhacbs-baocaotuan';
    IF dbo.fn_HT_NhacBoSung_So('$.BaoCaoTuan.Bat', 1) = 0
    BEGIN
        UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaAn = 1 WHERE NguoiTao = @nt AND ISNULL(DaAn, 0) = 0;
        SELECT 0 SoChuong; RETURN;
    END
    -- tuần như sp_DUAN_BaoCao_NhacTuan (thứ Hai, độc lập @@DATEFIRST)
    DECLARE @Today DATE = CAST(@bg AS DATE);
    DECLARE @Monday DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7), @Today);
    DECLARE @Label VARCHAR(20) = CAST(DATEPART(ISO_WEEK, @Monday) AS VARCHAR(2)) + '/' + CAST(YEAR(DATEADD(DAY, 3, @Monday)) AS VARCHAR(4));

    -- việc nhắc báo cáo tuần đang mở của tuần này (do chức năng sẵn có tạo); dự án đã có báo cáo tuần thì bỏ dù việc chưa đóng
    SELECT h.NguoiDuocGiaoId UserId, h.RefType, h.RefId, h.RefTen, h.RefUrl, h.TieuDe, h.NoiDung
    INTO #h
    FROM dbo.HT_HOATDONG h
    WHERE h.RefType IN ('DUAN_BAOCAO_NHAC', 'DUAN_BAOCAO_NHAC_GOP') AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0
      AND h.NgayTao >= @Monday AND h.NguoiDuocGiaoId IS NOT NULL;
    DELETE x FROM #h x
    WHERE x.RefType = 'DUAN_BAOCAO_NHAC'
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = x.RefId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
                     AND ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS DATE)) >= @Monday)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
                   WHERE c.DuAnId = x.RefId AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = x.RefId AND (ISNULL(d.IsDeleted, 0) = 1 OR ISNULL(d.TrangThaiDuAnId, 0) IN (6, 8, 9))));

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    ;WITH so AS (SELECT UserId, nDa = SUM(CASE WHEN RefType = 'DUAN_BAOCAO_NHAC' THEN 1 ELSE 0 END), nGop = SUM(CASE WHEN RefType = 'DUAN_BAOCAO_NHAC_GOP' THEN 1 ELSE 0 END) FROM #h GROUP BY UserId)
    INSERT #NhacGui
    SELECT so.UserId,
           CASE WHEN so.nDa = 1 AND so.nGop = 0 THEN CONCAT(N'Lập báo cáo tuần ', @Label, N' · ', (SELECT TOP 1 LEFT(RefTen, 200) FROM #h WHERE UserId = so.UserId))
                WHEN so.nDa = 0 THEN (SELECT TOP 1 TieuDe FROM #h WHERE UserId = so.UserId AND RefType = 'DUAN_BAOCAO_NHAC_GOP')
                ELSE CONCAT(N'Lập báo cáo tuần ', @Label, N' — ', so.nDa, N' dự án', CASE WHEN so.nGop > 0 THEN N' + dự án chưa có người phụ trách' END) END,
           CASE WHEN so.nDa = 1 AND so.nGop = 0 THEN (SELECT TOP 1 NoiDung FROM #h WHERE UserId = so.UserId)
                ELSE CONCAT(N'Dự án chưa có báo cáo nhanh tuần ', @Label, N' (hạn trước 9h thứ Sáu):', NCHAR(10),
                            (SELECT STRING_AGG(CAST(N'• ' + RefTen AS NVARCHAR(MAX)), NCHAR(10)) WITHIN GROUP (ORDER BY RefTen) FROM #h WHERE UserId = so.UserId AND RefType = 'DUAN_BAOCAO_NHAC'),
                            CASE WHEN so.nGop > 0 THEN NCHAR(10) + (SELECT TOP 1 NoiDung FROM #h WHERE UserId = so.UserId AND RefType = 'DUAN_BAOCAO_NHAC_GOP') END) END,
           CASE WHEN so.nDa = 1 AND so.nGop = 0 THEN (SELECT TOP 1 RefUrl FROM #h WHERE UserId = so.UserId) ELSE N'/XuLyCongViec/Index?baocao=1' END,
           'warn', CONCAT(N'BCTUAN|', @Label, N'|', so.nDa, N'|', so.nGop)
    FROM so;

    -- đã gửi báo cáo / việc nhắc đóng / tuần mới → ẩn tin cũ
    UPDATE b SET DaAn = 1
    FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.NguoiTao = @nt AND ISNULL(b.DaAn, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM #NhacGui g WHERE g.UserId = b.UserId AND ISJSON(b.NoiDung) = 1 AND g.Khoa = JSON_VALUE(b.NoiDung, '$.Khoa'));
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'baocaotuan';
END

GO

/* 4) SP JOB — nhắc TUẦN tự động (gọi hằng giờ bởi ChuaChiScheduler, guard BaoCaoTuan:Bat).
      Mỗi dự án đang thực hiện + Bat=1: nếu đã tới thời điểm nhắc (thứ/giờ) của TUẦN hiện tại,
      chưa có báo cáo TUẦN tuần này, và chưa có lời nhắc tuần này đang mở → tạo HT_HOATDONG VIEC
      giao người phụ trách (fn_DUAN_BaoCao_NguoiPhuTrach). Chống trùng theo TieuDe tuần.  */
CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_BaoCao_NhacTuan
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @Today date = CAST(@Now AS date);
    -- thứ Hai đầu tuần (độc lập @@DATEFIRST): 0=T2..6=CN
    DECLARE @Dow int = (DATEPART(WEEKDAY, @Today) + @@DATEFIRST - 2) % 7;
    DECLARE @Monday date = DATEADD(DAY, -@Dow, @Today);
    DECLARE @Label varchar(20) = CAST(DATEPART(ISO_WEEK, @Monday) AS varchar(2)) + '/' + CAST(YEAR(DATEADD(DAY, 3, @Monday)) AS varchar(4));
    DECLARE @TieuDe nvarchar(300) = N'Lập báo cáo tuần ' + @Label;
    DECLARE @HanXuLy datetime = DATEADD(DAY, 6, CAST(@Monday AS datetime));   -- cuối tuần (CN)

    DECLARE @Url0 varchar(200) = '/XuLyCongViec/BaoCaoNhanh?duan=';
    -- 13/12/2026: một người đã báo cáo → đóng lời nhắc tuần này của MỌI người cùng dự án (nhắc việc + cửa sổ góc phải tự ẩn)
    UPDATE h SET TrangThai = 0, KetQua = N'Dự án đã có báo cáo tuần.', NgayXong = @Now, NguoiXong = N'[hệ thống]', NgaySua = @Now, NguoiSua = N'[hệ thống]'
    FROM dbo.HT_HOATDONG h
    WHERE h.RefType = 'DUAN_BAOCAO_NHAC' AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday
      AND (EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = h.RefId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
                     AND ((ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
                          OR (b.Loai IN ('NGAY', 'THANG', 'DOTXUAT') AND b.NgayTao >= @Monday)))
        OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
                   WHERE c.DuAnId = h.RefId AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday));

    DECLARE @NoiDung nvarchar(500) = N'Dự án chưa có báo cáo nhanh tuần ' + @Label + N' (hạn trước 9h thứ Sáu). Mở «Báo cáo nhanh» để lập báo cáo dự án (kết quả thực hiện, khó khăn, đề xuất, kế hoạch tiếp theo).';
    ;WITH da AS (
        SELECT d.Id AS DuAnId, d.MaDuAn, d.TenDuAn,
               ISNULL(c.ThuNhac, 6) AS ThuNhac, ISNULL(c.GioNhac, 8) AS GioNhac
        FROM dbo.DUAN_QUANLYDUAN d
        LEFT JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ISNULL(c.Bat, 1) = 1
          AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 8, 9)                 -- 6 = Hoàn thành
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)   -- chưa kết thúc
    )
    , nhan AS (   -- 13/12/2026 chủ dự án: nhắc MỌI người có vai trò (quản lý dự án PM · chủ trì · quản lý chấm công · người được phân công báo cáo);
                  -- không có ai → nhắc GỘP ở dưới cho người có quyền Cập nhật Quản lý dự án
        SELECT da.*, n.TaiKhoanId AS NguoiNhan FROM da CROSS APPLY dbo.fn_DUAN_BaoCao_NguoiNhanNhac(da.DuAnId) n
    )
    INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
    SELECT 'DUAN_BAOCAO_NHAC', da.DuAnId,
           LEFT(ISNULL(da.MaDuAn + N' · ', N'') + ISNULL(da.TenDuAn, N''), 500),
           @Url0 + LOWER(CAST(da.DuAnId AS varchar(36))),
           'VIEC', @TieuDe, @NoiDung,
           @HanXuLy, da.NguoiNhan, 1, @Now, N'[hệ thống]'
    FROM nhan da
    WHERE 1 = 1
      -- đã tới thời điểm nhắc của tuần này (thứ + giờ cấu hình)
      AND @Now >= DATEADD(HOUR, da.GioNhac, DATEADD(DAY, CASE WHEN da.ThuNhac = 1 THEN 6 ELSE da.ThuNhac - 2 END, CAST(@Monday AS datetime)))
      -- chưa có báo cáo TUẦN tuần này (Loai TUAN hoặc cũ NULL, đã gửi)
      AND NOT EXISTS (
            SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b
            WHERE b.DuAnId = da.DuAnId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
              AND ((ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
                   OR (b.Loai IN ('NGAY', 'THANG', 'DOTXUAT') AND b.NgayTao >= @Monday)))   -- 11/12 khuya: báo cáo dự án mẫu mới (ngày / tháng) gửi trong tuần cũng tính
      -- 11/12/2026 khuya: đã có «Báo cáo nhanh» tuần này (báo cáo khối lượng một công việc bất kỳ của dự án) = đã báo cáo
      AND NOT EXISTS (
            SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = b.CongViecId
            WHERE c.DuAnId = da.DuAnId AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
      -- chưa có lời nhắc tuần này (của CHÍNH người nhận; chống trùng)
      AND NOT EXISTS (
            SELECT 1 FROM dbo.HT_HOATDONG h
            WHERE h.RefType = 'DUAN_BAOCAO_NHAC' AND h.RefId = da.DuAnId
              AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0
              AND h.TieuDe = @TieuDe AND h.NguoiDuocGiaoId = da.NguoiNhan);

    DECLARE @SoMoi int = @@ROWCOUNT;

    /* 11/12/2026 khuya (chủ dự án «Gộp mỗi người một»): dự án KHÔNG có người phụ trách (không phân công / không quản lý / không chủ trì)
       → MỖI người có quyền Cập nhật QLDA nhận MỘT lời nhắc tuần (RefType DUAN_BAOCAO_NHAC_GOP, RefId = chính người nhận) liệt kê các dự án đó.
       Lần chạy sau cập nhật lại danh sách; khi không còn dự án nào thiếu báo cáo thì tự đóng. */
    DECLARE @Gop TABLE (DuAnId uniqueidentifier, Ten nvarchar(600));
    INSERT @Gop
    SELECT d.Id, ISNULL(d.MaDuAn + N' · ', N'') + ISNULL(d.TenDuAn, N'')
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.DUAN_BAOCAO_CAUHINH c ON c.DuAnId = d.Id
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(c.Bat, 1) = 1 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 8, 9)
      AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)
      AND NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_BaoCao_NguoiNhanNhac(d.Id))
      AND @Now >= DATEADD(HOUR, ISNULL(c.GioNhac, 8), DATEADD(DAY, CASE WHEN ISNULL(c.ThuNhac, 6) = 1 THEN 6 ELSE ISNULL(c.ThuNhac, 6) - 2 END, CAST(@Monday AS datetime)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
                        AND ((ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
                             OR (b.Loai IN ('NGAY', 'THANG', 'DOTXUAT') AND b.NgayTao >= @Monday)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = b.CongViecId
                      WHERE cv.DuAnId = d.Id AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday);
    DECLARE @n int = (SELECT COUNT(*) FROM @Gop);
    DECLARE @DsGop nvarchar(max) = (SELECT STRING_AGG(CAST(N'• ' + Ten AS nvarchar(max)), NCHAR(10)) WITHIN GROUP (ORDER BY Ten) FROM @Gop);
    DECLARE @TieuDeGop nvarchar(300) = N'Lập báo cáo tuần ' + @Label + N' — ' + CAST(@n AS nvarchar(10)) + N' dự án chưa có người phụ trách';
    DECLARE @NdGop nvarchar(max) = N'Các dự án chưa có người phụ trách báo cáo (chủ trì / quản lý / người được phân công) và chưa có báo cáo tuần ' + @Label
        + N'. Bạn có quyền Quản lý dự án nên được nhắc: báo cáo nhanh hoặc phân công người báo cáo ở popup Phân công dự án.' + NCHAR(10) + ISNULL(@DsGop, N'');
    -- 16/12/2026: dự án đơn vị nào đơn vị đó nhận → danh sách riêng từng người; không còn dự án nào của mình thì đóng lời nhắc
    SELECT q.TaiKhoanId, COUNT(*) N, STRING_AGG(CAST(N'• ' + g.Ten AS nvarchar(max)), NCHAR(10)) WITHIN GROUP (ORDER BY g.Ten) Ds
    INTO #gopNguoi FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() q CROSS JOIN @Gop g CROSS APPLY dbo.fn_DUAN_DuocThay(q.TaiKhoanId, g.DuAnId) t GROUP BY q.TaiKhoanId;
    UPDATE h SET TrangThai = 0, KetQua = N'Không còn dự án của đơn vị bạn thiếu báo cáo tuần.', NgayXong = @Now, NguoiXong = N'[hệ thống]', NgaySua = @Now, NguoiSua = N'[hệ thống]'
    FROM dbo.HT_HOATDONG h WHERE @n > 0 AND h.RefType = 'DUAN_BAOCAO_NHAC_GOP' AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday
      AND NOT EXISTS (SELECT 1 FROM #gopNguoi n WHERE n.TaiKhoanId = h.RefId);
    IF @n > 0
    BEGIN
        -- cập nhật lời nhắc gộp đang mở của tuần này (danh sách mới)
        UPDATE h SET TieuDe = REPLACE(@TieuDeGop, N'— ' + CAST(@n AS nvarchar(10)) + N' dự án', N'— ' + CAST(n.N AS nvarchar(10)) + N' dự án'),
               NoiDung = REPLACE(@NdGop, ISNULL(@DsGop, N''), n.Ds), NgaySua = @Now, NguoiSua = N'[hệ thống]'
        FROM dbo.HT_HOATDONG h JOIN #gopNguoi n ON n.TaiKhoanId = h.RefId
        WHERE h.RefType = 'DUAN_BAOCAO_NHAC_GOP' AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday;
        INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
        SELECT 'DUAN_BAOCAO_NHAC_GOP', q.TaiKhoanId, N'Báo cáo nhanh tuần ' + @Label, '/XuLyCongViec/BaoCaoNhanh', 'VIEC',
               REPLACE(@TieuDeGop, N'— ' + CAST(@n AS nvarchar(10)) + N' dự án', N'— ' + CAST(q.N AS nvarchar(10)) + N' dự án'),
               REPLACE(@NdGop, ISNULL(@DsGop, N''), q.Ds), @HanXuLy, q.TaiKhoanId, 1, @Now, N'[hệ thống]'
        FROM #gopNguoi q
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_HOATDONG h WHERE h.RefType = 'DUAN_BAOCAO_NHAC_GOP' AND h.RefId = q.TaiKhoanId
                            AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday);
        SET @SoMoi += @@ROWCOUNT;
    END
    ELSE
        UPDATE dbo.HT_HOATDONG SET TrangThai = 0, KetQua = N'Các dự án đã có báo cáo tuần.', NgayXong = @Now, NguoiXong = N'[hệ thống]', NgaySua = @Now, NguoiSua = N'[hệ thống]'
        WHERE RefType = 'DUAN_BAOCAO_NHAC_GOP' AND Loai = 'VIEC' AND TrangThai = 1 AND ISNULL(IsDeleted, 0) = 0 AND NgayTao >= @Monday;

    SELECT @SoMoi AS SoNhacMoi, @Label AS Tuan;
END

GO

/* ===================================================== 1) TÍNH ẢNH CHỤP ===================================================== */
CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_CanhBao_Tinh
    @iNguoi  NVARCHAR(256) = NULL,
    @oLanId  UNIQUEIDENTIFIER = NULL OUTPUT
AS
BEGIN
    -- 15/12/2026 (duan_canhbao_tiendo_taichinh_15-12.sql): chỉ đọc nguồn sẵn có rồi ghi cờ vào DUAN_CANHBAO theo lần.
    SET NOCOUNT ON;
    EXEC sys.sp_set_session_context N'TinhToan', 1;   -- 16/12/2026: tính toán phải thấy đủ dự án mọi đơn vị; bỏ ở cuối thủ tục
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE), @lan UNIQUEIDENTIFIER = NEWID();
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_CANHBAO');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @nTre INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NguongTre') AS INT), 20),
            @nUng DECIMAL(19, 0) = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NguongUngVon') AS DECIMAL(19, 0)), 100000000),
            @nViec INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.ViecQuaHanDo') AS INT), 10);

    /* khoản treo + «sẽ vượt» (cùng nguồn 3 tab Tạm ứng / Chi phí dự án) — gọi TRƯỚC khi tạo #tatca của thủ tục này (thủ tục con tự tạo #tatca riêng) */
    CREATE TABLE #kt (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), TuChoDuyet INT, TienTuChoDuyet DECIMAL(19, 0), TuChuaChi INT, TienTuChuaChi DECIMAL(19, 0),
                      TuChuaHoan INT, TienTuChuaHoan DECIMAL(19, 0), TuQuaHan INT, TtChoDuyet INT, TienTtChoDuyet DECIMAL(19, 0), DnChoDuyet INT, TienDnChoDuyet DECIMAL(19, 0),
                      DnChuaChi INT, TienDnChuaChi DECIMAL(19, 0), SoTreo INT, TienSapChi DECIMAL(19, 0), SoNgayQuaHan INT, TinhTrang VARCHAR(20),
                      KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, ConLai FLOAT);
    INSERT #kt EXEC dbo.sp_DUAN_KhoanTreo @iLenh = 'DS', @iMucXem = 2;
    /* đợt thu / đã thu (Kế hoạch thu dự án) */
    CREATE TABLE #th (DuAnId VARCHAR(36), KeHoachThu DECIMAL(19, 0), DaThu DECIMAL(19, 0), ConPhaiThu DECIMAL(19, 0), SoDot INT, SoQuaHan INT, TienQuaHan DECIMAL(19, 0),
                      SoCanhBaoHoSo INT, NgayThuKeTiep DATE, KeHoachChi DECIMAL(19, 0));
    INSERT #th EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'DS', @iMucXem = 2;
    /* tình trạng kế hoạch chi phí mọi dự án (cùng số màn Kế hoạch chi phí) */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iMucXem = 2;

    /* giờ 60 ngày theo dự án (dự án «đang hoạt động») + việc quá hạn còn động 60 ngày */
    SELECT v.DuAnId, MAX(c.NgayHoanThanh) GioCuoi INTO #hd
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND c.NgayHoanThanh >= DATEADD(DAY, -60, @hn)
    GROUP BY v.DuAnId;
    SELECT v.DuAnId, COUNT(*) SoViec, MAX(DATEDIFF(DAY, CAST(v.DuKienDenNgay AS DATE), @hn)) TreNhat INTO #vq
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
      AND CAST(v.DuKienDenNgay AS DATE) < @hn
      AND (ISNULL(v.NgaySua, v.NgayTao) >= DATEADD(DAY, -60, @hn)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= DATEADD(DAY, -60, @hn)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)   -- việc lá
    GROUP BY v.DuAnId;

    /* 15/12 (ưu tiên số 1 theo chủ dự án — «trễ hạn công việc rất nhiều, đặc biệt là công nợ»):
       đợt thanh toán chưa thu (cùng điều kiện «Phải thu khách hàng» / N5 sp_DUAN_CongNo_GuiNhac) + dự án có giá trị HĐ mà chưa khai đợt thu */
    SELECT x.DuAnId, SoQH = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN 1 ELSE 0 END),
           SoChuaNt = SUM(CASE WHEN x.NgayDuKien < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 0 THEN 1 ELSE 0 END),
           LauNhat = MAX(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn AND dbo.fn_TC_DotPhatSinhNo(x.Id) = 1 THEN DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @hn) END),
           SoKhongNgay = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) IS NULL THEN 1 ELSE 0 END),
           TienKhongNgay = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) IS NULL THEN CAST(ISNULL(x.SoTien, 0) AS DECIMAL(19, 0)) ELSE 0 END)
    INTO #dt
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
    GROUP BY x.DuAnId;
    SELECT d.Id DuAnId, CAST(d.GiaTriHD AS DECIMAL(19, 0)) GiaTriHD INTO #hdk
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.GiaTriHD, 0) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = d.Id AND ISNULL(x.IsDeleted, 0) = 0);
    /* việc lá quá hạn > 90 ngày, 60 ngày không ai cập nhật — làm sai số «trễ hạn», cần đóng / huỷ / gia hạn */
    SELECT v.DuAnId, COUNT(*) SoViec INTO #vt
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
      AND CAST(v.DuKienDenNgay AS DATE) < DATEADD(DAY, -90, @hn)
      AND ISNULL(v.NgaySua, v.NgayTao) < DATEADD(DAY, -60, @hn)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= DATEADD(DAY, -60, @hn))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)
    GROUP BY v.DuAnId;

    /* ứng viên: dự án chưa kết thúc có ít nhất một dấu hiệu — công nợ thì cả dự án đã hoàn thành */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(d.TrangThaiDuAnId, 0) TT, CAST(d.ThoiGianBatDau AS DATE) BD, CAST(d.ThoiGianKetThuc AS DATE) KT,
           HoatDong = CAST(CASE WHEN EXISTS (SELECT 1 FROM #hd h WHERE h.DuAnId = d.Id)
                                  OR EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND k.TinhTrang IN ('VUOT', 'SAP_VUOT')) THEN 1 ELSE 0 END AS BIT)
    INTO #u
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
      AND (ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9) OR EXISTS (SELECT 1 FROM #dt t WHERE t.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #hdk t WHERE t.DuAnId = d.Id))
      AND (EXISTS (SELECT 1 FROM #hd h WHERE h.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #dt t WHERE t.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #hdk t WHERE t.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #vt t WHERE t.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #vq q WHERE q.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND (k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR k.LoiNhuanUoc < 0))
           OR EXISTS (SELECT 1 FROM #kt t WHERE t.DuAnId = CAST(d.Id AS VARCHAR(36)) AND (t.TuQuaHan > 0 OR t.TinhTrang = 'SE_VUOT'))
           OR EXISTS (SELECT 1 FROM #th t WHERE t.DuAnId = CAST(d.Id AS VARCHAR(36)) AND t.SoQuaHan > 0)
           OR (CAST(d.ThoiGianKetThuc AS DATE) < @hn AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (3, 4)));

    /* số đo từng dự án (quỹ giờ / tiến độ chỉ tính cho dự án đang hoạt động — như «Dự án có cờ») */
    SELECT u.*, s.GioDaLam, s.LaNoiBo, k.TinhTrang, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ThucTe,
           CAST(k.TyLeDung AS DECIMAL(9, 1)) TyLe, CAST(k.LoiNhuanUoc AS DECIMAL(19, 0)) LoiNhuanUoc,
           CAST(q.QuyGio AS DECIMAL(18, 1)) QuyGio, td.TienDo
    INTO #p
    FROM #u u
    CROSS APPLY dbo.fn_DUAN_SucKhoe(u.Id) s
    LEFT JOIN #tatca k ON k.DuAnId = CAST(u.Id AS VARCHAR(36))
    OUTER APPLY (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(u.Id, k.KeHoach) WHERE LaTong = 1 AND u.HoatDong = 1) q
    OUTER APPLY (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(u.Id) WHERE u.HoatDong = 1) td;

    CREATE TABLE #c (DuAnId UNIQUEIDENTIFIER, Nhom VARCHAR(10), Ma VARCHAR(30), Muc VARCHAR(4), NoiDung NVARCHAR(500), SoTien DECIMAL(19, 0), Url NVARCHAR(300));
    DECLARE @tr NVARCHAR(10) = N' tr';

    /* ---------- TIẾN ĐỘ ---------- */
    INSERT #c SELECT p.Id, 'TIENDO', 'DUAN_QUAHAN', 'DO',
           CONCAT(N'Quá hạn ', DATEDIFF(DAY, p.KT, @hn), N' ngày (kết thúc ', CONVERT(VARCHAR(10), p.KT, 103), N')',
                  CASE WHEN p.TienDo IS NOT NULL THEN CONCAT(N' · tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%') END), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.KT < @hn AND p.TT NOT IN (3, 4, 6, 8, 9);
    INSERT #c SELECT p.Id, 'TIENDO', 'DUBAO_TRE', 'VANG',
           CONCAT(N'Đã qua ', FORMAT(x.DaQua, '0'), N'% thời gian nhưng tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'% (kết thúc ', CONVERT(VARCHAR(10), p.KT, 103), N')'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT DaQua = DATEDIFF(DAY, p.BD, @hn) * 100.0 / NULLIF(DATEDIFF(DAY, p.BD, p.KT), 0)) x
    WHERE p.TT NOT IN (3, 4, 6, 8, 9) AND p.KT >= @hn AND p.BD < @hn AND p.TienDo IS NOT NULL AND x.DaQua - p.TienDo >= @nTre;
    INSERT #c SELECT p.Id, 'TIENDO', 'VIEC_QUAHAN', CASE WHEN q.SoViec >= @nViec THEN 'DO' ELSE 'VANG' END,
           CONCAT(q.SoViec, N' việc quá hạn chưa trình (trễ nhất ', q.TreNhat, N' ngày)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #vq q ON q.DuAnId = p.Id;
    INSERT #c SELECT p.Id, 'TIENDO', 'VIEC_TON', 'VANG',
           CONCAT(q.SoViec, N' việc quá hạn trên 90 ngày, 60 ngày không ai cập nhật — đóng / huỷ / gia hạn để số trễ hạn đúng'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #vt q ON q.DuAnId = p.Id;
    INSERT #c SELECT p.Id, 'TIENDO', 'QUY_GIO', CASE WHEN p.GioDaLam > p.QuyGio THEN 'DO' ELSE 'VANG' END,
           CONCAT(CASE WHEN p.GioDaLam > p.QuyGio THEN N'Vượt quỹ giờ: ' ELSE N'Quỹ giờ đã dùng ' END, FORMAT(p.GioDaLam, '0.#', 'vi-VN'), N' / ', FORMAT(p.QuyGio, '0.#', 'vi-VN'),
                  N' giờ (', FORMAT(p.GioDaLam * 100.0 / p.QuyGio, '0'), N'%)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.QuyGio > 0 AND p.GioDaLam >= p.QuyGio * 0.8;
    INSERT #c SELECT p.Id, 'TIENDO', 'DUBAO_GIO', 'VANG',
           CONCAT(N'Dự báo khi xong ', FORMAT(x.Eac, '0'), N' giờ — vượt quỹ ', FORMAT(x.Eac - p.QuyGio, '0'), N' giờ (tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT Eac = p.GioDaLam * 100.0 / p.TienDo) x
    WHERE p.TienDo >= 10 AND p.QuyGio > 0 AND p.GioDaLam > 0 AND p.GioDaLam <= p.QuyGio AND x.Eac > p.QuyGio;

    /* ---------- CHI PHÍ (Kế toán) ---------- */
    INSERT #c SELECT p.Id, 'CHIPHI', 'KH_VUOT', 'DO',
           CONCAT(N'Vượt kế hoạch chi phí: đã chi ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), @tr, N' / kế hoạch ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr,
                  CASE WHEN p.TyLe IS NOT NULL THEN CONCAT(N' (', FORMAT(p.TyLe, '0.#', 'vi-VN'), N'%)') END),
           p.ThucTe - p.KeHoach, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.TinhTrang = 'VUOT';
    INSERT #c SELECT p.Id, 'CHIPHI', 'KH_SAPVUOT', 'VANG',
           CASE WHEN t.TinhTrang = 'SE_VUOT'
                THEN CONCAT(N'Cộng khoản tạm ứng / đề nghị đang chờ (', FORMAT(t.TienSapChi / 1e6, 'N1', 'vi-VN'), @tr, N') sẽ vượt kế hoạch ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr)
                ELSE CONCAT(N'Sắp vượt kế hoạch chi phí: đã dùng ', FORMAT(p.TyLe, '0.#', 'vi-VN'), N'% (', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), N' / ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr, N')') END,
           CASE WHEN t.TinhTrang = 'SE_VUOT' THEN t.TienSapChi END, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p LEFT JOIN #kt t ON t.DuAnId = CAST(p.Id AS VARCHAR(36))
    WHERE ISNULL(p.TinhTrang, '') <> 'VUOT' AND (p.TinhTrang = 'SAP_VUOT' OR t.TinhTrang = 'SE_VUOT');
    INSERT #c SELECT p.Id, 'CHIPHI', 'CHUA_DUTRU', 'VANG',
           CASE WHEN p.TinhTrang = 'PS_KHONG_KH' THEN CONCAT(N'Đã phát sinh ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), @tr, N' chi phí nhưng chưa lập kế hoạch chi phí')
                ELSE CONCAT(N'Đã ghi ', FORMAT(p.GioDaLam, '0.#', 'vi-VN'), N' giờ công nhưng chưa lập kế hoạch chi phí') END,
           CASE WHEN p.TinhTrang = 'PS_KHONG_KH' THEN p.ThucTe END, N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p
    WHERE ISNULL(p.LaNoiBo, 0) = 0 AND (p.TinhTrang = 'PS_KHONG_KH' OR (ISNULL(p.TinhTrang, 'CHUA_KH') = 'CHUA_KH' AND p.HoatDong = 1 AND p.GioDaLam > 0));
    INSERT #c SELECT p.Id, 'CHIPHI', 'DUBAO_TIEN', 'VANG',
           CONCAT(N'Dự báo khi xong chi ', FORMAT(x.Eac / 1e6, 'N1', 'vi-VN'), @tr, N' — vượt kế hoạch ', FORMAT((x.Eac - p.KeHoach) / 1e6, 'N1', 'vi-VN'), @tr,
                  N' (tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%)'), CAST(x.Eac - p.KeHoach AS DECIMAL(19, 0)), N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT Eac = p.ThucTe * 100.0 / NULLIF(p.TienDo, 0)) x
    WHERE p.TienDo >= 10 AND p.ThucTe > 0 AND p.KeHoach > 0 AND ISNULL(p.TinhTrang, '') NOT IN ('VUOT') AND x.Eac > p.KeHoach;
    INSERT #c SELECT p.Id, 'CHIPHI', 'TU_QUAHAN', 'VANG',
           CONCAT(t.TuQuaHan, N' tạm ứng quá ', t.SoNgayQuaHan, N' ngày chưa hoàn ứng (tổng tạm ứng chưa hoàn ', FORMAT(t.TienTuChuaHoan / 1e6, 'N1', 'vi-VN'), @tr, N')'),
           t.TienTuChuaHoan, N'/QuanLyTamUng/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #kt t ON t.DuAnId = CAST(p.Id AS VARCHAR(36)) WHERE t.TuQuaHan > 0;

    /* ---------- DÒNG TIỀN (Tài chính) ---------- */
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_QUAHAN', 'DO',
           CONCAT(t.SoQuaHan, N' đợt thu quá hạn — còn phải thu ', FORMAT(t.TienQuaHan / 1e6, 'N1', 'vi-VN'), @tr,
                  CASE WHEN x.LauNhat IS NOT NULL THEN CONCAT(N', lâu nhất ', x.LauNhat, N' ngày') END), t.TienQuaHan,
           N'/ChiPhiDuAn/CongNo'
    FROM #p p JOIN #th t ON t.DuAnId = CAST(p.Id AS VARCHAR(36)) LEFT JOIN #dt x ON x.DuAnId = p.Id WHERE t.SoQuaHan > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_CHUANT', 'VANG', CONCAT(x.SoChuaNt, N' đợt thu quá ngày kế hoạch mà chưa nghiệm thu — hoàn thiện nghiệm thu để đề nghị thanh toán'),
           NULL, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #dt x ON x.DuAnId = p.Id WHERE x.SoChuaNt > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_KHONGNGAY', CASE WHEN p.TT IN (6, 9) OR p.KT < @hn THEN 'DO' ELSE 'VANG' END,
           CONCAT(x.SoKhongNgay, N' đợt thu chưa có ngày dự kiến / nghiệm thu (', FORMAT(x.TienKhongNgay / 1e6, 'N1', 'vi-VN'), @tr, N') — không biết khi nào quá hạn'),
           x.TienKhongNgay, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #dt x ON x.DuAnId = p.Id WHERE x.SoKhongNgay > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_CHUAKHAI', CASE WHEN p.TT IN (6, 9) OR p.KT < @hn THEN 'DO' ELSE 'VANG' END,
           CONCAT(N'Hợp đồng ', FORMAT(h.GiaTriHD / 1e6, 'N1', 'vi-VN'), @tr, N' chưa khai đợt thu — chưa theo dõi được công nợ', CASE WHEN p.TT IN (6, 9) OR p.KT < @hn THEN N' (dự án đã kết thúc)' END),
           h.GiaTriHD, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #hdk h ON h.DuAnId = p.Id WHERE ISNULL(p.LaNoiBo, 0) = 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'UNG_VON', 'VANG',
           CONCAT(N'Đang ứng vốn ', FORMAT((p.ThucTe - ISNULL(t.DaThu, 0)) / 1e6, 'N1', 'vi-VN'), @tr, N' (đã chi ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), N' · đã thu ',
                  FORMAT(ISNULL(t.DaThu, 0) / 1e6, 'N1', 'vi-VN'), @tr, N')'), p.ThucTe - ISNULL(t.DaThu, 0), N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p LEFT JOIN #th t ON t.DuAnId = CAST(p.Id AS VARCHAR(36))
    WHERE ISNULL(p.LaNoiBo, 0) = 0 AND p.ThucTe - ISNULL(t.DaThu, 0) >= @nUng;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'UOC_LO', 'DO',
           CONCAT(N'Ước lỗ khi kết thúc ', FORMAT(-p.LoiNhuanUoc / 1e6, 'N1', 'vi-VN'), @tr), -p.LoiNhuanUoc, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.LoiNhuanUoc < 0 AND ISNULL(p.LaNoiBo, 0) = 0;

    INSERT dbo.DUAN_CANHBAO_LAN (LanId, Ngay, NgayTinh, NguoiChay, NguoiRls, SoDuAn, SoCo, ThoiGianMs)
    VALUES (@lan, @hn, @bg, @iNguoi, CAST(SESSION_CONTEXT(N'UserId') AS NVARCHAR(64)), (SELECT COUNT(DISTINCT DuAnId) FROM #c), (SELECT COUNT(*) FROM #c), DATEDIFF(MILLISECOND, @bg, GETDATE()));
    INSERT dbo.DUAN_CANHBAO (LanId, DuAnId, Nhom, Ma, Muc, NoiDung, SoTien, Url)
    SELECT @lan, DuAnId, Nhom, Ma, Muc, LEFT(NoiDung, 500), SoTien, Url FROM #c;
    UPDATE dbo.DUAN_CANHBAO_LAN SET ThoiGianMs = DATEDIFF(MILLISECOND, @bg, GETDATE()) WHERE LanId = @lan;

    /* dọn: ảnh chụp > 45 ngày (giữ lần đã gửi chuông gần nhất để so «cờ mới») + lần tính lại trong ngày đã cũ (giữ lần mới nhất mỗi người / ngày) */
    DELETE c FROM dbo.DUAN_CANHBAO c JOIN dbo.DUAN_CANHBAO_LAN l ON l.LanId = c.LanId
    WHERE (l.Ngay < DATEADD(DAY, -45, @hn) OR (l.Ngay < @hn AND l.DaGui = 0))
      AND l.LanId <> ISNULL((SELECT TOP 1 LanId FROM dbo.DUAN_CANHBAO_LAN WHERE DaGui = 1 ORDER BY NgayTinh DESC), '00000000-0000-0000-0000-000000000000');
    DELETE l FROM dbo.DUAN_CANHBAO_LAN l WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CANHBAO c WHERE c.LanId = l.LanId) AND l.LanId <> @lan AND l.Ngay < @hn;
    DELETE dbo.DUAN_CANHBAO_AI WHERE Ngay < DATEADD(DAY, -45, @hn);
    SET @oLanId = @lan;
    EXEC sys.sp_set_session_context N'TinhToan', NULL;
END

GO

/* 2) N2 — bỏ phần quá hạn khi QuaHanThieuTT bật (bản gốc: _saoluu_nhac_quahan_thieutt_truoc_12-12.sql) */
/* ---------- N2: hạn dự án ---------- */
CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_HanDuAn_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HanDuAn.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @truoc INT = dbo.fn_HT_NhacBoSung_So('$.HanDuAn.TruocNgay', 7),
            @lenCeo INT = dbo.fn_HT_NhacBoSung_So('$.HanDuAn.LenCeoNgay', 7),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    SELECT da.Id, da.MaDuAn, NhanId = ISNULL(ct.Id, @ceo), CoChuTri = CAST(CASE WHEN ct.Id IS NULL THEN 0 ELSE 1 END AS BIT), ConLai = DATEDIFF(DAY, @ngay, da.ThoiGianKetThuc), Han = CAST(da.ThoiGianKetThuc AS DATE)
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.IsActived, 1) = 1 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 8, 9) AND da.ThoiGianKetThuc IS NOT NULL
      AND DATEDIFF(DAY, @ngay, da.ThoiGianKetThuc) <= @truoc;
    IF NOT EXISTS (SELECT 1 FROM #da) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    -- mốc còn @truoc ngày / hết hạn hôm nay: mỗi dự án một chuông / mốc
    INSERT #NhacGui
    SELECT d.NhanId, CASE WHEN d.ConLai = 0 THEN N'Dự án hết hạn hôm nay · ' ELSE CONCAT(N'Dự án còn ', d.ConLai, N' ngày đến hạn · ') END + ISNULL(d.MaDuAn, N''),
           CONCAT(N'Dự án ', ISNULL(d.MaDuAn, N''), N' kết thúc theo kế hoạch ngày ', CONVERT(VARCHAR(10), d.Han, 103),
                  N'. Cập nhật tiến độ, gia hạn hoặc chuyển trạng thái Kết thúc nếu đã xong.'),
           N'/QuanLyDuAn_QuaHan', CASE WHEN d.ConLai = 0 THEN 'bad' ELSE 'warn' END,
           CONCAT(N'HANDA|', CAST(d.Id AS VARCHAR(36)), N'|', CONVERT(CHAR(8), d.Han, 112), N'|', d.ConLai)
    FROM #da d WHERE d.ConLai IN (@truoc, 0);
    -- đã quá hạn: chủ trì một tin gộp / tuần
    -- 12/12/2026: khi bật «Dự án quá hạn / thiếu thông tin» (NHAC_BOSUNG.QuaHanThieuTT, mặc định bật) thì phần quá hạn do sp_DUAN_QuaHanThieuTT_GuiNhac gửi mỗi ngày → bỏ ở đây để không báo trùng
    IF dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.Bat', 1) = 0
    INSERT #NhacGui
    SELECT d.NhanId, CONCAT(COUNT(*), N' dự án bạn chủ trì đã quá hạn'),
           CONCAT(STRING_AGG(CAST(CONCAT(ISNULL(d.MaDuAn, N'?'), N' (', -d.ConLai, N' ngày)') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY d.ConLai),
                  N'. Gia hạn ngày kết thúc hoặc chuyển trạng thái Kết thúc để hết nhắc.'),
           N'/QuanLyDuAn_QuaHan', 'bad', CONCAT(N'HANDA-QUA|', @tuan)
    FROM #da d WHERE d.ConLai < 0 AND d.CoChuTri = 1 GROUP BY d.NhanId;   -- dự án chưa chủ trì: nằm trong tin tổng của ceo
    -- quá @lenCeo ngày: ceo một tin gộp / tuần — 10 dự án lâu nhất + số chưa có chủ trì
    DECLARE @nCeo INT = (SELECT COUNT(*) FROM #da WHERE ConLai <= -@lenCeo), @nKoCt INT = (SELECT COUNT(*) FROM #da WHERE ConLai < 0 AND CoChuTri = 0);
    IF @nCeo > 0 AND @ceo IS NOT NULL AND dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.Bat', 1) = 0
        INSERT #NhacGui
        SELECT @ceo, CONCAT(@nCeo, N' dự án quá hạn trên ', @lenCeo, N' ngày', CASE WHEN @nKoCt > 0 THEN CONCAT(N' (', @nKoCt, N' chưa có chủ trì)') END),
               CONCAT(N'Lâu nhất: ', STRING_AGG(CAST(CONCAT(ISNULL(z.MaDuAn, N'?'), N' (', -z.ConLai, N' ngày', CASE WHEN z.CoChuTri = 0 THEN N', chưa chủ trì' END, N')') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY z.ConLai),
                      N'. Gia hạn, giao chủ trì hoặc chuyển trạng thái Kết thúc ở màn Dự án quá hạn.'),
               N'/QuanLyDuAn_QuaHan', 'bad', CONCAT(N'HANDA-CEO|', @tuan)
        FROM (SELECT TOP 10 MaDuAn, ConLai, CoChuTri FROM #da WHERE ConLai <= -@lenCeo ORDER BY ConLai) z;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'handuan';
END

GO
/* duan_khth_nhachan_15-12.sql — Cập nhật dự án › 03. Kế hoạch thực hiện: NHẮC HẠN CÔNG VIỆC CHO NGƯỜI PHỤ TRÁCH
   Chủ dự án 15/12 «làm tiếp tab Kế hoạch» (nguyên tắc «quan trọng thì nhắc»; như Asana / MS Project «due date reminder»).
   - sp_DUAN_KHTH_NhacHan (job NhacVanHanh 30′, ngày T2–T6 từ GioGui giờ của «Nhắc bổ sung»):
       * người phụ trách (DUAN_KHTH_PHUTRACH) — MỘT chuông / người / ngày gộp mọi dự án: việc bắt đầu ngày mai, còn ≤ TruocNgay ngày đến hạn,
         đã quá hạn (mỗi ngày đến khi xong / dời ngày);
       * chủ trì dự án — MỘT chuông / người / ngày: việc của người khác quá hạn ≥ LenChuTriNgay ngày.
     «Xong» = % tự khai mới nhất ≥ 100 (DUAN_KHTH_TIENDO) hoặc sản lượng chấm công ≥ khối lượng (cùng cách tab Kế hoạch tính).
     Bỏ dự án đã xoá / kết thúc (TrangThaiDuAnId 6). Link /QuanLyDuAn/Index?sua=<dự án>&kh=1 (mở tab Kế hoạch, lọc việc của mình).
   - Cấu hình: Cấu hình chung › «Nhắc bổ sung» › dòng «Hạn công việc trong kế hoạch dự án» = khoá NHAC_BOSUNG.HanViecKH {Bat, TruocNgay 2, LenChuTriNgay 3}
     (thiếu khoá = bật, số mặc định; đọc bằng fn_HT_NhacBoSung_So sẵn có).
   Idempotent. Đã chạy: DEV ✓ 15/12 (md5 3A6EEC16…, thử ngày giả lập + đã dọn) · PROD ✓ 15/12 (chủ dự án «Chạy PROD», md5 khớp DEV). Không đổi dữ liệu nghiệp vụ (chỉ thêm chuông, chống trùng theo Khoa / ngày).
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_KHTH_NhacHan; xoá chuông: DELETE DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-khth-hanviec'.
*/
CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_KHTH_NhacHan
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HanViecKH.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    IF (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7 >= 5 RETURN;   -- T7, CN không nhắc
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @truoc INT = dbo.fn_HT_NhacBoSung_So('$.HanViecKH.TruocNgay', 2),
            @lenCt INT = dbo.fn_HT_NhacBoSung_So('$.HanViecKH.LenChuTriNgay', 3);

    -- việc có người phụ trách, cửa sổ thời gian đáng nhắc
    -- ngày kết thúc trống thì tính như màn hình: bắt đầu + ⌈khối lượng ÷ (năng suất × nhân sự)⌉ − 1 (ngày lịch; màn hình theo lịch làm việc nên có thể lệch vài ngày)
    SELECT p.DuAnId, p.DongId, p.TaiKhoanId, k.TenGoi, k.CongViecId, k.KhoiLuong,
           TuNgay = CAST(k.TuNgay AS DATE),
           DenNgay = COALESCE(CAST(k.DenNgay AS DATE),
                     CASE WHEN k.TuNgay IS NOT NULL AND k.KhoiLuong > 0 AND k.NangSuat > 0 AND k.NhanSu > 0
                          THEN DATEADD(DAY, CAST(CEILING(k.KhoiLuong / (k.NangSuat * k.NhanSu)) AS INT) - 1, CAST(k.TuNgay AS DATE)) END),
           da.MaDuAn, da.TenDuAn, da.NguoiChuTriId
    INTO #v0
    FROM dbo.DUAN_KHTH_PHUTRACH p
    JOIN dbo.DUAN_KEHOACH_THUCHIEN k ON k.Id = p.DongId AND k.DuAnId = p.DuAnId AND k.ChaId IS NOT NULL
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = p.DuAnId AND ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 9)
    JOIN dbo.TAIKHOAN a ON a.Id = p.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    SELECT * INTO #v FROM #v0
    WHERE DenNgay IS NOT NULL
      AND (DenNgay <= DATEADD(DAY, @truoc, @ngay) OR TuNgay = DATEADD(DAY, 1, @ngay))
      AND DenNgay >= DATEADD(DAY, -90, @ngay);   -- quá 90 ngày coi như bỏ quên — không nhắc mãi
    IF NOT EXISTS (SELECT 1 FROM #v) RETURN;

    -- bỏ việc đã xong: % tự khai ≥ 100 hoặc sản lượng chấm công ≥ khối lượng
    DELETE v FROM #v v
    WHERE ISNULL((SELECT TOP 1 t.PhanTram FROM dbo.DUAN_KHTH_TIENDO t WHERE t.DuAnId = v.DuAnId AND t.DongId = v.DongId ORDER BY t.Ngay DESC), 0) >= 100
       OR (ISNULL(v.KhoiLuong, 0) > 0 AND v.CongViecId IS NOT NULL AND
           (SELECT SUM(ISNULL(cv.KLuong, 0) + ISNULL(cv.OT_KLuong, 0))
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cv ON cv.ChamCongId = c.Id AND ISNULL(cv.IsDeleted, 0) = 0
            WHERE c.DuAnId = v.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND cv.CongViecId = v.CongViecId) >= v.KhoiLuong);
    IF NOT EXISTS (SELECT 1 FROM #v) RETURN;

    ALTER TABLE #v ADD Loai TINYINT NULL, SoNgay INT NULL;   -- 1 quá hạn · 2 sắp đến hạn · 3 bắt đầu ngày mai
    UPDATE #v SET Loai = CASE WHEN DenNgay < @ngay THEN 1 WHEN DenNgay <= DATEADD(DAY, @truoc, @ngay) THEN 2 ELSE 3 END,
                  SoNgay = CASE WHEN DenNgay < @ngay THEN DATEDIFF(DAY, DenNgay, @ngay) ELSE DATEDIFF(DAY, @ngay, DenNgay) END;

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(300));

    -- 1) người phụ trách: một chuông / ngày; link về dự án có việc gấp nhất
    INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
    SELECT g.TaiKhoanId,
           CONCAT(N'Việc kế hoạch của bạn: ',
                  NULLIF(CONCAT(SUM(CASE WHEN g.Loai = 1 THEN 1 ELSE 0 END), N' quá hạn'), N'0 quá hạn'),
                  CASE WHEN SUM(CASE WHEN g.Loai = 1 THEN 1 ELSE 0 END) > 0 AND SUM(CASE WHEN g.Loai = 2 THEN 1 ELSE 0 END) > 0 THEN N' · ' ELSE N'' END,
                  NULLIF(CONCAT(SUM(CASE WHEN g.Loai = 2 THEN 1 ELSE 0 END), N' sắp đến hạn'), N'0 sắp đến hạn'),
                  CASE WHEN SUM(CASE WHEN g.Loai IN (1, 2) THEN 1 ELSE 0 END) > 0 AND SUM(CASE WHEN g.Loai = 3 THEN 1 ELSE 0 END) > 0 THEN N' · ' ELSE N'' END,
                  NULLIF(CONCAT(SUM(CASE WHEN g.Loai = 3 THEN 1 ELSE 0 END), N' bắt đầu ngày mai'), N'0 bắt đầu ngày mai')),
           STRING_AGG(CAST(CONCAT(
                  CASE g.Loai WHEN 1 THEN N'⚠ Quá hạn ' + CAST(g.SoNgay AS NVARCHAR(10)) + N' ngày' WHEN 2 THEN CASE WHEN g.SoNgay = 0 THEN N'Hạn hôm nay' ELSE N'Còn ' + CAST(g.SoNgay AS NVARCHAR(10)) + N' ngày' END ELSE N'Bắt đầu ngày mai' END,
                  N': «', g.TenGoi, N'» (', ISNULL(g.MaDuAn, N''), N', ', FORMAT(g.TuNgay, 'dd/MM'), N' – ', FORMAT(g.DenNgay, 'dd/MM/yyyy'), N')') AS NVARCHAR(MAX)), N'; ')
               WITHIN GROUP (ORDER BY g.Loai, g.DenNgay)
             + N'. Cập nhật % tiến độ hoặc dời ngày trong tab Kế hoạch thực hiện.',
           N'/QuanLyDuAn/Index?sua=' + LOWER(CAST(MIN(CASE WHEN g.UuTien = 1 THEN CAST(g.DuAnId AS VARCHAR(36)) END) AS VARCHAR(36))) + N'&kh=1',
           CASE WHEN SUM(CASE WHEN g.Loai = 1 THEN 1 ELSE 0 END) > 0 THEN 'bad' WHEN SUM(CASE WHEN g.Loai = 2 THEN 1 ELSE 0 END) > 0 THEN 'warn' ELSE 'info' END,
           N'KHTH_HAN|' + LOWER(CAST(g.TaiKhoanId AS VARCHAR(36))) + N'|' + @d8
    FROM (SELECT v.*, UuTien = ROW_NUMBER() OVER (PARTITION BY v.TaiKhoanId ORDER BY v.Loai, v.DenNgay)
          FROM #v v) g
    GROUP BY g.TaiKhoanId;

    -- 2) chủ trì: việc của người khác quá hạn ≥ @lenCt ngày, một chuông / dự án / ngày
    INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
    SELECT v.NguoiChuTriId,
           CONCAT(COUNT(*), N' việc trong kế hoạch quá hạn ≥ ', @lenCt, N' ngày — ', ISNULL(MAX(v.MaDuAn), N'dự án')),
           CONCAT(N'Dự án «', MAX(v.TenDuAn), N'»: ',
                  STRING_AGG(CAST(CONCAT(N'«', v.TenGoi, N'» — ', ISNULL(NULLIF(t.Ten, N''), t.UserName), N', quá ', v.SoNgay, N' ngày') AS NVARCHAR(MAX)), N'; ') WITHIN GROUP (ORDER BY v.SoNgay DESC),
                  N'. Người phụ trách đã được nhắc mỗi ngày.'),
           N'/QuanLyDuAn/Index?sua=' + LOWER(CAST(v.DuAnId AS VARCHAR(36))), 'bad',
           N'KHTH_HAN_CT|' + LOWER(CAST(v.DuAnId AS VARCHAR(36))) + N'|' + @d8
    FROM #v v JOIN dbo.TAIKHOAN t ON t.Id = v.TaiKhoanId
    JOIN dbo.TAIKHOAN ct ON ct.Id = v.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE v.Loai = 1 AND v.SoNgay >= @lenCt AND v.NguoiChuTriId IS NOT NULL AND v.NguoiChuTriId <> v.TaiKhoanId
    GROUP BY v.DuAnId, v.NguoiChuTriId;

    DECLARE @sc TABLE (n INT);
    INSERT @sc EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khth-hanviec';
    DROP TABLE #NhacGui;
END

GO
/* ============================================================================
   12/12/2026 — NHẮC DỰ ÁN QUÁ HẠN / THIẾU THÔNG TIN + BÁO CÁO TUẦN LÊN CỬA SỔ NHẮC GÓC DƯỚI PHẢI
   Chủ dự án: «Bổ sung thêm thông báo nhắc những dự án đã quá hạn, chưa đủ thông tin đến người có thẩm quyền, nhắc đến khi nào
   đủ thông tin thì thôi» · «Nhắc quá hạn và vào cập nhật. Đối với những thông tin khác không đầy đủ (cần thiết) thì nhắc thêm
   cho người chủ trì dự án» · «Các báo cáo tuần thì nhắc theo chức năng đã có và cho hiện cửa sổ nhỏ góc cuối bên phải».

   1) sp_DUAN_QuaHanThieuTT_GuiNhac (job NhacVanHanh 30′, từ NHAC_BOSUNG.GioGui giờ):
      - dự án chưa kết thúc (TrangThaiDuAnId <> 6) đã QUÁ HẠN (ThoiGianKetThuc < hôm nay) → MỌI người có thẩm quyền nội bộ
        (fn_DUAN_NguoiThamQuyen: chủ trì, quản lý chấm công, uỷ quyền, phụ trách chính; KHÔNG gửi người chỉ là đối tác;
        người đã tắt «Thông báo dự án của tôi» với dự án đó thì thôi, trừ chủ trì);
      - THIẾU THÔNG TIN cần thiết → CHỈ chủ trì: ngày bắt đầu · hạn hoàn thành · chủ đầu tư / khách hàng · phân loại dự án ·
        tỉnh / thành phố (chủ trì trống: nhắc giao chủ trì đã có ở N8 sp_DUAN_ThanhPhan_GuiNhac);
      - mỗi người MỖI NGÀY: 1 tin / dự án (bấm mở thẳng popup Cập nhật dự án /QuanLyDuAn/Index?sua=<id>), từ GopTu (4) dự án
        trở lên thì gộp 1 tin; dự án quá hạn không có ai phụ trách + dự án quá hạn trên LenCeoNgay (7) ngày → 1 tin tổng cho ceo;
      - «nhắc đến khi đủ thì thôi»: tin hôm qua / tin của dự án đã đủ tự ẩn (DaAn = 1) ở lần chạy kế tiếp (≤ 30′).
      Tắt / chỉnh: Cấu hình chung › Nhắc bổ sung › «Dự án quá hạn / thiếu thông tin» (NHAC_BOSUNG.QuaHanThieuTT.Bat/GopTu/LenCeoNgay).
   2) sp_DUAN_HanDuAn_GuiNhac (N2): khi QuaHanThieuTT bật → bỏ phần «đã quá hạn gộp tuần → chủ trì» và «quá 7 ngày → ceo»
      (đã nằm trong 1); giữ nhắc còn 7 ngày / hết hạn hôm nay. Tắt QuaHanThieuTT → N2 gửi như cũ.
   3) sp_DUAN_BaoCaoTuan_NhacGoc: KHÔNG đổi luật nhắc báo cáo tuần (sp_DUAN_BaoCao_NhacTuan vẫn tạo việc HT_HOATDONG theo thứ/giờ
      cấu hình từng dự án, người phụ trách / gộp người QLDA); thủ tục này đọc các việc nhắc đang mở tuần này → mỗi người 1 thông báo
      «warn» (hiện ở cửa sổ nhắc góc dưới phải), tự ẩn khi đã gửi báo cáo / việc nhắc đóng. Tắt: NHAC_BOSUNG.BaoCaoTuan.Bat.
   Không bảng mới, không ALTER bảng EF, không quyền mới. Idempotent (CREATE OR ALTER).
   Phục hồi: _saoluu_nhac_quahan_thieutt_truoc_12-12.sql.
   ĐÃ CHẠY: DEV + PROD ✓ 12/12 (chủ dự án «Chạy PROD»; md5 khớp — số md5 ghi trong DOCUMENTS/ClaudeMemory/nhac-quahan-thieutt-baocaotuan-1212.md;
   thử DEV: 12 tin 0,32 s, lần 2 = 0, dự án đã đủ → tin ẩn, ngày sau tin hôm trước ẩn; thử PROD huỷ: 21 tin / 13 người, báo cáo tuần 9 tin)
   ============================================================================ */

CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_QuaHanThieuTT_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE()), @nt NVARCHAR(256) = N'he-thong:nhacbs-quahanthieutt';
    IF dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.Bat', 1) = 0
    BEGIN   -- tắt: ẩn các tin còn treo
        UPDATE dbo.DUAN_THONGBAO_NHACVIEC SET DaAn = 1 WHERE NguoiTao = @nt AND ISNULL(DaAn, 0) = 0;
        SELECT 0 SoChuong; RETURN;
    END
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) BEGIN SELECT 0 SoChuong; RETURN; END
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @gop INT = dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.GopTu', 4),
            @lenCeo INT = dbo.fn_HT_NhacBoSung_So('$.QuaHanThieuTT.LenCeoNgay', 7),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    IF @gop < 2 SET @gop = 2;

    /* dự án đang chạy: quá hạn và/hoặc thiếu thông tin cần thiết */
    SELECT da.Id, MaDuAn = ISNULL(NULLIF(LTRIM(RTRIM(da.MaDuAn)), N''), N'(chưa mã)'), TenDuAn = ISNULL(da.TenDuAn, N''), ChuTriId = ct.Id,
           QuaHan = CASE WHEN da.ThoiGianKetThuc IS NOT NULL AND CAST(da.ThoiGianKetThuc AS DATE) < @ngay THEN DATEDIFF(DAY, CAST(da.ThoiGianKetThuc AS DATE), @ngay) END,
           Han = CAST(da.ThoiGianKetThuc AS DATE),
           Thieu = NULLIF(STUFF(CONCAT(
                CASE WHEN da.ThoiGianBatDau IS NULL THEN N', ngày bắt đầu' END,
                CASE WHEN da.ThoiGianKetThuc IS NULL THEN N', hạn hoàn thành' END,
                CASE WHEN da.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(da.ChuDauTu)), N'') IS NULL THEN N', chủ đầu tư / khách hàng' END,
                CASE WHEN da.LoaiDuAnId IS NULL THEN N', phân loại dự án' END,
                CASE WHEN da.TinhThanhId IS NULL THEN N', tỉnh / thành phố' END), 1, 2, N''), N'')
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.IsActived, 1) = 1 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 8, 9);
    DELETE #da WHERE QuaHan IS NULL AND (Thieu IS NULL OR ChuTriId IS NULL);

    /* người nhận × dự án: quá hạn → người có thẩm quyền nội bộ; thiếu thông tin → chủ trì */
    SELECT DuAnId = d.Id, n.UserId, LaChuTri = CAST(CASE WHEN n.UserId = d.ChuTriId THEN 1 ELSE 0 END AS BIT)
    INTO #nhan
    FROM #da d CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(d.Id, @ngay) n
    WHERE d.QuaHan IS NOT NULL AND n.ChiDoiTac = 0
      AND (n.UserId = d.ChuTriId OR dbo.fn_DUAN_TB_CheDo(n.UserId, d.Id, 'DAYDU') <> 'TAT');
    INSERT #nhan (DuAnId, UserId, LaChuTri)
    SELECT d.Id, d.ChuTriId, 1 FROM #da d
    WHERE d.ChuTriId IS NOT NULL AND d.Thieu IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id AND x.UserId = d.ChuTriId);

    SELECT x.UserId, d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.QuaHan, d.Han, Thieu = CASE WHEN x.LaChuTri = 1 THEN d.Thieu END,
           Dong = CONCAT(N'• ', d.MaDuAn, CASE WHEN d.TenDuAn <> N'' THEN N' – ' + LEFT(d.TenDuAn, 80) END, N': ',
                         CASE WHEN d.QuaHan IS NOT NULL THEN CONCAT(N'quá hạn ', d.QuaHan, N' ngày') END,
                         CASE WHEN d.QuaHan IS NOT NULL AND x.LaChuTri = 1 AND d.Thieu IS NOT NULL THEN N'; ' END,
                         CASE WHEN x.LaChuTri = 1 AND d.Thieu IS NOT NULL THEN N'thiếu ' + d.Thieu END)
    INTO #m
    FROM #nhan x JOIN #da d ON d.Id = x.DuAnId
    WHERE d.QuaHan IS NOT NULL OR (x.LaChuTri = 1 AND d.Thieu IS NOT NULL);

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    ;WITH so AS (SELECT UserId, n = COUNT(*), nQua = SUM(CASE WHEN QuaHan IS NOT NULL THEN 1 ELSE 0 END), nThieu = SUM(CASE WHEN Thieu IS NOT NULL THEN 1 ELSE 0 END) FROM #m GROUP BY UserId)
    -- dưới @gop dự án: mỗi dự án một tin, bấm mở thẳng popup Cập nhật dự án
    INSERT #NhacGui
    SELECT m.UserId,
           CONCAT(CASE WHEN m.QuaHan IS NOT NULL THEN CONCAT(N'Dự án quá hạn ', m.QuaHan, N' ngày') ELSE N'Dự án thiếu thông tin' END, N' · ', m.MaDuAn),
           CONCAT(N'Dự án ', m.MaDuAn, CASE WHEN m.TenDuAn <> N'' THEN N' – ' + m.TenDuAn END, N'. ',
                  CASE WHEN m.QuaHan IS NOT NULL THEN CONCAT(N'Đã quá hạn hoàn thành ', CONVERT(VARCHAR(10), m.Han, 103), N' (', m.QuaHan, N' ngày): gia hạn hoặc chuyển trạng thái Kết thúc nếu đã xong. ') END,
                  CASE WHEN m.Thieu IS NOT NULL THEN N'Còn thiếu: ' + m.Thieu + N'. ' END,
                  N'Bấm để mở cập nhật dự án — nhắc mỗi ngày đến khi đủ.'),
           N'/QuanLyDuAn/Index?sua=' + LOWER(CAST(m.DuAnId AS VARCHAR(36))), 'warn',
           CONCAT(N'QHTT|', CAST(m.DuAnId AS VARCHAR(36)), N'|', @d8, N'|', CASE WHEN m.QuaHan IS NULL THEN 0 ELSE 1 END, N'|', CHECKSUM(ISNULL(m.Thieu, N'')))
    FROM #m m JOIN so ON so.UserId = m.UserId WHERE so.n < @gop;
    -- từ @gop dự án: một tin gộp / ngày
    ;WITH so AS (SELECT UserId, n = COUNT(*), nQua = SUM(CASE WHEN QuaHan IS NOT NULL THEN 1 ELSE 0 END), nThieu = SUM(CASE WHEN Thieu IS NOT NULL THEN 1 ELSE 0 END) FROM #m GROUP BY UserId)
    INSERT #NhacGui
    SELECT so.UserId,
           CONCAT(so.n, N' dự án cần cập nhật', N' (', NULLIF(CONCAT(CASE WHEN so.nQua > 0 THEN CONCAT(so.nQua, N' quá hạn') END,
                  CASE WHEN so.nQua > 0 AND so.nThieu > 0 THEN N', ' END, CASE WHEN so.nThieu > 0 THEN CONCAT(so.nThieu, N' thiếu thông tin') END), N''), N')'),
           CONCAT((SELECT STRING_AGG(CAST(z.Dong AS NVARCHAR(MAX)), NCHAR(10)) WITHIN GROUP (ORDER BY z.QuaHan DESC, z.MaDuAn)
                   FROM (SELECT TOP 15 Dong, QuaHan = ISNULL(QuaHan, -1), MaDuAn FROM #m WHERE UserId = so.UserId ORDER BY ISNULL(QuaHan, -1) DESC, MaDuAn) z),
                  CASE WHEN so.n > 15 THEN CONCAT(NCHAR(10), N'… và ', so.n - 15, N' dự án khác') END,
                  NCHAR(10), N'Gia hạn / chuyển Kết thúc dự án quá hạn, bổ sung thông tin còn thiếu — nhắc mỗi ngày đến khi đủ.'),
           CASE WHEN so.nQua > 0 THEN N'/QuanLyDuAn_QuaHan' ELSE N'/QuanLyDuAn/Index' END, 'warn',
           CONCAT(N'QHTT-GOP|', @d8, N'|', so.n, N'|', so.nQua)
    FROM so WHERE so.n >= @gop;

    -- ceo: dự án quá hạn không có ai phụ trách + quá hạn trên @lenCeo ngày — một tin tổng / ngày
    IF @ceo IS NOT NULL
    BEGIN
        DECLARE @nKoAi INT = (SELECT COUNT(*) FROM #da d WHERE d.QuaHan IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id)),
                @nLau INT = (SELECT COUNT(*) FROM #da WHERE QuaHan > @lenCeo);
        IF @nKoAi + @nLau > 0
            INSERT #NhacGui
            SELECT @ceo,
                   CONCAT(N'Dự án quá hạn: ', @nLau, N' dự án quá trên ', @lenCeo, N' ngày', CASE WHEN @nKoAi > 0 THEN CONCAT(N', ', @nKoAi, N' chưa có ai phụ trách') END),
                   CONCAT(N'Lâu nhất: ', (SELECT STRING_AGG(CAST(CONCAT(z.MaDuAn, N' (', z.QuaHan, N' ngày', CASE WHEN z.KoAi = 1 THEN N', chưa ai phụ trách' END, N')') AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY z.QuaHan DESC)
                                          FROM (SELECT TOP 10 d.MaDuAn, d.QuaHan, KoAi = CASE WHEN NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id) THEN 1 ELSE 0 END
                                                FROM #da d WHERE d.QuaHan > @lenCeo OR (d.QuaHan IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #nhan x WHERE x.DuAnId = d.Id))
                                                ORDER BY d.QuaHan DESC) z),
                          N'. Gia hạn, giao chủ trì hoặc chuyển trạng thái Kết thúc ở màn Dự án quá hạn — nhắc mỗi ngày đến khi hết.'),
                   N'/QuanLyDuAn_QuaHan', 'warn', CONCAT(N'QHTT-CEO|', @d8, N'|', @nLau, N'|', @nKoAi);
    END

    -- «nhắc đến khi đủ thì thôi»: tin cũ (hôm trước / dự án đã đủ / số đã đổi) tự ẩn
    UPDATE b SET DaAn = 1
    FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.NguoiTao = @nt AND ISNULL(b.DaAn, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM #NhacGui g WHERE g.UserId = b.UserId AND ISJSON(b.NoiDung) = 1 AND g.Khoa = JSON_VALUE(b.NoiDung, '$.Khoa'));
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'quahanthieutt';
END

GO

/* 14/12/2026 WF-F-1412 (Workforce Đợt F): + lệnh CO_DS «Dự án có cờ» (đỏ → vàng → chưa dự trù) cho chủ trì / Ban Giám đốc / Kế toán. Bản trước md5 0C8F8B3B → DOCUMENTS/ChamCong/CongTy/_bk_sp_DUAN_QuanTriChiPhi_truoc_wfF_20261214.sql */

/* sp_DUAN_QuanTriChiPhi = bản Đợt 7 + Đợt 8 + 8b (PHANLOAI_TATCA mọi dự án, PHANLOAI_LUU không cần dự án; Đợt 8: PHANLOAI_DS / PHANLOAI_LUU; lợi nhuận triển khai trừ xúc tiến / vận hành thực tế). Đợt 7: COCAU_*. Đợt 6: mức xem 0 giờ / 1 PM (ngân sách triển khai, quỹ giờ, lợi nhuận cấp 1) / 2 tài chính đầy đủ (giá trị HĐ, thuế, đơn giá giờ, lợi nhuận ròng); việc con kế thừa gói */
CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_QuanTriChiPhi
    @iLenh      VARCHAR(20),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iUserName  NVARCHAR(256) = NULL,
    @iMucXem    INT = 0,          -- 0: chỉ giờ + %, >= 1: kèm số tiền
    @iSuaKT     BIT = 0,          -- quyền Sửa «Kế toán · Định mức chi phí dự án»
    @iDanhSach  NVARCHAR(MAX) = NULL,  -- NOIBO_LUU / CAPBAC_LUU / RNC_LUU / KIEM_GIO / LYDO_LUU / GIAITRINH_LUU / TIENDO_LUU / GOIKHOAN_*: JSON
    @iSuaGoi    BIT = 0            -- Đợt 5: BE — quyền Sửa chức năng 'duan_goikhoangiocontroller' «Dự án · Gói việc khoán giờ»
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tien BIT = CASE WHEN @iMucXem >= 1 OR @iSuaKT = 1 THEN 1 ELSE 0 END,   -- PM trở lên: ngân sách triển khai, kế hoạch / thực tế, lợi nhuận triển khai
            @full BIT = CASE WHEN @iMucXem >= 2 OR @iSuaKT = 1 THEN 1 ELSE 0 END;   -- Đợt 6: «Dự án · Tài chính đầy đủ» — giá trị HĐ, thuế, đơn giá giờ vốn, lợi nhuận ròng

    -- bảng tạm sp_DUAN_KHCP_TheoDoi TATCA ghi vào (tạo một lần cho DUAN / NHAC / COCAU_* — một thủ tục không tạo trùng tên hai lần)
    IF @iLenh IN ('DUAN', 'NHAC', 'COCAU_DOC', 'COCAU_LUU', 'CO_DS')   -- WF-F-1412: + CO_DS
        CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                             KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);

    IF @iLenh IN ('DUAN', 'NHAC')
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        -- số Kế hoạch chi phí của đúng dự án (cùng nguồn màn Kế hoạch chi phí / Chi phí dự án); quyền tiền xét ở @tien bên dưới
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = 2;
        SELECT s.*, k.TinhTrang TinhTrangKH, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ChiPhiThucTe,
               CAST(k.TyLeDung AS DECIMAL(9, 1)) PhanTramDung,
               TrangThai = CASE WHEN s.LaNoiBo = 1 THEN 'NOIBO' WHEN ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN 'CHUADUTRU' ELSE 'CODUTRU' END,
               Den = CASE WHEN s.LaNoiBo = 1 OR ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN NULL
                          WHEN k.TinhTrang = 'VUOT' THEN 'DO' WHEN k.TinhTrang IN ('SAP_VUOT', 'SE_VUOT') THEN 'VANG' ELSE 'XANH' END
        INTO #sk
        FROM dbo.fn_DUAN_SucKhoe(@iDuAnId) s LEFT JOIN #tatca k ON k.DuAnId = CAST(s.DuAnId AS VARCHAR(36));
        IF NOT EXISTS (SELECT 1 FROM #sk) THROW 52202, N'Không tìm thấy dự án.', 1;
        DECLARE @khoa NVARCHAR(200) = 'dutru|' + LOWER(CAST(@iDuAnId AS VARCHAR(36))) + '|' + CONVERT(VARCHAR(10), GETDATE(), 23);

        IF @iLenh = 'DUAN'
        BEGIN
            -- Đợt 2: quỹ giờ theo hạng mục + cả dự án (fn_DUAN_QuyGio — đơn giá cấp bậc chỉ cho kế hoạch)
            SELECT * INTO #qg FROM dbo.fn_DUAN_QuyGio(@iDuAnId, (SELECT KeHoach FROM #sk));
            DECLARE @quy DECIMAL(18, 1) = (SELECT QuyGio FROM #qg WHERE LaTong = 1), @daLam DECIMAL(18, 2) = (SELECT GioDaLam FROM #sk);
            -- Đợt 3: tiến độ (PM ghi đè > sản lượng / khối lượng kế hoạch > việc xong theo giờ dự kiến) → EAC; < 10% không dự báo
            SELECT * INTO #td FROM dbo.fn_DUAN_TienDoEAC(@iDuAnId);
            DECLARE @td DECIMAL(9, 2) = (SELECT TienDo FROM #td),
                    @suaTd BIT = CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END;
            DECLARE @eacGio DECIMAL(18, 1) = CASE WHEN @td >= 10 AND @daLam > 0 THEN ROUND(@daLam * 100.0 / @td, 1) END,
                    @eacTien DECIMAL(19, 0) = CASE WHEN @td >= 10 AND (SELECT ChiPhiThucTe FROM #sk) > 0 THEN ROUND((SELECT ChiPhiThucTe FROM #sk) * 100.0 / @td, 0) END;
            DECLARE @cdt DECIMAL(19, 0) = (SELECT COALESCE(NULLIF(TranDinhMuc, 0), NULLIF(KeHoach, 0)) FROM #sk),
                    @thue DECIMAL(9, 2) = COALESCE((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId),
                                                   (SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
            -- Đợt 8: xúc tiến / vận hành thực tế (khoản chi đã phân loại) không thuộc triển khai
            DECLARE @xtvh DECIMAL(19, 0) = 0;
            IF EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_PHANLOAI WHERE DuAnId = @iDuAnId AND Khoan IN ('XT_A', 'XT_B', 'VH'))
                SELECT @xtvh = ISNULL(SUM(f.SoTien), 0) FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', CAST(GETDATE() AS DATE)) f
                JOIN dbo.DUAN_CHIPHI_PHANLOAI p ON p.Nguon = f.Nguon AND p.NguonId = f.NguonId AND p.Khoan IN ('XT_A', 'XT_B', 'VH')
                WHERE f.DuAnId = @iDuAnId AND f.TinhVao = 1 OPTION (MAXRECURSION 1000);
            DECLARE @vuotChua INT = (SELECT COUNT(*) FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @quy) v WHERE v.GioVuot > 0 AND v.LyDoId IS NULL);
            IF @iMucXem < 0   -- ngoài phạm vi dự án: chỉ có / chưa dự trù
                SELECT (SELECT DuAnId, MaDuAn, TenDuAn, TrangThai, XemTien = CAST(0 AS BIT), ChiTrangThai = CAST(1 AS BIT) FROM #sk FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            ELSE
                SELECT (SELECT s.DuAnId, s.MaDuAn, s.TenDuAn, s.TrangThai, s.TinhTrangKH, s.LaNoiBo, s.Den, s.PhanTramDung,   -- s.TienDo (cột dự án) thay bằng tiến độ EAC bên dưới
                               s.GioDaLam, s.Gio7Ngay, s.SoNguoi, s.SoHangMuc, s.HangMucChuaLoai, XemTien = @tien,
                               XemDayDu = @full,
                               GiaTri = CASE WHEN @full = 1 THEN s.GiaTri END, KeHoach = CASE WHEN @tien = 1 THEN s.KeHoach END,
                               Thue = CASE WHEN @full = 1 THEN @thue END,
                               -- Đợt 6: ngân sách triển khai C_DT = trần định mức theo hạng mục (có dòng hạng mục HĐ), chưa có thì kế hoạch chi phí đã lập
                               CDT = CASE WHEN @tien = 1 THEN @cdt END, NguonCDT = CASE WHEN s.TranDinhMuc > 0 THEN 'DINHMUC' WHEN s.KeHoach > 0 THEN 'KEHOACH' END,
                               LoiNhuanTrienKhai = CASE WHEN @tien = 1 AND @cdt > 0 THEN @cdt - (s.ChiPhiThucTe - @xtvh) END,
                               XucTienVanHanhThucTe = CASE WHEN @full = 1 AND @xtvh > 0 THEN @xtvh END,
                               LoiNhuanRong = CASE WHEN @full = 1 AND s.GiaTri > 0 THEN CAST(ROUND(s.GiaTri * (1 - @thue / 100.0), 0) AS DECIMAL(19, 0)) - s.ChiPhiThucTe END,
                               ChiPhiThucTe = CASE WHEN @tien = 1 THEN s.ChiPhiThucTe END,
                               ConLai = CASE WHEN @tien = 1 AND s.KeHoach > 0 THEN s.KeHoach - s.ChiPhiThucTe END,
                               TranDinhMuc = CASE WHEN @tien = 1 THEN s.TranDinhMuc END,
                               KeHoachVuotDinhMuc = CAST(CASE WHEN s.TranDinhMuc > 0 AND s.KeHoach > s.TranDinhMuc THEN 1 ELSE 0 END AS BIT),
                               QuyGio = @quy, GioConLai = CASE WHEN @quy > 0 THEN @quy - @daLam END,
                               PhanTramGio = CASE WHEN @quy > 0 THEN CAST(ROUND(@daLam * 100.0 / @quy, 1) AS DECIMAL(9, 1)) END,
                               DenGio = CASE WHEN ISNULL(@quy, 0) <= 0 THEN NULL WHEN @daLam > @quy THEN 'DO' WHEN @daLam >= @quy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                               NguonQuy = (SELECT RNCTu FROM #qg WHERE LaTong = 1), PTBTu = (SELECT PTBTu FROM #qg WHERE LaTong = 1),
                               PTB = CASE WHEN @full = 1 THEN (SELECT PTB FROM #qg WHERE LaTong = 1) END,
                               RNCChung = (SELECT RNC FROM #qg WHERE LaTong = 1), SuaKT = @iSuaKT,
                               TienDo = @td, TienDoTu = (SELECT TienDoTu FROM #td), TienDoTuDong = (SELECT TienDoTuDong FROM #td), TienDoTuDongTu = (SELECT TuDongTu FROM #td),
                               TienDoGhiChu = (SELECT GhiChu FROM #td), SuaTienDo = @suaTd,
                               EACGio = @eacGio, DuBaoVuotGio = CASE WHEN @eacGio > @quy AND @quy > 0 THEN @eacGio - @quy END,
                               EACTien = CASE WHEN @tien = 1 THEN @eacTien END,
                               DuBaoVuotTien = CASE WHEN @tien = 1 AND @eacTien > s.KeHoach AND s.KeHoach > 0 THEN @eacTien - s.KeHoach END,
                               DenDuBao = CASE WHEN (@eacGio > @quy AND @quy > 0) OR (@eacTien > s.KeHoach AND s.KeHoach > 0) THEN 'VANG' END,
                               SoDongVuotChuaLyDo = @vuotChua,
                               HangMuc = (SELECT q.KhoanLoaiId, q.TenLoai, C = CASE WHEN @tien = 1 THEN q.C END, q.RNC, q.RNCTu, q.QuyGio,
                                                 GioGoi = g.Gio, SoViecGoi = g.SoViec   -- Đợt 5b: giờ đã dùng của các việc gắn gói khoán nhóm này
                                          FROM #qg q
                                          OUTER APPLY (SELECT SUM(ISNULL(x.Gio, 0)) Gio, COUNT(*) SoViec FROM dbo.vw_DUAN_GoiKhoan_Viec k
                                                       JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = k.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                                       OUTER APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                                                    WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) x
                                                       WHERE k.KhoanLoaiId = q.KhoanLoaiId HAVING COUNT(*) > 0) g
                                          WHERE q.LaTong = 0 ORDER BY q.ThuTu, q.TenLoai FOR JSON PATH),
                               DaNhacHomNay = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.NguoiTao = N'he-thong:nhacbs-dutru'
                                                 AND n.NgayNhac >= CAST(GETDATE() AS DATE) AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa) THEN 1 ELSE 0 END AS BIT)
                        FROM #sk s FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END

        -- NHAC
        DECLARE @ma NVARCHAR(255), @ten NVARCHAR(MAX), @ct UNIQUEIDENTIFIER, @tt VARCHAR(20), @gio DECIMAL(18, 2), @cp DECIMAL(19, 0), @nguoiTen NVARCHAR(256);
        SELECT @ma = MaDuAn, @ten = TenDuAn, @ct = NguoiChuTriId, @tt = TrangThai, @gio = GioDaLam, @cp = ChiPhiThucTe FROM #sk;
        IF @tt <> 'CHUADUTRU' THROW 52203, N'Dự án đã có kế hoạch chi phí (hoặc là dự án nội bộ) — không cần nhắc.', 1;
        SELECT @nguoiTen = ISNULL(NULLIF(Ten, N''), UserName) FROM dbo.TAIKHOAN WHERE UserName = @iUserName;
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT DISTINCT u.Id,
               N'Dự án «' + ISNULL(@ma, N'') + N'» chưa lập kế hoạch chi phí (dự trù)',
               ISNULL(@nguoiTen, @iUserName) + N' nhắc: dự án «' + LEFT(ISNULL(@ten, N''), 300) + N'» chưa có kế hoạch chi phí. Đã ghi '
                 + FORMAT(@gio, 'N1', 'vi-VN') + N' giờ công' + CASE WHEN @cp > 0 THEN N', đã phát sinh chi phí' ELSE N'' END
                 + N' — sẽ tự vào so sánh kế hoạch / thực tế ngay khi lập kế hoạch.',
               N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(@iDuAnId AS VARCHAR(36))), 'warn', @khoa
        FROM (SELECT @ct Id WHERE @ct IS NOT NULL
              UNION SELECT q.TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q
                    WHERE q.ControllerName = 'ketoan_dinhmucchiphicontroller' AND q.Ma & 4 = 4 AND LOWER(q.UserName) <> 'admin') u
        JOIN dbo.TAIKHOAN a ON a.Id = u.Id
        WHERE a.UserName <> ISNULL(@iUserName, N'');
        IF NOT EXISTS (SELECT 1 FROM #NhacGui) THROW 52204, N'Dự án chưa có người chủ trì và chưa ai được giao «Kế toán · Định mức chi phí dự án» — báo admin phân công.', 1;
        DECLARE @kq TABLE (SoChuong INT);
        INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'dutru', @iLoaiNhac = N'NHAC';
        SELECT (SELECT SoChuong = (SELECT TOP 1 SoChuong FROM @kq), SoNguoiNhan = (SELECT COUNT(DISTINCT UserId) FROM #NhacGui)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'CO_DS'   -- WF-F-1412 «Dự án có cờ»: chỉ đọc, cùng số Kế hoạch chi phí (sp_DUAN_KHCP_TheoDoi TATCA) + quỹ giờ / tiến độ / dự báo khi xong như thanh sức khoẻ.
    BEGIN                 -- phạm vi: mức ≥ 1 (Kế toán / tài chính đầy đủ) mọi dự án; còn lại chỉ dự án mình chủ trì (thấy tiền như thanh sức khoẻ). Ứng viên: đang vượt / sắp vượt
                          -- kế hoạch HOẶC có ghi giờ 60 ngày gần đây (chưa kết thúc). Mức: DO vượt kế hoạch / vượt quỹ giờ · VANG ≥ 80% / dự báo vượt · CHUA chưa dự trù mà đang có giờ.
        DECLARE @coTk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
        DECLARE @coTat BIT = CASE WHEN @iMucXem >= 1 OR @iSuaKT = 1 THEN 1 ELSE 0 END;
        DECLARE @coTien BIT = CASE WHEN @tien = 1 OR @coTat = 0 THEN 1 ELSE 0 END;   -- chỉ dự án mình chủ trì → mức PM
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iMucXem = 2;
        CREATE TABLE #coU (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT #coU SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9)
          AND (@coTat = 1 OR (@coTk IS NOT NULL AND d.NguoiChuTriId = @coTk))
          AND (EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'SE_VUOT'))
               OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = v.Id AND ISNULL(ct.IsDeleted, 0) = 0
                          WHERE v.DuAnId = d.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= DATEADD(DAY, -60, CAST(GETDATE() AS DATE))));
        SELECT u.Id, s.MaDuAn, s.TenDuAn, s.NguoiChuTriId, s.LaNoiBo, s.GioDaLam, s.Gio7Ngay, k.TinhTrang,
               CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ThucTe, CAST(k.TyLeDung AS DECIMAL(9, 1)) PhanTramDung,
               CAST(q.QuyGio AS DECIMAL(18, 1)) QuyGio, td.TienDo
        INTO #co
        FROM #coU u CROSS APPLY dbo.fn_DUAN_SucKhoe(u.Id) s
        LEFT JOIN #tatca k ON k.DuAnId = CAST(u.Id AS VARCHAR(36))
        OUTER APPLY (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(u.Id, k.KeHoach) WHERE LaTong = 1) q
        OUTER APPLY (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(u.Id)) td;
        ;WITH x AS (
            SELECT c.*, ISNULL(NULLIF(t.Ten, N''), t.UserName) ChuTri,
                   DenTien = CASE WHEN c.LaNoiBo = 1 THEN NULL WHEN ISNULL(c.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN 'CHUA'
                                  WHEN c.TinhTrang = 'VUOT' THEN 'DO' WHEN c.TinhTrang IN ('SAP_VUOT', 'SE_VUOT') THEN 'VANG' END,
                   DenGio = CASE WHEN ISNULL(c.QuyGio, 0) <= 0 THEN NULL WHEN c.GioDaLam > c.QuyGio THEN 'DO' WHEN c.GioDaLam >= c.QuyGio * 0.8 THEN 'VANG' END,
                   EACGio = CASE WHEN c.TienDo >= 10 AND c.GioDaLam > 0 THEN CAST(ROUND(c.GioDaLam * 100.0 / c.TienDo, 1) AS DECIMAL(18, 1)) END,
                   EACTien = CASE WHEN c.TienDo >= 10 AND c.ThucTe > 0 THEN CAST(ROUND(c.ThucTe * 100.0 / c.TienDo, 0) AS DECIMAL(19, 0)) END
            FROM #co c LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiChuTriId),
        y AS (
            SELECT x.*,
                   DuBao = CASE WHEN (x.EACGio > x.QuyGio AND x.QuyGio > 0) OR (x.EACTien > x.KeHoach AND x.KeHoach > 0) THEN 1 ELSE 0 END,
                   Muc = CASE WHEN x.DenTien = 'DO' OR x.DenGio = 'DO' THEN 'DO'
                              WHEN x.DenTien = 'VANG' OR x.DenGio = 'VANG' OR (x.EACGio > x.QuyGio AND x.QuyGio > 0) OR (x.EACTien > x.KeHoach AND x.KeHoach > 0) THEN 'VANG'
                              WHEN x.DenTien = 'CHUA' AND x.GioDaLam > 0 THEN 'CHUA' END
            FROM x)
        SELECT (SELECT XemTien = @coTien, TatCa = @coTat,
                       SoDo = (SELECT COUNT(*) FROM y WHERE Muc = 'DO'), SoVang = (SELECT COUNT(*) FROM y WHERE Muc = 'VANG'), SoChua = (SELECT COUNT(*) FROM y WHERE Muc = 'CHUA'),
                       Ds = (SELECT DuAnId = CAST(y.Id AS VARCHAR(36)), y.MaDuAn, y.TenDuAn, y.ChuTri, y.Muc, y.DenTien, y.DenGio, y.DuBao,
                                    y.PhanTramDung, y.GioDaLam, y.Gio7Ngay, y.QuyGio,
                                    PhanTramGio = CASE WHEN y.QuyGio > 0 THEN CAST(ROUND(y.GioDaLam * 100.0 / y.QuyGio, 1) AS DECIMAL(9, 1)) END,
                                    y.TienDo, y.EACGio,
                                    KeHoach = CASE WHEN @coTien = 1 THEN y.KeHoach END, ThucTe = CASE WHEN @coTien = 1 THEN y.ThucTe END,
                                    EACTien = CASE WHEN @coTien = 1 THEN y.EACTien END
                             FROM y WHERE y.Muc IS NOT NULL
                             ORDER BY CASE y.Muc WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, ISNULL(y.PhanTramDung, 0) DESC, y.Gio7Ngay DESC
                             FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_DS'
    BEGIN
        IF @iSuaKT = 0 AND @iMucXem < 1 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        ;WITH g AS (SELECT v.DuAnId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, MAX(c.NgayHoanThanh) GioCuoi
                    FROM dbo.DUAN_QUANLYCONGVIEC v
                    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
                    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL GROUP BY v.DuAnId)
        SELECT (SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo, q.GhiChu, q.NguoiSua, q.NgaySua,
                       -- «có dự trù» = đã lập kế hoạch chi phí (cùng tiêu chí CHUA_KH / PS_KHONG_KH của sp_DUAN_KHCP_TheoDoi)
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) CoDuTru,
                       ISNULL(g.Gio, 0) GioDaLam, g.GioCuoi
                FROM dbo.DUAN_QUANLYDUAN d
                LEFT JOIN g ON g.DuAnId = d.Id
                LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
                WHERE ISNULL(d.IsDeleted, 0) = 0
                ORDER BY CASE WHEN ISNULL(q.LaNoiBo, 0) = 1 THEN 0 ELSE 1 END, ISNULL(g.Gio, 0) DESC, d.MaDuAn
                FOR JSON PATH) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Danh sách không hợp lệ.', 1;
        DECLARE @ds TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, LaNoiBo BIT, GhiChu NVARCHAR(500));
        INSERT @ds SELECT DISTINCT j.DuAnId, ISNULL(j.LaNoiBo, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iDanhSach) WITH (DuAnId UNIQUEIDENTIFIER, LaNoiBo BIT, GhiChu NVARCHAR(500)) j
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = j.DuAnId;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT s.DuAnId, 'LaNoiBo', CAST(ISNULL(q.LaNoiBo, 0) AS NVARCHAR(5)), CAST(s.LaNoiBo AS NVARCHAR(5)), @iUserName
            FROM @ds s LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = s.DuAnId
            WHERE ISNULL(q.LaNoiBo, 0) <> s.LaNoiBo OR ISNULL(q.GhiChu, N'') <> ISNULL(s.GhiChu, N'');
            MERGE dbo.DUAN_QUANTRI_CO t USING @ds s ON t.DuAnId = s.DuAnId
            WHEN MATCHED AND (t.LaNoiBo <> s.LaNoiBo OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
                THEN UPDATE SET LaNoiBo = s.LaNoiBo, GhiChu = s.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, LaNoiBo, GhiChu, NguoiSua) VALUES (s.DuAnId, s.LaNoiBo, s.GhiChu, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @ds) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: bảng đơn giá giờ nội bộ theo cấp bậc (chỉ kế hoạch / dự báo) ---------- */
    IF @iLenh = 'CAPBAC_DS'
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        SELECT (SELECT CapBac = (SELECT d.CapBacId Id, d.Ma, d.Ten, d.Nguon, d.MacDinh, d.ThuTu, d.DonGiaNhap, d.DonGiaBangLuong, d.SoNguoiBangLuong,
                                        d.DonGia, d.DonGiaTu, d.SoChucVu, d.BinhQuanCongTy
                                 FROM dbo.fn_DUAN_DonGiaCapBac() d ORDER BY d.ThuTu, d.Ten FOR JSON PATH),
                       ChucVu = (SELECT c.Id, c.TenChucVu Ten, m.CapBacId,
                                        SoNguoi = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0)
                                 FROM dbo.DM_CHUCVU c LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = c.Id
                                 WHERE ISNULL(c.IsDeleted, 0) = 0
                                 ORDER BY (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0) DESC, c.TenChucVu FOR JSON PATH),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'CAPBAC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @cb TABLE (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT);
        INSERT @cb SELECT ISNULL(j.Id, NEWID()), UPPER(LTRIM(RTRIM(j.Ma))), LTRIM(RTRIM(j.Ten)), ISNULL(NULLIF(j.Nguon, ''), 'BANGLUONG'),
                          CASE WHEN j.DonGiaGio > 0 THEN j.DonGiaGio END, ISNULL(j.MacDinh, 0), ISNULL(j.ThuTu, 0), ISNULL(j.Xoa, 0)
        FROM OPENJSON(@iDanhSach, '$.CapBac') WITH (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT) j;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND (ISNULL(Ma, '') = '' OR ISNULL(Ten, N'') = N'')) THROW 52207, N'Mỗi cấp bậc cần mã và tên.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon NOT IN ('NHAP', 'BANGLUONG')) THROW 52207, N'Nguồn đơn giá không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon = 'NHAP' AND DonGiaGio IS NULL) THROW 52207, N'Cấp bậc «nhập tay» cần đơn giá giờ.', 1;
        IF EXISTS (SELECT Ma FROM (SELECT Ma FROM @cb WHERE Xoa = 0 UNION ALL SELECT c.Ma FROM dbo.DUAN_DONGIA_CAPBAC c WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM @cb x WHERE x.Id = c.Id)) m GROUP BY Ma HAVING COUNT(*) > 1)
            THROW 52207, N'Mã cấp bậc bị trùng.', 1;
        DECLARE @cv TABLE (ChucVuId UNIQUEIDENTIFIER PRIMARY KEY, CapBacId UNIQUEIDENTIFIER);
        INSERT @cv SELECT DISTINCT j.ChucVuId, j.CapBacId FROM OPENJSON(@iDanhSach, '$.ChucVu') WITH (ChucVuId UNIQUEIDENTIFIER, CapBacId UNIQUEIDENTIFIER) j
        JOIN dbo.DM_CHUCVU c ON c.Id = j.ChucVuId;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CAPBAC', s.Id, 'CapBac',
                   (SELECT c.Ma, c.Ten, c.Nguon, c.DonGiaGio, c.MacDinh, c.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, IsDeleted = s.Xoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName
            FROM @cb s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = s.Id
            WHERE c.Id IS NULL OR c.Ma <> s.Ma OR c.Ten <> s.Ten OR c.Nguon <> s.Nguon OR ISNULL(c.DonGiaGio, -1) <> ISNULL(s.DonGiaGio, -1) OR c.MacDinh <> s.MacDinh OR c.IsDeleted <> s.Xoa;
            MERGE dbo.DUAN_DONGIA_CAPBAC t USING @cb s ON t.Id = s.Id
            WHEN MATCHED THEN UPDATE SET Ma = s.Ma, Ten = s.Ten, Nguon = s.Nguon, DonGiaGio = s.DonGiaGio, MacDinh = s.MacDinh, ThuTu = s.ThuTu,
                                         IsDeleted = s.Xoa, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED AND s.Xoa = 0 THEN INSERT (Id, Ma, Ten, Nguon, DonGiaGio, MacDinh, ThuTu, NguoiSua) VALUES (s.Id, s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, s.ThuTu, @iUserName);
            -- một cấp mặc định
            IF (SELECT COUNT(*) FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1) > 1
                UPDATE dbo.DUAN_DONGIA_CAPBAC SET MacDinh = 0
                WHERE IsDeleted = 0 AND MacDinh = 1 AND Id <> (SELECT TOP 1 Id FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1 ORDER BY NgaySua DESC, ThuTu);
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CHUCVU', s.ChucVuId, 'CapBacId', CAST(m.CapBacId AS NVARCHAR(36)), CAST(s.CapBacId AS NVARCHAR(36)), @iUserName
            FROM @cv s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = s.ChucVuId
            WHERE ISNULL(CAST(m.CapBacId AS VARCHAR(36)), '') <> ISNULL(CAST(s.CapBacId AS VARCHAR(36)), '');
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN @cv s ON s.ChucVuId = m.ChucVuId WHERE s.CapBacId IS NULL;
            MERGE dbo.DUAN_DONGIA_CAPBAC_CV t USING (SELECT * FROM @cv WHERE CapBacId IS NOT NULL) s ON t.ChucVuId = s.ChucVuId
            WHEN MATCHED AND t.CapBacId <> s.CapBacId THEN UPDATE SET CapBacId = s.CapBacId, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (ChucVuId, CapBacId, NguoiSua) VALUES (s.ChucVuId, s.CapBacId, @iUserName);
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = m.CapBacId WHERE c.IsDeleted = 1;
        COMMIT;
        SELECT (SELECT SoCapBac = (SELECT COUNT(*) FROM @cb), SoChucVu = (SELECT COUNT(*) FROM @cv) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: tỷ trọng nhân công trực tiếp R_NC (tầng 1 theo loại dự án · tầng 2 theo hạng mục dự án) ---------- */
    IF @iLenh = 'RNC_DS'
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        SELECT (SELECT Loai = (SELECT x.LoaiDuAnId, x.Ma, x.Ten, x.TyLeDinhMuc, n.TyLeNhanCong
                               FROM (SELECT CAST('00000000-0000-0000-0000-000000000000' AS UNIQUEIDENTIFIER) LoaiDuAnId, '' Ma, N'Mặc định chung (khi loại chưa đặt)' Ten,
                                            CAST(NULL AS FLOAT) TyLeDinhMuc, 0 Th
                                     UNION ALL
                                     SELECT d.Id, d.Ma, d.TenGoi, y.TyLe, 1 FROM dbo.DM_LOAIDUAN d LEFT JOIN dbo.DUAN_KHOAN_TYLE y ON y.LoaiDuAnId = d.Id
                                     WHERE ISNULL(d.IsDeleted, 0) = 0) x
                               LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC n ON n.LoaiDuAnId = x.LoaiDuAnId
                               ORDER BY x.Th, x.Ma FOR JSON PATH, INCLUDE_NULL_VALUES),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'RNC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @rl TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TyLe DECIMAL(5, 2), LaHangMuc BIT, DuAnId UNIQUEIDENTIFIER);
        INSERT @rl SELECT j.LoaiDuAnId, j.TyLeNhanCong, 0, NULL FROM OPENJSON(@iDanhSach, '$.Loai') WITH (LoaiDuAnId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        WHERE j.LoaiDuAnId = '00000000-0000-0000-0000-000000000000' OR EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN d WHERE d.Id = j.LoaiDuAnId);
        INSERT @rl SELECT j.KhoanLoaiId, j.TyLeNhanCong, 1, l.DuAnId FROM OPENJSON(@iDanhSach, '$.HangMuc') WITH (KhoanLoaiId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = j.KhoanLoaiId AND l.IsDeleted = 0;
        IF EXISTS (SELECT 1 FROM @rl WHERE TyLe < 0 OR TyLe > 100) THROW 52207, N'Tỷ trọng nhân công phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT CASE r.LaHangMuc WHEN 1 THEN 'RNC_HANGMUC' ELSE 'RNC_LOAI' END, r.Id, r.DuAnId, 'TyLeNhanCong',
                   CAST(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong) AS NVARCHAR(20)), CAST(r.TyLe AS NVARCHAR(20)), @iUserName
            FROM @rl r
            LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC a ON r.LaHangMuc = 0 AND a.LoaiDuAnId = r.Id
            LEFT JOIN dbo.DUAN_KHOAN_LOAI_NC b ON r.LaHangMuc = 1 AND b.KhoanLoaiId = r.Id
            WHERE ISNULL(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong), -1) <> ISNULL(r.TyLe, -1);
            DELETE a FROM dbo.DUAN_KHOAN_TYLE_NC a JOIN @rl r ON r.LaHangMuc = 0 AND r.Id = a.LoaiDuAnId WHERE r.TyLe IS NULL;
            DELETE b FROM dbo.DUAN_KHOAN_LOAI_NC b JOIN @rl r ON r.LaHangMuc = 1 AND r.Id = b.KhoanLoaiId WHERE r.TyLe IS NULL;
            MERGE dbo.DUAN_KHOAN_TYLE_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 0 AND TyLe IS NOT NULL) s ON t.LoaiDuAnId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (LoaiDuAnId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
            MERGE dbo.DUAN_KHOAN_LOAI_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 1 AND TyLe IS NOT NULL) s ON t.KhoanLoaiId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (KhoanLoaiId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @rl) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ================= Đợt 3: cảnh báo mềm khi ghi giờ + mã nguyên nhân vượt + tiến độ / EAC ================= */
    IF @iLenh IN ('KIEM_GIO', 'LYDO_LUU') AND @iDuAnId IS NULL AND ISJSON(@iDanhSach) = 1   -- đường ghi giờ chỉ biết công việc
        SELECT @iDuAnId = v.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.Id = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER);

    IF @iLenh = 'KIEM_GIO'   -- trước khi lưu giờ: {SoGio, CongViecId?} → mức XANH / VANG / DO, giờ vượt, danh sách lý do (chỉ đọc, không chặn; tiền theo @tien)
    BEGIN
        IF @iDuAnId IS NULL BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kgSo DECIMAL(18, 2) = ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoGio') AS DECIMAL(18, 2)), 0),
                @kgTong DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongMoi') AS DECIMAL(18, 2)),   -- popup gửi cả bảng chi tiết: tổng mới − tổng đang lưu
                @kgCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER);
        IF @kgTong IS NOT NULL
            SET @kgSo = @kgTong - ISNULL((SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                         WHERE @kgCv IS NOT NULL AND c.CongViecId = @kgCv AND ISNULL(c.IsDeleted, 0) = 0), 0);
        IF @kgSo <= 0 BEGIN SELECT (SELECT Muc = 'XANH', SoGio = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kgKH DECIMAL(19, 0) = (SELECT TOP 1 k.KeHoach FROM (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) KeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) k);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO WHERE DuAnId = @iDuAnId AND LaNoiBo = 1) BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        SELECT * INTO #kq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @kgKH) WHERE LaTong = 1;
        DECLARE @kgQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #kq), @kgPtb DECIMAL(18, 0) = (SELECT PTB FROM #kq),
                @kgDa DECIMAL(18, 2) = (SELECT GioDaLam FROM dbo.fn_DUAN_SucKhoe(@iDuAnId));
        DECLARE @kgSau DECIMAL(18, 2) = ISNULL(@kgDa, 0) + @kgSo, @kgLoai VARCHAR(10) = 'DUAN', @kgGoi NVARCHAR(500) = NULL;
        -- Đợt 5: việc thuộc gói khoán giờ → xét quỹ gói (chặt hơn quỹ dự án); gói chưa ra quỹ thì xét quỹ dự án như cũ
        IF @kgCv IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.vw_DUAN_GoiKhoan_Viec WHERE CongViecId = @kgCv)
        BEGIN
            DECLARE @kgG TABLE (QuyGio DECIMAL(18, 1), GioDaDung DECIMAL(18, 2), TenLoai NVARCHAR(500), PTB DECIMAL(18, 0));
            INSERT @kgG SELECT g.QuyGio, g.GioDaDung, g.TenLoai, g.PTB FROM dbo.fn_DUAN_GoiKhoan(@iDuAnId) g
            JOIN dbo.vw_DUAN_GoiKhoan_Viec k ON k.KhoanLoaiId = g.KhoanLoaiId WHERE k.CongViecId = @kgCv;
            IF EXISTS (SELECT 1 FROM @kgG WHERE QuyGio > 0)
            BEGIN
                DECLARE @kgSauG DECIMAL(18, 2) = (SELECT GioDaDung FROM @kgG) + @kgSo, @kgQuyG DECIMAL(18, 1) = (SELECT QuyGio FROM @kgG);
                -- gói vượt trước dự án (hoặc dự án chưa có quỹ) → báo theo gói
                IF ISNULL(@kgQuy, 0) <= 0 OR @kgSauG / @kgQuyG >= @kgSau / @kgQuy
                    SELECT @kgLoai = 'GOI', @kgGoi = TenLoai, @kgQuy = @kgQuyG, @kgDa = GioDaDung, @kgSau = @kgSauG, @kgPtb = ISNULL(PTB, @kgPtb) FROM @kgG;
            END
        END
        DECLARE @kgVuot DECIMAL(18, 2) = CASE WHEN @kgQuy > 0 AND @kgSau > @kgQuy THEN CASE WHEN @kgSau - @kgQuy > @kgSo THEN @kgSo ELSE @kgSau - @kgQuy END ELSE 0 END;
        SELECT (SELECT SoGio = @kgSo, LoaiQuy = @kgLoai, GoiTen = @kgGoi, Muc = CASE WHEN ISNULL(@kgQuy, 0) <= 0 THEN 'XANH' WHEN @kgSau > @kgQuy THEN 'DO' WHEN @kgSau >= @kgQuy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                       QuyGio = @kgQuy, GioDaLam = @kgDa, GioSauKhi = @kgSau, GioConLai = CASE WHEN @kgQuy > 0 THEN @kgQuy - @kgSau END, GioVuot = @kgVuot,
                       TienVuot = CASE WHEN @full = 1 AND @kgVuot > 0 THEN CAST(ROUND(@kgVuot * @kgPtb, 0) AS DECIMAL(19, 0)) END,
                       LyDo = JSON_QUERY(CASE WHEN @kgQuy > 0 AND @kgSau > @kgQuy THEN (SELECT l.Id, l.Ma, l.TenGoi FROM dbo.DM_LYDO_VUOTGIO l WHERE l.IsDeleted = 0 AND l.IsActived = 1 ORDER BY l.ThuTu, l.TenGoi FOR JSON PATH) END)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('LYDO_LUU', 'GIAITRINH_LUU')   -- nhân viên ghi lý do ngay khi lưu giờ vượt / chủ trì – Kế toán giải trình dòng chưa có lý do
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @lyId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LyDoId') AS UNIQUEIDENTIFIER),
                @lyGc NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N''),
                @lyCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER),
                @lyCt UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.ChiTietId') AS UNIQUEIDENTIFIER),
                @lySo DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoGio') AS DECIMAL(18, 2));
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_LYDO_VUOTGIO WHERE Id = @lyId AND IsDeleted = 0 AND IsActived = 1) THROW 52208, N'Chọn mã nguyên nhân vượt giờ.', 1;
        IF @lyGc IS NULL THROW 52208, N'Ghi rõ nguyên nhân (ghi chú bắt buộc).', 1;
        IF @iLenh = 'GIAITRINH_LUU'
        BEGIN
            IF @iSuaKT = 0 AND dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán giải trình.', 1;
            IF @lyCt IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
                                            WHERE c.Id = @lyCt AND v.DuAnId = @iDuAnId) THROW 52206, N'Dòng giờ không thuộc dự án.', 1;
            SELECT @lyCv = c.CongViecId, @lySo = c.SoGioCong FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.Id = @lyCt;
        END
        ELSE IF @lyCt IS NULL AND @lyCv IS NOT NULL   -- gắn dòng giờ vừa lưu (cùng người, cùng số giờ, trong 30 phút)
            SELECT TOP 1 @lyCt = c.Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            WHERE c.CongViecId = @lyCv AND ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -30, GETDATE())
              AND (@lySo IS NULL OR ABS(ISNULL(c.SoGioCong, 0) - @lySo) < 0.01)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GIO_VUOT g WHERE g.ChiTietId = c.Id)
            ORDER BY c.NgayTao DESC;
        DECLARE @lyKH DECIMAL(19, 0) = (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0);
        SELECT * INTO #lq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @lyKH) WHERE LaTong = 1;
        DECLARE @lyQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #lq), @lyPtb DECIMAL(18, 0) = (SELECT PTB FROM #lq), @lyVuot DECIMAL(18, 2);
        IF @lyCt IS NOT NULL SELECT @lyVuot = GioVuot FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @lyQuy) WHERE ChiTietId = @lyCt;
        IF @lyVuot IS NULL SET @lyVuot = CASE WHEN @lyQuy > 0 THEN (SELECT CASE WHEN x.Da - @lyQuy > ISNULL(@lySo, 0) THEN ISNULL(@lySo, 0) WHEN x.Da > @lyQuy THEN x.Da - @lyQuy ELSE 0 END
                                                                     FROM (SELECT GioDaLam Da FROM dbo.fn_DUAN_SucKhoe(@iDuAnId)) x) END;
        BEGIN TRAN;
            IF @lyCt IS NOT NULL DELETE dbo.DUAN_GIO_VUOT WHERE ChiTietId = @lyCt AND @iLenh = 'GIAITRINH_LUU';
            INSERT dbo.DUAN_GIO_VUOT (DuAnId, CongViecId, ChiTietId, SoGio, GioVuot, TienVuot, QuyGioLuc, LyDoId, GhiChu, Nguon, NguoiTao)
            VALUES (@iDuAnId, @lyCv, @lyCt, @lySo, ISNULL(@lyVuot, 0), CAST(ROUND(ISNULL(@lyVuot, 0) * ISNULL(@lyPtb, 0), 0) AS DECIMAL(19, 0)), @lyQuy,
                    @lyId, @lyGc, CASE @iLenh WHEN 'LYDO_LUU' THEN 'NHANVIEN' ELSE 'GIAITRINH' END, @iUserName);
        COMMIT;
        SELECT (SELECT Id = SCOPE_IDENTITY(), GanDong = CAST(CASE WHEN @lyCt IS NULL THEN 0 ELSE 1 END AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'GIAITRINH_DS'   -- dòng giờ ghi sau khi đã vượt quỹ giờ của một dự án (+ lý do nếu có)
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @iMucXem < 0 THROW 52205, N'Không có quyền xem dự án này.', 1;
        DECLARE @gtKH DECIMAL(19, 0) = (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0);
        SELECT * INTO #gq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @gtKH) WHERE LaTong = 1;
        DECLARE @gtQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #gq), @gtPtb DECIMAL(18, 0) = (SELECT PTB FROM #gq);
        SELECT (SELECT QuyGio = @gtQuy, SuaGiaiTrinh = CAST(CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END AS BIT), XemTien = @full,
                       LyDo = (SELECT l.Id, l.Ma, l.TenGoi FROM dbo.DM_LYDO_VUOTGIO l WHERE l.IsDeleted = 0 AND l.IsActived = 1 ORDER BY l.ThuTu, l.TenGoi FOR JSON PATH),
                       Dong = (SELECT TOP 300 v.ChiTietId, v.Ngay, v.NguoiTao, NguoiTen = ISNULL(NULLIF(t.Ten, N''), v.NguoiTao), v.TenViec, v.TenChiTiet, v.SoGio, v.GioVuot,
                                      TienVuot = CASE WHEN @full = 1 THEN CAST(ROUND(v.GioVuot * ISNULL(@gtPtb, 0), 0) AS DECIMAL(19, 0)) END,
                                      v.LyDoId, LyDo = l.TenGoi, v.LyDoGhiChu, v.LyDoNguon
                               FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @gtQuy) v
                               LEFT JOIN dbo.TAIKHOAN t ON t.UserName = v.NguoiTao
                               LEFT JOIN dbo.DM_LYDO_VUOTGIO l ON l.Id = v.LyDoId
                               WHERE v.GioVuot > 0 ORDER BY CASE WHEN v.LyDoId IS NULL THEN 0 ELSE 1 END, v.Ngay DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'LYDO_BAOCAO'   -- Kế toán: nguyên nhân vượt giờ theo dự án × mã (đã ghi)
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        DECLARE @bcTu DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TuNgay') AS DATE), @bcDen DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DenNgay') AS DATE);
        SELECT (SELECT Ma = (SELECT l.Id, l.Ma, l.TenGoi, SoLan = COUNT(g.Id), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0))
                             FROM dbo.DM_LYDO_VUOTGIO l LEFT JOIN dbo.DUAN_GIO_VUOT g ON g.LyDoId = l.Id
                                  AND (@bcTu IS NULL OR g.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @bcDen))
                             WHERE l.IsDeleted = 0 GROUP BY l.Id, l.Ma, l.TenGoi, l.ThuTu ORDER BY l.ThuTu FOR JSON PATH),
                       DuAn = (SELECT TOP 200 g.DuAnId, d.MaDuAn, d.TenDuAn, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0)),
                                      ChiTiet = (SELECT l2.TenGoi, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g2.GioVuot, 0)) FROM dbo.DUAN_GIO_VUOT g2 JOIN dbo.DM_LYDO_VUOTGIO l2 ON l2.Id = g2.LyDoId
                                                 WHERE g2.DuAnId = g.DuAnId AND (@bcTu IS NULL OR g2.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g2.NgayTao < DATEADD(DAY, 1, @bcDen))
                                                 GROUP BY l2.TenGoi, l2.ThuTu ORDER BY l2.ThuTu FOR JSON PATH)
                               FROM dbo.DUAN_GIO_VUOT g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
                               WHERE (@bcTu IS NULL OR g.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @bcDen))
                               GROUP BY g.DuAnId, d.MaDuAn, d.TenDuAn ORDER BY SUM(ISNULL(g.GioVuot, 0)) DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'LOILO_BAOCAO'   -- Kế toán (Đợt 3b): lời / lỗ theo dự án → hạng mục → nguyên nhân vượt giờ (thủ tục phụ — cần bảng tạm #tatca riêng)
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        EXEC dbo.sp_DUAN_QuanTriChiPhi_LoiLo @iDanhSach = @iDanhSach;
        RETURN;
    END

    /* ---------- Đợt 7: cơ cấu tài chính dự án đủ 5 khoản — thuế · ngân sách triển khai (nhân công / thuê ngoài / vật tư) · xúc tiến (a)(b) · vận hành ---------- */
    IF @iLenh = 'COCAU_CHUAN_LUU'   -- Kế toán: % chuẩn xúc tiến / vận hành (tầng 1) {Khac:[{Khoan, TyLe}]}
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @ccChuan TABLE (Khoan VARCHAR(10) PRIMARY KEY, TyLe DECIMAL(6, 2));
        INSERT @ccChuan SELECT j.Khoan, ISNULL(TRY_CAST(j.TyLe AS DECIMAL(6, 2)), 0)
        FROM OPENJSON(@iDanhSach, '$.Khac') WITH (Khoan VARCHAR(10) '$.Khoan', TyLe NVARCHAR(30) '$.TyLe') j
        WHERE EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_CHUAN c WHERE c.Khoan = j.Khoan);
        IF EXISTS (SELECT 1 FROM @ccChuan WHERE TyLe < 0 OR TyLe > 100) THROW 52206, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT NULL, c.TenKhoan, 'TyLeChuan', CAST(c.TyLe AS NVARCHAR(30)), CAST(n.TyLe AS NVARCHAR(30)), @iUserName
            FROM @ccChuan n JOIN dbo.DUAN_COCAU_CHUAN c ON c.Khoan = n.Khoan WHERE c.TyLe <> n.TyLe;
            UPDATE c SET TyLe = n.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE() FROM dbo.DUAN_COCAU_CHUAN c JOIN @ccChuan n ON n.Khoan = c.Khoan WHERE c.TyLe <> n.TyLe;
        COMMIT;
    END
    IF @iLenh IN ('COCAU_CHUAN_DOC', 'COCAU_CHUAN_LUU')
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        SELECT (SELECT SuaKT = @iSuaKT,
                       Khac = (SELECT Khoan, TenKhoan, TyLe, NguoiSua, NgaySua FROM dbo.DUAN_COCAU_CHUAN ORDER BY ThuTu FOR JSON PATH),
                       LichSu = (SELECT TOP 20 DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua FROM dbo.DUAN_COCAU_LS WHERE DuAnId IS NULL ORDER BY Id DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('COCAU_DOC', 'COCAU_LUU')   -- một dự án: {Khac:[{Khoan, TyLe, SoTienKhoan, GhiChu}], HangMuc:[{KhoanLoaiId, ThueNgoai, VatTu, GhiChu}]}
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @tien = 0 THROW 52205, N'Không có quyền xem cơ cấu tài chính dự án.', 1;
        DECLARE @ccRong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000',
                @ccSuaTK BIT = CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END;
        IF @iLenh = 'COCAU_LUU'
        BEGIN
            IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
            DECLARE @ccK TABLE (Khoan VARCHAR(10) PRIMARY KEY, TyLe DECIMAL(6, 2), SoTien DECIMAL(19, 0), GhiChu NVARCHAR(500));
            DECLARE @ccH TABLE (KhoanLoaiId UNIQUEIDENTIFIER PRIMARY KEY, TN DECIMAL(19, 0), VT DECIMAL(19, 0), GhiChu NVARCHAR(500));
            IF JSON_QUERY(@iDanhSach, '$.Khac') IS NOT NULL
            BEGIN
                IF @iSuaKT = 0 OR @full = 0 THROW 52205, N'Chỉ Kế toán (có quyền «Dự án · Tài chính đầy đủ») sửa chi phí xúc tiến / vận hành.', 1;
                INSERT @ccK SELECT j.Khoan, TRY_CAST(NULLIF(j.TyLe, '') AS DECIMAL(6, 2)), TRY_CAST(NULLIF(j.SoTien, '') AS DECIMAL(19, 0)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
                FROM OPENJSON(@iDanhSach, '$.Khac') WITH (Khoan VARCHAR(10) '$.Khoan', TyLe NVARCHAR(30) '$.TyLe', SoTien NVARCHAR(30) '$.SoTienKhoan', GhiChu NVARCHAR(500) '$.GhiChu') j
                WHERE EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_CHUAN c WHERE c.Khoan = j.Khoan);
                IF EXISTS (SELECT 1 FROM @ccK WHERE TyLe < 0 OR TyLe > 100 OR SoTien < 0) THROW 52206, N'Tỷ lệ từ 0 đến 100%, số tiền khoán không âm.', 1;
            END
            IF JSON_QUERY(@iDanhSach, '$.HangMuc') IS NOT NULL
            BEGIN
                IF @ccSuaTK = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán sửa kế hoạch thuê ngoài / vật tư.', 1;
                INSERT @ccH SELECT TRY_CAST(j.KhoanLoaiId AS UNIQUEIDENTIFIER), TRY_CAST(NULLIF(j.TN, '') AS DECIMAL(19, 0)), TRY_CAST(NULLIF(j.VT, '') AS DECIMAL(19, 0)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
                FROM OPENJSON(@iDanhSach, '$.HangMuc') WITH (KhoanLoaiId VARCHAR(36) '$.KhoanLoaiId', TN NVARCHAR(30) '$.ThueNgoai', VT NVARCHAR(30) '$.VatTu', GhiChu NVARCHAR(500) '$.GhiChu') j
                WHERE TRY_CAST(j.KhoanLoaiId AS UNIQUEIDENTIFIER) IS NOT NULL;
                IF EXISTS (SELECT 1 FROM @ccH WHERE TN < 0 OR VT < 0) THROW 52206, N'Thuê ngoài / vật tư không âm.', 1;
                IF EXISTS (SELECT 1 FROM @ccH h WHERE h.KhoanLoaiId <> @ccRong AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI l WHERE l.Id = h.KhoanLoaiId AND l.DuAnId = @iDuAnId))
                    THROW 52209, N'Nhóm công việc không thuộc dự án.', 1;
            END
            BEGIN TRAN;
                -- nhật ký từng ô đổi
                INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
                SELECT @iDuAnId, c.TenKhoan, f.Truong, f.Cu, f.Moi, @iUserName
                FROM @ccK n JOIN dbo.DUAN_COCAU_CHUAN c ON c.Khoan = n.Khoan LEFT JOIN dbo.DUAN_COCAU o ON o.DuAnId = @iDuAnId AND o.Khoan = n.Khoan
                CROSS APPLY (VALUES ('TyLe', CAST(o.TyLe AS NVARCHAR(100)), CAST(n.TyLe AS NVARCHAR(100))),
                                    ('SoTienKhoan', CAST(o.SoTienKhoan AS NVARCHAR(100)), CAST(n.SoTien AS NVARCHAR(100))),
                                    ('GhiChu', o.GhiChu, n.GhiChu)) f(Truong, Cu, Moi)
                WHERE ISNULL(f.Cu, N'~') <> ISNULL(f.Moi, N'~');
                INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
                SELECT @iDuAnId, ISNULL(l.TenLoai, N'Cả dự án'), f.Truong, f.Cu, f.Moi, @iUserName
                FROM @ccH n LEFT JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = n.KhoanLoaiId LEFT JOIN dbo.DUAN_COCAU_TK o ON o.DuAnId = @iDuAnId AND o.KhoanLoaiId = n.KhoanLoaiId
                CROSS APPLY (VALUES ('ThueNgoai', CAST(o.ThueNgoai AS NVARCHAR(100)), CAST(n.TN AS NVARCHAR(100))),
                                    ('VatTu', CAST(o.VatTu AS NVARCHAR(100)), CAST(n.VT AS NVARCHAR(100))),
                                    ('GhiChu', o.GhiChu, n.GhiChu)) f(Truong, Cu, Moi)
                WHERE ISNULL(f.Cu, N'~') <> ISNULL(f.Moi, N'~');
                -- ghi (cả ô trống = theo chuẩn / không bóc tách → xoá dòng)
                DELETE o FROM dbo.DUAN_COCAU o JOIN @ccK n ON n.Khoan = o.Khoan WHERE o.DuAnId = @iDuAnId AND n.TyLe IS NULL AND n.SoTien IS NULL AND n.GhiChu IS NULL;
                UPDATE o SET TyLe = n.TyLe, SoTienKhoan = n.SoTien, GhiChu = n.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
                FROM dbo.DUAN_COCAU o JOIN @ccK n ON n.Khoan = o.Khoan WHERE o.DuAnId = @iDuAnId;
                INSERT dbo.DUAN_COCAU (DuAnId, Khoan, TyLe, SoTienKhoan, GhiChu, NguoiSua)
                SELECT @iDuAnId, n.Khoan, n.TyLe, n.SoTien, n.GhiChu, @iUserName FROM @ccK n
                WHERE (n.TyLe IS NOT NULL OR n.SoTien IS NOT NULL OR n.GhiChu IS NOT NULL) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_COCAU o WHERE o.DuAnId = @iDuAnId AND o.Khoan = n.Khoan);
                DELETE o FROM dbo.DUAN_COCAU_TK o JOIN @ccH n ON n.KhoanLoaiId = o.KhoanLoaiId WHERE o.DuAnId = @iDuAnId AND n.TN IS NULL AND n.VT IS NULL AND n.GhiChu IS NULL;
                UPDATE o SET ThueNgoai = n.TN, VatTu = n.VT, GhiChu = n.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
                FROM dbo.DUAN_COCAU_TK o JOIN @ccH n ON n.KhoanLoaiId = o.KhoanLoaiId WHERE o.DuAnId = @iDuAnId;
                INSERT dbo.DUAN_COCAU_TK (DuAnId, KhoanLoaiId, ThueNgoai, VatTu, GhiChu, NguoiSua)
                SELECT @iDuAnId, n.KhoanLoaiId, n.TN, n.VT, n.GhiChu, @iUserName FROM @ccH n
                WHERE (n.TN IS NOT NULL OR n.VT IS NOT NULL OR n.GhiChu IS NOT NULL) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_TK o WHERE o.DuAnId = @iDuAnId AND o.KhoanLoaiId = n.KhoanLoaiId);
            COMMIT;
        END
        -- đọc (cả sau khi lưu)
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = 2;
        DECLARE @ccKh DECIMAL(19, 0) = (SELECT CAST(ISNULL(KeHoach, 0) AS DECIMAL(19, 0)) FROM #tatca),
                @ccTt DECIMAL(19, 0) = (SELECT CAST(ISNULL(TongThucTe, 0) AS DECIMAL(19, 0)) FROM #tatca),
                @ccGt DECIMAL(19, 0) = (SELECT GiaTri FROM dbo.fn_DUAN_SucKhoe(@iDuAnId)),
                @ccThue DECIMAL(9, 2) = COALESCE((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId),
                                                 (SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
        DECLARE @ccGcs DECIMAL(19, 0) = CASE WHEN @ccGt > 0 THEN ROUND(@ccGt * (1 - @ccThue / 100.0), 0) END;
        SELECT * INTO #ccq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @ccKh);
        CREATE TABLE #cch (KhoanLoaiId UNIQUEIDENTIFIER, TenLoai NVARCHAR(500), ThuTu INT, V DECIMAL(19, 0), C DECIMAL(19, 0), TN DECIMAL(19, 0), VT DECIMAL(19, 0),
                           GhiChu NVARCHAR(500), BocTach BIT, NC DECIMAL(19, 0), RNC DECIMAL(5, 2), RNCTu VARCHAR(20), QuyGio DECIMAL(18, 1));
        IF EXISTS (SELECT 1 FROM #ccq WHERE LaTong = 0 AND C > 0)
            INSERT #cch (KhoanLoaiId, TenLoai, ThuTu, V, C, RNC, RNCTu, QuyGio)
            SELECT q.KhoanLoaiId, q.TenLoai, q.ThuTu, (SELECT SUM(h.V) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) h WHERE h.KhoanLoaiId = q.KhoanLoaiId), q.C, q.RNC, q.RNCTu, q.QuyGio
            FROM #ccq q WHERE q.LaTong = 0 AND (q.C > 0 OR EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_TK b WHERE b.DuAnId = @iDuAnId AND b.KhoanLoaiId = q.KhoanLoaiId));
        ELSE
            INSERT #cch (KhoanLoaiId, TenLoai, ThuTu, V, C, RNC, RNCTu, QuyGio)
            SELECT @ccRong, N'Cả dự án (theo kế hoạch chi phí)', 0, NULL, NULLIF(@ccKh, 0), q.RNC, q.RNCTu, q.QuyGio FROM #ccq q WHERE q.LaTong = 1;
        UPDATE h SET TN = b.ThueNgoai, VT = b.VatTu, GhiChu = b.GhiChu,
                     BocTach = CASE WHEN b.ThueNgoai IS NOT NULL OR b.VatTu IS NOT NULL THEN 1 ELSE 0 END
        FROM #cch h LEFT JOIN dbo.DUAN_COCAU_TK b ON b.DuAnId = @iDuAnId AND b.KhoanLoaiId = h.KhoanLoaiId;
        UPDATE #cch SET NC = CASE WHEN BocTach = 1 THEN C - ISNULL(TN, 0) - ISNULL(VT, 0) WHEN C > 0 AND RNC IS NOT NULL THEN ROUND(C * RNC / 100.0, 0) END;
        DECLARE @ccCdt DECIMAL(19, 0) = (SELECT SUM(C) FROM #cch);
        SELECT k.Khoan, k.TenKhoan, k.ThuTu, TyLeChuan = k.TyLe, TyLeDuAn = p.TyLe, p.SoTienKhoan, p.GhiChu,
               TyLe = COALESCE(p.TyLe, k.TyLe), Tu = CASE WHEN p.SoTienKhoan IS NOT NULL THEN 'KHOAN' WHEN p.TyLe IS NOT NULL THEN 'DUAN' ELSE 'CHUAN' END,
               ThanhTien = COALESCE(p.SoTienKhoan, CASE WHEN @ccGcs > 0 THEN CAST(ROUND(@ccGcs * COALESCE(p.TyLe, k.TyLe) / 100.0, 0) AS DECIMAL(19, 0)) END)
        INTO #cck FROM dbo.DUAN_COCAU_CHUAN k LEFT JOIN dbo.DUAN_COCAU p ON p.DuAnId = @iDuAnId AND p.Khoan = k.Khoan;
        DECLARE @ccKhac DECIMAL(19, 0) = (SELECT SUM(ISNULL(ThanhTien, 0)) FROM #cck);
        -- Đợt 8: chi phí thực tế theo khoản (dòng chi đã phân loại; nhân công chấm công / thời vụ cố định; phần còn lại — lương phân bổ, phải trả NCC… — thuộc triển khai)
        SELECT * INTO #ccpl FROM dbo.fn_DUAN_ChiPhiPhanLoai_Dong(@iDuAnId) OPTION (MAXRECURSION 1000);
        DECLARE @ccXT DECIMAL(19, 0) = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan IN ('XT_A', 'XT_B')),
                @ccVH DECIMAL(19, 0) = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'VH');
        SELECT (SELECT DuAnId = @iDuAnId, XemDayDu = @full, SuaKT = @iSuaKT, SuaTK = @ccSuaTK,
                       NguonCDT = CASE WHEN EXISTS (SELECT 1 FROM #cch WHERE KhoanLoaiId <> @ccRong) THEN 'DINHMUC' WHEN @ccKh > 0 THEN 'KEHOACH' END,
                       GiaTri = CASE WHEN @full = 1 THEN @ccGt END, Thue = CASE WHEN @full = 1 THEN @ccThue END, GiaTriSauThue = CASE WHEN @full = 1 THEN @ccGcs END,
                       HangMucChuaLoai = (SELECT COUNT(*) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) WHERE KhoanLoaiId IS NULL),
                       HangMuc = (SELECT h.KhoanLoaiId, h.TenLoai, V = CASE WHEN @full = 1 THEN h.V END, h.C, ThueNgoai = h.TN, VatTu = h.VT, h.GhiChu, h.BocTach,
                                         NhanCong = h.NC, h.RNC, h.RNCTu, h.QuyGio, VuotNganSach = CAST(CASE WHEN h.NC < 0 THEN 1 ELSE 0 END AS BIT)
                                  FROM #cch h ORDER BY h.ThuTu, h.TenLoai FOR JSON PATH),
                       TongCDT = @ccCdt, TongThueNgoai = (SELECT SUM(TN) FROM #cch), TongVatTu = (SELECT SUM(VT) FROM #cch), TongNhanCong = (SELECT SUM(NC) FROM #cch),
                       QuyGio = (SELECT SUM(QuyGio) FROM #cch), PTB = CASE WHEN @full = 1 THEN (SELECT PTB FROM #ccq WHERE LaTong = 1) END,
                       Khac = JSON_QUERY(CASE WHEN @full = 1 THEN (SELECT Khoan, TenKhoan, TyLeChuan, TyLeDuAn, SoTienKhoan, GhiChu, TyLe, Tu, ThanhTien FROM #cck ORDER BY ThuTu FOR JSON PATH) END),
                       TongKhac = CASE WHEN @full = 1 THEN @ccKhac END,
                       LoiNhuanDuKien = CASE WHEN @full = 1 AND @ccGcs > 0 THEN @ccGcs - ISNULL(@ccCdt, 0) - ISNULL(@ccKhac, 0) END,
                       ChiPhiThucTe = @ccTt,
                       LoiNhuanTrienKhai = CASE WHEN @ccCdt > 0 THEN @ccCdt - (@ccTt - ISNULL(@ccXT, 0) - ISNULL(@ccVH, 0)) END,
                       ThucTe = JSON_QUERY((SELECT TrienKhai = @ccTt - ISNULL(@ccXT, 0) - ISNULL(@ccVH, 0),
                                                   ThueNgoai = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'THUENGOAI'), VatTu = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'VATTU'),
                                                   XT_A = CASE WHEN @full = 1 THEN (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'XT_A') END,
                                                   XT_B = CASE WHEN @full = 1 THEN (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'XT_B') END,
                                                   VH = CASE WHEN @full = 1 THEN @ccVH END,
                                                   ChuaPhanLoai = CASE WHEN @full = 1 THEN (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan IS NULL) END,
                                                   SoChuaPhanLoai = CASE WHEN @full = 1 THEN (SELECT COUNT(*) FROM #ccpl WHERE Khoan IS NULL) END,
                                                   SoThieuChungTu = CASE WHEN @full = 1 THEN (SELECT COUNT(*) FROM #ccpl WHERE ThieuChungTu = 1) END
                                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                       LoiNhuanRong = CASE WHEN @full = 1 AND @ccGcs > 0 THEN @ccGcs - @ccTt END,
                       LichSu = (SELECT TOP 30 l.DoiTuong, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.NguoiSua, l.NgaySua FROM dbo.DUAN_COCAU_LS l
                                 WHERE l.DuAnId = @iDuAnId AND (@full = 1 OR l.Truong IN ('ThueNgoai', 'VatTu') OR (l.Truong = 'GhiChu' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_CHUAN c WHERE c.TenKhoan = l.DoiTuong)))
                                 ORDER BY l.Id DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 8: phân loại chi phí thực tế + chứng từ xúc tiến ---------- */
    IF @iLenh IN ('PHANLOAI_DS', 'PHANLOAI_LUU', 'PHANLOAI_TATCA')   -- một dự án / mọi dự án (8b: @iDuAnId NULL); chỉ «Dự án · Tài chính đầy đủ»; lưu: Sửa định mức
    BEGIN
        IF @iDuAnId IS NULL AND @iLenh = 'PHANLOAI_DS' THROW 52201, N'Chọn một dự án.', 1;
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        IF @iLenh = 'PHANLOAI_LUU'
        BEGIN
            IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
            IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
            DECLARE @plD TABLE (Nguon VARCHAR(20), NguonId VARCHAR(64), Khoan VARCHAR(10), SoHopDong NVARCHAR(100), BienBan NVARCHAR(100), HinhThuc VARCHAR(10),
                                SoHoaDon NVARCHAR(100), TienTNCN DECIMAL(19, 0), GhiChu NVARCHAR(500), PRIMARY KEY (Nguon, NguonId));
            INSERT @plD
            SELECT j.Nguon, j.NguonId, NULLIF(j.Khoan, ''), NULLIF(LTRIM(RTRIM(j.SoHopDong)), N''), NULLIF(LTRIM(RTRIM(j.BienBan)), N''), NULLIF(j.HinhThuc, ''),
                   NULLIF(LTRIM(RTRIM(j.SoHoaDon)), N''), TRY_CAST(NULLIF(j.TienTNCN, '') AS DECIMAL(19, 0)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
            FROM OPENJSON(@iDanhSach, '$.Dong') WITH (Nguon VARCHAR(20), NguonId VARCHAR(64), Khoan VARCHAR(10), SoHopDong NVARCHAR(100), BienBan NVARCHAR(100),
                                                      HinhThuc VARCHAR(10), SoHoaDon NVARCHAR(100), TienTNCN NVARCHAR(30), GhiChu NVARCHAR(500)) j
            WHERE j.Nguon IS NOT NULL AND j.NguonId IS NOT NULL;
            IF EXISTS (SELECT 1 FROM @plD WHERE Khoan IS NOT NULL AND Khoan NOT IN ('THUENGOAI', 'VATTU', 'NHANCONG', 'KHAC_TK', 'XT_A', 'XT_B', 'VH'))
                THROW 52206, N'Khoản không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM @plD WHERE HinhThuc IS NOT NULL AND HinhThuc NOT IN ('TNCN10', 'GTGT')) OR EXISTS (SELECT 1 FROM @plD WHERE TienTNCN < 0)
                THROW 52206, N'Chứng từ không hợp lệ.', 1;
            -- chỉ dòng chi thật của đúng dự án này
            SELECT f.DuAnId, f.Nguon, f.NguonId, f.NoiDung INTO #plThat FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', CAST(GETDATE() AS DATE)) f
            WHERE (@iDuAnId IS NULL OR f.DuAnId = @iDuAnId) AND f.TinhVao = 1
              AND EXISTS (SELECT 1 FROM @plD d WHERE d.Nguon = f.Nguon AND d.NguonId = f.NguonId) OPTION (MAXRECURSION 1000);
            IF EXISTS (SELECT 1 FROM @plD d WHERE NOT EXISTS (SELECT 1 FROM #plThat t WHERE t.Nguon = d.Nguon AND t.NguonId = d.NguonId))
                THROW 52209, N'Có khoản chi không thuộc dự án — tải lại danh sách.', 1;
            BEGIN TRAN;
                INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
                SELECT t.DuAnId, LEFT(CONCAT(d.Nguon, N' · ', t.NoiDung), 500), f.Truong, f.Cu, f.Moi, @iUserName
                FROM @plD d JOIN #plThat t ON t.Nguon = d.Nguon AND t.NguonId = d.NguonId
                LEFT JOIN dbo.DUAN_CHIPHI_PHANLOAI o ON o.Nguon = d.Nguon AND o.NguonId = d.NguonId
                CROSS APPLY (VALUES ('PhanLoai', o.Khoan, d.Khoan),
                                    ('ChungTu', CONCAT_WS(N' | ', o.SoHopDong, o.BienBan, o.HinhThuc, o.SoHoaDon, CAST(o.TienTNCN AS NVARCHAR(30))),
                                                CONCAT_WS(N' | ', d.SoHopDong, d.BienBan, d.HinhThuc, d.SoHoaDon, CAST(d.TienTNCN AS NVARCHAR(30)))),
                                    ('GhiChu', o.GhiChu, d.GhiChu)) f(Truong, Cu, Moi)
                WHERE ISNULL(NULLIF(f.Cu, N''), N'~') <> ISNULL(NULLIF(f.Moi, N''), N'~');
                DELETE o FROM dbo.DUAN_CHIPHI_PHANLOAI o JOIN @plD d ON d.Nguon = o.Nguon AND d.NguonId = o.NguonId
                WHERE d.Khoan IS NULL AND d.SoHopDong IS NULL AND d.BienBan IS NULL AND d.HinhThuc IS NULL AND d.SoHoaDon IS NULL AND d.TienTNCN IS NULL AND d.GhiChu IS NULL;
                UPDATE o SET Khoan = d.Khoan, SoHopDong = d.SoHopDong, BienBan = d.BienBan, HinhThuc = d.HinhThuc, SoHoaDon = d.SoHoaDon, TienTNCN = d.TienTNCN,
                             GhiChu = d.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
                FROM dbo.DUAN_CHIPHI_PHANLOAI o JOIN @plD d ON d.Nguon = o.Nguon AND d.NguonId = o.NguonId;
                INSERT dbo.DUAN_CHIPHI_PHANLOAI (Nguon, NguonId, DuAnId, Khoan, SoHopDong, BienBan, HinhThuc, SoHoaDon, TienTNCN, GhiChu, NguoiSua)
                SELECT d.Nguon, d.NguonId, t.DuAnId, d.Khoan, d.SoHopDong, d.BienBan, d.HinhThuc, d.SoHoaDon, d.TienTNCN, d.GhiChu, @iUserName FROM @plD d
                JOIN #plThat t ON t.Nguon = d.Nguon AND t.NguonId = d.NguonId
                WHERE (d.Khoan IS NOT NULL OR d.SoHopDong IS NOT NULL OR d.BienBan IS NOT NULL OR d.HinhThuc IS NOT NULL OR d.SoHoaDon IS NOT NULL OR d.TienTNCN IS NOT NULL OR d.GhiChu IS NOT NULL)
                  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_PHANLOAI o WHERE o.Nguon = d.Nguon AND o.NguonId = d.NguonId);
            COMMIT;
        END
        IF @iDuAnId IS NULL   -- 8b: mọi dự án — lọc ở máy chủ (Loc CHUA / THIEU / TAT, Tim không dấu), tối đa 300 dòng
        BEGIN
            DECLARE @plLoc VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(CASE WHEN ISJSON(@iDanhSach) = 1 THEN @iDanhSach END, '$.Loc'), ''), 'CHUA'),
                    @plTim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(CASE WHEN ISJSON(@iDanhSach) = 1 THEN @iDanhSach END, '$.Tim'))), N'');
            SELECT p.*, d.MaDuAn, ISNULL(d.TenDuAn, N'(dự án không còn)') TenDuAn INTO #pla FROM dbo.fn_DUAN_ChiPhiPhanLoai_Dong(NULL) p
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId OPTION (MAXRECURSION 1000);
            SELECT (SELECT SuaKT = @iSuaKT, Loc = @plLoc,
                           Khoan = JSON_QUERY(N'[{"Ma":"THUENGOAI","Ten":"Thuê ngoài","Nhom":"TK"},{"Ma":"VATTU","Ten":"Vật tư / thiết bị","Nhom":"TK"},{"Ma":"NHANCONG","Ten":"Nhân công","Nhom":"TK"},{"Ma":"KHAC_TK","Ten":"Triển khai khác","Nhom":"TK"},{"Ma":"XT_A","Ten":"Xúc tiến · tư vấn / môi giới","Nhom":"XT"},{"Ma":"XT_B","Ten":"Xúc tiến · kênh / đại lý / thưởng doanh số","Nhom":"XT"},{"Ma":"VH","Ten":"Vận hành, công tác & quản lý","Nhom":"VH"}]'),
                           Dem = JSON_QUERY((SELECT CHUA = SUM(CASE WHEN Khoan IS NULL AND CoDinh = 0 THEN 1 ELSE 0 END), TienChua = SUM(CASE WHEN Khoan IS NULL AND CoDinh = 0 THEN SoTien ELSE 0 END),
                                                    THIEU = SUM(CASE WHEN ThieuChungTu = 1 THEN 1 ELSE 0 END), TAT = COUNT(*),
                                                    GoiY = SUM(CASE WHEN Khoan IS NULL AND GoiY IS NOT NULL THEN 1 ELSE 0 END) FROM #pla FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                           Dong = (SELECT TOP 300 CAST(p.DuAnId AS VARCHAR(36)) DuAnId, p.MaDuAn, p.TenDuAn, p.Nguon, p.NguonId, p.Ngay, p.SoTien, p.NoiDung, p.TrangThai, p.Url, p.CoDinh, p.Khoan, p.GoiY,
                                          p.SoHopDong, p.BienBan, p.HinhThuc, p.SoHoaDon, p.TienTNCN, p.GhiChu, p.ThieuChungTu
                                   FROM #pla p
                                   WHERE (@plLoc = 'TAT' OR (@plLoc = 'CHUA' AND p.Khoan IS NULL AND p.CoDinh = 0) OR (@plLoc = 'THIEU' AND p.ThieuChungTu = 1))
                                     AND (@plTim IS NULL OR CONCAT(p.NoiDung, N' ', p.MaDuAn, N' ', p.TenDuAn) COLLATE Latin1_General_CI_AI LIKE N'%' + @plTim + N'%')
                                   ORDER BY p.Ngay DESC, p.SoTien DESC FOR JSON PATH)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END
        SELECT * INTO #pl FROM dbo.fn_DUAN_ChiPhiPhanLoai_Dong(@iDuAnId) OPTION (MAXRECURSION 1000);
        SELECT (SELECT DuAnId = @iDuAnId, SuaKT = @iSuaKT,
                       Khoan = JSON_QUERY(N'[{"Ma":"THUENGOAI","Ten":"Thuê ngoài","Nhom":"TK"},{"Ma":"VATTU","Ten":"Vật tư / thiết bị","Nhom":"TK"},{"Ma":"NHANCONG","Ten":"Nhân công","Nhom":"TK"},{"Ma":"KHAC_TK","Ten":"Triển khai khác","Nhom":"TK"},{"Ma":"XT_A","Ten":"Xúc tiến · tư vấn / môi giới","Nhom":"XT"},{"Ma":"XT_B","Ten":"Xúc tiến · kênh / đại lý / thưởng doanh số","Nhom":"XT"},{"Ma":"VH","Ten":"Vận hành, công tác & quản lý","Nhom":"VH"}]'),
                       Dong = (SELECT p.Nguon, p.NguonId, p.Ngay, p.SoTien, p.NoiDung, p.TrangThai, p.Url, p.CoDinh, p.Khoan, p.GoiY, p.SoHopDong, p.BienBan, p.HinhThuc,
                                      p.SoHoaDon, p.TienTNCN, p.GhiChu, p.ThieuChungTu
                               FROM #pl p ORDER BY CASE WHEN p.Khoan IS NULL AND p.CoDinh = 0 THEN 0 ELSE 1 END, p.Ngay DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('GOIKHOAN_DOC', 'GOIKHOAN_LUU')   -- Đợt 5: gói việc khoán giờ của một công việc {CongViecId[, LoaiDuAnId, GhiChu]}
    BEGIN
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @gkCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER), @gkDa UNIQUEIDENTIFIER;
        SELECT @gkDa = DuAnId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @gkCv AND ISNULL(IsDeleted, 0) = 0;
        IF @gkDa IS NULL THROW 52209, N'Công việc chưa gắn dự án — không đặt gói khoán giờ được.', 1;
        IF @iLenh = 'GOIKHOAN_LUU'
        BEGIN
            IF @iSuaGoi = 0 THROW 52205, N'Cần quyền «Dự án · Gói việc khoán giờ» (admin cấp ở Phân quyền).', 1;
            DECLARE @gkLoai UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER),
                    @gkGc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N''), @gkKl UNIQUEIDENTIFIER, @gkCu UNIQUEIDENTIFIER;
            SELECT @gkCu = KhoanLoaiId FROM dbo.DUAN_CONGVIEC_GOIKHOAN WHERE CongViecId = @gkCv;
            IF @gkLoai IS NOT NULL
            BEGIN
                EXEC dbo.sp_DUAN_DinhMuc_KhoiTao @DuAnId = @gkDa, @u = @iUserName;   -- dự án chưa có định mức riêng → chép bộ chuẩn (idempotent)
                SELECT TOP 1 @gkKl = Id FROM dbo.DUAN_KHOAN_LOAI WHERE DuAnId = @gkDa AND LoaiDuAnId = @gkLoai AND IsDeleted = 0 ORDER BY ThuTu;
                IF @gkKl IS NULL THROW 52209, N'Nhóm công việc không có trong định mức của dự án.', 1;
            END
            BEGIN TRAN;
                IF @gkKl IS NULL DELETE dbo.DUAN_CONGVIEC_GOIKHOAN WHERE CongViecId = @gkCv;
                ELSE IF @gkCu IS NULL INSERT dbo.DUAN_CONGVIEC_GOIKHOAN (CongViecId, DuAnId, KhoanLoaiId, GhiChu, NguoiTao) VALUES (@gkCv, @gkDa, @gkKl, @gkGc, @iUserName);
                ELSE UPDATE dbo.DUAN_CONGVIEC_GOIKHOAN SET KhoanLoaiId = @gkKl, GhiChu = @gkGc, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE CongViecId = @gkCv;
                IF ISNULL(CAST(@gkCu AS VARCHAR(36)), '') <> ISNULL(CAST(@gkKl AS VARCHAR(36)), '')
                    INSERT dbo.DUAN_CONGVIEC_GOIKHOAN_LS (CongViecId, KhoanLoaiIdCu, KhoanLoaiIdMoi, GhiChu, Nguoi) VALUES (@gkCv, @gkCu, @gkKl, @gkGc, @iUserName);
            COMMIT;
        END
        -- đọc (cả sau khi lưu)
        SELECT * INTO #gk FROM dbo.fn_DUAN_GoiKhoan(@gkDa);
        DECLARE @gkCua UNIQUEIDENTIFIER, @gkKeThua BIT = 0;
        SELECT @gkCua = KhoanLoaiId, @gkKeThua = KeThua FROM dbo.vw_DUAN_GoiKhoan_Viec WHERE CongViecId = @gkCv;   -- Đợt 6: việc con kế thừa gói việc cha
        SELECT (SELECT CongViecId = @gkCv, DuAnId = @gkDa, SuaGoi = @iSuaGoi, XemTien = @tien, KeThua = @gkKeThua,
                       Goi = JSON_QUERY((SELECT g.KhoanLoaiId, g.LoaiDuAnId, g.TenLoai, g.TyLe, g.TyLeChuan, g.Thue, g.QuyTu,
                                                V = CASE WHEN @full = 1 THEN g.V END, QuyTien = CASE WHEN @tien = 1 THEN g.QuyTien END,
                                                g.RNC, g.QuyGio, g.GioDaDung, GioConLai = CASE WHEN g.QuyGio > 0 THEN g.QuyGio - g.GioDaDung END,
                                                PhanTram = CASE WHEN g.QuyGio > 0 THEN CAST(ROUND(g.GioDaDung * 100.0 / g.QuyGio, 1) AS DECIMAL(9, 1)) END,
                                                g.SoViec, GhiChu = (SELECT GhiChu FROM dbo.DUAN_CONGVIEC_GOIKHOAN WHERE CongViecId = @gkCv),
                                                Nguoi = JSON_QUERY((SELECT TOP 20 Ten = ISNULL(NULLIF(t.Ten, N''), t.UserName), Gio = SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2)))
                                                         FROM dbo.vw_DUAN_GoiKhoan_Viec k JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = k.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                                         JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
                                                         LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiThucHienId
                                                         WHERE k.KhoanLoaiId = g.KhoanLoaiId GROUP BY t.Ten, t.UserName ORDER BY SUM(c.SoGioCong) DESC FOR JSON PATH)),
                                                Viec = JSON_QUERY((SELECT TOP 20 v.Id, v.TenCongViec, Gio = (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0)
                                                         FROM dbo.vw_DUAN_GoiKhoan_Viec k JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = k.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                                         WHERE k.KhoanLoaiId = g.KhoanLoaiId ORDER BY v.NgayTao FOR JSON PATH))
                                         FROM #gk g WHERE g.KhoanLoaiId = @gkCua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                       Nhom = JSON_QUERY((SELECT g.LoaiDuAnId, g.TenLoai, g.TyLe, g.TyLeChuan, g.QuyGio, g.GioDaDung, g.SoViec, Chon = CAST(CASE WHEN g.KhoanLoaiId = @gkCua THEN 1 ELSE 0 END AS BIT)
                                          FROM #gk g ORDER BY g.ThuTu, g.TenLoai FOR JSON PATH)),
                       LichSu = JSON_QUERY((SELECT TOP 10 l.Ngay, l.Nguoi, Cu = a.TenLoai, Moi = b.TenLoai, l.GhiChu FROM dbo.DUAN_CONGVIEC_GOIKHOAN_LS l
                                            LEFT JOIN dbo.DUAN_KHOAN_LOAI a ON a.Id = l.KhoanLoaiIdCu LEFT JOIN dbo.DUAN_KHOAN_LOAI b ON b.Id = l.KhoanLoaiIdMoi
                                            WHERE l.CongViecId = @gkCv ORDER BY l.Id DESC FOR JSON PATH))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'TIENDO_LUU'   -- chủ trì / Kế toán ghi đè % tiến độ (để trống = tự tính)
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @iSuaKT = 0 AND dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán sửa tiến độ.', 1;
        DECLARE @tdMoi DECIMAL(9, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TienDo') AS DECIMAL(9, 2)),
                @tdGc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N'');
        IF @tdMoi < 0 OR @tdMoi > 100 THROW 52207, N'Tiến độ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT @iDuAnId, 'TienDo', CAST((SELECT TienDo FROM dbo.DUAN_QUANTRI_TIENDO WHERE DuAnId = @iDuAnId) AS NVARCHAR(20)), CAST(@tdMoi AS NVARCHAR(20)), @iUserName;
            IF @tdMoi IS NULL DELETE dbo.DUAN_QUANTRI_TIENDO WHERE DuAnId = @iDuAnId;
            ELSE MERGE dbo.DUAN_QUANTRI_TIENDO t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
                 WHEN MATCHED THEN UPDATE SET TienDo = @tdMoi, GhiChu = @tdGc, NguoiSua = @iUserName, NgaySua = GETDATE()
                 WHEN NOT MATCHED THEN INSERT (DuAnId, TienDo, GhiChu, NguoiSua) VALUES (@iDuAnId, @tdMoi, @tdGc, @iUserName);
        COMMIT;
        SELECT (SELECT TienDo = @tdMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 52200, N'Lệnh không hợp lệ.', 1;
END

GO

/* Hộp «Thông báo dự án của tôi»: chính người đăng nhập (@iUserName từ token BE).
   tc-doc → { CheDoChung, DuAn:[{DuAnId, MaDuAn, TenDuAn, VaiTro…, CheDo (riêng hoặc null), HieuLuc}] }
   tc-luu → @iJson {DuAnId (null = chung), CheDo (null = bỏ chọn riêng / về mặc định)} */
CREATE OR ALTER    PROCEDURE dbo.sp_DUAN_TB_ThamQuyen
    @iLenh VARCHAR(20), @iUserName NVARCHAR(100), @iJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @uid UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @uid IS NULL THROW 51960, N'Không xác định được tài khoản.', 1;
    DECLARE @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000', @ngay DATE = CAST(GETDATE() AS DATE);
    DECLARE @mdDt VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE((SELECT GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_TB_THAMQUYEN'), '$.MacDinhDoiTac'), ''), 'TOMTAT');
    IF @iLenh = 'tc-luu'
    BEGIN
        DECLARE @da UNIQUEIDENTIFIER = ISNULL(TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId')), @rong);
        DECLARE @cd VARCHAR(10) = NULLIF(UPPER(JSON_VALUE(@iJson, '$.CheDo')), '');
        IF @cd IS NOT NULL AND @cd NOT IN ('DAYDU', 'TOMTAT', 'XULY', 'TAT') THROW 51961, N'Cách nhận không hợp lệ.', 1;
        IF @da <> @rong AND NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@da, @ngay) WHERE UserId = @uid)
            THROW 51962, N'Bạn không còn thẩm quyền với dự án này.', 1;
        IF @cd IS NULL DELETE FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = @da;
        ELSE IF EXISTS (SELECT 1 FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = @da)
            UPDATE dbo.DUAN_TB_TQ_TUYCHON SET CheDo = @cd, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE UserId = @uid AND DuAnId = @da;
        ELSE INSERT dbo.DUAN_TB_TQ_TUYCHON (UserId, DuAnId, CheDo, NguoiSua) VALUES (@uid, @da, @cd, @iUserName);
        SET @iLenh = 'tc-doc';
    END
    IF @iLenh = 'tc-doc'
    BEGIN
        -- dự án đang có thẩm quyền: chủ trì / quản lý chấm công / phụ trách chính / đối tác (dự án chưa kết thúc)
        SELECT DISTINCT x.DuAnId INTO #cua FROM (
            SELECT d.Id DuAnId FROM dbo.DUAN_QUANLYDUAN d WHERE d.NguoiChuTriId = @uid AND ISNULL(d.IsDeleted, 0) = 0
            UNION ALL SELECT q.DuAnId FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId WHERE a.Id = @uid AND q.TrangThai = 1 AND q.DuAnId IS NOT NULL
            UNION ALL SELECT c.DuAnId FROM dbo.CL_DUAN_CC_CHINH c WHERE c.TaiKhoanId = @uid
            UNION ALL SELECT o.DuAnId FROM dbo.DUAN_DOITAC o JOIN dbo.TAIKHOAN a ON a.NhanSuId = o.NhanSuId WHERE a.Id = @uid AND o.TrangThai = 1) x;
        SELECT (SELECT CheDoChung = (SELECT CheDo FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = @rong),
                       MacDinhDoiTac = @mdDt,
                       DuAn = (SELECT da.Id AS DuAnId, da.MaDuAn, da.TenDuAn, t.LaChuTri, t.LaQuanLy, t.LaUyQuyen, t.LaChinh, t.LaDoiTac, t.ChiDoiTac,
                                      CheDo = (SELECT CheDo FROM dbo.DUAN_TB_TQ_TUYCHON WHERE UserId = @uid AND DuAnId = da.Id),
                                      HieuLuc = dbo.fn_DUAN_TB_CheDo(@uid, da.Id, CASE WHEN t.ChiDoiTac = 1 THEN @mdDt ELSE 'DAYDU' END)
                               FROM #cua c JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId AND ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 9)
                               CROSS APPLY dbo.fn_DUAN_NguoiThamQuyen(da.Id, @ngay) t
                               WHERE t.UserId = @uid
                               ORDER BY da.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 51963, N'Lệnh không hợp lệ.', 1;
END

GO

/* ---------- N8: dự án thiếu thành phần ---------- */
CREATE OR ALTER   PROCEDURE dbo.sp_DUAN_ThanhPhan_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.ThanhPhan.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    DECLARE @ngay DATE = CAST(@bg AS DATE),
            @tuan VARCHAR(10) = CONCAT(YEAR(DATEADD(DAY, 3 - (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7, @bg)), '-W', DATEPART(ISO_WEEK, @bg)),
            @sau INT = dbo.fn_HT_NhacBoSung_So('$.ThanhPhan.SauNgay', 3),
            @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0);
    SELECT da.Id, da.MaDuAn, ChuTri = ct.Id,
           ThieuChuTri = CAST(CASE WHEN ct.Id IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuQl = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= DATEADD(DAY, -30, @ngay))
                                AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = da.Id AND q.TrangThai = 1 AND (q.HetHan IS NULL OR q.HetHan >= @ngay))
                               THEN 1 ELSE 0 END AS BIT)
    INTO #tp
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.IsActived, 1) = 1 AND ISNULL(da.TrangThaiDuAnId, 0) NOT IN (6, 9)
      AND (da.ThoiGianKetThuc IS NULL OR da.ThoiGianKetThuc >= @ngay) AND da.NgayTao <= DATEADD(DAY, -@sau, @bg);
    DELETE #tp WHERE ThieuChuTri = 0 AND ThieuQl = 0;
    IF NOT EXISTS (SELECT 1 FROM #tp) RETURN;
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo NVARCHAR(20), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT t.ChuTri, CONCAT(COUNT(*), N' dự án bạn chủ trì chưa có người quản lý chấm công'),
           CONCAT(STRING_AGG(CAST(ISNULL(t.MaDuAn, N'?') AS NVARCHAR(MAX)), N', '), N' có chấm công 30 ngày qua nhưng chưa giao người quản lý chấm công. Mở Phân công dự án để giao.'),
           N'/PhanCongDuAn', 'warn', CONCAT(N'THANHPHAN-CT|', @tuan)
    FROM #tp t WHERE t.ThieuQl = 1 AND t.ChuTri IS NOT NULL GROUP BY t.ChuTri;
    INSERT #NhacGui
    SELECT @ceo, CONCAT(N'Dự án đang chạy thiếu thành phần: ', SUM(CAST(ThieuChuTri AS INT)), N' chưa chủ trì · ', SUM(CAST(ThieuQl AS INT)), N' chưa quản lý chấm công'),
           CONCAT(N'Chưa chủ trì: ', ISNULL((SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N', ') FROM (SELECT TOP 15 m = ISNULL(MaDuAn, N'?') FROM #tp WHERE ThieuChuTri = 1 ORDER BY MaDuAn) a), N'—'),
                  N'. Chưa quản lý chấm công: ', ISNULL((SELECT STRING_AGG(CAST(m AS NVARCHAR(MAX)), N', ') FROM (SELECT TOP 15 m = ISNULL(MaDuAn, N'?') FROM #tp WHERE ThieuQl = 1 ORDER BY MaDuAn) b), N'—'), N'.'),
           N'/PhanCongDuAn', 'warn', CONCAT(N'THANHPHAN-CEO|', @tuan)
    FROM #tp HAVING COUNT(*) > 0 AND @ceo IS NOT NULL;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'thanhphan';
END

GO

/* ---------- Thủ tục chính ---------- */
CREATE OR ALTER   PROCEDURE dbo.sp_HR_OT_DANGKY
    @iLenh VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @MA_CN VARCHAR(100) = 'chamcongnhanvien_dangkyotcontroller';
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, '')));
    IF ISJSON(ISNULL(@iJson, '{}')) = 0 SET @iJson = '{}';
    DECLARE @me UNIQUEIDENTIFIER, @meNs UNIQUEIDENTIFIER, @mePb UNIQUEIDENTIFIER, @meCv UNIQUEIDENTIFIER;
    SELECT TOP 1 @me = t.Id, @meNs = t.NhanSuId, @mePb = COALESCE(n.PhongBanId, t.PhongBanId), @meCv = COALESCE(n.ChucVuId, t.ChucVuID)
    FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0;
    IF @me IS NULL THROW 52401, N'Vui lòng đăng nhập.', 1;

    DECLARE @ceo BIT = dbo.fn_HT_LaCeo(@u);
    DECLARE @ma INT = CASE WHEN EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @MA_CN AND ISNULL(IsActived, 1) = 1)
                           THEN dbo.fn_HT_QuyenHieuLuc_Ma(@u, @MA_CN) ELSE 3 END;   -- chưa có dòng chức năng → Xem + Thêm (như ChanTheoDong)
    IF @ceo = 1 SET @ma = 63;
    IF @ma & 1 = 0 THROW 52402, N'Bạn chưa được phân quyền «Đăng ký làm thêm ngoài giờ». Liên hệ quản trị.', 1;
    DECLARE @toanQuyen BIT = CASE WHEN @ma & 16 = 16 THEN 1 ELSE 0 END,
            @xemHet BIT = CASE WHEN @ma & 48 > 0 THEN 1 ELSE 0 END,
            @laLd BIT = CASE WHEN @mePb IS NOT NULL AND dbo.fn_HR_LaLanhDao(@meCv) = 1 THEN 1 ELSE 0 END;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @lenh VARCHAR(20) = LOWER(LTRIM(RTRIM(ISNULL(@iLenh, ''))));

    /* phạm vi: người tôi quản lý (mọi cấp) + phòng tôi lãnh đạo */
    CREATE TABLE #P (TkId UNIQUEIDENTIFIER PRIMARY KEY, Cap INT NOT NULL, Ld BIT NOT NULL);
    INSERT #P (TkId, Cap, Ld) SELECT TaiKhoanId, Cap, 0 FROM dbo.fn_DG_CapDuoi(@me);
    IF @laLd = 1
    BEGIN
        UPDATE p SET Ld = 1 FROM #P p JOIN dbo.TAIKHOAN t ON t.Id = p.TkId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE COALESCE(n.PhongBanId, t.PhongBanId) = @mePb;
        INSERT #P (TkId, Cap, Ld)
        SELECT t.Id, 99, 1 FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Id <> @me AND COALESCE(n.PhongBanId, t.PhongBanId) = @mePb AND NOT EXISTS (SELECT 1 FROM #P x WHERE x.TkId = t.Id);
    END

    /* ánh xạ loại NV → nhóm NS (cấu hình Tổng quan nhân sự, như sp_HR_OT_DanhSach) */
    DECLARE @map TABLE (Loai INT PRIMARY KEY, Nhom VARCHAR(5));
    DECLARE @cfgN NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'NS_NHOM_TONGQUAN');
    IF ISJSON(@cfgN) = 1
        INSERT @map (Loai, Nhom)
        SELECT DISTINCT TRY_CAST(v.value AS INT), g.[key] FROM OPENJSON(@cfgN) g CROSS APPLY OPENJSON(g.value) v
        WHERE g.[key] IN ('NS01', 'NS02', 'NS03', 'NS04') AND TRY_CAST(v.value AS INT) IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM OPENJSON(@cfgN) g2 CROSS APPLY OPENJSON(g2.value) v2 WHERE TRY_CAST(v2.value AS INT) = TRY_CAST(v.value AS INT) AND g2.[key] < g.[key]);
    IF NOT EXISTS (SELECT 1 FROM @map)
        INSERT @map VALUES (1, 'NS01'), (2, 'NS01'), (4, 'NS01'), (5, 'NS01'), (6, 'NS01'), (3, 'NS02'), (8, 'NS02'), (7, 'NS04'), (9, 'NS04');

    DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.Ids') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
    IF TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER) IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @ids WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER))
        INSERT @ids VALUES (TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER));
    DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');

    /* ===== quyền theo dòng (dùng cho ds + các lệnh ghi) ===== */
    CREATE TABLE #R (Id UNIQUEIDENTIFIER PRIMARY KEY, TkId UNIQUEIDENTIFIER, TrangThai VARCHAR(12), Ngay DATE, Khoa BIT, LaToi BIT, Cap INT NULL, Ld BIT,
                     CoLd BIT, CoSua BIT, CoHuy BIT, CoXN BIT, CoDuyet BIT, CoHuyDuyet BIT, CoDcGio BIT, XemTien BIT, NguoiDuyetId UNIQUEIDENTIFIER, NguoiXacNhanId UNIQUEIDENTIFIER,
                     NguoiTaoId UNIQUEIDENTIFIER);
    DECLARE @nam INT, @thang INT, @cheDo VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@iJson, '$.CheDo'), 'canhan'));
    IF @lenh = 'ds'
    BEGIN
        SET @nam = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Nam') AS INT), YEAR(@homNay));
        SET @thang = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Thang') AS INT), MONTH(@homNay));
        IF @thang NOT BETWEEN 1 AND 12 OR @nam NOT BETWEEN 2000 AND 2100 THROW 52403, N'Tháng không hợp lệ.', 1;
        DECLARE @tkLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER),
                @nsLoc UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NhanSuId') AS UNIQUEIDENTIFIER);   -- màn khác nhúng theo hồ sơ nhân sự
        IF @tkLoc IS NULL AND @nsLoc IS NOT NULL
            SET @tkLoc = ISNULL((SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t WHERE t.NhanSuId = @nsLoc AND ISNULL(t.IsDeleted, 0) = 0 ORDER BY ISNULL(t.IsActived, 1) DESC),
                                (SELECT TOP 1 t.Id FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = @nsLoc AND n.MaNhanSu IN (t.MaNV, t.UserName) WHERE ISNULL(t.IsDeleted, 0) = 0));
        IF @nsLoc IS NOT NULL AND @tkLoc IS NULL SET @tkLoc = '00000000-0000-0000-0000-000000000001';   -- hồ sơ chưa có tài khoản → rỗng
        INSERT #R (Id, TkId, TrangThai, Ngay, NguoiDuyetId, NguoiXacNhanId, NguoiTaoId)
        SELECT d.Id, d.TaiKhoanId, d.TrangThai, d.Ngay, d.NguoiDuyetId, d.NguoiXacNhanId, d.NguoiTaoId
        FROM dbo.HR_OT_DANGKY d
        WHERE d.Ngay >= DATEFROMPARTS(@nam, @thang, 1) AND d.Ngay <= EOMONTH(DATEFROMPARTS(@nam, @thang, 1))
          AND (@tkLoc IS NULL OR d.TaiKhoanId = @tkLoc)
          AND (CASE WHEN @cheDo = 'canhan' THEN CASE WHEN d.TaiKhoanId = @me OR d.NguoiTaoId = @me THEN 1 ELSE 0 END
                    WHEN @cheDo = 'ketoan' AND (@xemHet = 1 OR @ceo = 1) THEN 1
                    WHEN @xemHet = 1 OR @ceo = 1 THEN 1
                    ELSE CASE WHEN d.TaiKhoanId = @me OR EXISTS (SELECT 1 FROM #P p WHERE p.TkId = d.TaiKhoanId) THEN 1 ELSE 0 END END) = 1;
    END
    ELSE
        INSERT #R (Id, TkId, TrangThai, Ngay, NguoiDuyetId, NguoiXacNhanId, NguoiTaoId)
        SELECT d.Id, d.TaiKhoanId, d.TrangThai, d.Ngay, d.NguoiDuyetId, d.NguoiXacNhanId, d.NguoiTaoId FROM dbo.HR_OT_DANGKY d JOIN @ids i ON i.Id = d.Id;

    UPDATE r SET LaToi = CASE WHEN r.TkId = @me THEN 1 ELSE 0 END, Cap = p.Cap, Ld = ISNULL(p.Ld, 0),
                 Khoa = dbo.fn_HR_LUONG_KhoaChiTraDV(YEAR(r.Ngay), MONTH(r.Ngay), t.DonViId),
                 CoLd = CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                                          WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> r.TkId
                                            AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1) THEN 1 ELSE 0 END
    FROM #R r JOIN dbo.TAIKHOAN t ON t.Id = r.TkId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId LEFT JOIN #P p ON p.TkId = r.TkId;
    UPDATE #R SET
        CoSua = CASE WHEN Khoa = 0 AND TrangThai = 'CHO_XN' AND (LaToi = 1 OR NguoiTaoId = @me) AND @ma & 2 = 2 THEN 1 ELSE 0 END,
        CoHuy = CASE WHEN Khoa = 0 AND TrangThai IN ('CHO_XN', 'CHO_DUYET') AND (LaToi = 1 OR NguoiTaoId = @me OR @toanQuyen = 1) THEN 1 ELSE 0 END,
        CoXN = CASE WHEN Khoa = 0 AND TrangThai = 'CHO_XN' AND Ngay <= @homNay AND (LaToi = 0 OR @ceo = 1)
                         AND (@toanQuyen = 1 OR Cap IS NOT NULL) THEN 1 ELSE 0 END,
        CoDuyet = CASE WHEN Khoa = 0 AND TrangThai IN ('CHO_XN', 'CHO_DUYET') AND Ngay <= @homNay AND (LaToi = 0 OR @ceo = 1)
                         AND (@toanQuyen = 1 OR Ld = 1 OR (Cap BETWEEN 2 AND 98) OR (Cap = 1 AND CoLd = 0)) THEN 1 ELSE 0 END,
        CoHuyDuyet = CASE WHEN Khoa = 0 AND TrangThai IN ('DA_DUYET', 'KHONG_DUYET') AND (@toanQuyen = 1 OR NguoiDuyetId = @me OR (TrangThai = 'KHONG_DUYET' AND NguoiXacNhanId = @me)) THEN 1 ELSE 0 END,
        CoDcGio = CASE WHEN Khoa = 0 AND TrangThai = 'DA_DUYET' AND (@toanQuyen = 1 OR NguoiDuyetId = @me) THEN 1 ELSE 0 END,
        XemTien = CASE WHEN LaToi = 1 OR @ceo = 1 OR @xemHet = 1 THEN 1 ELSE 0 END;
    /* CHO_XN chỉ «duyệt thẳng» khi người đó cũng xác nhận được (gộp 2 bước) */
    UPDATE #R SET CoDuyet = 0 WHERE TrangThai = 'CHO_XN' AND CoXN = 0;

    /* ===== ds ===== */
    IF @lenh = 'ds'
    BEGIN
        DECLARE @nhom VARCHAR(5) = NULLIF(JSON_VALUE(@iJson, '$.Nhom'), ''), @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.PhongBanId') AS UNIQUEIDENTIFIER),
                @tt VARCHAR(12) = NULLIF(UPPER(JSON_VALUE(@iJson, '$.TrangThai')), '');
        DECLARE @tu DATE = DATEFROMPARTS(@nam, @thang, 1); DECLARE @den DATE = EOMONTH(@tu);
        SELECT d.*, r.LaToi, r.Khoa, r.CoSua, r.CoHuy, r.CoXN, r.CoDuyet, r.CoHuyDuyet, r.CoDcGio, r.XemTien,
               HoTen = COALESCE(n.HoTen, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), t.UserName), t.UserName, n.MaNhanSu,
               PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId), PhongBan = pbn.TenGoi,
               NhomHt = COALESCE(d.Nhom, m.Nhom, 'KHAC'), da.MaDuAn, da.TenDuAn, TenViecLq = lq.TenCongViec,
               NguoiXN = LTRIM(RTRIM(ISNULL(xn.HoLot, N'') + N' ' + ISNULL(xn.Ten, N''))), NguoiPD = LTRIM(RTRIM(ISNULL(pd.HoLot, N'') + N' ' + ISNULL(pd.Ten, N''))),
               QuanLy = LTRIM(RTRIM(ISNULL(ql.HoLot, N'') + N' ' + ISNULL(ql.Ten, N''))),
               OtKhac = (SELECT CAST(SUM(ISNULL(ct.SoGioCong, 0)) AS DECIMAL(7, 2)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
                         WHERE ct.IsOT = 1 AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0 AND cv.NguoiThucHienId = d.TaiKhoanId
                           AND ct.NgayHoanThanh >= d.Ngay AND ct.NgayHoanThanh < DATEADD(DAY, 1, d.Ngay) AND (d.ChiTietOTId IS NULL OR ct.Id <> d.ChiTietOTId)
                           AND NOT EXISTS (SELECT 1 FROM dbo.HR_OT_DANGKY z WHERE z.ChiTietOTId = ct.Id))
        INTO #D
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id
        JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = COALESCE(d.NhanSuId, t.NhanSuId)
        LEFT JOIN dbo.DM_PHONGBAN pbn ON pbn.Id = COALESCE(n.PhongBanId, t.PhongBanId)
        LEFT JOIN @map m ON m.Loai = n.LoaiNhanVienId
        LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC lq ON lq.Id = d.CongViecLienQuanId
        LEFT JOIN dbo.TAIKHOAN xn ON xn.Id = d.NguoiXacNhanId
        LEFT JOIN dbo.TAIKHOAN pd ON pd.Id = d.NguoiDuyetId
        LEFT JOIN dbo.TAIKHOAN ql ON ql.Id = t.NguoiQuanLyId;

        DECLARE @dsPb NVARCHAR(MAX) = (SELECT DISTINCT Id = x.PhongBanId, Ten = x.PhongBan FROM #D x WHERE x.PhongBanId IS NOT NULL FOR JSON PATH);
        DECLARE @dsNg NVARCHAR(MAX) = (SELECT DISTINCT Id = x.TaiKhoanId, Ten = x.HoTen, x.UserName FROM #D x FOR JSON PATH);
        DELETE FROM #D WHERE (@pb IS NOT NULL AND ISNULL(PhongBanId, '00000000-0000-0000-0000-000000000000') <> @pb) OR (@nhom IS NOT NULL AND NhomHt <> @nhom)
            OR (@tt IS NULL AND TrangThai = 'HUY')
            OR (@tt = 'CHO' AND TrangThai NOT IN ('CHO_XN', 'CHO_DUYET'))
            OR (@tt = 'CHOTOI' AND CoXN = 0 AND CoDuyet = 0)
            OR (@tt IN ('CHO_XN', 'CHO_DUYET', 'DA_DUYET', 'KHONG_DUYET', 'HUY') AND TrangThai <> @tt);
        /* người có thể đăng ký thay (quản lý → cấp dưới) */
        DECLARE @dsThay NVARCHAR(MAX) = CASE WHEN @ma & 2 = 2 THEN
            (SELECT Id = t.Id, Ten = COALESCE(n.HoTen, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), t.UserName), t.UserName, n.MaNhanSu
             FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
             WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND (t.Id = @me OR EXISTS (SELECT 1 FROM #P p WHERE p.TkId = t.Id AND p.Cap < 99) OR (@toanQuyen = 1 AND @cheDo <> 'canhan'))
             ORDER BY CASE WHEN t.Id = @me THEN 0 ELSE 1 END, 2 FOR JSON PATH) END;

        SELECT (SELECT Nam = @nam, Thang = @thang, CheDo = @cheDo,
                Khoa = dbo.fn_HR_LUONG_KhoaChiTra(@nam, @thang),
                Quyen = JSON_QUERY((SELECT Xem = CAST(1 AS BIT), Them = CAST(CASE WHEN @ma & 2 = 2 THEN 1 ELSE 0 END AS BIT), ToanQuyen = @toanQuyen, XemHet = @xemHet,
                                           LaCeo = @ceo, LaQuanLy = CAST(CASE WHEN EXISTS (SELECT 1 FROM #P) OR @toanQuyen = 1 THEN 1 ELSE 0 END AS BIT),
                                           XemTien = CAST(CASE WHEN @ceo = 1 OR @xemHet = 1 THEN 1 ELSE 0 END AS BIT), TkId = @me
                                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                Tong = JSON_QUERY((SELECT TongGio = ISNULL(SUM(CASE WHEN TrangThai <> 'HUY' THEN SoGioDK END), 0),
                                          GioDuyet = ISNULL(SUM(CASE WHEN TrangThai = 'DA_DUYET' THEN SoGioDuyet END), 0),
                                          GioCho = ISNULL(SUM(CASE WHEN TrangThai IN ('CHO_XN', 'CHO_DUYET') THEN SoGioDK END), 0),
                                          GioKhong = ISNULL(SUM(CASE WHEN TrangThai = 'KHONG_DUYET' THEN SoGioDK END), 0),
                                          SoCho = SUM(CASE WHEN TrangThai IN ('CHO_XN', 'CHO_DUYET') THEN 1 ELSE 0 END),
                                          SoChoToi = SUM(CASE WHEN CoXN = 1 OR CoDuyet = 1 THEN 1 ELSE 0 END),
                                          ChiPhi = SUM(CASE WHEN XemTien = 1 AND TrangThai <> 'HUY' AND TrangThai <> 'KHONG_DUYET'
                                                            THEN ROUND(ISNULL(DonGia, 0) * CASE WHEN TrangThai = 'DA_DUYET' THEN ISNULL(SoGioDuyet, 0) ELSE SoGioDK END, 0) END),
                                          CoAnTien = CAST(MAX(CASE WHEN XemTien = 0 THEN 1 ELSE 0 END) AS BIT),
                                          SoNhiemVu = SUM(CASE WHEN TrangThai <> 'HUY' THEN 1 ELSE 0 END),
                                          SoNguoi = COUNT(DISTINCT TaiKhoanId)
                                   FROM #D FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                DsPhongBan = JSON_QUERY(ISNULL(@dsPb, '[]')), DsNguoi = JSON_QUERY(ISNULL(@dsNg, '[]')), DsThay = JSON_QUERY(ISNULL(@dsThay, '[]')),
                Ds = JSON_QUERY(ISNULL((SELECT Id, TkId = TaiKhoanId, HoTen, UserName, MaNhanSu, PhongBan, Nhom = NhomHt, DuAnId, MaDuAn, TenDuAn,
                                               CongViecLienQuanId, TenViecLq, Ngay = CONVERT(VARCHAR(10), Ngay, 23), TuGio = CONVERT(VARCHAR(5), TuGio, 108), DenGio = CONVERT(VARCHAR(5), DenGio, 108),
                                               NoiDung, KetQuaCanDat, DVT, KhoiLuong, SoGioDK, KetQuaThucHien, HeSo,
                                               DonGia = CASE WHEN XemTien = 1 THEN DonGia END,
                                               ThanhTien = CASE WHEN XemTien = 1 THEN ROUND(ISNULL(DonGia, 0) * CASE WHEN TrangThai = 'DA_DUYET' THEN ISNULL(SoGioDuyet, 0) ELSE SoGioDK END, 0) END,
                                               TrangThai, DatKetQua, KetQuaXacNhan, SoGioXN, NguoiXN, XacNhanLuc = CONVERT(VARCHAR(16), XacNhanLuc, 120),
                                               SoGioDuyet, NguoiPD, DuyetLuc = CONVERT(VARCHAR(16), DuyetLuc, 120), LyDo, QuanLy, OtKhac,
                                               CongViecOTId, LaToi, Khoa, CoSua, CoHuy, CoXN, CoDuyet, CoHuyDuyet, CoDcGio
                                        FROM #D ORDER BY HoTen, Ngay, NgayTao FOR JSON PATH), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ===== chon: dự án + việc liên quan của người làm thêm ===== */
    IF @lenh = 'chon'
    BEGIN
        DECLARE @tkC UNIQUEIDENTIFIER = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER), @me);
        SELECT (SELECT
            DsDuAn = JSON_QUERY(ISNULL((SELECT Id = da.Id, Ma = da.MaDuAn, Ten = da.TenDuAn,
                        Cua = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv WHERE cv.DuAnId = da.Id AND cv.NguoiThucHienId = @tkC AND ISNULL(cv.IsDeleted, 0) = 0
                                                      AND cv.NgayTao >= DATEADD(DAY, -180, @homNay))
                                        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = da.Id AND pc.NhanSuId = @tkC AND ISNULL(pc.IsDeleted, 0) = 0)
                                        OR da.NguoiChuTriId = @tkC THEN 1 ELSE 0 END AS BIT)
                     FROM dbo.DUAN_QUANLYDUAN da
                     WHERE ISNULL(da.IsDeleted, 0) = 0 AND NOT (da.TrangThaiDuAnId IN (6, 9) OR ((da.TrangThaiDuAnId IS NULL OR da.TrangThaiDuAnId < 1 OR da.TrangThaiDuAnId > 9) AND ISNULL(da.IsActived, 1) = 0))
                     ORDER BY 4 DESC, da.MaDuAn FOR JSON PATH), '[]')),
            DsViec = JSON_QUERY(ISNULL((SELECT TOP 300 Id = cv.Id, Ten = cv.TenCongViec, cv.DuAnId
                     FROM dbo.DUAN_QUANLYCONGVIEC cv
                     WHERE cv.NguoiThucHienId = @tkC AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(cv.TrangThaiId, 0) <> 6
                       AND ISNULL(cv.GhiChu, N'') NOT LIKE N'[[]OT-DK:%'
                     ORDER BY cv.NgayTao DESC FOR JSON PATH), '[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ===== ls ===== */
    IF @lenh = 'ls'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF NOT EXISTS (SELECT 1 FROM #R WHERE LaToi = 1 OR NguoiTaoId = @me OR Cap IS NOT NULL OR @xemHet = 1 OR @ceo = 1) THROW 52405, N'Bạn không xem được đăng ký này.', 1;
        SELECT (SELECT Ds = JSON_QUERY(ISNULL((SELECT l.HanhDong, l.TrangThaiCu, l.TrangThaiMoi, l.SoGio, l.GhiChu, Luc = CONVERT(VARCHAR(16), l.Luc, 120),
                                                      Nguoi = LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), a.UserName
                                               FROM dbo.HR_OT_DANGKY_LS l JOIN @ids i ON i.Id = l.DangKyId LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.NguoiId
                                               ORDER BY l.Luc DESC, l.Id DESC FOR JSON PATH), '[]')) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* thông báo gom theo người nhận */
    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(300));
    CREATE TABLE #Bao (DangKyId UNIQUEIDENTIFIER, Nhan UNIQUEIDENTIFIER, Loai VARCHAR(10));
    DECLARE @tenMe NVARCHAR(300) = (SELECT LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))) FROM dbo.TAIKHOAN WHERE Id = @me);
    DECLARE @n INT = 0;

    /* ===== luu: thêm / sửa ===== */
    IF @lenh = 'luu'
    BEGIN
        IF @ma & 2 = 0 THROW 52406, N'Bạn chưa có quyền Thêm ở «Đăng ký làm thêm ngoài giờ».', 1;
        DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
        DECLARE @tk UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.TkId') AS UNIQUEIDENTIFIER), @tkMa NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TkMa'))), N'');
        IF @tk IS NULL AND @tkMa IS NOT NULL   -- nhập Excel: mã nhân sự hoặc tên đăng nhập
            SELECT TOP 1 @tk = t.Id FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
            WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.UserName = @tkMa OR n.MaNhanSu = @tkMa OR t.MaNV = @tkMa) ORDER BY CASE WHEN t.UserName = @tkMa THEN 0 ELSE 1 END;
        IF @tkMa IS NOT NULL AND @tk IS NULL THROW 52407, N'Không tìm thấy tài khoản theo mã / tên đăng nhập đã nhập.', 1;
        SET @tk = ISNULL(@tk, @me);
        IF @id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM #R WHERE Id = @id) THROW 52404, N'Không tìm thấy đăng ký.', 1;
            IF NOT EXISTS (SELECT 1 FROM #R WHERE Id = @id AND CoSua = 1) THROW 52408, N'Chỉ sửa được đăng ký của mình khi đang chờ xác nhận và tháng lương chưa chi.', 1;
            SET @tk = (SELECT TkId FROM #R WHERE Id = @id);
        END
        ELSE IF @tk <> @me AND @toanQuyen = 0 AND NOT EXISTS (SELECT 1 FROM #P WHERE TkId = @tk AND Cap < 99)
            THROW 52409, N'Chỉ đăng ký thay cho người bạn quản lý.', 1;

        DECLARE @ngay DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Ngay') AS DATE), @tuG TIME(0) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.TuGio'), '') AS TIME(0)),
                @denG TIME(0) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.DenGio'), '') AS TIME(0)), @da UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
                @daMa NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.MaDuAn'))), N''),
                @lq UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.CongViecLienQuanId'), '') AS UNIQUEIDENTIFIER),
                @nd NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), N''), @kq NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQuaCanDat'))), N''),
                @dvt NVARCHAR(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.DVT'))), N''), @kl DECIMAL(12, 2) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.KhoiLuong'), '') AS DECIMAL(12, 2)),
                @gio DECIMAL(5, 2) = TRY_CAST(JSON_VALUE(@iJson, '$.SoGioDK') AS DECIMAL(5, 2)), @kqth NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQuaThucHien'))), N'');
        IF @da IS NULL AND @daMa IS NOT NULL SET @da = (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @daMa AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao DESC);
        IF @ngay IS NULL THROW 52410, N'Chọn ngày làm thêm.', 1;
        IF @ngay > DATEADD(DAY, 62, @homNay) OR @ngay < DATEADD(YEAR, -1, @homNay) THROW 52411, N'Ngày làm thêm phải trong vòng 1 năm trước đến 2 tháng tới.', 1;
        IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND ISNULL(IsDeleted, 0) = 0) THROW 52412, N'Chọn dự án làm thêm (dự án nội bộ nếu không thuộc dự án khách hàng).', 1;
        IF @nd IS NULL THROW 52413, N'Nhập nội dung công việc làm thêm.', 1;
        IF @kq IS NULL THROW 52414, N'Nhập kết quả cần đạt — căn cứ để quản lý xác nhận.', 1;
        IF @tuG IS NOT NULL AND @denG IS NOT NULL AND @gio IS NULL
            SET @gio = CAST(ROUND((DATEDIFF(MINUTE, @tuG, @denG) + CASE WHEN @denG <= @tuG THEN 1440 ELSE 0 END) / 60.0 * 4, 0) / 4 AS DECIMAL(5, 2));
        IF @gio IS NULL OR @gio <= 0 OR @gio > 16 THROW 52415, N'Số giờ đăng ký phải lớn hơn 0 và không quá 16.', 1;
        IF dbo.fn_HR_LUONG_KhoaChiTraDV(YEAR(@ngay), MONTH(@ngay), (SELECT DonViId FROM dbo.TAIKHOAN WHERE Id = @tk)) = 1
            THROW 52416, N'Tháng này đã chi lương — không đăng ký / sửa được.', 1;
        IF @lq IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @lq AND ISNULL(IsDeleted, 0) = 0) SET @lq = NULL;
        IF EXISTS (SELECT 1 FROM dbo.HR_OT_DANGKY WHERE TaiKhoanId = @tk AND Ngay = @ngay AND TrangThai NOT IN ('HUY', 'KHONG_DUYET') AND (@id IS NULL OR Id <> @id)
                   GROUP BY TaiKhoanId HAVING SUM(SoGioDK) + @gio > 16)
            THROW 52417, N'Tổng giờ đăng ký làm thêm trong ngày vượt 16 giờ.', 1;

        /* đơn giá dự kiến */
        DECLARE @ns UNIQUEIDENTIFIER, @dv UNIQUEIDENTIFIER, @loai INT, @nhomNs VARCHAR(5), @luongCb DECIMAL(18, 2), @cong DECIMAL(18, 2), @heSo DECIMAL(4, 2), @luongGio DECIMAL(18, 0);
        SELECT @ns = t.NhanSuId, @dv = t.DonViId FROM dbo.TAIKHOAN t WHERE t.Id = @tk;
        IF @ns IS NULL SET @ns = (SELECT TOP 1 n.Id FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0 WHERE t.Id = @tk);
        SET @loai = (SELECT TOP 1 LoaiNhanVienId FROM dbo.fn_HR_NhanSu_LoaiTaiNgay(@ns, @ngay));
        SET @nhomNs = ISNULL((SELECT Nhom FROM @map WHERE Loai = @loai), 'KHAC');
        DECLARE @cfgOt NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'OT_DANGKY');
        IF ISJSON(@cfgOt) = 0 SET @cfgOt = '{}';
        SELECT @heSo = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @ngay AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                                 THEN ISNULL(TRY_CAST(JSON_VALUE(@cfgOt, '$.HeSoLe') AS DECIMAL(4, 2)), 3)
                            WHEN x.HeSo = 0 THEN ISNULL(TRY_CAST(JSON_VALUE(@cfgOt, '$.HeSoNghi') AS DECIMAL(4, 2)), 2)
                            ELSE ISNULL(TRY_CAST(JSON_VALUE(@cfgOt, '$.HeSoThuong') AS DECIMAL(4, 2)), 1.5) END
        FROM dbo.fn_CC_CongTy_LichNgay(@ngay) x;
        SET @luongGio = TRY_CAST(JSON_VALUE(@cfgOt, '$.DonGiaNhom.' + @nhomNs) AS DECIMAL(18, 0));
        IF ISNULL(@luongGio, 0) <= 0
        BEGIN
            IF ISNULL(@loai, 0) = 1
                SET @luongCb = COALESCE((SELECT TOP 1 COALESCE(NULLIF(CAST(bl.LuongTinhLuong AS DECIMAL(18, 2)), 0), NULLIF(CAST(bl.LuongHopDong AS DECIMAL(18, 2)), 0))
                                         FROM dbo.HR_BANGLUONG_THANG bl WHERE bl.NhanSuId = @ns AND ISNULL(bl.IsDeleted, 0) = 0 AND bl.Nam * 100 + bl.Thang <= YEAR(@ngay) * 100 + MONTH(@ngay)
                                         ORDER BY bl.Nam DESC, bl.Thang DESC),
                                        (SELECT NULLIF(CAST(MucLuong AS DECIMAL(18, 2)), 0) FROM dbo.THONGTINNHANSU WHERE Id = @ns));
            ELSE
                SET @luongCb = (SELECT TOP 1 MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO WHERE TuNgay <= EOMONTH(@ngay) AND (DenNgay IS NULL OR DenNgay >= DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1))
                                AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TuNgay DESC);
            DECLARE @y INT = YEAR(@ngay), @mo INT = MONTH(@ngay);
            EXEC dbo.sp_HR_GetSoNgayLamViecQuyDinh @iNam = @y, @iThang = @mo, @iChinhSachNgayCongId = NULL, @oSoNgayLamViecQuyDinh = @cong OUTPUT;
            IF ISNULL(@cong, 0) <= 0 SET @cong = 26;
            SET @luongGio = CASE WHEN ISNULL(@luongCb, 0) > 0 THEN ROUND(@luongCb / @cong / 8.0, 0) END;
        END

        DECLARE @cu NVARCHAR(MAX) = CASE WHEN @id IS NOT NULL THEN (SELECT * FROM dbo.HR_OT_DANGKY WHERE Id = @id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        BEGIN TRAN;
        IF @id IS NULL
        BEGIN
            SET @id = NEWID();
            INSERT dbo.HR_OT_DANGKY (Id, TaiKhoanId, NhanSuId, DonViId, Ngay, TuGio, DenGio, DuAnId, CongViecLienQuanId, NoiDung, KetQuaCanDat, DVT, KhoiLuong, SoGioDK,
                                     KetQuaThucHien, Nhom, HeSo, LuongGio, DonGia, TrangThai, NguoiTaoId, NgayTao)
            VALUES (@id, @tk, @ns, @dv, @ngay, @tuG, @denG, @da, @lq, @nd, @kq, @dvt, @kl, @gio, @kqth, @nhomNs, @heSo, @luongGio, ROUND(@luongGio * @heSo, 0), 'CHO_XN', @me, GETDATE());
            INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiMoi, SoGio, GhiChu, NguoiId) VALUES (@id, 'THEM', 'CHO_XN', @gio, @nd, @me);
            INSERT #Bao VALUES (@id, NULL, 'XN');
        END
        ELSE
        BEGIN
            UPDATE dbo.HR_OT_DANGKY SET Ngay = @ngay, TuGio = @tuG, DenGio = @denG, DuAnId = @da, CongViecLienQuanId = @lq, NoiDung = @nd, KetQuaCanDat = @kq, DVT = @dvt,
                   KhoiLuong = @kl, SoGioDK = @gio, KetQuaThucHien = @kqth, Nhom = @nhomNs, HeSo = @heSo, LuongGio = @luongGio, DonGia = ROUND(@luongGio * @heSo, 0),
                   NguoiSuaId = @me, NgaySua = GETDATE() WHERE Id = @id;
            INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, DuLieuCu, NguoiId) VALUES (@id, 'SUA', 'CHO_XN', 'CHO_XN', @gio, @nd, @cu, @me);
        END
        COMMIT;
        SET @n = 1;
        DELETE FROM @ids; INSERT @ids VALUES (@id);
    END

    /* ===== huy ===== */
    ELSE IF @lenh = 'huy'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoHuy = 0) THROW 52418, N'Có đăng ký không huỷ được (đã duyệt / đã xử lý / tháng đã chi lương / không phải của bạn).', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, GhiChu, NguoiId)
        SELECT Id, 'HUY', TrangThai, 'HUY', @lyDo, @me FROM #R;
        UPDATE d SET TrangThai = 'HUY', LyDo = ISNULL(@lyDo, d.LyDo), NguoiSuaId = @me, NgaySua = GETDATE() FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        COMMIT;
    END

    /* ===== xn: quản lý xác nhận kết quả ===== */
    ELSE IF @lenh = 'xn'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoXN = 0)
            THROW 52419, N'Có đăng ký không xác nhận được (không thuộc người bạn quản lý / chưa tới ngày làm thêm / đã xử lý / tháng đã chi lương / tự xác nhận cho mình).', 1;
        DECLARE @dat TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Dat') AS TINYINT), 1), @kqxn NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQua'))), N''),
                @gioXn DECIMAL(5, 2) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.SoGio'), '') AS DECIMAL(5, 2));
        IF @dat NOT IN (0, 1, 2) THROW 52420, N'Kết quả xác nhận không hợp lệ.', 1;
        IF @dat = 0 AND @lyDo IS NULL THROW 52421, N'Nhập lý do không xác nhận.', 1;
        IF @gioXn IS NOT NULL AND (SELECT COUNT(*) FROM #R) > 1 THROW 52422, N'Sửa số giờ chỉ khi xác nhận từng đăng ký.', 1;
        IF @gioXn IS NOT NULL AND (@gioXn < 0 OR @gioXn > 16) THROW 52423, N'Số giờ xác nhận từ 0 đến 16.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, NguoiId)
        SELECT r.Id, CASE WHEN @dat = 0 THEN 'KHONG_XN' ELSE 'XN' END, r.TrangThai, CASE WHEN @dat = 0 THEN 'KHONG_DUYET' ELSE 'CHO_DUYET' END,
               CASE WHEN @dat = 0 THEN 0 ELSE ISNULL(@gioXn, d.SoGioDK) END, ISNULL(@kqxn, @lyDo), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET TrangThai = CASE WHEN @dat = 0 THEN 'KHONG_DUYET' ELSE 'CHO_DUYET' END, DatKetQua = @dat, KetQuaXacNhan = @kqxn,
                     SoGioXN = CASE WHEN @dat = 0 THEN 0 ELSE ISNULL(@gioXn, d.SoGioDK) END, NguoiXacNhanId = @me, XacNhanLuc = GETDATE(),
                     LyDo = CASE WHEN @dat = 0 THEN @lyDo ELSE d.LyDo END, NguoiSuaId = @me, NgaySua = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        INSERT #Bao SELECT Id, NULL, CASE WHEN @dat = 0 THEN 'KQ' ELSE 'DUYET' END FROM #R;
        COMMIT;
    END

    /* ===== duyet: phê duyệt / không phê duyệt (CHO_DUYET, hoặc CHO_XN khi gộp 2 bước) ===== */
    ELSE IF @lenh = 'duyet'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoDuyet = 0)
            THROW 52424, N'Có đăng ký bạn không phê duyệt được (không thuộc phòng / người bạn quản lý cấp trên / chưa xác nhận kết quả / tháng đã chi lương).', 1;
        DECLARE @dongY BIT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DongY') AS BIT), 1), @gioPd DECIMAL(5, 2) = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.SoGio'), '') AS DECIMAL(5, 2)),
                @kqPd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.KetQua'))), N'');
        IF @dongY = 0 AND @lyDo IS NULL THROW 52425, N'Nhập lý do không phê duyệt.', 1;
        IF @gioPd IS NOT NULL AND (SELECT COUNT(*) FROM #R) > 1 THROW 52422, N'Sửa số giờ chỉ khi duyệt từng đăng ký.', 1;
        IF @gioPd IS NOT NULL AND (@gioPd <= 0 OR @gioPd > 16) THROW 52426, N'Số giờ phê duyệt lớn hơn 0 và không quá 16 (muốn 0 giờ thì chọn «Không phê duyệt»).', 1;
        BEGIN TRAN;
        /* gộp bước 2 cho dòng còn CHO_XN */
        UPDATE d SET DatKetQua = ISNULL(d.DatKetQua, 1), KetQuaXacNhan = ISNULL(d.KetQuaXacNhan, @kqPd), SoGioXN = ISNULL(d.SoGioXN, d.SoGioDK),
                     NguoiXacNhanId = @me, XacNhanLuc = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id WHERE r.TrangThai = 'CHO_XN' AND @dongY = 1;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, NguoiId)
        SELECT r.Id, CASE WHEN @dongY = 1 THEN 'DUYET' ELSE 'KHONG_DUYET' END, r.TrangThai, CASE WHEN @dongY = 1 THEN 'DA_DUYET' ELSE 'KHONG_DUYET' END,
               CASE WHEN @dongY = 1 THEN COALESCE(@gioPd, d.SoGioXN, d.SoGioDK) ELSE 0 END, ISNULL(@lyDo, @kqPd), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET TrangThai = CASE WHEN @dongY = 1 THEN 'DA_DUYET' ELSE 'KHONG_DUYET' END,
                     SoGioDuyet = CASE WHEN @dongY = 1 THEN COALESCE(@gioPd, d.SoGioXN, d.SoGioDK) ELSE 0 END,
                     NguoiDuyetId = @me, DuyetLuc = GETDATE(), LyDo = CASE WHEN @dongY = 0 THEN @lyDo ELSE d.LyDo END, NguoiSuaId = @me, NgaySua = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        /* bước 4: ghi nhận vào tính lương */
        DECLARE @g UNIQUEIDENTIFIER;
        DECLARE cg CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM #R;
        OPEN cg; FETCH NEXT FROM cg INTO @g;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_OT_DANGKY_GhiNhan @g, @u, 0; FETCH NEXT FROM cg INTO @g; END
        CLOSE cg; DEALLOCATE cg;
        INSERT #Bao SELECT Id, NULL, 'KQ' FROM #R;
        COMMIT;
    END

    /* ===== huyduyet: đưa về chờ phê duyệt (bỏ ghi nhận lương) ===== */
    ELSE IF @lenh = 'huyduyet'
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM #R) THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoHuyDuyet = 0) THROW 52427, N'Chỉ người đã duyệt (hoặc người có quyền Duyệt chức năng) huỷ duyệt được, khi tháng lương chưa chi.', 1;
        IF @lyDo IS NULL THROW 52428, N'Nhập lý do huỷ duyệt.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, DuLieuCu, NguoiId)
        SELECT r.Id, 'HUY_DUYET', r.TrangThai, CASE WHEN d.NguoiXacNhanId IS NOT NULL AND ISNULL(d.DatKetQua, 1) > 0 THEN 'CHO_DUYET' ELSE 'CHO_XN' END, d.SoGioDuyet, @lyDo,
               (SELECT x.* FROM dbo.HR_OT_DANGKY x WHERE x.Id = r.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET TrangThai = CASE WHEN d.NguoiXacNhanId IS NOT NULL AND ISNULL(d.DatKetQua, 1) > 0 THEN 'CHO_DUYET' ELSE 'CHO_XN' END,
                     SoGioDuyet = NULL, NguoiDuyetId = NULL, DuyetLuc = NULL,
                     DatKetQua = CASE WHEN ISNULL(d.DatKetQua, 1) = 0 THEN NULL ELSE d.DatKetQua END,
                     NguoiXacNhanId = CASE WHEN ISNULL(d.DatKetQua, 1) = 0 THEN NULL ELSE d.NguoiXacNhanId END,
                     XacNhanLuc = CASE WHEN ISNULL(d.DatKetQua, 1) = 0 THEN NULL ELSE d.XacNhanLuc END,
                     LyDo = @lyDo, NguoiSuaId = @me, NgaySua = GETDATE()
        FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        DECLARE @h UNIQUEIDENTIFIER;
        DECLARE ch CURSOR LOCAL FAST_FORWARD FOR SELECT Id FROM #R;
        OPEN ch; FETCH NEXT FROM ch INTO @h;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_HR_OT_DANGKY_GhiNhan @h, @u, 1; FETCH NEXT FROM ch INTO @h; END
        CLOSE ch; DEALLOCATE ch;
        COMMIT;
    END

    /* ===== dcgio: điều chỉnh số giờ phê duyệt sau khi duyệt ===== */
    ELSE IF @lenh = 'dcgio'
    BEGIN
        IF (SELECT COUNT(*) FROM #R) <> 1 THROW 52404, N'Không tìm thấy đăng ký.', 1;
        IF EXISTS (SELECT 1 FROM #R WHERE CoDcGio = 0) THROW 52429, N'Chỉ người đã duyệt (hoặc người có quyền Duyệt chức năng) điều chỉnh được, khi tháng lương chưa chi.', 1;
        DECLARE @gioDc DECIMAL(5, 2) = TRY_CAST(JSON_VALUE(@iJson, '$.SoGio') AS DECIMAL(5, 2));
        IF @gioDc IS NULL OR @gioDc <= 0 OR @gioDc > 16 THROW 52426, N'Số giờ phê duyệt lớn hơn 0 và không quá 16 (muốn 0 giờ thì «Huỷ duyệt» rồi «Không phê duyệt»).', 1;
        IF @lyDo IS NULL THROW 52430, N'Nhập lý do điều chỉnh.', 1;
        BEGIN TRAN;
        INSERT dbo.HR_OT_DANGKY_LS (DangKyId, HanhDong, TrangThaiCu, TrangThaiMoi, SoGio, GhiChu, DuLieuCu, NguoiId)
        SELECT r.Id, 'DC_GIO', 'DA_DUYET', 'DA_DUYET', @gioDc, @lyDo + N' (trước: ' + CONVERT(NVARCHAR(20), d.SoGioDuyet) + N' giờ)',
               (SELECT x.* FROM dbo.HR_OT_DANGKY x WHERE x.Id = r.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @me
        FROM #R r JOIN dbo.HR_OT_DANGKY d ON d.Id = r.Id;
        UPDATE d SET SoGioDuyet = @gioDc, NguoiSuaId = @me, NgaySua = GETDATE() FROM dbo.HR_OT_DANGKY d JOIN #R r ON r.Id = d.Id;
        SET @n = @@ROWCOUNT;
        DECLARE @k UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM #R);
        EXEC dbo.sp_HR_OT_DANGKY_GhiNhan @k, @u, 0;
        INSERT #Bao SELECT Id, NULL, 'KQ' FROM #R;
        COMMIT;
    END
    ELSE THROW 52431, N'Lệnh không hợp lệ.', 1;

    /* ===== thông báo (kênh nhắc chung, chống trùng theo Khoa) ===== */
    IF EXISTS (SELECT 1 FROM #Bao)
    BEGIN
        /* XN → quản lý trực tiếp; không có thì lãnh đạo phòng; không có nữa thì ceo */
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT nh.Id, N'Đăng ký làm thêm chờ bạn xác nhận kết quả',
               COALESCE(n.HoTen, t.UserName) + N' · ' + CONVERT(NVARCHAR(10), d.Ngay, 103) + N' · ' + CONVERT(NVARCHAR(10), d.SoGioDK) + N' giờ — ' + d.NoiDung,
               N'/ChamCongNhanVien/DangKyOT?che=quanly&id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120), 'warn',
               N'OTDK|XN|' + CAST(d.Id AS VARCHAR(36))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        CROSS APPLY (SELECT TOP 1 x.Id FROM (
                        SELECT q.Id, 1 Ut FROM dbo.TAIKHOAN q WHERE q.Id = t.NguoiQuanLyId AND q.Id <> d.TaiKhoanId
                        UNION ALL SELECT a.Id, 2 FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                                  WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> d.TaiKhoanId AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1
                        UNION ALL SELECT c.Id, 3 FROM dbo.TAIKHOAN c WHERE c.UserName = 'ceo' AND c.Id <> d.TaiKhoanId) x ORDER BY x.Ut) nh
        WHERE b.Loai = 'XN' AND nh.Id <> @me;

        /* DUYET → lãnh đạo phòng (mọi người), không có thì quản lý cấp 2, không có nữa thì ceo */
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT nh.Id, N'Đăng ký làm thêm chờ bạn phê duyệt',
               COALESCE(n.HoTen, t.UserName) + N' · ' + CONVERT(NVARCHAR(10), d.Ngay, 103) + N' · ' + CONVERT(NVARCHAR(10), ISNULL(d.SoGioXN, d.SoGioDK)) + N' giờ (đã xác nhận bởi ' + ISNULL(@tenMe, @u) + N') — ' + d.NoiDung,
               N'/ChamCongNhanVien/DangKyOT?che=quanly&id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120), 'warn',
               N'OTDK|PD|' + CAST(d.Id AS VARCHAR(36))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
        CROSS APPLY (SELECT a.Id FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                     WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> d.TaiKhoanId AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1
                     UNION
                     SELECT q2.Id FROM dbo.TAIKHOAN q1 JOIN dbo.TAIKHOAN q2 ON q2.Id = q1.NguoiQuanLyId
                     WHERE q1.Id = t.NguoiQuanLyId AND q2.Id <> d.TaiKhoanId
                       AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.THONGTINNHANSU an ON an.Id = a.NhanSuId
                                       WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.Id <> d.TaiKhoanId AND an.PhongBanId = COALESCE(n.PhongBanId, t.PhongBanId) AND dbo.fn_HR_LaLanhDao(an.ChucVuId) = 1)) nh
        WHERE b.Loai = 'DUYET' AND d.TrangThai = 'CHO_DUYET' AND nh.Id <> @me;
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT c.Id, N'Đăng ký làm thêm chờ bạn phê duyệt', N'Phòng chưa có người phê duyệt — ' + d.NoiDung,
               N'/ChamCongNhanVien/DangKyOT?che=quanly&id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120), 'warn', N'OTDK|PD|' + CAST(d.Id AS VARCHAR(36))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId JOIN dbo.TAIKHOAN c ON c.UserName = 'ceo'
        WHERE b.Loai = 'DUYET' AND d.TrangThai = 'CHO_DUYET' AND c.Id <> @me AND NOT EXISTS (SELECT 1 FROM #NhacGui g WHERE g.Khoa = N'OTDK|PD|' + CAST(d.Id AS VARCHAR(36)));

        /* KQ → người làm thêm */
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT d.TaiKhoanId,
               CASE d.TrangThai WHEN 'DA_DUYET' THEN N'Đăng ký làm thêm đã được phê duyệt' ELSE N'Đăng ký làm thêm không được phê duyệt' END,
               CONVERT(NVARCHAR(10), d.Ngay, 103) + N' · ' + d.NoiDung + CASE WHEN d.TrangThai = 'DA_DUYET' THEN N' — ' + CONVERT(NVARCHAR(10), d.SoGioDuyet) + N' giờ được tính lương'
                                                                          ELSE N' — lý do: ' + ISNULL(d.LyDo, N'—') END,
               N'/ChamCongNhanVien/DangKyOT?id=' + CAST(d.Id AS VARCHAR(36)) + N'&thang=' + CONVERT(VARCHAR(7), d.Ngay, 120),
               CASE WHEN d.TrangThai = 'DA_DUYET' THEN 'info' ELSE 'warn' END,
               N'OTDK|KQ|' + CAST(d.Id AS VARCHAR(36)) + N'|' + d.TrangThai + N'|' + CONVERT(NVARCHAR(10), ISNULL(d.SoGioDuyet, 0))
        FROM #Bao b JOIN dbo.HR_OT_DANGKY d ON d.Id = b.DangKyId
        WHERE b.Loai = 'KQ' AND d.TrangThai IN ('DA_DUYET', 'KHONG_DUYET') AND d.TaiKhoanId <> @me;

        IF EXISTS (SELECT 1 FROM #NhacGui)
        BEGIN
            CREATE TABLE #kqNhac (SoChuong INT);
            INSERT #kqNhac EXEC dbo.sp_HT_Nhac_Gui N'otdk', N'NHAC';
        END
    END

    SELECT (SELECT Ok = CAST(1 AS BIT), SoDong = @n, Id = (SELECT TOP 1 Id FROM @ids) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
/* =====================================================================================================================
   15/12/2026 — TÌM KIẾM TOÀN CỤC (Ctrl+K) Đợt 1: một thủ tục tìm gộp Dự án & Hợp đồng · Công việc · Nhân sự · Tệp đính kèm.
   CHỈ ĐỌC. Idempotent (CREATE OR ALTER). Không bảng mới, không quyền mới.
   Gọi: BE api/cauhinhhethong/tim-toancuc (CauHinhHeThongController.TimToanCuc.cs) — danh tính lấy từ token; mọi cờ quyền trong $.Co do BE
   tính bằng đúng hàm quyền của màn gốc, KHÔNG nhận từ trình duyệt. Đa đơn vị: RLS theo SESSION_CONTEXT (KetNoiSql.Tao).
   PHẠM VI (giống màn gốc):
     · Dự án     : $.Co.DaHet = 1 (XemToanBoDuAn) → mọi dự án; không thì fn_DUAN_PhamViCuaToi ∪ dự án quản lý chấm công.
                   Số hợp đồng chỉ tìm / hiện khi $.Co.HopDong = 1 (CanViewProjectContract). Quỹ thưởng chỉ khi $.Co.QuyThuong = 1
                   (cùng hàm fn_THUONG_* với sp_DUAN_ChiThuong_DanhSach); $.Co.QuyMoi = 0 → chỉ dự án chủ trì / được phân công.
     · Công việc : như Phân việc V3 — tôi làm / kiểm tra / AssignTo / tôi giao / tôi chủ trì dự án / nhân viên tôi quản lý; CEO đơn vị: tất cả.
     · Nhân sự   : quyền Xem «Thông tin nhân sự».
     · Tệp       : DUAN_*_TEPDINHKEM KHÔNG nằm trong RLS → luôn nối về bản ghi gốc rồi mới lọc phạm vi (công việc theo phạm vi công việc;
                   hồ sơ / văn bản theo quyền Xem màn + phạm vi dự án).
   Lệnh: 'tim' {Tu:[từ…], So, Co:{…}, DaIds, NsIds} · 'ung-vien' {Co:{…}} (tên dự án / nhân sự được thấy — BE dò gần đúng khi gõ sai chính tả).
   Đã chạy: DEV 15/12/2026 (bản tối ưu). PROD: chưa (chờ chủ dự án «chạy PROD»).
   Phục hồi: DROP PROCEDURE dbo.sp_HT_TimToanCuc;
   ===================================================================================================================== */
CREATE OR ALTER   PROCEDURE dbo.sp_HT_TimToanCuc
    @iLenh VARCHAR(20), @iJson NVARCHAR(MAX) = NULL, @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N''))), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @Me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
    IF @Me IS NULL THROW 51950, N'Cần đăng nhập tài khoản.', 1;

    DECLARE @cDa BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.DuAn')), 0), @cDaHet BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.DaHet')), 0),
            @cHd BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.HopDong')), 0), @cQt BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.QuyThuong')), 0),
            @cQtMoi BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.QuyMoi')), 0), @cCv BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.CongViec')), 0),
            @cNs BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.NhanSu')), 0), @cHs BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.HoSo')), 0),
            @cVb BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Co.VanBan')), 0), @So INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.So')), 5);
    IF @So NOT BETWEEN 1 AND 20 SET @So = 5;

    DECLARE @Nhom VARCHAR(10) = NULLIF(JSON_VALUE(@j, '$.Nhom'), '');   -- da | cv | ns | hs: BE gọi song song từng nhóm (mỗi nhóm một kết nối); NULL = cả bốn
    IF @Nhom IS NOT NULL
        SELECT @cDa = CASE WHEN @Nhom = 'da' THEN @cDa ELSE 0 END, @cCv = CASE WHEN @Nhom = 'cv' THEN @cCv ELSE 0 END,
               @cNs = CASE WHEN @Nhom = 'ns' THEN @cNs ELSE 0 END, @cHs = CASE WHEN @Nhom = 'hs' THEN @cHs ELSE 0 END, @cVb = CASE WHEN @Nhom = 'hs' THEN @cVb ELSE 0 END;

    /* TỐC ĐỘ: khớp chữ TRƯỚC, xét phạm vi SAU — chỉ trên các dự án / công việc đã khớp (quét phạm vi cả bảng tốn 140–280 ms ở PROD).
       #d = dự án đang xét (đã qua RLS); sau đó xoá dòng ngoài phạm vi bằng chính fn_DUAN_PhamViCuaToi / fn_CL_CHAMNHANH_QuyenDs. */
    CREATE TABLE #d (Id UNIQUEIDENTIFIER PRIMARY KEY, Ma NVARCHAR(200), Ten NVARCHAR(1000), Cdt NVARCHAR(1000), ChuTri UNIQUEIDENTIFIER, SoHd NVARCHAR(200), Hang INT);

    IF @iLenh = 'ung-vien'
    BEGIN
        IF @cDa = 1 INSERT #d (Id, Ma, Ten) SELECT Id, MaDuAn, TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted, 0) = 0;
        IF @cDa = 1 AND @cDaHet = 0
            DELETE x FROM #d x WHERE x.Id NOT IN (SELECT DuAnId FROM dbo.fn_DUAN_PhamViCuaToi(@u) WHERE DuAnId IS NOT NULL)
                                 AND x.Id NOT IN (SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1 AND DuAnId IS NOT NULL);
        SELECT (SELECT Da = JSON_QUERY(ISNULL((SELECT TOP 3000 Id, Ma, Ten FROM #d FOR JSON PATH), N'[]')),
                       Ns = JSON_QUERY(ISNULL((SELECT TOP 5000 Id, HoTen AS Ten FROM dbo.THONGTINNHANSU WHERE @cNs = 1 AND ISNULL(IsDeleted, 0) = 0 ORDER BY IsActived DESC FOR JSON PATH), N'[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh <> 'tim' THROW 51951, N'Lệnh tìm không hợp lệ.', 1;

    /* ---------- từ khoá: tối đa 6 từ, khớp đủ mọi từ, không phân biệt dấu; %, _, [ là chữ thường ---------- */
    DECLARE @T TABLE (Stt INT IDENTITY PRIMARY KEY, Tu NVARCHAR(60));
    INSERT @T SELECT TOP 6 N'%' + REPLACE(REPLACE(REPLACE(LEFT(LTRIM(RTRIM(value)), 50), N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%'
    FROM OPENJSON(@j, '$.Tu') WHERE LTRIM(RTRIM(ISNULL(value, N''))) <> N'' ORDER BY CAST([key] AS INT);
    DECLARE @p1 NVARCHAR(60), @p2 NVARCHAR(60), @p3 NVARCHAR(60), @p4 NVARCHAR(60), @p5 NVARCHAR(60), @p6 NVARCHAR(60);
    SELECT @p1 = MAX(CASE Stt WHEN 1 THEN Tu END), @p2 = MAX(CASE Stt WHEN 2 THEN Tu END), @p3 = MAX(CASE Stt WHEN 3 THEN Tu END),
           @p4 = MAX(CASE Stt WHEN 4 THEN Tu END), @p5 = MAX(CASE Stt WHEN 5 THEN Tu END), @p6 = MAX(CASE Stt WHEN 6 THEN Tu END) FROM @T;
    DECLARE @GanDa BIT = CASE WHEN JSON_QUERY(@j, '$.DaIds') IS NULL THEN 0 ELSE 1 END, @GanNs BIT = CASE WHEN JSON_QUERY(@j, '$.NsIds') IS NULL THEN 0 ELSE 1 END;
    DECLARE @Gan BIT = CASE WHEN @GanDa = 1 OR @GanNs = 1 THEN 1 ELSE 0 END;
    IF @p1 IS NULL AND @Gan = 0 THROW 51952, N'Chưa có từ khoá.', 1;
    SELECT @p1 = ISNULL(@p1, N'%'), @p2 = ISNULL(@p2, N'%'), @p3 = ISNULL(@p3, N'%'), @p4 = ISNULL(@p4, N'%'), @p5 = ISNULL(@p5, N'%'), @p6 = ISNULL(@p6, N'%');
    DECLARE @Cum NVARCHAR(400) = (SELECT STRING_AGG(SUBSTRING(Tu, 2, LEN(Tu) - 2), N' ') WITHIN GROUP (ORDER BY Stt) FROM @T);   -- cả cụm liền nhau: xếp trước
    DECLARE @SoNgan BIT = CASE WHEN EXISTS (SELECT 1 FROM @T WHERE LEN(Tu) <= 5 AND SUBSTRING(Tu, 2, LEN(Tu) - 2) NOT LIKE N'%[^0-9]%') THEN 1 ELSE 0 END;   -- số 1–3 chữ số («hợp đồng 10») không dò trong CCCD / SĐT
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);

    /* ---------- 1) DỰ ÁN & HỢP ĐỒNG ---------- */
    IF @cDa = 1 AND (@Gan = 0 OR @GanDa = 1)
    BEGIN
        INSERT #d
        SELECT d.Id, d.MaDuAn, d.TenDuAn, d.ChuDauTu, d.NguoiChuTriId, h.SoHopDong,
               CASE WHEN @Gan = 1 THEN 0 WHEN d.MaDuAn LIKE @Cum COLLATE Latin1_General_CI_AI OR h.SoHopDong LIKE @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0
                    WHEN d.TenDuAn LIKE @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 1 WHEN d.TenDuAn LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 2 ELSE 3 END
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 x.SoHopDong, x.TenHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG x
                     WHERE @cHd = 1 AND x.DuAnId = d.Id AND ISNULL(x.IsDeleted, 0) = 0
                     ORDER BY CASE WHEN CONCAT(x.SoHopDong, N' ', x.TenHopDong) LIKE @p1 COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, x.NgayKy DESC) h
        CROSS APPLY (SELECT CONCAT(d.MaDuAn, N' ', d.TenDuAn, N' ', d.ChuDauTu, N' ', h.SoHopDong, N' ', h.TenHopDong) COLLATE Latin1_General_CI_AI AS X) t
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ((@Gan = 1 AND d.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.DaIds')))
            OR (@Gan = 0 AND t.X LIKE @p1 AND t.X LIKE @p2 AND t.X LIKE @p3 AND t.X LIKE @p4 AND t.X LIKE @p5 AND t.X LIKE @p6));
        IF @cDaHet = 0 AND EXISTS (SELECT 1 FROM #d)
            DELETE x FROM #d x WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@u) p WHERE p.DuAnId = x.Id)
                                 AND x.Id NOT IN (SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1 AND DuAnId IS NOT NULL);
    END
    CREATE TABLE #kDa (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT #kDa SELECT TOP (@So) Id FROM #d ORDER BY Hang, Ten;
    DECLARE @jDa NVARCHAR(MAX) = (
        SELECT k.Id, d.Ma AS MaDuAn, d.Ten AS TenDuAn, d.Cdt AS ChuDauTu, d.SoHd AS SoHopDong,
               CAST(ISNULL(b.TienDo, ISNULL(g.TienDo, 0)) AS DECIMAL(9, 1)) AS TienDo,
               CAST(CASE WHEN g.TrangThaiDuAnId IN (6, 9) THEN 1 ELSE 0 END AS BIT) AS DaDong,
               q.Quy AS QuyThuong, q.TamTinh AS QuyTamTinh
        FROM #kDa k JOIN #d d ON d.Id = k.Id JOIN dbo.DUAN_QUANLYDUAN g ON g.Id = k.Id
        OUTER APPLY (SELECT TOP 1 r.TienDo FROM dbo.DUAN_BAOCAO_TIENDO r WHERE r.DuAnId = k.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL
                     ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b   -- như sp_QLDA_DanhSach
        OUTER APPLY (SELECT NULLIF(COALESCE(dbo.fn_THUONG_ChotQuyDuAn(c.Id), c.QuyA, CAST(ROUND(dbo.fn_THUONG_CoSoQuy(k.Id, @HomNay)
                               * COALESCE(c.TyLeA, dbo.fn_THUONG_TyLeTrichRieng(k.Id, @HomNay), dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', @HomNay, NULL)) / 100.0, 0) AS DECIMAL(18, 0))), 0) AS Quy,
                            CAST(CASE WHEN dbo.fn_THUONG_ChotQuyDuAn(c.Id) IS NULL AND c.QuyA IS NULL THEN 1 ELSE 0 END AS BIT) AS TamTinh
                     FROM (SELECT 1 AS a) m OUTER APPLY (SELECT TOP 1 x.Id, x.QuyA, x.TyLeA FROM dbo.DUAN_CHITHUONG x WHERE x.DuAnId = k.Id AND x.IsDeleted = 0 ORDER BY x.NgayTao DESC) c
                     WHERE @cQt = 1 AND (@cQtMoi = 1 OR d.ChuTri = @Me
                           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = k.Id AND p.NhanSuId = @Me AND ISNULL(p.IsDeleted, 0) = 0))) q
        ORDER BY d.Hang, d.Ten FOR JSON PATH);

    /* ---------- 2) CÔNG VIỆC (phạm vi như Phân việc) ---------- */
    CREATE TABLE #tep (Id UNIQUEIDENTIFIER, TenFile NVARCHAR(1000), TenMoRong NVARCHAR(100), DoLon BIGINT, Url NVARCHAR(2000), Nguon NVARCHAR(30), Noi NVARCHAR(220), CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Ngay DATETIME);
    CREATE TABLE #cv (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(1000), DuAnId UNIQUEIDENTIFIER, Nguoi UNIQUEIDENTIFIER, Tt INT, Han DATETIME, Ngay DATETIME, TheoTen BIT);
    DECLARE @jCv NVARCHAR(MAX);
    IF @cCv = 1 AND @Gan = 0
    BEGIN
        INSERT #tep (Id, TenFile, TenMoRong, DoLon, Url, Nguon, CongViecId)
        SELECT TOP 1000 t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, N'Công việc', t.LienKetId FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM t
        WHERE t.TenFile LIKE @p1 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p2 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p3 COLLATE Latin1_General_CI_AI
          AND t.TenFile LIKE @p4 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p5 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p6 COLLATE Latin1_General_CI_AI;
        IF dbo.fn_HT_LaCeoDonVi(@u) = 1
        BEGIN
            INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.TenCongViec LIKE @p1 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p2 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p3 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p4 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p5 COLLATE Latin1_General_CI_AI AND v.TenCongViec LIKE @p6 COLLATE Latin1_General_CI_AI;
            INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), 0 FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.Id IN (SELECT CongViecId FROM #tep) AND v.Id NOT IN (SELECT Id FROM #cv) AND ISNULL(v.IsDeleted, 0) = 0;
        END
        ELSE
        BEGIN
            /* Việc của người tìm TRƯỚC (điều kiện cột trực tiếp, rẻ) rồi mới khớp chữ: lớp lọc đơn vị (RLS) chỉ chạy trên ít dòng. TheoTen: NULL = trong phạm vi, chưa khớp. */
            CREATE TABLE #nv (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- nhân viên tôi quản lý
            CREATE TABLE #ct (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- dự án tôi / nhân viên tôi chủ trì
            INSERT #nv SELECT Id FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @Me AND ISNULL(IsDeleted, 0) = 0
                       UNION SELECT TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY WHERE NguoiQuanLyId = @Me AND ISNULL(IsDeleted, 0) = 0 AND TaiKhoanId IS NOT NULL;
            INSERT #ct SELECT Id FROM dbo.DUAN_QUANLYDUAN WHERE NguoiChuTriId = @Me OR NguoiChuTriId IN (SELECT Id FROM #nv);
            INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), NULL FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0
              AND (v.NguoiThucHienId = @Me OR v.NguoiKiemTraId = @Me OR v.AssignTo = @Me OR v.SenderId = @Me OR (v.SenderId IS NULL AND v.NguoiTao = @u));
            /* Danh sách mã nhân viên / dự án viết thẳng vào câu lệnh (chỉ gồm GUID đọc từ CSDL, không có chữ người dùng gõ) để lọc TRƯỚC lớp RLS: 230 ms → ~20 ms ở PROD. */
            DECLARE @l1 NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(N'''' + CAST(Id AS NCHAR(36)) + N'''' AS NVARCHAR(MAX)), N',') FROM #nv),
                    @l2 NVARCHAR(MAX) = (SELECT STRING_AGG(CAST(N'''' + CAST(Id AS NCHAR(36)) + N'''' AS NVARCHAR(MAX)), N',') FROM #ct), @q NVARCHAR(MAX);
            IF @l1 IS NOT NULL OR @l2 IS NOT NULL
            BEGIN
                SET @q = N'INSERT #cv SELECT v.Id, LEFT(v.TenCongViec, 1000), v.DuAnId, v.NguoiThucHienId, v.TrangThaiId, v.DuKienDenNgay, ISNULL(v.NgaySua, v.NgayTao), NULL
                    FROM dbo.DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted, 0) = 0 AND (1 = 0'
                    + ISNULL(N' OR v.NguoiThucHienId IN (' + @l1 + N') OR v.NguoiKiemTraId IN (' + @l1 + N') OR v.AssignTo IN (' + @l1 + N')', N'')
                    + ISNULL(N' OR v.DuAnId IN (' + @l2 + N')', N'') + N') AND NOT EXISTS (SELECT 1 FROM #cv x WHERE x.Id = v.Id)';
                EXEC sys.sp_executesql @q;
            END
            UPDATE v SET TheoTen = 1 FROM #cv v WHERE v.Ten LIKE @p1 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p2 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p3 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p4 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p5 COLLATE Latin1_General_CI_AI AND v.Ten LIKE @p6 COLLATE Latin1_General_CI_AI;
        END
        DELETE t FROM #tep t WHERE NOT EXISTS (SELECT 1 FROM #cv v WHERE v.Id = t.CongViecId);   -- tệp của việc ngoài phạm vi: bỏ
        UPDATE t SET Noi = LEFT(v.Ten, 200), DuAnId = v.DuAnId, Ngay = v.Ngay FROM #tep t JOIN #cv v ON v.Id = t.CongViecId;
        SET @jCv = (
            SELECT v.Id, LEFT(v.Ten, 300) AS Ten, d.MaDuAn, d.TenDuAn,
                   (SELECT LTRIM(CONCAT(k.HoLot, N' ', k.Ten)) FROM dbo.TAIKHOAN k WHERE k.Id = v.Nguoi) AS Nguoi,
                   CONVERT(VARCHAR(10), v.Han, 23) AS Han, CAST(CASE WHEN v.Tt = 6 THEN 1 ELSE 0 END AS BIT) AS Xong,
                   CAST(CASE WHEN ISNULL(v.Tt, 0) <> 6 AND v.Han < @HomNay THEN 1 ELSE 0 END AS BIT) AS QuaHan,
                   (SELECT s.KetQua FROM dbo.DUAN_CONGVIEC_SAO s WHERE s.CongViecId = v.Id) AS Sao
            FROM (SELECT TOP (@So) *, CASE WHEN Ten LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END AS H FROM #cv WHERE TheoTen = 1
                  ORDER BY CASE WHEN Ten LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, CASE WHEN Tt = 6 THEN 1 ELSE 0 END, Ngay DESC) v
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
            ORDER BY v.H, CASE WHEN v.Tt = 6 THEN 1 ELSE 0 END, v.Ngay DESC FOR JSON PATH);
    END

    /* ---------- 3) NHÂN SỰ (trạng thái hôm nay: FE ghép từ bảng công khai «Ai có mặt hôm nay» — một nguồn) ---------- */
    DECLARE @jNs NVARCHAR(MAX) = CASE WHEN @cNs = 1 AND (@Gan = 0 OR @GanNs = 1) THEN (
        SELECT TOP (@So) n.Id, n.MaNhanSu, n.HoTen, cv.TenChucVu AS ChucVu, pb.TenGoi AS PhongBan, ISNULL(n.IsActived, 1) AS IsActived
        FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = n.ChucVuId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = n.PhongBanId
        CROSS APPLY (SELECT CONCAT(n.HoTen, N' ', n.MaNhanSu, CASE WHEN @SoNgan = 0 THEN CONCAT(N' ', n.CCCD, N' ', n.SoDienThoai) END) COLLATE Latin1_General_CI_AI AS X) t
        WHERE ISNULL(n.IsDeleted, 0) = 0
          AND ((@Gan = 1 AND n.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NsIds')))
            OR (@Gan = 0 AND t.X LIKE @p1 AND t.X LIKE @p2 AND t.X LIKE @p3 AND t.X LIKE @p4 AND t.X LIKE @p5 AND t.X LIKE @p6))
        ORDER BY ISNULL(n.IsActived, 1) DESC, CASE WHEN n.HoTen LIKE N'%' + @Cum COLLATE Latin1_General_CI_AI THEN 0 WHEN n.HoTen LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 1 ELSE 2 END, n.HoTen
        FOR JSON PATH) END;

    /* ---------- 4) TỆP hồ sơ dự án · văn bản — nối bản ghi gốc, dự án trong phạm vi ---------- */
    IF @Gan = 0 AND (@cHs = 1 OR @cVb = 1)
    BEGIN
        CREATE TABLE #th (Id UNIQUEIDENTIFIER, TenFile NVARCHAR(1000), TenMoRong NVARCHAR(100), DoLon BIGINT, Url NVARCHAR(2000), Nguon NVARCHAR(30), So NVARCHAR(200), DuAnId UNIQUEIDENTIFIER, Ngay DATETIME);
        IF @cHs = 1 INSERT #th SELECT t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, N'Hồ sơ dự án', NULL, h.DuAnId, h.NgayTao
            FROM dbo.DUAN_HOSODUAN_TEPDINHKEM t JOIN dbo.DUAN_HOSODUAN h ON h.Id = t.LienKetId
            WHERE ISNULL(h.IsDeleted, 0) = 0 AND t.TenFile LIKE @p1 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p2 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p3 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p4 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p5 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p6 COLLATE Latin1_General_CI_AI;
        IF @cVb = 1 INSERT #th SELECT t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, N'Văn bản', LEFT(b.SoVanBan, 100), b.DuAnId, b.NgayTao
            FROM dbo.DUAN_QUANLYVANBAN_TEPDINHKEM t JOIN dbo.DUAN_QUANLYVANBAN b ON b.Id = t.LienKetQLVBId
            WHERE ISNULL(b.isDeleted, 0) = 0 AND t.TenFile LIKE @p1 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p2 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p3 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p4 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p5 COLLATE Latin1_General_CI_AI AND t.TenFile LIKE @p6 COLLATE Latin1_General_CI_AI;
        IF EXISTS (SELECT 1 FROM #th)
            INSERT #tep SELECT t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, t.Nguon, LEFT(CONCAT(t.So + N' · ', d.TenDuAn), 200), NULL, d.Id, t.Ngay
            FROM #th t JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE @cDaHet = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_PhamViCuaToi(@u) p WHERE p.DuAnId = t.DuAnId)
               OR t.DuAnId IN (SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1 AND DuAnId IS NOT NULL);
    END
    DECLARE @jTep NVARCHAR(MAX) = (SELECT TOP (@So) Id, TenFile, TenMoRong, DoLon, Url, Nguon, Noi, CongViecId, DuAnId, CONVERT(VARCHAR(19), Ngay, 126) AS Ngay,
                                          CASE WHEN TenFile LIKE N'%' + @Cum + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END AS Hang
                                   FROM #tep ORDER BY Hang, Ngay DESC FOR JSON PATH);

    SELECT (SELECT DuAn = JSON_QUERY(ISNULL(@jDa, N'[]')), CongViec = JSON_QUERY(ISNULL(@jCv, N'[]')), NhanSu = JSON_QUERY(ISNULL(@jNs, N'[]')), Tep = JSON_QUERY(ISNULL(@jTep, N'[]'))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
/* ============================================================================
   Cảnh báo & Nhắc việc — khung «Cảnh báo» theo hình 18 «Mô tả smartbee» (11/12/2026)
   «Tự động theo hợp đồng và kế hoạch đã duyệt»:
   - KEHOACH: hạng mục Dự trù công việc (DUAN_KEHOACH_CHIPHI_DUTRU, bỏ khoản chi phí) mà luỹ kế thực hiện đến hôm nay
     < khối lượng kế hoạch; hạn = ngày kết thúc dự án (cùng nguồn + công thức Chốt việc định kỳ fn_QCV_ChotKy_Tinh).
   - HOPDONG: đợt thanh toán / bàn giao của hợp đồng (DUAN_QUANLYDUAN_DOTTHANHTOAN) chưa thanh toán, chưa có ngày thực tế; hạn = NgayDuKien.
     Không trả số tiền. Chỉ ceo + người chủ trì dự án thấy nguồn hợp đồng.
   - Phạm vi dự án như Chốt định kỳ: ceo · chủ trì · được phân công; bỏ dự án đã xoá và dự án đã đóng (Kết thúc, bản 2). Chỉ lấy quá hạn + đến hạn trong 7 ngày tới.
   Gọi qua sp_QCV_CHOTKY lệnh 'canhbao' (route /QuanLyCongViec/ChotKy sẵn có, không thêm BE).
   Chạy SAU qcv_chotky_11-12.sql + qcv_chotky_ban2_11-12.sql. Idempotent (CREATE OR ALTER).
   ĐÃ CHẠY: bản 1 DEV + PROD 11/12 ✓; bản 2 (bỏ dự án đã đóng) DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: chạy lại qcv_chotky_ban2_11-12.sql (bỏ lệnh canhbao) + DROP PROCEDURE dbo.sp_QCV_CANHBAO.
   ============================================================================ */
CREATE OR ALTER    PROCEDURE dbo.sp_QCV_CANHBAO
    @iUserName varchar(256), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) <> 1 SET @j = N'{}';
    DECLARE @tkId uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @ceo bit = dbo.fn_HT_LaCeoDonVi(@iUserName),
            @hom date = CAST(GETDATE() AS date),
            @loc uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier);
    DECLARE @da TABLE (Id uniqueidentifier PRIMARY KEY, Ma nvarchar(200), Ten nvarchar(1000), KetThuc date, ChuTri bit);
    INSERT @da
    SELECT d.Id, d.MaDuAn, d.TenDuAn, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date),
           CAST(CASE WHEN @ceo = 1 OR d.NguoiChuTriId = @tkId THEN 1 ELSE 0 END AS bit)
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@loc IS NULL OR d.Id = @loc)
      /* bản 2 (11/12, chủ dự án «Bỏ dự án đã đóng»): bỏ dự án Kết thúc — cùng quy tắc màn Quản lý dự án / an-duan-ketthuc 10/12 */
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(d.IsActived, 1) = 0))
      AND (@ceo = 1 OR d.NguoiChuTriId = @tkId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE pc.DuAnId = d.Id AND ISNULL(pc.IsDeleted, 0) = 0 AND pc.NhanSuId = @tkId));

    SELECT x.Nguon, CAST(x.DuAnId AS varchar(36)) DuAnId, x.MaDuAn, x.TenDuAn, x.NoiDung, x.PhuDe, x.Han,
           DATEDIFF(DAY, @hom, x.Han) ConLai, x.Url
    FROM (
        SELECT 'KEHOACH' Nguon, a.Id DuAnId, a.Ma MaDuAn, a.Ten TenDuAn, f.TenGoi NoiDung,
               N'KH: ' + FORMAT(f.KhoiLuongKH, 'N0', 'vi-VN') + ISNULL(N' ' + f.DonVi, N'') + N' · đã làm ' + FORMAT(ISNULL(f.LuyKe, 0), 'N0', 'vi-VN') PhuDe,
               a.KetThuc Han, N'/DashBoardCongViec/Index#chot-ky' Url
        FROM @da a CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(a.Id, @hom, @hom) f
        WHERE a.KetThuc IS NOT NULL AND a.KetThuc <= DATEADD(DAY, 7, @hom)
          AND ISNULL(f.KhoiLuongKH, 0) > 0 AND ISNULL(f.LuyKe, 0) + 0.0005 < f.KhoiLuongKH
        UNION ALL
        SELECT 'HOPDONG', a.Id, a.Ma, a.Ten, ISNULL(NULLIF(LTRIM(RTRIM(t.TenDot)), N''), N'Đợt ' + CAST(t.SoDot AS nvarchar(10))),
               N'HĐ: ' + ISNULL(NULLIF(h.SoHopDong, N''), ISNULL(h.TenHopDong, N'')), CAST(t.NgayDuKien AS date),
               N'/QuanLyDuAn/QuanLyHopDong?duAnId=' + CAST(a.Id AS varchar(36))
        FROM @da a
        JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t ON t.DuAnId = a.Id AND ISNULL(t.IsDeleted, 0) = 0
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = t.HopDongId
        WHERE a.ChuTri = 1 AND ISNULL(t.DaThanhToan, 0) = 0 AND t.NgayThucTe IS NULL AND t.NgayDuKien IS NOT NULL
          AND CAST(t.NgayDuKien AS date) <= DATEADD(DAY, 7, @hom)
    ) x
    WHERE (JSON_VALUE(@j, '$.Nguon') IS NULL OR x.Nguon = UPPER(JSON_VALUE(@j, '$.Nguon')))
    ORDER BY x.Han, x.MaDuAn, x.NoiDung;
END

GO

CREATE OR ALTER     PROCEDURE dbo.sp_QCV_CANHBAO_GuiNhac
    @iBayGio DATETIME = NULL,
    @iThu BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'QCV_CANHBAO_NHAC');
    IF ISJSON(ISNULL(@cfg, N'')) <> 1 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @ngay DATE = CAST(@bg AS DATE), @rong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';
    IF DATEPART(HOUR, @bg) < 8 AND @iThu = 0 RETURN;
    DECLARE @caNhan BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.CaNhan') AS BIT), 1),
            @canhBao BIT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.CanhBao') AS BIT), 1);

    /* ---------- A. Nhắc việc cá nhân ---------- */
    CREATE TABLE #cn (Id UNIQUEIDENTIFIER, UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), RefTen NVARCHAR(500), Han DATE, Khoa NVARCHAR(100));
    IF @caNhan = 1 AND OBJECT_ID('dbo.HT_HOATDONG', 'U') IS NOT NULL
    BEGIN
        INSERT #cn
        SELECT h.Id, a.Id, ISNULL(NULLIF(LTRIM(RTRIM(h.TieuDe)), N''), LEFT(h.NoiDung, 300)), h.RefTen, CAST(h.HanXuLy AS DATE),
               N'NHACCN|' + LOWER(CAST(h.Id AS VARCHAR(36))) + N'|' + CONVERT(VARCHAR(8), @ngay, 112)
        FROM dbo.HT_HOATDONG h
        JOIN dbo.TAIKHOAN a ON a.Id = h.RefId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
        WHERE h.RefType = 'GHICHUDAN' AND h.Loai = 'VIEC' AND ISNULL(h.IsDeleted, 0) = 0 AND h.TrangThai = 1
          AND h.HanXuLy IS NOT NULL AND CAST(h.HanXuLy AS DATE) <= @ngay AND CAST(h.HanXuLy AS DATE) >= DATEADD(DAY, -30, @ngay);

        IF @iThu = 0
        BEGIN
            -- ẩn chuông cũ: việc đã xong / xoá / dời hạn, hoặc chuông ngày trước của việc vẫn còn (sắp có chuông mới hôm nay)
            UPDATE b SET DaAn = 1, DaDoc = 1, NgayDoc = ISNULL(b.NgayDoc, @bg)
            FROM dbo.DUAN_THONGBAO_NHACVIEC b
            WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:nhac-canhan' AND b.DaAn = 0
              AND (NOT EXISTS (SELECT 1 FROM #cn c WHERE c.Id = TRY_CAST(JSON_VALUE(b.NoiDung, '$.Hd') AS UNIQUEIDENTIFIER))
                   OR (b.NgayNhac < @ngay AND EXISTS (SELECT 1 FROM #cn c WHERE c.Id = TRY_CAST(JSON_VALUE(b.NoiDung, '$.Hd') AS UNIQUEIDENTIFIER))));

            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @rong, c.UserId, 'NHAC', LEFT(N'Nhắc việc: ' + ISNULL(c.TieuDe, N''), 300),
                   (SELECT Nd = CASE WHEN c.Han < @ngay THEN N'Quá hạn ' + CAST(DATEDIFF(DAY, c.Han, @ngay) AS NVARCHAR(10)) + N' ngày (hạn ' + CONVERT(VARCHAR(10), c.Han, 103) + N')'
                                     ELSE N'Đến hạn hôm nay' END
                                + ISNULL(N' · Dự án: ' + NULLIF(c.RefTen, N''), N'') + N'. Đánh dấu xong ở «Nhắc việc cá nhân».',
                           Kieu = 'MOTLAN', Khoa = c.Khoa, Hd = LOWER(CAST(c.Id AS VARCHAR(36))), Gui = CONVERT(VARCHAR(19), @bg, 120)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ThongBao', 'warn', 0, 0, @bg, N'he-thong:nhac-canhan', GETDATE()
            FROM #cn c
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = c.UserId AND b.LoaiNhac = 'NHAC'
                              AND b.NguoiTao = N'he-thong:nhac-canhan' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = c.Khoa);
        END
    END

    /* ---------- B. Cảnh báo dự án (kế hoạch + hợp đồng) — tổng hợp cho chủ trì + ceo ---------- */
    CREATE TABLE #cb (DuAnId UNIQUEIDENTIFIER, ChuTriId UNIQUEIDENTIFIER, Nguon VARCHAR(10), ConLai INT);
    IF @canhBao = 1
    BEGIN
        SELECT d.Id, d.NguoiChuTriId, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS DATE) KetThuc INTO #da
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND NOT (ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(d.IsActived, 1) = 0));

        INSERT #cb
        SELECT a.Id, a.NguoiChuTriId, 'KEHOACH', DATEDIFF(DAY, @ngay, a.KetThuc)
        FROM #da a CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(a.Id, @ngay, @ngay) f
        WHERE a.KetThuc IS NOT NULL AND a.KetThuc <= @ngay
          AND ISNULL(f.KhoiLuongKH, 0) > 0 AND ISNULL(f.LuyKe, 0) + 0.0005 < f.KhoiLuongKH;

        INSERT #cb
        SELECT a.Id, a.NguoiChuTriId, 'HOPDONG', DATEDIFF(DAY, @ngay, CAST(t.NgayDuKien AS DATE))
        FROM #da a JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t ON t.DuAnId = a.Id AND ISNULL(t.IsDeleted, 0) = 0
        WHERE ISNULL(t.DaThanhToan, 0) = 0 AND t.NgayThucTe IS NULL AND t.NgayDuKien IS NOT NULL AND CAST(t.NgayDuKien AS DATE) <= @ngay;
    END

    -- người nhận: chủ trì dự án + ceo (mọi dự án)
    SELECT r.UserId, c.DuAnId, c.Nguon, c.ConLai INTO #nhan FROM #cb c
    CROSS APPLY (SELECT c.ChuTriId UserId
                 UNION SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND a.UserName IN ('ceo', 'admin') AND dbo.fn_HT_LaCeoDonVi(a.UserName) = 1) r
    WHERE r.UserId IS NOT NULL
      AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = r.UserId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1);

    SELECT UserId,
           QuaHan = SUM(CASE WHEN ConLai < 0 THEN 1 ELSE 0 END), HomNay = SUM(CASE WHEN ConLai = 0 THEN 1 ELSE 0 END),
           SoDuAn = COUNT(DISTINCT DuAnId), KeHoach = SUM(CASE WHEN Nguon = 'KEHOACH' THEN 1 ELSE 0 END), HopDong = SUM(CASE WHEN Nguon = 'HOPDONG' THEN 1 ELSE 0 END),
           Khoa = N'CANHBAO|' + CONVERT(VARCHAR(8), @ngay, 112)
    INTO #tong FROM #nhan GROUP BY UserId;

    IF @iThu = 1
    BEGIN
        SELECT c.UserId, a.UserName, c.TieuDe, c.Han, c.Khoa FROM #cn c LEFT JOIN dbo.TAIKHOAN a ON a.Id = c.UserId ORDER BY a.UserName, c.Han;
        SELECT t.UserId, a.UserName, t.QuaHan, t.HomNay, t.SoDuAn, t.KeHoach, t.HopDong FROM #tong t LEFT JOIN dbo.TAIKHOAN a ON a.Id = t.UserId ORDER BY t.QuaHan + t.HomNay DESC;
        RETURN;
    END

    -- chuông tổng hợp hôm trước chưa đọc: ẩn (chuông hôm nay thay thế)
    UPDATE b SET DaAn = 1, DaDoc = 1, NgayDoc = ISNULL(b.NgayDoc, @bg)
    FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:canhbao' AND b.DaAn = 0 AND b.NgayNhac < @ngay;

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @rong, t.UserId, 'NHAC',
           LEFT(N'Cảnh báo: ' + STUFF(CONCAT(CASE WHEN t.QuaHan > 0 THEN N' · ' + CAST(t.QuaHan AS NVARCHAR(10)) + N' việc quá hạn' END,
                                             CASE WHEN t.HomNay > 0 THEN N' · ' + CAST(t.HomNay AS NVARCHAR(10)) + N' việc đến hạn hôm nay' END), 1, 3, N''), 300),
           (SELECT Nd = CAST(t.SoDuAn AS NVARCHAR(10)) + N' dự án có hạng mục chưa hoàn thành đúng hạn ('
                        + STUFF(CONCAT(CASE WHEN t.KeHoach > 0 THEN N', ' + CAST(t.KeHoach AS NVARCHAR(10)) + N' theo kế hoạch' END,
                                       CASE WHEN t.HopDong > 0 THEN N', ' + CAST(t.HopDong AS NVARCHAR(10)) + N' theo hợp đồng' END), 1, 2, N'')
                        + N'). Xem chi tiết ở «Cảnh báo – Nhắc việc».',
                   Kieu = 'MOTLAN', Khoa = t.Khoa, Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ThongBao', 'warn', 0, 0, @bg, N'he-thong:canhbao', GETDATE()
    FROM #tong t
    WHERE t.QuaHan + t.HomNay > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = t.UserId AND b.LoaiNhac = 'NHAC'
                      AND b.NguoiTao = N'he-thong:canhbao' AND b.NgayNhac >= @ngay AND JSON_VALUE(b.NoiDung, '$.Khoa') = t.Khoa);
END

GO

CREATE OR ALTER    PROCEDURE dbo.sp_QCV_CHOTKY
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @j nvarchar(max) = ISNULL(@iDuLieu, N'{}');
    IF ISJSON(@j) <> 1 THROW 50450, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @tkId uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0),
            @ceo bit = dbo.fn_HT_LaCeoDonVi(@iUserName), @homNay date = CAST(GETDATE() AS date);

    /* duan — bản 4: dự án người này có THẨM QUYỀN (fn_QCV_ChotKy_CoQuyen), đang thực hiện hoặc đã có kế hoạch (dự trù công việc);
       CoKeHoach = có hạng mục khối lượng trong Kế hoạch kinh phí */
    IF @iLenh = 'duan'
    BEGIN
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               CAST(1 AS bit) CoChot,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI') THEN 1 ELSE 0 END AS bit) CoKeHoach,
               CAST(CASE WHEN d.NguoiChuTriId = @tkId THEN 1 ELSE 0 END AS bit) LaChuTri,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.TrangThai = 2) THEN 1 ELSE 0 END AS bit) KeHoachDaDuyet,
               (SELECT MAX(c.NgayChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id) LanChotGanNhat
        INTO #da
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND ((ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9) AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @homNay))
               OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id))
          AND dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName) = 1;
        SELECT * FROM #da ORDER BY CASE WHEN CoKeHoach = 1 THEN 0 ELSE 1 END, CASE WHEN LaChuTri = 1 THEN 0 ELSE 1 END, MaDuAn;
        RETURN;
    END

    /* bản 3 (11/12): canhbao — khung «Cảnh báo» màn Cảnh báo & Nhắc việc (hình 18), xử lý ở sp_QCV_CANHBAO */
    IF @iLenh = 'canhbao' BEGIN EXEC dbo.sp_QCV_CANHBAO @iUserName, @j; RETURN; END

    DECLARE @da uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DuAnId') AS uniqueidentifier),
            @loai varchar(6) = UPPER(ISNULL(JSON_VALUE(@j, '$.LoaiKy'), 'THANG')),
            @ngay date = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.Ngay') AS date), CAST(GETDATE() AS date));
    IF @loai NOT IN ('TUAN', 'THANG', '6THANG', 'NAM') THROW 50451, N'Loại kỳ không hợp lệ (tuần / tháng / 6 tháng / năm).', 1;
    IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da AND ISNULL(d.IsDeleted, 0) = 0)
       OR dbo.fn_QCV_ChotKy_CoQuyen(@da, @iUserName) = 0
        THROW 50452, N'Không tìm thấy dự án hoặc bạn không có thẩm quyền với dự án này (chủ trì / quản lý / người báo cáo dự án).', 1;
    DECLARE @coChot bit = 1;   -- bản 4: đã qua kiểm thẩm quyền ở trên
    /* bám sát Kế hoạch kinh phí đã đề ra: kế hoạch hiện hành = bản ĐÃ DUYỆT (TrangThai 2) mới nhất, chưa có thì bản mới nhất (chỉ để cảnh báo) */
    DECLARE @khId uniqueidentifier, @khPb int, @khTt int, @khDuyet datetime, @khNguoiDuyet nvarchar(256);
    SELECT TOP 1 @khId = k.Id, @khPb = k.PhienBan, @khTt = k.TrangThai, @khDuyet = k.NgayDuyet, @khNguoiDuyet = CAST(k.NguoiDuyet AS nvarchar(256))
    FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = @da AND ISNULL(k.IsDeleted, 0) = 0
    ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, ISNULL(k.NgaySua, k.NgayTao) DESC;
    DECLARE @tu date = CASE @loai
            WHEN 'TUAN'   THEN DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @ngay) % 7), @ngay)          -- 1900-01-01 là Thứ 2
            WHEN 'THANG'  THEN DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1)
            WHEN '6THANG' THEN DATEFROMPARTS(YEAR(@ngay), CASE WHEN MONTH(@ngay) <= 6 THEN 1 ELSE 7 END, 1)
            ELSE DATEFROMPARTS(YEAR(@ngay), 1, 1) END;
    DECLARE @den date = CASE @loai WHEN 'TUAN' THEN DATEADD(DAY, 6, @tu) WHEN 'THANG' THEN EOMONTH(@tu)
                                   WHEN '6THANG' THEN EOMONTH(DATEADD(MONTH, 5, @tu)) ELSE DATEFROMPARTS(YEAR(@tu), 12, 31) END;

    /* bản 4: chitieu — leader đặt tay chỉ tiêu THÁNG của một hạng mục ($.DmCongViecId, $.ChiTieu rỗng = về chia đều, $.LyDo bắt buộc);
               chitieu-ph — phục hồi về giá trị TRƯỚC một lần sửa ($.LsId). Ghi _LS mỗi lần. Trả bảng của tháng vừa sửa. */
    IF @iLenh IN ('chitieu', 'chitieu-ph')
    BEGIN
        DECLARE @cv uniqueidentifier, @thang date, @ct decimal(18,3), @ctRaw nvarchar(60), @lyDo nvarchar(500), @hd varchar(8), @msg nvarchar(2048);
        IF @iLenh = 'chitieu'
        BEGIN
            IF @loai <> 'THANG' THROW 50460, N'Chỉ tiêu đặt tay theo tháng — hãy chọn loại kỳ «Tháng».', 1;
            SELECT @cv = TRY_CAST(JSON_VALUE(@j, '$.DmCongViecId') AS uniqueidentifier), @thang = @tu,
                   @ctRaw = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.ChiTieu'))), N''), @lyDo = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
            SET @ct = TRY_CAST(@ctRaw AS decimal(18,3));
            IF @ctRaw IS NOT NULL AND (@ct IS NULL OR @ct < 0) THROW 50461, N'Chỉ tiêu kỳ phải là số không âm.', 1;
            SET @hd = CASE WHEN @ctRaw IS NULL THEN 'BO' ELSE 'DAT' END;
        END
        ELSE
        BEGIN
            DECLARE @lsId bigint = TRY_CAST(JSON_VALUE(@j, '$.LsId') AS bigint);
            SELECT @cv = l.DmCongViecId, @thang = l.Thang, @ct = l.GiaTriCu,
                   @lyDo = N'Phục hồi về trước lần sửa lúc ' + FORMAT(l.Ngay, 'HH:mm dd/MM/yyyy') + N' của ' + l.Nguoi
            FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l WHERE l.Id = @lsId AND l.DuAnId = @da;
            IF @cv IS NULL THROW 50466, N'Không tìm thấy lần sửa chỉ tiêu cần phục hồi.', 1;
            SELECT @hd = 'PHUCHOI', @loai = 'THANG', @tu = @thang, @den = EOMONTH(@thang);
        END
        IF @lyDo IS NULL THROW 50462, N'Hãy nhập lý do điều chỉnh chỉ tiêu kỳ.', 1;
        DECLARE @kl float = (SELECT SUM(ISNULL(p.KhoiLuong, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = @da AND p.CongViecId = @cv);
        IF @cv IS NULL OR @kl IS NULL THROW 50463, N'Hạng mục không có trong Kế hoạch kinh phí (dự trù công việc) của dự án.', 1;
        IF @ct IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d
                CROSS APPLY dbo.fn_QCV_SoNgayGiao(@thang, EOMONTH(@thang), CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date)) g
                WHERE d.Id = @da AND g.SoNgay > 0)
            THROW 50464, N'Tháng này nằm ngoài thời gian dự án (ngày bắt đầu – kết thúc) — không đặt chỉ tiêu được.', 1;
        DECLARE @khac decimal(18,3) = ISNULL((SELECT SUM(ChiTieu) FROM dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang <> @thang), 0);
        IF @ct IS NOT NULL AND @khac + @ct > @kl + 0.0005
        BEGIN
            SET @msg = N'Tổng chỉ tiêu đặt tay các tháng (' + FORMAT(@khac + @ct, 'N0', 'vi-VN') + N') vượt khối lượng kế hoạch tổng (' + FORMAT(@kl, 'N0', 'vi-VN')
                     + N'). Tối đa cho tháng này: ' + FORMAT(CASE WHEN @kl - @khac > 0 THEN @kl - @khac ELSE 0 END, 'N0', 'vi-VN') + N'. Sửa khối lượng ở Kế hoạch kinh phí nếu kế hoạch đổi.';
            THROW 50465, @msg, 1;
        END
        DECLARE @cu decimal(18,3) = (SELECT ChiTieu FROM dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang);
        IF (@cu IS NULL AND @ct IS NOT NULL) OR (@cu IS NOT NULL AND @ct IS NULL) OR @cu <> @ct   -- có thay đổi (NULL = chia đều)
        BEGIN
            DECLARE @deu decimal(18,3) = (SELECT f.ChiTieuTinh FROM dbo.fn_QCV_ChotKy_Tinh(@da, @thang, EOMONTH(@thang)) f WHERE f.DmCongViecId = @cv);
            BEGIN TRAN;
            IF @ct IS NULL
                DELETE dbo.DUAN_CONGVIEC_CHITIEUKY WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang;
            ELSE IF @cu IS NULL
                INSERT dbo.DUAN_CONGVIEC_CHITIEUKY (DuAnId, DmCongViecId, Thang, ChiTieu, LyDo, NguoiSua) VALUES (@da, @cv, @thang, @ct, @lyDo, @iUserName);
            ELSE
                UPDATE dbo.DUAN_CONGVIEC_CHITIEUKY SET ChiTieu = @ct, LyDo = @lyDo, NguoiSua = @iUserName, NgaySua = GETDATE()
                WHERE DuAnId = @da AND DmCongViecId = @cv AND Thang = @thang;
            INSERT dbo.DUAN_CONGVIEC_CHITIEUKY_LS (DuAnId, DmCongViecId, Thang, GiaTriCu, GiaTriMoi, ChiTieuChiaDeu, HanhDong, LyDo, Nguoi)
            VALUES (@da, @cv, @thang, @cu, @ct, @deu, @hd, @lyDo, @iUserName);
            COMMIT;
        END
        SET @iLenh = 'bang';
    END

    /* bản 4: chitieu-ls — lịch sử điều chỉnh chỉ tiêu kỳ của dự án (mới nhất trước, 200 dòng) */
    IF @iLenh = 'chitieu-ls'
    BEGIN
        SELECT TOP 200 l.Id, CAST(l.DmCongViecId AS varchar(36)) DmCongViecId, c.Ma, c.TenGoi, l.Thang, l.GiaTriCu, l.GiaTriMoi, l.ChiTieuChiaDeu, l.HanhDong, l.LyDo,
               l.Nguoi, ISNULL(t.Ten, l.Nguoi) TenNguoi, l.Ngay
        FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l
        LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = l.DmCongViecId
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) Ten FROM dbo.TAIKHOAN x WHERE x.UserName = l.Nguoi ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE l.DuAnId = @da
        ORDER BY l.Ngay DESC, l.Id DESC;
        RETURN;
    END

    /* chot: lưu bản chốt cho mọi hạng mục của kỳ (lần mới, không đè bản cũ); @j.GhiChu = {DmCongViecId: "ghi chú"} */
    IF @iLenh = 'chot'
    BEGIN
        IF @coChot = 0 THROW 50453, N'Bạn không có thẩm quyền chốt kỳ của dự án này.', 1;
        IF @tu > CAST(GETDATE() AS date) THROW 50454, N'Kỳ này chưa bắt đầu — chưa chốt được.', 1;
        DECLARE @nx nvarchar(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NhanXet'))), N'');
        IF @nx IS NULL THROW 50456, N'Hãy nhập Nhận xét / Đề xuất trước khi chốt kết quả kỳ.', 1;
        IF ISNULL(@khTt, -1) <> 2 THROW 50458, N'Kế hoạch kinh phí của dự án chưa được duyệt — chốt kỳ phải theo kế hoạch đã duyệt. Hãy trình / duyệt kế hoạch ở «Xem kế hoạch» trước.', 1;
        /* bản 2: «Thực hiện kỳ» người chốt sửa tay ($.ThucHien = {DmCongViecId: số}) — giữ số máy tính ở ThucHienTinh, luỹ kế + đạt tính lại theo số sửa */
        IF EXISTS (SELECT 1 FROM OPENJSON(@j, '$.ThucHien') o WHERE TRY_CAST(o.[value] AS decimal(18,3)) IS NULL OR TRY_CAST(o.[value] AS decimal(18,3)) < 0)
            THROW 50457, N'Thực hiện kỳ phải là số không âm.', 1;
        DECLARE @lan int = ISNULL((SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu), 0) + 1;
        INSERT dbo.DUAN_CONGVIEC_CHOTKY (DuAnId, LoaiKy, KyTu, KyDen, DmCongViecId, LanChot, Nguon, KhoiLuongKH, ChiTieuKy, ThucHienKy, ChiTieuLuyKe, LuyKe, Dat, GhiChu, NguoiChot, ThucHienTinh, NhanXet, KeHoachId, PhienBanKH)
        SELECT @da, @loai, @tu, @den, f.DmCongViecId, @lan, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, ISNULL(o.Th, f.ThucHienKy), f.ChiTieuLuyKe, x.LuyKe,
               CAST(CASE WHEN f.ChiTieuLuyKe IS NULL THEN NULL WHEN x.LuyKe + 0.0005 >= f.ChiTieuLuyKe THEN 1 ELSE 0 END AS bit),
               NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu."' + CAST(f.DmCongViecId AS varchar(36)) + '"'))), N''), @iUserName, f.ThucHienKy, @nx, @khId, @khPb
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        OUTER APPLY (SELECT TRY_CAST(JSON_VALUE(@j, '$.ThucHien."' + CAST(f.DmCongViecId AS varchar(36)) + '"') AS decimal(18,3)) Th) o
        CROSS APPLY (SELECT CAST(ISNULL(f.LuyKe, 0) - ISNULL(f.ThucHienKy, 0) + ISNULL(o.Th, ISNULL(f.ThucHienKy, 0)) AS decimal(18,3)) LuyKe) x;
        IF @@ROWCOUNT = 0 THROW 50455, N'Dự án chưa có hạng mục kế hoạch (Dự trù công việc) để chốt.', 1;
        SET @iLenh = 'bang';
    END

    /* bang: bảng chốt của kỳ chứa @Ngay — số tính lúc này + bản chốt gần nhất của kỳ (nếu có); bản 4: CoSuaChiTieu + cột chỉ tiêu đặt tay / chia đều */
    IF @iLenh = 'bang'
    BEGIN
        DECLARE @lanMoi int = (SELECT MAX(LanChot) FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu);
        SELECT @loai LoaiKy, @tu KyTu, @den KyDen, @coChot CoChot,
               CAST(CASE WHEN @tu > CAST(GETDATE() AS date) THEN 1 ELSE 0 END AS bit) ChuaToi,
               CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
               @lanMoi LanChot,
               (SELECT TOP 1 c.NgayChot FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NgayChot,
               (SELECT TOP 1 ISNULL(t.Ten, c.NguoiChot) FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
                WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) TenNguoiChot,
               (SELECT TOP 1 c.NhanXet FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) NhanXet,
               CAST(CASE WHEN @coChot = 1 AND @loai = 'THANG' THEN 1 ELSE 0 END AS bit) CoSuaChiTieu,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_CHITIEUKY_LS l WHERE l.DuAnId = @da) SoLanSuaChiTieu,
               CAST(@khId AS varchar(36)) KeHoachId, @khPb PhienBanKH, @khTt TrangThaiKH, @khDuyet NgayDuyetKH,
               (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) FROM dbo.TAIKHOAN x WHERE x.UserName = @khNguoiDuyet OR CAST(x.Id AS nvarchar(256)) = @khNguoiDuyet) TenNguoiDuyetKH,
               (SELECT TOP 1 c.PhienBanKH FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi) ChotPhienBanKH
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        SELECT CAST(f.DmCongViecId AS varchar(36)) DmCongViecId, f.Ma, f.TenGoi, f.DonVi, f.Nguon, f.KhoiLuongKH, f.ChiTieuKy, f.ThucHienKy,
               f.ChiTieuLuyKe, f.LuyKe, f.Dat,
               c.ThucHienKy ChotThucHienKy, c.LuyKe ChotLuyKe, c.Dat ChotDat, c.GhiChu ChotGhiChu, c.ThucHienTinh ChotThucHienTinh,
               f.ChiTieuTinh, f.ChiTieuTay, f.SoChiTieuTay, c.ChiTieuKy ChotChiTieuKy,
               (SELECT TOP 1 o.LyDo FROM dbo.DUAN_CONGVIEC_CHITIEUKY o WHERE o.DuAnId = @da AND o.DmCongViecId = f.DmCongViecId AND o.Thang = @tu AND @loai = 'THANG') LyDoChiTieu
        FROM dbo.fn_QCV_ChotKy_Tinh(@da, @tu, @den) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHOTKY c ON c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanMoi AND c.DmCongViecId = f.DmCongViecId
        ORDER BY CASE WHEN f.Dat = 0 THEN 0 WHEN f.Dat IS NULL THEN 2 ELSE 1 END, f.Ma, f.TenGoi;
        RETURN;
    END

    /* bản 7: chitieu-thang — chỉ tiêu từng tháng của MỘT hạng mục trong suốt thời gian dự án (chia đều / đặt tay + lý do, thực hiện, lũy kế) cho khung ✎ sửa nhiều tháng */
    IF @iLenh = 'chitieu-thang'
    BEGIN
        DECLARE @hmT uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.DmCongViecId') AS uniqueidentifier), @bdT date, @ktT date;
        SELECT @bdT = CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date), @ktT = CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @da;
        IF @bdT IS NULL OR @ktT IS NULL OR @ktT < @bdT THROW 50468, N'Dự án chưa đủ ngày bắt đầu / kết thúc nên chưa chia chỉ tiêu theo tháng.', 1;
        IF DATEDIFF(MONTH, @bdT, @ktT) > 120 SET @ktT = DATEADD(MONTH, 120, @bdT);
        WITH m AS (SELECT DATEFROMPARTS(YEAR(@bdT), MONTH(@bdT), 1) Thang UNION ALL SELECT DATEADD(MONTH, 1, Thang) FROM m WHERE DATEADD(MONTH, 1, Thang) <= @ktT)
        SELECT m.Thang, f.KhoiLuongKH, f.ChiTieuKy, f.ChiTieuTinh, f.ChiTieuTay, f.ThucHienKy, f.ChiTieuLuyKe, f.LuyKe, f.Dat, o.LyDo, o.NguoiSua, o.NgaySua
        FROM m CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(@da, m.Thang, EOMONTH(m.Thang)) f
        LEFT JOIN dbo.DUAN_CONGVIEC_CHITIEUKY o ON o.DuAnId = @da AND o.DmCongViecId = @hmT AND o.Thang = m.Thang
        WHERE f.DmCongViecId = @hmT
        ORDER BY m.Thang OPTION (MAXRECURSION 200);
        RETURN;
    END

    /* bản 5: lichsu-ct — chi tiết MỘT lần chốt ($.LoaiKy + $.Ngay = ngày đầu kỳ, $.Lan) để xem lại bản đã chốt (chỉ đọc) */
    IF @iLenh = 'lichsu-ct'
    BEGIN
        DECLARE @lanXem int = TRY_CAST(JSON_VALUE(@j, '$.Lan') AS int);
        IF @lanXem IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY WHERE DuAnId = @da AND LoaiKy = @loai AND KyTu = @tu AND LanChot = @lanXem)
            THROW 50467, N'Không tìm thấy lần chốt này.', 1;
        SELECT c.LoaiKy, c.KyTu, c.KyDen, c.LanChot, MAX(c.NgayChot) NgayChot, MAX(ISNULL(t.Ten, c.NguoiChot)) TenNguoiChot, MAX(c.NhanXet) NhanXet, MAX(c.PhienBanKH) PhienBanKH
        FROM dbo.DUAN_CONGVIEC_CHOTKY c
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(x.HoLot, N'') + N' ' + ISNULL(x.Ten, N''))) Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanXem
        GROUP BY c.LoaiKy, c.KyTu, c.KyDen, c.LanChot;
        SELECT CAST(c.DmCongViecId AS varchar(36)) DmCongViecId, d.Ma, d.TenGoi, d.DinhMuc DonVi, c.Nguon, c.KhoiLuongKH, c.ChiTieuKy, c.ThucHienKy, c.ThucHienTinh,
               c.ChiTieuLuyKe, c.LuyKe, c.Dat, c.GhiChu
        FROM dbo.DUAN_CONGVIEC_CHOTKY c LEFT JOIN dbo.DM_CONGVIEC d ON d.Id = c.DmCongViecId
        WHERE c.DuAnId = @da AND c.LoaiKy = @loai AND c.KyTu = @tu AND c.LanChot = @lanXem
        ORDER BY CASE WHEN c.Dat = 0 THEN 0 WHEN c.Dat IS NULL THEN 2 ELSE 1 END, d.Ma, d.TenGoi;
        RETURN;
    END

    /* lichsu: các lần chốt của dự án (mới nhất trước) — tóm tắt số hạng mục đạt / chưa đạt */
    IF @iLenh = 'lichsu'
    BEGIN
        SELECT c.LoaiKy, c.KyTu, c.KyDen, c.LanChot, MAX(c.NgayChot) NgayChot, MAX(ISNULL(t.Ten, c.NguoiChot)) TenNguoiChot,
               SUM(CASE WHEN c.Dat = 1 THEN 1 ELSE 0 END) SoDat, SUM(CASE WHEN c.Dat = 0 THEN 1 ELSE 0 END) SoChuaDat, COUNT(*) SoHangMuc, MAX(c.NhanXet) NhanXet,
               SUM(CASE WHEN c.ThucHienTinh IS NOT NULL AND c.ThucHienKy <> c.ThucHienTinh THEN 1 ELSE 0 END) SoSuaTay
        FROM dbo.DUAN_CONGVIEC_CHOTKY c OUTER APPLY (SELECT TOP 1 x.Ten FROM dbo.TAIKHOAN x WHERE x.UserName = c.NguoiChot ORDER BY ISNULL(x.IsDeleted, 0)) t
        WHERE c.DuAnId = @da
        GROUP BY c.LoaiKy, c.KyTu, c.KyDen, c.LanChot
        ORDER BY MAX(c.NgayChot) DESC;
        RETURN;
    END;
    THROW 50459, N'Lệnh không hợp lệ.', 1;
END

GO
/* =====================================================================================================
   Chốt việc định kỳ — NHẮC TỰ ĐỘNG khi tới kỳ (11/12/2026, «Mô tả smartbee» mục 4b: phần còn thiếu)
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD: CHƯA (chờ chủ dự án «chạy PROD»; chạy SAU qcv_chotky_11-12.sql)

   dbo.sp_QCV_CHOTKY_GuiNhac — gọi mỗi 30′ bởi job NhacVanHanh (CORE/REPONSITORY/DUAN/NhacVanHanh.cs, chờ deploy BE).
   - Kỳ nhắc = THÁNG TRƯỚC. Dự án được nhắc: có hạng mục Dự trù công việc (không tính khoản CHI PHÍ — cùng điều kiện lệnh `duan`
     của sp_QCV_CHOTKY), chưa xoá, chưa hoàn thành (TrangThaiDuAnId <> 6), có ngày chạy giao với tháng trước, có người chủ trì,
     và CHƯA có lần chốt THANG nào của tháng trước.
   - Người nhận = người chủ trì (người duy nhất cùng ceo được chốt). Một chuông / người / ngày nhắc, gom mọi dự án của người đó.
   - Ngày nhắc: mùng 1, 4, 7, 10 của tháng, sau 8 giờ — chốt xong thì tự thôi (điều kiện «chưa có lần chốt»).
   - Chống trùng: JSON NoiDung.Khoa = 'CHOTKY|yyyymmdd' theo người (như sp_CV_CUOITHANG_GuiNhac).
   Không ghi gì khác; không đổi bảng. Idempotent (CREATE OR ALTER).
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_CHOTKY_GuiNhac; (job bỏ qua SP chưa có).
   ===================================================================================================== */
CREATE OR ALTER   PROCEDURE dbo.sp_QCV_CHOTKY_GuiNhac
    @iBayGio datetime = NULL, @iGioGui int = 8
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @HomNay date = CAST(@Now AS date);
    IF DATEPART(HOUR, @Now) < ISNULL(@iGioGui, 8) OR DAY(@HomNay) NOT IN (1, 4, 7, 10) BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @tu date = DATEFROMPARTS(YEAR(DATEADD(MONTH, -1, @HomNay)), MONTH(DATEADD(MONTH, -1, @HomNay)), 1);
    DECLARE @den date = EOMONTH(@tu), @khoa varchar(30) = 'CHOTKY|' + CONVERT(char(8), @HomNay, 112),
            @nhan nvarchar(10) = RIGHT('0' + CAST(MONTH(@tu) AS varchar(2)), 2) + '/' + CAST(YEAR(@tu) AS varchar(4));

    SELECT d.NguoiChuTriId UserId, COUNT(*) SoDuAn,
           STRING_AGG(CAST(ISNULL(NULLIF(d.MaDuAn, ''), d.TenDuAn) AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY d.MaDuAn) DsDuAn
    INTO #g
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9) AND d.NguoiChuTriId IS NOT NULL
      AND CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) <= @den
      AND (COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) IS NULL OR CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) >= @tu)
      AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(p.CongViecId) x
                  WHERE p.DuAnId = d.Id AND x.Cach <> 'CHIPHI')
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_CHOTKY c WHERE c.DuAnId = d.Id AND c.LoaiKy = 'THANG' AND c.KyTu = @tu)
      AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = d.NguoiChuTriId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1)
    GROUP BY d.NguoiChuTriId;

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC',
           LEFT(CONCAT(N'Chốt việc định kỳ tháng ', @nhan, N': ', g.SoDuAn, N' dự án chưa chốt'), 300),
           (SELECT Nd = LEFT(CONCAT(N'Dự án bạn chủ trì chưa chốt kết quả tháng ', @nhan, N': ', g.DsDuAn,
                                    N'. Mở Dashboard công việc › «Chốt định kỳ», chọn dự án và kỳ tháng ', @nhan, N' rồi bấm Chốt.'), 1500),
                   Kieu = 'MOTLAN', Khoa = @khoa, Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/DashBoardCongViec#chot-ky', CASE WHEN DAY(@HomNay) >= 7 THEN 'bad' ELSE 'warn' END, 0, 0, @Now, 'he-thong', @Now
    FROM #g g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = g.UserId AND n.NgayTao >= @HomNay
                        AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa);
    SELECT @@ROWCOUNT SoNhac, @nhan Ky;
END

GO
/* =====================================================================================================
   «Giao việc» — màn mới theo «Mô tả smartbee» mục 1.3 (12/12/2026, chủ dự án «Viết chức năng mới và cập nhật lại menu;
   chức năng cũ đặt tên khác: Xử lý công việc»). Quản lý giao cho cấp dưới các việc ĐÃ LẬP KẾ HOẠCH ở thông tin dự án.
   ĐÃ CHẠY: DEV 12/12/2026 ✓ · PROD: CHƯA (chờ chủ dự án «chạy PROD»)

   dbo.sp_QCV_GiaoViec — CHỈ ĐỌC. Gọi qua sp_QCV_KHOILUONG (lệnh 'gv-ds', BE/endpoint /QuanLyCongViec/KhoiLuong sẵn có → không cần deploy BE).
     @iDuLieu {TuNgay, DenNgay}
     Bộ 0 Dau     : khoảng ngày, khả năng / người (ngày T2–T6 × 8h), cờ thẩm quyền giao việc (fn_QCV_CoThamQuyenGiaoViec)
     Bộ 1 DuAn    : dự án phụ trách = chưa kết thúc và (ceo / Ban Giám đốc → mọi dự án; còn lại fn_QCV_ChotKy_CoQuyen = chủ trì ·
                    người báo cáo · quản lý chấm công · QLDA khi dự án không ai phụ trách) và (có dự trù công việc hoặc có việc trong kỳ)
     Bộ 2 KeHoach : dòng kế hoạch = dự trù công việc (DUAN_KEHOACH_CHIPHI_DUTRU, bỏ khoản CHI PHÍ) qua fn_QCV_ChotKy_Tinh (cùng nguồn
                    Chốt việc định kỳ / Báo cáo nhanh); Công KH = SL KH × giờ / đơn vị (nhập giờ: 1; nhập khối lượng: 8 ÷ định mức ngày);
                    Đã giao = giờ các việc QLCV cùng dự án gắn mục (DUAN_CONGVIEC_KHOILUONG.DmCongViecId; việc chưa gắn mà TRÙNG TÊN
                    công việc danh mục cũng tính); Đã thực hiện = luỹ kế chấm công / báo cáo × giờ / đơn vị
     Bộ 3 Viec    : việc QLCV của các dự án trên, dự kiến giao nhau với kỳ hoặc còn mở mà đã quá hạn (thẻ số + bảng việc từng mục)
     Bộ 4 NhanSu  : người thực hiện các việc trên — giờ đã giao trong kỳ (mọi dự án, như lệnh khanang) / khả năng
   Không tạo quyền mới, không ghi dữ liệu. Idempotent (CREATE OR ALTER).
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_GiaoViec; + chạy lại khối sp_QCV_KHOILUONG bản trước (bỏ dòng 'gv-%').
   ===================================================================================================== */
CREATE OR ALTER    PROCEDURE dbo.sp_QCV_GiaoViec
    @iUserName varchar(256), @iLenh varchar(20), @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLenh <> 'gv-ds' THROW 50480, N'Lệnh không hợp lệ.', 1;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50481, N'Không tìm thấy tài khoản.', 1;
    DECLARE @nay date = CAST(GETDATE() AS date),
            @tu date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.TuNgay') AS date),
            @den date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DenNgay') AS date),
            @tat bit = CASE WHEN dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 THEN 1 ELSE 0 END;
    IF @tu IS NULL SET @tu = DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1);
    IF @den IS NULL OR @den < @tu SET @den = EOMONTH(@tu);
    IF DATEDIFF(DAY, @tu, @den) > 366 SET @den = DATEADD(DAY, 366, @tu);
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) d FROM sys.all_objects a CROSS JOIN (SELECT TOP 2 1 x FROM sys.all_objects) b) n
                            WHERE (DATEDIFF(DAY, '19000101', n.d) % 7) < 5);   -- 1900-01-01 là Thứ 2; T7 / CN nghỉ

    /* dự án phụ trách */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.TrangThaiDuAnId, d.NguoiChuTriId,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU p WHERE p.DuAnId = d.Id) THEN 1 ELSE 0 END AS bit) CoKeHoach
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR ((d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId < 1 OR d.TrangThaiDuAnId > 9) AND ISNULL(d.IsActived, 0) = 0))
      AND (@tat = 1 OR dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName) = 1);

    /* việc QLCV của các dự án đó trong kỳ (hoặc còn mở mà đã quá hạn) */
    SELECT c.Id, c.DuAnId, c.TenCongViec, ISNULL(c.NguoiThucHienId, c.AssignTo) NguoiId, c.TrangThaiId, c.DuKienTuNgay, c.DuKienDenNgay,
           CAST(ISNULL(c.GioCongDuKien, 0) AS float) GioDuKien, c.TienDo, c.NgayHoanThanh, c.IsXacNhan, c.ParentId,
           kl.DmCongViecId, CAST(kl.KhoiLuongKH * kl.GioMoiDonVi AS float) GioChuan
    INTO #v
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #da a ON a.Id = c.DuAnId
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG kl ON kl.CongViecId = c.Id
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.NguoiThucHienId, c.AssignTo) IS NOT NULL
      AND (    (CAST(ISNULL(c.DuKienTuNgay, c.NgayTao) AS date) <= @den AND CAST(ISNULL(c.DuKienDenNgay, ISNULL(c.DuKienTuNgay, c.NgayTao)) AS date) >= @tu)
           OR (ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @tu));

    /* dòng kế hoạch (dự trù công việc) */
    SELECT a.Id DuAnId, t.DmCongViecId, t.Ma, t.TenGoi, t.DonVi, t.KhoiLuongKH, t.LuyKe,
           CAST(CASE WHEN x.Nhap = 'GIO' THEN 1.0 WHEN dm.DonVi > 0 THEN 8.0 / dm.DonVi END AS float) GioMoiDonVi
    INTO #kh
    FROM #da a
    CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(a.Id, ISNULL(a.BatDau, '20000101'), @nay) t
    JOIN dbo.DM_CONGVIEC dm ON dm.Id = t.DmCongViecId
    CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(t.DmCongViecId) x
    WHERE a.CoKeHoach = 1;

    /* việc chưa gắn mục mà trùng tên công việc danh mục của kế hoạch dự án → coi như giao theo mục đó */
    UPDATE v SET DmCongViecId = k.DmCongViecId
    FROM #v v JOIN #kh k ON k.DuAnId = v.DuAnId AND LTRIM(RTRIM(v.TenCongViec)) = LTRIM(RTRIM(k.TenGoi)) COLLATE Latin1_General_CI_AI
    WHERE v.DmCongViecId IS NULL;

    /* đã giao theo mục: mọi việc của dự án gắn mục (không chỉ việc trong kỳ) */
    SELECT c.DuAnId, ISNULL(kl.DmCongViecId, k2.DmCongViecId) DmCongViecId,
           SUM(CASE WHEN kl.KhoiLuongKH > 0 AND kl.GioMoiDonVi > 0 THEN kl.KhoiLuongKH * kl.GioMoiDonVi ELSE ISNULL(c.GioCongDuKien, 0) END) GioGiao,
           COUNT(*) SoViec, MAX(CAST(c.DuKienDenNgay AS date)) Han,
           SUM(CASE WHEN ISNULL(c.TrangThaiId, 0) <> 6 AND CAST(c.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END) QuaHan,
           SUM(CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END) Xong
    INTO #giao
    FROM dbo.DUAN_QUANLYCONGVIEC c
    JOIN #da a ON a.Id = c.DuAnId AND a.CoKeHoach = 1
    LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG kl ON kl.CongViecId = c.Id
    OUTER APPLY (SELECT TOP 1 k.DmCongViecId FROM #kh k WHERE kl.DmCongViecId IS NULL AND k.DuAnId = c.DuAnId
                 AND LTRIM(RTRIM(c.TenCongViec)) = LTRIM(RTRIM(k.TenGoi)) COLLATE Latin1_General_CI_AI) k2
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.NguoiThucHienId, c.AssignTo) IS NOT NULL AND ISNULL(kl.DmCongViecId, k2.DmCongViecId) IS NOT NULL
    GROUP BY c.DuAnId, ISNULL(kl.DmCongViecId, k2.DmCongViecId);

    /* 0 Đầu */
    SELECT @tu TuNgay, @den DenNgay, @ngayLam * 8 KhaNang, @nay HomNay, @tat ToanCongTy, dbo.fn_QCV_CoThamQuyenGiaoViec(@me) CoThamQuyen;

    /* 1 Dự án (chỉ dự án có kế hoạch hoặc có việc trong kỳ) */
    SELECT CAST(a.Id AS varchar(36)) Id, a.MaDuAn, a.TenDuAn, a.TrangThaiDuAnId,
           CASE a.TrangThaiDuAnId WHEN 1 THEN N'Chưa thực hiện' WHEN 8 THEN N'Tạm dừng' WHEN 2 THEN N'Đang triển khai' WHEN 3 THEN N'Đang bảo hành' WHEN 4 THEN N'Đang duy trì'
                WHEN 5 THEN N'Quá hạn' WHEN 7 THEN N'Chưa xác định thời gian' ELSE N'Đang triển khai' END TenTrangThai,
           LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) ChuTri, a.BatDau, a.KetThuc, a.CoKeHoach,
           CAST(CASE WHEN a.NguoiChuTriId = @me THEN 1 ELSE 0 END AS bit) LaChuTri
    FROM #da a LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = a.NguoiChuTriId
    WHERE (a.CoKeHoach = 1 OR EXISTS (SELECT 1 FROM #v v WHERE v.DuAnId = a.Id))
    ORDER BY a.CoKeHoach DESC, a.TenDuAn;

    /* 2 Dòng kế hoạch */
    SELECT CAST(k.DuAnId AS varchar(36)) DuAnId, CAST(k.DmCongViecId AS varchar(36)) DmCongViecId, k.Ma, k.TenGoi, k.DonVi,
           k.KhoiLuongKH SlKh, k.GioMoiDonVi,
           CAST(k.KhoiLuongKH * k.GioMoiDonVi AS decimal(18,2)) CongKh,
           CAST(ISNULL(g.GioGiao, 0) AS decimal(18,2)) DaGiao,
           CAST(k.LuyKe * ISNULL(k.GioMoiDonVi, 0) AS decimal(18,2)) DaThucHien,
           k.LuyKe,
           CAST(CASE WHEN k.KhoiLuongKH > 0 THEN k.LuyKe * 100.0 / k.KhoiLuongKH END AS decimal(9,1)) TienDo,
           ISNULL(g.Han, a.KetThuc) Han, ISNULL(g.SoViec, 0) SoViec, ISNULL(g.QuaHan, 0) SoQuaHan, ISNULL(g.Xong, 0) SoXong,
           CASE WHEN k.KhoiLuongKH > 0 AND k.LuyKe + 0.0005 >= k.KhoiLuongKH THEN 'HT'
                WHEN ISNULL(g.QuaHan, 0) > 0 OR (ISNULL(g.Han, a.KetThuc) < @nay) THEN 'QH'
                WHEN ISNULL(g.SoViec, 0) > 0 OR k.LuyKe > 0 THEN 'DL'
                ELSE 'CHUA' END TrangThai
    FROM #kh k JOIN #da a ON a.Id = k.DuAnId
    LEFT JOIN #giao g ON g.DuAnId = k.DuAnId AND g.DmCongViecId = k.DmCongViecId
    ORDER BY k.DuAnId, k.Ma, k.TenGoi;

    /* 3 Việc trong kỳ */
    SELECT CAST(v.Id AS varchar(36)) Id, CAST(v.DuAnId AS varchar(36)) DuAnId, CAST(v.DmCongViecId AS varchar(36)) DmCongViecId, v.TenCongViec,
           CAST(v.NguoiId AS varchar(36)) NguoiId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) NguoiThucHien, v.TrangThaiId,
           v.DuKienTuNgay, v.DuKienDenNgay, v.GioDuKien, v.GioChuan, v.TienDo, v.NgayHoanThanh,
           CAST(CASE WHEN ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay THEN 1 ELSE 0 END AS bit) QuaHan
    FROM #v v LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiId
    ORDER BY v.DuKienDenNgay;

    /* 4 Khả năng phân bổ nhân sự — giờ dự kiến các việc chưa xong (mọi dự án) chia đều theo ngày, phần rơi vào kỳ */
    SELECT CAST(t.Id AS varchar(36)) NguoiId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.Ten,
           REPLACE(NULLIF(t.AnhDaiDien, N''), '\', '/') AnhDaiDien, pb.TenGoi PhongBan, @ngayLam * 8 KhaNang,
           CAST(ISNULL(SUM(CASE WHEN c.Id IS NULL THEN 0 ELSE c.GioCongDuKien * (DATEDIFF(DAY, CASE WHEN CAST(c.DuKienTuNgay AS date) > @tu THEN CAST(c.DuKienTuNgay AS date) ELSE @tu END,
                CASE WHEN CAST(c.DuKienDenNgay AS date) < @den THEN CAST(c.DuKienDenNgay AS date) ELSE @den END) + 1) * 1.0
                / (DATEDIFF(DAY, CAST(c.DuKienTuNgay AS date), CAST(c.DuKienDenNgay AS date)) + 1) END), 0) AS decimal(9,1)) DaGiao,
           COUNT(c.Id) SoViec
    FROM (SELECT DISTINCT NguoiId FROM #v) n
    JOIN dbo.TAIKHOAN t ON t.Id = n.NguoiId
    LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
         AND c.GioCongDuKien > 0 AND c.DuKienTuNgay IS NOT NULL AND c.DuKienDenNgay IS NOT NULL AND c.DuKienDenNgay >= c.DuKienTuNgay
         AND CAST(c.DuKienTuNgay AS date) <= @den AND CAST(c.DuKienDenNgay AS date) >= @tu
    GROUP BY t.Id, t.HoLot, t.Ten, t.AnhDaiDien, pb.TenGoi;
END

GO

CREATE OR ALTER PROCEDURE dbo.sp_QCV_GiaoViecMoi
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    /* 12/12/2026 popup «Giao việc mới» — lệnh: gvm-khoitao · gvm-nhansu · gvm-quyen · gvm-sau
       (mục kế hoạch dùng lệnh «kh», khả năng tiếp nhận dùng lệnh «khanang» sẵn có của sp_QCV_KHOILUONG) */
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50420, N'Không xác định được tài khoản đăng nhập.', 1;
    DECLARE @tatCa bit = CASE WHEN dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_LaQuanTriHeThong(@iUserName) = 1 OR dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'qlcv_giaoviectoancongtycontroller') = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'quanlycongvieccontroller') & 16 = 16 THEN 1 ELSE 0 END,
            @quanLy bit = dbo.fn_QCV_CoThamQuyenGiaoViec(@me),
            @da uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier),
            @nguoi uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.NguoiId') AS uniqueidentifier);

    /* gvm-khoitao: có thẩm quyền không + danh sách dự án được giao việc (đang thực hiện) */
    IF @iLenh = 'gvm-khoitao'
    BEGIN
        DECLARE @ds TABLE (Id uniqueidentifier PRIMARY KEY, PhuTrach bit);
        INSERT @ds
        SELECT d.Id, dbo.fn_QCV_ChotKy_CoQuyen(d.Id, @iUserName)
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (6, 9);
        IF @tatCa = 0 AND @quanLy = 0 DELETE @ds WHERE PhuTrach = 0;
        SELECT CAST(@me AS varchar(36)) TaiKhoanId,
               CAST(CASE WHEN @tatCa = 1 OR @quanLy = 1 OR EXISTS (SELECT 1 FROM @ds) THEN 1 ELSE 0 END AS bit) CoQuyen,
               @tatCa TatCa, @quanLy QuanLy;
        SELECT CAST(d.Id AS varchar(36)) Id, d.MaDuAn, d.TenDuAn, x.PhuTrach
        FROM @ds x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id
        ORDER BY x.PhuTrach DESC, d.TenDuAn;
        RETURN;
    END

    /* gvm-nhansu {DuAnId}: người được giao (tài khoản đang hoạt động trong thẩm quyền), người được phân công dự án lên đầu */
    IF @iLenh = 'gvm-nhansu'
    BEGIN
        DECLARE @mo bit = CASE WHEN @tatCa = 1 OR (@da IS NOT NULL AND dbo.fn_QCV_ChotKy_CoQuyen(@da, @iUserName) = 1) THEN 1 ELSE 0 END;
        DECLARE @cay TABLE (Id uniqueidentifier PRIMARY KEY);
        IF @mo = 0
        BEGIN
            ;WITH CAY AS (
                SELECT t.Id, CAST('/' + CAST(t.Id AS varchar(36)) + '/' AS varchar(max)) DuongDi, 0 Cap
                FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
                UNION ALL
                SELECT q.TaiKhoanId, CAST('/' + CAST(q.TaiKhoanId AS varchar(36)) + '/' AS varchar(max)), 0
                FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0
                UNION ALL
                SELECT t2.Id, c.DuongDi + CAST(t2.Id AS varchar(36)) + '/', c.Cap + 1
                FROM dbo.TAIKHOAN t2 JOIN CAY c ON t2.NguoiQuanLyId = c.Id
                WHERE ISNULL(t2.IsDeleted, 0) = 0 AND c.Cap < 40 AND CHARINDEX('/' + CAST(t2.Id AS varchar(36)) + '/', c.DuongDi) = 0)
            INSERT @cay SELECT DISTINCT Id FROM CAY WHERE Id <> @me OPTION (MAXRECURSION 200);
        END
        SELECT CAST(t.Id AS varchar(36)) Id, t.Ten, t.UserName, t.AnhDaiDien, p.TenGoi PhongBan,
               CAST(CASE WHEN pc.Co = 1 OR d.NguoiChuTriId = t.Id THEN 1 ELSE 0 END AS bit) TrongDuAn
        FROM dbo.TAIKHOAN t
        LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = @da
        OUTER APPLY (SELECT TOP 1 1 Co FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU x WHERE x.DuAnId = @da AND x.NhanSuId = t.Id AND ISNULL(x.IsDeleted, 0) = 0) pc
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1 AND t.Id <> @me
          AND (@mo = 1 OR t.Id IN (SELECT Id FROM @cay))
        ORDER BY CASE WHEN pc.Co = 1 OR d.NguoiChuTriId = t.Id THEN 0 ELSE 1 END, t.Ten;
        RETURN;
    END

    /* gvm-quyen {DuAnId, NguoiId}: chặn trước khi gọi API thêm công việc */
    IF @iLenh = 'gvm-quyen'
    BEGIN
        IF @nguoi IS NULL THROW 50421, N'Chọn nhân sự thực hiện.', 1;
        IF @nguoi = @me THROW 50422, N'«Giao việc mới» dùng để giao cho người khác — việc của mình dùng «Đăng ký việc mới».', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @nguoi AND ISNULL(IsDeleted, 0) = 0 AND IsActived = 1) THROW 50423, N'Nhân sự thực hiện không còn hoạt động.', 1;
        IF dbo.fn_QCV_GiaoViecMoi_CoQuyen(@iUserName, @da, @nguoi) = 0
            THROW 50424, N'Bạn không có thẩm quyền giao việc cho người này (cần là lãnh đạo / quản lý của người được giao, hoặc chủ trì / quản lý chấm công dự án).', 1;
        SELECT CAST(1 AS bit) CoQuyen;
        RETURN;
    END

    /* gvm-sau: việc VỪA tạo qua API thêm công việc → gắn khối lượng kế hoạch + mức ưu tiên + xác nhận ngay
       @iDuLieu {DuAnId, NguoiId, TenCongViec, DmCongViecId, KhoiLuong, GioMoiDonVi, DonVi, MucUuTien} */
    IF @iLenh = 'gvm-sau'
    BEGIN
        DECLARE @ten nvarchar(1000) = JSON_VALUE(@iDuLieu, '$.TenCongViec'),
                @dm uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DmCongViecId') AS uniqueidentifier),
                @kl decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuong') AS decimal(18,3)),
                @gio decimal(18,4) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.GioMoiDonVi') AS decimal(18,4)),
                @dv nvarchar(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DonVi'))), N''),
                @uu tinyint = TRY_CAST(JSON_VALUE(@iDuLieu, '$.MucUuTien') AS tinyint);
        IF @iCongViecId IS NULL
            SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
            WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
              AND c.TenCongViec = @ten AND c.NguoiThucHienId = @nguoi
              AND (c.DuAnId = @da OR (c.DuAnId IS NULL AND @da IS NULL))
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG k WHERE k.CongViecId = c.Id)
            ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50425, N'Đã lưu công việc nhưng không tìm thấy việc vừa tạo để gắn kế hoạch — mở việc ở «Giao việc» để kiểm tra.', 1;
        DECLARE @nth uniqueidentifier, @tt int, @xn bit, @nkt uniqueidentifier, @daCv uniqueidentifier;
        SELECT @nth = NguoiThucHienId, @tt = TrangThaiId, @xn = ISNULL(IsXacNhan, 0), @nkt = NguoiKiemTraId, @daCv = DuAnId
        FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
        IF @nth IS NULL THROW 50426, N'Không tìm thấy công việc.', 1;
        IF dbo.fn_QCV_GiaoViecMoi_CoQuyen(@iUserName, @daCv, @nth) = 0 THROW 50424, N'Bạn không có thẩm quyền giao việc cho người này.', 1;
        IF @kl IS NOT NULL AND @kl < 0 THROW 50403, N'Số lượng giao không được âm.', 1;
        IF @gio IS NOT NULL AND @gio < 0 THROW 50404, N'Đơn giá công không được âm.', 1;
        IF @dm IS NOT NULL SELECT @dv = ISNULL(@dv, d.DinhMuc) FROM dbo.DM_CONGVIEC d WHERE d.Id = @dm;
        BEGIN TRAN;
            IF @dm IS NOT NULL OR @kl IS NOT NULL
                MERGE dbo.DUAN_CONGVIEC_KHOILUONG t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
                WHEN MATCHED THEN UPDATE SET DmCongViecId = @dm, DonVi = @dv, KhoiLuongKH = @kl, GioMoiDonVi = @gio, NgaySua = GETDATE(), NguoiSua = @iUserName
                WHEN NOT MATCHED THEN INSERT (CongViecId, DmCongViecId, DonVi, KhoiLuongKH, GioMoiDonVi, NguoiTao) VALUES (@iCongViecId, @dm, @dv, @kl, @gio, @iUserName);
            UPDATE dbo.DUAN_QUANLYCONGVIEC
               SET IsXacNhan = 1, NguoiKiemTraId = ISNULL(NULLIF(NguoiKiemTraId, '00000000-0000-0000-0000-000000000000'), @me),
                   TrangThaiId = CASE WHEN ISNULL(TrangThaiId, 0) <= 1 THEN 2 ELSE TrangThaiId END,
                   MucUuTien = CASE WHEN @uu BETWEEN 1 AND 4 THEN @uu ELSE MucUuTien END,
                   NgaySua = GETDATE(), NguoiSua = @iUserName
             WHERE Id = @iCongViecId;
            IF @xn = 0
                INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
                SELECT NEWID(), c.Id, @tt, c.TrangThaiId, c.NguoiThucHienId, c.NguoiKiemTraId,
                       N'[XACNHAN] Xác nhận công việc (Giao việc mới) bởi ' + @iUserName + N'.', @me, GETDATE()
                FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = @iCongViecId;
        COMMIT;
        SELECT CAST(c.Id AS varchar(36)) CongViecId, c.IsXacNhan, c.TrangThaiId, c.MucUuTien, k.KhoiLuongKH, k.GioMoiDonVi
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END

GO

/* ============================================================================
   Tổng quan việc các dự án — hình mẫu 1.1.3 «Tổng quan – Quản lý dự án (QLDA)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn phạm vi «Toàn công ty» / nhiều dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Phạm vi dự án: @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật) → mọi dự án đang triển khai;
                  ngược lại dự án tôi chủ trì ∪ quản lý chấm công còn hiệu lực.
   Đang triển khai = không xoá, không kết thúc (cùng quy ước combobox CHUAKETTHUC: TrangThaiDuAnId = 6, hoặc chưa có trạng thái mà IsActived = 0 là kết thúc).
   Nguồn (dùng lại):
     - % kế hoạch tới hôm nay + % thực hiện theo hạng mục: fn_QCV_ChotKy_Tinh (cùng tab Chốt định kỳ / màn Leader)
     - Leader báo cáo %: báo cáo tiến độ đã gửi mới nhất DUAN_BAOCAO_TIENDO (TrangThai = 1); QLDA xác nhận % = báo cáo mới nhất đã xem (NgayXem)
     - giờ: DUAN_QUANLYCONGVIEC_CHITIET (việc của dự án, trừ giờ bị trả lại; OT = tăng thêm) + chấm công dự án CHAMCONGNHANSUCHINHLY_CONGVIEC
     - nhân sự (không trùng lặp): phân công (tài khoản → hồ sơ) ∪ NHANSUCHINHLY; công chuẩn = người × ngày T2–T6 trong kỳ × 8
     - vấn đề cần chỉ đạo: vướng mắc chưa trả lời (DUAN_CONGVIEC_BAOCAO VUONGMAC) + khó khăn trong báo cáo tiến độ chưa xem
   Kết quả: 1 đầu trang + thẻ số · 2 danh sách dự án · 3 vấn đề cần chỉ đạo · 4 lựa chọn lọc (loại dự án) · 5 lựa chọn lọc (Leader) · 6 Leader chưa gửi báo cáo hôm nay
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_QLDA;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
CREATE OR ALTER   PROCEDURE dbo.sp_QCV_TongQuan_QLDA
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iDuAnId uniqueidentifier = NULL, @iLeaderId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50471, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50472, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50473, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 SET @iToanCongTy = 1; IF dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 SET @iToanCongTy = 1;   -- 11/12 khuya: Ban Giám đốc = toàn công ty
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) x
                            FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0));

    /* phạm vi (trước lọc) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, d.TienDo TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR ((d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId < 1 OR d.TrangThaiDuAnId > 9) AND ISNULL(d.IsActived, 0) = 0))
      AND (@iToanCongTy = 1 OR d.NguoiChuTriId = @me
           OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                   AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu)));
    /* lọc */
    SELECT * INTO #da FROM #pv p
    WHERE (@iLoaiDuAnId IS NULL OR p.LoaiDuAnId = @iLoaiDuAnId) AND (@iDuAnId IS NULL OR p.Id = @iDuAnId) AND (@iLeaderId IS NULL OR p.NguoiChuTriId = @iLeaderId);

    /* việc + giờ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #da d ON d.Id = c.DuAnId WHERE ISNULL(c.IsDeleted, 0) = 0;
    SELECT v.DuAnId, ct.NguoiTao, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.NgayTao INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = ct.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    SELECT c.DuAnId, c.NhanSuId, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT, MAX(c.NgayTao) NgayTao INTO #gc
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #da d ON d.Id = c.DuAnId JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.DuAnId, c.NhanSuId;

    /* nhân sự không trùng lặp: khoá = hồ sơ nhân sự (tài khoản chưa gắn hồ sơ → khoá theo tài khoản) */
    SELECT DISTINCT d.Id DuAnId, COALESCE(a.NhanSuId, a.Id) K INTO #ns
    FROM #da d JOIN dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p ON p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 JOIN dbo.TAIKHOAN a ON a.Id = p.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
    UNION SELECT d.Id, n.NhanSuId FROM #da d JOIN dbo.NHANSUCHINHLY n ON n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 WHERE n.NhanSuId IS NOT NULL;

    /* báo cáo tiến độ Leader */
    SELECT d.Id DuAnId, bc.TienDo TdLeader, bc.NgayTao NgayBaoCao, xn.TienDo TdXacNhan
    INTO #bc FROM #da d
    OUTER APPLY (SELECT TOP 1 b.TienDo, b.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) bc
    OUTER APPLY (SELECT TOP 1 b.TienDo FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NOT NULL AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) xn;

    /* % kế hoạch / thực hiện theo hạng mục (luỹ kế tới @den) */
    SELECT d.Id DuAnId,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.ChiTieuLuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.ChiTieuLuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdKH,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.LuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.LuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdThuc
    INTO #td FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h GROUP BY d.Id;

    /* danh sách dự án */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, ld.TenGoi LoaiDuAn, d.NguoiChuTriId LeaderId, ISNULL(NULLIF(lt.Ten, N''), lt.UserName) Leader, REPLACE(NULLIF(lt.AnhDaiDien, N''), '\', '/') LeaderAnh,
           d.BatDau, d.KetThuc, td.TdKH, td.TdThuc, bc.TdLeader, bc.TdXacNhan, d.TienDoNhap,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id) TongViec, (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND v.TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #ns n WHERE n.DuAnId = d.Id) NhanSu,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.DuAnId = d.Id), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.DuAnId = d.Id), 0) Gio,
           (SELECT MAX(x) FROM (VALUES (bc.NgayBaoCao), ((SELECT MAX(NgayTao) FROM #g g WHERE g.DuAnId = d.Id)), ((SELECT MAX(NgayTao) FROM #gc g WHERE g.DuAnId = d.Id))) t(x)) CapNhat
    INTO #ds FROM #da d LEFT JOIN #td td ON td.DuAnId = d.Id LEFT JOIN #bc bc ON bc.DuAnId = d.Id
    LEFT JOIN dbo.TAIKHOAN lt ON lt.Id = d.NguoiChuTriId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId;

    /* vấn đề cần chỉ đạo */
    SELECT TOP 50 * INTO #vd FROM (
        SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, b.NoiDung, b.NgayTao, CAST(b.CongViecId AS varchar(36)) CongViecId, 'VUONGMAC' Nguon
        FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId JOIN #da d ON d.Id = v.DuAnId
        WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL
        UNION ALL
        SELECT d.Id, d.MaDuAn, d.TenDuAn, b.KhoKhan, b.NgayTao, NULL, 'BAOCAO'
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
        WHERE ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NULL AND NULLIF(LTRIM(ISNULL(b.KhoKhan, N'')), N'') IS NOT NULL) x
    ORDER BY NgayTao;

    DECLARE @nsKhac int = (SELECT COUNT(DISTINCT K) FROM #ns);
    /* Leader cần báo cáo = chủ trì các dự án trong lọc; đã gửi hôm nay = có báo cáo tiến độ đã gửi tạo hôm nay */
    SELECT DISTINCT d.NguoiChuTriId LeaderId INTO #ld FROM #da d WHERE d.NguoiChuTriId IS NOT NULL;

    /* 1. đầu trang + thẻ số */
    SELECT @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           (SELECT TOP 1 cv.TenChucVu FROM dbo.THONGTINNHANSU t JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId WHERE t.Id = @nsMe) ChucVu,
           CASE WHEN @iToanCongTy = 1 THEN N'Quản lý dự án toàn công ty' ELSE N'Dự án tôi phụ trách' END PhamVi, @iToanCongTy ToanCongTy,
           @tu TuNgay, @den DenNgay, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM #da) SoDuAn, (SELECT COUNT(*) FROM #ld) SoLeader, @nsKhac SoNhanSu,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           @nsKhac * @ngayLam * 8 GioChuanKH,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc), 0) GioDat,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc), 0) GioTang,
           (SELECT COUNT(*) FROM #ld l WHERE EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)) LeaderDaGui;

    /* 2. danh sách dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn, LoaiDuAn, CAST(LeaderId AS varchar(36)) LeaderId, Leader, LeaderAnh, BatDau, KetThuc,
           TdKH, TdThuc, TdLeader, TdXacNhan, TienDoNhap, TongViec, HoanThanh, QuaHan, NhanSu, Gio, CapNhat
    FROM #ds ORDER BY CASE WHEN TdKH IS NULL THEN 1 ELSE 0 END, COALESCE(TdLeader, TdThuc, 0) - ISNULL(TdKH, 0), MaDuAn;

    /* 3. vấn đề cần chỉ đạo */
    SELECT CAST(DuAnId AS varchar(36)) DuAnId, MaDuAn, TenDuAn, NoiDung, NgayTao, CongViecId, Nguon, DATEDIFF(DAY, NgayTao, GETDATE()) SoNgay FROM #vd ORDER BY NgayTao;

    /* 4–5. lựa chọn lọc (theo phạm vi, trước lọc) */
    SELECT DISTINCT CAST(ld.Id AS varchar(36)) Id, ld.TenGoi Ten FROM #pv p JOIN dbo.DM_LOAIDUAN ld ON ld.Id = p.LoaiDuAnId ORDER BY Ten;
    SELECT DISTINCT CAST(a.Id AS varchar(36)) Id, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #pv p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId ORDER BY Ten;

    /* 6. Leader chưa gửi báo cáo hôm nay */
    SELECT ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #ld l JOIN dbo.TAIKHOAN a ON a.Id = l.LeaderId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                      WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)
    ORDER BY 1;
END

GO

/* qlda_dadong_14-12: dự án đã kết thúc (DaDong) không xếp «Chưa có HĐ» → NGHIEMTHU (hoặc BAOHANH nếu còn hạn bảo hành). Phục hồi: _truoc_dadong_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_noibo_14-12: dự án Kế toán đánh dấu nội bộ (DUAN_QUANTRI_CO.LaNoiBo) → DAUTU. Phục hồi: _truoc_noibo_sp_QLDA_DanhSach_<DEV|PROD>.sql */
/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* ============================================================================
   QLDA › 02. Thông tin dự án — danh sách theo hình 20 «Mô tả smartbee» (11/12/2026), đầu màn /QuanLyDuAn/Index. CHỈ ĐỌC.
   Mỗi dòng 1 dự án trong phạm vi + khoảng ngày (dự án giao với [@tu, @den], hoặc còn mở): mã, số HĐ, tên, CĐT, giá trị HĐ,
   thời gian, tiến độ + trạng thái (Đúng / Sắp trễ / Trễ — cùng quy tắc sp_QLDA_TongQuan), doanh thu / chi phí / LN / thực thu / thực chi.
   Giai đoạn (dữ liệu GiaiDoanDuAnId chưa dùng → suy từ dữ liệu sẵn có):
     DAUTU   Đầu tư – Phát triển = dự án nội bộ (không có chủ đầu tư)
     CHUAHD  Chưa có HĐ          = giá trị HĐ = 0 và chưa có hợp đồng
     BAOHANH Bảo hành – Duy trì  = đã nghiệm thu / kết thúc mà còn hạn bảo hành, hoặc hợp đồng thuê bao (ChuKyThueBaoThang > 0)
     NGHIEMTHU Đã nghiệm thu     = có ngày nghiệm thu hoặc trạng thái Kết thúc
     DANGTH  Đang thực hiện      = còn lại
   Tiền chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract). Phạm vi: @iToanBo (BE: XemToanBoDuAn) hoặc fn_DUAN_TrongPhamVi.
   Bản 2 (11/12): phòng ban phụ trách ưu tiên DUAN_QUANLYDUAN_THONGTINTHEM (chạy SAU qlda_thongtinthem_11-12.sql).
   ĐÃ CHẠY: bản 1 DEV + PROD 11/12 (md5 2313D899)  ·  bản 2: DEV + PROD 11/12 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_DanhSach;
   ============================================================================ */
CREATE OR ALTER   PROCEDURE dbo.sp_QLDA_DanhSach
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iTuKhoa nvarchar(200) = NULL, @iPhongBanId uniqueidentifier = NULL, @iNguoiPhuTrachId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), 1, 1)), @den date = ISNULL(@iDenNgay, DATEFROMPARTS(YEAR(@nay), 12, 31));
    IF @den < @tu THROW 50611, N'Khoảng ngày không hợp lệ.', 1;
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    DECLARE @k nvarchar(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTuKhoa)), N'') + N'%';

    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.NguoiChuTriId, COALESCE(tt.PhongBanId, ct.PhongBanId) PhongBanId,
           LTRIM(ISNULL(ct.HoLot, '') + ' ' + ISNULL(ct.Ten, '')) NguoiPhuTrach,
           COALESCE(NULLIF(c.TenToChuc, N''), NULLIF(c.TenDayDu, N''), NULLIF(d.ChuDauTu, N'')) ChuDauTu,
           (SELECT TOP 1 NULLIF(h.SoHopDong, N'') FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayKy DESC) SoHopDong,
           CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(d.HoanThanh_NgayNghiemThu AS date) NgayNghiemThu,
           COALESCE(CAST(d.BaoHanh_DenNgay AS date), (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0)) HetBaoHanh,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS bit) CoHD,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND ISNULL(h.ChuKyThueBaoThang, 0) > 0) THEN 1 ELSE 0 END AS bit) ThueBao,
           CAST(CASE WHEN (d.ChuDauTuId IS NULL AND NULLIF(LTRIM(RTRIM(d.ChuDauTu)), N'') IS NULL)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO qn /* 14/12 cờ nội bộ Kế toán */ WHERE qn.DuAnId = d.Id AND ISNULL(qn.LaNoiBo, 0) = 1) THEN 1 ELSE 0 END AS bit) NoiBo,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id = d.ChuDauTuId
    LEFT JOIN dbo.DUAN_QUANLYDUAN_THONGTINTHEM tt ON tt.DuAnId = d.Id   -- bản 2: phòng ban phụ trách khai ở «Thêm dự án mới»
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
      AND (@iPhongBanId IS NULL OR COALESCE(tt.PhongBanId, ct.PhongBanId) = @iPhongBanId)
      AND (@iNguoiPhuTrachId IS NULL OR d.NguoiChuTriId = @iNguoiPhuTrachId)
      AND (@k IS NULL OR d.MaDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @k COLLATE Latin1_General_CI_AI OR d.ChuDauTu LIKE @k COLLATE Latin1_General_CI_AI
           OR c.TenToChuc LIKE @k COLLATE Latin1_General_CI_AI
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = d.Id AND ISNULL(h.IsDeleted, 0) = 0 AND h.SoHopDong LIKE @k COLLATE Latin1_General_CI_AI));
    /* khoảng ngày: giao [@tu,@den] hoặc còn mở đã bắt đầu trước @den */
    DELETE #da WHERE NOT ((BatDau IS NULL OR BatDau <= @den) AND (DaDong = 0 OR KetThuc IS NULL OR KetThuc >= @tu));

    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #r FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b;
    ALTER TABLE #r ADD TrangThai varchar(10), GiaiDoan varchar(10);
    UPDATE #r SET
        TrangThai = CASE WHEN DaDong = 1 OR TienDo >= 100 THEN 'XONG'
                         WHEN BaoTri = 1 THEN 'DUNG'
                         WHEN KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
                         WHEN (KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay)) THEN 'SAP'
                         ELSE 'DUNG' END,
        GiaiDoan = CASE WHEN BaoTri = 1 THEN 'BAOHANH'
                        WHEN NoiBo = 1 THEN 'DAUTU'
                        WHEN DaDong = 1 THEN CASE WHEN HetBaoHanh >= @nay THEN 'BAOHANH' ELSE 'NGHIEMTHU' END   -- 14/12 đã kết thúc / ngừng: không còn «Chưa có HĐ»
                        WHEN GiaTriHD = 0 AND CoHD = 0 THEN 'CHUAHD'
                        WHEN ThueBao = 1 OR ((NgayNghiemThu IS NOT NULL OR DaDong = 1) AND HetBaoHanh >= @nay) THEN 'BAOHANH'
                        WHEN NgayNghiemThu IS NOT NULL OR DaDong = 1 THEN 'NGHIEMTHU'
                        ELSE 'DANGTH' END;

    CREATE TABLE #t (DuAnId uniqueidentifier PRIMARY KEY, DoanhThu decimal(18, 0), ChiPhi decimal(18, 0), ThucThu decimal(18, 0), ThucChi decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #t (DuAnId) SELECT Id FROM #r;
        UPDATE t SET DoanhThu = x.S FROM #t t CROSS APPLY (SELECT SUM(dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) S
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
            WHERE d.DuAnId = t.DuAnId AND ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @tu AND @den) x;
        UPDATE t SET ChiPhi = x.S, ThucChi = x.M FROM #t t JOIN (SELECT f.DuAnId, SUM(CASE WHEN ISNULL(f.TinhVao, 1) = 1 THEN f.SoTien END) S, SUM(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE f.SoTien END) M
            FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f
            WHERE ISNULL(f.TinhVao, 1) = 1 OR f.Nguon = 'CONGTAC'   -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12), chỉ ở ThucChi (tiền đã ra khỏi quỹ)
            GROUP BY f.DuAnId) x ON x.DuAnId = t.DuAnId;
        UPDATE t SET ThucThu = ISNULL((SELECT SUM(ISNULL(q.TongThu, 0)) FROM dbo.TAICHINH_QUANLYTHU q WHERE q.DuAnId = t.DuAnId AND ISNULL(q.IsDeleted, 0) = 0
                                         AND CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS date) BETWEEN @tu AND @den), 0)
                         + ISNULL((SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = t.DuAnId AND ISNULL(x.IsDeleted, 0) = 0
                                   AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1) AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) BETWEEN @tu AND @den
                                   AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU')), 0)
        FROM #t t;
    END

    SELECT CAST(r.Id AS varchar(36)) Id, r.MaDuAn, r.TenDuAn, r.SoHopDong, r.ChuDauTu, r.NguoiPhuTrach, CAST(r.NguoiChuTriId AS varchar(36)) NguoiChuTriId,
           CASE WHEN @iXemTien = 1 THEN r.GiaTriHD END GiaTriHD, r.BatDau, r.KetThuc, r.TienDo, r.KeHoach, r.TrangThai, r.GiaiDoan,
           ISNULL(t.DoanhThu, CASE WHEN @iXemTien = 1 THEN 0 END) DoanhThu, ISNULL(t.ChiPhi, CASE WHEN @iXemTien = 1 THEN 0 END) ChiPhi,
           ISNULL(t.ThucThu, CASE WHEN @iXemTien = 1 THEN 0 END) ThucThu, ISNULL(t.ThucChi, CASE WHEN @iXemTien = 1 THEN 0 END) ThucChi,
           @iXemTien XemTien
    FROM #r r LEFT JOIN #t t ON t.DuAnId = r.Id
    ORDER BY CASE r.TrangThai WHEN 'TRE' THEN 0 WHEN 'SAP' THEN 1 WHEN 'DUNG' THEN 2 ELSE 3 END, r.KetThuc, r.MaDuAn;

    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT DISTINCT CAST(t.Id AS varchar(36)) Id, LTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, '')) Ten
    FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1)
    ORDER BY Ten;
END

GO

/* qlda_baotri_14-12: TrangThaiDuAnId 3/4 (bảo hành / duy trì) → giai đoạn BAOHANH + không tính quá hạn. Phục hồi: _truoc_baotri_<SP>_<DEV|PROD>.sql */

/* qlda_tongquan_bgd_11-12.sql — sp_QLDA_TongQuan: Ban Giám đốc (fn_QCV_LaBanGiamDoc, Cấu hình chung) mặc định thấy mọi dự án,
   «Dự án của tôi» = tất cả dự án (nút vẫn tô chọn). Người khác không đổi. CREATE OR ALTER, chạy lại được.
   Phục hồi: qlda_tongquan_truoc_bgd_11-12.sql (md5 7590C4B2, DEV = PROD).
   ĐÃ CHẠY: DEV ✓ + PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»; PROD hienltt/admin «Của tôi» = 200 = tất cả, người ngoài BGĐ không đổi) */
/* qlda_tongquan_xemtheo_11-12.sql — sp_QLDA_TongQuan thêm «Xem theo» (Dự án của tôi / Phòng / Toàn công ty), chủ dự án duyệt 11/12 khuya.
   Idempotent (CREATE OR ALTER). Bản trước: md5 679CFBDB… (DEV = PROD) — phục hồi bằng định nghĩa đó (sao lưu cùng thư mục: qlda_tongquan_truoc_xemtheo_11-12.sql).
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (md5 4F92BE5B; không chọn Xem theo = kết quả như cũ)  ·  PROD chưa (chờ chủ dự án) */
/* ============================================================================
   QLDA › 01. Tổng quan — theo hình 19 «Mô tả smartbee» (11/12/2026), màn /DashBoardDuAn
   «Dashboard tiến độ, doanh thu, chi phí, dòng tiền và cảnh báo dự án». CHỈ ĐỌC.
   Nguồn dùng chung (cùng số với các màn khác):
     - Doanh thu ghi nhận = đợt thanh toán có ngày nghiệm thu / thực tế trong năm (như sp_DUAN_LaiLo_GetList), quy VND.
     - Chi phí thực tế = fn_DUAN_ChiPhiThucTe (TinhVao = 1). Thực chi = phần chi bằng tiền (bỏ GHINHAN / DINHKY / THUCHIEN ước tính).
     - Thực thu = phiếu thu + đợt đã thu chưa có phiếu (như fn_DUAN_ThucThu), trong năm.
     - Công nợ phải thu = doanh thu nghiệm thu luỹ kế − thực thu luỹ kế (không âm), dự án trong phạm vi.
   Trạng thái tiến độ (dự án đang thực hiện; đặc tả 2.1):
     Trễ hạn  = quá hạn dự án mà tiến độ < 100%.
     Sắp trễ  = tiến độ thấp hơn kế hoạch theo thời gian (≥ 10 điểm %) hoặc còn ≤ 14 ngày mà chưa xong.
     Đúng tiến độ = còn lại. Tiến độ % = báo cáo tiến độ Leader mới nhất, chưa có thì % nhập ở dự án.
   Phạm vi: @iToanBo = 1 (BE: toàn quyền dự án / Kế toán / ceo) thấy mọi dự án; còn lại = fn_DUAN_TrongPhamVi.
   Tiền: chỉ trả khi @iXemTien = 1 (BE: CanViewProjectContract), ngược lại NULL.
   11/12/2026 khuya — chủ dự án chọn «Thêm Xem theo 3 nút»: @iPhamVi = 'TOI' (dự án tôi chủ trì / quản lý chấm công còn hiệu lực — vai Leader)
     · 'PHONG' (dự án do tôi hoặc người tôi quản lý trực tiếp chủ trì — vai Trưởng phòng, cùng nguồn TAIKHOAN.NguoiQuanLyId / TAIKHOAN_NGUOIQUANLY như
       «Việc phòng») · NULL / 'CONGTY' = như cũ (toàn bộ hoặc fn_DUAN_TrongPhamVi). Vai không có thì phạm vi đó bị bỏ qua (về như cũ).
     Tiền vẫn theo @iXemTien. Thêm result set cuối (8): CoToi / CoPhong / CoCongTy / Dang — để FE vẽ nút «Xem theo».
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (ceo 0,5 s; nhidh chỉ dự án mình, tiền NULL)  ·  PROD 11/12/2026 ✓ (chủ dự án «Chạy PROD»)
   Phục hồi: DROP PROCEDURE dbo.sp_QLDA_TongQuan;
   ============================================================================ */
CREATE OR ALTER   PROCEDURE dbo.sp_QLDA_TongQuan
    @iUserName varchar(256), @iNam int = NULL, @iToanBo bit = 0, @iXemTien bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iTrangThai varchar(10) = NULL, @iPhongBanId uniqueidentifier = NULL,
    @iPhamVi varchar(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @nam int = ISNULL(@iNam, YEAR(@nay));
    IF @nam < 2000 OR @nam > 2100 THROW 50601, N'Năm không hợp lệ.', 1;
    DECLARE @tu date = DATEFROMPARTS(@nam, 1, 1), @den date = DATEFROMPARTS(@nam, 12, 31);
    DECLARE @tuT date = DATEFROMPARTS(@nam - 1, 1, 1), @denT date = DATEFROMPARTS(@nam - 1, 12, 31);
    IF dbo.fn_HT_LaCeoDonVi(@iUserName) = 1 OR dbo.fn_HT_CoChucNang(@iUserName, 'duan_moiduancontroller') = 1 SELECT @iToanBo = 1, @iXemTien = 1;
    /* 11/12/2026 khuya chủ dự án «quyền thuộc Ban Giám đốc: mặc định thấy được tất cả dự án, của tôi là tất cả».
       Ban Giám đốc = dbo.fn_QCV_LaBanGiamDoc (danh sách ở Cấu hình chung, dùng chung với Tổng quan Quản lý việc). Tiền vẫn theo @iXemTien. */
    DECLARE @bgd bit = CASE WHEN dbo.fn_QCV_LaBanGiamDoc(@iUserName) = 1 THEN 1 ELSE 0 END;
    IF @bgd = 1 SET @iToanBo = 1;

    /* «Xem theo» (11/12 khuya): vai Leader / Trưởng phòng từ dữ liệu sẵn có */
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier;
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    DECLARE @nv TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE t.NguoiQuanLyId = @me AND ISNULL(t.IsDeleted, 0) = 0
        UNION SELECT x.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE x.NguoiQuanLyId = @me AND ISNULL(x.IsDeleted, 0) = 0 AND x.TaiKhoanId IS NOT NULL;
    DECLARE @daToi TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @daToi SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE ISNULL(d.IsDeleted, 0) = 0
        AND (d.NguoiChuTriId = @me OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                                                    AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @nay)));
    DECLARE @coToi bit = CASE WHEN EXISTS (SELECT 1 FROM @daToi) THEN 1 ELSE 0 END, @coPhong bit = CASE WHEN EXISTS (SELECT 1 FROM @nv) THEN 1 ELSE 0 END;
    SET @iPhamVi = UPPER(NULLIF(LTRIM(RTRIM(@iPhamVi)), ''));
    DECLARE @pvGoc varchar(20) = @iPhamVi;
    IF @bgd = 1 SET @coToi = 1;
    IF @bgd = 1 AND @iPhamVi = 'TOI' SET @iPhamVi = NULL;   -- Ban Giám đốc: «Dự án của tôi» = tất cả dự án
    IF NOT ((@iPhamVi = 'TOI' AND @coToi = 1) OR (@iPhamVi = 'PHONG' AND @coPhong = 1)) SET @iPhamVi = NULL;

    /* dự án trong phạm vi + lọc loại / phòng ban (phòng ban của người chủ trì) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, CAST(ISNULL(d.GiaTriHD, 0) AS decimal(18, 0)) GiaTriHD,
           CAST(ISNULL(d.TongDuToan, 0) AS decimal(18, 0)) TongDuToan, ISNULL(d.TienDo, 0) TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau, d.NgayTao) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc,
           CAST(d.BaoHanh_DenNgay AS date) HetBaoHanh,
           CAST(CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (6, 9) OR (ISNULL(d.TrangThaiDuAnId, 0) NOT BETWEEN 1 AND 9 AND ISNULL(d.IsActived, 1) = 0) THEN 1 ELSE 0 END AS bit) DaDong,
           CAST(CASE WHEN d.TrangThaiDuAnId IN (3, 4) THEN 1 ELSE 0 END AS bit) BaoTri   -- 14/12 bảo hành / duy trì
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN d
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = d.NguoiChuTriId
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND (   (@iPhamVi IS NULL AND (@iToanBo = 1 OR dbo.fn_DUAN_TrongPhamVi(@iUserName, d.Id) = 1))
           OR (@iPhamVi = 'TOI' AND d.Id IN (SELECT Id FROM @daToi))
           OR (@iPhamVi = 'PHONG' AND (d.NguoiChuTriId = @me OR d.NguoiChuTriId IN (SELECT Id FROM @nv))))
      AND (@iLoaiDuAnId IS NULL OR d.LoaiDuAnId = @iLoaiDuAnId)
      AND (@iPhongBanId IS NULL OR ct.PhongBanId = @iPhongBanId);

    /* tiến độ % + trạng thái (dự án chưa đóng, đã bắt đầu đến hết năm chọn) */
    SELECT a.*, CAST(ISNULL(b.TienDo, a.TienDoNhap) AS decimal(9, 1)) TienDo,
           CAST(CASE WHEN a.KetThuc IS NULL OR a.BatDau IS NULL OR a.KetThuc <= a.BatDau THEN NULL
                     WHEN @nay >= a.KetThuc THEN 100.0 WHEN @nay <= a.BatDau THEN 0.0
                     ELSE 100.0 * DATEDIFF(DAY, a.BatDau, @nay) / DATEDIFF(DAY, a.BatDau, a.KetThuc) END AS decimal(9, 1)) KeHoach
    INTO #th
    FROM #da a
    OUTER APPLY (SELECT TOP 1 CAST(r.TienDo AS decimal(9, 1)) TienDo FROM dbo.DUAN_BAOCAO_TIENDO r
                 WHERE r.DuAnId = a.Id AND ISNULL(r.IsDeleted, 0) = 0 AND r.TienDo IS NOT NULL ORDER BY ISNULL(r.DenNgay, r.NgayTao) DESC, r.NgayTao DESC) b
    WHERE a.DaDong = 0 AND (a.BatDau IS NULL OR a.BatDau <= @den);
    ALTER TABLE #th ADD TrangThai varchar(10);
    UPDATE #th SET TrangThai = CASE
        WHEN BaoTri = 1 THEN 'DUNG'
        WHEN TienDo < 100 AND KetThuc IS NOT NULL AND KetThuc < @nay THEN 'TRE'
        WHEN TienDo < 100 AND ((KeHoach IS NOT NULL AND TienDo + 10 < KeHoach) OR (KetThuc IS NOT NULL AND KetThuc <= DATEADD(DAY, 14, @nay))) THEN 'SAP'
        ELSE 'DUNG' END;
    IF @iTrangThai IN ('DUNG', 'SAP', 'TRE')
    BEGIN
        DELETE #th WHERE TrangThai <> @iTrangThai;
        DELETE a FROM #da a WHERE NOT EXISTS (SELECT 1 FROM #th t WHERE t.Id = a.Id);
    END

    /* tiền (chỉ khi được xem) */
    CREATE TABLE #dt (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0));
    CREATE TABLE #cp (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0), TienMat bit);
    CREATE TABLE #thu (DuAnId uniqueidentifier, Ngay date, SoTien decimal(18, 0));
    IF @iXemTien = 1
    BEGIN
        INSERT #dt
        SELECT d.DuAnId, CAST(COALESCE(d.NgayNghiemThu, d.NgayThucTe) AS date),
               dbo.fn_TC_DotDoanhThu(d.Id) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d JOIN #da a ON a.Id = d.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) IS NOT NULL AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) <= @den;

        INSERT #cp
        SELECT f.DuAnId, CAST(f.Ngay AS date), f.SoTien, CAST(CASE WHEN f.Nguon IN ('GHINHAN', 'DINHKY', 'THUCHIEN') THEN 0 ELSE 1 END AS bit)
        FROM dbo.fn_DUAN_ChiPhiThucTe('20000101', @den) f JOIN #da a ON a.Id = f.DuAnId
        WHERE ISNULL(f.TinhVao, 1) = 1;

        INSERT #thu
        SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS date), ISNULL(t.TongThu, 0)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da a ON a.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS date) <= @den
        UNION ALL
        SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayDuKien) AS date), ISNULL(x.SoTien, 0)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da a ON a.Id = x.DuAnId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND CAST(COALESCE(x.NgayThucTe, x.NgayDuKien, @den) AS date) <= @den
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 AND k.Loai = 'CANTRU');
    END

    /* 1. đầu trang: 6 thẻ + dòng tiền */
    DECLARE @dtN decimal(18, 0) = (SELECT SUM(SoTien) FROM #dt WHERE Ngay >= @tu),
            @cpN decimal(18, 0) = (SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu),
            @thuN decimal(18, 0) = (SELECT SUM(SoTien) FROM #thu WHERE Ngay >= @tu),
            @chiN decimal(18, 0) = (SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu AND TienMat = 1);
    -- 16/12: tạm ứng chưa quyết toán không phải chi phí (ThucChi_TamUng_16-12), nhưng tiền đã ra khỏi quỹ → vẫn ở «Thực chi» / dòng tiền
    IF @iXemTien = 1
        SET @chiN = ISNULL(@chiN, 0) + ISNULL((SELECT SUM(f.SoTien) FROM dbo.fn_DUAN_ChiPhiThucTe(@tu, @den) f JOIN #da a ON a.Id = f.DuAnId WHERE f.TinhVao = 0 AND f.Nguon = 'CONGTAC'), 0);
    SELECT
        (SELECT COUNT(*) FROM #da a WHERE (a.BatDau IS NULL OR a.BatDau <= @den) AND (a.DaDong = 0 OR a.KetThuc >= @tu)) TongDuAn,   -- còn mở, hoặc đã đóng mà kết thúc trong năm
        (SELECT COUNT(*) FROM #da a WHERE a.BatDau <= @denT AND (a.KetThuc IS NULL OR a.KetThuc >= @tuT)) TongDuAnNamTruoc,
        (SELECT COUNT(*) FROM #th) DangThucHien,
        @iXemTien XemTien, @nam Nam,
        CASE WHEN @iXemTien = 1 THEN (SELECT SUM(GiaTriHD) FROM #da a WHERE (a.BatDau IS NULL OR a.BatDau <= @den) AND (a.DaDong = 0 OR a.KetThuc >= @tu)) END GiaTriHD,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@dtN, 0) END DoanhThu,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@cpN, 0) END ChiPhi,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@dtN, 0) - ISNULL(@cpN, 0) END LoiNhuan,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@thuN, 0) END ThucThu,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@chiN, 0) END ThucChi,
        CASE WHEN @iXemTien = 1 THEN ISNULL(@thuN, 0) - ISNULL(@chiN, 0) END DongTienRong,
        CASE WHEN @iXemTien = 1 THEN (SELECT SUM(CASE WHEN n > 0 THEN n ELSE 0 END) FROM (
            SELECT ISNULL((SELECT SUM(SoTien) FROM #dt x WHERE x.DuAnId = a.Id), 0) - ISNULL((SELECT SUM(SoTien) FROM #thu y WHERE y.DuAnId = a.Id), 0) n FROM #da a) z) END CongNo;

    /* 2. tiến độ các dự án đang thực hiện */
    SELECT SUM(CASE WHEN TrangThai = 'DUNG' THEN 1 ELSE 0 END) Dung, SUM(CASE WHEN TrangThai = 'SAP' THEN 1 ELSE 0 END) Sap,
           SUM(CASE WHEN TrangThai = 'TRE' THEN 1 ELSE 0 END) Tre, COUNT(*) Tong
    FROM #th;

    /* 3. doanh thu – chi phí theo tháng (năm chọn) */
    SELECT m.Thang,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #dt WHERE Ngay >= @tu AND MONTH(Ngay) = m.Thang), 0) END DoanhThu,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Ngay >= @tu AND MONTH(Ngay) = m.Thang), 0) END ChiPhi
    FROM (VALUES (1), (2), (3), (4), (5), (6), (7), (8), (9), (10), (11), (12)) m(Thang)
    ORDER BY m.Thang;

    /* 4. dự án trọng điểm: đang thực hiện, giá trị HĐ lớn nhất (không xem tiền: hạn gần nhất) */
    SELECT TOP 5 CAST(t.Id AS varchar(36)) Id, t.MaDuAn, t.TenDuAn,
           CASE WHEN @iXemTien = 1 THEN t.GiaTriHD END GiaTriHD,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #dt x WHERE x.DuAnId = t.Id), 0) END DoanhThu,
           CASE WHEN @iXemTien = 1 THEN ISNULL((SELECT SUM(SoTien) FROM #cp x WHERE x.DuAnId = t.Id), 0) END ChiPhi,
           t.TienDo, t.KeHoach, t.KetThuc Han, t.TrangThai
    FROM #th t
    ORDER BY CASE WHEN @iXemTien = 1 THEN t.GiaTriHD ELSE 0 END DESC, CASE WHEN t.TrangThai = 'TRE' THEN 0 WHEN t.TrangThai = 'SAP' THEN 1 ELSE 2 END, t.KetThuc;

    /* 5. cảnh báo & việc cần xử lý */
    SELECT x.Ma, x.Ten, x.So, x.Url, x.MucDo FROM (
        SELECT 1 Tt, 'TRE' Ma, N'Dự án trễ hạn' Ten, (SELECT COUNT(*) FROM #th WHERE TrangThai = 'TRE') So, N'/QuanLyDuAn_QuaHan/Index' Url, 'do' MucDo
        UNION ALL SELECT 2, 'SAPHAN', N'Dự án sắp đến hạn', (SELECT COUNT(*) FROM #th WHERE TienDo < 100 AND KetThuc BETWEEN @nay AND DATEADD(DAY, 30, @nay)), N'/TienDoDuAn/Index', 'cam'
        UNION ALL SELECT 3, 'VUOTCP', N'Chi phí vượt kế hoạch',
            CASE WHEN @iXemTien = 1 THEN (SELECT COUNT(*) FROM #da a CROSS APPLY (SELECT ISNULL(NULLIF((SELECT SUM(ISNULL(k.ThanhTien, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU k WHERE k.DuAnId = a.Id), 0), a.TongDuToan) KH) kh
                WHERE kh.KH > 0 AND ISNULL((SELECT SUM(SoTien) FROM #cp c WHERE c.DuAnId = a.Id), 0) > kh.KH) END, N'/ChiPhiDuAn/IndexNew', 'do'
        UNION ALL SELECT 4, 'DENHANTT', N'Hợp đồng đến hạn thanh toán',
            CASE WHEN @iXemTien = 1 THEN (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN t JOIN #da a ON a.Id = t.DuAnId
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.DaThanhToan, 0) = 0 AND t.NgayThucTe IS NULL AND t.NgayDuKien IS NOT NULL AND CAST(t.NgayDuKien AS date) <= DATEADD(DAY, 7, @nay)) END,
            N'/QuanLyDuAn/QuanLyHopDong', 'cam'
        UNION ALL SELECT 5, 'BAOHANH', N'Dự án sắp hết bảo hành',
            (SELECT COUNT(*) FROM #da a WHERE ISNULL(a.HetBaoHanh, (SELECT MAX(CAST(h.BaoHanh_DenNgay AS date)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = a.Id AND ISNULL(h.IsDeleted, 0) = 0))
                BETWEEN @nay AND DATEADD(DAY, 30, @nay)), N'/QuanLyDuAn/Index', 'xanh'
        UNION ALL SELECT 6, 'COHOI', N'Cơ hội lớn chưa ký hợp đồng',
            (SELECT COUNT(*) FROM dbo.KH_COHOI c LEFT JOIN dbo.SYS_GIAIDOANCOHOI g ON g.Id = c.GiaiDoanId
             WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NULL AND c.NgayDong IS NULL AND ISNULL(g.KetQua, 0) = 0
               AND ((@iToanBo = 1 AND @iPhamVi IS NULL) OR c.NguoiPhuTrachId = @me OR (@iPhamVi = 'PHONG' AND c.NguoiPhuTrachId IN (SELECT Id FROM @nv)))
               AND ISNULL(c.GiaTriDuKien, 0) >= 1000000000), N'/QuanLyDuAn/CoHoi', 'xanh'
    ) x
    ORDER BY x.Tt;

    /* 6–7. lựa chọn bộ lọc */
    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_LOAIDUAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;
    SELECT CAST(Id AS varchar(36)) Id, TenGoi FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY TenGoi;

    /* 8. «Xem theo» (11/12 khuya) */
    SELECT @coToi CoToi, @coPhong CoPhong, CAST(@iToanBo AS bit) CoCongTy, CASE WHEN @bgd = 1 AND UPPER(LTRIM(RTRIM(@pvGoc))) = 'TOI' THEN 'TOI' ELSE ISNULL(@iPhamVi, CASE WHEN @iToanBo = 1 THEN 'CONGTY' ELSE 'CUATOI' END) END Dang;
END

GO

CREATE OR ALTER   PROCEDURE dbo.sp_VB_SoanBaoCao
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX);
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 53101, N'Chưa đăng nhập.', 1;
    IF @iLenh NOT IN ('sbc-mau-ds', 'sbc-mau-luu', 'sbc-duan-tim', 'sbc-nhan-tim', 'sbc-gom', 'sbc-tao', 'sbc-luu', 'sbc-ds', 'sbc-ct',
                      'sbc-ls', 'sbc-ls-ct', 'sbc-phuchoi', 'sbc-xoa', 'sbc-phathanh')
        THROW 53102, N'Lệnh không hợp lệ.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;

    DECLARE @Q INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'xulycongviec_soanbaocaocontroller');
    DECLARE @QMau INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'xulycongviec_mausoanbaocaocontroller');
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @TenMe NVARCHAR(256) = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(HoLot, N'') + N' ' + ISNULL(Ten, N''))), N''), UserName) FROM dbo.TAIKHOAN WHERE Id = @TkMe);

    /* người nhận đã phát hành xem được bản đó dù không có quyền chức năng */
    DECLARE @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
    IF @Q & 1 = 0 AND NOT (@iLenh IN ('sbc-ct', 'sbc-ds') AND (@Id IS NULL OR EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN WHERE SoanId = @Id AND UserId = @TkMe)))
        THROW 53103, N'Bạn chưa có quyền «Soạn báo cáo bằng AI» — nhờ quản trị bật ở Phân quyền.', 1;

    /* ---------- phạm vi «nhóm» (giống sp_QCV_TomTatTuan ttt-nhom) ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;

    /* ======================= MẪU ======================= */
    IF @iLenh = 'sbc-mau-ds'
    BEGIN
        DECLARE @coCapDuoi BIT = CASE WHEN @ToanCty = 1 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TkMe AND Id <> @TkMe AND ISNULL(IsDeleted, 0) = 0) THEN 1 ELSE 0 END;
        SELECT @kq = (SELECT
            Mau = (SELECT Id, Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, CauTruc = JSON_QUERY(CauTruc), HuongDanAi, Sort, IsActived, NgaySua, NguoiSua
                   FROM dbo.VB_MAU_BAOCAO WHERE IsDeleted = 0 AND (IsActived = 1 OR @QMau & 6 <> 0) ORDER BY Sort, Ten FOR JSON PATH, INCLUDE_NULL_VALUES),
            Quyen = JSON_QUERY((SELECT Xem = CAST(@Q & 1 AS BIT), Soan = CAST(CASE WHEN @Q & 2 <> 0 THEN 1 ELSE 0 END AS BIT),
                                       Sua = CAST(CASE WHEN @Q & 4 <> 0 THEN 1 ELSE 0 END AS BIT), Xoa = CAST(CASE WHEN @Q & 8 <> 0 THEN 1 ELSE 0 END AS BIT),
                                       QuanLyMau = CAST(CASE WHEN @QMau & 6 <> 0 THEN 1 ELSE 0 END AS BIT), CoNhom = @coCapDuoi, ToanCty = @ToanCty
                                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Toi = JSON_QUERY((SELECT UserName = @u, HoTen = @TenMe,
                                     DonVi = (SELECT TOP 1 dv.TenGoi FROM dbo.TAIKHOAN t JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId WHERE t.Id = @TkMe)
                              FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-mau-luu'
    BEGIN
        IF @QMau & 6 = 0 THROW 53104, N'Bạn chưa có quyền «Mẫu báo cáo AI».', 1;
        DECLARE @mId INT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS INT);
        DECLARE @mMa VARCHAR(40) = UPPER(LEFT(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma'))), 40)), @mTen NVARCHAR(200) = LEFT(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ten'))), 200);
        DECLARE @mCt NVARCHAR(MAX) = JSON_QUERY(@iJson, '$.CauTruc');
        DECLARE @mPv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI'), @mKy VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.Ky'), 'TUAN');
        IF ISNULL(@mTen, N'') = N'' THROW 53105, N'Chưa nhập tên mẫu.', 1;
        IF @mCt IS NULL OR ISJSON(@mCt) = 0 OR NOT EXISTS (SELECT 1 FROM OPENJSON(@mCt)) THROW 53106, N'Mẫu cần ít nhất một mục.', 1;
        IF @mPv NOT IN ('TOI', 'NHOM', 'DUAN') SET @mPv = 'TOI';
        IF @mKy NOT IN ('TUAN', 'THANG', 'TUY') SET @mKy = 'TUAN';
        IF @mId IS NULL
        BEGIN
            IF ISNULL(@mMa, '') = '' SET @mMa = 'MAU_' + FORMAT(GETDATE(), 'yyMMddHHmmss');
            IF EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Ma = @mMa) THROW 53107, N'Mã mẫu đã có.', 1;
            INSERT dbo.VB_MAU_BAOCAO (Ma, Ten, Loai, PhamVi, Ky, TieuDe, KyHieu, CauTruc, HuongDanAi, Sort, IsActived, NguoiTao)
            VALUES (@mMa, @mTen, CASE WHEN JSON_VALUE(@iJson, '$.Loai') = 'VANBAN' THEN 'VANBAN' ELSE 'BAOCAO' END, @mPv, @mKy,
                    LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300), LEFT(JSON_VALUE(@iJson, '$.KyHieu'), 30), @mCt, JSON_VALUE(@iJson, '$.HuongDanAi'),
                    ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Sort') AS INT), 50), 1, @u);
            SET @mId = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.VB_MAU_BAOCAO WHERE Id = @mId AND IsDeleted = 0) THROW 53108, N'Không tìm thấy mẫu.', 1;
            BEGIN TRAN;
            INSERT dbo.VB_MAU_BAOCAO_LS (MauId, TruocKhi, Nguoi)
            SELECT Id, (SELECT m2.* FROM dbo.VB_MAU_BAOCAO m2 WHERE m2.Id = m.Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @u FROM dbo.VB_MAU_BAOCAO m WHERE Id = @mId;
            UPDATE dbo.VB_MAU_BAOCAO SET Ten = @mTen, PhamVi = @mPv, Ky = @mKy, TieuDe = LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300),
                   Loai = CASE WHEN JSON_VALUE(@iJson, '$.Loai') = 'VANBAN' THEN 'VANBAN' ELSE 'BAOCAO' END,
                   KyHieu = LEFT(JSON_VALUE(@iJson, '$.KyHieu'), 30), CauTruc = @mCt, HuongDanAi = JSON_VALUE(@iJson, '$.HuongDanAi'),
                   Sort = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Sort') AS INT), Sort),
                   IsActived = CASE WHEN JSON_VALUE(@iJson, '$.IsActived') IN ('false', '0') THEN 0 ELSE 1 END,
                   IsDeleted = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END,
                   NgaySua = GETDATE(), NguoiSua = @u
            WHERE Id = @mId;
            COMMIT;
        END
        SELECT @kq = (SELECT Ok = 1, Id = @mId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ======================= TÌM ======================= */
    IF @iLenh = 'sbc-duan-tim'
    BEGIN
        DECLARE @tq NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT TOP 20 Id = CAST(d.Id AS VARCHAR(36)), d.MaDuAn, d.TenDuAn
                      FROM dbo.DUAN_QUANLYDUAN d
                      WHERE ISNULL(d.IsDeleted, 0) = 0
                        AND (d.MaDuAn LIKE @tq COLLATE Latin1_General_CI_AI OR d.TenDuAn LIKE @tq COLLATE Latin1_General_CI_AI)
                        AND (@ToanCty = 1 OR dbo.fn_DUAN_LaChuTri(@u, d.Id) = 1
                             OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(d.Id, @HomNay) q WHERE q.UserId = @TkMe AND q.ChiDoiTac = 0))
                      ORDER BY CASE WHEN ISNULL(d.TrangThaiDuAnId, 0) IN (3, 4, 6, 9) THEN 1 ELSE 0 END, d.NgayTao DESC
                      FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'sbc-nhan-tim'
    BEGIN
        DECLARE @nq NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT TOP 20 t.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
                             LaQuanLy = CAST(CASE WHEN t.Id = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe) THEN 1 ELSE 0 END AS BIT)
                      FROM dbo.TAIKHOAN t
                      WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe
                        AND (t.UserName LIKE @nq COLLATE Latin1_General_CI_AI OR (ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N'')) LIKE @nq COLLATE Latin1_General_CI_AI)
                      ORDER BY CASE WHEN t.Id = (SELECT NguoiQuanLyId FROM dbo.TAIKHOAN WHERE Id = @TkMe) THEN 0 ELSE 1 END, t.Ten, t.HoLot
                      FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    /* ======================= GOM DỮ LIỆU ======================= */
    IF @iLenh = 'sbc-gom'
    BEGIN
        DECLARE @Pv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI');
        DECLARE @Tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), @Den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE);
        DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER);
        IF @Pv NOT IN ('TOI', 'NHOM', 'DUAN') THROW 53110, N'Phạm vi không hợp lệ.', 1;
        IF @Tu IS NULL OR @Den IS NULL OR @Den < @Tu THROW 53111, N'Chọn kỳ báo cáo (từ ngày – đến ngày).', 1;
        IF DATEDIFF(DAY, @Tu, @Den) > 370 THROW 53112, N'Kỳ báo cáo tối đa một năm.', 1;
        DECLARE @DoiTuong NVARCHAR(300);

        CREATE TABLE #ng (Id UNIQUEIDENTIFIER PRIMARY KEY, UserName VARCHAR(256), HoTen NVARCHAR(256));
        IF @Pv = 'TOI'
        BEGIN
            INSERT #ng VALUES (@TkMe, @u, @TenMe);
            SET @DoiTuong = @TenMe;
        END
        ELSE IF @Pv = 'NHOM'
        BEGIN
            DECLARE @PvId TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF @ToanCty = 1
                INSERT @PvId SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
            ELSE
            BEGIN
                ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                              UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
                INSERT @PvId SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
                INSERT @PvId VALUES (@TkMe);
            END
            INSERT #ng SELECT t.Id, t.UserName, ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
            FROM dbo.TAIKHOAN t JOIN @PvId p ON p.Id = t.Id WHERE ISNULL(t.IsActived, 1) = 1;
            SET @DoiTuong = CASE WHEN @ToanCty = 1 THEN N'Toàn đơn vị' ELSE N'Bộ phận do ' + @TenMe + N' quản lý' END;
        END
        ELSE
        BEGIN
            IF @DuAnId IS NULL THROW 53113, N'Chọn dự án.', 1;
            IF NOT (@ToanCty = 1 OR dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1
                    OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@DuAnId, @HomNay) q WHERE q.UserId = @TkMe AND q.ChiDoiTac = 0))
                THROW 53114, N'Bạn chỉ soạn báo cáo cho dự án mình chủ trì / quản lý.', 1;
            SET @DoiTuong = (SELECT TOP 1 ISNULL(MaDuAn + N' – ', N'') + ISNULL(TenDuAn, N'') FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId);
            IF @DoiTuong IS NULL THROW 53115, N'Không tìm thấy dự án.', 1;
        END

        /* dòng giờ trong kỳ */
        CREATE TABLE #d (NguoiTao VARCHAR(256), CongViecId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, IsOT BIT, NoiDung NVARCHAR(300));
        IF @Pv = 'DUAN'
            INSERT #d SELECT c.NguoiTao, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 300)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
            WHERE v.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(v.IsDeleted, 0) = 0
              AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den);
        ELSE
            INSERT #d SELECT c.NguoiTao, c.CongViecId, CAST(c.NgayHoanThanh AS DATE), CAST(ISNULL(c.SoGioCong, 0) AS FLOAT), ISNULL(c.IsOT, 0), LEFT(LTRIM(RTRIM(c.TenCongViecCon)), 300)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #ng n ON n.UserName = c.NguoiTao
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cvx WHERE cvx.Id = c.CongViecId AND ISNULL(cvx.IsDeleted, 0) = 0) AND c.NgayHoanThanh >= @Tu AND c.NgayHoanThanh < DATEADD(DAY, 1, @Den);

        /* việc liên quan: mở + xong trong kỳ + có giờ trong kỳ */
        CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, Ten NVARCHAR(500), DuAnId UNIQUEIDENTIFIER, NguoiId UNIQUEIDENTIFIER, TrangThaiId INT,
                         TuNgay DATE, DenNgay DATE, NgayHT DATE, TienDo FLOAT, GioDuKien FLOAT);
        IF @Pv = 'DUAN'
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.DuAnId = @DuAnId AND ISNULL(v.IsDeleted, 0) = 0
              AND (ISNULL(v.TrangThaiId, 0) <> 6 OR (v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)) OR EXISTS (SELECT 1 FROM #d WHERE #d.CongViecId = v.Id));
        ELSE
        BEGIN
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.NguoiThucHienId
            WHERE ISNULL(v.IsDeleted, 0) = 0
              AND (ISNULL(v.TrangThaiId, 0) <> 6 OR (v.NgayHoanThanh >= @Tu AND v.NgayHoanThanh < DATEADD(DAY, 1, @Den)));
            /* việc được chuyển đến (AssignTo) — như dải «Việc của tôi còn» */
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, n.Id, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v JOIN #ng n ON n.Id = v.AssignTo
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
            INSERT #v SELECT v.Id, LEFT(v.TenCongViec, 500), v.DuAnId, v.NguoiThucHienId, ISNULL(v.TrangThaiId, 0), CAST(v.DuKienTuNgay AS DATE), CAST(v.DuKienDenNgay AS DATE),
                             CAST(v.NgayHoanThanh AS DATE), CAST(v.TienDo AS FLOAT), CAST(v.GioCongDuKien AS FLOAT)
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE v.Id IN (SELECT DISTINCT CongViecId FROM #d) AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
        END

        CREATE TABLE #gv (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Gio FLOAT, NoiDung NVARCHAR(1000));
        INSERT #gv SELECT d.CongViecId, SUM(d.Gio),
               (SELECT LEFT(STRING_AGG(z.NoiDung, N' · '), 1000) FROM (SELECT DISTINCT TOP 4 d2.NoiDung FROM #d d2 WHERE d2.CongViecId = d.CongViecId AND d2.NoiDung <> N'') z)
        FROM #d d GROUP BY d.CongViecId;

        DECLARE @Den14 DATE = DATEADD(DAY, 14, CASE WHEN @Den > @HomNay THEN @Den ELSE @HomNay END);
        SELECT @kq = (SELECT
            PhamVi = @Pv, DoiTuong = @DoiTuong, DuAnId = CAST(@DuAnId AS VARCHAR(36)), Tu = @Tu, Den = @Den, HomNay = @HomNay, NguoiLap = @TenMe,
            Tong = JSON_QUERY((SELECT
                    Gio = CAST(ISNULL((SELECT SUM(Gio) FROM #d), 0) AS DECIMAL(12,1)),
                    GioOT = CAST(ISNULL((SELECT SUM(Gio) FROM #d WHERE IsOT = 1), 0) AS DECIMAL(12,1)),
                    SoNgay = (SELECT COUNT(DISTINCT Ngay) FROM #d),
                    SoNguoi = (SELECT COUNT(DISTINCT NguoiTao) FROM #d),
                    SoViecCoGio = (SELECT COUNT(DISTINCT CongViecId) FROM #d),
                    Xong = (SELECT COUNT(*) FROM #v WHERE TrangThaiId IN (4, 6) AND NgayHT >= @Tu AND NgayHT <= @Den),
                    DangMo = (SELECT COUNT(*) FROM #v WHERE TrangThaiId <> 6),
                    QuaHan = (SELECT COUNT(*) FROM #v WHERE TrangThaiId NOT IN (4, 6) AND DenNgay < @HomNay),
                    SapDen = (SELECT COUNT(*) FROM #v WHERE TrangThaiId NOT IN (4, 6) AND DenNgay >= @HomNay AND DenNgay <= @Den14)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Xong = (SELECT TOP 80 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, v.NgayHT, Gio = CAST(g.Gio AS DECIMAL(12,1)),
                           ChoKiem = CAST(CASE WHEN v.TrangThaiId = 4 THEN 1 ELSE 0 END AS BIT)
                    FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId LEFT JOIN #gv g ON g.CongViecId = v.Id
                    OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                    WHERE v.TrangThaiId IN (4, 6) AND v.NgayHT >= @Tu AND v.NgayHT <= @Den
                    ORDER BY da.MaDuAn, v.NgayHT FOR JSON PATH, INCLUDE_NULL_VALUES),
            DangLam = (SELECT TOP 80 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Gio = CAST(g.Gio AS DECIMAL(12,1)), TienDo = CAST(v.TienDo AS DECIMAL(9,1)), Han = v.DenNgay, g.NoiDung,
                              TrangThai = st.TenGoi
                       FROM #v v JOIN #gv g ON g.CongViecId = v.Id LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                       LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC st ON st.Id = v.TrangThaiId
                       OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                       WHERE v.TrangThaiId NOT IN (4, 6)
                       ORDER BY g.Gio DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            QuaHan = (SELECT TOP 40 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Han = v.DenNgay, SoNgayTre = DATEDIFF(DAY, v.DenNgay, @HomNay), TienDo = CAST(v.TienDo AS DECIMAL(9,1))
                      FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                      OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                      WHERE v.TrangThaiId NOT IN (4, 6) AND v.DenNgay < @HomNay
                      ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
            SapDen = (SELECT TOP 40 Id = CAST(v.Id AS VARCHAR(36)), v.Ten, da.MaDuAn, Nguoi = n.HoTen, Han = v.DenNgay, TienDo = CAST(v.TienDo AS DECIMAL(9,1))
                      FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                      OUTER APPLY (SELECT TOP 1 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = v.NguoiId) n
                      WHERE v.TrangThaiId NOT IN (4, 6) AND v.DenNgay >= @HomNay AND v.DenNgay <= @Den14
                      ORDER BY v.DenNgay FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAn = (SELECT TOP 15 MaDuAn = ISNULL(da.MaDuAn, N'—'), TenDuAn = ISNULL(da.TenDuAn, N'(không thuộc dự án)'), Gio = CAST(SUM(d.Gio) AS DECIMAL(12,1)), SoViec = COUNT(DISTINCT d.CongViecId)
                    FROM #d d JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = d.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = v.DuAnId
                    GROUP BY da.MaDuAn, da.TenDuAn ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            Nguoi = JSON_QUERY(CASE WHEN @Pv = 'TOI' THEN NULL ELSE
                    (SELECT TOP 60 HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName),
                            Gio = CAST(SUM(d.Gio) AS DECIMAL(12,1)), SoNgay = COUNT(DISTINCT d.Ngay),
                            Xong = (SELECT COUNT(*) FROM #v v WHERE v.NguoiId = t.Id AND v.TrangThaiId IN (4, 6) AND v.NgayHT >= @Tu AND v.NgayHT <= @Den),
                            QuaHan = (SELECT COUNT(*) FROM #v v WHERE v.NguoiId = t.Id AND v.TrangThaiId NOT IN (4, 6) AND v.DenNgay < @HomNay)
                     FROM #d d JOIN dbo.TAIKHOAN t ON t.UserName = d.NguoiTao
                     GROUP BY t.Id, t.HoLot, t.Ten, t.UserName ORDER BY SUM(d.Gio) DESC FOR JSON PATH, INCLUDE_NULL_VALUES) END),
            DuAnTT = JSON_QUERY(CASE WHEN @Pv <> 'DUAN' THEN NULL ELSE (SELECT TOP 1 da.MaDuAn, da.TenDuAn,
                        ChuDauTu = (SELECT TOP 1 ISNULL(NULLIF(c.TenDayDu, N''), c.TenToChuc) FROM dbo.DM_CHUDAUTU c WHERE c.Id = da.ChuDauTuId),
                        BatDau = CAST(da.ThoiGianBatDau AS DATE), KetThuc = CAST(da.ThoiGianKetThuc AS DATE),
                        ChuTri = (SELECT TOP 1 ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = da.NguoiChuTriId)
                     FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) END),
            BaoCaoDuAn = JSON_QUERY(CASE WHEN @Pv <> 'DUAN' THEN NULL ELSE
                    (SELECT TOP 3 Id = CAST(b.Id AS VARCHAR(36)), b.Loai, b.TuNgay, b.DenNgay, NoiDung = LEFT(b.NoiDung, 800), KhoKhan = LEFT(b.KhoKhan, 500),
                            KeHoachTiep = LEFT(b.KeHoachTiep, 500), DeXuat = LEFT(b.DeXuat, 500), b.TienDo
                     FROM dbo.DUAN_BAOCAO_TIENDO b
                     WHERE b.DuAnId = @DuAnId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND ISNULL(b.DenNgay, b.TuNgay) >= DATEADD(DAY, -31, @Tu)
                     ORDER BY ISNULL(b.DenNgay, b.TuNgay) DESC FOR JSON PATH, INCLUDE_NULL_VALUES) END)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ======================= BẢN SOẠN ======================= */
    DECLARE @s TABLE (Id BIGINT, UserId UNIQUEIDENTIFIER, TrangThai TINYINT, PhienBan INT, DuAnId UNIQUEIDENTIFIER, TieuDe NVARCHAR(300), TuNgay DATE, DenNgay DATE, LaNhan BIT);
    IF @Id IS NOT NULL
        INSERT @s SELECT s.Id, s.UserId, s.TrangThai, s.PhienBan, s.DuAnId, s.TieuDe, s.TuNgay, s.DenNgay,
                         CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id AND n.UserId = @TkMe) THEN 1 ELSE 0 END AS BIT)
        FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id AND s.IsDeleted = 0;
    DECLARE @LaChu BIT = CASE WHEN EXISTS (SELECT 1 FROM @s WHERE UserId = @TkMe) THEN 1 ELSE 0 END;

    IF @iLenh = 'sbc-tao'
    BEGIN
        IF @Q & 2 = 0 THROW 53120, N'Bạn chưa có quyền Thêm ở «Soạn báo cáo bằng AI».', 1;
        DECLARE @tTieuDe NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300))), N'');
        IF @tTieuDe IS NULL THROW 53121, N'Chưa có tiêu đề báo cáo.', 1;
        DECLARE @tPv VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.PhamVi'), 'TOI');
        IF @tPv NOT IN ('TOI', 'NHOM', 'DUAN') SET @tPv = 'TOI';
        DECLARE @tDa UNIQUEIDENTIFIER = CASE WHEN @tPv = 'DUAN' THEN TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER) END;
        DECLARE @tId BIGINT, @tAi NVARCHAR(30) = LEFT(JSON_VALUE(@iJson, '$.Ai'), 30);
        BEGIN TRAN;
        INSERT dbo.VB_BAOCAO_SOAN (MauId, TieuDe, PhamVi, DoiTuong, DuAnId, TuNgay, DenNgay, DuLieu, NoiDung, ThietLap, Ai, UserId, NguoiTao)
        VALUES ((SELECT Id FROM dbo.VB_MAU_BAOCAO WHERE Id = TRY_CAST(JSON_VALUE(@iJson, '$.MauId') AS INT)), @tTieuDe, @tPv,
                LEFT(JSON_VALUE(@iJson, '$.DoiTuong'), 300), @tDa, TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE),
                JSON_QUERY(@iJson, '$.DuLieu'), JSON_VALUE(@iJson, '$.NoiDung'), JSON_QUERY(@iJson, '$.ThietLap'), @tAi, @TkMe, @u);
        SET @tId = SCOPE_IDENTITY();
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, 1, CASE WHEN ISNULL(@tAi, '') IN ('', 'SQL') THEN 'TAO' ELSE 'AI' END, TieuDe, NoiDung, ThietLap,
               CASE WHEN ISNULL(@tAi, '') IN ('', 'SQL') THEN N'Bản nháp từ số liệu' ELSE N'AI soạn (' + @tAi + N')' END, @u
        FROM dbo.VB_BAOCAO_SOAN WHERE Id = @tId;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, Id = @tId, PhienBan = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-ds'
    BEGIN
        DECLARE @dQ NVARCHAR(200) = N'%' + LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.Q'), N''))) + N'%';
        SELECT @kq = (SELECT
            Cua = (SELECT TOP 200 s.Id, s.TieuDe, s.PhamVi, s.DoiTuong, s.TuNgay, s.DenNgay, s.TrangThai, s.PhienBan, s.NgayTao, s.NgaySua, s.NgayPhatHanh, s.Ai,
                          Mau = (SELECT Ten FROM dbo.VB_MAU_BAOCAO WHERE Id = s.MauId),
                          SoNhan = (SELECT COUNT(*) FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id),
                          DaXem = (SELECT COUNT(*) FROM dbo.VB_BAOCAO_SOAN_NHAN n WHERE n.SoanId = s.Id AND n.NgayXem IS NOT NULL)
                   FROM dbo.VB_BAOCAO_SOAN s
                   WHERE s.UserId = @TkMe AND s.IsDeleted = 0 AND (s.TieuDe LIKE @dQ COLLATE Latin1_General_CI_AI OR ISNULL(s.DoiTuong, N'') LIKE @dQ COLLATE Latin1_General_CI_AI)
                   ORDER BY ISNULL(s.NgaySua, s.NgayTao) DESC FOR JSON PATH, INCLUDE_NULL_VALUES),
            GuiToi = (SELECT TOP 200 s.Id, s.TieuDe, s.PhamVi, s.DoiTuong, s.TuNgay, s.DenNgay, s.NgayPhatHanh, n.NgayXem,
                             NguoiLap = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName)
                      FROM dbo.VB_BAOCAO_SOAN_NHAN n JOIN dbo.VB_BAOCAO_SOAN s ON s.Id = n.SoanId AND s.IsDeleted = 0
                      LEFT JOIN dbo.TAIKHOAN t ON t.Id = s.UserId
                      WHERE n.UserId = @TkMe AND (s.TieuDe LIKE @dQ COLLATE Latin1_General_CI_AI OR ISNULL(s.DoiTuong, N'') LIKE @dQ COLLATE Latin1_General_CI_AI)
                      ORDER BY n.NgayGui DESC FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM @s) THROW 53122, N'Không tìm thấy bản báo cáo.', 1;
    IF @LaChu = 0 AND NOT (@iLenh IN ('sbc-ct', 'sbc-ls', 'sbc-ls-ct') AND EXISTS (SELECT 1 FROM @s WHERE LaNhan = 1))
        THROW 53123, N'Bản báo cáo này không phải của bạn.', 1;

    IF @iLenh = 'sbc-ct'
    BEGIN
        IF @LaChu = 0 UPDATE dbo.VB_BAOCAO_SOAN_NHAN SET NgayXem = GETDATE() WHERE SoanId = @Id AND UserId = @TkMe AND NgayXem IS NULL;
        SELECT @kq = (SELECT s.Id, s.MauId, s.TieuDe, s.PhamVi, s.DoiTuong, DuAnId = CAST(s.DuAnId AS VARCHAR(36)), s.TuNgay, s.DenNgay,
                             DuLieu = JSON_QUERY(CASE WHEN @LaChu = 1 THEN s.DuLieu END), s.NoiDung, ThietLap = JSON_QUERY(s.ThietLap), s.Ai, s.PhienBan, s.TrangThai,
                             s.NgayTao, s.NgaySua, s.NgayPhatHanh, LaChu = @LaChu,
                             Mau = JSON_QUERY((SELECT m.Id, m.Ma, m.Ten, m.KyHieu, CauTruc = JSON_QUERY(m.CauTruc), m.HuongDanAi FROM dbo.VB_MAU_BAOCAO m WHERE m.Id = s.MauId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                             NguoiLap = (SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.Id = s.UserId),
                             Nhan = (SELECT t.UserName, HoTen = ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName), n.NgayGui, n.NgayXem
                                     FROM dbo.VB_BAOCAO_SOAN_NHAN n JOIN dbo.TAIKHOAN t ON t.Id = n.UserId WHERE n.SoanId = s.Id ORDER BY n.NgayGui FOR JSON PATH, INCLUDE_NULL_VALUES)
                      FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-ls'
    BEGIN
        SELECT @kq = (SELECT l.Id, l.PhienBan, l.ThaoTac, l.GhiChu, l.Ngay, l.TieuDe,
                             Nguoi = ISNULL((SELECT ISNULL(NULLIF(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N''), t.UserName) FROM dbo.TAIKHOAN t WHERE t.UserName = l.Nguoi), l.Nguoi),
                             DoDai = LEN(ISNULL(l.NoiDung, N''))
                      FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.SoanId = @Id ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'sbc-ls-ct'
    BEGIN
        DECLARE @lsId BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT);
        SELECT @kq = (SELECT l.Id, l.PhienBan, l.ThaoTac, l.TieuDe, l.NoiDung, ThietLap = JSON_QUERY(l.ThietLap), l.Ngay
                      FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.Id = @lsId AND l.SoanId = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        IF @kq IS NULL THROW 53124, N'Không tìm thấy phiên bản.', 1;
        SELECT @kq; RETURN;
    END

    /* các lệnh ghi dưới đây: chỉ người lập, bản còn nháp */
    IF @LaChu = 0 THROW 53123, N'Bản báo cáo này không phải của bạn.', 1;
    IF EXISTS (SELECT 1 FROM @s WHERE TrangThai = 1) AND @iLenh <> 'sbc-phathanh'
        THROW 53125, N'Báo cáo đã phát hành — không sửa / xoá được. Muốn sửa: «Tạo bản mới từ bản này».', 1;

    IF @iLenh IN ('sbc-luu', 'sbc-phuchoi')
    BEGIN
        IF @Q & 4 = 0 THROW 53126, N'Bạn chưa có quyền Sửa ở «Soạn báo cáo bằng AI».', 1;
        DECLARE @lTieuDe NVARCHAR(300), @lNoiDung NVARCHAR(MAX), @lTl NVARCHAR(MAX), @lThao VARCHAR(12), @lGhi NVARCHAR(500);
        IF @iLenh = 'sbc-phuchoi'
        BEGIN
            SELECT @lTieuDe = l.TieuDe, @lNoiDung = l.NoiDung, @lTl = l.ThietLap, @lThao = 'PHUCHOI', @lGhi = N'Phục hồi phiên bản ' + CAST(l.PhienBan AS NVARCHAR(10))
            FROM dbo.VB_BAOCAO_SOAN_LS l WHERE l.Id = TRY_CAST(JSON_VALUE(@iJson, '$.LsId') AS BIGINT) AND l.SoanId = @Id;
            IF @lThao IS NULL THROW 53124, N'Không tìm thấy phiên bản.', 1;
        END
        ELSE
            SELECT @lTieuDe = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.TieuDe'), 300))), N''), @lNoiDung = JSON_VALUE(@iJson, '$.NoiDung'),
                   @lTl = JSON_QUERY(@iJson, '$.ThietLap'), @lThao = CASE WHEN JSON_VALUE(@iJson, '$.ThaoTac') = 'AI' THEN 'AI' ELSE 'LUU' END,
                   @lGhi = LEFT(JSON_VALUE(@iJson, '$.GhiChu'), 500);
        /* không đổi gì thì không tạo phiên bản mới */
        IF EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND TieuDe = ISNULL(@lTieuDe, TieuDe)
                   AND ISNULL(NoiDung, N'') = ISNULL(@lNoiDung, N'') AND ISNULL(ThietLap, N'') = ISNULL(@lTl, ISNULL(ThietLap, N'')))
        BEGIN
            SELECT @kq = (SELECT Ok = 1, Id = @Id, PhienBan = (SELECT PhienBan FROM @s), KhongDoi = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
        END
        BEGIN TRAN;
        UPDATE dbo.VB_BAOCAO_SOAN SET TieuDe = ISNULL(@lTieuDe, TieuDe), NoiDung = @lNoiDung, ThietLap = ISNULL(@lTl, ThietLap),
               Ai = CASE WHEN @lThao = 'AI' THEN ISNULL(LEFT(JSON_VALUE(@iJson, '$.Ai'), 30), Ai) ELSE Ai END,
               PhienBan = PhienBan + 1, NgaySua = GETDATE()
        WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, PhienBan, @lThao, TieuDe, NoiDung, ThietLap, @lGhi, @u FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, Id = @Id, PhienBan = (SELECT PhienBan FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-xoa'
    BEGIN
        IF @Q & 8 = 0 THROW 53127, N'Bạn chưa có quyền Xoá ở «Soạn báo cáo bằng AI».', 1;
        BEGIN TRAN;
        UPDATE dbo.VB_BAOCAO_SOAN SET IsDeleted = 1, NgaySua = GETDATE() WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, GhiChu, Nguoi) SELECT Id, PhienBan, 'XOA', N'Xoá bản nháp (phục hồi: IsDeleted = 0)', @u FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        COMMIT;
        SELECT @kq = (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    IF @iLenh = 'sbc-phathanh'
    BEGIN
        IF @Q & 4 = 0 THROW 53126, N'Bạn chưa có quyền Sửa ở «Soạn báo cáo bằng AI».', 1;
        /* người nhận: danh sách UserName; thêm người khi đã phát hành vẫn được (gửi bổ sung) */
        DECLARE @nhan TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @nhan SELECT DISTINCT t.Id FROM OPENJSON(@iJson, '$.NguoiNhan') j JOIN dbo.TAIKHOAN t ON t.UserName = j.[value]
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @TkMe;
        DECLARE @ganDa BIT = CASE WHEN JSON_VALUE(@iJson, '$.GanDuAn') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @sDa UNIQUEIDENTIFIER = (SELECT DuAnId FROM @s);
        IF @ganDa = 1 AND @sDa IS NULL SET @ganDa = 0;
        IF @ganDa = 1 AND EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND BaoCaoDuAnId IS NOT NULL) SET @ganDa = 0;
        IF NOT EXISTS (SELECT 1 FROM @nhan) AND @ganDa = 0 AND EXISTS (SELECT 1 FROM @s WHERE TrangThai = 1)
            THROW 53128, N'Chọn người nhận mới để gửi bổ sung.', 1;
        IF NOT EXISTS (SELECT 1 FROM @nhan) AND @ganDa = 0
            THROW 53129, N'Chọn ít nhất một người nhận (hoặc gắn vào báo cáo dự án).', 1;
        IF EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id AND LEN(ISNULL(NoiDung, N'')) < 20)
            THROW 53130, N'Nội dung báo cáo trống — soạn và lưu trước khi phát hành.', 1;
        DECLARE @loiNhan NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LoiNhan'), 500))), N'');
        DECLARE @sTieu NVARCHAR(300) = (SELECT TieuDe FROM @s), @bcId UNIQUEIDENTIFIER = NULL;
        BEGIN TRAN;
        IF @ganDa = 1
        BEGIN
            /* gắn vào «Báo cáo dự án» (DUAN_BAOCAO_TIENDO) — chỉ chữ thuần + link về bản soạn; không đổi báo cáo đã có */
            SET @bcId = NEWID();
            INSERT dbo.DUAN_BAOCAO_TIENDO (Id, DuAnId, LeaderId, TuNgay, DenNgay, NoiDung, NgayTao, NguoiTao, IsDeleted, Loai, TrangThai)
            SELECT @bcId, s.DuAnId, @TkMe, s.TuNgay, s.DenNgay,
                   LEFT(s.TieuDe + NCHAR(10) + LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                        dbo.fn_VB_BoTheHtml(s.NoiDung), N'&nbsp;', N' '), N'&amp;', N'&'), N'&lt;', N'<'), N'&gt;', N'>'), N'&quot;', N'"'), N'&#39;', N'''')))
                        + NCHAR(10) + N'[Soạn bằng AI · /XuLyCongViec/SoanBaoCao?id=' + CAST(s.Id AS NVARCHAR(20)) + N']', 4000),
                   GETDATE(), @u, 0, CASE WHEN DATEDIFF(DAY, s.TuNgay, s.DenNgay) BETWEEN 5 AND 7 THEN 'TUAN' ELSE 'DOTXUAT' END, 1
            FROM dbo.VB_BAOCAO_SOAN s WHERE s.Id = @Id;
        END
        UPDATE dbo.VB_BAOCAO_SOAN SET TrangThai = 1, NgayPhatHanh = ISNULL(NgayPhatHanh, GETDATE()), BaoCaoDuAnId = ISNULL(BaoCaoDuAnId, @bcId), NgaySua = GETDATE()
        WHERE Id = @Id;
        INSERT dbo.VB_BAOCAO_SOAN_NHAN (SoanId, UserId) SELECT @Id, n.UserId FROM @nhan n
        WHERE NOT EXISTS (SELECT 1 FROM dbo.VB_BAOCAO_SOAN_NHAN x WHERE x.SoanId = @Id AND x.UserId = n.UserId);
        INSERT dbo.VB_BAOCAO_SOAN_LS (SoanId, PhienBan, ThaoTac, TieuDe, NoiDung, ThietLap, GhiChu, Nguoi)
        SELECT Id, PhienBan, 'PHATHANH', TieuDe, NoiDung, ThietLap,
               LEFT(N'Phát hành tới ' + CAST((SELECT COUNT(*) FROM @nhan) AS NVARCHAR(10)) + N' người'
                    + CASE WHEN @bcId IS NOT NULL THEN N' + gắn báo cáo dự án' ELSE N'' END + ISNULL(N' · ' + @loiNhan, N''), 500), @u
        FROM dbo.VB_BAOCAO_SOAN WHERE Id = @Id;
        IF EXISTS (SELECT 1 FROM @nhan)
        BEGIN
            CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
            INSERT #NhacGui SELECT n.UserId, LEFT(@TenMe + N' gửi báo cáo: ' + @sTieu, 500),
                   ISNULL(@loiNhan, N'Bấm để xem báo cáo, tải Word / PDF.'),
                   N'/XuLyCongViec/SoanBaoCao?id=' + CAST(@Id AS NVARCHAR(20)), 'info', N'vb-sbc-' + CAST(@Id AS NVARCHAR(20)) + N'-' + CAST(n.UserId AS NVARCHAR(36))
            FROM @nhan n;
            DECLARE @sc TABLE (n INT);
            INSERT @sc EXEC dbo.sp_HT_Nhac_Gui N'vb-sbc', N'NHAC';
        END
        COMMIT;
        SELECT @kq = (SELECT Ok = 1, SoNhan = (SELECT COUNT(*) FROM @nhan), GanDuAn = CAST(CASE WHEN @bcId IS NULL THEN 0 ELSE 1 END AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END
END

GO

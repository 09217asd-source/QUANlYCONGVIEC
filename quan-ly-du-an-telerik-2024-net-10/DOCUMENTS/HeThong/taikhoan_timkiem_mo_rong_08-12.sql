-- =============================================
-- Mở rộng tìm kiếm danh sách tài khoản (08/12/2026)
-- Chủ dự án: tìm nhanh tài khoản theo username + mã NV (và tiện cả SĐT / email / chức vụ).
-- Giữ NGUYÊN toàn bộ SP sp_TaiKhoan_GetListPaging, CHỈ:
--   (1) LEFT JOIN THONGTINNHANSU NS ON TK.NhanSuId = NS.Id  -> lấy MaNhanSu để tìm
--   (2) bổ sung các điều kiện OR trong khối @iTextSearch
-- Trước: chỉ tìm UserName + họ tên (HoLot+Ten). Sau: + MaNV, MaNhanSu, SoDienThoai, Email, TenChucVu.
-- CREATE OR ALTER, idempotent. Chạy DEV trước -> kiểm -> PROD (khi chủ dự án duyệt) -> so md5 OBJECT_DEFINITION.
-- Đã chạy DEV: ______   | Đã chạy PROD: ______
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_TaiKhoan_GetListPaging]
	@iPhongBanId	UNIQUEIDENTIFIER = 0x0,
	@iTextSearch NVARCHAR(4000),
	@iTrangThai NVARCHAR(31),
	@iPageIndex INT,
	@iRowsPerPage INT,
	@oTotalRow BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;

    -- 08/12/2026: ngưỡng khoá do đăng nhập sai (SYS_SERCURITYCONFIG.Login_TimeFail), mặc định 5 nếu chưa cấu hình
    DECLARE @nguongSai INT = (SELECT TOP 1 Login_TimeFail FROM dbo.SYS_SERCURITYCONFIG);
    SET @nguongSai = ISNULL(NULLIF(@nguongSai, 0), 5);

    SELECT
        TK.Id,
        TK.UserName,
        TK.VaiTroId,
        TK.SoDienThoai,
	    TK.Email,
        TK.HoLot,
        TK.Ten,
        TK.NgaySinh,
        TK.GioiTinh,
	    TK.AnhDaiDien,
        TK.NgaySua,
        TK.NgayTao,

	    VT.TenGoi AS VaiTro,
	    ISNULL(DV.TenGoi + ' ' + DV.NguoiLienHe, DV.TenGoi) AS DonVi,
	    ISNULL(NQL.HoLot + ' '+ NQL.Ten , NQL.Ten) AS NguoiQuanLy,
	    PB.TenGoi AS PhongBan,

	    TK.TinhId,
	    TK.HuyenId,
	    TK.XaId,

	    LTK.TenGoi AS LoaiTaiKhoan,
	    CV.TenChucVu AS TenChucVu,
	    TK.IsActived,
	    TKLCV.TenGoi as LoaiCongViec,

        -- ✅ CỘT MỚI
        ISNULL(UQ.SoLuongUQ, 0) AS isUQ,

        -- 08/12/2026: số lần đăng nhập sai + cờ "khoá do đăng nhập sai" (để FE làm nổi, admin reset = mở khoá)
        ISNULL(TK.CountLoginFail, 0) AS CountLoginFail,
        CASE WHEN ISNULL(TK.IsActived, 0) = 0 AND ISNULL(TK.CountLoginFail, 0) >= @nguongSai THEN 1 ELSE 0 END AS KhoaDangNhapSai

	INTO #TEMP
	FROM TAIKHOAN TK

		 INNER JOIN VAITRO VT
            ON TK.VaiTroId = VT.Id AND VT.IsDeleted = 0

		 LEFT JOIN DM_DONVI DV
            ON TK.DonViId = DV.Id AND DV.IsDeleted = 0

		 LEFT JOIN dbo.DM_PHONGBAN PB
            ON TK.PhongBanId = PB.Id AND PB.IsDeleted = 0

		 LEFT JOIN (
                SELECT
                    lcv.Id as LoaiCongViecId,
                    lcv.TenGoi,
                    tklcv.TaiKhoanId
                FROM dbo.DM_LOAICONGVIEC lcv
                LEFT JOIN dbo.TAIKHOAN_LOAICONGVIEC tklcv
                    ON lcv.Id = tklcv.LoaiCongViecId
         ) TKLCV
            ON TK.Id = TKLCV.TaiKhoanId

		 LEFT JOIN dbo.TAIKHOAN NQL
            ON TK.NguoiQuanLyId = NQL.Id AND NQL.IsDeleted = 0

		 LEFT JOIN DM_LOAITAIKHOAN LTK
            ON TK.LoaiTaiKhoanId = LTK.Id AND LTK.IsDeleted = 0

		 LEFT JOIN DM_CHUCVU CV
            ON TK.ChucVuID = CV.Id AND CV.IsDeleted = 0

        -- ✅ 08/12/2026: lấy Mã nhân sự của hồ sơ gắn với tài khoản (để tìm theo mã NV)
         LEFT JOIN dbo.THONGTINNHANSU NS
            ON TK.NhanSuId = NS.Id

        -- ✅ ĐOẠN QUAN TRỌNG (tính isUQ)
        OUTER APPLY (
            SELECT COUNT(*) AS SoLuongUQ
            FROM TAIKHOAN_NGUOIQUANLY UQ
            WHERE UQ.TaiKhoanId = TK.Id
              AND ISNULL(UQ.IsDeleted,0) = 0
        ) UQ

	WHERE TK.IsDeleted = 0

			AND
			(
				@iTextSearch IS NULL OR @iTextSearch = N''
				-- 08/12/2026: tìm CHUNG mọi thông tin (TAIKHOAN + hồ sơ nhân sự THONGTINNHANSU qua TK.NhanSuId),
				-- KHÔNG PHÂN BIỆT DẤU + hoa/thường + đ↔d nhờ COLLATE Latin1_General_CI_AI
				OR CONCAT(
						TK.UserName, N' ', TK.HoLot, N' ', TK.Ten, N' ', TK.MaNV, N' ',
						TK.SoDienThoai, N' ', TK.Email, N' ', CV.TenChucVu, N' ',
						NS.MaNhanSu, N' ', NS.CCCD, N' ', NS.HoTen, N' ', NS.TenGoiKhac, N' ',
						NS.SoDienThoai, N' ', NS.Email, N' ', NS.MaSoThueCaNhan, N' ', NS.MaSoBHXH, N' ', NS.SoTaiKhoan
					) COLLATE Latin1_General_CI_AI LIKE N'%' + @iTextSearch + N'%' COLLATE Latin1_General_CI_AI
			)

			AND
			(
				@iTrangThai IS NULL OR @iTrangThai='' OR
				@iTrangThai = (CASE WHEN ISNULL(TK.IsActived,0)=0 THEN '0' ELSE '1' END)
			)

			AND
            (ISNULL(@iPhongBanId, 0x0) = 0x0 OR TK.PhongBanId = @iPhongBanId)

	-- Tổng số dòng
	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP)

	-- Paging
	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC
	OFFSET @iPageIndex * @iRowsPerPage  ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY

END

/* =====================================================================================================
   PHÂN CẤP QUYỀN THEO DỰ ÁN — Kế hoạch chi phí · Chi phí dự án · Ghi nhận chi phí thực tế (12/12/2026)
   Chủ dự án: «phân cấp quyền thao tác giống Phân công dự án», «tương tự cho ChiPhiDuAn; GhiNhanChiPhiThucTeDuAn»,
   «giống như phân quyền các chức năng khác, do admin chủ động phân quyền được».
   Đề xuất đã duyệt: DOCUMENTS/TaiChinh/DeXuat_PhanCap_ChiPhiDuAn_12-12.md

   · Chức năng mới trong bảng phân quyền chuẩn: SYS_MENU 'chiphiduan_moiduancontroller' «Chi phí dự án · Xem mọi dự án»
     (không hiện menu, chỉ cột Xem). Có Xem → thấy / thao tác MỌI dự án theo quyền màn của mình (như trước).
     Không có → chỉ dự án mình CHỦ TRÌ hoặc QUẢN LÝ CHẤM CÔNG đúng dự án (CL_CHAMNHANH_QUANLY.DuAnId, không tính dòng «mọi dự án»).
     Admin bật / tắt ở Phân quyền vai trò / nhóm / từng người như mọi chức năng. Tắt hẳn phân cấp: đặt IsActived = 0 dòng SYS_MENU này.
   · Cấp sẵn Xem cho vai trò / nhóm đang có quyền 3 màn TRỪ nhóm Dự án (Điều phối / Thực hiện / xem) và vai trò cá nhân,
     để kế toán, tài chính, ban giám đốc, quản trị… giữ nguyên phạm vi mọi dự án.
   · NGUYÊN TẮC (chủ dự án 12/12): MỌI QUYỀN DO ADMIN PHÂN CÔNG — thao tác Xem / Thêm / Sửa / Xoá / Duyệt vẫn theo quyền màn admin cấp
     (vai trò / nhóm / từng người); phân cấp chỉ THU HẸP PHẠM VI dự án, không tự cấp / cấm thao tác nào (BE/Helper/ChiPhiPhanCap.cs).
     Ngoại lệ sẵn có (chủ trì toàn quyền dự án mình — ChuTriQuyen, «Dự án của tôi» — DaCuaToiQuyen) giữ nguyên, chưa đổi.
     Cột Muc (2 chủ trì / quản lý chấm công quyền &2, 1 chỉ xem) chỉ để tham khảo, BE không dùng để cấp quyền.
   · Hàm: fn_DUAN_CHIPHI_MoiDuAn · fn_DUAN_CHIPHI_CuaToi · fn_DUAN_CHIPHI_DsCuaToi · fn_DUAN_CHIPHI_DuAnCua; SP sp_DUAN_CHIPHI_PhanCap (BE gọi).
   · 2 SP danh sách lọc theo SESSION_CONTEXT('UserId'): sp_DUAN_KEHOACH_CHIPHI_GetListPaging, sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetListPaging
     (bản trước DEV = PROD md5 62D55057 / 084D3014 — lưu ở _saoluu_chiphi_phancap_truoc_12-12.sql).
   Idempotent. Phục hồi: khối cuối tệp + chạy lại tệp sao lưu.
   ĐÃ CHẠY: DEV 12/12 ✓ · PROD 12/12 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD 7/7)
   ===================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CHIPHI_MoiDuAn (@u NVARCHAR(100))
RETURNS BIT
AS
BEGIN
    /* 1 = thấy mọi dự án (theo quyền màn): ceo / admin, có Xem chức năng 'chiphiduan_moiduancontroller',
       hoặc chức năng đó chưa có / đã tắt (phân cấp không áp dụng). */
    DECLARE @t NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@u, N'')));
    IF @t = N'' RETURN 1;
    IF LOWER(@t) = N'admin' OR dbo.fn_HT_LaCeo(@t) = 1 RETURN 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_moiduancontroller' AND IsActived = 1) RETURN 1;
    RETURN CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@t, 'chiphiduan_moiduancontroller') & 1 = 1 THEN 1 ELSE 0 END;
END
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CHIPHI_DsCuaToi (@u NVARCHAR(100))
RETURNS TABLE
AS
RETURN
    /* Dự án «của tôi» ở 3 màn chi phí (phạm vi). Muc chỉ tham khảo: 2 chủ trì / QL chấm công quyền &2, 1 chỉ xem. Một dự án có thể ra nhiều dòng. */
    SELECT d.Id AS DuAnId, CAST(2 AS TINYINT) AS Muc, CAST('CHUTRI' AS VARCHAR(10)) AS Nguon
    FROM dbo.DUAN_QUANLYDUAN d
    JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
    WHERE t.UserName = @u AND ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(t.IsDeleted, 0) = 0
    UNION ALL
    SELECT q.DuAnId, CAST(CASE WHEN q.Quyen & 2 = 2 THEN 2 ELSE 1 END AS TINYINT), CAST('CHAMCONG' AS VARCHAR(10))
    FROM dbo.CL_CHAMNHANH_QUANLY q
    JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId
    WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
      AND q.DuAnId IS NOT NULL AND q.TrangThai = 1
      AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, CAST(GETDATE() AS DATE)) = 1);
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CHIPHI_CuaToi (@u NVARCHAR(100), @DuAnId UNIQUEIDENTIFIER)
RETURNS TINYINT
AS
BEGIN
    /* 0 không · 1 xem · 2 xem + lập / sửa — riêng phần «dự án của tôi» (không tính quyền màn). ceo / admin = 2. */
    IF @DuAnId IS NULL OR @DuAnId = '00000000-0000-0000-0000-000000000000' OR LTRIM(RTRIM(ISNULL(@u, N''))) = N'' RETURN 0;
    IF LOWER(@u) = N'admin' OR dbo.fn_HT_LaCeo(@u) = 1 RETURN 2;
    RETURN ISNULL((SELECT MAX(Muc) FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(@u) WHERE DuAnId = @DuAnId), 0);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CHIPHI_DuAnCua (@Id UNIQUEIDENTIFIER)
RETURNS UNIQUEIDENTIFIER
AS
BEGIN
    /* Id trong lệnh của 3 màn → dự án: Id dự án, kế hoạch, dòng kế hoạch, khoản ghi nhận, khoản tự chi. */
    IF @Id IS NULL OR @Id = '00000000-0000-0000-0000-000000000000' RETURN NULL;
    RETURN COALESCE(
        (SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE Id = @Id),
        (SELECT TOP 1 DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI WHERE Id = @Id),
        (SELECT TOP 1 kh.DuAnId FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = c.KeHoachId WHERE c.Id = @Id),
        (SELECT TOP 1 kh.DuAnId FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI g JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = g.KeHoachId WHERE g.Id = @Id),
        (SELECT TOP 1 DuAnId FROM dbo.DUAN_CHIPHI_TUCHI WHERE Id = @Id));
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CHIPHI_PhanCap
    @iLenh  VARCHAR(20),          -- 'ds' | 'kiemtra'
    @iNguoi NVARCHAR(100),
    @iJson  NVARCHAR(MAX) = NULL  -- kiemtra: mảng Id (dự án hoặc bản ghi con)
AS
BEGIN
    /* CHỈ ĐỌC. Trả một dòng JSON.
       ds      → {"MoiDuAn":0|1,"DuAn":[{"DuAnId":"…","Muc":2,"Nguon":"CHUTRI"}]}
       kiemtra → {"MoiDuAn":0|1,"Muc":0|1|2,"DuAnId":"…"|null,"SoDuAn":n}  (Muc = thấp nhất trong các Id; Id không ra dự án → 0) */
    SET NOCOUNT ON;
    DECLARE @moi BIT = dbo.fn_DUAN_CHIPHI_MoiDuAn(@iNguoi);
    IF @iLenh = 'ds'
    BEGIN
        SELECT (SELECT @moi AS MoiDuAn,
                       JSON_QUERY(ISNULL((SELECT x.DuAnId, MAX(x.Muc) AS Muc, MIN(x.Nguon) AS Nguon
                                          FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(@iNguoi) x GROUP BY x.DuAnId FOR JSON PATH), '[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Kq;
        RETURN;
    END
    IF @iLenh = 'kiemtra'
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER);
        INSERT @ids (Id) SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(ISNULL(@iJson, '[]'));
        DELETE @ids WHERE Id IS NULL;
        UPDATE @ids SET DuAnId = dbo.fn_DUAN_CHIPHI_DuAnCua(Id);
        DECLARE @muc TINYINT = NULL, @n INT = (SELECT COUNT(DISTINCT DuAnId) FROM @ids WHERE DuAnId IS NOT NULL);
        IF EXISTS (SELECT 1 FROM @ids)
            SELECT @muc = MIN(CASE WHEN DuAnId IS NULL THEN 0 ELSE dbo.fn_DUAN_CHIPHI_CuaToi(@iNguoi, DuAnId) END) FROM @ids;
        SELECT (SELECT @moi AS MoiDuAn, @muc AS Muc, @n AS SoDuAn,
                       CASE WHEN @n = 1 THEN (SELECT TOP 1 DuAnId FROM @ids WHERE DuAnId IS NOT NULL) END AS DuAnId
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Kq;
        RETURN;
    END
    ;THROW 51900, N'Lệnh phân cấp chi phí không hợp lệ.', 1;
END
GO
/* ---- Chức năng + quyền mặc định ---- */
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_moiduancontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT 'chiphiduan_moiduancontroller', 'chiphiduan', 'moiduan', N'Chi phí dự án · Xem mọi dự án', g.NhomQuyenId, 9, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'kehoachchiphicontroller';
PRINT N'Thêm chức năng: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, 'chiphiduan_moiduancontroller', 1, 0, 0, 0, 0, 0
FROM dbo.VAITRO v
WHERE EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = v.Id AND p.IsXem = 1
                AND p.ControllerName IN ('kehoachchiphicontroller', 'chiphiduancontroller', 'ghinhanchiphithucteduancontroller'))
  AND v.TenGoi NOT LIKE N'Nhóm · Dự án%'
  AND v.TenGoi NOT IN (N'Cá nhân (tối giản)', N'Nhân viên (cơ bản)')
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = 'chiphiduan_moiduancontroller')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = 'chiphiduan_moiduancontroller');
PRINT N'Cấp Xem mọi dự án: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO
/* ---- PHỤC HỒI ----
   Tắt nhanh (không xoá gì): UPDATE dbo.SYS_MENU SET IsActived = 0 WHERE ControllerName = 'chiphiduan_moiduancontroller';
   Gỡ hẳn: chạy _saoluu_chiphi_phancap_truoc_12-12.sql (2 SP danh sách bản trước) rồi
   DELETE dbo.PHANQUYEN WHERE ControllerName = 'chiphiduan_moiduancontroller';
   DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chiphiduan_moiduancontroller';  -- nếu admin đã cấp riêng
   DELETE dbo.SYS_MENU WHERE ControllerName = 'chiphiduan_moiduancontroller';
   DROP PROCEDURE dbo.sp_DUAN_CHIPHI_PhanCap; DROP FUNCTION dbo.fn_DUAN_CHIPHI_CuaToi, dbo.fn_DUAN_CHIPHI_DuAnCua, dbo.fn_DUAN_CHIPHI_MoiDuAn, dbo.fn_DUAN_CHIPHI_DsCuaToi;
*/
/* 07/12/2026 — KẾ HOẠCH CHI PHÍ: số «Đã chi thực tế» MỘT NGUỒN cho danh sách /KeHoachChiPhi/Index và popup Xem / Sửa.
   Chủ dự án: «kiểm tra số liệu theo danh sách với kiểm tra số liệu chi tiết không khớp với nhau».
   Trước: danh sách «Đã chi thực tế» = chỉ khoản ghi nhận gắn KeHoachId (GHINHAN, TrangThaiId 1) → PROD 26.clsh.bhh 0 đ trong khi đã chi 111,2 tr (tự chi);
          popup «Đã chi» = tiền công chấm công tháng đã chi trả → mỗi nơi một số.
   Sau: cả hai = fn_DUAN_ChiPhiThucTe (TinhVao = 1, 01/01/2025 → hôm nay, bỏ khoản dự kiến) — cùng nguồn Lãi lỗ / Điều hành / Chi phí dự án (chiphi-nguon-chung).
     (1) sp_DUAN_KEHOACH_CHIPHI_GetListPaging: TongChiPhiThucTe = đã chi một nguồn; ChiPhiTrienKhai = tổng dòng kế hoạch (popup tính từ dòng), không dòng → số lưu.
         Cột trả về KHÔNG đổi (BE không phải deploy).
     (2) sp_DUAN_KHCP_DuTru 'TIENDO': thêm khoá JSON ChiPhi {DaChi, DuKien, Nguon[]} (các khoá cũ giữ nguyên).
   Chỉ thay SP (CREATE OR ALTER), không ghi dữ liệu. Bản trước (DEV = PROD, md5 06A07845… / 1FAE303C…): DOCUMENTS/TaiChinh/_saoluu_khcp_ds_thucte_truoc_07-12.sql
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 */
-- =============================================
-- Author:		nhidh
-- Create date: 28-10-2026
-- Description:	Lấy danh sách kế hoạch chi phí dự án phân trang (mỗi dự án lấy phiên bản mới nhất)

-- Author:		nhidh
-- Create date: 11-11-2026
-- Description:	Thêm các trường như mã CĐT, ngày bắt đầu và CP thực tế
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_KEHOACH_CHIPHI_GetListPaging]
	-- Add the parameters for the stored procedure here
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iTrangThaiId		INT = NULL,
	@iPageIndex			INT = 0,
	@iRowsPerPage		INT = 20,
	@oTotalRow			BIGINT OUTPUT
AS
BEGIN
	-- 12/12/2026 PHÂN CẤP CHI PHÍ: người không có chức năng «Chi phí dự án · Xem mọi dự án» chỉ thấy dự án mình chủ trì / quản lý chấm công
	DECLARE @pcU NVARCHAR(100) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, SESSION_CONTEXT(N'UserId')));
	DECLARE @pcMoi BIT = CASE WHEN @pcU IS NULL THEN 1 ELSE dbo.fn_DUAN_CHIPHI_MoiDuAn(@pcU) END;

	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	/* 07/12/2026: «Đã chi thực tế» = chi phí thực tế MỘT NGUỒN dùng chung (fn_DUAN_ChiPhiThucTe, TinhVao = 1, từ 01/01/2025 —
	   như Điều hành tài chính / Lãi lỗ / Chi phí dự án), bỏ khoản dự kiến (chưa chi / tạm tính / chưa quyết toán).
	   Cùng số «Đã chi thực tế» trong popup Xem / Sửa kế hoạch (sp_DUAN_KHCP_DuTru 'TIENDO' → ChiPhi.DaChi). */
	DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
	SELECT f.DuAnId,
	       SUM(CASE WHEN f.TrangThai LIKE N'%chưa chi%' OR f.TrangThai LIKE N'%tạm tính%' OR f.TrangThai LIKE N'%chưa quyết toán%' THEN 0 ELSE f.SoTien END) DaChi
	INTO #cpThucTe
	FROM dbo.fn_DUAN_ChiPhiThucTe('2025-01-01', @homNay) f
	WHERE f.TinhVao = 1 AND f.DuAnId IS NOT NULL
	GROUP BY f.DuAnId
	OPTION (MAXRECURSION 1000);

	;WITH RankedPlans AS
	(
		SELECT
			KH.*,
			ROW_NUMBER() OVER (PARTITION BY KH.DuAnId ORDER BY KH.PhienBan DESC) AS rn
		FROM dbo.DUAN_KEHOACH_CHIPHI KH
		WHERE ISNULL(KH.IsDeleted, 0) = 0
	)
	SELECT
		KH.Id,
		KH.DuAnId,
		DA.MaDuAn,
		DA.TenDuAn,
		ISNULL(CDT.MaToChuc, DA.ChuDauTu) AS ChuDauTu,
		KH.NgayKeHoach,
		KH.TongChiPhiKeHoach,
		KH.SoNhomViec,
		KH.TrangThai,
		CASE KH.TrangThai
			WHEN 0 THEN N'Chưa gửi'
			WHEN 1 THEN N'Chờ duyệt'
			WHEN 2 THEN N'Đã duyệt'
			WHEN 3 THEN N'Từ chối'
			ELSE N'Không xác định'
		END AS TrangThaiText,
		KH.NguoiDuyet,
		KH.NgayDuyet,
		KH.LyDoKhongDuyet,
		KH.PhienBan,
		KH.NgayTao,
		KH.NguoiTao,
		KH.NgaySua,
		KH.NguoiSua,
		KH.IsActived,
		KH.IsDeleted,
		ISNULL(DA.NgayBatDau, DA.KyNgay) AS NgayBatDau,
		KH.ChiPhiThuong,
		ISNULL(CP.DaChi, 0) AS TongChiPhiThucTe,   -- 07/12: một nguồn fn_DUAN_ChiPhiThucTe (đã chi, mọi nguồn) — trước: chỉ khoản ghi nhận gắn KeHoachId
		ISNULL(DG.Tong, KH.ChiPhiTrienKhai) AS ChiPhiTrienKhai   -- 07/12: = tổng dòng kế hoạch (popup tính từ dòng)
	INTO #TEMP
	FROM RankedPlans KH
	LEFT JOIN dbo.DUAN_QUANLYDUAN DA
		ON DA.Id = KH.DuAnId AND ISNULL(DA.IsDeleted, 0) = 0
	LEFT JOIN dbo.DM_CHUDAUTU CDT
		ON CDT.Id = DA.ChuDauTuId AND ISNULL(CDT.IsDeleted, 0) = 0
	LEFT JOIN #cpThucTe CP ON CP.DuAnId = KH.DuAnId
	OUTER APPLY (SELECT SUM(ISNULL(c.ThanhTien, 0)) Tong FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET c
	             WHERE c.KeHoachId = KH.Id AND ISNULL(c.IsDeleted, 0) = 0 HAVING COUNT(*) > 0) DG
	WHERE KH.rn = 1
		AND (@pcMoi = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(@pcU) pc WHERE pc.DuAnId = KH.DuAnId))   -- 12/12 PHÂN CẤP CHI PHÍ
		AND (@iTrangThaiId IS NULL OR KH.TrangThai = @iTrangThaiId)
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DA.MaDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR DA.TenDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR CDT.MaToChuc LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR KH.NguoiTao LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR KH.NguoiDuyet LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgaySua DESC, NgayTao DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
	DROP TABLE #cpThucTe;
END
GO
/* ---- 07/12/2026 tối: danh sách /GhiNhanChiPhiThucTeDuAn cần DuAnId cho cột «Nguồn chi» — chỉ THÊM cột kh.DuAnId.
   Sao lưu bản gốc (DEV = PROD md5 d58a8ed9…): DOCUMENTS/TaiChinh/_saoluu_sp_GHINHAN_GetListPaging_truoc_07-12.sql ---- */
/* 07/12/2026 — Màn /GhiNhanChiPhiThucTeDuAn: cột «Kế hoạch» trước đây = tổng kế hoạch GỒM thưởng (vd. 26.clshdutg 371,7tr)
   trong khi mọi màn khác so chi phí với KẾ HOẠCH TRIỂN KHAI (247,8tr) → «Mức ghi nhận» % sai gốc.
   Sửa: TongChiPhiKeHoach = Σ dòng kế hoạch hiệu lực (= ChiPhiTrienKhai lưu; PROD 07/12 lệch 0 dự án). Tên/kiểu cột giữ nguyên.
   Bản trước: _saoluu_sp_ghinhan_getlistpaging_truoc_07-12.sql (phục hồi = chạy tệp đó).
   Đã chạy: DEV 07/12/2026 · PROD (chưa — chờ chủ dự án «chạy PROD») */
-- =============================================
-- Author:		vunx
-- Create date: 29-10-2026
-- Description:	Lấy danh sách ghi nhận chi phí thực tế dự án

-- Author:		nhidh
-- Update date: 03-11-2026
-- Description:	Bổ xung trường trạng thái cho các khoản chi 
-- Update 07/12/2026 (claude): TongChiPhiKeHoach = KẾ HOẠCH TRIỂN KHAI (Σ dòng kế hoạch hiệu lực, không gồm thưởng)
--   cùng số «Kế hoạch triển khai» ở /KeHoachChiPhi/Index và /ChiPhiDuAn/IndexNew. Tên cột giữ nguyên (BE không đổi).
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetListPaging]
	@iDuAnId			UNIQUEIDENTIFIER = NULL,
	@iTextSearch		NVARCHAR(4000) = NULL,
	@iPageIndex			INT = 0,
	@iRowsPerPage		INT = 20,
	@oTotalRow			BIGINT OUTPUT
AS
BEGIN
	-- 12/12/2026 PHÂN CẤP CHI PHÍ: người không có chức năng «Chi phí dự án · Xem mọi dự án» chỉ thấy dự án mình chủ trì / quản lý chấm công
	DECLARE @pcU NVARCHAR(100) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, SESSION_CONTEXT(N'UserId')));
	DECLARE @pcMoi BIT = CASE WHEN @pcU IS NULL THEN 1 ELSE dbo.fn_DUAN_CHIPHI_MoiDuAn(@pcU) END;

	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT	kh.Id
			,da.MaDuAn
			,da.TenDuAn
			,kh.NgayKeHoach
			,CAST(ISNULL((SELECT SUM(ISNULL(c.ThanhTien, 0)) FROM DUAN_KEHOACH_CHIPHI_CHITIET c
			              WHERE c.KeHoachId = kh.Id AND ISNULL(c.IsDeleted, 0) = 0 HAVING COUNT(*) > 0),
			             ISNULL(kh.ChiPhiTrienKhai, kh.TongChiPhiKeHoach)) AS FLOAT) AS TongChiPhiKeHoach
			,kh.SoNhomViec
			,kh.NgayDuyet
			,kh.DuAnId		-- 07/12/2026: cột «Nguồn chi» danh sách ghi nhận (sản lượng / lương nội suy / chi khác — sb-nhomchi.js)
			,ISNULL(
				(
					SELECT	SUM(ISNULL(gn.ThanhTienThucTe, 0))
					FROM DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI gn
					WHERE gn.KeHoachId = kh.Id
					AND gn.TrangThaiId = 1
				), 0
			) AS TongGhiNhan
	INTO #TEMP
	FROM DUAN_KEHOACH_CHIPHI kh
	LEFT JOIN DUAN_QUANLYDUAN da ON da.Id = kh.DuAnId
	WHERE kh.IsDeleted <> 1
	AND kh.TrangThai = 2
		AND kh.PhienBan = (
			SELECT MAX(kh2.PhienBan)
			FROM DUAN_KEHOACH_CHIPHI kh2
			WHERE kh2.DuAnId = kh.DuAnId
			  AND kh2.IsDeleted <> 1
		)
		AND (@iDuAnId IS NULL OR KH.DuAnId = @iDuAnId)
		AND (@pcMoi = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(@pcU) pc WHERE pc.DuAnId = kh.DuAnId))   -- 12/12 PHÂN CẤP CHI PHÍ
		AND (
			ISNULL(@iTextSearch, '') = ''
			OR DA.MaDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR DA.TenDuAn LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
			OR KH.NguoiTao LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI
		);

	SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

	SELECT *
	FROM #TEMP
	ORDER BY NgayDuyet DESC
	OFFSET @iPageIndex * @iRowsPerPage ROWS
	FETCH NEXT @iRowsPerPage ROWS ONLY;

	DROP TABLE #TEMP;
END
GO

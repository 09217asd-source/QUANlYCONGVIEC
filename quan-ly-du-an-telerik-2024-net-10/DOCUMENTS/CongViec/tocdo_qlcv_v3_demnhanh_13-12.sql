/* 13/12/2026 — TỐC ĐỘ /QuanLyCongViec + /XuLyCongViec (cùng kết quả)
   Thủ tục: dbo.sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3 (danh sách) + dbo.sp_QCV_PhanViec_DemNhanh (lọc nhanh / số trên tab XLCV).
   Nghẽn đo trên PROD (STATISTICS XML, vietlq): TAIKHOAN có RLS đa đơn vị (fn_RLS_TaiKhoan) tính lại mỗi lần nối — 3 lần ở câu cuối + 1 lần ở #FILTERED + 1 ở #PAGE
   (~170–250 ms mỗi lần); 7 truy vấn con «hoạt động hôm nay» cho mọi việc; gom ngày hoàn thành chi tiết kể cả khi không lọc ngày.
   Sửa: đọc TAIKHOAN / DUAN_QUANLYDUAN MỘT lần vào bảng tạm (vẫn qua RLS của người gọi), gom hoạt động hôm nay một lần, ngày hoàn thành chi tiết chỉ khi có lọc ngày.
   Đo PROD (trung vị ms, gốc → mới): vietlq lưới 50 dòng 1310→486, việc đến 1768→562, tôi thực hiện 1742→568; ceo lưới 377→209; thanglv lưới 857→296.
   Kiểm cùng kết quả: so JSON từng dòng gốc ↔ mới (8 tab × lọc ngày / nhóm / trạng thái / chưa xác định / tìm chữ / trang 2 / lãnh đạo) — xem DOCUMENTS/ClaudeMemory/qlcv-xulycv-tocdo-1312.md.
   Sao lưu bản trước: _saoluu_V3_DemNhanh_truoc_tocdo_13-12.sql (md5 V3 7C09FC27…, DemNhanh F88D6B40…, DEV = PROD).
   CREATE OR ALTER, chạy lại được. Đã chạy: DEV ✓ 13/12 (md5 V3 ADF802D9…, DemNhanh D6EC856D…); PROD ✓ 13/12 (chủ dự án «Chạy PROD»; md5 = DEV). */
GO
/* 06/12/2026 — KHÔI PHỤC 2 SỬA LỖI 03/12 BỊ GHI ĐÈ (lọc tab Công việc sai dữ liệu)
   Sáng 03/12 (sp_PhanViec_LocKy_HoanThanh_03-12.sql + sp_PhanViec_TabHoanThanh_ViecCon_03-12.sql) đã sửa:
     (1) việc hoàn thành (TrangThaiId = 6): ngày kết thúc kỳ = MUỘN HƠN giữa NgayHoanThanh và ThucTeDenNgay;
     (2) tab Hoàn thành = TrangThaiId 6 VÀ có việc con hoàn thành; TrangThaiId 6 không có việc con xong → tab Chưa xác định (bỏ qua @iChuaXacDinh).
   Tối 03/12 script «Nhóm theo» (sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3.sql, sp_QCV_PhanViec_DemNhom_03-12.sql) dựng lại 2 SP từ bản CŨ
   → danh sách + tổng nhóm mất 2 sửa lỗi, còn số trên tab (DemTab) và lọc nhanh (DemNhanh) vẫn đúng ⇒ tab ghi 37 việc mà danh sách chỉ 14 (ceo, Hoàn thành, 01–06/12 PROD).
   Script này = định nghĩa ĐANG CHẠY (md5 V3 F333FAE3…, DemNhom 921898E9…, DEV = PROD) + thay đúng 4 dòng như bản sáng 03/12; giữ nguyên @iNhomTheo.
   Sao lưu: _saoluu_V3_DemNhom_truoc_06-12.sql. CREATE OR ALTER, chạy lại được. Chạy DEV trước → kiểm → PROD (chỉ khi chủ dự án nói «Chạy lên PROD»). */
/* ĐÃ CHẠY PROD + DEV 01/12/2026 (+ lọc nhanh @iTrangThai: quahan|homnay|tuannay|khonghan|toigiao|uutien; cột Priority = mức ưu tiên; 03/12: @iNhomTheo gom nhóm ở máy chủ) — sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3 (màn Phân việc, BE mới gọi bản này)
   Tab theo định nghĩa nghiệp vụ (người dùng chốt 01/12/2026), "tôi" = người đăng nhập; "nhân viên của tôi" = người thực hiện do tôi quản lý (CEO = mọi người):
     viecden     Việc đến      : chưa hoàn thành, AssignTo = tôi
     choxacnhan  Chờ xác nhận  : chưa xác nhận, chưa hoàn thành, của nhân viên tôi hoặc tôi là Người kiểm tra / AssignTo
     theodoi     Theo dõi      : chưa hoàn thành, của nhân viên tôi hoặc tôi là Người thực hiện / Người kiểm tra / AssignTo
     tracuu      Tra cứu       : như Theo dõi nhưng MỌI trạng thái (gồm đã hoàn thành)
     hoanthanh   Hoàn thành    : đã hoàn thành, cùng phạm vi Tra cứu
     canhan      Cá nhân       : tôi là Người thực hiện
     chuaxacdinh Chưa xác định : chưa có Người thực hiện (phạm vi xem như cũ)
   Các bộ lọc khác (ngày giao nhau, dự án, người, trạng thái, tìm kiếm, @iChuaXacDinh) áp dụng thêm. @iTab đặt TRƯỚC tham số OUTPUT.
   Không trả cột Người duyệt HT (BE điền qua sp_QCV_NguoiDuyetHT_TheoDs). CREATE OR ALTER, chạy lại được. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3
(
	@iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iUserNameId UNIQUEIDENTIFIER = NULL,
	@iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiId INT = NULL,
	@iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iNguoiThucHienId UNIQUEIDENTIFIER = NULL,
	@iNguoiKiemTraId UNIQUEIDENTIFIER = NULL,
	@iAssignTo UNIQUEIDENTIFIER = NULL,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iChuDauTu NVARCHAR(4000) = NULL,
	@iTrangThai NVARCHAR(86) = NULL,
	@iPageIndex INT = 0,
	@iRowsPerPage INT = 20,
	@iIsLanhDao BIT = NULL,
	@iIsXacNhan BIT = NULL,
	@iChuaXacDinh BIT = NULL,   -- NULL = tất cả; 1 = chỉ việc chưa có người thực hiện; 0 = bỏ việc chưa có người thực hiện (đặt TRƯỚC tham số OUTPUT)
	@iTab NVARCHAR(20) = NULL,   -- viecden | choxacnhan | theodoi | tracuu | hoanthanh | canhan | chuaxacdinh; NULL = quy tắc cũ
	@iNhomTheo NVARCHAR(10) = NULL,   -- 03/12/2026: gom nhóm ở máy chủ — duan | nguoi | tt | han; NULL = không nhóm (đặt TRƯỚC OUTPUT)
	@iTinhThanhId UNIQUEIDENTIFIER = NULL,   -- 06/12/2026: lọc tỉnh/thành của dự án (DUAN_QUANLYDUAN.TinhThanhId); NULL = như cũ (đặt TRƯỚC OUTPUT)
	@oTotalRow BIGINT OUTPUT
)
AS
BEGIN
	SET NOCOUNT ON;
	-- Lọc trọn ngày: bao gồm đầu ngày Từ và loại trừ đầu ngày sau Đến.
	-- Giữ nguyên kiểu DATETIME của tham số và giá trị ngày trong dữ liệu.
	DECLARE @FilterTuNgay DATE = CONVERT(DATE, @iTuNgay);
        DECLARE @FilterDenNgayExclusive DATETIME2 = DATEADD(DAY, 1, CONVERT(DATETIME2, CONVERT(DATE, @iDenNgay)));
        IF ISNULL(@iPageIndex, 0) < 0 SET @iPageIndex = 0;
        IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 20;
        IF @iRowsPerPage > 500 SET @iRowsPerPage = 500;
        SET @iTextSearch = NULLIF(LTRIM(RTRIM(@iTextSearch)), N'');
        SET @iChuDauTu = NULLIF(LTRIM(RTRIM(@iChuDauTu)), N'');
        SET @iTrangThai = NULLIF(LTRIM(RTRIM(@iTrangThai)), N'');
        DECLARE @Offset INT = @iPageIndex * @iRowsPerPage;
        DECLARE @Username VARCHAR(256) = '';
        DECLARE @IsCEO BIT = 0;
        DECLARE @Today DATE = CONVERT(DATE, GETDATE());
        DECLARE @Tomorrow DATE = DATEADD(DAY, 1, @Today);

        SELECT TOP (1)
                @Username = ISNULL(TK.UserName, ''),
                @IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(TK.UserName, '')))) = 'ceo' THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN TK
        WHERE TK.Id = @iUserNameId
                AND ISNULL(TK.IsDeleted, 0) = 0;

        IF ISNULL(@Username, '') = ''
        BEGIN
                SET @oTotalRow = 0;
                RETURN;
        END;

        CREATE TABLE #MANAGED_USER
        (
                TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY
        );
        INSERT INTO #MANAGED_USER(TaiKhoanId)
        SELECT DISTINCT TKNQL.TaiKhoanId
        FROM dbo.TAIKHOAN_NGUOIQUANLY TKNQL
        WHERE TKNQL.NguoiQuanLyId = @iUserNameId
                AND ISNULL(TKNQL.IsDeleted, 0) = 0
                AND TKNQL.TaiKhoanId IS NOT NULL;

        /* 13/12/2026 TỐC ĐỘ (cùng kết quả): TAIKHOAN và DUAN_QUANLYDUAN có RLS đa đơn vị tính theo từng dòng (fn_RLS_TaiKhoan dò thông báo / chat —
           khoảng 170 ms mỗi lần quét TAIKHOAN với tài khoản không «xem tất cả»). Bản cũ quét TAIKHOAN 5 lần + dự án 3 lần → nay đọc MỘT lần vào bảng tạm
           (vẫn qua RLS của người gọi nên tập thấy được y hệt). Hoạt động trong hôm nay (chi tiết / lỗi / phản hồi) gom một lần cho các việc có hoạt động hôm nay
           thay vì 7 truy vấn con cho mọi việc; ngày hoàn thành chi tiết chỉ gom khi có lọc ngày. Không đổi điều kiện lọc / sắp xếp / cột trả về. */
        CREATE TABLE #TK
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                HoLot NVARCHAR(200) NULL, Ten NVARCHAR(100) NULL, UserName VARCHAR(256) NULL, AnhDaiDien NVARCHAR(500) NULL,
                PhongBanId UNIQUEIDENTIFIER NULL, NguoiQuanLyId UNIQUEIDENTIFIER NULL, Xoa BIT NOT NULL
        );
        INSERT INTO #TK(Id, HoLot, Ten, UserName, AnhDaiDien, PhongBanId, NguoiQuanLyId, Xoa)
        SELECT TK.Id, TK.HoLot, TK.Ten, TK.UserName, TK.AnhDaiDien, TK.PhongBanId, TK.NguoiQuanLyId, ISNULL(TK.IsDeleted, 0)
        FROM dbo.TAIKHOAN TK;   -- qua RLS của người gọi

        CREATE TABLE #DA
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                TenDuAn NVARCHAR(500) NULL, ChuDauTu NVARCHAR(500) NULL, NguoiChuTriId UNIQUEIDENTIFIER NULL, TinhThanhId UNIQUEIDENTIFIER NULL
        );
        INSERT INTO #DA(Id, TenDuAn, ChuDauTu, NguoiChuTriId, TinhThanhId)
        SELECT P.Id, P.TenDuAn, P.ChuDauTu, P.NguoiChuTriId, P.TinhThanhId
        FROM dbo.DUAN_QUANLYDUAN P;   -- qua RLS của người gọi

        CREATE TABLE #HD
        (
                CongViecId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                TaoHN DATETIME NULL, SuaHN DATETIME NULL
        );
        INSERT INTO #HD(CongViecId, TaoHN, SuaHN)
        SELECT X.CongViecId, MAX(X.Tao), MAX(X.Sua)
        FROM
        (
                SELECT CT.CongViecId,
                       CASE WHEN CT.NgayTao >= @Today AND CT.NgayTao < @Tomorrow THEN CT.NgayTao END AS Tao,
                       CASE WHEN CT.NgaySua >= @Today AND CT.NgaySua < @Tomorrow THEN CT.NgaySua END AS Sua
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                WHERE ISNULL(CT.IsDeleted, 0) = 0 AND CT.CongViecId IS NOT NULL
                        AND ((CT.NgayTao >= @Today AND CT.NgayTao < @Tomorrow) OR (CT.NgaySua >= @Today AND CT.NgaySua < @Tomorrow))
                UNION ALL
                SELECT L.CongViecId,
                       CASE WHEN L.NgayTao >= @Today AND L.NgayTao < @Tomorrow THEN L.NgayTao END,
                       CASE WHEN L.NgaySua >= @Today AND L.NgaySua < @Tomorrow THEN L.NgaySua END
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
                WHERE ISNULL(L.IsDeleted, 0) = 0 AND L.CongViecId IS NOT NULL
                        AND ((L.NgayTao >= @Today AND L.NgayTao < @Tomorrow) OR (L.NgaySua >= @Today AND L.NgaySua < @Tomorrow))
                UNION ALL
                SELECT PH.LienKetId, NULL, PH.NgayGui
                FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH
                WHERE ISNULL(PH.IsDeleted, 0) = 0 AND PH.LienKetId IS NOT NULL AND PH.NgayGui >= @Today AND PH.NgayGui < @Tomorrow
        ) X
        GROUP BY X.CongViecId;

        CREATE TABLE #CTMAX
        (
                CongViecId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                NgayHoanThanhMax DATETIME NULL
        );
        IF @FilterTuNgay IS NOT NULL   -- ngày kết thúc kỳ (KY.Ket) chỉ dùng khi có Từ ngày
                INSERT INTO #CTMAX(CongViecId, NgayHoanThanhMax)
                SELECT CT.CongViecId, MAX(CT.NgayHoanThanh)
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                WHERE ISNULL(CT.IsDeleted, 0) = 0 AND CT.CongViecId IS NOT NULL AND CT.NgayHoanThanh IS NOT NULL
                GROUP BY CT.CongViecId;

        CREATE TABLE #FILTERED
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                SortDate DATETIME NULL,
                IsLanhDao BIT NOT NULL
        );
        INSERT INTO #FILTERED(Id, SortDate, IsLanhDao)
        SELECT
                CV.Id,
                COALESCE(ACTIVITY.NgaySuaHomNay, ACTIVITY.NgayTaoHomNay, CV.NgaySua, CV.NgayTao) AS SortDate,
                LD.IsLanhDao
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        LEFT JOIN #DA DA ON DA.Id = CV.DuAnId
        LEFT JOIN #TK NTH ON NTH.Id = CV.NguoiThucHienId AND NTH.Xoa = 0
        LEFT JOIN #CTMAX CTDATE ON CTDATE.CongViecId = CV.Id
        LEFT JOIN #HD HD ON HD.CongViecId = CV.Id
              CROSS APPLY (SELECT COALESCE(CV.ThucTeTuNgay, CV.DuKienTuNgay, CV.NgayTao) AS Bat) KY0
              CROSS APPLY (SELECT KY0.Bat, CASE WHEN CV.TrangThaiId = 6 AND CV.NgayHoanThanh IS NOT NULL AND (CV.ThucTeDenNgay IS NULL OR CV.NgayHoanThanh > CV.ThucTeDenNgay) THEN CV.NgayHoanThanh ELSE COALESCE(CV.ThucTeDenNgay, CV.NgayHoanThanh, CTDATE.NgayHoanThanhMax, CV.DuKienDenNgay, KY0.Bat) END AS Ket) KY
        CROSS APPLY
        (
                SELECT
                        CASE WHEN CV.NgayTao >= @Today AND CV.NgayTao < @Tomorrow AND (HD.TaoHN IS NULL OR CV.NgayTao > HD.TaoHN) THEN CV.NgayTao ELSE HD.TaoHN END AS NgayTaoHomNay,
                        CASE WHEN CV.NgaySua >= @Today AND CV.NgaySua < @Tomorrow AND (HD.SuaHN IS NULL OR CV.NgaySua > HD.SuaHN) THEN CV.NgaySua ELSE HD.SuaHN END AS NgaySuaHomNay
        ) ACTIVITY
        CROSS APPLY
        (
                SELECT CAST(CASE
                        WHEN @IsCEO = 1 THEN 1
                        WHEN CV.NguoiThucHienId = @iUserNameId THEN 1
                        WHEN CV.NguoiKiemTraId = @iUserNameId THEN 1
                        WHEN CV.AssignTo = @iUserNameId THEN 1
                        WHEN DA.NguoiChuTriId = @iUserNameId THEN 1
                        WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiKiemTraId) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.AssignTo) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = DA.NguoiChuTriId) THEN 1
                        ELSE 0 END AS BIT) AS IsLanhDao
        ) LD
        -- 01/12/2026 (V3): nhân viên của tôi (CEO = mọi người) / tôi liên quan (thực hiện, kiểm tra, AssignTo)
        CROSS APPLY
        (
                SELECT
                        CAST(CASE WHEN CV.NguoiThucHienId IS NULL THEN 0
                                  WHEN @IsCEO = 1 THEN 1
                                  WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                                  WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                                  ELSE 0 END AS BIT) AS IsNV,
                        CAST(CASE WHEN CV.NguoiThucHienId = @iUserNameId OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId THEN 1 ELSE 0 END AS BIT) AS LQ
        ) QV
        WHERE ISNULL(CV.IsDeleted, 0) = 0
                AND (@iDuAnId IS NULL OR CV.DuAnId = @iDuAnId)
                AND (@iGiaiDoanId IS NULL OR CV.GiaiDoanId = @iGiaiDoanId)
                AND (@iCongViecTrongGiaiDoanId IS NULL OR CV.CongViecGiaiDoanId = @iCongViecTrongGiaiDoanId)
                AND (ISNULL(@iTrangThaiId, 0) = 0 OR CV.TrangThaiId = @iTrangThaiId)
                AND (@iNguoiThucHienId IS NULL OR CV.NguoiThucHienId = @iNguoiThucHienId)
                AND (@iNguoiKiemTraId IS NULL OR CV.NguoiKiemTraId = @iNguoiKiemTraId)
                AND (@iAssignTo IS NULL OR CV.AssignTo = @iAssignTo)
                AND (@iPhongBanId IS NULL OR NTH.PhongBanId = @iPhongBanId)
                -- 01/12/2026: lọc ngày theo GIAO NHAU khoảng thời gian của việc [bắt đầu, kết thúc] với kỳ chọn, hoặc có chi tiết hoàn thành trong kỳ.
                -- (Trước: việc phải nằm trọn trong kỳ và lấy Ngày tạo làm ngày kết thúc → việc đang làm xuyên kỳ bị loại, việc tương lai lại lọt vào.)
                AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NULL OR (KY.Bat < @FilterDenNgayExclusive AND KY.Ket >= @FilterTuNgay)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTK WHERE CTK.CongViecId = CV.Id AND ISNULL(CTK.IsDeleted, 0) = 0 AND CTK.NgayHoanThanh >= @FilterTuNgay AND CTK.NgayHoanThanh < @FilterDenNgayExclusive))
                AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NOT NULL OR KY.Ket >= @FilterTuNgay)
                AND (@FilterDenNgayExclusive IS NULL OR @FilterTuNgay IS NOT NULL OR KY.Bat < @FilterDenNgayExclusive)
                AND
                (
                        @iTextSearch IS NULL
                        OR CV.TenCongViec LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                        OR DA.TenDuAn LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                        OR NTH.HoLot LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                        OR NTH.Ten LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                )
                AND
                (
                        @iChuDauTu IS NULL
                        OR DA.ChuDauTu COLLATE Latin1_General_CI_AI LIKE N'%' + @iChuDauTu + N'%' COLLATE Latin1_General_CI_AI
                )
                AND (@iTinhThanhId IS NULL OR DA.TinhThanhId = @iTinhThanhId)   -- 06/12/2026: lọc tỉnh/thành
                AND
                (
                        /* 01/12/2026 (V3): tab theo định nghĩa nghiệp vụ */
                        (@iTab = 'viecden' AND CV.AssignTo = @iUserNameId AND ISNULL(CV.TrangThaiId, 0) <> 6)
                        OR (@iTab = 'choxacnhan' AND ISNULL(CV.IsXacNhan, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) <> 6
                            AND (QV.IsNV = 1 OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId))
                        OR (@iTab = 'theodoi' AND ISNULL(CV.TrangThaiId, 0) <> 6 AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'tracuu' AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'hoanthanh' AND CV.TrangThaiId = 6 AND (QV.IsNV = 1 OR QV.LQ = 1) AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTX WHERE CTX.CongViecId = CV.Id AND ISNULL(CTX.IsDeleted, 0) = 0 AND CTX.TrangThaiId = 6))   -- 03/12: phải có việc con hoàn thành
                        OR (@iTab = 'canhan' AND CV.NguoiThucHienId = @iUserNameId)
                        OR (@iTab = 'chuaxacdinh' AND (CV.NguoiThucHienId IS NULL OR (CV.TrangThaiId = 6 AND (QV.IsNV = 1 OR QV.LQ = 1) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTX WHERE CTX.CongViecId = CV.Id AND ISNULL(CTX.IsDeleted, 0) = 0 AND CTX.TrangThaiId = 6))))   -- 03/12: + hoàn thành mà không có việc con hoàn thành   -- phạm vi xem như cũ (khối dưới)
                )
                AND
                (
                        (@iTab IS NOT NULL AND @iTab <> 'chuaxacdinh') OR
                        LD.IsLanhDao = 1
                        OR EXISTS
                        (
                                SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTQ
                                WHERE CTQ.CongViecId = CV.Id AND ISNULL(CTQ.IsDeleted, 0) = 0 AND CTQ.NguoiTao = @Username
                        )
                        OR EXISTS
                        (
                                SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI LQ
                                WHERE LQ.CongViecId = CV.Id AND ISNULL(LQ.IsDeleted, 0) = 0 AND LQ.NguoiTao = @Username
                        )
                )
                AND (@iIsLanhDao IS NULL OR LD.IsLanhDao = @iIsLanhDao)
                AND (@iIsXacNhan IS NULL OR ISNULL(CV.IsXacNhan, 0) = @iIsXacNhan)
                AND (@iTab = 'chuaxacdinh' OR @iChuaXacDinh IS NULL OR (@iChuaXacDinh = 1 AND CV.NguoiThucHienId IS NULL) OR (@iChuaXacDinh = 0 AND CV.NguoiThucHienId IS NOT NULL))
                /* 01/12/2026: LỌC NHANH kế thừa tab (Base/AMIS/ClickUp) — dùng lại tham số @iTrangThai (trước đây không dùng), giá trị lạ = bỏ qua.
                   Cùng điều kiện với sp_QCV_PhanViec_DemNhanh (đếm số trên từng ô lọc nhanh). */
                AND (@iTrangThai IS NULL OR @iTrangThai NOT IN ('quahan', 'homnay', 'tuannay', 'khonghan', 'toigiao', 'uutien')
                     OR (@iTrangThai = 'uutien'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND ISNULL(CV.MucUuTien, 1) >= 3)
                     OR (@iTrangThai = 'quahan'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay < @Today)
                     OR (@iTrangThai = 'homnay'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < @Tomorrow)
                     OR (@iTrangThai = 'tuannay'  AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < DATEADD(DAY, 7, @Today))
                     OR (@iTrangThai = 'khonghan' AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay IS NULL)
                     OR (@iTrangThai = 'toigiao'  AND CV.NguoiTao = @Username AND (CV.NguoiThucHienId IS NULL OR CV.NguoiThucHienId <> @iUserNameId)))
        ;

        SELECT @oTotalRow = COUNT_BIG(1) FROM #FILTERED;

        CREATE TABLE #PAGE
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                SortDate DATETIME NULL,
                IsLanhDao BIT NOT NULL,
                ThuTu BIGINT NOT NULL
        );
        /* 03/12/2026: GOM NHÓM Ở MÁY CHỦ — có @iNhomTheo thì xếp theo khoá nhóm trước (việc cùng nhóm liền nhau qua mọi trang),
           trong nhóm vẫn theo hoạt động gần nhất. Tổng số từng nhóm: sp_QCV_PhanViec_DemNhom (cùng thứ tự nhóm). */
        SET @iNhomTheo = NULLIF(LTRIM(RTRIM(@iNhomTheo)), N'');
        IF @iNhomTheo NOT IN (N'duan', N'nguoi', N'tt', N'han') SET @iNhomTheo = NULL;
        INSERT INTO #PAGE(Id, SortDate, IsLanhDao, ThuTu)
        SELECT F.Id, F.SortDate, F.IsLanhDao,
               ROW_NUMBER() OVER (ORDER BY CASE @iNhomTheo WHEN 'duan' THEN CASE WHEN CV.DuAnId IS NULL THEN 1 ELSE 0 END
                                     WHEN 'nguoi' THEN CASE WHEN CV.NguoiThucHienId IS NULL THEN 1 ELSE 0 END
                                     WHEN 'tt' THEN ISNULL(CV.TrangThaiId, 99)
                                     WHEN 'han' THEN CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN 6 WHEN CV.DuKienDenNgay IS NULL THEN 5 WHEN CV.DuKienDenNgay < @Today THEN 0
                                                          WHEN CV.DuKienDenNgay < @Tomorrow THEN 1 WHEN CV.DuKienDenNgay < DATEADD(DAY, 2, @Today) THEN 2 WHEN CV.DuKienDenNgay < DATEADD(DAY, 8, @Today) THEN 3 ELSE 4 END END,
                       CASE @iNhomTheo WHEN 'duan' THEN DA.TenDuAn WHEN 'nguoi' THEN LTRIM(RTRIM(ISNULL(NTH.Ten, N'') + N' ' + ISNULL(NTH.HoLot, N''))) END,
                       CASE @iNhomTheo WHEN 'duan' THEN CV.DuAnId WHEN 'nguoi' THEN CV.NguoiThucHienId END, F.SortDate DESC, F.Id DESC) AS ThuTu
        FROM #FILTERED F
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = F.Id
        LEFT JOIN #DA DA ON DA.Id = CV.DuAnId
        LEFT JOIN #TK NTH ON NTH.Id = CV.NguoiThucHienId
        ORDER BY CASE @iNhomTheo WHEN 'duan' THEN CASE WHEN CV.DuAnId IS NULL THEN 1 ELSE 0 END
                                     WHEN 'nguoi' THEN CASE WHEN CV.NguoiThucHienId IS NULL THEN 1 ELSE 0 END
                                     WHEN 'tt' THEN ISNULL(CV.TrangThaiId, 99)
                                     WHEN 'han' THEN CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN 6 WHEN CV.DuKienDenNgay IS NULL THEN 5 WHEN CV.DuKienDenNgay < @Today THEN 0
                                                          WHEN CV.DuKienDenNgay < @Tomorrow THEN 1 WHEN CV.DuKienDenNgay < DATEADD(DAY, 2, @Today) THEN 2 WHEN CV.DuKienDenNgay < DATEADD(DAY, 8, @Today) THEN 3 ELSE 4 END END,
                       CASE @iNhomTheo WHEN 'duan' THEN DA.TenDuAn WHEN 'nguoi' THEN LTRIM(RTRIM(ISNULL(NTH.Ten, N'') + N' ' + ISNULL(NTH.HoLot, N''))) END,
                       CASE @iNhomTheo WHEN 'duan' THEN CV.DuAnId WHEN 'nguoi' THEN CV.NguoiThucHienId END, F.SortDate DESC, F.Id DESC
        OFFSET @Offset ROWS FETCH NEXT @iRowsPerPage ROWS ONLY
        ;

        SELECT
                CV.Id,
                CV.TenCongViec,
                CV.DuAnId,
                CV.GiaiDoanId,
                CV.CongViecGiaiDoanId,
                CV.CongViecLienQuanId,
                CV.GhiChu,
                CV.NguoiThucHienId,
                CV.NguoiKiemTraId,
                CV.AssignTo,
                CV.TrangThaiId,
                CV.DuKienTuNgay,
                CV.DuKienDenNgay,
                CAST(ISNULL(CV.MucUuTien, 1) AS INT) AS Priority,   -- 01/12/2026: mức ưu tiên (1 Bình thường, 2 Trung bình, 3 Cao)
                CV.GioCongDuKien,
                CV.ThucTeTuNgay,
                CV.ThucTeDenNgay,
                CV.SoGioThucTe,
                CV.ThoiGianTest,
                CV.TongThoiGianThucHien,
                CV.TienDo,
                CV.KetQuaCongViec,
                CV.HuongDanSuDungNhanh,
                COALESCE(ACTIVITY.NgayTaoHomNay, CV.NgayTao) AS NgayTao,
                CV.NguoiTao,
                COALESCE(ACTIVITY.NgaySuaHomNay, CV.NgaySua) AS NgaySua,
                CV.NguoiSua,
                CV.NgayXoa,
                CV.NguoiXoa,
                CV.IsActived,
                CV.IsDeleted,
                CV.ParentId,
                CV.NgayHoanThanh,
                CAST(CV.SoGioCong AS DECIMAL(18, 2)) AS SoGioCong,   -- 01/12/2026: cột float, model decimal? → thư viện không tự đổi kiểu (lỗi 'System.Double … Nullable<Decimal>')
                CV.IsXacNhan,
                CV.IsKeHoach,
                CV.SenderId,
                CV.YeuCauId,
                P.IsLanhDao,
                ISNULL(DA.TenDuAn, N'') AS DuAn,
                ISNULL(GD.TenGoi, N'') AS GiaiDoan,
                ISNULL(TTCV.TenGoi, N'') AS TrangThai,
                LTRIM(RTRIM(ISNULL(NTH.HoLot, N'') + N' ' + ISNULL(NTH.Ten, N''))) AS NguoiThucHien,
                LTRIM(RTRIM(ISNULL(NKT.HoLot, N'') + N' ' + ISNULL(NKT.Ten, N''))) AS NguoiKiemTra,
                LTRIM(RTRIM(ISNULL(ASSIGN.HoLot, N'') + N' ' + ISNULL(ASSIGN.Ten, N''))) AS AssignName,
                ISNULL(NTH.UserName, '') AS NguoiThucHienUser,
                ISNULL(NTH.AnhDaiDien, '') AS Avatar,
                ISNULL(LOI.SoLoiDaFix, 0) AS SoLoiDaFix,
                ISNULL(LOI.TongSoLoi, 0) AS TongSoLoi,
                ISNULL(FILES.SoFile, 0) AS CountFiles,
                ISNULL(CHITIET.SoCongViec, 0) AS SoCongViecCon,
                CAST(N'' AS NVARCHAR(1)) AS ActionHtml,
                CAST(
                        ISNULL(CHITIET.TongSoGioCongCT, 0)
                        + ISNULL(LOI.TongSoGioFix, 0)
                        + ISNULL(LOI.TongSoGioTest, 0)
                AS FLOAT) AS TongSoGioCong,
                CAST(
                        ISNULL(CHITIET.TongSoGioCongTrongNgayCT, 0)
                        + ISNULL(LOI.TongSoGioFixTrongNgay, 0)
                        + ISNULL(LOI.TongSoGioTestTrongNgay, 0)
                AS FLOAT) AS SoGioCongThucHienTrongNgay
                -- 01/12/2026: cột Người duyệt HT KHÔNG trả ở đây (thư viện đọc kết quả lỗi) → sp_QCV_NguoiDuyetHT_TheoDs, BE điền vào dòng
        FROM #PAGE P
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = P.Id
        LEFT JOIN #DA DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.DM_GIAIDOANDUAN GD ON GD.Id = CV.GiaiDoanId
        LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC TTCV ON TTCV.Id = CV.TrangThaiId
        LEFT JOIN #TK NTH ON NTH.Id = CV.NguoiThucHienId AND NTH.Xoa = 0
        LEFT JOIN #TK NKT ON NKT.Id = CV.NguoiKiemTraId AND NKT.Xoa = 0
        LEFT JOIN #TK ASSIGN ON ASSIGN.Id = CV.AssignTo AND ASSIGN.Xoa = 0
        OUTER APPLY
        (
                SELECT
                        CAST(COUNT(1) AS INT) AS TongSoLoi,
                        CAST(COUNT(L.NgayFix) AS INT) AS SoLoiDaFix,
                        CAST(ISNULL(SUM(ISNULL(L.SoGioFix, 0)), 0) AS FLOAT) AS TongSoGioFix,
                        CAST(ISNULL(SUM(ISNULL(L.SoGioTest, 0)), 0) AS FLOAT) AS TongSoGioTest,
                        CAST(ISNULL(SUM(
                                CASE
                                        WHEN L.NgayFix >= @Today AND L.NgayFix < @Tomorrow
                                                THEN ISNULL(L.SoGioFix, 0)
                                        ELSE 0
                                END
                        ), 0) AS FLOAT) AS TongSoGioFixTrongNgay,
                        CAST(ISNULL(SUM(
                                CASE
                                        WHEN L.NgayTest >= @Today AND L.NgayTest < @Tomorrow
                                                THEN ISNULL(L.SoGioTest, 0)
                                        ELSE 0
                                END
                        ), 0) AS FLOAT) AS TongSoGioTestTrongNgay
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
                WHERE L.CongViecId = CV.Id AND ISNULL(L.IsDeleted, 0) = 0
        ) LOI
        OUTER APPLY
        (
                SELECT CAST(COUNT(1) AS INT) AS SoFile
                FROM dbo.DUAN_QUANLYCONGVIEC_TEPDINHKEM TDK
                WHERE TDK.LienKetId = CV.Id
        ) FILES
        OUTER APPLY
		(
			SELECT
				CAST(COUNT(1) AS INT) AS SoCongViec,
				CAST(ISNULL(SUM(ISNULL(CT.SoGioCong, 0)), 0) AS FLOAT) AS TongSoGioCongCT,
				CAST(ISNULL(SUM(
					CASE
						WHEN CT.NgayHoanThanh >= @Today
							 AND CT.NgayHoanThanh < @Tomorrow
							THEN ISNULL(CT.SoGioCong, 0)
						ELSE 0
					END
				), 0) AS FLOAT) AS TongSoGioCongTrongNgayCT
			FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
			WHERE CT.CongViecId = CV.Id
			  AND ISNULL(CT.IsDeleted, 0) = 0
		) CHITIET
        LEFT JOIN #HD HD ON HD.CongViecId = CV.Id
        CROSS APPLY
        (
                SELECT
                        CASE WHEN CV.NgayTao >= @Today AND CV.NgayTao < @Tomorrow AND (HD.TaoHN IS NULL OR CV.NgayTao > HD.TaoHN) THEN CV.NgayTao ELSE HD.TaoHN END AS NgayTaoHomNay,
                        CASE WHEN CV.NgaySua >= @Today AND CV.NgaySua < @Tomorrow AND (HD.SuaHN IS NULL OR CV.NgaySua > HD.SuaHN) THEN CV.NgaySua ELSE HD.SuaHN END AS NgaySuaHomNay
        ) ACTIVITY
        ORDER BY P.ThuTu
        ;

        DROP TABLE #PAGE;
        DROP TABLE #FILTERED;
        DROP TABLE #MANAGED_USER;
        DROP TABLE #TK; DROP TABLE #DA; DROP TABLE #HD; DROP TABLE #CTMAX;
	
END
GO
/* 03/12/2026 (lượt 2) — TAB HOÀN THÀNH = việc TrangThaiId = 6 VÀ có ít nhất 1 việc con hoàn thành (CHITIET.TrangThaiId = 6).
   Việc TrangThaiId = 6 KHÔNG có việc con hoàn thành → tab CHƯA XÁC ĐỊNH (cùng việc chưa có người thực hiện); tab Chưa xác định bỏ qua @iChuaXacDinh.
   Sao lưu: _saoluu_TabHoanThanh_ViecCon_truoc_03-12.sql */
/* 03/12/2026 — cùng sửa cho số đếm LỌC NHANH */
/* ĐÃ CHẠY PROD + DEV 01/12/2026 — sp_QCV_PhanViec_DemNhanh: số trên các ô LỌC NHANH của màn Phân việc (kế thừa tab đang chọn).
   Sinh từ phần lọc #FILTERED của sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3 (cùng tham số, cùng quy tắc tab) — sửa V3 thì sinh lại file này.
   Điều kiện từng ô phải GIỐNG khối "LỌC NHANH" trong V3. Trả 1 dòng: TatCa, QuaHan, HomNay, TuanNay, KhongHan, ToiGiao, UuTien (ưu tiên Cao, chưa xong). */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_PhanViec_DemNhanh
(
	@iPhongBanId UNIQUEIDENTIFIER = NULL,
	@iDuAnId UNIQUEIDENTIFIER = NULL,
	@iGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iUserNameId UNIQUEIDENTIFIER = NULL,
	@iUserName VARCHAR(256) = NULL,   -- gọi từ BE theo tên đăng nhập (QcvViTriDuyetService)
	@iCongViecTrongGiaiDoanId UNIQUEIDENTIFIER = NULL,
	@iTrangThaiId INT = NULL,
	@iTuNgay DATETIME = NULL,
	@iDenNgay DATETIME = NULL,
	@iNguoiThucHienId UNIQUEIDENTIFIER = NULL,
	@iNguoiKiemTraId UNIQUEIDENTIFIER = NULL,
	@iAssignTo UNIQUEIDENTIFIER = NULL,
	@iTextSearch NVARCHAR(4000) = NULL,
	@iChuDauTu NVARCHAR(4000) = NULL,
	@iTrangThai NVARCHAR(86) = NULL,
	@iPageIndex INT = 0,
	@iRowsPerPage INT = 20,
	@iIsLanhDao BIT = NULL,
	@iIsXacNhan BIT = NULL,
	@iChuaXacDinh BIT = NULL,   -- NULL = tất cả; 1 = chỉ việc chưa có người thực hiện; 0 = bỏ việc chưa có người thực hiện (đặt TRƯỚC tham số OUTPUT)
	@iTab NVARCHAR(20) = NULL,   -- viecden | choxacnhan | theodoi | tracuu | hoanthanh | canhan | chuaxacdinh; NULL = quy tắc cũ
	@iTinhThanhId UNIQUEIDENTIFIER = NULL,   -- 06/12/2026: lọc tỉnh/thành của dự án (DUAN_QUANLYDUAN.TinhThanhId); NULL = như cũ (đặt TRƯỚC OUTPUT)
	@oTotalRow BIGINT = NULL OUTPUT
)
AS
BEGIN
	SET NOCOUNT ON;
	-- Lọc trọn ngày: bao gồm đầu ngày Từ và loại trừ đầu ngày sau Đến.
	-- Giữ nguyên kiểu DATETIME của tham số và giá trị ngày trong dữ liệu.
	DECLARE @FilterTuNgay DATE = CONVERT(DATE, @iTuNgay);
        DECLARE @FilterDenNgayExclusive DATETIME2 = DATEADD(DAY, 1, CONVERT(DATETIME2, CONVERT(DATE, @iDenNgay)));
        IF ISNULL(@iPageIndex, 0) < 0 SET @iPageIndex = 0;
        IF ISNULL(@iRowsPerPage, 0) <= 0 SET @iRowsPerPage = 20;
        IF @iRowsPerPage > 500 SET @iRowsPerPage = 500;
        SET @iTextSearch = NULLIF(LTRIM(RTRIM(@iTextSearch)), N'');
        SET @iChuDauTu = NULLIF(LTRIM(RTRIM(@iChuDauTu)), N'');
        SET @iTrangThai = NULL;   -- đếm mọi ô lọc nhanh trên cùng phạm vi tab
        IF @iUserNameId IS NULL SELECT @iUserNameId = Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @Offset INT = @iPageIndex * @iRowsPerPage;
        DECLARE @Username VARCHAR(256) = '';
        DECLARE @IsCEO BIT = 0;
        DECLARE @Today DATE = CONVERT(DATE, GETDATE());
        DECLARE @Tomorrow DATE = DATEADD(DAY, 1, @Today);

        SELECT TOP (1)
                @Username = ISNULL(TK.UserName, ''),
                @IsCEO = CASE WHEN LOWER(LTRIM(RTRIM(ISNULL(TK.UserName, '')))) = 'ceo' THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN TK
        WHERE TK.Id = @iUserNameId
                AND ISNULL(TK.IsDeleted, 0) = 0;

        IF ISNULL(@Username, '') = ''
        BEGIN
                SET @oTotalRow = 0;
                SELECT CAST(0 AS INT) TatCa, 0 QuaHan, 0 HomNay, 0 TuanNay, 0 KhongHan, 0 ToiGiao, 0 UuTien;
                RETURN;
        END;

        CREATE TABLE #MANAGED_USER
        (
                TaiKhoanId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY
        );
        INSERT INTO #MANAGED_USER(TaiKhoanId)
        SELECT DISTINCT TKNQL.TaiKhoanId
        FROM dbo.TAIKHOAN_NGUOIQUANLY TKNQL
        WHERE TKNQL.NguoiQuanLyId = @iUserNameId
                AND ISNULL(TKNQL.IsDeleted, 0) = 0
                AND TKNQL.TaiKhoanId IS NOT NULL;

        /* 13/12/2026 TỐC ĐỘ (cùng kết quả): TAIKHOAN và DUAN_QUANLYDUAN có RLS đa đơn vị tính theo từng dòng (fn_RLS_TaiKhoan dò thông báo / chat —
           khoảng 170 ms mỗi lần quét TAIKHOAN với tài khoản không «xem tất cả»). Bản cũ quét TAIKHOAN 5 lần + dự án 3 lần → nay đọc MỘT lần vào bảng tạm
           (vẫn qua RLS của người gọi nên tập thấy được y hệt). Hoạt động trong hôm nay (chi tiết / lỗi / phản hồi) gom một lần cho các việc có hoạt động hôm nay
           thay vì 7 truy vấn con cho mọi việc; ngày hoàn thành chi tiết chỉ gom khi có lọc ngày. Không đổi điều kiện lọc / sắp xếp / cột trả về. */
        CREATE TABLE #TK
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                HoLot NVARCHAR(200) NULL, Ten NVARCHAR(100) NULL, UserName VARCHAR(256) NULL, AnhDaiDien NVARCHAR(500) NULL,
                PhongBanId UNIQUEIDENTIFIER NULL, NguoiQuanLyId UNIQUEIDENTIFIER NULL, Xoa BIT NOT NULL
        );
        INSERT INTO #TK(Id, HoLot, Ten, UserName, AnhDaiDien, PhongBanId, NguoiQuanLyId, Xoa)
        SELECT TK.Id, TK.HoLot, TK.Ten, TK.UserName, TK.AnhDaiDien, TK.PhongBanId, TK.NguoiQuanLyId, ISNULL(TK.IsDeleted, 0)
        FROM dbo.TAIKHOAN TK;   -- qua RLS của người gọi

        CREATE TABLE #DA
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                TenDuAn NVARCHAR(500) NULL, ChuDauTu NVARCHAR(500) NULL, NguoiChuTriId UNIQUEIDENTIFIER NULL, TinhThanhId UNIQUEIDENTIFIER NULL
        );
        INSERT INTO #DA(Id, TenDuAn, ChuDauTu, NguoiChuTriId, TinhThanhId)
        SELECT P.Id, P.TenDuAn, P.ChuDauTu, P.NguoiChuTriId, P.TinhThanhId
        FROM dbo.DUAN_QUANLYDUAN P;   -- qua RLS của người gọi

        CREATE TABLE #HD
        (
                CongViecId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                TaoHN DATETIME NULL, SuaHN DATETIME NULL
        );
        INSERT INTO #HD(CongViecId, TaoHN, SuaHN)
        SELECT X.CongViecId, MAX(X.Tao), MAX(X.Sua)
        FROM
        (
                SELECT CT.CongViecId,
                       CASE WHEN CT.NgayTao >= @Today AND CT.NgayTao < @Tomorrow THEN CT.NgayTao END AS Tao,
                       CASE WHEN CT.NgaySua >= @Today AND CT.NgaySua < @Tomorrow THEN CT.NgaySua END AS Sua
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                WHERE ISNULL(CT.IsDeleted, 0) = 0 AND CT.CongViecId IS NOT NULL
                        AND ((CT.NgayTao >= @Today AND CT.NgayTao < @Tomorrow) OR (CT.NgaySua >= @Today AND CT.NgaySua < @Tomorrow))
                UNION ALL
                SELECT L.CongViecId,
                       CASE WHEN L.NgayTao >= @Today AND L.NgayTao < @Tomorrow THEN L.NgayTao END,
                       CASE WHEN L.NgaySua >= @Today AND L.NgaySua < @Tomorrow THEN L.NgaySua END
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI L
                WHERE ISNULL(L.IsDeleted, 0) = 0 AND L.CongViecId IS NOT NULL
                        AND ((L.NgayTao >= @Today AND L.NgayTao < @Tomorrow) OR (L.NgaySua >= @Today AND L.NgaySua < @Tomorrow))
                UNION ALL
                SELECT PH.LienKetId, NULL, PH.NgayGui
                FROM dbo.DUAN_QUANLYCONGVIEC_PHANHOI PH
                WHERE ISNULL(PH.IsDeleted, 0) = 0 AND PH.LienKetId IS NOT NULL AND PH.NgayGui >= @Today AND PH.NgayGui < @Tomorrow
        ) X
        GROUP BY X.CongViecId;

        CREATE TABLE #CTMAX
        (
                CongViecId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                NgayHoanThanhMax DATETIME NULL
        );
        IF @FilterTuNgay IS NOT NULL   -- ngày kết thúc kỳ (KY.Ket) chỉ dùng khi có Từ ngày
                INSERT INTO #CTMAX(CongViecId, NgayHoanThanhMax)
                SELECT CT.CongViecId, MAX(CT.NgayHoanThanh)
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                WHERE ISNULL(CT.IsDeleted, 0) = 0 AND CT.CongViecId IS NOT NULL AND CT.NgayHoanThanh IS NOT NULL
                GROUP BY CT.CongViecId;

        CREATE TABLE #FILTERED
        (
                Id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
                SortDate DATETIME NULL,
                IsLanhDao BIT NOT NULL
        );
        INSERT INTO #FILTERED(Id, SortDate, IsLanhDao)
        SELECT
                CV.Id,
                COALESCE(ACTIVITY.NgaySuaHomNay, ACTIVITY.NgayTaoHomNay, CV.NgaySua, CV.NgayTao) AS SortDate,
                LD.IsLanhDao
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        LEFT JOIN #DA DA ON DA.Id = CV.DuAnId
        LEFT JOIN #TK NTH ON NTH.Id = CV.NguoiThucHienId AND NTH.Xoa = 0
        LEFT JOIN #CTMAX CTDATE ON CTDATE.CongViecId = CV.Id
        LEFT JOIN #HD HD ON HD.CongViecId = CV.Id
              CROSS APPLY (SELECT COALESCE(CV.ThucTeTuNgay, CV.DuKienTuNgay, CV.NgayTao) AS Bat) KY0
              CROSS APPLY (SELECT KY0.Bat, CASE WHEN CV.TrangThaiId = 6 AND CV.NgayHoanThanh IS NOT NULL AND (CV.ThucTeDenNgay IS NULL OR CV.NgayHoanThanh > CV.ThucTeDenNgay) THEN CV.NgayHoanThanh ELSE COALESCE(CV.ThucTeDenNgay, CV.NgayHoanThanh, CTDATE.NgayHoanThanhMax, CV.DuKienDenNgay, KY0.Bat) END AS Ket) KY
        CROSS APPLY
        (
                SELECT
                        CASE WHEN CV.NgayTao >= @Today AND CV.NgayTao < @Tomorrow AND (HD.TaoHN IS NULL OR CV.NgayTao > HD.TaoHN) THEN CV.NgayTao ELSE HD.TaoHN END AS NgayTaoHomNay,
                        CASE WHEN CV.NgaySua >= @Today AND CV.NgaySua < @Tomorrow AND (HD.SuaHN IS NULL OR CV.NgaySua > HD.SuaHN) THEN CV.NgaySua ELSE HD.SuaHN END AS NgaySuaHomNay
        ) ACTIVITY
        CROSS APPLY
        (
                SELECT CAST(CASE
                        WHEN @IsCEO = 1 THEN 1
                        WHEN CV.NguoiThucHienId = @iUserNameId THEN 1
                        WHEN CV.NguoiKiemTraId = @iUserNameId THEN 1
                        WHEN CV.AssignTo = @iUserNameId THEN 1
                        WHEN DA.NguoiChuTriId = @iUserNameId THEN 1
                        WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiKiemTraId) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.AssignTo) THEN 1
                        WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = DA.NguoiChuTriId) THEN 1
                        ELSE 0 END AS BIT) AS IsLanhDao
        ) LD
        -- 01/12/2026 (V3): nhân viên của tôi (CEO = mọi người) / tôi liên quan (thực hiện, kiểm tra, AssignTo)
        CROSS APPLY
        (
                SELECT
                        CAST(CASE WHEN CV.NguoiThucHienId IS NULL THEN 0
                                  WHEN @IsCEO = 1 THEN 1
                                  WHEN NTH.NguoiQuanLyId = @iUserNameId THEN 1
                                  WHEN EXISTS (SELECT 1 FROM #MANAGED_USER MU WHERE MU.TaiKhoanId = CV.NguoiThucHienId) THEN 1
                                  ELSE 0 END AS BIT) AS IsNV,
                        CAST(CASE WHEN CV.NguoiThucHienId = @iUserNameId OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId THEN 1 ELSE 0 END AS BIT) AS LQ
        ) QV
        WHERE ISNULL(CV.IsDeleted, 0) = 0
                AND (@iDuAnId IS NULL OR CV.DuAnId = @iDuAnId)
                AND (@iGiaiDoanId IS NULL OR CV.GiaiDoanId = @iGiaiDoanId)
                AND (@iCongViecTrongGiaiDoanId IS NULL OR CV.CongViecGiaiDoanId = @iCongViecTrongGiaiDoanId)
                AND (ISNULL(@iTrangThaiId, 0) = 0 OR CV.TrangThaiId = @iTrangThaiId)
                AND (@iNguoiThucHienId IS NULL OR CV.NguoiThucHienId = @iNguoiThucHienId)
                AND (@iNguoiKiemTraId IS NULL OR CV.NguoiKiemTraId = @iNguoiKiemTraId)
                AND (@iAssignTo IS NULL OR CV.AssignTo = @iAssignTo)
                AND (@iPhongBanId IS NULL OR NTH.PhongBanId = @iPhongBanId)
                -- 01/12/2026: lọc ngày theo GIAO NHAU khoảng thời gian của việc [bắt đầu, kết thúc] với kỳ chọn, hoặc có chi tiết hoàn thành trong kỳ.
                -- (Trước: việc phải nằm trọn trong kỳ và lấy Ngày tạo làm ngày kết thúc → việc đang làm xuyên kỳ bị loại, việc tương lai lại lọt vào.)
                AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NULL OR (KY.Bat < @FilterDenNgayExclusive AND KY.Ket >= @FilterTuNgay)
                     OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTK WHERE CTK.CongViecId = CV.Id AND ISNULL(CTK.IsDeleted, 0) = 0 AND CTK.NgayHoanThanh >= @FilterTuNgay AND CTK.NgayHoanThanh < @FilterDenNgayExclusive))
                AND (@FilterTuNgay IS NULL OR @FilterDenNgayExclusive IS NOT NULL OR KY.Ket >= @FilterTuNgay)
                AND (@FilterDenNgayExclusive IS NULL OR @FilterTuNgay IS NOT NULL OR KY.Bat < @FilterDenNgayExclusive)
                AND
                (
                        @iTextSearch IS NULL
                        OR CV.TenCongViec LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                        OR DA.TenDuAn LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                        OR NTH.HoLot LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                        OR NTH.Ten LIKE (N'%' + @iTextSearch + N'%') COLLATE Latin1_General_CI_AI
                )
                AND
                (
                        @iChuDauTu IS NULL
                        OR DA.ChuDauTu COLLATE Latin1_General_CI_AI LIKE N'%' + @iChuDauTu + N'%' COLLATE Latin1_General_CI_AI
                )
                AND (@iTinhThanhId IS NULL OR DA.TinhThanhId = @iTinhThanhId)   -- 06/12/2026: lọc tỉnh/thành
                AND
                (
                        /* 01/12/2026 (V3): tab theo định nghĩa nghiệp vụ */
                        (@iTab = 'viecden' AND CV.AssignTo = @iUserNameId AND ISNULL(CV.TrangThaiId, 0) <> 6)
                        OR (@iTab = 'choxacnhan' AND ISNULL(CV.IsXacNhan, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) <> 6
                            AND (QV.IsNV = 1 OR CV.NguoiKiemTraId = @iUserNameId OR CV.AssignTo = @iUserNameId))
                        OR (@iTab = 'theodoi' AND ISNULL(CV.TrangThaiId, 0) <> 6 AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'tracuu' AND (QV.IsNV = 1 OR QV.LQ = 1))
                        OR (@iTab = 'hoanthanh' AND CV.TrangThaiId = 6 AND (QV.IsNV = 1 OR QV.LQ = 1) AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTX WHERE CTX.CongViecId = CV.Id AND ISNULL(CTX.IsDeleted, 0) = 0 AND CTX.TrangThaiId = 6))   -- 03/12: phải có việc con hoàn thành
                        OR (@iTab = 'canhan' AND CV.NguoiThucHienId = @iUserNameId)
                        OR (@iTab = 'chuaxacdinh' AND (CV.NguoiThucHienId IS NULL OR (CV.TrangThaiId = 6 AND (QV.IsNV = 1 OR QV.LQ = 1) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTX WHERE CTX.CongViecId = CV.Id AND ISNULL(CTX.IsDeleted, 0) = 0 AND CTX.TrangThaiId = 6))))   -- 03/12: + hoàn thành mà không có việc con hoàn thành   -- phạm vi xem như cũ (khối dưới)
                )
                AND
                (
                        (@iTab IS NOT NULL AND @iTab <> 'chuaxacdinh') OR
                        LD.IsLanhDao = 1
                        OR EXISTS
                        (
                                SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CTQ
                                WHERE CTQ.CongViecId = CV.Id AND ISNULL(CTQ.IsDeleted, 0) = 0 AND CTQ.NguoiTao = @Username
                        )
                        OR EXISTS
                        (
                                SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI LQ
                                WHERE LQ.CongViecId = CV.Id AND ISNULL(LQ.IsDeleted, 0) = 0 AND LQ.NguoiTao = @Username
                        )
                )
                AND (@iIsLanhDao IS NULL OR LD.IsLanhDao = @iIsLanhDao)
                AND (@iIsXacNhan IS NULL OR ISNULL(CV.IsXacNhan, 0) = @iIsXacNhan)
                AND (@iTab = 'chuaxacdinh' OR @iChuaXacDinh IS NULL OR (@iChuaXacDinh = 1 AND CV.NguoiThucHienId IS NULL) OR (@iChuaXacDinh = 0 AND CV.NguoiThucHienId IS NOT NULL))
                /* 01/12/2026: LỌC NHANH kế thừa tab (Base/AMIS/ClickUp) — dùng lại tham số @iTrangThai (trước đây không dùng), giá trị lạ = bỏ qua.
                   Cùng điều kiện với sp_QCV_PhanViec_DemNhanh (đếm số trên từng ô lọc nhanh). */
                AND (@iTrangThai IS NULL OR @iTrangThai NOT IN ('quahan', 'homnay', 'tuannay', 'khonghan', 'toigiao', 'uutien')
                     OR (@iTrangThai = 'uutien'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND ISNULL(CV.MucUuTien, 1) >= 3)
                     OR (@iTrangThai = 'quahan'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay < @Today)
                     OR (@iTrangThai = 'homnay'   AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < @Tomorrow)
                     OR (@iTrangThai = 'tuannay'  AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < DATEADD(DAY, 7, @Today))
                     OR (@iTrangThai = 'khonghan' AND ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay IS NULL)
                     OR (@iTrangThai = 'toigiao'  AND CV.NguoiTao = @Username AND (CV.NguoiThucHienId IS NULL OR CV.NguoiThucHienId <> @iUserNameId)));

        SELECT CAST(COUNT_BIG(1) AS INT) TatCa,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay < @Today THEN 1 ELSE 0 END), 0) QuaHan,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < @Tomorrow THEN 1 ELSE 0 END), 0) HomNay,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay >= @Today AND CV.DuKienDenNgay < DATEADD(DAY, 7, @Today) THEN 1 ELSE 0 END), 0) TuanNay,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND CV.DuKienDenNgay IS NULL THEN 1 ELSE 0 END), 0) KhongHan,
               ISNULL(SUM(CASE WHEN CV.NguoiTao = @Username AND (CV.NguoiThucHienId IS NULL OR CV.NguoiThucHienId <> @iUserNameId) THEN 1 ELSE 0 END), 0) ToiGiao,
               ISNULL(SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) <> 6 AND ISNULL(CV.MucUuTien, 1) >= 3 THEN 1 ELSE 0 END), 0) UuTien
        FROM #FILTERED F JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = F.Id;
        DROP TABLE #TK; DROP TABLE #DA; DROP TABLE #HD; DROP TABLE #CTMAX;
END
GO

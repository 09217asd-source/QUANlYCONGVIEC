-- chamcong_chinhly_duan_06-12.sql — cột/lọc Dự án màn «Chấm công chỉnh lý» + nhãn nguồn chấm nhanh/QR (chi tiết ở chú thích trong SP).
-- md5 TRƯỚC: DEV = PROD = 07629a015bed5fcf1d6efd3e81968352 · md5 SAU (DEV 06/12): c535996696ce3728eab88150823f3598
-- DEV: ĐÃ CHẠY 06/12 (kiểm: không lọc 920 dòng = trước; lọc dự án ASXH-BRVT 12 → 22 dòng). PROD: ĐÃ CHẠY 06/12 (chamcong_chinhly_duan_PROD_06-12.sql, md5 DEV = PROD).
-- Sao lưu: _saoluu_sp_CHAMCONGCHINHLY_GetListPaging_truoc_06-12.sql
GO
/* =====================================================================================================================
   06/12/2026 — CỘT + LỌC «DỰ ÁN» (chấm công chỉnh lý theo từng dự án / tất cả dự án) + NHÃN NGUỒN CHẤM NHANH / QR
   - Tham số mới @iDuAnId UNIQUEIDENTIFIER = NULL (đặt TRƯỚC @oTotalRow — DATABASECONNECT ghép EXEC theo vị trí). NULL = tất cả dự án.
   - Cột mới MaDuAn: mã dự án của lượt, nhiều dự án nối «, ». Dự án của một lượt (người·ngày) = hợp của:
       a) CL_CHAMNHANH_LOG (KetQua 'OK', Loai VAO/RA) gắn lượt: DuLieuChamCongId = Id lượt, hoặc cùng nhân sự + ngày
          (chấm nhanh / QR ghi DuAnId trong nhật ký; bảng CHINHLY_DULIEUCHAMCONG không có cột dự án);
       b) CL_CHAMNHANH_NGAY cùng nhân sự + ngày (tự chấm / tự khai, trừ TrangThai 9 = từ chối);
       c) CHAMCONGNHANSUCHINHLY.DuAnId cùng nhân sự + ngày có sản lượng / giờ công > 0 (bảng công theo dự án — cùng điều kiện nhánh 2).
     Nhân sự của lượt = NhanSuId, dòng nhập file chỉ có CCCD → tra THONGTINNHANSU theo CCCD (DEV: 840/907 dòng chỉ có CCCD).
   - Lọc dự án áp SAU khi dựng đủ 2 nhánh (để nhánh «theo ca» không sinh dòng ảo cho người·ngày đã có giờ máy ở dự án khác).
   - Nguon: lượt có nhật ký chấm nhanh → «Chấm nhanh (thẻ QR / QR điểm chung / chấm hộ / điện thoại)» thay cho «Máy chấm công / nhập file».
   - md5 (UTF-16LE OBJECT_DEFINITION) TRƯỚC: DEV = PROD = 07629a015bed5fcf1d6efd3e81968352. SAU (DEV): xem cuối tệp chạy.
   DEV: ĐÃ CHẠY 06/12. PROD: ĐÃ CHẠY 06/12, md5 DEV = PROD.
   ===================================================================================================================== */
/* =====================================================================================================================
   04/12/2026 — CHẤM CÔNG THEO CA KHI CÓ SẢN LƯỢNG (nhân sự chỉnh lý / thời vụ số hoá)
   Quy ước (người dùng 04/12): «có sản lượng là có chấm công theo ca». File BM12 không có giờ vào/ra; hệ thống chưa có dữ liệu máy
   chấm công cho chỉnh lý (CHINHLY_DULIEUCHAMCONG trống) → màn «Dữ liệu chấm công chỉnh lý» hiển thị thêm dòng THEO CA cho mỗi
   người·ngày có kết quả ở «Chấm công nhân sự chỉnh lý» (khối lượng / giờ công > 0) mà chưa có giờ vào/ra.
   Giờ vào/ra = «Ca hành chính» (DM_CALAMVIEC, ký hiệu HC; không có thì 08:00–17:15). KHÔNG ghi vào bảng gốc — dòng ảo, Nguon cho biết.
   Có dữ liệu máy / import thật cho người·ngày đó thì dùng dữ liệu thật (Nguon = 'Máy chấm công / nhập file').
   CREATE OR ALTER — chạy y hệt DEV + PROD. Bản cũ: _saoluu_sp_CHAMCONGCHINHLY_GetListPaging_PROD_truoc_04-12.sql (DEV giống hệt).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGCHINHLY_GetListPaging]
    @iTuNgay      DATETIME = NULL,
    @iDenNgay     DATETIME = NULL,
    @iTextSearch  NVARCHAR(4000),
    @iPageIndex   INT,
    @iRowsPerPage INT,
    @iDuAnId      UNIQUEIDENTIFIER = NULL,   -- 06/12: lọc dự án (NULL = tất cả)
    @oTotalRow    BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CaVao TIME = '08:00', @CaRa TIME = '17:15';
    SELECT TOP 1 @CaVao = ISNULL(ThoiGianBatDau, @CaVao), @CaRa = ISNULL(ThoiGianKetThuc, @CaRa)
    FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1
    ORDER BY CASE WHEN KyHieu = 'HC' THEN 0 ELSE 1 END, NgayTao;

    -- 1) dữ liệu giờ vào/ra thật (máy chấm công / nhập file) — như trước
    SELECT DL.Id, DL.NhanSuId, DL.MaNhanSu, DL.Ngay, DL.GioVao, DL.GioRa, DL.NgayTao, DL.NguoiTao, DL.NgaySua, DL.NguoiSua,
           DL.NgayXoa, DL.NguoiXoa, DL.IsDeleted, DL.CCCD, ns.HoTen, CAST(N'Máy chấm công / nhập file' AS NVARCHAR(400)) AS Nguon,
           CAST(NULL AS NVARCHAR(400)) AS MaDuAn   -- 06/12
    INTO #TEMP
    FROM CHINHLY_DULIEUCHAMCONG DL
    LEFT JOIN dbo.THONGTINNHANSU AS ns ON ns.Id = DL.NhanSuId AND ns.IsDeleted = 0
    WHERE ISNULL(DL.IsDeleted, 0) = 0
      AND (ISNULL(@iTextSearch, '') = '' OR DL.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR ns.HoTen LIKE N'%' + @iTextSearch + '%' OR DL.CCCD LIKE N'%' + @iTextSearch + '%')
      AND (@iTuNgay IS NULL OR CAST(DL.Ngay AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(DL.Ngay AS DATE) <= CAST(@iDenNgay AS DATE));

    -- 2) có sản lượng / giờ công ở «Chấm công nhân sự chỉnh lý» mà chưa có giờ vào/ra → chấm công theo ca
    INSERT #TEMP
    SELECT CAST(MIN(CAST(c.Id AS CHAR(36))) AS UNIQUEIDENTIFIER), c.NhanSuId, ISNULL(MAX(ns.MaNhanSu), N''), CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME),
           CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME) + CAST(@CaVao AS DATETIME), CAST(CAST(c.NgayChamCong AS DATE) AS DATETIME) + CAST(@CaRa AS DATETIME),
           ISNULL(MIN(c.NgayTao), GETDATE()), N'theo-ca', ISNULL(MAX(c.NgaySua), ISNULL(MIN(c.NgayTao), GETDATE())), ISNULL(MAX(c.NguoiSua), N'theo-ca'), NULL, NULL, CAST(0 AS BIT), MAX(ns.CCCD), MAX(ns.HoTen),
           LEFT(N'Theo ca (có sản lượng: ' + STRING_AGG(CAST(d.MaDuAn AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY d.MaDuAn) + N')', 400),
           CAST(NULL AS NVARCHAR(400))
    FROM dbo.CHAMCONGNHANSUCHINHLY c
    JOIN dbo.THONGTINNHANSU ns ON ns.Id = c.NhanSuId AND ns.IsDeleted = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE c.IsDeleted = 0
      AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                  AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) + ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0)
      AND NOT EXISTS (SELECT 1 FROM #TEMP t WHERE (t.NhanSuId = c.NhanSuId OR (NULLIF(t.CCCD, N'') IS NOT NULL AND t.CCCD = ns.CCCD)) AND CAST(t.Ngay AS DATE) = CAST(c.NgayChamCong AS DATE))   -- dữ liệu máy có thể chỉ có CCCD
      AND (ISNULL(@iTextSearch, '') = '' OR ns.MaNhanSu LIKE N'%' + @iTextSearch + '%' OR ns.HoTen LIKE N'%' + @iTextSearch + '%' OR ns.CCCD LIKE N'%' + @iTextSearch + '%')
      AND (@iTuNgay IS NULL OR CAST(c.NgayChamCong AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(c.NgayChamCong AS DATE) <= CAST(@iDenNgay AS DATE))
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);

    -- 3) 06/12: dự án của từng lượt (xem đầu tệp) + nhãn nguồn chấm nhanh / QR
    SELECT t.Id, CAST(t.Ngay AS DATE) AS Ngay,
           ISNULL(t.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.IsDeleted = 0 AND NULLIF(t.CCCD, N'') IS NOT NULL AND x.CCCD = t.CCCD ORDER BY x.NgayTao)) AS NsId
    INTO #LUOT FROM #TEMP t;

    CREATE TABLE #DA (Id UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL);
    INSERT #DA (Id, DuAnId)
    SELECT DISTINCT u.Id, x.DuAnId
    FROM #LUOT u
    CROSS APPLY (
        SELECT l.DuAnId FROM dbo.CL_CHAMNHANH_LOG l
        WHERE l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA') AND l.DuAnId IS NOT NULL
          AND (l.DuLieuChamCongId = u.Id OR (u.NsId IS NOT NULL AND l.NhanSuId = u.NsId AND l.Ngay = u.Ngay))
        UNION
        SELECT n.DuAnId FROM dbo.CL_CHAMNHANH_NGAY n
        WHERE u.NsId IS NOT NULL AND n.NhanSuId = u.NsId AND n.Ngay = u.Ngay AND ISNULL(n.TrangThai, 0) <> 9 AND n.DuAnId IS NOT NULL
        UNION
        SELECT c.DuAnId FROM dbo.CHAMCONGNHANSUCHINHLY c
        WHERE u.NsId IS NOT NULL AND c.NhanSuId = u.NsId AND c.IsDeleted = 0 AND c.DuAnId IS NOT NULL AND CAST(c.NgayChamCong AS DATE) = u.Ngay
          AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v WHERE v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                      AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) + ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0)
    ) x;

    IF @iDuAnId IS NOT NULL
        DELETE t FROM #TEMP t WHERE NOT EXISTS (SELECT 1 FROM #DA a WHERE a.Id = t.Id AND a.DuAnId = @iDuAnId);

    UPDATE t SET MaDuAn = LEFT(m.Ma, 400)
    FROM #TEMP t
    CROSS APPLY (SELECT STRING_AGG(CAST(q.MaDuAn AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY q.MaDuAn) AS Ma
                 FROM (SELECT DISTINCT d.MaDuAn FROM #DA a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
                       WHERE a.Id = t.Id AND NULLIF(d.MaDuAn, N'') IS NOT NULL) q) m;

    UPDATE t SET Nguon = LEFT(N'Chấm nhanh (' + m.Cach + N')', 400)
    FROM #TEMP t
    JOIN #LUOT u ON u.Id = t.Id
    CROSS APPLY (SELECT STRING_AGG(CAST(q.Ten AS NVARCHAR(MAX)), N', ') AS Cach
                 FROM (SELECT DISTINCT CASE l.CachCham WHEN 'QR' THEN N'thẻ QR' WHEN 'DIEM' THEN N'QR điểm chung' WHEN 'HO' THEN N'chấm hộ'
                                                        WHEN 'TK' THEN N'điện thoại' ELSE l.CachCham END AS Ten
                       FROM dbo.CL_CHAMNHANH_LOG l
                       WHERE l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                         AND (l.DuLieuChamCongId = t.Id OR (u.NsId IS NOT NULL AND l.NhanSuId = u.NsId AND l.Ngay = u.Ngay))) q) m
    WHERE ISNULL(t.NguoiTao, '') <> 'theo-ca' AND m.Cach IS NOT NULL;

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *
    FROM #TEMP
    ORDER BY Ngay DESC, MaNhanSu, HoTen
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;
END

GO

/* =====================================================================================================================
   13/12/2026 — TỐC ĐỘ «Dữ liệu chấm công lao động» (/ChamCongNhanVien): PROD 1–2 s khi Từ ngày trống.
     - Ghép mã dự án (STRING_AGG) + nhãn nguồn chấm nhanh chỉ cho các lượt của TRANG (trước: toàn bộ lịch sử rồi mới cắt 50 dòng).
     - #DA (dự án từng lượt, quét CL_CHAMNHANH_LOG) chỉ tính cho mọi lượt khi cần lọc theo dự án; không lọc → chỉ lượt của trang.
     - Kết quả, cột, tổng số dòng như cũ; thêm Id làm khoá phụ khi sắp xếp để trang ổn định khi trùng (Ngay, MaNhanSu, HoTen).
   Phục hồi: DOCUMENTS/ChamCong/_saoluu_sp_CHAMCONGCHINHLY_GetListPaging_truoc_13-12.sql (bản 08/12, DEV = PROD md5 A9CBE759).
   DEV: ĐÃ CHẠY 13/12. PROD: ĐÃ CHẠY 13/12 (chủ dự án «Chạy PROD»), md5 DEV = PROD C2C0A9FF.
   ===================================================================================================================== */

/* =====================================================================================================================
   08/12/2026 — BƯỚC 5 «Dữ liệu chấm công lao động»: KHOÁ THEO «DỰ ÁN CỦA TÔI» KHI KHÔNG CHỌN DỰ ÁN
   Yêu cầu chủ dự án: trong module Chấm công – Sản lượng, mỗi màn chỉ hiện dự án người dùng được giao quản lý chấm công.
   Trước nay sp_CHAMCONGCHINHLY_GetListPaging khi @iDuAnId = NULL (ô «Tất cả dự án») trả về MỌI dự án → lỗ hổng cho
   người quản lý chấm công chỉ phụ trách vài dự án.
   CHÍNH SÁCH (an toàn, không phá kế toán toàn quyền):
     - Thêm tham số @iUserName NVARCHAR(100) = NULL (đặt TRƯỚC @oTotalRow; truyền theo tên ở service).
     - CHỈ lọc khi: @iDuAnId IS NULL  VÀ  @iUserName không rỗng  VÀ  dbo.fn_HT_LaCeoDonVi(@iUserName) = 0
       VÀ người dùng CÓ overlay quản lý chấm công còn hiệu lực (CL_CHAMNHANH_QUANLY).
       → chỉ giữ lượt thuộc dự án họ quản lý (q.DuAnId = dự án, hoặc q.DuAnId IS NULL = quản lý mọi dự án → vẫn thấy tất cả).
     - ceo/admin (fn_HT_LaCeo=1) và người KHÔNG có overlay (kế toán thường) → KHÔNG đổi, thấy toàn bộ như trước.
     - Chọn một dự án cụ thể (@iDuAnId != NULL) → giữ nguyên nhánh cũ.
   LƯU Ý: dùng chung fn_HT_LaCeo + fn_CL_CHAMNHANH_QL_HopLe (đã có, dùng trong sp_CL_DUAN_CuaToi).
   Reversible: bỏ khối «08/12» là về hành vi cũ. CREATE OR ALTER — chạy y hệt DEV + PROD.
   DEV: ĐÃ CHẠY 08/12. PROD: CHƯA — chỉ khi chủ dự án nói rõ «Chạy lên PROD» (chạy SQL PROD TRƯỚC khi deploy BE truyền @iUserName).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGCHINHLY_GetListPaging]
    @iTuNgay      DATETIME = NULL,
    @iDenNgay     DATETIME = NULL,
    @iTextSearch  NVARCHAR(4000),
    @iPageIndex   INT,
    @iRowsPerPage INT,
    @iDuAnId      UNIQUEIDENTIFIER = NULL,   -- 06/12: lọc dự án (NULL = tất cả)
    @iUserName    NVARCHAR(100) = NULL,      -- 08/12: lọc theo «dự án của tôi» khi là quản lý chấm công (không phải ceo)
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
      AND (ISNULL(@iTextSearch, '') = '' OR DL.MaNhanSu LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR ns.HoTen LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR DL.CCCD LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI)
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
      AND (ISNULL(@iTextSearch, '') = '' OR ns.MaNhanSu LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR ns.HoTen LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI OR ns.CCCD LIKE (N'%' + @iTextSearch + '%') COLLATE Latin1_General_CI_AI)
      AND (@iTuNgay IS NULL OR CAST(c.NgayChamCong AS DATE) >= CAST(@iTuNgay AS DATE))
      AND (@iDenNgay IS NULL OR CAST(c.NgayChamCong AS DATE) <= CAST(@iDenNgay AS DATE))
    GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);

    -- 3) 06/12: dự án của từng lượt (xem đầu tệp) + nhãn nguồn chấm nhanh / QR
    SELECT t.Id, CAST(t.Ngay AS DATE) AS Ngay,
           ISNULL(t.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.IsDeleted = 0 AND NULLIF(t.CCCD, N'') IS NOT NULL AND x.CCCD = t.CCCD ORDER BY x.NgayTao)) AS NsId
    INTO #LUOT FROM #TEMP t;

    CREATE TABLE #DA (Id UNIQUEIDENTIFIER NOT NULL, DuAnId UNIQUEIDENTIFIER NOT NULL, INDEX IX_DA CLUSTERED (Id, DuAnId));
    -- 13/12/2026: #DA cho MỌI lượt chỉ cần khi phải lọc theo dự án (chọn dự án / quản lý chấm công không phải ceo);
    --   không lọc → tính sau khi cắt trang, chỉ cho các lượt của trang (kết quả như cũ, nhanh hơn).
    --   Lọc «dự án của tôi» (08/12) chỉ khi: không chọn dự án + có người dùng + không phải ceo đơn vị + không có chức năng «mọi dự án»
    --   + CÓ overlay quản lý chấm công còn hiệu lực (không có overlay thì trước nay cũng không xoá dòng nào).
    DECLARE @nsQL UNIQUEIDENTIFIER = NULL, @HnQL DATE = CAST(GETDATE() AS DATE), @LocQL BIT = 0;
    IF @iDuAnId IS NULL AND NULLIF(LTRIM(RTRIM(ISNULL(@iUserName, N''))), N'') IS NOT NULL AND dbo.fn_HT_LaCeoDonVi(@iUserName) = 0 AND dbo.fn_HT_CoChucNang(@iUserName, 'chamcongchinhly_moiduancontroller') = 0
    BEGIN
        SET @nsQL = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
        IF @nsQL IS NOT NULL AND EXISTS (
                SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q
                WHERE q.NhanSuId = @nsQL AND q.TrangThai = 1
                  AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HnQL) = 1))
            SET @LocQL = 1;
    END
    DECLARE @CanLocDA BIT = CASE WHEN @iDuAnId IS NOT NULL OR @LocQL = 1 THEN 1 ELSE 0 END;
    IF @CanLocDA = 1
    BEGIN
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
    END

    IF @iDuAnId IS NOT NULL
        DELETE t FROM #TEMP t WHERE NOT EXISTS (SELECT 1 FROM #DA a WHERE a.Id = t.Id AND a.DuAnId = @iDuAnId);

    /* 08/12/2026: khong chon du an + nguoi dung la QUAN LY CHAM CONG DU AN (khong phai ceo) -> chi giu lot thuoc du an ho quan ly.
       ceo/admin + nguoi khong co overlay giu nguyen toan bo. */
    IF @LocQL = 1
    BEGIN
            DELETE t FROM #TEMP t
            WHERE NOT EXISTS (
                SELECT 1 FROM #DA a
                WHERE a.Id = t.Id
                  AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q
                              WHERE q.NhanSuId = @nsQL AND q.TrangThai = 1
                                AND (q.DuAnId IS NULL OR q.DuAnId = a.DuAnId)
                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HnQL) = 1)));
    END

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    -- 13/12/2026: CẮT TRANG TRƯỚC rồi mới ghép mã dự án + nhãn nguồn cho các lượt của trang (trước ghép cho toàn bộ lịch sử: 1,2 s).
    --   Thứ tự giữ nguyên (Ngay DESC, MaNhanSu, HoTen), thêm Id cuối để trang ổn định khi trùng.
    SELECT t.*, ROW_NUMBER() OVER (ORDER BY t.Ngay DESC, t.MaNhanSu, t.HoTen, t.Id) AS SbStt
    INTO #PG
    FROM #TEMP t
    ORDER BY t.Ngay DESC, t.MaNhanSu, t.HoTen, t.Id
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    IF @CanLocDA = 0
    INSERT #DA (Id, DuAnId)
    SELECT DISTINCT u.Id, x.DuAnId
    FROM #LUOT u
    JOIN #PG p ON p.Id = u.Id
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



    UPDATE t SET MaDuAn = LEFT(m.Ma, 400)
    FROM #PG t
    CROSS APPLY (SELECT STRING_AGG(CAST(q.MaDuAn AS NVARCHAR(MAX)), N', ') WITHIN GROUP (ORDER BY q.MaDuAn) AS Ma
                 FROM (SELECT DISTINCT d.MaDuAn FROM #DA a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
                       WHERE a.Id = t.Id AND NULLIF(d.MaDuAn, N'') IS NOT NULL) q) m;

    UPDATE t SET Nguon = LEFT(N'Chấm nhanh (' + m.Cach + N')', 400)
    FROM #PG t
    JOIN #LUOT u ON u.Id = t.Id
    CROSS APPLY (SELECT STRING_AGG(CAST(q.Ten AS NVARCHAR(MAX)), N', ') AS Cach
                 FROM (SELECT DISTINCT CASE l.CachCham WHEN 'QR' THEN N'thẻ QR' WHEN 'DIEM' THEN N'QR điểm chung' WHEN 'HO' THEN N'chấm hộ'
                                                        WHEN 'TK' THEN N'điện thoại' ELSE l.CachCham END AS Ten
                       FROM dbo.CL_CHAMNHANH_LOG l
                       WHERE l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')
                         AND (l.DuLieuChamCongId = t.Id OR (u.NsId IS NOT NULL AND l.NhanSuId = u.NsId AND l.Ngay = u.Ngay))) q) m
    WHERE ISNULL(t.NguoiTao, '') <> 'theo-ca' AND m.Cach IS NOT NULL;

    SELECT Id, NhanSuId, MaNhanSu, Ngay, GioVao, GioRa, NgayTao, NguoiTao, NgaySua, NguoiSua,
           NgayXoa, NguoiXoa, IsDeleted, CCCD, HoTen, Nguon, MaDuAn
    FROM #PG
    ORDER BY SbStt;
END

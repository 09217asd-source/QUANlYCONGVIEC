/* 02/12/2026 — THỐNG KÊ NHÂN SỰ Ở MÁY CHỦ (quy mô ~100.000 người)
   Trước: Thông tin nhân sự (cây đơn vị, tab Sắp đến hạn, tab Trình độ) và Dashboard nhân sự TẢI TOÀN BỘ hồ sơ về trình duyệt (pageSize 100000 / vòng lặp 1000)
   → 100.000 người = hàng chục MB JSON, treo trình duyệt. Nay: một SP đếm / cảnh báo ở máy chủ, danh sách cảnh báo có phân trang.
   - Chỉ mục lọc THONGTINNHANSU (bảng trước chỉ có PK).
   - sp_HR_NhanSu_ThongKe @ThamSo JSON, @Nguoi:
       Lọc (như sp_THONGTINNHANSU_GetListPaging): DonViId, PhongBanId, LoaiNhanVienId, LoaiNhanVienIds (csv), TrangThaiLamViec (1 đang làm · 2 nghỉ · null tất cả),
            TrangThaiTraLuong (1 có lương · 2 không), TextSearch (họ tên / CCCD / mã).
       Trả: Tong · TheoTrangThai{DangLam,NghiViec} (bỏ qua lọc trạng thái) · TheoLoai[{Id,Ten,So}] (bỏ qua lọc loại) · TraLuong{Co,Khong} (bỏ qua lọc lương)
            · TheoPhongBan[{DonViId,PhongBanId,So}] (cho số trên cây) · TheoTrinhDo[{Ten,So}] · CanhBao[{Ma,Ten,So}] (người ĐANG LÀM)
            · DenHan{SoNgay,HopDong,QuaHan,Luong} (tab Sắp đến hạn, $.SoNgay mặc định 60)
            · nếu có $.CanhBao (mã cảnh báo hoặc DENHAN_HD / DENHAN_LUONG): DanhSach[{Id,MaNhanSu,HoTen,PhongBan,Ngay,SoNgay,ChiTiet}] + TongDanhSach, phân trang $.Trang/$.SoDong.
   Chạy DEV + PROD (đọc, không ghi dữ liệu). */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND name = 'IX_THONGTINNHANSU_Loc')
    CREATE NONCLUSTERED INDEX IX_THONGTINNHANSU_Loc ON dbo.THONGTINNHANSU (IsDeleted, IsActived, DonViId, PhongBanId, LoaiNhanVienId)
    INCLUDE (MucLuong, NgaySua, NgayTao, NgayKetThucHopDong, NgaySinh, NgayVaoCty, TrinhDoChuyenMonId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND name = 'IX_THONGTINNHANSU_SapXep')
    CREATE NONCLUSTERED INDEX IX_THONGTINNHANSU_SapXep ON dbo.THONGTINNHANSU (NgaySua DESC, NgayTao DESC) INCLUDE (IsDeleted, IsActived);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NhanSu_ThongKe
    @ThamSo NVARCHAR(MAX) = NULL, @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @dv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.DonViId') AS UNIQUEIDENTIFIER),
            @pb UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.PhongBanId') AS UNIQUEIDENTIFIER),
            @loai INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.LoaiNhanVienId') AS INT),
            @loais NVARCHAR(200) = NULLIF(JSON_VALUE(@ThamSo, '$.LoaiNhanVienIds'), N''),
            @tt INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.TrangThaiLamViec') AS INT),
            @luong INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.TrangThaiTraLuong') AS INT),
            @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@ThamSo, '$.TextSearch'))), N''),
            @cb VARCHAR(30) = NULLIF(JSON_VALUE(@ThamSo, '$.CanhBao'), ''),
            @soNgay INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.SoNgay') AS INT), 60),
            @trang INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.Trang') AS INT), 1),
            @soDong INT = ISNULL(TRY_CAST(JSON_VALUE(@ThamSo, '$.SoDong') AS INT), 20),
            @homNay DATE = CAST(GETDATE() AS DATE);
    IF @dv = '00000000-0000-0000-0000-000000000000' SET @dv = NULL;
    IF @pb = '00000000-0000-0000-0000-000000000000' SET @pb = NULL;
    IF @tt NOT IN (1, 2) SET @tt = NULL;
    IF @luong NOT IN (1, 2) SET @luong = NULL;
    IF @trang < 1 SET @trang = 1; IF @soDong < 1 OR @soDong > 200 SET @soDong = 20;
    DECLARE @dsLoai TABLE (Id INT PRIMARY KEY);
    IF @loais IS NOT NULL INSERT @dsLoai SELECT DISTINCT TRY_CONVERT(INT, value) FROM STRING_SPLIT(@loais, N',') WHERE TRY_CONVERT(INT, value) IS NOT NULL;

    -- nền: lọc đơn vị / tìm kiếm (KHÔNG lọc trạng thái / loại / lương để đếm theo từng chiều)
    SELECT n.Id, n.MaNhanSu, n.HoTen, n.DonViId, n.PhongBanId, n.LoaiNhanVienId,
           DangLam = CAST(CASE WHEN n.IsActived = 1 THEN 1 ELSE 0 END AS BIT), CoLuong = CAST(CASE WHEN n.MucLuong > 0 THEN 1 ELSE 0 END AS BIT),
           HetHD = CAST(n.NgayKetThucHopDong AS DATE), NgaySinh = CAST(n.NgaySinh AS DATE), NgayVao = CAST(n.NgayVaoCty AS DATE), n.TrinhDoChuyenMonId,
           ThieuCCCD = CAST(CASE WHEN NULLIF(LTRIM(RTRIM(n.CCCD)), N'') IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuSTK = CAST(CASE WHEN n.MucLuong > 0 AND NULLIF(LTRIM(RTRIM(n.SoTaiKhoan)), N'') IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuMST = CAST(CASE WHEN NULLIF(LTRIM(RTRIM(n.MaSoThueCaNhan)), N'') IS NULL THEN 1 ELSE 0 END AS BIT),
           ThieuLH = CAST(CASE WHEN NULLIF(LTRIM(RTRIM(n.SoDienThoai)), N'') IS NULL AND NULLIF(LTRIM(RTRIM(n.Email)), N'') IS NULL THEN 1 ELSE 0 END AS BIT)
    INTO #B
    FROM dbo.THONGTINNHANSU n
    WHERE (n.IsDeleted = 0 OR n.IsDeleted IS NULL)
      AND (@dv IS NULL OR n.DonViId = @dv) AND (@pb IS NULL OR n.PhongBanId = @pb)
      AND (@tim IS NULL OR n.HoTen LIKE N'%' + @tim + N'%' OR n.CCCD LIKE N'%' + @tim + N'%' OR n.MaNhanSu LIKE N'%' + @tim + N'%')
    OPTION (RECOMPILE);

    -- sinh nhật / mốc vào công ty kế tiếp (DATEADD YEAR tự xử lý 29/02)
    ALTER TABLE #B ADD SinhNhat DATE NULL, MocVao DATE NULL;
    UPDATE #B SET SinhNhat = CASE WHEN NgaySinh IS NULL THEN NULL WHEN DATEADD(YEAR, DATEDIFF(YEAR, NgaySinh, @homNay), NgaySinh) < @homNay THEN DATEADD(YEAR, DATEDIFF(YEAR, NgaySinh, @homNay) + 1, NgaySinh) ELSE DATEADD(YEAR, DATEDIFF(YEAR, NgaySinh, @homNay), NgaySinh) END,
                  MocVao = CASE WHEN NgayVao IS NULL OR NgayVao > @homNay THEN NULL WHEN DATEADD(YEAR, DATEDIFF(YEAR, NgayVao, @homNay), NgayVao) < @homNay THEN DATEADD(YEAR, DATEDIFF(YEAR, NgayVao, @homNay) + 1, NgayVao) ELSE DATEADD(YEAR, DATEDIFF(YEAR, NgayVao, @homNay), NgayVao) END;

    -- cờ thỏa từng chiều lọc
    ALTER TABLE #B ADD OkTT BIT NULL, OkLoai BIT NULL, OkLuong BIT NULL;
    UPDATE #B SET OkTT = CASE WHEN @tt IS NULL OR (@tt = 1 AND DangLam = 1) OR (@tt = 2 AND DangLam = 0) THEN 1 ELSE 0 END,
                  OkLoai = CASE WHEN (@loai IS NULL OR LoaiNhanVienId = @loai) AND (@loais IS NULL OR LoaiNhanVienId IN (SELECT Id FROM @dsLoai)) THEN 1 ELSE 0 END,
                  OkLuong = CASE WHEN @luong IS NULL OR (@luong = 1 AND CoLuong = 1) OR (@luong = 2 AND CoLuong = 0) THEN 1 ELSE 0 END;

    DECLARE @DMCB TABLE (Ma VARCHAR(30), Ten NVARCHAR(200), ThuTu INT);
    INSERT @DMCB VALUES ('HD_QUAHAN', N'Hợp đồng đã hết hạn', 1), ('HD_30', N'Hợp đồng hết hạn trong 30 ngày', 2), ('THUVIEC_60', N'Thử việc quá 60 ngày', 3),
                      ('SINHNHAT_7', N'Sinh nhật 7 ngày tới', 4), ('THIEU_CCCD', N'Thiếu CCCD', 5), ('THIEU_STK', N'Có lương nhưng thiếu số tài khoản', 6),
                      ('THIEU_MST', N'Thiếu mã số thuế cá nhân', 7), ('THIEU_LH', N'Thiếu số điện thoại và email', 8);

    -- danh sách cảnh báo / đến hạn (phân trang)
    SELECT b.*, Ngay = CASE @cb WHEN 'HD_QUAHAN' THEN b.HetHD WHEN 'HD_30' THEN b.HetHD WHEN 'DENHAN_HD' THEN b.HetHD WHEN 'SINHNHAT_7' THEN b.SinhNhat WHEN 'DENHAN_LUONG' THEN b.MocVao WHEN 'THUVIEC_60' THEN b.NgayVao END
    INTO #D FROM #B b
    WHERE @cb IS NOT NULL AND b.OkLoai = 1 AND b.OkLuong = 1
      AND (CASE WHEN @cb IN ('DENHAN_HD', 'DENHAN_LUONG') THEN b.OkTT ELSE b.DangLam END) = 1
      AND ( (@cb = 'HD_QUAHAN' AND b.HetHD < @homNay)
         OR (@cb = 'HD_30' AND b.HetHD >= @homNay AND b.HetHD <= DATEADD(DAY, 30, @homNay))
         OR (@cb = 'DENHAN_HD' AND b.HetHD <= DATEADD(DAY, @soNgay, @homNay))
         OR (@cb = 'DENHAN_LUONG' AND b.MocVao <= DATEADD(DAY, @soNgay, @homNay))
         OR (@cb = 'SINHNHAT_7' AND b.SinhNhat <= DATEADD(DAY, 7, @homNay))
         OR (@cb = 'THUVIEC_60' AND b.LoaiNhanVienId = 2 AND b.NgayVao <= DATEADD(DAY, -60, @homNay))
         OR (@cb = 'THIEU_CCCD' AND b.ThieuCCCD = 1) OR (@cb = 'THIEU_STK' AND b.ThieuSTK = 1)
         OR (@cb = 'THIEU_MST' AND b.ThieuMST = 1) OR (@cb = 'THIEU_LH' AND b.ThieuLH = 1) );

    SELECT (SELECT
        Tong = (SELECT COUNT(*) FROM #B WHERE OkTT = 1 AND OkLoai = 1 AND OkLuong = 1),
        TheoTrangThai = JSON_QUERY((SELECT DangLam = SUM(CASE WHEN DangLam = 1 THEN 1 ELSE 0 END), NghiViec = SUM(CASE WHEN DangLam = 0 THEN 1 ELSE 0 END)
                                    FROM #B WHERE OkLoai = 1 AND OkLuong = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        TheoLoai = JSON_QUERY(ISNULL((SELECT Id = ISNULL(LoaiNhanVienId, 0),
                                     Ten = CASE LoaiNhanVienId WHEN 1 THEN N'Chính thức' WHEN 2 THEN N'Thử việc' WHEN 3 THEN N'Cộng tác viên' WHEN 4 THEN N'Tập sự' WHEN 5 THEN N'Thực tập'
                                                WHEN 6 THEN N'Không trả lương' WHEN 7 THEN N'Theo ngày' WHEN 8 THEN N'Khoán tháng' WHEN 9 THEN N'Thời vụ' ELSE N'Chưa phân loại' END,
                                     So = COUNT(*)
                                     FROM #B WHERE OkTT = 1 AND OkLuong = 1 GROUP BY LoaiNhanVienId ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
        TraLuong = JSON_QUERY((SELECT Co = SUM(CASE WHEN CoLuong = 1 THEN 1 ELSE 0 END), Khong = SUM(CASE WHEN CoLuong = 0 THEN 1 ELSE 0 END)
                               FROM #B WHERE OkTT = 1 AND OkLoai = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        TheoPhongBan = JSON_QUERY(ISNULL((SELECT DonViId, PhongBanId, So = COUNT(*) FROM #B WHERE OkTT = 1 AND OkLoai = 1 AND OkLuong = 1
                                          GROUP BY DonViId, PhongBanId FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')),
        TheoTrinhDo = JSON_QUERY(ISNULL((SELECT Ten = ISNULL(NULLIF(LTRIM(RTRIM(t.TenGoi)), N''), N'Chưa cập nhật'), So = COUNT(*)
                                         FROM #B b LEFT JOIN dbo.SYS_NHANSU_TRINHDOCHUYENMON t ON t.Id = b.TrinhDoChuyenMonId
                                         WHERE b.OkTT = 1 AND b.OkLoai = 1 AND b.OkLuong = 1 GROUP BY ISNULL(NULLIF(LTRIM(RTRIM(t.TenGoi)), N''), N'Chưa cập nhật') ORDER BY COUNT(*) DESC FOR JSON PATH), '[]')),
        CanhBao = JSON_QUERY(ISNULL((SELECT c.Ma, c.Ten, So = (SELECT COUNT(*) FROM #B b WHERE b.DangLam = 1 AND b.OkLoai = 1 AND b.OkLuong = 1 AND (
                                         (c.Ma = 'HD_QUAHAN' AND b.HetHD < @homNay) OR (c.Ma = 'HD_30' AND b.HetHD >= @homNay AND b.HetHD <= DATEADD(DAY, 30, @homNay))
                                      OR (c.Ma = 'THUVIEC_60' AND b.LoaiNhanVienId = 2 AND b.NgayVao <= DATEADD(DAY, -60, @homNay)) OR (c.Ma = 'SINHNHAT_7' AND b.SinhNhat <= DATEADD(DAY, 7, @homNay))
                                      OR (c.Ma = 'THIEU_CCCD' AND b.ThieuCCCD = 1) OR (c.Ma = 'THIEU_STK' AND b.ThieuSTK = 1) OR (c.Ma = 'THIEU_MST' AND b.ThieuMST = 1) OR (c.Ma = 'THIEU_LH' AND b.ThieuLH = 1)))
                                     FROM @DMCB c ORDER BY c.ThuTu FOR JSON PATH), '[]')),
        DenHan = JSON_QUERY((SELECT SoNgay = @soNgay,
                                    HopDong = SUM(CASE WHEN HetHD >= @homNay AND HetHD <= DATEADD(DAY, @soNgay, @homNay) THEN 1 ELSE 0 END),
                                    QuaHan = SUM(CASE WHEN HetHD < @homNay THEN 1 ELSE 0 END),
                                    Luong = SUM(CASE WHEN MocVao <= DATEADD(DAY, @soNgay, @homNay) THEN 1 ELSE 0 END)
                             FROM #B WHERE OkTT = 1 AND OkLoai = 1 AND OkLuong = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
        CanhBaoMa = @cb,
        TongDanhSach = CASE WHEN @cb IS NULL THEN NULL ELSE (SELECT COUNT(*) FROM #D) END,
        DanhSach = JSON_QUERY(CASE WHEN @cb IS NULL THEN NULL ELSE ISNULL((
            SELECT d.Id, d.MaNhanSu, d.HoTen, PhongBan = pb.TenGoi, Ngay = CONVERT(VARCHAR(10), d.Ngay, 120),
                   SoNgay = CASE WHEN d.Ngay IS NULL THEN NULL ELSE DATEDIFF(DAY, @homNay, d.Ngay) END, d.LoaiNhanVienId,
                   ChiTiet = CASE @cb WHEN 'THUVIEC_60' THEN N'Thử việc ' + CAST(DATEDIFF(DAY, d.NgayVao, @homNay) AS NVARCHAR(10)) + N' ngày'
                                      WHEN 'DENHAN_LUONG' THEN N'Tròn ' + CAST(DATEDIFF(YEAR, d.NgayVao, d.MocVao) AS NVARCHAR(10)) + N' năm làm việc' ELSE NULL END
            FROM #D d LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = d.PhongBanId
            ORDER BY CASE WHEN d.Ngay IS NULL THEN 1 ELSE 0 END, d.Ngay, d.HoTen
            OFFSET (@trang - 1) * @soDong ROWS FETCH NEXT @soDong ROWS ONLY FOR JSON PATH, INCLUDE_NULL_VALUES), '[]') END)
      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO

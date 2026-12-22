/* baocao_nhac_vaitro_13-12.sql — chủ dự án 13/12/2026: «Cứ đến kỳ hạn sáng thứ 6 hằng tuần, nếu các dự án mình đang tham gia với vai trò
   (Quản lý dự án, Chủ trì dự án, Quản lý chấm công, Người được phân công báo cáo) mà không có báo cáo nào thì có cửa sổ góc phải màn hình nhắc
   và nhắc trong nhắc việc». Trước: chỉ nhắc MỘT người phụ trách (fn_DUAN_BaoCao_NguoiPhuTrach). Nay nhắc mọi người có vai trò; một người
   báo cáo xong thì nhắc của cả dự án tự đóng. Cửa sổ góc phải: sp_DUAN_BaoCaoTuan_NhacGoc sẵn có đọc HT_HOATDONG (không đổi). Thời điểm mặc
   định thứ Sáu 8h (DUAN_BAOCAO_CAUHINH chỉnh từng dự án).
   Trạng thái: DEV ✓ · PROD ✓ 13/12 (md5 sp 53F54166, fn 2F163B11).
   PHỤC HỒI: chạy lại định nghĩa cũ sp_DUAN_BaoCao_NhacTuan (md5 8A5396BD…, lưu ở DOCUMENTS/DuAn/baocao_phancong_nhac_09-12.sql + bản 11/12) và DROP FUNCTION dbo.fn_DUAN_BaoCao_NguoiNhanNhac. */
/* 13/12/2026 — người NHẬN nhắc báo cáo tuần của một dự án (TAIKHOAN.Id, không trùng):
   người được phân công báo cáo · quản lý dự án (vai trò PM) · người chủ trì · quản lý chấm công (Quyen bit 2), tài khoản còn hiệu lực. */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_BaoCao_NguoiNhanNhac (@DuAnId uniqueidentifier)
RETURNS TABLE
AS
RETURN
    SELECT DISTINCT t.Id AS TaiKhoanId
    FROM (
        SELECT c.NguoiBaoCaoId AS Id FROM dbo.DUAN_BAOCAO_CAUHINH c WHERE c.DuAnId = @DuAnId
        UNION ALL
        SELECT v.TaiKhoanId FROM dbo.DUAN_QUANLYDUAN_VAITRO v LEFT JOIN dbo.DM_DUAN_VAITRO m ON m.Id = v.VaiTroId
        WHERE v.DuAnId = @DuAnId AND (m.Ma = 'PM' OR v.VaiTro = 'PM')
        UNION ALL
        SELECT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId
        UNION ALL
        SELECT t2.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN t2 ON t2.NhanSuId = q.NhanSuId AND ISNULL(t2.IsDeleted, 0) = 0
        WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND (q.Quyen & 2) > 0
    ) x
    JOIN dbo.TAIKHOAN t ON t.Id = x.Id AND ISNULL(t.IsDeleted, 0) = 0;
GO
/* 4) SP JOB — nhắc TUẦN tự động (gọi hằng giờ bởi ChuaChiScheduler, guard BaoCaoTuan:Bat).
      Mỗi dự án đang thực hiện + Bat=1: nếu đã tới thời điểm nhắc (thứ/giờ) của TUẦN hiện tại,
      chưa có báo cáo TUẦN tuần này, và chưa có lời nhắc tuần này đang mở → tạo HT_HOATDONG VIEC
      giao người phụ trách (fn_DUAN_BaoCao_NguoiPhuTrach). Chống trùng theo TieuDe tuần.  */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCao_NhacTuan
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
          AND ISNULL(d.TrangThaiDuAnId, 0) <> 6                 -- 6 = Hoàn thành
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
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(c.Bat, 1) = 1 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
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
    IF @n > 0
    BEGIN
        -- cập nhật lời nhắc gộp đang mở của tuần này (danh sách mới)
        UPDATE h SET TieuDe = @TieuDeGop, NoiDung = @NdGop, NgaySua = @Now, NguoiSua = N'[hệ thống]'
        FROM dbo.HT_HOATDONG h
        WHERE h.RefType = 'DUAN_BAOCAO_NHAC_GOP' AND h.Loai = 'VIEC' AND h.TrangThai = 1 AND ISNULL(h.IsDeleted, 0) = 0 AND h.NgayTao >= @Monday;
        INSERT dbo.HT_HOATDONG (RefType, RefId, RefTen, RefUrl, Loai, TieuDe, NoiDung, HanXuLy, NguoiDuocGiaoId, TrangThai, NgayTao, NguoiTao)
        SELECT 'DUAN_BAOCAO_NHAC_GOP', q.TaiKhoanId, N'Báo cáo nhanh tuần ' + @Label, '/XuLyCongViec/BaoCaoNhanh', 'VIEC',
               @TieuDeGop, @NdGop, @HanXuLy, q.TaiKhoanId, 1, @Now, N'[hệ thống]'
        FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() q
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

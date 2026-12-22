/* ============================================================================
   «Báo cáo nhanh» theo dự án + nhắc thứ Sáu (11/12/2026 khuya) — chủ dự án:
   «Báo cáo nhanh là công việc buộc người được phân công báo cáo dự án (theo quy định sáng thứ Sáu hàng tuần) phải báo cáo. Một dự án sẽ được
    Người chủ trì phân công cho Người quản lý và Người vai trò báo cáo để báo cáo nhanh dự án hàng tuần. Nếu không báo cáo thì tự động nhắc vào
    ngày thứ Sáu trước 9h. Nếu không giao cho ai làm báo cáo nhanh thì Người quản lý báo cáo, nếu không có người quản lý thì Người chủ trì báo cáo,
    nếu không phân cho người chủ trì thì mặc định những người có quyền QuanLyDuAn bị nhắc thông báo. Người nào có thẩm quyền trên đều thực hiện
    được báo cáo theo dự án được phân công».
   Nối tiếp hạ tầng 09/12 (DUAN_BAOCAO_CAUHINH phân công người báo cáo — chủ trì cấu hình ở popup Phân công; fn_DUAN_BaoCao_NguoiPhuTrach;
   nhắc ThuNhac 6 / GioNhac 8 mặc định = thứ Sáu 8h, trước 9h) và lệnh báo cáo khối lượng sẵn có (DUAN_CONGVIEC_BAOCAO, luỹ kế chỉ tăng).
   1) fn_DUAN_BaoCao_NguoiQLDA(): tài khoản còn hoạt động có quyền CẬP NHẬT «Quản lý dự án» (vai trò chính / nhóm cộng dồn, trừ hạn chế riêng).
   2) fn_DUAN_BaoCaoNhanh_CoQuyen(@DuAnId, @UserName): ceo · người được phân công báo cáo · quản lý chấm công dự án · chủ trì;
      dự án không có ai trong chuỗi → người có quyền QLDA (mục 1).
   3) sp_DUAN_BaoCaoNhanh (gọi qua sp_QCV_KHOILUONG lệnh bcn-*, route khối lượng sẵn có — không route/quyền mới):
      bcn-da (dự án được báo cáo + đã báo cáo tuần này chưa) · bcn-cv (công việc của dự án + khối lượng) · bcn-ls (lịch sử) ·
      bcn-gui (gửi luỹ kế, chỉ tăng; cập nhật tiến độ việc; đóng lời nhắc tuần này của dự án).
   4) sp_DUAN_BaoCao_NhacTuan: báo cáo nhanh tuần này cũng tính là đã báo cáo; không ai trong chuỗi → nhắc mọi người có quyền QLDA;
      lời nhắc mở thẳng «Báo cáo nhanh» chọn sẵn dự án.
   Idempotent. ĐÃ CHẠY: DEV ✓ 11/12 khuya (thử: gửi 2125→2287 = +162, tiến độ 91,5%; chặn giảm 50409; chặn người ngoài 50452; nhắc trước 8h thứ Sáu 0, sau 8h 11 dự án, chống trùng — đều rollback) · PROD ✓ 11/12/2026 khuya (chủ dự án «Chạy PROD»); md5 DEV = PROD: sp_QCV_KHOILUONG 253C1F3D, sp_DUAN_BaoCao_NhacTuan 1B256BE4, sp_DUAN_BaoCaoNhanh D7884288, fn CoQuyen 6A27FC1B, fn NguoiQLDA C7F0FD55. Bản 2 cùng đêm (chủ dự án «Gộp mỗi người một»): dự án không người phụ trách → MỘT lời nhắc gộp mỗi người có quyền Cập nhật QLDA (RefType DUAN_BAOCAO_NHAC_GOP), tự cập nhật danh sách / tự đóng. DEV + PROD ✓ (md5 sp_DUAN_BaoCao_NhacTuan 251ED848; thử PROD rollback thứ Sáu 18/12: 62 nhắc theo dự án + 7 nhắc gộp «30 dự án chưa có người phụ trách» thay vì 255).
   Phục hồi: _saoluu_baocao_nhanh_truoc_11-12.sql
   ============================================================================ */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_BaoCao_NguoiQLDA ()
RETURNS TABLE
AS
RETURN
    SELECT DISTINCT t.Id AS TaiKhoanId
    FROM dbo.TAIKHOAN t
    JOIN (SELECT t2.Id TkId, t2.VaiTroId FROM dbo.TAIKHOAN t2
          UNION SELECT n.TaiKhoanId, n.VaiTroId FROM dbo.HT_TAIKHOAN_NHOMQUYEN n) v ON v.TkId = t.Id
    JOIN dbo.PHANQUYEN q ON q.VaiTroId = v.VaiTroId AND q.ControllerName = 'quanlyduancontroller' AND q.IsCapNhat = 1
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.IsActived = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = t.Id AND r.ControllerName = 'quanlyduancontroller' AND (r.MaBo & 4) = 4);
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_BaoCaoNhanh_CoQuyen (@DuAnId uniqueidentifier, @UserName nvarchar(256))
RETURNS bit
AS
BEGIN
    DECLARE @tk uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @UserName AND ISNULL(IsDeleted, 0) = 0);
    IF @tk IS NULL RETURN 0;
    IF dbo.fn_HT_LaCeo(@UserName) = 1 RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_CAUHINH WHERE DuAnId = @DuAnId AND NguoiBaoCaoId = @tk) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId
               WHERE q.DuAnId = @DuAnId AND q.TrangThai = 1 AND (q.Quyen & 2) > 0 AND t.Id = @tk) RETURN 1;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND NguoiChuTriId = @tk) RETURN 1;
    IF dbo.fn_DUAN_BaoCao_NguoiPhuTrach(@DuAnId) IS NULL
       AND EXISTS (SELECT 1 FROM dbo.fn_DUAN_BaoCao_NguoiQLDA() WHERE TaiKhoanId = @tk) RETURN 1;
    RETURN 0;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_BaoCaoNhanh
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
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
                                 WHERE c.DuAnId = d.Id AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.Loai IN ('TIENDO', 'HOANTHANH') AND b.NgayTao >= @Monday)
                    THEN 1 ELSE 0 END DaBaoCaoTuan,
               ISNULL(nb.HoTen, N'') NguoiPhuTrach
        FROM dbo.DUAN_QUANLYDUAN d
        OUTER APPLY (SELECT TOP 1 LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) HoTen FROM dbo.TAIKHOAN t WHERE t.Id = dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id)) nb
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
          AND (d.ThoiGianKetThuc IS NULL OR d.ThoiGianKetThuc >= @Today)
          AND dbo.fn_DUAN_BaoCaoNhanh_CoQuyen(d.Id, @iUserName) = 1
        ORDER BY DaBaoCaoTuan, d.TenDuAn;
        RETURN;
    END;

    IF @DuAnId IS NULL THROW 50451, N'Chọn dự án cần báo cáo.', 1;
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

    DECLARE @Url0 varchar(200) = '/XuLyCongViec/Index?baocao=1&duan=';
    DECLARE @NoiDung nvarchar(500) = N'Dự án chưa có báo cáo nhanh tuần ' + @Label + N' (hạn trước 9h thứ Sáu). Mở «Báo cáo nhanh» để cập nhật khối lượng luỹ kế các công việc.';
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
    , ng AS (   -- 11/12/2026 khuya: người nhận = người phụ trách (phân công → quản lý → chủ trì); không có ai → MỌI người có quyền Cập nhật Quản lý dự án
        SELECT da.*, dbo.fn_DUAN_BaoCao_NguoiPhuTrach(da.DuAnId) AS PhuTrach FROM da
    ), nhan AS (
        SELECT ng.*, ng.PhuTrach AS NguoiNhan FROM ng WHERE ng.PhuTrach IS NOT NULL   -- dự án không ai phụ trách: nhắc GỘP ở dưới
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
              AND ISNULL(b.Loai, 'TUAN') = 'TUAN'
              AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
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
      AND dbo.fn_DUAN_BaoCao_NguoiPhuTrach(d.Id) IS NULL
      AND @Now >= DATEADD(HOUR, ISNULL(c.GioNhac, 8), DATEADD(DAY, CASE WHEN ISNULL(c.ThuNhac, 6) = 1 THEN 6 ELSE ISNULL(c.ThuNhac, 6) - 2 END, CAST(@Monday AS datetime)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1
                        AND ISNULL(b.Loai, 'TUAN') = 'TUAN' AND ISNULL(b.DenNgay, CAST(b.NgayTao AS date)) >= @Monday)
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
        SELECT 'DUAN_BAOCAO_NHAC_GOP', q.TaiKhoanId, N'Báo cáo nhanh tuần ' + @Label, '/XuLyCongViec/Index?baocao=1', 'VIEC',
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
CREATE OR ALTER PROCEDURE dbo.sp_QCV_KHOILUONG
    @iUserName varchar(256), @iLenh varchar(20), @iCongViecId uniqueidentifier = NULL, @iDuLieu nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    /* 11/12/2026 khuya: «Báo cáo nhanh» theo DỰ ÁN (người được phân công báo cáo / quản lý / chủ trì / quyền QLDA) — quyền theo dự án, không theo việc */
    IF @iLenh LIKE 'bcn-%' BEGIN EXEC dbo.sp_DUAN_BaoCaoNhanh @iUserName, @iLenh, @iCongViecId, @iDuLieu; RETURN; END
    /* ds: @iDuLieu = mảng JSON Id công việc → khối lượng + số báo cáo vướng mắc chưa trả lời (cột danh sách) */
    IF @iLenh = 'ds'
    BEGIN
        SELECT k.CongViecId, k.DonVi, k.KhoiLuongKH, k.GioMoiDonVi, k.KhoiLuongDaLam,
               CAST(k.KhoiLuongKH * k.GioMoiDonVi AS decimal(18,2)) GioChuan,
               (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_BAOCAO b WHERE b.CongViecId = j.Id AND b.Loai = 'VUONGMAC' AND b.IsDeleted = 0 AND b.Nhap = 0 AND b.NgayTraLoi IS NULL) VuongMacMo
        FROM OPENJSON(@iDuLieu) WITH (Id uniqueidentifier '$') j
        JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = j.Id;
        RETURN;
    END
    /* dm: danh mục công việc (đơn vị + định mức) để chọn khi đặt khối lượng */
    IF @iLenh = 'dm'
    BEGIN
        -- DM_CONGVIEC: DinhMuc = ĐƠN VỊ TÍNH (chữ), DonVi = định mức / ngày (số) — tên cột di sản ngược nghĩa
        SELECT CAST(Id AS varchar(36)) Id, Ma, TenGoi, DinhMuc AS DonVi, DonVi AS DinhMucNgay,
               CASE WHEN DonVi > 0 THEN CAST(8.0 / DonVi AS decimal(18,4)) END AS GioMoiDonVi
        FROM dbo.DM_CONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 ORDER BY TenGoi;
        RETURN;
    END

    /* khanang: khả năng tiếp nhận của người trong khoảng ngày — @iDuLieu {Nguoi:[TAIKHOAN.Id…], TuNgay, DenNgay, BoQuaId}
       khả năng = số ngày T2–T6 × 8 giờ (Thứ 7 / CN nghỉ); đã giao = giờ dự kiến các việc chưa hoàn thành chia đều theo ngày, phần rơi vào khoảng;
       chỉ để cảnh báo khi giao việc, không chặn */
    IF @iLenh = 'khanang'
    BEGIN
        DECLARE @tu date = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.TuNgay') AS date), CAST(GETDATE() AS date)),
                @den date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DenNgay') AS date),
                @bo uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.BoQuaId') AS uniqueidentifier);
        IF @den IS NULL OR @den < @tu SET @den = DATEADD(DAY, 6, @tu);
        IF DATEDIFF(DAY, @tu, @den) > 92 SET @den = DATEADD(DAY, 92, @tu);
        DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) d FROM sys.all_objects) n
                                WHERE (DATEDIFF(DAY, '19000101', n.d) % 7) < 5);   -- 1900-01-01 là Thứ 2
        SELECT CAST(tk.Id AS varchar(36)) NguoiId, tk.Ten, @ngayLam * 8 KhaNang,
               CAST(ISNULL(SUM(CASE WHEN c.Id IS NULL THEN 0 ELSE c.GioCongDuKien * (DATEDIFF(DAY, CASE WHEN CAST(c.DuKienTuNgay AS date) > @tu THEN CAST(c.DuKienTuNgay AS date) ELSE @tu END,
                    CASE WHEN CAST(c.DuKienDenNgay AS date) < @den THEN CAST(c.DuKienDenNgay AS date) ELSE @den END) + 1) * 1.0
                    / (DATEDIFF(DAY, CAST(c.DuKienTuNgay AS date), CAST(c.DuKienDenNgay AS date)) + 1) END), 0) AS decimal(9,1)) DaGiao,
               COUNT(c.Id) SoViec, @tu TuNgay, @den DenNgay
        FROM OPENJSON(@iDuLieu, '$.Nguoi') WITH (Id uniqueidentifier '$') j
        JOIN dbo.TAIKHOAN tk ON tk.Id = j.Id
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.NguoiThucHienId = tk.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6
             AND c.GioCongDuKien > 0 AND c.DuKienTuNgay IS NOT NULL AND c.DuKienDenNgay IS NOT NULL AND c.DuKienDenNgay >= c.DuKienTuNgay
             AND CAST(c.DuKienTuNgay AS date) <= @den AND CAST(c.DuKienDenNgay AS date) >= @tu AND (@bo IS NULL OR c.Id <> @bo)
        GROUP BY tk.Id, tk.Ten;
        RETURN;
    END
    /* kh: «Giao việc theo mục kế hoạch» (Mô tả smartbee 1.3) — @iDuLieu {DuAnId, BoQuaId}
       mục kế hoạch = dòng Dự trù công việc của dự án (DUAN_KEHOACH_CHIPHI_DUTRU, bỏ khoản CHI PHÍ);
       đã giao = Σ khối lượng giao của các việc cùng dự án + cùng công việc danh mục (bỏ việc đang sửa);
       còn được giao = kế hoạch − đã giao (âm = giao vượt; chỉ cảnh báo, không chặn) */
    IF @iLenh = 'kh'
    BEGIN
        DECLARE @khDa uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier),
                @khBo uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.BoQuaId') AS uniqueidentifier);
        SELECT CAST(d.Id AS varchar(36)) DmCongViecId, d.Ma, d.TenGoi,
               CASE WHEN c.Nhap = 'GIO' THEN N'giờ' ELSE d.DinhMuc END DonVi, c.Nhap,
               CASE WHEN c.Nhap = 'GIO' THEN CAST(1 AS decimal(18,4)) WHEN d.DonVi > 0 THEN CAST(8.0 / d.DonVi AS decimal(18,4)) END GioMoiDonVi,
               CAST(p.KL AS decimal(18,3)) KhoiLuongKH, CAST(ISNULL(g.KL, 0) AS decimal(18,3)) DaGiao,
               CAST(p.KL - ISNULL(g.KL, 0) AS decimal(18,3)) ConDuocGiao, ISNULL(g.SoViec, 0) SoViec
        FROM (SELECT CongViecId, SUM(ISNULL(KhoiLuong, 0)) KL FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU WHERE DuAnId = @khDa GROUP BY CongViecId) p
        JOIN dbo.DM_CONGVIEC d ON d.Id = p.CongViecId
        CROSS APPLY dbo.fn_DUAN_KHCP_DuTru_Cach(d.Id) c
        OUTER APPLY (SELECT SUM(kl.KhoiLuongKH) KL, COUNT(*) SoViec
                     FROM dbo.DUAN_CONGVIEC_KHOILUONG kl JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = kl.CongViecId
                     WHERE v.DuAnId = @khDa AND ISNULL(v.IsDeleted, 0) = 0 AND kl.DmCongViecId = d.Id AND (@khBo IS NULL OR v.Id <> @khBo)) g
        WHERE @khDa IS NOT NULL AND c.Cach <> 'CHIPHI'
        ORDER BY d.Ma, d.TenGoi;
        RETURN;
    END
    /* datkhmoi: popup giao việc vừa THÊM MỚI (API thêm không trả Id) → việc mới nhất người này tạo trong 10 phút, cùng tên + dự án, chưa có khối lượng */
    IF @iLenh = 'datkhmoi'
    BEGIN
        SELECT TOP 1 @iCongViecId = c.Id FROM dbo.DUAN_QUANLYCONGVIEC c
        WHERE c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -10, GETDATE()) AND ISNULL(c.IsDeleted, 0) = 0
          AND c.TenCongViec = JSON_VALUE(@iDuLieu, '$.TenCongViec')
          AND (c.DuAnId = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuAnId') AS uniqueidentifier) OR (c.DuAnId IS NULL AND JSON_VALUE(@iDuLieu, '$.DuAnId') IS NULL))
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG k WHERE k.CongViecId = c.Id)
        ORDER BY c.NgayTao DESC;
        IF @iCongViecId IS NULL THROW 50414, N'Không tìm thấy việc vừa tạo để gắn khối lượng — mở việc và đặt khối lượng ở «Việc của tôi».', 1;
        SET @iLenh = 'datkh';
    END;
    DECLARE @r TABLE (Id uniqueidentifier, TrangThaiId int, DuKienTuNgay datetime, DuKienDenNgay datetime, GioCongDuKien float, CoSua bit, CoChuyen bit, CoGhiGio bit, GioDaGhi float);
    INSERT @r EXEC dbo.sp_QCV_XL_ChiTiet_Quyen @iUserName, @iCongViecId;
    IF NOT EXISTS (SELECT 1 FROM @r) THROW 50401, N'Không tìm thấy công việc hoặc bạn không có quyền xem.', 1;
    DECLARE @coSua bit = (SELECT CoSua FROM @r), @coGhi bit = (SELECT CoGhiGio FROM @r);

    /* datkh: người giao / quản lý / người thực hiện đặt khối lượng kế hoạch */
    IF @iLenh = 'datkh'
    BEGIN
        IF ISNULL(@coSua, 0) = 0 AND ISNULL(@coGhi, 0) = 0 THROW 50402, N'Bạn không được đặt khối lượng cho việc này.', 1;
        DECLARE @dm uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DmCongViecId') AS uniqueidentifier),
                @dv nvarchar(50) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DonVi'))), N''),
                @kh decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongKH') AS decimal(18,3)),
                @gio decimal(18,4) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.GioMoiDonVi') AS decimal(18,4));
        IF @kh IS NOT NULL AND @kh < 0 THROW 50403, N'Khối lượng kế hoạch không được âm.', 1;
        IF @gio IS NOT NULL AND @gio < 0 THROW 50404, N'Giờ công / đơn vị không được âm.', 1;
        IF @dm IS NOT NULL
            SELECT @dv = ISNULL(@dv, d.DinhMuc) FROM dbo.DM_CONGVIEC d WHERE d.Id = @dm;
        MERGE dbo.DUAN_CONGVIEC_KHOILUONG t USING (SELECT @iCongViecId CongViecId) s ON t.CongViecId = s.CongViecId
        WHEN MATCHED THEN UPDATE SET DmCongViecId = @dm, DonVi = @dv, KhoiLuongKH = @kh, GioMoiDonVi = @gio, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHEN NOT MATCHED THEN INSERT (CongViecId, DmCongViecId, DonVi, KhoiLuongKH, GioMoiDonVi, NguoiTao) VALUES (@iCongViecId, @dm, @dv, @kh, @gio, @iUserName);
        SET @iLenh = 'ct';
    END

    /* baocao: TIENDO / VUONGMAC / HOANTHANH (người thực hiện; người giao cũng được) */
    IF @iLenh = 'baocao'
    BEGIN
        IF ISNULL(@coGhi, 0) = 0 AND ISNULL(@coSua, 0) = 0 THROW 50405, N'Chỉ người thực hiện hoặc người giao việc mới báo cáo được.', 1;
        DECLARE @loai varchar(10) = UPPER(JSON_VALUE(@iDuLieu, '$.Loai')),
                @lk decimal(18,3) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.KhoiLuongLuyKe') AS decimal(18,3)),
                @sg decimal(9,2) = TRY_CAST(JSON_VALUE(@iDuLieu, '$.SoGio') AS decimal(9,2)),
                @nd nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.NoiDung'))), N''),
                @dx nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.DeXuat'))), N''),
                @han date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.HanGiaiQuyet') AS date),
                @dk date = TRY_CAST(JSON_VALUE(@iDuLieu, '$.DuKienHoanThanh') AS date),
                @nhap bit = ISNULL(TRY_CAST(JSON_VALUE(@iDuLieu, '$.Nhap') AS bit), 0);
        IF @loai NOT IN ('TIENDO', 'VUONGMAC', 'HOANTHANH') THROW 50406, N'Loại báo cáo không hợp lệ.', 1;
        IF @loai = 'VUONGMAC' AND @nd IS NULL THROW 50407, N'Nhập nội dung khó khăn, vướng mắc.', 1;
        IF @lk IS NOT NULL AND @lk < 0 THROW 50408, N'Khối lượng không được âm.', 1;
        DECLARE @cu decimal(18,3) = ISNULL((SELECT KhoiLuongDaLam FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId), 0);
        IF @lk IS NOT NULL AND @lk < @cu AND @nhap = 0
        BEGIN
            DECLARE @tb nvarchar(300) = N'Khối lượng báo cáo là số luỹ kế, chỉ được tăng: lần trước đã báo ' + FORMAT(@cu, 'N0', 'vi-VN') + N'.';
            THROW 50409, @tb, 1;
        END
        IF @loai IN ('TIENDO', 'HOANTHANH') AND @lk IS NULL AND @nd IS NULL THROW 50410, N'Nhập khối lượng luỹ kế hoặc nội dung báo cáo.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_CONGVIEC_BAOCAO (CongViecId, Loai, KhoiLuongLuyKe, TangThem, SoGio, NoiDung, DeXuat, HanGiaiQuyet, DuKienHoanThanh, Nhap, NguoiTao)
            VALUES (@iCongViecId, @loai, @lk, CASE WHEN @lk IS NOT NULL THEN @lk - @cu END, @sg, @nd, @dx, @han, @dk, @nhap, @iUserName);
            IF @lk IS NOT NULL AND @nhap = 0
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_KHOILUONG WHERE CongViecId = @iCongViecId)
                    UPDATE dbo.DUAN_CONGVIEC_KHOILUONG SET KhoiLuongDaLam = @lk, NgaySua = GETDATE(), NguoiSua = @iUserName WHERE CongViecId = @iCongViecId;
                ELSE
                    INSERT dbo.DUAN_CONGVIEC_KHOILUONG (CongViecId, KhoiLuongDaLam, NguoiTao) VALUES (@iCongViecId, @lk, @iUserName);
                /* tiến độ % của việc = luỹ kế / kế hoạch (khi có kế hoạch) */
                UPDATE c SET TienDo = CASE WHEN k.KhoiLuongKH > 0 THEN CAST(CASE WHEN @lk >= k.KhoiLuongKH THEN 100 ELSE ROUND(@lk * 100.0 / k.KhoiLuongKH, 1) END AS float) ELSE c.TienDo END,
                             NgaySua = GETDATE(), NguoiSua = @iUserName
                FROM dbo.DUAN_QUANLYCONGVIEC c JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = c.Id WHERE c.Id = @iCongViecId;
            END
        COMMIT;
        SET @iLenh = 'ct';
    END

    /* traloi: người giao / quản lý trả lời một báo cáo vướng mắc */
    IF @iLenh = 'traloi'
    BEGIN
        IF ISNULL(@coSua, 0) = 0 THROW 50411, N'Chỉ người giao việc / quản lý trả lời vướng mắc.', 1;
        DECLARE @bcId uniqueidentifier = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier),
                @tl nvarchar(2000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDuLieu, '$.TraLoi'))), N'');
        IF @tl IS NULL THROW 50412, N'Nhập nội dung trả lời.', 1;
        UPDATE dbo.DUAN_CONGVIEC_BAOCAO SET TraLoi = @tl, NguoiTraLoi = @iUserName, NgayTraLoi = GETDATE()
        WHERE Id = @bcId AND CongViecId = @iCongViecId AND IsDeleted = 0;
        IF @@ROWCOUNT = 0 THROW 50413, N'Không tìm thấy báo cáo.', 1;
        SET @iLenh = 'ct';
    END

    /* xoanhap: người tạo xoá bản nháp của mình */
    IF @iLenh = 'xoanhap'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_BAOCAO SET IsDeleted = 1
        WHERE Id = TRY_CAST(JSON_VALUE(@iDuLieu, '$.Id') AS uniqueidentifier) AND CongViecId = @iCongViecId AND Nhap = 1 AND NguoiTao = @iUserName;
        SET @iLenh = 'ct';
    END

    /* ct: chi tiết khối lượng + quyền + lịch sử báo cáo */
    IF @iLenh = 'ct'
    BEGIN
        SELECT CAST(@iCongViecId AS varchar(36)) CongViecId, CAST(k.DmCongViecId AS varchar(36)) DmCongViecId, d.TenGoi TenDanhMuc,
               k.DonVi, k.KhoiLuongKH, k.GioMoiDonVi, ISNULL(k.KhoiLuongDaLam, 0) KhoiLuongDaLam,
               CAST(k.KhoiLuongKH * k.GioMoiDonVi AS decimal(18,2)) GioChuan,
               CAST(ISNULL(k.KhoiLuongDaLam, 0) * k.GioMoiDonVi AS decimal(18,2)) GioTheoKhoiLuong,
               r.GioDaGhi, r.GioCongDuKien, r.DuKienDenNgay, r.TrangThaiId, r.CoSua, r.CoGhiGio
        FROM @r r LEFT JOIN dbo.DUAN_CONGVIEC_KHOILUONG k ON k.CongViecId = r.Id LEFT JOIN dbo.DM_CONGVIEC d ON d.Id = k.DmCongViecId;
        SELECT CAST(b.Id AS varchar(36)) Id, b.Loai, b.KhoiLuongLuyKe, b.TangThem, b.SoGio, b.NoiDung, b.DeXuat, b.HanGiaiQuyet, b.DuKienHoanThanh,
               b.Nhap, b.TraLoi, b.NguoiTraLoi, b.NgayTraLoi, b.NgayTao, b.NguoiTao, ISNULL(t.HoTen, b.NguoiTao) TenNguoiTao,
               CASE WHEN b.NguoiTao = @iUserName THEN 1 ELSE 0 END CuaToi
        FROM dbo.DUAN_CONGVIEC_BAOCAO b
        OUTER APPLY (SELECT TOP 1 tk.Ten HoTen FROM dbo.TAIKHOAN tk WHERE tk.UserName = b.NguoiTao) t
        WHERE b.CongViecId = @iCongViecId AND b.IsDeleted = 0 AND (b.Nhap = 0 OR b.NguoiTao = @iUserName)
        ORDER BY b.NgayTao DESC;
        RETURN;
    END;
    THROW 50400, N'Lệnh không hợp lệ.', 1;
END
GO

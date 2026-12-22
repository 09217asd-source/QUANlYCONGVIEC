/* =====================================================================================================================
   15/12/2026 — VINH DANH TỰ ĐỘNG (chủ dự án «Làm mục 3 và 4»):
     (3) Đầu tháng (ngày 1–5, sau 8 giờ): tạo bài «Xuất sắc tháng trước» nếu chưa có + MỘT chuông riêng / người lọt danh sách
         (LoaiNhac VINHDANH, khoá vinhdanh-thang:<yyyy-MM>:<tk>, chống trùng). Quá ngày 5 không gửi bù (tránh báo muộn).
     (4) Công việc được chấm 5 sao (DUAN_CONGVIEC_SAO.KetQua = 5, chấm trong 7 ngày) → tự đăng bài THANHTICH (khoá bu:sao:<cv>, cùng khoá
         bản ghi bù dữ liệu cũ → không trùng) + chuông cho người làm. Chấm lại xuống dưới 5 sao → bài tự ẩn; lên lại 5 sao → hiện lại.
   Gọi: job NhacVanHanh 30 phút (CORE/REPONSITORY/DUAN/NhacVanHanh.cs — thêm "sp_HR_VinhDanh_TuDong"); SP chưa có thì job bỏ qua.
   Tắt: HT_CAUHINH_CHUNG Khoa 'VINHDANH_TUDONG' GiaTri {"Bat":0} hoặc {"NhacThang":0} / {"Sao5":0}.
   ĐÃ CHẠY: DEV ✓ 15/12 (thử dữ liệu giả rồi huỷ: chuông tháng 1 lần/người, không trùng; 5 sao đăng bài + chuông; hạ sao ẩn, lên lại hiện) · PROD ✓ 15/12 (chỉ tạo thủ tục; md5 289F3C29 khớp DEV)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HR_VinhDanh_TuDong;  (bài / chuông đã tạo xoá theo khoá như ghi chú vinhdanh-camxuc-1512)
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_VinhDanh_TuDong
    @iBayGio datetime = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @bg datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @ch nvarchar(max) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'VINHDANH_TUDONG');
    IF ISJSON(@ch) = 1 AND ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.Bat') AS int), 1) = 0 RETURN;
    DECLARE @nhacThang bit = CASE WHEN ISJSON(@ch) = 1 AND TRY_CAST(JSON_VALUE(@ch, '$.NhacThang') AS int) = 0 THEN 0 ELSE 1 END,
            @sao5 bit      = CASE WHEN ISJSON(@ch) = 1 AND TRY_CAST(JSON_VALUE(@ch, '$.Sao5') AS int) = 0 THEN 0 ELSE 1 END;
    DECLARE @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';

    /* ---------- (3) Xuất sắc tháng trước ---------- */
    IF @nhacThang = 1 AND DAY(@bg) <= 5 AND DATEPART(hour, @bg) >= 8
    BEGIN
        DECLARE @dt date = DATEADD(month, -1, DATEFROMPARTS(YEAR(@bg), MONTH(@bg), 1));
        DECLARE @kT varchar(80) = CONCAT('thang:', FORMAT(@dt, 'yyyy-MM'));
        IF NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH WHERE Khoa = @kT)
        BEGIN TRY
            INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
            VALUES (NEWID(), 'THANG', @kT, NULL, YEAR(@dt), MONTH(@dt), CONCAT(N'Xuất sắc tháng ', MONTH(@dt), N'/', YEAR(@dt)),
                    N'Những đồng nghiệp đạt xếp loại cao nhất theo thang điểm KPI tháng.', 'he-thong', DATEADD(day, 1, EOMONTH(@dt)));
        END TRY BEGIN CATCH END CATCH;

        DECLARE @bai uniqueidentifier, @an bit;
        SELECT @bai = Id, @an = An FROM dbo.HR_VINHDANH WHERE Khoa = @kT;
        IF @bai IS NOT NULL AND @an = 0
        BEGIN
            DECLARE @moc decimal(9,2) = (SELECT MAX(TRY_CAST(JSON_VALUE(x.value, '$.tu') AS decimal(9,2)))
                                         FROM dbo.fn_DIEMTHANG_CauHinh(EOMONTH(@dt)) c CROSS APPLY OPENJSON(c.ThamSoJson, '$.xepLoai') x);
            ;WITH ds AS (
                SELECT d.TaiKhoanId, d.Diem, CONCAT('vinhdanh-thang:', FORMAT(@dt, 'yyyy-MM'), ':', CAST(d.TaiKhoanId AS varchar(36))) Khoa
                FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN a ON a.Id = d.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                WHERE d.Nam = YEAR(@dt) AND d.Thang = MONTH(@dt) AND d.Diem >= @moc AND ISNULL(d.DiemLiet, 0) = 0
            )
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), @rong, ds.TaiKhoanId, N'VINHDANH',
                   CONCAT(N'🏅 Chúc mừng! Bạn được vinh danh «Xuất sắc tháng ', MONTH(@dt), N'/', YEAR(@dt), N'»'),
                   (SELECT Nd = CONCAT(N'Điểm KPI tháng ', MONTH(@dt), N': ', FORMAT(ds.Diem, '0.##', 'vi-VN'), N' — đồng nghiệp có thể thả cảm xúc và chúc mừng bạn trên bảng vinh danh.'),
                           Kieu = 'MOTLAN', Khoa = ds.Khoa, Gui = CONVERT(varchar(19), @bg, 120) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   CONCAT('/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(@bai AS varchar(36))), 'info', 0, 0, @bg, 'he-thong:vinhdanh', @bg
            FROM ds
            WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = ds.TaiKhoanId AND b.LoaiNhac = N'VINHDANH'
                                AND b.NoiDung LIKE CONCAT(N'%"Khoa":"', ds.Khoa, N'"%'));
        END
    END

    /* ---------- (4) Công việc 5 sao ---------- */
    IF @sao5 = 1
    BEGIN
        -- ẩn / hiện lại theo số sao hiện tại (chỉ bài tự động, không đụng bài người dùng tự ẩn: NguoiAn = he-thong)
        UPDATE v SET An = 1, NguoiAn = 'he-thong', NgayAn = @bg
        FROM dbo.HR_VINHDANH v JOIN dbo.DUAN_CONGVIEC_SAO s ON v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36)))
        WHERE v.An = 0 AND ISNULL(s.KetQua, 0) < 5;
        UPDATE v SET An = 0, NguoiAn = NULL, NgayAn = NULL
        FROM dbo.HR_VINHDANH v JOIN dbo.DUAN_CONGVIEC_SAO s ON v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36)))
        WHERE v.An = 1 AND v.NguoiAn = 'he-thong' AND s.KetQua = 5;

        DECLARE @moi TABLE (BaiId uniqueidentifier, TaiKhoanId uniqueidentifier, Ten nvarchar(400), CongViecId uniqueidentifier);
        INSERT dbo.HR_VINHDANH (Id, Loai, Khoa, TaiKhoanId, Nam, Thang, TieuDe, NoiDung, NguoiTao, NgayTao)
        OUTPUT inserted.Id, inserted.TaiKhoanId, inserted.NoiDung, NULL INTO @moi
        SELECT NEWID(), 'THANHTICH', CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36))), cv.NguoiThucHienId, YEAR(s.NgayCham), MONTH(s.NgayCham),
               N'Công việc được chấm 5 sao',
               LEFT(CONCAT(N'«', LTRIM(RTRIM(cv.TenCongViec)), N'»',
                           CASE WHEN s.DoKho IS NOT NULL THEN CONCAT(N' — độ khó ', s.DoKho, N'/5') ELSE N'' END,
                           CASE WHEN NULLIF(LTRIM(s.NhanXet), N'') IS NOT NULL THEN CONCAT(N'. Nhận xét: ', s.NhanXet) ELSE N'.' END), 1000),
               s.NguoiCham, s.NgayCham
        FROM dbo.DUAN_CONGVIEC_SAO s
        JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = s.CongViecId
        WHERE s.KetQua = 5 AND s.NgayCham >= DATEADD(day, -7, @bg) AND cv.NguoiThucHienId IS NOT NULL
          AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = cv.NguoiThucHienId AND ISNULL(a.IsDeleted, 0) = 0)
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_VINHDANH v WHERE v.Khoa = CONCAT('bu:sao:', CAST(s.CongViecId AS varchar(36))));

        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), @rong, m.TaiKhoanId, N'VINHDANH', N'⭐ Công việc của bạn được chấm 5 sao — đã lên bảng vinh danh',
               (SELECT Nd = LEFT(m.Ten, 200), Kieu = 'MOTLAN', Khoa = CONCAT('vinhdanh-sao:', CAST(m.BaiId AS varchar(36))), Gui = CONVERT(varchar(19), @bg, 120)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               CONCAT('/ThongTinNhanSu/DiemDanhGia?tab=vd&bai=', CAST(m.BaiId AS varchar(36))), 'info', 0, 0, @bg, 'he-thong:vinhdanh', @bg
        FROM @moi m WHERE m.TaiKhoanId IS NOT NULL;
    END
END
GO

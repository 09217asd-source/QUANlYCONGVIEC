# Sinh script vá sp_CL_CHAMNHANH từ ĐỊNH NGHĨA SỐNG (thay thế chuỗi, không chép đè cả SP)
import sys, re
src = open(sys.argv[1]).read()
OUT = sys.argv[2]
assert 'DUNG-CHUNG-MAY-1212' not in src, 'đã vá rồi'
def rep(old, new, s):
    n = s.count(old); assert n == 1, (n, old[:80]); return s.replace(old, new)

# R1: chặn khi chấm → cảnh báo
old1 = """        -- CHỐNG CHẤM HỘ: điện thoại này (mã phần cứng) đã chấm / kích hoạt cho NGƯỜI KHÁC trong 12 giờ qua → chặn
        IF @iLenh LIKE '%cham' AND @NsQ IS NOT NULL AND @Hash <> '' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.HardwareHash = @Hash
                     AND x.NhanSuId <> @NsQ AND ISNULL(x.LanDungCuoi, x.NgayCap) > DATEADD(HOUR, -12, GETDATE()))
            THROW 51338,"""
new1 = """        -- CHỐNG CHẤM HỘ — 12/12 DUNG-CHUNG-MAY-1212 (chủ dự án): nhiều người lao động được DÙNG CHUNG một điện thoại → chỉ cảnh báo + ghi nhật ký «Dùng chung máy»;
        --   Cấu hình chung khoá CL_DUNGCHUNG_MAY {"Bat":false} → chặn chấm công như cũ (51338). Không nới xác minh SĐT + CCCD, hạn QR, GPS, ảnh.
        DECLARE @DcmTen NVARCHAR(400) = CASE WHEN @NsQ IS NOT NULL AND @Hash <> '' AND (@iLenh LIKE '%cham' OR @iLenh LIKE '%khai' OR @iLenh LIKE '%xem')
                                             THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsQ) END;
        IF @iLenh LIKE '%cham' AND @DcmTen IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
            THROW 51338,"""
src = rep(old1, new1, src)

# R2: gắn cảnh báo vào Them + ghi nhật ký sau khi chấm / khai thành công
old2 = """        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        RETURN;"""
new2 = """        IF @DcmTen IS NOT NULL SET @ThemQL = JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.DungChungMay', @DcmTen);   -- DUNG-CHUNG-MAY-1212: trang quét hiện cảnh báo vàng
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        IF @DcmTen IS NOT NULL AND @Mode IN ('cham', 'khai')
           AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE CachCham = 'TB' AND NhanSuId = @NsQ AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND LyDo LIKE N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm' ELSE N'khai' END + N'%')
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, CanhBao)
            VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm công' ELSE N'khai sản lượng' END + N') — 12 giờ qua máy này đã dùng cho: ' + @DcmTen, 300),
                    @NsQ, @DaQ, NULL, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
        RETURN;"""
src = rep(old2, new2, src)

# R3: xác minh SĐT + CCCD — cùng máy không tính «đổi thiết bị»; chặn → cảnh báo
old3 = """            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT) THEN 1 ELSE 0 END;
            -- chống chấm hộ: điện thoại này vừa dùng cho người khác trong 12 giờ
            IF @Hash <> '' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.HardwareHash = @Hash AND x.NhanSuId <> @NsT
                                       AND ISNULL(x.LanDungCuoi, x.NgayCap) > DATEADD(HOUR, -12, GETDATE()))
                THROW 51338,"""
new3 = """            --   DUNG-CHUNG-MAY-1212: thẻ cũ nằm trên CHÍNH điện thoại này (cùng mã máy) → kích hoạt lại không phải «đổi thiết bị» (nhiều người dùng chung máy, đổi qua lại)
            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT
                                                     AND NOT (@Hash <> '' AND ISNULL(HardwareHash, '') = @Hash)) THEN 1 ELSE 0 END;
            -- chống chấm hộ → DUNG-CHUNG-MAY-1212: mặc định chỉ cảnh báo «dùng chung máy»; Cấu hình chung CL_DUNGCHUNG_MAY {"Bat":false} thì chặn như cũ
            DECLARE @DcmTen2 NVARCHAR(400) = CASE WHEN @Hash <> '' THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsT) END;
            IF @DcmTen2 IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
                THROW 51338,"""
src = rep(old3, new3, src)

old4 = "SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, "
new4 = "SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, @DcmTen2 AS DungChungMay, "
src = rep(old4, new4, src)

old5 = """            IF @DoiTB = 1 UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = N'doi-thiet-bi', LyDoThuHoi = N'Kích hoạt lại trên điện thoại khác'
                          WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;"""
new5 = """            -- DUNG-CHUNG-MAY-1212: thẻ cũ cùng máy cũng thu hồi (mỗi người một thẻ điện thoại đang dùng), không báo «đổi thiết bị»
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = CASE WHEN @DoiTB = 1 THEN N'doi-thiet-bi' ELSE N'kich-hoat-lai' END,
                   LyDoThuHoi = CASE WHEN @DoiTB = 1 THEN N'Kích hoạt lại trên điện thoại khác' ELSE N'Kích hoạt lại trên cùng điện thoại' END
            WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;"""
src = rep(old5, new5, src)

old6 = """            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB"""
new6 = """            IF @DcmTen2 IS NOT NULL
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (xác nhận SĐT + CCCD) — 12 giờ qua máy này đã dùng cho: ' + @DcmTen2, 300), @NsT, @DaQ, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB"""
src = rep(old6, new6, src)

# R7: nhãn ở màn duyệt (danh sách ngày công)
old7 = "AND l.ThietBiLech = 1) AS ThietBiLech,\n"
new7 = ("AND l.ThietBiLech = 1) AS ThietBiLech,\n"
        "                   (SELECT TOP 1 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.CachCham = 'TB' AND l.DuAnId = n.DuAnId AND l.NhanSuId = n.NhanSuId) AS DungChungMay,   -- DUNG-CHUNG-MAY-1212\n")
src = rep(old7, new7, src)

# CREATE → CREATE OR ALTER
m = re.search(r'CREATE\s+PROC(EDURE)?\s+', src, re.I)
src = src[:m.start()] + 'CREATE OR ALTER PROCEDURE ' + src[m.end():]
open(OUT, 'w').write(src)
print('ok', len(src))

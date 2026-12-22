/* cc_may_nhac_chuagan_11-12.sql — Chuông cảnh báo «mã máy chấm công có lượt nhưng chưa gắn người» (11/12/2026)
   Chủ dự án: «23 mã máy có lượt chấm nhưng chưa gắn người có cảnh báo không? không có thì bổ sung».
   Trước đây chỉ có thẻ đếm trên màn (tab Hôm nay — chỉ 35 ngày; tab «Mã NS ↔ chấm công»), KHÔNG có chuông.
   dbo.sp_CC_May_NhacChuaGan — chạy trong job NhacVanHanh (30′, ngay sau sp_CC_May_DongBoZK):
     · người nhận = tài khoản đang hoạt động có quyền Sửa / Duyệt «Quản lý chấm công» hoặc ceo (cùng quyền gán mã ctytd-may-gan);
     · chỉ nhắc khi có lượt chưa gắn MỚI nhận sau lần nhắc trước (lần đầu: mọi lượt chưa gắn) → không nhắc lặp mỗi ngày cùng một tồn đọng;
     · tối đa 1 lần / ngày (khoá NHACMAY|yyyy-mm-dd trong NoiDung JSON), NguoiTao = 'he-thong:nhac-may';
     · bấm chuông mở /ThongTinNhanSu/Index#machamcong-chuagan (tự mở hộp gán, gợi ý người theo tên trên máy);
     · tắt bằng HT_CAUHINH_CHUNG CC_NHAC_TUDONG.BatMayChuaGan = false (Cấu hình chung › Nhắc chấm công tại công ty).
   @ThuKhong = 1: chỉ trả số đếm + người nhận, không ghi.
   Idempotent (CREATE OR ALTER). Không đổi dữ liệu khi chạy tệp.
   Đã chạy: DEV ✓ 11/12/2026 (thử: 11 người nhận, chạy lại cùng ngày không trùng, tin thử đã xoá) · PROD chờ chủ dự án «chạy PROD»
   Gỡ: DROP PROCEDURE dbo.sp_CC_May_NhacChuaGan; (và bỏ dòng trong NhacVanHanh.cs)
*/
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_NhacChuaGan
    @ThuKhong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Cf NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_NHAC_TUDONG');
    IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Cf, '$.BatMayChuaGan')), 1) = 0 AND @ThuKhong = 0 RETURN;

    DECLARE @Nay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Khoa NVARCHAR(40) = N'NHACMAY|' + CONVERT(VARCHAR(10), @Nay, 23);
    DECLARE @LanTruoc DATETIME = (SELECT MAX(NgayTao) FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = 'he-thong:nhac-may');
    DECLARE @DaNhacHomNay BIT = CASE WHEN @LanTruoc >= CAST(@Nay AS DATETIME) THEN 1 ELSE 0 END;

    DECLARE @SoMa INT, @SoLuot INT, @SoMaMoi INT, @SoLuotMoi INT, @Ds NVARCHAR(400);
    SELECT @SoMa = COUNT(DISTINCT MaMay), @SoLuot = COUNT(*),
           @SoMaMoi = COUNT(DISTINCT CASE WHEN @LanTruoc IS NULL OR NgayNhan > @LanTruoc THEN MaMay END),
           @SoLuotMoi = SUM(CASE WHEN @LanTruoc IS NULL OR NgayNhan > @LanTruoc THEN 1 ELSE 0 END)
    FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN';
    SELECT @Ds = STRING_AGG(x.MaMay + N' (' + CAST(x.So AS NVARCHAR(10)) + N')', N', ')
    FROM (SELECT TOP 8 MaMay, So = COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'CHUAGAN' GROUP BY MaMay ORDER BY COUNT(*) DESC) x;

    DECLARE @Nhan TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, UserName NVARCHAR(100));
    INSERT @Nhan
    SELECT t.Id, t.UserName FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND ISNULL(t.UserName, N'') <> N''
      AND (dbo.fn_HT_LaCeo(t.UserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlychamcongcontroller') & 20 <> 0);

    IF @ThuKhong = 1
    BEGIN
        SELECT SoMa = @SoMa, SoLuot = @SoLuot, SoMaMoi = @SoMaMoi, SoLuotMoi = ISNULL(@SoLuotMoi, 0), LanTruoc = @LanTruoc, DaNhacHomNay = @DaNhacHomNay,
               SeNhac = CAST(CASE WHEN @DaNhacHomNay = 0 AND ISNULL(@SoLuotMoi, 0) > 0 THEN 1 ELSE 0 END AS BIT),
               DanhSach = @Ds, NguoiNhan = (SELECT STRING_AGG(UserName, N', ') FROM @Nhan);
        RETURN;
    END
    IF @DaNhacHomNay = 1 OR ISNULL(@SoLuotMoi, 0) = 0 RETURN;

    DECLARE @Td NVARCHAR(200) = N'Máy chấm công: ' + CAST(@SoMa AS NVARCHAR(10)) + N' mã có lượt chấm chưa gắn người';
    DECLARE @Nd NVARCHAR(MAX) = (SELECT
        Nd = CAST(@SoLuot AS NVARCHAR(10)) + N' lượt chấm của ' + CAST(@SoMa AS NVARCHAR(10)) + N' mã máy chưa vào bảng công của ai'
             + CASE WHEN @LanTruoc IS NOT NULL THEN N' (mới từ lần nhắc trước: ' + CAST(@SoMaMoi AS NVARCHAR(10)) + N' mã, ' + CAST(@SoLuotMoi AS NVARCHAR(10)) + N' lượt)' ELSE N'' END
             + N'. Mã nhiều lượt nhất: ' + ISNULL(@Ds, N'') + N'. Mở «Mã NS ↔ chấm công» để gán đúng người — hệ thống gợi ý theo tên trên máy; người chưa có tài khoản phải tạo tài khoản trước.',
        Kieu = 'MOTLAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.TkId, 'NHAC', @Td, @Nd, N'/ThongTinNhanSu/Index#machamcong-chuagan', 'warn', 0, 0, GETDATE(), 'he-thong:nhac-may', GETDATE()
    FROM @Nhan n;
END
GO

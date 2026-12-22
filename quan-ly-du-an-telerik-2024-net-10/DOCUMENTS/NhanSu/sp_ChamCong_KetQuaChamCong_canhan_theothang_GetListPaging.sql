/* 30/11/2026 — Code gọi (CHAMCONGService.ThongKeKetQuaChamCongCaNhanTheoThang → màn Chấm công tại hiện trường / Kết quả chấm công cá nhân
   theo tháng) nhưng PROD/DEV đều thiếu nên lưới báo lỗi. Một dòng cho tài khoản đang đăng nhập (CHAMCONG.NhanVienId = TAIKHOAN.Id);
   ô NGAY_dd = 'HH:mm - HH:mm' (giờ vào sớm nhất – giờ ra muộn nhất trong ngày), '*' đánh dấu có chấm tại hiện trường. Chỉ đọc. PROD + DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_ChamCong_KetQuaChamCong_canhan_theothang_GetListPaging
    @iNam int, @iThang int, @iTaiKhoanHienTaiId uniqueidentifier, @iTextSearch nvarchar(500) = NULL,
    @iPageIndex int = 0, @iRowsPerPage int = 50, @oTotalRow bigint OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Tu date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @Den date = DATEADD(month, 1, @Tu);
    ;WITH ngay AS (
        SELECT DAY(c.NgayThang) AS Ngay, MIN(c.GioVao) AS Vao, MAX(ISNULL(c.GioRa, c.GioVao)) AS Ra,
               MAX(CASE WHEN c.GioRa IS NOT NULL THEN 1 ELSE 0 END) AS CoRa,
               MAX(CASE WHEN ISNULL(c.IsChamCongTaiHienTruong,0) = 1 THEN 1 ELSE 0 END) AS HienTruong
        FROM dbo.CHAMCONG c
        WHERE c.NhanVienId = @iTaiKhoanHienTaiId AND ISNULL(c.IsDeleted,0) = 0 AND c.NgayThang >= @Tu AND c.NgayThang < @Den
        GROUP BY DAY(c.NgayThang)
    ), d AS (
        SELECT Ngay, CONVERT(varchar(5), Vao, 108) + CASE WHEN CoRa = 1 THEN ' - ' + CONVERT(varchar(5), Ra, 108) ELSE '' END
                     + CASE WHEN HienTruong = 1 THEN ' *' ELSE '' END AS O
        FROM ngay
    )
    SELECT t.Id, t.Id AS NhanVienId, ISNULL(v.HoTen, t.Ten) AS HoTen, v.MaNhanSu AS SoThe,
           MAX(CASE WHEN d.Ngay=1 THEN d.O END) AS NGAY_01,
           MAX(CASE WHEN d.Ngay=2 THEN d.O END) AS NGAY_02,
           MAX(CASE WHEN d.Ngay=3 THEN d.O END) AS NGAY_03,
           MAX(CASE WHEN d.Ngay=4 THEN d.O END) AS NGAY_04,
           MAX(CASE WHEN d.Ngay=5 THEN d.O END) AS NGAY_05,
           MAX(CASE WHEN d.Ngay=6 THEN d.O END) AS NGAY_06,
           MAX(CASE WHEN d.Ngay=7 THEN d.O END) AS NGAY_07,
           MAX(CASE WHEN d.Ngay=8 THEN d.O END) AS NGAY_08,
           MAX(CASE WHEN d.Ngay=9 THEN d.O END) AS NGAY_09,
           MAX(CASE WHEN d.Ngay=10 THEN d.O END) AS NGAY_10,
           MAX(CASE WHEN d.Ngay=11 THEN d.O END) AS NGAY_11,
           MAX(CASE WHEN d.Ngay=12 THEN d.O END) AS NGAY_12,
           MAX(CASE WHEN d.Ngay=13 THEN d.O END) AS NGAY_13,
           MAX(CASE WHEN d.Ngay=14 THEN d.O END) AS NGAY_14,
           MAX(CASE WHEN d.Ngay=15 THEN d.O END) AS NGAY_15,
           MAX(CASE WHEN d.Ngay=16 THEN d.O END) AS NGAY_16,
           MAX(CASE WHEN d.Ngay=17 THEN d.O END) AS NGAY_17,
           MAX(CASE WHEN d.Ngay=18 THEN d.O END) AS NGAY_18,
           MAX(CASE WHEN d.Ngay=19 THEN d.O END) AS NGAY_19,
           MAX(CASE WHEN d.Ngay=20 THEN d.O END) AS NGAY_20,
           MAX(CASE WHEN d.Ngay=21 THEN d.O END) AS NGAY_21,
           MAX(CASE WHEN d.Ngay=22 THEN d.O END) AS NGAY_22,
           MAX(CASE WHEN d.Ngay=23 THEN d.O END) AS NGAY_23,
           MAX(CASE WHEN d.Ngay=24 THEN d.O END) AS NGAY_24,
           MAX(CASE WHEN d.Ngay=25 THEN d.O END) AS NGAY_25,
           MAX(CASE WHEN d.Ngay=26 THEN d.O END) AS NGAY_26,
           MAX(CASE WHEN d.Ngay=27 THEN d.O END) AS NGAY_27,
           MAX(CASE WHEN d.Ngay=28 THEN d.O END) AS NGAY_28,
           MAX(CASE WHEN d.Ngay=29 THEN d.O END) AS NGAY_29,
           MAX(CASE WHEN d.Ngay=30 THEN d.O END) AS NGAY_30,
           MAX(CASE WHEN d.Ngay=31 THEN d.O END) AS NGAY_31
    FROM dbo.TAIKHOAN t
    LEFT JOIN dbo.V_TAIKHOAN_NHANSU v ON v.TaiKhoanId = t.Id
    LEFT JOIN d ON 1 = 1
    WHERE t.Id = @iTaiKhoanHienTaiId
    GROUP BY t.Id, v.HoTen, t.Ten, v.MaNhanSu;
    SET @oTotalRow = @@ROWCOUNT;
END
GO

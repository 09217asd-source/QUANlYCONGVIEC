/* =====================================================================================================================
   hienltt: BỎ khỏi cấu hình «toàn bộ menu» (HT_CAUHINH_CHUNG 'QUYEN_TOAN_MENU') — 11/12/2026 khuya (phiên Mô tả smartbee)
   Chủ dự án: «ko đúng như hình mẫu gửi đối với quyền hienltt» / «bị lặp chức năng quá nhiều».
   Nguyên nhân: 15:44 11/12 phiên này đặt QUYEN_TOAN_MENU = {"Bat":true,"TaiKhoan":["hienltt"]} → fn_HT_QuyenRieng_Bo bỏ qua
   mọi hạn chế riêng của hienltt → menu (sp_HT_UYQUYEN_Menu) vẫn hiện Văn bản / Bán hàng / Chấm công SL… dù quyen_hienltt_6nhom_11-12.sql
   đã chặn (MaBo=63). Sau khi bỏ: menu + quyền BE = đúng 6 nhóm theo ảnh mẫu.
   · Chỉ gỡ «hienltt» khỏi danh sách; danh sách rỗng thì Bat = false. Tài khoản khác (nếu có) giữ nguyên.
   · Sao lưu giá trị cũ: _bk_CAUHINH_toanmenu_hienltt_20261211.  Idempotent.
   Phục hồi:
     UPDATE C SET GiaTri = B.GiaTri, NguoiSua = B.NguoiSua, NgaySua = B.NgaySua
     FROM dbo.HT_CAUHINH_CHUNG C JOIN dbo._bk_CAUHINH_toanmenu_hienltt_20261211 B ON B.Khoa = C.Khoa;
   Đã chạy: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «cấu hình … trên PROD»; QUYEN_TOAN_MENU = {"Bat":false,"TaiKhoan":[]})
   ===================================================================================================================== */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_CAUHINH_toanmenu_hienltt_20261211') IS NULL
    SELECT Khoa, GiaTri, NguoiSua, NgaySua INTO dbo._bk_CAUHINH_toanmenu_hienltt_20261211
    FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QUYEN_TOAN_MENU';
GO
DECLARE @cu NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QUYEN_TOAN_MENU');
IF @cu IS NOT NULL AND ISJSON(@cu) = 1
   AND EXISTS (SELECT 1 FROM OPENJSON(@cu, '$.TaiKhoan') WHERE LOWER(LTRIM(RTRIM([value]))) = 'hienltt')
BEGIN
    DECLARE @ds NVARCHAR(MAX) = (SELECT '[' + ISNULL(STRING_AGG('"' + STRING_ESCAPE([value], 'json') + '"', ','), '') + ']'
                                 FROM OPENJSON(@cu, '$.TaiKhoan') WHERE LOWER(LTRIM(RTRIM([value]))) <> 'hienltt');
    DECLARE @moi NVARCHAR(MAX) = JSON_MODIFY(JSON_MODIFY(@cu, '$.TaiKhoan', JSON_QUERY(@ds)), '$.Bat',
                                 CASE WHEN @ds = '[]' THEN CAST(0 AS BIT) ELSE CAST(1 AS BIT) END);
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @moi, NguoiSua = 'claude:quyen-hienltt-1112', NgaySua = GETDATE()
    WHERE Khoa = 'QUYEN_TOAN_MENU';
END
GO

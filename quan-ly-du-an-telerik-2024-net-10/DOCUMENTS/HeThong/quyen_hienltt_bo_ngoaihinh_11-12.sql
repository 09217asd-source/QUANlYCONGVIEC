/* =====================================================================================================================
   hienltt: BỎ QUYỀN các chức năng KHÔNG có trong menu hình mẫu — 11/12/2026 khuya (phiên Mô tả smartbee)
   Chủ dự án: «tôi muốn tập trung cho tài khoản hienltt theo nhóm menu đã gửi, bỏ các chức năng khác ra» + «bỏ phân quyền cho hienltt các chức năng khác».
   Đã có trước: quyen_hienltt_6nhom_11-12.sql (bỏ mọi chức năng ngoài 6 nhóm + Chấm công – SL).
   Tệp này bỏ thêm các chức năng TRONG 6 nhóm nhưng không ứng với mục nào trong hình (quản lý lương/chấm công cũ, thống kê trùng):
     thongkeviec (Thống kê việc), quanlycongviec_vieccuoithang (Việc chốt cuối tháng), phieuinluong, pckhac, pcxangxe,
     quanlychamcong, nhansungaylamviec (Quản lý chấm công – ngày công), bangchamcongtheogio (Thống kê giờ ra/vào).
   GIỮ (dù không có dòng riêng trong hình) vì màn trong hình đang dùng tới hoặc là việc cá nhân của chính hienltt:
     tab của màn gốc (Dự án quá hạn, Hồ sơ mẫu, Quản lý chi / chứng từ / tạm ứng / thanh toán, Tài sản đang quản lý, tab giờ công…),
     Công việc (QLCV) + Phân công dự án + Khách hàng / Chủ đầu tư + Kế hoạch / Chi phí dự án (luồng Thêm dự án → Kế hoạch),
     chấm công / nghỉ phép / làm từ xa cá nhân, Điểm KPI + Quy chế (KPI của tôi), Phụ lục HĐ (tab hồ sơ).
   Cách làm như tệp 6 nhóm: HT_QUYEN_RIENG.MaBo = 63 (hạn chế riêng thắng mọi nhóm), không đổi vai trò / nhóm dùng chung. Idempotent.
   Sao lưu: _bk_QUYENRIENG_hienlttngoaihinh_20261211. Phục hồi: khối cuối tệp.
   Đã chạy: DEV ✓ 11/12 khuya · PROD ✗ KHÔNG chạy — ĐÃ THAY bằng quyen_hienltt_menu_hinh_11-12.sql (8 chức năng này nay là lối vào của mục trong hình)
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @user VARCHAR(256) = 'hienltt';
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @user AND ISNULL(IsDeleted, 0) = 0);
IF @tk IS NULL BEGIN SELECT KetQua = N'Không có tài khoản ' + @user; RETURN; END;
DECLARE @bo TABLE (ControllerName VARCHAR(200) PRIMARY KEY);
INSERT @bo VALUES ('thongkevieccontroller'), ('quanlycongviec_vieccuoithangcontroller'), ('phieuinluongcontroller'), ('pckhaccontroller'), ('pcxangxecontroller'),
                  ('quanlychamcongcontroller'), ('nhansungaylamvieccontroller'), ('bangchamcongtheogiocontroller');
SELECT b.ControllerName, MaTruoc = dbo.fn_HT_QuyenHieuLuc_Ma(@user, b.ControllerName) INTO #truoc FROM @bo b;
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_QUYENRIENG_hienlttngoaihinh_20261211') IS NULL
        SELECT *, NgaySaoLuu = GETDATE() INTO dbo._bk_QUYENRIENG_hienlttngoaihinh_20261211 FROM dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;
    UPDATE r SET MaBo = 63, MaThem = 0, LyDo = N'Chỉ chức năng theo menu hình mẫu (chủ dự án 11/12 khuya)', NguoiSua = 'claude:quyen-hienltt-ngoaihinh-1112', NgaySua = GETDATE()
    FROM dbo.HT_QUYEN_RIENG r JOIN @bo b ON b.ControllerName = r.ControllerName WHERE r.TaiKhoanId = @tk AND (r.MaBo <> 63 OR ISNULL(r.MaThem, 0) <> 0);
    INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, LyDo, NguoiSua, NgaySua)
    SELECT @tk, b.ControllerName, 63, 0, N'Chỉ chức năng theo menu hình mẫu (chủ dự án 11/12 khuya)', 'claude:quyen-hienltt-ngoaihinh-1112', GETDATE()
    FROM @bo b WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = @tk AND r.ControllerName = b.ControllerName);
COMMIT;
SELECT t.ControllerName, t.MaTruoc, MaSau = dbo.fn_HT_QuyenHieuLuc_Ma(@user, t.ControllerName) FROM #truoc t ORDER BY 1;
GO
/* ===== PHỤC HỒI =====
DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hienltt');
BEGIN TRAN;
DELETE dbo.HT_QUYEN_RIENG WHERE TaiKhoanId = @tk;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem)
SELECT TaiKhoanId, ControllerName, MaBo, LyDo, NguoiSua, NgaySua, MaThem FROM dbo._bk_QUYENRIENG_hienlttngoaihinh_20261211;
COMMIT;
*/

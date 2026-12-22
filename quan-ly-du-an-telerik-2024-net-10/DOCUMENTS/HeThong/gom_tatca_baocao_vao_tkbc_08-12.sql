/* =====================================================================================================================
   ĐƯA TẤT CẢ CHỨC NĂNG BÁO CÁO / THỐNG KÊ VÀO NHÓM «Thống kê - Báo cáo» (08/12/2026)
   Chủ dự án 08/12: «đưa tất cả chức năng báo cáo vô trong nhóm này».
   Chuyển NhomQuyenId → nhóm «Thống kê - Báo cáo» cho 7 CN báo cáo/thống kê còn rải ở các nhóm khác.
   TRỪ: baocaokiemthu_phamvikiemthucontroller (báo cáo kiểm thử phần mềm — màn dev/test, không phải báo cáo nghiệp vụ).
   Chỉ đổi gom nhóm/hiển thị, KHÔNG đổi quyền thật (PHANQUYEN khoá theo ControllerName).
   Idempotent. Sao lưu: _bk_SYS_MENU_baocao_all_20261208. Đảo ngược: khối cuối tệp.
   Đã chạy: PROD 08/12/2026 ✓ (chuyển 7 → nhóm có 17 CN) · DEV 08/12/2026 ✓ (6 → 15 CN, DEV thiếu vài controller).
            Menu trái FE có cache → đăng nhập lại để thấy.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @dich UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Thống kê - Báo cáo');
DECLARE @cv TABLE (C VARCHAR(256) PRIMARY KEY);
INSERT @cv VALUES ('thongkeketquacongvieccontroller'),('thongkeketquacongviecduancontroller'),('thongkevieccontroller'),
                  ('baocaocongtaccontroller'),('thongkeloinhuanbanhangcontroller'),('thongkequanlychicontroller'),
                  ('thongketaichinhcontroller');
BEGIN TRAN;
    IF OBJECT_ID('dbo._bk_SYS_MENU_baocao_all_20261208') IS NULL
        SELECT ControllerName, NhomQuyenId, NgaySaoLuu = GETDATE()
        INTO dbo._bk_SYS_MENU_baocao_all_20261208
        FROM dbo.SYS_MENU WHERE ControllerName IN (SELECT C FROM @cv);

    UPDATE m SET m.NhomQuyenId = @dich
    FROM dbo.SYS_MENU m WHERE m.ControllerName IN (SELECT C FROM @cv) AND ISNULL(m.NhomQuyenId,0x0) <> @dich;
    DECLARE @so INT = @@ROWCOUNT;
COMMIT;
SELECT NhomDich = @dich, SoChuyen = @so, TongCN_Nhom = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE NhomQuyenId = @dich);

/* ===== ĐẢO NGƯỢC =====
UPDATE m SET m.NhomQuyenId = b.NhomQuyenId
FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_baocao_all_20261208 b ON b.ControllerName = m.ControllerName;
*/

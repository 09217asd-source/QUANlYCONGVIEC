/* =====================================================================================================
   DỌN DÒNG TRÙNG PHANQUYEN (06/12/2026) — danh sách: DOCUMENTS/HeThong/RaSoat_PhanQuyenTrung_06-12.md
   Phương án 1: giữ dòng ĐANG ÁP DỤNG (dòng sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser trả đầu tiên ngày 06/12), xoá 23 dòng còn lại
   → quyền thực tế của mọi tài khoản không đổi, và hết phụ thuộc thứ tự SQL trả về.
   ĐÃ CHẠY PROD 06/12/2026 (chủ dự án: «Chạy, giữ dòng cũ» = phương án 1): xoá 23 dòng, PHANQUYEN 941 → 918, còn 0 cặp trùng; sao lưu 46 dòng ở `_bk_phanquyen_trung_20261206`; quyền thực tế (dòng đầu) + menu của 114/114 tài khoản KHÔNG đổi (chụp trước/sau); SP uỷ quyền = SP cũ 114/114. DEV không có dòng trùng (0 cặp) → không chạy DEV.
   Script chỉ dành cho PROD (Id của PROD; chạy trên DEV sẽ THROW 51990 vì không khớp dòng nào).
   ===================================================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
IF OBJECT_ID('dbo._bk_phanquyen_trung_20261206', 'U') IS NULL
    SELECT * INTO dbo._bk_phanquyen_trung_20261206 FROM dbo.PHANQUYEN
    WHERE Id IN (SELECT Id FROM dbo.PHANQUYEN P WHERE EXISTS (SELECT 1 FROM dbo.PHANQUYEN Q WHERE Q.VaiTroId = P.VaiTroId AND Q.ControllerName = P.ControllerName AND Q.Id <> P.Id));
GO
BEGIN TRAN;
DELETE dbo.PHANQUYEN WHERE Id IN (
    '68DB6941-5E5F-403B-8A90-C5DB2DD4DE74',
    '6E0D53F0-D5DB-49DA-AC44-D74B2C158238',
    '3BF9B6C4-31D8-4E74-B971-FCCE61989EF6',
    'A81C077A-48FC-486E-924B-628ABF262B1D',
    'CE7C8E77-4155-4D5A-BDA9-CBB7C26909B6',
    '1249D14B-7265-415A-BDFF-F498A3CDE63A',
    'A27F45F7-9929-4070-91E2-933B843B4195',
    'C54A6087-0A34-44C5-AF82-33C57FCCCEF8',
    'D33B2319-FFD0-4511-8DD5-AFD6AE10C0B6',
    'AAD0C234-C923-4CF2-83A9-68F428B9A62D',
    '8F5BF766-7A8F-49C9-8AB3-CF9FAC8C69F8',
    '86B50219-3EAB-4450-8FDD-414FB5FAE8D2',
    '89135317-03E2-489D-A13A-AE1BD4A965FF',
    '9554FAE3-02A0-473B-B963-E06352DA5F49',
    '0B112ABF-1956-4434-AD3C-B4AF76F9170F',
    '1C4C7B77-8475-4D84-98DB-F947F8EAFDD0',
    '5824A74B-1967-43BB-A0DD-A6CD5D3A1178',
    '93D2408D-5986-461A-AECA-8581D1059251',
    '1B856534-2DA8-41F4-AB76-473F066B3161',
    '7E436886-7216-404A-BFA6-5246368170AF',
    'E0659919-2D89-453B-B861-878B6BA4DF91',
    '8C5E5278-4295-4356-9DD2-C101BB0A24CC',
    '66116A65-04C8-4705-8787-7043A32C4E6F');
IF @@ROWCOUNT <> 23 BEGIN ROLLBACK; THROW 51990, N'Số dòng xoá khác 23 — dừng, không đổi gì.', 1; END
IF EXISTS (SELECT 1 FROM dbo.PHANQUYEN GROUP BY VaiTroId, ControllerName HAVING COUNT(*) > 1) BEGIN ROLLBACK; THROW 51991, N'Vẫn còn dòng trùng — dừng.', 1; END
COMMIT;
GO
/* ---------- PHỤC HỒI ----------
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT B.Id, B.VaiTroId, B.ControllerName, B.IsXem, B.IsThem, B.IsCapNhat, B.IsXoa, B.IsDuyet, B.IsThongKe
FROM dbo._bk_phanquyen_trung_20261206 B WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN P WHERE P.Id = B.Id);
*/

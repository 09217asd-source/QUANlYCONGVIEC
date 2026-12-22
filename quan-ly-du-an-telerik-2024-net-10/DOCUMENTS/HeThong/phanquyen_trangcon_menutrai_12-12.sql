/* ============================================================================
   Phân quyền menu trái có hiệu lực thật — 12/12/2026
   Báo cáo: DOCUMENTS/HeThong/RaSoat_PhanQuyen_MenuTrai_12-12.md. Chủ dự án: «Sửa cả 4» + chọn «Giữ nguyên, trừ CCTC».

   1. 11 trang con có dòng SYS_MENU riêng nay xét quyền Xem theo CHÍNH dòng đó (FE BaseController.ChanTrangCon). Trước đây màn xét theo
      màn cha nên tắt dòng con chỉ ẩn menu. Để KHÔNG AI MẤT QUYỀN: người đang có Xem màn cha nhưng chưa có Xem dòng con → cấp quyền riêng
      Xem dòng con (sp_HT_QuyenRieng_Luu, người 'admin', có nhật ký). CHỈ cấp ở lần chạy đầu (chạy lại không cấp lại người admin đã tắt).
      Người bị admin «bỏ riêng» Xem dòng con thì không cấp (giữ ý định hạn chế).
      «Cơ cấu tổ chức» (thongtinnhansu_khaibaotochuccontroller) KHÔNG cấp: chỉ admin theo quyết định 09/12 (PROD đo 12/12: 14 người mất lối vào).
   2. 4 dòng Hàng hóa / Phiếu nhập / Bán hàng / Bảng tổng hợp lợi nhuận: CoXem = 1 → màn Phân quyền vai trò có ô Xem.
   3. Dòng hỏng 'thongkebaocaocongvieccanhan' (thiếu đuôi controller, trùng trang với 'thongkebaocaocongvieccanhancontroller'): IsActived = 0.
      PROD đo 12/12: 9 vai trò có dòng hỏng đều đã có Xem + TK ở dòng đúng → không ai mất quyền. PHANQUYEN giữ nguyên để phục hồi.
   FE kèm theo (chờ deploy): BaseControlller.cs ChanTrangCon + Views/Shared/KhongQuyenTrangCon.cshtml + 13 action; sb-khung.js tên mẫu.
   Chạy SQL TRƯỚC hay SAU deploy FE đều được (FE cũ không xét dòng con; SQL chỉ cấp thêm).
   Idempotent.
   ĐÃ CHẠY: DEV ✓ 12/12 (6 TK) · PROD ✓ 12/12 («Chạy PROD»: 20 người × 3 dòng Công nợ / Lợi nhuận – Phân phối / Tổng hợp; kiểm lại 0 lệch, 14 người hết Cơ cấu tổ chức như đã chọn).
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON;

DECLARE @LanDau bit = CASE WHEN OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_trangcon_20261212') IS NULL THEN 1 ELSE 0 END;
IF OBJECT_ID('dbo._bk_SYS_MENU_trangcon_20261212') IS NULL SELECT * INTO dbo._bk_SYS_MENU_trangcon_20261212 FROM dbo.SYS_MENU;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_trangcon_20261212') IS NULL SELECT * INTO dbo._bk_HT_QUYEN_RIENG_trangcon_20261212 FROM dbo.HT_QUYEN_RIENG;

-- 1. Cấp sẵn Xem dòng con cho người đang vào được qua màn cha (chỉ lần đầu)
DECLARE @Con TABLE (Con varchar(100) PRIMARY KEY, Cha varchar(100));
INSERT @Con VALUES
 ('thongtintaisan_khauhaocontroller', 'thongtintaisancontroller'), ('thongtintaisan_giaonhanxecontroller', 'thongtintaisancontroller'),
 ('thongtintaisan_baotricontroller', 'thongtintaisancontroller'), ('thongtintaisan_baocaocontroller', 'thongtintaisancontroller'),
 ('chiphiduan_kehoachtaichinhcontroller', 'chiphiduancontroller'), ('chiphiduan_congnocontroller', 'chiphiduancontroller'),
 ('chiphiduan_loinhuanphanphoicontroller', 'chiphiduancontroller'), ('chiphiduan_tonghoptaichinhcontroller', 'chiphiduancontroller'),
 ('xulycongviec_menugiaovieccontroller', 'xulycongvieccontroller'), ('xulycongviec_menubaocaonhanhcontroller', 'xulycongvieccontroller'),
 ('quanlycongviec_vieccuoithangcontroller', 'quanlycongvieccontroller');
DELETE c FROM @Con c WHERE NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU m WHERE m.ControllerName = c.Con AND ISNULL(m.IsActived, 1) = 1);

DECLARE @Cap TABLE (TaiKhoanId uniqueidentifier, UserName varchar(256), Ma varchar(100));
DECLARE @BiBo TABLE (UserName varchar(256), Ma varchar(100));
IF @LanDau = 1
BEGIN
    ;WITH TK AS (SELECT Id, UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName IS NOT NULL AND LOWER(UserName) <> 'admin'),
    X AS (SELECT t.Id, t.UserName, c.Con, dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, c.Cha) & 1 Cha, dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, c.Con) & 1 Con1,
                 ISNULL(r.MaBo, 0) & 1 Bo
          FROM TK t CROSS JOIN @Con c LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = t.Id AND r.ControllerName = c.Con)
    INSERT @Cap SELECT Id, UserName, Con FROM X WHERE Cha = 1 AND Con1 = 0 AND Bo = 0;

    ;WITH TK AS (SELECT Id, UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName IS NOT NULL AND LOWER(UserName) <> 'admin')
    INSERT @BiBo SELECT t.UserName, c.Con FROM TK t CROSS JOIN @Con c JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = t.Id AND r.ControllerName = c.Con
    WHERE r.MaBo & 1 = 1 AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, c.Cha) & 1 = 1;
END

DECLARE @Id uniqueidentifier, @Json nvarchar(max);
DECLARE @KQ TABLE (SoThayDoi int, Lo varchar(36), UserName varchar(256));
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR
    SELECT TaiKhoanId, (SELECT c2.Ma AS c, 1 | ISNULL(r.MaThem, 0) AS t FROM @Cap c2 LEFT JOIN dbo.HT_QUYEN_RIENG r ON r.TaiKhoanId = c2.TaiKhoanId AND r.ControllerName = c2.Ma
                        WHERE c2.TaiKhoanId = c.TaiKhoanId FOR JSON PATH)
    FROM @Cap c GROUP BY TaiKhoanId;
OPEN cu; FETCH NEXT FROM cu INTO @Id, @Json;
WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT @KQ EXEC dbo.sp_HT_QuyenRieng_Luu @iNguoi = 'admin', @iTaiKhoanId = @Id, @iJson = @Json,
        @iLyDo = N'12/12/2026 chủ dự án duyệt «trang con xét quyền theo dòng riêng» — giữ người đang vào được qua màn cha';
    FETCH NEXT FROM cu INTO @Id, @Json;
END
CLOSE cu; DEALLOCATE cu;

-- 2. Cờ «Có Xem» cho 4 dòng chỉ có Thống kê
UPDATE dbo.SYS_MENU SET CoXem = 1
WHERE ControllerName IN ('hanghoacontroller', 'phieunhapcontroller', 'banhangcontroller', 'thongkeloinhuanbanhangcontroller') AND ISNULL(CoXem, 0) = 0;

-- 3. Tắt dòng hỏng
UPDATE dbo.SYS_MENU SET IsActived = 0 WHERE ControllerName = 'thongkebaocaocongvieccanhan' AND ISNULL(IsActived, 1) = 1
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'thongkebaocaocongvieccanhancontroller' AND ISNULL(IsActived, 1) = 1);

-- 4. Kiểm
SELECT LanDau = @LanDau, SoNguoiCap = (SELECT COUNT(DISTINCT TaiKhoanId) FROM @Cap), SoLo = (SELECT COUNT(*) FROM @KQ WHERE SoThayDoi > 0);
SELECT Ma, SoNguoi = COUNT(*), Nguoi = STRING_AGG(UserName, ', ') FROM @Cap GROUP BY Ma;
SELECT BiBoRieng_KhongCap = Ma, Nguoi = STRING_AGG(UserName, ', ') FROM @BiBo GROUP BY Ma;
SELECT ControllerName, CoXem, IsActived FROM dbo.SYS_MENU
WHERE ControllerName IN ('hanghoacontroller', 'phieunhapcontroller', 'banhangcontroller', 'thongkeloinhuanbanhangcontroller', 'thongkebaocaocongvieccanhan');
GO

/* ===== PHỤC HỒI =====
-- (1) Quyền riêng đã cấp: trả HT_QUYEN_RIENG của 11 dòng con về bản sao lưu (dòng khác không đụng; nhật ký HT_QUYEN_RIENG_LS giữ lại)
DECLARE @Ds TABLE (Ma varchar(100));
INSERT @Ds VALUES ('thongtintaisan_khauhaocontroller'), ('thongtintaisan_giaonhanxecontroller'), ('thongtintaisan_baotricontroller'), ('thongtintaisan_baocaocontroller'),
 ('chiphiduan_kehoachtaichinhcontroller'), ('chiphiduan_congnocontroller'), ('chiphiduan_loinhuanphanphoicontroller'), ('chiphiduan_tonghoptaichinhcontroller'),
 ('xulycongviec_menugiaovieccontroller'), ('xulycongviec_menubaocaonhanhcontroller'), ('quanlycongviec_vieccuoithangcontroller');
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName IN (SELECT Ma FROM @Ds);
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_trangcon_20261212 WHERE ControllerName IN (SELECT Ma FROM @Ds);
-- (2) Cờ + dòng hỏng
UPDATE m SET m.CoXem = b.CoXem, m.IsActived = b.IsActived FROM dbo.SYS_MENU m JOIN dbo._bk_SYS_MENU_trangcon_20261212 b ON b.ControllerName = m.ControllerName
WHERE m.ControllerName IN ('hanghoacontroller', 'phieunhapcontroller', 'banhangcontroller', 'thongkeloinhuanbanhangcontroller', 'thongkebaocaocongvieccanhan');
-- FE: hoàn lại ChanTrangCon ở 13 action nếu muốn quay về xét theo màn cha.
*/

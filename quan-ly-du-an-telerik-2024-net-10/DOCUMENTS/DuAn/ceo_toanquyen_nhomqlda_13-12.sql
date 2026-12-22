/* ============================================================================
   ceo TOÀN QUYỀN mọi chức năng nhóm «Quản lý dự án» (13/12/2026, chủ dự án:
   «phân quyền cho tài khoản ceo toàn quyền chức năng quản lý dự án và quyền này trên PROD»)
   - Cách cấp: quyền riêng từng người HT_QUYEN_RIENG (admin thấy / chỉnh ở /VaiTro › Phân quyền từng người),
     không viết cứng trong code, không đổi vai trò dùng chung của người khác.
   - Mỗi chức năng (SYS_MENU) trong cây nhóm «Quản lý dự án» (mọi cấp con, kể cả dòng «chucnang» và dòng ẩn menu):
     ceo được MỌI thao tác chức năng đó có (CoXem/CoThem/CoCapNhat/CoXoa/CoDuyet/CoThongKe; NULL coi là có),
     gỡ mọi hạn chế riêng (MaBo) ở các bit đó.
   - Chỉ thêm quyền: không bớt quyền nào của ceo hay người khác (kiểm cuối tệp: DongMatQuyen = 0, DongDoiNguoiKhac = 0).
   ĐÃ CHẠY: DEV ✓ 13/12 (cây nhóm DEV chỉ 3 chức năng, thêm 3 dòng) · PROD ✓ 13/12 (chủ dự án nói rõ «trên PROD»): 17 chức năng, sửa 1 + thêm 15 dòng quyền riêng ceo;
   ceo đủ mọi thao tác 17/17; 0 dòng mất quyền, 0 người khác đổi; sao lưu 32 dòng _bk_HT_QUYEN_RIENG_ceoqlda_20261213
   PHỤC HỒI: khối cuối tệp (từ _bk_HT_QUYEN_RIENG_ceoqlda_20261213).
   ============================================================================ */
SET NOCOUNT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = 'ceo') THROW 51960, N'Không có tài khoản ceo.', 1;
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_ceoqlda_20261213') IS NULL
    SELECT r.* INTO dbo._bk_HT_QUYEN_RIENG_ceoqlda_20261213 FROM dbo.HT_QUYEN_RIENG r JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId WHERE t.UserName = 'ceo';
EXEC dbo.sp_HT_Quyen_ChupAnh @iNhan = N'ceoqlda-truoc 13/12', @iNguoi = 'claude:kho-hoso-duan';
GO
SET NOCOUNT ON; SET XACT_ABORT ON;
DROP TABLE IF EXISTS #Nhom;
DECLARE @Ceo uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo');
;WITH N AS (SELECT Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý dự án' AND ParentId IS NULL
            UNION ALL SELECT c.Id FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN N ON c.ParentId = N.Id)
SELECT C = LOWER(m.ControllerName),
       Co = MAX(CAST(ISNULL(m.CoXem,1) AS int) + 2*CAST(ISNULL(m.CoThem,1) AS int) + 4*CAST(ISNULL(m.CoCapNhat,1) AS int)
          + 8*CAST(ISNULL(m.CoXoa,1) AS int) + 16*CAST(ISNULL(m.CoDuyet,1) AS int) + 32*CAST(ISNULL(m.CoThongKe,1) AS int))
INTO #Nhom
FROM dbo.SYS_MENU m
WHERE m.NhomQuyenId IN (SELECT Id FROM N) AND ISNULL(m.ControllerName, '') <> ''
GROUP BY LOWER(m.ControllerName);
IF NOT EXISTS (SELECT 1 FROM #Nhom) THROW 51961, N'Không tìm thấy chức năng nào trong nhóm «Quản lý dự án».', 1;
BEGIN TRAN;
UPDATE r SET MaThem = r.MaThem | n.Co, MaBo = r.MaBo & ~n.Co,
       LyDo = LEFT(ISNULL(NULLIF(r.LyDo, '') + N' · ', N'') + N'13/12 ceo toàn quyền nhóm Quản lý dự án', 500), NguoiSua = 'admin', NgaySua = GETDATE()
FROM dbo.HT_QUYEN_RIENG r JOIN #Nhom n ON n.C = LOWER(r.ControllerName)
WHERE r.TaiKhoanId = @Ceo AND ((r.MaThem & n.Co) <> n.Co OR (r.MaBo & n.Co) <> 0);
DECLARE @Sua int = @@ROWCOUNT;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua)
SELECT @Ceo, n.C, 0, n.Co, NULL, N'13/12 ceo toàn quyền nhóm Quản lý dự án', 'admin', GETDATE()
FROM #Nhom n WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = @Ceo AND LOWER(r.ControllerName) = n.C);
DECLARE @Them int = @@ROWCOUNT;
COMMIT;
SELECT SoChucNang = (SELECT COUNT(*) FROM #Nhom), DongSua = @Sua, DongThem = @Them;
GO
/* Kiểm: ceo đủ mọi thao tác ở mọi chức năng nhóm; không ai mất quyền; người khác không đổi */
SET NOCOUNT ON;
DROP TABLE IF EXISTS #KqQuyen, #A, #Nhom2;
DECLARE @Lo uniqueidentifier = (SELECT TOP 1 Lo FROM dbo.HT_QUYEN_CHUPANH WHERE Nhan = N'ceoqlda-truoc 13/12' ORDER BY NgayChup DESC);
;WITH N AS (SELECT Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý dự án' AND ParentId IS NULL
            UNION ALL SELECT c.Id FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN N ON c.ParentId = N.Id)
SELECT C = LOWER(m.ControllerName),
       Co = MAX(CAST(ISNULL(m.CoXem,1) AS int) + 2*CAST(ISNULL(m.CoThem,1) AS int) + 4*CAST(ISNULL(m.CoCapNhat,1) AS int)
          + 8*CAST(ISNULL(m.CoXoa,1) AS int) + 16*CAST(ISNULL(m.CoDuyet,1) AS int) + 32*CAST(ISNULL(m.CoThongKe,1) AS int))
INTO #Nhom2 FROM dbo.SYS_MENU m WHERE m.NhomQuyenId IN (SELECT Id FROM N) AND ISNULL(m.ControllerName, '') <> '' GROUP BY LOWER(m.ControllerName);
CREATE TABLE #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int);
EXEC dbo.sp_HT_Quyen_TinhTatCa;
SELECT UserName, ControllerName, Ma INTO #A FROM dbo.HT_QUYEN_CHUPANH WHERE Lo = @Lo;
SELECT CeoThieu = (SELECT COUNT(*) FROM #Nhom2 n LEFT JOIN #KqQuyen k ON k.UserName = 'ceo' AND LOWER(k.ControllerName) = n.C WHERE (ISNULL(k.Ma, 0) & n.Co) <> n.Co),
       DongMatQuyen = (SELECT COUNT(*) FROM #A a LEFT JOIN #KqQuyen b ON b.UserName = a.UserName AND b.ControllerName = a.ControllerName WHERE a.Ma & ~ISNULL(b.Ma, 0) <> 0),
       DongDoiNguoiKhac = (SELECT COUNT(*) FROM #A a FULL JOIN #KqQuyen b ON b.UserName = a.UserName AND b.ControllerName = a.ControllerName
                           WHERE ISNULL(a.Ma, 0) <> ISNULL(b.Ma, 0) AND COALESCE(a.UserName, b.UserName) <> 'ceo');
SELECT n.C, n.Co, CeoMa = ISNULL(k.Ma, 0) FROM #Nhom2 n LEFT JOIN #KqQuyen k ON k.UserName = 'ceo' AND LOWER(k.ControllerName) = n.C ORDER BY n.C;
GO
/* ===== PHỤC HỒI =====
BEGIN TRAN;
DELETE r FROM dbo.HT_QUYEN_RIENG r JOIN dbo.TAIKHOAN t ON t.Id = r.TaiKhoanId WHERE t.UserName = 'ceo';
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_ceoqlda_20261213;
COMMIT;
*/

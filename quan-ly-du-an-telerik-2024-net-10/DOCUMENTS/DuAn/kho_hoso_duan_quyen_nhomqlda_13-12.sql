/* ============================================================================
   «Kho hồ sơ dự án» — cấp quyền cho mọi người đang có quyền trong nhóm chức năng «Quản lý dự án» (13/12/2026)
   Chủ dự án: «Những ai đang có quyền trong các nhóm Chức năng quản lý dự án thì thêm quyền luôn cho chức năng này».
   Nhóm = cây PHANQUYEN_NHOMQUYEN gốc «Quản lý dự án» (Tổng quan · Thông tin dự án · Cơ hội & Báo giá · Kho lưu trữ hồ sơ ·
   Báo cáo & Thống kê · Chi phí dự án), chỉ màn (bỏ dòng «chucnang»), trừ chính dòng kho.
   Cấp cho chức năng 'hosoduan_khohosoduancontroller':
     Xem = 1 · Thêm = có Thêm ở bất kỳ màn nào trong nhóm · Cập nhật = có Cập nhật ở bất kỳ màn nào trong nhóm.
     Xoá (= sửa cây danh mục kho) KHÔNG cấp thêm — giữ như đã chép từ «Hồ sơ dự án»; admin bật ở /VaiTro.
   Cách cấp (chỉ CỘNG, không bớt quyền nào):
     1) Theo vai trò: vai trò có quyền ở màn trong nhóm → dòng PHANQUYEN của kho thêm cờ tương ứng (OR).
     2) Theo người: ai vẫn còn thiếu (quyền nhóm đến từ cấp thêm riêng, hoặc bị hạn chế riêng ở kho do chép từ Hồ sơ dự án)
        → HT_QUYEN_RIENG của kho: MaThem |= phần thiếu, MaBo bỏ đúng phần đó.
   Kiểm: chụp quyền hiệu lực trước / sau (sp_HT_Quyen_ChupAnh / sp_HT_Quyen_SoSanh) → phải 0 dòng mất quyền.
   ĐÃ CHẠY: DEV ✓ 13/12 (14 vai trò có quyền nhóm, thêm 4 dòng vai trò; 48/48 TK có quyền nhóm xem được kho; 0 mất quyền, 0 đổi ngoài kho) · PROD ✓ 13/12 (chủ dự án «Chạy PROD»): 29 vai trò có quyền nhóm, thêm 14 dòng vai trò; 2 người còn thiếu (dangcn, haibd — bị ceo hạn chế riêng «Hồ sơ dự án» 10/12, hạn chế chép sang kho) được bỏ hạn chế Xem/Thêm/Sửa ở kho (MaBo 63 → 56); 72/72 TK có quyền nhóm xem được kho; quyền ngoài kho không đổi. SAU ĐÓ chủ dự án «Đưa về hạn chế» 13/12 → đã chạy PROD câu dưới (2 dòng; DEV không có 2 dòng này): kho còn 70 TK xem được, dangcn + haibd không. RỒI chủ dự án «Mở cho cả hai» 13/12 → PROD đặt lại MaBo 56, MaThem 7 cho 2 người (72/72 TK xem được kho). Câu đưa về hạn chế: UPDATE HT_QUYEN_RIENG SET MaBo = 63, MaThem = 0 WHERE ControllerName = 'hosoduan_khohosoduancontroller' AND TaiKhoanId IN (SELECT Id FROM TAIKHOAN WHERE UserName IN ('dangcn','haibd'));
   Sao lưu: _bk_PHANQUYEN_khohs2_20261213, _bk_HT_QUYEN_RIENG_khohs2_20261213 (chỉ dòng của kho).
   LƯU Ý khi chạy lại: script cấp theo quyền nhóm sẽ mở lại kho cho người bị hạn chế riêng (như dangcn, haibd) → chạy xong phải chạy lại câu đưa về hạn chế ở trên.
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'hosoduan_khohosoduancontroller')
    THROW 51951, N'Chưa có chức năng hosoduan_khohosoduancontroller — chạy kho_hoso_duan_13-12.sql trước.', 1;
IF OBJECT_ID('dbo._bk_PHANQUYEN_khohs2_20261213') IS NULL
    SELECT * INTO dbo._bk_PHANQUYEN_khohs2_20261213 FROM dbo.PHANQUYEN WHERE ControllerName = 'hosoduan_khohosoduancontroller';
IF OBJECT_ID('dbo._bk_HT_QUYEN_RIENG_khohs2_20261213') IS NULL
    SELECT * INTO dbo._bk_HT_QUYEN_RIENG_khohs2_20261213 FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'hosoduan_khohosoduancontroller';
EXEC dbo.sp_HT_Quyen_ChupAnh @iNhan = N'khohs2-truoc 13/12', @iNguoi = 'claude:kho-hoso-duan';
GO

SET NOCOUNT ON; SET XACT_ABORT ON;
DROP TABLE IF EXISTS #Nhom, #VT, #KqQuyen, #Nguoi;
DECLARE @Ma varchar(256) = 'hosoduan_khohosoduancontroller';
;WITH N AS (SELECT Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý dự án' AND ParentId IS NULL
            UNION ALL SELECT c.Id FROM dbo.PHANQUYEN_NHOMQUYEN c JOIN N ON c.ParentId = N.Id)
SELECT LOWER(m.ControllerName) C INTO #Nhom
FROM dbo.SYS_MENU m
WHERE m.NhomQuyenId IN (SELECT Id FROM N) AND m.ControllerName <> @Ma AND ISNULL(m.Controller, '') <> 'chucnang'
  AND ISNULL(m.ControllerName, '') <> '';
IF NOT EXISTS (SELECT 1 FROM #Nhom) THROW 51952, N'Không tìm thấy màn nào trong nhóm «Quản lý dự án».', 1;

BEGIN TRAN;
/* 1) Theo vai trò */
SELECT p.VaiTroId, Them = MAX(CAST(p.IsThem AS int)), Sua = MAX(CAST(p.IsCapNhat AS int))
INTO #VT
FROM dbo.PHANQUYEN p JOIN #Nhom n ON n.C = LOWER(p.ControllerName)
WHERE p.IsXem = 1 OR p.IsThem = 1 OR p.IsCapNhat = 1 OR p.IsXoa = 1 OR p.IsDuyet = 1 OR p.IsThongKe = 1
GROUP BY p.VaiTroId;
UPDATE k SET IsXem = 1,
             IsThem = CASE WHEN v.Them = 1 THEN 1 ELSE k.IsThem END,
             IsCapNhat = CASE WHEN v.Sua = 1 THEN 1 ELSE k.IsCapNhat END
FROM dbo.PHANQUYEN k JOIN #VT v ON v.VaiTroId = k.VaiTroId
WHERE k.ControllerName = @Ma
  AND (ISNULL(k.IsXem, 0) = 0 OR (v.Them = 1 AND ISNULL(k.IsThem, 0) = 0) OR (v.Sua = 1 AND ISNULL(k.IsCapNhat, 0) = 0));
DECLARE @VtSua int = @@ROWCOUNT;
INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.VaiTroId, @Ma, 1, v.Them, v.Sua, 0, 0, 0
FROM #VT v WHERE NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN k WHERE k.VaiTroId = v.VaiTroId AND k.ControllerName = @Ma);
DECLARE @VtThem int = @@ROWCOUNT;

/* 2) Theo người — tính quyền hiệu lực SAU bước 1 */
CREATE TABLE #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int);
EXEC dbo.sp_HT_Quyen_TinhTatCa;
SELECT t.Id TaiKhoanId, a.UserName, Can = (1 | (a.MaNhom & 6)) & ~a.Kho
INTO #Nguoi
FROM (SELECT k.UserName, MaNhom = MAX(k.Ma & 1) | MAX(k.Ma & 2) | MAX(k.Ma & 4),
             Kho = ISNULL((SELECT MAX(x.Ma) FROM #KqQuyen x WHERE x.UserName = k.UserName AND x.ControllerName = @Ma), 0)
      FROM #KqQuyen k JOIN #Nhom n ON n.C = k.ControllerName GROUP BY k.UserName) a
JOIN dbo.TAIKHOAN t ON t.UserName = a.UserName AND ISNULL(t.IsDeleted, 0) = 0
WHERE (1 | (a.MaNhom & 6)) & ~a.Kho <> 0;
UPDATE r SET MaThem = r.MaThem | n.Can, MaBo = r.MaBo & ~n.Can,
             LyDo = LEFT(ISNULL(r.LyDo + N' · ', N'') + N'13/12 cấp theo quyền nhóm Quản lý dự án', 500), NguoiSua = 'admin', NgaySua = GETDATE()
FROM dbo.HT_QUYEN_RIENG r JOIN #Nguoi n ON n.TaiKhoanId = r.TaiKhoanId
WHERE r.ControllerName = @Ma;
DECLARE @NgSua int = @@ROWCOUNT;
INSERT dbo.HT_QUYEN_RIENG (TaiKhoanId, ControllerName, MaBo, MaThem, HetHan, LyDo, NguoiSua, NgaySua)
SELECT n.TaiKhoanId, @Ma, 0, n.Can, NULL, N'13/12 Kho hồ sơ dự án: cấp theo quyền nhóm Quản lý dự án', 'admin', GETDATE()
FROM #Nguoi n WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_QUYEN_RIENG r WHERE r.TaiKhoanId = n.TaiKhoanId AND r.ControllerName = @Ma);
DECLARE @NgThem int = @@ROWCOUNT;
COMMIT;
SELECT VaiTroCoQuyenNhom = (SELECT COUNT(*) FROM #VT), VaiTroSua = @VtSua, VaiTroThem = @VtThem,
       NguoiConThieu = (SELECT COUNT(*) FROM #Nguoi), NguoiSua = @NgSua, NguoiThem = @NgThem;
GO

/* Kiểm: quyền hiệu lực trước → sau; Mat phải = 0 mọi dòng */
SET NOCOUNT ON;
DROP TABLE IF EXISTS #KqQuyen, #A;
DECLARE @Lo uniqueidentifier = (SELECT TOP 1 Lo FROM dbo.HT_QUYEN_CHUPANH WHERE Nhan = N'khohs2-truoc 13/12' ORDER BY NgayChup DESC);
CREATE TABLE #KqQuyen (UserName varchar(256), ControllerName varchar(300), Ma int);
EXEC dbo.sp_HT_Quyen_TinhTatCa;
SELECT UserName, ControllerName, Ma INTO #A FROM dbo.HT_QUYEN_CHUPANH WHERE Lo = @Lo;
SELECT SoTK_CoQuyenNhomQLDA = COUNT(DISTINCT k.UserName),
       SoTK_XemKho = (SELECT COUNT(DISTINCT UserName) FROM #KqQuyen WHERE ControllerName = 'hosoduan_khohosoduancontroller' AND Ma & 1 = 1),
       DongMatQuyen = (SELECT COUNT(*) FROM #A a LEFT JOIN #KqQuyen b ON b.UserName = a.UserName AND b.ControllerName = a.ControllerName
                       WHERE a.Ma & ~ISNULL(b.Ma, 0) <> 0 AND a.UserName IN (SELECT UserName FROM #KqQuyen)),
       DongDoiNgoaiKho = (SELECT COUNT(*) FROM #A a FULL JOIN #KqQuyen b ON b.UserName = a.UserName AND b.ControllerName = a.ControllerName
                          WHERE ISNULL(a.Ma, 0) <> ISNULL(b.Ma, 0) AND COALESCE(a.ControllerName, b.ControllerName) <> 'hosoduan_khohosoduancontroller'
                            AND COALESCE(a.UserName, b.UserName) IN (SELECT UserName FROM #A INTERSECT SELECT UserName FROM #KqQuyen))
FROM #KqQuyen k
WHERE k.ControllerName IN (SELECT LOWER(m.ControllerName) FROM dbo.SYS_MENU m JOIN dbo.PHANQUYEN_NHOMQUYEN g ON g.Id = m.NhomQuyenId
                           LEFT JOIN dbo.PHANQUYEN_NHOMQUYEN g0 ON g0.Id = g.ParentId
                           WHERE (g.TenGoi = N'Quản lý dự án' AND g.ParentId IS NULL) OR (g0.TenGoi = N'Quản lý dự án' AND g0.ParentId IS NULL));
GO

/* ===== PHỤC HỒI (đưa quyền kho về trước lần chạy này) =====
BEGIN TRAN;
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'hosoduan_khohosoduancontroller';
INSERT dbo.PHANQUYEN SELECT * FROM dbo._bk_PHANQUYEN_khohs2_20261213;
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'hosoduan_khohosoduancontroller';
INSERT dbo.HT_QUYEN_RIENG SELECT * FROM dbo._bk_HT_QUYEN_RIENG_khohs2_20261213;
COMMIT;
*/

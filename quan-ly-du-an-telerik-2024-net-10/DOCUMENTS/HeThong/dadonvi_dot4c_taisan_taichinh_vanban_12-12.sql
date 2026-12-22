/* =====================================================================
   ĐA ĐƠN VỊ — ĐỢT 4c (12/12/2026): TÀI SẢN · PHIẾU TÀI CHÍNH CHI TIẾT · VĂN BẢN · LỊCH CÔNG TÁC · BÁN HÀNG · KẾ TOÁN · ĐỀ XUẤT MUA HÀNG
   Chủ dự án 12/12: «Làm Đợt 4c trên DEV». Thiết kế: báo cáo DeXuat_DaDonVi_ChoThue_12-12.md mục 10.2 / 12.13.
   1) Tài sản THONGTINTAISAN: lọc theo đơn vị quản lý sẵn có (DonViQuanLyId = DM_DONVI; NULL = dùng chung) HOẶC tài sản mình quản lý /
      đang giữ HOẶC đang ở dự án mình thấy (luân chuyển tài sản sang dự án đơn vị khác theo Đợt 4b).
   2) Kế toán KT_BUTTOAN / KT_HOADON / KT_TSCD / KT_SAOKE_GIAODICH / KT_HOPDONG_THUTRUOC, đề xuất mua hàng DM_DEXUATMUAHANG:
      thêm cột DonViId (mặc định fn_DonViHienHanh như các bảng gốc Đợt 1), điền dòng cũ theo đơn vị tài khoản người tạo
      (không tìm được → NULL = dùng chung); lọc fn_RLS_DonVi. TC_CHIPHICHUNG (đã có DonViId): lọc fn_RLS_DonVi.
   3) Dòng con theo phiếu cha (tự sinh hàm fn_RLS_Cha_<bảng cha> = thấy khi thấy dòng cha theo đúng predicate của cha):
      chi tiết / lịch sử / đính kèm / thành phần của tạm ứng, đề nghị thanh toán, thanh toán tạm ứng, phiếu thu, phiếu chi;
      văn bản (tệp, luân chuyển); lịch công tác (thành phần, dự trù); bán hàng / phiếu nhập chi tiết; tài sản (chuyển giao, lịch sử,
      hồ sơ, sử dụng, xác nhận kiểm kê, bảo trì, luân chuyển, mua, cần xử lý, tệp); đề xuất mua hàng (chi tiết, báo giá, lịch sử, đính kèm);
      bút toán chi tiết, hoá đơn thêm; đính kèm chấm công văn phòng; chứng từ gắn công việc.
      Dòng con có khoá cha NULL → như cũ; khoá cha trỏ tới dòng không còn (mồ côi) → chỉ người «xem tất cả» thấy.
   Luôn thấy như cũ: job nền / SSMS (không SESSION_CONTEXT), tài khoản «xem tất cả». Policy riêng pol_DaDonVi_4c
   (tắt khẩn: ALTER SECURITY POLICY dbo.pol_DaDonVi_4c WITH (STATE = OFF)). Không sửa SP.
   CHƯA làm (cần xác nhận vì đụng chức năng đang chạy): thông báo / chat / nhắc việc theo người nhận, «cả công ty» = cả đơn vị
   (sửa SP gửi thông báo nhanh, chuông), danh mục chứng từ DM_QUANLYCHUNGTU, CRM (KH_*), lưu trữ / phòng họp (HT_*).
   Idempotent. Chạy: DEV 12/12/2026 ✓ (2 lần; 54 bảng / 162 predicate; admin / hieutc trước = sau 65 bảng; người HINOVA chỉ ẩn dòng con mồ côi (phiếu cha không còn); nhidh4 (Golf) 2.246 → 39 dòng; Golf thêm lịch sử vào tạm ứng HINOVA chặn 33504, sửa tài sản HINOVA 0 dòng; tài sản HINOVA đang ở dự án được phân công chéo → thấy tài sản + chuyển giao, gỡ phân công → hết thấy; tốc độ không đổi đáng kể) · PROD 12/12/2026 ✓ (chủ dự án «Chạy PROD»; 2 lần; 54 bảng / 162 predicate; 20 hàm + predicate md5 = DEV (7EB18593 / 450dc47e); ceo, admin, sontc, kiendt, hoadt, hienltt trước = sau 16.610 dòng / 65 bảng; PROD 83 dòng con mồ côi ở 9 bảng — 53 chi tiết đề nghị thanh toán — sẽ chỉ ẩn với người không «xem tất cả»; KT_BUTTOAN 30 / KT_TSCD 62 dòng người tạo không khớp tài khoản → NULL = dùng chung).
   ===================================================================== */
SET NOCOUNT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi_4c') DROP SECURITY POLICY dbo.pol_DaDonVi_4c;
GO
/* xoá hàm cũ: hàm cấp 2 gọi hàm cấp 1 → xoá hàm không còn ai gọi trước, lặp tới hết */
DECLARE @s nvarchar(max) = N'x';
WHILE @s <> N''
BEGIN
    SET @s = N'';
    SELECT @s += N'DROP FUNCTION dbo.' + QUOTENAME(o.name) + N';' FROM sys.objects o
    WHERE o.type = 'IF' AND (o.name LIKE 'fn[_]RLS[_]Cha[_]%' OR o.name = 'fn_RLS_TaiSan')
      AND NOT EXISTS (SELECT 1 FROM sys.sql_expression_dependencies d WHERE d.referenced_id = o.object_id AND d.referencing_id <> o.object_id);
    IF @s <> N'' EXEC (@s);
END
GO
/* ---------- 2) cột DonViId cho bảng gốc kế toán / đề xuất mua hàng ---------- */
DECLARE @b TABLE (Ten sysname);
INSERT @b VALUES ('KT_BUTTOAN'), ('KT_HOADON'), ('KT_TSCD'), ('KT_SAOKE_GIAODICH'), ('KT_HOPDONG_THUTRUOC'), ('DM_DEXUATMUAHANG');
DECLARE @t sysname, @sql nvarchar(max);
DECLARE cu CURSOR LOCAL FAST_FORWARD FOR SELECT Ten FROM @b WHERE OBJECT_ID('dbo.' + Ten) IS NOT NULL;
OPEN cu; FETCH NEXT FROM cu INTO @t;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF COL_LENGTH('dbo.' + @t, 'DonViId') IS NULL
    BEGIN
        SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@t) + N' ADD DonViId uniqueidentifier NULL CONSTRAINT ' + QUOTENAME('DF_' + @t + '_DonViId')
                 + N' DEFAULT (dbo.fn_DonViHienHanh()) CONSTRAINT ' + QUOTENAME('FK_' + @t + '_DonVi') + N' REFERENCES dbo.DM_DONVI(Id);';
        EXEC (@sql);
        IF COL_LENGTH('dbo.' + @t, 'NguoiTao') IS NOT NULL
        BEGIN
            SET @sql = N'UPDATE x SET DonViId = k.DonViId FROM dbo.' + QUOTENAME(@t) + N' x JOIN dbo.TAIKHOAN k ON k.UserName = x.NguoiTao
                         WHERE x.DonViId IS NULL AND k.DonViId IS NOT NULL;';
            EXEC (@sql);
        END
    END
    FETCH NEXT FROM cu INTO @t;
END
CLOSE cu; DEALLOCATE cu;
GO
/* ---------- 1) hàm lọc tài sản ---------- */
CREATE FUNCTION dbo.fn_RLS_TaiSan(@DonViId uniqueidentifier, @NguoiQuanLyId uniqueidentifier, @NguoiGiuId uniqueidentifier, @DuAnId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    /* Đợt 4c — tài sản: đơn vị quản lý trong phạm vi, hoặc mình quản lý / đang giữ (hồ sơ), hoặc đang ở dự án mình thấy */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @DonViId IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                  WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1
                    AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN k
                  WHERE k.Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND k.NhanSuId IS NOT NULL AND (k.NhanSuId = @NguoiQuanLyId OR k.NhanSuId = @NguoiGiuId))
       OR (@DuAnId IS NOT NULL
           AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN p CROSS APPLY dbo.fn_RLS_DuAnGoc(p.Id, p.DonViId, p.NguoiChuTriId) f
                       WHERE p.Id = @DuAnId));
GO
/* ---------- policy: bảng gốc ---------- */
CREATE SECURITY POLICY dbo.pol_DaDonVi_4c
    ADD FILTER PREDICATE dbo.fn_RLS_TaiSan(DonViQuanLyId, NguoiQuanLyId, NguoiGiuHienTaiId, DuAnHienTaiId) ON dbo.THONGTINTAISAN,
    ADD BLOCK  PREDICATE dbo.fn_RLS_TaiSan(DonViQuanLyId, NguoiQuanLyId, NguoiGiuHienTaiId, DuAnHienTaiId) ON dbo.THONGTINTAISAN AFTER INSERT,
    ADD BLOCK  PREDICATE dbo.fn_RLS_TaiSan(DonViQuanLyId, NguoiQuanLyId, NguoiGiuHienTaiId, DuAnHienTaiId) ON dbo.THONGTINTAISAN AFTER UPDATE
WITH (STATE = ON, SCHEMABINDING = ON);
GO
DECLARE @sql nvarchar(max) = N'';
SELECT @sql += N'ALTER SECURITY POLICY dbo.pol_DaDonVi_4c ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.' + QUOTENAME(Ten)
             + N', ADD BLOCK PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.' + QUOTENAME(Ten) + N' AFTER INSERT'
             + N', ADD BLOCK PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.' + QUOTENAME(Ten) + N' AFTER UPDATE;'
FROM (VALUES ('KT_BUTTOAN'), ('KT_HOADON'), ('KT_TSCD'), ('KT_SAOKE_GIAODICH'), ('KT_HOPDONG_THUTRUOC'), ('DM_DEXUATMUAHANG'), ('TC_CHIPHICHUNG')) v(Ten)
WHERE OBJECT_ID('dbo.' + Ten) IS NOT NULL AND COL_LENGTH('dbo.' + Ten, 'DonViId') IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM sys.security_predicates sp WHERE sp.target_object_id = OBJECT_ID('dbo.' + Ten));
IF @sql <> N'' EXEC (@sql);
GO
/* ---------- 3) dòng con theo phiếu cha (2 cấp) ---------- */
IF OBJECT_ID('tempdb..#cha') IS NOT NULL DROP TABLE #cha;
CREATE TABLE #cha (Cap int, Con sysname, Cot sysname, Cha sysname);
INSERT #cha VALUES
 (1,'DM_QUANLYDENGHITHANHTOAN_LICHSU','QuanLyDeNghiThanhToanId','DM_QUANLYDENGHITHANHTOAN'),
 (1,'DM_QUANLYDENGHITHANHTOAN_CHITIET','QuanLyDeNghiThanhToanId','DM_QUANLYDENGHITHANHTOAN'),
 (2,'DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM','LienKetId','DM_QUANLYDENGHITHANHTOAN_CHITIET'),
 (1,'DM_QUANLYTAMUNG_LICHSU','QuanLyTamUngId','DM_QUANLYTAMUNG'),
 (1,'DM_QUANLYTAMUNG_CHITIET','QuanLyTamUngId','DM_QUANLYTAMUNG'),
 (1,'DM_QUANLYTAMUNG_THANHPHANCONGTAC','LienKetId','DM_QUANLYTAMUNG'),
 (1,'DM_QUANLYTHANHTOANTAMUNG_CHITIET','QuanLyThanhToanTamUngId','DM_QUANLYTHANHTOANTAMUNG'),
 (1,'DM_QUANLYTHANHTOANTAMUNG_LICHSU','QuanLyThanhToanTamUngId','DM_QUANLYTHANHTOANTAMUNG'),
 (1,'DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC','LienKetId','DM_QUANLYTHANHTOANTAMUNG'),
 (1,'DM_QUANLYTHANHTOANTAMUNG_CHUNGTU','LienKetId','DM_QUANLYTHANHTOANTAMUNG'),
 (2,'DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM','LienKetId','DM_QUANLYTHANHTOANTAMUNG_CHITIET'),
 (1,'DANGKYLICHCONGTAC_THANHPHAN','LienKetID','DANGKYLICHCONGTAC'),
 (1,'DANGKYLICHCONGTAC_DUTRU','LichCongTacId','DANGKYLICHCONGTAC'),
 (1,'DUAN_QUANLYVANBAN_TEPDINHKEM','LienKetQLVBId','DUAN_QUANLYVANBAN'),
 (1,'DUAN_QUANLYVANBAN_LUANCHUYEN','VanBanId','DUAN_QUANLYVANBAN'),
 (1,'TAICHINH_QUANLYTHU_CHITIET','PhieuThuId','TAICHINH_QUANLYTHU'),
 (1,'TAICHINH_QUANLYTHU_DINHKEM','QuanLyThuId','TAICHINH_QUANLYTHU'),
 (1,'TAICHINH_QUANLYTHU_LICHSU','QuanLyThuId','TAICHINH_QUANLYTHU'),
 (1,'TAICHINH_QUANLYCHI_CHITIET','PhieuChiId','TAICHINH_QUANLYCHI'),
 (1,'TAICHINH_QUANLYCHI_DINHKEM','QuanLyChiId','TAICHINH_QUANLYCHI'),
 (1,'TAICHINH_QUANLYCHI_LICHSU','QuanLyChiId','TAICHINH_QUANLYCHI'),
 (1,'TAICHINH_QUANLYCHI_DINHKHOAN','PhieuChiId','TAICHINH_QUANLYCHI'),
 (1,'QLBH_PHIEUNHAP_CHITIET','PhieuNhapId','QLBH_PHIEUNHAP'),
 (1,'QLBH_BANHANG_CHITIET','BanHangId','QLBH_BANHANG'),
 (1,'QLBH_BANHANG_CHITIET_SOLUONG','BanHangId','QLBH_BANHANG'),
 (1,'THONGTINTAISAN_CHUYENGIAO','TaiSanId','THONGTINTAISAN'),
 (1,'THONGTINTAISAN_LICHSUSUDUNG','TaiSanId','THONGTINTAISAN'),
 (1,'THONGTINTAISAN_TEPDINHKEM','LienKetId','THONGTINTAISAN'),
 (1,'TS_TAISAN_HOSO','TaiSanId','THONGTINTAISAN'),
 (1,'TS_TAISAN_SUDUNG','TaiSanId','THONGTINTAISAN'),
 (1,'TS_TAISAN_XACNHAN','TaiSanId','THONGTINTAISAN'),
 (1,'TS_BAOTRI_KEHOACH','TaiSanId','THONGTINTAISAN'),
 (1,'TS_BAOTRI_PHIEU','TaiSanId','THONGTINTAISAN'),
 (1,'TS_LUANCHUYEN','TaiSanId','THONGTINTAISAN'),
 (1,'TS_MUA_DONG','TaiSanId','THONGTINTAISAN'),
 (1,'TAISAN_TAISANCANXULY','TaiSanId','THONGTINTAISAN'),
 (2,'THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM','LienKetId','THONGTINTAISAN_CHUYENGIAO'),
 (2,'TAISAN_TAISANCANXULY_TEPDINHKEM','LienKetId','TAISAN_TAISANCANXULY'),
 (1,'DM_DEXUATMUAHANG_CHITIET','DeXuatId','DM_DEXUATMUAHANG'),
 (1,'DM_DEXUATMUAHANG_BAOGIA','DeXuatId','DM_DEXUATMUAHANG'),
 (1,'DM_DEXUATMUAHANG_LICHSU','DeXuatId','DM_DEXUATMUAHANG'),
 (1,'DM_DEXUATMUAHANG_DINHKEM','DeXuatId','DM_DEXUATMUAHANG'),
 (1,'KT_BUTTOAN_CHITIET','ButToanId','KT_BUTTOAN'),
 (1,'KT_HOADON_THEM','HoaDonId','KT_HOADON'),
 (1,'CHAMCONG_DINHKEM','ChamCongId','CHAMCONG'),
 (1,'DM_QUANLYCONGVIEC_CHUNGTU','LienKetId','DUAN_QUANLYCONGVIEC');
/* chỉ giữ cặp hợp lệ: bảng + cột uniqueidentifier tồn tại, bảng con chưa có predicate nào */
DELETE x FROM #cha x
WHERE OBJECT_ID('dbo.' + x.Con) IS NULL OR OBJECT_ID('dbo.' + x.Cha) IS NULL
   OR NOT EXISTS (SELECT 1 FROM sys.columns c WHERE c.object_id = OBJECT_ID('dbo.' + x.Con) AND c.name = x.Cot AND TYPE_NAME(c.user_type_id) = 'uniqueidentifier')
   OR EXISTS (SELECT 1 FROM sys.security_predicates sp WHERE sp.target_object_id = OBJECT_ID('dbo.' + x.Con));

DECLARE @cap int = 1, @cha sysname, @def nvarchar(max), @i int, @goi nvarchar(max), @sql nvarchar(max);
WHILE @cap <= 2
BEGIN
    DECLARE cc CURSOR LOCAL FAST_FORWARD FOR SELECT DISTINCT Cha FROM #cha WHERE Cap = @cap;
    OPEN cc; FETCH NEXT FROM cc INTO @cha;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT TOP 1 @def = sp.predicate_definition FROM sys.security_predicates sp
        WHERE sp.target_object_id = OBJECT_ID('dbo.' + @cha) AND sp.predicate_type = 0;
        IF @def IS NULL
        BEGIN
            DELETE #cha WHERE Cha = @cha;   -- cha không có lọc → con không cần
        END
        ELSE
        BEGIN
            /* «([dbo].[fn_X]([A],[B]))» → «[dbo].[fn_X](p.[A],p.[B])» */
            SET @def = SUBSTRING(@def, 2, LEN(@def) - 2);
            SET @i = CHARINDEX(N'](', @def);
            SET @goi = LEFT(@def, @i) + N'(' + REPLACE(SUBSTRING(@def, @i + 2, LEN(@def) - @i - 2), N'[', N'p.[') + N')';
            SET @sql = N'CREATE FUNCTION dbo.' + QUOTENAME('fn_RLS_Cha_' + @cha) + N'(@Id uniqueidentifier)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
    /* Đợt 4c — dòng con của ' + @cha + N': thấy khi thấy dòng cha (predicate cha: ' + @goi + N') */
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N''UserId'') IS NULL OR @Id IS NULL
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
                  AND m.IsDangChon = 1 AND m.IsActived = 1 AND m.IsXemTatCa = 1)
       OR EXISTS (SELECT 1 FROM dbo.' + QUOTENAME(@cha) + N' p CROSS APPLY ' + @goi + N' f WHERE p.Id = @Id);';
            EXEC (@sql);
        END
        SET @def = NULL;
        FETCH NEXT FROM cc INTO @cha;
    END
    CLOSE cc; DEALLOCATE cc;

    SET @sql = N'';
    SELECT @sql += N'ALTER SECURITY POLICY dbo.pol_DaDonVi_4c ADD FILTER PREDICATE dbo.' + QUOTENAME('fn_RLS_Cha_' + Cha) + N'(' + QUOTENAME(Cot) + N') ON dbo.' + QUOTENAME(Con)
                 + N', ADD BLOCK PREDICATE dbo.' + QUOTENAME('fn_RLS_Cha_' + Cha) + N'(' + QUOTENAME(Cot) + N') ON dbo.' + QUOTENAME(Con) + N' AFTER INSERT'
                 + N', ADD BLOCK PREDICATE dbo.' + QUOTENAME('fn_RLS_Cha_' + Cha) + N'(' + QUOTENAME(Cot) + N') ON dbo.' + QUOTENAME(Con) + N' AFTER UPDATE;'
    FROM #cha WHERE Cap = @cap;
    IF @sql <> N'' EXEC (@sql);
    SET @cap += 1;
END
SELECT N'Đợt 4c' AS Muc,
       (SELECT COUNT(DISTINCT target_object_id) FROM sys.security_predicates WHERE object_id = OBJECT_ID('dbo.pol_DaDonVi_4c')) AS SoBang,
       (SELECT COUNT(*) FROM sys.security_predicates WHERE object_id = OBJECT_ID('dbo.pol_DaDonVi_4c')) AS SoPredicate;
GO
/* ===================== PHỤC HỒI (bỏ chú thích) =====================
DROP SECURITY POLICY IF EXISTS dbo.pol_DaDonVi_4c;
-- rồi chạy khối «xoá hàm cũ» ở đầu tệp (xoá hàm cấp 2 trước cấp 1).
-- cột DonViId đã thêm (KT_* / DM_DEXUATMUAHANG) giữ lại được (NULL / mặc định không ảnh hưởng); muốn bỏ:
-- ALTER TABLE dbo.<bảng> DROP CONSTRAINT FK_<bảng>_DonVi, DF_<bảng>_DonViId; ALTER TABLE dbo.<bảng> DROP COLUMN DonViId;
   ================================================================== */

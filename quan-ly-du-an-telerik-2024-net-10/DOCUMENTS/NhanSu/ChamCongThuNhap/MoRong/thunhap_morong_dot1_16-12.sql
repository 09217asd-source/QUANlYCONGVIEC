/* ============================================================================
   «Chấm công – Thu nhập» mở rộng — Đợt 1: Xuất Excel (mẫu mở rộng) (16/12/2026)
   Chủ dự án 16/12: «Duyệt, làm Đợt 1» (đề xuất DeXuat_MoRong_XuatExcel_Telegram_KPI_16-12.md, 4 câu theo phương án đề xuất).
   CHỈ THÊM MỚI — không ALTER bảng / thủ tục đang chạy:
     1) dòng SYS_MENU «luong_thunhap_xuatexcelmorongcontroller» (nhóm 03. Chấm công – Thu nhập, IsShowMenu = 0, chỉ Xem).
        Không cấp sẵn cho ai (câu 1: admin / CEO tự tick ở /VaiTro) — chỉ vai trò «Admin · Toàn quyền» như mọi dòng mới.
     2) dbo.sp_HR_TN_MoRong (CHỈ ĐỌC):
        @iLenh 'quyen' → { XuatMoRong, ChuyenKhoan, TelegramXem, TelegramGui (Đợt 2), KpiXem, KpiThem, KpiDuyet (Đợt 3) }   (ChuyenKhoan = Xem chức năng «Chuyển khoản MB» — câu 3: sheet STK chỉ khi có)
        @iLenh 'kpi'   → điểm KPI tháng (HR_DIEMTHANG) + ngày công (bảng lương / lương khoán) theo nhân sự × tháng.
                         Chỉ trả người được xem: «toàn bộ» (Ban Giám đốc / Hiệu suất · xem mọi người / Thu nhập · toàn công ty /
                         Xem màn lương) — ngược lại chỉ chính mình + cấp dưới (fn_DG_LaQuanLyCua) — cùng quy tắc màn Hiệu suất.
        Không công thức mới: số đọc nguyên từ bảng kết quả.
   Idempotent. ĐÃ CHẠY: DEV 16/12 · PROD ✓ 17/12 (md5 khớp).
   PHỤC HỒI (cuối tệp).
   ============================================================================ */
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @Nhom uniqueidentifier = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'luong_tongthunhapcontroller');
DECLARE @VtAdmin uniqueidentifier = (SELECT TOP 1 Id FROM dbo.VAITRO WHERE Ma = 'ADMIN_TOANQUYEN');
IF @Nhom IS NULL THROW 50001, N'Không thấy dòng luong_tongthunhapcontroller (nhóm Chấm công – Thu nhập).', 1;
BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_xuatexcelmorongcontroller')
    BEGIN
        INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
        VALUES ('luong_thunhap_xuatexcelmorongcontroller', 'luong', 'xuatexcelmorong', N'Chấm công – Thu nhập · Xuất Excel (mẫu mở rộng)', @Nhom, 92, 1, 0, 0, 0, 0, 0, 1, 0);
        INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
        SELECT NEWID(), @VtAdmin, 'luong_thunhap_xuatexcelmorongcontroller', 1, 1, 1, 1, 1, 1
        WHERE @VtAdmin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN p WHERE p.VaiTroId = @VtAdmin AND p.ControllerName = 'luong_thunhap_xuatexcelmorongcontroller');
    END
COMMIT;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_TN_MoRong
    @iLenh varchar(20), @iJson nvarchar(max) = NULL, @iNguoi nvarchar(200)
AS
/* TN-MR-1612 — «Chấm công – Thu nhập» mở rộng, CHỈ ĐỌC. Xem đầu tệp DOCUMENTS/NhanSu/ChamCongThuNhap/MoRong/thunhap_morong_dot1_16-12.sql */
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52601, N'Không xác định được tài khoản.', 1;
    DECLARE @xuat bit = dbo.fn_HT_CoChucNang(@iNguoi, 'luong_thunhap_xuatexcelmorongcontroller');
    DECLARE @ck bit = dbo.fn_HT_CoChucNang(@iNguoi, 'chamcongnhanvien_tiencongchuyenkhoancontroller');

    IF @iLenh = 'quyen'
    BEGIN
        DECLARE @tg int = ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_thunhap_guitelegramcontroller'), 0);   -- Đợt 2 (17/12): 1 Xem nhật ký · 2 Gửi
        DECLARE @kp int = ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_thunhap_kpimoicontroller'), 0);        -- Đợt 3 (17/12): 1 Xem · 2 Thêm quy tắc · 16 Duyệt / chốt
        SELECT (SELECT XuatMoRong = @xuat, ChuyenKhoan = @ck, TelegramXem = CAST(@tg & 1 AS bit), TelegramGui = CAST(CASE WHEN @tg & 3 = 3 THEN 1 ELSE 0 END AS bit),
                       KpiXem = CAST(@kp & 1 AS bit), KpiThem = CAST(CASE WHEN @kp & 3 = 3 THEN 1 ELSE 0 END AS bit), KpiDuyet = CAST(CASE WHEN @kp & 17 = 17 THEN 1 ELSE 0 END AS bit)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    IF @xuat = 0 THROW 52602, N'Bạn chưa được phân quyền «Xuất Excel (mẫu mở rộng)».', 1;

    IF @iLenh = 'kpi'
    BEGIN
        DECLARE @tu date = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') + '-01' AS date), @den date = TRY_CAST(JSON_VALUE(@iJson, '$.Den') + '-01' AS date);
        IF @tu IS NULL OR @den IS NULL THROW 52603, N'Thiếu kỳ (Tu / Den dạng yyyy-MM).', 1;
        IF @den < @tu BEGIN DECLARE @t date = @tu; SET @tu = @den; SET @den = @t; END
        IF DATEDIFF(MONTH, @tu, @den) > 11 SET @den = DATEADD(MONTH, 11, @tu);
        DECLARE @tatCa bit = CASE WHEN dbo.fn_QCV_LaBanGiamDoc(@iNguoi) = 1
                                    OR dbo.fn_HT_CoChucNang(@iNguoi, 'thongtinnhansu_hieusuat_tatcacontroller') = 1
                                    OR dbo.fn_HT_CoChucNang(@iNguoi, 'luong_thunhap_toancongtycontroller') = 1
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'payrollcontroller') & 1 = 1
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, 'luong_tongthunhapcontroller') & 1 = 1 THEN 1 ELSE 0 END;

        CREATE TABLE #ns (NhanSuId uniqueidentifier PRIMARY KEY, TaiKhoanId uniqueidentifier NULL, DuocXem bit NOT NULL DEFAULT 0);
        INSERT #ns (NhanSuId)
        SELECT DISTINCT TRY_CAST(value AS uniqueidentifier) FROM OPENJSON(@iJson, '$.NhanSuIds')
        WHERE TRY_CAST(value AS uniqueidentifier) IS NOT NULL;
        IF (SELECT COUNT(*) FROM #ns) > 3000 THROW 52604, N'Quá nhiều nhân sự trong một lần xuất (tối đa 3.000).', 1;
        UPDATE x SET TaiKhoanId = COALESCE(
                (SELECT TOP 1 a.Id FROM dbo.TAIKHOAN a WHERE a.NhanSuId = x.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 ORDER BY ISNULL(a.IsActived, 0) DESC),
                (SELECT TOP 1 a.Id FROM dbo.THONGTINNHANSU n JOIN dbo.TAIKHOAN a ON n.MaNhanSu IN (a.MaNV, a.UserName) WHERE n.Id = x.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0))
        FROM #ns x;
        UPDATE #ns SET DuocXem = CASE WHEN @tatCa = 1 OR TaiKhoanId = @me OR (TaiKhoanId IS NOT NULL AND dbo.fn_DG_LaQuanLyCua(@me, TaiKhoanId) = 1) THEN 1 ELSE 0 END;

        CREATE TABLE #k (Nam int, Thang int, PRIMARY KEY (Nam, Thang));
        ;WITH m AS (SELECT @tu d UNION ALL SELECT DATEADD(MONTH, 1, d) FROM m WHERE DATEADD(MONTH, 1, d) <= @den)
        INSERT #k SELECT YEAR(d), MONTH(d) FROM m OPTION (MAXRECURSION 20);

        SELECT (SELECT TatCa = @tatCa,
                       SoKhongXem = (SELECT COUNT(*) FROM #ns WHERE DuocXem = 0),
                       Dong = JSON_QUERY(ISNULL((
                           SELECT x.NhanSuId, k.Nam, k.Thang,
                                  d.Diem, d.XepLoai, d.DiemTichLuy, d.GioCong, d.HeSo, d.SoViecHT, d.TrangThai AS TrangThaiKpi,
                                  bl.SoNgayCongChuan, NgayCong = COALESCE(bl.SoNgayCongThucTe, kh.SoNgayCong), bl.OvertimeAmount AS TienOT, bl.TrangThaiDuyet
                           FROM #ns x CROSS JOIN #k k
                           LEFT JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = x.TaiKhoanId AND d.Nam = k.Nam AND d.Thang = k.Thang
                           OUTER APPLY (SELECT TOP 1 b.SoNgayCongChuan, b.SoNgayCongThucTe, b.OvertimeAmount, b.TrangThaiDuyet FROM dbo.HR_BANGLUONG_THANG b
                                        WHERE b.NhanSuId = x.NhanSuId AND b.Nam = k.Nam AND b.Thang = k.Thang AND ISNULL(b.IsDeleted, 0) = 0) bl
                           OUTER APPLY (SELECT SUM(ISNULL(l.SoNgayCong, 0)) SoNgayCong FROM dbo.HR_LUONGKHOAN_THANG l
                                        WHERE l.NhanSuId = x.NhanSuId AND l.Nam = k.Nam AND l.Thang = k.Thang AND ISNULL(l.IsDeleted, 0) = 0) kh
                           WHERE x.DuocXem = 1 AND (d.Id IS NOT NULL OR bl.SoNgayCongThucTe IS NOT NULL OR kh.SoNgayCong IS NOT NULL)
                           FOR JSON PATH, INCLUDE_NULL_VALUES), '[]'))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
        RETURN;
    END;
    THROW 52609, N'Lệnh không hợp lệ.', 1;
END
GO

/* ---------- Kiểm ----------
EXEC dbo.sp_HR_TN_MoRong @iLenh = 'quyen', @iNguoi = 'admin';
EXEC dbo.sp_HR_TN_MoRong @iLenh = 'kpi', @iJson = N'{"Tu":"2026-10","Den":"2026-12","NhanSuIds":[]}', @iNguoi = 'admin';

---------- PHỤC HỒI ----------
DROP PROCEDURE IF EXISTS dbo.sp_HR_TN_MoRong;
DELETE dbo.PHANQUYEN WHERE ControllerName = 'luong_thunhap_xuatexcelmorongcontroller';
DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName = 'luong_thunhap_xuatexcelmorongcontroller';
DELETE dbo.SYS_MENU WHERE ControllerName = 'luong_thunhap_xuatexcelmorongcontroller';
*/

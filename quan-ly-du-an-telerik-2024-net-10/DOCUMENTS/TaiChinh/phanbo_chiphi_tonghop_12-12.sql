/* =====================================================================================================================
   «PHÂN BỔ CHI PHÍ» — màn tổng hợp cho điều hành (Quản lý Tài chính › 01. Tổng quan) — 12/12/2026
   Chủ dự án 12/12: «Màn hình phân bổ chi phí hãy thiết kế để kế toán, tài chính, ceo, ban giám đốc, hienltt (admin có thể cập nhật phân quyền)
   dễ nhìn thấy vì đây là thông tin rất quan trọng trong điều hành» → chọn kiểu công ty lớn: MỘT màn tổng hợp dự án × tháng, quản lý theo ngoại lệ,
   bấm ô xem nguồn, link sâu về màn gốc (không làm lại chức năng gốc).
   · SYS_MENU 'chiphiduan_phanbochiphicontroller' (/ChiPhiDuAn/PhanBoChiPhi, chỉ Xem, nhóm «01. Tổng quan» ngay sau «Tổng quan»).
     Cấp sẵn Xem cho vai trò: Điều hành (CEO), Nhóm · Ban Giám đốc, Nhóm · Tài chính – Kế toán, Nhóm · Tài chính – Kế toán (xem), Quản trị,
     Nhóm · Hỗ trợ quản lý (như admin). hienltt: quyền toàn menu sẵn có. Admin bật/tắt cho người khác ở Phân quyền vai trò / từng người.
   · dbo.sp_TC_PhanBoCP @iNam, @iNguoi → JSON. CHỈ ĐỌC. Số lấy từ nguồn dùng chung dbo.sp_TC_VanHanh_TinhThang (cùng số Vận hành tháng /
     Lời lãi / P&L): nhân công (lương → dự án theo giờ công, DUAN_PHANBO_CHIPHINHANSU), chi phí chung đã phân bổ, chi phí trực tiếp, doanh thu;
     + thưởng dự án đã chốt (DUAN_CHITHUONG TrangThai ≥ 1, tháng chốt); + kế hoạch chi phí mới nhất (DUAN_KEHOACH_CHIPHI).
     Chỉ tổng theo dự án × tháng — không có lương từng người (chi tiết người ở Sổ lương, quyền riêng).
     Quyền: SP tự kiểm quyền Xem dòng SYS_MENU trên (fn_HT_QuyenHieuLuc_Ma — admin luôn được) hoặc ceo.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (6 vai trò, md5 SP FE6A7CED) · PROD ✓ 12/12 (md5 khớp; người có quyền: ceo, hailq, hieutc, admin, hienltt). PHỤC HỒI: khối cuối tệp.
   ===================================================================================================================== */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @Ma varchar(100) = 'chiphiduan_phanbochiphicontroller';
DECLARE @goc uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE TenGoi = N'Quản lý Tài chính' AND ParentId IS NULL);
DECLARE @nhom uniqueidentifier = (SELECT TOP 1 Id FROM dbo.PHANQUYEN_NHOMQUYEN WHERE ParentId = @goc AND TenGoi = N'01. Tổng quan');
IF @nhom IS NULL SET @nhom = (SELECT TOP 1 NhomQuyenId FROM dbo.SYS_MENU WHERE ControllerName = 'dashboardtaichinhcontroller');
IF @nhom IS NULL THROW 51000, N'Không thấy nhóm «01. Tổng quan» của Quản lý Tài chính', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = @Ma)
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    VALUES (@Ma, 'chiphiduan', 'phanbochiphi', N'Phân bổ chi phí', @nhom, 2, 1, 0, 0, 0, 0, 0, 1, 1);

INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, @Ma, 1, 0, 0, 0, 0, 0
FROM dbo.VAITRO v
WHERE ISNULL(v.IsDeleted, 0) = 0
  AND v.TenGoi IN (N'Điều hành (CEO)', N'Nhóm · Ban Giám đốc', N'Nhóm · Tài chính – Kế toán', N'Nhóm · Tài chính – Kế toán (xem)', N'Quản trị', N'Nhóm · Hỗ trợ quản lý (như admin)')
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.ControllerName = @Ma AND x.VaiTroId = v.Id);
PRINT N'Cấp quyền Xem: ' + CAST(@@ROWCOUNT AS nvarchar(10)) + N' vai trò';
COMMIT;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TC_PhanBoCP
    @iNam   int = NULL,
    @iNguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Ma varchar(100) = 'chiphiduan_phanbochiphicontroller';
    IF @iNguoi IS NULL OR (ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@iNguoi, @Ma), 0) & 1 = 0 AND ISNULL(dbo.fn_HT_LaCeo(@iNguoi), 0) = 0)
        THROW 51101, N'Bạn chưa được cấp quyền xem «Phân bổ chi phí». Nhờ quản trị cấp ở Phân quyền vai trò.', 1;

    DECLARE @Nam int = ISNULL(@iNam, YEAR(GETDATE()));
    DECLARE @Den int = CASE WHEN @Nam < YEAR(GETDATE()) THEN 12 WHEN @Nam > YEAR(GETDATE()) THEN 0 ELSE MONTH(GETDATE()) END;

    CREATE TABLE #vhDa (DuAnId UNIQUEIDENTIFIER, DonViId UNIQUEIDENTIFIER, NghiemThu DECIMAL(18, 0), ThucThu DECIMAL(18, 0), DoanhThu DECIMAL(18, 0),
                        CpTrucTiep DECIMAL(18, 0), NhanCong DECIMAL(18, 0), SoGio FLOAT, CoSo FLOAT, CpChung DECIMAL(18, 2));
    CREATE TABLE #vhTong (Thang DATE, CachPhanBo VARCHAR(20), ThangCoSo DATE, NguonNc VARCHAR(10), CpChungTong DECIMAL(18, 0), CpChungDaPB DECIMAL(18, 0), SoDongCpc INT,
                          NcDuAn DECIMAL(18, 0), NcNoiBo DECIMAL(18, 0), NcBench DECIMAL(18, 0), SoNguoi INT, SoTamTinh INT);
    CREATE TABLE #o (T int, DuAnId uniqueidentifier, Nc decimal(18, 0), Cpc decimal(18, 0), Tt decimal(18, 0), Dt decimal(18, 0), Th decimal(18, 0), Gio float);

    DECLARE @m int = 1, @th date;
    WHILE @m <= @Den
    BEGIN
        SET @th = DATEFROMPARTS(@Nam, @m, 1);
        TRUNCATE TABLE #vhDa;
        EXEC dbo.sp_TC_VanHanh_TinhThang @th;
        INSERT #o (T, DuAnId, Nc, Cpc, Tt, Dt, Th, Gio)
        SELECT @m, DuAnId, ISNULL(NhanCong, 0), ROUND(ISNULL(CpChung, 0), 0), ISNULL(CpTrucTiep, 0), ISNULL(DoanhThu, 0), 0, ISNULL(SoGio, 0) FROM #vhDa;
        SET @m += 1;
    END

    -- thưởng dự án đã chốt (tháng chốt)
    INSERT #o (T, DuAnId, Nc, Cpc, Tt, Dt, Th, Gio)
    SELECT MONTH(c.NgayChot), c.DuAnId, 0, 0, 0, 0, SUM(ISNULL(c.QuyA, 0)), 0
    FROM dbo.DUAN_CHITHUONG c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.TrangThai >= 1 AND c.NgayChot IS NOT NULL AND YEAR(c.NgayChot) = @Nam AND MONTH(c.NgayChot) <= @Den
    GROUP BY MONTH(c.NgayChot), c.DuAnId;

    -- trạng thái lương → dự án từng tháng: KHOA (đã chi, khoá) · TAMTINH (đã ghi, chưa khoá) · UOCTINH (chưa ghi nhận — tính sống)
    SELECT p.Thang T, COUNT(*) SoDong, SUM(CASE WHEN p.IsKhoa = 1 THEN 1 ELSE 0 END) SoKhoa
    INTO #st FROM dbo.DUAN_PHANBO_CHIPHINHANSU p WHERE p.Nam = @Nam AND ISNULL(p.IsDeleted, 0) = 0 GROUP BY p.Thang;

    -- kế hoạch chi phí mới nhất của dự án
    SELECT k.DuAnId, k.TongChiPhiKeHoach
    INTO #kh
    FROM (SELECT DuAnId, TongChiPhiKeHoach, ROW_NUMBER() OVER (PARTITION BY DuAnId ORDER BY ISNULL(NgaySua, NgayTao) DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1) k
    WHERE k.rn = 1;

    SELECT (
        SELECT @Nam Nam, @Den ThangDen, GETDATE() LucTinh,
            (SELECT CachPhanBo FROM #vhTong WHERE Thang = (SELECT MAX(Thang) FROM #vhTong)) CachPhanBo,
            JSON_QUERY(ISNULL((
                SELECT MONTH(t.Thang) T, t.NguonNc, t.NcDuAn, t.NcNoiBo, t.NcBench, t.CpChungTong CpcTong, t.CpChungDaPB CpcDaPB, t.SoDongCpc, t.SoTamTinh, t.SoNguoi,
                       CASE WHEN s.SoDong IS NULL THEN 'UOCTINH' WHEN s.SoKhoa = s.SoDong THEN 'KHOA' ELSE 'TAMTINH' END TrangThai
                FROM #vhTong t LEFT JOIN #st s ON s.T = MONTH(t.Thang)
                ORDER BY t.Thang FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) Thang,
            JSON_QUERY(ISNULL((
                SELECT d.Id DuAnId, d.MaDuAn Ma, d.TenDuAn Ten, dv.TenGoi DonVi, kh.TongChiPhiKeHoach KeHoach,
                       CASE WHEN ISNULL(d.IsDeleted, 0) = 0 THEN 0 ELSE 1 END DaXoa
                FROM (SELECT DISTINCT DuAnId FROM #o) a
                JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId
                LEFT JOIN dbo.DM_DONVI dv ON dv.Id = d.DonViId
                LEFT JOIN #kh kh ON kh.DuAnId = d.Id
                FOR JSON PATH, INCLUDE_NULL_VALUES), '[]')) DuAn,
            JSON_QUERY(ISNULL((
                SELECT DuAnId D, T, SUM(Nc) Nc, SUM(Cpc) Cpc, SUM(Tt) Tt, SUM(Dt) Dt, SUM(Th) Th, ROUND(SUM(Gio), 1) Gio
                FROM #o GROUP BY DuAnId, T
                HAVING SUM(Nc) <> 0 OR SUM(Cpc) <> 0 OR SUM(Tt) <> 0 OR SUM(Dt) <> 0 OR SUM(Th) <> 0
                FOR JSON PATH), '[]')) O
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
    ) Json;
END
GO

/* ===== PHỤC HỒI =====
DROP PROCEDURE IF EXISTS dbo.sp_TC_PhanBoCP;
DELETE FROM dbo.HT_QUYEN_RIENG WHERE ControllerName = 'chiphiduan_phanbochiphicontroller';
DELETE FROM dbo.PHANQUYEN      WHERE ControllerName = 'chiphiduan_phanbochiphicontroller';
DELETE FROM dbo.SYS_MENU       WHERE ControllerName = 'chiphiduan_phanbochiphicontroller';
*/

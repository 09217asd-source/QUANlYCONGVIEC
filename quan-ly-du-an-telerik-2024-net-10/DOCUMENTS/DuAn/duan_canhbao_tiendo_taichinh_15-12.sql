/* =====================================================================================================================
   15/12/2026 — CẢNH BÁO DỰ ÁN THEO BỘ PHẬN: TIẾN ĐỘ · CHI PHÍ (KẾ TOÁN) · DÒNG TIỀN (TÀI CHÍNH) + kiểm khi tạo / sửa việc thuộc dự án
   Đề xuất + lựa chọn chủ dự án: DOCUMENTS/CongViec/DeXuat_AI_CanhBao_TienDo_TaiChinh_15-12.md (A + B + C, gắn popup việc QLCV + Giao việc mới
   + hộp tạo nhanh, nhắc cũ giữ song song, AI chỉ khi bấm «Diễn giải»).

   NGUYÊN TẮC: chỉ ĐỌC nguồn sẵn có, không tính lại số theo cách riêng:
     · kế hoạch / đã chi / tình trạng  = sp_DUAN_KHCP_TheoDoi TATCA (+ «sẽ vượt» và tạm ứng quá hạn = sp_DUAN_KhoanTreo DS)
     · đợt thu quá hạn / đã thu       = sp_DUAN_KHCP_Thu DS
     · quỹ giờ / tiến độ / giờ đã làm  = fn_DUAN_QuyGio · fn_DUAN_TienDoEAC · fn_DUAN_SucKhoe (như thanh sức khoẻ / «Dự án có cờ»)
     · tải việc một người              = cùng quy tắc bảng tải việc sp_QCV_ConLai «nhom» (giờ dự kiến − đã khai, bỏ việc không động > 30 ngày,
                                         năng lực 8 giờ × ngày làm trừ lễ + nghỉ phép đã duyệt)
     · người có thẩm quyền dự án       = fn_DUAN_NguoiThamQuyen
   KHÔNG chặn lưu việc (nguyentac-nhapviec-khongrangbuoc-1012) — chỉ cảnh báo.

   Đối tượng:
     · Bảng DUAN_CANHBAO_LAN / DUAN_CANHBAO (ảnh chụp cờ theo lần tính — để hộp mở nhanh + chỉ báo khi có cờ MỚI / nặng thêm), DUAN_CANHBAO_AI (đoạn
       AI diễn giải đã hỏi, nhớ theo dự án × ngày × có tiền).
     · sp_DUAN_CanhBao_Tinh   — tính ảnh chụp (job hoặc khi người dùng bấm «Làm mới», tối thiểu 10 phút / lần).
     · sp_DUAN_CanhBao        — KIEM_VIEC (dải cảnh báo khi tạo / sửa việc) · DS / TINH (hộp «Cảnh báo dự án» theo quyền) · AI_DULIEU / AI_LUU.
     · sp_DUAN_CanhBao_GuiNhac — job NhacVanHanh (30′): ngày làm việc từ GioGui, một chuông / người / nhóm / ngày khi có cờ mới hoặc nặng thêm
                                 (thứ Hai gửi cả khi không có cờ mới), khoá CBDA|<nhóm>|yyyymmdd qua sp_HT_Nhac_Gui nguồn «canhbao-duan».
     · 3 chức năng SYS_MENU (chỉ Xem = được nhận / xem), admin bật / tắt ở /VaiTro:
         duan_canhbaotiendocontroller   «Cảnh báo dự án · Tiến độ»            — cấp sẵn Dự án – Điều phối / Dự án – Thực hiện / BGĐ / CEO / Admin toàn quyền
         duan_canhbaochiphicontroller   «Cảnh báo dự án · Chi phí (Kế toán)»  — cấp sẵn Tài chính – Kế toán / BGĐ / CEO / Admin toàn quyền
         duan_canhbaodongtiencontroller «Cảnh báo dự án · Dòng tiền (Tài chính)» — như trên
       Phạm vi: mọi dự án khi là CEO đơn vị / có «Quản lý dự án · Toàn quyền mọi dự án» (tiến độ) / có «Chi phí dự án · Xem mọi dự án» hoặc
       «Kế toán · Định mức chi phí dự án» hoặc «Dự án · Tài chính đầy đủ» (chi phí, dòng tiền); còn lại chỉ dự án mình chủ trì / có thẩm quyền.
     · Cấu hình chung khoá DUAN_CANHBAO {"Bat":1,"GioGui":8,"NguongTre":20,"NguongUngVon":100000000,"ViecQuaHanDo":10} (không có = mặc định).
   Lỗi 53500–53509.

   Đã chạy: DEV 15/12/2026 ✓ (md5 sp_DUAN_CanhBao CCB1456B · sp_DUAN_CanhBao_Tinh 24C29997 · sp_DUAN_CanhBao_GuiNhac 5A6776CE) · PROD 15/12/2026 ✓ (md5 khớp 3/3; ceo lần đầu 97 dự án / 174 cờ / 1,4 giây)
   PHỤC HỒI: DROP PROCEDURE dbo.sp_DUAN_CanhBao_GuiNhac, dbo.sp_DUAN_CanhBao, dbo.sp_DUAN_CanhBao_Tinh;
             DROP TABLE dbo.DUAN_CANHBAO_AI, dbo.DUAN_CANHBAO, dbo.DUAN_CANHBAO_LAN;
             DELETE dbo.PHANQUYEN WHERE ControllerName IN ('duan_canhbaotiendocontroller','duan_canhbaochiphicontroller','duan_canhbaodongtiencontroller');
             DELETE dbo.HT_QUYEN_RIENG WHERE ControllerName IN (… như trên);  DELETE dbo.SYS_MENU WHERE ControllerName IN (… như trên);
             DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-canhbao-duan';
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
IF OBJECT_ID('dbo.DUAN_CANHBAO_LAN') IS NULL
    CREATE TABLE dbo.DUAN_CANHBAO_LAN (
        LanId      UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_DUAN_CANHBAO_LAN PRIMARY KEY,
        Ngay       DATE NOT NULL,
        NgayTinh   DATETIME NOT NULL,
        NguoiChay  NVARCHAR(256) NULL,
        NguoiRls   NVARCHAR(64) NULL,          -- SESSION_CONTEXT UserId lúc tính (NULL = job, thấy đủ dự án); người khác không dùng ảnh chụp bị lọc theo đơn vị của người này
        SoDuAn     INT NULL,
        SoCo       INT NULL,
        ThoiGianMs INT NULL,
        DaGui      BIT NOT NULL CONSTRAINT DF_DUAN_CANHBAO_LAN_DaGui DEFAULT 0,
        SoChuong   INT NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CANHBAO_LAN_Ngay' AND object_id = OBJECT_ID('dbo.DUAN_CANHBAO_LAN'))
    CREATE INDEX IX_DUAN_CANHBAO_LAN_Ngay ON dbo.DUAN_CANHBAO_LAN (Ngay, NgayTinh) INCLUDE (NguoiRls, DaGui);
GO
IF OBJECT_ID('dbo.DUAN_CANHBAO') IS NULL
    CREATE TABLE dbo.DUAN_CANHBAO (
        Id       BIGINT IDENTITY(1, 1) NOT NULL CONSTRAINT PK_DUAN_CANHBAO PRIMARY KEY,
        LanId    UNIQUEIDENTIFIER NOT NULL,
        DuAnId   UNIQUEIDENTIFIER NOT NULL,
        Nhom     VARCHAR(10) NOT NULL,         -- TIENDO · CHIPHI · DONGTIEN
        Ma       VARCHAR(30) NOT NULL,
        Muc      VARCHAR(4) NOT NULL,          -- DO · VANG
        NoiDung  NVARCHAR(500) NULL,
        SoTien   DECIMAL(19, 0) NULL,
        Url      NVARCHAR(300) NULL);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_CANHBAO_Lan' AND object_id = OBJECT_ID('dbo.DUAN_CANHBAO'))
    CREATE INDEX IX_DUAN_CANHBAO_Lan ON dbo.DUAN_CANHBAO (LanId, Nhom) INCLUDE (DuAnId, Ma, Muc);
GO
IF OBJECT_ID('dbo.DUAN_CANHBAO_AI') IS NULL
    CREATE TABLE dbo.DUAN_CANHBAO_AI (
        DuAnId    UNIQUEIDENTIFIER NOT NULL,
        Ngay      DATE NOT NULL,
        CoTien    BIT NOT NULL,
        NoiDung   NVARCHAR(MAX) NULL,
        Ai        VARCHAR(20) NULL,
        NguoiHoi  NVARCHAR(256) NULL,
        NgayTao   DATETIME NOT NULL,
        CONSTRAINT PK_DUAN_CANHBAO_AI PRIMARY KEY (DuAnId, Ngay, CoTien));
GO

/* ===================================================== 1) TÍNH ẢNH CHỤP ===================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CanhBao_Tinh
    @iNguoi  NVARCHAR(256) = NULL,
    @oLanId  UNIQUEIDENTIFIER = NULL OUTPUT
AS
BEGIN
    -- 15/12/2026 (duan_canhbao_tiendo_taichinh_15-12.sql): chỉ đọc nguồn sẵn có rồi ghi cờ vào DUAN_CANHBAO theo lần.
    SET NOCOUNT ON;
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE), @lan UNIQUEIDENTIFIER = NEWID();
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_CANHBAO');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    DECLARE @nTre INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NguongTre') AS INT), 20),
            @nUng DECIMAL(19, 0) = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.NguongUngVon') AS DECIMAL(19, 0)), 100000000),
            @nViec INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.ViecQuaHanDo') AS INT), 10);

    /* khoản treo + «sẽ vượt» (cùng nguồn 3 tab Tạm ứng / Chi phí dự án) — gọi TRƯỚC khi tạo #tatca của thủ tục này (thủ tục con tự tạo #tatca riêng) */
    CREATE TABLE #kt (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), TuChoDuyet INT, TienTuChoDuyet DECIMAL(19, 0), TuChuaChi INT, TienTuChuaChi DECIMAL(19, 0),
                      TuChuaHoan INT, TienTuChuaHoan DECIMAL(19, 0), TuQuaHan INT, TtChoDuyet INT, TienTtChoDuyet DECIMAL(19, 0), DnChoDuyet INT, TienDnChoDuyet DECIMAL(19, 0),
                      DnChuaChi INT, TienDnChuaChi DECIMAL(19, 0), SoTreo INT, TienSapChi DECIMAL(19, 0), SoNgayQuaHan INT, TinhTrang VARCHAR(20),
                      KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, ConLai FLOAT);
    INSERT #kt EXEC dbo.sp_DUAN_KhoanTreo @iLenh = 'DS', @iMucXem = 2;
    /* đợt thu / đã thu (Kế hoạch thu dự án) */
    CREATE TABLE #th (DuAnId VARCHAR(36), KeHoachThu DECIMAL(19, 0), DaThu DECIMAL(19, 0), ConPhaiThu DECIMAL(19, 0), SoDot INT, SoQuaHan INT, TienQuaHan DECIMAL(19, 0),
                      SoCanhBaoHoSo INT, NgayThuKeTiep DATE, KeHoachChi DECIMAL(19, 0));
    INSERT #th EXEC dbo.sp_DUAN_KHCP_Thu @iLenh = 'DS', @iMucXem = 2;
    /* tình trạng kế hoạch chi phí mọi dự án (cùng số màn Kế hoạch chi phí) */
    CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                         KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iMucXem = 2;

    /* giờ 60 ngày theo dự án (dự án «đang hoạt động») + việc quá hạn còn động 60 ngày */
    SELECT v.DuAnId, MAX(c.NgayHoanThanh) GioCuoi INTO #hd
    FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND c.NgayHoanThanh >= DATEADD(DAY, -60, @hn)
    GROUP BY v.DuAnId;
    SELECT v.DuAnId, COUNT(*) SoViec, MAX(DATEDIFF(DAY, CAST(v.DuKienDenNgay AS DATE), @hn)) TreNhat INTO #vq
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
      AND CAST(v.DuKienDenNgay AS DATE) < @hn
      AND (ISNULL(v.NgaySua, v.NgayTao) >= DATEADD(DAY, -60, @hn)
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= DATEADD(DAY, -60, @hn)))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)   -- việc lá
    GROUP BY v.DuAnId;

    /* 15/12 (ưu tiên số 1 theo chủ dự án — «trễ hạn công việc rất nhiều, đặc biệt là công nợ»):
       đợt thanh toán chưa thu (cùng điều kiện «Phải thu khách hàng» / N5 sp_DUAN_CongNo_GuiNhac) + dự án có giá trị HĐ mà chưa khai đợt thu */
    SELECT x.DuAnId, SoQH = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn THEN 1 ELSE 0 END),
           LauNhat = MAX(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn THEN DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @hn) END),
           SoKhongNgay = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) IS NULL THEN 1 ELSE 0 END),
           TienKhongNgay = SUM(CASE WHEN COALESCE(x.NgayDuKien, x.NgayNghiemThu) IS NULL THEN CAST(ISNULL(x.SoTien, 0) AS DECIMAL(19, 0)) ELSE 0 END)
    INTO #dt
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
    GROUP BY x.DuAnId;
    SELECT d.Id DuAnId, CAST(d.GiaTriHD AS DECIMAL(19, 0)) GiaTriHD INTO #hdk
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.GiaTriHD, 0) > 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = d.Id AND ISNULL(x.IsDeleted, 0) = 0);
    /* việc lá quá hạn > 90 ngày, 60 ngày không ai cập nhật — làm sai số «trễ hạn», cần đóng / huỷ / gia hạn */
    SELECT v.DuAnId, COUNT(*) SoViec INTO #vt
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
      AND CAST(v.DuKienDenNgay AS DATE) < DATEADD(DAY, -90, @hn)
      AND ISNULL(v.NgaySua, v.NgayTao) < DATEADD(DAY, -60, @hn)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao >= DATEADD(DAY, -60, @hn))
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC x WHERE x.ParentId = v.Id AND ISNULL(x.IsDeleted, 0) = 0)
    GROUP BY v.DuAnId;

    /* ứng viên: dự án chưa kết thúc có ít nhất một dấu hiệu — công nợ thì cả dự án đã hoàn thành */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(d.TrangThaiDuAnId, 0) TT, CAST(d.ThoiGianBatDau AS DATE) BD, CAST(d.ThoiGianKetThuc AS DATE) KT,
           HoatDong = CAST(CASE WHEN EXISTS (SELECT 1 FROM #hd h WHERE h.DuAnId = d.Id)
                                  OR EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND k.TinhTrang IN ('VUOT', 'SAP_VUOT')) THEN 1 ELSE 0 END AS BIT)
    INTO #u
    FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
      AND (ISNULL(d.TrangThaiDuAnId, 0) <> 6 OR EXISTS (SELECT 1 FROM #dt t WHERE t.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #hdk t WHERE t.DuAnId = d.Id))
      AND (EXISTS (SELECT 1 FROM #hd h WHERE h.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #dt t WHERE t.DuAnId = d.Id) OR EXISTS (SELECT 1 FROM #hdk t WHERE t.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #vt t WHERE t.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #vq q WHERE q.DuAnId = d.Id)
           OR EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND (k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR k.LoiNhuanUoc < 0))
           OR EXISTS (SELECT 1 FROM #kt t WHERE t.DuAnId = CAST(d.Id AS VARCHAR(36)) AND (t.TuQuaHan > 0 OR t.TinhTrang = 'SE_VUOT'))
           OR EXISTS (SELECT 1 FROM #th t WHERE t.DuAnId = CAST(d.Id AS VARCHAR(36)) AND t.SoQuaHan > 0)
           OR (CAST(d.ThoiGianKetThuc AS DATE) < @hn AND ISNULL(d.TrangThaiDuAnId, 0) NOT IN (3, 4)));

    /* số đo từng dự án (quỹ giờ / tiến độ chỉ tính cho dự án đang hoạt động — như «Dự án có cờ») */
    SELECT u.*, s.GioDaLam, s.LaNoiBo, k.TinhTrang, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ThucTe,
           CAST(k.TyLeDung AS DECIMAL(9, 1)) TyLe, CAST(k.LoiNhuanUoc AS DECIMAL(19, 0)) LoiNhuanUoc,
           CAST(q.QuyGio AS DECIMAL(18, 1)) QuyGio, td.TienDo
    INTO #p
    FROM #u u
    CROSS APPLY dbo.fn_DUAN_SucKhoe(u.Id) s
    LEFT JOIN #tatca k ON k.DuAnId = CAST(u.Id AS VARCHAR(36))
    OUTER APPLY (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(u.Id, k.KeHoach) WHERE LaTong = 1 AND u.HoatDong = 1) q
    OUTER APPLY (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(u.Id) WHERE u.HoatDong = 1) td;

    CREATE TABLE #c (DuAnId UNIQUEIDENTIFIER, Nhom VARCHAR(10), Ma VARCHAR(30), Muc VARCHAR(4), NoiDung NVARCHAR(500), SoTien DECIMAL(19, 0), Url NVARCHAR(300));
    DECLARE @tr NVARCHAR(10) = N' tr';

    /* ---------- TIẾN ĐỘ ---------- */
    INSERT #c SELECT p.Id, 'TIENDO', 'DUAN_QUAHAN', 'DO',
           CONCAT(N'Quá hạn ', DATEDIFF(DAY, p.KT, @hn), N' ngày (kết thúc ', CONVERT(VARCHAR(10), p.KT, 103), N')',
                  CASE WHEN p.TienDo IS NOT NULL THEN CONCAT(N' · tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%') END), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.KT < @hn AND p.TT NOT IN (3, 4, 6);
    INSERT #c SELECT p.Id, 'TIENDO', 'DUBAO_TRE', 'VANG',
           CONCAT(N'Đã qua ', FORMAT(x.DaQua, '0'), N'% thời gian nhưng tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'% (kết thúc ', CONVERT(VARCHAR(10), p.KT, 103), N')'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT DaQua = DATEDIFF(DAY, p.BD, @hn) * 100.0 / NULLIF(DATEDIFF(DAY, p.BD, p.KT), 0)) x
    WHERE p.TT NOT IN (3, 4, 6) AND p.KT >= @hn AND p.BD < @hn AND p.TienDo IS NOT NULL AND x.DaQua - p.TienDo >= @nTre;
    INSERT #c SELECT p.Id, 'TIENDO', 'VIEC_QUAHAN', CASE WHEN q.SoViec >= @nViec THEN 'DO' ELSE 'VANG' END,
           CONCAT(q.SoViec, N' việc quá hạn chưa trình (trễ nhất ', q.TreNhat, N' ngày)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #vq q ON q.DuAnId = p.Id;
    INSERT #c SELECT p.Id, 'TIENDO', 'VIEC_TON', 'VANG',
           CONCAT(q.SoViec, N' việc quá hạn trên 90 ngày, 60 ngày không ai cập nhật — đóng / huỷ / gia hạn để số trễ hạn đúng'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #vt q ON q.DuAnId = p.Id;
    INSERT #c SELECT p.Id, 'TIENDO', 'QUY_GIO', CASE WHEN p.GioDaLam > p.QuyGio THEN 'DO' ELSE 'VANG' END,
           CONCAT(CASE WHEN p.GioDaLam > p.QuyGio THEN N'Vượt quỹ giờ: ' ELSE N'Quỹ giờ đã dùng ' END, FORMAT(p.GioDaLam, '0.#', 'vi-VN'), N' / ', FORMAT(p.QuyGio, '0.#', 'vi-VN'),
                  N' giờ (', FORMAT(p.GioDaLam * 100.0 / p.QuyGio, '0'), N'%)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.QuyGio > 0 AND p.GioDaLam >= p.QuyGio * 0.8;
    INSERT #c SELECT p.Id, 'TIENDO', 'DUBAO_GIO', 'VANG',
           CONCAT(N'Dự báo khi xong ', FORMAT(x.Eac, '0'), N' giờ — vượt quỹ ', FORMAT(x.Eac - p.QuyGio, '0'), N' giờ (tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%)'), NULL,
           N'/QuanLyDuAn/Index#sbxem=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT Eac = p.GioDaLam * 100.0 / p.TienDo) x
    WHERE p.TienDo >= 10 AND p.QuyGio > 0 AND p.GioDaLam > 0 AND p.GioDaLam <= p.QuyGio AND x.Eac > p.QuyGio;

    /* ---------- CHI PHÍ (Kế toán) ---------- */
    INSERT #c SELECT p.Id, 'CHIPHI', 'KH_VUOT', 'DO',
           CONCAT(N'Vượt kế hoạch chi phí: đã chi ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), @tr, N' / kế hoạch ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr,
                  CASE WHEN p.TyLe IS NOT NULL THEN CONCAT(N' (', FORMAT(p.TyLe, '0.#', 'vi-VN'), N'%)') END),
           p.ThucTe - p.KeHoach, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.TinhTrang = 'VUOT';
    INSERT #c SELECT p.Id, 'CHIPHI', 'KH_SAPVUOT', 'VANG',
           CASE WHEN t.TinhTrang = 'SE_VUOT'
                THEN CONCAT(N'Cộng khoản tạm ứng / đề nghị đang chờ (', FORMAT(t.TienSapChi / 1e6, 'N1', 'vi-VN'), @tr, N') sẽ vượt kế hoạch ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr)
                ELSE CONCAT(N'Sắp vượt kế hoạch chi phí: đã dùng ', FORMAT(p.TyLe, '0.#', 'vi-VN'), N'% (', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), N' / ', FORMAT(p.KeHoach / 1e6, 'N1', 'vi-VN'), @tr, N')') END,
           CASE WHEN t.TinhTrang = 'SE_VUOT' THEN t.TienSapChi END, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p LEFT JOIN #kt t ON t.DuAnId = CAST(p.Id AS VARCHAR(36))
    WHERE ISNULL(p.TinhTrang, '') <> 'VUOT' AND (p.TinhTrang = 'SAP_VUOT' OR t.TinhTrang = 'SE_VUOT');
    INSERT #c SELECT p.Id, 'CHIPHI', 'CHUA_DUTRU', 'VANG',
           CASE WHEN p.TinhTrang = 'PS_KHONG_KH' THEN CONCAT(N'Đã phát sinh ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), @tr, N' chi phí nhưng chưa lập kế hoạch chi phí')
                ELSE CONCAT(N'Đã ghi ', FORMAT(p.GioDaLam, '0.#', 'vi-VN'), N' giờ công nhưng chưa lập kế hoạch chi phí') END,
           CASE WHEN p.TinhTrang = 'PS_KHONG_KH' THEN p.ThucTe END, N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p
    WHERE ISNULL(p.LaNoiBo, 0) = 0 AND (p.TinhTrang = 'PS_KHONG_KH' OR (ISNULL(p.TinhTrang, 'CHUA_KH') = 'CHUA_KH' AND p.HoatDong = 1 AND p.GioDaLam > 0));
    INSERT #c SELECT p.Id, 'CHIPHI', 'DUBAO_TIEN', 'VANG',
           CONCAT(N'Dự báo khi xong chi ', FORMAT(x.Eac / 1e6, 'N1', 'vi-VN'), @tr, N' — vượt kế hoạch ', FORMAT((x.Eac - p.KeHoach) / 1e6, 'N1', 'vi-VN'), @tr,
                  N' (tiến độ ', FORMAT(p.TienDo, '0.#', 'vi-VN'), N'%)'), CAST(x.Eac - p.KeHoach AS DECIMAL(19, 0)), N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p CROSS APPLY (SELECT Eac = p.ThucTe * 100.0 / NULLIF(p.TienDo, 0)) x
    WHERE p.TienDo >= 10 AND p.ThucTe > 0 AND p.KeHoach > 0 AND ISNULL(p.TinhTrang, '') NOT IN ('VUOT') AND x.Eac > p.KeHoach;
    INSERT #c SELECT p.Id, 'CHIPHI', 'TU_QUAHAN', 'VANG',
           CONCAT(t.TuQuaHan, N' tạm ứng quá ', t.SoNgayQuaHan, N' ngày chưa hoàn ứng (tổng tạm ứng chưa hoàn ', FORMAT(t.TienTuChuaHoan / 1e6, 'N1', 'vi-VN'), @tr, N')'),
           t.TienTuChuaHoan, N'/QuanLyTamUng/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #kt t ON t.DuAnId = CAST(p.Id AS VARCHAR(36)) WHERE t.TuQuaHan > 0;

    /* ---------- DÒNG TIỀN (Tài chính) ---------- */
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_QUAHAN', 'DO',
           CONCAT(t.SoQuaHan, N' đợt thu quá hạn — còn phải thu ', FORMAT(t.TienQuaHan / 1e6, 'N1', 'vi-VN'), @tr,
                  CASE WHEN x.LauNhat IS NOT NULL THEN CONCAT(N', lâu nhất ', x.LauNhat, N' ngày') END), t.TienQuaHan,
           N'/ChiPhiDuAn/CongNo'
    FROM #p p JOIN #th t ON t.DuAnId = CAST(p.Id AS VARCHAR(36)) LEFT JOIN #dt x ON x.DuAnId = p.Id WHERE t.SoQuaHan > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_KHONGNGAY', CASE WHEN p.TT = 6 OR p.KT < @hn THEN 'DO' ELSE 'VANG' END,
           CONCAT(x.SoKhongNgay, N' đợt thu chưa có ngày dự kiến / nghiệm thu (', FORMAT(x.TienKhongNgay / 1e6, 'N1', 'vi-VN'), @tr, N') — không biết khi nào quá hạn'),
           x.TienKhongNgay, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #dt x ON x.DuAnId = p.Id WHERE x.SoKhongNgay > 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'THU_CHUAKHAI', CASE WHEN p.TT = 6 OR p.KT < @hn THEN 'DO' ELSE 'VANG' END,
           CONCAT(N'Hợp đồng ', FORMAT(h.GiaTriHD / 1e6, 'N1', 'vi-VN'), @tr, N' chưa khai đợt thu — chưa theo dõi được công nợ', CASE WHEN p.TT = 6 OR p.KT < @hn THEN N' (dự án đã kết thúc)' END),
           h.GiaTriHD, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p JOIN #hdk h ON h.DuAnId = p.Id WHERE ISNULL(p.LaNoiBo, 0) = 0;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'UNG_VON', 'VANG',
           CONCAT(N'Đang ứng vốn ', FORMAT((p.ThucTe - ISNULL(t.DaThu, 0)) / 1e6, 'N1', 'vi-VN'), @tr, N' (đã chi ', FORMAT(p.ThucTe / 1e6, 'N1', 'vi-VN'), N' · đã thu ',
                  FORMAT(ISNULL(t.DaThu, 0) / 1e6, 'N1', 'vi-VN'), @tr, N')'), p.ThucTe - ISNULL(t.DaThu, 0), N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p LEFT JOIN #th t ON t.DuAnId = CAST(p.Id AS VARCHAR(36))
    WHERE ISNULL(p.LaNoiBo, 0) = 0 AND p.ThucTe - ISNULL(t.DaThu, 0) >= @nUng;
    INSERT #c SELECT p.Id, 'DONGTIEN', 'UOC_LO', 'DO',
           CONCAT(N'Ước lỗ khi kết thúc ', FORMAT(-p.LoiNhuanUoc / 1e6, 'N1', 'vi-VN'), @tr), -p.LoiNhuanUoc, N'/KeHoachChiPhi/Index?duAnId=' + LOWER(CAST(p.Id AS VARCHAR(36)))
    FROM #p p WHERE p.LoiNhuanUoc < 0 AND ISNULL(p.LaNoiBo, 0) = 0;

    INSERT dbo.DUAN_CANHBAO_LAN (LanId, Ngay, NgayTinh, NguoiChay, NguoiRls, SoDuAn, SoCo, ThoiGianMs)
    VALUES (@lan, @hn, @bg, @iNguoi, CAST(SESSION_CONTEXT(N'UserId') AS NVARCHAR(64)), (SELECT COUNT(DISTINCT DuAnId) FROM #c), (SELECT COUNT(*) FROM #c), DATEDIFF(MILLISECOND, @bg, GETDATE()));
    INSERT dbo.DUAN_CANHBAO (LanId, DuAnId, Nhom, Ma, Muc, NoiDung, SoTien, Url)
    SELECT @lan, DuAnId, Nhom, Ma, Muc, LEFT(NoiDung, 500), SoTien, Url FROM #c;
    UPDATE dbo.DUAN_CANHBAO_LAN SET ThoiGianMs = DATEDIFF(MILLISECOND, @bg, GETDATE()) WHERE LanId = @lan;

    /* dọn: ảnh chụp > 45 ngày (giữ lần đã gửi chuông gần nhất để so «cờ mới») + lần tính lại trong ngày đã cũ (giữ lần mới nhất mỗi người / ngày) */
    DELETE c FROM dbo.DUAN_CANHBAO c JOIN dbo.DUAN_CANHBAO_LAN l ON l.LanId = c.LanId
    WHERE (l.Ngay < DATEADD(DAY, -45, @hn) OR (l.Ngay < @hn AND l.DaGui = 0))
      AND l.LanId <> ISNULL((SELECT TOP 1 LanId FROM dbo.DUAN_CANHBAO_LAN WHERE DaGui = 1 ORDER BY NgayTinh DESC), '00000000-0000-0000-0000-000000000000');
    DELETE l FROM dbo.DUAN_CANHBAO_LAN l WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CANHBAO c WHERE c.LanId = l.LanId) AND l.LanId <> @lan AND l.Ngay < @hn;
    DELETE dbo.DUAN_CANHBAO_AI WHERE Ngay < DATEADD(DAY, -45, @hn);
    SET @oLanId = @lan;
END
GO

/* ===================================================== 2) ĐỌC / KIỂM ===================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CanhBao
    @iLenh      VARCHAR(20),
    @iUserName  NVARCHAR(256),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iDuLieu    NVARCHAR(MAX) = NULL,    -- KIEM_VIEC: {CongViecId, NguoiIds:[TAIKHOAN.Id], TuNgay, DenNgay, GioDuKien} · AI_LUU: {NoiDung, Ai, CoTien}
    @iMucXem    INT = 0                  -- BE: ≥ 1 được thấy tiền ở KIEM_VIEC / AI (như thanh sức khoẻ: chủ trì / Kế toán / xem chi phí dự án trong phạm vi)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hn DATE = CAST(GETDATE() AS DATE), @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iDuLieu) = 1 THEN @iDuLieu ELSE N'{}' END;
    DECLARE @tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @tk IS NULL THROW 53500, N'Không xác định được tài khoản.', 1;
    DECLARE @ceo BIT = ISNULL(dbo.fn_HT_LaCeoDonVi(@iUserName), 0);
    DECLARE @qTD BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_canhbaotiendocontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @qCP BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_canhbaochiphicontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @qDT BIT = CASE WHEN dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_canhbaodongtiencontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @tatTD BIT = CASE WHEN @ceo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_moiduancontroller') & 1 = 1 THEN 1 ELSE 0 END,
            @tatTC BIT = CASE WHEN @ceo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'chiphiduan_moiduancontroller') & 1 = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'ketoan_dinhmucchiphicontroller') & 1 = 1
                                   OR dbo.fn_HT_QuyenHieuLuc_Ma(@iUserName, 'duan_taichinhdayducontroller') & 1 = 1 THEN 1 ELSE 0 END;

    /* ---------------- KIEM_VIEC: dải cảnh báo khi tạo / sửa một việc thuộc dự án (sống, không dùng ảnh chụp) ---------------- */
    IF @iLenh = 'KIEM_VIEC'
    BEGIN
        IF @iDuAnId IS NULL OR @iDuAnId = '00000000-0000-0000-0000-000000000000' BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @cv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@j, '$.CongViecId') AS UNIQUEIDENTIFIER),
                @tu DATE = TRY_CAST(JSON_VALUE(@j, '$.TuNgay') AS DATE), @den DATE = TRY_CAST(JSON_VALUE(@j, '$.DenNgay') AS DATE),
                @gio DECIMAL(18, 2) = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.GioDuKien') AS DECIMAL(18, 2)), 0);
        DECLARE @tien BIT = CASE WHEN @iMucXem >= 1 THEN 1 ELSE 0 END;
        SELECT d.Id, d.MaDuAn, d.TenDuAn, ISNULL(d.TrangThaiDuAnId, 0) TT, CAST(d.ThoiGianBatDau AS DATE) BD, CAST(d.ThoiGianKetThuc AS DATE) KT INTO #d
        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND ISNULL(d.IsDeleted, 0) = 0;
        IF NOT EXISTS (SELECT 1 FROM #d) BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @tt INT, @bd DATE, @kt DATE; SELECT @tt = TT, @bd = BD, @kt = KT FROM #d;
        CREATE TABLE #k (Nhom VARCHAR(10), Ma VARCHAR(30), Muc VARCHAR(4), NoiDung NVARCHAR(500));

        -- dự án / hạn
        IF @tt = 6 INSERT #k VALUES ('TIENDO', 'DUAN_KETTHUC', 'VANG', N'Dự án đã ở trạng thái Kết thúc — kiểm tra lại dự án của việc.');
        ELSE IF @kt < @hn AND @tt NOT IN (3, 4)
            INSERT #k VALUES ('TIENDO', 'DUAN_QUAHAN', 'DO', CONCAT(N'Dự án đã quá hạn ', DATEDIFF(DAY, @kt, @hn), N' ngày (kết thúc ', CONVERT(VARCHAR(10), @kt, 103), N') — gia hạn hoặc xem lại kế hoạch.'));
        ELSE IF @den > @kt AND @tt NOT IN (3, 4)
            INSERT #k VALUES ('TIENDO', 'HAN_SAU_DUAN', 'VANG', CONCAT(N'Hạn việc ', CONVERT(VARCHAR(10), @den, 103), N' sau ngày kết thúc dự án ', CONVERT(VARCHAR(10), @kt, 103), N'.'));
        -- tiến độ so thời gian
        IF @tt NOT IN (3, 4, 6) AND @bd < @hn AND @kt >= @hn
        BEGIN
            DECLARE @td DECIMAL(9, 2) = (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(@iDuAnId)),
                    @daQua DECIMAL(9, 2) = DATEDIFF(DAY, @bd, @hn) * 100.0 / NULLIF(DATEDIFF(DAY, @bd, @kt), 0);
            DECLARE @nTre INT = ISNULL(TRY_CAST(JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_CANHBAO'), '$.NguongTre') AS INT), 20);
            IF @td IS NOT NULL AND @daQua - @td >= @nTre
                INSERT #k VALUES ('TIENDO', 'DUBAO_TRE', 'VANG', CONCAT(N'Dự án đã qua ', FORMAT(@daQua, '0'), N'% thời gian nhưng tiến độ mới ', FORMAT(@td, '0.#', 'vi-VN'), N'% — nguy cơ trễ hạn.'));
        END

        -- người được giao: tải việc trong khoảng việc + nghỉ phép (cùng quy tắc bảng tải việc)
        DECLARE @ng TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ng SELECT DISTINCT TOP 5 TRY_CAST(v.value AS UNIQUEIDENTIFIER) FROM OPENJSON(@j, '$.NguoiIds') v WHERE TRY_CAST(v.value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @ng)
        BEGIN
            DECLARE @wTu DATE = CASE WHEN @tu > @hn THEN @tu ELSE @hn END;
            DECLARE @wDen DATE = CASE WHEN @den >= @wTu THEN @den ELSE DATEADD(DAY, 6, @wTu) END;
            IF DATEDIFF(DAY, @wTu, @wDen) > 92 SET @wDen = DATEADD(DAY, 92, @wTu);   -- việc dài: xét 3 tháng đầu
            DECLARE @nl TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT TOP (DATEDIFF(DAY, @wTu, @wDen) + 1) ROW_NUMBER() OVER (ORDER BY (SELECT 0)) - 1 i FROM sys.all_objects)
            INSERT @nl SELECT DATEADD(DAY, i, @wTu) FROM n
            WHERE DATEDIFF(DAY, '19000101', DATEADD(DAY, i, @wTu)) % 7 < 5
              AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = DATEADD(DAY, i, @wTu) AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1);
            DECLARE @soNgay INT = (SELECT COUNT(*) FROM @nl);
            SELECT g.Id, ISNULL(NULLIF(t.Ten, N''), t.UserName) Ten,
                   NangLuc = @soNgay * 8.0 - ISNULL(nghi.Gio, 0), NgayNghi = ISNULL(nghi.SoNgay, 0),
                   Tai = ISNULL(tai.Gio, 0) + @gio, QuaHan = ISNULL(qh.SoViec, 0)
            INTO #ng
            FROM @ng g JOIN dbo.TAIKHOAN t ON t.Id = g.Id
            OUTER APPLY (SELECT SUM(z.Gio) Gio, COUNT(*) SoNgay FROM (
                            SELECT n.Ngay, MAX(CASE WHEN CAST(np.TuNgay AS DATE) = CAST(np.DenNgay AS DATE) AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) > 0
                                                         AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) < 8
                                                    THEN ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) ELSE 8 END) Gio
                            FROM dbo.NS_NGHIPHEP np JOIN @nl n ON n.Ngay >= CAST(np.TuNgay AS DATE) AND n.Ngay <= CAST(np.DenNgay AS DATE)
                            WHERE ISNULL(np.IsDeleted, 0) = 0 AND np.TrangThaiDuyetId = 2 AND np.UserId = g.Id GROUP BY n.Ngay) z) nghi
            OUTER APPLY (SELECT SUM(CASE WHEN ISNULL(v.GioCongDuKien, 0) > ISNULL(c.Gio, 0) THEN ISNULL(v.GioCongDuKien, 0) - ISNULL(c.Gio, 0) ELSE 0 END) Gio
                         FROM dbo.DUAN_QUANLYCONGVIEC v
                         OUTER APPLY (SELECT SUM(CAST(ISNULL(x.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, MAX(x.NgayTao) Lc FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x
                                      WHERE x.CongViecId = v.Id AND ISNULL(x.IsDeleted, 0) = 0) c
                         WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND (v.NguoiThucHienId = g.Id OR v.AssignTo = g.Id)
                           AND (@cv IS NULL OR v.Id <> @cv) AND CAST(v.DuKienDenNgay AS DATE) <= @wDen
                           AND (CASE WHEN c.Lc > ISNULL(v.NgaySua, v.NgayTao) THEN c.Lc ELSE ISNULL(v.NgaySua, v.NgayTao) END) >= DATEADD(DAY, -30, @hn)) tai
            OUTER APPLY (SELECT COUNT(*) SoViec FROM dbo.DUAN_QUANLYCONGVIEC v
                         WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND (v.NguoiThucHienId = g.Id OR v.AssignTo = g.Id)
                           AND CAST(v.DuKienDenNgay AS DATE) < @hn AND (@cv IS NULL OR v.Id <> @cv)) qh;
            INSERT #k SELECT 'TIENDO', 'NGUOI_NGHI', 'VANG',
                   CASE WHEN n.NangLuc <= 0 THEN CONCAT(n.Ten, N' nghỉ phép cả khoảng ', CONVERT(VARCHAR(5), @wTu, 103), N'–', CONVERT(VARCHAR(5), @wDen, 103), N'.')
                        ELSE CONCAT(n.Ten, N' có ', n.NgayNghi, N' ngày nghỉ phép trong khoảng việc.') END
            FROM #ng n WHERE n.NgayNghi > 0;
            INSERT #k SELECT 'TIENDO', 'NGUOI_QUATAI', CASE WHEN n.Tai > n.NangLuc THEN 'DO' ELSE 'VANG' END,
                   CONCAT(n.Ten, CASE WHEN n.Tai > n.NangLuc THEN N' đã kín lịch: ' ELSE N' gần kín lịch: ' END, FORMAT(n.Tai, '0.#', 'vi-VN'), N' giờ việc / ', FORMAT(n.NangLuc, '0.#', 'vi-VN'),
                          N' giờ làm (', CONVERT(VARCHAR(5), @wTu, 103), N'–', CONVERT(VARCHAR(5), @wDen, 103), N', tính cả việc này).')
            FROM #ng n WHERE n.NangLuc > 0 AND n.Tai >= n.NangLuc * 0.8 AND n.Tai > 0;
            INSERT #k SELECT 'TIENDO', 'NGUOI_QUAHAN', 'VANG', CONCAT(n.Ten, N' đang có ', n.QuaHan, N' việc quá hạn chưa trình.')
            FROM #ng n WHERE n.QuaHan >= 5;
        END

        -- chi phí / quỹ giờ / khoản treo của dự án (cùng nguồn Kế hoạch chi phí + 3 tab Tạm ứng)
        CREATE TABLE #kt1 (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), TuChoDuyet INT, TienTuChoDuyet DECIMAL(19, 0), TuChuaChi INT, TienTuChuaChi DECIMAL(19, 0),
                           TuChuaHoan INT, TienTuChuaHoan DECIMAL(19, 0), TuQuaHan INT, TtChoDuyet INT, TienTtChoDuyet DECIMAL(19, 0), DnChoDuyet INT, TienDnChoDuyet DECIMAL(19, 0),
                           DnChuaChi INT, TienDnChuaChi DECIMAL(19, 0), SoTreo INT, TienSapChi DECIMAL(19, 0), SoNgayQuaHan INT, TinhTrang VARCHAR(20),
                           KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, ConLai FLOAT);
        INSERT #kt1 EXEC dbo.sp_DUAN_KhoanTreo @iLenh = 'DS', @iDuAnId = @iDuAnId, @iMucXem = 2;
        DECLARE @ttKH VARCHAR(20), @kh DECIMAL(19, 0), @thuc DECIMAL(19, 0), @tl DECIMAL(9, 1), @tuQH INT, @sap DECIMAL(19, 0), @ngQH INT;
        SELECT TOP 1 @ttKH = TinhTrang, @kh = ISNULL(KeHoach, 0), @thuc = ISNULL(TongThucTe, 0), @tl = TyLeDung, @tuQH = ISNULL(TuQuaHan, 0), @sap = ISNULL(TienSapChi, 0), @ngQH = SoNgayQuaHan FROM #kt1;
        DECLARE @gioLam DECIMAL(18, 2), @noiBo BIT;
        SELECT @gioLam = GioDaLam, @noiBo = LaNoiBo FROM dbo.fn_DUAN_SucKhoe(@iDuAnId);
        DECLARE @quy DECIMAL(18, 1) = (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @kh) WHERE LaTong = 1);
        IF @quy > 0 AND @gioLam + @gio >= @quy * 0.8
            INSERT #k VALUES ('CHIPHI', 'QUY_GIO', CASE WHEN @gioLam + @gio > @quy THEN 'DO' ELSE 'VANG' END,
                   CONCAT(N'Quỹ giờ dự án: đã dùng ', FORMAT(@gioLam, '0.#', 'vi-VN'), CASE WHEN @gio > 0 THEN CONCAT(N' + ', FORMAT(@gio, '0.#', 'vi-VN'), N' giờ việc này') ELSE N'' END,
                          N' / ', FORMAT(@quy, '0.#', 'vi-VN'), N' giờ', CASE WHEN @gioLam + @gio > @quy THEN N' — vượt quỹ (ghi giờ sẽ hỏi lý do).' ELSE N'.' END));
        IF ISNULL(@noiBo, 0) = 0
        BEGIN
            IF @ttKH = 'VUOT'
                INSERT #k VALUES ('CHIPHI', 'KH_VUOT', 'DO', CASE WHEN @tien = 1 THEN CONCAT(N'Dự án đã vượt kế hoạch chi phí: ', FORMAT(@thuc / 1e6, 'N1', 'vi-VN'), N' / ', FORMAT(@kh / 1e6, 'N1', 'vi-VN'), N' tr.')
                                                              ELSE N'Dự án đã vượt kế hoạch chi phí.' END);
            ELSE IF @ttKH IN ('SAP_VUOT', 'SE_VUOT')
                INSERT #k VALUES ('CHIPHI', 'KH_SAPVUOT', 'VANG', CASE WHEN @ttKH = 'SE_VUOT' THEN N'Cộng các khoản tạm ứng / đề nghị đang chờ thì dự án sẽ vượt kế hoạch chi phí.'
                                                                    ELSE CONCAT(N'Dự án đã dùng ', FORMAT(@tl, '0.#', 'vi-VN'), N'% kế hoạch chi phí.') END);
            ELSE IF ISNULL(@ttKH, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH')
                INSERT #k VALUES ('CHIPHI', 'CHUA_DUTRU', 'VANG', N'Dự án chưa lập kế hoạch chi phí (dự trù) — giờ công / chi phí chưa có mốc so sánh.');
            IF @tuQH > 0
                INSERT #k VALUES ('CHIPHI', 'TU_QUAHAN', 'VANG', CONCAT(@tuQH, N' tạm ứng của dự án quá ', @ngQH, N' ngày chưa hoàn ứng.'));
        END
        -- 15/12 ưu tiên số 1: công nợ phải thu quá hạn của dự án (cùng điều kiện «Phải thu khách hàng») — mọi người làm dự án cùng đôn đốc
        DECLARE @thuN INT, @thuTien DECIMAL(19, 0), @thuLau INT;
        SELECT @thuN = COUNT(*), @thuTien = SUM(CAST(ISNULL(x.SoTien, 0) AS DECIMAL(19, 0))), @thuLau = MAX(DATEDIFF(DAY, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE), @hn))
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
          AND COALESCE(x.NgayDuKien, x.NgayNghiemThu) < @hn;
        IF @thuN > 0
            INSERT #k VALUES ('DONGTIEN', 'THU_QUAHAN', 'DO', CONCAT(N'Dự án có ', @thuN, N' đợt thu quá hạn', CASE WHEN @tien = 1 THEN CONCAT(N' (', FORMAT(@thuTien / 1e6, 'N1', 'vi-VN'), N' tr)') END,
                                                                   N', lâu nhất ', @thuLau, N' ngày — cùng đôn đốc khách hàng thanh toán / hoàn thiện hồ sơ nghiệm thu.'));
        SELECT (SELECT DuAnId = LOWER(CAST(d.Id AS VARCHAR(36))), d.MaDuAn, d.TenDuAn,
                       Muc = CASE WHEN EXISTS (SELECT 1 FROM #k WHERE Muc = 'DO') THEN 'DO' WHEN EXISTS (SELECT 1 FROM #k) THEN 'VANG' ELSE 'XANH' END,
                       CoAi = CAST(CASE WHEN @qTD | @qCP | @qDT = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@iDuAnId, @hn) q WHERE q.UserId = @tk AND q.ChiDoiTac = 0) THEN 1 ELSE 0 END AS BIT),
                       XemCanhBao = CAST(@qTD | @qCP | @qDT AS BIT),
                       Co = (SELECT k.Nhom, k.Ma, k.Muc, k.NoiDung FROM #k k ORDER BY CASE WHEN k.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, CASE k.Muc WHEN 'DO' THEN 0 ELSE 1 END, k.Nhom DESC FOR JSON PATH)
                FROM #d d FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------- ảnh chụp dùng chung cho DS / TINH / AI ---------------- */
    DECLARE @rls NVARCHAR(64) = CAST(SESSION_CONTEXT(N'UserId') AS NVARCHAR(64)), @lan UNIQUEIDENTIFIER, @lanLuc DATETIME;
    SELECT TOP 1 @lan = LanId, @lanLuc = NgayTinh FROM dbo.DUAN_CANHBAO_LAN
    WHERE Ngay = @hn AND (NguoiRls IS NULL OR NguoiRls = @rls) ORDER BY NgayTinh DESC;

    IF @iLenh IN ('DS', 'TINH')
    BEGIN
        IF @qTD | @qCP | @qDT = 0
        BEGIN
            SELECT (SELECT Quyen = 0, Ds = JSON_QUERY('[]') FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN;
        END
        IF @lan IS NULL OR (@iLenh = 'TINH' AND @lanLuc < DATEADD(MINUTE, -10, GETDATE()))
            EXEC dbo.sp_DUAN_CanhBao_Tinh @iNguoi = @iUserName, @oLanId = @lan OUTPUT;
        SELECT @lanLuc = NgayTinh FROM dbo.DUAN_CANHBAO_LAN WHERE LanId = @lan;

        -- dự án trong phạm vi (DUAN_QUANLYDUAN đã lọc theo đơn vị — RLS)
        SELECT DISTINCT c.DuAnId INTO #da FROM dbo.DUAN_CANHBAO c JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId WHERE c.LanId = @lan;
        SELECT a.DuAnId,
               Minh = CAST(CASE WHEN d.NguoiChuTriId = @tk OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(a.DuAnId, @hn) q WHERE q.UserId = @tk AND q.ChiDoiTac = 0) THEN 1 ELSE 0 END AS BIT)
        INTO #pv FROM #da a JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = a.DuAnId;

        SELECT (SELECT Quyen = 1, Lan = CONVERT(VARCHAR(16), @lanLuc, 120), TienDo = @qTD, ChiPhi = @qCP, DongTien = @qDT,
                       PhamViTienDo = CASE WHEN @tatTD = 1 THEN 'TAT' ELSE 'MINH' END, PhamViTaiChinh = CASE WHEN @tatTC = 1 THEN 'TAT' ELSE 'MINH' END,
                       Ds = (SELECT DuAnId = LOWER(CAST(c.DuAnId AS VARCHAR(36))), d.MaDuAn, d.TenDuAn, ChuTri = ISNULL(NULLIF(t.Ten, N''), t.UserName),
                                    c.Nhom, c.Ma, c.Muc, c.NoiDung, c.SoTien, c.Url
                             FROM dbo.DUAN_CANHBAO c
                             JOIN #pv p ON p.DuAnId = c.DuAnId
                             JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                             LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiChuTriId
                             WHERE c.LanId = @lan
                               AND ((c.Nhom = 'TIENDO' AND @qTD = 1 AND (@tatTD = 1 OR p.Minh = 1))
                                 OR (c.Nhom = 'CHIPHI' AND @qCP = 1 AND (@tatTC = 1 OR p.Minh = 1))
                                 OR (c.Nhom = 'DONGTIEN' AND @qDT = 1 AND (@tatTC = 1 OR p.Minh = 1)))
                             ORDER BY CASE WHEN c.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, CASE c.Muc WHEN 'DO' THEN 0 ELSE 1 END, d.MaDuAn, c.Nhom DESC
                             FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------------- AI: dữ liệu gửi đi (đã tổng hợp, không tên người) + đoạn đã hỏi hôm nay ---------------- */
    IF @iLenh IN ('AI_DULIEU', 'AI_LUU')
    BEGIN
        IF @iDuAnId IS NULL THROW 53501, N'Chọn một dự án.', 1;
        DECLARE @minh BIT = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @iDuAnId AND d.NguoiChuTriId = @tk)
                                         OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_NguoiThamQuyen(@iDuAnId, @hn) q WHERE q.UserId = @tk AND q.ChiDoiTac = 0) THEN 1 ELSE 0 END AS BIT);
        IF @minh = 0 AND NOT ((@qTD = 1 AND @tatTD = 1) OR ((@qCP | @qDT) = 1 AND @tatTC = 1))
            THROW 53502, N'Chỉ người có chức năng «Cảnh báo dự án» hoặc người có thẩm quyền dự án được hỏi AI diễn giải.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId) THROW 53503, N'Không tìm thấy dự án (hoặc khác đơn vị).', 1;
        DECLARE @coTien BIT = CASE WHEN @iMucXem >= 1 OR (@qCP | @qDT) = 1 THEN 1 ELSE 0 END;
        IF @iLenh = 'AI_LUU'
        BEGIN
            DECLARE @nd NVARCHAR(MAX) = JSON_VALUE(@j, '$.NoiDung');
            IF ISNULL(@nd, N'') = N'' THROW 53504, N'Chưa có nội dung.', 1;
            MERGE dbo.DUAN_CANHBAO_AI AS t
            USING (SELECT @iDuAnId DuAnId, @hn Ngay, @coTien CoTien) s ON t.DuAnId = s.DuAnId AND t.Ngay = s.Ngay AND t.CoTien = s.CoTien
            WHEN MATCHED THEN UPDATE SET NoiDung = @nd, Ai = LEFT(JSON_VALUE(@j, '$.Ai'), 20), NguoiHoi = @iUserName, NgayTao = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, CoTien, NoiDung, Ai, NguoiHoi, NgayTao) VALUES (s.DuAnId, s.Ngay, s.CoTien, @nd, LEFT(JSON_VALUE(@j, '$.Ai'), 20), @iUserName, GETDATE());
            SELECT (SELECT Ok = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END
        IF @lan IS NULL EXEC dbo.sp_DUAN_CanhBao_Tinh @iNguoi = @iUserName, @oLanId = @lan OUTPUT;
        SELECT (SELECT DuAnId = LOWER(CAST(d.Id AS VARCHAR(36))), d.MaDuAn, d.TenDuAn, CoTien = @coTien,
                       TrangThai = tt.TenGoi, BatDau = CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23), KetThuc = CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23),
                       HomNay = CONVERT(VARCHAR(10), @hn, 23),
                       Co = (SELECT c.Nhom, c.Ma, c.Muc, c.NoiDung FROM dbo.DUAN_CANHBAO c
                             WHERE c.LanId = @lan AND c.DuAnId = d.Id AND (c.Nhom = 'TIENDO' OR @coTien = 1)
                             ORDER BY CASE WHEN c.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, CASE c.Muc WHEN 'DO' THEN 0 ELSE 1 END FOR JSON PATH),
                       DaHoi = (SELECT a.NoiDung, a.Ai, NgayTao = CONVERT(VARCHAR(16), a.NgayTao, 120) FROM dbo.DUAN_CANHBAO_AI a
                                WHERE a.DuAnId = d.Id AND a.Ngay = @hn AND a.CoTien = @coTien FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
                FROM dbo.DUAN_QUANLYDUAN d
                LEFT JOIN dbo.SYS_QUANLYDUAN_TRANGTHAI tt ON tt.Id = d.TrangThaiDuAnId
                WHERE d.Id = @iDuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 53509, N'Lệnh không hợp lệ.', 1;
END
GO

/* ===================================================== 3) BẢN TIN HẰNG NGÀY (job NhacVanHanh) ===================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_CanhBao_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE()), @hn DATE = CAST(ISNULL(@iBayGio, GETDATE()) AS DATE);
    DECLARE @cfg NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'DUAN_CANHBAO');
    IF ISJSON(@cfg) = 0 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS INT), 1) = 0 RETURN;
    IF DATEPART(HOUR, @bg) < ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.GioGui') AS INT), 8) RETURN;
    IF DATEDIFF(DAY, '19000101', @hn) % 7 >= 5 RETURN;   -- Thứ Bảy / Chủ nhật
    IF EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @hn AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1) RETURN;
    IF EXISTS (SELECT 1 FROM dbo.DUAN_CANHBAO_LAN WHERE Ngay = @hn AND DaGui = 1) RETURN;

    DECLARE @truoc UNIQUEIDENTIFIER = (SELECT TOP 1 LanId FROM dbo.DUAN_CANHBAO_LAN WHERE DaGui = 1 AND Ngay < @hn ORDER BY NgayTinh DESC);
    DECLARE @lan UNIQUEIDENTIFIER;
    EXEC dbo.sp_DUAN_CanhBao_Tinh @iNguoi = N'he-thong:canhbao-duan', @oLanId = @lan OUTPUT;
    DECLARE @thuHai BIT = CASE WHEN DATEDIFF(DAY, '19000101', @hn) % 7 = 0 THEN 1 ELSE 0 END, @d8 CHAR(8) = CONVERT(CHAR(8), @hn, 112);

    -- người nhận theo chức năng (chỉ Xem), bỏ admin; phạm vi «mọi dự án» theo chức năng phạm vi rộng sẵn có
    SELECT q.TaiKhoanId UserId, q.UserName,
           Nhom = CASE q.ControllerName WHEN 'duan_canhbaotiendocontroller' THEN 'TIENDO' WHEN 'duan_canhbaochiphicontroller' THEN 'CHIPHI' ELSE 'DONGTIEN' END
    INTO #nn
    FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q
    JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
    WHERE q.ControllerName IN ('duan_canhbaotiendocontroller', 'duan_canhbaochiphicontroller', 'duan_canhbaodongtiencontroller') AND q.Ma & 1 = 1
      AND LOWER(q.UserName) <> 'admin';
    SELECT DISTINCT n.UserId,
           TatTD = CAST(CASE WHEN dbo.fn_HT_LaCeoDonVi(n.UserName) = 1 OR EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenHieuLuc_Bang(n.UserName) b WHERE b.ControllerName = 'duan_moiduancontroller' AND b.Ma & 1 = 1) THEN 1 ELSE 0 END AS BIT),
           TatTC = CAST(CASE WHEN dbo.fn_HT_LaCeoDonVi(n.UserName) = 1 OR EXISTS (SELECT 1 FROM dbo.fn_HT_QuyenHieuLuc_Bang(n.UserName) b WHERE b.Ma & 1 = 1
                                    AND b.ControllerName IN ('chiphiduan_moiduancontroller', 'ketoan_dinhmucchiphicontroller', 'duan_taichinhdayducontroller')) THEN 1 ELSE 0 END AS BIT)
    INTO #pvn FROM #nn n;
    -- người có thẩm quyền từng dự án có cờ
    SELECT DISTINCT c.DuAnId, q.UserId INTO #tq
    FROM (SELECT DISTINCT DuAnId FROM dbo.DUAN_CANHBAO WHERE LanId = @lan) c
    CROSS APPLY (SELECT q.UserId FROM dbo.fn_DUAN_NguoiThamQuyen(c.DuAnId, @hn) q WHERE q.ChiDoiTac = 0
                 UNION SELECT d.NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = c.DuAnId AND d.NguoiChuTriId IS NOT NULL) q;

    SELECT n.UserId, n.Nhom, c.DuAnId, d.MaDuAn, c.Ma, c.Muc, c.NoiDung,
           Moi = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CANHBAO o WHERE o.LanId = @truoc AND o.DuAnId = c.DuAnId AND o.Ma = c.Ma AND (o.Muc = c.Muc OR o.Muc = 'DO'))
                           THEN 0 ELSE 1 END AS BIT)
    INTO #g
    FROM #nn n JOIN #pvn p ON p.UserId = n.UserId
    JOIN dbo.DUAN_CANHBAO c ON c.LanId = @lan AND c.Nhom = n.Nhom
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
    WHERE (n.Nhom = 'TIENDO' AND p.TatTD = 1) OR (n.Nhom <> 'TIENDO' AND p.TatTC = 1)
       OR EXISTS (SELECT 1 FROM #tq t WHERE t.DuAnId = c.DuAnId AND t.UserId = n.UserId);

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
    ;WITH s AS (SELECT UserId, Nhom, SUM(CASE WHEN Muc = 'DO' THEN 1 ELSE 0 END) SoDo, SUM(CASE WHEN Muc = 'VANG' THEN 1 ELSE 0 END) SoVang,
                       SUM(CAST(Moi AS INT)) SoMoi, COUNT(DISTINCT DuAnId) SoDuAn FROM #g GROUP BY UserId, Nhom)
    INSERT #NhacGui
    SELECT s.UserId,
           CONCAT(N'Cảnh báo dự án · ', CASE s.Nhom WHEN 'TIENDO' THEN N'Tiến độ' WHEN 'CHIPHI' THEN N'Chi phí' ELSE N'Dòng tiền' END, N': ',
                  s.SoDuAn, N' dự án', CASE WHEN s.SoDo > 0 THEN CONCAT(N' · ', s.SoDo, N' đỏ') END, CASE WHEN s.SoVang > 0 THEN CONCAT(N' · ', s.SoVang, N' vàng') END,
                  CASE WHEN s.SoMoi > 0 THEN CONCAT(N' (', s.SoMoi, N' mới)') END),
           LEFT(CONCAT((SELECT STRING_AGG(CAST(CONCAT(CASE WHEN z.Moi = 1 THEN N'[mới] ' END, ISNULL(z.MaDuAn, N'?'), N': ', z.NoiDung) AS NVARCHAR(MAX)), N'; ')
                         WITHIN GROUP (ORDER BY CASE WHEN z.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, z.Moi DESC, CASE z.Muc WHEN 'DO' THEN 0 ELSE 1 END, z.MaDuAn)
                        FROM (SELECT TOP 6 * FROM #g g WHERE g.UserId = s.UserId AND g.Nhom = s.Nhom ORDER BY CASE WHEN g.Ma IN ('THU_QUAHAN', 'THU_CHUAKHAI', 'THU_KHONGNGAY', 'VIEC_QUAHAN', 'DUAN_QUAHAN') THEN 0 ELSE 1 END, g.Moi DESC, CASE g.Muc WHEN 'DO' THEN 0 ELSE 1 END, g.MaDuAn) z),
                       CASE WHEN s.SoDo + s.SoVang > 6 THEN CONCAT(N'; … và ', s.SoDo + s.SoVang - 6, N' mục khác') END), 2900),
           N'/XuLyCongViec/Index?sbcbda=' + LOWER(s.Nhom),
           CASE WHEN s.SoDo > 0 THEN 'bad' ELSE 'warn' END,
           CONCAT('CBDA|', s.Nhom, '|', @d8)
    FROM s WHERE s.SoMoi > 0 OR @thuHai = 1;

    DECLARE @kq TABLE (SoChuong INT);
    IF EXISTS (SELECT 1 FROM #NhacGui) INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'canhbao-duan', @iLoaiNhac = N'NHAC';
    UPDATE dbo.DUAN_CANHBAO_LAN SET DaGui = 1, SoChuong = ISNULL((SELECT TOP 1 SoChuong FROM @kq), 0) WHERE LanId = @lan;
END
GO

/* ===================================================== 4) CHỨC NĂNG + QUYỀN MẶC ĐỊNH (admin chỉnh ở /VaiTro) ===================================================== */
SET XACT_ABORT ON;
BEGIN TRAN;
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_canhbaotiendocontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT TOP 1 'duan_canhbaotiendocontroller', 'duan', 'canhbaotiendo', N'Cảnh báo dự án · Tiến độ (nhận bản tin + xem)', g.NhomQuyenId, 90, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'quanlyduancontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_canhbaochiphicontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT TOP 1 'duan_canhbaochiphicontroller', 'duan', 'canhbaochiphi', N'Cảnh báo dự án · Chi phí – Kế toán (nhận bản tin + xem)', g.NhomQuyenId, 91, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'ketoan_dinhmucchiphicontroller';
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_MENU WHERE ControllerName = 'duan_canhbaodongtiencontroller')
    INSERT dbo.SYS_MENU (ControllerName, Controller, Action, TenGoi, NhomQuyenId, Sort, CoXem, CoThem, CoCapNhat, CoXoa, CoDuyet, CoThongKe, IsActived, IsShowMenu)
    SELECT TOP 1 'duan_canhbaodongtiencontroller', 'duan', 'canhbaodongtien', N'Cảnh báo dự án · Dòng tiền – Tài chính (nhận bản tin + xem)', g.NhomQuyenId, 92, 1, 0, 0, 0, 0, 0, 1, 0
    FROM dbo.SYS_MENU g WHERE g.ControllerName = 'ketoan_dinhmucchiphicontroller';
DECLARE @soCn INT = (SELECT COUNT(*) FROM dbo.SYS_MENU WHERE ControllerName IN ('duan_canhbaotiendocontroller', 'duan_canhbaochiphicontroller', 'duan_canhbaodongtiencontroller'));
PRINT N'Chức năng: ' + CAST(@soCn AS NVARCHAR(10));

INSERT dbo.PHANQUYEN (Id, VaiTroId, ControllerName, IsXem, IsThem, IsCapNhat, IsXoa, IsDuyet, IsThongKe)
SELECT NEWID(), v.Id, m.Ma, 1, 0, 0, 0, 0, 0
FROM dbo.VAITRO v
CROSS JOIN (VALUES ('duan_canhbaotiendocontroller', 1), ('duan_canhbaochiphicontroller', 2), ('duan_canhbaodongtiencontroller', 2)) m (Ma, Loai)
WHERE ISNULL(v.IsDeleted, 0) = 0
  AND ( v.Ma IN ('BAN_GIAM_DOC', 'ADMIN_TOANQUYEN') OR v.TenGoi = N'Điều hành (CEO)'
        OR (m.Loai = 1 AND (v.Ma = 'QUAN_LY_DU_AN' OR v.TenGoi = N'Nhóm · Dự án – Thực hiện'))
        OR (m.Loai = 2 AND v.Ma = 'KE_TOAN') )
  AND EXISTS (SELECT 1 FROM dbo.SYS_MENU s WHERE s.ControllerName = m.Ma)
  AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN x WHERE x.VaiTroId = v.Id AND x.ControllerName = m.Ma);
PRINT N'Cấp quyền vai trò: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO

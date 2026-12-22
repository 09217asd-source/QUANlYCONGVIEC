/* =====================================================================================================================
   TUÂN THỦ CHẤM CÔNG DỰ ÁN CỦA NGƯỜI QUẢN LÝ — ĐỢT 0 (công bằng) + ĐỢT 1 (thẻ điểm · xếp hạng · huy hiệu · ghi nhận) (12/12/2026)
   Tư vấn: DOCUMENTS/ChamCong/TuVan_NhacNho_DongVien_QuanLyChamCong_12-12.md — chủ dự án 12/12 chọn «Đợt 0 + Đợt 1».
   Cần chạy SAU thieu_cc_duan_tru_diem_11-12.sql + thieu_cc_duan_nhac_11-12.sql. Chạy được nhiều lần (CREATE OR ALTER / IF NOT EXISTS).

   MỌI THAM SỐ một khoá HT_CAUHINH_CHUNG 'CC_DUAN_TUANTHU' (sửa ở Hệ thống › Cấu hình chung, lịch sử HT_CAUHINH_CHUNG_LS):
     {"Bat":true,"TinhTuNgayGiao":true,"NgayAnHan":3,"ChiTruPhuTrachChinh":true,"HanNgay":1,"GioDuyetTuKhai":24,"NgayXuLySaiSot":3,
      "TrongSo":{"DuNgay":40,"DungHan":30,"TuKhai":15,"SaiSot":15},"Nguong":{"Tot":95,"Dat":85,"Kem":50},
      "CongKhai":{"Bat":true,"Top":5,"HienDuoiNguong":"quanly","ChaoTuan":true},"HuyHieu":{"ChuoiNgay":10,"TienBo":20}}

   ĐỢT 0 — ĐỔI HÀNH VI trừ điểm THIEU_CC_DUAN (chủ dự án duyệt 12/12):
   - TinhTuNgayGiao: không tính ngày trước khi được giao quản lý chấm công (CL_CHAMNHANH_QUANLY.HieuLucTu / NgayCap) + NgayAnHan ngày ân hạn
     (ân hạn không áp cho người nhận uỷ quyền). Trước đây tính từ mốc dự án / 01/01/2026 → trừ hồi tố.
   - ChiTruPhuTrachChinh: mỗi dự án MỘT người «phụ trách chính» (CL_DUAN_CC_CHINH; chưa chọn → người được giao sớm nhất, không phải người nhận
     uỷ quyền). Ngày thiếu chỉ tính người chính; người khác (dự phòng) chỉ chịu ở ngày người chính uỷ quyền cho họ. Trước đây trừ đều mọi người.
   - Cả hai tắt (false) → về đúng cách tính 11/12.
   - fn_CL_ThieuCCDuAn_TrachNhiem: ngày trách nhiệm (người × dự án × ngày) + lúc chấm đầu tiên + hạn chấm → nguồn chung cho trừ điểm và thẻ điểm.
     fn_CL_ThieuCCDuAn_Ngay giữ tên / cột cũ = ngày trách nhiệm chưa có chấm công → sp_DIEMTHANG_Tinh, chuông nhắc, tcda-* tự theo cách mới.
   - Sai sót mới NGAY_TUONGLAI (ngày chấm công sau hôm nay) — tệp riêng tuanthu_quanly_chamcong_saisot_12-12_sinh.py (vá định nghĩa sống).

   ĐỢT 1 — THẺ ĐIỂM (chỉ thêm, không đổi điểm tháng):
   - fn_CL_TuanThuCC(@Tu,@Den): mỗi người × dự án: ngày trách nhiệm đã qua hạn / có chấm / chấm ĐÚNG HẠN (lúc nhập đầu tiên trước hết ngày làm
     việc thứ HanNgay sau ngày đó — nhập bù / import trễ vẫn «có» nhưng không «đúng hạn»), tự khai duyệt trong GioDuyetTuKhai giờ, sai sót xử lý
     trong NgayXuLySaiSot ngày. fn_CL_TuanThuCC_XepHang: chỉ số 0–100 theo TrongSo (thành phần không có dữ liệu bỏ khỏi mẫu số), xếp loại theo Nguong.
     fn_CL_TuanThuCC_Chuoi: chuỗi ngày liên tiếp mọi dự án mình phụ trách đều chấm đúng hạn.
   - sp_CL_ThieuCCDuAn: tcda-tt-ds {Ky: tuan|thang, Ngay} bảng xếp hạng + huy hiệu (MAUMUC ≥ Tot · CHUOI ≥ ChuoiNgay · SACH không sai sót quá hạn
     · TIENBO +TienBo điểm so kỳ trước). Công khai: Top N đạt ngưỡng + 3 người tiến bộ nhất cho mọi người đăng nhập; đủ danh sách (cả dưới ngưỡng)
     chỉ ceo / người xem hết / chính mình / cấp trên (HienDuoiNguong 'tatca' → mọi người). tcda-chinh-luu {DuAnId, TaiKhoanId | Xoa, LyDo} chọn
     phụ trách chính (ceo, chủ trì, người chính hiện tại, cấp trên) — lịch sử CL_DUAN_MOC_CHAMCONG_LS Loai 'CHINH'. tcda-tt-ls lịch sử cấu hình.
     tcda-co: công khai bật → mọi người thấy tab. tcda-moc-ds thêm LaChinh / ChinhDaChon / NgayGiao / LaUyQuyen / ChinhSuaDuoc.
   - sp_CL_TuanThuCC_ChaoTuan: ngày làm việc đầu tuần sau 8:00 — một chuông «ghi nhận tuần qua» (mẫu mực + tiến bộ) cho người quản lý chấm công,
     cấp trên trực tiếp của họ và ceo; chống trùng Khoa 'TTCC|<thứ Hai>'. Gọi từ NhacVanHanh.cs (chờ deploy BE). Tắt CongKhai.ChaoTuan.
   - sp_HT_CauHinhChung_Luu: ghi lịch sử HT_CAUHINH_CHUNG_LS cho khoá CC_DUAN_TUANTHU (như BAN_GIAMDOC).

   Sao lưu trước khi chạy: _saoluu_tuanthu_<DB>_truoc_12-12.sql (định nghĩa sống 7 đối tượng; DEV = PROD md5 lúc 12/12).
   Phục hồi: chạy tệp sao lưu (fn/SP cũ) — hoặc chỉ cần đặt "TinhTuNgayGiao":false,"ChiTruPhuTrachChinh":false để về cách trừ 11/12.
   Trạng thái: DEV + PROD ✓ 12/12 — xem dòng cuối tệp.
   ===================================================================================================================== */
GO
IF OBJECT_ID('dbo.CL_DUAN_CC_CHINH') IS NULL
CREATE TABLE dbo.CL_DUAN_CC_CHINH (
    DuAnId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_CL_DUAN_CC_CHINH PRIMARY KEY,
    TaiKhoanId UNIQUEIDENTIFIER NOT NULL,
    NguoiSua NVARCHAR(100) NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE());
GO
IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
    CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_DUAN_TUANTHU')
BEGIN
    DECLARE @gt NVARCHAR(MAX) = N'{"Bat":true,"TinhTuNgayGiao":true,"NgayAnHan":3,"ChiTruPhuTrachChinh":true,"HanNgay":1,"GioDuyetTuKhai":24,"NgayXuLySaiSot":3,"TrongSo":{"DuNgay":40,"DungHan":30,"TuKhai":15,"SaiSot":15},"Nguong":{"Tot":95,"Dat":85,"Kem":50},"CongKhai":{"Bat":true,"Top":5,"HienDuoiNguong":"quanly","ChaoTuan":true},"HuyHieu":{"ChuoiNgay":10,"TienBo":20}}';
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CC_DUAN_TUANTHU', @gt, N'Tuân thủ chấm công dự án của người quản lý: tính từ ngày được giao, phụ trách chính, thẻ điểm, xếp hạng, huy hiệu, ghi nhận tuần (tuanthu_quanly_chamcong_12-12.sql)', 'claude:tuanthu-1212', GETDATE());
    INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua) VALUES ('CC_DUAN_TUANTHU', NULL, @gt, 'claude:tuanthu-1212');
END
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_TuanThuCC_CauHinh ()
RETURNS TABLE AS RETURN
/* Tham số khoá CC_DUAN_TUANTHU, thiếu → mặc định. */
    SELECT ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Bat') AS bit), 1) AS Bat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TinhTuNgayGiao') AS bit), 1) AS TinhTuNgayGiao,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NgayAnHan') AS int), 3) AS NgayAnHan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.ChiTruPhuTrachChinh') AS bit), 1) AS ChiTruPhuTrachChinh,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.HanNgay') AS int), 1) AS HanNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.GioDuyetTuKhai') AS int), 24) AS GioDuyetTuKhai,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.NgayXuLySaiSot') AS int), 3) AS NgayXuLySaiSot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.DuNgay') AS decimal(9,2)), 40) AS WDuNgay,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.DungHan') AS decimal(9,2)), 30) AS WDungHan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.TuKhai') AS decimal(9,2)), 15) AS WTuKhai,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.TrongSo.SaiSot') AS decimal(9,2)), 15) AS WSaiSot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.Tot') AS int), 95) AS NguongTot,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.Dat') AS int), 85) AS NguongDat,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.Nguong.Kem') AS int), 50) AS NguongKem,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CongKhai.Bat') AS bit), 1) AS CongKhai,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CongKhai.Top') AS int), 5) AS CongKhaiTop,
           ISNULL(NULLIF(JSON_VALUE(x.j, '$.CongKhai.HienDuoiNguong'), ''), 'quanly') AS HienDuoiNguong,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.CongKhai.ChaoTuan') AS bit), 1) AS ChaoTuan,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.HuyHieu.ChuoiNgay') AS int), 10) AS HuyHieuChuoi,
           ISNULL(TRY_CAST(JSON_VALUE(x.j, '$.HuyHieu.TienBo') AS int), 20) AS HuyHieuTienBo
    FROM (SELECT (SELECT TOP (1) CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri END FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_DUAN_TUANTHU') AS j) x;
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_QuanLy ()
RETURNS TABLE AS RETURN
/* Người quản lý chấm công dự án (có tài khoản) được phân công thật — bỏ quyền hệ thống tự cấp (chủ trì / điều phối) và ceo / admin.
   12/12: + NgayGiao (ngày được giao sớm nhất = HieuLucTu / NgayCap), LaUyQuyen (chỉ có dòng nhận uỷ quyền), LaChinh (phụ trách chính:
   CL_DUAN_CC_CHINH nếu đã chọn, không thì người được giao sớm nhất không phải nhận uỷ quyền), ChinhDaChon. */
    WITH g AS (
        SELECT q.DuAnId, a.Id AS TaiKhoanId, a.UserName,
               CASE WHEN COUNT(*) > COUNT(q.HieuLucTu) THEN NULL ELSE MIN(q.HieuLucTu) END AS HieuLucTu,
               CASE WHEN COUNT(*) > COUNT(q.HetHan) THEN NULL ELSE MAX(q.HetHan) END AS HetHan,
               MIN(COALESCE(CAST(q.HieuLucTu AS date), CAST(q.NgayCap AS date), CAST('20260101' AS date))) AS NgayGiao,
               MIN(CASE WHEN q.UyQuyenTuId IS NULL THEN 0 ELSE 1 END) AS LaUyQuyen
        FROM dbo.CL_CHAMNHANH_QUANLY q
        JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
        WHERE q.TrangThai = 1 AND (q.Quyen & 2) <> 0 AND ISNULL(q.NguoiCap, N'') NOT LIKE N'he-thong:%'
        GROUP BY q.DuAnId, a.Id, a.UserName),
    r AS (
        SELECT g.*, CAST(CASE WHEN c.TaiKhoanId = g.TaiKhoanId THEN 1 ELSE 0 END AS bit) AS ChinhDaChon,
               ROW_NUMBER() OVER (PARTITION BY g.DuAnId ORDER BY CASE WHEN c.TaiKhoanId = g.TaiKhoanId THEN 0 ELSE 1 END, g.LaUyQuyen, g.NgayGiao, g.UserName) AS Rn
        FROM g LEFT JOIN dbo.CL_DUAN_CC_CHINH c ON c.DuAnId = g.DuAnId)
    SELECT r.DuAnId, r.TaiKhoanId, r.HieuLucTu, r.HetHan, r.NgayGiao, CAST(r.LaUyQuyen AS bit) AS LaUyQuyen,
           CAST(CASE WHEN r.Rn = 1 AND (r.LaUyQuyen = 0 OR r.ChinhDaChon = 1) THEN 1 ELSE 0 END AS bit) AS LaChinh, r.ChinhDaChon
    FROM r;
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_TrachNhiem (@iTu date, @iDen date)
RETURNS @kq TABLE (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Ngay date, DungMocDA bit, LaChinh bit, LucCham datetime NULL, HanCham datetime NULL,
                   PRIMARY KEY (TaiKhoanId, DuAnId, Ngay))
AS
/* 12/12: ngày TRÁCH NHIỆM chấm công dự án của từng người quản lý (T2–T6, bỏ lễ $.thieuChamCong.ngayLe, từ $.thieuCCDuAn.tuNgay, tới hôm qua,
   trong mốc người × dự án / mốc dự án, từ ngày được giao + ân hạn khi TinhTuNgayGiao, bỏ ngày nghỉ dự án, bỏ ngày đã uỷ quyền cho người khác,
   chỉ người phụ trách chính (+ người nhận uỷ quyền của người chính) khi ChiTruPhuTrachChinh) — dự án có người lao động.
   LucCham = lúc nhập đầu tiên của ngày đó (bảng công NgayTao / điểm danh NgayCham / chấm nhanh NgayTao); NULL = chưa có chấm công.
   HanCham = hết ngày làm việc thứ HanNgay sau ngày đó (chấm trước hạn = đúng hạn). */
BEGIN
    DECLARE @tuNgay date, @js nvarchar(max), @tinhGiao bit, @chiChinh bit, @anHan int, @han int;
    SELECT @tuNgay = TuNgay, @js = ThamSoJson FROM dbo.fn_CL_ThieuCCDuAn_MucTru(@iDen);
    SELECT @tinhGiao = TinhTuNgayGiao, @chiChinh = ChiTruPhuTrachChinh, @anHan = NgayAnHan, @han = HanNgay FROM dbo.fn_CL_TuanThuCC_CauHinh();
    SET @tuNgay = ISNULL(@tuNgay, '2026-01-01');
    DECLARE @Tu date = CASE WHEN @iTu > @tuNgay THEN @iTu ELSE @tuNgay END;
    DECLARE @homQua date = DATEADD(DAY, -1, CAST(GETDATE() AS date));
    DECLARE @Den date = CASE WHEN @iDen < @homQua THEN @iDen ELSE @homQua END;
    IF @Den < @Tu RETURN;
    DECLARE @le TABLE (Ngay date PRIMARY KEY);
    INSERT @le SELECT DISTINCT TRY_CONVERT(date, value) FROM OPENJSON(CASE WHEN ISJSON(@js) = 1 THEN JSON_QUERY(@js, '$.thieuChamCong.ngayLe') END)
    WHERE TRY_CONVERT(date, value) IS NOT NULL;
    DECLARE @ng TABLE (Ngay date PRIMARY KEY, Rn int);
    WITH d10 AS (SELECT n FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) v(n)),
    so AS (SELECT a.n + 10 * b.n + 100 * c.n AS i FROM d10 a CROSS JOIN d10 b CROSS JOIN d10 c)   -- 0..999
    INSERT @ng SELECT x.Ngay, ROW_NUMBER() OVER (ORDER BY x.Ngay)
    FROM (SELECT DATEADD(DAY, so.i, @Tu) AS Ngay FROM so
          WHERE DATEADD(DAY, so.i, @Tu) <= DATEADD(DAY, 40, @Den)                       -- thêm 40 ngày để tìm hạn chấm
            AND DATEDIFF(DAY, '19000101', DATEADD(DAY, so.i, @Tu)) % 7 < 5               -- 01/01/1900 là thứ Hai → T2–T6
            AND NOT EXISTS (SELECT 1 FROM @le l WHERE l.Ngay = DATEADD(DAY, so.i, @Tu))) x;

    DECLARE @m TABLE (DuAnId uniqueidentifier, TaiKhoanId uniqueidentifier, BD date, KT date, HieuLucTu date, HetHan date,
                      DungMocDA bit, LaChinh bit, LaUyQuyen bit, PRIMARY KEY (DuAnId, TaiKhoanId));
    INSERT @m
    SELECT ql.DuAnId, ql.TaiKhoanId,
           CASE WHEN COALESCE(mc.BatDau, CAST(d.ThoiGianBatDau AS date)) IS NULL THEN NULL
                WHEN @tinhGiao = 1 AND ql.LaUyQuyen = 0 AND DATEADD(DAY, @anHan, ql.NgayGiao) > COALESCE(mc.BatDau, CAST(d.ThoiGianBatDau AS date)) THEN DATEADD(DAY, @anHan, ql.NgayGiao)
                WHEN @tinhGiao = 1 AND ql.NgayGiao > COALESCE(mc.BatDau, CAST(d.ThoiGianBatDau AS date)) THEN ql.NgayGiao
                ELSE COALESCE(mc.BatDau, CAST(d.ThoiGianBatDau AS date)) END,
           COALESCE(mc.KetThuc, CAST(d.ThoiGianKetThuc AS date)), ql.HieuLucTu, ql.HetHan,
           CAST(CASE WHEN mc.BatDau IS NULL OR mc.KetThuc IS NULL THEN 1 ELSE 0 END AS bit), ql.LaChinh, ql.LaUyQuyen
    FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() ql
    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = ql.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
    LEFT JOIN dbo.CL_DUAN_MOC_CHAMCONG mc ON mc.DuAnId = ql.DuAnId AND mc.TaiKhoanId = ql.TaiKhoanId
    WHERE EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = ql.DuAnId AND ISNULL(n.IsDeleted, 0) = 0);

    INSERT @kq (TaiKhoanId, DuAnId, Ngay, DungMocDA, LaChinh)
    SELECT m.TaiKhoanId, m.DuAnId, ng.Ngay, m.DungMocDA, m.LaChinh
    FROM @m m JOIN @ng ng ON ng.Ngay <= @Den AND ng.Ngay >= m.BD AND (m.KT IS NULL OR ng.Ngay <= m.KT)
                 AND (m.HieuLucTu IS NULL OR ng.Ngay >= m.HieuLucTu) AND (m.HetHan IS NULL OR ng.Ngay <= m.HetHan)
    WHERE m.BD IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_DUAN_NGAYNGHI x WHERE x.DuAnId = m.DuAnId AND x.Ngay = ng.Ngay AND x.IsDeleted = 0)
      -- hôm đó đã uỷ quyền chấm công dự án này cho người khác → người nhận uỷ quyền chịu trách nhiệm
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY u JOIN dbo.CL_CHAMNHANH_QUANLY o ON o.Id = u.UyQuyenTuId
                      JOIN dbo.TAIKHOAN a ON a.NhanSuId = o.NhanSuId
                      WHERE a.Id = m.TaiKhoanId AND u.DuAnId = m.DuAnId AND u.TrangThai = 1
                        AND (u.HieuLucTu IS NULL OR ng.Ngay >= u.HieuLucTu) AND (u.HetHan IS NULL OR ng.Ngay <= u.HetHan))
      -- 12/12: chỉ người phụ trách chính, hoặc người nhận uỷ quyền của người chính trong thời hạn uỷ quyền
      AND (@chiChinh = 0 OR m.LaChinh = 1
           OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY u JOIN dbo.CL_CHAMNHANH_QUANLY o ON o.Id = u.UyQuyenTuId
                      JOIN dbo.TAIKHOAN ao ON ao.NhanSuId = o.NhanSuId JOIN dbo.TAIKHOAN au ON au.NhanSuId = u.NhanSuId
                      JOIN @m c ON c.DuAnId = m.DuAnId AND c.LaChinh = 1 AND c.TaiKhoanId = ao.Id
                      WHERE au.Id = m.TaiKhoanId AND u.DuAnId = m.DuAnId AND u.TrangThai = 1
                        AND (u.HieuLucTu IS NULL OR ng.Ngay >= u.HieuLucTu) AND (u.HetHan IS NULL OR ng.Ngay <= u.HetHan)));
    IF NOT EXISTS (SELECT 1 FROM @kq) RETURN;

    -- lúc nhập đầu tiên theo dự án × ngày
    DECLARE @cc TABLE (DuAnId uniqueidentifier, Ngay date, Luc datetime, PRIMARY KEY (DuAnId, Ngay));
    INSERT @cc
    SELECT z.DuAnId, z.Ngay, MIN(z.Luc) FROM (
        SELECT h.DuAnId, CAST(h.NgayChamCong AS date) AS Ngay, ISNULL(h.NgayTao, h.NgayChamCong) AS Luc
        FROM dbo.CHAMCONGNHANSUCHINHLY h
        WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.NgayChamCong >= @Tu AND h.NgayChamCong < DATEADD(DAY, 1, @Den) AND h.DuAnId IN (SELECT DuAnId FROM @m)
        UNION ALL
        SELECT x.DuAnId, x.Ngay, ISNULL(x.NgayCham, CAST(x.Ngay AS datetime)) FROM dbo.CL_CHAMNHANH_DIEMDANH x
        WHERE x.Ngay >= @Tu AND x.Ngay <= @Den AND x.DuAnId IN (SELECT DuAnId FROM @m)
        UNION ALL
        SELECT x.DuAnId, x.Ngay, ISNULL(x.NgayTao, CAST(x.Ngay AS datetime)) FROM dbo.CL_CHAMNHANH_NGAY x
        WHERE x.Ngay >= @Tu AND x.Ngay <= @Den AND x.DuAnId IN (SELECT DuAnId FROM @m)) z
    GROUP BY z.DuAnId, z.Ngay;
    UPDATE k SET LucCham = c.Luc FROM @kq k JOIN @cc c ON c.DuAnId = k.DuAnId AND c.Ngay = k.Ngay;
    UPDATE k SET HanCham = DATEADD(DAY, 1, CAST(h.Ngay AS datetime))
    FROM @kq k JOIN @ng n ON n.Ngay = k.Ngay JOIN @ng h ON h.Rn = n.Rn + CASE WHEN @han < 0 THEN 0 ELSE @han END;
    RETURN;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_ThieuCCDuAn_Ngay (@iTu date, @iDen date)
RETURNS @kq TABLE (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Ngay date, DungMocDA bit)
AS
/* Từng ngày thiếu chấm công dự án theo người quản lý (giữ tên / cột cho sp_DIEMTHANG_Tinh, chuông nhắc, tcda-*).
   12/12: = ngày trách nhiệm (fn_CL_ThieuCCDuAn_TrachNhiem — từ ngày được giao, chỉ phụ trách chính theo CC_DUAN_TUANTHU) chưa có chấm công.
   DungMocDA = 1: người quản lý chưa khai mốc → đang dùng mốc dự án (cảnh báo). */
BEGIN
    INSERT @kq SELECT TaiKhoanId, DuAnId, Ngay, DungMocDA FROM dbo.fn_CL_ThieuCCDuAn_TrachNhiem(@iTu, @iDen) WHERE LucCham IS NULL;
    RETURN;
END
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_TuanThuCC (@iTu date, @iDen date)
RETURNS TABLE AS RETURN
/* 12/12 Đợt 1: số liệu tuân thủ người quản lý × dự án trong kỳ.
   SoNgay = ngày trách nhiệm đã có chấm công hoặc đã quá hạn chấm (ngày chưa tới hạn và chưa chấm không tính) · SoCo = có chấm công (kể cả nhập bù)
   · SoDungHan = nhập trước hạn · TkN / TkDung = tự khai / chấm nhanh tạo trong kỳ, duyệt (hoặc còn chờ) trong GioDuyetTuKhai giờ
   · SsN / SsDung = sai sót dự án phát hiện tới hết kỳ còn mở hoặc xử lý trong kỳ, xử lý trong NgayXuLySaiSot ngày (còn mở tính tới bây giờ). */
    WITH c AS (SELECT * FROM dbo.fn_CL_TuanThuCC_CauHinh()),
    t AS (SELECT TaiKhoanId, DuAnId, MAX(CAST(LaChinh AS int)) AS LaChinh,
                 SUM(CASE WHEN LucCham IS NOT NULL OR HanCham <= GETDATE() THEN 1 ELSE 0 END) AS SoNgay,
                 SUM(CASE WHEN LucCham IS NOT NULL THEN 1 ELSE 0 END) AS SoCo,
                 SUM(CASE WHEN LucCham IS NOT NULL AND LucCham < ISNULL(HanCham, '99991231') THEN 1 ELSE 0 END) AS SoDungHan,
                 SUM(CASE WHEN LucCham IS NULL AND (HanCham IS NULL OR HanCham > GETDATE()) THEN 1 ELSE 0 END) AS SoChuaHan
          FROM dbo.fn_CL_ThieuCCDuAn_TrachNhiem(@iTu, @iDen) GROUP BY TaiKhoanId, DuAnId),
    tk AS (SELECT x.DuAnId, COUNT(*) AS N,
                  SUM(CASE WHEN (x.TrangThai = 0 AND DATEDIFF(MINUTE, x.NgayTao, GETDATE()) > c.GioDuyetTuKhai * 60)
                             OR (x.NgayDuyet IS NOT NULL AND DATEDIFF(MINUTE, x.NgayTao, x.NgayDuyet) > c.GioDuyetTuKhai * 60) THEN 0 ELSE 1 END) AS Dung
           FROM dbo.CL_CHAMNHANH_NGAY x CROSS JOIN c
           WHERE x.NgayTao >= @iTu AND x.NgayTao < DATEADD(DAY, 1, @iDen) GROUP BY x.DuAnId),
    ss AS (SELECT s.DuAnId, COUNT(*) AS N,
                  SUM(CASE WHEN DATEDIFF(MINUTE, s.LucPhatHien, CASE WHEN s.TrangThai = 0 THEN GETDATE() ELSE ISNULL(s.LucXuLy, GETDATE()) END) <= c.NgayXuLySaiSot * 1440 THEN 1 ELSE 0 END) AS Dung
           FROM dbo.CL_SAISOT s CROSS JOIN c
           WHERE s.LucPhatHien < DATEADD(DAY, 1, @iDen) AND (s.TrangThai = 0 OR s.LucXuLy >= @iTu) GROUP BY s.DuAnId)
    SELECT t.TaiKhoanId, t.DuAnId, t.LaChinh, t.SoNgay, t.SoCo, t.SoDungHan, t.SoChuaHan,
           ISNULL(tk.N, 0) AS TkN, ISNULL(tk.Dung, 0) AS TkDung, ISNULL(ss.N, 0) AS SsN, ISNULL(ss.Dung, 0) AS SsDung
    FROM t LEFT JOIN tk ON tk.DuAnId = t.DuAnId LEFT JOIN ss ON ss.DuAnId = t.DuAnId;
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_TuanThuCC_XepHang (@iTu date, @iDen date)
RETURNS TABLE AS RETURN
/* 12/12 Đợt 1: chỉ số tuân thủ 0–100 mỗi người quản lý trong kỳ (trọng số CC_DUAN_TUANTHU.TrongSo; thành phần không có dữ liệu bỏ khỏi mẫu số)
   + xếp loại TOT ≥ Nguong.Tot · DAT ≥ Dat · CHUA ≥ Kem · KEM < Kem. */
    WITH c AS (SELECT * FROM dbo.fn_CL_TuanThuCC_CauHinh()),
    r AS (SELECT TaiKhoanId, COUNT(*) AS SoDuAn, SUM(SoNgay) AS SoNgay, SUM(SoCo) AS SoCo, SUM(SoDungHan) AS SoDungHan, SUM(SoChuaHan) AS SoChuaHan,
                 SUM(TkN) AS TkN, SUM(TkDung) AS TkDung, SUM(SsN) AS SsN, SUM(SsDung) AS SsDung
          FROM dbo.fn_CL_TuanThuCC(@iTu, @iDen) GROUP BY TaiKhoanId),
    p AS (SELECT r.*,
                 CAST(100.0 * SoCo / NULLIF(SoNgay, 0) AS decimal(5,1)) AS PDuNgay,
                 CAST(100.0 * SoDungHan / NULLIF(SoNgay, 0) AS decimal(5,1)) AS PDungHan,
                 CAST(100.0 * TkDung / NULLIF(TkN, 0) AS decimal(5,1)) AS PTuKhai,
                 CAST(100.0 * SsDung / NULLIF(SsN, 0) AS decimal(5,1)) AS PSaiSot
          FROM r)
    SELECT p.*, d.Diem,
           CASE WHEN d.Diem IS NULL THEN NULL WHEN d.Diem >= c.NguongTot THEN 'TOT' WHEN d.Diem >= c.NguongDat THEN 'DAT' WHEN d.Diem >= c.NguongKem THEN 'CHUA' ELSE 'KEM' END AS XepLoai
    FROM p CROSS JOIN c
    CROSS APPLY (SELECT CAST(ROUND((ISNULL(c.WDuNgay * p.PDuNgay, 0) + ISNULL(c.WDungHan * p.PDungHan, 0) + ISNULL(c.WTuKhai * p.PTuKhai, 0) + ISNULL(c.WSaiSot * p.PSaiSot, 0))
                                   / NULLIF(CASE WHEN p.PDuNgay IS NULL THEN 0 ELSE c.WDuNgay END + CASE WHEN p.PDungHan IS NULL THEN 0 ELSE c.WDungHan END
                                          + CASE WHEN p.PTuKhai IS NULL THEN 0 ELSE c.WTuKhai END + CASE WHEN p.PSaiSot IS NULL THEN 0 ELSE c.WSaiSot END, 0), 0) AS int) AS Diem) d;
GO

CREATE OR ALTER FUNCTION dbo.fn_CL_TuanThuCC_Chuoi (@iDen date)
RETURNS TABLE AS RETURN
/* 12/12 Đợt 1: chuỗi ngày làm việc liên tiếp (tính lùi từ @iDen, tối đa 120 ngày) mà MỌI dự án mình phụ trách đều chấm đúng hạn.
   Ngày chưa tới hạn và chưa chấm: không cộng, không đứt chuỗi. */
    WITH d AS (SELECT TaiKhoanId, Ngay,
                      MIN(CASE WHEN LucCham IS NOT NULL AND LucCham < ISNULL(HanCham, '99991231') THEN 1
                               WHEN LucCham IS NULL AND (HanCham IS NULL OR HanCham > GETDATE()) THEN NULL ELSE 0 END) AS Ok
               FROM dbo.fn_CL_ThieuCCDuAn_TrachNhiem(DATEADD(DAY, -120, @iDen), @iDen) GROUP BY TaiKhoanId, Ngay),
    b AS (SELECT TaiKhoanId, MAX(CASE WHEN Ok = 0 THEN Ngay END) AS XauCuoi FROM d GROUP BY TaiKhoanId)
    SELECT b.TaiKhoanId, (SELECT COUNT(*) FROM d WHERE d.TaiKhoanId = b.TaiKhoanId AND d.Ok = 1 AND (b.XauCuoi IS NULL OR d.Ngay > b.XauCuoi)) AS Chuoi
    FROM b;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_ThieuCCDuAn
    @iLenh VARCHAR(30), @iJson NVARCHAR(MAX) = N'{}', @iNguoi NVARCHAR(100) = NULL
AS
/* tcda-co (có liên quan → hiện tab) · tcda-ds {Nam} · tcda-ct {Nam, Thang, TaiKhoanId} · tcda-moc-ds {DuAnId | TaiKhoanId} · tcda-moc-luu {DuAnId, TaiKhoanId, BatDau, KetThuc, LyDo}
   · tcda-nghi-luu {DuAnId, Ngay, LyDo, Xoa} · tcda-ls {DuAnId, TaiKhoanId?}.
   12/12 (tuanthu_quanly_chamcong_12-12.sql): tcda-tt-ds {Ky, Ngay} xếp hạng tuân thủ + huy hiệu · tcda-tt-ls lịch sử cấu hình · tcda-chinh-luu {DuAnId, TaiKhoanId | Xoa, LyDo} phụ trách chính.
   Xem tất cả: ceo / Duyệt «Điểm đánh giá & KPI» / Sửa-Duyệt «Quản lý chấm công» / Xem «Lương»; còn lại: chính mình + cấp dưới (NguoiQuanLyId nhiều cấp). */
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51950, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL THROW 51950, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @LaCeo BIT = CASE WHEN dbo.fn_HT_LaCeo(@u) = 1 OR LOWER(@u) = N'admin' THEN 1 ELSE 0 END;
    DECLARE @XemHet BIT = CASE WHEN @LaCeo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller') & 16 <> 0
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                    OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @Tk AND ISNULL(a.IsDeleted, 0) = 0
                  UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
    INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
    DECLARE @Nam INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Nam')), YEAR(GETDATE()));
    DECLARE @DuAn UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId'));
    DECLARE @Nguoi UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.TaiKhoanId'));
    DECLARE @Diem DECIMAL(9,2), @Tran DECIMAL(9,2), @TuNgay DATE, @LanDauNhac BIT;
    SELECT @Diem = DiemMoiNgay, @Tran = TranDiem, @TuNgay = TuNgay, @LanDauNhac = LanDauNhac FROM dbo.fn_CL_ThieuCCDuAn_MucTru(DATEFROMPARTS(@Nam, 12, 31));

    /* ---------- có liên quan không (hiện / ẩn tab — nhẹ, không tính ngày thiếu) ---------- */
    IF @iLenh = 'tcda-co'
    BEGIN
        DECLARE @CongKhaiCo BIT = (SELECT CASE WHEN Bat = 1 AND CongKhai = 1 THEN 1 ELSE 0 END FROM dbo.fn_CL_TuanThuCC_CauHinh());
        SELECT (SELECT CAST(CASE WHEN @XemHet = 1 OR @CongKhaiCo = 1 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))
                                 THEN 1 ELSE 0 END AS BIT) AS Co, @XemHet AS XemHet, @CongKhaiCo AS CongKhai,
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap)) THEN 1 ELSE 0 END AS BIT) AS LienQuan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END


    /* ---------- 12/12 Đợt 1: bảng xếp hạng tuân thủ chấm công dự án (tuần / tháng) + huy hiệu ---------- */
    IF @iLenh = 'tcda-tt-ds'
    BEGIN
        DECLARE @cfBat BIT, @cfCong BIT, @cfTop INT, @cfHien VARCHAR(20), @cfTot INT, @cfDat INT, @cfKem INT, @cfChuoi INT, @cfTienBo INT;
        SELECT @cfBat = Bat, @cfCong = CongKhai, @cfTop = CongKhaiTop, @cfHien = HienDuoiNguong, @cfTot = NguongTot, @cfDat = NguongDat, @cfKem = NguongKem,
               @cfChuoi = HuyHieuChuoi, @cfTienBo = HuyHieuTienBo FROM dbo.fn_CL_TuanThuCC_CauHinh();
        IF @cfBat = 0 BEGIN SELECT (SELECT CAST(0 AS BIT) AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        DECLARE @Ky VARCHAR(10) = CASE WHEN JSON_VALUE(@iJson, '$.Ky') = 'thang' THEN 'thang' ELSE 'tuan' END;
        DECLARE @homQuaTt DATE = DATEADD(DAY, -1, CAST(GETDATE() AS date));
        DECLARE @NgayX DATE = ISNULL(TRY_CONVERT(date, JSON_VALUE(@iJson, '$.Ngay')), @homQuaTt);
        DECLARE @kTu DATE, @kDen DATE, @pTu DATE, @pDen DATE;
        IF @Ky = 'thang'
            SELECT @kTu = DATEFROMPARTS(YEAR(@NgayX), MONTH(@NgayX), 1), @kDen = EOMONTH(@NgayX),
                   @pTu = DATEADD(MONTH, -1, DATEFROMPARTS(YEAR(@NgayX), MONTH(@NgayX), 1)), @pDen = EOMONTH(DATEADD(MONTH, -1, @NgayX));
        ELSE
            SELECT @kTu = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX), @kDen = DATEADD(DAY, 6 - (DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX),
                   @pTu = DATEADD(DAY, -7 - (DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX), @pDen = DATEADD(DAY, -1 - (DATEDIFF(DAY, '19000101', @NgayX) % 7), @NgayX);
        SELECT * INTO #xh FROM dbo.fn_CL_TuanThuCC_XepHang(@kTu, @kDen) WHERE Diem IS NOT NULL;
        SELECT TaiKhoanId, Diem INTO #xt FROM dbo.fn_CL_TuanThuCC_XepHang(@pTu, @pDen) WHERE Diem IS NOT NULL;
        SELECT * INTO #pd FROM dbo.fn_CL_TuanThuCC(@kTu, @kDen);
        DECLARE @chDen DATE = CASE WHEN @kDen < @homQuaTt THEN @kDen ELSE @homQuaTt END;
        SELECT * INTO #ch FROM dbo.fn_CL_TuanThuCC_Chuoi(@chDen);
        SELECT x.*, t.Diem AS DiemTruoc, x.Diem - t.Diem AS TienBo, ISNULL(ch.Chuoi, 0) AS Chuoi,
               RANK() OVER (ORDER BY x.Diem DESC, x.PDungHan DESC) AS Hang,
               CASE WHEN t.Diem IS NOT NULL AND x.Diem - t.Diem > 0 AND x.Diem >= @cfKem THEN ROW_NUMBER() OVER (ORDER BY CASE WHEN t.Diem IS NULL THEN -999 ELSE x.Diem - t.Diem END DESC) END AS HangTienBo,
               CAST(CASE WHEN @XemHet = 1 OR x.TaiKhoanId = @Tk OR x.TaiKhoanId IN (SELECT Id FROM @Cap) OR @cfHien = 'tatca' THEN 1 ELSE 0 END AS BIT) AS XemDu
        INTO #kq FROM #xh x LEFT JOIN #xt t ON t.TaiKhoanId = x.TaiKhoanId LEFT JOIN #ch ch ON ch.TaiKhoanId = x.TaiKhoanId;
        SELECT (SELECT CAST(1 AS BIT) AS Bat, @Ky AS Ky, CONVERT(VARCHAR(10), @kTu, 23) AS Tu, CONVERT(VARCHAR(10), @kDen, 23) AS Den,
                       CONVERT(VARCHAR(10), @pTu, 23) AS TruocTu, CONVERT(VARCHAR(10), @pDen, 23) AS TruocDen, @XemHet AS XemHet,
                       JSON_QUERY((SELECT @cfTot AS Tot, @cfDat AS Dat, @cfKem AS Kem, @cfCong AS CongKhai, @cfTop AS [Top], @cfHien AS HienDuoiNguong,
                                          @cfChuoi AS ChuoiNgay, @cfTienBo AS TienBo,
                                          JSON_QUERY((SELECT WDuNgay AS DuNgay, WDungHan AS DungHan, WTuKhai AS TuKhai, WSaiSot AS SaiSot, HanNgay, GioDuyetTuKhai, NgayXuLySaiSot
                                                      FROM dbo.fn_CL_TuanThuCC_CauHinh() FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS TrongSo
                                   FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS CauHinh,
                       (SELECT COUNT(*) FROM #kq) AS TongNguoi,
                       (SELECT COUNT(*) FROM #kq k WHERE k.XemDu = 0 AND NOT (@cfCong = 1 AND ((k.Hang <= @cfTop AND k.Diem >= @cfDat) OR ISNULL(k.HangTienBo, 99) <= 3))) AS SoAn,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(k.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, pb.TenGoi AS PhongBan,
                                  CAST(CASE WHEN k.TaiKhoanId = @Tk THEN 1 ELSE 0 END AS BIT) AS LaToi, k.Hang, k.Diem, k.DiemTruoc, k.TienBo, k.XepLoai, k.Chuoi, k.XemDu,
                                  CASE WHEN k.XemDu = 1 THEN NULL WHEN k.Hang <= @cfTop AND k.Diem >= @cfDat THEN 'top' ELSE 'tienbo' END AS LyDoHien,
                                  k.PDuNgay, k.PDungHan, k.PTuKhai, k.PSaiSot, k.SoNgay, k.SoCo, k.SoDungHan, k.SoChuaHan, k.TkN, k.TkDung, k.SsN, k.SsDung, k.SoDuAn,
                                  NULLIF(CONCAT(CASE WHEN k.Diem >= @cfTot THEN 'MAUMUC,' END, CASE WHEN k.Chuoi >= @cfChuoi THEN 'CHUOI,' END,
                                                CASE WHEN k.SsN = k.SsDung AND k.Diem >= @cfDat THEN 'SACH,' END,
                                                CASE WHEN k.TienBo >= @cfTienBo AND k.Diem >= @cfKem THEN 'TIENBO,' END), '') AS HuyHieu,
                                  JSON_QUERY(CASE WHEN k.XemDu = 1 THEN (
                                      SELECT CAST(p.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, p.LaChinh, p.SoNgay, p.SoCo, p.SoDungHan, p.SoChuaHan, p.TkN, p.TkDung, p.SsN, p.SsDung
                                      FROM #pd p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId WHERE p.TaiKhoanId = k.TaiKhoanId
                                      ORDER BY p.SoNgay - p.SoDungHan DESC, d.MaDuAn FOR JSON PATH) END) AS DuAn
                           FROM #kq k JOIN dbo.TAIKHOAN a ON a.Id = k.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                           WHERE k.XemDu = 1 OR (@cfCong = 1 AND ((k.Hang <= @cfTop AND k.Diem >= @cfDat) OR ISNULL(k.HangTienBo, 99) <= 3))
                           ORDER BY k.Hang, a.UserName FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 12/12 Đợt 1: lịch sử cấu hình CC_DUAN_TUANTHU ---------- */
    IF @iLenh = 'tcda-tt-ls'
    BEGIN
        IF @XemHet = 0 THROW 51961, N'Chỉ ceo / người xem toàn bộ điểm đánh giá xem lịch sử cấu hình.', 1;
        SELECT (SELECT ISNULL((SELECT TOP (30) l.Id, CONVERT(VARCHAR(16), l.NgaySua, 120) AS Luc, l.NguoiSua, l.GiaTriCu, l.GiaTriMoi
                               FROM dbo.HT_CAUHINH_CHUNG_LS l WHERE l.Khoa = 'CC_DUAN_TUANTHU' ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Json;
        RETURN;
    END

    /* ---------- 12/12 Đợt 0: chọn người phụ trách chính của dự án ---------- */
    IF @iLenh = 'tcda-chinh-luu'
    BEGIN
        IF @DuAn IS NULL THROW 51962, N'Thiếu dự án.', 1;
        DECLARE @XoaC BIT = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @LyDoC NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        DECLARE @ChinhCu UNIQUEIDENTIFIER = (SELECT TOP 1 TaiKhoanId FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND LaChinh = 1);
        DECLARE @DaChon UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.CL_DUAN_CC_CHINH WHERE DuAnId = @DuAn);
        IF @XoaC = 0 AND (@Nguoi IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi AND LaUyQuyen = 0))
            THROW 51963, N'Người được chọn phải là người quản lý chấm công được giao của dự án (không phải người nhận uỷ quyền).', 1;
        IF NOT (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1 OR @ChinhCu = @Tk
                OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @ChinhCu) OR (@Nguoi IS NOT NULL AND EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi)))
            THROW 51964, N'Chỉ ceo, người chủ trì dự án, người phụ trách chính hiện tại hoặc cấp trên của họ được đổi phụ trách chính.', 1;
        IF @XoaC = 0 AND @Nguoi = @DaChon BEGIN SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL; END
        ELSE
        BEGIN
            IF @DaChon IS NOT NULL AND @LyDoC IS NULL THROW 51965, N'Đổi người phụ trách chính đã chọn cần ghi lý do.', 1;
            BEGIN TRAN;
            IF @XoaC = 1 DELETE dbo.CL_DUAN_CC_CHINH WHERE DuAnId = @DuAn;
            ELSE MERGE dbo.CL_DUAN_CC_CHINH AS t USING (SELECT @DuAn AS DuAnId) s ON t.DuAnId = s.DuAnId
                 WHEN MATCHED THEN UPDATE SET TaiKhoanId = @Nguoi, NguoiSua = @u, NgaySua = GETDATE()
                 WHEN NOT MATCHED THEN INSERT (DuAnId, TaiKhoanId, NguoiSua, NgaySua) VALUES (@DuAn, @Nguoi, @u, GETDATE());
            INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, TaiKhoanId, Loai, LyDo, Nguoi)
            VALUES (@DuAn, CASE WHEN @XoaC = 1 THEN @ChinhCu ELSE @Nguoi END, 'CHINH',
                    LEFT(N'Phụ trách chính: ' + ISNULL((SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @ChinhCu), N'(chưa có)') + N' → '
                         + CASE WHEN @XoaC = 1 THEN N'mặc định (người được giao sớm nhất)' ELSE ISNULL((SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @Nguoi), N'?') END
                         + ISNULL(N' · ' + @LyDoC, N''), 500), @u);
            COMMIT;
            SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
        END
    END

    /* ---------- sửa mốc của một người quản lý ---------- */
    IF @iLenh = 'tcda-moc-luu'
    BEGIN
        IF @DuAn IS NULL OR @Nguoi IS NULL THROW 51951, N'Thiếu dự án / người quản lý.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi)
            THROW 51952, N'Người này không phải người quản lý chấm công của dự án.', 1;
        IF NOT (@LaCeo = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi))
            THROW 51953, N'Chỉ chính người quản lý, trưởng phòng của họ hoặc ceo được sửa mốc chấm công.', 1;
        DECLARE @Bd DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@iJson, '$.BatDau'), '')), @Kt DATE = TRY_CONVERT(DATE, NULLIF(JSON_VALUE(@iJson, '$.KetThuc'), ''));
        DECLARE @LyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @Bd IS NOT NULL AND @Kt IS NOT NULL AND @Kt < @Bd THROW 51954, N'Ngày kết thúc chấm công phải sau ngày bắt đầu.', 1;
        DECLARE @BdCu DATE, @KtCu DATE;
        SELECT @BdCu = BatDau, @KtCu = KetThuc FROM dbo.CL_DUAN_MOC_CHAMCONG WHERE DuAnId = @DuAn AND TaiKhoanId = @Nguoi;
        IF @@ROWCOUNT > 0 AND (@BdCu IS NOT NULL OR @KtCu IS NOT NULL) AND @LyDo IS NULL THROW 51955, N'Sửa lại mốc đã khai cần ghi lý do.', 1;
        BEGIN TRAN;
        MERGE dbo.CL_DUAN_MOC_CHAMCONG AS t
        USING (SELECT @DuAn AS DuAnId, @Nguoi AS TaiKhoanId) s ON t.DuAnId = s.DuAnId AND t.TaiKhoanId = s.TaiKhoanId
        WHEN MATCHED THEN UPDATE SET BatDau = @Bd, KetThuc = @Kt, LyDo = @LyDo, NguoiSua = @u, NgaySua = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, TaiKhoanId, BatDau, KetThuc, LyDo, NguoiSua, NgaySua) VALUES (@DuAn, @Nguoi, @Bd, @Kt, @LyDo, @u, GETDATE());
        INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, TaiKhoanId, Loai, BatDauCu, KetThucCu, BatDauMoi, KetThucMoi, LyDo, Nguoi)
        VALUES (@DuAn, @Nguoi, 'MOC', @BdCu, @KtCu, @Bd, @Kt, @LyDo, @u);
        COMMIT;
        SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
    END

    /* ---------- ngày dự án nghỉ ---------- */
    IF @iLenh = 'tcda-nghi-luu'
    BEGIN
        DECLARE @Ngay DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Ngay'));
        DECLARE @Xoa BIT = CASE WHEN JSON_VALUE(@iJson, '$.Xoa') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @LyDoN NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');
        IF @DuAn IS NULL OR @Ngay IS NULL THROW 51956, N'Thiếu dự án / ngày.', 1;
        IF @Xoa = 0 AND @LyDoN IS NULL THROW 51957, N'Ghi lý do dự án nghỉ ngày này.', 1;
        IF NOT (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
            THROW 51958, N'Chỉ người quản lý chấm công dự án, trưởng phòng của họ, chủ trì hoặc ceo được khai ngày nghỉ dự án.', 1;
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CL_DUAN_NGAYNGHI WHERE DuAnId = @DuAn AND Ngay = @Ngay)
            UPDATE dbo.CL_DUAN_NGAYNGHI SET IsDeleted = @Xoa, LyDo = ISNULL(@LyDoN, LyDo), Nguoi = @u, Luc = GETDATE() WHERE DuAnId = @DuAn AND Ngay = @Ngay;
        ELSE IF @Xoa = 0
            INSERT dbo.CL_DUAN_NGAYNGHI (DuAnId, Ngay, LyDo, Nguoi) VALUES (@DuAn, @Ngay, @LyDoN, @u);
        INSERT dbo.CL_DUAN_MOC_CHAMCONG_LS (DuAnId, Loai, Ngay, LyDo, Nguoi)
        VALUES (@DuAn, 'NGHI', @Ngay, CASE WHEN @Xoa = 1 THEN N'Bỏ ngày nghỉ' ELSE N'Ngày nghỉ: ' + @LyDoN END, @u);
        COMMIT;
        SET @iLenh = 'tcda-moc-ds'; SET @Nguoi = NULL;
    END

    /* ---------- mốc theo dự án (mọi người quản lý) hoặc theo người (mọi dự án) ---------- */
    IF @iLenh = 'tcda-moc-ds'
    BEGIN
        IF @DuAn IS NULL AND @Nguoi IS NULL SET @Nguoi = @Tk;
        IF @Nguoi IS NOT NULL AND NOT (@XemHet = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi))
            THROW 51959, N'Không có quyền xem người này.', 1;
        DECLARE @Den DATE = CASE WHEN @Nam < YEAR(GETDATE()) THEN DATEFROMPARTS(@Nam, 12, 31) ELSE CAST(GETDATE() AS date) END;
        SELECT (SELECT @Nam AS Nam, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn,
                                  CAST(q.TaiKhoanId AS VARCHAR(36)) AS TaiKhoanId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen,
                                  CONVERT(VARCHAR(10), mc.BatDau, 23) AS BatDau, CONVERT(VARCHAR(10), mc.KetThuc, 23) AS KetThuc, mc.LyDo, mc.NguoiSua,
                                  CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23) AS DuAnBatDau, CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23) AS DuAnKetThuc,
                                  CAST(CASE WHEN mc.BatDau IS NULL OR mc.KetThuc IS NULL THEN 1 ELSE 0 END AS BIT) AS DungMocDA,
                                  CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = q.DuAnId AND ISNULL(n.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) AS CoNLD,
                                  CAST(CASE WHEN @LaCeo = 1 OR q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap) THEN 1 ELSE 0 END AS BIT) AS SuaDuoc,
                                  (SELECT COUNT(*) FROM dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@Nam, 1, 1), @Den) f WHERE f.TaiKhoanId = q.TaiKhoanId AND f.DuAnId = q.DuAnId) AS SoNgayThieu,
                                  q.LaChinh, q.ChinhDaChon, q.LaUyQuyen, CONVERT(VARCHAR(10), q.NgayGiao, 23) AS NgayGiao
                           FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q
                           JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
                           JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId
                           LEFT JOIN dbo.CL_DUAN_MOC_CHAMCONG mc ON mc.DuAnId = q.DuAnId AND mc.TaiKhoanId = q.TaiKhoanId
                           WHERE (@DuAn IS NULL OR q.DuAnId = @DuAn) AND (@Nguoi IS NULL OR q.TaiKhoanId = @Nguoi)
                           ORDER BY d.MaDuAn, a.UserName FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((
                           SELECT CONVERT(VARCHAR(10), x.Ngay, 23) AS Ngay, x.LyDo, x.Nguoi
                           FROM dbo.CL_DUAN_NGAYNGHI x WHERE @DuAn IS NOT NULL AND x.DuAnId = @DuAn AND x.IsDeleted = 0 AND YEAR(x.Ngay) = @Nam
                           ORDER BY x.Ngay FOR JSON PATH), N'[]')) AS NgayNghi,
                       CAST(CASE WHEN @DuAn IS NOT NULL AND (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                                 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
                            THEN 1 ELSE 0 END AS BIT) AS NghiSuaDuoc,
                       CAST(CASE WHEN @DuAn IS NOT NULL AND (@LaCeo = 1 OR ISNULL(dbo.fn_DUAN_LaChuTri(@u, @DuAn), 0) = 1
                                 OR EXISTS (SELECT 1 FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q WHERE q.DuAnId = @DuAn AND q.LaChinh = 1 AND (q.TaiKhoanId = @Tk OR q.TaiKhoanId IN (SELECT Id FROM @Cap))))
                            THEN 1 ELSE 0 END AS BIT) AS ChinhSuaDuoc,
                       (SELECT ChiTruPhuTrachChinh FROM dbo.fn_CL_TuanThuCC_CauHinh()) AS ChiTruChinh,
                       (SELECT TinhTuNgayGiao FROM dbo.fn_CL_TuanThuCC_CauHinh()) AS TinhTuNgayGiao
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- tổng hợp theo người × tháng của năm ---------- */
    IF @iLenh = 'tcda-ds'
    BEGIN
        CREATE TABLE #t (TaiKhoanId UNIQUEIDENTIFIER, Thang INT, SoNgay INT, SoNgayMocDA INT, SoDuAn INT, LanDau BIT, DiemTru DECIMAL(9,2));
        DECLARE @th INT = 1, @thCuoi INT = CASE WHEN @Nam < YEAR(GETDATE()) THEN 12 WHEN @Nam > YEAR(GETDATE()) THEN 0 ELSE MONTH(GETDATE()) END;
        WHILE @th <= @thCuoi
        BEGIN
            INSERT #t SELECT TaiKhoanId, @th, SoNgay, SoNgayMocDA, SoDuAn, LanDau, DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@Nam, @th);
            SET @th += 1;
        END
        SELECT (SELECT @Nam AS Nam, @Diem AS DiemMoiNgay, @Tran AS TranDiem, CONVERT(VARCHAR(10), @TuNgay, 23) AS TuNgay, @LanDauNhac AS LanDauNhac,
                       @XemHet AS XemHet, CASE WHEN EXISTS (SELECT 1 FROM @Cap) THEN 1 ELSE 0 END AS LaQuanLy,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(a.Id AS VARCHAR(36)) AS TkId, a.UserName, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS HoTen, pb.TenGoi AS PhongBan,
                                  CAST(CASE WHEN a.Id = @Tk THEN 1 ELSE 0 END AS BIT) AS LaToi,
                                  SUM(t.SoNgay) AS TongNgay, SUM(t.DiemTru) AS TongDiem, SUM(t.SoNgayMocDA) AS TongMocDA,
                                  JSON_QUERY((SELECT x.Thang AS t, x.SoNgay AS n, x.SoNgayMocDA AS nda, x.SoDuAn AS da, x.LanDau AS ld, x.DiemTru AS d
                                              FROM #t x WHERE x.TaiKhoanId = a.Id ORDER BY x.Thang FOR JSON PATH)) AS Thang
                           FROM #t t JOIN dbo.TAIKHOAN a ON a.Id = t.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = a.PhongBanId
                           WHERE @XemHet = 1 OR a.Id = @Tk OR a.Id IN (SELECT Id FROM @Cap)
                           GROUP BY a.Id, a.UserName, a.HoLot, a.Ten, pb.TenGoi
                           ORDER BY SUM(t.DiemTru) DESC, SUM(t.SoNgay) DESC FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ngày thiếu của một người trong tháng ---------- */
    IF @iLenh = 'tcda-ct'
    BEGIN
        DECLARE @Thg INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.Thang')), MONTH(GETDATE()));
        SET @Nguoi = ISNULL(@Nguoi, @Tk);
        IF NOT (@XemHet = 1 OR @Nguoi = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @Nguoi)) THROW 51959, N'Không có quyền xem người này.', 1;
        SELECT (SELECT @Nam AS Nam, @Thg AS Thang,
                       JSON_QUERY(ISNULL((SELECT x.SoNgay, x.SoNgayMocDA, x.LanDau, x.DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@Nam, @Thg) x
                                          WHERE x.TaiKhoanId = @Nguoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), N'{}')) AS TongHop,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(f.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, f.DungMocDA,
                                  STRING_AGG(CAST(DAY(f.Ngay) AS VARCHAR(2)), ',') WITHIN GROUP (ORDER BY f.Ngay) AS Ngay, COUNT(*) AS SoNgay
                           FROM dbo.fn_CL_ThieuCCDuAn_Ngay(DATEFROMPARTS(@Nam, @Thg, 1), EOMONTH(DATEFROMPARTS(@Nam, @Thg, 1))) f
                           JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = f.DuAnId
                           WHERE f.TaiKhoanId = @Nguoi
                           GROUP BY f.DuAnId, d.MaDuAn, d.TenDuAn, f.DungMocDA ORDER BY d.MaDuAn FOR JSON PATH), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- lịch sử sửa mốc / ngày nghỉ ---------- */
    IF @iLenh = 'tcda-ls'
    BEGIN
        IF @DuAn IS NULL THROW 51951, N'Thiếu dự án.', 1;
        SELECT (SELECT ISNULL((
                    SELECT l.Loai, CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, a.UserName AS NguoiQuanLy,
                           CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, CONVERT(VARCHAR(10), l.BatDauCu, 23) AS BatDauCu, CONVERT(VARCHAR(10), l.KetThucCu, 23) AS KetThucCu,
                           CONVERT(VARCHAR(10), l.BatDauMoi, 23) AS BatDauMoi, CONVERT(VARCHAR(10), l.KetThucMoi, 23) AS KetThucMoi, l.LyDo
                    FROM dbo.CL_DUAN_MOC_CHAMCONG_LS l LEFT JOIN dbo.TAIKHOAN a ON a.Id = l.TaiKhoanId
                    WHERE l.DuAnId = @DuAn AND (@Nguoi IS NULL OR l.TaiKhoanId = @Nguoi OR l.Loai = 'NGHI')
                    ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS Json;
        RETURN;
    END

    ;THROW 51960, N'Chức năng không hợp lệ.', 1;
END

GO

CREATE OR ALTER PROCEDURE dbo.sp_CL_TuanThuCC_ChaoTuan
    @iBayGio DATETIME = NULL
AS
/* 12/12 Đợt 1: GHI NHẬN TUẦN QUA — ngày làm việc đầu tuần, sau 8:00, MỘT chuông/người: người quản lý chấm công mẫu mực (xếp loại TOT, tối đa Top)
   + tiến bộ nhất (≤ 3, +HuyHieu.TienBo điểm) của tuần trước. Người nhận: mọi người quản lý chấm công dự án, cấp trên trực tiếp của họ, ceo.
   Không ai đạt → không gửi. Chống trùng Khoa 'TTCC|<thứ Hai tuần này>'. Tắt: CC_DUAN_TUANTHU Bat / CongKhai.Bat / CongKhai.ChaoTuan = false. */
BEGIN
    SET NOCOUNT ON;
    DECLARE @Bat BIT, @Cong BIT, @Chao BIT, @Top INT, @TienBo INT;
    SELECT @Bat = Bat, @Cong = CongKhai, @Chao = ChaoTuan, @Top = CongKhaiTop, @TienBo = HuyHieuTienBo FROM dbo.fn_CL_TuanThuCC_CauHinh();
    IF @Bat = 0 OR @Cong = 0 OR @Chao = 0 BEGIN SELECT 0 AS SoNhac; RETURN; END
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @homNay DATE = CAST(@bg AS DATE);
    IF DATEPART(HOUR, @bg) < 8 OR EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@homNay) WHERE HeSo = 0) BEGIN SELECT 0 AS SoNhac; RETURN; END
    DECLARE @t2 DATE = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @homNay) % 7), @homNay), @d DATE;
    SET @d = @t2;
    WHILE @d < @homNay   -- chỉ ngày làm việc ĐẦU TIÊN của tuần
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@d) WHERE HeSo = 0) BEGIN SELECT 0 AS SoNhac; RETURN; END
        SET @d = DATEADD(DAY, 1, @d);
    END
    DECLARE @Khoa NVARCHAR(60) = N'TTCC|' + CONVERT(VARCHAR(8), @t2, 112);
    IF EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.NguoiTao = N'he-thong:tuanthu-cc' AND b.NgayNhac >= @t2 AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa)
    BEGIN SELECT 0 AS SoNhac; RETURN; END
    DECLARE @kTu DATE = DATEADD(DAY, -7, @t2), @kDen DATE = DATEADD(DAY, -1, @t2);
    SELECT x.TaiKhoanId, x.Diem, x.XepLoai, t.Diem AS DiemTruoc INTO #x
    FROM dbo.fn_CL_TuanThuCC_XepHang(@kTu, @kDen) x LEFT JOIN dbo.fn_CL_TuanThuCC_XepHang(DATEADD(DAY, -7, @kTu), DATEADD(DAY, -7, @kDen)) t ON t.TaiKhoanId = x.TaiKhoanId
    WHERE x.Diem IS NOT NULL;
    DECLARE @MauMuc NVARCHAR(MAX) = (SELECT STRING_AGG(z.Ten + N' (' + CAST(z.Diem AS NVARCHAR(5)) + N')', N', ') WITHIN GROUP (ORDER BY z.Diem DESC, z.Ten)
        FROM (SELECT TOP (@Top) LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS Ten, x.Diem FROM #x x JOIN dbo.TAIKHOAN a ON a.Id = x.TaiKhoanId
              WHERE x.XepLoai = 'TOT' ORDER BY x.Diem DESC, a.UserName) z);
    DECLARE @TienBoDs NVARCHAR(MAX) = (SELECT STRING_AGG(z.Ten + N' (+' + CAST(z.Tang AS NVARCHAR(5)) + N')', N', ') WITHIN GROUP (ORDER BY z.Tang DESC, z.Ten)
        FROM (SELECT TOP (3) LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) AS Ten, x.Diem - x.DiemTruoc AS Tang FROM #x x JOIN dbo.TAIKHOAN a ON a.Id = x.TaiKhoanId
              WHERE x.DiemTruoc IS NOT NULL AND x.Diem - x.DiemTruoc >= @TienBo AND x.Diem >= (SELECT NguongKem FROM dbo.fn_CL_TuanThuCC_CauHinh()) ORDER BY x.Diem - x.DiemTruoc DESC, a.UserName) z);
    IF @MauMuc IS NULL AND @TienBoDs IS NULL BEGIN SELECT 0 AS SoNhac; RETURN; END
    DECLARE @Nhan TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @Nhan SELECT DISTINCT a.Id FROM (
        SELECT q.TaiKhoanId AS Id FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q
        UNION SELECT a.NguoiQuanLyId FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId WHERE a.NguoiQuanLyId IS NOT NULL
        UNION SELECT a.Id FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(a.UserName) = 1) n
    JOIN dbo.TAIKHOAN a ON a.Id = n.Id AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    DECLARE @Nd NVARCHAR(MAX) = N'Chấm công dự án tuần ' + CONVERT(VARCHAR(5), @kTu, 103) + N'–' + CONVERT(VARCHAR(5), @kDen, 103) + N'. '
        + ISNULL(N'🏆 Mẫu mực: ' + @MauMuc + N'. ', N'') + ISNULL(N'🚀 Tiến bộ: ' + @TienBoDs + N'. ', N'')
        + N'Chỉ số tuân thủ = đủ ngày + chấm đúng hạn + duyệt tự khai kịp thời + xử lý sai sót. Xem bảng xếp hạng và huy hiệu ở Điểm đánh giá › Chấm công dự án.';
    BEGIN TRAN;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.Id, 'NHAC',
           LEFT(N'🏆 Ghi nhận chấm công dự án tuần ' + CONVERT(VARCHAR(5), @kTu, 103) + N'–' + CONVERT(VARCHAR(5), @kDen, 103), 300),
           (SELECT Nd = @Nd, Kieu = 'GHINHAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ThongTinNhanSu/DiemDanhGia?tab=ccda', 'info', 0, 0, @bg, N'he-thong:tuanthu-cc', GETDATE()
    FROM @Nhan n;
    DECLARE @so INT = @@ROWCOUNT;
    COMMIT;
    SELECT @so AS SoNhac;
END
GO


CREATE OR ALTER PROCEDURE dbo.sp_HT_CauHinhChung_Luu
    @iUserName VARCHAR(256), @iKhoa VARCHAR(100), @iGiaTri NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iGiaTri) = 0 THROW 51701, N'Giá trị cấu hình không hợp lệ.', 1;
    IF @iKhoa = 'TC_CHUACHI' AND ISNULL(@iUserName, '') <> 'ceo'
        THROW 51702, N'Chỉ CEO được uỷ quyền người theo dõi khoản chưa chi.', 1;
    -- 11/12 khuya: Ban Giám đốc quyết định ai xem tổng quan toàn công ty → chỉ CEO (fn_HT_LaCeo) lưu, phải còn ít nhất 1 người, ghi nhật ký
    -- 12/12: tuân thủ chấm công dự án (CC_DUAN_TUANTHU) — ghi lịch sử mỗi lần lưu (tuanthu_quanly_chamcong_12-12.sql)
    IF @iKhoa = 'CC_DUAN_TUANTHU'
    BEGIN
        IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
            CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa AND GiaTri = @iGiaTri)
            INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua) SELECT @iKhoa, (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa), @iGiaTri, @iUserName;
    END
    IF @iKhoa = 'BAN_GIAMDOC'
    BEGIN
        IF dbo.fn_HT_LaCeo(@iUserName) = 0 THROW 51703, N'Chỉ CEO được cấu hình Ban Giám đốc.', 1;
        IF NOT EXISTS (SELECT 1 FROM OPENJSON(@iGiaTri, '$.TaiKhoan') j JOIN dbo.TAIKHOAN a ON a.Id = TRY_CAST(j.value AS uniqueidentifier) WHERE ISNULL(a.IsDeleted, 0) = 0)
            THROW 51704, N'Ban Giám đốc phải có ít nhất một người.', 1;
        IF OBJECT_ID('dbo.HT_CAUHINH_CHUNG_LS') IS NULL
            CREATE TABLE dbo.HT_CAUHINH_CHUNG_LS (Id bigint IDENTITY PRIMARY KEY, Khoa varchar(100) NOT NULL, GiaTriCu nvarchar(max) NULL, GiaTriMoi nvarchar(max) NULL, NguoiSua varchar(256) NULL, NgaySua datetime NOT NULL DEFAULT GETDATE());
        INSERT dbo.HT_CAUHINH_CHUNG_LS (Khoa, GiaTriCu, GiaTriMoi, NguoiSua) SELECT @iKhoa, (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa), @iGiaTri, @iUserName;
    END
    UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @iGiaTri, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE Khoa = @iKhoa;
    IF @@ROWCOUNT = 0 INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, NguoiSua) VALUES (@iKhoa, @iGiaTri, @iUserName);
    SELECT Khoa, GiaTri, NgaySua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = @iKhoa;
END

GO

/* Đã chạy DEV QUANLYDUAN_2024_DEV 12/12/2026 (claude:tuanthu-1212) + _saisot_12-12_sinh.py DEV; thử 20 ca trong giao dịch huỷ (cách cũ/mới, đổi phụ trách chính + chặn quyền + lý do, xếp hạng công khai/ẩn, chuỗi, chào tuần + chống trùng, sai sót ngày tương lai, lịch sử cấu hình). md5 DEV: fn_CL_TuanThuCC_CauHinh B3C20E5E · fn_CL_ThieuCCDuAn_QuanLy E77B8A9A · fn_CL_ThieuCCDuAn_TrachNhiem 0A44B8C7 · fn_CL_ThieuCCDuAn_Ngay B489DC76 · fn_CL_TuanThuCC 010B9BAC · fn_CL_TuanThuCC_XepHang 0A52540F · fn_CL_TuanThuCC_Chuoi 3F65AC95 · sp_CL_ThieuCCDuAn 81856F78 · sp_CL_TuanThuCC_ChaoTuan CD5A722A · sp_HT_CauHinhChung_Luu 392AEACC · sp_CL_SAISOT 2B0CD7C4 · sp_CL_SAISOT_Quet 59522D0A.
   PROD QUANLYDUAN_2024 ✓ 12/12/2026 08:20 (chủ dự án «Chạy PROD»): SQL + _saisot_12-12_sinh.py + cogimoi; md5 12/12 khớp DEV. Sao lưu điểm _bk_HR_DIEMTHANG_tuanthu_20261212 (264 dòng 2026). Tính lại sp_DIEMTHANG_Tinh theo từng tài khoản 19 cặp người × tháng có THIEU_CC_DUAN → mọi khoản trừ hồi tố về 0; caotvt T10 sửa tay giữ phần trưởng phòng (chế độ một tài khoản làm mất #nv — lỗi sẵn có của SP). */

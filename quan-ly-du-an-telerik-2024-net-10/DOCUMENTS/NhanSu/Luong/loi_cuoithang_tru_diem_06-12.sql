/* =====================================================================================================================
   06/12/2026 — LỖI VIỆC CHỐT CUỐI THÁNG → TRỪ ĐIỂM THÁNG (tiêu chí LOI_CUOITHANG). KHÔNG trừ tiền trực tiếp.
   Chủ dự án quyết (06/12): lỗi khi chốt sổ cuối tháng («Việc cuối tháng» — thanh tab QLCV, sp_CV_CUOITHANG, trước đây chỉ ĐẾM)
   sẽ trừ điểm tháng của người phụ trách, đi chung cơ chế điểm tháng (Điểm tháng · tích luỹ · thưởng năm).
   - Lỗi = đúng cách sp_CV_CUOITHANG gán «TinhLoi»: việc kỳ T trễ hạn (chưa xong mà quá hạn / xong sau hạn), cách xử lý trễ = «Tính lỗi»,
     quản lý chưa bỏ lỗi, không phải «không phát sinh»; người = người của kỳ (CV_CUOITHANG_KQ.NguoiId) hoặc người của mẫu.
     Một nguồn: dbo.fn_CV_CUOITHANG_LoiThang(@Nam, @Thang). Kỳ T (yyyy-MM) = tháng điểm T.
   - Mức trừ: thang điểm (bảng cấu hình tiêu chí sẵn có HR_DANHGIA_CAUHINH Ma DIEMTHANG, mảng $.tru) mục
       {"ma":"LOI_CUOITHANG","diem":2,"tran":10,"nguon":"CUOITHANG"}  → −2 điểm/lỗi, trần −10/tháng.
     Script tạo PHIÊN BẢN THANG ĐIỂM MỚI (bản hiệu lực 12/2026 + mục trên, hiệu lực từ 01/12/2026) — không sửa phiên bản đã dùng.
     Đổi mức: sửa ở màn Điểm đánh giá › Thang điểm (tạo phiên bản mới); diem = 0 → tắt. Thang điểm thiếu mục → mặc định 2 / 10
     (dbo.fn_CV_CUOITHANG_MucTru, dùng chung cho sp_DIEMTHANG_Tinh và màn Việc cuối tháng).
   - sp_DIEMTHANG_Tinh: thêm dòng TRU 'LOI_CUOITHANG' (SoLan = số lỗi, Diem = min(số lỗi × điểm, trần)) — đi chung tổng trừ, điểm tối thiểu,
     miễn trừ (chấm tay MIEN), điều chỉnh tay TC:TRU:LOI_CUOITHANG + lịch sử + phục hồi (HR_DIEMTHANG_DIEUCHINH) như mọi tiêu chí;
     người chỉ có lỗi cuối tháng (không việc/giờ) cũng được tính điểm tháng. Tháng điểm đã chốt: SP vốn bỏ qua → không đổi.
     Không có lỗi → điểm y hệt bản trước.
   - sp_CV_CUOITHANG: lệnh ds trả thêm DiemMoiLoi/TranLoi, mỗi dòng DiemTru + ThangDiemChot, mỗi người DiemTruKy/ThangDiemChot/DiemTruDaGhi;
     KHOÁ khi tháng điểm của người phụ trách đã chốt (THROW 51811): bỏ lỗi / tính lại lỗi, đánh dấu xong/không phát sinh/mở lại làm đổi lỗi;
     sửa người ở mẫu không chuyển việc tính lỗi của kỳ đã chốt điểm.
   Idempotent (CREATE OR ALTER; phiên bản thang điểm chỉ thêm khi chưa có mục LOI_CUOITHANG). Tham số SP KHÔNG đổi.
   Sao lưu trước khi sửa + cách phục hồi: _saoluu_loi_cuoithang_tru_diem_truoc_06-12.sql

   MD5 OBJECT_DEFINITION (HASHBYTES MD5, nvarchar UTF-16LE):
     TRƯỚC — DEV = PROD:  sp_DIEMTHANG_Tinh B32FE0410B9F30BD3B65847BAB82BFA9 · sp_CV_CUOITHANG 2B2C4D42F002042EBE3C7C3DD54670FE
                          fn_CV_CUOITHANG_MucTru / fn_CV_CUOITHANG_LoiThang: chưa có
     SAU  — DEV 06/12/2026: sp_DIEMTHANG_Tinh AAB8A932B74F682DFA0BC6C38FF4F389 · sp_CV_CUOITHANG BC85E442317299C28021985EB6FBEA1D
                          fn_CV_CUOITHANG_MucTru 7DE9333E61DEE63790D253258F204575 · fn_CV_CUOITHANG_LoiThang CD0230359172DB1FFD77C4DE8613CF52
                          + HR_DANHGIA_CAUHINH DIEMTHANG phiên bản 2 (hiệu lực 01/12/2026, NguoiTao script-06-12)
   KIỂM DEV 06/12: điểm 24 người·tháng (12 tháng 2026, @iGhi=0) trước/sau: 0 lệch khi không có lỗi; giả lập lỗi kỳ 2026-11 → chỉ 4 người có lỗi đổi
     (−2 · −10 trần với 7 lỗi · −2 chỉ việc xong trễ · người mới 98), điều chỉnh TC:TRU:LOI_CUOITHANG + phục hồi đúng, tháng đã chốt không đổi + khoá 51811;
     dữ liệu thử đã xoá.
   DEV: ĐÃ CHẠY 06/12/2026.
   PROD: ĐÃ CHẠY 06/12/2026 — md5 4/4 DEV = PROD, thang điểm phiên bản 2 (script-06-12) đã thêm; sao lưu loi_cuoithang_tru_diem_PROD_saoluu_truoc_06-12.sql.
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
/* Mức trừ mỗi lỗi việc cuối tháng: thang điểm hiệu lực tại @iNgay, mục $.tru ma LOI_CUOITHANG (diem, tran).
   Thang điểm chưa khai báo → mặc định 2 điểm/lỗi, trần 10 điểm/tháng. diem = 0 → tắt (không trừ). tran trống → không trần. */
CREATE OR ALTER FUNCTION dbo.fn_CV_CUOITHANG_MucTru (@iNgay date)
RETURNS TABLE AS RETURN
    SELECT CAST(CASE WHEN x.ma IS NULL THEN 2 ELSE ABS(ISNULL(x.diem, 0)) END AS decimal(9,2)) DiemMoiLoi,
           CAST(CASE WHEN x.ma IS NULL THEN 10 ELSE ABS(x.[tran]) END AS decimal(9,2)) TranDiem
    FROM (SELECT 1 a) o
    OUTER APPLY (SELECT TOP (1) ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@iNgay)) c
    OUTER APPLY (SELECT TOP (1) j.ma, j.diem, j.[tran]
                 FROM OPENJSON(CASE WHEN ISJSON(c.ThamSoJson) = 1 THEN c.ThamSoJson END, '$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2)) j
                 WHERE j.ma = 'LOI_CUOITHANG') x;
GO
/* Số lỗi việc chốt cuối tháng theo người phụ trách của kỳ @iNam-@iThang — CÙNG định nghĩa «TinhLoi» của sp_CV_CUOITHANG (lệnh ds):
   trễ (chưa xong mà quá hạn / xong sau hạn) · cách xử lý trễ = LOI · quản lý chưa bỏ lỗi · không phải «không phát sinh»;
   người = người của kỳ (CV_CUOITHANG_KQ.NguoiId) hoặc người của mẫu; việc chưa gán người không tính. */
CREATE OR ALTER FUNCTION dbo.fn_CV_CUOITHANG_LoiThang (@iNam int, @iThang int)
RETURNS TABLE AS RETURN
    SELECT ISNULL(k.NguoiId, m.NguoiId) NguoiId, COUNT(*) SoLoi
    FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId
    WHERE k.Ky = CONVERT(char(7), DATEFROMPARTS(@iNam, @iThang, 1), 126)
      AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3
      AND ((k.TrangThai = 0 AND k.HanChot < CAST(GETDATE() AS date)) OR (k.TrangThai = 1 AND CAST(k.NgayXong AS date) > k.HanChot))
      AND ISNULL(k.NguoiId, m.NguoiId) IS NOT NULL
    GROUP BY ISNULL(k.NguoiId, m.NguoiId);
GO
/* Thang điểm: thêm tiêu chí trừ LOI_CUOITHANG vào bảng cấu hình tiêu chí sẵn có (HR_DANHGIA_CAUHINH Ma DIEMTHANG, mảng $.tru).
   KHÔNG sửa phiên bản đã dùng tính điểm: tạo PHIÊN BẢN MỚI = bản hiệu lực tháng 12/2026 + mục mới, hiệu lực từ 01/12/2026 (kỳ bắt đầu theo dõi việc cuối tháng).
   Đã có phiên bản chứa LOI_CUOITHANG → bỏ qua (idempotent). Có phiên bản hiệu lực sau 01/12/2026 → dừng, xử lý tay. */
IF NOT EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted,0) = 0 AND ThamSoJson LIKE N'%"LOI_CUOITHANG"%')
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted,0) = 0 AND HieuLucTu > '2026-12-01')
        THROW 52201, N'Có phiên bản thang điểm hiệu lực sau 01/12/2026 — thêm mục LOI_CUOITHANG bằng tay ở màn Thang điểm.', 1;
    DECLARE @tdJs nvarchar(max), @tdTen nvarchar(500), @tdPb int;
    SELECT TOP (1) @tdJs = h.ThamSoJson, @tdTen = h.Ten FROM dbo.HR_DANHGIA_CAUHINH h
    JOIN dbo.fn_DIEMTHANG_CauHinh('2026-12-31') f ON f.Id = h.Id;
    IF @tdJs IS NULL THROW 52202, N'Chưa có thang điểm DIEMTHANG hiệu lực 12/2026.', 1;
    SELECT @tdPb = MAX(PhienBan) + 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG';
    INSERT INTO dbo.HR_DANHGIA_CAUHINH (Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, NguoiTao)
    VALUES ('DIEMTHANG', @tdTen, @tdPb, '2026-12-01',
            JSON_MODIFY(@tdJs, 'append $.tru', JSON_QUERY(N'{"ma":"LOI_CUOITHANG","ten":"Lỗi việc chốt cuối tháng (trễ hạn, tính lỗi)","diem":2,"tran":10,"nguon":"CUOITHANG","moTa":"Mỗi việc chốt cuối tháng của người phụ trách bị trễ hạn, cách xử lý «Tính lỗi», quản lý chưa bỏ lỗi — kỳ việc = tháng điểm. Chỉ trừ điểm tháng, không trừ tiền trực tiếp."}')),
            N'06/12/2026: thêm tiêu chí trừ «Lỗi việc chốt cuối tháng» (LOI_CUOITHANG −2 điểm/lỗi, trần 10/tháng); các mục khác giữ nguyên phiên bản trước', 'script-06-12');
END
GO

/* 06/12/2026 (lần 2) — thêm tiêu chí LOI_CUOITHANG: mỗi lỗi việc chốt cuối tháng (sp_CV_CUOITHANG, fn_CV_CUOITHANG_LoiThang) của người phụ trách
   trừ điểm theo thang điểm ($.tru ma LOI_CUOITHANG; chưa khai báo → −2/lỗi, trần 10 — fn_CV_CUOITHANG_MucTru). Không lỗi → số y như bản trước.
   Bản trước: _saoluu_loi_cuoithang_tru_diem_truoc_06-12.sql */
/* 06/12/2026 — thêm CHẤM SAO công việc (DUAN_CONGVIEC_SAO, fn_QCV_SAO_Bang): sao Kết quả → tiêu chí KETQUA_SAO (bình quân theo giờ, nội suy,
   cộng trong trần tranCong / trừ thẳng); sao Độ khó → hệ số nhân giờ tích luỹ (GioQD). Không có sao → số y như bản cũ. Bản cũ: _saoluu_sp_DIEMTHANG_Tinh_truoc_06-12.sql
   ---------- 4. Tính điểm tháng (tất cả hoặc 1 người). Tháng đã chốt thì không tính lại. @iGhi = 0 chỉ xem trước. ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_Tinh
    @iNam int, @iThang int, @iTaiKhoanId uniqueidentifier = NULL, @iGhi bit = 1
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tu date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @den date = EOMONTH(@tu), @denEx datetime = DATEADD(DAY, 1, CAST(EOMONTH(@tu) AS datetime));
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @chId uniqueidentifier, @pb int, @js nvarchar(max);
    SELECT @chId = Id, @pb = PhienBan, @js = ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den);
    IF @js IS NULL THROW 52001, N'Chưa có thang điểm DIEMTHANG hiệu lực cho tháng này.', 1;

    DECLARE @goc decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemGoc'),100), @tranCong decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tranCong'),20),
            @min decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemToiThieu'),0), @tyLe bit = CASE WHEN JSON_VALUE(@js,'$.chuanHoa') = 'TYLE' THEN 1 ELSE 0 END,
            @dmg decimal(9,4) = ISNULL(JSON_VALUE(@js,'$.tichLuy.diemMoiGio'),1), @nhan bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.nhanHeSo') = 'false' THEN 0 ELSE 1 END,
            @chiDuyet bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.chiGioDaDuyet') = 'false' THEN 0 ELSE 1 END,
            @knNgay int = ISNULL(JSON_VALUE(@js,'$.khieuNaiNgay'),5);
    DECLARE @tc TABLE (Nhom varchar(4), Ma varchar(30), Diem decimal(9,2), TranDiem decimal(9,2) NULL, Nguon varchar(20));
    INSERT INTO @tc SELECT 'CONG', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.cong') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    INSERT INTO @tc SELECT 'TRU', ma, diem, [tran], nguon FROM OPENJSON(@js,'$.tru') WITH (ma varchar(30), diem decimal(9,2), [tran] decimal(9,2), nguon varchar(20));
    DECLARE @loi1 decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tru[2].diemMucDo."1"'), 3);
    SELECT @loi1 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."1"') AS decimal(9,2)), 3) FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    DECLARE @loi2 decimal(9,2) = 2, @loi3 decimal(9,2) = 1;
    SELECT @loi2 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."2"') AS decimal(9,2)), 2), @loi3 = ISNULL(TRY_CAST(JSON_VALUE(value,'$.diemMucDo."3"') AS decimal(9,2)), 1)
    FROM OPENJSON(@js,'$.tru') WHERE JSON_VALUE(value,'$.ma') = 'LOI';
    -- 06/12/2026: bảng quy đổi sao (thang điểm $.saoDanhGia, thiếu thì mặc định); $.saoDanhGia.bat = false để tắt
    DECLARE @saoBat bit = CASE WHEN JSON_VALUE(@js,'$.saoDanhGia.bat') = 'false' THEN 0 ELSE 1 END;
    DECLARE @saoKQ TABLE (Sao int PRIMARY KEY, Diem decimal(9,4)); DECLARE @saoDK TABLE (Sao int PRIMARY KEY, HeSo decimal(9,4));
    INSERT INTO @saoKQ SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'ketQua';
    INSERT INTO @saoDK SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'doKho';
    -- 06/12/2026: mức trừ lỗi việc cuối tháng (thang điểm $.tru LOI_CUOITHANG; thiếu → 2 điểm/lỗi, trần 10; điểm 0 = tắt)
    DECLARE @lctDiem decimal(9,2), @lctTran decimal(9,2);
    SELECT @lctDiem = DiemMoiLoi, @lctTran = TranDiem FROM dbo.fn_CV_CUOITHANG_MucTru(@den);

    /* Người được tính: có việc hoàn thành / giờ công / chấm tay trong tháng (hoặc chỉ 1 người) */
    CREATE TABLE #ng (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256), NhanSuId uniqueidentifier);
    INSERT INTO #ng
    SELECT t.Id, t.UserName, t.NhanSuId FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted,0) = 0 AND (@iTaiKhoanId IS NULL OR t.Id = @iTaiKhoanId)
      AND (@iTaiKhoanId IS NOT NULL
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = t.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0)
        OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY m WHERE m.TaiKhoanId = t.Id AND m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0)
        -- 06/12/2026: có lỗi việc cuối tháng của kỳ này
        OR (@lctDiem > 0 AND EXISTS (SELECT 1 FROM dbo.fn_CV_CUOITHANG_LoiThang(@iNam, @iThang) l WHERE l.NguoiId = t.Id)));
    -- tháng đã chốt: bỏ qua
    DELETE n FROM #ng n JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = n.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 1;

    /* Việc hoàn thành trong tháng (không tính việc "Nhập liệu" tự sinh — luôn đúng hạn) */
    CREATE TABLE #cv (TaiKhoanId uniqueidentifier, CongViecId uniqueidentifier, Tre int NULL, CoLoi bit, CoOT bit, SaoKQ tinyint NULL, TrongSo decimal(12,2) NULL);
    INSERT INTO #cv (TaiKhoanId, CongViecId, Tre, CoLoi, CoOT)
    SELECT c.NguoiThucHienId, c.Id,
           CASE WHEN c.DuKienDenNgay IS NULL THEN NULL ELSE DATEDIFF(DAY, CAST(c.DuKienDenNgay AS date), CAST(ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) AS date)) END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0) THEN 1 ELSE 0 END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.IsOT = 1 AND ISNULL(d.SoGioCong,0) > 0) THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ng n ON n.TaiKhoanId = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6
      AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);
    -- 06/12/2026: sao Kết quả của việc + trọng số = giờ người thực hiện đã ghi cho việc (không có giờ → 1)
    UPDATE x SET SaoKQ = s.KetQua,
           TrongSo = ISNULL(NULLIF((SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ng n ON n.UserName = d.NguoiTao
                                    WHERE d.CongViecId = x.CongViecId AND n.TaiKhoanId = x.TaiKhoanId AND ISNULL(d.IsDeleted,0) = 0), 0), 1)
    FROM #cv x JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = x.CongViecId
    WHERE @saoBat = 1 AND s.KetQua BETWEEN 1 AND 5;

    /* Số liệu tự động theo người */
    CREATE TABLE #sl (TaiKhoanId uniqueidentifier PRIMARY KEY, SoViec int, SoCoHan int, DungHan int, SomHan int, Tre13 int, Tre3 int, KhongLoi int, OT int,
                      Loi1 int, Loi2 int, Loi3 int, TraVe int, QuaHan int, NoiQuy int, NgayNghi decimal(9,2) NULL, GioChoDuyet decimal(12,2) NULL,
                      SoViecSao int NULL, SaoKQTB decimal(9,2) NULL);
    INSERT INTO #sl (TaiKhoanId, SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet)
    SELECT n.TaiKhoanId,
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre IS NOT NULL),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre < 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre BETWEEN 1 AND 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre > 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoLoi = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoOT = 1),
        -- lỗi ghi nhận trong tháng trên việc của người này, theo mức độ (1 nghiêm trọng · 2 bình thường · 3 không nghiêm trọng)
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND l.MucDoId = 1),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND ISNULL(l.MucDoId,2) = 2),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND l.MucDoId = 3),
        -- trả về: chờ duyệt (4) → đang làm/đã giao/lỗi (2,3,5) trong lịch sử
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2,3,5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx),
        -- quá hạn không báo cáo: việc chưa hoàn thành, hạn rơi trong tháng (đã qua), không có dòng báo cáo nào từ ngày hạn
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId NOT IN (6) AND c.DuKienDenNgay IS NOT NULL
            AND CAST(c.DuKienDenNgay AS date) BETWEEN @tu AND CASE WHEN @den < @homNay THEN @den ELSE DATEADD(DAY,-1,@homNay) END
            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayTao >= CAST(c.DuKienDenNgay AS date))),
        -- nội quy: bảng chấm công tháng
        ISNULL((SELECT TOP 1 CASE WHEN b.CoViPhamNoiQuy = 1 THEN 1 ELSE 0 END FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0), 0),
        (SELECT TOP 1 ISNULL(b.SoNgayPhepNam,0) + ISNULL(b.SoNgayPhepKhongLuong,0) FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0),
        -- giờ công chưa duyệt trong tháng (chưa vào điểm tích luỹ khi cấu hình chỉ tính giờ đã duyệt)
        (SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = n.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.DuyetGio,0) <> 1 AND ISNULL(d.SoGioCong,0) > 0)
    FROM #ng n;
    UPDATE s SET SoViecSao = a.n, SaoKQTB = a.tb
    FROM #sl s JOIN (SELECT TaiKhoanId, COUNT(*) n, CAST(SUM(SaoKQ * TrongSo) / SUM(TrongSo) AS decimal(9,2)) tb FROM #cv WHERE SaoKQ IS NOT NULL GROUP BY TaiKhoanId) a ON a.TaiKhoanId = s.TaiKhoanId;

    /* Điểm từng tiêu chí tự động. TYLE: nhóm cộng = tỷ lệ việc đạt × trần; nhóm trừ: theo lần × điểm, có trần. */
    CREATE TABLE #d (TaiKhoanId uniqueidentifier, Nhom varchar(4), Ma varchar(30), SoLan decimal(9,2), Diem decimal(9,2));
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'CONG', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0
                WHEN @tyLe = 1 THEN ROUND(CASE WHEN v.MauSo > 0 THEN v.SoLan * 1.0 / v.MauSo ELSE 0 END * ISNULL(t.TranDiem, t.Diem * v.SoLan), 2)
                ELSE CASE WHEN t.TranDiem IS NULL THEN t.Diem * v.SoLan WHEN t.Diem * v.SoLan > t.TranDiem THEN t.TranDiem ELSE t.Diem * v.SoLan END END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'DUNGHAN' THEN s.DungHan WHEN 'SOMHAN' THEN s.SomHan WHEN 'KHONGLOI' THEN s.KhongLoi WHEN 'OT' THEN s.OT ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'DUNGHAN' THEN s.SoCoHan WHEN 'SOMHAN' THEN s.SoCoHan ELSE s.SoViec END MauSo) v
    WHERE t.Nhom = 'CONG' AND t.Nguon = 'TUDONG';
    INSERT INTO #d
    SELECT s.TaiKhoanId, 'TRU', t.Ma, v.SoLan,
           CASE WHEN v.SoLan <= 0 THEN 0 WHEN t.TranDiem IS NOT NULL AND v.Diem > t.TranDiem THEN t.TranDiem ELSE v.Diem END
    FROM #sl s CROSS JOIN @tc t
    CROSS APPLY (SELECT CASE t.Ma WHEN 'TRE13' THEN s.Tre13 WHEN 'TRE3' THEN s.Tre3 WHEN 'LOI' THEN s.Loi1 + s.Loi2 + s.Loi3 WHEN 'TRAVE' THEN s.TraVe WHEN 'QUAHAN' THEN s.QuaHan WHEN 'NOIQUY' THEN s.NoiQuy ELSE 0 END SoLan,
                        CASE t.Ma WHEN 'LOI' THEN s.Loi1 * @loi1 + s.Loi2 * @loi2 + s.Loi3 * @loi3
                                  WHEN 'TRE13' THEN s.Tre13 * t.Diem WHEN 'TRE3' THEN s.Tre3 * t.Diem WHEN 'TRAVE' THEN s.TraVe * t.Diem
                                  WHEN 'QUAHAN' THEN s.QuaHan * t.Diem WHEN 'NOIQUY' THEN s.NoiQuy * t.Diem ELSE 0 END Diem) v
    WHERE t.Nhom = 'TRU' AND t.Nguon IN ('TUDONG','CHAMCONG');
    -- 06/12/2026: KETQUA_SAO — sao Kết quả bình quân theo giờ, nội suy giữa 2 mức sao (vd 4,5★ = giữa +2 và +5); dương vào nhóm cộng (chung trần), âm vào nhóm trừ
    INSERT INTO #d
    SELECT s.TaiKhoanId, CASE WHEN v.Diem < 0 THEN 'TRU' ELSE 'CONG' END, 'KETQUA_SAO', s.SoViecSao, ABS(v.Diem)
    FROM #sl s JOIN @saoKQ a ON a.Sao = FLOOR(s.SaoKQTB) LEFT JOIN @saoKQ b ON b.Sao = a.Sao + 1
    CROSS APPLY (SELECT CAST(ROUND(a.Diem + (s.SaoKQTB - a.Sao) * (ISNULL(b.Diem, a.Diem) - a.Diem), 2) AS decimal(9,2)) Diem) v
    WHERE s.SoViecSao > 0;
    -- 06/12/2026: LOI_CUOITHANG — mỗi lỗi việc chốt cuối tháng (kỳ = tháng điểm) × điểm/lỗi, có trần; miễn trừ / điều chỉnh TC:TRU:LOI_CUOITHANG như tiêu chí khác
    INSERT INTO #d
    SELECT n.TaiKhoanId, 'TRU', 'LOI_CUOITHANG', l.SoLoi,
           CASE WHEN @lctTran IS NOT NULL AND l.SoLoi * @lctDiem > @lctTran THEN @lctTran ELSE l.SoLoi * @lctDiem END
    FROM #ng n JOIN dbo.fn_CV_CUOITHANG_LoiThang(@iNam, @iThang) l ON l.NguoiId = n.TaiKhoanId
    WHERE @lctDiem > 0 AND l.SoLoi > 0;

    /* Chấm tay trong tháng: CONG/TRU (áp trần theo tiêu chí), MIEN (hoàn điểm trừ), PL (Phụ lục I), LIET */
    CREATE TABLE #m (TaiKhoanId uniqueidentifier, Loai varchar(10), TieuChi varchar(30), SoLan int, Diem decimal(9,2));
    INSERT INTO #m SELECT m.TaiKhoanId, m.Loai, m.TieuChi, SUM(m.SoLan), SUM(m.Diem) FROM dbo.HR_DIEMTHANG_CHAMTAY m JOIN #ng n ON n.TaiKhoanId = m.TaiKhoanId
    WHERE m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0 GROUP BY m.TaiKhoanId, m.Loai, m.TieuChi;
    INSERT INTO #d
    SELECT m.TaiKhoanId, CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END, m.TieuChi, m.SoLan,
           CASE WHEN t.TranDiem IS NOT NULL AND ABS(m.Diem) > t.TranDiem THEN t.TranDiem ELSE ABS(m.Diem) END
    FROM #m m LEFT JOIN @tc t ON t.Ma = m.TieuChi AND t.Nhom = CASE m.Loai WHEN 'CONG' THEN 'CONG' ELSE 'TRU' END
    WHERE m.Loai IN ('CONG','TRU');
    -- miễn trừ: giảm điểm trừ tự động của tiêu chí tương ứng (không âm)
    UPDATE d SET Diem = CASE WHEN d.Diem - m.Diem < 0 THEN 0 ELSE d.Diem - m.Diem END
    FROM #d d JOIN #m m ON m.TaiKhoanId = d.TaiKhoanId AND m.Loai = 'MIEN' AND m.TieuChi = d.Ma AND d.Nhom = 'TRU';

    /* Điều chỉnh của lãnh đạo phòng (đang áp dụng): ghi đè điểm từng tiêu chí; giữ số hệ thống tính trong cột Goc */
    CREATE TABLE #dc (TaiKhoanId uniqueidentifier, Truong varchar(60), GiaTri decimal(14,2), Nguoi varchar(256), Ngay datetime, LyDo nvarchar(1000));
    INSERT INTO #dc SELECT c.TaiKhoanId, c.Truong, c.GiaTriMoi, c.NguoiSua, c.NgaySua, c.LyDo FROM dbo.HR_DIEMTHANG_DIEUCHINH c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
    WHERE c.Nam = @iNam AND c.Thang = @iThang AND c.TrangThai = 1;
    ALTER TABLE #d ADD Goc decimal(9,2) NULL;
    UPDATE #d SET Goc = Diem;
    INSERT INTO #d (TaiKhoanId, Nhom, Ma, SoLan, Diem, Goc)
    SELECT c.TaiKhoanId, PARSENAME(REPLACE(c.Truong, ':', '.'), 2), PARSENAME(REPLACE(c.Truong, ':', '.'), 1), 0, 0, 0
    FROM #dc c WHERE c.Truong LIKE 'TC:%' AND NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = c.TaiKhoanId AND 'TC:' + d.Nhom + ':' + d.Ma = c.Truong);
    UPDATE d SET Diem = ABS(c.GiaTri) FROM #d d JOIN #dc c ON c.TaiKhoanId = d.TaiKhoanId AND c.Truong = 'TC:' + d.Nhom + ':' + d.Ma;

    /* Phụ lục I: tự động từ bảng chấm công (nghỉ phép) khi có dữ liệu và quản lý chưa chấm tiêu chí này */
    CREATE TABLE #pl (TaiKhoanId uniqueidentifier, TieuChi varchar(30), Diem decimal(9,2));
    INSERT INTO #pl SELECT m.TaiKhoanId, m.TieuChi, m.Diem FROM #m m WHERE m.Loai = 'PL';
    DECLARE @plNghiCong decimal(9,2) = 4, @plNghiTru decimal(9,2) = 5;
    SELECT @plNghiCong = ISNULL(TRY_CAST(JSON_VALUE(value,'$.cong') AS decimal(9,2)),4), @plNghiTru = ISNULL(TRY_CAST(JSON_VALUE(value,'$.tru') AS decimal(9,2)),5)
    FROM OPENJSON(@js,'$.phuLuc') WHERE JSON_VALUE(value,'$.ma') = 'PL_NGHIPHEP';
    INSERT INTO #pl
    SELECT s.TaiKhoanId, 'PL_NGHIPHEP', CASE WHEN s.NgayNghi = 0 THEN @plNghiCong WHEN s.NgayNghi > 1 THEN -@plNghiTru * CEILING(s.NgayNghi - 1) ELSE 0 END
    FROM #sl s WHERE s.NgayNghi IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #m m WHERE m.TaiKhoanId = s.TaiKhoanId AND m.Loai = 'PL' AND m.TieuChi = 'PL_NGHIPHEP');

    /* Giờ công trong tháng theo dự án (chỉ giờ đã duyệt nếu cấu hình) */
    -- 06/12/2026: GioQD = giờ × hệ số sao Độ khó của việc (chưa chấm = ×1) — dùng tính điểm tích luỹ; GioCong vẫn là giờ thật
    CREATE TABLE #gio (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Gio decimal(12,2), GioQD decimal(12,2));
    INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD)
    SELECT n.TaiKhoanId, c.DuAnId, SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))),
           ROUND(SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2)) * ISNULL(h.HeSo, 1)), 2)
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
    LEFT JOIN dbo.DUAN_CONGVIEC_SAO sk ON sk.CongViecId = c.Id AND @saoBat = 1
    LEFT JOIN @saoDK h ON h.Sao = sk.DoKho
    JOIN #ng n ON n.UserName = d.NguoiTao
    WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
      AND (@chiDuyet = 0 OR d.DuyetGio = 1)
    GROUP BY n.TaiKhoanId, c.DuAnId;

    /* Tổng hợp */
    CREATE TABLE #kq (TaiKhoanId uniqueidentifier PRIMARY KEY, Cong decimal(9,2), Tru decimal(9,2), PL decimal(9,2), Diem decimal(9,2), XepLoai varchar(2), Liet bit, SoViec int, Gio decimal(12,2), HeSo decimal(9,4), TichLuy decimal(14,2), ChiTiet nvarchar(max), GioQD decimal(12,2) NULL);
    INSERT INTO #kq (TaiKhoanId, Cong, Tru, PL, Liet, SoViec, Gio, GioQD)
    SELECT n.TaiKhoanId,
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'CONG'), 0),
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'TRU'), 0),
        ISNULL((SELECT SUM(Diem) FROM #pl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        CASE WHEN EXISTS (SELECT 1 FROM #m WHERE TaiKhoanId = n.TaiKhoanId AND Loai = 'LIET') THEN 1 ELSE 0 END,
        ISNULL((SELECT SoViec FROM #sl WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(Gio) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0),
        ISNULL((SELECT SUM(GioQD) FROM #gio WHERE TaiKhoanId = n.TaiKhoanId), 0)
    FROM #ng n;
    -- điều chỉnh giờ công tính tích luỹ: chia lại theo tỷ lệ giờ từng dự án
    ALTER TABLE #kq ADD GioGoc decimal(12,2) NULL, DiemGocTinh decimal(9,2) NULL;
    UPDATE #kq SET GioGoc = Gio;
    UPDATE k SET Gio = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'GIOCONG';
    UPDATE #kq SET GioQD = CASE WHEN GioGoc > 0 THEN ROUND(GioQD * Gio / GioGoc, 2) ELSE Gio END WHERE Gio <> GioGoc;
    UPDATE g SET Gio = ROUND(g.Gio * k.Gio / NULLIF(k.GioGoc, 0), 2), GioQD = ROUND(g.GioQD * k.Gio / NULLIF(k.GioGoc, 0), 2) FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId WHERE k.Gio <> k.GioGoc AND k.GioGoc > 0;
    -- phần cộng (tiêu chí cộng + Phụ lục dương) chung trần tranCong; Phụ lục âm trừ thẳng
    UPDATE #kq SET Diem = @goc
        + CASE WHEN Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END > @tranCong THEN @tranCong ELSE Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END END
        - Tru + CASE WHEN PL < 0 THEN PL ELSE 0 END;
    UPDATE #kq SET Diem = CASE WHEN Diem < @min THEN @min ELSE Diem END;
    -- điều chỉnh điểm cuối tháng (ghi đè sau cùng)
    UPDATE #kq SET DiemGocTinh = Diem;
    UPDATE k SET Diem = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'DIEM';
    UPDATE k SET XepLoai = CASE WHEN k.Liet = 1 THEN 'F' ELSE x.ma END
    FROM #kq k OUTER APPLY (SELECT TOP 1 ma FROM OPENJSON(@js,'$.xepLoai') WITH (tu decimal(9,2), ma varchar(2)) WHERE k.Diem >= tu ORDER BY tu DESC) x;
    UPDATE #kq SET HeSo = CASE WHEN @nhan = 1 THEN Diem / 100.0 ELSE 1 END;
    UPDATE #kq SET TichLuy = ROUND(GioQD * @dmg * HeSo, 2);
    UPDATE k SET ChiTiet = (SELECT
            JSON_QUERY((SELECT Nhom, Ma, SoLan, Diem, Goc, CAST(CASE WHEN EXISTS (SELECT 1 FROM #dc c WHERE c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'TC:' + #d.Nhom + ':' + #d.Ma) THEN 1 ELSE 0 END AS bit) DaSua
                        FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND (Diem <> 0 OR SoLan <> 0 OR Goc <> 0) FOR JSON PATH)) AS TieuChi,
            JSON_QUERY((SELECT Truong, GiaTri, Nguoi, Ngay, LyDo FROM #dc WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS DieuChinh,
            k.GioGoc, k.DiemGocTinh, k.GioQD,
            JSON_QUERY((SELECT TieuChi, Diem FROM #pl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS PhuLuc,
            JSON_QUERY((SELECT SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet, SoViecSao, SaoKQTB FROM #sl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS SoLieu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM #kq k;

    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        MERGE dbo.HR_DIEMTHANG AS t
        USING #kq AS s ON t.TaiKhoanId = s.TaiKhoanId AND t.Nam = @iNam AND t.Thang = @iThang
        WHEN MATCHED AND t.TrangThai = 0 THEN UPDATE SET CauHinhId = @chId, PhienBan = @pb, DiemGoc = @goc, DiemCong = s.Cong, DiemTru = s.Tru, DiemPhuLuc = s.PL, Diem = s.Diem,
             XepLoai = s.XepLoai, DiemLiet = s.Liet, SoViecHT = s.SoViec, GioCong = s.Gio, HeSo = s.HeSo, DiemTichLuy = s.TichLuy, ChiTietJson = s.ChiTiet, NgayTinh = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Id, TaiKhoanId, Nam, Thang, CauHinhId, PhienBan, DiemGoc, DiemCong, DiemTru, DiemPhuLuc, Diem, XepLoai, DiemLiet, SoViecHT, GioCong, HeSo, DiemTichLuy, ChiTietJson, TrangThai, NgayTinh)
             VALUES (NEWID(), s.TaiKhoanId, @iNam, @iThang, @chId, @pb, @goc, s.Cong, s.Tru, s.PL, s.Diem, s.XepLoai, s.Liet, s.SoViec, s.Gio, s.HeSo, s.TichLuy, s.ChiTiet, 0, GETDATE());
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN #kq k ON k.TaiKhoanId = d.TaiKhoanId
        WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        INSERT INTO dbo.HR_DIEMTHANG_DUAN (DiemThangId, DuAnId, GioCong, DiemTichLuy)
        SELECT d.Id, g.DuAnId, g.Gio, ROUND(g.GioQD * @dmg * k.HeSo, 2)
        FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = g.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0;
        COMMIT;
    END
    SELECT k.TaiKhoanId, n.UserName, k.Cong DiemCong, k.Tru DiemTru, k.PL DiemPhuLuc, k.Diem, k.XepLoai, k.Liet DiemLiet, k.SoViec, k.Gio GioCong, k.HeSo, k.TichLuy DiemTichLuy, k.ChiTiet ChiTietJson
    FROM #kq k JOIN #ng n ON n.TaiKhoanId = k.TaiKhoanId ORDER BY k.Diem DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CV_CUOITHANG
    @iLenh   VARCHAR(30),
    @iJson   NVARCHAR(MAX) = N'{}',
    @iNguoi  NVARCHAR(100) = NULL,
    @iQuanLy BIT = 0                  -- 1: BE đã kiểm quyền Duyệt «Quản lý công việc» (hoặc ceo/admin)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF ISJSON(@iJson) <> 1 SET @iJson = N'{}';
    DECLARE @lenh VARCHAR(30) = LOWER(LTRIM(RTRIM(@iLenh)));
    DECLARE @TkId UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND IsDeleted = 0);
    IF dbo.fn_HT_LaCeo(@iNguoi) = 1 SET @iQuanLy = 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Ky CHAR(7) = JSON_VALUE(@iJson, '$.Ky');
    IF @Ky IS NULL OR TRY_CAST(@Ky + '-01' AS DATE) IS NULL
        SET @Ky = CONVERT(CHAR(7), CASE WHEN DAY(@HomNay) <= 20 THEN DATEADD(MONTH, -1, @HomNay) ELSE @HomNay END, 126);
    DECLARE @d1 DATE = CAST(@Ky + '-01' AS DATE);
    DECLARE @KyBatDau CHAR(7) = ISNULL((SELECT JSON_VALUE(GiaTri, '$.KyBatDau') FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_CUOITHANG' AND ISJSON(GiaTri) = 1), '2026-12');
    DECLARE @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
    DECLARE @old NVARCHAR(MAX);
    -- 06/12/2026: lỗi trừ điểm tháng (tiêu chí LOI_CUOITHANG) — mức theo thang điểm của tháng kỳ
    DECLARE @lctDiem DECIMAL(9,2), @lctTran DECIMAL(9,2), @chot BIT = 0;
    SELECT @lctDiem = DiemMoiLoi, @lctTran = TranDiem FROM dbo.fn_CV_CUOITHANG_MucTru(EOMONTH(@d1));

    IF @lenh = 'ds'
    BEGIN
        /* sinh kỳ (chỉ kỳ hiện tại / đã qua, không sinh trước cho tương lai xa) */
        IF @d1 <= DATEADD(MONTH, 1, @HomNay) AND @Ky >= @KyBatDau
            INSERT dbo.CV_CUOITHANG_KQ (MauId, Ky, NguoiId, NoiDung, HanChot, LoaiTre)
            SELECT m.Id, @Ky, m.NguoiId, m.NoiDung,
                   CASE WHEN m.HanNgay IS NULL THEN EOMONTH(@d1)
                        ELSE DATEADD(DAY, CASE WHEN m.HanNgay > DAY(EOMONTH(DATEADD(MONTH, CAST(m.HanThangSau AS INT), @d1))) THEN DAY(EOMONTH(DATEADD(MONTH, CAST(m.HanThangSau AS INT), @d1))) ELSE m.HanNgay END - 1,
                                     DATEADD(MONTH, CAST(m.HanThangSau AS INT), @d1)) END,
                   m.LoaiTre
            FROM dbo.CV_CUOITHANG_MAU m
            WHERE m.DangDung = 1 AND (m.ChuKy = 'THANG' OR (m.ChuKy = 'QUY' AND MONTH(@d1) IN (3, 6, 9, 12)))
              AND NOT EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_KQ k WHERE k.MauId = m.Id AND k.Ky = @Ky);

        DECLARE @cuaToi BIT = CASE WHEN JSON_VALUE(@iJson, '$.CuaToi') IN ('true', '1') OR @iQuanLy = 0 THEN 1 ELSE 0 END;
        DECLARE @nam INT = YEAR(@d1), @nuaDau BIT = CASE WHEN MONTH(@d1) <= 6 THEN 1 ELSE 0 END;
        ;WITH k AS (
            SELECT k.*, m.TenNguoi, m.Stt, m.ChuKy, m.XuLyTre, m.LienKet, m.NguoiId MauNguoiId,
                   Tre = CASE WHEN (k.TrangThai = 0 AND k.HanChot < @HomNay) OR (k.TrangThai = 1 AND CAST(k.NgayXong AS DATE) > k.HanChot) THEN 1 ELSE 0 END
            FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId)
        SELECT (SELECT
            Ky = @Ky, LaQuanLy = @iQuanLy, KyBatDau = @KyBatDau, DiemMoiLoi = @lctDiem, TranLoi = @lctTran,
            Dong = (SELECT k.Id, k.MauId, k.Ky, CAST(ISNULL(k.NguoiId, k.MauNguoiId) AS VARCHAR(36)) NguoiId,
                        COALESCE(NULLIF(LTRIM(CONCAT(t.HoLot, N' ', t.Ten)), N''), k.TenNguoi, N'(chưa gán)') TenNguoi, t.UserName,
                        k.Stt, k.NoiDung, k.ChuKy, k.HanChot, DATEDIFF(DAY, @HomNay, k.HanChot) ConNgay, k.LoaiTre, k.XuLyTre, k.LienKet,
                        k.TrangThai, k.NgayXong, k.NguoiXong, k.MinhChung, k.GhiChu, k.Tre,
                        TinhLoi = CASE WHEN k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END,
                        DiemTru = CASE WHEN k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 AND ISNULL(k.NguoiId, k.MauNguoiId) IS NOT NULL THEN @lctDiem ELSE 0 END,
                        ThangDiemChot = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = ISNULL(k.NguoiId, k.MauNguoiId) AND d.Nam = YEAR(@d1) AND d.Thang = MONTH(@d1) AND d.TrangThai = 1) THEN 1 ELSE 0 END,
                        k.BoLoi, k.LyDoBoLoi, k.NguoiBoLoi,
                        CuaToi = CASE WHEN ISNULL(k.NguoiId, k.MauNguoiId) = @TkId THEN 1 ELSE 0 END
                    FROM k LEFT JOIN dbo.TAIKHOAN t ON t.Id = ISNULL(k.NguoiId, k.MauNguoiId)
                    WHERE k.Ky = @Ky AND (@cuaToi = 0 OR ISNULL(k.NguoiId, k.MauNguoiId) = @TkId)
                    ORDER BY COALESCE(t.Ten, k.TenNguoi), k.Stt FOR JSON PATH, INCLUDE_NULL_VALUES),
            /* tổng lỗi theo người: kỳ này, nửa năm của kỳ, cả năm (chỉ đếm — không tự trừ thưởng) */
            /* 06/12/2026: + điểm tháng bị trừ (LOI_CUOITHANG) theo người: tạm tính theo mức hiện hành; tháng điểm đã chốt → số đã ghi */
            Loi = (SELECT x.*,
                       DiemTruKy = CAST(CASE WHEN x.NguoiId IS NULL THEN 0 WHEN @lctTran IS NOT NULL AND x.LoiKy * @lctDiem > @lctTran THEN @lctTran ELSE x.LoiKy * @lctDiem END AS DECIMAL(9,2)),
                       ThangDiemChot = CAST(CASE WHEN d.TrangThai = 1 THEN 1 ELSE 0 END AS BIT),
                       DiemTruDaGhi = (SELECT SUM(j.Diem) FROM OPENJSON(CASE WHEN ISJSON(d.ChiTietJson) = 1 THEN d.ChiTietJson END, '$.TieuChi') WITH (Nhom VARCHAR(4), Ma VARCHAR(30), Diem DECIMAL(9,2)) j WHERE j.Nhom = 'TRU' AND j.Ma = 'LOI_CUOITHANG')
                   FROM (SELECT CAST(ISNULL(k.NguoiId, k.MauNguoiId) AS VARCHAR(36)) NguoiId,
                       COALESCE(NULLIF(MAX(LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), N''), MAX(k.TenNguoi), N'(chưa gán)') TenNguoi,
                       SUM(CASE WHEN k.Ky = @Ky THEN 1 ELSE 0 END) TongKy,
                       SUM(CASE WHEN k.Ky = @Ky AND k.TrangThai IN (1, 3) THEN 1 ELSE 0 END) XongKy,
                       SUM(CASE WHEN k.Ky = @Ky AND k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END) LoiKy,
                       SUM(CASE WHEN LEFT(k.Ky, 4) = CAST(@nam AS CHAR(4)) AND ((@nuaDau = 1 AND RIGHT(k.Ky, 2) <= '06') OR (@nuaDau = 0 AND RIGHT(k.Ky, 2) > '06'))
                                 AND k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END) LoiNuaNam,
                       SUM(CASE WHEN LEFT(k.Ky, 4) = CAST(@nam AS CHAR(4)) AND k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END) LoiNam
                   FROM k LEFT JOIN dbo.TAIKHOAN t ON t.Id = ISNULL(k.NguoiId, k.MauNguoiId)
                   WHERE LEFT(k.Ky, 4) = CAST(@nam AS CHAR(4)) AND k.Ky <= @Ky AND (@cuaToi = 0 OR ISNULL(k.NguoiId, k.MauNguoiId) = @TkId)
                   GROUP BY ISNULL(k.NguoiId, k.MauNguoiId), CASE WHEN ISNULL(k.NguoiId, k.MauNguoiId) IS NULL THEN k.TenNguoi END
                   HAVING SUM(CASE WHEN k.Ky = @Ky THEN 1 ELSE 0 END) > 0) x
                   LEFT JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = TRY_CAST(x.NguoiId AS UNIQUEIDENTIFIER) AND d.Nam = YEAR(@d1) AND d.Thang = MONTH(@d1)
                   FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'xong'     -- đánh dấu xong / không phát sinh / mở lại (TrangThai 1 | 3 | 0)
    BEGIN
        DECLARE @chu UNIQUEIDENTIFIER, @mn UNIQUEIDENTIFIER;
        SELECT @chu = k.NguoiId, @mn = m.NguoiId FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId WHERE k.Id = @Id;
        IF @@ROWCOUNT = 0 THROW 51801, N'Không tìm thấy việc.', 1;
        IF @iQuanLy = 0 AND ISNULL(ISNULL(@chu, @mn), '00000000-0000-0000-0000-000000000000') <> ISNULL(@TkId, '00000000-0000-0000-0000-000000000001')
            THROW 51802, N'Chỉ người được giao hoặc người có quyền duyệt Quản lý công việc mới đánh dấu việc này.', 1;
        DECLARE @tt TINYINT = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.TrangThai') AS TINYINT), 1);
        IF @tt NOT IN (0, 1, 3) THROW 51803, N'Trạng thái không hợp lệ.', 1;
        -- 06/12/2026: tháng điểm của người phụ trách đã chốt → không cho đổi trạng thái làm thay đổi lỗi (lỗi đã trừ điểm tháng)
        SELECT @chot = CASE WHEN EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_KQ q JOIN dbo.CV_CUOITHANG_MAU qm ON qm.Id = q.MauId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = ISNULL(q.NguoiId, qm.NguoiId)
                AND d.Nam = TRY_CAST(LEFT(q.Ky, 4) AS INT) AND d.Thang = TRY_CAST(RIGHT(q.Ky, 2) AS INT) AND d.TrangThai = 1 WHERE q.Id = @Id AND q.LoaiTre = 'LOI') THEN 1 ELSE 0 END;
        IF @chot = 1 AND EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_KQ q WHERE q.Id = @Id AND q.BoLoi = 0
               AND CASE WHEN q.TrangThai <> 3 AND ((q.TrangThai = 0 AND q.HanChot < @HomNay) OR (q.TrangThai = 1 AND CAST(q.NgayXong AS DATE) > q.HanChot)) THEN 1 ELSE 0 END
                <> CASE WHEN @tt <> 3 AND ((@tt = 0 AND q.HanChot < @HomNay) OR (@tt = 1 AND CAST(CASE WHEN q.TrangThai = 0 THEN GETDATE() ELSE q.NgayXong END AS DATE) > q.HanChot)) THEN 1 ELSE 0 END)
            THROW 51811, N'Tháng điểm của người phụ trách đã chốt — thao tác này làm đổi lỗi đã trừ điểm, không thực hiện được (mở lại tháng điểm qua khiếu nại trước).', 1;
        SET @old = (SELECT * FROM dbo.CV_CUOITHANG_KQ WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRAN;
        UPDATE dbo.CV_CUOITHANG_KQ SET TrangThai = @tt,
            NgayXong = CASE WHEN @tt = 0 THEN NULL WHEN TrangThai = 0 THEN GETDATE() ELSE NgayXong END,
            NguoiXong = CASE WHEN @tt = 0 THEN NULL WHEN TrangThai = 0 THEN @iNguoi ELSE NguoiXong END,
            MinhChung = JSON_VALUE(@iJson, '$.MinhChung'), GhiChu = JSON_VALUE(@iJson, '$.GhiChu')
        WHERE Id = @Id;
        INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('KQ', @Id, CASE WHEN @tt = 0 THEN 'MO' ELSE 'XONG' END, @old, @iNguoi);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'boloi'    -- quản lý bỏ lỗi / tính lại lỗi (bắt buộc lý do khi bỏ)
    BEGIN
        IF @iQuanLy = 0 THROW 51804, N'Cần quyền duyệt Quản lý công việc.', 1;
        DECLARE @bo BIT = CASE WHEN JSON_VALUE(@iJson, '$.BoLoi') IN ('true', '1') THEN 1 ELSE 0 END;
        DECLARE @lyDo NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), '');
        IF @bo = 1 AND @lyDo IS NULL THROW 51805, N'Nhập lý do bỏ lỗi.', 1;
        SET @old = (SELECT * FROM dbo.CV_CUOITHANG_KQ WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @old IS NULL THROW 51801, N'Không tìm thấy việc.', 1;
        -- 06/12/2026: tháng điểm đã chốt → không bỏ lỗi / tính lại lỗi
        SELECT @chot = CASE WHEN EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_KQ q JOIN dbo.CV_CUOITHANG_MAU qm ON qm.Id = q.MauId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = ISNULL(q.NguoiId, qm.NguoiId)
                AND d.Nam = TRY_CAST(LEFT(q.Ky, 4) AS INT) AND d.Thang = TRY_CAST(RIGHT(q.Ky, 2) AS INT) AND d.TrangThai = 1 WHERE q.Id = @Id AND q.LoaiTre = 'LOI') THEN 1 ELSE 0 END;
        IF @chot = 1 THROW 51811, N'Tháng điểm của người phụ trách đã chốt — không bỏ lỗi / tính lại lỗi được (mở lại tháng điểm qua khiếu nại trước).', 1;
        BEGIN TRAN;
        UPDATE dbo.CV_CUOITHANG_KQ SET BoLoi = @bo, LyDoBoLoi = @lyDo, NguoiBoLoi = @iNguoi, NgayBoLoi = GETDATE() WHERE Id = @Id;
        INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('KQ', @Id, CASE WHEN @bo = 1 THEN 'BOLOI' ELSE 'TINHLOI' END, @old, @iNguoi);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'mau-ds'
    BEGIN
        SELECT (SELECT KyBatDau = @KyBatDau,
            Mau = (SELECT m.Id, CAST(m.NguoiId AS VARCHAR(36)) NguoiId, m.TenNguoi, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen,
                          m.Stt, m.NoiDung, m.ChuKy, m.HanNgay, m.HanThangSau, m.LoaiTre, m.XuLyTre, m.LienKet, m.DangDung, m.NguoiSua, m.NgaySua
                   FROM dbo.CV_CUOITHANG_MAU m LEFT JOIN dbo.TAIKHOAN t ON t.Id = m.NguoiId
                   ORDER BY m.DangDung DESC, COALESCE(t.Ten, m.TenNguoi), m.Stt FOR JSON PATH, INCLUDE_NULL_VALUES),
            TaiKhoan = (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen FROM dbo.TAIKHOAN t
                        WHERE t.IsDeleted = 0 AND ISNULL(t.IsActived, 1) = 1 ORDER BY t.Ten, t.HoLot FOR JSON PATH)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'mau-luu'
    BEGIN
        IF @iQuanLy = 0 THROW 51804, N'Cần quyền duyệt Quản lý công việc.', 1;
        DECLARE @Nd NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.NoiDung'))), '');
        IF @Nd IS NULL THROW 51806, N'Chưa nhập nội dung việc.', 1;
        DECLARE @Ck VARCHAR(10) = ISNULL(UPPER(JSON_VALUE(@iJson, '$.ChuKy')), 'THANG');
        IF @Ck NOT IN ('THANG', 'QUY') THROW 51807, N'Chu kỳ không hợp lệ.', 1;
        DECLARE @Han INT = TRY_CAST(NULLIF(JSON_VALUE(@iJson, '$.HanNgay'), '') AS INT);
        IF @Han IS NOT NULL AND @Han NOT BETWEEN 1 AND 31 THROW 51808, N'Hạn ngày phải từ 1 đến 31 (để trống = cuối tháng).', 1;
        DECLARE @Lt VARCHAR(10) = NULLIF(UPPER(JSON_VALUE(@iJson, '$.LoaiTre')), '');
        IF @Lt IS NOT NULL AND @Lt NOT IN ('LOI', 'GOM', 'CHAN') THROW 51809, N'Cách xử lý trễ không hợp lệ.', 1;
        DECLARE @Ng UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.NguoiId') AS UNIQUEIDENTIFIER);
        BEGIN TRAN;
        IF @Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_MAU WHERE Id = @Id)
        BEGIN
            INSERT dbo.CV_CUOITHANG_MAU (NoiDung, NguoiSua) VALUES (@Nd, @iNguoi);
            SET @Id = SCOPE_IDENTITY();
            INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, Nguoi) VALUES ('MAU', @Id, 'THEM', @iNguoi);
        END
        ELSE
        BEGIN
            SET @old = (SELECT * FROM dbo.CV_CUOITHANG_MAU WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, NoiDung, Nguoi) VALUES ('MAU', @Id, 'SUA', @old, @iNguoi);
        END
        UPDATE dbo.CV_CUOITHANG_MAU SET NguoiId = @Ng,
            TenNguoi = COALESCE(NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TenNguoi'))), ''), (SELECT Ten FROM dbo.TAIKHOAN WHERE Id = @Ng), TenNguoi),
            Stt = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.Stt') AS INT), Stt), NoiDung = @Nd, ChuKy = @Ck, HanNgay = @Han,
            HanThangSau = CASE WHEN JSON_VALUE(@iJson, '$.HanThangSau') IN ('false', '0') THEN 0 ELSE 1 END,
            LoaiTre = @Lt, XuLyTre = JSON_VALUE(@iJson, '$.XuLyTre'), LienKet = JSON_VALUE(@iJson, '$.LienKet'),
            DangDung = CASE WHEN JSON_VALUE(@iJson, '$.DangDung') IN ('false', '0') THEN 0 ELSE 1 END,
            NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Id = @Id;
        -- kỳ chưa chốt (việc chưa xong) của mẫu này nhận người mới — kỳ đã xong giữ nguyên bản chụp
        -- 06/12/2026: không chuyển việc tính lỗi của kỳ mà tháng điểm (người cũ hoặc người mới) đã chốt
        UPDATE q SET NguoiId = @Ng FROM dbo.CV_CUOITHANG_KQ q WHERE q.MauId = @Id AND q.TrangThai = 0
            AND NOT (ISNULL(q.LoaiTre, '') = 'LOI' AND EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId IN (q.NguoiId, @Ng)
                     AND d.Nam = TRY_CAST(LEFT(q.Ky, 4) AS INT) AND d.Thang = TRY_CAST(RIGHT(q.Ky, 2) AS INT) AND d.TrangThai = 1));
        COMMIT;
        SELECT (SELECT @Id Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'cauhinh-luu'     -- kỳ bắt đầu theo dõi
    BEGIN
        IF @iQuanLy = 0 THROW 51804, N'Cần quyền duyệt Quản lý công việc.', 1;
        DECLARE @kbd CHAR(7) = JSON_VALUE(@iJson, '$.KyBatDau');
        IF @kbd IS NULL OR TRY_CAST(@kbd + '-01' AS DATE) IS NULL THROW 51810, N'Kỳ bắt đầu dạng yyyy-MM.', 1;
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(CASE WHEN ISJSON(GiaTri) = 1 THEN GiaTri ELSE N'{}' END, '$.KyBatDau', @kbd), NguoiSua = @iNguoi, NgaySua = GETDATE()
        WHERE Khoa = 'CV_CUOITHANG';
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) J;
        RETURN;
    END

    IF @lenh = 'ls'       -- lịch sử: {Bang: MAU|KQ, Id}
    BEGIN
        SELECT (SELECT TOP 200 l.HanhDong, l.NoiDung, l.Nguoi, l.ThoiGian FROM dbo.CV_CUOITHANG_LS l
                WHERE l.Bang = ISNULL(JSON_VALUE(@iJson, '$.Bang'), 'KQ') AND l.RefId = @Id ORDER BY l.ThoiGian DESC, l.Id DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES) J;
        RETURN;
    END

    ;THROW 51800, N'Lệnh không hợp lệ.', 1;
END
GO

/* Rà soát IsDeleted 16/12/2026 — nhóm C: lọc dữ liệu đã xoá ở chi phí / điểm / thuế. Sinh từ định nghĩa đang sống trên DEV, chỉ chạy trên DEV. Phục hồi: C_DEV_phuchoi.sql */
GO
SET NOEXEC OFF
GO
DECLARE @sai nvarchar(max) = (SELECT STRING_AGG(CAST(x.Ten AS nvarchar(max)), N', ') FROM (VALUES
(N'sp_DIEMTHANG_Tinh','8C37487A48052F0C81EEC5284F8CB812B38DF22E2A1E369CB3E035D0205F5F97'),
(N'sp_DUAN_DoiTuongCP','8AC8AC6F678190C435122FAF2A0BB330F00D329EE4B6A1C2B207242837EA96FF'),
(N'fn_DUAN_ChiPhiThucTe','74ACAC193561B4B2BEEF0E22364BC8A83E47B5F45E50DCC9CF7A4F3FD4EE12F1'),
(N'sp_HR_TNCN_Chot','4532F734A7D5757229EA5708C345585AA5DB51AA13E5C9A0224D6604708CB8CE'),
(N'sp_DUAN_KHCP_TheoDoi','FCBE6005519E5898E5EFE7822C545742865442439CFF9FF91D79A37B2333F25F'),
(N'sp_DUAN_KHCP_NhomChi','6E78BF55DD6EEB124DA15293BD5FD811AEB59D5C756CCA494F943EFACBCC6761')) x(Ten, Bam) LEFT JOIN sys.sql_modules m ON m.object_id = OBJECT_ID(N'dbo.' + x.Ten)
  WHERE m.object_id IS NULL OR CONVERT(varchar(64), HASHBYTES('SHA2_256', m.definition), 2) <> x.Bam);
IF DB_NAME() <> N'QUANLYDUAN_2024_DEV' SET @sai = N'SAI CSDL ' + DB_NAME();
IF @sai IS NOT NULL BEGIN RAISERROR(N'DỪNG, không vá gì — sinh lại bản vá bằng va.py. Đã đổi: %s', 10, 1, @sai) WITH NOWAIT; SET NOEXEC ON; END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
/* 13/12/2026 — GHI KHI ĐỔI 13/12: sp_DIEMTHANG_Tinh chỉ ghi HR_DIEMTHANG / HR_DIEMTHANG_DUAN khi số khác số đã lưu.
   Sinh từ định nghĩa sống QUANLYDUAN_2024_DEV bằng diemthang_ghi_khi_doi_sinh_13-12.py. Phục hồi: _saoluu_sp_DIEMTHANG_Tinh_truoc_QUANLYDUAN_2024_DEV_13-12.sql */
/* HAN_NHAPTRE_1112 (11/12/2026): việc nhập trễ tính hạn = ngày tạo (không trừ); từ 12/2026 bỏ trừ QUAHAN — chỉ tính trễ khi xác nhận hoàn thành, quá hạn chỉ cảnh báo. kpi_han_nhaptre_khongtru_11-12.py */

/* 06/12/2026 (lần 3) — đặc tả «Tính điểm tích luỹ nhân sự hàng tháng» của chủ dự án (thang điểm phiên bản có khoá mới; phiên bản cũ → số y như trước):
   · CHUYÊN CẦN giờ công theo ngày ($.chuyenCan.bat, dbo.HR_DIEMCHUYENCAN_NGAY do sp_DIEMCHUYENCAN_Chot chấm): tiêu chí CHUYENCAN cộng (trần RIÊNG $.cong CHUYENCAN.tran, mặc định 10,
     KHÔNG chung trần tranCong) / trừ ($.tru CHUYENCAN) → tối đa 100 + 20 + 10 = 130.
   · Miễn tính điểm ($.mienTru.ceo / .ngoaiDienLuong): ceo và người ngoài diện trả lương tháng (dbo.fn_HR_DienTraLuongThang) không có điểm tháng (dòng chưa chốt của họ bị xoá).
   · Lỗi chỉ đếm lỗi thật ($.loiChiTinhLoiThat: LOI.IsCoLoi = 1); trả về không trừ trùng khi cùng ngày việc đã có lỗi báo về ($.traVeTachLoi).
   · Không lỗi chỉ xét việc có nghiệm thu độc lập + độ khó ≥ $.khongLoi.doKhoToiThieu ($.khongLoi.canNghiemThu); việc gấp = OT hoặc MucUuTien ≥ $.otUuTienTu.
   Bản trước: _saoluu_diem_tichluy_ngay_truoc_06-12.sql */

/* 10/12/2026 — thêm tiêu chí THIEU_CHAMCONG (thiếu chấm công tại công ty, thieu_chamcong_tru_diem_10-12.sql); thang điểm thiếu mục → số y như cũ.
   06/12/2026 (lần 2) — thêm tiêu chí LOI_CUOITHANG: mỗi lỗi việc chốt cuối tháng (sp_CV_CUOITHANG, fn_CV_CUOITHANG_LoiThang) của người phụ trách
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
    -- 06/12/2026: chấm chuyên cần các ngày đã qua (tối đa 1 lần/giờ; lỗi không chặn tính điểm)
    IF @iGhi = 1 AND OBJECT_ID('dbo.sp_DIEMCHUYENCAN_Chot', 'P') IS NOT NULL EXEC dbo.sp_DIEMCHUYENCAN_Chot;
    DECLARE @tu date = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @den date = EOMONTH(@tu), @denEx datetime = DATEADD(DAY, 1, CAST(EOMONTH(@tu) AS datetime));
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @chId uniqueidentifier, @pb int, @js nvarchar(max);
    SELECT @chId = Id, @pb = PhienBan, @js = ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den);
    IF @js IS NULL THROW 52001, N'Chưa có thang điểm DIEMTHANG hiệu lực cho tháng này.', 1;
    -- 10/12/2026: TĂNG CA trong điểm tích luỹ ($.otTichLuy, từ tháng $.otTichLuy.apDungTu; thiếu/tắt → số y như cũ) — chủ dự án «Áp dụng đề xuất»:
    --   chỉ tính giờ OT ngày KHỚP chấm công (fn_CC_OT_LechNgay không lệch: có chấm công tại công ty / dự án / hiện trường / từ xa, không khai vượt giờ có mặt),
    --   tối đa $.otTichLuy.tranGioThang giờ OT / người / tháng (giới hạn làm thêm 40 giờ/tháng), OT ngày nghỉ / lễ × $.otTichLuy.heSoNgayNghi.
    --   Chỉ đổi giờ quy đổi tính tích luỹ (GioQD); giờ công thật, lương, tiêu chí cộng «OT / việc gấp» không đổi.
    DECLARE @otBat bit = CASE WHEN JSON_VALUE(@js,'$.otTichLuy.bat') = 'true' AND @tu >= ISNULL(TRY_CAST(JSON_VALUE(@js,'$.otTichLuy.apDungTu') AS date), '19000101') THEN 1 ELSE 0 END;
    DECLARE @otTran decimal(9,2) = TRY_CAST(JSON_VALUE(@js,'$.otTichLuy.tranGioThang') AS decimal(9,2)),
            @otKhop bit = CASE WHEN JSON_VALUE(@js,'$.otTichLuy.chiKhopChamCong') = 'false' THEN 0 ELSE 1 END,
            @otHsNghi decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.otTichLuy.heSoNgayNghi') AS decimal(9,4)), 1);

    DECLARE @goc decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemGoc'),100), @tranCong decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.tranCong'),20),
            @min decimal(9,2) = ISNULL(JSON_VALUE(@js,'$.diemToiThieu'),0), @tyLe bit = CASE WHEN JSON_VALUE(@js,'$.chuanHoa') = 'TYLE' THEN 1 ELSE 0 END,
            @dmg decimal(9,4) = ISNULL(JSON_VALUE(@js,'$.tichLuy.diemMoiGio'),1), @nhan bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.nhanHeSo') = 'false' THEN 0 ELSE 1 END,
            @chiDuyet bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.chiGioDaDuyet') = 'false' THEN 0 ELSE 1 END,
            @knNgay int = ISNULL(JSON_VALUE(@js,'$.khieuNaiNgay'),5);
    -- 10/12/2026: kỳ trước $.tichLuy.chiGioDaDuyetTu (năm 2026 chưa duyệt giờ công) → tích luỹ theo giờ đã khai
    IF @chiDuyet = 1 AND @tu < ISNULL(TRY_CAST(JSON_VALUE(@js,'$.tichLuy.chiGioDaDuyetTu') AS date), '19000101') SET @chiDuyet = 0;
    -- 11/12/2026: người duyệt được cộng $.tichLuy.tyLeGioDuyet × giờ đã duyệt của NGƯỜI CỦA MÌNH (người duyệt mặc định = mình, kể cả người đã nghỉ); thiếu khoá = 0 → như cũ
    DECLARE @tlDuyet decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.tichLuy.tyLeGioDuyet') AS decimal(9,4)), 0);
    -- 11/12/2026 (2) đặc tả giờ công mục 4 — $.tichLuy.gioDuyet100: + 100% giờ duyệt (÷ số người duyệt, trừ giờ tự làm; dbo.fn_CV_GioDuyetBQNgayDuAn),
    -- trần mỗi ngày = giờ chuẩn ngày quản lý (Cấu hình chung NHAC_THIEUGIO.GioNgayQuanLy → GioNgay → 8). Chủ dự án «Trần 8h/ngày».
    DECLARE @duyet100 bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.gioDuyet100') = 'true' THEN 1 ELSE 0 END;
    -- 11/12/2026 (4) điểm tích luỹ trưởng phòng = bình quân giờ đã duyệt của nhân viên phụ trách × hệ số chức danh + giờ trực tiếp
    DECLARE @truongPhong bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.truongPhong.bat') = 'true' THEN 1 ELSE 0 END;
    DECLARE @sanTP decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.tichLuy.truongPhong.sanNguoiCaoNhat') AS decimal(9,4)), 0);
    -- 11/12/2026 tối (chủ dự án: «cách tính phải tự động, tránh sai»): mức sàn người quản lý LUÔN BẬT — chỉ tắt khi thang điểm ghi rõ
    -- $.tichLuy.truongPhong.chiSan = false; thiếu sanNguoiCaoNhat → 1,01. Giữ giờ duyệt chia, không cộng bình quân × hệ số chức danh khi bat = false.
    IF @sanTP <= 0 SET @sanTP = 1.01;
    DECLARE @chiSan bit = CASE WHEN JSON_VALUE(@js,'$.tichLuy.truongPhong.chiSan') = 'false' THEN 0 ELSE 1 END;
    DECLARE @tranQL decimal(9,2) = 8;
    SELECT TOP (1) @tranQL = COALESCE(TRY_CAST(JSON_VALUE(GiaTri,'$.GioNgayQuanLy') AS decimal(9,2)), TRY_CAST(JSON_VALUE(GiaTri,'$.GioNgay') AS decimal(9,2)), 8)
    FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'NHAC_THIEUGIO';
    IF ISNULL(@tranQL, 0) <= 0 SET @tranQL = 8;
    CREATE TABLE #gdd (TaiKhoanId uniqueidentifier, Ngay date, DuAnId uniqueidentifier, Gio decimal(12,4));
    IF @duyet100 = 1
        INSERT INTO #gdd (TaiKhoanId, Ngay, DuAnId, Gio) SELECT TaiKhoanId, Ngay, DuAnId, GioBQ FROM dbo.fn_CV_GioDuyetBQNgayDuAn(@tu, @den) WHERE DuAnId IS NOT NULL;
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
    -- 08/12/2026: GIỜ CÔNG HIỆU SUẤT — nhân thêm hệ số Tiến độ × Chất lượng vào GioQD ($.gioHieuSuat; thiếu/tắt → ×1, số y như cũ).
    DECLARE @ghsBat bit = CASE WHEN JSON_VALUE(@js,'$.gioHieuSuat.bat') = 'true' THEN 1 ELSE 0 END;
    DECLARE @tdSom decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.tienDo.som') AS decimal(9,4)),1),
            @tdDung decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.tienDo.dung') AS decimal(9,4)),1),
            @td13 decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.tienDo.tre_1_3') AS decimal(9,4)),1),
            @td3 decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.tienDo.tre_gt_3') AS decimal(9,4)),1),
            @clPass decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.chatLuong.pass_lan1') AS decimal(9,4)),1),
            @clLoi1 decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.chatLuong.loi_1') AS decimal(9,4)),1),
            @clLoi2 decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.gioHieuSuat.chatLuong.loi_tu_2') AS decimal(9,4)),1);
    -- 08/12/2026: ĐÓNG GÓP QUẢN LÝ / VẬN HÀNH — cộng thêm GioQD cho người duyệt việc / kiểm tra ($.congVanHanh; giờ mỗi lần, 0 = tắt).
    DECLARE @vhBat bit = CASE WHEN JSON_VALUE(@js,'$.congVanHanh.bat') = 'true' THEN 1 ELSE 0 END;
    DECLARE @vhDuyet decimal(9,4) = CASE WHEN @vhBat=1 THEN ISNULL(TRY_CAST(JSON_VALUE(@js,'$.congVanHanh.duyetViec') AS decimal(9,4)),0) ELSE 0 END,
            @vhKiemTra decimal(9,4) = CASE WHEN @vhBat=1 THEN ISNULL(TRY_CAST(JSON_VALUE(@js,'$.congVanHanh.kiemTra') AS decimal(9,4)),0) ELSE 0 END;
    -- 06/12/2026: mức trừ lỗi việc cuối tháng (thang điểm $.tru LOI_CUOITHANG; thiếu → 2 điểm/lỗi, trần 10; điểm 0 = tắt)
    DECLARE @lctDiem decimal(9,2), @lctTran decimal(9,2);
    SELECT @lctDiem = DiemMoiLoi, @lctTran = TranDiem FROM dbo.fn_CV_CUOITHANG_MucTru(@den);
    -- 10/12/2026: THIEU_CHAMCONG — thiếu chấm công TẠI CÔNG TY (V không chấm cả ngày / TR thiếu giờ ra, theo bảng công tháng) đã xác nhận
    -- (trưởng phòng duyệt tháng hoặc tự xác nhận theo dữ liệu) — thang điểm $.tru; thiếu mục = tắt (fn_HR_ThieuChamCong_MucTru / _Ngay)
    DECLARE @tccDiem decimal(9,2) = 0, @tccTran decimal(9,2);
    SELECT @tccDiem = ISNULL(DiemMoiNgay, 0), @tccTran = TranDiem FROM dbo.fn_HR_ThieuChamCong_MucTru(@den);
    CREATE TABLE #nv (TaiKhoanId uniqueidentifier PRIMARY KEY, QL uniqueidentifier);
    IF @truongPhong = 1 OR @duyet100 = 1   -- 11/12 khuya: theo file mô tả — nhập hộ thuộc người thực hiện cả khi tính giờ duyệt 100%
    BEGIN
        INSERT INTO #nv (TaiKhoanId, QL)
        SELECT x.Id, dbo.fn_QCV_NguoiDuyetMacDinh(x.Id) FROM (
            SELECT w.Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.TAIKHOAN w ON w.UserName = d.NguoiTao AND ISNULL(w.IsDeleted,0) = 0
            WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
            UNION
            SELECT c.NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
            WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0 AND c.NguoiThucHienId IS NOT NULL) x;
        DELETE FROM #nv WHERE QL IS NULL OR QL = TaiKhoanId;
    END
    -- 12/12 một tài khoản kèm nhân viên: tính một tài khoản là người phụ trách → tính kèm nhân viên 2 cấp như tính cả tháng (phần trưởng phòng), chỉ ghi tài khoản đó
    CREATE TABLE #pv (TaiKhoanId uniqueidentifier PRIMARY KEY);
    IF @iTaiKhoanId IS NOT NULL
    BEGIN
        INSERT INTO #pv VALUES (@iTaiKhoanId);
        IF @truongPhong = 1 OR @chiSan = 1
        BEGIN
            INSERT INTO #pv SELECT v.TaiKhoanId FROM #nv v WHERE v.QL = @iTaiKhoanId AND v.TaiKhoanId <> @iTaiKhoanId;
            INSERT INTO #pv SELECT DISTINCT v.TaiKhoanId FROM #nv v JOIN #pv p ON p.TaiKhoanId = v.QL
            WHERE NOT EXISTS (SELECT 1 FROM #pv q WHERE q.TaiKhoanId = v.TaiKhoanId);
        END
    END
    CREATE TABLE #tcc (TaiKhoanId uniqueidentifier PRIMARY KEY, SoNgay int);
    IF @tccDiem > 0 AND @tu <= CAST(GETDATE() AS date)
    BEGIN
        -- bảng công tháng mới nhất (sp_HR_CongThang_TongHop chỉ ghi đè dòng tạm tính) cho NV công ty có làm trong tháng
        DECLARE @tccIds nvarchar(max) = (SELECT '[' + STRING_AGG(CAST('"' + CAST(a.Id AS varchar(36)) + '"' AS nvarchar(max)), ',') + ']'
            FROM dbo.TAIKHOAN a
            JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0
            CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @tu, @den) lk
            WHERE ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
              AND (@iTaiKhoanId IS NULL OR a.Id IN (SELECT TaiKhoanId FROM #pv)));
        IF @tccIds IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @tu, @tccIds, N'he-thong:diemthang';
        INSERT INTO #tcc SELECT f.TaiKhoanId, COUNT(*) FROM dbo.fn_HR_ThieuChamCong_Ngay(@iNam, @iThang) f
        WHERE f.Tinh = 1 AND (@iTaiKhoanId IS NULL OR f.TaiKhoanId IN (SELECT TaiKhoanId FROM #pv)) GROUP BY f.TaiKhoanId;
    END
    -- 11/12/2026: THIEU_CC_DUAN — người quản lý chấm công dự án không chấm công đầy đủ trong mốc (tự khai / mốc dự án), lần đầu trong năm chỉ nhắc
    -- (fn_CL_ThieuCCDuAn_Thang đã áp điểm/ngày + trần; thang điểm thiếu mục = 0 điểm — thieu_cc_duan_tru_diem_11-12.sql)
    CREATE TABLE #tcda (TaiKhoanId uniqueidentifier PRIMARY KEY, SoNgay int, DiemTru decimal(9,2));
    IF OBJECT_ID('dbo.fn_CL_ThieuCCDuAn_Thang') IS NOT NULL AND @tu <= CAST(GETDATE() AS date)
        INSERT INTO #tcda SELECT x.TaiKhoanId, x.SoNgay, x.DiemTru FROM dbo.fn_CL_ThieuCCDuAn_Thang(@iNam, @iThang) x
        WHERE x.DiemTru > 0 AND (@iTaiKhoanId IS NULL OR x.TaiKhoanId IN (SELECT TaiKhoanId FROM #pv));
    -- 12/12 Đợt 3 tuân thủ: CC_DUAN_TOT — chỉ số tuân thủ chấm công dự án tháng tốt → điểm cộng (dbo.fn_CL_TuanThuCC_DiemThang, đã áp mức + trần riêng)
    CREATE TABLE #tcdt (TaiKhoanId uniqueidentifier PRIMARY KEY, Cong decimal(9,2));
    IF OBJECT_ID('dbo.fn_CL_TuanThuCC_DiemThang') IS NOT NULL AND @tu <= CAST(GETDATE() AS date)
       AND EXISTS (SELECT 1 FROM @tc WHERE Nhom = 'CONG' AND Ma = 'CC_DUAN_TOT')
        INSERT INTO #tcdt SELECT x.TaiKhoanId, x.Cong FROM dbo.fn_CL_TuanThuCC_DiemThang(@iNam, @iThang) x
        WHERE x.Cong > 0 AND (@iTaiKhoanId IS NULL OR x.TaiKhoanId IN (SELECT TaiKhoanId FROM #pv));
    -- 06/12/2026 (lần 3): khoá mới của thang điểm — thiếu khoá = như cũ
    DECLARE @ccBat bit = CASE WHEN JSON_VALUE(@js,'$.chuyenCan.bat') = 'true' THEN 1 ELSE 0 END,
            @mienCeo bit = CASE WHEN JSON_VALUE(@js,'$.mienTru.ceo') = 'true' THEN 1 ELSE 0 END,
            @mienLuong bit = CASE WHEN JSON_VALUE(@js,'$.mienTru.ngoaiDienLuong') = 'true' THEN 1 ELSE 0 END,
            @loiThat bit = CASE WHEN JSON_VALUE(@js,'$.loiChiTinhLoiThat') = 'true' THEN 1 ELSE 0 END,
            @tvTachLoi bit = CASE WHEN JSON_VALUE(@js,'$.traVeTachLoi') = 'true' THEN 1 ELSE 0 END,
            @klDoKho int = TRY_CAST(JSON_VALUE(@js,'$.khongLoi.doKhoToiThieu') AS int),
            @klNghiemThu bit = CASE WHEN JSON_VALUE(@js,'$.khongLoi.canNghiemThu') = 'true' THEN 1 ELSE 0 END,
            @otUuTien int = TRY_CAST(JSON_VALUE(@js,'$.otUuTienTu') AS int);
    -- 10/12/2026 (đặc tả «Điểm tích luỹ», mục 1 + 3): $.laOnly = chỉ tính việc CẤP LÁ (việc chính có việc con không tính giờ / điểm cộng trừ);
    -- $.mienTru.loaiNhanVien = loại nhân viên miễn tính điểm (CTV khoán, không lương…). Thiếu khoá → số y như cũ.
    DECLARE @laOnly bit = CASE WHEN JSON_VALUE(@js,'$.laOnly') = 'true' THEN 1 ELSE 0 END;
    DECLARE @ccTranCong decimal(9,2) = 10, @ccTranTru decimal(9,2) = NULL;
    SELECT @ccTranCong = TranDiem FROM @tc WHERE Nhom = 'CONG' AND Ma = 'CHUYENCAN';
    SELECT @ccTranTru = TranDiem FROM @tc WHERE Nhom = 'TRU' AND Ma = 'CHUYENCAN';

    /* Người được tính: có việc hoàn thành / giờ công / chấm tay trong tháng (hoặc chỉ 1 người) */
    CREATE TABLE #ng (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256), NhanSuId uniqueidentifier);
    -- (4) nhân viên có giờ trong tháng (tự nhập hoặc là người thực hiện việc) → người duyệt mặc định
    INSERT INTO #ng
    SELECT t.Id, t.UserName, t.NhanSuId FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted,0) = 0 AND (@iTaiKhoanId IS NULL OR t.Id IN (SELECT TaiKhoanId FROM #pv))
      AND (t.Id = @iTaiKhoanId
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = t.Id AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx)
        OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = t.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0)
        OR EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_CHAMTAY m WHERE m.TaiKhoanId = t.Id AND m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0)
        -- 06/12/2026: có lỗi việc cuối tháng của kỳ này
        OR (@lctDiem > 0 AND EXISTS (SELECT 1 FROM dbo.fn_CV_CUOITHANG_LoiThang(@iNam, @iThang) l WHERE l.NguoiId = t.Id))
        -- 10/12/2026: có ngày thiếu chấm công tại công ty đã xác nhận
        OR EXISTS (SELECT 1 FROM #tcc x WHERE x.TaiKhoanId = t.Id)
        -- 11/12/2026: quản lý chấm công dự án bị trừ vì thiếu chấm công dự án
        OR EXISTS (SELECT 1 FROM #tcda x WHERE x.TaiKhoanId = t.Id)
        -- 12/12 Đợt 3 tuân thủ: có điểm cộng tuân thủ chấm công dự án
        OR EXISTS (SELECT 1 FROM #tcdt x WHERE x.TaiKhoanId = t.Id)
        -- 11/12/2026: người duyệt có giờ đã duyệt của người của mình trong tháng
        OR (@tlDuyet > 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiDuyetGio = t.UserName AND d.DuyetGio = 1 AND d.NguoiTao <> t.UserName
            AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
            AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN w WHERE w.UserName = d.NguoiTao AND dbo.fn_QCV_NguoiDuyetMacDinh(w.Id) = t.Id)))
        -- 11/12/2026 (2): có giờ duyệt theo đặc tả trong tháng
        OR EXISTS (SELECT 1 FROM #gdd g WHERE g.TaiKhoanId = t.Id)
        -- 11/12/2026 (4): trưởng phòng có nhân viên có giờ / nhân viên có giờ do người duyệt mặc định nhập hộ
        OR ((@truongPhong = 1 OR @duyet100 = 1) AND EXISTS (SELECT 1 FROM #nv v WHERE v.QL = t.Id OR v.TaiKhoanId = t.Id))
        -- 06/12/2026: có điểm chuyên cần trong tháng
        OR (@ccBat = 1 AND OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY') IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_DIEMCHUYENCAN_NGAY c WHERE c.TaiKhoanId = t.Id AND c.Ngay BETWEEN @tu AND @den)));
    -- 06/12/2026: miễn tính điểm — ceo / ngoài diện trả lương tháng; dòng điểm CHƯA chốt của họ bị xoá khi ghi
    CREATE TABLE #mien (TaiKhoanId uniqueidentifier PRIMARY KEY);
    INSERT INTO #mien SELECT n.TaiKhoanId FROM #ng n
    WHERE (@mienCeo = 1 AND dbo.fn_HT_LaCeoDonVi(n.UserName) = 1)
       OR (@mienLuong = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_DienTraLuongThang(@iNam, @iThang) x WHERE x.TaiKhoanId = n.TaiKhoanId))
       -- 10/12/2026: miễn theo loại nhân viên của hồ sơ ($.mienTru.loaiNhanVien)
       OR EXISTS (SELECT 1 FROM OPENJSON(@js,'$.mienTru.loaiNhanVien') j
                  JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(n.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = n.UserName AND ISNULL(x.IsDeleted,0) = 0))
                  WHERE TRY_CAST(j.value AS int) = t.LoaiNhanVienId);
    DELETE n FROM #ng n JOIN #mien m ON m.TaiKhoanId = n.TaiKhoanId;
    -- tháng đã chốt: bỏ qua
    DELETE n FROM #ng n JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = n.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 1;

    /* Việc hoàn thành trong tháng (không tính việc "Nhập liệu" tự sinh — luôn đúng hạn) */
    CREATE TABLE #cv (TaiKhoanId uniqueidentifier, CongViecId uniqueidentifier, Tre int NULL, CoLoi bit, CoOT bit, SaoKQ tinyint NULL, TrongSo decimal(12,2) NULL, XetKL bit NOT NULL DEFAULT 1);
    INSERT INTO #cv (TaiKhoanId, CongViecId, Tre, CoLoi, CoOT)
    SELECT c.NguoiThucHienId, c.Id,
           CASE WHEN c.DuKienDenNgay IS NULL THEN NULL ELSE DATEDIFF(DAY, (CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END), CAST(ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) AS date)) END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0 AND (@loiThat = 0 OR l.IsCoLoi = 1)) THEN 1 ELSE 0 END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.IsOT = 1 AND ISNULL(d.SoGioCong,0) > 0) OR c.MucUuTien >= @otUuTien THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ng n ON n.TaiKhoanId = c.NguoiThucHienId
    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6
      AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id)
      AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0));
    -- 06/12/2026 (lần 3): «Không lỗi» chỉ xét việc có nghiệm thu độc lập (người duyệt HT / người kiểm tra khác người thực hiện) và độ khó ≥ ngưỡng (chưa chấm độ khó = trung bình 3★)
    IF @klNghiemThu = 1 OR @klDoKho IS NOT NULL
        UPDATE x SET XetKL = CASE WHEN (@klDoKho IS NULL OR ISNULL((SELECT TOP 1 s.DoKho FROM dbo.DUAN_CONGVIEC_SAO s WHERE s.CongViecId = x.CongViecId AND s.DoKho BETWEEN 1 AND 5), 3) >= @klDoKho)
                                     AND (@klNghiemThu = 0
                                          OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT h WHERE h.CongViecId = x.CongViecId AND h.NgayDuyet IS NOT NULL AND h.NguoiDuyetThucTeId <> x.TaiKhoanId)
                                          OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.Id = x.CongViecId AND c.NguoiKiemTraId IS NOT NULL AND c.NguoiKiemTraId <> x.TaiKhoanId)) THEN 1 ELSE 0 END
        FROM #cv x;
    -- 06/12/2026: sao Kết quả của việc + trọng số = giờ người thực hiện đã ghi cho việc (không có giờ → 1)
    UPDATE x SET SaoKQ = s.KetQua,
           TrongSo = ISNULL(NULLIF((SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN #ng n ON n.UserName = d.NguoiTao
                                    WHERE d.CongViecId = x.CongViecId AND n.TaiKhoanId = x.TaiKhoanId AND ISNULL(d.IsDeleted,0) = 0), 0), 1)
    FROM #cv x JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = x.CongViecId
    WHERE @saoBat = 1 AND s.KetQua BETWEEN 1 AND 5;

    -- 08/12/2026: hệ số Giờ công hiệu suất theo TỪNG việc đã hoàn thành (Tiến độ theo #cv.Tre × Chất lượng theo số lỗi thật). Chỉ khi $.gioHieuSuat.bat=true.
    CREATE TABLE #hs (CongViecId uniqueidentifier PRIMARY KEY, HsTD decimal(9,4), HsCL decimal(9,4));
    IF @ghsBat = 1
        INSERT INTO #hs (CongViecId, HsTD, HsCL)
        SELECT x.CongViecId,
               CASE WHEN x.Tre IS NULL THEN @tdDung WHEN x.Tre < 0 THEN @tdSom WHEN x.Tre = 0 THEN @tdDung WHEN x.Tre BETWEEN 1 AND 3 THEN @td13 ELSE @td3 END,
               CASE WHEN q.n = 0 THEN @clPass WHEN q.n = 1 THEN @clLoi1 ELSE @clLoi2 END
        FROM #cv x
        CROSS APPLY (SELECT COUNT(*) n FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = x.CongViecId AND ISNULL(l.IsDeleted,0) = 0 AND (@loiThat = 0 OR l.IsCoLoi = 1)) q;

    /* Số liệu tự động theo người */
    CREATE TABLE #sl (TaiKhoanId uniqueidentifier PRIMARY KEY, SoViec int, SoCoHan int, DungHan int, SomHan int, Tre13 int, Tre3 int, KhongLoi int, OT int,
                      Loi1 int, Loi2 int, Loi3 int, TraVe int, QuaHan int, NoiQuy int, NgayNghi decimal(9,2) NULL, GioChoDuyet decimal(12,2) NULL,
                      SoViecSao int NULL, SaoKQTB decimal(9,2) NULL, SoXetKL int NULL, CcNgayDu int NULL, CcNgayThieu int NULL, CcDiem decimal(9,2) NULL);
    INSERT INTO #sl (TaiKhoanId, SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet)
    SELECT n.TaiKhoanId,
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre IS NOT NULL),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre = 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre < 0),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre BETWEEN 1 AND 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.Tre > 3),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoLoi = 0 AND x.XetKL = 1),
        (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = n.TaiKhoanId AND x.CoOT = 1),
        -- lỗi ghi nhận trong tháng trên việc của người này, theo mức độ (1 nghiêm trọng · 2 bình thường · 3 không nghiêm trọng)
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND l.MucDoId = 1),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND ISNULL(l.MucDoId,2) = 2),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND l.MucDoId = 3),
        -- trả về: chờ duyệt (4) → đang làm/đã giao/lỗi (2,3,5) trong lịch sử
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND ISNULL(c.IsDeleted,0) = 0 AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2,3,5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx
            -- 06/12/2026: không trừ trùng — cùng ngày việc đã có lỗi báo về (tiêu chí LOI) thì lần trả về này không tính
            AND (@tvTachLoi = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = c.Id AND ISNULL(l.IsDeleted,0) = 0 AND l.IsCoLoi = 1
                                                       AND l.NgayTao >= CAST(h.CreatedDate AS date) AND l.NgayTao < DATEADD(DAY, 1, CAST(h.CreatedDate AS date))))),
        -- quá hạn không báo cáo: việc chưa hoàn thành, hạn rơi trong tháng (đã qua), không có dòng báo cáo nào từ ngày hạn
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.NguoiThucHienId = n.TaiKhoanId AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId NOT IN (6) AND c.DuKienDenNgay IS NOT NULL AND @tu < '20261201' /* 11/12/2026: từ 12/2026 quá hạn chỉ cảnh báo */
            AND (CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END) BETWEEN @tu AND CASE WHEN @den < @homNay THEN @den ELSE DATEADD(DAY,-1,@homNay) END
            AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = c.Id AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayTao >= (CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END))),
        -- nội quy: bảng chấm công tháng
        ISNULL((SELECT TOP 1 CASE WHEN b.CoViPhamNoiQuy = 1 THEN 1 ELSE 0 END FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0), 0),
        (SELECT TOP 1 ISNULL(b.SoNgayPhepNam,0) + ISNULL(b.SoNgayPhepKhongLuong,0) FROM dbo.HR_BANGCHAMCONG_THANG b WHERE b.NhanSuId = n.NhanSuId AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted,0) = 0),
        -- giờ công chưa duyệt trong tháng (chưa vào điểm tích luỹ khi cấu hình chỉ tính giờ đã duyệt)
        (SELECT SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.NguoiTao = n.UserName AND ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.DuyetGio,0) <> 1 AND ISNULL(d.SoGioCong,0) > 0)
    FROM #ng n;
    UPDATE s SET SoXetKL = (SELECT COUNT(*) FROM #cv x WHERE x.TaiKhoanId = s.TaiKhoanId AND x.XetKL = 1) FROM #sl s;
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
                        CASE t.Ma WHEN 'DUNGHAN' THEN s.SoCoHan WHEN 'SOMHAN' THEN s.SoCoHan WHEN 'KHONGLOI' THEN ISNULL(s.SoXetKL, s.SoViec) ELSE s.SoViec END MauSo) v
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
    -- 10/12/2026: THIEU_CHAMCONG — mỗi ngày thiếu chấm công tại công ty đã xác nhận × điểm/ngày, có trần; miễn trừ / điều chỉnh TC:TRU:THIEU_CHAMCONG như tiêu chí khác
    INSERT INTO #d
    SELECT n.TaiKhoanId, 'TRU', 'THIEU_CHAMCONG', x.SoNgay,
           CASE WHEN @tccTran IS NOT NULL AND x.SoNgay * @tccDiem > @tccTran THEN @tccTran ELSE x.SoNgay * @tccDiem END
    FROM #ng n JOIN #tcc x ON x.TaiKhoanId = n.TaiKhoanId
    WHERE @tccDiem > 0 AND x.SoNgay > 0;
    -- 11/12/2026: THIEU_CC_DUAN — ngày × dự án thiếu chấm công của người quản lý chấm công dự án (đã áp trần); miễn trừ / điều chỉnh TC:TRU:THIEU_CC_DUAN như tiêu chí khác
    INSERT INTO #d
    SELECT n.TaiKhoanId, 'TRU', 'THIEU_CC_DUAN', x.SoNgay, x.DiemTru
    FROM #ng n JOIN #tcda x ON x.TaiKhoanId = n.TaiKhoanId;
    -- 12/12 Đợt 3 tuân thủ: CC_DUAN_TOT cộng (trong trần cộng chung); miễn / điều chỉnh TC:CONG:CC_DUAN_TOT như tiêu chí khác
    INSERT INTO #d
    SELECT n.TaiKhoanId, 'CONG', 'CC_DUAN_TOT', 1, x.Cong
    FROM #ng n JOIN #tcdt x ON x.TaiKhoanId = n.TaiKhoanId;
    -- 06/12/2026 (lần 3): CHUYÊN CẦN giờ công theo ngày — cộng (trần riêng, không chung tranCong) / trừ
    IF @ccBat = 1 AND OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY') IS NOT NULL
    BEGIN
        UPDATE s SET CcNgayDu = x.Du, CcNgayThieu = x.Thieu, CcDiem = x.Tong
        FROM #sl s JOIN (SELECT TaiKhoanId, SUM(CASE WHEN Diem > 0 THEN 1 ELSE 0 END) Du, SUM(CASE WHEN Diem < 0 THEN 1 ELSE 0 END) Thieu, SUM(Diem) Tong
                         FROM dbo.HR_DIEMCHUYENCAN_NGAY WHERE Ngay BETWEEN @tu AND @den GROUP BY TaiKhoanId) x ON x.TaiKhoanId = s.TaiKhoanId;
        INSERT INTO #d
        SELECT c.TaiKhoanId, 'CONG', 'CHUYENCAN', SUM(CASE WHEN c.Diem > 0 THEN 1 ELSE 0 END),
               CASE WHEN @ccTranCong IS NOT NULL AND SUM(CASE WHEN c.Diem > 0 THEN c.Diem ELSE 0 END) > @ccTranCong THEN @ccTranCong ELSE SUM(CASE WHEN c.Diem > 0 THEN c.Diem ELSE 0 END) END
        FROM dbo.HR_DIEMCHUYENCAN_NGAY c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
        WHERE c.Ngay BETWEEN @tu AND @den GROUP BY c.TaiKhoanId HAVING SUM(CASE WHEN c.Diem > 0 THEN 1 ELSE 0 END) > 0;
        INSERT INTO #d
        SELECT c.TaiKhoanId, 'TRU', 'CHUYENCAN', SUM(CASE WHEN c.Diem < 0 THEN 1 ELSE 0 END),
               CASE WHEN @ccTranTru IS NOT NULL AND SUM(CASE WHEN c.Diem < 0 THEN -c.Diem ELSE 0 END) > @ccTranTru THEN @ccTranTru ELSE SUM(CASE WHEN c.Diem < 0 THEN -c.Diem ELSE 0 END) END
        FROM dbo.HR_DIEMCHUYENCAN_NGAY c JOIN #ng n ON n.TaiKhoanId = c.TaiKhoanId
        WHERE c.Ngay BETWEEN @tu AND @den GROUP BY c.TaiKhoanId HAVING SUM(CASE WHEN c.Diem < 0 THEN 1 ELSE 0 END) > 0;
    END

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
    CREATE TABLE #gd (Id uniqueidentifier, TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Ngay date, IsOT bit, Gio decimal(12,2), HeSo decimal(18,6), GioTinh decimal(12,2));
    INSERT INTO #gd (Id, TaiKhoanId, DuAnId, Ngay, IsOT, Gio, HeSo, GioTinh)
    SELECT d.Id, n.TaiKhoanId, c.DuAnId, CAST(d.NgayHoanThanh AS date), CASE WHEN d.IsOT = 1 THEN 1 ELSE 0 END, CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2)),
           -- 08/12/2026: GioQD = giờ × Độ khó × Tiến độ × Chất lượng (các hệ số ngoài Độ khó = 1 khi tắt $.gioHieuSuat → số y như cũ)
           ISNULL(h.HeSo, 1) * ISNULL(hs.HsTD, 1) * ISNULL(hs.HsCL, 1), CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2))
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
    LEFT JOIN dbo.DUAN_CONGVIEC_SAO sk ON sk.CongViecId = c.Id AND @saoBat = 1
    LEFT JOIN @saoDK h ON h.Sao = sk.DoKho
    LEFT JOIN #hs hs ON hs.CongViecId = c.Id
    -- 11/12/2026 (4): giờ người duyệt mặc định NHẬP HỘ người thực hiện việc → thuộc người thực hiện (giờ trực tiếp chỉ là việc mình làm)
    LEFT JOIN dbo.TAIKHOAN e ON e.UserName = d.NguoiTao AND ISNULL(e.IsDeleted,0) = 0
    LEFT JOIN #nv nh ON (@truongPhong = 1 OR @duyet100 = 1) AND nh.TaiKhoanId = c.NguoiThucHienId AND nh.QL = e.Id
    JOIN #ng n ON (nh.TaiKhoanId IS NOT NULL AND n.TaiKhoanId = nh.TaiKhoanId) OR (nh.TaiKhoanId IS NULL AND n.UserName = d.NguoiTao)
    WHERE ISNULL(d.IsDeleted,0) = 0 AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
      AND (@chiDuyet = 0 OR d.DuyetGio = 1)
      AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0))
    -- 10/12/2026: tăng ca trong tích luỹ (xem $.otTichLuy ở đầu thủ tục)
    CREATE TABLE #otl (TaiKhoanId uniqueidentifier PRIMARY KEY, OtKhai decimal(12,2), OtKhongKhop decimal(12,2), OtVuotTran decimal(12,2), OtNgayNghi decimal(12,2), OtTinh decimal(12,2));
    IF @otBat = 1
    BEGIN
        CREATE TABLE #otn (TaiKhoanId uniqueidentifier, Ngay date, Gio decimal(12,2), Khop bit, Nghi bit);
        INSERT INTO #otn (TaiKhoanId, Ngay, Gio, Khop, Nghi)
        SELECT g.TaiKhoanId, g.Ngay, SUM(g.Gio),
               CASE WHEN @otKhop = 0 OR NOT EXISTS (SELECT 1 FROM dbo.fn_CC_OT_LechNgay(g.TaiKhoanId, g.Ngay, SUM(g.Gio)) x WHERE x.Lech IS NOT NULL) THEN 1 ELSE 0 END,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(g.Ngay) l WHERE l.HeSo = 0) THEN 1 ELSE 0 END
        FROM #gd g WHERE g.IsOT = 1 GROUP BY g.TaiKhoanId, g.Ngay;
        -- dòng OT ngày lệch → không tính; ngày khớp → cộng dồn theo ngày, phần vượt trần tháng không tính
        UPDATE g SET GioTinh = 0 FROM #gd g JOIN #otn o ON o.TaiKhoanId = g.TaiKhoanId AND o.Ngay = g.Ngay WHERE g.IsOT = 1 AND o.Khop = 0;
        IF @otTran IS NOT NULL
        BEGIN
            ;WITH x AS (SELECT g.Id, g.GioTinh, SUM(g.GioTinh) OVER (PARTITION BY g.TaiKhoanId ORDER BY g.Ngay, g.Id ROWS UNBOUNDED PRECEDING) AS LuyKe
                        FROM #gd g WHERE g.IsOT = 1 AND g.GioTinh > 0)
            UPDATE x SET GioTinh = CASE WHEN LuyKe <= @otTran THEN GioTinh WHEN LuyKe - GioTinh >= @otTran THEN 0 ELSE @otTran - (LuyKe - GioTinh) END;
        END
        INSERT INTO #otl (TaiKhoanId, OtKhai, OtKhongKhop, OtVuotTran, OtNgayNghi, OtTinh)
        SELECT o.TaiKhoanId, SUM(o.Gio), SUM(CASE WHEN o.Khop = 0 THEN o.Gio ELSE 0 END),
               SUM(CASE WHEN o.Khop = 1 THEN o.Gio ELSE 0 END) - ISNULL((SELECT SUM(g.GioTinh) FROM #gd g WHERE g.TaiKhoanId = o.TaiKhoanId AND g.IsOT = 1), 0),
               ISNULL((SELECT SUM(g.GioTinh) FROM #gd g JOIN #otn o2 ON o2.TaiKhoanId = g.TaiKhoanId AND o2.Ngay = g.Ngay AND o2.Nghi = 1 WHERE g.TaiKhoanId = o.TaiKhoanId AND g.IsOT = 1), 0),
               ISNULL((SELECT SUM(g.GioTinh) FROM #gd g WHERE g.TaiKhoanId = o.TaiKhoanId AND g.IsOT = 1), 0)
        FROM #otn o GROUP BY o.TaiKhoanId;
        UPDATE g SET GioTinh = g.GioTinh * @otHsNghi FROM #gd g JOIN #otn o ON o.TaiKhoanId = g.TaiKhoanId AND o.Ngay = g.Ngay WHERE g.IsOT = 1 AND o.Nghi = 1;
    END
    INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD)
    SELECT TaiKhoanId, DuAnId, SUM(Gio), ROUND(SUM(GioTinh * HeSo), 2) FROM #gd GROUP BY TaiKhoanId, DuAnId;
    -- 11/12/2026: người duyệt — giờ quy đổi = @tlDuyet × giờ đã duyệt của người của mình (theo dự án của việc); giờ công thật không đổi
    CREATE TABLE #gdk (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, GioDuyet decimal(12,2));
    IF @tlDuyet > 0
    BEGIN
        INSERT INTO #gdk (TaiKhoanId, DuAnId, GioDuyet)
        SELECT n.TaiKhoanId, c.DuAnId, SUM(CAST(ISNULL(d.SoGioCong,0) AS decimal(12,2)))
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
        JOIN #ng n ON n.UserName = d.NguoiDuyetGio
        JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId
        WHERE ISNULL(d.IsDeleted,0) = 0 AND d.DuyetGio = 1 AND d.NguoiTao <> d.NguoiDuyetGio
          AND d.NgayHoanThanh >= @tu AND d.NgayHoanThanh < @denEx AND ISNULL(d.SoGioCong,0) > 0
          AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN w WHERE w.UserName = d.NguoiTao AND dbo.fn_QCV_NguoiDuyetMacDinh(w.Id) = a.Id)
          AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0))
        GROUP BY n.TaiKhoanId, c.DuAnId;
        INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD) SELECT TaiKhoanId, DuAnId, 0, ROUND(GioDuyet * @tlDuyet, 2) FROM #gdk;
        SELECT TaiKhoanId, DuAnId, SUM(Gio) Gio, SUM(GioQD) GioQD INTO #gio2 FROM #gio GROUP BY TaiKhoanId, DuAnId;
        TRUNCATE TABLE #gio;
        INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD) SELECT TaiKhoanId, DuAnId, Gio, GioQD FROM #gio2;
    END

    -- 08/12/2026: ĐÓNG GÓP QUẢN LÝ / VẬN HÀNH — cộng thêm GioQD (không cộng giờ thật) cho người duyệt HT / kiểm tra việc trong tháng. Tắt ($.congVanHanh) → bỏ qua.
    IF @vhDuyet > 0 OR @vhKiemTra > 0
    BEGIN
        CREATE TABLE #vh (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, GioQD decimal(12,2));
        IF @vhDuyet > 0
            INSERT INTO #vh (TaiKhoanId, DuAnId, GioQD)
            SELECT h.NguoiDuyetThucTeId, c.DuAnId, COUNT(*) * @vhDuyet
            FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId AND ISNULL(c.IsDeleted,0) = 0
            JOIN #ng n ON n.TaiKhoanId = h.NguoiDuyetThucTeId
            WHERE h.NgayDuyet IS NOT NULL AND h.NgayDuyet >= @tu AND h.NgayDuyet < @denEx
            GROUP BY h.NguoiDuyetThucTeId, c.DuAnId;
        IF @vhKiemTra > 0
            INSERT INTO #vh (TaiKhoanId, DuAnId, GioQD)
            SELECT c.NguoiKiemTraId, c.DuAnId, COUNT(*) * @vhKiemTra
            FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #ng n ON n.TaiKhoanId = c.NguoiKiemTraId
            WHERE ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 AND c.NguoiKiemTraId <> c.NguoiThucHienId
              AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) >= @tu AND ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) < @denEx
            GROUP BY c.NguoiKiemTraId, c.DuAnId;
        MERGE #gio AS g
        USING (SELECT TaiKhoanId, DuAnId, SUM(GioQD) GioQD FROM #vh GROUP BY TaiKhoanId, DuAnId) AS v
          ON g.TaiKhoanId = v.TaiKhoanId AND (g.DuAnId = v.DuAnId OR (g.DuAnId IS NULL AND v.DuAnId IS NULL))
        WHEN MATCHED THEN UPDATE SET GioQD = g.GioQD + v.GioQD
        WHEN NOT MATCHED BY TARGET THEN INSERT (TaiKhoanId, DuAnId, Gio, GioQD) VALUES (v.TaiKhoanId, v.DuAnId, 0, v.GioQD);
    END

    -- 11/12/2026 (2): giờ duyệt 100% có trần ngày → cộng vào giờ quy đổi (giờ công thật không đổi), chia dự án theo tỷ lệ giờ duyệt trong ngày
    CREATE TABLE #gdt (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, GioDuyet decimal(12,2), GioChuaTran decimal(12,2));
    IF @duyet100 = 1
    BEGIN
        INSERT INTO #gdt (TaiKhoanId, DuAnId, GioDuyet, GioChuaTran)
        SELECT g.TaiKhoanId, g.DuAnId, ROUND(SUM(g.Gio * CASE WHEN x.Tong > @tranQL THEN @tranQL / x.Tong ELSE 1 END), 2), ROUND(SUM(g.Gio), 2)
        FROM #gdd g JOIN #ng n ON n.TaiKhoanId = g.TaiKhoanId
        JOIN (SELECT TaiKhoanId, Ngay, SUM(Gio) Tong FROM #gdd GROUP BY TaiKhoanId, Ngay) x ON x.TaiKhoanId = g.TaiKhoanId AND x.Ngay = g.Ngay
        GROUP BY g.TaiKhoanId, g.DuAnId;
        INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD) SELECT TaiKhoanId, DuAnId, 0, GioDuyet FROM #gdt;
        SELECT TaiKhoanId, DuAnId, SUM(Gio) Gio, SUM(GioQD) GioQD INTO #gio3 FROM #gio GROUP BY TaiKhoanId, DuAnId;
        TRUNCATE TABLE #gio;
        INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD) SELECT TaiKhoanId, DuAnId, Gio, GioQD FROM #gio3;
    END

    /* Tổng hợp */
    CREATE TABLE #kq (TaiKhoanId uniqueidentifier PRIMARY KEY, CC decimal(9,2) NULL, Cong decimal(9,2), Tru decimal(9,2), PL decimal(9,2), Diem decimal(9,2), XepLoai varchar(2), Liet bit, SoViec int, Gio decimal(12,2), HeSo decimal(9,4), TichLuy decimal(14,2), ChiTiet nvarchar(max), GioQD decimal(12,2) NULL);
    INSERT INTO #kq (TaiKhoanId, Cong, Tru, PL, Liet, SoViec, Gio, GioQD)
    SELECT n.TaiKhoanId,
        ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = n.TaiKhoanId AND Nhom = 'CONG' AND Ma <> 'CHUYENCAN'), 0),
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
    -- 06/12/2026: chuyên cần cộng có trần riêng (đã áp khi tạo dòng / điều chỉnh tay), không chung trần tranCong
    UPDATE k SET CC = ISNULL((SELECT SUM(Diem) FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND Nhom = 'CONG' AND Ma = 'CHUYENCAN'), 0) FROM #kq k;
    -- phần cộng (tiêu chí cộng + Phụ lục dương) chung trần tranCong; Phụ lục âm trừ thẳng
    UPDATE #kq SET Diem = @goc
        + CASE WHEN Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END > @tranCong THEN @tranCong ELSE Cong + CASE WHEN PL > 0 THEN PL ELSE 0 END END
        - Tru + CASE WHEN PL < 0 THEN PL ELSE 0 END + ISNULL(CC, 0);
    UPDATE #kq SET Diem = CASE WHEN Diem < @min THEN @min ELSE Diem END;
    -- điều chỉnh điểm cuối tháng (ghi đè sau cùng)
    UPDATE #kq SET DiemGocTinh = Diem;
    UPDATE k SET Diem = c.GiaTri FROM #kq k JOIN #dc c ON c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'DIEM';
    UPDATE k SET XepLoai = CASE WHEN k.Liet = 1 THEN 'F' ELSE x.ma END
    FROM #kq k OUTER APPLY (SELECT TOP 1 ma FROM OPENJSON(@js,'$.xepLoai') WITH (tu decimal(9,2), ma varchar(2)) WHERE k.Diem >= tu ORDER BY tu DESC) x;
    UPDATE #kq SET HeSo = CASE WHEN @nhan = 1 THEN Diem / 100.0 ELSE 1 END;
    -- (4) giờ quản lý của trưởng phòng = bình quân 1 nhân viên (giờ quy đổi × tỷ lệ đã duyệt) × hệ số chức danh → cộng vào giờ quy đổi,
    --     rồi nhân điểm tháng của chính trưởng phòng như mọi người
    CREATE TABLE #tp (TaiKhoanId uniqueidentifier PRIMARY KEY, GioQL decimal(12,2), BQ decimal(12,4), SoNV int, TyLe decimal(9,4), HeSoCD decimal(9,4), San decimal(14,4), DungSan bit);
    IF @truongPhong = 1 OR @chiSan = 1
    BEGIN
        SELECT x.TaiKhoanId, SUM(x.Gio) Gio, SUM(x.Gio * x.Duyet) GioDuyet
        INTO #tyd
        FROM (SELECT g.TaiKhoanId, g.Gio,
                     CASE WHEN ct.DuyetGio = 1 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT h WHERE h.CongViecId IN (cv.Id, cv.ParentId) AND h.NgayDuyet IS NOT NULL)
                          THEN 1 ELSE 0 END Duyet
              FROM #gd g JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.Id = g.Id JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
              WHERE g.IsOT = 0) x
        GROUP BY x.TaiKhoanId;
        INSERT INTO #tp (TaiKhoanId, BQ, SoNV, TyLe)
        SELECT v.QL, CAST(SUM(k.GioQD * y.GioDuyet / y.Gio) / COUNT(*) AS decimal(12,4)), COUNT(*), CAST(SUM(y.GioDuyet) / NULLIF(SUM(y.Gio), 0) AS decimal(9,4))
        FROM #nv v JOIN #kq k ON k.TaiKhoanId = v.TaiKhoanId JOIN #tyd y ON y.TaiKhoanId = v.TaiKhoanId
        WHERE y.Gio > 0 AND k.GioQD > 0
        GROUP BY v.QL;
        -- người phụ trách có nhân viên có điểm nhưng không có giờ (không OT) đã tính bình quân → vẫn xét mức sàn
        INSERT INTO #tp (TaiKhoanId, BQ, SoNV, TyLe)
        SELECT v.QL, 0, COUNT(*), 0 FROM #nv v JOIN #kq k ON k.TaiKhoanId = v.TaiKhoanId
        WHERE k.GioQD > 0 AND NOT EXISTS (SELECT 1 FROM #tp t WHERE t.TaiKhoanId = v.QL) AND EXISTS (SELECT 1 FROM #kq q WHERE q.TaiKhoanId = v.QL)
        GROUP BY v.QL;
        UPDATE t SET HeSoCD = ISNULL(x.HeSo, 1) FROM #tp t JOIN #ng n ON n.TaiKhoanId = t.TaiKhoanId
        OUTER APPLY (SELECT TOP (1) TRY_CAST(JSON_VALUE(j.value, '$.heSo') AS decimal(9,4)) HeSo
                     FROM dbo.THONGTINNHANSU s JOIN dbo.DM_CHUCVU cv ON cv.Id = s.ChucVuId
                     CROSS APPLY OPENJSON(@js, '$.tichLuy.truongPhong.chucDanh') j
                     WHERE s.Id = n.NhanSuId AND cv.TenChucVu LIKE JSON_VALUE(j.value, '$.mau') ORDER BY CAST(j.[key] AS int)) x;
        UPDATE #tp SET HeSoCD = 1 WHERE HeSoCD IS NULL OR HeSoCD <= 0;
        UPDATE #tp SET GioQL = CASE WHEN @truongPhong = 1 THEN ROUND(BQ * HeSoCD, 2) ELSE 0 END, DungSan = 0;
        -- sàn: trưởng phòng không thấp hơn người cao nhất phòng trong tháng (toàn bộ điểm tích luỹ của nhân viên) × $.tichLuy.truongPhong.sanNguoiCaoNhat
        IF @sanTP > 0
        BEGIN
            UPDATE t SET San = s.San FROM #tp t
            JOIN (SELECT v.QL, MAX(k.GioQD * k.HeSo) * @sanTP San
                  FROM #nv v JOIN #kq k ON k.TaiKhoanId = v.TaiKhoanId
                  WHERE k.GioQD > 0 GROUP BY v.QL) s ON s.QL = t.TaiKhoanId;
            UPDATE t SET GioQL = ROUND(t.San / k.HeSo - ISNULL(k.GioQD, 0), 2), DungSan = 1
            FROM #tp t JOIN #kq k ON k.TaiKhoanId = t.TaiKhoanId
            WHERE k.HeSo > 0 AND t.San / k.HeSo - ISNULL(k.GioQD, 0) > t.GioQL;
        END
        UPDATE k SET GioQD = ISNULL(k.GioQD, 0) + t.GioQL FROM #kq k JOIN #tp t ON t.TaiKhoanId = k.TaiKhoanId;
        -- lượt 2: nhân viên cũng là trưởng nhóm (đã cộng giờ quản lý) → cấp trên vẫn phải hơn
        IF @sanTP > 0
        BEGIN
            SELECT v.QL, MAX(k.GioQD * k.HeSo) * @sanTP San INTO #san2
            FROM #nv v JOIN #kq k ON k.TaiKhoanId = v.TaiKhoanId WHERE k.GioQD > 0 GROUP BY v.QL;
            SELECT t.TaiKhoanId, ROUND(s.San / k.HeSo - k.GioQD, 2) Them INTO #them2
            FROM #tp t JOIN #kq k ON k.TaiKhoanId = t.TaiKhoanId JOIN #san2 s ON s.QL = t.TaiKhoanId
            WHERE k.HeSo > 0 AND s.San / k.HeSo - k.GioQD > 0;
            UPDATE t SET GioQL = t.GioQL + x.Them, DungSan = 1, San = s.San FROM #tp t JOIN #them2 x ON x.TaiKhoanId = t.TaiKhoanId JOIN #san2 s ON s.QL = t.TaiKhoanId;
            UPDATE k SET GioQD = k.GioQD + x.Them FROM #kq k JOIN #them2 x ON x.TaiKhoanId = k.TaiKhoanId;
        END
        -- chia giờ quản lý theo dự án của nhân viên (tỷ lệ giờ quy đổi) cho bảng điểm theo dự án
        INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD)
        SELECT t.TaiKhoanId, g.DuAnId, 0, ROUND(t.GioQL * SUM(g.GioQD) / NULLIF(MAX(s.Tong), 0), 2)
        FROM #tp t JOIN #nv v ON v.QL = t.TaiKhoanId JOIN #gio g ON g.TaiKhoanId = v.TaiKhoanId
        CROSS APPLY (SELECT SUM(g2.GioQD) Tong FROM #nv v2 JOIN #gio g2 ON g2.TaiKhoanId = v2.TaiKhoanId WHERE v2.QL = t.TaiKhoanId) s
        WHERE g.DuAnId IS NOT NULL
        GROUP BY t.TaiKhoanId, t.GioQL, g.DuAnId;
        SELECT TaiKhoanId, DuAnId, SUM(Gio) Gio, SUM(GioQD) GioQD INTO #gio4 FROM #gio GROUP BY TaiKhoanId, DuAnId;
        TRUNCATE TABLE #gio;
        INSERT INTO #gio (TaiKhoanId, DuAnId, Gio, GioQD) SELECT TaiKhoanId, DuAnId, Gio, GioQD FROM #gio4;
    END
    UPDATE #kq SET TichLuy = ROUND(GioQD * @dmg * HeSo, 2);
    UPDATE k SET ChiTiet = (SELECT
            JSON_QUERY((SELECT Nhom, Ma, SoLan, Diem, Goc, CAST(CASE WHEN EXISTS (SELECT 1 FROM #dc c WHERE c.TaiKhoanId = k.TaiKhoanId AND c.Truong = 'TC:' + #d.Nhom + ':' + #d.Ma) THEN 1 ELSE 0 END AS bit) DaSua
                        FROM #d WHERE TaiKhoanId = k.TaiKhoanId AND (Diem <> 0 OR SoLan <> 0 OR Goc <> 0) FOR JSON PATH)) AS TieuChi,
            JSON_QUERY((SELECT Truong, GiaTri, Nguoi, Ngay, LyDo FROM #dc WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS DieuChinh,
            k.GioGoc, k.DiemGocTinh, k.GioQD,
            JSON_QUERY((SELECT OtKhai, OtKhongKhop, OtVuotTran, OtNgayNghi, OtTinh, @otTran AS TranGio, @otHsNghi AS HeSoNgayNghi FROM #otl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS TangCa,
            JSON_QUERY((SELECT TieuChi, Diem FROM #pl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH)) AS PhuLuc,
            JSON_QUERY((SELECT SoViec, SoCoHan, DungHan, SomHan, Tre13, Tre3, KhongLoi, OT, Loi1, Loi2, Loi3, TraVe, QuaHan, NoiQuy, NgayNghi, GioChoDuyet, SoViecSao, SaoKQTB, SoXetKL, CcNgayDu, CcNgayThieu, CcDiem FROM #sl WHERE TaiKhoanId = k.TaiKhoanId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS SoLieu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM #kq k;
    -- 11/12/2026: ghi rõ phần giờ duyệt người của mình trong chi tiết
    IF @tlDuyet > 0
        UPDATE k SET ChiTiet = JSON_MODIFY(JSON_MODIFY(k.ChiTiet, '$.GioDuyetNguoiCuaMinh', x.Gio), '$.TyLeGioDuyet', @tlDuyet)
        FROM #kq k JOIN (SELECT TaiKhoanId, SUM(GioDuyet) Gio FROM #gdk GROUP BY TaiKhoanId) x ON x.TaiKhoanId = k.TaiKhoanId;
    UPDATE k SET ChiTiet = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(k.ChiTiet, '$.GioDuyetTichLuy', x.Gio), '$.GioDuyetChuaTran', x.Goc), '$.TranGioDuyetNgay', @tranQL)
    FROM #kq k JOIN (SELECT TaiKhoanId, SUM(GioDuyet) Gio, SUM(GioChuaTran) Goc FROM #gdt GROUP BY TaiKhoanId) x ON x.TaiKhoanId = k.TaiKhoanId;
    IF @truongPhong = 1 OR @chiSan = 1
        UPDATE k SET ChiTiet = JSON_MODIFY(k.ChiTiet, '$.TruongPhong', JSON_QUERY((SELECT t.GioQL AS GioQuanLy, t.BQ AS GioBinhQuan1Nguoi, t.SoNV AS SoNhanVien, t.TyLe AS TyLeDaDuyet, t.HeSoCD AS HeSoChucDanh, t.San AS SanNguoiCaoNhat, t.DungSan AS ApDungSan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
        FROM #kq k JOIN #tp t ON t.TaiKhoanId = k.TaiKhoanId;

    -- 12/12 một tài khoản kèm nhân viên: chỉ ghi / trả kết quả của tài khoản đích (nhân viên chỉ dùng để tính phần trưởng phòng)
    IF @iTaiKhoanId IS NOT NULL
    BEGIN
        DELETE FROM #kq WHERE TaiKhoanId <> @iTaiKhoanId;
        DELETE FROM #gio WHERE TaiKhoanId <> @iTaiKhoanId;
        DELETE FROM #mien WHERE TaiKhoanId <> @iTaiKhoanId;
    END
    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        -- 06/12/2026: người miễn tính điểm — bỏ dòng điểm CHƯA chốt của tháng này
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN #mien m ON m.TaiKhoanId = d.TaiKhoanId WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_KHIEUNAI kn WHERE kn.DiemThangId = d.Id);   -- 12/12 giữ khiếu nại (FK_HR_DTKN_DT)
        DELETE d FROM dbo.HR_DIEMTHANG d JOIN #mien m ON m.TaiKhoanId = d.TaiKhoanId WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_DIEMTHANG_KHIEUNAI kn WHERE kn.DiemThangId = d.Id);   -- 12/12 giữ khiếu nại (FK_HR_DTKN_DT)
        MERGE dbo.HR_DIEMTHANG AS t
        USING #kq AS s ON t.TaiKhoanId = s.TaiKhoanId AND t.Nam = @iNam AND t.Thang = @iThang
        WHEN MATCHED AND t.TrangThai = 0
             -- GHI KHI ĐỔI 13/12: chỉ cập nhật khi khác số đã lưu (ép đúng kiểu cột rồi so, an toàn NULL nhờ EXCEPT)
             AND EXISTS (SELECT t.CauHinhId, t.PhienBan, t.DiemGoc, t.DiemCong, t.DiemTru, t.DiemPhuLuc, t.Diem, t.XepLoai, t.DiemLiet, t.SoViecHT, t.GioCong, t.HeSo, t.DiemTichLuy, t.ChiTietJson
                         EXCEPT
                         SELECT @chId, @pb, CAST(@goc AS DECIMAL(9,2)), CAST(s.Cong AS DECIMAL(9,2)), CAST(s.Tru AS DECIMAL(9,2)), CAST(s.PL AS DECIMAL(9,2)), CAST(s.Diem AS DECIMAL(9,2)),
                                CAST(s.XepLoai AS VARCHAR(2)), CAST(s.Liet AS BIT), CAST(s.SoViec AS INT), CAST(s.Gio AS DECIMAL(12,2)), CAST(s.HeSo AS DECIMAL(9,4)), CAST(s.TichLuy AS DECIMAL(14,2)), CAST(s.ChiTiet AS NVARCHAR(MAX)))
             THEN UPDATE SET CauHinhId = @chId, PhienBan = @pb, DiemGoc = @goc, DiemCong = s.Cong, DiemTru = s.Tru, DiemPhuLuc = s.PL, Diem = s.Diem,
             XepLoai = s.XepLoai, DiemLiet = s.Liet, SoViecHT = s.SoViec, GioCong = s.Gio, HeSo = s.HeSo, DiemTichLuy = s.TichLuy, ChiTietJson = s.ChiTiet, NgayTinh = GETDATE()
        WHEN NOT MATCHED THEN INSERT (Id, TaiKhoanId, Nam, Thang, CauHinhId, PhienBan, DiemGoc, DiemCong, DiemTru, DiemPhuLuc, Diem, XepLoai, DiemLiet, SoViecHT, GioCong, HeSo, DiemTichLuy, ChiTietJson, TrangThai, NgayTinh)
             VALUES (NEWID(), s.TaiKhoanId, @iNam, @iThang, @chId, @pb, @goc, s.Cong, s.Tru, s.PL, s.Diem, s.XepLoai, s.Liet, s.SoViec, s.Gio, s.HeSo, s.TichLuy, s.ChiTiet, 0, GETDATE());
        -- GHI KHI ĐỔI 13/12: chỉ làm lại điểm theo dự án của dòng có danh sách khác (số dòng hoặc giá trị)
        SELECT d.Id INTO #dtDoi
        FROM dbo.HR_DIEMTHANG d JOIN #kq k ON k.TaiKhoanId = d.TaiKhoanId
        WHERE d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0
          AND ((SELECT COUNT(*) FROM dbo.HR_DIEMTHANG_DUAN x WHERE x.DiemThangId = d.Id) <> (SELECT COUNT(*) FROM #gio g WHERE g.TaiKhoanId = d.TaiKhoanId)
               OR EXISTS (SELECT x.DuAnId, x.GioCong, x.DiemTichLuy FROM dbo.HR_DIEMTHANG_DUAN x WHERE x.DiemThangId = d.Id
                          EXCEPT SELECT g.DuAnId, CAST(g.Gio AS DECIMAL(12,2)), CAST(ROUND(g.GioQD * @dmg * k.HeSo, 2) AS DECIMAL(14,2)) FROM #gio g WHERE g.TaiKhoanId = d.TaiKhoanId)
               OR EXISTS (SELECT g.DuAnId, CAST(g.Gio AS DECIMAL(12,2)), CAST(ROUND(g.GioQD * @dmg * k.HeSo, 2) AS DECIMAL(14,2)) FROM #gio g WHERE g.TaiKhoanId = d.TaiKhoanId
                          EXCEPT SELECT x.DuAnId, x.GioCong, x.DiemTichLuy FROM dbo.HR_DIEMTHANG_DUAN x WHERE x.DiemThangId = d.Id));
        DELETE x FROM dbo.HR_DIEMTHANG_DUAN x JOIN #dtDoi z ON z.Id = x.DiemThangId;
        INSERT INTO dbo.HR_DIEMTHANG_DUAN (DiemThangId, DuAnId, GioCong, DiemTichLuy)
        SELECT d.Id, g.DuAnId, g.Gio, ROUND(g.GioQD * @dmg * k.HeSo, 2)
        FROM #gio g JOIN #kq k ON k.TaiKhoanId = g.TaiKhoanId JOIN dbo.HR_DIEMTHANG d ON d.TaiKhoanId = g.TaiKhoanId AND d.Nam = @iNam AND d.Thang = @iThang AND d.TrangThai = 0
        JOIN #dtDoi z ON z.Id = d.Id;
        COMMIT;
    END
    SELECT k.TaiKhoanId, n.UserName, k.Cong DiemCong, k.Tru DiemTru, k.PL DiemPhuLuc, k.Diem, k.XepLoai, k.Liet DiemLiet, k.SoViec, k.Gio GioCong, k.HeSo, k.TichLuy DiemTichLuy, k.ChiTiet ChiTietJson
    FROM #kq k JOIN #ng n ON n.TaiKhoanId = k.TaiKhoanId ORDER BY k.Diem DESC;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* ---------- thủ tục ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DoiTuongCP
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX), @bg DATETIME = GETDATE();
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52801, N'Chưa đăng nhập.', 1;
    IF ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 0 SET @iJson = '{}';
    SET @iJson = ISNULL(NULLIF(@iJson, ''), '{}');

    DECLARE @laCeo BIT = CASE WHEN @u = 'ceo' OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @qCn INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'duan_doituongchiphicontroller');
    DECLARE @qKt INT = dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'ketoan_dinhmucchiphicontroller');
    DECLARE @xemTat BIT = CASE WHEN @laCeo = 1 OR @qCn & 1 = 1 OR @qKt & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @ganTat BIT = CASE WHEN @laCeo = 1 OR @qCn & 4 = 4 THEN 1 ELSE 0 END;
    DECLARE @suaDm  BIT = CASE WHEN @laCeo = 1 OR @qKt & 4 = 4 THEN 1 ELSE 0 END;

    DECLARE @tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), @den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE);
    IF @tu IS NULL SET @tu = DATEFROMPARTS(YEAR(@bg), 1, 1);
    IF @den IS NULL SET @den = CAST(@bg AS DATE);

    /* dự án giỏ chung = nội bộ chưa gắn trung tâm */
    DECLARE @gio TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @gio SELECT q.DuAnId FROM dbo.DUAN_QUANTRI_CO q WHERE q.LaNoiBo = 1 AND q.TrungTamMa IS NULL;

    /* ===================== danh mục ===================== */
    IF @iLenh = 'dtc-dm'
    BEGIN
        SELECT @kq = (SELECT
            Quyen = JSON_QUERY((SELECT @xemTat XemTat, @ganTat GanTat, @suaDm SuaDm FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            TrungTam = (SELECT Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu, IsActived, NguoiSua, NgaySua FROM dbo.DM_DUAN_TRUNGTAM ORDER BY ThuTu, Ma FOR JSON PATH, INCLUDE_NULL_VALUES),
            DuAnNoiBo = (SELECT CAST(q.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, q.TrungTamMa, q.GhiChu,
                                Gio = (SELECT CAST(SUM(ct.SoGioCong) AS DECIMAL(12,1)) FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id
                                       WHERE cv.DuAnId = q.DuAnId AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den))
                         FROM dbo.DUAN_QUANTRI_CO q JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId WHERE q.LaNoiBo = 1 ORDER BY d.MaDuAn FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    IF @iLenh = 'dtc-dm-luu'
    BEGIN
        IF @suaDm = 0 THROW 52802, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        BEGIN TRAN;
        MERGE dbo.DM_DUAN_TRUNGTAM t
        USING (SELECT UPPER(LTRIM(RTRIM(Ma))) Ma, LTRIM(RTRIM(TenGoi)) TenGoi, MoTa, ISNULL(NULLIF(TieuThuc, ''), 'GIO') TieuThuc, ISNULL(ChiQuanTri, 0) ChiQuanTri, ISNULL(ThuTu, 0) ThuTu, ISNULL(IsActived, 1) IsActived
               FROM OPENJSON(@iJson, '$.TrungTam') WITH (Ma VARCHAR(20), TenGoi NVARCHAR(200), MoTa NVARCHAR(500), TieuThuc VARCHAR(20), ChiQuanTri BIT, ThuTu INT, IsActived BIT)
               WHERE NULLIF(LTRIM(RTRIM(Ma)), '') IS NOT NULL AND NULLIF(LTRIM(RTRIM(TenGoi)), '') IS NOT NULL
                 AND ISNULL(NULLIF(TieuThuc, ''), 'GIO') IN ('GIO', 'DOANHTHU', 'GIATRIHD', 'NGUOI', 'KHONG')) s
        ON t.Ma = s.Ma
        WHEN MATCHED AND (t.TenGoi <> s.TenGoi OR (s.MoTa IS NOT NULL AND ISNULL(t.MoTa, N'') <> LTRIM(RTRIM(s.MoTa))) OR t.TieuThuc <> s.TieuThuc OR t.ChiQuanTri <> s.ChiQuanTri OR t.ThuTu <> s.ThuTu OR t.IsActived <> s.IsActived)
            THEN UPDATE SET TenGoi = s.TenGoi, MoTa = CASE WHEN s.MoTa IS NULL THEN t.MoTa ELSE NULLIF(LTRIM(RTRIM(s.MoTa)), N'') END, TieuThuc = s.TieuThuc, ChiQuanTri = s.ChiQuanTri, ThuTu = s.ThuTu, IsActived = s.IsActived, NguoiSua = @u, NgaySua = @bg
        WHEN NOT MATCHED THEN INSERT (Ma, TenGoi, MoTa, TieuThuc, ChiQuanTri, ThuTu, IsActived, NguoiSua) VALUES (s.Ma, s.TenGoi, NULLIF(LTRIM(RTRIM(s.MoTa)), N''), s.TieuThuc, s.ChiQuanTri, s.ThuTu, s.IsActived, @u);
        DECLARE @nTt INT = @@ROWCOUNT;
        /* dự án nội bộ: gắn / bỏ trung tâm (bỏ = giỏ chung) — dự án phải đã đánh dấu nội bộ (khối «Dự án nội bộ») */
        DECLARE @da TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, TrungTamMa VARCHAR(20));
        INSERT @da SELECT DISTINCT TRY_CAST(DuAnId AS UNIQUEIDENTIFIER), NULLIF(LTRIM(RTRIM(TrungTamMa)), '')
        FROM OPENJSON(@iJson, '$.DuAn') WITH (DuAnId VARCHAR(36), TrungTamMa VARCHAR(20)) WHERE TRY_CAST(DuAnId AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF EXISTS (SELECT 1 FROM @da a WHERE a.TrungTamMa IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM t WHERE t.Ma = a.TrungTamMa))
            THROW 52803, N'Trung tâm chi phí không có trong danh mục.', 1;
        INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua)
        SELECT q.DuAnId, 'TrungTamMa', q.TrungTamMa, a.TrungTamMa, @u, @bg
        FROM dbo.DUAN_QUANTRI_CO q JOIN @da a ON a.DuAnId = q.DuAnId
        WHERE q.LaNoiBo = 1 AND ISNULL(q.TrungTamMa, '') <> ISNULL(a.TrungTamMa, '');
        UPDATE q SET TrungTamMa = a.TrungTamMa, NguoiSua = @u, NgaySua = @bg
        FROM dbo.DUAN_QUANTRI_CO q JOIN @da a ON a.DuAnId = q.DuAnId
        WHERE q.LaNoiBo = 1 AND ISNULL(q.TrungTamMa, '') <> ISNULL(a.TrungTamMa, '');
        DECLARE @nDa INT = @@ROWCOUNT;
        COMMIT;
        SELECT @kq = (SELECT @nTt SoTrungTam, @nDa SoDuAn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ===================== việc trong giỏ chung (phạm vi người xem) ===================== */
    CREATE TABLE #v (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, TenCongViec NVARCHAR(1000), NguoiTao NVARCHAR(256),
                     TkId UNIQUEIDENTIFIER, Gio DECIMAL(12,2), NgayDau DATE, NgayCuoi DATE, MaMau NVARCHAR(60));
    IF @iLenh IN ('dtc-ds', 'dtc-goiy', 'dtc-gan')
    BEGIN
        INSERT #v (CongViecId, DuAnId, TenCongViec, NguoiTao, Gio, NgayDau, NgayCuoi)
        SELECT cv.Id, cv.DuAnId, MAX(cv.TenCongViec), MAX(ct.NguoiTao), SUM(ISNULL(ct.SoGioCong, 0)), MIN(CAST(ct.NgayHoanThanh AS DATE)), MAX(CAST(ct.NgayHoanThanh AS DATE))
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        JOIN @gio g ON g.DuAnId = cv.DuAnId
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0
             AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den)
        WHERE ISNULL(cv.IsDeleted, 0) = 0
        GROUP BY cv.Id, cv.DuAnId;
        UPDATE v SET TkId = a.Id FROM #v v JOIN dbo.TAIKHOAN a ON a.UserName = v.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0;
        UPDATE v SET MaMau = m.Ma FROM #v v JOIN dbo.DUAN_CONGVIEC_MAUMA m ON m.CongViecId = v.CongViecId;
        IF @xemTat = 0
            DELETE v FROM #v v
            WHERE NOT (v.TkId = @me
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.Id = v.TkId AND a.NguoiQuanLyId = @me)
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = v.TkId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0));
    END

    /* ===================== gợi ý (tính lại cho việc chưa gán trong phạm vi) ===================== */
    IF @iLenh = 'dtc-goiy'
    BEGIN
        DECLARE @ten TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, Bd NVARCHAR(1010));
        INSERT @ten SELECT v.CongViecId, dbo.fn_DUAN_CongViecMau_BoDau(v.TenCongViec) FROM #v v
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG d WHERE d.CongViecId = v.CongViecId);

        /* dự án ứng viên: không phải nội bộ, chưa xoá, có giờ hoặc tạo từ 2025 */
        CREATE TABLE #p (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Bd NVARCHAR(1010), MaBd NVARCHAR(300));
        INSERT #p SELECT d.Id, dbo.fn_DUAN_CongViecMau_BoDau(LEFT(ISNULL(d.TenDuAn, N''), 990)), dbo.fn_DUAN_CongViecMau_BoDau(LEFT(ISNULL(d.MaDuAn, N''), 280))
        FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = d.Id AND q.LaNoiBo = 1)
          AND (d.NgayTao >= '2025-01-01' OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id
                                                   WHERE cv.DuAnId = d.Id AND ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= DATEADD(YEAR, -1, @tu)));
        /* cặp từ liền nhau trong tên / mã dự án (bỏ cặp toàn từ chung, bỏ số), độ hiếm = số dự án chứa cặp; thứ tự từ lấy qua OPENJSON (SQL 2019 chưa có ordinal) */
        DECLARE @stop TABLE (Tu NVARCHAR(30) PRIMARY KEY);
        INSERT @stop SELECT DISTINCT value FROM STRING_SPLIT(N'du an cac cua cho cong viec tai lieu phan mem chinh ly hoa thong tin quan trien khai xay dung nang cap tinh thanh pho xa phuong huyen nam thuc hien goi thau mua sam thiet bi he nen tang dich vu ung luu tru dien tu va the theo trong nhung giai doan giao duc truong dai hoc trung tam van phong nhan su tren dia ban dao tao tham muc off nha nuoc chuyen doi so csdl lieu dulieu pm sh cly hs trao ho tro lien xu yeu cau phoi hop chuan bi gap go lap soan sua ra soat nghien cuu cung cap file bo dieu bao cao tinh hinh ke hoach ky thuat kinh te nghiem thu thanh toan hop dong cv to cong ty viec moi cu dang lam xong mot hai ba bon', N' ');
        CREATE TABLE #tk (DuAnId UNIQUEIDENTIFIER, i INT, Tu NVARCHAR(60), PRIMARY KEY (DuAnId, i));
        INSERT #tk SELECT p.DuAnId, CAST(j.[key] AS INT), j.value
        FROM #p p CROSS APPLY OPENJSON(N'["' + REPLACE(STRING_ESCAPE(LTRIM(RTRIM(p.Bd)) + N' | ' + LTRIM(RTRIM(p.MaBd)), 'json'), N' ', N'","') + N'"]') j
        WHERE j.value <> N'';
        CREATE TABLE #w (DuAnId UNIQUEIDENTIFIER, Tu NVARCHAR(130), PRIMARY KEY (DuAnId, Tu));
        INSERT #w SELECT DISTINCT a.DuAnId, a.Tu + N' ' + b.Tu
        FROM #tk a JOIN #tk b ON b.DuAnId = a.DuAnId AND b.i = a.i + 1
        WHERE a.Tu <> N'|' AND b.Tu <> N'|' AND LEN(a.Tu) >= 2 AND LEN(b.Tu) >= 2
          AND TRY_CAST(a.Tu AS INT) IS NULL AND TRY_CAST(b.Tu AS INT) IS NULL
          AND NOT (EXISTS (SELECT 1 FROM @stop x WHERE x.Tu = a.Tu) AND EXISTS (SELECT 1 FROM @stop x WHERE x.Tu = b.Tu));
        CREATE TABLE #df (Tu NVARCHAR(130) PRIMARY KEY, Df INT);
        INSERT #df SELECT Tu, COUNT(*) FROM #w GROUP BY Tu HAVING COUNT(*) <= 2;
        /* điểm tên: Σ 1/df của cặp từ hiếm có trong tên việc */
        CREATE TABLE #sc (CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Diem DECIMAL(9,3), SoTu INT, PRIMARY KEY (CongViecId, DuAnId));
        INSERT #sc SELECT t.CongViecId, w.DuAnId, SUM(1.0 / f.Df), COUNT(*)
        FROM @ten t JOIN #w w ON t.Bd LIKE N'% ' + w.Tu + N' %' JOIN #df f ON f.Tu = w.Tu
        GROUP BY t.CongViecId, w.DuAnId;
        /* người khai có giờ ở dự án đó trong ±60 ngày → cộng điểm */
        CREATE TABLE #lq (TkUser NVARCHAR(256), DuAnId UNIQUEIDENTIFIER, Gio DECIMAL(12,2), PRIMARY KEY (TkUser, DuAnId));
        INSERT #lq SELECT ct.NguoiTao, cv.DuAnId, SUM(ISNULL(ct.SoGioCong, 0))
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
        JOIN #p p ON p.DuAnId = cv.DuAnId
        WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= DATEADD(DAY, -60, @tu) AND ct.NgayHoanThanh < DATEADD(DAY, 61, @den)
          AND ct.NguoiTao IN (SELECT DISTINCT NguoiTao FROM #v)
        GROUP BY ct.NguoiTao, cv.DuAnId;

        ;WITH x AS (
            SELECT s.CongViecId, s.DuAnId, s.SoTu, Diem = s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END, CoLq = CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END,
                   rn = ROW_NUMBER() OVER (PARTITION BY s.CongViecId ORDER BY s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END DESC, s.SoTu DESC),
                   Diem2 = LEAD(s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END) OVER (PARTITION BY s.CongViecId ORDER BY s.Diem + CASE WHEN lq.DuAnId IS NOT NULL THEN 1 ELSE 0 END DESC, s.SoTu DESC)
            FROM #sc s JOIN #v v ON v.CongViecId = s.CongViecId
            LEFT JOIN #lq lq ON lq.TkUser = v.NguoiTao AND lq.DuAnId = s.DuAnId)
        SELECT CongViecId, DuAnId, DoTinCay = CASE WHEN CoLq = 1 AND Diem - CoLq >= 1 THEN 3 WHEN CoLq = 1 OR Diem >= 2 THEN 2 ELSE 1 END,
               LyDo = CONCAT(N'Tên việc khớp ', SoTu, N' cụm từ riêng của dự án', CASE WHEN CoLq = 1 THEN N'; người khai có giờ ở dự án này' ELSE N'' END)
        INTO #gyDa FROM x
        WHERE rn = 1 AND (Diem - CoLq) >= 0.5 AND (Diem2 IS NULL OR Diem >= Diem2 * 1.5);

        /* theo mẫu công việc chuẩn (tiền tố mã) → trung tâm */
        SELECT t.CongViecId, TrungTamMa = CASE
                   WHEN v.MaMau LIKE 'NGHI%' THEN 'NGHI'
                   WHEN t.Bd LIKE N'% smartbee %' THEN 'SANPHAM'
                   WHEN v.MaMau LIKE 'HC-%' OR v.MaMau LIKE 'KT-%' THEN 'QLDN'
                   WHEN v.MaMau LIKE 'MK-%' OR v.MaMau LIKE 'DT-%' OR v.MaMau LIKE 'TV-%' THEN 'XUCTIEN'
                   WHEN v.MaMau LIKE 'VT-%' OR v.MaMau LIKE 'CT-%' THEN 'XUCTIEN'
                   WHEN v.MaMau LIKE 'PMO-%' THEN 'QLSX' END,
               DoTinCay = CASE WHEN v.MaMau LIKE 'NGHI%' THEN 3 WHEN t.Bd LIKE N'% smartbee %' OR v.MaMau LIKE 'HC-%' OR v.MaMau LIKE 'KT-%' OR v.MaMau LIKE 'MK-%' OR v.MaMau LIKE 'DT-%' OR v.MaMau LIKE 'TV-%' THEN 2 ELSE 1 END,
               LyDo = CASE WHEN t.Bd LIKE N'% smartbee %' AND ISNULL(v.MaMau, '') NOT LIKE 'NGHI%' THEN N'Tên việc nhắc sản phẩm SmartBee' ELSE N'Mẫu công việc chuẩn ' + ISNULL(v.MaMau, N'') END
        INTO #gyTt FROM @ten t JOIN #v v ON v.CongViecId = t.CongViecId;
        DELETE #gyTt WHERE TrungTamMa IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM m WHERE m.Ma = #gyTt.TrungTamMa AND m.IsActived = 1);

        /* việc sản xuất không khớp tên → dự án chính của người khai trong kỳ (≥ 60% giờ trực tiếp) — thấp */
        ;WITH tong AS (SELECT TkUser, SUM(Gio) G FROM #lq GROUP BY TkUser),
              chinh AS (SELECT l.TkUser, l.DuAnId, l.Gio, rn = ROW_NUMBER() OVER (PARTITION BY l.TkUser ORDER BY l.Gio DESC) FROM #lq l)
        SELECT t.CongViecId, c.DuAnId, DoTinCay = CAST(1 AS TINYINT),
               LyDo = CONCAT(N'Dự án chính của người khai trong kỳ (', CAST(ROUND(100.0 * c.Gio / NULLIF(tg.G, 0), 0) AS INT), N'% giờ trực tiếp)')
        INTO #gyChinh
        FROM @ten t JOIN #v v ON v.CongViecId = t.CongViecId
        JOIN chinh c ON c.TkUser = v.NguoiTao AND c.rn = 1 JOIN tong tg ON tg.TkUser = c.TkUser
        WHERE c.Gio >= 0.6 * tg.G AND tg.G >= 8
          AND (v.MaMau LIKE 'DEV-%' OR v.MaMau LIKE 'SH-%' OR v.MaMau LIKE 'TK-%' OR v.MaMau LIKE 'DA-%' OR v.MaMau LIKE 'IMP-%' OR v.MaMau LIKE 'QA-%' OR v.MaMau LIKE 'UI-%'
               OR v.MaMau LIKE 'DB-%' OR v.MaMau LIKE 'BA-%' OR v.MaMau LIKE 'KS-%' OR v.MaMau LIKE 'CS-%' OR v.MaMau LIKE 'OPS-%');

        BEGIN TRAN;
        DELETE g FROM dbo.DUAN_CONGVIEC_DOITUONG_GOIY g JOIN @ten t ON t.CongViecId = g.CongViecId;
        /* ưu tiên: khớp tên dự án (≥ vừa) > nghỉ / mẫu trung tâm > khớp tên thấp > dự án chính */
        INSERT dbo.DUAN_CONGVIEC_DOITUONG_GOIY (CongViecId, DuAnId, TrungTamMa, DoTinCay, LyDo, NgayTinh)
        SELECT t.CongViecId,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN d.DuAnId WHEN tt.CongViecId IS NOT NULL THEN NULL WHEN d.CongViecId IS NOT NULL THEN d.DuAnId ELSE c.DuAnId END,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN NULL WHEN tt.CongViecId IS NOT NULL THEN tt.TrungTamMa ELSE NULL END,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN d.DoTinCay WHEN tt.CongViecId IS NOT NULL THEN tt.DoTinCay WHEN d.CongViecId IS NOT NULL THEN d.DoTinCay ELSE c.DoTinCay END,
               CASE WHEN d.DoTinCay >= 2 AND ISNULL(tt.TrungTamMa, '') <> 'NGHI' THEN d.LyDo WHEN tt.CongViecId IS NOT NULL THEN tt.LyDo WHEN d.CongViecId IS NOT NULL THEN d.LyDo ELSE c.LyDo END,
               @bg
        FROM @ten t
        LEFT JOIN #gyDa d ON d.CongViecId = t.CongViecId
        LEFT JOIN #gyTt tt ON tt.CongViecId = t.CongViecId
        LEFT JOIN #gyChinh c ON c.CongViecId = t.CongViecId
        WHERE d.CongViecId IS NOT NULL OR tt.CongViecId IS NOT NULL OR c.CongViecId IS NOT NULL;
        DECLARE @nGy INT = @@ROWCOUNT;
        COMMIT;
        SELECT @kq = (SELECT (SELECT COUNT(*) FROM @ten) SoViec, @nGy SoGoiY FOR JSON PATH, WITHOUT_ARRAY_WRAPPER); SELECT @kq; RETURN;
    END

    /* ===================== danh sách ===================== */
    IF @iLenh = 'dtc-ds'
    BEGIN
        DECLARE @loc VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@iJson, '$.Loc'), ''), 'CHO'), @tim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Tim'))), N'');
        DECLARE @nguoiLoc NVARCHAR(256) = NULLIF(JSON_VALUE(@iJson, '$.NguoiTao'), N'');
        ;WITH r AS (
            SELECT v.*, dt.DuAnId GanDuAnId, dt.TrungTamMa GanTrungTam, dt.NguoiGan, dt.NgayGan, dt.Nguon,
                   gy.DuAnId GyDuAnId, gy.TrungTamMa GyTrungTam, gy.DoTinCay, gy.LyDo,
                   Nhom = CASE WHEN dt.CongViecId IS NOT NULL THEN 'DAGAN' WHEN gy.CongViecId IS NOT NULL THEN 'GOIY' ELSE 'CHUA' END
            FROM #v v
            LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG dt ON dt.CongViecId = v.CongViecId
            LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG_GOIY gy ON gy.CongViecId = v.CongViecId AND dt.CongViecId IS NULL
            WHERE (@nguoiLoc IS NULL OR v.NguoiTao = @nguoiLoc)
              AND (@tim IS NULL OR v.TenCongViec COLLATE Latin1_General_CI_AI LIKE N'%' + @tim + N'%' COLLATE Latin1_General_CI_AI
                   OR v.NguoiTao LIKE N'%' + @tim + N'%' OR ISNULL(v.MaMau, '') LIKE @tim + N'%'))
        SELECT r.* INTO #r FROM r;
        SELECT @kq = (SELECT
            Quyen = JSON_QUERY((SELECT @xemTat XemTat, @ganTat GanTat, @suaDm SuaDm FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Tu = @tu, Den = @den,
            Dem = JSON_QUERY((SELECT SUM(CASE WHEN Nhom <> 'DAGAN' THEN 1 ELSE 0 END) Cho, SUM(CASE WHEN Nhom = 'GOIY' THEN 1 ELSE 0 END) GoiY,
                          SUM(CASE WHEN Nhom = 'DAGAN' THEN 1 ELSE 0 END) DaGan, COUNT(*) Tat,
                          CAST(SUM(CASE WHEN Nhom <> 'DAGAN' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) GioCho, CAST(SUM(Gio) AS DECIMAL(12,1)) GioTat FROM #r FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            Dong = (SELECT TOP 300 CAST(r.CongViecId AS VARCHAR(36)) CongViecId, r.TenCongViec, r.MaMau, dc.MaDuAn DuAnChung, r.NguoiTao,
                           HoTen = LTRIM(RTRIM(ISNULL(a.HoLot, '') + ' ' + ISNULL(a.Ten, ''))), CAST(r.Gio AS DECIMAL(12,1)) Gio, r.NgayDau, r.NgayCuoi, r.Nhom,
                           CoGan = CASE WHEN @ganTat = 1 OR r.TkId = @me OR a.NguoiQuanLyId = @me
                                             OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = r.TkId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0) THEN 1 ELSE 0 END,
                           CAST(r.GyDuAnId AS VARCHAR(36)) GyDuAnId, gd.MaDuAn GyMaDuAn, gd.TenDuAn GyTenDuAn, r.GyTrungTam, gt.TenGoi GyTenTrungTam, r.DoTinCay, r.LyDo,
                           CAST(r.GanDuAnId AS VARCHAR(36)) GanDuAnId, ad.MaDuAn GanMaDuAn, ad.TenDuAn GanTenDuAn, r.GanTrungTam, at.TenGoi GanTenTrungTam, r.NguoiGan, r.NgayGan, r.Nguon
                    FROM #r r
                    LEFT JOIN dbo.TAIKHOAN a ON a.Id = r.TkId
                    LEFT JOIN dbo.DUAN_QUANLYDUAN dc ON dc.Id = r.DuAnId
                    LEFT JOIN dbo.DUAN_QUANLYDUAN gd ON gd.Id = r.GyDuAnId
                    LEFT JOIN dbo.DM_DUAN_TRUNGTAM gt ON gt.Ma = r.GyTrungTam
                    LEFT JOIN dbo.DUAN_QUANLYDUAN ad ON ad.Id = r.GanDuAnId
                    LEFT JOIN dbo.DM_DUAN_TRUNGTAM at ON at.Ma = r.GanTrungTam
                    WHERE (@loc = 'TAT') OR (@loc = 'CHO' AND r.Nhom <> 'DAGAN') OR (@loc = r.Nhom) OR (@loc = 'CHUA' AND r.Nhom = 'CHUA')
                    ORDER BY CASE r.Nhom WHEN 'GOIY' THEN 0 WHEN 'CHUA' THEN 1 ELSE 2 END, r.DoTinCay DESC, r.Gio DESC
                    FOR JSON PATH, INCLUDE_NULL_VALUES)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ===================== gán / bỏ / áp gợi ý (một lô) ===================== */
    IF @iLenh = 'dtc-gan'
    BEGIN
        DECLARE @ids TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT TRY_CAST(value AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson, '$.Ids') WHERE TRY_CAST(value AS UNIQUEIDENTIFIER) IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 52804, N'Chưa chọn việc.', 1;
        DECLARE @dDa UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
                @dTt VARCHAR(20) = NULLIF(UPPER(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.TrungTamMa')))), ''),
                @apGy BIT = CASE WHEN JSON_VALUE(@iJson, '$.ApGoiY') IN ('1', 'true') THEN 1 ELSE 0 END,
                @bo BIT = CASE WHEN JSON_VALUE(@iJson, '$.Bo') IN ('1', 'true') THEN 1 ELSE 0 END;
        IF @apGy = 0 AND @bo = 0 AND ((@dDa IS NULL AND @dTt IS NULL) OR (@dDa IS NOT NULL AND @dTt IS NOT NULL))
            THROW 52805, N'Chọn một dự án hoặc một trung tâm chi phí.', 1;
        IF @dDa IS NOT NULL AND (NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @dDa AND ISNULL(d.IsDeleted, 0) = 0)
                                 OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = @dDa AND q.LaNoiBo = 1))
            THROW 52806, N'Dự án đích phải là dự án có hợp đồng (không phải dự án nội bộ / chung).', 1;
        IF @dTt IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_DUAN_TRUNGTAM t WHERE t.Ma = @dTt AND t.IsActived = 1)
            THROW 52803, N'Trung tâm chi phí không có trong danh mục.', 1;
        /* chỉ việc trong giỏ chung + trong phạm vi + có quyền gán */
        DECLARE @ok TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY, DuAnId UNIQUEIDENTIFIER, TrungTamMa VARCHAR(20), Nguon VARCHAR(10));
        INSERT @ok
        SELECT v.CongViecId,
               CASE WHEN @bo = 1 THEN NULL WHEN @apGy = 1 THEN g.DuAnId ELSE @dDa END,
               CASE WHEN @bo = 1 THEN NULL WHEN @apGy = 1 THEN g.TrungTamMa ELSE @dTt END,
               CASE WHEN @apGy = 1 THEN 'GOIY' ELSE 'NGUOI' END
        FROM @ids i JOIN #v v ON v.CongViecId = i.CongViecId
        LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG_GOIY g ON g.CongViecId = v.CongViecId
        LEFT JOIN dbo.TAIKHOAN a ON a.Id = v.TkId
        WHERE (@ganTat = 1 OR v.TkId = @me OR a.NguoiQuanLyId = @me
               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = v.TkId AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0))
          AND (@apGy = 0 OR g.CongViecId IS NOT NULL);
        /* gợi ý có thể trỏ dự án vừa bị đánh dấu nội bộ → bỏ */
        DELETE o FROM @ok o WHERE o.DuAnId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = o.DuAnId AND q.LaNoiBo = 1);
        IF NOT EXISTS (SELECT 1 FROM @ok) THROW 52807, N'Không có việc nào bạn được gán (ngoài phạm vi hoặc không còn trong dự án chung).', 1;

        DECLARE @lo UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        INSERT dbo.DUAN_CONGVIEC_DOITUONG_LS (LoId, CongViecId, CuDuAnId, CuTrungTam, MoiDuAnId, MoiTrungTam, ThaoTac, Nguoi, Ngay)
        SELECT @lo, o.CongViecId, d.DuAnId, d.TrungTamMa, o.DuAnId, o.TrungTamMa, CASE WHEN @bo = 1 THEN 'BO' ELSE 'GAN' END, @u, @bg
        FROM @ok o LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG d ON d.CongViecId = o.CongViecId
        WHERE NOT (ISNULL(CAST(d.DuAnId AS VARCHAR(36)), '') = ISNULL(CAST(o.DuAnId AS VARCHAR(36)), '') AND ISNULL(d.TrungTamMa, '') = ISNULL(o.TrungTamMa, '')
                   AND (d.CongViecId IS NOT NULL OR @bo = 1));
        DECLARE @n INT = @@ROWCOUNT;
        DELETE d FROM dbo.DUAN_CONGVIEC_DOITUONG d JOIN @ok o ON o.CongViecId = d.CongViecId;
        IF @bo = 0
            INSERT dbo.DUAN_CONGVIEC_DOITUONG (CongViecId, DuAnId, TrungTamMa, Nguon, NguoiGan, NgayGan, LoId)
            SELECT CongViecId, DuAnId, TrungTamMa, Nguon, @u, @bg, @lo FROM @ok;
        COMMIT;
        SELECT @kq = (SELECT @n SoDong, CAST(@lo AS VARCHAR(36)) LoId, CAST((SELECT SUM(v.Gio) FROM #v v JOIN @ok o ON o.CongViecId = v.CongViecId) AS DECIMAL(12,1)) Gio
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ===================== phục hồi một lô ===================== */
    IF @iLenh = 'dtc-phuchoi'
    BEGIN
        DECLARE @loPh UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.LoId') AS UNIQUEIDENTIFIER);
        IF @loPh IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_LS WHERE LoId = @loPh) THROW 52808, N'Không tìm thấy lần gán.', 1;
        IF @ganTat = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_LS WHERE LoId = @loPh AND Nguoi <> @u)
            THROW 52809, N'Chỉ người đã gán hoặc người có quyền Sửa «Dự án · Đối tượng chi phí» được phục hồi.', 1;
        DECLARE @loMoi UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        /* chỉ phục hồi việc chưa bị lô sau thay đổi tiếp */
        SELECT l.* INTO #ph FROM dbo.DUAN_CONGVIEC_DOITUONG_LS l
        WHERE l.LoId = @loPh AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_LS s WHERE s.CongViecId = l.CongViecId AND s.Id > l.Id);
        INSERT dbo.DUAN_CONGVIEC_DOITUONG_LS (LoId, CongViecId, CuDuAnId, CuTrungTam, MoiDuAnId, MoiTrungTam, ThaoTac, Nguoi, Ngay)
        SELECT @loMoi, CongViecId, MoiDuAnId, MoiTrungTam, CuDuAnId, CuTrungTam, 'PHUCHOI', @u, @bg FROM #ph;
        DECLARE @nPh INT = @@ROWCOUNT;
        DELETE d FROM dbo.DUAN_CONGVIEC_DOITUONG d JOIN #ph p ON p.CongViecId = d.CongViecId;
        INSERT dbo.DUAN_CONGVIEC_DOITUONG (CongViecId, DuAnId, TrungTamMa, Nguon, NguoiGan, NgayGan, LoId)
        SELECT CongViecId, CuDuAnId, CuTrungTam, 'NGUOI', @u, @bg, @loMoi FROM #ph WHERE CuDuAnId IS NOT NULL OR CuTrungTam IS NOT NULL;
        COMMIT;
        SELECT @kq = (SELECT @nPh SoDong, (SELECT COUNT(*) FROM dbo.DUAN_CONGVIEC_DOITUONG_LS WHERE LoId = @loPh) - @nPh BoQua, CAST(@loMoi AS VARCHAR(36)) LoId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ===================== độ phủ hợp đồng theo tháng ===================== */
    IF @iLenh = 'dtc-phu'
    BEGIN
        IF @xemTat = 0 THROW 52810, N'Cần quyền Xem «Dự án · Đối tượng chi phí» hoặc «Kế toán · Định mức chi phí dự án».', 1;
        ;WITH g AS (
            SELECT Thang = DATEFROMPARTS(YEAR(ct.NgayHoanThanh), MONTH(ct.NgayHoanThanh), 1), ct.SoGioCong Gio,
                   Loai = CASE WHEN dt.DuAnId IS NOT NULL THEN 'HD'
                               WHEN dt.TrungTamMa IS NOT NULL THEN 'TT'
                               WHEN q.LaNoiBo = 1 AND q.TrungTamMa IS NOT NULL THEN 'TT'
                               WHEN q.LaNoiBo = 1 THEN 'CHUA'
                               ELSE 'HD' END,
                   TrungTam = COALESCE(dt.TrungTamMa, CASE WHEN dt.DuAnId IS NULL AND q.LaNoiBo = 1 THEN q.TrungTamMa END)
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
            JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId AND ISNULL(cv.IsDeleted, 0) = 0
            LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = cv.DuAnId
            LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG dt ON dt.CongViecId = cv.Id AND q.LaNoiBo = 1 AND q.TrungTamMa IS NULL
            WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den))
        SELECT @kq = (SELECT
            Thang = (SELECT Thang, CAST(SUM(Gio) AS DECIMAL(12,1)) Tong,
                            CAST(SUM(CASE WHEN Loai = 'HD' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) HopDong,
                            CAST(SUM(CASE WHEN Loai = 'TT' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) TrungTam,
                            CAST(SUM(CASE WHEN Loai = 'CHUA' THEN Gio ELSE 0 END) AS DECIMAL(12,1)) ChuaGan
                     FROM g GROUP BY Thang ORDER BY Thang FOR JSON PATH),
            TheoTrungTam = (SELECT g.TrungTam Ma, t.TenGoi, CAST(SUM(g.Gio) AS DECIMAL(12,1)) Gio
                            FROM g LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = g.TrungTam WHERE g.Loai = 'TT' GROUP BY g.TrungTam, t.TenGoi, t.ThuTu ORDER BY t.ThuTu FOR JSON PATH),
            Tu = @tu, Den = @den
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ===================== tìm dự án đích ===================== */
    IF @iLenh = 'dtc-duan-tim'
    BEGIN
        DECLARE @q NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Tim'))), N'');
        SELECT @kq = (SELECT TOP 30 CAST(d.Id AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn
                      FROM dbo.DUAN_QUANLYDUAN d
                      WHERE ISNULL(d.IsDeleted, 0) = 0
                        AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO q WHERE q.DuAnId = d.Id AND q.LaNoiBo = 1)
                        AND (@q IS NULL OR d.MaDuAn COLLATE Latin1_General_CI_AI LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI
                             OR d.TenDuAn COLLATE Latin1_General_CI_AI LIKE N'%' + @q + N'%' COLLATE Latin1_General_CI_AI)
                      ORDER BY d.NgayTao DESC
                      FOR JSON PATH);
        SELECT ISNULL(@kq, '[]'); RETURN;
    END;

    THROW 52811, N'Lệnh không hợp lệ.', 1;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* 06/12 tối: CONGTAC đã quyết toán = tạm ứng + chi thêm − thu hồi (DOCUMENTS/TaiChinh/khcp_tamung_06-12.sql; bản trước: _saoluu_fn_DUAN_ChiPhiThucTe_truoc_tamung_06-12.sql).
   06/12: + nguồn TAISAN (thiết bị giao dự án, một lần khi giao) + XE (chi phí phát sinh giao xe) — DOCUMENTS/DuAn/chiphi_taisan_xe_06-12.sql.
   05/12: hàm chi phí dùng chung — thêm tiền công chỉnh lý theo chấm công (tạm tính, không trùng). Bản cũ: _saoluu_fn_DUAN_ChiPhiThucTe_PROD_truoc_05-12.sql (DEV giống hệt).
   Gốc: DOCUMENTS/DuAn/chiphi_nguon_chung_03-12.sql — nếu chạy lại tệp gốc phải chạy lại khối này. */
/* =====================================================================================================================
   03/12/2026 — CHI PHÍ DỰ ÁN: MỘT NGUỒN DÙNG CHUNG (liên thông, không trùng, không rời rạc)
   Trước đây mỗi báo cáo tự cộng một tập bảng khác nhau → cùng 1 dự án mỗi màn một con số:
     · Lãi/lỗ (sp_DUAN_LaiLo_GetList): tự chi + phiếu chi + tạm ứng(công tác) + định kỳ + phân bổ lương — THIẾU đề nghị TT, tiền công thời vụ, ghi nhận thực tế
     · Điều hành tài chính: tự chi + đề nghị TT + tạm ứng + phiếu chi + định kỳ + lương — THIẾU tiền công thời vụ, ghi nhận thực tế
     · Dashboard: tạm ứng + thanh toán tạm ứng + phiếu chi; QLDA 360: bảng giải ngân riêng (trống)
   fn_DUAN_ChiPhiThucTe(@tu, @den): MỌI khoản chi thực tế gắn dự án, mỗi dòng 1 khoản có Nguon + link tới màn nhập gốc.
     Nguon: TUCHI (chi trực tiếp / CTV) · THOIVU (tiền công thời vụ theo chứng từ) · DNTT (đề nghị thanh toán đã duyệt, chưa lập phiếu chi)
            CONGTAC (tạm ứng công tác đã chi: đã quyết toán → số quyết toán, chưa → số tạm ứng; trừ tạm ứng lương)
            PHIEUCHI (phiếu chi tài chính) · GHINHAN (ghi nhận chi phí thực tế theo kế hoạch) · THUCHIEN (QLDA 360) · DINHKY (server/license, chia tháng)
     Chống trùng: đề nghị TT / tạm ứng đã lập PHIẾU CHI (TAICHINH_QUANLYCHI.ChungTuId) chỉ tính ở phiếu chi.
     TinhVao = 0: chứng từ tiền công thời vụ của tháng-dự án ĐÃ có bảng lương thời vụ (tự chi «thoivu-chitra») — chỉ là minh chứng, không cộng lại.
     NghiTrung = 1: cần người dùng xác nhận (tự chi trùng số tiền với chứng từ thời vụ; ghi nhận thực tế cùng tháng-dự án đã có tự chi) — KHÔNG tự loại.
   Lương nhân sự phân bổ theo giờ công (DUAN_PHANBO_CHIPHINHANSU / sp_DUAN_PhanBoChiPhiNhanSu_Tinh) giữ nguyên ở các báo cáo (tính theo tháng).
   sp_DUAN_ChiPhi_DoiChieu: tổng theo dự án × nguồn + dòng chi tiết + nghi trùng (màn «Đối chiếu chi phí»).
   CREATE OR ALTER — y hệt DEV + PROD.
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_ChiPhiThucTe (@tu DATE, @den DATE)
RETURNS TABLE
AS RETURN
(
    WITH thang AS (   -- các tháng trong khoảng (cho chi phí định kỳ)
        SELECT DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) T
        UNION ALL SELECT DATEADD(MONTH, 1, T) FROM thang WHERE DATEADD(MONTH, 1, T) <= @den
    ),
    phieu AS (SELECT ChungTuId FROM dbo.TAICHINH_QUANLYCHI WHERE ISNULL(IsDeleted, 0) = 0 AND ChungTuId IS NOT NULL),
    tv AS (SELECT DuAnId, Nam, Thang, SUM(SoTien) SoTien FROM dbo.HR_CHIPHI_DUAN_NHANSU WHERE ISNULL(IsDeleted, 0) = 0 GROUP BY DuAnId, Nam, Thang),
    luongTV AS (SELECT DISTINCT DuAnId, YEAR(NgayChi) Nam, MONTH(NgayChi) Thang FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0 AND GhiChu = 'thoivu-chitra'),
    tuChiThang AS (SELECT DISTINCT DuAnId, YEAR(NgayChi) Nam, MONTH(NgayChi) Thang FROM dbo.DUAN_CHIPHI_TUCHI WHERE ISNULL(IsDeleted, 0) = 0),
    ds AS (
        SELECT c.DuAnId, CAST(c.NgayChi AS DATE) Ngay, 'TUCHI' Nguon, CAST(c.Id AS VARCHAR(36)) NguonId, CAST(ISNULL(c.SoTien, 0) AS DECIMAL(18, 0)) SoTien,
               LEFT(c.NoiDungChi, 500) NoiDung, N'Đã chi' TrangThai, '/ChiPhiDuAn/Index' Url,
               CASE WHEN ISNULL(c.GhiChu, '') <> 'thoivu-chitra' AND EXISTS (SELECT 1 FROM tv WHERE tv.DuAnId = c.DuAnId AND tv.Nam = YEAR(c.NgayChi) AND tv.Thang = MONTH(c.NgayChi) AND tv.SoTien = c.SoTien) THEN 1 ELSE 0 END NghiTrung, 1 TinhVao
        FROM dbo.DUAN_CHIPHI_TUCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NOT NULL AND c.NgayChi >= @tu AND c.NgayChi < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT h.DuAnId, EOMONTH(DATEFROMPARTS(h.Nam, h.Thang, 1)), 'THOIVU', CAST(h.Id AS VARCHAR(36)), CAST(ISNULL(h.SoTien, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Tiền công ', h.Khoan, N' ', h.Thang, N'/', h.Nam, ISNULL(N' — ' + h.GhiChu, N'')), 500), CASE WHEN EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = h.DuAnId AND l.Nam = h.Nam AND l.Thang = h.Thang) THEN N'Chứng từ · đã nằm trong bảng lương thời vụ' ELSE N'Theo chứng từ' END, '/BangLuong/Index', 0,
               CASE WHEN EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = h.DuAnId AND l.Nam = h.Nam AND l.Thang = h.Thang) THEN 0 ELSE 1 END
        FROM dbo.HR_CHIPHI_DUAN_NHANSU h WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL
          AND DATEFROMPARTS(h.Nam, h.Thang, 1) >= DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) AND DATEFROMPARTS(h.Nam, h.Thang, 1) <= @den
        UNION ALL
        SELECT x.DuAnId, CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), 'DNTT', CAST(x.Id AS VARCHAR(36)), CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 500), CASE WHEN x.TrangThaiChiId = 1 THEN N'Đã chi' ELSE N'Đã duyệt · chưa chi' END, '/QuanLyDeNghiThanhToan/Index', 0, 1
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND x.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = x.Id)
          AND COALESCE(x.NgayDeNghi, x.NgayTao) >= @tu AND COALESCE(x.NgayDeNghi, x.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT u.DuAnId, CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), 'CONGTAC', CAST(u.Id AS VARCHAR(36)),
               -- 06/12/2026: đã quyết toán → chi thật = tạm ứng + đề nghị chi thêm − thừa (thu hồi) (= SoTienThanhToanTamUng); trước đây lấy nhầm chỉ phần đề nghị chi thêm
               CAST(CASE WHEN qt.SoQT IS NOT NULL THEN ISNULL(u.SoTienTamUng, 0) + qt.SoQT - qt.ThuHoi ELSE ISNULL(u.SoTienTamUng, 0) END AS DECIMAL(18, 0)),
               LEFT(ISNULL(u.LyDo, u.GhiChu), 500),
               CASE WHEN qt.SoQT IS NOT NULL THEN N'Đã quyết toán' + CASE WHEN qt.ThuHoi > 0 THEN N' · thu hồi ' + FORMAT(qt.ThuHoi, 'N0', 'vi-VN') ELSE N'' END ELSE N'Tạm ứng · chưa quyết toán' END,
               '/QuanLyTamUng/Index', 0, 1
        FROM dbo.DM_QUANLYTAMUNG u
        OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT, SUM(ISNULL(t.SoTienThanhToanTamUngThua, 0)) ThuHoi
                     FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0 AND u.DuAnId IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM phieu p WHERE p.ChungTuId = u.Id)
          AND COALESCE(u.NgayTamUng, u.NgayTao) >= @tu AND COALESCE(u.NgayTamUng, u.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT c.DuAnId, CAST(COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) AS DATE), 'PHIEUCHI', CAST(c.Id AS VARCHAR(36)), CAST(ISNULL(c.TongTien, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(c.NoiDungChi, c.LyDo), 500), ISNULL(N'Phiếu ' + c.SoPhieu, N'Phiếu chi'), '/QuanLyChi/Index', 0, 1
        FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IS NOT NULL
          AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) >= @tu AND COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao) < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT kh.DuAnId, CAST(k.NgayChi AS DATE), 'GHINHAN', CAST(k.Id AS VARCHAR(36)), CAST(ISNULL(k.ThanhTienThucTe, 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(k.NoiDungChi, k.TenNhomViec), 500), ISNULL(k.TenNguon, N'Ghi nhận thực tế'), '/GhiNhanChiPhiThucTeDuAn/Index',
               CASE WHEN EXISTS (SELECT 1 FROM tuChiThang t WHERE t.DuAnId = kh.DuAnId AND t.Nam = YEAR(k.NgayChi) AND t.Thang = MONTH(k.NgayChi)) THEN 1 ELSE 0 END, 1
        FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
        WHERE k.NgayChi >= @tu AND k.NgayChi < DATEADD(DAY, 1, @den)
        UNION ALL
        SELECT t.DuAnId, @den, 'THUCHIEN', CAST(t.Id AS VARCHAR(36)), CAST(ISNULL(t.ThanhTien, 0) AS DECIMAL(18, 0)), LEFT(t.NoiDung, 500), N'QLDA 360', '/QuanLyDuAn/Index', 0, 1
        FROM dbo.DUAN_QUANLYDUAN_CHIPHITHUCHIEN t   -- bảng không có ngày: tính vào cuối kỳ xem
        UNION ALL
        SELECT c.DuAnId, EOMONTH(th.T), 'DINHKY', CAST(c.Id AS VARCHAR(36)),
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / NULLIF(c.ChuKyThang, 0) END * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)),
               LEFT(ISNULL(c.TenChiPhi, c.LoaiChiPhi), 500), N'Định kỳ', '/DashBoardTaiChinh#dinh-ky', 0, 1
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN thang th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
             AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)) AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
        UNION ALL
        -- 05/12/2026: tiền công CHỈNH LÝ / THỜI VỤ theo chấm công (Chấm công nhân sự chỉnh lý = bảng công = bảng lương chỉnh lý) — tạm tính khi
        -- dự án·tháng CHƯA chi trả thời vụ (HR_THOIVU_CHITRA / tự chi «thoivu-chitra») và CHƯA được đẩy vào «Ghi nhận chi phí thực tế»
        -- theo kế hoạch ([chamnhanh:yyyy-MM:…] của sp_CL_CHAMNHANH_DongBoChiPhi) → không trùng, dự án chưa có kế hoạch chi phí vẫn có chi phí nhân công.
        SELECT cl.DuAnId, CASE WHEN EOMONTH(cl.T) > @den THEN @den ELSE EOMONTH(cl.T) END, 'GHINHAN',
               'CL' + CONVERT(VARCHAR(6), cl.T, 112) + LEFT(CAST(cl.DuAnId AS VARCHAR(36)), 28), CAST(cl.Tien AS DECIMAL(18, 0)),
               LEFT(N'Tiền công chỉnh lý / thời vụ theo chấm công ' + RIGHT(CONVERT(VARCHAR(10), cl.T, 103), 7), 500),
               N'Tạm tính theo chấm công · chưa chi trả', '/BangLuongChinhLy/Index',
               CASE WHEN EXISTS (SELECT 1 FROM tuChiThang t WHERE t.DuAnId = cl.DuAnId AND t.Nam = YEAR(cl.T) AND t.Thang = MONTH(cl.T)) THEN 1 ELSE 0 END, 1
        FROM (SELECT cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) T, SUM(ISNULL(v.ThanhTien, 0)) Tien
              FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
              WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL
                AND cc.NgayChamCong >= DATEFROMPARTS(YEAR(@tu), MONTH(@tu), 1) AND cc.NgayChamCong < DATEADD(DAY, 1, @den)
              GROUP BY cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1)) cl
        WHERE cl.Tien <> 0
          AND NOT EXISTS (SELECT 1 FROM dbo.HR_THOIVU_CHITRA h WHERE h.DuAnId = cl.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(cl.T) AND h.Thang = MONTH(cl.T))
          AND NOT EXISTS (SELECT 1 FROM luongTV l WHERE l.DuAnId = cl.DuAnId AND l.Nam = YEAR(cl.T) AND l.Thang = MONTH(cl.T))
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
                          WHERE kh.DuAnId = cl.DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), cl.T, 23) + N':%')
        UNION ALL
        -- 06/12/2026: TÀI SẢN / THIẾT BỊ GIAO DỰ ÁN — tính MỘT LẦN khi giao (chủ dự án chọn «một lần khi giao»): đơn giá = tổng thanh toán (thiếu → trước VAT)
        -- ÷ SL mua × SL giao. Đã thu hồi vẫn giữ (chi phí phát sinh lúc giao). NghiTrung = 1 khi tổng SL giao vượt SL mua (có thể giao lại cùng máy)
        -- hoặc dự án có phiếu chi cùng số tiền ±31 ngày (có thể đã ghi chi mua) — KHÔNG tự loại, người dùng xác nhận ở «Đối chiếu chi phí».
        SELECT p.DuAnId, p.NgayGiao, 'TAISAN', CAST(p.Id AS VARCHAR(36)),
               CAST(ROUND(COALESCE(m.TongThanhToan, m.TienTruocVAT, 0) / NULLIF(m.SoLuongMua, 0) * ISNULL(p.SoLuong, 0), 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Giao thiết bị: ', m.TenThietBi, ISNULL(N' · SN ' + NULLIF(m.SoSerial, N''), N''), N' × ', FORMAT(p.SoLuong, '0.##'), ISNULL(N' · ' + NULLIF(p.DiemThiCong, N''), N'')), 500),
               CASE WHEN p.TrangThai = 2 THEN N'Đã giao · đã thu hồi' ELSE N'Đã giao' END, '/ThongTinTaiSan/MuaGiao',
               CASE WHEN (SELECT SUM(q.SoLuong) FROM dbo.TS_MUA_PHANBO q WHERE q.MuaId = m.Id AND ISNULL(q.IsDeleted, 0) = 0) > m.SoLuongMua
                      OR EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId = p.DuAnId
                                 AND c.TongTien IN (COALESCE(m.TongThanhToan, m.TienTruocVAT), ROUND(COALESCE(m.TongThanhToan, m.TienTruocVAT, 0) / NULLIF(m.SoLuongMua, 0) * ISNULL(p.SoLuong, 0), 0))
                                 AND ABS(DATEDIFF(DAY, COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao), p.NgayGiao)) <= 31) THEN 1 ELSE 0 END, 1
        FROM dbo.TS_MUA_PHANBO p JOIN dbo.TS_MUA_DONG m ON m.Id = p.MuaId AND ISNULL(m.IsDeleted, 0) = 0
        WHERE ISNULL(p.IsDeleted, 0) = 0 AND p.DuAnId IS NOT NULL AND p.NgayGiao IS NOT NULL AND p.NgayGiao >= @tu AND p.NgayGiao < DATEADD(DAY, 1, @den)
        UNION ALL
        -- 06/12/2026: XE CÔNG TY — chi phí phát sinh của lượt giao xe cho dự án, tính MỘT LẦN theo ngày giao. NghiTrung như trên (phiếu chi / tạm ứng cùng số tiền).
        SELECT g.DuAnId, CAST(g.NgayGiao AS DATE), 'XE', CAST(g.Id AS VARCHAR(36)), CAST(ISNULL(g.ChiPhiPhatSinh, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(N'Xe ', ISNULL(x.BienSoXe, N''), N' · ', ISNULL(NULLIF(g.MucDich, N''), N'giao xe'), ISNULL(N' · ' + NULLIF(g.NguoiNhanTen, N''), N'')), 500),
               CASE WHEN g.TrangThai = 2 THEN N'Đã trả xe' ELSE N'Đang giao' END, '/ThongTinTaiSan/GiaoNhanXe',
               CASE WHEN EXISTS (SELECT 1 FROM dbo.TAICHINH_QUANLYCHI c WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId = g.DuAnId AND c.TongTien = g.ChiPhiPhatSinh
                                 AND ABS(DATEDIFF(DAY, COALESCE(c.NgayChungTu, c.NgayThu, c.NgayTao), g.NgayGiao)) <= 31)
                      OR EXISTS (SELECT 1 FROM dbo.DM_QUANLYTAMUNG u WHERE ISNULL(u.isDeleted, 0) = 0 AND u.DuAnId = g.DuAnId AND u.SoTienTamUng = g.ChiPhiPhatSinh
                                 AND ABS(DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), g.NgayGiao)) <= 31) THEN 1 ELSE 0 END, 1
        FROM dbo.TS_XE_GIAONHAN g LEFT JOIN dbo.DM_QUANLYXE x ON x.Id = g.XeId
        WHERE ISNULL(g.IsDeleted, 0) = 0 AND g.DuAnId IS NOT NULL AND ISNULL(g.ChiPhiPhatSinh, 0) <> 0
          AND g.NgayGiao >= @tu AND g.NgayGiao < DATEADD(DAY, 1, @den)
    )
    SELECT * FROM ds
);
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* 9. Chốt kỳ: nháp → đã chốt; ghi thuế vào bảng lương (ThueTncn, ThuNhapTinhThue, ThucLinh trừ thuế).
      - Bảng lương CHƯA duyệt (TrangThaiDuyet < 2): ghi thẳng.
      - Bảng lương ĐÃ duyệt, chưa chi (= 2): vẫn ghi (duyệt lương trước, chốt thuế sau), nhưng ĐÁNH DẤU vào HR_LUONG_DIEUCHINH
        (chỉ tiêu ThueTncn, ThucLinh; GiaTriGoc giữ số trước lần sửa đầu → phục hồi được) và cập nhật dòng Nợ 334 / Có 3335
        của bút toán lương đã sinh (KT_BUTTOAN ChungTuGocType = 'LUONG').
      - Bảng lương ĐÃ CHI (>= 3): không đổi tiền đã trả; chỉ lưu số thuế + ghi chú. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_TNCN_Chot @ThamSo nvarchar(max), @Nguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Nam int = JSON_VALUE(@ThamSo, '$.Nam'), @Thang int = JSON_VALUE(@ThamSo, '$.Thang');
    IF NOT EXISTS (SELECT 1 FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 0)
        THROW 50005, N'Không có dòng nháp để chốt — bấm Tính thuế trước.', 1;
    DECLARE @ly nvarchar(500) = CONCAT(N'TNCN: chốt thuế kỳ ', @Thang, '/', @Nam, N' sau khi đã duyệt lương');
    CREATE TABLE #C (TncnId uniqueidentifier, BangLuongId uniqueidentifier, NhanSuId uniqueidentifier, Duyet int, ThueCu decimal(18,2), ThucLinhCu decimal(18,2), ThueMoi decimal(18,2), TNTT decimal(18,2), CoDau bit);
    INSERT INTO #C
    SELECT s.Id, b.Id, b.NhanSuId, ISNULL(b.TrangThaiDuyet, 0), ISNULL(b.ThueTncn, 0), ISNULL(b.ThucLinh, 0), s.ThueTNCN, s.ThuNhapTinhThue, 0
    FROM dbo.HR_THUETNCN_THANG s JOIN dbo.HR_BANGLUONG_THANG b ON b.Id = s.BangLuongId AND b.IsDeleted = 0
    WHERE s.Nam = @Nam AND s.Thang = @Thang AND s.TrangThai = 0;
    BEGIN TRAN;
    -- Đánh dấu điều chỉnh (bảng lương đã duyệt, chưa chi): giữ số gốc lần đầu
    ;WITH dau AS (
        SELECT c.NhanSuId, Ten = v.Ten, Goc = v.Goc, Moi = v.Moi
        FROM #C c CROSS APPLY (VALUES (N'ThueTncn', c.ThueCu, c.ThueMoi), (N'ThucLinh', c.ThucLinhCu, c.ThucLinhCu + c.ThueCu - c.ThueMoi)) v(Ten, Goc, Moi)
        WHERE c.Duyet = 2)
    MERGE dbo.HR_LUONG_DIEUCHINH AS d
    USING dau ON d.NhanSuId = dau.NhanSuId AND d.Nam = @Nam AND d.Thang = @Thang AND d.TenChiTieu = dau.Ten AND ISNULL(d.IsDeleted, 0) = 0
    WHEN MATCHED THEN UPDATE SET GiaTriDieuChinh = dau.Moi, GiaTriGoc = COALESCE(d.GiaTriGoc, dau.Goc), LyDo = @ly, NguoiSua = @Nguoi, NgaySua = GETDATE()
    WHEN NOT MATCHED THEN INSERT (NhanSuId, Nam, Thang, TenChiTieu, GiaTriGoc, GiaTriDieuChinh, LyDo, NguoiTao, NgayTao, NguoiSua, NgaySua, IsDeleted)
                          VALUES (dau.NhanSuId, @Nam, @Thang, dau.Ten, dau.Goc, dau.Moi, @ly, @Nguoi, GETDATE(), @Nguoi, GETDATE(), 0);
    -- Ghi thuế vào bảng lương chưa chi
    UPDATE b SET ThucLinh = c.ThucLinhCu + c.ThueCu - c.ThueMoi, ThueTncn = c.ThueMoi, ThuNhapTinhThue = c.TNTT, NgaySua = GETDATE(), NguoiSua = @Nguoi
    FROM dbo.HR_BANGLUONG_THANG b JOIN #C c ON c.BangLuongId = b.Id WHERE c.Duyet < 3;
    -- Bút toán lương đã sinh: dòng Nợ 334 / Có 3335 theo thuế mới
    EXEC dbo.sp_HR_TNCN__DongButToan;
    UPDATE s SET TrangThai = 1, NgayChot = DATEADD(SECOND, 1, GETDATE()), NguoiChot = @Nguoi,
                 DaApBangLuong = CASE WHEN c.Duyet < 3 THEN 1 ELSE 0 END,
                 GhiChu = CASE WHEN c.Duyet >= 3 THEN LEFT(CONCAT(N'Bảng lương đã chi — thuế chưa trừ vào lương, thu lại sau. ', s.GhiChu), 500)
                               WHEN c.Duyet = 2 THEN LEFT(CONCAT(N'Chốt sau khi duyệt lương — đã đánh dấu điều chỉnh (Mở chốt để phục hồi). ', s.GhiChu), 500)
                               ELSE s.GhiChu END
    FROM dbo.HR_THUETNCN_THANG s JOIN #C c ON c.TncnId = s.Id;
    -- Dòng nháp không còn bảng lương (hiếm) cũng chốt, không áp
    UPDATE dbo.HR_THUETNCN_THANG SET TrangThai = 1, NgayChot = DATEADD(SECOND, 1, GETDATE()), NguoiChot = @Nguoi, DaApBangLuong = 0
    WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 0;
    COMMIT;
    SELECT (SELECT SoChot = COUNT(*), DaApBangLuong = SUM(CASE WHEN DaApBangLuong = 1 THEN 1 ELSE 0 END), ChuaAp = SUM(CASE WHEN DaApBangLuong = 0 THEN 1 ELSE 0 END),
                   SauDuyet = (SELECT COUNT(*) FROM #C WHERE Duyet = 2), DaChi = (SELECT COUNT(*) FROM #C WHERE Duyet >= 3), TongThue = ISNULL(SUM(ThueTNCN), 0)
            FROM dbo.HR_THUETNCN_THANG WHERE Nam = @Nam AND Thang = @Thang AND TrangThai = 1 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* khcp_theodoi_nhanh_13-12.sql — sp_DUAN_KHCP_TheoDoi DS/NGUON/CANHBAO (mức xem lương): các tháng phải tính lại phân bổ lương dùng chung
   giờ công một lần đọc (#pbt_gio) + bản chụp tài khoản ↔ nhân sự (#pbt_tkns). PROD DS: 2,7–3,5 s → 0,7–1,2 s; JSON trùng hoàn toàn với bản cũ
   (hienltt, vietlq, ceo, thanglv × mọi dự án / dự án được phân công / mức xem 1 / kỳ 2026 H1). Phần còn lại chủ yếu là lọc quyền theo dòng (RLS). */
/* khoantreo_duan_11-12.sql — Khoản treo theo dự án: Tạm ứng · Thanh toán tạm ứng · Đề nghị thanh toán ↔ Kế hoạch chi phí / Chi phí dự án / Ghi nhận chi phí (11/12/2026)
   Chủ dự án: «đồng bộ với kehoachchiphi, /chiphiduan/indexnew, ghinhanchiphithucteduan» + «cái nào treo thì cảnh báo với nhau»
            + «tạm ứng vượt quá chi phí kế hoạch thì cảnh báo, và thông báo đến người có trách nhiệm» + «để treo tạm ứng mà không thanh toán thì nhắc hằng ngày».
   1) sp_DUAN_KHCP_TheoDoi: thêm nhánh chỉ-đọc TATCA (ghi mọi dự án vào #tatca của nơi gọi). Bản trước DEV = PROD md5 36A0A256E00B714D98A31FB3482218FB,
      sao lưu _saoluu_sp_DUAN_KHCP_TheoDoi_truoc_khoantreo_11-12.sql (chạy lại tệp đó để quay về).
   2) sp_DUAN_KhoanTreo  DS (danh sách dự án có khoản treo / cảnh báo ngân sách) · DUAN (phiếu treo của một dự án) · NHAC (thông báo — lịch 30' ChuaChiScheduler).
      Khoản treo: TU_CHODUYET / TU_CHUACHI / TU_CHUAHOAN (QuaHan > @iSoNgayQuaHan ngày, mặc định 30) / TT_CHODUYET / DN_CHODUYET / DN_CHUACHI.
      TinhTrang thêm SE_VUOT = đang trong kế hoạch nhưng cộng khoản chờ duyệt / chưa chi thì vượt.
   DS/DUAN chỉ đọc; NHAC ghi DUAN_THONGBAO_NHACVIEC (khoá chống trùng KTVUOT|dự án|số phiếu|tổng tiền, TUTREO|ngày, TUTREO-QL|ngày).
   Đã chạy: DEV 11/12/2026 · PROD: chưa (chờ «Chạy PROD»)
*/

/* ===== 1) sp_DUAN_KHCP_TheoDoi (+ TATCA) ===== */
/* khcp_theodoi_snapshot_nguon_06-12.sql — sp_DUAN_KHCP_TheoDoi đọc thêm NguonChiPhi / DonGiaGio từ DUAN_PHANBO_CHIPHINHANSU (06/12/2026)
   Kèm luong_duan_ghinhan_noisuy_06-12.sql: tháng đã qua chưa có bảng lương được GHI ước tính (NguonChiPhi = 'UOCTINH') → Theo dõi kế hoạch
   hiện «Lương ước tính» (TamTinh = 2) thay vì «đã chi»; nhãn LUONG_UOC bỏ chữ «tháng đang chạy». Chỉ đổi 1 câu INSERT + 1 nhãn; còn lại giữ nguyên bản DEV = PROD (md5 C9F07C59BC9CF674CE39F0FF78EB0537).
   Phục hồi: _saoluu_sp_DUAN_KHCP_TheoDoi_truoc_luongduan_06-12.sql
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (md5 DEV = PROD)
*/

-- =====================================================================
-- khcp_luong_congno_06-12.sql — sp_DUAN_KHCP_TheoDoi: lương tháng đang chạy + tách lương tạm tính + công nợ (06/12/2026)
-- Đối chiếu «Mô tả quy trình chi phí» (DOCUMENTS/TaiChinh/DoiChieu_QuyTrinhChiPhi_06-12.md, mục E.1 + E.3).
-- Bản trước (05/12, md5 7003D084A2C26A4A03D343D5F1F198D2 DEV = PROD) ở quytrinh_chiphi_05-12.sql — muốn quay lại thì chạy lại khối SP trong tệp đó.
-- Chỉ thay SP (CREATE OR ALTER), không ghi dữ liệu. Kết quả DS thêm cột LuongTamTinh, PhaiTraNCC, PhaiThuKH; NGUON thêm LUONG_UOC, MUAHANG.
-- Trạng thái: DEV + PROD 06/12/2026.
-- =====================================================================
/* ===================================================================================================================== */
/* [06/12/2026] (khcp_luong_congno_06-12.sql)
   · LƯƠNG THÁNG ĐANG CHẠY: tháng cuối kỳ chưa có bảng lương / chưa chốt phân bổ → ước tính = giờ công đã ghi vào dự án trong tháng
     × đơn giá giờ của người ở tháng gần nhất có bảng lương (NguonChiPhi 'UOCTINH'). Lương chia 3 mức: 0 đã chi (bảng lương đã chi),
     1 tạm tính (bảng lương chưa chi), 2 ước tính. Tổng thực tế vẫn cộng đủ lương như trước; DS trả thêm LuongTamTinh.
   · CÔNG NỢ: phải trả NCC = đề xuất mua hàng đã duyệt / đã đặt / đã nhận hàng (TrangThaiId 2,4,5) chưa có phiếu chi → nguồn 'MUAHANG'
     tính vào DỰ KIẾN CHI (đã duyệt chưa chi); phải thu khách hàng = doanh thu nghiệm thu − thực thu (chỉ hiển thị, không cộng chi phí). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_TheoDoi
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTuNgay              DATE = NULL,              -- mặc định 01/01/2025 (lũy kế như Điều hành tài chính)
    @iDenNgay             DATE = NULL,              -- mặc định hôm nay
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 2,                  -- 1: không thấy lương / lợi nhuận ; 2: đầy đủ
    @iUserName            VARCHAR(256) = NULL,
    @iDanhSach            NVARCHAR(MAX) = NULL      -- LIENKET: [{"DongId":"..","CongViecId":".."|null,"HeSo":1}]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @d1 DATE = ISNULL(@iTuNgay, '2025-01-01'), @d2 DATE = ISNULL(@iDenNgay, @homNay);
    IF @d2 > @homNay SET @d2 = @homNay;

    /* ---------------- LIENKET: lưu liên kết dòng kế hoạch ↔ công việc CL&SH (có lịch sử) ---------------- */
    IF @iLenh = 'LIENKET'
    BEGIN
        IF ISNULL(@iMucXem, 0) < 1 THROW 51801, N'Cần quyền cập nhật chi phí dự án.', 1;
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        SELECT TRY_CAST(JSON_VALUE(j.value, '$.DongId') AS UNIQUEIDENTIFIER) DongId,
               TRY_CAST(JSON_VALUE(j.value, '$.CongViecId') AS UNIQUEIDENTIFIER) CongViecId,
               ISNULL(TRY_CAST(JSON_VALUE(j.value, '$.HeSo') AS FLOAT), 1) HeSo
        INTO #lk FROM OPENJSON(ISNULL(@iDanhSach, '[]')) j;
        DELETE #lk WHERE DongId IS NULL OR NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CHITIET c WHERE c.Id = #lk.DongId);
        DELETE #lk WHERE CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM DM_CONGVIEC d WHERE d.Id = #lk.CongViecId AND d.IsDeleted = 0);
        UPDATE #lk SET HeSo = 1 WHERE HeSo <= 0;

        BEGIN TRAN;
        INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC_LS (LanId, DongKeHoachId, KeHoachId, CongViecCu, CongViecMoi, HeSoCu, HeSoMoi, NguoiSua)
        SELECT @lan, l.DongId, c.KeHoachId, o.CongViecId, l.CongViecId, o.HeSo, CASE WHEN l.CongViecId IS NULL THEN NULL ELSE l.HeSo END, ISNULL(@iUserName, 'system')
        FROM #lk l JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongId
        LEFT JOIN DUAN_KEHOACH_CHIPHI_CONGVIEC o ON o.DongKeHoachId = l.DongId
        WHERE ISNULL(CAST(o.CongViecId AS VARCHAR(36)), '') <> ISNULL(CAST(l.CongViecId AS VARCHAR(36)), '')
           OR (l.CongViecId IS NOT NULL AND ISNULL(o.HeSo, -1) <> l.HeSo);

        DELETE o FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o JOIN #lk l ON l.DongId = o.DongKeHoachId WHERE l.CongViecId IS NULL;
        UPDATE o SET CongViecId = l.CongViecId, HeSo = l.HeSo, NguoiSua = ISNULL(@iUserName, 'system'), NgaySua = GETDATE()
        FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o JOIN #lk l ON l.DongId = o.DongKeHoachId WHERE l.CongViecId IS NOT NULL;
        INSERT DUAN_KEHOACH_CHIPHI_CONGVIEC (DongKeHoachId, KeHoachId, CongViecId, HeSo, NguoiSua)
        SELECT l.DongId, c.KeHoachId, l.CongViecId, l.HeSo, ISNULL(@iUserName, 'system')
        FROM #lk l JOIN DUAN_KEHOACH_CHIPHI_CHITIET c ON c.Id = l.DongId
        WHERE l.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM DUAN_KEHOACH_CHIPHI_CONGVIEC o WHERE o.DongKeHoachId = l.DongId);
        COMMIT;
        SELECT (SELECT COUNT(*) FROM #lk) SoDong, CAST(@lan AS VARCHAR(36)) LanId;
        RETURN;
    END

    /* ---------------- dự án được xem ---------------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, ISNULL(da.GiaTriHD, 0) GiaTriHD, da.NguoiChuTriId,
           ISNULL(da.NgayBatDau, da.KyNgay) NgayBatDau, da.ThoiGianKetThuc, da.DonViId,
           ISNULL(cdt.MaToChuc, da.ChuDauTu) ChuDauTu
    INTO #da
    FROM DUAN_QUANLYDUAN da
    LEFT JOIN DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId AND ISNULL(cdt.IsDeleted, 0) = 0
    WHERE da.IsDeleted = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));

    /* kế hoạch: phiên bản mới nhất mỗi dự án; «đã duyệt» = phiên bản duyệt mới nhất */
    ;WITH r AS (SELECT kh.*, ROW_NUMBER() OVER (PARTITION BY kh.DuAnId ORDER BY kh.PhienBan DESC, kh.NgaySua DESC) rn
                FROM DUAN_KEHOACH_CHIPHI kh WHERE ISNULL(kh.IsDeleted, 0) = 0)
    SELECT r.DuAnId, r.Id KeHoachId, r.TrangThai, r.PhienBan, r.NgayKeHoach, ISNULL(r.TongChiPhiKeHoach, 0) TongKeHoach,
           ISNULL(r.ChiPhiTrienKhai, 0) ChiPhiTrienKhai, ISNULL(r.ChiPhiThuong, 0) ChiPhiThuong
    INTO #kh FROM r JOIN #da da ON da.Id = r.DuAnId WHERE r.rn = 1;

    /* ---------------- GOIY: gợi ý liên kết theo tên/mã ---------------- */
    IF @iLenh IN ('CV', 'GOIY')
    BEGIN
        IF @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;
        DECLARE @kh UNIQUEIDENTIFIER = (SELECT KeHoachId FROM #kh);

        SELECT c.Id DongId, c.NoiDungChi, c.DVT, ISNULL(c.SoLuong, c.KhoiLuong) SoLuongKH, c.ThoiGian ThoiGianKH, c.DonGia, c.ThanhTien, c.IsDauRa,
               l.CongViecId, ISNULL(l.HeSo, 1) HeSo,
               g.Id GoiYId
        INTO #dong
        FROM DUAN_KEHOACH_CHIPHI_CHITIET c
        LEFT JOIN DUAN_KEHOACH_CHIPHI_CONGVIEC l ON l.DongKeHoachId = c.Id
        OUTER APPLY (SELECT TOP 1 d.Id FROM DM_CONGVIEC d
                     WHERE d.IsDeleted = 0 AND (LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(c.NoiDungChi)) OR d.Ma = LTRIM(RTRIM(c.NoiDungChi))
                                                OR N' ' + c.NoiDungChi + N' ' LIKE N'% ' + LTRIM(RTRIM(d.TenGoi)) + N' %')
                     ORDER BY CASE WHEN LTRIM(RTRIM(d.TenGoi)) = LTRIM(RTRIM(c.NoiDungChi)) THEN 0 ELSE 1 END, LEN(d.TenGoi) DESC) g
        WHERE c.KeHoachId = @kh AND c.IsDeleted = 0;

        IF @iLenh = 'GOIY'
        BEGIN
            SELECT CAST(DongId AS VARCHAR(36)) DongId, NoiDungChi, CAST(GoiYId AS VARCHAR(36)) CongViecId, d.Ma, d.TenGoi
            FROM #dong JOIN DM_CONGVIEC d ON d.Id = #dong.GoiYId
            WHERE #dong.CongViecId IS NULL;
            RETURN;
        END

        /* thực tế theo công việc từ chấm công sản lượng (CHAMCONGNHANSUCHINHLY), lũy kế trong kỳ */
        SELECT cv.CongViecId, SUM(ISNULL(cv.KLuong, 0) + ISNULL(cv.OT_KLuong, 0)) KhoiLuong,
               SUM(ISNULL(cv.TGian, 0) + ISNULL(cv.OT_TGian, 0)) GioCong,
               SUM(ISNULL(cv.ThanhTien, 0)) ThanhTien, COUNT(DISTINCT cc.NhanSuId) SoNguoi,
               MIN(cc.NgayChamCong) TuNgay, MAX(cc.NgayChamCong) DenNgay
        INTO #tt
        FROM CHAMCONGNHANSUCHINHLY cc
        JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cv ON cv.ChamCongId = cc.Id AND ISNULL(cv.IsDeleted, 0) = 0
        WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId = @iDuAnId AND cc.NgayChamCong BETWEEN @d1 AND @d2
        GROUP BY cv.CongViecId;

        /* 1: dòng kế hoạch + thực tế công việc liên kết (nhiều dòng cùng công việc → thực tế chia theo tỷ lệ thành tiền KH) */
        ;WITH ds AS (
            SELECT d.*, SUM(d.ThanhTien) OVER (PARTITION BY d.CongViecId) TongKHCV,
                   COUNT(*) OVER (PARTITION BY d.CongViecId) SoDongCV
            FROM #dong d)
        SELECT CAST(ds.DongId AS VARCHAR(36)) DongId, ds.NoiDungChi, ds.DVT, ds.SoLuongKH, ds.DonGia, ds.ThanhTien ThanhTienKH, ds.IsDauRa,
               CAST(ds.CongViecId AS VARCHAR(36)) CongViecId, cv.Ma MaCongViec, cv.TenGoi TenCongViec, cv.DinhMuc DonViCongViec, ds.HeSo,
               CAST(ds.GoiYId AS VARCHAR(36)) GoiYId,
               CASE WHEN ds.CongViecId IS NULL THEN NULL
                    ELSE ISNULL(tt.KhoiLuong, 0) * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END / NULLIF(ds.HeSo, 0) END KhoiLuongTT,
               CASE WHEN ds.CongViecId IS NULL THEN NULL
                    ELSE ISNULL(tt.ThanhTien, 0) * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END END ThanhTienTT,
               tt.SoNguoi, tt.GioCong, tt.TuNgay, tt.DenNgay, ds.ThoiGianKH, cv.DonVi DinhMucNgay,
               CASE WHEN dtr.SoO > 0 THEN dtr.KhoiLuong * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END
                    WHEN ISNULL(ds.DonGia, 0) <= 0 OR ISNULL(ds.ThanhTien, 0) <= 0 THEN ds.SoLuongKH * ISNULL(NULLIF(ds.ThoiGianKH, 0), 1)
                    WHEN ds.DonGia < 20000 THEN ds.ThanhTien / ds.DonGia
                    WHEN ISNULL(cv.DonVi, 0) > 0 THEN ROUND(ds.ThanhTien / ds.DonGia, 2) * cv.DonVi
                    ELSE NULL END KhoiLuongKH,
               CASE WHEN dtr.SoO > 0 THEN ROUND(dtr.Cong * CASE WHEN ds.TongKHCV > 0 THEN ds.ThanhTien / ds.TongKHCV ELSE 1.0 / ds.SoDongCV END, 2)
                    WHEN ISNULL(ds.DonGia, 0) >= 20000 THEN ROUND(ISNULL(ds.ThanhTien, 0) / ds.DonGia, 2) END SoCongKH
        FROM ds
        LEFT JOIN DM_CONGVIEC cv ON cv.Id = ds.CongViecId
        LEFT JOIN #tt tt ON tt.CongViecId = ds.CongViecId
        OUTER APPLY (SELECT COUNT(*) SoO, SUM(x.KhoiLuong) KhoiLuong, SUM(q.CongQuyDoi) Cong
                     FROM dbo.DUAN_KEHOACH_CHIPHI_DUTRU x
                     OUTER APPLY dbo.fn_DUAN_KHCP_DuTru_O(@iDuAnId, x.NhanSuId, x.CongViecId, x.KhoiLuong, x.DonGia, CAST(GETDATE() AS DATE)) q
                     WHERE x.DuAnId = @iDuAnId AND x.CongViecId = ds.CongViecId) dtr
        ORDER BY CASE WHEN ds.CongViecId IS NULL THEN 1 ELSE 0 END, ds.NoiDungChi;

        /* 2: công việc có sản lượng nhưng KHÔNG có trong kế hoạch (phát sinh ngoài kế hoạch) */
        SELECT CAST(tt.CongViecId AS VARCHAR(36)) CongViecId, cv.Ma MaCongViec, cv.TenGoi TenCongViec, cv.DinhMuc DonViCongViec,
               tt.KhoiLuong, tt.GioCong, tt.ThanhTien, tt.SoNguoi, tt.TuNgay, tt.DenNgay
        FROM #tt tt LEFT JOIN DM_CONGVIEC cv ON cv.Id = tt.CongViecId
        WHERE NOT EXISTS (SELECT 1 FROM #dong d WHERE d.CongViecId = tt.CongViecId)
        ORDER BY tt.ThanhTien DESC;

        /* 3: danh mục công việc CL&SH để chọn liên kết */
        SELECT CAST(Id AS VARCHAR(36)) Id, Ma, TenGoi, DinhMuc, MucCongMin, DonVi, LoaiChamCongId FROM DM_CONGVIEC WHERE IsDeleted = 0 ORDER BY TenGoi;
        RETURN;
    END

    /* ---------------- chi phí thực tế (nguồn dùng chung) ---------------- */
    SELECT f.DuAnId, f.Nguon, f.NguonId, f.Ngay, f.SoTien, f.NoiDung, f.TrangThai, f.Url,
           CASE WHEN f.TrangThai LIKE N'%chưa chi%' OR f.TrangThai LIKE N'%tạm tính%' OR f.TrangThai LIKE N'%chưa quyết toán%'
                THEN 1 ELSE 0 END DuKien
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @d2) f
    WHERE f.TinhVao = 1 AND f.DuAnId IN (SELECT Id FROM #da)
    OPTION (MAXRECURSION 1000);
    /* [06/12] phải trả NCC: đề xuất mua hàng đã duyệt / đã đặt / đã nhận hàng, chưa lập phiếu chi → dự kiến chi */
    IF OBJECT_ID('dbo.DM_DEXUATMUAHANG') IS NOT NULL
        INSERT #cp (DuAnId, Nguon, NguonId, Ngay, SoTien, NoiDung, TrangThai, Url, DuKien)
        SELECT m.DuAnId, 'MUAHANG', CAST(m.Id AS VARCHAR(36)), CAST(COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) AS DATE), CAST(ISNULL(m.TongTien, 0) AS DECIMAL(18, 0)),
               LEFT(CONCAT(m.SoDeXuat, N' · ', m.TieuDe), 500),
               CASE m.TrangThaiId WHEN 2 THEN N'Đã duyệt, chưa chi' WHEN 4 THEN N'Đã đặt hàng, chưa chi' ELSE N'Đã nhận hàng, chưa chi' END,
               '/KeToan/DeXuatMuaHang', 1
        FROM dbo.DM_DEXUATMUAHANG m
        WHERE ISNULL(m.IsDeleted, 0) = 0 AND m.TrangThaiId IN (2, 4, 5) AND m.PhieuChiId IS NULL AND ISNULL(m.TongTien, 0) > 0
          AND m.DuAnId IN (SELECT Id FROM #da)
          AND COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) >= @d1 AND COALESCE(m.NgayDuyet, m.NgayDeXuat, m.NgayTao) < DATEADD(DAY, 1, @d2);

    /* lương phân hệ Lương phân bổ theo giờ công (chỉ mức xem 2) — y như sp_DUAN_LaiLo_GetList */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    IF ISNULL(@iMucXem, 0) >= 2 AND @iLenh IN ('DS', 'NGUON', 'CANHBAO')
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1), @y INT, @t INT;
        /* 13/12/2026 (khcp_theodoi_nhanh_13-12.sql): các tháng phải tính lại bằng sp_DUAN_PhanBoChiPhiNhanSu_Tinh (chưa ghi phân bổ, đã có bảng lương)
           dùng chung 2 bảng tạm thay vì mỗi tháng tự tính: #pbt_gio = giờ công từng tháng (ĐÚNG truy vấn fn_DUAN_GioCong_ThongKe, tách theo tháng,
           đọc bảng công việc MỘT lần — lọc quyền theo dòng chỉ chạy một lần) · #pbt_tkns = bản chụp fn_DUAN_TaiKhoanNhanSu (Tinh nạp khi cần).
           Tinh tự nhận 2 bảng này; nơi gọi khác không có → Tinh tính như cũ. Sửa fn_DUAN_GioCong_ThongKe thì sửa cả khối dưới. */
        CREATE TABLE #pbt_gio_ky (Nam INT, Thang INT, PRIMARY KEY (Nam, Thang));
        CREATE TABLE #pbt_gio (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, DuAnId UNIQUEIDENTIFIER NULL, SoGio FLOAT NULL);
        CREATE TABLE #pbt_tkns (Stt INT IDENTITY(1,1) PRIMARY KEY, TaiKhoanId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HoTen NVARCHAR(MAX));
        WHILE @m <= @d2
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = YEAR(@m) AND Thang = MONTH(@m) AND IsDeleted = 0)
               AND EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = YEAR(@m) AND Thang = MONTH(@m) AND IsDeleted = 0)
                INSERT #pbt_gio_ky (Nam, Thang) VALUES (YEAR(@m), MONTH(@m));
            SET @m = DATEADD(MONTH, 1, @m);
        END
        IF EXISTS (SELECT 1 FROM #pbt_gio_ky)
        BEGIN
            DECLARE @gTu DATE = (SELECT MIN(DATEFROMPARTS(Nam, Thang, 1)) FROM #pbt_gio_ky),
                    @gDen DATE = (SELECT EOMONTH(MAX(DATEFROMPARTS(Nam, Thang, 1))) FROM #pbt_gio_ky);
            SELECT CV.Id, CV.NguoiThucHienId, CV.DuAnId, CV.TrangThaiId INTO #pbt_cv
            FROM dbo.DUAN_QUANLYCONGVIEC CV WHERE ISNULL(CV.IsDeleted, 0) = 0;
            ;WITH HourSource AS
            (
                -- [01/12] dòng chi tiết OT đã sửa (HR_GIOCONG_DIEUCHINH, Cot OT_CT) → dùng số đã sửa (bản mới nhất = TOP 1 … ORDER BY Id DESC)
                SELECT CV.NguoiThucHienId AS TaiKhoanId, CV.DuAnId, COALESCE(DC.GiaTriMoi, CT.SoGioCong, 0) AS SoGio, CT.NgayHoanThanh AS Ngay
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
                JOIN #pbt_cv CV ON CV.Id = CT.CongViecId
                LEFT JOIN (SELECT x.ChiTietId, x.GiaTriMoi, ROW_NUMBER() OVER (PARTITION BY x.ChiTietId ORDER BY x.Id DESC) AS rn
                           FROM dbo.HR_GIOCONG_DIEUCHINH x WHERE x.Cot = 'OT_CT' AND x.IsHieuLuc = 1 AND x.Loai = 'SUA') DC ON DC.ChiTietId = CT.Id AND DC.rn = 1
                WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6
                  AND CT.NgayHoanThanh >= @gTu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @gDen)
                UNION ALL
                SELECT CV.NguoiThucHienId, CV.DuAnId, ISNULL(LOI.SoGioFix, 0), LOI.NgayFix
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI LOI
                JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = LOI.ChiTietCongViecId
                JOIN #pbt_cv CV ON CV.Id = LOI.CongViecId
                WHERE ISNULL(LOI.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.TrangThaiId, 0) = 6
                  AND LOI.NgayFix >= @gTu AND LOI.NgayFix < DATEADD(DAY, 1, @gDen)
                UNION ALL
                SELECT TK.Id, CV.DuAnId, ISNULL(LOI.SoGioTest, 0), LOI.NgayTest
                FROM dbo.DUAN_QUANLYCONGVIEC_LOI LOI
                JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = LOI.ChiTietCongViecId
                JOIN #pbt_cv CV ON CV.Id = LOI.CongViecId
                JOIN dbo.TAIKHOAN TK ON TK.UserName = LOI.NguoiTao AND TK.IsDeleted = 0
                WHERE ISNULL(LOI.IsDeleted, 0) = 0 AND ISNULL(CT.IsDeleted, 0) = 0
                  AND CT.NguoiTao <> LOI.NguoiTao
                  AND LOI.NgayTest >= @gTu AND LOI.NgayTest < DATEADD(DAY, 1, @gDen)
            ), Gop AS
            (
                SELECT YEAR(h.Ngay) AS Nam, MONTH(h.Ngay) AS Thang, h.TaiKhoanId, h.DuAnId, SUM(h.SoGio) AS SoGio
                FROM HourSource h
                WHERE h.TaiKhoanId IS NOT NULL
                  AND EXISTS (SELECT 1 FROM #pbt_gio_ky k WHERE k.Nam = YEAR(h.Ngay) AND k.Thang = MONTH(h.Ngay))
                GROUP BY YEAR(h.Ngay), MONTH(h.Ngay), h.TaiKhoanId, h.DuAnId
                HAVING SUM(h.SoGio) > 0
            )
            INSERT #pbt_gio (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, SoGio)
            SELECT g.Nam, g.Thang, m.NhanSuId, g.TaiKhoanId, g.DuAnId, g.SoGio
            FROM Gop g
            OUTER APPLY (SELECT TOP 1 x.NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() x WHERE x.TaiKhoanId = g.TaiKhoanId) m;   -- một dòng / tài khoản: gắn sau khi gộp = gắn trước
        END
        SET @m = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1);
        WHILE @m <= @d2
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                -- [06/12 luong_duan_ghinhan_noisuy] mang NguonChiPhi / DonGiaGio để tháng đã ghi ƯỚC TÍNH (NguonChiPhi = 'UOCTINH') hiện đúng mức «ước tính»
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE IF EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;
            SET @m = DATEADD(MONTH, 1, @m);
        END
        /* [06/12] tháng cuối kỳ chưa có bảng lương / chốt → ước tính theo giờ công đã ghi × đơn giá giờ tháng gần nhất có bảng lương */
        DECLARE @mc DATE = DATEFROMPARTS(YEAR(@d2), MONTH(@d2), 1);
        IF NOT EXISTS (SELECT 1 FROM #pb WHERE Nam = YEAR(@mc) AND Thang = MONTH(@mc))
        BEGIN
            DECLARE @ny INT, @nt INT;
            SELECT TOP 1 @ny = Nam, @nt = Thang FROM HR_BANGLUONG_THANG
            WHERE IsDeleted = 0 AND Nam * 12 + Thang < YEAR(@mc) * 12 + MONTH(@mc) ORDER BY Nam DESC, Thang DESC;
            IF @ny IS NOT NULL
            BEGIN
                SELECT * INTO #pbGiu FROM #pb;
                DELETE #pb;
                IF EXISTS (SELECT 1 FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0)
                    INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                    FROM DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0;
                ELSE
                    EXEC sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @ny, @iThang = @nt, @iGhi = 0;
                SELECT NhanSuId, MAX(DonGiaGio) DonGia INTO #dg FROM #pb
                WHERE NhanSuId IS NOT NULL AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 GROUP BY NhanSuId;
                DELETE #pb;
                INSERT #pb SELECT * FROM #pbGiu;
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT YEAR(@mc), MONTH(@mc), g.NhanSuId, MAX(g.TaiKhoanId), g.DuAnId, 'DUAN', SUM(g.SoGio), MAX(d.DonGia), ROUND(SUM(g.SoGio) * MAX(d.DonGia), 0), 'UOCTINH'
                FROM dbo.fn_DUAN_GioCong_ThongKe(@mc, @d2) g JOIN #dg d ON d.NhanSuId = g.NhanSuId
                WHERE g.DuAnId IS NOT NULL AND ISNULL(g.SoGio, 0) > 0
                GROUP BY g.NhanSuId, g.DuAnId;
            END
        END
    END
    SELECT DuAnId, Nam, Thang, SUM(ChiPhiPhanBo) ChiPhiLuong, SUM(SoGio) SoGio, COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)) SoNguoi,
           MAX(CASE WHEN NguonChiPhi = 'UOCTINH' THEN 2 ELSE 0 END) TamTinh
    INTO #lb FROM #pb WHERE Loai = 'DUAN' AND DuAnId IN (SELECT Id FROM #da) GROUP BY DuAnId, Nam, Thang;
    /* [06/12] 0 đã chi (bảng lương tháng đã chi) · 1 tạm tính (bảng lương chưa chi) · 2 ước tính (chưa có bảng lương) */
    UPDATE l SET TamTinh = 1 FROM #lb l
    WHERE l.TamTinh = 0 AND NOT EXISTS (SELECT 1 FROM HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = l.Nam AND b.Thang = l.Thang AND b.TrangThaiDuyet = 3);

    /* ---------------- NGUON: chi tiết một dự án theo nguồn · tháng · khoản ---------------- */
    IF @iLenh = 'NGUON'
    BEGIN
        IF @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;
        -- 1: theo nguồn
        SELECT x.Nguon, x.TenNguon, SUM(x.DaChi) DaChi, SUM(x.DuKien) DuKien, SUM(x.SoKhoan) SoKhoan FROM (
            SELECT Nguon, CASE Nguon WHEN 'TUCHI' THEN N'Tự chi / CTV' WHEN 'THOIVU' THEN N'Thời vụ (bảng lương chỉnh lý / chứng từ)'
                                     WHEN 'GHINHAN' THEN N'Ghi nhận chi phí thực tế / chấm công sản lượng' WHEN 'DNTT' THEN N'Đề nghị thanh toán'
                                     WHEN 'CONGTAC' THEN N'Tạm ứng công tác' WHEN 'PHIEUCHI' THEN N'Phiếu chi' WHEN 'THUCHIEN' THEN N'Chi phí thực hiện (360)'
                                     WHEN 'DINHKY' THEN N'Định kỳ (Server/License)'
                                     WHEN 'MUAHANG' THEN N'Phải trả nhà cung cấp (mua hàng đã duyệt, chưa chi)'
                                     WHEN 'TAISAN' THEN N'Tài sản / thiết bị giao dự án' WHEN 'XE' THEN N'Xe công ty (chi phí phát sinh)' ELSE Nguon END TenNguon,
                   CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END DaChi, CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END DuKien, 1 SoKhoan
            FROM #cp
            UNION ALL
            SELECT 'LUONG', N'Lương nhân viên công ty (phân hệ Lương, phân bổ theo giờ công)',
                   CASE WHEN TamTinh = 0 THEN ChiPhiLuong ELSE 0 END, CASE WHEN TamTinh = 1 THEN ChiPhiLuong ELSE 0 END, 0 FROM #lb WHERE TamTinh < 2
            UNION ALL
            SELECT 'LUONG_UOC', N'Lương ước tính (tháng chưa có bảng lương: giờ đã ghi × đơn giá giờ tháng gần nhất)', 0, ChiPhiLuong, 0 FROM #lb WHERE TamTinh = 2
        ) x GROUP BY x.Nguon, x.TenNguon ORDER BY SUM(x.DaChi) + SUM(x.DuKien) DESC;
        -- 2: theo tháng
        SELECT YEAR(Ngay) Nam, MONTH(Ngay) Thang, SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi,
               SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKien, CAST(0 AS DECIMAL(18,0)) Luong
        INTO #th FROM #cp GROUP BY YEAR(Ngay), MONTH(Ngay);
        MERGE #th t USING (SELECT Nam, Thang, SUM(ChiPhiLuong) L FROM #lb GROUP BY Nam, Thang) s ON t.Nam = s.Nam AND t.Thang = s.Thang
        WHEN MATCHED THEN UPDATE SET Luong = s.L
        WHEN NOT MATCHED THEN INSERT (Nam, Thang, DaChi, DuKien, Luong) VALUES (s.Nam, s.Thang, 0, 0, s.L);
        SELECT * FROM #th ORDER BY Nam, Thang;
        -- 3: các khoản (mới nhất trước)
        SELECT TOP 500 Nguon, CAST(NguonId AS VARCHAR(50)) NguonId, Ngay, SoTien, NoiDung, TrangThai, Url, DuKien FROM #cp ORDER BY Ngay DESC;
        RETURN;
    END

    /* ---------------- tổng hợp từng dự án ---------------- */
    SELECT DuAnId, SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi, SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKienChi,
           SUM(CASE WHEN Nguon IN ('THOIVU', 'GHINHAN') THEN SoTien ELSE 0 END) NhanCongThoiVu,
           MAX(Ngay) NgayChiCuoi
    INTO #cpd FROM #cp GROUP BY DuAnId;
    SELECT DuAnId, SUM(ChiPhiLuong) ChiPhiLuong, SUM(CASE WHEN TamTinh > 0 THEN ChiPhiLuong ELSE 0 END) LuongTamTinh INTO #lbd FROM #lb GROUP BY DuAnId;
    SELECT DuAnId, SUM(SoTien) PhaiTraNCC INTO #ncc FROM #cp WHERE Nguon = 'MUAHANG' GROUP BY DuAnId;

    SELECT d.DuAnId, SUM(ISNULL(d.SoTien, 0) * COALESCE(d.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(d.MaTienTe, h.MaTienTe), COALESCE(d.NgayNghiemThu, d.NgayThucTe)), 1)) DoanhThu
    INTO #dt FROM DUAN_QUANLYDUAN_DOTTHANHTOAN d LEFT JOIN DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
    WHERE d.IsDeleted = 0 AND COALESCE(d.NgayNghiemThu, d.NgayThucTe) BETWEEN @d1 AND @d2 AND d.DuAnId IN (SELECT Id FROM #da)
    GROUP BY d.DuAnId;
    SELECT DuAnId, SUM(ISNULL(TongThu, 0)) ThucThu INTO #thu FROM TAICHINH_QUANLYTHU
    WHERE IsDeleted = 0 AND COALESCE(NgayChungTu, NgayTao) BETWEEN @d1 AND DATEADD(DAY, 1, @d2) AND DuAnId IN (SELECT Id FROM #da)
    GROUP BY DuAnId;

    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, da.ChuDauTu, da.NgayBatDau, da.ThoiGianKetThuc, da.GiaTriHD, da.NguoiChuTriId, da.DonViId,
           kh.KeHoachId, kh.TrangThai TrangThaiKH, kh.PhienBan, kh.NgayKeHoach,
           CASE kh.TrangThai WHEN 0 THEN N'Chưa gửi' WHEN 1 THEN N'Chờ duyệt' WHEN 2 THEN N'Đã duyệt' WHEN 3 THEN N'Từ chối' END TrangThaiKHText,
           ISNULL(kh.TongKeHoach, 0) KeHoach,
           ISNULL(cp.DaChi, 0) DaChi, ISNULL(cp.DuKienChi, 0) DuKienChi, ISNULL(cp.NhanCongThoiVu, 0) NhanCongThoiVu,
           CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.ChiPhiLuong, 0) END ChiPhiLuong,
           ISNULL(cp.DaChi, 0) + ISNULL(cp.DuKienChi, 0) + CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.ChiPhiLuong, 0) ELSE 0 END TongThucTe,
           ISNULL(dt.DoanhThu, 0) DoanhThu, ISNULL(th.ThucThu, 0) ThucThu, cp.NgayChiCuoi,
           CASE WHEN @iMucXem >= 2 THEN ISNULL(lb.LuongTamTinh, 0) END LuongTamTinh, ISNULL(ncc.PhaiTraNCC, 0) PhaiTraNCC,
           CASE WHEN ISNULL(dt.DoanhThu, 0) > ISNULL(th.ThucThu, 0) THEN ISNULL(dt.DoanhThu, 0) - ISNULL(th.ThucThu, 0) ELSE 0 END PhaiThuKH
    INTO #kq
    FROM #da da
    LEFT JOIN #kh kh ON kh.DuAnId = da.Id
    LEFT JOIN #cpd cp ON cp.DuAnId = da.Id
    LEFT JOIN #lbd lb ON lb.DuAnId = da.Id
    LEFT JOIN #dt dt ON dt.DuAnId = da.Id
    LEFT JOIN #thu th ON th.DuAnId = da.Id
    LEFT JOIN #ncc ncc ON ncc.DuAnId = da.Id;

    SELECT k.*,
           CASE WHEN k.KeHoach > 0 THEN ROUND(100.0 * k.TongThucTe / k.KeHoach, 1) END TyLeDung,
           CASE WHEN k.KeHoachId IS NULL AND k.TongThucTe <= 0 THEN 'CHUA_KH'
                WHEN k.KeHoachId IS NULL THEN 'PS_KHONG_KH'
                WHEN k.TongThucTe <= 0 THEN 'CHUA_PS'
                WHEN k.KeHoach > 0 AND k.TongThucTe > k.KeHoach THEN 'VUOT'
                WHEN k.KeHoach > 0 AND k.TongThucTe >= 0.8 * k.KeHoach THEN 'SAP_VUOT'
                ELSE 'TRONG_NS' END TinhTrang,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThu - k.TongThucTe END LoiNhuanThucTe,
           /* ước lợi nhuận khi kết thúc: giá trị HĐ (chưa có → doanh thu) − MAX(kế hoạch, thực tế + dự kiến) */
           CASE WHEN @iMucXem >= 2 AND (k.GiaTriHD > 0 OR k.DoanhThu > 0)
                THEN CASE WHEN k.GiaTriHD > 0 THEN k.GiaTriHD ELSE k.DoanhThu END
                     - CASE WHEN k.KeHoach > k.TongThucTe THEN k.KeHoach ELSE k.TongThucTe END END LoiNhuanUoc
    INTO #ds FROM #kq k;

    /* 11/12/2026 (khoantreo_duan_11-12.sql): TATCA — ghi MỌI dự án vào #tatca do nơi gọi tạo (sp_DUAN_KhoanTreo: phiếu tạm ứng / đề nghị
       chờ duyệt sẽ đẩy dự án đang trong kế hoạch thành vượt) — tránh INSERT…EXEC lồng. Chỉ đọc. */
    IF @iLenh = 'TATCA'
    BEGIN
        IF OBJECT_ID('tempdb..#tatca') IS NOT NULL
            INSERT #tatca (DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, TyLeDung, LoiNhuanUoc)
            SELECT CAST(DuAnId AS VARCHAR(36)), MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, TyLeDung, LoiNhuanUoc FROM #ds;
        RETURN;
    END

    IF @iLenh = 'CANHBAO'
    BEGIN
        /* nơi gọi đã tạo #cb (sp_DUAN_KHCP_CanhBao_GuiNhac) → ghi thẳng, tránh INSERT…EXEC lồng (Tinh có INSERT…EXEC bên trong) */
        IF OBJECT_ID('tempdb..#cb') IS NOT NULL
        BEGIN
            INSERT #cb (DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc, MucDo, LyDo)
            SELECT CAST(DuAnId AS VARCHAR(36)), MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc,
                   CASE TinhTrang WHEN 'VUOT' THEN 'bad' WHEN 'PS_KHONG_KH' THEN 'bad' ELSE 'warn' END,
                   CASE TinhTrang WHEN 'VUOT' THEN N'Vượt kế hoạch chi phí' WHEN 'SAP_VUOT' THEN N'Sắp vượt kế hoạch (≥ 80%)'
                                  WHEN 'PS_KHONG_KH' THEN N'Phát sinh chi phí nhưng chưa lập kế hoạch dự trù' ELSE N'Ước lỗ khi kết thúc' END
            FROM #ds WHERE TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR LoiNhuanUoc < 0;
            RETURN;
        END
        SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, NguoiChuTriId, TinhTrang, KeHoach, TongThucTe, DuKienChi, TyLeDung, LoiNhuanUoc,
               CASE TinhTrang WHEN 'VUOT' THEN 'bad' WHEN 'PS_KHONG_KH' THEN 'bad' ELSE 'warn' END MucDo,
               CASE TinhTrang WHEN 'VUOT' THEN N'Vượt kế hoạch chi phí'
                              WHEN 'SAP_VUOT' THEN N'Sắp vượt kế hoạch (≥ 80%)'
                              WHEN 'PS_KHONG_KH' THEN N'Phát sinh chi phí nhưng chưa lập kế hoạch dự trù'
                              ELSE N'Ước lỗ khi kết thúc' END LyDo
        FROM #ds
        WHERE TinhTrang IN ('VUOT', 'SAP_VUOT', 'PS_KHONG_KH') OR LoiNhuanUoc < 0
        ORDER BY CASE TinhTrang WHEN 'VUOT' THEN 0 WHEN 'PS_KHONG_KH' THEN 1 WHEN 'SAP_VUOT' THEN 2 ELSE 3 END, TongThucTe DESC;
        RETURN;
    END

    /* DS: 1 danh sách dự án · 2 tổng · 3 đếm theo tình trạng */
    SELECT CAST(DuAnId AS VARCHAR(36)) DuAnId, MaDuAn, TenDuAn, ChuDauTu, NgayBatDau, ThoiGianKetThuc, GiaTriHD,
           CAST(KeHoachId AS VARCHAR(36)) KeHoachId, TrangThaiKH, TrangThaiKHText, PhienBan, NgayKeHoach, KeHoach,
           DaChi, DuKienChi, NhanCongThoiVu, ChiPhiLuong, TongThucTe, TyLeDung, TinhTrang,
           CASE WHEN @iMucXem >= 1 THEN DoanhThu END DoanhThu, CASE WHEN @iMucXem >= 1 THEN ThucThu END ThucThu,
           LoiNhuanThucTe, LoiNhuanUoc, NgayChiCuoi,
           LuongTamTinh, PhaiTraNCC, CASE WHEN @iMucXem >= 1 THEN PhaiThuKH END PhaiThuKH
    FROM #ds
    WHERE NOT (TinhTrang = 'CHUA_KH' AND ThoiGianKetThuc IS NOT NULL AND ThoiGianKetThuc < DATEADD(YEAR, -1, @homNay))
    ORDER BY CASE TinhTrang WHEN 'VUOT' THEN 0 WHEN 'PS_KHONG_KH' THEN 1 WHEN 'SAP_VUOT' THEN 2 WHEN 'TRONG_NS' THEN 3 WHEN 'CHUA_PS' THEN 4 ELSE 5 END,
             TongThucTe DESC, MaDuAn;

    SELECT COUNT(*) SoDuAn, SUM(CASE WHEN KeHoachId IS NOT NULL THEN 1 ELSE 0 END) SoCoKeHoach,
           SUM(KeHoach) KeHoach, SUM(DaChi) DaChi, SUM(DuKienChi) DuKienChi, SUM(ISNULL(ChiPhiLuong, 0)) ChiPhiLuong,
           SUM(TongThucTe) TongThucTe, SUM(DoanhThu) DoanhThu, SUM(ThucThu) ThucThu,
           CASE WHEN @iMucXem >= 2 THEN SUM(DoanhThu) - SUM(TongThucTe) END LoiNhuanThucTe,
           CASE WHEN @iMucXem >= 2 THEN SUM(ISNULL(LoiNhuanUoc, 0)) END LoiNhuanUoc,
           @d1 TuNgay, @d2 DenNgay, @iMucXem MucXem,
           CASE WHEN @iMucXem >= 2 THEN SUM(ISNULL(LuongTamTinh, 0)) END LuongTamTinh, SUM(PhaiTraNCC) PhaiTraNCC, SUM(PhaiThuKH) PhaiThuKH
    FROM #ds;

    SELECT TinhTrang, COUNT(*) SoDuAn, SUM(TongThucTe) TongThucTe FROM #ds GROUP BY TinhTrang;
END
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

/* =====================================================================================
   07/12/2026 — KẾ HOẠCH CHI PHÍ: TÁCH RÕ CHI TỪ SẢN LƯỢNG ↔ NỘI SUY TỪ LƯƠNG ↔ CHI KHÁC
   Chủ dự án: «trong danh sách của kehoachchiphi: hãy rõ thêm chi tiết, chi nào là nội suy từ lương, chi nào là chi từ sản
   lượng để dễ theo dõi, đồng thời cho thông tin này trong xem hoặc cập nhật kế hoạch chi phí dự án» +
   «ghinhanchiphithucteduan: chính là chức năng cập nhật từ sản lượng chấm công hàng ngày của người lao động và bổ sung các
   loại chi phí khác … những khoản này chính là việc cập nhật sản lượng từ chấm công đưa vào, không tách rời».

   dbo.sp_DUAN_KHCP_NhomChi — CHỈ ĐỌC, một nguồn fn_DUAN_ChiPhiThucTe (TinhVao = 1, như cột «Đã chi thực tế» danh sách) +
   lương phân bổ theo giờ công (DUAN_PHANBO_CHIPHINHANSU / sp_DUAN_PhanBoChiPhiNhanSu_Tinh, như sp_DUAN_KHCP_TheoDoi):
     SANLUONG  tiền công theo chấm công sản lượng của người lao động:
               · khoản «Ghi nhận chi phí thực tế» đổ từ chấm công (GhiChu «[chamnhanh:yyyy-MM:…]», tạm tính → chốt)
               · tiền công chấm công chưa đẩy sang ghi nhận (fn: NguonId 'CL…', tạm tính)
               · chi trả thời vụ theo chấm công (tự chi «thoivu-chitra») · chứng từ tiền công thời vụ (THOIVU)
     LUONG     nội suy từ lương nhân viên công ty tham gia dự án (phân bổ theo giờ công): đã chi / tạm tính (bảng lương chưa chi)
               / ước tính (tháng chưa có bảng lương: giờ × đơn giá giờ tháng gần nhất). Chỉ khi mức xem lương (@iMucXem >= 2).
               KHÔNG cộng vào «Đã chi thực tế» của danh sách (giữ nguyên số một nguồn 07/12) — hiện thành dòng riêng.
     KHAC      chi phí khác bổ sung (ghi nhận nhập tay theo công việc, tự chi, phiếu chi, đề nghị TT, tạm ứng công tác, định kỳ…)
   @iLenh: 'DS' (nhiều dự án @iDanhSach = JSON mảng DuAnId, không lương) · 'DS_LUONG' (có lương) ·
           'CT' (một dự án @iDuAnId: nhóm + nguồn + tháng, không lương) · 'CT_LUONG' (có lương).
   Trả MỘT ô JSON (BE nối chuỗi như sp_DUAN_KHCP_DuTru).
   Chỉ tạo SP (CREATE OR ALTER), không đổi bảng / dữ liệu. Cuối tệp: sp_DUAN_GHINHANCHIPHITHUCTEDUAN_GetByPost thêm cột DuAnId
   (bản gốc DEV = PROD md5 7e17b6d4… sao lưu ở _saoluu_sp_GHINHAN_GetByPost_truoc_07-12.sql).
   Đã chạy: DEV 07/12/2026 · PROD 07/12/2026 (chủ dự án «Chạy PROD») — md5 DEV = PROD: NhomChi ee714873…, GetByPost df23b2b8…
   07/12 chiều — bản nhanh (CT chỉ tính tháng dự án có giờ công): DEV + PROD ✓ (chủ dự án «Chạy PROD»; GetByPost không đổi). Số PROD giống bản cũ.
   10/12/2026: LUONG trừ «giảm trừ truy thu» (truy thu cuối năm đã thực thu, fn_DUAN_TruyThuGiamTru) đúng tháng, cột LuongGiamTru + Thang[].GiamTru.
   Gỡ: DROP PROCEDURE dbo.sp_DUAN_KHCP_NhomChi;
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_NhomChi
    @iLenh                 VARCHAR(20),
    @iDuAnId               UNIQUEIDENTIFIER = NULL,
    @iDanhSach             NVARCHAR(MAX) = NULL,
    @iTaiKhoanId           UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong  BIT = 0,
    @iMucXem               INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE), @d1 DATE = '2025-01-01';
    DECLARE @luong BIT = CASE WHEN @iLenh IN ('DS_LUONG', 'CT_LUONG') AND ISNULL(@iMucXem, 0) >= 2 THEN 1 ELSE 0 END;
    DECLARE @ct BIT = CASE WHEN @iLenh IN ('CT', 'CT_LUONG') THEN 1 ELSE 0 END;
    IF @iLenh NOT IN ('DS', 'DS_LUONG', 'CT', 'CT_LUONG') THROW 51800, N'Lệnh không hợp lệ.', 1;
    IF @ct = 1 AND @iDuAnId IS NULL THROW 51802, N'Chọn một dự án.', 1;

    /* dự án được xem (cùng quy tắc sp_DUAN_KHCP_TheoDoi) */
    CREATE TABLE #da (Id UNIQUEIDENTIFIER PRIMARY KEY, NgayBatDau DATE NULL);
    INSERT #da (Id, NgayBatDau)
    SELECT da.Id, CAST(ISNULL(da.NgayBatDau, da.KyNgay) AS DATE)
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE da.IsDeleted = 0
      AND ((@ct = 1 AND da.Id = @iDuAnId)
           OR (@ct = 0 AND (ISJSON(ISNULL(@iDanhSach, N'')) <> 1
                            OR da.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@iDanhSach)))))
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));

    /* ---- chi thực tế một nguồn + phân nhóm ---- */
    SELECT f.DuAnId, f.Ngay, f.Nguon, f.NguonId, f.SoTien, f.TrangThai,
           CASE WHEN f.TrangThai LIKE N'%chưa chi%' OR f.TrangThai LIKE N'%tạm tính%' OR f.TrangThai LIKE N'%chưa quyết toán%' THEN 1 ELSE 0 END DuKien,
           CASE WHEN f.Nguon = 'THOIVU' THEN 'SANLUONG'
                WHEN f.Nguon = 'GHINHAN' AND f.NguonId LIKE 'CL%' THEN 'SANLUONG'
                WHEN f.Nguon = 'GHINHAN' AND EXISTS (SELECT 1 FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k
                                                     WHERE CAST(k.Id AS VARCHAR(36)) = f.NguonId AND k.GhiChu LIKE N'[[]chamnhanh:%') THEN 'SANLUONG'
                WHEN f.Nguon = 'TUCHI' AND EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_TUCHI t
                                                   WHERE CAST(t.Id AS VARCHAR(36)) = f.NguonId AND t.GhiChu = 'thoivu-chitra') THEN 'SANLUONG'
                ELSE 'KHAC' END Nhom
    INTO #cp
    FROM dbo.fn_DUAN_ChiPhiThucTe(@d1, @homNay) f
    JOIN #da d ON d.Id = f.DuAnId
    WHERE f.TinhVao = 1
    OPTION (MAXRECURSION 1000);

    /* ---- lương nội suy theo giờ công (chỉ mức xem lương) — cùng cách sp_DUAN_KHCP_TheoDoi ---- */
    CREATE TABLE #pb(Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18,0), ChiPhiBHCongTy DECIMAL(18,0),
        TongChiPhiThang DECIMAL(18,0), DonGiaGio DECIMAL(18,2), ChiPhiPhanBo DECIMAL(18,0), NguonChiPhi VARCHAR(20));
    CREATE TABLE #lb (DuAnId UNIQUEIDENTIFIER, Nam INT, Thang INT, ChiPhi DECIMAL(18,0), SoGio FLOAT, SoNguoi INT, TrangThai TINYINT);  -- 0 đã chi · 1 tạm tính · 2 ước tính
    CREATE TABLE #gt (DuAnId UNIQUEIDENTIFIER, Nam INT, Thang INT, SoTien DECIMAL(18,0));  -- 10/12: giảm trừ truy thu đã thực thu
    IF @luong = 1
    BEGIN
        /* tháng cần tính: DS = mọi tháng từ @d1; CT (một dự án) = CHỈ những tháng dự án có giờ công (chi tiết / fix / test —
           cùng nguồn fn_DUAN_GioCong_ThongKe, có thể trước ngày bắt đầu) hoặc đã có phân bổ lưu → dự án không giờ công trả ngay.
           (07/12: trước đó CT lặp mọi tháng, mỗi tháng gọi sp_DUAN_PhanBoChiPhiNhanSu_Tinh 2–6 s → popup PROD ~16 s) */
        CREATE TABLE #th (Th DATE PRIMARY KEY);
        IF @ct = 1
            INSERT #th (Th)
            SELECT DISTINCT DATEFROMPARTS(YEAR(x.Ngay), MONTH(x.Ngay), 1) FROM (
                SELECT ct.NgayHoanThanh Ngay FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = ct.CongViecId
                WHERE cv.DuAnId = @iDuAnId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                UNION ALL
                SELECT l.NgayFix FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId
                WHERE cv.DuAnId = @iDuAnId AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                UNION ALL
                SELECT l.NgayTest FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = l.CongViecId
                WHERE cv.DuAnId = @iDuAnId AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(cv.IsDeleted, 0) = 0
                UNION ALL
                SELECT DATEFROMPARTS(Nam, Thang, 1) FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE DuAnId = @iDuAnId AND IsDeleted = 0
            ) x
            WHERE x.Ngay >= @d1 AND CAST(x.Ngay AS DATE) <= @homNay;
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@d1), MONTH(@d1), 1), @y INT, @t INT;
        IF @ct = 1 SET @m = ISNULL((SELECT MIN(Th) FROM #th), DATEADD(MONTH, 1, @homNay));
        WHILE @m <= @homNay
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF @ct = 1 AND NOT EXISTS (SELECT 1 FROM #th WHERE Th = @m) BEGIN SET @m = DATEADD(MONTH, 1, @m); CONTINUE; END
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE IF EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;
            SET @m = DATEADD(MONTH, 1, @m);
        END
        /* tháng hiện tại chưa có bảng lương / chưa chốt → ước tính = giờ công đã ghi × đơn giá giờ tháng gần nhất có bảng lương */
        DECLARE @mc DATE = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);
        IF NOT EXISTS (SELECT 1 FROM #pb WHERE Nam = YEAR(@mc) AND Thang = MONTH(@mc))
           AND (@ct = 0 OR EXISTS (SELECT 1 FROM #th WHERE Th = @mc))  -- một dự án: chỉ ước tính khi tháng này dự án có giờ công
        BEGIN
            DECLARE @ny INT, @nt INT;
            SELECT TOP 1 @ny = Nam, @nt = Thang FROM dbo.HR_BANGLUONG_THANG
            WHERE IsDeleted = 0 AND Nam * 12 + Thang < YEAR(@mc) * 12 + MONTH(@mc) ORDER BY Nam DESC, Thang DESC;
            IF @ny IS NOT NULL
            BEGIN
                SELECT * INTO #pbGiu FROM #pb;
                DELETE #pb;
                IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0)
                    INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                    SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi
                    FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @ny AND Thang = @nt AND IsDeleted = 0;
                ELSE IF NOT EXISTS (SELECT 1 FROM #pbGiu WHERE Nam = @ny AND Thang = @nt)
                    EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @ny, @iThang = @nt, @iGhi = 0;
                ELSE
                    INSERT #pb SELECT * FROM #pbGiu WHERE Nam = @ny AND Thang = @nt;
                SELECT NhanSuId, MAX(DonGiaGio) DonGia INTO #dg FROM #pb
                WHERE NhanSuId IS NOT NULL AND NguonChiPhi IN ('BANGLUONG', 'KHOAN') AND DonGiaGio > 0 GROUP BY NhanSuId;
                DELETE #pb;
                INSERT #pb SELECT * FROM #pbGiu;
                INSERT #pb(Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, DonGiaGio, ChiPhiPhanBo, NguonChiPhi)
                SELECT YEAR(@mc), MONTH(@mc), g.NhanSuId, MAX(g.TaiKhoanId), g.DuAnId, 'DUAN', SUM(g.SoGio), MAX(d.DonGia), ROUND(SUM(g.SoGio) * MAX(d.DonGia), 0), 'UOCTINH'
                FROM dbo.fn_DUAN_GioCong_ThongKe(@mc, @homNay) g JOIN #dg d ON d.NhanSuId = g.NhanSuId
                WHERE g.DuAnId IS NOT NULL AND ISNULL(g.SoGio, 0) > 0 AND g.DuAnId IN (SELECT Id FROM #da)
                GROUP BY g.NhanSuId, g.DuAnId;
            END
        END
        INSERT #lb (DuAnId, Nam, Thang, ChiPhi, SoGio, SoNguoi, TrangThai)
        SELECT DuAnId, Nam, Thang, SUM(ChiPhiPhanBo), SUM(SoGio), COUNT(DISTINCT COALESCE(NhanSuId, TaiKhoanId)),
               MAX(CASE WHEN NguonChiPhi = 'UOCTINH' THEN 2 ELSE 0 END)
        FROM #pb WHERE Loai = 'DUAN' AND DuAnId IN (SELECT Id FROM #da) GROUP BY DuAnId, Nam, Thang;
        UPDATE l SET TrangThai = 1 FROM #lb l
        WHERE l.TrangThai = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HR_BANGLUONG_THANG b WHERE b.IsDeleted = 0 AND b.Nam = l.Nam AND b.Thang = l.Thang AND b.TrangThaiDuyet = 3);
        /* 10/12/2026: truy thu cuối năm đã thực thu (trừ vào thưởng) → giảm lương nội suy của dự án đúng tháng, chia theo tỷ lệ phân bổ
           lương tháng đó của chính người đó (bảng phân bổ đã khoá giữ nguyên số; giảm trừ hiện riêng) */
        INSERT #gt (DuAnId, Nam, Thang, SoTien)
        SELECT g.DuAnId, g.Nam, g.Thang, SUM(g.SoTien) FROM dbo.fn_DUAN_TruyThuGiamTru() g
        WHERE g.DuAnId IN (SELECT Id FROM #da) GROUP BY g.DuAnId, g.Nam, g.Thang;
        UPDATE l SET ChiPhi = l.ChiPhi - g.SoTien FROM #lb l JOIN #gt g ON g.DuAnId = l.DuAnId AND g.Nam = l.Nam AND g.Thang = l.Thang;
        INSERT #lb (DuAnId, Nam, Thang, ChiPhi, SoGio, SoNguoi, TrangThai)
        SELECT g.DuAnId, g.Nam, g.Thang, -g.SoTien, 0, 0, 0 FROM #gt g
        WHERE NOT EXISTS (SELECT 1 FROM #lb l WHERE l.DuAnId = g.DuAnId AND l.Nam = g.Nam AND l.Thang = g.Thang);
    END

    IF @ct = 0
    BEGIN
        SELECT ISNULL((
            SELECT CAST(d.Id AS VARCHAR(36)) DuAnId,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'SANLUONG' AND c.DuKien = 0 THEN c.SoTien END), 0) SlDaChi,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'SANLUONG' AND c.DuKien = 1 THEN c.SoTien END), 0) SlTamTinh,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'KHAC' AND c.DuKien = 0 THEN c.SoTien END), 0) KhacDaChi,
                   ISNULL(SUM(CASE WHEN c.Nhom = 'KHAC' AND c.DuKien = 1 THEN c.SoTien END), 0) KhacDuKien,
                   (SELECT SUM(l.ChiPhi) FROM #lb l WHERE l.DuAnId = d.Id AND l.TrangThai = 0) LuongDaChi,
                   (SELECT SUM(l.ChiPhi) FROM #lb l WHERE l.DuAnId = d.Id AND l.TrangThai = 1) LuongTamTinh,
                   (SELECT SUM(l.ChiPhi) FROM #lb l WHERE l.DuAnId = d.Id AND l.TrangThai = 2) LuongUocTinh,
                   (SELECT SUM(g.SoTien) FROM #gt g WHERE g.DuAnId = d.Id) LuongGiamTru,
                   @luong CoLuong
            FROM #da d LEFT JOIN #cp c ON c.DuAnId = d.Id
            GROUP BY d.Id
            FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]');
        RETURN;
    END

    /* ---- một dự án: nhóm · nguồn · tháng ---- */
    SELECT (
        SELECT @luong CoLuong,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'SANLUONG' AND DuKien = 0), 0) SlDaChi,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'SANLUONG' AND DuKien = 1), 0) SlTamTinh,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'KHAC' AND DuKien = 0), 0) KhacDaChi,
               ISNULL((SELECT SUM(SoTien) FROM #cp WHERE Nhom = 'KHAC' AND DuKien = 1), 0) KhacDuKien,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 0) LuongDaChi,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 1) LuongTamTinh,
               (SELECT SUM(ChiPhi) FROM #lb WHERE TrangThai = 2) LuongUocTinh,
               (SELECT SUM(SoTien) FROM #gt) LuongGiamTru,
               (SELECT SUM(SoGio) FROM #lb) LuongSoGio,
               JSON_QUERY(ISNULL((SELECT Nhom, Nguon,
                        SUM(CASE WHEN DuKien = 0 THEN SoTien ELSE 0 END) DaChi, SUM(CASE WHEN DuKien = 1 THEN SoTien ELSE 0 END) DuKien, COUNT(*) SoKhoan
                   FROM #cp GROUP BY Nhom, Nguon ORDER BY Nhom DESC, SUM(SoTien) DESC FOR JSON PATH), N'[]')) Nguon,
               JSON_QUERY(ISNULL((SELECT x.Nam, x.Thang, SUM(x.Sl) Sl, SUM(x.SlTam) SlTam, SUM(x.Khac) Khac, SUM(x.Luong) Luong, MAX(x.LuongTT) LuongTT, NULLIF(SUM(x.GiamTru), 0) GiamTru
                   FROM (SELECT YEAR(Ngay) Nam, MONTH(Ngay) Thang,
                                CASE WHEN Nhom = 'SANLUONG' AND DuKien = 0 THEN SoTien ELSE 0 END Sl,
                                CASE WHEN Nhom = 'SANLUONG' AND DuKien = 1 THEN SoTien ELSE 0 END SlTam,
                                CASE WHEN Nhom = 'KHAC' THEN SoTien ELSE 0 END Khac, CAST(0 AS DECIMAL(18,0)) Luong, CAST(NULL AS TINYINT) LuongTT, CAST(0 AS DECIMAL(18,0)) GiamTru
                         FROM #cp
                         UNION ALL
                         SELECT Nam, Thang, 0, 0, 0, ChiPhi, TrangThai, 0 FROM #lb
                         UNION ALL
                         SELECT Nam, Thang, 0, 0, 0, 0, NULL, SoTien FROM #gt) x
                   GROUP BY x.Nam, x.Thang ORDER BY x.Nam DESC, x.Thang DESC FOR JSON PATH), N'[]')) Thang
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
END
GO
SET NOEXEC OFF
GO

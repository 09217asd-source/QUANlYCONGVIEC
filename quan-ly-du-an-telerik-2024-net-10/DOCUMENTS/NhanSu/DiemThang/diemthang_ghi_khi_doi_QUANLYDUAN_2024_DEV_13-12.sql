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
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND l.MucDoId = 1),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND ISNULL(l.MucDoId,2) = 2),
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = l.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND ISNULL(l.IsDeleted,0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1) AND l.MucDoId = 3),
        -- trả về: chờ duyệt (4) → đang làm/đã giao/lỗi (2,3,5) trong lịch sử
        (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_LICHSU h JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = h.CongViecId WHERE c.NguoiThucHienId = n.TaiKhoanId AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0)) AND h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2,3,5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx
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

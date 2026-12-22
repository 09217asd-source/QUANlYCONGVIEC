/* ============================================================================
   Tổng quan việc các dự án — hình mẫu 1.1.3 «Tổng quan – Quản lý dự án (QLDA)» (Mô tả smartbee, 11/12/2026)
   Chủ dự án 11/12: «thiết kế phải theo cấu trúc như link gửi» + «các thành phần của các màn hình phải đầy đủ như thiết kế».
   Dashboard công việc › tab «Việc đơn vị» khi chọn phạm vi «Toàn công ty» / nhiều dự án. CHỈ ĐỌC; người = token. Không tạo quyền mới.
   Phạm vi dự án: @iToanCongTy = 1 (BE: CEO / toàn quyền Quản lý dự án; ceo tự bật) → mọi dự án đang triển khai;
                  ngược lại dự án tôi chủ trì ∪ quản lý chấm công còn hiệu lực.
   Đang triển khai = không xoá, không kết thúc (cùng quy ước combobox CHUAKETTHUC: TrangThaiDuAnId = 6, hoặc chưa có trạng thái mà IsActived = 0 là kết thúc).
   Nguồn (dùng lại):
     - % kế hoạch tới hôm nay + % thực hiện theo hạng mục: fn_QCV_ChotKy_Tinh (cùng tab Chốt định kỳ / màn Leader)
     - Leader báo cáo %: báo cáo tiến độ đã gửi mới nhất DUAN_BAOCAO_TIENDO (TrangThai = 1); QLDA xác nhận % = báo cáo mới nhất đã xem (NgayXem)
     - giờ: DUAN_QUANLYCONGVIEC_CHITIET (việc của dự án, trừ giờ bị trả lại; OT = tăng thêm) + chấm công dự án CHAMCONGNHANSUCHINHLY_CONGVIEC
     - nhân sự (không trùng lặp): phân công (tài khoản → hồ sơ) ∪ NHANSUCHINHLY; công chuẩn = người × ngày T2–T6 trong kỳ × 8
     - vấn đề cần chỉ đạo: vướng mắc chưa trả lời (DUAN_CONGVIEC_BAOCAO VUONGMAC) + khó khăn trong báo cáo tiến độ chưa xem
   Kết quả: 1 đầu trang + thẻ số · 2 danh sách dự án · 3 vấn đề cần chỉ đạo · 4 lựa chọn lọc (loại dự án) · 5 lựa chọn lọc (Leader) · 6 Leader chưa gửi báo cáo hôm nay
   ĐÃ CHẠY: DEV 11/12/2026 ✓ · PROD 11/12/2026 ✓ (md5 khớp DEV)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_TongQuan_QLDA;
   Bản 5 (11/12 khuya, chủ dự án «kiểm tra lại dashboardcongviec: cách tính số liệu không đúng công thức kpi và file mô tả» → «Theo file mô tả»):
     giờ chỉ tính VIỆC CẤP LÁ (việc chính có việc con không tính giờ — file mô tả mục 3, như sp_DIEMTHANG_Tinh $.laOnly);
     ngày làm việc / giờ chuẩn theo lịch công ty dbo.fn_CC_CongTy_LichNgay (bỏ Thứ 7, CN, ngày lễ). Điểm / giờ KPI: FE gọi DtApi cua-toi (bộ tính KPI).
     Bản 5: DEV ✓ · PROD ✓ 11/12 khuya (chủ dự án «Chạy PROD»)
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_TongQuan_QLDA
    @iUserName varchar(256), @iTuNgay date = NULL, @iDenNgay date = NULL, @iToanCongTy bit = 0,
    @iLoaiDuAnId uniqueidentifier = NULL, @iDuAnId uniqueidentifier = NULL, @iLeaderId uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    DECLARE @nay date = CAST(GETDATE() AS date);
    DECLARE @tu date = ISNULL(@iTuNgay, DATEFROMPARTS(YEAR(@nay), MONTH(@nay), 1)), @den date = ISNULL(@iDenNgay, @nay);
    IF @den < @tu THROW 50471, N'Khoảng ngày không hợp lệ.', 1;
    IF DATEDIFF(DAY, @tu, @den) > 400 THROW 50472, N'Khoảng ngày tối đa 400 ngày.', 1;
    DECLARE @me uniqueidentifier, @nsMe uniqueidentifier, @ten nvarchar(256), @pbMe uniqueidentifier, @cvTk uniqueidentifier, @anh nvarchar(500);
    SELECT TOP 1 @me = Id, @nsMe = NhanSuId, @ten = Ten, @pbMe = PhongBanId, @cvTk = ChucVuID, @anh = NULLIF(AnhDaiDien, N'')
    FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    IF @me IS NULL THROW 50473, N'Không tìm thấy tài khoản.', 1;
    IF dbo.fn_HT_LaCeo(@iUserName) = 1 SET @iToanCongTy = 1;
    DECLARE @ngayLam int = (SELECT COUNT(*) FROM (SELECT TOP (DATEDIFF(DAY, @tu, @den) + 1) DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT 1)) - 1, @tu) x
                            FROM sys.all_objects a CROSS JOIN sys.all_objects b) z WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(z.x) lch WHERE lch.HeSo = 0));

    /* phạm vi (trước lọc) */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, d.NguoiChuTriId, d.TienDo TienDoNhap,
           CAST(COALESCE(d.NgayBatDau, d.ThoiGianBatDau) AS date) BatDau, CAST(COALESCE(d.ThoiGianKetThuc, d.NgayBanGiao) AS date) KetThuc
    INTO #pv FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0
      AND NOT (ISNULL(d.TrangThaiDuAnId, 0) = 6 OR ((d.TrangThaiDuAnId IS NULL OR d.TrangThaiDuAnId < 1 OR d.TrangThaiDuAnId > 7) AND ISNULL(d.IsActived, 0) = 0))
      AND (@iToanCongTy = 1 OR d.NguoiChuTriId = @me
           OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                   AND ISNULL(CAST(q.HieuLucTu AS date), '19000101') <= @den AND ISNULL(CAST(q.HetHan AS date), '99991231') >= @tu)));
    /* lọc */
    SELECT * INTO #da FROM #pv p
    WHERE (@iLoaiDuAnId IS NULL OR p.LoaiDuAnId = @iLoaiDuAnId) AND (@iDuAnId IS NULL OR p.Id = @iDuAnId) AND (@iLeaderId IS NULL OR p.NguoiChuTriId = @iLeaderId);

    /* việc + giờ */
    SELECT c.Id, c.DuAnId, c.TrangThaiId, c.DuKienDenNgay INTO #v FROM dbo.DUAN_QUANLYCONGVIEC c JOIN #da d ON d.Id = c.DuAnId WHERE ISNULL(c.IsDeleted, 0) = 0;
    SELECT v.DuAnId, ct.NguoiTao, ct.SoGioCong, ISNULL(ct.IsOT, 0) IsOT, ct.NgayTao INTO #g
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct JOIN #v v ON v.Id = ct.CongViecId
    WHERE ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = ct.CongViecId AND ISNULL(k2.IsDeleted, 0) = 0) AND CAST(ct.NgayHoanThanh AS date) BETWEEN @tu AND @den;
    SELECT c.DuAnId, c.NhanSuId, SUM(ISNULL(x.TGian, 0)) Gio, SUM(ISNULL(x.OT_TGian, 0)) GioOT, MAX(c.NgayTao) NgayTao INTO #gc
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #da d ON d.Id = c.DuAnId JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC x ON x.ChamCongId = c.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS date) BETWEEN @tu AND @den
    GROUP BY c.DuAnId, c.NhanSuId;

    /* nhân sự không trùng lặp: khoá = hồ sơ nhân sự (tài khoản chưa gắn hồ sơ → khoá theo tài khoản) */
    SELECT DISTINCT d.Id DuAnId, COALESCE(a.NhanSuId, a.Id) K INTO #ns
    FROM #da d JOIN dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p ON p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 JOIN dbo.TAIKHOAN a ON a.Id = p.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
    UNION SELECT d.Id, n.NhanSuId FROM #da d JOIN dbo.NHANSUCHINHLY n ON n.DuAnId = d.Id AND ISNULL(n.IsDeleted, 0) = 0 WHERE n.NhanSuId IS NOT NULL;

    /* báo cáo tiến độ Leader */
    SELECT d.Id DuAnId, bc.TienDo TdLeader, bc.NgayTao NgayBaoCao, xn.TienDo TdXacNhan
    INTO #bc FROM #da d
    OUTER APPLY (SELECT TOP 1 b.TienDo, b.NgayTao FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) bc
    OUTER APPLY (SELECT TOP 1 b.TienDo FROM dbo.DUAN_BAOCAO_TIENDO b WHERE b.DuAnId = d.Id AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NOT NULL AND b.TienDo IS NOT NULL ORDER BY b.NgayTao DESC) xn;

    /* % kế hoạch / thực hiện theo hạng mục (luỹ kế tới @den) */
    SELECT d.Id DuAnId,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.ChiTieuLuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.ChiTieuLuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdKH,
           CAST(AVG(CASE WHEN h.KhoiLuongKH > 0 THEN CASE WHEN h.LuyKe >= h.KhoiLuongKH THEN 100.0 ELSE h.LuyKe * 100.0 / h.KhoiLuongKH END END) AS decimal(9,2)) TdThuc
    INTO #td FROM #da d CROSS APPLY dbo.fn_QCV_ChotKy_Tinh(d.Id, @tu, @den) h GROUP BY d.Id;

    /* danh sách dự án */
    SELECT d.Id, d.MaDuAn, d.TenDuAn, d.LoaiDuAnId, ld.TenGoi LoaiDuAn, d.NguoiChuTriId LeaderId, ISNULL(NULLIF(lt.Ten, N''), lt.UserName) Leader, REPLACE(NULLIF(lt.AnhDaiDien, N''), '\', '/') LeaderAnh,
           d.BatDau, d.KetThuc, td.TdKH, td.TdThuc, bc.TdLeader, bc.TdXacNhan, d.TienDoNhap,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id) TongViec, (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND v.TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v v WHERE v.DuAnId = d.Id AND ISNULL(v.TrangThaiId, 0) <> 6 AND CAST(v.DuKienDenNgay AS date) < @nay) QuaHan,
           (SELECT COUNT(*) FROM #ns n WHERE n.DuAnId = d.Id) NhanSu,
           ISNULL((SELECT SUM(SoGioCong) FROM #g g WHERE g.DuAnId = d.Id), 0) + ISNULL((SELECT SUM(Gio + GioOT) FROM #gc g WHERE g.DuAnId = d.Id), 0) Gio,
           (SELECT MAX(x) FROM (VALUES (bc.NgayBaoCao), ((SELECT MAX(NgayTao) FROM #g g WHERE g.DuAnId = d.Id)), ((SELECT MAX(NgayTao) FROM #gc g WHERE g.DuAnId = d.Id))) t(x)) CapNhat
    INTO #ds FROM #da d LEFT JOIN #td td ON td.DuAnId = d.Id LEFT JOIN #bc bc ON bc.DuAnId = d.Id
    LEFT JOIN dbo.TAIKHOAN lt ON lt.Id = d.NguoiChuTriId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = d.LoaiDuAnId;

    /* vấn đề cần chỉ đạo */
    SELECT TOP 50 * INTO #vd FROM (
        SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, b.NoiDung, b.NgayTao, CAST(b.CongViecId AS varchar(36)) CongViecId, 'VUONGMAC' Nguon
        FROM dbo.DUAN_CONGVIEC_BAOCAO b JOIN #v v ON v.Id = b.CongViecId JOIN #da d ON d.Id = v.DuAnId
        WHERE b.Loai = 'VUONGMAC' AND ISNULL(b.IsDeleted, 0) = 0 AND ISNULL(b.Nhap, 0) = 0 AND NULLIF(LTRIM(ISNULL(b.TraLoi, N'')), N'') IS NULL
        UNION ALL
        SELECT d.Id, d.MaDuAn, d.TenDuAn, b.KhoKhan, b.NgayTao, NULL, 'BAOCAO'
        FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
        WHERE ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND b.NgayXem IS NULL AND NULLIF(LTRIM(ISNULL(b.KhoKhan, N'')), N'') IS NOT NULL) x
    ORDER BY NgayTao;

    DECLARE @nsKhac int = (SELECT COUNT(DISTINCT K) FROM #ns);
    /* Leader cần báo cáo = chủ trì các dự án trong lọc; đã gửi hôm nay = có báo cáo tiến độ đã gửi tạo hôm nay */
    SELECT DISTINCT d.NguoiChuTriId LeaderId INTO #ld FROM #da d WHERE d.NguoiChuTriId IS NOT NULL;

    /* 1. đầu trang + thẻ số */
    SELECT @ten Ten, REPLACE(@anh, '\', '/') AnhDaiDien, (SELECT TenGoi FROM dbo.DM_PHONGBAN WHERE Id = @pbMe) PhongBan,
           (SELECT TOP 1 cv.TenChucVu FROM dbo.THONGTINNHANSU t JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId WHERE t.Id = @nsMe) ChucVu,
           CASE WHEN @iToanCongTy = 1 THEN N'Quản lý dự án toàn công ty' ELSE N'Dự án tôi phụ trách' END PhamVi, @iToanCongTy ToanCongTy,
           @tu TuNgay, @den DenNgay, @ngayLam NgayLamKy,
           (SELECT COUNT(*) FROM #da) SoDuAn, (SELECT COUNT(*) FROM #ld) SoLeader, @nsKhac SoNhanSu,
           (SELECT COUNT(*) FROM #v) TongViec, (SELECT COUNT(*) FROM #v WHERE TrangThaiId = 6) HoanThanh,
           (SELECT COUNT(*) FROM #v WHERE ISNULL(TrangThaiId, 0) <> 6 AND CAST(DuKienDenNgay AS date) < @nay) QuaHan,
           @nsKhac * @ngayLam * 8 GioChuanKH,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 0), 0) + ISNULL((SELECT SUM(Gio) FROM #gc), 0) GioDat,
           ISNULL((SELECT SUM(SoGioCong) FROM #g WHERE IsOT = 1), 0) + ISNULL((SELECT SUM(GioOT) FROM #gc), 0) GioTang,
           (SELECT COUNT(*) FROM #ld l WHERE EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)) LeaderDaGui;

    /* 2. danh sách dự án */
    SELECT CAST(Id AS varchar(36)) Id, MaDuAn, TenDuAn, LoaiDuAn, CAST(LeaderId AS varchar(36)) LeaderId, Leader, LeaderAnh, BatDau, KetThuc,
           TdKH, TdThuc, TdLeader, TdXacNhan, TienDoNhap, TongViec, HoanThanh, QuaHan, NhanSu, Gio, CapNhat
    FROM #ds ORDER BY CASE WHEN TdKH IS NULL THEN 1 ELSE 0 END, COALESCE(TdLeader, TdThuc, 0) - ISNULL(TdKH, 0), MaDuAn;

    /* 3. vấn đề cần chỉ đạo */
    SELECT CAST(DuAnId AS varchar(36)) DuAnId, MaDuAn, TenDuAn, NoiDung, NgayTao, CongViecId, Nguon, DATEDIFF(DAY, NgayTao, GETDATE()) SoNgay FROM #vd ORDER BY NgayTao;

    /* 4–5. lựa chọn lọc (theo phạm vi, trước lọc) */
    SELECT DISTINCT CAST(ld.Id AS varchar(36)) Id, ld.TenGoi Ten FROM #pv p JOIN dbo.DM_LOAIDUAN ld ON ld.Id = p.LoaiDuAnId ORDER BY Ten;
    SELECT DISTINCT CAST(a.Id AS varchar(36)) Id, ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #pv p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId ORDER BY Ten;

    /* 6. Leader chưa gửi báo cáo hôm nay */
    SELECT ISNULL(NULLIF(a.Ten, N''), a.UserName) Ten FROM #ld l JOIN dbo.TAIKHOAN a ON a.Id = l.LeaderId
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_BAOCAO_TIENDO b JOIN #da d ON d.Id = b.DuAnId
                      WHERE d.NguoiChuTriId = l.LeaderId AND ISNULL(b.IsDeleted, 0) = 0 AND b.TrangThai = 1 AND CAST(b.NgayTao AS date) = @nay)
    ORDER BY 1;
END
GO

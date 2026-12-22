/* 13/12/2026 — «Dự án của tôi» (sp_CL_DUAN_CuaToi dact-ds): ceo / người có chức năng «Chấm công · mọi dự án» mặc định thấy MỌI dự án.
   Trước: chỉ dự án được phân công quản lý chấm công (ceo PROD: 3 / 199). Không đổi quyền, không thêm dòng CL_CHAMNHANH_QUANLY.
   Chốt chống đè: md5 hiện tại phải là bản trước (E266AD20) hoặc bản này. Phục hồi: chạy lại ccsl_hieunang_quyen_tap_13-12.sql lô sp_CL_DUAN_CuaToi.
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (chủ dự án «thêm quyền cho ceo được thấy tất cả dự án đang có trên PROD»). */
DECLARE @m VARCHAR(8) = CONVERT(VARCHAR(8), HASHBYTES('MD5', OBJECT_DEFINITION(OBJECT_ID(N'dbo.sp_CL_DUAN_CuaToi'))), 2);
IF @m NOT IN ('E266AD20', '8E15AC02') BEGIN DECLARE @s NVARCHAR(400) = N'Dừng: sp_CL_DUAN_CuaToi đã bị sửa từ nơi khác (' + ISNULL(@m, N'không có') + N') — sinh lại script từ định nghĩa sống.'; THROW 51999, @s, 1; END
GO
/* 10/12/2026 — «Sửa giờ vào / ra» cho người đã được ĐIỂM DANH (chủ dự án «Sửa luôn» sau khi thử thaoltt88).
   Trước: điểm danh bằng tài khoản chỉ ghi CL_CHAMNHANH_DIEMDANH + bảng công → dact-gio/dact-suagio báo «chưa chấm công».
   Sau: điểm danh có mặt / nửa ngày cũng sửa được; lưu tạo dòng CHINHLY_DULIEUCHAMCONG (giờ vào/ra), lịch sử CL_CHAMCONG_GIO_LS như cũ.
   Không đổi giờ công / tiền. Tệp sinh từ định nghĩa đang chạy trên DEV (DEV có thêm cột SuKienCuoi 08/12 chưa lên PROD → mỗi CSDL một tệp, đừng chạy chéo).
   Phục hồi: chạy _saoluu_sp_CL_DUAN_CuaToi_DEV_truoc_suagio_10-12.sql (đổi CREATE → CREATE OR ALTER).
   Đã chạy: DEV — xem ghi chú nhom-quanly-chamcong-duan-0712.md */
CREATE OR ALTER PROCEDURE dbo.sp_CL_DUAN_CuaToi
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 51901, N'Vui lòng đăng nhập.', 1;
    IF ISJSON(ISNULL(@iJson, N'{}')) <> 1 SET @iJson = N'{}';
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Tu DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.TuNgay')), @Den DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.DenNgay'));
    IF @Den IS NULL OR @Den > @HomNay SET @Den = @HomNay;
    IF @Tu IS NULL SET @Tu = DATEFROMPARTS(YEAR(@Den), MONTH(@Den), 1);
    IF @Tu > @Den SET @Tu = @Den;
    IF DATEDIFF(DAY, @Tu, @Den) > 400 SET @Tu = DATEADD(DAY, -400, @Den);
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.DuAnId'));

    /* ---------- danh sách dự án của tôi ---------- */
    IF @iLenh = 'dact-ds'
    BEGIN
        /* 13/12/2026 (chủ dự án «ceo được thấy tất cả dự án»): người có chức năng «Chấm công · mọi dự án» (chamcongchinhly_moiduancontroller —
           ceo mặc định, admin bật/tắt ở Phân quyền) → «Dự án của tôi» mặc định MỌI dự án (như TatCa=1); không thêm dòng phân công quản lý chấm công. */
        DECLARE @TatCa BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@iJson, '$.TatCa')),
                                    CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1 THEN 1 ELSE 0 END);
        DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1);
        SELECT d.Id, d.MaDuAn, d.TenDuAn, qd.Quyen   -- 13/12 hiệu năng: quyền mọi dự án tính một lần (fn_CL_CHAMNHANH_QuyenDs = fn_CL_CHAMNHANH_Quyen từng dự án)
        INTO #da
        FROM dbo.DUAN_QUANLYDUAN d JOIN dbo.fn_CL_CHAMNHANH_QuyenDs(@u) qd ON qd.DuAnId = d.Id
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (qd.Quyen & 1) = 1;
        /* 08/12/2026 (chu du an): «Du an cua toi» CHI loc du an NGUOI DUNG DUOC PHAN CONG cham cong nguoi lao dong
           (CL_CHAMNHANH_QUANLY - tung du an hoac tat ca du an, con hieu luc), KE CA ceo/admin.
           «Moi du an» o FE gat ?TatCa=1 de xem tat ca theo quyen. */
        IF @TatCa = 0
            DELETE x FROM #da x
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q
                              WHERE q.NhanSuId = @ns AND q.TrangThai = 1
                                AND (q.DuAnId IS NULL OR q.DuAnId = x.Id)
                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1));
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay,
                       JSON_QUERY(ISNULL((
            SELECT CAST(x.Id AS VARCHAR(36)) AS Id, x.MaDuAn, x.TenDuAn, x.Quyen, dbo.fn_CL_DACT_ChucNangQ(@u, x.Id, x.Quyen) AS ChucNang,
                   nl.SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = x.Id AND k.TrangThai = 0) AS DangKyCho,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = x.Id AND g.TrangThai IN (0, 2)) AS NgayChoDuyet,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(x.Id, @HomNay) n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                     WHERE NULLIF(LTRIM(RTRIM(ISNULL(t.CCCD, N''))), N'') IS NULL OR NULLIF(LTRIM(RTRIM(ISNULL(t.SoDienThoai, N''))), N'') IS NULL) AS ThieuLienHe,
                   (SELECT COUNT(DISTINCT z.NhanSuId) FROM (
                        SELECT dd.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = x.Id AND dd.Ngay = @HomNay AND dd.TrangThai IN ('CM', 'NN')
                        UNION SELECT l.NhanSuId FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = x.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO' AND l.NhanSuId IS NOT NULL
                        UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                              WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = @HomNay) z) AS CoMatHomNay,
                   k.SoNgay, k.SoNguoiCham, k.Gio, k.KL, k.Tien,
                   (SELECT MAX(CONVERT(VARCHAR(10), c.NgayChamCong, 23)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0) AS NgayChamCuoi,
                   /* 08/12/2026: SuKienCuoi = ngay su kien nguoi lao dong moi nhat (cham cong / dang ky QR / tu cham cho duyet) — FE «Du an cua toi» sap xep theo cot nay */
                   (SELECT CONVERT(VARCHAR(10), MAX(sk.D), 23) FROM (
                        SELECT MAX(CAST(c2.NgayChamCong AS DATE)) AS D FROM dbo.CHAMCONGNHANSUCHINHLY c2 WHERE c2.DuAnId = x.Id AND ISNULL(c2.IsDeleted, 0) = 0
                        UNION ALL SELECT MAX(CAST(dk.NgayTao AS DATE)) FROM dbo.CL_CHAMNHANH_DANGKY dk WHERE dk.DuAnId = x.Id
                        UNION ALL SELECT MAX(CAST(ng.NgayTao AS DATE)) FROM dbo.CL_CHAMNHANH_NGAY ng WHERE ng.DuAnId = x.Id
                    ) sk) AS SuKienCuoi,
                   vt.LAT AS Lat, vt.LON AS Lon, vt.BanKinhM, vt.DiaChi,
                   (SELECT COUNT(*) FROM dbo.DM_DEXUATMUAHANG m WHERE m.DuAnId = x.Id AND m.IsDeleted = 0 AND m.TrangThaiId IN (0, 1, 3)) AS MuaSamDangXuLy,
                   kh.KeHoachId, kh.TrangThaiKH, dd.TienDo, (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = x.Id AND ISNULL(h.IsDeleted, 0) = 0) AS SoHopDong
            FROM #da x
            OUTER APPLY (SELECT COUNT(*) AS SoNguoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(x.Id, @HomNay)) nl
            OUTER APPLY (SELECT TOP 1 v.LAT, v.LON, v.BanKinhM, v.DiaChi FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = x.Id ORDER BY v.NgaySua DESC) vt
            OUTER APPLY (SELECT TOP 1 CAST(k.Id AS VARCHAR(36)) AS KeHoachId, k.TrangThai AS TrangThaiKH FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = x.Id AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY ISNULL(k.NgaySua, k.NgayTao) DESC) kh
            OUTER APPLY (SELECT d0.TienDo FROM dbo.DUAN_QUANLYDUAN d0 WHERE d0.Id = x.Id) dd
            OUTER APPLY (SELECT COUNT(DISTINCT CAST(c.NgayChamCong AS DATE)) AS SoNgay, COUNT(DISTINCT c.NhanSuId) AS SoNguoiCham,
                                SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KL, SUM(ISNULL(v.ThanhTien, 0)) AS Tien
                         FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                         WHERE c.DuAnId = x.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den)) k
            ORDER BY CASE WHEN nl.SoNguoi > 0 OR k.SoNgay > 0 THEN 0 ELSE 1 END, x.MaDuAn
            FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL THROW 51902, N'Chọn một dự án.', 1;
    DECLARE @Q INT = ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId), 0);
    IF (@Q & 1) = 0 THROW 51903, N'Bạn chưa được phân công quản lý chấm công dự án này.', 1;
    /* bản 5: chức năng mở thêm — mục nào chưa mở thì chặn ở máy chủ (không chỉ ẩn nút) */
    DECLARE @CN NVARCHAR(400) = dbo.fn_CL_DACT_ChucNang(@u, @DuAnId);
    DECLARE @CanCN VARCHAR(4) = CASE @iLenh WHEN 'dact-ms' THEN 'ms' WHEN 'dact-tdhd' THEN 'td' WHEN 'dact-bctd' THEN 'td' WHEN 'dact-vitri' THEN 'vt' END;
    IF @CanCN IS NOT NULL AND @CN <> N'*' AND CHARINDEX(N',' + @CanCN + N',', @CN) = 0
    BEGIN
        DECLARE @TenCN NVARCHAR(100) = CASE @CanCN WHEN 'ms' THEN N'Mua sắm · thiết bị' WHEN 'td' THEN N'Tiến độ · hợp đồng' ELSE N'Sửa vị trí công trường' END;
        DECLARE @MsgCN NVARCHAR(300) = N'Chức năng «' + @TenCN + N'» chưa được mở cho bạn ở dự án này — nhờ ceo hoặc người quản lý toàn quyền mở thêm.';
        THROW 51920, @MsgCN, 1;
    END;

    /* ---------- 07/12 đợt 1: TỔNG QUAN & CẢNH BÁO THỜI GIAN THỰC (màn mở đầu người quản lý chấm công) ----------
       4 thẻ: quân số hiện diện · bất thường (muộn / chưa chấm / vắng không phép) · sản lượng hôm nay so với định mức · chờ duyệt;
       danh sách người (bấm thẻ để lọc), dòng sự kiện vừa xảy ra, việc cần xử lý xếp theo ưu tiên (sai lệch lên đầu). Chỉ đọc. */
    IF @iLenh = 'dact-tongquan'
    BEGIN
        DECLARE @tqNg DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Ngay')), @HomNay);
        IF @tqNg > @HomNay SET @tqNg = @HomNay;
        DECLARE @tqTo UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.ToId')),
                @tqCa UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.CaId'));
        DECLARE @tqBd TIME = (SELECT TOP 1 CAST(ThoiGianBatDau AS TIME) FROM dbo.DM_CALAMVIEC WHERE Id = @tqCa);
        DECLARE @tqNguoi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(200), ToId NVARCHAR(50), TenTo NVARCHAR(300), TT VARCHAR(2), Muon BIT, OT FLOAT,
                                GioVao TIME, GioRa TIME, Gio FLOAT, KL FLOAT, DinhMuc FLOAT, GhiNhan BIT, ChoDuyet BIT);
        INSERT @tqNguoi (Id, HoTen, ToId, TenTo, TT, Muon, OT, GioVao, GioRa)
        SELECT t.Id, t.HoTen, nl.ToId, pb.TenGoi, RTRIM(dd.TrangThai), dd.DiMuon, dd.GioOT, CAST(dl.GioVao AS TIME), CAST(dl.GioRa AS TIME)
        FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @tqNg) nl
        JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @tqNg AND dd.NhanSuId = t.Id
        OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = t.Id AND CAST(c.Ngay AS DATE) = @tqNg AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) dl
        WHERE @tqTo IS NULL OR TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId) = @tqTo;
        -- giờ / sản lượng / định mức trong bảng công hôm nay (định mức chỉ việc tính theo khối lượng, theo tỷ lệ giờ làm trên 8 giờ)
        UPDATE n SET Gio = b.Gio, KL = b.KL, DinhMuc = b.DM
        FROM @tqNguoi n
        CROSS APPLY (SELECT SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio,
                            SUM(CASE WHEN dm.LoaiChamCongId = 2 THEN ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) END) AS KL,
                            SUM(CASE WHEN dm.LoaiChamCongId = 2 AND ISNULL(v.DonVi, 0) > 0   -- DonVi = định mức khối lượng / ngày (DinhMuc là chữ đơn vị tính)
                                     THEN v.DonVi * CASE WHEN ISNULL(v.TGian, 0) > 0 THEN v.TGian / 8.0 ELSE 1 END END) AS DM
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = v.CongViecId
                     WHERE c.NhanSuId = n.Id AND c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = @tqNg) b;
        UPDATE n SET ChoDuyet = 1 FROM @tqNguoi n WHERE EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND g.Ngay = @tqNg AND g.NhanSuId = n.Id AND g.TrangThai IN (0, 2));
        -- có ghi nhận làm việc = điểm danh có mặt / ½ ngày, có giờ vào, có giờ trong bảng công, hoặc tự chấm đang chờ duyệt
        UPDATE @tqNguoi SET GhiNhan = CASE WHEN TT IN ('CM', 'NN') OR GioVao IS NOT NULL OR ISNULL(Gio, 0) > 0 OR ChoDuyet = 1 THEN 1 ELSE 0 END;
        -- đi muộn: đánh dấu khi điểm danh, hoặc giờ vào trễ hơn giờ bắt đầu ca đang chọn quá 10 phút
        UPDATE @tqNguoi SET Muon = 1 WHERE ISNULL(Muon, 0) = 0 AND @tqBd IS NOT NULL AND GioVao IS NOT NULL AND GioVao > DATEADD(MINUTE, 10, @tqBd);

        DECLARE @tqChoTk INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2)),
                @tqChoDk INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0);

        SELECT (SELECT CONVERT(VARCHAR(10), @tqNg, 23) AS Ngay, CAST(@tqTo AS VARCHAR(36)) AS ToId, CAST(@tqCa AS VARCHAR(36)) AS CaId,
                       (SELECT COUNT(*) FROM @tqNguoi) AS NhanLuc,
                       (SELECT COUNT(*) FROM @tqNguoi WHERE GhiNhan = 1 AND ISNULL(TT, '') NOT IN ('V', 'P')) AS HienDien,
                       (SELECT COUNT(*) FROM @tqNguoi WHERE GhiNhan = 1 AND Muon = 1) AS Muon,
                       (SELECT COUNT(*) FROM @tqNguoi WHERE GhiNhan = 0 AND TT IS NULL) AS ChuaCham,
                       (SELECT COUNT(*) FROM @tqNguoi WHERE TT = 'V') AS Vang,
                       (SELECT COUNT(*) FROM @tqNguoi WHERE TT = 'P') AS Phep,
                       (SELECT SUM(KL) FROM @tqNguoi) AS SanLuong, (SELECT SUM(DinhMuc) FROM @tqNguoi) AS DinhMuc,
                       (SELECT SUM(OT) FROM @tqNguoi) AS GioOT,
                       @tqChoTk AS ChoTuCham, @tqChoDk AS ChoDangKy,
                       (SELECT COUNT(*) FROM dbo.CL_SAISOT s WHERE s.DuAnId = @DuAnId AND s.TrangThai = 0) AS SaiSot,
                       JSON_QUERY(ISNULL((SELECT DISTINCT n.ToId AS Id, ISNULL(n.TenTo, N'Chưa phân tổ') AS Ten FROM @tqNguoi n WHERE @tqTo IS NULL FOR JSON PATH), N'[]')) AS Tos,
                       JSON_QUERY(ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa AS Ten, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS Tu, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS Den
                                          FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau FOR JSON PATH), N'[]')) AS Cas,
                       JSON_QUERY(ISNULL((SELECT CAST(Id AS VARCHAR(36)) AS Id, HoTen, ToId, TenTo, TT, CAST(ISNULL(Muon, 0) AS INT) AS Muon, OT,
                                                 CONVERT(VARCHAR(5), GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), GioRa, 108) AS GioRa, Gio, KL, DinhMuc,
                                                 CAST(GhiNhan AS INT) AS GhiNhan, CAST(ISNULL(ChoDuyet, 0) AS INT) AS ChoDuyet
                                          FROM @tqNguoi ORDER BY TenTo, HoTen FOR JSON PATH), N'[]')) AS Ds,
                       -- dòng sự kiện: lượt chấm (vào / ra / bị chặn) + tự khai sản lượng, mới nhất trước
                       JSON_QUERY(ISNULL((SELECT TOP 15 x.Luc, x.HoTen, x.Loai, x.ChiTiet, x.CoAnh, x.Lat, x.Lon, x.Canh FROM (
                            SELECT CONVERT(VARCHAR(19), l.ThoiGian, 120) AS Luc, COALESCE(t.HoTen, k.HoTen, N'(không rõ)') AS HoTen,
                                   CASE WHEN l.KetQua <> 'OK' THEN 'CHAN' ELSE ISNULL(l.Loai, 'KHAC') END AS Loai,
                                   LEFT(ISNULL(l.LyDo, N''), 160) AS ChiTiet, CASE WHEN l.CoAnh = 1 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh,
                                   l.LAT AS Lat, l.LON AS Lon, CASE WHEN l.KetQua <> 'OK' OR l.NgoaiPhamVi = 1 THEN 1 ELSE 0 END AS Canh
                            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                            WHERE l.DuAnId = @DuAnId AND l.Ngay = @tqNg AND (l.NhanSuId IS NOT NULL OR l.DangKyId IS NOT NULL)
                            UNION ALL
                            SELECT CONVERT(VARCHAR(19), tk.NgayTao, 120), COALESCE(t.HoTen, k.HoTen, N'(không rõ)'), 'SL',
                                   LEFT(ISNULL(cv.TenGoi, N'Việc') + N': ' + ISNULL(CONVERT(NVARCHAR(30), tk.KLuong), N'') + ISNULL(N' · ' + CONVERT(NVARCHAR(30), tk.TGian) + N' giờ', N''), 160), 0, NULL, NULL, 0
                            FROM dbo.CL_CHAMNHANH_TUKHAI tk JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = tk.NgayId
                            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = g.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = g.DangKyId LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = tk.CongViecId
                            WHERE g.DuAnId = @DuAnId AND g.Ngay = @tqNg AND ISNULL(tk.TuDong, 0) = 0 AND (ISNULL(tk.KLuong, 0) > 0 OR ISNULL(tk.TGian, 0) > 0)) x
                          ORDER BY x.Luc DESC FOR JSON PATH), N'[]')) AS SuKien,
                       -- việc cần xử lý theo ưu tiên: 1 sai lệch (GPS bị chặn / ngoài bán kính, sản lượng vượt 150% định mức, sai sót chấm công ↔ chi phí) → 2 chờ duyệt
                       JSON_QUERY(ISNULL((SELECT TOP 40 y.UuTien, y.Loai, y.HoTen, y.MoTa, y.Luc FROM (
                            SELECT 1 AS UuTien, 'GPS' AS Loai, COALESCE(t.HoTen, k.HoTen, N'(không rõ)') AS HoTen,
                                   LEFT(CASE WHEN l.KetQua <> 'OK' THEN N'Bị chặn: ' + ISNULL(l.LyDo, N'') ELSE N'Chấm ngoài bán kính công trường' END
                                        + ISNULL(N' · cách ' + CONVERT(NVARCHAR(20), l.KhoangCachM) + N' m', N''), 200) AS MoTa, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS Luc
                            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                            WHERE l.DuAnId = @DuAnId AND l.Ngay = @tqNg AND l.CachCham <> 'HO' AND (l.KetQua <> 'OK' OR l.NgoaiPhamVi = 1) AND (l.NhanSuId IS NOT NULL OR l.DangKyId IS NOT NULL)
                            UNION ALL
                            SELECT 1, 'VUOTDM', n.HoTen, N'Sản lượng ' + CONVERT(NVARCHAR(30), CAST(n.KL AS DECIMAL(18, 2))) + N' — gấp ' + CONVERT(NVARCHAR(10), CAST(n.KL / n.DinhMuc * 100 AS INT)) + N'% định mức ngày', NULL
                            FROM @tqNguoi n WHERE ISNULL(n.DinhMuc, 0) > 0 AND n.KL > n.DinhMuc * 1.5
                            UNION ALL
                            SELECT 1, 'SAISOT', NULL, LEFT(s.MoTa, 200), CONVERT(VARCHAR(16), s.LucPhatHien, 120) FROM dbo.CL_SAISOT s WHERE s.DuAnId = @DuAnId AND s.TrangThai = 0
                            UNION ALL
                            SELECT 2, 'TUCHAM', N'', CONVERT(NVARCHAR(10), @tqChoTk) + N' ngày công tự chấm / tự khai chờ kiểm tra', NULL WHERE @tqChoTk > 0
                            UNION ALL
                            SELECT 2, 'DANGKY', N'', CONVERT(NVARCHAR(10), @tqChoDk) + N' người lao động mới đăng ký chờ xác nhận', NULL WHERE @tqChoDk > 0) y
                          ORDER BY y.UuTien, y.Luc DESC FOR JSON PATH), N'[]')) AS NgoaiLe
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-quyen'
    BEGIN
        SELECT (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, @Q AS Quyen, @CN AS ChucNang FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END;

    IF @iLenh = 'dact-vitri'
    BEGIN
        IF (@Q & 2) = 0 THROW 51904, N'Bạn chỉ có quyền xem dự án này — không sửa được vị trí công trường.', 1;
        DECLARE @Lat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@iJson, '$.Lat')), @Lon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@iJson, '$.Lon')),
                @BK INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@iJson, '$.BanKinhM')), 300),
                @DiaChi NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.DiaChi'), 500))), N'');
        IF @Lat IS NULL OR @Lon IS NULL OR @Lat NOT BETWEEN -90 AND 90 OR @Lon NOT BETWEEN -180 AND 180 THROW 51905, N'Toạ độ không hợp lệ.', 1;
        IF @BK < 50 SET @BK = 50; IF @BK > 5000 SET @BK = 5000;
        INSERT dbo.HT_VITRI_MACDINH_LS (Loai, RefId, LatCu, LonCu, BanKinhCu, DiaChiCu, LatMoi, LonMoi, BanKinhMoi, DiaChiMoi, Nguoi)
        SELECT 'DUAN', @DuAnId, v.LAT, v.LON, v.BanKinhM, v.DiaChi, @Lat, @Lon, @BK, @DiaChi, LEFT(@u, 256)
        FROM (SELECT 1 AS k) z LEFT JOIN dbo.HT_VITRI_MACDINH v ON v.Loai = 'DUAN' AND v.RefId = @DuAnId;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BK, DiaChi = ISNULL(@DiaChi, DiaChi), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, DiaChi, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @DiaChi, @Lat, @Lon, @BK, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BK AS BanKinhM, @DiaChi AS DiaChi,
                       JSON_QUERY(ISNULL((SELECT TOP 10 l.LatCu, l.LonCu, l.BanKinhCu, l.DiaChiCu, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                                          FROM dbo.HT_VITRI_MACDINH_LS l WHERE l.Loai = 'DUAN' AND l.RefId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-tdhd'
    BEGIN
        SELECT (SELECT @Q AS Quyen, d.TienDo, CONVERT(VARCHAR(10), d.ThoiGianBatDau, 23) AS BatDau, CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 23) AS KetThuc,
                       d.KhoKhanVuongMac,
            JSON_QUERY(ISNULL((
                SELECT TOP 20 CAST(b.Id AS VARCHAR(36)) AS Id, ISNULL(b.Loai, 'TUAN') AS Loai, CONVERT(VARCHAR(10), b.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), b.DenNgay, 23) AS DenNgay,
                       b.TienDo, b.DanhGia, b.NoiDung, b.KhoKhan, b.KeHoachTiep, b.TrangThai, CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                       ISNULL(LTRIM(RTRIM(ISNULL(n.HoLot, N'') + N' ' + ISNULL(n.Ten, N''))), b.NguoiTao) AS NguoiBaoCao,
                       CONVERT(VARCHAR(16), b.NgayXem, 120) AS NgayXem, b.NguoiXem
                FROM dbo.DUAN_BAOCAO_TIENDO b LEFT JOIN dbo.TAIKHOAN n ON n.UserName = b.NguoiTao AND ISNULL(n.IsDeleted, 0) = 0
                WHERE b.DuAnId = @DuAnId AND b.IsDeleted = 0 AND (b.TrangThai = 1 OR b.NguoiTao = @u)
                ORDER BY b.NgayTao DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS BaoCao,
            JSON_QUERY(ISNULL((
                SELECT TOP 10 l.TienDoCu, l.TienDoMoi, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                FROM dbo.DUAN_QUANLYDUAN_TIENDO_LS l WHERE l.DuAnId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSuTienDo,
            JSON_QUERY(ISNULL((
                SELECT CAST(h.Id AS VARCHAR(36)) AS Id, h.SoHopDong, h.TenHopDong, h.NhaThau, h.GiaTriHopDong, CONVERT(VARCHAR(10), h.NgayKy, 23) AS NgayKy,
                       CONVERT(VARCHAR(10), h.HieuLuc_TuNgay, 23) AS HieuLucTu, CONVERT(VARCHAR(10), h.HieuLuc_DenNgay, 23) AS HieuLucDen, h.TrangThai, h.GhiChu
                FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @DuAnId AND ISNULL(h.IsDeleted, 0) = 0
                ORDER BY h.NgayKy DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS HopDong
            FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-bctd'
    BEGIN
        IF (@Q & 2) = 0 THROW 51906, N'Bạn chỉ có quyền xem dự án này — chưa báo cáo tiến độ được.', 1;
        DECLARE @TD FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@iJson, '$.TienDo'));
        IF @TD IS NOT NULL AND (@TD < 0 OR @TD > 100) THROW 51907, N'Tiến độ phải từ 0 đến 100%.', 1;
        DECLARE @bc NVARCHAR(MAX) = (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, CONVERT(VARCHAR(10), @HomNay, 23) AS TuNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS DenNgay,
                                            @TD AS TienDo, 'NGAY' AS Loai, NULLIF(UPPER(JSON_VALUE(@iJson, '$.DanhGia')), '') AS DanhGia, 1 AS TrangThai,
                                            JSON_VALUE(@iJson, '$.NoiDung') AS NoiDung, JSON_VALUE(@iJson, '$.KhoKhan') AS KhoKhan, JSON_VALUE(@iJson, '$.KeHoachTiep') AS KeHoachTiep
                                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @kq TABLE (Id VARCHAR(36));
        INSERT @kq EXEC dbo.sp_DUAN_BaoCaoTienDo @u, 'LUU', @bc;
        DECLARE @BcId UNIQUEIDENTIFIER = (SELECT TOP 1 TRY_CONVERT(UNIQUEIDENTIFIER, Id) FROM @kq);
        IF @TD IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(TienDo, -1) <> @TD)
        BEGIN
            INSERT dbo.DUAN_QUANLYDUAN_TIENDO_LS (DuAnId, TienDoCu, TienDoMoi, BaoCaoId, Nguoi) SELECT @DuAnId, TienDo, @TD, @BcId, LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
            UPDATE dbo.DUAN_QUANLYDUAN SET TienDo = @TD, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @DuAnId;
        END
        SELECT (SELECT CAST(@BcId AS VARCHAR(36)) AS Id, @TD AS TienDo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    IF @iLenh = 'dact-ms'
    BEGIN
        DECLARE @Toi UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        SELECT (SELECT @Q AS Quyen,
            JSON_QUERY(ISNULL((
                SELECT TOP 200 CAST(m.Id AS VARCHAR(36)) AS Id, m.SoDeXuat, CONVERT(VARCHAR(10), m.NgayDeXuat, 23) AS NgayDeXuat, m.TieuDe, m.TongTien, m.TrangThaiId, m.DoUuTien,
                       CONVERT(VARCHAR(10), m.NgayCanHang, 23) AS NgayCanHang, LTRIM(ISNULL(n.HoLot, N'') + N' ' + ISNULL(n.Ten, N'')) AS NguoiDeNghi,
                       CAST(CASE WHEN m.NguoiDeNghiId = @Toi THEN 1 ELSE 0 END AS BIT) AS CuaToi,
                       (SELECT COUNT(*) FROM dbo.DM_DEXUATMUAHANG_CHITIET ct WHERE ct.DeXuatId = m.Id AND ct.IsDeleted = 0) AS SoDong
                FROM dbo.DM_DEXUATMUAHANG m LEFT JOIN dbo.TAIKHOAN n ON n.Id = m.NguoiDeNghiId
                WHERE m.DuAnId = @DuAnId AND m.IsDeleted = 0 ORDER BY m.NgayDeXuat DESC, m.SoDeXuat DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DeXuat,
            JSON_QUERY(ISNULL((
                SELECT TOP 300 CAST(p.Id AS VARCHAR(36)) AS Id, md.NhomThietBi, md.TenThietBi, md.SoSerial, p.SoLuong, CONVERT(VARCHAR(10), p.NgayGiao, 23) AS NgayGiao,
                       ISNULL(t.HoTen, p.NguoiNhanTen) AS NguoiNhan, p.DiemThiCong, CONVERT(VARCHAR(10), p.NgayThuHoi, 23) AS NgayThuHoi
                FROM dbo.TS_MUA_PHANBO p JOIN dbo.TS_MUA_DONG md ON md.Id = p.MuaId AND ISNULL(md.IsDeleted, 0) = 0
                LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = p.NguoiNhanId
                WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0
                ORDER BY CASE WHEN p.NgayThuHoi IS NULL THEN 0 ELSE 1 END, p.NgayGiao DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS ThietBi
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;

    /* chấm công sản lượng trong kỳ (một nguồn cho người lao động / theo thời gian) */
    SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE) AS Ngay, v.CongViecId,
           ISNULL(v.TGian, 0) AS Gio, ISNULL(v.OT_TGian, 0) AS GioOT, ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) AS KL, ISNULL(v.ThanhTien, 0) AS Tien
    INTO #cc
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den);

    IF @iLenh = 'dact-nld'
    BEGIN
        CREATE TABLE #ns (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, VaiTro NVARCHAR(50) NULL, TrongDuAn BIT);
        INSERT #ns SELECT n.NhanSuId, MAX(CAST(n.VaiTro AS NVARCHAR(50))), 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) n WHERE n.NhanSuId IS NOT NULL GROUP BY n.NhanSuId;
        INSERT #ns SELECT DISTINCT c.NhanSuId, NULL, 0 FROM #cc c WHERE c.NhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #ns s WHERE s.NhanSuId = c.NhanSuId);
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, @Q AS Quyen,
            JSON_QUERY(ISNULL((
                SELECT CAST(s.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.MaNhanSu AS Ma, t.HoTen, s.VaiTro, s.TrongDuAn,
                       t.CCCD, t.SoDienThoai AS SDT,
                       CAST(CASE WHEN NULLIF(LTRIM(RTRIM(ISNULL(t.CCCD, N''))), N'') IS NULL THEN 1 ELSE 0 END AS BIT) AS ThieuCCCD,
                       CAST(CASE WHEN NULLIF(LTRIM(RTRIM(ISNULL(t.SoDienThoai, N''))), N'') IS NULL THEN 1 ELSE 0 END AS BIT) AS ThieuSDT,
                       (SELECT TOP 1 dd.TrangThai FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = s.NhanSuId AND dd.Ngay = @HomNay) AS DiemDanhHomNay,
                       (SELECT TOP 1 CONVERT(VARCHAR(5), l.ThoiGian, 108) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = s.NhanSuId AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO' ORDER BY l.ThoiGian) AS VaoHomNay,
                       (SELECT TOP 1 CONVERT(VARCHAR(5), l.ThoiGian, 108) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.NhanSuId = s.NhanSuId AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'RA' ORDER BY l.ThoiGian DESC) AS RaHomNay,
                       k.SoNgay, k.Gio, k.GioOT, k.KL, k.Tien, CONVERT(VARCHAR(10), k.NgayCuoi, 23) AS NgayCuoi,
                       (SELECT SUM(ISNULL(h.ThucNhan, h.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA h
                         WHERE h.DuAnId = @DuAnId AND h.NhanSuId = s.NhanSuId AND ISNULL(h.IsDeleted, 0) = 0
                           AND DATEFROMPARTS(h.Nam, h.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@Tu), MONTH(@Tu), 1) AND @Den) AS DaChiTra
                FROM #ns s
                JOIN dbo.THONGTINNHANSU t ON t.Id = s.NhanSuId
                OUTER APPLY (SELECT COUNT(DISTINCT c.Ngay) AS SoNgay, SUM(c.Gio) AS Gio, SUM(c.GioOT) AS GioOT, SUM(c.KL) AS KL, SUM(c.Tien) AS Tien, MAX(c.Ngay) AS NgayCuoi
                             FROM #cc c WHERE c.NhanSuId = s.NhanSuId) k
                ORDER BY s.TrongDuAn DESC, ISNULL(k.Tien, 0) DESC, t.HoTen
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS NguoiLaoDong,
            JSON_QUERY(ISNULL((
                SELECT CAST(k.Id AS VARCHAR(36)) AS DangKyId, k.HoTen, k.SDT, k.CCCD, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayDangKy,
                       CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId
                FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0 ORDER BY k.NgayTao DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS DangKyCho
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'dact-sl'
    BEGIN
        DECLARE @Nhom VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@iJson, '$.Nhom'), 'ngay'));
        IF @Nhom NOT IN ('ngay', 'tuan', 'thang') SET @Nhom = 'ngay';
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS TuNgay, CONVERT(VARCHAR(10), @Den, 23) AS DenNgay, @Nhom AS Nhom, @Q AS Quyen,
            (SELECT COUNT(DISTINCT NhanSuId) FROM #cc) AS SoNguoi, (SELECT COUNT(DISTINCT Ngay) FROM #cc) AS SoNgay,
            (SELECT SUM(Gio) FROM #cc) AS Gio, (SELECT SUM(GioOT) FROM #cc) AS GioOT, (SELECT SUM(KL) FROM #cc) AS KL, (SELECT SUM(Tien) FROM #cc) AS Tien,
            JSON_QUERY(ISNULL((
                SELECT CONVERT(VARCHAR(10), p.Ky, 23) AS Ky, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, COUNT(DISTINCT c.Ngay) AS SoNgay,
                       SUM(c.Gio) AS Gio, SUM(c.GioOT) AS GioOT, SUM(c.KL) AS KL, SUM(c.Tien) AS Tien
                FROM #cc c
                CROSS APPLY (SELECT CASE @Nhom WHEN 'thang' THEN DATEFROMPARTS(YEAR(c.Ngay), MONTH(c.Ngay), 1)
                                               WHEN 'tuan' THEN DATEADD(DAY, -((DATEDIFF(DAY, '19000101', c.Ngay)) % 7), c.Ngay)   -- thứ Hai đầu tuần
                                               ELSE c.Ngay END AS Ky) p
                GROUP BY p.Ky ORDER BY p.Ky DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS ThoiGian,
            JSON_QUERY(ISNULL((
                SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, ISNULL(cv.TenGoi, N'(chưa gắn công việc)') AS CongViec, cv.DinhMuc AS DVT,
                       COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(c.Gio) AS Gio, SUM(c.KL) AS KL, SUM(c.Tien) AS Tien
                FROM #cc c LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = c.CongViecId
                GROUP BY c.CongViecId, cv.TenGoi, cv.DinhMuc ORDER BY SUM(c.Tien) DESC
                FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS CongViec
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* 07/12 — THÊM NGƯỜI LAO ĐỘNG vào dự án (chủ dự án: «Người quản lý có thể bổ sung cập nhật người lao động nếu trong ThongTinNhanSu không có» —
       «thiết kế đơn giản»): chỉ Họ tên + SĐT + CCCD (bắt buộc như mọi lần thêm mới).
       - CCCD đã có hồ sơ → chỉ đưa người đó vào nhân lực dự án (NHANSUCHINHLY), không sửa hồ sơ.
       - Chưa có → tạo hồ sơ GIỐNG HỆT lúc duyệt đăng ký QR (sp_CL_CHAMNHANH 'dk-duyet'): MaNhanSu 'CTV-<CCCD>', thời vụ (9), tổ = tổ đông nhất của dự án.
       - SĐT đã thuộc người khác → chặn (tránh trùng hồ sơ). Người tạo ghi ở NguoiTao. Cần bit 2. */
    IF @iLenh = 'dact-themnld'
    BEGIN
        /* 10/12/2026 (chủ dự án): «thêm mới người lao động trực tiếp … chỉ cần tên: cccd / sđt / nơi ở là cho đăng ký; quản lý chấm công trở lên».
           Họ tên BẮT BUỘC; SĐT, CCCD, Nơi ở TUỲ CÓ (có thì kiểm dạng). Thứ tự gắn hồ sơ (chống trùng):
             1) CCCD trùng hồ sơ sẵn có → dùng hồ sơ đó;  2) không CCCD mà SĐT trùng đúng một hồ sơ → dùng hồ sơ đó;
             3) không CCCD/SĐT mà trong dự án đã có người cùng họ tên → báo đã có (không tạo trùng);  4) còn lại → tạo hồ sơ thời vụ
             (mã CTV-<CCCD>, không CCCD thì TV-<số kế tiếp>). Có CCCD mà SĐT thuộc hồ sơ khác → chặn như cũ.
           Hồ sơ sẵn có đang trống SĐT / nơi ở thì điền vào (không ghi đè số đã có). Quyền: @Q & 2 (QL chấm công dự án / chủ trì / ceo). */
        IF (@Q & 2) = 0 THROW 51908, N'Bạn chỉ có quyền xem dự án này — chưa thêm được người lao động.', 1;
        DECLARE @HtN NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@iJson, '$.HoTen'), 200)),
                @SdN VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@iJson, '$.SDT')),
                @CcN VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@iJson, '$.CCCD')),
                @NoN NVARCHAR(500) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.NoiO'), 500))), N'');
        IF LEN(ISNULL(@HtN, N'')) < 4 OR CHARINDEX(N' ', @HtN) = 0 THROW 51909, N'Nhập đầy đủ họ và tên.', 1;
        IF @SdN IS NOT NULL AND LEN(@SdN) NOT BETWEEN 10 AND 11 THROW 51910, N'Số điện thoại không hợp lệ (10–11 số).', 1;
        IF @CcN IS NOT NULL AND LEN(@CcN) NOT IN (9, 12) THROW 51911, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
        DECLARE @NsN UNIQUEIDENTIFIER, @Moi BIT = 0, @DaCo BIT = 0, @TenCu NVARCHAR(200);
        IF @CcN IS NOT NULL
            SELECT TOP 1 @NsN = Id, @TenCu = HoTen FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcN ORDER BY NgayTao;
        IF @NsN IS NULL AND @SdN IS NOT NULL
        BEGIN
            DECLARE @SoTrung INT, @NsSd UNIQUEIDENTIFIER, @CcSd VARCHAR(20);
            SELECT @SoTrung = COUNT(*), @NsSd = MIN(CAST(Id AS VARCHAR(36))), @TenCu = MIN(HoTen), @CcSd = MIN(dbo.fn_CL_CHAMNHANH_SoDT(CCCD))
              FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdN;
            IF @SoTrung > 0 AND (@CcN IS NOT NULL OR @SoTrung > 1)
            BEGIN
                DECLARE @mTrung NVARCHAR(400) = N'Số điện thoại này đã thuộc hồ sơ «' + ISNULL(@TenCu, N'') + N'»' + CASE WHEN @CcN IS NOT NULL THEN N' (CCCD khác)' ELSE N' và người khác' END + N'. Kiểm tra lại, hoặc sửa CCCD / SĐT của người đó.';
                THROW 51912, @mTrung, 1;
            END;
            IF @SoTrung = 1 SET @NsN = @NsSd;   -- không CCCD, SĐT khớp đúng một hồ sơ → dùng hồ sơ đó
            ELSE SET @TenCu = NULL;
        END;
        IF @NsN IS NULL AND @CcN IS NULL AND @SdN IS NULL
            SELECT TOP 1 @NsN = t.Id, @TenCu = t.HoTen FROM dbo.NHANSUCHINHLY n JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0
             WHERE n.DuAnId = @DuAnId AND ISNULL(n.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_ChuanTen(t.HoTen) = @HtN ORDER BY n.NgayTao;
        SET XACT_ABORT ON;
        BEGIN TRAN;
        IF @NsN IS NULL
        BEGIN
            DECLARE @ToN UNIQUEIDENTIFIER, @DvN UNIQUEIDENTIFIER, @MaN VARCHAR(50);
            SELECT TOP 1 @ToN = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
            SELECT @DvN = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
            SET @MaN = dbo.fn_HR_MaNhanSu_Moi(@HtN, 9, NULL);   -- 11/12/2026 mã theo quy cách NS04_<đuôi> (trước: 'CTV-' + CCCD / 'TV-' + số)
            SET @NsN = NEWID(); SET @Moi = 1;
            INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, NoiOHienTai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            VALUES (@NsN, @MaN, @HtN, @CcN, @SdN, @NoN, 9, @ToN, @DvN, GETDATE(), @u, GETDATE(), @u, 1, 0);
        END
        ELSE
            UPDATE dbo.THONGTINNHANSU
               SET SoDienThoai = CASE WHEN NULLIF(LTRIM(RTRIM(SoDienThoai)), '') IS NULL AND @SdN IS NOT NULL THEN @SdN ELSE SoDienThoai END,
                   NoiOHienTai = CASE WHEN NULLIF(LTRIM(RTRIM(NoiOHienTai)), N'') IS NULL AND @NoN IS NOT NULL THEN @NoN ELSE NoiOHienTai END,
                   NgaySua = GETDATE(), NguoiSua = @u
             WHERE Id = @NsN AND ((NULLIF(LTRIM(RTRIM(SoDienThoai)), '') IS NULL AND @SdN IS NOT NULL) OR (NULLIF(LTRIM(RTRIM(NoiOHienTai)), N'') IS NULL AND @NoN IS NOT NULL));
        IF EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsN AND ISNULL(IsDeleted, 0) = 0) SET @DaCo = 1;
        ELSE
        BEGIN
            DECLARE @ToDa UNIQUEIDENTIFIER;
            SELECT TOP 1 @ToDa = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
            INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToDa, @NsN, GETDATE(), @u, GETDATE(), @u, 0);
        END;
        COMMIT;
        SELECT (SELECT CAST(@NsN AS VARCHAR(36)) AS NhanSuId, ISNULL(CASE WHEN @Moi = 1 THEN @HtN END, @TenCu) AS HoTen, @Moi AS HoSoMoi, @DaCo AS DaTrongDuAn,
                       (SELECT MaNhanSu FROM dbo.THONGTINNHANSU WHERE Id = @NsN) AS MaNhanSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* 07/12 (bản 4) — SỬA GIỜ VÀO / RA cho người lao động ĐÃ CHẤM CÔNG (chủ dự án: «cho phép người quản lý chỉnh sửa giờ vào và ra cho người lao
       động khi họ đã chấm công»). Chỉ khi ngày đó đã có chấm công ở dự án (CL_CHAMNHANH_NGAY của dự án, hoặc dữ liệu chấm công + người thuộc
       nhân lực dự án). Ghi cả CL_CHAMNHANH_NGAY (màn chấm công đọc trước) và CHINHLY_DULIEUCHAMCONG; giờ cũ / mới + người sửa + lý do
       vào CL_CHAMCONG_GIO_LS. KHÔNG đổi giờ công / tiền (sửa ở «Sửa công»). Lý do bắt buộc. dact-gio = đọc giờ hiện tại + lịch sử (bit 1). */
    IF @iLenh IN ('dact-gio', 'dact-suagio')
    BEGIN
        DECLARE @NsG UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.NhanSuId')),
                @NgG DATE = TRY_CONVERT(DATE, JSON_VALUE(@iJson, '$.Ngay'));
        IF @NsG IS NULL OR @NgG IS NULL THROW 51913, N'Thiếu người lao động hoặc ngày.', 1;
        IF @NgG > CAST(GETDATE() AS DATE) THROW 51914, N'Không sửa giờ cho ngày chưa tới.', 1;
        DECLARE @NgayId UNIQUEIDENTIFIER, @VaoC DATETIME, @RaC DATETIME, @DlId UNIQUEIDENTIFIER, @VaoD DATETIME, @RaD DATETIME;
        SELECT TOP 1 @NgayId = Id, @VaoC = GioVao, @RaC = GioRa FROM dbo.CL_CHAMNHANH_NGAY
         WHERE DuAnId = @DuAnId AND NhanSuId = @NsG AND Ngay = @NgG AND DangKyId IS NULL ORDER BY NgayTao;
        SELECT TOP 1 @DlId = Id, @VaoD = GioVao, @RaD = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG
         WHERE NhanSuId = @NsG AND CAST(Ngay AS DATE) = @NgG AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
        /* 10/12: người đã được ĐIỂM DANH có mặt / nửa ngày (CL_CHAMNHANH_DIEMDANH — điểm danh bằng tài khoản chỉ ghi bảng công, không có dòng giờ)
           cũng sửa được giờ: lúc lưu tạo dòng Dữ liệu chấm công chỉnh lý (như sp_CL_CHAMNHANH_DuyetNgay). Không đổi giờ công / tiền. */
        DECLARE @DdCo BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.NhanSuId = @NsG AND d.Ngay = @NgG AND d.TrangThai IN ('CM', 'NN')) THEN 1 ELSE 0 END;
        IF @NgayId IS NULL AND @DdCo = 0 AND (@DlId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @NgG) n WHERE n.NhanSuId = @NsG))
            THROW 51915, N'Người này chưa chấm công ngày đó ở dự án — dùng Điểm danh · chấm hộ để chấm.', 1;
        IF @iLenh = 'dact-suagio'
        BEGIN
            IF (@Q & 2) = 0 THROW 51916, N'Bạn chỉ có quyền xem dự án này — không sửa được giờ vào / ra.', 1;
            DECLARE @sV VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GioVao'))), ''), @sR VARCHAR(8) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.GioRa'))), ''),
                    @LyG NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@iJson, '$.LyDo'), 300))), N'');
            DECLARE @tV TIME(0) = TRY_CONVERT(TIME(0), @sV), @tR TIME(0) = TRY_CONVERT(TIME(0), @sR);
            IF @tV IS NULL THROW 51917, N'Nhập giờ vào hợp lệ (giờ:phút).', 1;
            IF @sR IS NOT NULL AND @tR IS NULL THROW 51918, N'Giờ ra không hợp lệ.', 1;
            IF @tR IS NOT NULL AND @tR <= @tV THROW 51919, N'Giờ ra phải sau giờ vào.', 1;
            IF @LyG IS NULL THROW 51920, N'Nhập lý do sửa giờ.', 1;
            DECLARE @VaoM DATETIME = CAST(@NgG AS DATETIME) + CAST(@tV AS DATETIME), @RaM DATETIME = CASE WHEN @tR IS NOT NULL THEN CAST(@NgG AS DATETIME) + CAST(@tR AS DATETIME) END;
            SET XACT_ABORT ON;
            BEGIN TRAN;
            INSERT dbo.CL_CHAMCONG_GIO_LS (DuAnId, NhanSuId, Ngay, VaoCu, RaCu, VaoMoi, RaMoi, LyDo, Nguoi)
            VALUES (@DuAnId, @NsG, @NgG, COALESCE(@VaoC, @VaoD), COALESCE(@RaC, @RaD), @VaoM, @RaM, @LyG, LEFT(@u, 256));
            IF @NgayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_NGAY SET GioVao = @VaoM, GioRa = @RaM, NgaySua = GETDATE(),
                       CanhBao = LEFT(ISNULL(CanhBao + N' · ', N'') + N'sửa giờ bởi ' + @u + N': ' + @LyG, 400) WHERE Id = @NgayId;
            IF @DlId IS NOT NULL
                UPDATE dbo.CHINHLY_DULIEUCHAMCONG SET GioVao = @VaoM, GioRa = @RaM, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50) WHERE Id = @DlId;
            IF @NgayId IS NULL AND @DlId IS NULL AND @DdCo = 1   -- 10/12: chỉ có điểm danh → tạo dòng giờ vào / ra
                INSERT dbo.CHINHLY_DULIEUCHAMCONG (Id, NhanSuId, MaNhanSu, Ngay, GioVao, GioRa, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, CCCD)
                SELECT NEWID(), t.Id, COALESCE(NULLIF(t.MaNhanSu, N''), t.CCCD, LEFT(CAST(t.Id AS VARCHAR(36)), 8)), CAST(@NgG AS DATETIME), @VaoM, @RaM,
                       GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50), 0, t.CCCD
                FROM dbo.THONGTINNHANSU t WHERE t.Id = @NsG;
            COMMIT;
            SELECT @VaoC = @VaoM, @RaC = @RaM, @VaoD = @VaoM, @RaD = @RaM;
        END;
        SELECT (SELECT CAST(@NsG AS VARCHAR(36)) AS NhanSuId, CONVERT(VARCHAR(10), @NgG, 23) AS Ngay,
                       CONVERT(VARCHAR(5), COALESCE(@VaoC, @VaoD), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(@RaC, @RaD), 108) AS GioRa,
                       JSON_QUERY(ISNULL((SELECT TOP 20 CONVERT(VARCHAR(10), l.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), l.VaoCu, 108) AS VaoCu, CONVERT(VARCHAR(5), l.RaCu, 108) AS RaCu,
                                                 CONVERT(VARCHAR(5), l.VaoMoi, 108) AS VaoMoi, CONVERT(VARCHAR(5), l.RaMoi, 108) AS RaMoi, l.LyDo, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                                          FROM dbo.CL_CHAMCONG_GIO_LS l WHERE l.NhanSuId = @NsG AND l.DuAnId = @DuAnId ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* ---------- bản 5: chức năng mở thêm cho người quản lý chấm công (ceo / toàn quyền) ---------- */
    IF @iLenh IN ('dact-cn-ds', 'dact-cn-luu', 'dact-cn-nhom', 'dact-cn-theonhom')
    BEGIN
        IF (@Q & 8) = 0 THROW 51921, N'Chỉ ceo hoặc người quản lý toàn quyền mới mở thêm chức năng cho người quản lý chấm công.', 1;
        /* 07/12 Đợt 3: NHÓM MẶC ĐỊNH «Người quản lý chấm công dự án» — người chưa cấu hình riêng ở MỌI dự án theo nhóm này */
        DECLARE @CnSuaNhom BIT = CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1) THEN 1 ELSE 0 END;
        DECLARE @CnRong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000';   -- dòng lịch sử của nhóm (không gắn người)
        IF @iLenh = 'dact-cn-nhom'
        BEGIN
            IF @CnSuaNhom = 0 THROW 51923, N'Chỉ ceo / quản trị mới sửa nhóm chức năng mặc định (áp cho người quản lý chấm công mọi dự án).', 1;
            DECLARE @NhVao NVARCHAR(400) = N' ' + REPLACE(ISNULL(JSON_VALUE(@iJson, '$.ChucNang'), N''), N',', N' ') + N' ', @NhMoi NVARCHAR(400) = N',';
            SELECT @NhMoi = @NhMoi + m.Ma + N',' FROM (VALUES ('so'), ('pc'), ('bt'), ('tg'), ('tn'), ('cp'), ('ms'), ('td'), ('kh'), ('vt')) m(Ma)
            WHERE CHARINDEX(N' ' + m.Ma + N' ', @NhVao) > 0;
            IF @NhMoi = N',' SET @NhMoi = N'';
            DECLARE @NhCu NVARCHAR(400) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DACT_CHUCNANG_MACDINH');
            IF ISNULL(@NhCu, N'') <> @NhMoi
            BEGIN
                BEGIN TRAN;
                IF @NhCu IS NULL INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua) VALUES ('DACT_CHUCNANG_MACDINH', @NhMoi, N'Nhóm chức năng mặc định người quản lý chấm công dự án (Dự án của tôi)', @u, GETDATE());
                ELSE UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = @NhMoi, NguoiSua = @u, NgaySua = GETDATE() WHERE Khoa = 'DACT_CHUCNANG_MACDINH';
                INSERT dbo.CL_DACT_CHUCNANG_LS (QuanLyId, DuAnId, Cu, Moi, Nguoi) VALUES (@CnRong, NULL, @NhCu, @NhMoi, @u);
                COMMIT;
            END;
        END;
        IF @iLenh = 'dact-cn-theonhom'   -- bỏ cấu hình riêng → người này theo lại nhóm mặc định
        BEGIN
            DECLARE @QlN UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.QuanLyId'));
            IF @QlN IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @QlN AND TrangThai = 1 AND (DuAnId = @DuAnId OR DuAnId IS NULL))
                THROW 51922, N'Không thấy người quản lý này ở dự án.', 1;
            DECLARE @CnCuN NVARCHAR(400) = (SELECT ChucNang FROM dbo.CL_DACT_CHUCNANG WHERE QuanLyId = @QlN);
            IF @CnCuN IS NOT NULL
            BEGIN
                BEGIN TRAN;
                DELETE dbo.CL_DACT_CHUCNANG WHERE QuanLyId = @QlN;
                INSERT dbo.CL_DACT_CHUCNANG_LS (QuanLyId, DuAnId, Cu, Moi, Nguoi) VALUES (@QlN, @DuAnId, @CnCuN, N'(theo nhóm)', @u);
                COMMIT;
            END;
        END;
        IF @iLenh = 'dact-cn-luu'
        BEGIN
            DECLARE @QlId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@iJson, '$.QuanLyId'));
            IF @QlId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @QlId AND TrangThai = 1 AND (DuAnId = @DuAnId OR DuAnId IS NULL))
                THROW 51922, N'Không thấy người quản lý này ở dự án.', 1;
            DECLARE @CnVao NVARCHAR(400) = N' ' + REPLACE(ISNULL(JSON_VALUE(@iJson, '$.ChucNang'), N''), N',', N' ') + N' ', @CnMoi NVARCHAR(400) = N',';
            SELECT @CnMoi = @CnMoi + m.Ma + N',' FROM (VALUES ('so'), ('pc'), ('bt'), ('tg'), ('tn'), ('cp'), ('ms'), ('td'), ('kh'), ('vt')) m(Ma)
            WHERE CHARINDEX(N' ' + m.Ma + N' ', @CnVao) > 0;
            IF @CnMoi = N',' SET @CnMoi = N'';
            DECLARE @CnCu NVARCHAR(400) = (SELECT ChucNang FROM dbo.CL_DACT_CHUCNANG WHERE QuanLyId = @QlId);
            IF ISNULL(@CnCu, N'') <> @CnMoi
            BEGIN
                BEGIN TRAN;
                IF @CnCu IS NULL INSERT dbo.CL_DACT_CHUCNANG (QuanLyId, ChucNang, NgaySua, NguoiSua) VALUES (@QlId, @CnMoi, GETDATE(), @u);
                ELSE UPDATE dbo.CL_DACT_CHUCNANG SET ChucNang = @CnMoi, NgaySua = GETDATE(), NguoiSua = @u WHERE QuanLyId = @QlId;
                INSERT dbo.CL_DACT_CHUCNANG_LS (QuanLyId, DuAnId, Cu, Moi, Nguoi) VALUES (@QlId, @DuAnId, @CnCu, @CnMoi, @u);
                COMMIT;
            END;
        END;
        DECLARE @CnMd NVARCHAR(400) = ISNULL((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DACT_CHUCNANG_MACDINH'), N'');
        SELECT (SELECT CAST(@DuAnId AS VARCHAR(36)) AS DuAnId, @CnMd AS NhomMacDinh, @CnSuaNhom AS SuaNhom,
                       (SELECT TOP 1 CONVERT(VARCHAR(16), NgaySua, 120) FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DACT_CHUCNANG_MACDINH') AS NhomNgaySua,
                       (SELECT TOP 1 NguoiSua FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'DACT_CHUCNANG_MACDINH') AS NhomNguoiSua,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(q.Id AS VARCHAR(36)) AS QuanLyId, t.HoTen, CAST(CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END AS BIT) AS TatCaDuAn,
                                  q.Quyen, ISNULL(q.Cap, 0) AS Cap, tk.UserName AS TaiKhoan, ISNULL(c.ChucNang, @CnMd) AS ChucNang,
                                  CAST(CASE WHEN c.QuanLyId IS NULL THEN 1 ELSE 0 END AS BIT) AS TheoNhom,
                                  CONVERT(VARCHAR(16), c.NgaySua, 120) AS NgaySua, c.NguoiSua
                           FROM dbo.CL_CHAMNHANH_QUANLY q
                           JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                           LEFT JOIN dbo.CL_DACT_CHUCNANG c ON c.QuanLyId = q.Id
                           OUTER APPLY (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) tk
                           WHERE q.TrangThai = 1 AND (q.DuAnId = @DuAnId OR q.DuAnId IS NULL)
                             AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                           ORDER BY CASE WHEN q.DuAnId IS NULL THEN 1 ELSE 0 END, t.HoTen
                           FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS NguoiQuanLy,
                       JSON_QUERY(ISNULL((
                           SELECT TOP 15 CAST(l.QuanLyId AS VARCHAR(36)) AS QuanLyId, CASE WHEN l.QuanLyId = @CnRong THEN N'Nhóm mặc định' ELSE t.HoTen END AS HoTen, l.Cu, l.Moi, l.Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian
                           FROM dbo.CL_DACT_CHUCNANG_LS l LEFT JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.Id = l.QuanLyId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                           WHERE l.DuAnId = @DuAnId OR l.QuanLyId = @CnRong ORDER BY l.Id DESC FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) AS LichSu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 51900, N'Lệnh không hợp lệ.', 1;
END
GO

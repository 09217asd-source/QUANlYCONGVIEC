/* =====================================================================================================================
   14/12/2026 — TÓM TẮT TỪNG NGƯỜI: điểm danh + sản lượng (hồ sơ hiệu suất cá nhân, «theo hướng công ty lớn»)
   Chủ dự án: «tóm tắt kết quả sản lượng, điểm danh của từng người» → «Cả hai nơi» (người quản lý + chính người lao động)
   → «mở trực tiếp trên Điểm danh hôm nay» → «tích hợp và theo hướng công ty lớn».
   Thiết kế: MỘT thủ tục, MỘT khung xem (sb-tomtat-nguoi.js) mở từ mọi nơi có tên người — Điểm danh hôm nay, «Hôm nay của bạn»,
   … — cùng số với Bảng công / Bảng tiền công (CHAMCONGNHANSUCHINHLY(_CONGVIEC) + CHAMCONG). Chỉ ĐỌC, không ghi gì.
     · ttn-xem {NhanSuId | TkId, Kieu: tuan|thang|7ngay, Ngay}: kỳ + so kỳ trước, theo ngày, theo dự án, theo công việc (khối lượng /
       giờ / năng suất / tạm tính), cảnh báo (chỉ nhắc, không chặn — chấm mà không có sản lượng, trên 12 giờ/ngày, thiếu giờ ra,
       năng suất cao bất thường so với tổ), lời khen.
     · ttn-ds {Kieu}: danh sách người lao động trong phạm vi người gọi (dự án có quyền xem chấm công) — cho «Hôm nay của bạn».
   Quyền: chính mình · ceo đơn vị · quản trị toàn quyền → đủ; người quản lý / chủ trì / có quyền chấm công dự án
          (fn_CL_CHAMNHANH_QuyenDs bit 1) → chỉ phần dự án mình có quyền; người xem được «Điểm danh hôm nay» → thêm giờ vào / ra công ty.
   Idempotent (CREATE OR ALTER). ĐÃ CHẠY: DEV 14/12 (thử PROD chỉ đọc bằng thủ tục tạm, 0,05–0,4 s) · PROD 14/12 ✓ (md5 khớp)
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CC_TomTatNguoi
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' THROW 52101, N'Vui lòng đăng nhập.', 1;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE N'{}' END;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @MeTk UNIQUEIDENTIFIER, @MeNs UNIQUEIDENTIFIER;
    SELECT TOP 1 @MeTk = Id, @MeNs = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1;
    IF @MeTk IS NULL THROW 52101, N'Vui lòng đăng nhập.', 1;

    -- kỳ: tuần (thứ Hai → Chủ nhật) · tháng · 7 ngày gần nhất (mặc định); kỳ trước cùng độ dài liền trước
    DECLARE @Kieu VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(@j, '$.Kieu'), ''), '7ngay');
    DECLARE @Moc DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @Moc > @HomNay SET @Moc = @HomNay;
    DECLARE @Tu DATE, @Den DATE, @TruocTu DATE, @TruocDen DATE;
    IF @Kieu = 'tuan'
    BEGIN
        SET @Tu = DATEADD(DAY, -((DATEPART(WEEKDAY, @Moc) + @@DATEFIRST - 2) % 7), @Moc);
        SET @Den = DATEADD(DAY, 6, @Tu); SET @TruocTu = DATEADD(DAY, -7, @Tu); SET @TruocDen = DATEADD(DAY, -1, @Tu);
    END
    ELSE IF @Kieu = 'thang'
    BEGIN
        SET @Tu = DATEFROMPARTS(YEAR(@Moc), MONTH(@Moc), 1); SET @Den = EOMONTH(@Moc);
        SET @TruocTu = DATEADD(MONTH, -1, @Tu); SET @TruocDen = EOMONTH(@TruocTu);
    END
    ELSE
    BEGIN
        SET @Kieu = '7ngay'; SET @Den = @Moc; SET @Tu = DATEADD(DAY, -6, @Moc); SET @TruocTu = DATEADD(DAY, -13, @Moc); SET @TruocDen = DATEADD(DAY, -7, @Moc);
    END
    IF @Den > @HomNay SET @Den = @HomNay;

    /* Quyền (Điểm danh hôm nay đã mở cho mọi tài khoản từ 13/12 → KHÔNG dùng nó để mở số tiền / sản lượng):
       @Toan  = ceo đơn vị · quản trị toàn quyền (sau đó: chính mình) → mọi dự án + chấm công công ty;
       @Da    = dự án có quyền xem chấm công dự án (fn_CL_CHAMNHANH_QuyenDs bit 1 — người quản lý chấm công / chủ trì / «mọi dự án») → chỉ phần dự án đó;
       @CtyXem = được xem «Điểm danh hôm nay» → thêm giờ vào / ra tại công ty (cùng thông tin bảng đó đã hiện). */
    DECLARE @Toan BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @CtyXem BIT = CASE WHEN @Toan = 1 OR dbo.fn_CC_DDHN_CoQuyen(@u) = 1 THEN 1 ELSE 0 END;
    DECLARE @Da TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);   -- dự án người gọi được xem chấm công
    IF @Toan = 0 INSERT @Da SELECT DuAnId FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u) WHERE Quyen & 1 = 1;

    /* ================= ttn-ds: người lao động trong phạm vi + có tôi không ================= */
    IF @iLenh = 'ttn-ds'
    BEGIN
        DECLARE @dsR TABLE (NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, KL FLOAT, Tien FLOAT);
        INSERT @dsR
        SELECT c.NhanSuId, c.DuAnId, CAST(c.NgayChamCong AS DATE),
               SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), SUM(ISNULL(v.ThanhTien, 0))
        FROM dbo.CHAMCONGNHANSUCHINHLY c
        LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den)
          AND (@Toan = 1 OR c.DuAnId IN (SELECT DuAnId FROM @Da))
        GROUP BY c.NhanSuId, c.DuAnId, CAST(c.NgayChamCong AS DATE);
        DECLARE @coToi BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.NhanSuId = @MeNs AND ISNULL(c.IsDeleted, 0) = 0
                                                 AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den)) THEN 1 ELSE 0 END;
        SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS Tu, CONVERT(VARCHAR(10), @Den, 23) AS Den, @coToi AS ToiCo, CAST(@MeNs AS VARCHAR(36)) AS ToiId,
                       (SELECT COUNT(DISTINCT NhanSuId) FROM @dsR) AS SoNguoi,
                       JSON_QUERY(ISNULL((SELECT TOP 60 CAST(r.NhanSuId AS VARCHAR(36)) AS Id, t.HoTen,
                                                 COUNT(DISTINCT r.Ngay) AS Ngay, ROUND(SUM(r.Gio), 1) AS Gio, ROUND(SUM(r.Tien), 0) AS Tien,
                                                 SUM(CASE WHEN r.Gio = 0 AND r.KL = 0 THEN 1 ELSE 0 END) AS NgayTrong,
                                                 STUFF((SELECT DISTINCT N', ' + ISNULL(d.MaDuAn, d.TenDuAn) FROM @dsR r2 JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = r2.DuAnId
                                                        WHERE r2.NhanSuId = r.NhanSuId FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS DuAn
                                          FROM @dsR r JOIN dbo.THONGTINNHANSU t ON t.Id = r.NhanSuId
                                          GROUP BY r.NhanSuId, t.HoTen
                                          ORDER BY SUM(CASE WHEN r.Gio = 0 AND r.KL = 0 THEN 1 ELSE 0 END) DESC, COUNT(DISTINCT r.Ngay) DESC, t.HoTen FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh <> 'ttn-xem' THROW 52100, N'Lệnh không hợp lệ.', 1;

    /* ================= ttn-xem ================= */
    DECLARE @ns UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
    DECLARE @tkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TkId'));
    IF @ns IS NULL AND @tkId IS NOT NULL SELECT @ns = NhanSuId FROM dbo.TAIKHOAN WHERE Id = @tkId;
    IF @ns IS NULL SET @ns = @MeNs;   -- không truyền = chính mình
    IF @ns IS NULL THROW 52102, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
    IF @tkId IS NULL SELECT TOP 1 @tkId = Id FROM dbo.TAIKHOAN WHERE NhanSuId = @ns AND ISNULL(IsDeleted, 0) = 0 ORDER BY ISNULL(IsActived, 1) DESC;
    IF @ns = @MeNs SELECT @Toan = 1, @CtyXem = 1;
    IF @Toan = 0 AND @CtyXem = 0 AND NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = @ns AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IN (SELECT DuAnId FROM @Da))
                 AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.NhanSuId = @ns AND ISNULL(c.IsDeleted, 0) = 0 AND c.DuAnId IN (SELECT DuAnId FROM @Da))
        THROW 52103, N'Bạn không có quyền xem tóm tắt của người này.', 1;

    -- dòng chấm công dự án (kỳ + kỳ trước) theo người × dự án × ngày × công việc
    DECLARE @r TABLE (DuAnId UNIQUEIDENTIFIER, Ngay DATE, CongViecId UNIQUEIDENTIFIER, Gio FLOAT, GioOT FLOAT, KL FLOAT, KLOT FLOAT, Tien FLOAT, DonVi NVARCHAR(100), Truoc BIT);
    INSERT @r
    SELECT c.DuAnId, CAST(c.NgayChamCong AS DATE), v.CongViecId, ISNULL(v.TGian, 0), ISNULL(v.OT_TGian, 0), ISNULL(v.KLuong, 0), ISNULL(v.OT_KLuong, 0), ISNULL(v.ThanhTien, 0),
           NULLIF(LTRIM(RTRIM(v.DinhMuc)), N''), CASE WHEN c.NgayChamCong < @Tu THEN 1 ELSE 0 END
    FROM dbo.CHAMCONGNHANSUCHINHLY c
    LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE c.NhanSuId = @ns AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @TruocTu AND c.NgayChamCong < DATEADD(DAY, 1, @Den)
      AND (@Toan = 1 OR c.DuAnId IN (SELECT DuAnId FROM @Da));

    -- chấm công tại công ty (chỉ khi xem đủ)
    DECLARE @cty TABLE (Ngay DATE PRIMARY KEY, GioVao DATETIME, GioRa DATETIME);
    IF @CtyXem = 1 AND @tkId IS NOT NULL
        INSERT @cty SELECT CAST(NgayThang AS DATE), MIN(GioVao), MAX(GioRa) FROM dbo.CHAMCONG
        WHERE NhanVienId = @tkId AND ISNULL(IsDeleted, 0) = 0 AND NgayThang >= @Tu AND NgayThang < DATEADD(DAY, 1, @Den) AND GioVao IS NOT NULL
        GROUP BY CAST(NgayThang AS DATE);

    -- theo ngày
    DECLARE @ng TABLE (Ngay DATE PRIMARY KEY, Gio FLOAT, GioOT FLOAT, KL FLOAT, Tien FLOAT, SoDong INT, DuAn NVARCHAR(400), GioVao DATETIME, GioRa DATETIME, CanhBao NVARCHAR(400));
    INSERT @ng (Ngay, Gio, GioOT, KL, Tien, SoDong, DuAn, GioVao, GioRa)
    SELECT x.Ngay, ISNULL(SUM(r.Gio), 0), ISNULL(SUM(r.GioOT), 0), ISNULL(SUM(r.KL + r.KLOT), 0), ISNULL(SUM(r.Tien), 0), COUNT(r.Ngay),
           STUFF((SELECT DISTINCT N', ' + ISNULL(d.MaDuAn, d.TenDuAn) FROM @r r2 JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = r2.DuAnId WHERE r2.Ngay = x.Ngay FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N''),
           MAX(k.GioVao), MAX(k.GioRa)
    FROM (SELECT Ngay FROM @r WHERE Truoc = 0 UNION SELECT Ngay FROM @cty) x
    LEFT JOIN @r r ON r.Ngay = x.Ngay AND r.Truoc = 0
    LEFT JOIN @cty k ON k.Ngay = x.Ngay
    GROUP BY x.Ngay;
    UPDATE @ng SET CanhBao = NULLIF(CONCAT(
        CASE WHEN SoDong > 0 AND Gio + GioOT = 0 AND KL = 0 THEN N'Có chấm công dự án nhưng chưa có giờ / sản lượng. ' END,
        CASE WHEN Gio + GioOT > 12 THEN N'Trên 12 giờ trong ngày — kiểm lại có khai trùng không. ' END,
        CASE WHEN GioVao IS NOT NULL AND GioRa IS NULL AND Ngay < @HomNay THEN N'Chấm công công ty thiếu giờ ra. ' END), N'');

    -- năng suất so với tổ (cùng dự án + công việc + kỳ, người khác ≥ 2): cao gấp ≥ 2 lần → nhắc xem lại; thấp ≤ 0,5 lần → nhắc hỗ trợ
    DECLARE @to TABLE (DuAnId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, NsTo FLOAT, SoNguoi INT);
    INSERT @to
    SELECT c.DuAnId, v.CongViecId, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) / NULLIF(SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), 0), COUNT(DISTINCT c.NhanSuId)
    FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId <> @ns AND c.NgayChamCong >= @Tu AND c.NgayChamCong < DATEADD(DAY, 1, @Den)
      AND EXISTS (SELECT 1 FROM @r r WHERE r.Truoc = 0 AND r.DuAnId = c.DuAnId AND r.CongViecId = v.CongViecId)
    GROUP BY c.DuAnId, v.CongViecId HAVING COUNT(DISTINCT c.NhanSuId) >= 2 AND SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0;

    DECLARE @cv TABLE (DuAnId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, Ten NVARCHAR(400), DonVi NVARCHAR(100), Gio FLOAT, KL FLOAT, KLOT FLOAT, Tien FLOAT, KLTruoc FLOAT, Ns FLOAT, NsTo FLOAT);
    INSERT @cv
    SELECT r.DuAnId, r.CongViecId, ISNULL(dm.TenGoi, N'(chưa gắn công việc)'), MAX(r.DonVi),
           SUM(CASE WHEN r.Truoc = 0 THEN r.Gio + r.GioOT ELSE 0 END), SUM(CASE WHEN r.Truoc = 0 THEN r.KL ELSE 0 END), SUM(CASE WHEN r.Truoc = 0 THEN r.KLOT ELSE 0 END),
           SUM(CASE WHEN r.Truoc = 0 THEN r.Tien ELSE 0 END), SUM(CASE WHEN r.Truoc = 1 THEN r.KL + r.KLOT ELSE 0 END),
           SUM(CASE WHEN r.Truoc = 0 THEN r.KL + r.KLOT ELSE 0 END) / NULLIF(SUM(CASE WHEN r.Truoc = 0 THEN r.Gio + r.GioOT ELSE 0 END), 0), MAX(t.NsTo)
    FROM @r r LEFT JOIN dbo.DM_CONGVIEC dm ON dm.Id = r.CongViecId
    LEFT JOIN @to t ON t.DuAnId = r.DuAnId AND t.CongViecId = r.CongViecId
    WHERE r.CongViecId IS NOT NULL
    GROUP BY r.DuAnId, r.CongViecId, dm.TenGoi
    HAVING SUM(CASE WHEN r.Truoc = 0 THEN r.KL + r.KLOT + r.Gio + r.GioOT + r.Tien ELSE 0 END) > 0;

    DECLARE @NgayCoMat INT = (SELECT COUNT(*) FROM @ng), @NgayDuAn INT = (SELECT COUNT(*) FROM @ng WHERE SoDong > 0), @NgayCty INT = (SELECT COUNT(*) FROM @ng WHERE GioVao IS NOT NULL);
    DECLARE @NgayTruoc INT = (SELECT COUNT(DISTINCT Ngay) FROM @r WHERE Truoc = 1);
    DECLARE @Tien FLOAT = (SELECT ISNULL(SUM(Tien), 0) FROM @r WHERE Truoc = 0), @TienTruoc FLOAT = (SELECT ISNULL(SUM(Tien), 0) FROM @r WHERE Truoc = 1);
    DECLARE @Gio FLOAT = (SELECT ISNULL(SUM(Gio + GioOT), 0) FROM @r WHERE Truoc = 0), @GioOT FLOAT = (SELECT ISNULL(SUM(GioOT), 0) FROM @r WHERE Truoc = 0);
    DECLARE @SoCb INT = (SELECT COUNT(*) FROM @ng WHERE CanhBao IS NOT NULL) + (SELECT COUNT(*) FROM @cv WHERE Ns >= 2 * NsTo OR (Gio > 0 AND KL + KLOT = 0));
    DECLARE @Khen NVARCHAR(400) = CASE
        WHEN @NgayCoMat >= CASE @Kieu WHEN 'thang' THEN 20 ELSE 5 END AND @SoCb = 0 THEN N'Chuyên cần — có mặt ' + CAST(@NgayCoMat AS NVARCHAR(10)) + N' ngày, không có gì cần xem lại. 👏'
        WHEN EXISTS (SELECT 1 FROM @cv WHERE Ns >= 1.2 * NsTo AND Ns < 2 * NsTo) THEN N'Năng suất cao hơn trung bình tổ ở ' + CAST((SELECT COUNT(*) FROM @cv WHERE Ns >= 1.2 * NsTo AND Ns < 2 * NsTo) AS NVARCHAR(10)) + N' công việc. 👍'
        WHEN @NgayTruoc > 0 AND @NgayCoMat > @NgayTruoc THEN N'Đi làm nhiều ngày hơn kỳ trước (' + CAST(@NgayCoMat AS NVARCHAR(10)) + N' so với ' + CAST(@NgayTruoc AS NVARCHAR(10)) + N').'
        END;

    SELECT (SELECT CONVERT(VARCHAR(10), @Tu, 23) AS Tu, CONVERT(VARCHAR(10), @Den, 23) AS Den, @Kieu AS Kieu,
                   CONVERT(VARCHAR(10), @TruocTu, 23) AS TruocTu, CONVERT(VARCHAR(10), @TruocDen, 23) AS TruocDen, @Toan AS XemDu, CAST(CASE WHEN @ns = @MeNs THEN 1 ELSE 0 END AS BIT) AS LaToi,
                   JSON_QUERY((SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, t.MaNhanSu AS Ma, t.SoDienThoai AS Sdt, t.LoaiNhanVienId AS Loai, CAST(@tkId AS VARCHAR(36)) AS TkId
                               FROM dbo.THONGTINNHANSU t WHERE t.Id = @ns FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Nguoi,
                   JSON_QUERY((SELECT @NgayCoMat AS NgayCoMat, @NgayDuAn AS NgayDuAn, @NgayCty AS NgayCty, @NgayTruoc AS NgayTruoc,
                                      ROUND(@Gio, 1) AS Gio, ROUND(@GioOT, 1) AS GioOT, ROUND(@Tien, 0) AS Tien, ROUND(@TienTruoc, 0) AS TienTruoc,
                                      (SELECT COUNT(*) FROM @ng WHERE GioVao IS NOT NULL AND GioRa IS NULL AND Ngay < @HomNay) AS ThieuRa, @SoCb AS SoCanhBao
                               FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
                   JSON_QUERY(ISNULL((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn AS Ma, d.TenDuAn AS Ten, COUNT(DISTINCT r.Ngay) AS Ngay,
                                             ROUND(SUM(r.Gio + r.GioOT), 1) AS Gio, ROUND(SUM(r.GioOT), 1) AS GioOT, ROUND(SUM(r.Tien), 0) AS Tien
                                      FROM @r r JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = r.DuAnId WHERE r.Truoc = 0
                                      GROUP BY d.Id, d.MaDuAn, d.TenDuAn ORDER BY SUM(r.Tien) DESC FOR JSON PATH), N'[]')) AS DuAn,
                   JSON_QUERY(ISNULL((SELECT c.Ten AS CongViec, c.DonVi, ROUND(c.KL, 2) AS KL, ROUND(c.KLOT, 2) AS KLOT, ROUND(c.Gio, 1) AS Gio, ROUND(c.Tien, 0) AS Tien,
                                             ROUND(c.KLTruoc, 2) AS KLTruoc, ROUND(c.Ns, 2) AS Ns, ROUND(c.NsTo, 2) AS NsTo, d.MaDuAn AS DuAn,
                                             CASE WHEN c.Gio > 0 AND c.KL + c.KLOT = 0 THEN N'Có ' + FORMAT(c.Gio, 'N1', 'vi-VN') + N' giờ nhưng chưa nhập khối lượng'
                                                  WHEN c.Ns >= 2 * c.NsTo THEN N'Năng suất gấp ' + FORMAT(c.Ns / NULLIF(c.NsTo, 0), 'N1', 'vi-VN') + N' lần trung bình tổ — kiểm lại số liệu'
                                                  WHEN c.Ns > 0 AND c.Ns <= 0.5 * c.NsTo THEN N'Năng suất bằng ' + FORMAT(100 * c.Ns / NULLIF(c.NsTo, 0), 'N0', 'vi-VN') + N'% trung bình tổ — có thể cần hỗ trợ' END AS GhiChu
                                      FROM @cv c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnId ORDER BY c.Tien DESC, c.KL DESC FOR JSON PATH), N'[]')) AS SanLuong,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), n.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), n.GioRa, 108) AS GioRa,
                                             n.DuAn, ROUND(n.Gio + n.GioOT, 1) AS Gio, ROUND(n.GioOT, 1) AS GioOT, ROUND(n.KL, 2) AS KL, ROUND(n.Tien, 0) AS Tien, RTRIM(n.CanhBao) AS CanhBao
                                      FROM @ng n ORDER BY n.Ngay DESC FOR JSON PATH), N'[]')) AS Ngay,
                   @Khen AS Khen
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO

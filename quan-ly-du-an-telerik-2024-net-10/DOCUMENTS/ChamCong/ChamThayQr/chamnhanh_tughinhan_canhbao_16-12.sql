/* 16/12/2026 — TUGHINHAN-1612: ngày công có cảnh báo VÀO LUÔN bảng công + cảnh báo người quản lý
   Chủ dự án (16/12 khuya): «Lúc quét có cảnh báo … · Quên quét ra mà bảng công ngày đó còn trống … — cho vào luôn nhưng có cảnh báo cho người quản lý».
   1) sp_CL_CHAMNHANH_TuGhiNhan (mới) — ghi giờ tự tính vào bảng công dưới tên «tukhai:he-thong…» (Từ chối hoàn được), giữ cờ để xem lại.
   2) sp_CL_CHAMNHANH_Ghi — lượt RA của ngày gắn cờ gọi (1) ngay.
   3) sp_CL_CHAMNHANH_HauKiem — quên quét ra + bảng công trống: tạm tính đến hết ca (tối đa 8 giờ) rồi (1); lưới an toàn; chuông người quản lý.
   4) sp_CL_CHAMNHANH — tab Duyệt hiện ngày đã tự vào bảng công chưa xem (TuGhiNhan = 1): «Duyệt» = đã xem, «Từ chối» = hoàn số.
   Vẫn chờ duyệt như cũ: người mới đăng ký, chấm hộ bởi người không tài khoản, người lao động tự khai số, tháng đã chốt.
   Viết từ định nghĩa đang chạy (DEV = PROD, md5 ghi đầu từng khối); bản gốc: tughinhan_truoc_16-12.sql.
   Đã chạy: DEV ✓ 16/12 khuya (md5 TuGhiNhan 0CFB4535 · Ghi B6581B86 · HauKiem 49FBBC9A · sp_CL_CHAMNHANH 08F2679E; thử rollback: vào có cảnh báo + ra → 8 giờ vào bảng công ngay · vào có cảnh báo không ra + vào hợp lệ không ra → hậu kiểm tạm tính đến hết ca · tab Duyệt hiện 3 thẻ «Đã tự vào» · Duyệt = đã xem · Từ chối hoàn về 0 · chuông người quản lý). PROD ✓ 16/12 khuya theo «Chạy PROD» (md5 4/4 PROD = DEV; trước khi chạy PROD 0 ngày chờ duyệt).
   Phục hồi: chạy tughinhan_truoc_16-12.sql + DROP PROCEDURE dbo.sp_CL_CHAMNHANH_TuGhiNhan; ngày đã tự ghi: NguoiDuyet LIKE 'he-thong:%' (Từ chối ở tab Duyệt để hoàn số). */
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_TuGhiNhan
    @NgayId UNIQUEIDENTIFIER, @Nguoi NVARCHAR(100) = N'he-thong:tudong'
AS
BEGIN
    /* 16/12/2026 TUGHINHAN-1612 (chủ dự án: ngày công có cảnh báo «cho vào luôn nhưng có cảnh báo cho người quản lý»):
       ghi nhận ngay một ngày tự chấm đang chờ duyệt — giờ tự tính (TUKHAI TuDong = 1) vào bảng công qua sp_CL_CHAMNHANH_GhiTuKhai (@Duyet = 0:
       ô ghi dưới tên «tukhai:…» → người quản lý «Từ chối» là hoàn được bằng sp_CL_CHAMNHANH_HoanTuKhai; không đè ô người quản lý đã sửa).
       Giữ CanhBao + NguoiKiemTra NULL → tab Duyệt hiện «Đã tự vào bảng công — xem lại» tới khi người quản lý bấm Duyệt (= đã xem) / Từ chối.
       KHÔNG áp: người mới đăng ký (chưa có hồ sơ), chấm hộ bởi người không tài khoản (2 cấp), người lao động tự khai số, tháng đã chốt / duyệt cuối.
       Bảng công đã có giờ người quản lý nhập → ghi nhận, không ghi thêm. Trả về 1 nếu đã ghi nhận. */
    SET NOCOUNT ON;
    DECLARE @Ns UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @Ng DATE, @Tt TINYINT, @Dk UNIQUEIDENTIFIER, @Kt NVARCHAR(200);
    SELECT @Ns = NhanSuId, @Da = DuAnId, @Ng = Ngay, @Tt = TrangThai, @Dk = DangKyId, @Kt = NguoiKiemTra FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK) WHERE Id = @NgayId;
    IF @Ns IS NULL OR @Dk IS NOT NULL OR @Tt <> 0 OR ISNULL(@Kt, N'') LIKE N'ns:%' RETURN 0;
    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgayId AND CanhBao IS NOT NULL) RETURN 0;   -- chỉ ngày gắn cờ
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId AND ISNULL(TuDong, 0) = 0
               AND ISNULL(TGian, 0) + ISNULL(OT_TGian, 0) + ISNULL(KLuong, 0) + ISNULL(OT_KLuong, 0) > 0) RETURN 0;
    IF dbo.fn_CL_BM12_DaChot(@Da, @Ng) = 1
       OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @Da AND Thang = DATEFROMPARTS(YEAR(@Ng), MONTH(@Ng), 1) AND TrangThai = 1) RETURN 0;
    DECLARE @CoQl BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = @Ns AND cq.DuAnId = @Da AND CAST(cq.NgayChamCong AS DATE) = @Ng AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%') THEN 1 ELSE 0 END;
    IF @CoQl = 0 AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgayId AND ISNULL(TGian, 0) + ISNULL(OT_TGian, 0) > 0)
        EXEC dbo.sp_CL_CHAMNHANH_GhiTuKhai @NgayId, @Nguoi, 0;
    UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 1, NguoiDuyet = LEFT(@Nguoi, 200), NgayDuyet = GETDATE(), NgaySua = GETDATE(),
           LyDo = CASE WHEN @CoQl = 1 THEN N'Tự ghi nhận — bảng công đã có giờ người quản lý nhập, không ghi thêm'
                       ELSE N'Tự vào bảng công (có cảnh báo) — người quản lý xem lại; «Từ chối» để hoàn số' END,
           NguoiKiemTra = CASE WHEN @CoQl = 1 THEN LEFT(@Nguoi, 200) ELSE NguoiKiemTra END, NgayKiemTra = CASE WHEN @CoQl = 1 THEN GETDATE() ELSE NgayKiemTra END
    WHERE Id = @NgayId AND TrangThai = 0;
    INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, NguoiCham)
    VALUES ('HO', 'OK', LEFT(N'Tự ghi nhận ngày công có cảnh báo: ' + ISNULL((SELECT CanhBao FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgayId), N''), 300), @Ns, @Da, @Ng, LEFT(@Nguoi, 100));
    RETURN 1;
END
GO
/* 16/12/2026 TUGHINHAN-1612: lượt RA ngày gắn cờ → sp_CL_CHAMNHANH_TuGhiNhan (gốc DEV = PROD md5 0F9C7E06) */
/* 09/12/2026 gộp lại (hồi quy 08/12): sp_CL_CHAMNHANH_Ghi ← bm12_chot_chan_ghi_07-12 → chamnhanh_ra_viecmacdinh_10-12 */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_Ghi
    @NhanSuId UNIQUEIDENTIFIER, @DuAnId UNIQUEIDENTIFIER, @Ngay DATE, @CaId UNIQUEIDENTIFIER, @Loai VARCHAR(5),
    @CachCham VARCHAR(10), @NguoiCham NVARCHAR(100), @TheId UNIQUEIDENTIFIER,
    @Lat DECIMAL(12,8), @Lon DECIMAL(12,8), @DoChinhXac INT, @KhoangCach INT, @NgoaiPhamVi BIT, @IP VARCHAR(64), @ThietBi NVARCHAR(400),
    @oKetQua VARCHAR(10) OUTPUT, @oLyDo NVARCHAR(300) OUTPUT, @oLoai VARCHAR(5) OUTPUT, @oGio DATETIME OUTPUT, @ThietBiLech BIT = 0,
    -- sự kiện từ điện thoại: giờ trên máy (đồng bộ muộn khi mất sóng), lý do gắn cờ (NULL = hợp lệ ngay), mã duy nhất, có ảnh
    @GioCham DATETIME = NULL, @CanhBao NVARCHAR(300) = NULL, @ClientEventId VARCHAR(64) = NULL, @CoAnh BIT = NULL, @oLogId BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Id UNIQUEIDENTIFIER, @Vao DATETIME, @Ra DATETIME, @cccd NVARCHAR(512), @ma NVARCHAR(200), @gio DATETIME;
    SET @oLogId = NULL;
    -- chấm hộ bởi người quản lý KHÔNG tài khoản (quét mã): chỉ là xác nhận cấp 1 → vào danh sách chờ người có tài khoản duyệt
    DECLARE @HoKhongTK BIT = CASE WHEN @CachCham = 'HO' AND ISNULL(@NguoiCham, N'') LIKE N'ns:%' THEN 1 ELSE 0 END;
    IF @HoKhongTK = 1 SET @CanhBao = ISNULL(@CanhBao + N'; ', N'') + N'chấm hộ bởi người quản lý quét mã — chờ duyệt';
    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)
        SET @CanhBao = ISNULL(@CanhBao + N'; ', N'') + N'tháng đã duyệt cuối';
    SET @oKetQua = 'TUCHOI'; SET @oLyDo = NULL; SET @oLoai = NULL; SET @oGio = NULL;
    SELECT @cccd = NULLIF(LTRIM(RTRIM(CCCD)), N''), @ma = COALESCE(NULLIF(LTRIM(RTRIM(MaNhanSu)), N''), NULLIF(LTRIM(RTRIM(CCCD)), N''), LEFT(CAST(Id AS VARCHAR(36)), 8))
    FROM dbo.THONGTINNHANSU WHERE Id = @NhanSuId;
    IF @ma IS NULL SET @oLyDo = N'Không tìm thấy nhân sự.';
    IF @oLyDo IS NULL AND dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 SET @oLyDo = N'Sổ chấm công dự án tháng này đã CHỐT (đã chi) — không chấm thêm được, báo người quản lý.';   -- 07/12
    IF @oLyDo IS NULL SET @oLyDo = dbo.fn_CL_NhanLuc_LyDoNghi(@DuAnId, @NhanSuId, @Ngay);   -- 13/12 NGHI-LAM-1312: đã nghỉ (khoá chấm công) từ ngày ≤ @Ngay → từ chối, báo rõ lý do
    IF @oLyDo IS NULL
        SELECT TOP 1 @Id = Id, @Vao = GioVao, @Ra = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG WITH (UPDLOCK, HOLDLOCK)
        WHERE ISNULL(IsDeleted, 0) = 0 AND CAST(Ngay AS DATE) = @Ngay AND (NhanSuId = @NhanSuId OR (NhanSuId IS NULL AND @cccd IS NOT NULL AND CCCD = @cccd))
        ORDER BY CASE WHEN NhanSuId = @NhanSuId THEN 0 ELSE 1 END, NgayTao;
    -- bấm trùng: đã có lượt chấm thành công cách < 60 giây (theo GIỜ CHẤM — đồng bộ hàng đợi offline không bị coi là trùng)
    IF @oLyDo IS NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE NhanSuId = @NhanSuId AND Ngay = @Ngay AND KetQua = 'OK' AND Loai IS NOT NULL
                                  AND ABS(DATEDIFF(SECOND, GioGhi, ISNULL(@GioCham, GETDATE()))) < 60)
        SET @oLyDo = N'Vừa chấm xong, chờ 1 phút rồi thử lại.';
    IF @oLyDo IS NULL
    BEGIN
        IF @Loai = 'TU' SET @Loai = CASE WHEN @Vao IS NULL THEN 'VAO' ELSE 'RA' END;
        IF @Loai NOT IN ('VAO', 'RA') SET @oLyDo = N'Loại chấm không hợp lệ.';
    END
    IF @oLyDo IS NULL
    BEGIN
        IF @CachCham <> 'HO' AND @GioCham IS NOT NULL AND CAST(@GioCham AS DATE) = @Ngay AND @Ngay >= DATEADD(DAY, -2, @HomNay) AND @Ngay <= @HomNay SET @gio = @GioCham;   -- giờ trên máy (gửi muộn)
        ELSE IF @Ngay = @HomNay SET @gio = GETDATE();
        ELSE IF @Ngay > @HomNay SET @oLyDo = N'Không chấm trước cho ngày sau.';
        ELSE IF @CachCham <> 'HO' SET @oLyDo = N'Tự chấm chỉ cho hôm nay.';
        ELSE SET @gio = DATEADD(MINUTE, DATEDIFF(MINUTE, 0, (SELECT CASE WHEN @Loai = 'VAO' THEN ThoiGianBatDau ELSE ThoiGianKetThuc END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId)), CAST(@Ngay AS DATETIME));
        IF @oLyDo IS NULL AND @gio IS NULL SET @gio = DATEADD(HOUR, CASE WHEN @Loai = 'VAO' THEN 8 ELSE 17 END, CAST(@Ngay AS DATETIME));
    END
    IF @oLyDo IS NULL AND @Loai = 'VAO' AND @Vao IS NOT NULL SET @oLyDo = N'Đã vào ca lúc ' + CONVERT(VARCHAR(5), @Vao, 108) + N'.';
    -- BAM-KHONG-GIOIHAN-1312 (chủ dự án «không giới hạn số lần bấm trong ngày»): đã ra ca vẫn bấm RA lại được → cập nhật giờ ra muộn hơn;
    -- chỉ từ chối lượt RA không muộn hơn giờ ra đã có (lượt cũ gửi muộn từ hàng đợi không đè giờ ra mới)
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Ra IS NOT NULL AND @CachCham <> 'HO' AND @gio <= @Ra SET @oLyDo = N'Đã ra ca lúc ' + CONVERT(VARCHAR(5), @Ra, 108) + N'.';
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Vao IS NULL AND @CachCham <> 'HO' SET @oLyDo = N'Chưa vào ca hôm nay.';
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Vao IS NOT NULL AND @gio < DATEADD(MINUTE, 5, @Vao) SET @oLyDo = N'Mới vào ca lúc ' + CONVERT(VARCHAR(5), @Vao, 108) + N', chưa ra ca được.';
    IF @oLyDo IS NULL
    BEGIN
        IF @Id IS NULL
        BEGIN
            SET @Id = NEWID();
            INSERT dbo.CHINHLY_DULIEUCHAMCONG (Id, NhanSuId, MaNhanSu, Ngay, GioVao, GioRa, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, CCCD)
            VALUES (@Id, @NhanSuId, @ma, CAST(@Ngay AS DATETIME), CASE WHEN @Loai = 'VAO' THEN @gio END, CASE WHEN @Loai = 'RA' THEN @gio END,
                    GETDATE(), LEFT(ISNULL(@NguoiCham, LOWER(@CachCham)), 256), GETDATE(), LEFT(ISNULL(@NguoiCham, LOWER(@CachCham)), 256), 0, @cccd);
        END
        ELSE
            UPDATE dbo.CHINHLY_DULIEUCHAMCONG
            SET GioVao = CASE WHEN @Loai = 'VAO' THEN @gio ELSE GioVao END, GioRa = CASE WHEN @Loai = 'RA' THEN @gio ELSE GioRa END,
                NhanSuId = ISNULL(NhanSuId, @NhanSuId), NgaySua = GETDATE(), NguoiSua = LEFT(ISNULL(@NguoiCham, LOWER(@CachCham)), 256)
            WHERE Id = @Id;
        IF @Loai = 'VAO' SET @Vao = @gio ELSE SET @Ra = @gio;
        SET @oKetQua = 'OK'; SET @oLoai = @Loai; SET @oGio = @gio;
        SET @oLyDo = CASE WHEN @Loai = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @gio, 108) + CASE WHEN @Ngay <> @HomNay THEN N' ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) ELSE N'' END;
        -- giờ làm (trừ nghỉ trưa 12:00–13:00), tối đa 8 giờ thường, phần dư là OT — làm tròn 0,25 giờ
        DECLARE @SoGioLam FLOAT = NULL, @SoGioOT FLOAT = NULL;
        IF @Vao IS NOT NULL AND @Ra IS NOT NULL AND @Ra > @Vao
        BEGIN
            DECLARE @tr0 DATETIME = DATEADD(HOUR, 12, CAST(@Ngay AS DATETIME)), @tr1 DATETIME = DATEADD(HOUR, 13, CAST(@Ngay AS DATETIME));
            DECLARE @phut INT = DATEDIFF(MINUTE, @Vao, @Ra) - CASE WHEN @Vao < @tr1 AND @Ra > @tr0 THEN DATEDIFF(MINUTE, CASE WHEN @Vao > @tr0 THEN @Vao ELSE @tr0 END, CASE WHEN @Ra < @tr1 THEN @Ra ELSE @tr1 END) ELSE 0 END;
            DECLARE @h FLOAT = ROUND(CASE WHEN @phut < 0 THEN 0 ELSE @phut END / 15.0, 0) * 0.25;
            SELECT @SoGioLam = CASE WHEN @h > 8 THEN 8 ELSE @h END, @SoGioOT = CASE WHEN @h > 8 THEN @h - 8 ELSE NULL END;
        END
        -- 10/12/2026 (demo PROD: bấm Ra ghi 0,25h vào «Biên mục (hs mật)» không giao — cũ lấy TOP 1 theo chữ cái mã việc khi người chưa gán đơn giá riêng,
        -- kéo theo tự thêm dòng kế hoạch chi phí + khoản tạm tính). Việc mặc định nay: việc TÍNH THEO GIỜ giao riêng cho người (mới nhất);
        -- không có thì việc theo giờ DUY NHẤT đã giao trong dự án; còn lại không tự ghi giờ (giờ vào / ra vẫn lưu, quản lý nhập sản lượng).
        DECLARE @CvMacDinh UNIQUEIDENTIFIER = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay)
                                               WHERE DaGan = 1 AND LoaiChamCongId = 1 ORDER BY NgayApDung DESC, Ma);
        IF @CvMacDinh IS NULL AND (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1) = 1
            SET @CvMacDinh = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@NhanSuId, @DuAnId, @Ngay) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1);
        -- toàn vẹn: không đè số quản lý / sản lượng đã nhập — hôm đó đã có giờ / khối lượng ở việc khác, hoặc việc này đã nhiều giờ hơn → không tự ghi
        DECLARE @ChoGhi BIT = CASE WHEN @CvMacDinh IS NULL THEN 0
            WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                         WHERE c.NhanSuId = @NhanSuId AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                           AND (ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0
                           AND (v.CongViecId IS NULL OR v.CongViecId <> @CvMacDinh
                                OR ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > ISNULL(@SoGioLam, 0) + ISNULL(@SoGioOT, 0)
                                OR ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0)) THEN 0
            ELSE 1 END;
        -- bản 2 (10/12): không tự ghi giờ thì nói rõ lý do trong thông báo để quản lý biết nhập tay
        DECLARE @LyDoKhongGhi NVARCHAR(120) = CASE WHEN @CvMacDinh IS NULL THEN N' — chưa tự ghi giờ công (chưa giao việc tính theo giờ), quản lý nhập sản lượng'
                                                   ELSE N' — giữ giờ công / sản lượng đã nhập, không tự ghi đè' END;
        IF @CachCham = 'HO' AND @HoKhongTK = 0 AND @CanhBao IS NULL
        BEGIN
            IF @SoGioLam IS NOT NULL AND @ChoGhi = 1
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId, @DuAnId, @Ngay, @CvMacDinh, @SoGioLam, @SoGioOT, NULL, NULL, NULL, @NguoiCham;
            ELSE IF @SoGioLam IS NOT NULL SET @oLyDo = LEFT(@oLyDo + @LyDoKhongGhi, 300);
        END
        ELSE
        BEGIN
            -- TỰ CHẤM: lượt HỢP LỆ NGAY (trong bán kính, GPS chuẩn, có ảnh, gửi đúng lúc) → không cần duyệt, ra ca ghi thẳng bảng công;
            -- lượt GẮN CỜ → đầu ngày «chờ kiểm tra» kèm lý do để quản lý xem ảnh + vị trí rồi duyệt / từ chối (không chặn)
            DECLARE @NgId UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @NhanSuId AND DangKyId IS NULL);
            IF @NgId IS NULL AND @CanhBao IS NOT NULL
            BEGIN
                SET @NgId = NEWID();
                INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, GioVao, GioRa, TrangThai, Nguon, CanhBao, NguoiKiemTra, NgayKiemTra)
                VALUES (@NgId, @DuAnId, @NhanSuId, @Ngay, @Vao, @Ra, 0, @CachCham, @Loai + N': ' + @CanhBao, CASE WHEN @HoKhongTK = 1 THEN @NguoiCham END, CASE WHEN @HoKhongTK = 1 THEN GETDATE() END);
            END
            ELSE IF @NgId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_NGAY SET GioVao = @Vao, GioRa = @Ra, NgaySua = GETDATE(), TrangThai = CASE WHEN TrangThai = 9 THEN 9 ELSE 0 END,
                       CanhBao = CASE WHEN @CanhBao IS NULL THEN CanhBao ELSE LEFT(ISNULL(CanhBao + N' · ', N'') + @Loai + N': ' + @CanhBao, 500) END,
                       NguoiKiemTra = CASE WHEN @HoKhongTK = 1 THEN @NguoiCham ELSE NguoiKiemTra END, NgayKiemTra = CASE WHEN @HoKhongTK = 1 THEN GETDATE() ELSE NgayKiemTra END
                WHERE Id = @NgId;
            IF @SoGioLam IS NOT NULL AND (@NgId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgId AND CanhBao IS NOT NULL))
            BEGIN   -- cả ngày hợp lệ: giờ ra–vào vào bảng công ngay (trừ khi người đó đã tự khai giờ theo việc — giờ tự khai chờ duyệt)
                IF @ChoGhi = 1 AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ISNULL(TGian, 0) > 0 AND TuDong = 0)
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @NhanSuId, @DuAnId, @Ngay, @CvMacDinh, @SoGioLam, @SoGioOT, NULL, NULL, NULL, @NguoiCham;
                ELSE IF @ChoGhi = 0 SET @oLyDo = LEFT(@oLyDo + @LyDoKhongGhi, 300);
            END
            ELSE IF @SoGioLam IS NOT NULL
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND TuDong = 1)
                    UPDATE dbo.CL_CHAMNHANH_TUKHAI SET TGian = @SoGioLam, OT_TGian = @SoGioOT WHERE NgayId = @NgId AND TuDong = 1;
                ELSE IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ISNULL(TGian, 0) > 0)
                BEGIN
                    IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgId AND ((CongViecId = @CvMacDinh) OR (CongViecId IS NULL AND @CvMacDinh IS NULL)))
                        UPDATE dbo.CL_CHAMNHANH_TUKHAI SET TGian = @SoGioLam, OT_TGian = @SoGioOT, TuDong = 1 WHERE NgayId = @NgId AND ((CongViecId = @CvMacDinh) OR (CongViecId IS NULL AND @CvMacDinh IS NULL));
                    ELSE INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, TuDong) VALUES (@NgId, @CvMacDinh, @SoGioLam, @SoGioOT, 1);
                END
            END
            -- 16/12 TUGHINHAN-1612 (chủ dự án «cho vào luôn nhưng có cảnh báo cho người quản lý»): lượt RA của ngày gắn cờ → giờ vào bảng công ngay,
            -- ngày vẫn hiện ở tab Duyệt «Đã tự vào bảng công — xem lại» (Từ chối = hoàn số). Không áp chấm hộ bởi người không tài khoản (2 cấp).
            IF @NgId IS NOT NULL AND @SoGioLam IS NOT NULL AND @HoKhongTK = 0
                EXEC dbo.sp_CL_CHAMNHANH_TuGhiNhan @NgId, N'he-thong:tudong';
        END
    END
    INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, Loai, GioGhi, CaId, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, DuLieuChamCongId, ThietBiLech,
                                 ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao)
    VALUES (@CachCham, @oKetQua, @oLyDo, @NhanSuId, @DuAnId, @TheId, @Ngay, ISNULL(@oLoai, CASE WHEN @Loai IN ('VAO', 'RA') THEN @Loai END), @oGio, @CaId, @NguoiCham, @Lat, @Lon, @DoChinhXac, @KhoangCach, ISNULL(@NgoaiPhamVi, 0), @IP, @ThietBi,
            CASE WHEN @oKetQua = 'OK' THEN @Id END, NULLIF(@ThietBiLech, 0),
            CASE WHEN @oKetQua = 'OK' THEN @ClientEventId END, @GioCham, @CoAnh, CASE WHEN @oKetQua = 'OK' AND @CachCham <> 'HO' THEN CASE WHEN @CanhBao IS NULL THEN 1 ELSE 0 END END, @CanhBao);
    SET @oLogId = SCOPE_IDENTITY();
END

GO
/* 16/12/2026 TUGHINHAN-1612: tạm tính quên quét ra + lưới an toàn + chuông (gốc DEV = PROD md5 43390963) */
/* 09/12/2026 gộp lại (hồi quy 08/12): sp_CL_CHAMNHANH_HauKiem ← qr_nhac_han_06-12 */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_HauKiem
    @iNgay DATE = NULL, @iNguoi NVARCHAR(100) = N'he-thong', @iDuAnId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Ngay DATE = ISNULL(@iNgay, CAST(GETDATE() AS DATE));
    DECLARE @HetCa DATETIME = DATEADD(MINUTE, 60 + DATEDIFF(MINUTE, 0, ISNULL((SELECT TOP 1 ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau), '17:30')), CAST(@Ngay AS DATETIME));
    DECLARE @XetThieu BIT = CASE WHEN @Ngay < CAST(GETDATE() AS DATE) OR GETDATE() >= @HetCa THEN 1 ELSE 0 END;
    DECLARE @thieu TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, DangKyId UNIQUEIDENTIFIER, GioVao DATETIME);
    INSERT @thieu
    SELECT l.DuAnId, l.NhanSuId, CASE WHEN l.NhanSuId IS NULL THEN l.DangKyId END, MIN(l.GioGhi)
    FROM dbo.CL_CHAMNHANH_LOG l
    WHERE @XetThieu = 1 AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO' AND l.CachCham <> 'HO' AND l.DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR l.DuAnId = @iDuAnId)
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG r WHERE r.Ngay = @Ngay AND r.KetQua = 'OK' AND r.Loai = 'RA' AND r.DuAnId = l.DuAnId
                      AND ((l.NhanSuId IS NOT NULL AND r.NhanSuId = l.NhanSuId) OR (l.NhanSuId IS NULL AND r.DangKyId = l.DangKyId)))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE l.NhanSuId IS NOT NULL AND c.NhanSuId = l.NhanSuId AND CAST(c.Ngay AS DATE) = @Ngay AND c.GioRa IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0)
      -- 16/12 HAUKIEM-TUDONG-1612 (chủ dự án «tại sao không tự động ghi nhận điểm danh mà phải bắt người quản lý duyệt»): bảng công ngày đó đã có giờ do người quản lý nhập
      -- (không tính số tự khai «tukhai:» / số hậu kiểm tự ghi «he-thong») → công đã đủ, không gắn cờ «Thiếu check-out», không đưa vào hàng chờ duyệt
      AND NOT (l.NhanSuId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = l.NhanSuId AND cq.DuAnId = l.DuAnId AND CAST(cq.NgayChamCong AS DATE) = @Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%'))
    GROUP BY l.DuAnId, l.NhanSuId, CASE WHEN l.NhanSuId IS NULL THEN l.DangKyId END;
    DECLARE @moi TABLE (DuAnId UNIQUEIDENTIFIER);
    -- TUGHINHAN-1612: mốc lượt chạy trước (chuông «đã tự ghi nhận có cảnh báo» chỉ báo phần mới)
    DECLARE @LanTruoc DATETIME = ISNULL((SELECT MAX(LucChay) FROM dbo.CL_CHAMNHANH_HAUKIEM WHERE (@iDuAnId IS NULL AND DuAnId IS NULL) OR DuAnId = @iDuAnId), DATEADD(DAY, -1, GETDATE()));   -- ca MỚI bị gắn cờ lượt này (chỉ báo những ca này — chạy mỗi giờ không nhắc lặp)
    BEGIN TRAN;
    UPDATE g SET CanhBao = LEFT(ISNULL(g.CanhBao + N' · ', N'') + N'Thiếu check-out', 500), TrangThai = CASE WHEN g.TrangThai IN (1, 9) THEN g.TrangThai WHEN g.DangKyId IS NOT NULL THEN 2 ELSE 0 END, NgaySua = GETDATE()
    OUTPUT inserted.DuAnId INTO @moi
    FROM dbo.CL_CHAMNHANH_NGAY g JOIN @thieu t ON t.DuAnId = g.DuAnId AND g.Ngay = @Ngay
         AND ((t.NhanSuId IS NOT NULL AND g.NhanSuId = t.NhanSuId AND g.DangKyId IS NULL) OR (t.NhanSuId IS NULL AND g.DangKyId = t.DangKyId))
    WHERE ISNULL(g.CanhBao, N'') NOT LIKE N'%Thiếu check-out%';
    INSERT dbo.CL_CHAMNHANH_NGAY (DuAnId, NhanSuId, Ngay, GioVao, TrangThai, Nguon, CanhBao)
    OUTPUT inserted.DuAnId INTO @moi
    SELECT t.DuAnId, t.NhanSuId, @Ngay, t.GioVao, 0, 'HAUKIEM', N'Thiếu check-out'
    FROM @thieu t WHERE t.NhanSuId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = t.DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = t.NhanSuId AND g.DangKyId IS NULL);
    COMMIT;
    /* 16/12 HAUKIEM-TUDONG-1612: bản chỉ vướng «Thiếu check-out» đang chờ duyệt (31 ngày gần nhất, người lao động không tự khai số) được tự ghi nhận khi:
       (1) bảng công đã có giờ người quản lý nhập → duyệt hệ thống, KHÔNG ghi thêm giờ (giữ số người quản lý);
       (2) người lao động đã quét ra sau lúc hậu kiểm (có lượt RA hợp lệ + giờ ra trong dữ liệu chấm công) → bỏ cờ, phần tổng hợp công ngay dưới tự tính giờ như ngày bình thường.
       Có cảnh báo khác (ngoài phạm vi, thiết bị lạ…) hoặc có tự khai → vẫn để người quản lý duyệt. Nhật ký: CL_CHAMNHANH_LOG NguoiCham 'he-thong:haukiem'. Phục hồi: NguoiDuyet = 'he-thong:haukiem'. */
    DECLARE @tu TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Loai TINYINT, GioRa DATETIME);
    INSERT @tu
    SELECT g.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = g.NhanSuId AND cq.DuAnId = g.DuAnId AND CAST(cq.NgayChamCong AS DATE) = g.Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%') THEN 1 ELSE 2 END, r.GioRa
    FROM dbo.CL_CHAMNHANH_NGAY g
    OUTER APPLY (SELECT TOP 1 c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = g.NhanSuId AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioRa IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0
                   AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG lr WHERE lr.Ngay = g.Ngay AND lr.DuAnId = g.DuAnId AND lr.NhanSuId = g.NhanSuId AND lr.KetQua = 'OK' AND lr.Loai = 'RA' AND lr.HopLe = 1)) r
    WHERE g.TrangThai = 0 AND g.NhanSuId IS NOT NULL AND g.DangKyId IS NULL
      AND g.Ngay BETWEEN DATEADD(DAY, -31, @Ngay) AND @Ngay AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId)
      AND LTRIM(RTRIM(ISNULL(g.CanhBao, N''))) = N'Thiếu check-out'
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND ISNULL(x.TuDong, 0) = 0
                      AND ISNULL(x.TGian, 0) + ISNULL(x.OT_TGian, 0) + ISNULL(x.KLuong, 0) + ISNULL(x.OT_KLuong, 0) > 0)
      AND dbo.fn_CL_BM12_DaChot(g.DuAnId, g.Ngay) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT ch WHERE ch.DuAnId = g.DuAnId AND ch.Thang = DATEFROMPARTS(YEAR(g.Ngay), MONTH(g.Ngay), 1) AND ch.TrangThai = 1)
      AND (EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = g.NhanSuId AND cq.DuAnId = g.DuAnId AND CAST(cq.NgayChamCong AS DATE) = g.Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%') OR (g.Ngay = @Ngay AND r.GioRa IS NOT NULL));
    IF EXISTS (SELECT 1 FROM @tu)
    BEGIN
        BEGIN TRAN;
        UPDATE g SET TrangThai = 1, NguoiDuyet = N'he-thong:haukiem', NgayDuyet = GETDATE(), NgaySua = GETDATE(), NguoiKiemTra = N'he-thong:haukiem', NgayKiemTra = GETDATE(),
               LyDo = N'Tự ghi nhận (hậu kiểm) — bảng công đã có giờ người quản lý nhập, không ghi thêm'
        FROM dbo.CL_CHAMNHANH_NGAY g JOIN @tu t ON t.Id = g.Id AND t.Loai = 1;
        UPDATE g SET CanhBao = NULL, GioRa = ISNULL(g.GioRa, t.GioRa), TrangThai = 1, NguoiDuyet = N'he-thong:haukiem', NgayDuyet = GETDATE(), NgaySua = GETDATE(),
               LyDo = N'Tự ghi nhận (hậu kiểm) — người lao động đã quét ra lúc ' + CONVERT(VARCHAR(5), t.GioRa, 108) + N', giờ công tính như ngày bình thường'
        FROM dbo.CL_CHAMNHANH_NGAY g JOIN @tu t ON t.Id = g.Id AND t.Loai = 2;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, NguoiCham)
        SELECT 'HO', 'OK', CASE WHEN t.Loai = 1 THEN N'Tự ghi nhận ngày «Thiếu check-out»: bảng công đã có giờ người quản lý nhập' ELSE N'Tự ghi nhận ngày «Thiếu check-out»: đã quét ra sau hậu kiểm' END,
               g.NhanSuId, g.DuAnId, g.Ngay, N'he-thong:haukiem'
        FROM @tu t JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = t.Id;
        COMMIT;
    END
    /* 16/12 TUGHINHAN-1612 (chủ dự án «cho vào luôn nhưng có cảnh báo cho người quản lý»):
       (a) quên quét ra mà bảng công trống → tạm tính giờ từ giờ vào đến hết ca (trừ nghỉ trưa, tối đa 8 giờ) vào việc tính theo giờ mặc định (cùng quy tắc lúc quét ra),
           ghi nhận + giữ cảnh báo «Thiếu check-out — tạm tính đến hết ca» cho người quản lý xem lại; chưa giao việc tính theo giờ thì để chờ duyệt như cũ;
       (b) lưới an toàn: ngày gắn cờ còn chờ (31 ngày) đã có giờ tự tính → sp_CL_CHAMNHANH_TuGhiNhan. */
    DECLARE @KetCa DATETIME = DATEADD(MINUTE, -60, @HetCa);
    DECLARE @tg TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, NhanSuId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, Cv UNIQUEIDENTIFIER);
    INSERT @tg (Id, NhanSuId, DuAnId, Ngay, Gio)
    SELECT g.Id, g.NhanSuId, g.DuAnId, g.Ngay,
           dbo.fn_CL_CHAMNHANH_SoGio(g.GioVao, DATEADD(MINUTE, DATEDIFF(MINUTE, CAST(@Ngay AS DATETIME), @KetCa), CAST(g.Ngay AS DATETIME)))
    FROM dbo.CL_CHAMNHANH_NGAY g
    WHERE g.TrangThai = 0 AND g.NhanSuId IS NOT NULL AND g.DangKyId IS NULL AND g.GioVao IS NOT NULL AND g.GioRa IS NULL
      AND g.Ngay BETWEEN DATEADD(DAY, -31, @Ngay) AND @Ngay AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId)
      AND ISNULL(g.CanhBao, N'') LIKE N'%Thiếu check-out%' AND ISNULL(g.NguoiKiemTra, N'') NOT LIKE N'ns:%'
      AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND ISNULL(x.TGian, 0) + ISNULL(x.OT_TGian, 0) + ISNULL(x.KLuong, 0) + ISNULL(x.OT_KLuong, 0) > 0)
      AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cq JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC vq ON vq.ChamCongId = cq.Id AND ISNULL(vq.IsDeleted, 0) = 0
                          WHERE cq.NhanSuId = g.NhanSuId AND cq.DuAnId = g.DuAnId AND CAST(cq.NgayChamCong AS DATE) = g.Ngay AND ISNULL(cq.IsDeleted, 0) = 0
                            AND ISNULL(vq.TGian, 0) + ISNULL(vq.OT_TGian, 0) > 0
                            AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'tukhai:%' AND ISNULL(vq.NguoiTao, N'') NOT LIKE N'he-thong%');
    UPDATE t SET Cv = ISNULL((SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(t.NhanSuId, t.DuAnId, t.Ngay) WHERE DaGan = 1 AND LoaiChamCongId = 1 ORDER BY NgayApDung DESC, Ma),
                             CASE WHEN (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_CongViec(t.NhanSuId, t.DuAnId, t.Ngay) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1) = 1
                                  THEN (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(t.NhanSuId, t.DuAnId, t.Ngay) WHERE DaGanDuAn = 1 AND LoaiChamCongId = 1) END)
    FROM @tg t;
    DELETE @tg WHERE Cv IS NULL OR ISNULL(Gio, 0) <= 0;
    DECLARE @tgId UNIQUEIDENTIFIER, @tgCv UNIQUEIDENTIFIER, @tgGio FLOAT, @SoTamTinh INT = 0, @SoTuGhi INT = 0, @rTG INT;
    DECLARE ctg CURSOR LOCAL STATIC FORWARD_ONLY FOR SELECT Id, Cv, CASE WHEN Gio > 8 THEN 8 ELSE Gio END FROM @tg;
    OPEN ctg; FETCH NEXT FROM ctg INTO @tgId, @tgCv, @tgGio;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRAN;
        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @tgId AND ISNULL(TGian, 0) + ISNULL(OT_TGian, 0) + ISNULL(KLuong, 0) + ISNULL(OT_KLuong, 0) = 0;
        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, TuDong, GhiChu) VALUES (@tgId, @tgCv, @tgGio, NULL, 1, N'Tạm tính đến hết ca (quên quét ra)');
        UPDATE dbo.CL_CHAMNHANH_NGAY SET CanhBao = LEFT(REPLACE(CanhBao, N'Thiếu check-out', N'Thiếu check-out — tạm tính ' + FORMAT(@tgGio, '0.##') + N' giờ đến hết ca ' + CONVERT(VARCHAR(5), @KetCa, 108)), 500), NgaySua = GETDATE()
        WHERE Id = @tgId;
        EXEC @rTG = dbo.sp_CL_CHAMNHANH_TuGhiNhan @tgId, N'he-thong:haukiem';
        IF @rTG = 1 SET @SoTamTinh += 1;
        COMMIT;
        FETCH NEXT FROM ctg INTO @tgId, @tgCv, @tgGio;
    END
    CLOSE ctg; DEALLOCATE ctg;
    DECLARE @an TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @an SELECT g.Id FROM dbo.CL_CHAMNHANH_NGAY g
    WHERE g.TrangThai = 0 AND g.NhanSuId IS NOT NULL AND g.DangKyId IS NULL AND g.CanhBao IS NOT NULL AND ISNULL(g.NguoiKiemTra, N'') NOT LIKE N'ns:%'
      AND g.Ngay BETWEEN DATEADD(DAY, -31, @Ngay) AND @Ngay AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId)
      AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND x.TuDong = 1 AND ISNULL(x.TGian, 0) + ISNULL(x.OT_TGian, 0) > 0);
    DECLARE can CURSOR LOCAL STATIC FORWARD_ONLY FOR SELECT Id FROM @an;
    OPEN can; FETCH NEXT FROM can INTO @tgId;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRAN; EXEC @rTG = dbo.sp_CL_CHAMNHANH_TuGhiNhan @tgId, N'he-thong:haukiem'; IF @rTG = 1 SET @SoTuGhi += 1; COMMIT;
        FETCH NEXT FROM can INTO @tgId;
    END
    CLOSE can; DEALLOCATE can;
    -- tổng hợp công: tự chấm hợp lệ (không gắn cờ), có vào + ra, bảng công chưa có giờ ngày đó
    DECLARE @th TABLE (DuAnId UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, Gio FLOAT);
    INSERT @th
    SELECT r.DuAnId, r.NhanSuId, dbo.fn_CL_CHAMNHANH_SoGio(c.GioVao, c.GioRa)
    FROM (SELECT DISTINCT DuAnId, NhanSuId FROM dbo.CL_CHAMNHANH_LOG WHERE Ngay = @Ngay AND KetQua = 'OK' AND Loai = 'RA' AND HopLe = 1 AND NhanSuId IS NOT NULL AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId)) r
    CROSS APPLY (SELECT TOP 1 GioVao, GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG WHERE NhanSuId = r.NhanSuId AND CAST(Ngay AS DATE) = @Ngay AND ISNULL(IsDeleted, 0) = 0 AND GioVao IS NOT NULL AND GioRa IS NOT NULL) c
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = r.DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = r.NhanSuId AND (g.CanhBao IS NOT NULL OR g.TrangThai = 9
                      OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id AND ISNULL(x.TGian, 0) > 0 AND x.TuDong = 0)))
      AND NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                      WHERE cc.NhanSuId = r.NhanSuId AND cc.DuAnId = r.DuAnId AND CAST(cc.NgayChamCong AS DATE) = @Ngay AND ISNULL(cc.IsDeleted, 0) = 0 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0);
    DECLARE @dTH UNIQUEIDENTIFIER, @nTH UNIQUEIDENTIFIER, @gTH FLOAT, @cvTH UNIQUEIDENTIFIER, @g8 FLOAT, @gOT FLOAT;
    DECLARE cth CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId, NhanSuId, Gio FROM @th WHERE Gio > 0;
    OPEN cth; FETCH NEXT FROM cth INTO @dTH, @nTH, @gTH;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @cvTH = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nTH, @dTH, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma),
               @g8 = CASE WHEN @gTH > 8 THEN 8 ELSE @gTH END, @gOT = CASE WHEN @gTH > 8 THEN @gTH - 8 END;
        BEGIN TRAN; EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nTH, @dTH, @Ngay, @cvTH, @g8, @gOT, NULL, NULL, NULL, @iNguoi; COMMIT;
        FETCH NEXT FROM cth INTO @dTH, @nTH, @gTH;
    END
    CLOSE cth; DEALLOCATE cth;
    -- đồng bộ chi phí các dự án có hoạt động trong ngày (lưới an toàn cho thời gian thực)
    DECLARE @dCP UNIQUEIDENTIFIER;
    DECLARE ccp2 CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT DuAnId FROM (SELECT DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Ngay = @Ngay UNION SELECT DuAnId FROM dbo.CL_CHAMNHANH_LOG WHERE Ngay = @Ngay AND KetQua = 'OK') x
        WHERE DuAnId IS NOT NULL AND (@iDuAnId IS NULL OR DuAnId = @iDuAnId);
    OPEN ccp2; FETCH NEXT FROM ccp2 INTO @dCP;
    WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @dCP, @Ngay, @iNguoi; FETCH NEXT FROM ccp2 INTO @dCP; END
    CLOSE ccp2; DEALLOCATE ccp2;
    -- ghi lượt hậu kiểm + báo người quản lý dự án có ca thiếu check-out
    INSERT dbo.CL_CHAMNHANH_HAUKIEM (Ngay, DuAnId, SoThieuRa, SoTongHop, NguoiChay)
    SELECT @Ngay, x.DuAnId, SUM(x.Thieu), SUM(x.TH), @iNguoi   -- chỉ dự án có việc
    FROM (SELECT DuAnId, 1 AS Thieu, 0 AS TH FROM @thieu UNION ALL SELECT DuAnId, 0, 1 FROM @th WHERE Gio > 0) x GROUP BY x.DuAnId;
    -- dòng ghi lượt chạy (DuAnId = phạm vi chạy, NULL = mọi dự án) — xem lần hậu kiểm gần nhất
    INSERT dbo.CL_CHAMNHANH_HAUKIEM (Ngay, DuAnId, SoThieuRa, SoTongHop, NguoiChay) VALUES (@Ngay, @iDuAnId, (SELECT COUNT(*) FROM @thieu), (SELECT COUNT(*) FROM @th WHERE Gio > 0), @iNguoi);
    DECLARE @dTB UNIQUEIDENTIFIER, @soTB INT, @skTB NVARCHAR(300);
    DECLARE ctb CURSOR LOCAL FAST_FORWARD FOR SELECT DuAnId, COUNT(*) FROM @moi GROUP BY DuAnId;
    OPEN ctb; FETCH NEXT FROM ctb INTO @dTB, @soTB;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @skTB = N'Hậu kiểm ' + CONVERT(VARCHAR(5), @Ngay, 103) + N': thêm ' + CAST(@soTB AS NVARCHAR(10)) + N' người vào ca nhưng THIẾU CHECK-OUT — xử lý ở tab Duyệt';
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @dTB, @skTB, @iNguoi;
        FETCH NEXT FROM ctb INTO @dTB, @soTB;
    END
    CLOSE ctb; DEALLOCATE ctb;
    -- TUGHINHAN-1612: báo người quản lý ngày công ĐÃ TỰ VÀO bảng công nhưng có cảnh báo (phần mới từ lượt chạy trước, chưa xem)
    DECLARE @dCB UNIQUEIDENTIFIER, @soCB INT, @skCB NVARCHAR(300);
    DECLARE ccb CURSOR LOCAL FAST_FORWARD FOR
        SELECT g.DuAnId, COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g
        WHERE g.TrangThai = 1 AND g.NguoiDuyet LIKE N'he-thong:%' AND g.CanhBao IS NOT NULL AND g.NguoiKiemTra IS NULL AND g.NgayDuyet > @LanTruoc
          AND (@iDuAnId IS NULL OR g.DuAnId = @iDuAnId)
        GROUP BY g.DuAnId;
    OPEN ccb; FETCH NEXT FROM ccb INTO @dCB, @soCB;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @skCB = N'Đã tự vào bảng công ' + CAST(@soCB AS NVARCHAR(10)) + N' ngày công CÓ CẢNH BÁO (xa điểm thi công / máy lạ / thiếu ảnh / quên quét ra…) — xem lại ở tab Duyệt, không đúng thì «Từ chối» để hoàn số';
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @dCB, @skCB, @iNguoi;
        FETCH NEXT FROM ccb INTO @dCB, @soCB;
    END
    CLOSE ccb; DEALLOCATE ccb;
    -- 06/12: 3) NHẮC THỜI HẠN MÃ QR — chỉ lượt chạy mọi dự án của hôm nay; mỗi người 1 thông báo gộp / ngày
    DECLARE @SoNhacHan INT = 0;
    IF @iDuAnId IS NULL AND @Ngay = CAST(GETDATE() AS DATE)
    BEGIN
        BEGIN TRY
            DECLARE @hh TABLE (DuAnId UNIQUEIDENTIFIER, Loai VARCHAR(10), HetHan DATE, SoNgay INT);
            INSERT @hh SELECT x.DuAnId, x.Loai, x.HetHan, DATEDIFF(DAY, @Ngay, x.HetHan)
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId AND ISNULL(d.IsDeleted, 0) = 0
            WHERE x.TrangThai = 1 AND x.Loai IN ('DIEM', 'CANHAN') AND x.HetHan IS NOT NULL AND DATEDIFF(DAY, @Ngay, x.HetHan) IN (7, 3, 1, 0, -1);
            IF EXISTS (SELECT 1 FROM @hh)
            BEGIN
                DECLARE @pj TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Txt NVARCHAR(400), SoMa INT, MinNgay INT);
                INSERT @pj
                SELECT h.DuAnId,
                       ISNULL(d.MaDuAn, N'?') + N': ' +
                       ISNULL((SELECT TOP 1 N'mã chung ' + CASE WHEN z.SoNgay < 0 THEN N'đã hết hạn ' + CONVERT(VARCHAR(5), z.HetHan, 103)
                                                               WHEN z.SoNgay = 0 THEN N'hết hạn cuối hôm nay'
                                                               ELSE N'hết hạn ' + CONVERT(VARCHAR(5), z.HetHan, 103) + N' (còn ' + CAST(z.SoNgay AS NVARCHAR(5)) + N' ngày)' END
                               FROM @hh z WHERE z.DuAnId = h.DuAnId AND z.Loai = 'DIEM'), N'')
                       + CASE WHEN SUM(CASE WHEN h.Loai = 'CANHAN' THEN 1 ELSE 0 END) > 0
                              THEN CASE WHEN MAX(CASE WHEN h.Loai = 'DIEM' THEN 1 ELSE 0 END) = 1 THEN N' · ' ELSE N'' END + CAST(SUM(CASE WHEN h.Loai = 'CANHAN' THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' thẻ riêng sắp / vừa hết hạn' ELSE N'' END,
                       COUNT(*), MIN(h.SoNgay)
                FROM @hh h JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = h.DuAnId GROUP BY h.DuAnId, d.MaDuAn;
                DECLARE @nn TABLE (UserId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, PRIMARY KEY (UserId, DuAnId));
                INSERT @nn SELECT DISTINCT a.Id, p.DuAnId FROM @pj p JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId
                    JOIN dbo.TAIKHOAN a ON a.Id = d.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
                INSERT @nn SELECT DISTINCT a.Id, p.DuAnId FROM @pj p JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.TrangThai = 1 AND q.DuAnId = p.DuAnId
                    JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
                    WHERE NOT EXISTS (SELECT 1 FROM @nn n WHERE n.UserId = a.Id AND n.DuAnId = p.DuAnId);
                INSERT @nn SELECT c.Id, p.DuAnId FROM @pj p CROSS JOIN (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0) c
                    WHERE NOT EXISTS (SELECT 1 FROM @nn n WHERE n.DuAnId = p.DuAnId);
                DECLARE @KhoaHan NVARCHAR(40) = N'QRHAN|' + CONVERT(VARCHAR(10), @Ngay, 23);
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC',
                       LEFT(N'Mã QR chấm công: ' + CAST(g.SoMa AS NVARCHAR(10)) + N' mã / thẻ ' + CASE WHEN g.MinNgay < 0 THEN N'đã hết hạn — gia hạn để không gián đoạn chấm công' ELSE N'sắp hết hạn — gia hạn trước khi người lao động bị chặn chấm' END, 300),
                       (SELECT g.Nd AS Nd, 'MOTLAN' AS Kieu, @KhoaHan AS Khoa, 'he-thong' AS Gui FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/ChamCongChinhLy?chamnhanh=1&tab=ma&han=co', CASE WHEN g.MinNgay <= 0 THEN 'warn' ELSE 'info' END, 0, 0, GETDATE(), @iNguoi, GETDATE()
                FROM (SELECT n.UserId, SUM(p.SoMa) AS SoMa, MIN(p.MinNgay) AS MinNgay, LEFT(STRING_AGG(CAST(p.Txt AS NVARCHAR(MAX)), N' ; ') WITHIN GROUP (ORDER BY p.MinNgay, p.Txt), 1800) AS Nd
                      FROM @nn n JOIN @pj p ON p.DuAnId = n.DuAnId GROUP BY n.UserId) g
                WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.UserId = g.UserId AND t.LoaiNhac = 'NHAC' AND t.NgayTao >= CAST(@Ngay AS DATETIME)
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = @KhoaHan);
                SET @SoNhacHan = @@ROWCOUNT;
            END
        END TRY
        BEGIN CATCH SET @SoNhacHan = -1; END CATCH   -- nhắc lỗi không làm hỏng hậu kiểm
    END
    SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, (SELECT COUNT(*) FROM @thieu) AS SoThieuRa, (SELECT COUNT(*) FROM @moi) AS SoMoiGanCo, (SELECT COUNT(*) FROM @th WHERE Gio > 0) AS SoTongHop, @XetThieu AS DaXetThieuRa,
                   CONVERT(VARCHAR(5), @HetCa, 108) AS XetThieuTuLuc,
                   (SELECT COUNT(DISTINCT DuAnId) FROM @thieu) AS SoDuAnThieu, (SELECT COUNT(*) FROM @tu) AS SoTuGhiNhan, @SoTamTinh AS SoTamTinhHetCa, @SoTuGhi AS SoTuGhiCoCanhBao, @SoNhacHan AS SoNhacHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO
/* 16/12/2026 TUGHINHAN-1612: tk-ds / tk-duyet / tk-tuchoi nhận ngày đã tự vào bảng công (gốc DEV = PROD md5 6AD72D37) */
/* 14/12/2026 WF-G-1412: khoá sửa ô bảng công / duyệt bổ sung công sau hạn xác nhận (fn_CC_BangCong_KhoaHan). Bản trước md5 271B2E04 */

/* 14/12/2026 — Kích hoạt điện thoại chấm công bấm trùng → dùng lại thẻ vừa cấp (sp_CL_CHAMNHANH, nhánh diem-kichhoat).
   Gốc: md5 5963410D (DEV = PROD trước khi chạy). Phục hồi: chạy lại nghilam_B_loc_13-12.sql phần sp_CL_CHAMNHANH (bản 5963410D).
   Chạy: DEV ✓ 14/12. PROD: chờ chủ dự án «chạy PROD». */

/* CHẶN DÒ MÃ: GIỮ NGUYÊN giới hạn, THÊM báo người quản lý + nhắc người dùng (12/12/2026, chủ dự án) — DOMA-1212
   Giữ: ≥ 10 lần sai (mã sai / tra cứu SĐT-CCCD sai) trên cùng IP trong 10 phút → khoá tạm (THROW 51301).
   Thêm:
   - Lần khoá đầu (một lần / IP / 10 phút): ghi CL_CHAMNHANH_LOG CachCham 'TB', KetQua 'KHOA' (không tính vào giới hạn) + chuông cho người
     có thẩm quyền dự án: thông báo RIÊNG mức khẩn, Url chấm công (&sk=khoatam) → tự bật ở cửa sổ nhắc nhỏ góc dưới phải (#sbNhac, nhóm «quan trọng»),
     không bị gộp vào «N ngày chờ kiểm tra»; đuôi SĐT đã thử + gợi ý kiểm tra hồ sơ / điểm danh hộ / đổi mã QR nếu bị dò.
   - Người dùng: lời khoá ghi rõ còn khoảng mấy phút, kiểm tra gì, báo ai («đã được thông báo»).
   - Sai SĐT/CCCD (51332): còn ≤ 5 lần thì nhắc «Còn N lần thử trước khi bị khoá tạm 10 phút».
   Không đổi FE / BE (trang QR hiện nguyên văn lời lỗi). Vá chuỗi trên định nghĩa sống (vachuoi_doma_baoquanly_12-12.py), bản gốc 161D9833.
   Phục hồi: _saoluu_sp_CL_CHAMNHANH_truoc_doma_12-12.sql.
   Đã chạy: DEV 12/12/2026 (sau vá md5 AC5B3E0F; thử 12 lần sai cùng IP: nhắc «Còn 5…1 lần», lần 11 khoá + lời rõ, 1 dòng KHOA, thông báo khẩn riêng cho người có thẩm quyền dự án; dữ liệu thử đã dọn)  ·  PROD ✓ 12/12 («chạy PROD»; trước 161D9833, sau md5 DEV = PROD AC5B3E0F)
*/

/* CỔNG JSON: @iNguoi = tài khoản đăng nhập (trống = trang công khai). Lệnh:
   CÔNG KHAI (chỉ bằng token):  qr-xem | qr-cham | qr-khai           (Token = thẻ QR cá nhân, hoặc ThietBi = điện thoại đã khoá + Hash)
                                diem-xem | diem-tim | diem-kichhoat | diem-dangky   (Diem = QR điểm chấm công dự án)
   CÁ NHÂN (tài khoản):         toi | toi-cham | toi-khai
   NGƯỜI CÓ THẨM QUYỀN:         duan | ds | cham | vitri | the-ds | the-cap | the-thuhoi | diem-the | log
                                dd-ds | dd-luu (điểm danh nhanh cả tổ) | tk-ds | tk-ct (chứng từ tự khai) | tk-duyet | tk-tuchoi (duyệt tự chấm / tự khai)
                                dk-ds | dk-anh | dk-duyet | dk-tuchoi (nhân sự mới đăng ký) | tb-go (gỡ khoá điện thoại) */
/* 09/12/2026 — GỘP LẠI CÁC NHÁNH BỊ MẤT 08/12 (gop_lai_hoiquy_chamnhanh_09-12.sql): uq-* (uỷ quyền nhiều cấp) · the-han · the-ma ·
   dd-anh · dx-ds/dx-duyet/dx-tuchoi · qr-dx · toi-dx* · diem-dx* · fn_HT_LaCeo · điểm danh Muộn — trên nền bản đang chạy (giữ vitri-ds/them/xoa
   nhiều điểm, thời vụ đình chỉ/phản hồi 08/12, TUKHAI_LS + CHICANTEN 09/12). Gộp 3 chiều: gốc = chamnhanh_thoivu_04-12.sql (git 07/12). */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH
    @iLenh    VARCHAR(30),
    @iJson    NVARCHAR(MAX) = NULL,
    @iNguoi   NVARCHAR(100) = NULL,
    @iIP      VARCHAR(64) = NULL,
    @iThietBi NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @kq NVARCHAR(MAX), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    DECLARE @CaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.CaId'));
    DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
    DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac')));
    IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
    SET @iIP = LEFT(@iIP, 64); SET @iThietBi = LEFT(@iThietBi, 400);
    IF @CaId IS NULL SELECT TOP 1 @CaId = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @Hash VARCHAR(64) = LEFT(LOWER(ISNULL(JSON_VALUE(@j, '$.Hash'), '')), 64);

    /* =============================== CÔNG KHAI =============================== */
    IF @iLenh LIKE 'qr-%' OR (@iLenh LIKE 'diem-%' AND @iLenh <> 'diem-the') OR @iLenh LIKE 'ql-%'   -- ql-*: người quản lý được CEO phân công, quét mã (không tài khoản)
    BEGIN
        -- chặn dò mã: IP có ≥ 10 lần mã sai / tra cứu sai trong 10 phút
        IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                 AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM')) >= 10
        BEGIN
            -- 12/12 DOMA-1212 (chủ dự án): GIỮ giới hạn; khoá tạm thì BÁO người quản lý dự án (một lần / IP / 10 phút) + nói rõ cho người dùng còn bao lâu, làm gì
            DECLARE @DmDa UNIQUEIDENTIFIER, @DmMo INT, @DmSdt NVARCHAR(100), @DmMsg NVARCHAR(600);
            SELECT TOP 1 @DmDa = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND Token = LEFT(ISNULL(JSON_VALUE(@j, '$.Diem'), ''), 64) AND ISNULL(JSON_VALUE(@j, '$.Diem'), '') <> '';
            IF @DmDa IS NULL SELECT TOP 1 @DmDa = DuAnId FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND KetQua = 'TUCHOI' AND DuAnId IS NOT NULL AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) ORDER BY Id DESC;
            SELECT @DmMo = DATEDIFF(MINUTE, GETDATE(), DATEADD(MINUTE, 10, MIN(x.ThoiGian))) + 1
            FROM (SELECT TOP 10 ThoiGian FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                  AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM') ORDER BY ThoiGian DESC) x;
            IF @DmMo IS NULL OR @DmMo < 1 SET @DmMo = 1; IF @DmMo > 10 SET @DmMo = 10;
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND CachCham = 'TB' AND KetQua = 'KHOA' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()))
            BEGIN
                SET @DmSdt = STUFF((SELECT DISTINCT N', …' + RIGHT(LyDo, 3) FROM dbo.CL_CHAMNHANH_LOG
                                    WHERE IP = @iIP AND KetQua = 'TUCHOI' AND LyDo LIKE N'Tra cứu: không khớp SĐT %' AND ThoiGian > DATEADD(MINUTE, -10, GETDATE())
                                    FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'');
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'KHOA', LEFT(N'Khoá tạm ' + CAST(@DmMo AS NVARCHAR(5)) + N' phút: nhập sai SĐT / CCCD ≥ 10 lần trong 10 phút' + ISNULL(N' (đuôi SĐT đã thử: ' + @DmSdt + N')', N''), 300),
                        @DmDa, @HomNay, @iIP, @iThietBi, N'Khoá tạm do nhập sai nhiều lần');
                IF @DmDa IS NOT NULL
                BEGIN TRY
                    -- thông báo RIÊNG mức khẩn (bad) + Url chấm công → «quan trọng»: tự bật trong cửa sổ nhắc nhỏ góc dưới phải (#sbNhac) của người quản lý,
                    -- không bị gộp / ghi đè bởi thông báo «N ngày chờ kiểm tra» (Url có &sk=khoatam)
                    DECLARE @DmDen TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
                    INSERT @DmDen SELECT DISTINCT t.UserId FROM dbo.fn_DUAN_NguoiThamQuyen(@DmDa, @HomNay) t WHERE t.ChiDoiTac = 0 AND t.UserId IS NOT NULL;
                    INSERT @DmDen SELECT DISTINCT a.Id FROM dbo.TAIKHOAN a JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.NhanSuId = a.NhanSuId AND q.TrangThai = 1 AND q.Quyen & 4 = 4 AND (q.DuAnId IS NULL OR q.DuAnId = @DmDa)
                    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND NOT EXISTS (SELECT 1 FROM @DmDen d WHERE d.UserId = a.Id);
                    DELETE FROM @DmDen WHERE dbo.fn_DUAN_TB_CheDo(UserId, @DmDa, 'DAYDU') = 'TAT';
                    IF NOT EXISTS (SELECT 1 FROM @DmDen) INSERT @DmDen SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
                    DECLARE @DmMa NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DmDa);
                    DECLARE @DmTd NVARCHAR(300) = LEFT(N'⚠ Chấm công QR ' + ISNULL(@DmMa, N'') + N': khoá tạm do nhập sai SĐT / CCCD nhiều lần', 300);
                    DECLARE @DmNd NVARCHAR(MAX) = (SELECT Nd = N'Lúc ' + CONVERT(VARCHAR(5), GETDATE(), 108) + N' một điện thoại / mạng hiện trường nhập sai SĐT hoặc 4 số cuối CCCD 10 lần trong 10 phút nên bị khoá tạm ~'
                        + CAST(@DmMo AS NVARCHAR(5)) + N' phút' + ISNULL(N' (đuôi SĐT đã thử: ' + @DmSdt + N')', N'')
                        + N'. Có thể người lao động nhớ sai hoặc hồ sơ sai SĐT / CCCD: kiểm tra, sửa hồ sơ hoặc điểm danh hộ. Nếu không phải người của dự án → có thể có người dò mã, cân nhắc đổi mã QR điểm chấm công.',
                        Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @DmTd, @DmNd,
                           N'/ChamCongChinhLy?chamnhanh=1&tab=duyet&duAnId=' + LOWER(CAST(@DmDa AS VARCHAR(36))) + N'&sk=khoatam', 'bad', 0, 0, GETDATE(), N'chamnhanh', GETDATE()
                    FROM @DmDen d;
                END TRY
                BEGIN CATCH END CATCH   -- thông báo lỗi không được làm hỏng lời khoá
            END
            SET @DmMsg = N'Bạn đã nhập sai số điện thoại / 4 số cuối CCCD quá nhiều lần nên tạm khoá. Thử lại sau khoảng ' + CAST(@DmMo AS NVARCHAR(5))
                       + N' phút. Kiểm tra lại số điện thoại đã đăng ký và 4 số cuối CCCD; nếu vẫn không được, báo người quản lý chấm công'
                       + CASE WHEN @DmDa IS NOT NULL THEN N' (đã được thông báo).' ELSE N'.' END;
            THROW 51301, @DmMsg, 1;
        END
        DECLARE @tok VARCHAR(64), @TheId UNIQUEIDENTIFIER, @NsQ UNIQUEIDENTIFIER, @DkQ UNIQUEIDENTIFIER, @DaQ UNIQUEIDENTIFIER, @Lech BIT = 0, @Cach VARCHAR(10) = 'QR';
        DECLARE @DiemId UNIQUEIDENTIFIER, @DaDiem UNIQUEIDENTIFIER, @HanTu DATE, @HanDen DATE, @HanMsg NVARCHAR(400), @LaTB BIT = 0;
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Diem'), ''))));
        IF @iLenh LIKE 'diem-%' OR (@iLenh LIKE 'ql-%' AND @tok <> '')
        BEGIN
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%' SELECT @DiemId = Id, @DaDiem = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'DIEM';
            IF @DiemId IS NULL
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', N'Mã điểm chấm công không hợp lệ', @iIP, @iThietBi, @u);
                THROW 51307, N'Mã QR điểm chấm công không hợp lệ hoặc đã đổi. Hỏi người quản lý mã mới.', 1;
            END
            -- 06/12 THỜI HẠN: mã điểm ngoài thời hạn hiệu lực → báo rõ, không cho chấm
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @DiemId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR điểm chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn hoặc lấy mã mới.'
                                   ELSE N'Mã QR điểm chấm công chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng mã này.' END;
                -- 06/12 (lượt 7): ghi kèm người giữ điện thoại đã khoá (nếu có) để quản lý biết AI đang bị chặn (tab Nhật ký)
                DECLARE @HanNs UNIQUEIDENTIFIER, @HanDk UNIQUEIDENTIFIER, @HanTb VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
                IF LEN(@HanTb) = 40 AND @HanTb NOT LIKE '%[^0-9a-f]%'
                    SELECT TOP 1 @HanNs = NhanSuId, @HanDk = CASE WHEN NhanSuId IS NULL THEN DangKyId END FROM dbo.CL_CHAMNHANH_THE WHERE Token = @HanTb AND TrangThai = 1 AND Loai = 'THIETBI';
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã điểm ngoài thời hạn: ' + @HanMsg, 300), @HanNs, @HanDk, @DaDiem, @DiemId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
            SET @Cach = 'DIEM';
        END
        -- danh tính: thẻ QR cá nhân (Token) hoặc điện thoại đã khoá (ThietBi)
        SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Token'), ''))));
        IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
            SELECT @TheId = Id, @NsQ = NhanSuId, @DaQ = DuAnId FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'CANHAN';
        -- 06/12 THỜI HẠN: thẻ QR riêng ngoài thời hạn hiệu lực
        IF @TheId IS NOT NULL
        BEGIN
            SELECT @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Thẻ QR chấm công của bạn đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ người quản lý để gia hạn hoặc cấp thẻ mới.'
                                   ELSE N'Thẻ QR chấm công của bạn chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'. Chưa chấm công được bằng thẻ này.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('QR', 'TUCHOI', LEFT(N'Thẻ ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51356, @HanMsg, 1;
            END
        END
        IF @TheId IS NULL
        BEGIN
            SET @tok = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.ThietBi'), ''))));
            IF LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
                SELECT @TheId = Id, @NsQ = NhanSuId, @DkQ = CASE WHEN NhanSuId IS NULL THEN DangKyId END, @DaQ = DuAnId,
                       @Lech = CASE WHEN ISNULL(HardwareHash, '') <> '' AND HardwareHash <> @Hash THEN 1 ELSE 0 END
                FROM dbo.CL_CHAMNHANH_THE WHERE Token = @tok AND TrangThai = 1 AND Loai = 'THIETBI';
            IF @TheId IS NOT NULL AND @Cach = 'QR' SET @Cach = 'DIEM';
            IF @TheId IS NOT NULL SET @LaTB = 1;
        END
        IF @DaDiem IS NOT NULL SET @DaQ = @DaDiem;   -- quét QR điểm của dự án nào thì chấm vào dự án đó
        -- 06/12 THỜI HẠN: điện thoại đã khoá chấm thẳng (không quét mã) — mã điểm đang dùng của dự án ngoài thời hạn thì không cho chấm / khai
        IF @LaTB = 1 AND @DiemId IS NULL AND @DaQ IS NOT NULL AND @iLenh IN ('qr-cham', 'diem-cham', 'qr-khai', 'diem-khai')
        BEGIN
            SELECT @HanTu = NULL, @HanDen = NULL;
            SELECT TOP 1 @HanTu = HieuLucTu, @HanDen = HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC;
            IF @HanDen < @HomNay OR @HanTu > @HomNay
            BEGIN
                SET @HanMsg = CASE WHEN @HanDen < @HomNay THEN N'Mã QR chấm công của dự án đã hết hạn ngày ' + CONVERT(VARCHAR(10), @HanDen, 103) + N'. Liên hệ quản lý dự án để gia hạn.'
                                   ELSE N'Mã QR chấm công của dự án chỉ có hiệu lực từ ngày ' + CONVERT(VARCHAR(10), @HanTu, 103) + N'.' END;
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham) VALUES ('DIEM', 'TUCHOI', LEFT(N'Mã dự án ngoài thời hạn: ' + @HanMsg, 300), @NsQ, @DkQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51355, @HanMsg, 1;
            END
        END
        -- CHỐNG CHẤM HỘ — 12/12 DUNG-CHUNG-MAY-1212 (chủ dự án): nhiều người lao động được DÙNG CHUNG một điện thoại → chỉ cảnh báo + ghi nhật ký «Dùng chung máy»;
        --   Cấu hình chung khoá CL_DUNGCHUNG_MAY {"Bat":false} → chặn chấm công như cũ (51338). Không nới xác minh SĐT + CCCD, hạn QR, GPS, ảnh.
        DECLARE @DcmTen NVARCHAR(400) = CASE WHEN @NsQ IS NOT NULL AND @Hash <> '' AND (@iLenh LIKE '%cham' OR @iLenh LIKE '%khai' OR @iLenh LIKE '%xem')
                                             THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsQ) END;
        IF @iLenh LIKE '%cham' AND @DcmTen IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
            THROW 51338, N'Điện thoại này vừa chấm công cho người khác trong 12 giờ qua. Mỗi người chấm bằng điện thoại của mình — nhờ người quản lý chấm hộ nếu hết pin / hỏng máy.', 1;
        -- người quản lý (đang đăng nhập, có phân quyền) quét mã chung: kèm lối mở Điểm danh / Duyệt của dự án này
        --   (có tài khoản đang đăng nhập → mở popup hệ thống; không tài khoản nhưng được CEO phân công → mở quản lý ngay trên trang quét mã)
        DECLARE @QL TINYINT = CASE WHEN @DaDiem IS NULL THEN 0 WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaDiem)
                                   WHEN @NsQ IS NOT NULL AND @TheId IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaDiem) ELSE 0 END;
        DECLARE @ThemQL NVARCHAR(MAX) = CASE WHEN @QL > 0 THEN (SELECT @QL AS QuanLy, LOWER(CAST(@DaDiem AS VARCHAR(36))) AS DuAnId, CASE WHEN @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END;
        IF @TheId IS NOT NULL AND @DkQ IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ AND TrangThai IN (0, 3) AND DuAnId = @DaQ)
            SELECT @TheId = NULL, @DkQ = NULL;
        -- điện thoại của người đã bị TỪ CHỐI tham gia: báo lý do mỗi lần quét (không cho chấm, không đăng ký lại)
        IF @TheId IS NULL AND LEN(@tok) = 40 AND @tok NOT LIKE '%[^0-9a-f]%'
        BEGIN
            DECLARE @TcTen NVARCHAR(200), @TcLyDo NVARCHAR(300), @TcDa UNIQUEIDENTIFIER, @TcLuc DATETIME, @TcDinhChi BIT = 0;
            SELECT TOP 1 @TcTen = k.HoTen, @TcLyDo = CASE WHEN k.TrangThai = 8 THEN k.LyDoDinhChi ELSE k.LyDo END, @TcDa = k.DuAnId,
                         @TcLuc = CASE WHEN k.TrangThai = 8 THEN k.NgayDinhChi ELSE k.NgayDuyet END, @TcDinhChi = CASE WHEN k.TrangThai = 8 THEN 1 ELSE 0 END
            FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = x.DangKyId
            WHERE x.Token = @tok AND x.Loai = 'THIETBI' AND k.TrangThai IN (8, 9) AND (@DaDiem IS NULL OR k.DuAnId = @DaDiem);
            IF @TcTen IS NOT NULL
            BEGIN
                SELECT (SELECT 1 AS TuChoi, @TcDinhChi AS DinhChi, @TcTen AS HoTen, @TcLyDo AS LyDo, CONVERT(VARCHAR(10), @TcLuc, 103) AS Ngay, d.TenDuAn, d.MaDuAn
                        FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @TcDa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
        END
        -- 13/12 NGHI-LAM-1312: thẻ riêng / mã điểm của người đã nghỉ ở dự án (người quản lý khoá chấm công) → báo rõ lý do, không chấm / khai
        IF @NsQ IS NOT NULL AND @DaQ IS NOT NULL AND @iLenh IN ('qr-cham', 'qr-khai', 'qr-xem', 'diem-cham', 'diem-khai', 'diem-xem')
        BEGIN
            DECLARE @NghiMsg NVARCHAR(300) = dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsQ, @HomNay);
            IF @NghiMsg IS NOT NULL
            BEGIN
                IF @iLenh NOT LIKE '%xem'
                    INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, IP, ThietBi, NguoiCham)
                    VALUES (CASE WHEN @iLenh LIKE 'diem-%' THEN 'DIEM' ELSE 'QR' END, 'TUCHOI', LEFT(@NghiMsg, 300), @NsQ, @DkQ, @DaQ, @TheId, @iIP, @iThietBi, @u);
                THROW 51391, @NghiMsg, 1;
            END
        END
        IF @TheId IS NOT NULL AND @NsQ IS NOT NULL AND @DaDiem IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsQ)
           AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsQ AS VARCHAR(36)), @DaQ) = 0
            THROW 51308, N'Bạn chưa có trong danh sách nhân lực của dự án này. Liên hệ người quản lý.', 1;

        /* ---- 08/12: PHẢN HỒI 2 CHIỀU phía NGƯỜI LAO ĐỘNG (xem tin quản lý + gửi phản hồi), xác định theo thẻ ---- */
        IF @iLenh IN ('qr-ph-xem', 'qr-ph-noi')
        BEGIN
            IF @NsQ IS NULL AND @DkQ IS NULL THROW 51369, N'Chưa xác định được bạn — quét lại thẻ.', 1;
            IF @iLenh = 'qr-ph-noi'
            BEGIN
                DECLARE @phwNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
                IF @phwNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
                INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocNL)
                SELECT @DaQ, @NsQ, @DkQ, 'NL', (SELECT TOP 1 HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND Id = @DkQ)) AND DuAnId = @DaQ ORDER BY NgayTao DESC), LEFT(@phwNd, 1000), 1;
            END
            UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocNL = 1 WHERE DuAnId = @DaQ AND VaiTro = 'QL' AND DaDocNL = 0 AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ));
            SELECT (SELECT VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui FROM dbo.CL_CHAMNHANH_PHANHOI
                    WHERE DuAnId = @DaQ AND ((@NsQ IS NOT NULL AND NhanSuId = @NsQ) OR (@DkQ IS NOT NULL AND DangKyId = @DkQ)) ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
        END

        /* ---- NGƯỜI QUẢN LÝ KHÔNG TÀI KHOẢN (CEO phân công) — điện thoại đã khoá với hồ sơ: dùng lệnh quản lý của dự án theo đúng quyền được giao ---- */
        IF @iLenh LIKE 'ql-%'
        BEGIN
            IF @TheId IS NULL OR @NsQ IS NULL THROW 51380, N'Điện thoại chưa xác nhận người quản lý — quét mã dự án và xác nhận SĐT + 4 số cuối CCCD trước.', 1;
            SET @iLenh = SUBSTRING(@iLenh, 4, 30);
            IF @iLenh NOT IN ('duan', 'tq', 'dd-ds', 'dd-luu', 'dd-anh', 'dx-ds', 'dx-duyet', 'dx-tuchoi', 'ds', 'cham', 'vitri', 'tk-ds', 'tk-ct', 'tk-duyet', 'tk-tuchoi', 'dk-ds', 'dk-anh', 'dk-duyet', 'dk-tuchoi', 'anh-ngay', 'anh-log', 'anh-bat', 'log', 'hau-kiem', 'chot-ds', 'uq-ds', 'uq-tim', 'uq-cap', 'uq-thuhoi')
                THROW 51319, N'Lệnh không hợp lệ.', 1;
            SET @u = N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36)));
            IF @DuAnId IS NULL SET @DuAnId = @DaDiem;
            GOTO CanTaiKhoan;
        END

        /* ---- QR điểm: chưa định danh → trả danh sách tổ trưởng cho bước đăng ký ---- */
        IF @iLenh = 'diem-xem' AND @TheId IS NULL
        BEGIN
            SELECT (SELECT 1 AS CanDinhDanh, d.TenDuAn, d.MaDuAn, JSON_QUERY(@ThemQL) AS Them,
                           JSON_QUERY(ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
                                              WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE dd.Id = @DaQ
                                              -- 07/12 Đợt 3: người CEO phân công quản lý chấm công dự án này (người thực sự duyệt đăng ký) — trước đây bị sót
                                              UNION SELECT CAST(t.Id AS VARCHAR(36)), t.HoTen, N'Quản lý chấm công' FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                                              WHERE q.DuAnId = @DaQ AND q.TrangThai = 1 AND (q.Quyen & 4) = 4
                                                AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)
                                              ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]')) AS ToTruong
                    FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        /* ---- LUỒNG 1: tra SĐT + 4 số cuối CCCD (định danh kép) ---- */
        IF @iLenh IN ('diem-tim', 'diem-kichhoat')
        BEGIN
            DECLARE @Sdt VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @C4 VARCHAR(4) = RIGHT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.CCCD4'), ''))), 4);
            IF @Sdt IS NULL OR LEN(@Sdt) < 9 OR LEN(@C4) <> 4 THROW 51330, N'Nhập đủ số điện thoại và 4 số cuối CCCD.', 1;
            DECLARE @NsT UNIQUEIDENTIFIER, @SoKhop INT;
            -- khớp cả hai; nhiều hồ sơ khớp thì ưu tiên người có trong nhân lực dự án này
            DECLARE @khop TABLE (Id UNIQUEIDENTIFIER, TrongDA BIT);
            INSERT @khop SELECT t.Id, CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id)
                                             OR dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DaQ) > 0
                                             OR dbo.fn_CL_CHAMNHANH_TkCongTy(t.Id) IS NOT NULL THEN 1 ELSE 0 END   -- nhân viên công ty: quét mã mọi dự án
            FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) = @Sdt AND RIGHT(LTRIM(RTRIM(t.CCCD)), 4) = @C4;
            IF (SELECT COUNT(*) FROM @khop WHERE TrongDA = 1) >= 1 DELETE @khop WHERE TrongDA = 0;
            SELECT @SoKhop = COUNT(*), @NsT = MAX(CAST(Id AS VARCHAR(36))) FROM @khop;
            IF ISNULL(@SoKhop, 0) = 0
            BEGIN
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, IP, ThietBi) VALUES ('DIEM', 'TUCHOI', N'Tra cứu: không khớp SĐT ' + RIGHT(@Sdt, 3), @DaQ, @iIP, @iThietBi);
                IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE SDT = @Sdt AND TrangThai IN (0, 3)) THROW 51331, N'Số điện thoại này đã đăng ký và đang chờ duyệt.', 1;
                IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @Sdt)
                BEGIN
                    -- 12/12 DOMA-1212: nhắc còn mấy lần trước khi khoá tạm
                    DECLARE @DmCon INT = 10 - (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @iIP AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND KetQua = 'TUCHOI'
                                               AND (TheId IS NULL OR LyDo LIKE N'Tra cứu:%') AND CachCham IN ('QR', 'DIEM'));
                    DECLARE @DmMs2 NVARCHAR(400) = N'Số điện thoại và 4 số cuối CCCD không khớp hồ sơ.'
                        + CASE WHEN @iIP IS NOT NULL AND @DmCon BETWEEN 1 AND 5 THEN N' Còn ' + CAST(@DmCon AS NVARCHAR(5)) + N' lần thử trên máy / mạng này trước khi bị khoá tạm 10 phút — kiểm tra kỹ 4 số cuối CCCD.'
                               WHEN @iIP IS NOT NULL AND @DmCon <= 0 THEN N' Máy / mạng này sẽ bị khoá tạm 10 phút; người quản lý chấm công đã được thông báo nếu tiếp tục sai.' ELSE N'' END;
                    THROW 51332, @DmMs2, 1;
                END
                SELECT (SELECT 1 AS ChuaCo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            IF @SoKhop > 1 THROW 51333, N'Có nhiều hồ sơ trùng thông tin. Liên hệ người quản lý.', 1;
            IF dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsT, @HomNay) IS NOT NULL   -- 13/12 NGHI-LAM-1312
            BEGIN DECLARE @NghiMsg2 NVARCHAR(300) = dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsT, @HomNay); THROW 51392, @NghiMsg2, 1; END
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) WHERE NhanSuId = @NsT) AND dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) = 0
               AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsT) IS NULL
                THROW 51334, N'Hồ sơ của bạn chưa được phân vào dự án này. Liên hệ người quản lý.', 1;
            -- đổi điện thoại / xoá lịch sử trình duyệt: KHÔNG chặn — cho kích hoạt lại, gắn cờ «Đổi thiết bị» để tổ trưởng kiểm tra 1 lần
            --   DUNG-CHUNG-MAY-1212: thẻ cũ nằm trên CHÍNH điện thoại này (cùng mã máy) → kích hoạt lại không phải «đổi thiết bị» (nhiều người dùng chung máy, đổi qua lại)
            DECLARE @DoiTB BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT
                                                     AND NOT (@Hash <> '' AND ISNULL(HardwareHash, '') = @Hash)) THEN 1 ELSE 0 END;
            -- chống chấm hộ → DUNG-CHUNG-MAY-1212: mặc định chỉ cảnh báo «dùng chung máy»; Cấu hình chung CL_DUNGCHUNG_MAY {"Bat":false} thì chặn như cũ
            DECLARE @DcmTen2 NVARCHAR(400) = CASE WHEN @Hash <> '' THEN dbo.fn_CL_CHAMNHANH_DungChungMay(@Hash, @NsT) END;
            IF @DcmTen2 IS NOT NULL AND dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 0
                THROW 51338, N'Điện thoại này vừa dùng chấm công cho người khác trong 12 giờ qua. Mỗi người dùng điện thoại của mình.', 1;
            IF @iLenh = 'diem-tim'
            BEGIN
                SELECT (SELECT 1 AS TimThay, t.HoTen, t.MaNhanSu AS MaNV, @DoiTB AS DoiThietBi, @DcmTen2 AS DungChungMay, (SELECT TOP 1 nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id) AS VaiTro, d.TenDuAn, d.MaDuAn FROM dbo.THONGTINNHANSU t, dbo.DUAN_QUANLYDUAN d WHERE t.Id = @NsT AND d.Id = @DaQ FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
                RETURN;
            END
            -- xác nhận + ảnh chân dung gốc → khoá vào điện thoại này
            DECLARE @j2 VARCHAR(MAX) = (SELECT AnhMat FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat'));   -- JSON_VALUE cắt ở 4000 ký tự
            DECLARE @AnhMat VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@j2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhMat) < 3000 SET @AnhMat = NULL;   -- kích hoạt nhanh: không bắt chụp ảnh (mỗi lượt chấm đã chụp ảnh tại chỗ)
            IF DATALENGTH(@AnhMat) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @TokTB VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @TbMoi UNIQUEIDENTIFIER = NEWID();
            BEGIN TRAN;
            /* 14/12 KÍCH HOẠT TRÙNG (chủ dự án): bấm «Đúng, lưu vào máy này» nhiều lần cùng lúc → mỗi lần thu hồi thẻ lần trước, máy giữ nhầm thẻ đã thu hồi (51302).
               Khoá theo người (UPDLOCK + HOLDLOCK) rồi: thẻ điện thoại còn hiệu lực của người này vừa cấp ≤ 120 giây, cùng máy, cùng dự án → dùng lại, không cấp thẻ mới. */
            DECLARE @TbVua UNIQUEIDENTIFIER, @TokVua VARCHAR(40);
            SELECT TOP 1 @TbVua = Id, @TokVua = Token FROM dbo.CL_CHAMNHANH_THE WITH (UPDLOCK, HOLDLOCK)
            WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT AND NgayCap >= DATEADD(SECOND, -120, GETDATE())
              AND ISNULL(HardwareHash, '') = ISNULL(NULLIF(@Hash, ''), '') AND DuAnId = @DaQ
            ORDER BY NgayCap DESC;
            IF @TbVua IS NOT NULL
                SELECT @TbMoi = @TbVua, @TokTB = @TokVua, @DoiTB = 0;
            ELSE
            BEGIN
            -- DUNG-CHUNG-MAY-1212: thẻ cũ cùng máy cũng thu hồi (mỗi người một thẻ điện thoại đang dùng), không báo «đổi thiết bị»
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = CASE WHEN @DoiTB = 1 THEN N'doi-thiet-bi' ELSE N'kich-hoat-lai' END,
                   LyDoThuHoi = CASE WHEN @DoiTB = 1 THEN N'Kích hoạt lại trên điện thoại khác' ELSE N'Kích hoạt lại trên cùng điện thoại' END
            WHERE Loai = 'THIETBI' AND TrangThai = 1 AND NhanSuId = @NsT;
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, NhanSuId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbMoi, 'THIETBI', @NsT, @DaQ, @TokTB, N'tu-kich-hoat', NULLIF(@Hash, ''), @Sdt);
            IF @AnhMat IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, Data) VALUES ('CHANDUNG', @NsT, @TbMoi, @AnhMat);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, CanhBao)
            VALUES ('DIEM', 'OK', CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị: kích hoạt lại (SĐT + CCCD)' ELSE N'Kích hoạt điện thoại (định danh SĐT + CCCD)' END, @NsT, @DaQ, @TbMoi, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    CASE WHEN @DoiTB = 1 THEN N'Đổi thiết bị' END);
            IF @DcmTen2 IS NOT NULL
                INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, IP, ThietBi, CanhBao)
                VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (xác nhận SĐT + CCCD) — 12 giờ qua máy này đã dùng cho: ' + @DcmTen2, 300), @NsT, @DaQ, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
            END
            COMMIT;
            IF @DoiTB = 1
            BEGIN
                DECLARE @SkTB NVARCHAR(300) = (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsT) + N' ĐỔI THIẾT BỊ (kích hoạt lại trên điện thoại khác) — kiểm tra lại 1 lần';
                EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkTB, @u;
            END
            DECLARE @QL1 TINYINT = CASE WHEN @u IS NOT NULL THEN dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaQ) ELSE dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(@NsT AS VARCHAR(36)), @DaQ) END;
            DECLARE @Them1 NVARCHAR(MAX) = (SELECT @TokTB AS ThietBi, NULLIF(@QL1, 0) AS QuanLy, CASE WHEN @QL1 > 0 THEN LOWER(CAST(@DaQ AS VARCHAR(36))) END AS DuAnId,
                                                   CASE WHEN @QL1 > 0 AND @u IS NULL THEN 1 END AS KhongTaiKhoan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', @NsT, NULL, @DaQ, @TbMoi, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them1;
            RETURN;
        END

        /* ---- LUỒNG 2: đăng ký nhân sự mới (tạm duyệt) ---- */
        IF @iLenh = 'diem-dangky'
        BEGIN
            DECLARE @HoTenDk NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdtDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CccdDk VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @ToTr UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HoTenDk) < 4 OR CHARINDEX(N' ', @HoTenDk) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdtDk IS NULL OR LEN(@SdtDk) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CccdDk IS NULL OR LEN(@CccdDk) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            IF @ToTr IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @ToTr AND ISNULL(IsDeleted, 0) = 0) THROW 51343, N'Người quản lý không hợp lệ.', 1;
            /* DANGKY-LECH-1612 (16/12/2026, chủ dự án «cho phép luôn, không chặn nhưng cảnh báo»): quản lý nhập tay sai SĐT → «Xác nhận hồ sơ» không khớp, đăng ký mới lại bị chặn 51344, người lao động không có lối vào.
               Nay chỉ chặn khi «Xác nhận hồ sơ» CHẮC CHẮN vào được (khớp cả SĐT + CCCD, đang thuộc dự án). Còn lại cho đăng ký + chấm tạm; lúc duyệt ghép vào hồ sơ cùng CCCD và hỏi người duyệt. */
            DECLARE @NsTrDk UNIQUEIDENTIFIER, @CbDk NVARCHAR(300);
            SELECT TOP 1 @NsTrDk = Id, @CbDk = CASE WHEN ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai), '') <> @SdtDk THEN N'CCCD đã có hồ sơ ' + ISNULL(MaNhanSu, N'') + N', SĐT hồ sơ ghi khác (' + ISNULL(NULLIF(SoDienThoai, N''), N'trống') + N')'
                                                    ELSE N'CCCD đã có hồ sơ ' + ISNULL(MaNhanSu, N'') + N', chưa phân vào dự án này' END
            FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CccdDk ORDER BY NgayTao;
            IF @NsTrDk IS NOT NULL AND dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsTrDk, @HomNay) IS NOT NULL   -- đang khoá «Nghỉ»: không đi vòng bằng đăng ký mới
            BEGIN DECLARE @NghiMsgDk NVARCHAR(300) = dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsTrDk, @HomNay); THROW 51392, @NghiMsgDk, 1; END
            IF EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) = @SdtDk AND dbo.fn_CL_CHAMNHANH_SoDT(t.CCCD) = @CccdDk
                         AND (EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DaQ, @HomNay) nl WHERE nl.NhanSuId = t.Id) OR dbo.fn_CL_CHAMNHANH_Quyen(N'ns:' + CAST(t.Id AS VARCHAR(36)), @DaQ) > 0 OR dbo.fn_CL_CHAMNHANH_TkCongTy(t.Id) IS NOT NULL))
                THROW 51344, N'Bạn đã có hồ sơ trong dự án này — bấm «Quay lại», nhập số điện thoại và 4 số cuối CCCD để vào luôn, không cần đăng ký mới.', 1;
            IF @NsTrDk IS NULL AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SdtDk)
                SET @CbDk = N'SĐT đang thuộc hồ sơ khác';
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai IN (0, 3) AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã đăng ký, đang chờ duyệt.', 1;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE TrangThai = 9 AND DuAnId = @DaQ AND (SDT = @SdtDk OR CCCD = @CccdDk))
                THROW 51348, N'Đăng ký với số điện thoại / CCCD này đã bị từ chối tham gia dự án. Liên hệ người quản lý nếu có nhầm lẫn.', 1;
            -- 12/12 DANGKY-IP-1212 (chủ dự án): cả tổ đăng ký mới trên MỘT điện thoại / cùng mạng hiện trường → nới giới hạn theo IP:
            --   cho dùng chung máy (CL_DUNGCHUNG_MAY.Bat ≠ false) = $.DangKyMoiIPGio (mặc định 30 / giờ); chặn dùng chung = 5 / giờ như cũ.
            DECLARE @GhDkIP INT = CASE WHEN dbo.fn_CL_CHAMNHANH_ChoDungChungMay() = 1
                                       THEN ISNULL(TRY_CONVERT(INT, JSON_VALUE((SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_DUNGCHUNG_MAY' AND ISJSON(GiaTri) = 1), '$.DangKyMoiIPGio')), 30)
                                       ELSE 5 END;
            IF @GhDkIP < 1 SET @GhDkIP = 1;
            IF @iIP IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY WHERE IP = @iIP AND NgayTao > DATEADD(HOUR, -1, GETDATE())) >= @GhDkIP
                THROW 51346, N'Thiết bị / mạng này đã đăng ký quá nhiều lần trong 1 giờ. Thử lại sau, hoặc nhờ người quản lý thêm người lao động.', 1;
            DECLARE @b1 VARCHAR(MAX), @b2 VARCHAR(MAX);
            SELECT @b1 = AnhMat, @b2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b1"))', 'VARBINARY(MAX)'),
                    @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b2"))', 'VARBINARY(MAX)');
            IF ISNULL(DATALENGTH(@AnhM), 0) < 3000 OR ISNULL(DATALENGTH(@AnhC), 0) < 3000 THROW 51347, N'Cần chụp ảnh mặt trước CCCD và ảnh chân dung.', 1;
            IF DATALENGTH(@AnhM) > 1500000 OR DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            DECLARE @DkMoi UNIQUEIDENTIFIER = NEWID(), @TbDk UNIQUEIDENTIFIER = NEWID(), @TokDk VARCHAR(40) = LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2));
            BEGIN TRAN;
            INSERT dbo.CL_CHAMNHANH_DANGKY (Id, DuAnId, HoTen, SDT, CCCD, ToTruongId, IP, ThietBi, MaXacNhan, LAT, LON, DoChinhXacM)
            VALUES (@DkMoi, @DaQ, @HoTenDk, @SdtDk, @CccdDk, @ToTr, @iIP, @iThietBi, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @Lat, @Lon, @DoCX);
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DangKyId, DuAnId, Token, NguoiCap, HardwareHash, SDT) VALUES (@TbDk, 'THIETBI', @DkMoi, @DaQ, @TokDk, N'tu-dang-ky', NULLIF(@Hash, ''), @SdtDk);
            INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkMoi, @TbDk, @AnhM), ('CCCD', @DkMoi, @TbDk, @AnhC);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi, LAT, LON, DoChinhXacM, KhoangCachM)
            VALUES ('DIEM', 'OK', LEFT(N'Đăng ký nhân sự mới (tạm duyệt)' + ISNULL(N' · ' + @CbDk, N''), 300), @DkMoi, @DaQ, @TbDk, @HomNay, @iIP, @iThietBi, @Lat, @Lon, @DoCX,
                    dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DaQ), @Lat, @Lon));
            COMMIT;
            DECLARE @SkDk NVARCHAR(300) = LEFT(N'Nhân sự mới đăng ký: ' + @HoTenDk + N' (SĐT ' + @SdtDk + N') — cần đối chiếu ảnh CCCD' + ISNULL(N' · ' + @CbDk, N''), 300);   -- DANGKY-LECH-1612
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkDk, @u, @ToTr, 1;
            DECLARE @Them2 NVARCHAR(MAX) = (SELECT @TokDk AS ThietBi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkMoi, @DaQ, @TbDk, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @Them2;
            RETURN;
        END

        /* ---- người đăng ký SỬA LẠI đăng ký bị trả về (hoặc đang chờ) — chỉ bằng điện thoại đã khoá với đăng ký đó ---- */
        IF @iLenh = 'diem-sua'
        BEGIN
            IF @TheId IS NULL OR @DkQ IS NULL THROW 51349, N'Không tìm thấy đăng ký trên điện thoại này.', 1;
            DECLARE @HtS NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), @SdS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')),
                    @CcS VARCHAR(20) = dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @TtS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ToTruongId'));
            IF LEN(@HtS) < 4 OR CHARINDEX(N' ', @HtS) = 0 THROW 51340, N'Nhập đầy đủ họ và tên.', 1;
            IF @SdS IS NULL OR LEN(@SdS) NOT BETWEEN 10 AND 11 THROW 51341, N'Số điện thoại không hợp lệ.', 1;
            IF @CcS IS NULL OR LEN(@CcS) NOT IN (9, 12) THROW 51342, N'Số CCCD phải có 12 số (CMND cũ 9 số).', 1;
            -- GHEP-HOSO-1612: giữ nguyên SĐT + CCCD đã đăng ký thì cho gửi lại (quản lý nhập tay hồ sơ sau lúc đăng ký) — lúc duyệt ghép vào hồ sơ có sẵn
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkQ AND SDT = @SdS AND CCCD = @CcS)
            BEGIN   -- DANGKY-LECH-1612: trùng hồ sơ không chặn (lúc duyệt ghép + hỏi người duyệt); chỉ chặn người đang khoá «Nghỉ»
                DECLARE @NsTrS UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CcS ORDER BY NgayTao);
                DECLARE @NghiMsgS NVARCHAR(300) = CASE WHEN @NsTrS IS NOT NULL THEN dbo.fn_CL_NhanLuc_LyDoNghi(@DaQ, @NsTrS, @HomNay) END;
                IF @NghiMsgS IS NOT NULL THROW 51392, @NghiMsgS, 1;
            END
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id <> @DkQ AND TrangThai IN (0, 3) AND (SDT = @SdS OR CCCD = @CcS))
                THROW 51345, N'Số điện thoại hoặc CCCD này đã có đăng ký khác đang chờ duyệt.', 1;
            DECLARE @s1 VARCHAR(MAX), @s2 VARCHAR(MAX);
            SELECT @s1 = AnhMat, @s2 = AnhCCCD FROM OPENJSON(@j) WITH (AnhMat VARCHAR(MAX) '$.AnhMat', AnhCCCD VARCHAR(MAX) '$.AnhCCCD');
            DECLARE @AnhM2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s1"))', 'VARBINARY(MAX)'),
                    @AnhC2 VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@s2"))', 'VARBINARY(MAX)');
            IF DATALENGTH(@AnhM2) > 1500000 OR DATALENGTH(@AnhC2) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
            BEGIN TRAN;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET HoTen = @HtS, SDT = @SdS, CCCD = @CcS, ToTruongId = ISNULL(@TtS, ToTruongId), TrangThai = 0, LyDo = NULL, NguoiDuyet = NULL, NgayDuyet = NULL,
                   LAT = ISNULL(@Lat, LAT), LON = ISNULL(@Lon, LON), DoChinhXacM = CASE WHEN @Lat IS NULL THEN DoChinhXacM ELSE @DoCX END,
                   MaXacNhan = ISNULL(MaXacNhan, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)))
            WHERE Id = @DkQ;
            IF DATALENGTH(@AnhM2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CHANDUNG'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CHANDUNG', @DkQ, @TheId, @AnhM2); END
            IF DATALENGTH(@AnhC2) >= 3000 BEGIN UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkQ AND Loai = 'CCCD'; INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, Data) VALUES ('CCCD', @DkQ, @TheId, @AnhC2); END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, IP, ThietBi) VALUES ('DIEM', 'OK', N'Sửa và gửi lại đăng ký', @DkQ, @DaQ, @TheId, @HomNay, @iIP, @iThietBi);
            COMMIT;
            DECLARE @SkS NVARCHAR(300) = N'Nhân sự mới gửi lại đăng ký đã sửa: ' + @HtS + N' (SĐT ' + @SdS + N')';
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DaQ, @SkS, @u, @TtS, 1;
            EXEC dbo.sp_CL_CHAMNHANH_CaNhan 'xem', NULL, @DkQ, @DaQ, @TheId, 'DIEM', @u, @iIP, @iThietBi, @j, 0, @ThemQL;
            RETURN;
        END

        IF @TheId IS NULL
        BEGIN
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, IP, ThietBi, NguoiCham) VALUES (@Cach, 'TUCHOI', N'Thẻ / thiết bị không hợp lệ hoặc đã thu hồi', @iIP, @iThietBi, @u);
            THROW 51302, N'Thẻ chấm công không hợp lệ hoặc đã bị thu hồi. Liên hệ người quản lý để cấp lại.', 1;
        END
        /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ của người lao động (trang quét mã) → sp_CL_DEXUAT */
        IF @iLenh IN ('qr-dx', 'diem-dx', 'qr-dx-ds', 'diem-dx-ds', 'qr-dx-huy', 'diem-dx-huy')
        BEGIN
            IF @NsQ IS NULL OR @DaQ IS NULL THROW 51481, N'Điện thoại / thẻ chưa gắn với hồ sơ người lao động của dự án — chưa gửi đề xuất được.', 1;
            DECLARE @LenhDx VARCHAR(20) = CASE WHEN @iLenh LIKE '%-ds' THEN 'cua-toi' WHEN @iLenh LIKE '%-huy' THEN 'huy' ELSE 'gui' END;
            DECLARE @NguoiDx NVARCHAR(100) = ISNULL(@u, N'ns:' + LOWER(CAST(@NsQ AS VARCHAR(36))));
            EXEC dbo.sp_CL_DEXUAT @LenhDx, @j, @NguoiDx, @NsQ, @DaQ;
            RETURN;
        END
        -- 06/12 (lượt 6) THỜI HẠN: mã / thẻ đang dùng còn ≤ 7 ngày → báo trước cho người lao động trên trang quét (Them.HanDen / HanLoai: THE | MA)
        DECLARE @HanThe DATE = (SELECT HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Id = @TheId AND Loai = 'CANHAN'),
                @HanMa DATE = CASE WHEN @Cach = 'DIEM' AND @DaQ IS NOT NULL THEN (SELECT TOP 1 HetHan FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DaQ AND TrangThai = 1 ORDER BY NgayCap DESC) END;
        DECLARE @HanBao DATE = CASE WHEN @HanThe IS NOT NULL AND (@HanMa IS NULL OR @HanThe <= @HanMa) THEN @HanThe ELSE @HanMa END;
        IF @HanBao >= @HomNay AND @HanBao <= DATEADD(DAY, 7, @HomNay)
            SET @ThemQL = JSON_MODIFY(JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.HanDen', CONVERT(VARCHAR(10), @HanBao, 23)), '$.HanLoai', CASE WHEN @HanBao = @HanThe THEN 'THE' ELSE 'MA' END);
        DECLARE @Mode VARCHAR(10) = CASE WHEN @iLenh IN ('qr-cham', 'diem-cham') THEN 'cham' WHEN @iLenh IN ('qr-khai', 'diem-khai') THEN 'khai' ELSE 'xem' END;
        IF @DcmTen IS NOT NULL SET @ThemQL = JSON_MODIFY(ISNULL(@ThemQL, N'{}'), '$.DungChungMay', @DcmTen);   -- DUNG-CHUNG-MAY-1212: trang quét hiện cảnh báo vàng
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @Mode, @NsQ, @DkQ, @DaQ, @TheId, @Cach, @u, @iIP, @iThietBi, @j, @Lech, @ThemQL;
        IF @DcmTen IS NOT NULL AND @Mode IN ('cham', 'khai')
           AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE CachCham = 'TB' AND NhanSuId = @NsQ AND ThoiGian > DATEADD(MINUTE, -10, GETDATE()) AND LyDo LIKE N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm' ELSE N'khai' END + N'%')
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, IP, ThietBi, CanhBao)
            VALUES ('TB', 'CANHBAO', LEFT(N'Dùng chung máy (' + CASE @Mode WHEN 'cham' THEN N'chấm công' ELSE N'khai sản lượng' END + N') — 12 giờ qua máy này đã dùng cho: ' + @DcmTen, 300),
                    @NsQ, @DaQ, NULL, @HomNay, @iIP, @iThietBi, N'Dùng chung máy');
        RETURN;
    END

    /* =============================== CẦN TÀI KHOẢN (hoặc người quản lý quét mã: @u = 'ns:<NhanSuId>') =============================== */
    CanTaiKhoan:
    IF @u IS NULL THROW 51310, N'Vui lòng đăng nhập.', 1;
    /* 06/12: UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP (uq_chamcong_nhieucap_06-12.sql) — tài khoản (chamnhanh-uq-*) và người quản lý quét mã (ql-uq-*) */
    IF @iLenh LIKE 'uq-%' BEGIN EXEC dbo.sp_CL_CHAMNHANH_UYQUYEN @iLenh, @j, @u, @DuAnId; RETURN; END

    /* ---------- cá nhân có tài khoản: bảng chấm công của mình + tự chấm / tự khai ---------- */
    IF @iLenh IN ('toi', 'toi-cham', 'toi-khai', 'toi-dx', 'toi-dx-ds', 'toi-dx-huy')
    BEGIN
        DECLARE @NsTk UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
        IF @NsTk IS NULL THROW 51350, N'Tài khoản chưa gắn hồ sơ nhân sự.', 1;
        DECLARE @dsDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @dsDa SELECT DISTINCT n.DuAnId FROM dbo.NHANSUCHINHLY n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
        UNION SELECT n.DuAnId FROM dbo.HR_NHANSU_DUAN n WHERE n.NhanSuId = @NsTk AND ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL
              AND ISNULL(n.TuNgay, '1900-01-01') <= @HomNay AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay;
        -- nhân viên công ty: chấm ở dự án vừa quét mã dù không có trong nhân lực dự án
        IF @DuAnId IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsTk) IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0)
            INSERT @dsDa SELECT @DuAnId WHERE NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId);
        IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM @dsDa WHERE Id = @DuAnId)
            SET @DuAnId = (SELECT TOP 1 x.Id FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY dbo.fn_CL_BM12_LaSoHoa(d.Id) DESC, d.MaDuAn);
        IF @DuAnId IS NULL THROW 51351, N'Bạn chưa thuộc dự án số hoá – chỉnh lý nào.', 1;
        IF @iLenh LIKE 'toi-dx%'   -- 07/12 đợt 3: đề xuất tăng ca / nghỉ / chuyển tổ
        BEGIN
            DECLARE @LenhDxT VARCHAR(20) = CASE @iLenh WHEN 'toi-dx-ds' THEN 'cua-toi' WHEN 'toi-dx-huy' THEN 'huy' ELSE 'gui' END;
            EXEC dbo.sp_CL_DEXUAT @LenhDxT, @j, @u, @NsTk, @DuAnId;
            RETURN;
        END
        DECLARE @ThemTk NVARCHAR(MAX) = (SELECT JSON_QUERY((SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn FROM @dsDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id ORDER BY d.MaDuAn FOR JSON PATH)) AS DuAn,
                                                CAST(@DuAnId AS VARCHAR(36)) AS DuAnId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        DECLARE @ModeTk VARCHAR(10) = CASE @iLenh WHEN 'toi-cham' THEN 'cham' WHEN 'toi-khai' THEN 'khai' ELSE 'xem' END;
        EXEC dbo.sp_CL_CHAMNHANH_CaNhan @ModeTk, @NsTk, NULL, @DuAnId, NULL, 'TK', @u, @iIP, @iThietBi, @j, 0, @ThemTk;
        RETURN;
    END

    /* ---------- 05/12: BẢNG CÔNG THÁNG (đợt 3) — bc-thang · bc-sua · bc-chot · bc-mokhoa ----------
       Phạm vi như «Hôm nay»: ceo / quản trị / quyền xem «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (nhiều cấp).
       Chốt 3 cấp: 1 trưởng phòng (người quản lý của người đó) · 2 kế toán (quyền Duyệt / Cập nhật «Quản lý chấm công») · 3 ceo (khoá). Sửa tay ngày (có lý do) → bỏ duyệt dòng đó, ghi nhật ký. */
    /* 05/12 đợt 4: CHI PHÍ NHÂN CÔNG TẠM TÍNH (chỉ đọc) — quyền kiểm trong sp_HR_ChiPhiNhanCong_Thang (ceo / quyền xem Lương hoặc Dashboard tài chính) */
    /* 05/12 đợt 5: VẬN HÀNH THÁNG — chi phí chung công ty + nhập doanh thu nhanh (quyền kiểm trong sp_TC_VanHanh: ceo / Dashboard tài chính / Lương) */
    IF @iLenh LIKE 'vh-%'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        EXEC dbo.sp_TC_VanHanh @iLenh, @j, @u;
        RETURN;
    END
    IF @iLenh = 'bc-chiphi'
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @ThCp DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        EXEC dbo.sp_HR_ChiPhiNhanCong_Thang @ThCp, @u;
        RETURN;
    END
    IF @iLenh IN ('bc-thang', 'bc-sua', 'bc-chot', 'bc-mokhoa')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51380, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkC3 UNIQUEIDENTIFIER, @VtC3 UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC3 = Id, @VtC3 = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @LaCeo3 BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END;
        DECLARE @LaKt3 BIT = CASE WHEN @LaCeo3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;
        DECLARE @XemHet3 BIT = CASE WHEN @LaKt3 = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1   /* 07/12: xem TOÀN công ty = Sửa/Duyệt «Quản lý chấm công» hoặc Xem «Lương» (Xem QLCC nằm trong nhóm mặc định — chỉ thấy cấp dưới) */ THEN 1 ELSE 0 END;
        DECLARE @Th3 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
        SET @Th3 = DATEFROMPARTS(YEAR(@Th3), MONTH(@Th3), 1);
        DECLARE @Th3b DATE = EOMONTH(@Th3);
        -- người trong phạm vi (NV công ty, có làm trong tháng, thuộc diện chấm công)
        DECLARE @Pv3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, LaCapDuoi BIT);
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkC3 AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv3
        SELECT a.Id, CASE WHEN a.Id IN (SELECT Id FROM cap) THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Th3, @Th3b) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin') AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND (@XemHet3 = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        IF NOT EXISTS (SELECT 1 FROM @Pv3) THROW 51381, N'Bạn chưa quản lý nhân viên công ty nào (không có cấp dưới, không có quyền xem «Quản lý chấm công»).', 1;
        DECLARE @Ids3 NVARCHAR(MAX);

        IF @iLenh = 'bc-sua'
        BEGIN
            DECLARE @TkS UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.TaiKhoanId')), @NgS DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')),
                    @MaS VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Ma'), '')), @LyS NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF NOT EXISTS (SELECT 1 FROM @Pv3 WHERE TkId = @TkS) THROW 51382, N'Người này không thuộc phạm vi bạn quản lý.', 1;
            IF @TkS = @TkC3 AND @LaCeo3 = 0 THROW 51383, N'Không tự sửa công của mình — gửi đơn bổ sung công.', 1;
            IF @LaKt3 = 0 AND dbo.fn_HR_LaQuanLyCua(@u, @TkS) = 0 THROW 51384, N'Chỉ người quản lý trực tiếp / kế toán / ceo được sửa.', 1;
            IF @NgS IS NULL OR @NgS < @Th3 OR @NgS > @Th3b THROW 51385, N'Ngày không thuộc tháng đang xem.', 1;
            IF @MaS NOT IN ('X', 'NP', 'KL', 'WFH', 'CT', 'V', 'BO') THROW 51386, N'Mã không hợp lệ (X đủ công · NP nghỉ phép · KL không lương · WFH tại nhà · CT công tác · V vắng · BO bỏ sửa tay).', 1;
            IF EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai = 3) THROW 51387, N'Tháng của người này đã ceo chốt (khoá) — cần ceo mở khoá.', 1;
            DECLARE @SauChiS BIT = ISNULL(dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Th3), MONTH(@Th3)), 0);   -- 10/12 Đợt 6: lương tháng đã chốt chi trả → chỉ ceo sửa công, ghi «sau chi trả»
            IF @SauChiS = 1 AND @LaCeo3 = 0 THROW 51378, N'Tháng này đã chốt chi trả lương — chỉ ceo được sửa công (có lý do, lưu lịch sử).', 1;
            -- WF-G-1412: quá hạn nhân viên xác nhận → chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») / ceo sửa; người quản lý trực tiếp không sửa nữa
            DECLARE @SauHan3 BIT = dbo.fn_CC_BangCong_KhoaHan(@Th3);
            IF @SauHan3 = 1 AND @LaKt3 = 0 THROW 51379, N'Bảng công tháng này đã quá hạn xác nhận (khoá) — chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») hoặc ceo được sửa, có lý do.', 1;
            IF @SauHan3 = 1 AND @MaS <> 'BO' AND @SauChiS = 0 SET @LyS = LEFT(N'[Sau hạn xác nhận] ' + @LyS, 500);
            IF @MaS <> 'BO' AND LEN(@LyS) < 5 THROW 51389, N'Ghi rõ lý do sửa (ít nhất 5 ký tự).', 1;
            UPDATE dbo.HR_CONG_THANG_SUA SET DaHuy = 1, NguoiHuy = @u, NgayHuy = GETDATE() WHERE TaiKhoanId = @TkS AND Ngay = @NgS AND DaHuy = 0;
            IF @MaS <> 'BO' INSERT dbo.HR_CONG_THANG_SUA (TaiKhoanId, Ngay, Ma, LyDo, NguoiSua) VALUES (@TkS, @NgS, @MaS, @LyS, @u);
            UPDATE dbo.HR_CONG_THANG SET TrangThai = 0, NguoiDuyet1 = NULL, NgayDuyet1 = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL WHERE Thang = @Th3 AND TaiKhoanId = @TkS AND TrangThai IN (1, 2);
            INSERT dbo.HR_CONG_THANG_LS (Thang, TaiKhoanId, HanhDong, NoiDung, Nguoi) VALUES (@Th3, @TkS, 'SUA', CONVERT(VARCHAR(10), @NgS, 103) + N' → ' + @MaS + ISNULL(N': ' + NULLIF(@LyS, N''), N'') + CASE WHEN @SauChiS = 1 THEN N' (sửa sau chi trả)' ELSE N'' END, @u);
            SET @Ids3 = (SELECT JSON_QUERY('["' + CAST(@TkS AS VARCHAR(36)) + '"]'));
            EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            SELECT (SELECT 1 AS Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh IN ('bc-chot', 'bc-mokhoa')
        BEGIN
            DECLARE @Chon3 TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @Chon3 SELECT TkId FROM @Pv3;
            ELSE INSERT @Chon3 SELECT DISTINCT p.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Pv3 p ON p.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value);
            DECLARE @SoC3 INT = 0;
            IF @iLenh = 'bc-mokhoa'
            BEGIN
                IF @LaCeo3 = 0 THROW 51379, N'Chỉ ceo mở khoá bảng công đã chốt.', 1;
                UPDATE c SET TrangThai = 0, NguoiChot = NULL, NgayChot = NULL, NguoiDuyet2 = NULL, NgayDuyet2 = NULL, NguoiDuyet1 = NULL, NgayDuyet1 = NULL
                FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai > 0;
                SET @SoC3 = @@ROWCOUNT;
                INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, 'MOKHOA', CAST(@SoC3 AS NVARCHAR(10)) + N' người — ' + ISNULL(LEFT(JSON_VALUE(@j, '$.LyDo'), 300), N''), @u);
                SELECT (SELECT @SoC3 AS SoXuLy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
            END
            -- tổng hợp lại trước khi chốt (dòng tạm tính lấy số mới nhất)
            SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Chon3);
            IF @Ids3 IS NOT NULL EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
            -- 10/12 Đợt 7: nhân viên khiếu nại bảng công chưa được xử lý → không duyệt / chốt người đó (xử lý khiếu nại trước)
            DECLARE @SoKn3 INT = 0;
            DELETE x FROM @Chon3 x WHERE EXISTS (SELECT 1 FROM dbo.HR_CONG_THANG_NVXN v WHERE v.Thang = @Th3 AND v.TaiKhoanId = x.TkId AND v.TrangThai = 'KHIEUNAI' AND v.NgayXuLy IS NULL);
            SET @SoKn3 = @@ROWCOUNT;
            IF @LaCeo3 = 1
                UPDATE c SET TrangThai = 3, NguoiChot = @u, NgayChot = GETDATE(), LechSauChot = 0 FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 3;
            ELSE IF @LaKt3 = 1
                UPDATE c SET TrangThai = 2, NguoiDuyet2 = @u, NgayDuyet2 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId WHERE c.Thang = @Th3 AND c.TrangThai < 2 AND c.TaiKhoanId <> @TkC3;
            ELSE
                UPDATE c SET TrangThai = 1, NguoiDuyet1 = @u, NgayDuyet1 = GETDATE() FROM dbo.HR_CONG_THANG c JOIN @Chon3 x ON x.TkId = c.TaiKhoanId
                WHERE c.Thang = @Th3 AND c.TrangThai = 0 AND c.TaiKhoanId <> @TkC3 AND dbo.fn_HR_LaQuanLyCua(@u, c.TaiKhoanId) = 1;
            SET @SoC3 = @@ROWCOUNT;
            INSERT dbo.HR_CONG_THANG_LS (Thang, HanhDong, NoiDung, Nguoi) VALUES (@Th3, CASE WHEN @LaCeo3 = 1 THEN 'CHOT' WHEN @LaKt3 = 1 THEN 'DUYET_KT' ELSE 'DUYET_TP' END, CAST(@SoC3 AS NVARCHAR(10)) + N' người', @u);
            SELECT (SELECT @SoC3 AS SoXuLy, CASE WHEN @LaCeo3 = 1 THEN 3 WHEN @LaKt3 = 1 THEN 2 ELSE 1 END AS Cap, @SoKn3 AS SoKhieuNai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- bc-thang: tổng hợp lại dòng tạm tính rồi trả bảng
        SET @Ids3 = (SELECT '[' + STRING_AGG('"' + CAST(TkId AS VARCHAR(36)) + '"', ',') + ']' FROM @Pv3);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.KhongTongHop')), 0) = 0 EXEC dbo.sp_HR_CongThang_TongHop @Th3, @Ids3, @u;
        SELECT (SELECT CONVERT(VARCHAR(7), @Th3, 126) AS Thang, @LaCeo3 AS LaCeo, @LaKt3 AS LaKeToan,
                       CASE WHEN @LaCeo3 = 1 OR (dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') | dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'dashboardtaichinhcontroller')) & 1 = 1 THEN 1 ELSE 0 END AS XemChiPhi,
                       (SELECT TOP 1 CongChuan FROM dbo.HR_CONG_THANG WHERE Thang = @Th3) AS CongChuan,
                       CONVERT(VARCHAR(10), dbo.fn_CC_BangCong_HanXn(@Th3), 23) AS HanXacNhan,
                       (SELECT COUNT(*) FROM dbo.HR_CC_DOICA d WHERE d.TrangThai = 'CHO' AND d.TaiKhoanId <> @TkC3 AND (@LaKt3 = 1 OR dbo.fn_HR_LaQuanLyCua(@u, d.TaiKhoanId) = 1)) AS DoiCaCho,   -- Đợt 8   -- Đợt 7: hạn nhân viên xác nhận (quá hạn không phản hồi = đồng ý)
                       JSON_QUERY(ISNULL((SELECT CAST(c.TaiKhoanId AS VARCHAR(36)) AS TkId, c.HoTen, c.PhongBan, c.CongChuan, c.NgayCong, c.GioCong, c.GioOT, c.SoMuon, c.PhutMuon, c.ThieuRa, c.Vang,
                                                 c.NghiPhep, c.NghiKhongLuong, c.LamTaiNha, c.CongTac, c.TrangThai, c.LechSauChot, c.NguoiDuyet1, c.NguoiDuyet2, c.NguoiChot,
                                                 (SELECT TOP (1) l.LoaiNhanVienId FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName) AND ISNULL(n.IsDeleted, 0) = 0)
                                                  CROSS APPLY dbo.fn_HR_NhanSu_LoaiTaiNgay(n.Id, @Th3b) l WHERE t.Id = c.TaiKhoanId) AS LoaiNv, (SELECT TOP (1) tk.MaNV FROM dbo.TAIKHOAN tk WHERE tk.Id = c.TaiKhoanId) AS MaNv,
                                                 p.LaCapDuoi, CASE WHEN c.TaiKhoanId = @TkC3 THEN 1 ELSE 0 END AS LaToi, JSON_QUERY(c.ChiTiet) AS Ngay,
                                                 c.OtKhai, c.OtLech, xn.TrangThai AS NvXn, v.NoiDung AS NvNoiDung, v.TraLoi AS NvTraLoi, v.NguoiXuLy AS NvNguoiXuLy,   -- Đợt 7
                                                 CONVERT(VARCHAR(16), v.NgayGui, 120) AS NvNgayGui,
                                                 (SELECT SUM(pn.ConLai) FROM dbo.fn_HR_PhepNam(YEAR(@Th3), c.TaiKhoanId) pn WHERE pn.LaPhepNam = 1) AS PhepConLai,   -- Đợt 8: phép năm còn (giờ)
                                                 ot.GioDuyet AS OtDuyet, ot.GioChoCon AS OtChoCon, ot.GioChoHt AS OtChoHt   -- Đợt 8: OT theo luồng duyệt việc con / hoàn thành
                                          FROM dbo.HR_CONG_THANG c JOIN @Pv3 p ON p.TkId = c.TaiKhoanId
                                          LEFT JOIN dbo.HR_CONG_THANG_NVXN v ON v.Thang = c.Thang AND v.TaiKhoanId = c.TaiKhoanId
                                          CROSS APPLY dbo.fn_CC_BangCong_NvXn(c.Thang, c.TaiKhoanId) xn
                                          OUTER APPLY (SELECT SUM(GioDuyet) AS GioDuyet, SUM(GioChoCon) AS GioChoCon, SUM(GioChoHt) AS GioChoHt FROM dbo.fn_CC_OT_TrangThai(@Th3, EOMONTH(@Th3), c.TaiKhoanId)) ot
                                          WHERE c.Thang = @Th3
                                          ORDER BY c.PhongBan, c.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT TOP 30 CONVERT(VARCHAR(16), l.Luc, 120) AS Luc, l.Nguoi, l.HanhDong, l.NoiDung, (SELECT TOP 1 HoTen FROM dbo.HR_CONG_THANG x WHERE x.Thang = @Th3 AND x.TaiKhoanId = l.TaiKhoanId) AS HoTen
                                          FROM dbo.HR_CONG_THANG_LS l WHERE l.Thang = @Th3 AND (l.TaiKhoanId IS NULL OR l.TaiKhoanId IN (SELECT TkId FROM @Pv3)) ORDER BY l.Id DESC FOR JSON PATH), N'[]')) AS NhatKy
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 05/12: CHẤM CÔNG CỦA TÔI (nhân viên tự phục vụ) + ĐƠN BỔ SUNG CÔNG ----------
       ct-thang       : lịch tháng của tôi (Thang = 'yyyy-MM'): giờ vào / ra (công ty hoặc mã QR dự án), muộn, thiếu ra, nghỉ phép, làm tại nhà, đơn bổ sung.
       ct-bosung      : gửi / sửa đơn bổ sung công một ngày (quên vào / ra, công tác…) → báo người quản lý trực tiếp.
       ct-bosung-huy  : tự huỷ đơn đang chờ.
       hn-bosung      : (người quản lý) đơn chờ duyệt trong phạm vi.  hn-bosung-duyet: duyệt / từ chối nhiều đơn → ghi CHAMCONG (bản cũ vào CHAMCONG_LICHSU), báo người gửi. */
    IF @iLenh IN ('ct-thang', 'ct-bosung', 'ct-bosung-huy', 'hn-bosung', 'hn-bosung-duyet')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51392, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkB UNIQUEIDENTIFIER, @NsB UNIQUEIDENTIFIER, @VtB UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkB = a.Id, @VtB = a.VaiTroId, @NsB = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0))
        FROM dbo.TAIKHOAN a WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0;
        DECLARE @CaB UNIQUEIDENTIFIER, @CaBdB TIME, @CaKtB TIME;
        SELECT TOP 1 @CaB = Id, @CaBdB = ThoiGianBatDau, @CaKtB = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        DECLARE @LaSep BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;

        IF @iLenh = 'ct-thang'
        BEGIN
            DECLARE @T1 DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01'), DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1));
            SET @T1 = DATEFROMPARTS(YEAR(@T1), MONTH(@T1), 1);
            DECLARE @T2 DATE = EOMONTH(@T1);
            DECLARE @Ng TABLE (Ngay DATE PRIMARY KEY);
            ;WITH n AS (SELECT 0 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 30) INSERT @Ng SELECT DATEADD(DAY, i, @T1) FROM n WHERE DATEADD(DAY, i, @T1) <= @T2;
            DECLARE @NgKq NVARCHAR(MAX) = (
                SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, DATEPART(WEEKDAY, g.Ngay) AS Thu, (DATEDIFF(DAY, '19000101', g.Ngay) % 7) AS T0,   -- T0: 0 = thứ Hai … 6 = Chủ nhật
                       CASE WHEN g.Ngay > @HomNay THEN 1 ELSE 0 END AS TuongLai,
                       CONVERT(VARCHAR(5), cc.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), cc.GioRa, 108) AS GioRa, cc.Nguon,
                       CASE WHEN cc.GioVao IS NOT NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(@CaBdB, '08:00')) THEN DATEDIFF(MINUTE, ISNULL(@CaBdB, '08:00'), CAST(cc.GioVao AS TIME)) ELSE 0 END AS Muon,
                       CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND (g.Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, ISNULL(@CaKtB, '17:15'))) THEN 1 ELSE 0 END AS ThieuRa,
                       np.TrangThaiDuyetId AS Nghi, CAST(np.Id AS VARCHAR(36)) AS NghiId, wf.TrangThaiDuyetId AS Wfh,
                       bs.TrangThai AS BoSung, CAST(bs.Id AS VARCHAR(36)) AS BoSungId, CONVERT(VARCHAR(5), bs.GioVao, 108) AS BsVao, CONVERT(VARCHAR(5), bs.GioRa, 108) AS BsRa, bs.LyDo AS BsLyDo, bs.GhiChuDuyet AS BsGhiChu
                FROM @Ng g
                OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, 'CTY' AS Nguon FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkB AND CAST(c.NgayThang AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
                OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa
                             FROM dbo.CL_CHAMNHANH_LOG l WHERE c0.GioVao IS NULL AND @NsB IS NOT NULL AND l.NhanSuId = @NsB AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
                CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                                    CASE WHEN c0.GioVao IS NOT NULL THEN 'CTY' WHEN c1.GioVao IS NOT NULL THEN 'DUAN' END AS Nguon) cc
                OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = @TkB AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (0, 1, 2)
                               AND CAST(n.TuNgay AS DATE) <= g.Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= g.Ngay ORDER BY n.TrangThaiDuyetId DESC) np
                OUTER APPLY (SELECT TOP 1 w.TrangThaiDuyetId FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = @TkB AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId IN (0, 1, 2) AND CAST(w.ThoiGian AS DATE) = g.Ngay ORDER BY w.TrangThaiDuyetId DESC) wf
                OUTER APPLY (SELECT TOP 1 b.Id, b.TrangThai, b.GioVao, b.GioRa, b.LyDo, b.GhiChuDuyet FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TaiKhoanId = @TkB AND b.Ngay = g.Ngay AND b.TrangThai IN (0, 1, 9) ORDER BY b.NgayTao DESC) bs
                ORDER BY g.Ngay FOR JSON PATH);
            SELECT (SELECT CONVERT(VARCHAR(7), @T1, 126) AS Thang, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, CONVERT(VARCHAR(5), @CaBdB, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKtB, 108) AS CaKetThuc,
                           (SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB) AS HoTen,
                           (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS QuanLy,
                           JSON_QUERY(ISNULL(@NgKq, N'[]')) AS Ngay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END

        IF @iLenh = 'ct-bosung'
        BEGIN
            DECLARE @NgB DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @VaoB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioVao'), '')), @RaB TIME = TRY_CONVERT(TIME, NULLIF(JSON_VALUE(@j, '$.GioRa'), ''));
            DECLARE @LoaiB VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'KHAC')), @LyDoB NVARCHAR(500) = LTRIM(RTRIM(LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 500)));
            IF @TkB IS NULL THROW 51393, N'Không tìm thấy tài khoản.', 1;
            IF @NgB IS NULL OR @NgB > @HomNay THROW 51394, N'Chọn ngày cần bổ sung (không quá hôm nay).', 1;
            IF @NgB < DATEADD(DAY, -35, @HomNay) THROW 51395, N'Chỉ xin bổ sung công trong vòng 35 ngày.', 1;
            IF @LoaiB = 'GIAITRINH' SELECT @VaoB = NULL, @RaB = NULL;   -- 10/12 Đợt 5: giải trình đi muộn / về sớm — không đổi giờ
            ELSE IF @VaoB IS NULL AND @RaB IS NULL THROW 51396, N'Nhập giờ vào hoặc giờ ra cần bổ sung.', 1;
            IF @VaoB IS NOT NULL AND @RaB IS NOT NULL AND @RaB <= @VaoB THROW 51397, N'Giờ ra phải sau giờ vào.', 1;
            IF LEN(@LyDoB) < 5 THROW 51398, N'Ghi rõ lý do (ít nhất 5 ký tự).', 1;
            IF @LoaiB NOT IN ('QUENVAO', 'QUENRA', 'CONGTAC', 'KHAC', 'GIAITRINH') SET @LoaiB = 'KHAC';
            DECLARE @IdB UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.HR_CHAMCONG_BOSUNG WHERE TaiKhoanId = @TkB AND Ngay = @NgB AND TrangThai = 0);
            IF @IdB IS NOT NULL UPDATE dbo.HR_CHAMCONG_BOSUNG SET GioVao = @VaoB, GioRa = @RaB, Loai = @LoaiB, LyDo = @LyDoB, NgayTao = GETDATE() WHERE Id = @IdB;
            ELSE BEGIN SET @IdB = NEWID(); INSERT dbo.HR_CHAMCONG_BOSUNG (Id, TaiKhoanId, Ngay, GioVao, GioRa, Loai, LyDo, NguoiTao) VALUES (@IdB, @TkB, @NgB, @VaoB, @RaB, @LoaiB, @LyDoB, @u); END
            DECLARE @TenB NVARCHAR(200) = ISNULL((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsB), @u);
            DECLARE @TdB NVARCHAR(300) = LEFT(@TenB + CASE WHEN @LoaiB = 'GIAITRINH' THEN N' giải trình đi muộn / về sớm ngày ' ELSE N' xin bổ sung công ngày ' END + CONVERT(VARCHAR(10), @NgB, 103), 300);
            DECLARE @NdBs NVARCHAR(600) = LEFT(ISNULL(N'Vào ' + CONVERT(VARCHAR(5), @VaoB, 108), N'') + ISNULL(N' · ra ' + CONVERT(VARCHAR(5), @RaB, 108), N'') + N' — ' + @LyDoB, 600);
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkB, @TdB, @NdBs, N'/Home/Index?tab=chamcong', @u, 'warn';
            SELECT (SELECT CAST(@IdB AS VARCHAR(36)) AS Id, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkB) AS GuiToi, dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@NgB), MONTH(@NgB)) AS KhoaChiTra FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        IF @iLenh = 'ct-bosung-huy'
        BEGIN
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = 8, NgayDuyet = GETDATE(), NguoiDuyet = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TaiKhoanId = @TkB AND TrangThai = 0;
            SELECT (SELECT @@ROWCOUNT AS SoHuy FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END

        -- người quản lý: đơn trong phạm vi = ceo / quyền duyệt Quản lý chấm công → tất cả; còn lại → đơn của cấp dưới (nhiều cấp)
        DECLARE @DsB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @DsB SELECT b.Id FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkB, '00000000-0000-0000-0000-000000000000')
            AND (@LaSep = 1 OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1);
        IF @iLenh = 'hn-bosung'
        BEGIN
            SET @kq = (SELECT CAST(b.Id AS VARCHAR(36)) AS Id, CAST(b.TaiKhoanId AS VARCHAR(36)) AS TkId, a.UserName, ISNULL(t.HoTen, a.UserName) AS HoTen,
                              (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)) AS PhongBan,
                              CONVERT(VARCHAR(10), b.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), b.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), b.GioRa, 108) AS GioRa, b.Loai, b.LyDo,
                              CONVERT(VARCHAR(16), b.NgayTao, 120) AS NgayTao,
                              (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) + ISNULL(N' – ' + CONVERT(VARCHAR(5), c.GioRa, 108), N' – ?') FROM dbo.CHAMCONG c WHERE c.NhanVienId = b.TaiKhoanId AND CAST(c.NgayThang AS DATE) = b.Ngay AND ISNULL(c.IsDeleted, 0) = 0) AS HienCo
                       FROM @DsB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id JOIN dbo.TAIKHOAN a ON a.Id = b.TaiKhoanId
                       LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 y.Id FROM dbo.THONGTINNHANSU y WHERE y.MaNhanSu = a.UserName AND ISNULL(y.IsDeleted, 0) = 0))
                       ORDER BY b.Ngay DESC, b.NgayTao FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        -- hn-bosung-duyet
        DECLARE @DuyetB BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Duyet')), 1), @GcB NVARCHAR(500) = LEFT(JSON_VALUE(@j, '$.GhiChu'), 500);
        IF @DuyetB = 0 AND LEN(ISNULL(@GcB, N'')) < 3 THROW 51399, N'Từ chối cần ghi lý do.', 1;
        DECLARE @ChonB TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ChonB SELECT DISTINCT x.Id FROM OPENJSON(@j, '$.Ids') j JOIN @DsB x ON x.Id = TRY_CONVERT(UNIQUEIDENTIFIER, j.value);
        IF NOT EXISTS (SELECT 1 FROM @ChonB) THROW 51388, N'Không có đơn nào bạn được duyệt (đã xử lý, hoặc không thuộc người bạn quản lý).', 1;
        DECLARE @bId UNIQUEIDENTIFIER, @bTk UNIQUEIDENTIFIER, @bNg DATE, @bV TIME, @bR TIME, @bLy NVARCHAR(500), @ccId UNIQUEIDENTIFIER, @SoB INT = 0, @bLoai VARCHAR(10), @bKhoa BIT, @BoQuaB INT = 0, @CeoB BIT = dbo.fn_HT_LaCeoDonVi(@u);
        DECLARE cb CURSOR LOCAL FAST_FORWARD FOR SELECT b.Id, b.TaiKhoanId, b.Ngay, b.GioVao, b.GioRa, b.LyDo, b.Loai FROM @ChonB x JOIN dbo.HR_CHAMCONG_BOSUNG b ON b.Id = x.Id;
        OPEN cb; FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @bKhoa = dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@bNg), MONTH(@bNg));   -- 10/12 Đợt 5: tháng đã chốt chi trả → chỉ ceo duyệt (ghi «sau chi trả»)
            IF @DuyetB = 1 AND @bKhoa = 1 AND @CeoB = 0
            BEGIN
                SET @BoQuaB += 1;
                FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
                CONTINUE;
            END
            IF @bKhoa = 1 SET @bLy = LEFT(@bLy + N' (duyệt sau chi trả)', 500);
            -- WF-G-1412: quá hạn xác nhận bảng công → chỉ nhân sự (Sửa / Duyệt «Quản lý chấm công») / ceo duyệt; người quản lý bỏ qua (đơn giữ chờ)
            IF @DuyetB = 1 AND @bKhoa = 0 AND dbo.fn_CC_BangCong_KhoaHan(@bNg) = 1
            BEGIN
                IF @CeoB = 0 AND dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 = 0
                BEGIN
                    SET @BoQuaB += 1;
                    FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
                    CONTINUE;
                END
                SET @bLy = LEFT(@bLy + N' (duyệt sau hạn xác nhận)', 500);
            END
            BEGIN TRAN;
            SET @ccId = NULL;
            IF @DuyetB = 1 AND ISNULL(@bLoai, '') <> 'GIAITRINH'
            BEGIN
                SELECT TOP 1 @ccId = Id FROM dbo.CHAMCONG WHERE NhanVienId = @bTk AND CAST(NgayThang AS DATE) = @bNg AND ISNULL(IsDeleted, 0) = 0 ORDER BY GioVao;
                IF @ccId IS NOT NULL
                BEGIN
                    INSERT dbo.CHAMCONG_LICHSU (Id, LienKetId, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua)
                    SELECT NEWID(), Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, GETDATE(), LEFT(@u, 50), GETDATE(), LEFT(@u, 50) FROM dbo.CHAMCONG WHERE Id = @ccId;
                    UPDATE dbo.CHAMCONG SET GioVao = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME), GioVao), GioRa = ISNULL(CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME), GioRa),
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), NgaySua = GETDATE(), NguoiSua = LEFT(@u, 50)
                    WHERE Id = @ccId;
                END
                ELSE
                BEGIN
                    SET @ccId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, GhiChu, NgayTao, NguoiTao, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@ccId, @bTk, CAST(@bNg AS DATETIME), @CaB, CASE WHEN @bV IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bV AS DATETIME) END, CASE WHEN @bR IS NOT NULL THEN CAST(@bNg AS DATETIME) + CAST(@bR AS DATETIME) END,
                            LEFT(N'Bổ sung công (duyệt ' + @u + N'): ' + @bLy, 1000), GETDATE(), LEFT(@u, 50), 0, 0);
                END
            END
            UPDATE dbo.HR_CHAMCONG_BOSUNG SET TrangThai = CASE WHEN @DuyetB = 1 THEN 1 ELSE 9 END, NguoiDuyet = @u, NgayDuyet = GETDATE(), GhiChuDuyet = @GcB, ChamCongId = @ccId WHERE Id = @bId;
            DECLARE @NdKq NVARCHAR(MAX) = (SELECT Nd = CASE WHEN @bLoai = 'GIAITRINH' THEN N'Giải trình ngày ' ELSE N'Đơn bổ sung công ngày ' END + CONVERT(VARCHAR(10), @bNg, 103) + CASE WHEN @DuyetB = 1 THEN N' đã được duyệt.' ELSE N' bị từ chối: ' + ISNULL(@GcB, N'') END, Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @bTk, 'NHAC', CASE WHEN @DuyetB = 1 THEN N'Bổ sung công đã duyệt' ELSE N'Bổ sung công bị từ chối' END, @NdKq, N'/Home/Index?tab=congtoi', CASE WHEN @DuyetB = 1 THEN 'info' ELSE 'bad' END, 0, 0, GETDATE(), LEFT(@u, 100), GETDATE());
            COMMIT;
            SET @SoB += 1;
            FETCH NEXT FROM cb INTO @bId, @bTk, @bNg, @bV, @bR, @bLy, @bLoai;
        END
        CLOSE cb; DEALLOCATE cb;
        SELECT (SELECT @SoB AS SoXuLy, @BoQuaB AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 05/12: BẢNG ĐIỀU HÀNH CHẤM CÔNG HÔM NAY (người quản lý / ceo) ----------
       hn-tongquan: một màn gom NV công ty (CHAMCONG) + nghỉ phép (NS_NGHIPHEP) + làm tại nhà (NS_LAMVIECTAINHA) + thời vụ theo dự án (CL_CHAMNHANH_*).
         Phạm vi: ceo / quản trị / có quyền XEM «Quản lý chấm công» → toàn công ty; còn lại → cấp dưới (TAIKHOAN.NguoiQuanLyId, nhiều cấp).
         Trạng thái mỗi người: CHUA chưa chấm · VAO đã vào (chưa ra) · DU đủ vào/ra · NGHI nghỉ phép đã duyệt · XINNGHI xin nghỉ chờ duyệt · WFH làm tại nhà.
         Đi muộn: giờ vào > giờ bắt đầu ca + 15 phút. Thiếu ra: chưa ra khi đã qua giờ kết thúc ca + 60 phút (hoặc ngày đã qua).
       hn-nhac: nhắc người CHƯA chấm (Ids = tài khoản, hoặc TatCa = 1) — chuông thông báo, mỗi người tối đa 1 lần / ngày. */
    IF @iLenh IN ('hn-tongquan', 'hn-nhac')
    BEGIN
        IF @u IS NULL OR @u LIKE N'ns:%' THROW 51390, N'Cần đăng nhập tài khoản.', 1;
        DECLARE @TkH UNIQUEIDENTIFIER, @VtH UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkH = Id, @VtH = VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @HnTatCa BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;   /* 07/12: toàn công ty = Sửa/Duyệt QLCC hoặc Xem Lương */
        DECLARE @HnSua BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 THEN 1 ELSE 0 END;   -- 07/12: tính một lần
        DECLARE @CaBd TIME, @CaKt TIME;
        SELECT TOP 1 @CaBd = ThoiGianBatDau, @CaKt = ThoiGianKetThuc FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
        SELECT @CaBd = ISNULL(@CaBd, '08:00'), @CaKt = ISNULL(@CaKt, '17:15');
        DECLARE @QuaRa BIT = CASE WHEN @Ngay < @HomNay OR CAST(GETDATE() AS TIME) > DATEADD(MINUTE, 60, @CaKt) THEN 1 ELSE 0 END;
        DECLARE @KhoaNhac NVARCHAR(40) = N'NHACCC|' + CONVERT(VARCHAR(10), @Ngay, 23);
        -- người trong phạm vi
        DECLARE @Pv TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, NsId UNIQUEIDENTIFIER, UserName NVARCHAR(100), HoTen NVARCHAR(200), PhongBan NVARCHAR(300), QuanLy NVARCHAR(100));
        ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkH AND ISNULL(a.IsDeleted, 0) = 0
                      UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
        INSERT @Pv
        SELECT a.Id, t.Id, a.UserName, ISNULL(NULLIF(LTRIM(RTRIM(t.HoTen)), N''), a.UserName),
               (SELECT TOP 1 p.TenGoi FROM dbo.DM_PHONGBAN p WHERE p.Id = ISNULL(t.PhongBanId, a.PhongBanId)),
               (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN q WHERE q.Id = a.NguoiQuanLyId)
        FROM dbo.TAIKHOAN a
        JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(a.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = a.UserName AND ISNULL(x.IsDeleted, 0) = 0)) AND ISNULL(t.IsDeleted, 0) = 0   -- TK chưa gắn hồ sơ: khớp mã
        CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.Id, @Ngay, @Ngay) lk
        WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1 AND LOWER(a.UserName) NOT IN (N'ceo', N'admin')
          AND ISNULL(t.IsChamCong, 1) = 1 AND lk.CoLam = 1 AND ISNULL(t.LoaiNhanVienId, 0) <> 9
          AND a.Id NOT IN (SELECT TaiKhoanId FROM dbo.fn_CC_MienDiemDanh_Ds())   -- 14/12/2026 miễn điểm danh (Cấu hình chung CC_MIEN_DIEMDANH, vd Ban Giám đốc): không tính / không nhắc
          AND (@HnTatCa = 1 OR a.Id IN (SELECT Id FROM cap))
        OPTION (MAXRECURSION 10);
        DECLARE @Hn TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, TrangThai VARCHAR(10), GioVao DATETIME, GioRa DATETIME, Muon INT, ThieuRa BIT, HienTruong NVARCHAR(200), NghiId UNIQUEIDENTIFIER, WfhId UNIQUEIDENTIFIER, DaNhac BIT);
        INSERT @Hn
        SELECT p.TkId,
               CASE WHEN np.Id IS NOT NULL AND np.TrangThaiDuyetId = 2 AND cc.GioVao IS NULL THEN 'NGHI'
                    WHEN wf.Id IS NOT NULL AND cc.GioVao IS NULL THEN 'WFH'
                    WHEN cc.GioVao IS NULL AND np.Id IS NOT NULL THEN 'XINNGHI'
                    WHEN cc.GioVao IS NULL THEN 'CHUA'
                    WHEN cc.GioRa IS NULL THEN 'VAO' ELSE 'DU' END,
               cc.GioVao, cc.GioRa,
               CASE WHEN cc.GioVao IS NOT NULL AND ctx.Loai IS NULL AND CAST(cc.GioVao AS TIME) > DATEADD(MINUTE, 15, ISNULL(ca.ThoiGianBatDau, @CaBd)) THEN DATEDIFF(MINUTE, ISNULL(ca.ThoiGianBatDau, @CaBd), CAST(cc.GioVao AS TIME)) ELSE 0 END,
               CASE WHEN cc.GioVao IS NOT NULL AND cc.GioRa IS NULL AND @QuaRa = 1 THEN 1 ELSE 0 END,
               CASE WHEN cc.GhiChu LIKE N'%hiện trường%' OR cc.GhiChu LIKE N'%Quét mã dự án%' OR cc.GhiChu LIKE N'Dự án %' THEN LEFT(cc.GhiChu, 200) WHEN cc.IsChamCongTaiHienTruong = 1 THEN N'tại hiện trường' END,
               CASE WHEN np.Id IS NOT NULL THEN np.Id END, wf.Id,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = p.TkId AND x.LoaiNhac = 'NHAC' AND x.NgayTao >= CAST(@Ngay AS DATETIME) AND x.NoiDung LIKE N'%' + @KhoaNhac + N'%') THEN 1 ELSE 0 END
        FROM @Pv p
        OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa, c.GhiChu, c.IsChamCongTaiHienTruong, c.CaLamViecId FROM dbo.CHAMCONG c WHERE c.NhanVienId = p.TkId AND CAST(c.NgayThang AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 ORDER BY c.GioVao) c0
        -- 05/12: CTV / nhân viên chấm bằng mã QR dự án (chấm công nhanh) — không có dòng CHAMCONG → lấy giờ vào / ra từ nhật ký dự án
        OUTER APPLY (SELECT MIN(CASE WHEN l.Loai = 'VAO' THEN l.GioGhi END) AS GioVao, MAX(CASE WHEN l.Loai = 'RA' THEN l.GioGhi END) AS GioRa,
                            N'Dự án ' + MAX(d.MaDuAn) AS GhiChu
                     FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = l.DuAnId
                     WHERE c0.GioVao IS NULL AND l.NhanSuId = p.NsId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IN ('VAO', 'RA')) c1
        CROSS APPLY (SELECT ISNULL(c0.GioVao, c1.GioVao) AS GioVao, CASE WHEN c0.GioVao IS NOT NULL THEN c0.GioRa ELSE c1.GioRa END AS GioRa,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.GhiChu ELSE c1.GhiChu END AS GhiChu,
                            CASE WHEN c0.GioVao IS NOT NULL THEN c0.IsChamCongTaiHienTruong WHEN c1.GioVao IS NOT NULL THEN 1 END AS IsChamCongTaiHienTruong, c0.CaLamViecId) cc
        LEFT JOIN dbo.DM_CALAMVIEC ca ON ca.Id = cc.CaLamViecId
        OUTER APPLY (SELECT TOP 1 n.Id, n.TrangThaiDuyetId FROM dbo.NS_NGHIPHEP n WHERE n.UserId = p.TkId AND ISNULL(n.IsDeleted, 0) = 0 AND n.TrangThaiDuyetId IN (1, 2)
                       AND CAST(n.TuNgay AS DATE) <= @Ngay AND CAST(ISNULL(n.DenNgay, n.TuNgay) AS DATE) >= @Ngay ORDER BY n.TrangThaiDuyetId DESC) np
        OUTER APPLY (SELECT TOP 1 w.Id FROM dbo.NS_LAMVIECTAINHA w WHERE w.UserId = p.TkId AND ISNULL(w.IsDeleted, 0) = 0 AND w.TrangThaiDuyetId = 2 AND CAST(w.ThoiGian AS DATE) = @Ngay) wf
        -- 06/12/2026: ngày đi / về công tác đã duyệt không tính đi muộn
        OUTER APPLY (SELECT TOP 1 x.Loai FROM dbo.fn_CC_DangKyNgay(p.TkId, @Ngay) x WHERE x.Loai = 'CONGTAC' AND x.NgayDiVe = 1) ctx;

        IF @iLenh = 'hn-nhac'
        BEGIN
            DECLARE @NhacIds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
            IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 INSERT @NhacIds SELECT TkId FROM @Hn WHERE TrangThai = 'CHUA' AND DaNhac = 0;
            ELSE INSERT @NhacIds SELECT DISTINCT h.TkId FROM OPENJSON(@j, '$.Ids') x JOIN @Hn h ON h.TkId = TRY_CONVERT(UNIQUEIDENTIFIER, x.value) WHERE h.TrangThai IN ('CHUA', 'VAO') AND h.DaNhac = 0;
            DECLARE @NdN NVARCHAR(MAX) = (SELECT Nd = N'Bạn chưa chấm công ' + CASE WHEN @Ngay = @HomNay THEN N'hôm nay' ELSE N'ngày ' + CONVERT(VARCHAR(10), @Ngay, 103) END
                                                  + N'. Mở «Chấm công tại hiện trường» trên điện thoại (công ty hoặc hiện trường dự án) để chấm.', Kieu = 'MOTLAN', Khoa = @KhoaNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', Id, 'NHAC', N'Nhắc chấm công ' + CONVERT(VARCHAR(5), @Ngay, 103), @NdN, N'/ChamCongTaiHienTruong/Index', 'warn', 0, 0, GETDATE(), LEFT(@u, 100), GETDATE() FROM @NhacIds;
            SELECT (SELECT @@ROWCOUNT AS SoNhac FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- thời vụ theo dự án được phân công (cùng quyền Chấm công nhanh)
        DECLARE @QDs1 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs1 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        DECLARE @HnDa NVARCHAR(MAX) = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, nl.SoNhanLuc AS NhanLuc,
                   (SELECT COUNT(DISTINCT ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS DaVao,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = d.Id AND dd.Ngay = @Ngay AND dd.TrangThai IN ('CM', 'NN')) AS DiemDanh,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.HopLe = 0) AS GanCo,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT COUNT(*) AS SoNhanLuc FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @Ngay)) nl
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND EXISTS (SELECT 1 FROM @QDs1 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1)
              AND (nl.SoNhanLuc > 0 OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @Ngay) OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai IN (0, 2)))
            ORDER BY d.MaDuAn FOR JSON PATH);
        IF @HnTatCa = 0 AND NOT EXISTS (SELECT 1 FROM @Pv) AND @HnDa IS NULL
            THROW 51391, N'Bạn chưa quản lý nhân sự nào (chưa là người quản lý trực tiếp, chưa được giao quản lý chấm công dự án).', 1;
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, @HnTatCa AS TatCa, CONVERT(VARCHAR(5), @CaBd, 108) AS CaBatDau, CONVERT(VARCHAR(5), @CaKt, 108) AS CaKetThuc,
                       CASE WHEN DATEPART(WEEKDAY, @Ngay) = 1 OR (@@DATEFIRST = 7 AND DATEPART(WEEKDAY, @Ngay) = 1) THEN 1 ELSE 0 END AS ChuNhat,
                       JSON_QUERY((SELECT COUNT(*) AS NhanVien, SUM(CASE WHEN TrangThai IN ('VAO', 'DU') THEN 1 ELSE 0 END) AS DaCham, SUM(CASE WHEN TrangThai = 'CHUA' THEN 1 ELSE 0 END) AS ChuaCham,
                               SUM(CASE WHEN Muon > 0 THEN 1 ELSE 0 END) AS DiMuon, SUM(CASE WHEN ThieuRa = 1 THEN 1 ELSE 0 END) AS ThieuRa,
                               SUM(CASE WHEN TrangThai = 'NGHI' THEN 1 ELSE 0 END) AS NghiPhep, SUM(CASE WHEN TrangThai = 'XINNGHI' THEN 1 ELSE 0 END) AS XinNghi,
                               SUM(CASE WHEN TrangThai = 'WFH' THEN 1 ELSE 0 END) AS LamTaiNha, SUM(CASE WHEN HienTruong IS NOT NULL THEN 1 ELSE 0 END) AS HienTruong
                        FROM @Hn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tong,
                       JSON_QUERY(ISNULL((SELECT CAST(p.TkId AS VARCHAR(36)) AS TkId, CAST(p.NsId AS VARCHAR(36)) AS NsId, p.UserName, p.HoTen, p.PhongBan, p.QuanLy, h.TrangThai,
                                                 CONVERT(VARCHAR(5), h.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), h.GioRa, 108) AS GioRa, h.Muon, h.ThieuRa, h.HienTruong,
                                                 CAST(h.NghiId AS VARCHAR(36)) AS NghiId, CAST(h.WfhId AS VARCHAR(36)) AS WfhId, h.DaNhac
                                          FROM @Pv p JOIN @Hn h ON h.TkId = p.TkId
                                          ORDER BY CASE h.TrangThai WHEN 'CHUA' THEN 0 WHEN 'XINNGHI' THEN 1 WHEN 'VAO' THEN 2 ELSE 3 END, h.ThieuRa DESC, h.Muon DESC, p.PhongBan, p.HoTen FOR JSON PATH), N'[]')) AS Ds,
                       JSON_QUERY(ISNULL(@HnDa, N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.HR_CHAMCONG_BOSUNG b WHERE b.TrangThai = 0 AND b.TaiKhoanId <> ISNULL(@TkH, '00000000-0000-0000-0000-000000000000')
                          AND (@HnSua = 1
                               OR dbo.fn_HR_LaQuanLyCua(@u, b.TaiKhoanId) = 1)) AS SoBoSungCho
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- 04/12: CHẤM CÔNG BẰNG ĐIỆN THOẠI (tài khoản, Chấm công tại hiện trường): TH1 công ty · TH2 hiện trường dự án ---------- */
    IF @iLenh IN ('cty-duan', 'cty-cham')
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @TkC UNIQUEIDENTIFIER, @NsC UNIQUEIDENTIFIER;
        SELECT TOP 1 @TkC = Id, @NsC = NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0;
        IF @TkC IS NULL THROW 51350, N'Không tìm thấy tài khoản.', 1;
        -- dự án ĐƯỢC PHÂN CÔNG: nhân lực dự án (thời vụ / nhân sự chỉnh lý / HR_NHANSU_DUAN), phân công nhân sự dự án, chủ trì, người quản lý chấm công
        DECLARE @ctyDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ctyDa SELECT DISTINCT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1 AND (
              d.NguoiChuTriId = @TkC
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = d.Id AND p.NhanSuId = @TkC AND ISNULL(p.IsDeleted, 0) = 0)
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.HR_NHANSU_DUAN n WHERE n.DuAnId = d.Id AND n.NhanSuId = @NsC AND ISNULL(n.IsDeleted, 0) = 0 AND ISNULL(n.DenNgay, '9999-12-31') >= @HomNay))
           OR (@NsC IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @NsC AND q.TrangThai = 1 AND q.DuAnId = d.Id)));
        IF @iLenh = 'cty-duan'
        BEGIN
            SET @kq = (SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM,
                              JSON_QUERY((SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.MacDinh FROM (
                                          SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, 1 AS MacDinh, 0 AS Uu
                                          FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = d.Id AND v.LAT IS NOT NULL
                                          UNION ALL
                                          SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), 0, 1
                                          FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = d.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.LAT IS NOT NULL
                                          ) q ORDER BY q.Uu, q.Ten FOR JSON PATH)) AS Diem
                       FROM @ctyDa x JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.Id OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
                       ORDER BY d.MaDuAn FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, (SELECT TOP 1 q.UserName FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN q ON q.Id = a.NguoiQuanLyId WHERE a.Id = @TkC) AS QuanLy,
                           (SELECT x.Loai, x.DiaDiem, x.NgayDiVe, CONVERT(VARCHAR(10), x.TuNgay, 23) AS TuNgay, CONVERT(VARCHAR(10), x.DenNgay, 23) AS DenNgay, x.NoiDung,
                                   CAST(x.DuAnId AS VARCHAR(36)) AS DuAnId, dk.MaDuAn, dk.TenDuAn, dv.LAT AS Lat, dv.LON AS Lon, dv.BanKinhM   -- WF-D-1412: công tác theo dự án
                            FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x LEFT JOIN dbo.DUAN_QUANLYDUAN dk ON dk.Id = x.DuAnId
                            OUTER APPLY (SELECT TOP 1 v.LAT, v.LON, ISNULL(v.BanKinhM, 300) AS BanKinhM FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = x.DuAnId AND v.LAT IS NOT NULL) dv FOR JSON PATH) AS DangKy
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        -- cty-cham: gọi NGAY SAU khi lượt chấm (ảnh + GPS) đã ghi CHAMCONG theo cách cũ thành công
        DECLARE @KieuC VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'CTY')), @VaoC BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.IsCheckIn')), 1);
        DECLARE @TenC NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @NsC), @u), @GioC DATETIME = GETDATE();
        DECLARE @CcC UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.CHAMCONG WHERE NhanVienId = @TkC AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao);
        -- 06/12/2026: TH3 LÀM TỪ XA (đơn «Làm việc tại nhà» đã duyệt, bắt buộc tóm tắt đầu việc) · TH4 CÔNG TÁC (lịch công tác lãnh đạo đã duyệt, có tên trong thành phần)
        IF @KieuC IN ('WFH', 'CONGTAC')
        BEGIN
            DECLARE @DkC NVARCHAR(500), @DkDa UNIQUEIDENTIFIER;
            SELECT TOP 1 @DkC = ISNULL(x.DiaDiem, N''), @DkDa = x.DuAnId FROM dbo.fn_CC_DangKyNgay(@TkC, @HomNay) x WHERE x.Loai = @KieuC ORDER BY CASE WHEN x.DuAnId IS NULL THEN 1 ELSE 0 END;
            IF @DkC IS NULL THROW 51353, N'Hôm nay bạn chưa có đơn đã duyệt cho hình thức này (Làm việc tại nhà / Lịch công tác).', 1;
            DECLARE @TtC NVARCHAR(800) = LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.TomTat'), N''))), 800);
            IF @KieuC = 'WFH' AND LEN(@TtC) < 5 THROW 51354, N'Ghi tóm tắt đầu việc (ít nhất 5 ký tự) để trưởng phòng đối soát.', 1;
            /* WF-D-1412: công tác theo dự án — so vị trí với điểm thi công / toạ độ dự án GẦN NHẤT của lịch công tác (không so văn phòng); chỉ cảnh báo, không chặn. */
            DECLARE @CtCb NVARCHAR(300) = NULL, @CtMa NVARCHAR(200) = NULL;
            IF @KieuC = 'CONGTAC' AND @DkDa IS NOT NULL
            BEGIN
                DECLARE @CtLat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lat')), @CtLon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lon')), @CtDo INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @CtKc INT, @CtBk INT;
                SET @CtMa = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DkDa);
                SELECT @CtKc = KhoangCachM, @CtBk = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DkDa, @CtLat, @CtLon);
                IF @CtKc IS NOT NULL AND @CtKc > @CtBk + CASE WHEN ISNULL(@CtDo, 0) > 100 THEN 100 ELSE ISNULL(@CtDo, 0) END
                    SET @CtCb = N'ngoài bán kính dự án ' + ISNULL(@CtMa, N'') + N': cách ' + FORMAT(@CtKc, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@CtBk AS NVARCHAR(10)) + N' m)';
            END
            DECLARE @NhC NVARCHAR(200) = CASE WHEN @KieuC = 'WFH' THEN N'làm từ xa' ELSE N'công tác' + CASE WHEN @CtMa IS NOT NULL THEN N' dự án ' + @CtMa ELSE N'' END + CASE WHEN @DkC <> N'' THEN N' ' + @DkC ELSE N'' END END;
            IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': ' + @NhC + CASE WHEN @TtC <> N'' THEN N' — ' + @TtC ELSE N'' END + CASE WHEN @CtCb IS NOT NULL THEN N' ⚠ ' + @CtCb ELSE N'' END, 2000) WHERE Id = @CcC;
            DECLARE @Td3 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · ' + @NhC, 300);
            DECLARE @Nd3 NVARCHAR(600) = LEFT(CASE WHEN @TtC <> N'' THEN N'Đầu việc: ' + @TtC + N'. ' ELSE N'' END + N'Chấm công bằng điện thoại (ảnh + vị trí) theo đơn đã duyệt.' + CASE WHEN @CtCb IS NOT NULL THEN N' ⚠ ' + @CtCb + N'.' ELSE N'' END + N' Đối soát ở Quản lý chấm công.', 600);
            DECLARE @Md3 VARCHAR(10) = CASE WHEN @CtCb IS NOT NULL THEN 'bad' ELSE 'info' END;
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td3, @Nd3, N'/QuanLyChamCong/Index', @u, @Md3;
            SELECT (SELECT 1 AS Ok, N'Đã ghi nhận ' + @NhC + CASE WHEN @CtCb IS NOT NULL THEN N' — ⚠ ' + @CtCb ELSE N'' END + N' và báo người quản lý trực tiếp.' AS ThongBao, CASE WHEN @CtCb IS NOT NULL THEN 1 ELSE 0 END AS CanhBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @KieuC <> 'DUAN'
        BEGIN   -- TH1 LÀM VIỆC CÔNG TY: dữ liệu như cũ, chỉ báo trưởng phòng / quản lý trực tiếp
            DECLARE @Td1 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' · làm việc công ty', 300);
            DECLARE @Nd1 NVARCHAR(600) = N'Chấm công bằng điện thoại tại công ty (ảnh + vị trí). Xem ở Quản lý chấm công.';
            EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td1, @Nd1, N'/QuanLyChamCong/Index', @u, 'info';
            SELECT (SELECT 1 AS Ok, N'Đã báo người quản lý trực tiếp.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- TH2 TẠI HIỆN TRƯỜNG DỰ ÁN: chịu quản lý như lao động thời vụ của dự án (nhật ký chấm, so bán kính, gắn cờ, theo dõi + thông báo tức thì)
        DECLARE @DaC UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
        IF @DaC IS NULL OR NOT EXISTS (SELECT 1 FROM @ctyDa WHERE Id = @DaC) THROW 51352, N'Chọn dự án bạn được phân công.', 1;
        DECLARE @LatC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lat')), @LonC DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@j, '$.Lon'));
        DECLARE @DoC INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.DoChinhXac'))), @VLatC FLOAT, @VLonC FLOAT, @BkC INT, @MaC NVARCHAR(200) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DaC);
        SELECT @VLatC = Lat, @VLonC = Lon, @BkC = BanKinhM FROM dbo.fn_CL_CHAMNHANH_DiemGan(@DaC, @LatC, @LonC);   -- 08/12: điểm thi công GẦN NHẤT (nhiều điểm/dự án), linh hoạt chỉ cảnh báo
        IF @BkC IS NULL SET @BkC = 300;
        DECLARE @KcC INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLatC, @VLonC, @LatC, @LonC), @CbC NVARCHAR(300) = NULL;
        IF @LatC IS NULL SET @CbC = N'không có vị trí GPS';
        ELSE IF @KcC IS NOT NULL AND @KcC > @BkC + CASE WHEN ISNULL(@DoC, 0) > 100 THEN 100 ELSE ISNULL(@DoC, 0) END SET @CbC = N'ngoài bán kính: cách ' + FORMAT(@KcC, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BkC AS NVARCHAR(10)) + N' m)';
        ELSE IF @DoC > 100 SET @CbC = N'sai số GPS ±' + CAST(@DoC AS NVARCHAR(10)) + N' m';
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
        VALUES ('TK', 'OK', LEFT(CASE WHEN @VaoC = 1 THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioC, 108) + N' — chấm công bằng điện thoại tại hiện trường (NV công ty)', 300), @NsC, @DaC, @HomNay,
                CASE WHEN @VaoC = 1 THEN 'VAO' ELSE 'RA' END, @GioC, @u, @LatC, @LonC, @DoC, @KcC, CASE WHEN @CbC LIKE N'ngoài%' OR @CbC LIKE N'không có vị trí%' THEN 1 ELSE 0 END,
                @iIP, @iThietBi, 1, CASE WHEN @CbC IS NULL THEN 1 ELSE 0 END, @CbC, @CcC);
        IF @CcC IS NOT NULL UPDATE dbo.CHAMCONG SET GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N': hiện trường ' + ISNULL(@MaC, N'') + CASE WHEN @CbC IS NOT NULL THEN N' ⚠ ' + @CbC ELSE N'' END, 500) WHERE Id = @CcC;
        DECLARE @Td2 NVARCHAR(300) = LEFT(@TenC + N' chấm ' + CASE WHEN @VaoC = 1 THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioC, 108) + N' tại hiện trường ' + ISNULL(@MaC, N''), 300);
        DECLARE @Nd2 NVARCHAR(600) = LEFT(N'Chấm công bằng điện thoại tại hiện trường dự án ' + ISNULL(@MaC, N'') + CASE WHEN @KcC IS NOT NULL THEN N' (cách công trường ' + CAST(@KcC AS NVARCHAR(10)) + N' m)' ELSE N'' END
                                         + CASE WHEN @CbC IS NOT NULL THEN N'. ⚠ ' + @CbC ELSE N'' END + N'.', 600);
        DECLARE @Url2 NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@DaC AS VARCHAR(36))), @Md2 VARCHAR(10) = CASE WHEN @CbC IS NOT NULL THEN 'bad' ELSE 'info' END;
        EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkC, @Td2, @Nd2, @Url2, @u, @Md2, @DaC;   -- trưởng phòng / quản lý trực tiếp + người quản lý dự án
        SELECT (SELECT 1 AS Ok, CASE WHEN @CbC IS NULL THEN N'Đã ghi nhận tại hiện trường ' + ISNULL(@MaC, N'') ELSE N'Đã ghi nhận — ⚠ ' + @CbC END AS ThongBao, @KcC AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- dự án được chấm hộ / duyệt ---------- */
    IF @iLenh = 'duan' EXEC dbo.sp_CL_CHAMNHANH_UQ_DonDep;   -- 06/12: uỷ quyền hết hạn / cấp trên hết quyền → đóng dòng
    IF @iLenh = 'duan'
    BEGIN
        DECLARE @Q0 TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL);
        DECLARE @QDs2 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs2 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        -- 16/12 DUYET-QL-1612: người quản lý chấm công còn hiệu lực của mọi dự án + hồ sơ của người đang xem — tính một lần (không lặp theo từng dự án)
        DECLARE @QlToi UNIQUEIDENTIFIER = CASE WHEN @u LIKE N'ns:%' THEN TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(@u, 4, 36))
                                               ELSE (SELECT TOP 1 a.NhanSuId FROM dbo.TAIKHOAN a WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0) END;
        DECLARE @QlDs TABLE (DuAnId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, HoTen NVARCHAR(300), UyQuyen INT NOT NULL, INDEX ix CLUSTERED (DuAnId));
        INSERT @QlDs SELECT q.DuAnId, q.NhanSuId, t.HoTen, CASE WHEN q.UyQuyenTuId IS NULL THEN 0 ELSE 1 END
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
        WHERE q.DuAnId IS NOT NULL AND q.TrangThai = 1
          AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1);
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, dbo.fn_CL_BM12_LaSoHoa(d.Id) AS LaSoHoa,
                   (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) AS SoNguoi,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id AND g.TrangThai = 0 AND g.NhanSuId IS NOT NULL) AS SoChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS SoDangKy,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(DISTINCT l.NhanSuId) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai = 'VAO') AS NguoiVaoHomNay,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM, (SELECT qd.Quyen FROM @QDs2 qd WHERE qd.DuAnId = d.Id) AS Quyen,
                   CAST(ISNULL((SELECT TOP 1 ISNULL(b.BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id ORDER BY b.Id DESC), 1) AS INT) AS BatAnhDuAn,   -- 06/12: chưa cấu hình = bắt buộc
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_BATANH b WHERE b.TrangThai = 1 AND b.NhanSuId IS NULL AND b.DuAnId = d.Id) THEN 0 ELSE 1 END AS BatAnhMacDinh,
                   -- 07/12 Đợt 3: lúc người lao động phát sinh sự kiện gần nhất (quét / khai / đăng ký / đề xuất / dòng chấm công lao động) → FE tự chọn dự án mới nhất
                   CONVERT(VARCHAR(19), (SELECT MAX(z.Luc) FROM (
                        SELECT MAX(l.ThoiGian) AS Luc FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.KetQua = 'OK'
                        UNION ALL SELECT MAX(ISNULL(g.NgaySua, g.NgayTao)) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = d.Id
                        UNION ALL SELECT MAX(k.NgayTao) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id
                        UNION ALL SELECT MAX(x.NgayGui) FROM dbo.CL_DEXUAT x WHERE x.DuAnId = d.Id
                        UNION ALL SELECT MAX(ISNULL(c.NgaySua, c.NgayTao)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = d.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayTao <= GETDATE()) z), 120) AS SuKienCuoi,
                   -- 16/12 DUYET-QL-1612 (chủ dự án «thẻ duyệt ghi tên dự án và người quản lý, có tên mình thì đánh dấu»): chủ trì + người quản lý chấm công còn hiệu lực; LaToi = người đang xem
                   (SELECT u.HoTen, MAX(u.LaToi) AS LaToi, MAX(u.ChuTri) AS ChuTri, MIN(u.UyQuyen) AS UyQuyen FROM (
                        SELECT ISNULL(t.HoTen, LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N'')))) AS HoTen, ISNULL(t.Id, a.Id) AS NsId, 1 AS ChuTri, 0 AS UyQuyen,
                               CASE WHEN a.UserName = @u OR t.Id = @QlToi THEN 1 ELSE 0 END AS LaToi
                        FROM dbo.TAIKHOAN a LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = a.NhanSuId WHERE a.Id = d.NguoiChuTriId
                        UNION ALL
                        SELECT x.HoTen, x.NhanSuId, 0, x.UyQuyen, CASE WHEN x.NhanSuId = @QlToi THEN 1 ELSE 0 END FROM @QlDs x WHERE x.DuAnId = d.Id
                    ) u GROUP BY u.NsId, u.HoTen ORDER BY MAX(u.ChuTri) DESC, MIN(u.UyQuyen), u.HoTen FOR JSON PATH) AS QuanLy
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1   -- mọi dự án công ty (dự án có nhân lực lên đầu)
              AND EXISTS (SELECT 1 FROM @QDs2 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1)   -- chỉ dự án được CEO phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) THEN 0 ELSE 1 END, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn,
                       (SELECT CAST(Id AS VARCHAR(36)) AS Id, TenCa, CONVERT(VARCHAR(5), ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), ThoiGianKetThuc, 108) AS KetThuc
                        FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau FOR JSON PATH) AS Ca,
                       @Q0 AS Quyen, CASE WHEN @u LIKE N'ns:%' THEN 1 ELSE 0 END AS KhongTaiKhoan, CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1 THEN 1 ELSE 0 END AS LaCeo,
                       -- 05/12: người quản lý nhân sự công ty (ceo / quản trị / quyền xem «Quản lý chấm công» / có cấp dưới) → thấy «Chấm công hôm nay»
                       CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1
                                 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1
                                 OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.TAIKHOAN c ON c.NguoiQuanLyId = a.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.IsActived, 1) = 1 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0))
                            THEN 1 ELSE 0 END AS QuanLyNs,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a JOIN dbo.NHANSUCHINHLY n ON n.NhanSuId = a.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0 WHERE a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS CaNhan
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- CEO PHÂN CÔNG người theo dõi / quản lý chấm công (người trong ThongTinNhanSu, không cần tài khoản) ---------- */
    IF @iLenh LIKE 'pq-%'
    BEGIN
        -- ceo / quản trị: mọi dự án. NGƯỜI ĐƯỢC CEO UỶ QUYỀN (quyền Duyệt cuối — bit 8, có tài khoản): chỉ phân công trong dự án mình được uỷ quyền
        DECLARE @pqCeo BIT = CASE WHEN @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_CoChucNang(@u, 'chamcongchinhly_moiduancontroller') = 1) THEN 1 ELSE 0 END;
        DECLARE @pqUq BIT = CASE WHEN @pqCeo = 0 AND @u NOT LIKE N'ns:%' AND @DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 8) = 8 THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-thuhoi' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND q.DuAnId IS NOT NULL
                                                                     AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, q.DuAnId) & 8) = 8) THEN 1 ELSE 0 END;
        IF @iLenh = 'pq-tim' AND @pqCeo = 0
            SET @pqUq = CASE WHEN @u NOT LIKE N'ns:%' AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND a.UserName = @u AND ISNULL(a.IsDeleted, 0) = 0
                                                                     WHERE q.TrangThai = 1 AND q.Quyen & 8 = 8) THEN 1 ELSE 0 END;
        IF @pqCeo = 0 AND @pqUq = 0 THROW 51371, N'Chỉ ceo / quản trị hoặc người được CEO uỷ quyền (duyệt cuối) của dự án mới phân công người quản lý chấm công.', 1;
        IF @pqCeo = 0 AND (ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1) THROW 51374, N'Chỉ ceo / quản trị phân công «mọi dự án» hoặc xem phân công mọi dự án.', 1;
        IF @iLenh = 'pq-ds'
        BEGIN
            SET @kq = (SELECT CAST(q.Id AS VARCHAR(36)) AS Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(q.NhanSuId), N'') AS ThieuTTNS,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId = q.NhanSuId) THEN 1 ELSE 0 END AS DaKhoaDT,
                              CAST(q.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn, q.Quyen, q.GhiChu, CONVERT(VARCHAR(10), q.NgayCap, 23) AS NgayCap, q.NguoiCap
                       FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId
                       WHERE q.TrangThai = 1 AND q.UyQuyenTuId IS NULL AND (@DuAnId IS NULL OR ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0) = 1 OR q.DuAnId IS NULL OR q.DuAnId = @DuAnId)
                       ORDER BY CASE WHEN q.DuAnId IS NULL THEN 0 ELSE 1 END, d.MaDuAn, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-tim'
        BEGIN
            DECLARE @tk2 NVARCHAR(100) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Q'), N'')));
            IF LEN(@tk2) < 2 THROW 51372, N'Nhập ít nhất 2 ký tự (tên, CCCD hoặc SĐT).', 1;
            SET @kq = (SELECT TOP 20 CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                              CASE WHEN LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN N'…' + RIGHT(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai), 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) AS SDT,   /* 06/12: số đầy đủ cho nút «Zalo» (lệnh chỉ cho ceo / người được uỷ quyền) */
                              CASE WHEN NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND LEN(dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai)) >= 9 THEN 1 ELSE 0 END AS DuThongTin,
                              (SELECT TOP 1 a.UserName FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) AS TaiKhoan,
                              dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) AS Khoi,
                              NULLIF(dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id), N'') AS ThieuTTNS,   -- 04/12: chỉ hồ sơ đủ thông tin mới được giao
                              (SELECT TOP 1 pb.TenGoi FROM dbo.DM_PHONGBAN pb WHERE pb.Id = t.PhongBanId) AS PhongBan
                       FROM dbo.THONGTINNHANSU t
                       -- 04/12: tìm KHÔNG DẤU, nhiều chữ theo thứ tự («ho huu hieu», «hieu»), CCCD / SĐT / mã NV; trả 20 người khớp nhất (đủ nhanh với hàng chục nghìn hồ sơ)   -- 04/12 tối: Latin1_General_CI_AI (Vietnamese_CI_AI coi â ư ơ ă ê ô đ là chữ riêng → «xuan» không ra «Xuân»)
                       WHERE ISNULL(t.IsDeleted, 0) = 0 AND (t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + REPLACE(@tk2, N' ', N'%') + N'%' COLLATE Latin1_General_CI_AI
                              OR t.CCCD LIKE (N'%' + @tk2 + N'%') COLLATE Latin1_General_CI_AI OR dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) LIKE N'%' + REPLACE(@tk2, N' ', N'') + N'%' OR t.MaNhanSu LIKE (N'%' + @tk2 + N'%') COLLATE Latin1_General_CI_AI)
                       -- 04/12: ƯU TIÊN người của công ty (có tài khoản hoặc khối chính thức), rồi hồ sơ đủ thông tin, rồi khớp tên liền
                       ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN a WHERE a.NhanSuId = t.Id AND ISNULL(a.IsDeleted, 0) = 0) OR dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) = 'CHINHTHUC' THEN 0 ELSE 1 END,
                                CASE WHEN dbo.fn_CL_CHAMNHANH_ThieuTTNS(t.Id) = N'' THEN 0 ELSE 1 END,
                                CASE WHEN t.HoTen COLLATE Latin1_General_CI_AI LIKE N'%' + @tk2 + N'%' COLLATE Latin1_General_CI_AI THEN 0 ELSE 1 END, t.HoTen FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        IF @iLenh = 'pq-cap'
        BEGIN
            DECLARE @NsP UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')), @QP TINYINT = ISNULL(TRY_CONVERT(TINYINT, JSON_VALUE(@j, '$.Quyen')), 2);
            DECLARE @TatCaDA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.TatCa')), 0);
            IF @NsP IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @NsP AND ISNULL(IsDeleted, 0) = 0) THROW 51373, N'Chọn người trong Thông tin nhân sự.', 1;
            IF @TatCaDA = 0 AND (@DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId)) THROW 51311, N'Chưa chọn dự án.', 1;
            -- 04/12: chỉ người có hồ sơ ĐẦY ĐỦ trong Thông tin nhân sự mới được giao quản lý chấm công dự án
            DECLARE @thieuP NVARCHAR(200) = dbo.fn_CL_CHAMNHANH_ThieuTTNS(@NsP);
            IF 1 = 0 /* 09/12 CHICANTEN: chỉ cần có tên trong Thông tin nhân sự — thiếu hồ sơ không chặn, FE gắn nhãn */ AND @thieuP <> N'' BEGIN DECLARE @mThieu NVARCHAR(400) = N'Hồ sơ chưa đủ thông tin (thiếu ' + @thieuP + N'). Bổ sung trong Thông tin nhân sự rồi giao lại.'; THROW 51375, @mThieu, 1; END
            -- 04/12: THAY người (ThayId = phân công cũ cùng phạm vi): người mới nhận quyền của người cũ, người cũ bị thu hồi. Dữ liệu chấm công / duyệt đã ghi giữ nguyên.
            DECLARE @ThayId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.ThayId')), @QCu TINYINT;
            IF @ThayId IS NOT NULL
            BEGIN
                SELECT @QCu = Quyen FROM dbo.CL_CHAMNHANH_QUANLY WHERE Id = @ThayId AND TrangThai = 1
                   AND ((@TatCaDA = 0 AND DuAnId = @DuAnId) OR (@TatCaDA = 1 AND DuAnId IS NULL));
                IF @QCu IS NULL THROW 51376, N'Phân công cần thay không còn hiệu lực (đã thu hồi / khác dự án).', 1;
                IF JSON_VALUE(@j, '$.Quyen') IS NULL SET @QP = @QCu;
            END
            SET @QP = @QP & 30; IF @QP = 0 SET @QP = 2;   -- 2 chấm hộ/điểm danh · 4 duyệt (không TK: chỉ kiểm tra) · 8 duyệt cuối (cần TK) · 16 theo dõi chi phí
            DECLARE @DaP UNIQUEIDENTIFIER = CASE WHEN @TatCaDA = 1 THEN NULL ELSE @DuAnId END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL)))
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET Quyen = @QP, GhiChu = ISNULL(LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), GhiChu), NgayCap = GETDATE(), NguoiCap = @u,
                       UyQuyenTuId = NULL, Cap = 0, HieuLucTu = NULL, HetHan = NULL, Kenh = NULL   -- 06/12: CEO giao trực tiếp → thành phân công gốc
                WHERE NhanSuId = @NsP AND TrangThai = 1 AND ((DuAnId = @DaP) OR (DuAnId IS NULL AND @DaP IS NULL));
            ELSE INSERT dbo.CL_CHAMNHANH_QUANLY (NhanSuId, DuAnId, Quyen, GhiChu, NguoiCap) VALUES (@NsP, @DaP, @QP, LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u);
            IF @ThayId IS NOT NULL
                UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u
                WHERE Id = @ThayId AND TrangThai = 1 AND NhanSuId <> @NsP;
            SELECT (SELECT 1 AS Ok, CASE WHEN @ThayId IS NOT NULL THEN 1 ELSE 0 END AS DaThay FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'pq-thuhoi'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_QUANLY SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u WHERE Id = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')) AND TrangThai = 1;
            SELECT (SELECT @@ROWCOUNT AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        ;THROW 51319, N'Lệnh không hợp lệ.', 1;
    END

    /* ---------- HẬU KIỂM chạy tay bất cứ lúc nào (quyền Duyệt); BackgroundService BE cũng chạy định kỳ ---------- */
    IF @iLenh = 'hau-kiem'
    BEGIN
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 4) = 0 OR @u LIKE N'ns:%' THROW 51370, N'Cần tài khoản có quyền Duyệt «Chấm công lao động» để chạy hậu kiểm.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_HauKiem @Ngay, @u, @DuAnId;   -- bất cứ lúc nào; có dự án thì chỉ dự án đó
        RETURN;
    END

    /* ---------- 07/12: THẺ RIÊNG THEO DANH SÁCH NGƯỜI (helper SBChamNhanh.qrNguoi ở hồ sơ / ngăn xem / NSCL — màn không có dự án) ----------
       CHỈ ĐỌC, không sinh token; chỉ thẻ CANHAN đang hiệu lực thuộc dự án người xem có quyền chấm công (bit 1). Tối đa 500 người / lần. */
    IF @iLenh = 'the-ma'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tmNs TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @tmNs SELECT DISTINCT TOP (500) x.Id FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS Id) x WHERE x.Id IS NOT NULL;
        SET @kq = (
            SELECT CAST(th.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, th.Token, CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   CAST(th.DuAnId AS VARCHAR(36)) AS DuAnId, d.MaDuAn, d.TenDuAn
            FROM @tmNs n
            CROSS APPLY (SELECT TOP 1 x.NhanSuId, x.Token, x.HieuLucTu, x.HetHan, x.DuAnId FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = n.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            JOIN dbo.THONGTINNHANSU t ON t.Id = th.NhanSuId
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = th.DuAnId
            WHERE th.DuAnId IS NOT NULL AND (dbo.fn_CL_CHAMNHANH_Quyen(@u, th.DuAnId) & 1) = 1
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- QUẢN LÝ MÃ CHẤM CÔNG CÁC DỰ ÁN CÔNG TY: mọi dự án đang hoạt động + tình trạng mã chung / vị trí / nhân lực ---------- */
    IF @iLenh = 'ma-ds'
    BEGIN
        DECLARE @QNull3 TINYINT = ISNULL(dbo.fn_CL_CHAMNHANH_Quyen(@u, NULL), 0);   -- 13/12: tính một lần (trước gọi 2 lần)
        IF (@QNull3 & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu NULL, NULL;   -- dự án mới tạo: tự phát sinh mã
        DECLARE @QDs3 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs3 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        SET @kq = (
            SELECT CAST(d.Id AS VARCHAR(36)) AS Id, d.MaDuAn, d.TenDuAn, sh.LaSoHoa,   -- 13/12 hiệu năng: bảng nội tuyến, không gọi hàm từng dòng
                   nl3.SoNguoi,   -- 13/12: đếm một lần (dùng lại khi sắp xếp)
                   m.Token, CONVERT(VARCHAR(10), m.NgayCap, 23) AS NgayCap, m.NguoiCap, CONVERT(VARCHAR(10), m.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), m.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = d.Id) AS SoDienThoai,
                   v.LAT AS Lat, v.LON AS Lon, v.BanKinhM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = d.Id AND l.Ngay = @HomNay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS LuotHomNay,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = d.Id AND n.TrangThai IN (0, 2)) AS ChoDuyet,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = d.Id AND k.TrangThai = 0) AS DangKyCho,
                   -- người quản lý được CEO phân công riêng cho dự án (không tính người phân công «tất cả dự án»)
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.TrangThai = 1) AS SoQuanLy,
                   STUFF((SELECT TOP 3 N', ' + t.HoTen FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.THONGTINNHANSU t ON t.Id = q.NhanSuId
                          WHERE q.DuAnId = d.Id AND q.TrangThai = 1 ORDER BY q.NgayCap FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS TenQuanLy
            FROM dbo.DUAN_QUANLYDUAN d
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = d.Id AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) m
            OUTER APPLY (SELECT TOP 1 LAT, LON, BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = d.Id) v
            OUTER APPLY dbo.fn_CL_BM12_LaSoHoaT(d.Id) sh
            OUTER APPLY (SELECT COUNT(*) AS SoNguoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(d.Id, @HomNay)) nl3
            WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.IsActived, 1) = 1
              AND EXISTS (SELECT 1 FROM @QDs3 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1)   -- chỉ dự án được phân công (ceo/admin: tất cả)
            ORDER BY CASE WHEN m.Token IS NOT NULL THEN 0 ELSE 1 END, nl3.SoNguoi DESC, d.MaDuAn
            FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS DuAn, @QNull3 AS Quyen,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId IS NULL AND q.TrangThai = 1) AS SoQuanLyTatCa,
                       CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 THEN 1 ELSE 0 END AS LaCeo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- quét MÃ XÁC NHẬN của người đăng ký (tổ trưởng / quản lý duyệt tại chỗ) ---------- */
    IF @iLenh = 'dk-ma'
    BEGIN
        DECLARE @MaXn VARCHAR(64) = LOWER(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Ma'), '')))), @DkXn UNIQUEIDENTIFIER, @DaXn UNIQUEIDENTIFIER;
        IF LEN(@MaXn) = 40 AND @MaXn NOT LIKE '%[^0-9a-f]%' SELECT @DkXn = Id, @DaXn = DuAnId FROM dbo.CL_CHAMNHANH_DANGKY WHERE MaXacNhan = @MaXn;
        IF @DkXn IS NULL THROW 51365, N'Mã xác nhận không hợp lệ.', 1;
        IF (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaXn) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT (SELECT CAST(k.Id AS VARCHAR(36)) AS Id, LOWER(CAST(k.DuAnId AS VARCHAR(36))) AS DuAnId, d.TenDuAn, d.MaDuAn, k.HoTen, k.SDT, k.CCCD, k.TrangThai, k.LyDo, k.NguoiDuyet,
                       CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, tt.HoTen AS ToTruong,
                       k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                       dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                       (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                       dbo.fn_CL_CHAMNHANH_Quyen(@u, k.DuAnId) AS Quyen,
                       JSON_QUERY(ISNULL((SELECT a.Loai, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                                          FROM dbo.CL_CHAMNHANH_ANH a WHERE a.DangKyId = k.Id AND a.Data IS NOT NULL ORDER BY a.Loai FOR JSON PATH), N'[]')) AS Anh
                FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                WHERE k.Id = @DkXn FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- THEO DÕI (04/12): gắn ở Thông tin nhân sự + Trang chủ — mọi dự án người dùng được phân công (ceo / quản trị: tất cả)
         Kieu 'cham'  : người VỪA CHẤM CÔNG trong ngày (mới nhất trước) + tổng theo dự án
         Kieu 'dangky': người ĐĂNG KÝ LÀM VIỆC (người mới chưa có hồ sơ) — chờ xác nhận / trả lại / đã duyệt / từ chối ---------- */
    IF @iLenh = 'theo-doi'
    BEGIN
        IF @u LIKE N'ns:%' THROW 51319, N'Lệnh không hợp lệ.', 1;
        DECLARE @tdDa TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, MaDuAn NVARCHAR(200), TenDuAn NVARCHAR(500));
        DECLARE @QDs4 TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, Quyen TINYINT NOT NULL); INSERT @QDs4 SELECT DuAnId, Quyen FROM dbo.fn_CL_CHAMNHANH_QuyenDs(@u);   -- 13/12 hiệu năng: quyền mọi dự án tính một lần
        INSERT @tdDa SELECT d.Id, d.MaDuAn, d.TenDuAn FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR d.Id = @DuAnId) AND EXISTS (SELECT 1 FROM @QDs4 qd WHERE qd.DuAnId = d.Id AND (qd.Quyen & 1) = 1);
        DECLARE @tdKieu VARCHAR(10) = LOWER(ISNULL(JSON_VALUE(@j, '$.Kieu'), 'cham'));
        -- 'moi': THÔNG BÁO TỨC THÌ trên màn hình quản lý / ceo — chỉ các lượt chấm MỚI hơn lượt đã thấy (TuLogId); lần đầu chỉ trả mốc MaxId
        IF @tdKieu = 'moi'
        BEGIN
            DECLARE @tuLog BIGINT = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.TuLogId'));
            SELECT (SELECT (SELECT MAX(l.Id) FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId WHERE l.Ngay >= DATEADD(DAY, -1, @HomNay) AND l.KetQua = 'OK' AND l.Loai IS NOT NULL) AS MaxId,
                           JSON_QUERY(CASE WHEN @tuLog IS NULL THEN N'[]' ELSE ISNULL((SELECT TOP 20 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                                                 CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.CachCham, CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END AS GanCo, CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                                          WHERE l.Id > @tuLog AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND (@u <> l.NguoiCham OR l.NguoiCham IS NULL)
                                          ORDER BY l.Id DESC FOR JSON PATH), N'[]') END) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0 AND (@tuLog IS NOT NULL AND k.NgayTao > DATEADD(MINUTE, -2, GETDATE()))) AS DangKyMoi
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        IF @tdKieu = 'dangky'
        BEGIN
            DECLARE @tdTT INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = mọi trạng thái (30 ngày gần nhất + mọi đăng ký còn chờ)
            SET @kq = (SELECT TOP 300 CAST(k.Id AS VARCHAR(36)) AS Id, CAST(k.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn, k.HoTen,
                              CASE WHEN LEN(k.SDT) >= 9 THEN N'…' + RIGHT(k.SDT, 3) END AS SDT3, dbo.fn_CL_CHAMNHANH_SoDT(k.SDT) AS SDT,   /* 06/12: nút «Zalo» (theo-doi chặn ns:) */ RIGHT(k.CCCD, 4) AS CCCD4, k.TrangThai, k.LyDo,
                              CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, CONVERT(VARCHAR(16), k.NgayDuyet, 120) AS NgayDuyet, dbo.fn_CL_CHAMNHANH_TenNguoi(k.NguoiDuyet) AS NguoiDuyet,
                              ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                              tt.HoTen AS ToTruong, CASE WHEN k.LAT IS NOT NULL THEN 1 ELSE 0 END AS CoViTri,
                              (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay
                       FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
                       WHERE (@tdTT IS NULL AND (k.TrangThai IN (0, 3) OR k.NgayTao >= DATEADD(DAY, -30, GETDATE()))) OR k.TrangThai = @tdTT
                       ORDER BY CASE WHEN k.TrangThai = 0 THEN 0 WHEN k.TrangThai = 3 THEN 1 ELSE 2 END, k.NgayTao DESC FOR JSON PATH);
            SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoCho,
                           (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 3) AS SoTraLai
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
            RETURN;
        END
        SET @kq = (SELECT TOP 500 l.Id AS LogId, CAST(l.DuAnId AS VARCHAR(36)) AS DuAnId, x.MaDuAn, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.Loai,
                          CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(5), l.ThoiGian, 108) AS LucGui, l.CachCham,
                          CASE WHEN l.CachCham = 'HO' THEN dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') END AS NguoiChamHo,
                          CAST(l.HopLe AS INT) AS HopLe, l.CanhBao, l.KhoangCachM, l.NgoaiPhamVi,
                          CASE WHEN l.DangKyId IS NOT NULL AND l.NhanSuId IS NULL THEN 1 ELSE 0 END AS NguoiMoi, CASE WHEN l.ChamCongCtyId IS NOT NULL THEN 1 ELSE 0 END AS CongTy,
                          CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh,
                          -- ngày công (đầu ngày) để DUYỆT / TỪ CHỐI NHIỀU ngay trên danh sách: TrangThai 0 chờ kiểm tra, 2 tạm tính (người mới), 1 đã duyệt, 9 từ chối
                          CASE WHEN l.ChamCongCtyId IS NULL THEN CAST(ng.Id AS VARCHAR(36)) END AS NgayId, CASE WHEN l.ChamCongCtyId IS NULL THEN ng.TrangThai END AS NgayTT,
                          -- 04/12: ai duyệt / kiểm tra ngày công này (thông tin chốt lúc duyệt)
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN ISNULL(ng.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(ng.NguoiDuyet, l.DuAnId)) END AS NguoiDuyetTT,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai IN (1, 9) THEN CONVERT(VARCHAR(16), ng.NgayDuyet, 120) END AS NgayDuyet,
                          CASE WHEN l.ChamCongCtyId IS NULL AND ng.TrangThai NOT IN (1, 9) THEN ng.NguoiKiemTraTT END AS NguoiKiemTraTT
                   FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                   LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
                   OUTER APPLY (SELECT TOP 1 g.Id, g.TrangThai, g.NguoiDuyet, g.NguoiDuyetTT, g.NgayDuyet, g.NguoiKiemTraTT FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = l.DuAnId AND g.Ngay = l.Ngay
                                  AND ((l.NhanSuId IS NOT NULL AND g.NhanSuId = l.NhanSuId AND g.DangKyId IS NULL) OR (l.NhanSuId IS NULL AND l.DangKyId IS NOT NULL AND g.DangKyId = l.DangKyId AND g.NhanSuId IS NULL))) ng
                   WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                   ORDER BY l.Id DESC FOR JSON PATH);
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS DuAnId, x.MaDuAn, x.TenDuAn,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'VAO' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoVao,
                                                 COUNT(DISTINCT CASE WHEN l.Loai = 'RA' THEN ISNULL(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36))) END) AS SoRa,
                                                 SUM(CASE WHEN l.CanhBao IS NOT NULL THEN 1 ELSE 0 END) AS SoCo, COUNT(*) AS SoLuot
                                          FROM dbo.CL_CHAMNHANH_LOG l JOIN @tdDa x ON x.Id = l.DuAnId
                                          WHERE l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL
                                          GROUP BY x.Id, x.MaDuAn, x.TenDuAn ORDER BY COUNT(*) DESC FOR JSON PATH), N'[]')) AS DuAn,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k JOIN @tdDa x ON x.Id = k.DuAnId WHERE k.TrangThai = 0) AS SoDangKyCho,
                       (SELECT COUNT(*) FROM @tdDa) AS SoDuAn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND ISNULL(IsDeleted, 0) = 0) THROW 51311, N'Chưa chọn dự án.', 1;
    EXEC dbo.sp_CL_CHAMNHANH_TaoMaThieu @DuAnId, NULL;   -- mã chung tự phát sinh nếu dự án chưa có
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    -- quyền theo PHÂN QUYỀN CHỨC NĂNG: xem (1) / chấm hộ – điểm danh – thẻ (2) / duyệt (4)
    /* ---------- DUYỆT CUỐI THÁNG (ra chi phí, thanh toán): người CEO uỷ quyền (bit 8) hoặc ceo; cần tài khoản ---------- */
    IF @iLenh LIKE 'chot-%'
    BEGIN
        DECLARE @ThC DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1);
        /* 16/12 chốt tháng: chức năng «Chốt tháng» (admin bật / tắt) hoặc chủ trì dự án */
        DECLARE @DuocChot BIT = CASE WHEN (@Q & 8) = 8 AND @u NOT LIKE N'ns:%' AND (dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenRieng_MienTru(@u) = 1 OR dbo.fn_DUAN_LaChuTri(@u, @DuAnId) = 1
                                          OR ISNULL(dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'chamcongnhansuchinhly_chotthangcontroller'), 0) & 1 = 1) THEN 1 ELSE 0 END;
        IF @iLenh IN ('chot-duyet', 'chot-huy') AND @DuocChot = 0 THROW 51391, N'Chỉ Ban Giám đốc hoặc chủ trì dự án được chốt / hủy chốt tháng.', 1;
        IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân công dự án này.', 1;
        IF @iLenh = 'chot-duyet'
        BEGIN
            DECLARE @ConCho INT = (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC));
            IF @ConCho > 0 AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.BoQuaCho')), 0) = 0
                THROW 51392, N'Tháng này còn ngày công chờ duyệt — duyệt / từ chối hết trước, hoặc chọn «Vẫn duyệt cuối» (bỏ qua ngày chờ).', 1;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_CHOT (DuAnId, Thang, TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, GhiChu, NguoiChot)
            SELECT @DuAnId, @ThC, 1, SUM(ISNULL(v.ThanhTien, 0)), COUNT(DISTINCT c.NhanSuId), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)),
                   LEFT(JSON_VALUE(@j, '$.GhiChu'), 300), @u
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME));
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            UPDATE dbo.CL_CHAMNHANH_CHOT SET SoKhoanChi = (SELECT COUNT(*) FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI h ON h.Id = k.KeHoachId
                                                          WHERE h.DuAnId = @DuAnId AND k.GhiChu LIKE N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @ThC, 23) + N':%')
            WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        IF @iLenh = 'chot-huy'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_CHOT SET TrangThai = 0, NguoiHuy = @u, NgayHuy = GETDATE() WHERE DuAnId = @DuAnId AND Thang = @ThC AND TrangThai = 1;
            EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId, @ThC, @u;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Hủy duyệt cuối tháng ' + RIGHT(CONVERT(VARCHAR(10), @ThC, 103), 7), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        -- chot-ds (và kết quả sau duyệt / hủy): tổng hợp tháng theo công việc + trạng thái
        SELECT (SELECT CONVERT(VARCHAR(7), @ThC, 23) AS Thang, @DuocChot AS DuocChot,
                       JSON_QUERY((SELECT TOP 1 TrangThai, SoTien, SoNguoi, GioCong, KhoiLuong, SoKhoanChi, NguoiChot, CONVERT(VARCHAR(16), NgayChot, 120) AS NgayChot
                                   FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = @ThC ORDER BY NgayChot DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Chot,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND TrangThai IN (0, 2) AND Ngay >= @ThC AND Ngay <= EOMONTH(@ThC)) AS SoCho,
                       JSON_QUERY(ISNULL((SELECT MAX(cv.TenGoi) AS CongViec, COUNT(DISTINCT c.NhanSuId) AS SoNguoi, SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)) AS Gio,
                                                 SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS KLuong, SUM(ISNULL(v.ThanhTien, 0)) AS ThanhTien
                                          FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @ThC AND c.NgayChamCong < DATEADD(DAY, 1, CAST(EOMONTH(@ThC) AS DATETIME))
                                          GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS CongViec,
                       (SELECT TOP 1 CanhBao FROM dbo.CL_CHAMNHANH_CHIPHI_TB WHERE DuAnId = @DuAnId AND Thang = @ThC) AS CanhBaoChiPhi
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF (@Q & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND (@iLenh IN ('cham', 'dd-luu', 'dd-anh', 'vitri', 'vitri-them', 'vitri-xoa', 'the-cap', 'the-thuhoi', 'tb-go') OR (@iLenh = 'the-han' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 0) OR (@iLenh = 'diem-the' AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1)
                         OR (@iLenh = 'diem-the' AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)))
        THROW 51317, N'Bạn chưa có quyền Thêm / Cập nhật «Chấm công lao động» (chấm hộ, điểm danh, thẻ QR). Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 4) = 0 AND @iLenh IN ('tk-duyet', 'tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
    IF (@Q & 2) = 0 AND @iLenh = 'ph-gui'
        THROW 51317, N'Bạn chưa có quyền nhắn phản hồi cho người lao động (cần quyền Thêm/Cập nhật chấm công).', 1;
    -- người quản lý KHÔNG tài khoản: được kiểm tra / xác nhận điểm danh và khối lượng, KHÔNG chốt (từ chối, duyệt người mới cần người có tài khoản)
    IF @u LIKE N'ns:%' AND @iLenh IN ('tk-tuchoi', 'dk-duyet', 'dk-tuchoi', 'dk-dinhchi', 'dk-mo')
        THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
    /* 07/12 đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ — xem (1) · duyệt / từ chối (4); người quản lý quét mã không từ chối (như tk-tuchoi), không duyệt chuyển tổ */
    IF @iLenh IN ('dx-ds', 'dx-duyet', 'dx-tuchoi')
    BEGIN
        IF (@Q & 4) = 0 AND @iLenh <> 'dx-ds' THROW 51318, N'Bạn chưa có quyền Duyệt «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        IF @u LIKE N'ns:%' AND @iLenh = 'dx-tuchoi'
            THROW 51381, N'Người quản lý chưa có tài khoản chỉ được kiểm tra / xác nhận, không chốt kết quả — việc này cần người có tài khoản được quyền duyệt.', 1;
        DECLARE @LenhDxQ VARCHAR(20) = SUBSTRING(@iLenh, 4, 20);
        EXEC dbo.sp_CL_DEXUAT @LenhDxQ, @j, @u, NULL, @DuAnId, @Q;
        RETURN;
    END

    /* ---------- TỔNG QUAN cho người quản lý: từng ngày trong tháng (của ngày đang chọn) + số liệu đang chờ ---------- */
    IF @iLenh = 'tq'
    BEGIN
        DECLARE @Dau DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1), @Cuoi DATE = EOMONTH(@Ngay);
        IF @Cuoi > @HomNay SET @Cuoi = @HomNay;
        DECLARE @tqNgay TABLE (Ngay DATE PRIMARY KEY);
        INSERT @tqNgay SELECT DATEADD(DAY, v.number, @Dau) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND DATEDIFF(DAY, @Dau, @Cuoi);
        DECLARE @tq TABLE (Ngay DATE PRIMARY KEY, NhanLuc INT, CoMat INT, NuaNgay INT, Vang INT, Phep INT, GhiNhan INT, ChoDuyet INT, TuChoi INT, XaCT INT, KhongGps INT, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT);
        INSERT @tq
        SELECT g.Ngay,
               (SELECT COUNT(*) FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'CM'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'NN'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'V'),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai = 'P'),
               -- có ghi nhận làm việc: điểm danh có mặt / nửa ngày, giờ vào trong dữ liệu chấm công chỉnh lý, hoặc có giờ trong bảng công
               (SELECT COUNT(DISTINCT x.NhanSuId) FROM (
                    SELECT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay = g.Ngay AND d.TrangThai IN ('CM', 'NN')
                    UNION SELECT c.NhanSuId FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, g.Ngay) nl ON nl.NhanSuId = c.NhanSuId
                          WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND c.GioVao IS NOT NULL
                    UNION SELECT c.NhanSuId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                          WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) > 0) x),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai IN (0, 2)),
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.Ngay = g.Ngay AND n.TrangThai = 9),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.NgoaiPhamVi = 1 AND l.LAT IS NOT NULL),
               (SELECT COUNT(DISTINCT COALESCE(CAST(l.NhanSuId AS VARCHAR(36)), CAST(l.DangKyId AS VARCHAR(36)))) FROM dbo.CL_CHAMNHANH_LOG l
                 WHERE l.DuAnId = @DuAnId AND l.Ngay = g.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.CachCham <> 'HO' AND l.LAT IS NULL),
               b.Gio, b.GioOT, b.SL, b.Tien
        FROM @tqNgay g
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) b;
        SELECT (SELECT CONVERT(VARCHAR(7), @Dau, 23) AS Thang, CONVERT(VARCHAR(10), @Ngay, 23) AS NgayChon,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS DangKyCho,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 3) AS DangKyTraLai,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTong,
                       (SELECT MIN(CONVERT(VARCHAR(10), n.Ngay, 23)) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.TrangThai IN (0, 2)) AS ChoDuyetTuNgay,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.DuAnId = @DuAnId) AS DienThoaiKhoa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE x JOIN dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl ON nl.NhanSuId = x.NhanSuId WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1) AS TheRieng,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId) THEN 1 ELSE 0 END AS CoViTri,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1) THEN 1 ELSE 0 END AS CoMaChung,
                       (SELECT TOP 1 CONVERT(VARCHAR(10), x.HetHan, 23) FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC) AS MaChungHetHan,
                       JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), Ngay, 23) AS Ngay, NhanLuc, CoMat, NuaNgay, Vang, Phep, GhiNhan,
                                                 CASE WHEN NhanLuc - GhiNhan - Vang - Phep > 0 THEN NhanLuc - GhiNhan - Vang - Phep ELSE 0 END AS ChuaCham,
                                                 ChoDuyet, TuChoi, XaCT, KhongGps, Gio, GioOT, SL, Tien
                                          FROM @tq ORDER BY Ngay DESC FOR JSON PATH), N'[]')) AS Ngay
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- danh sách người + trạng thái ngày (chấm hộ vào / ra) ---------- */
    /* ---------- 04/12: BẮT / BỎ CHỤP ẢNH khi chấm công cho từng người (quản lý có quyền chấm hộ) ---------- */
    IF @iLenh = 'anh-bat'
    BEGIN
        IF (@Q & 2) = 0 THROW 51312, N'Cần quyền chấm hộ / điểm danh của dự án này.', 1;
        -- 06/12: Xem = 1 → LỊCH SỬ bật / tắt chụp ảnh của dự án (ai, khi nào, cũ → mới, lý do; cả dự án + riêng từng người)
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (SELECT TOP 200 CASE WHEN b.NhanSuId IS NULL THEN N'Cả dự án' ELSE ISNULL(t.HoTen, N'(người)') END AS DoiTuong,
                              CAST(ISNULL(b.BatBuoc, 1) AS INT) AS BatBuoc, CAST(b.GiaTriCu AS INT) AS GiaTriCu, b.LyDo, CAST(b.TrangThai AS INT) AS ConHieuLuc,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiDat) AS NguoiDat, CONVERT(VARCHAR(16), b.NgayDat, 120) AS NgayDat,
                              dbo.fn_CL_CHAMNHANH_TenNguoi(b.NguoiBo) AS NguoiBo, CONVERT(VARCHAR(16), b.NgayBo, 120) AS NgayBo
                       FROM dbo.CL_CHAMNHANH_BATANH b LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = b.NhanSuId
                       WHERE b.DuAnId = @DuAnId ORDER BY b.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @BatA BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Bat')), 1), @SoA INT = 0, @LyDoA NVARCHAR(300) = NULLIF(LTRIM(RTRIM(LEFT(JSON_VALUE(@j, '$.LyDo'), 300))), N'');
        DECLARE @dsBatA TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, Cu BIT);
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CaDuAn')), 0) = 1
        BEGIN   -- CẤU HÌNH CẢ DỰ ÁN (NhanSuId NULL). 06/12: chưa cấu hình = BẮT BUỘC; mỗi lần bật / tắt thêm 1 dòng (BatBuoc mới, GiaTriCu, NguoiDat, NgayDat, LyDo), dòng trước đóng (NguoiBo, NgayBo)
            IF @BatA = 0 AND @LyDoA IS NULL THROW 51341, N'Nhập lý do tắt bắt buộc chụp ảnh của dự án.', 1;
            DECLARE @CuDA BIT = ISNULL((SELECT TOP 1 ISNULL(BatBuoc, 1) FROM dbo.CL_CHAMNHANH_BATANH WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId ORDER BY Id DESC), 1);
            UPDATE dbo.CL_CHAMNHANH_BATANH SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() WHERE TrangThai = 1 AND NhanSuId IS NULL AND DuAnId = @DuAnId;
            INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) VALUES (NULL, @DuAnId, @LyDoA, @u, @BatA, @CuDA);
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', LEFT(N'Cấu hình dự án — chụp ảnh khi tự chấm: ' + CASE WHEN @CuDA = 1 THEN N'bắt buộc' ELSE N'không bắt buộc' END + N' → '
                    + CASE WHEN @BatA = 1 THEN N'BẮT BUỘC' ELSE N'KHÔNG bắt buộc (chỉ cần vị trí)' END + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            SELECT (SELECT 1 AS CaDuAn, @BatA AS Bat, @CuDA AS Cu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        INSERT @dsBatA (Id) SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        UPDATE @dsBatA SET Cu = dbo.fn_CL_CHAMNHANH_BatAnh(Id, @DuAnId);   -- giá trị trước khi đổi (lịch sử)
        UPDATE b SET TrangThai = 0, NguoiBo = @u, NgayBo = GETDATE() FROM dbo.CL_CHAMNHANH_BATANH b JOIN @dsBatA x ON x.Id = b.NhanSuId WHERE b.TrangThai = 1 AND b.DuAnId = @DuAnId;
        IF @BatA = 1 INSERT dbo.CL_CHAMNHANH_BATANH (NhanSuId, DuAnId, LyDo, NguoiDat, BatBuoc, GiaTriCu) SELECT Id, @DuAnId, @LyDoA, @u, 1, Cu FROM @dsBatA;
        SET @SoA = (SELECT COUNT(*) FROM @dsBatA);
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', LEFT(CASE WHEN @BatA = 1 THEN N'Yêu cầu chụp ảnh khi chấm công: ' ELSE N'Bỏ yêu cầu chụp ảnh riêng: ' END + CAST(@SoA AS NVARCHAR(10)) + N' người' + ISNULL(N'. Lý do: ' + @LyDoA, N''), 300), @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        SELECT (SELECT @SoA AS SoNguoi, @BatA AS Bat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa,
                   lg.CachCham, dbo.fn_CL_CHAMNHANH_TenNguoi(lg.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(lg.NguoiCham, lg.DuAnId, lg.ThoiGian), N'') AS NguoiCham, lg.NgoaiPhamVi, lg.KhoangCachM,
                   CASE WHEN th.Id IS NULL THEN 0 ELSE 1 END AS CoThe, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCapThe, dbo.fn_CL_CHAMNHANH_BatAnh(t.Id, @DuAnId) AS BatAnh
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                         WHERE ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = @Ngay
                           AND (c.NhanSuId = t.Id OR (c.NhanSuId IS NULL AND NULLIF(LTRIM(RTRIM(t.CCCD)), N'') IS NOT NULL AND c.CCCD = LTRIM(RTRIM(t.CCCD))))
                         ORDER BY CASE WHEN c.NhanSuId = t.Id THEN 0 ELSE 1 END, c.NgayTao) dl
            OUTER APPLY (SELECT TOP 1 l.CachCham, l.NguoiCham, l.NgoaiPhamVi, l.KhoangCachM, l.DuAnId, l.ThoiGian FROM dbo.CL_CHAMNHANH_LOG l
                         WHERE l.NhanSuId = t.Id AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL ORDER BY l.Id DESC) lg
            OUTER APPLY (SELECT TOP 1 x.Id, x.NgayCap FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen
            FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- chấm hộ vào / ra: nhiều người, 1 lần chạm ---------- */
    IF @iLenh = 'cham'
    BEGIN
        DECLARE @LoaiH VARCHAR(5) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'TU'));
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ chấm hộ trong vòng 31 ngày.', 1;
        DECLARE @VLat FLOAT, @VLon FLOAT, @BK INT;
        SELECT TOP 1 @VLat = LAT, @VLon = LON, @BK = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        DECLARE @KcH INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VLat, @VLon, @Lat, @Lon);
        DECLARE @NpvH BIT = CASE WHEN @KcH > @BK THEN 1 ELSE 0 END;
        -- ẢNH TẠI CHỖ khi tổ trưởng chấm hộ hôm nay (người / nhóm đứng tại nơi làm việc, có in giờ + toạ độ) — gắn vào lượt chấm của từng người
        DECLARE @b64H VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhH VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64H"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhH) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhH) < 3000 SET @AnhH = NULL;
        -- 04/12: chấm hộ KHÔNG bắt chụp ảnh (chỉ cần toạ độ vị trí); ảnh gửi kèm (nếu có) vẫn lưu theo lượt
        DECLARE @CoAnhH BIT = CASE WHEN @AnhH IS NULL THEN 0 ELSE 1 END, @LogH BIGINT;
        DECLARE @kqH TABLE (NhanSuId UNIQUEIDENTIFIER, Ok BIT, ThongBao NVARCHAR(300), Loai VARCHAR(5), Gio VARCHAR(5));
        DECLARE @ns UNIQUEIDENTIFIER, @k1 VARCHAR(10), @l1 NVARCHAR(300), @lo1 VARCHAR(5), @g1 DATETIME;
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds') WHERE TRY_CONVERT(UNIQUEIDENTIFIER, value) IS NOT NULL;
        OPEN cur; FETCH NEXT FROM cur INTO @ns;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) WHERE NhanSuId = @ns)
                INSERT @kqH VALUES (@ns, 0, N'Không thuộc nhân lực dự án ngày này.', NULL, NULL);
            ELSE
            BEGIN
                BEGIN TRAN;
                SET @LogH = NULL;
                EXEC dbo.sp_CL_CHAMNHANH_Ghi @ns, @DuAnId, @Ngay, @CaId, @LoaiH, 'HO', @u, NULL, @Lat, @Lon, @DoCX, @KcH, @NpvH, @iIP, @iThietBi, @k1 OUTPUT, @l1 OUTPUT, @lo1 OUTPUT, @g1 OUTPUT,
                     @CoAnh = @CoAnhH, @oLogId = @LogH OUTPUT;
                IF @k1 = 'OK' AND @AnhH IS NOT NULL AND @LogH IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, LogId, Data) VALUES ('CHAM', @ns, @LogH, @AnhH);
                COMMIT;
                INSERT @kqH VALUES (@ns, CASE WHEN @k1 = 'OK' THEN 1 ELSE 0 END, @l1, @lo1, CONVERT(VARCHAR(5), @g1, 108));
            END
            FETCH NEXT FROM cur INTO @ns;
        END
        CLOSE cur; DEALLOCATE cur;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT CAST(NhanSuId AS VARCHAR(36)) AS NhanSuId, Ok, ThongBao, Loai, Gio FROM @kqH FOR JSON PATH) AS KetQua,
                       (SELECT COUNT(*) FROM @kqH WHERE Ok = 1) AS SoOk, (SELECT COUNT(*) FROM @kqH WHERE Ok = 0) AS SoLoi,
                       @KcH AS KhoangCachM, @NpvH AS NgoaiPhamVi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ĐIỂM DANH NHANH: mặc định cả tổ có mặt, chỉ chạm người vắng / nghỉ ---------- */
    /* BANG-THANG-DD-1012 — 10/12/2026 (chủ dự án): BẢNG THÁNG điểm danh người lao động × ngày; gọi 'dd-ds' kèm "Thang":"yyyy-MM" (chỉ đọc) */
    IF @iLenh = 'dd-ds' AND JSON_VALUE(@j, '$.Thang') IS NOT NULL
    BEGIN
        DECLARE @btT DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Thang') + '-01');
        IF @btT IS NULL THROW 51992, N'Tháng không hợp lệ.', 1;
        DECLARE @btC DATE = EOMONTH(@btT);
        DECLARE @btM DATE = CASE WHEN @btC > @HomNay THEN @HomNay ELSE @btC END;
        IF @btM < @btT SET @btM = @btT;
        DECLARE @btNg TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, ToId VARCHAR(36), Khoi VARCHAR(20));
        INSERT @btNg SELECT NhanSuId, ToId, Khoi FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @btM);
        INSERT @btNg (NhanSuId) SELECT DISTINCT d.NhanSuId FROM dbo.CL_CHAMNHANH_DIEMDANH d
            WHERE d.DuAnId = @DuAnId AND d.Ngay BETWEEN @btT AND @btC AND NOT EXISTS (SELECT 1 FROM @btNg x WHERE x.NhanSuId = d.NhanSuId);
        DECLARE @btG TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, Gio FLOAT, PRIMARY KEY (NhanSuId, Ngay));
        INSERT @btG SELECT c.NhanSuId, CAST(c.NgayChamCong AS DATE), SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0))
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NhanSuId IS NOT NULL
              AND c.NgayChamCong >= @btT AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@btC AS DATETIME))
            GROUP BY c.NhanSuId, CAST(c.NgayChamCong AS DATE);
        INSERT @btNg (NhanSuId) SELECT DISTINCT g.NhanSuId FROM @btG g WHERE NOT EXISTS (SELECT 1 FROM @btNg x WHERE x.NhanSuId = g.NhanSuId);
        DECLARE @btO TABLE (NhanSuId UNIQUEIDENTIFIER, Ngay DATE, PRIMARY KEY (NhanSuId, Ngay));
        INSERT @btO SELECT NhanSuId, Ngay FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay BETWEEN @btT AND @btC
        UNION SELECT NhanSuId, Ngay FROM @btG
        UNION SELECT n.NhanSuId, n.Ngay FROM dbo.CL_CHAMNHANH_NGAY n JOIN @btNg x ON x.NhanSuId = n.NhanSuId WHERE n.DuAnId = @DuAnId AND n.DangKyId IS NULL AND n.Ngay BETWEEN @btT AND @btC
        UNION SELECT c.NhanSuId, CAST(c.Ngay AS DATE) FROM dbo.CHINHLY_DULIEUCHAMCONG c JOIN @btNg x ON x.NhanSuId = c.NhanSuId
              WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.Ngay >= @btT AND c.Ngay < DATEADD(DAY, 1, CAST(@btC AS DATETIME)) AND c.GioVao IS NOT NULL;
        SELECT (SELECT CONVERT(VARCHAR(7), @btT, 23) AS Thang, DAY(@btC) AS SoNgay, CONVERT(VARCHAR(10), @HomNay, 23) AS HomNay, dbo.fn_CL_BM12_DaChot(@DuAnId, @btT) AS DaChot /* BANG-THANG-CHOT-1012 */,
                       JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, ISNULL(pb.TenGoi, N'Chưa phân tổ') AS TenTo, x.Khoi, CONVERT(VARCHAR(10), nv.NgayVao, 23) AS Vao /* BANG-THANG-NGAYVAO-1012 */, CONVERT(VARCHAR(10), nr.NgayRa, 23) AS Ra /* BANG-THANG-NGAYRA-1012 */
                                          FROM @btNg x JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId
                                          LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, x.ToId)
                                          OUTER APPLY (SELECT MIN(a.v) AS NgayVao FROM (VALUES
                                              ((SELECT MIN(h.TuNgay) FROM dbo.HR_NHANSU_DUAN h WHERE h.DuAnId = @DuAnId AND h.NhanSuId = x.NhanSuId AND ISNULL(h.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0)),
                                              ((SELECT MIN(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId)),
                                              ((SELECT MIN(CAST(s.NgayTao AS DATE)) FROM dbo.NHANSUCHINHLY s WHERE s.DuAnId = @DuAnId AND s.NhanSuId = x.NhanSuId AND ISNULL(s.IsDeleted, 0) = 0))
                                          ) a(v)) nv
                                          OUTER APPLY (SELECT CASE WHEN h.SoDong > 0 AND h.SoDong = h.CoDen THEN h.DenMax
                                                                   WHEN lc.Cuoi < DATEADD(DAY, -7, @HomNay) THEN DATEADD(DAY, 7, lc.Cuoi) END AS NgayRa
                                                       FROM (SELECT COUNT(*) AS SoDong, COUNT(hd.DenNgay) AS CoDen, MAX(hd.DenNgay) AS DenMax FROM dbo.HR_NHANSU_DUAN hd
                                                             WHERE hd.DuAnId = @DuAnId AND hd.NhanSuId = x.NhanSuId AND ISNULL(hd.IsDeleted, 0) = 0) h
                                                       CROSS APPLY (SELECT MAX(b.v) AS Cuoi FROM (VALUES
                                                           ((SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                             WHERE c.DuAnId = @DuAnId AND c.NhanSuId = x.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0))),
                                                           ((SELECT MAX(dd.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH dd WHERE dd.DuAnId = @DuAnId AND dd.NhanSuId = x.NhanSuId AND dd.TrangThai IN ('CM', 'NN'))),
                                                           ((SELECT MAX(n.Ngay) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = x.NhanSuId))
                                                       ) b(v)) lc) nr
                                          ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH), N'[]')) AS Ng,
                       JSON_QUERY(ISNULL((SELECT CAST(o.NhanSuId AS VARCHAR(36)) AS Id, DAY(o.Ngay) AS N, RTRIM(dd.TrangThai) AS TT, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT,
                                                 g.Gio, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) AS NguoiCham, CONVERT(VARCHAR(16), dd.NgayCham, 120) AS LucCham,
                                                 ng.TrangThai AS TuCham, CONVERT(VARCHAR(5), dl.GioVao, 108) AS Vao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS Ra
                                          FROM @btO o
                                          LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = o.Ngay AND dd.NhanSuId = o.NhanSuId
                                          LEFT JOIN @btG g ON g.NhanSuId = o.NhanSuId AND g.Ngay = o.Ngay
                                          OUTER APPLY (SELECT TOP 1 n.TrangThai FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = o.NhanSuId AND n.Ngay = o.Ngay AND n.DangKyId IS NULL) ng
                                          OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = o.NhanSuId AND CAST(c.Ngay AS DATE) = o.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
                                          FOR JSON PATH), N'[]')) AS O
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'dd-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS Id, t.HoTen, nl.VaiTro, nl.Khoi, nl.ToId, pb.TenGoi AS TenTo,
                   t.MaNhanSu AS MaNV, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,   -- DANGKY-LECH-1612: ô Tìm
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   RTRIM(dd.TrangThai) AS TT, dd.SoGio, CAST(ISNULL(dd.DiMuon, 0) AS INT) AS Muon, dd.GioOT AS OT, dbo.fn_CL_CHAMNHANH_TenNguoi(dd.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(dd.NguoiCham, dd.DuAnId, dd.NgayCham), N'') AS NguoiCham, CONVERT(VARCHAR(5), dd.NgayCham, 108) AS LucCham,
                   CONVERT(VARCHAR(5), dl.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), dl.GioRa, 108) AS GioRa, ng.TrangThai AS TuCham, ng.CanhBao,   -- GHEP-HOSO-1612: cảnh báo + vị trí lượt xa nhất ngày này
                   JSON_QUERY((SELECT TOP 1 l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, CASE WHEN l.CanhBao LIKE N'%ngoài bán kính%' THEN 1 ELSE 0 END AS Xa
                        FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.LAT IS NOT NULL AND l.NhanSuId = t.Id
                        ORDER BY CASE WHEN l.CanhBao LIKE N'%ngoài bán kính%' THEN 0 ELSE 1 END, l.Id DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS ViTri,
                   dc.CcVao, dc.CcRa, dc.CcHienTruong, dc.TaiNha
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = TRY_CONVERT(UNIQUEIDENTIFIER, nl.ToId)
            LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = t.Id
            LEFT JOIN dbo.CL_CHAMNHANH_NGAY ng ON ng.DuAnId = @DuAnId AND ng.Ngay = @Ngay AND ng.NhanSuId = t.Id AND ng.DangKyId IS NULL
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE c.NhanSuId = t.Id AND CAST(c.Ngay AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            OUTER APPLY dbo.fn_CL_CHAMNHANH_DoiChieu(t.Id, @DuAnId, @Ngay) dc
            ORDER BY pb.TenGoi, t.HoTen FOR JSON PATH);
        SELECT (SELECT JSON_QUERY(ISNULL(@kq, N'[]')) AS Ds,
                       -- GHEP-HOSO-1612: người tự đăng ký CÓ CHẤM ngày này nhưng chưa duyệt hồ sơ (không nằm trong nhân lực) → màn điểm danh báo, không để sót
                       JSON_QUERY(ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS DangKyId, k.HoTen, k.TrangThai, CONVERT(VARCHAR(5), g.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), g.GioRa, 108) AS GioRa, g.CanhBao,
                              JSON_QUERY((SELECT TOP 1 l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, CASE WHEN l.CanhBao LIKE N'%ngoài bán kính%' THEN 1 ELSE 0 END AS Xa
                        FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = @DuAnId AND l.Ngay = @Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.LAT IS NOT NULL AND l.DangKyId = k.Id
                        ORDER BY CASE WHEN l.CanhBao LIKE N'%ngoài bán kính%' THEN 0 ELSE 1 END, l.Id DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS ViTri
                              FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = g.DangKyId
                              WHERE g.DuAnId = @DuAnId AND g.Ngay = @Ngay AND g.NhanSuId IS NULL AND g.TrangThai = 2 AND k.TrangThai IN (0, 3) ORDER BY k.HoTen FOR JSON PATH), N'[]')) AS ChoHoSo,
                       (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END
                        FROM dbo.DM_CALAMVIEC WHERE Id = @CaId) AS SoGioCa,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DIEMDANH WHERE DuAnId = @DuAnId AND Ngay = @Ngay) AS DaLuu
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    /* 07/12 đợt 2 — ẢNH TẬP THỂ khi điểm danh (chủ dự án bỏ nhận diện khuôn mặt): ảnh đã ĐÓNG DẤU giờ máy chủ + GPS + dự án trên máy,
       lưu làm MINH CHỨNG của ngày (không nhận diện ai). Một dòng nhật ký 'HO' + CL_CHAMNHANH_ANH Loai 'TAPTHE' → xem ở tab Nhật ký (anh-log). */
    IF @iLenh = 'dd-anh'
    BEGIN
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        IF @Ngay < DATEADD(DAY, -31, @HomNay) THROW 51314, N'Chỉ điểm danh trong vòng 31 ngày.', 1;
        DECLARE @ttB64 VARCHAR(MAX), @ttSo INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.SoNguoi'));
        SELECT @ttB64 = Anh FROM OPENJSON(@j) WITH (Anh VARCHAR(MAX) '$.Anh');
        DECLARE @ttAnh VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@ttB64"))', 'VARBINARY(MAX)');
        IF @ttAnh IS NULL OR DATALENGTH(@ttAnh) < 3000 THROW 51476, N'Ảnh tập thể không hợp lệ — chụp lại.', 1;
        IF DATALENGTH(@ttAnh) > 3000000 THROW 51477, N'Ảnh quá lớn (tối đa 3 MB).', 1;
        DECLARE @ttLat FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lat')), @ttLon FLOAT = TRY_CONVERT(FLOAT, JSON_VALUE(@j, '$.Lon')), @ttDcx INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.DoChinhXac'));
        DECLARE @ttKc FLOAT = dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId), @ttLat, @ttLon);
        DECLARE @ttLog TABLE (Id BIGINT);
        BEGIN TRAN;
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, IP, ThietBi, CoAnh)
        OUTPUT inserted.Id INTO @ttLog
        VALUES ('HO', 'OK', N'Ảnh tập thể điểm danh (minh chứng)' + ISNULL(N' · ' + CONVERT(NVARCHAR(10), @ttSo) + N' người', N''), @DuAnId, @Ngay, @u, @ttLat, @ttLon, @ttDcx, @ttKc, @iIP, @iThietBi, 1);
        INSERT dbo.CL_CHAMNHANH_ANH (Loai, Data, LogId) SELECT 'TAPTHE', @ttAnh, Id FROM @ttLog;
        COMMIT;
        SELECT (SELECT (SELECT TOP 1 Id FROM @ttLog) AS LogId, CONVERT(VARCHAR(19), GETDATE(), 120) AS Luc, @ttKc AS KhoangCachM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    IF @iLenh = 'dd-luu'
    BEGIN
        -- 07/12 đợt 3 OFFLINE: thao tác gửi lại từ hàng đợi trên máy (cùng KhoaCl) đã ghi rồi → bỏ qua, không ghi trùng
        DECLARE @KhoaDd UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.KhoaCl'));
        IF @KhoaDd IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_KHOACL WHERE Khoa = @KhoaDd)
        BEGIN SELECT (SELECT 1 AS DaGhi, 1 AS Trung FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN; END
        IF @Ngay > @HomNay THROW 51313, N'Không chấm trước cho ngày sau.', 1;
        /* DD-XOA-1012: bỏ giới hạn 31 ngày — chặn bằng sổ chốt / duyệt cuối */
        IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT WHERE DuAnId = @DuAnId AND Thang = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1) AND TrangThai = 1)   /* DD-DUYETCUOI-1012 */
            THROW 51390, N'Tháng này của dự án đã DUYỆT CUỐI (đã ra chi phí) — muốn sửa điểm danh / công phải hủy duyệt cuối trước.', 1;
        DECLARE @GioCa FLOAT = (SELECT TOP 1 CASE WHEN DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 > 8 THEN 8 ELSE DATEDIFF(MINUTE, ThoiGianBatDau, ThoiGianKetThuc) / 60.0 - 1 END FROM dbo.DM_CALAMVIEC WHERE Id = @CaId);
        SET @GioCa = ISNULL(NULLIF(@GioCa, 0), 8);
        -- 07/12 đợt 1: «Muộn» (TT 'M' = có mặt đủ giờ ca + đánh dấu đi muộn) và giờ tăng ca theo người (OT 0–8 giờ, chỉ khi có mặt / ½ ngày)
        DECLARE @dd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2), SoGio FLOAT, Cu CHAR(2) NULL, Muon BIT, OT FLOAT, CuMuon BIT, CuOT FLOAT);
        INSERT @dd (NhanSuId, TT, SoGio, Muon, OT)
        SELECT x.Id, CASE WHEN x.TT = 'M' THEN 'CM' ELSE x.TT END, CASE WHEN x.TT IN ('CM', 'M') THEN @GioCa WHEN x.TT = 'NN' THEN @GioCa / 2 ELSE 0 END,
               CASE WHEN x.TT = 'M' OR (x.TT IN ('CM', 'NN') AND ISNULL(x.Muon, 0) = 1) THEN 1 ELSE 0 END,
               CASE WHEN x.TT IN ('CM', 'M', 'NN') AND x.OT > 0 THEN CASE WHEN x.OT > 8 THEN 8 ELSE ROUND(x.OT * 4, 0) / 4 END ELSE 0 END
        FROM (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, Id) AS Id, MAX(UPPER(RTRIM(LEFT(TT, 2)))) AS TT, MAX(CAST(ISNULL(Muon, 0) AS INT)) AS Muon, MAX(ISNULL(OT, 0)) AS OT
              FROM OPENJSON(@j, '$.Ds') WITH (Id NVARCHAR(50), TT NVARCHAR(5), Muon BIT, OT FLOAT) GROUP BY TRY_CONVERT(UNIQUEIDENTIFIER, Id)) x
        WHERE (x.Id IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay))
               OR EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DIEMDANH e WHERE e.DuAnId = @DuAnId AND e.Ngay = @Ngay AND e.NhanSuId = x.Id)
               OR EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY e WHERE e.DuAnId = @DuAnId AND e.NhanSuId = x.Id AND ISNULL(e.IsDeleted, 0) = 0
                            AND e.NgayChamCong >= @Ngay AND e.NgayChamCong < DATEADD(DAY, 1, CAST(@Ngay AS DATETIME))))
          AND x.TT IN ('CM', 'NN', 'V', 'P', 'M', 'X');   /* DD-XOA-1012 */
        IF NOT EXISTS (SELECT 1 FROM @dd) THROW 51360, N'Danh sách điểm danh trống.', 1;
        IF dbo.fn_CL_BM12_DaChot(@DuAnId, @Ngay) = 1 BEGIN DECLARE @mChotDd NVARCHAR(400) = N'Sổ chấm công dự án tháng ' + CONVERT(VARCHAR(7), @Ngay, 23) + N' đã CHỐT (đã chi) — không ghi / duyệt / sửa công được. Người có quyền mở khoá sổ trước nếu cần điều chỉnh.'; THROW 51204, @mChotDd, 1; END   -- 07/12
        UPDATE d SET Cu = o.TrangThai, CuMuon = ISNULL(o.DiMuon, 0), CuOT = ISNULL(o.GioOT, 0) FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId;
        -- 07/12 đợt 3 OFFLINE: bản trên máy soạn lúc TaiLuc (giờ máy, đổi sang giờ máy chủ theo GuiLuc) — người khác đã sửa khác sau đó thì bản máy chủ thắng, báo lại
        DECLARE @TaiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.TaiLuc'), 19), 126), @GuiDd DATETIME = TRY_CONVERT(DATETIME, LEFT(JSON_VALUE(@j, '$.GuiLuc'), 19), 126);
        IF @TaiDd IS NOT NULL AND ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.GhiDe')), 0) = 0
        BEGIN
            SET @TaiDd = DATEADD(SECOND, -ABS(DATEDIFF(SECOND, @TaiDd, ISNULL(@GuiDd, @TaiDd))) - 2, GETDATE());
            DECLARE @xdDd NVARCHAR(1500);
            SELECT @xdDd = STRING_AGG(x.Ten, N'; ') FROM (SELECT TOP 12 ISNULL(t.HoTen, N'?') + N' (' + CASE RTRIM(o.TrangThai) WHEN 'CM' THEN N'có mặt' WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(o.TrangThai) END
                                                  + CASE WHEN ISNULL(o.GioOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), o.GioOT), '.', ',') + N'h' ELSE N'' END + N' · ' + ISNULL(o.NguoiCham, N'?') + N' ' + CONVERT(VARCHAR(5), o.NgayCham, 108) + N')' AS Ten
                FROM @dd d JOIN dbo.CL_CHAMNHANH_DIEMDANH o ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = d.NhanSuId LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = d.NhanSuId
                WHERE o.NgayCham > @TaiDd AND ISNULL(o.NguoiCham, N'') <> @u AND (o.TrangThai <> d.TT OR ISNULL(o.GioOT, 0) <> d.OT OR ISNULL(o.DiMuon, 0) <> d.Muon)) x;
            IF @xdDd IS NOT NULL
            BEGIN
                DECLARE @mDd NVARCHAR(2000) = N'[XUNG_DOT] Trong lúc bạn mất mạng, người khác đã điểm danh khác: ' + @xdDd + N'. Bản trên máy chủ được giữ.';
                THROW 51480, @mDd, 1;
            END
        END
        DECLARE @nsD UNIQUEIDENTIFIER, @ttD CHAR(2), @sgD FLOAT, @cuD CHAR(2), @cvD UNIQUEIDENTIFIER, @SoGhi INT = 0;
        BEGIN TRAN;
        /* DD-XOA-1012: TT 'X' = xoá điểm danh (giờ công ngày đó về 0, giữ sản lượng; lưu vết trạng thái cũ vào CL_CHAMNHANH_LOG) */
        DECLARE @xoaDd TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, Cu CHAR(2) NULL, CuMuon BIT NULL, CuOT FLOAT NULL);
        INSERT @xoaDd SELECT NhanSuId, Cu, CuMuon, CuOT FROM @dd WHERE TT = 'X';
        DELETE @dd WHERE TT = 'X';
        IF EXISTS (SELECT 1 FROM @xoaDd)
        BEGIN
            IF @u LIKE N'ns:%' THROW 51361, N'Người quản lý chấm công không có tài khoản không xoá được điểm danh.', 1;
            DECLARE @nsX UNIQUEIDENTIFIER, @cvX UNIQUEIDENTIFIER;
            DECLARE cx CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId FROM @xoaDd;
            OPEN cx; FETCH NEXT FROM cx INTO @nsX;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                DECLARE cvx CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsX AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cvx; FETCH NEXT FROM cvx INTO @cvX;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsX, @DuAnId, @Ngay, @cvX, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cvx INTO @cvX; END
                CLOSE cvx; DEALLOCATE cvx;
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cx INTO @nsX;
            END
            CLOSE cx; DEALLOCATE cx;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
            SELECT 'HO', 'OK', LEFT(N'Xoá điểm danh: ' + STRING_AGG(CAST(ISNULL(t.HoTen, N'?') + N' (cũ: ' + ISNULL(CASE RTRIM(x.Cu) WHEN 'CM' THEN CASE WHEN x.CuMuon = 1 THEN N'có mặt, đi muộn' ELSE N'có mặt' END WHEN 'NN' THEN N'½ ngày' WHEN 'V' THEN N'vắng' WHEN 'P' THEN N'phép' ELSE RTRIM(x.Cu) END, N'chưa điểm danh')
                       + CASE WHEN ISNULL(x.CuOT, 0) > 0 THEN N' +' + REPLACE(CONVERT(VARCHAR(10), x.CuOT), '.', ',') + N'h' ELSE N'' END + N')' AS NVARCHAR(MAX)), N'; '), 300),
                   @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi
            FROM @xoaDd x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId;
            DELETE o FROM dbo.CL_CHAMNHANH_DIEMDANH o JOIN @xoaDd x ON x.NhanSuId = o.NhanSuId WHERE o.DuAnId = @DuAnId AND o.Ngay = @Ngay;
        END
        MERGE dbo.CL_CHAMNHANH_DIEMDANH AS o USING @dd AS s ON o.DuAnId = @DuAnId AND o.Ngay = @Ngay AND o.NhanSuId = s.NhanSuId
        WHEN MATCHED AND (o.TrangThai <> s.TT OR ISNULL(o.DiMuon, 0) <> s.Muon OR ISNULL(o.GioOT, 0) <> s.OT) THEN UPDATE SET TrangThai = s.TT, SoGio = s.SoGio, DiMuon = s.Muon, GioOT = s.OT, NguoiCham = @u, NgayCham = GETDATE()
        WHEN NOT MATCHED THEN INSERT (DuAnId, Ngay, NhanSuId, TrangThai, SoGio, DiMuon, GioOT, NguoiCham) VALUES (@DuAnId, @Ngay, s.NhanSuId, s.TT, s.SoGio, s.Muon, s.OT, @u);
        -- ghi giờ công vào bảng công: người mới điểm danh / đổi trạng thái (không đụng người giữ nguyên để khỏi đè số đã sửa tay)
        DECLARE cd CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, TT, SoGio, Cu FROM @dd WHERE Cu IS NULL OR Cu <> TT;
        OPEN cd; FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @cvD = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsD, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
            IF @u LIKE N'ns:%'
            BEGIN   -- điểm danh bởi người quản lý KHÔNG tài khoản: chỉ là xác nhận cấp 1 → ngày công chờ người có tài khoản duyệt (chưa vào bảng công)
                DECLARE @ngP UNIQUEIDENTIFIER = (SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @DuAnId AND Ngay = @Ngay AND NhanSuId = @nsD AND DangKyId IS NULL);
                IF @ngP IS NULL
                BEGIN
                    SET @ngP = NEWID();
                    INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, Ngay, TrangThai, Nguon, NguoiKiemTra, NgayKiemTra, CanhBao)
                    VALUES (@ngP, @DuAnId, @nsD, @Ngay, 0, 'DIEMDANH', @u, GETDATE(), N'điểm danh bởi người quản lý quét mã — chờ duyệt');
                END
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE(), TrangThai = CASE WHEN TrangThai IN (1, 9) THEN TrangThai ELSE 0 END WHERE Id = @ngP;
                IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @ngP AND TrangThai = 1)
                BEGIN
                    DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND TuDong = 1;
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @ngP AND ISNULL(TGian, 0) > 0)
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, TuDong, GhiChu) VALUES (@ngP, @cvD, @sgD, 1, N'Điểm danh: ' + RTRIM(@ttD));
                END
                SET @SoGhi = @SoGhi + 1;
                FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
                CONTINUE;
            END
            -- có mặt / nửa ngày: chỉ ghi giờ ca khi trong ngày CHƯA có giờ nào (giờ đã chấm vào–ra / đã duyệt tự khai thì giữ nguyên, không cộng chồng)
            IF @ttD IN ('CM', 'NN')
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                               WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                                 AND ISNULL(v.TGian, 0) > 0 AND NOT (ISNULL(@cuD, '') IN ('CM', 'NN') AND v.CongViecId = @cvD))
                    EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvD, @sgD, NULL, NULL, NULL, NULL, @u;
            END
            ELSE
            BEGIN   -- vắng / nghỉ: mọi dòng việc trong ngày về 0 giờ, giữ sản lượng đã khai
                DECLARE @cvV UNIQUEIDENTIFIER;
                DECLARE cv0 CURSOR LOCAL FAST_FORWARD FOR
                    SELECT DISTINCT v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                    WHERE c.NhanSuId = @nsD AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0 AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0);
                OPEN cv0; FETCH NEXT FROM cv0 INTO @cvV;
                WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsD, @DuAnId, @Ngay, @cvV, 0, 0, NULL, NULL, NULL, @u; FETCH NEXT FROM cv0 INTO @cvV; END
                CLOSE cv0; DEALLOCATE cv0;
            END
            SET @SoGhi = @SoGhi + 1;
            FETCH NEXT FROM cd INTO @nsD, @ttD, @sgD, @cuD;
        END
        CLOSE cd; DEALLOCATE cd;
        IF @u NOT LIKE N'ns:%'
        BEGIN
            DECLARE @nsO UNIQUEIDENTIFIER, @otO FLOAT, @cvO UNIQUEIDENTIFIER;
            DECLARE co CURSOR LOCAL FAST_FORWARD FOR SELECT NhanSuId, OT FROM @dd WHERE TT IN ('CM', 'NN') AND OT <> ISNULL(CuOT, 0);
            OPEN co; FETCH NEXT FROM co INTO @nsO, @otO;
            WHILE @@FETCH_STATUS = 0
            BEGIN   -- dòng việc đang có OT → dòng có giờ nhiều nhất → việc mặc định của người
                SET @cvO = (SELECT TOP 1 v.CongViecId FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE c.NhanSuId = @nsO AND c.DuAnId = @DuAnId AND CAST(c.NgayChamCong AS DATE) = @Ngay AND ISNULL(c.IsDeleted, 0) = 0
                            ORDER BY CASE WHEN ISNULL(v.OT_TGian, 0) > 0 THEN 0 ELSE 1 END, ISNULL(v.TGian, 0) DESC);
                IF @cvO IS NULL SET @cvO = (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@nsO, @DuAnId, @Ngay) ORDER BY DaGan DESC, NgayApDung DESC, Ma);
                EXEC dbo.sp_CL_CHAMNHANH_GhiCong @nsO, @DuAnId, @Ngay, @cvO, NULL, @otO, NULL, NULL, NULL, @u, N'Tăng ca (điểm danh nhanh)';
                FETCH NEXT FROM co INTO @nsO, @otO;
            END
            CLOSE co; DEALLOCATE co;
        END
        IF EXISTS (SELECT 1 FROM @dd) /* DD-XOA-LOG-1012 */ INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, LAT, LON, DoChinhXacM, IP, ThietBi)
        VALUES ('HO', 'OK', N'Điểm danh nhanh: ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS NVARCHAR(10)) + N' có mặt, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NVARCHAR(10)) + N' nửa ngày, '
                + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS NVARCHAR(10)) + N' vắng, ' + CAST((SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS NVARCHAR(10)) + N' nghỉ phép'
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE Muon = 1), 0) AS NVARCHAR(10)) + N' đi muộn', N'')
                + ISNULL(N', ' + CAST(NULLIF((SELECT COUNT(*) FROM @dd WHERE OT > 0), 0) AS NVARCHAR(10)) + N' tăng ca', N''), @DuAnId, @Ngay, @u, @Lat, @Lon, @DoCX, @iIP, @iThietBi);
        IF @KhoaDd IS NOT NULL INSERT dbo.CL_KHOACL (Khoa, Lenh, Nguoi) VALUES (@KhoaDd, 'dd-luu', LEFT(@u, 100));
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT (SELECT COUNT(*) FROM @dd) + (SELECT COUNT(*) FROM @xoaDd) AS SoNguoi, (SELECT COUNT(*) FROM @xoaDd) AS Xoa, @SoGhi AS SoGhi,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'CM') AS CM, (SELECT COUNT(*) FROM @dd WHERE TT = 'NN') AS NN,
                       (SELECT COUNT(*) FROM @dd WHERE TT = 'V') AS V, (SELECT COUNT(*) FROM @dd WHERE TT = 'P') AS P,
                       (SELECT COUNT(*) FROM @dd WHERE Muon = 1) AS M, (SELECT COUNT(*) FROM @dd WHERE OT > 0) AS SoOT FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- DUYỆT tự chấm / tự khai ---------- */
    IF @iLenh = 'tk-ct'   -- 05/12/2026: chứng từ người lao động gửi kèm tự khai (KT_DINHKEM 'CNTK') của 1 ngày — xem trước khi duyệt
    BEGIN
        DECLARE @NgCt UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NgayId')), @DaCt UNIQUEIDENTIFIER;
        SELECT @DaCt = DuAnId FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgCt;
        IF @DaCt IS NULL OR @u IS NULL OR (dbo.fn_CL_CHAMNHANH_Quyen(@u, @DaCt) & 1) = 0 THROW 51312, N'Bạn chưa được phân quyền «Chấm công lao động». Liên hệ quản trị phân quyền.', 1;
        SELECT ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.LoaiFile AS Loai, k.KichThuoc, cv.TenGoi AS CongViec, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, k.NoiDung AS Data
                       FROM dbo.KT_DINHKEM k LEFT JOIN dbo.DM_CONGVIEC cv ON CAST(cv.Id AS VARCHAR(36)) = k.GhiChu
                       WHERE k.RefType = 'CNTK' AND k.RefId = @NgCt AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]') AS Json;
        RETURN;
    END
    IF @iLenh = 'tk-ds'
    BEGIN
        DECLARE @TTloc INT = TRY_CONVERT(INT, JSON_VALUE(@j, '$.TrangThai'));   -- NULL = chờ kiểm tra
        DECLARE @TuNgay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.TuNgay')), DATEADD(DAY, -31, @HomNay));
        SET @kq = (
            SELECT TOP 500 CAST(n.Id AS VARCHAR(36)) AS Id, CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, COALESCE(t.HoTen, k.HoTen) AS HoTen, n.NhanSuId, n.DangKyId,
                   CASE WHEN n.NhanSuId IS NULL THEN 'THOIVU' ELSE dbo.fn_HR_NSN_KhoiCuaLoai(t.LoaiNhanVienId) END AS Khoi,
                   n.CanhBao, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                   ISNULL(n.NguoiKiemTraTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(n.NguoiKiemTra, n.DuAnId)) AS NguoiKiemTraTT,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId WHERE a.Loai = 'CHAM' AND a.Data IS NOT NULL AND l.Ngay = n.Ngay AND l.DuAnId = n.DuAnId
                      AND ((n.NhanSuId IS NOT NULL AND l.NhanSuId = n.NhanSuId) OR (n.NhanSuId IS NULL AND l.DangKyId = n.DangKyId))) AS SoAnh,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(COALESCE(t.SoDienThoai, k.SDT)) END AS SDT, t.MaNhanSu AS MaNV, RIGHT(NULLIF(LTRIM(RTRIM(COALESCE(t.CCCD, k.CCCD))), N''), 4) AS CCCD4,   -- DANGKY-LECH-1612: ô Tìm theo SĐT / mã / 4 số cuối CCCD
                   CONVERT(VARCHAR(5), COALESCE(n.GioVao, dl.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), COALESCE(n.GioRa, dl.GioRa), 108) AS GioRa, n.TrangThai, n.Nguon, dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet) AS NguoiDuyet, n.LyDo,
                   CASE WHEN n.TrangThai = 1 AND n.NguoiDuyet LIKE N'he-thong:%' THEN 1 END AS TuGhiNhan,   -- TUGHINHAN-1612
                   (SELECT TOP 1 CAST(l.ThietBiLech AS INT) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId)) AND l.ThietBiLech = 1) AS ThietBiLech,
                   (SELECT TOP 1 1 FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.CachCham = 'TB' AND l.DuAnId = n.DuAnId AND l.NhanSuId = n.NhanSuId) AS DungChungMay,   -- DUNG-CHUNG-MAY-1212
                   (SELECT MAX(l.KhoangCachM) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhoangCachM,
                   (SELECT MAX(CAST(l.NgoaiPhamVi AS INT)) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS NgoaiPhamVi,
                   (SELECT MAX(CASE WHEN l.LAT IS NULL THEN 1 ELSE 0 END) FROM dbo.CL_CHAMNHANH_LOG l WHERE l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((l.NhanSuId = n.NhanSuId) OR (l.DangKyId = n.DangKyId))) AS KhongGps,
                   JSON_QUERY((SELECT TOP 1 l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, CASE WHEN l.CanhBao LIKE N'%ngoài bán kính%' THEN 1 ELSE 0 END AS Xa
                        FROM dbo.CL_CHAMNHANH_LOG l WHERE l.DuAnId = n.DuAnId AND l.Ngay = n.Ngay AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND l.LAT IS NOT NULL AND ((n.NhanSuId IS NOT NULL AND l.NhanSuId = n.NhanSuId) OR (n.NhanSuId IS NULL AND l.DangKyId = n.DangKyId))
                        ORDER BY CASE WHEN l.CanhBao LIKE N'%ngoài bán kính%' THEN 0 ELSE 1 END, l.Id DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS ViTri,   -- GHEP-HOSO-1612
                   (SELECT TOP 1 BanKinhM FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = n.DuAnId) AS BanKinhM,
                   JSON_QUERY((SELECT d.* FROM dbo.fn_CL_CHAMNHANH_DoiChieu(n.NhanSuId, n.DuAnId, n.Ngay) d WHERE n.NhanSuId IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS DoiChieu,
                   JSON_QUERY(ISNULL((SELECT CAST(x.Id AS VARCHAR(36)) AS Id, CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, cv.DinhMuc AS DonViTinh, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong,
                                             JSON_QUERY((SELECT l.Truong, l.Cu, l.Moi, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS Luc
                                                         FROM dbo.CL_CHAMNHANH_TUKHAI_LS l WHERE l.TuKhaiId = x.Id ORDER BY l.Id FOR JSON PATH)) AS DaSua,   /* 09/12 TUKHAI_LS */
                                             (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0) AS SoChungTu,
                                             (SELECT q.ChungTu FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = x.CongViecId) AS ChungTu,
                                             ps.PhatSinh   -- 06/12/2026: việc phát sinh ngoài dự kiến (đề xuất) — fn_CL_CHAMNHANH_PhatSinh
                                      FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
            FROM dbo.CL_CHAMNHANH_NGAY n
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = n.DangKyId
            OUTER APPLY (SELECT TOP 1 c.GioVao, c.GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c WHERE n.NhanSuId IS NOT NULL AND c.NhanSuId = n.NhanSuId AND CAST(c.Ngay AS DATE) = n.Ngay AND ISNULL(c.IsDeleted, 0) = 0) dl
            WHERE n.DuAnId = @DuAnId AND n.Ngay >= @TuNgay AND ((@TTloc IS NULL AND (n.TrangThai IN (0, 2)
                     OR (n.TrangThai = 1 AND n.NguoiDuyet LIKE N'he-thong:%' AND n.CanhBao IS NOT NULL AND n.NguoiKiemTra IS NULL))) OR n.TrangThai = @TTloc)   -- TUGHINHAN-1612: đã tự vào bảng công, chờ xem lại
            ORDER BY n.Ngay DESC, COALESCE(t.HoTen, k.HoTen) FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('tk-duyet', 'tk-tuchoi')
    BEGIN
        DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ids SELECT DISTINCT n.Id FROM OPENJSON(@j, '$.Ids') o JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = TRY_CONVERT(UNIQUEIDENTIFIER, o.value)
        WHERE n.DuAnId = @DuAnId AND (n.TrangThai IN (0, 2) OR (n.TrangThai = 1 AND n.NguoiDuyet LIKE N'he-thong:%'));   -- TUGHINHAN-1612: + ngày đã tự vào bảng công
        IF NOT EXISTS (SELECT 1 FROM @ids) THROW 51361, N'Chưa chọn bản ghi chờ kiểm tra.', 1;
        DECLARE @SoDuyet INT = 0, @SoBoQua INT = 0, @nid UNIQUEIDENTIFIER;
        BEGIN TRAN;
        -- người duyệt sửa giờ / sản lượng ngay trên dòng trước khi duyệt
        /* 09/12 TUKHAI_LS: số quản lý sửa khác số tự khai → ghi lịch sử (giữ số gốc người lao động khai) */
        INSERT dbo.CL_CHAMNHANH_TUKHAI_LS (TuKhaiId, NgayId, Truong, Cu, Moi, Nguoi)
        SELECT x.Id, x.NgayId, v.Truong, v.Cu, v.Moi, LEFT(CAST(@u AS NVARCHAR(200)), 100)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        LEFT JOIN dbo.DM_CONGVIEC c1 ON c1.Id = x.CongViecId
        LEFT JOIN dbo.DM_CONGVIEC c2 ON c2.Id = ISNULL(s.CongViecId, x.CongViecId)
        CROSS APPLY (VALUES ('TGian', FORMAT(x.TGian, '0.####'), FORMAT(s.TGian, '0.####')),
                            ('OT_TGian', FORMAT(x.OT_TGian, '0.####'), FORMAT(s.OT_TGian, '0.####')),
                            ('KLuong', FORMAT(x.KLuong, '0.####'), FORMAT(s.KLuong, '0.####')),
                            ('OT_KLuong', FORMAT(x.OT_KLuong, '0.####'), FORMAT(s.OT_KLuong, '0.####')),
                            ('CongViec', CASE WHEN x.CongViecId IS NULL THEN NULL ELSE ISNULL(c1.TenGoi, N'(việc đã xoá)') END,
                                         CASE WHEN ISNULL(s.CongViecId, x.CongViecId) IS NULL THEN NULL ELSE ISNULL(c2.TenGoi, N'(việc đã xoá)') END)) v (Truong, Cu, Moi)
        WHERE @iLenh = 'tk-duyet' AND x.NgayId IN (SELECT Id FROM @ids) AND ISNULL(v.Cu, N'\0') <> ISNULL(v.Moi, N'\0');
        UPDATE x SET TGian = s.TGian, OT_TGian = s.OT_TGian, KLuong = s.KLuong, OT_KLuong = s.OT_KLuong, CongViecId = ISNULL(s.CongViecId, x.CongViecId)
        FROM dbo.CL_CHAMNHANH_TUKHAI x
        JOIN OPENJSON(@j, '$.Sua') WITH (Id UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT) s ON s.Id = x.Id
        WHERE x.NgayId IN (SELECT Id FROM @ids);
        IF @u LIKE N'ns:%'
        BEGIN   -- cấp 1: KIỂM TRA / XÁC NHẬN (đã áp số sửa ở trên) — chờ người có tài khoản duyệt
            UPDATE dbo.CL_CHAMNHANH_NGAY SET NguoiKiemTra = @u, NgayKiemTra = GETDATE() WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', N'Kiểm tra / xác nhận ' + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày công (chờ duyệt)', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
            COMMIT;
            SELECT (SELECT @SoDuyet AS SoKiemTra, 0 AS SoDuyet, 0 AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'tk-tuchoi'
        BEGIN
            -- /* 10/12/2026 tukhai_tughi_bangcong */ trả lại → hoàn số đã tự ghi vào bảng công (ô quản lý chưa sửa)
            DECLARE ch10 CURSOR LOCAL FAST_FORWARD FOR SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL AND n.GhiBangCong IS NOT NULL;
            OPEN ch10; FETCH NEXT FROM ch10 INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_HoanTuKhai @nid, @u; FETCH NEXT FROM ch10 INTO @nid; END
            CLOSE ch10; DEALLOCATE ch10;
            UPDATE dbo.CL_CHAMNHANH_NGAY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(JSON_VALUE(@j, '$.LyDo'), 300) WHERE Id IN (SELECT Id FROM @ids);
            SET @SoDuyet = @@ROWCOUNT;
        END
        ELSE
        BEGIN
            -- TUGHINHAN-1612: ngày đã tự vào bảng công → «Duyệt» = người quản lý đã xem (không ghi lại)
            UPDATE n SET NguoiKiemTra = LEFT(CAST(@u AS NVARCHAR(200)), 200), NgayKiemTra = GETDATE() FROM dbo.CL_CHAMNHANH_NGAY n JOIN @ids i ON i.Id = n.Id WHERE n.TrangThai = 1;
            DECLARE cn CURSOR LOCAL STATIC FORWARD_ONLY FOR /* GHEP-HOSO-1612: STATIC, tránh đếm trùng */ SELECT i.Id FROM @ids i JOIN dbo.CL_CHAMNHANH_NGAY n ON n.Id = i.Id WHERE n.NhanSuId IS NOT NULL;
            OPEN cn; FETCH NEXT FROM cn INTO @nid;
            WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nid, @u; SET @SoDuyet = @SoDuyet + 1; FETCH NEXT FROM cn INTO @nid; END
            CLOSE cn; DEALLOCATE cn;
            SET @SoBoQua = (SELECT COUNT(*) FROM @ids) - @SoDuyet;   -- người mới chưa duyệt hồ sơ: phải duyệt ở «Nhân sự mới»
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DuAnId, Ngay, NguoiCham, IP, ThietBi)
        VALUES ('HO', 'OK', CASE WHEN @iLenh = 'tk-duyet' THEN N'Duyệt ' ELSE N'Từ chối ' END + CAST(@SoDuyet AS NVARCHAR(10)) + N' ngày tự chấm / tự khai', @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT @SoDuyet AS SoDuyet, @SoBoQua AS SoBoQua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- NHÂN SỰ MỚI đăng ký qua QR điểm ---------- */
    IF @iLenh = 'dk-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.HoTen, k.SDT, k.CCCD, k.TrangThai, CONVERT(VARCHAR(16), k.NgayTao, 120) AS NgayTao, tt.HoTen AS ToTruong, k.LyDo, k.NguoiDuyet, ISNULL(k.NguoiDuyetTT, dbo.fn_CL_CHAMNHANH_TtNguoiDuyet(k.NguoiDuyet, k.DuAnId)) AS NguoiDuyetTT,
                   k.LAT AS Lat, k.LON AS Lon, k.DoChinhXacM,
                   dbo.fn_CL_CHAMNHANH_KhoangCach((SELECT TOP 1 LAT FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), (SELECT TOP 1 LON FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = k.DuAnId), k.LAT, k.LON) AS KhoangCachM,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = k.Id) AS SoNgay,
                   (SELECT SUM(x.KLuong) FROM dbo.CL_CHAMNHANH_NGAY g JOIN dbo.CL_CHAMNHANH_TUKHAI x ON x.NgayId = g.Id WHERE g.DangKyId = k.Id) AS TongKLuong,
                   CAST(k.NhanSuId AS VARCHAR(36)) AS NhanSuId, k.LyDoDinhChi, k.NguoiDinhChi, CONVERT(VARCHAR(16), k.NgayDinhChi, 120) AS NgayDinhChi,
                   -- GHEP-HOSO-1612: CCCD đã có hồ sơ → màn duyệt báo trước «sẽ ghép vào hồ sơ …»
                   JSON_QUERY(CASE WHEN k.TrangThai IN (0, 3) THEN (SELECT TOP 1 h.MaNhanSu, h.HoTen, dbo.fn_CL_CHAMNHANH_TenNguoi(h.NguoiTao) AS NguoiTao, CONVERT(VARCHAR(16), h.NgayTao, 120) AS NgayTao
                        FROM dbo.THONGTINNHANSU h WHERE ISNULL(h.IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(h.CCCD) = k.CCCD FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) END) AS HoSoCoSan
            FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
            WHERE k.DuAnId = @DuAnId AND (k.TrangThai IN (0, 3, 8) OR k.NgayTao > DATEADD(DAY, -30, GETDATE()))
            ORDER BY k.TrangThai, k.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'anh-log'   -- ảnh của 1 lượt chấm (nhật ký): chấm hộ có ảnh người được chấm tại chỗ
    BEGIN
        SELECT (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                FROM dbo.CL_CHAMNHANH_ANH a JOIN dbo.CL_CHAMNHANH_LOG l ON l.Id = a.LogId
                WHERE a.LogId = TRY_CONVERT(BIGINT, JSON_VALUE(@j, '$.Id')) AND l.DuAnId = @DuAnId AND a.Data IS NOT NULL FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END
    IF @iLenh = 'anh-ngay'   -- ảnh chụp thực tế + vị trí từng lượt chấm của 1 ngày (để duyệt bản gắn cờ)
    BEGIN
        DECLARE @NgA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA2 UNIQUEIDENTIFIER, @DkA2 UNIQUEIDENTIFIER, @NgayA DATE;
        SELECT @NsA2 = NhanSuId, @DkA2 = DangKyId, @NgayA = Ngay FROM dbo.CL_CHAMNHANH_NGAY WHERE Id = @NgA AND DuAnId = @DuAnId;
        IF @NgayA IS NULL THROW 51366, N'Không tìm thấy ngày công.', 1;
        SET @kq = (SELECT l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, CONVERT(VARCHAR(16), l.ThoiGian, 120) AS LucGui, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe,
                          (SELECT TOP 1 CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id AND a.Data IS NOT NULL) AS B64
                   FROM dbo.CL_CHAMNHANH_LOG l
                   WHERE l.DuAnId = @DuAnId AND l.Ngay = @NgayA AND l.KetQua = 'OK' AND l.Loai IS NOT NULL AND ((@NsA2 IS NOT NULL AND l.NhanSuId = @NsA2) OR (@NsA2 IS NULL AND l.DangKyId = @DkA2))
                   ORDER BY l.GioGhi FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh = 'dk-anh'
    BEGIN
        DECLARE @DkA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id')), @NsA UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @DkA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkA AND DuAnId = @DuAnId) THROW 51362, N'Không tìm thấy đăng ký.', 1;
        IF @NsA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) WHERE NhanSuId = @NsA) THROW 51362, N'Không thuộc dự án.', 1;
        SET @kq = (SELECT a.Loai, CONVERT(VARCHAR(16), a.NgayTao, 120) AS NgayTao, CAST(N'' AS XML).value('xs:base64Binary(sql:column("a.Data"))', 'VARCHAR(MAX)') AS B64
                   FROM dbo.CL_CHAMNHANH_ANH a WHERE a.Data IS NOT NULL AND ((@DkA IS NOT NULL AND a.DangKyId = @DkA) OR (@NsA IS NOT NULL AND a.NhanSuId = @NsA)) ORDER BY a.NgayTao DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END
    IF @iLenh IN ('dk-duyet', 'dk-tuchoi')
    BEGIN
        DECLARE @DkId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @HT NVARCHAR(200), @SD VARCHAR(20), @CC VARCHAR(20), @TTr UNIQUEIDENTIFIER;
        SELECT @HT = HoTen, @SD = SDT, @CC = CCCD, @TTr = ToTruongId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @DkId AND DuAnId = @DuAnId AND TrangThai IN (0, 3);
        IF @HT IS NULL THROW 51363, N'Đăng ký không còn ở trạng thái chờ duyệt.', 1;
        BEGIN TRAN;
        -- TRẢ LẠI ĐỂ SỬA: người đăng ký quét mã sẽ thấy lý do + nút sửa; vẫn chấm công tạm tính được
        IF @iLenh = 'dk-tuchoi' AND UPPER(ISNULL(JSON_VALUE(@j, '$.Kieu'), '')) = 'SUA'
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 3, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Thông tin chưa đúng, cần sửa lại'), 300) WHERE Id = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 3 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        IF @iLenh = 'dk-tuchoi'
        BEGIN   -- KHÔNG CHO THAM GIA (đăng ký ảo / sai người): huỷ toàn bộ dữ liệu; điện thoại quét lại sẽ thấy lý do
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = LEFT(ISNULL(JSON_VALUE(@j, '$.LyDo'), N'Từ chối'), 300) WHERE Id = @DkId;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Từ chối đăng ký' WHERE DangKyId = @DkId AND TrangThai = 1;
            DELETE x FROM dbo.CL_CHAMNHANH_TUKHAI x JOIN dbo.CL_CHAMNHANH_NGAY g ON g.Id = x.NgayId WHERE g.DangKyId = @DkId;
            DELETE dbo.CL_CHAMNHANH_NGAY WHERE DangKyId = @DkId;
            UPDATE dbo.CL_CHAMNHANH_ANH SET Data = NULL WHERE DangKyId = @DkId;
            COMMIT;
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
            SELECT (SELECT 0 AS Duyet FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
        END
        -- duyệt chính thức: người duyệt sửa chính tả họ tên / SĐT / CCCD nếu cần
        SET @HT = ISNULL(NULLIF(dbo.fn_CL_CHAMNHANH_ChuanTen(LEFT(JSON_VALUE(@j, '$.HoTen'), 200)), N''), @HT);
        SET @SD = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.SDT')), @SD);
        SET @CC = ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(JSON_VALUE(@j, '$.CCCD')), @CC);
        /* GHEP-HOSO-1612 (16/12/2026): người tự đăng ký rồi quản lý lại nhập tay hồ sơ → trước đây duyệt luôn bị chặn 51364, không có lối ra.
           Nay: cùng CCCD = một người → GHÉP vào hồ sơ có sẵn, không tạo trùng. Khác họ tên / SĐT đang thuộc hồ sơ khác → CẢNH BÁO nói rõ hồ sơ nào; người duyệt xác nhận (ChoPhep = 1) thì vẫn duyệt, ghi nhật ký
           (chủ dự án 16/12 «cho phép luôn nhưng cảnh báo, không chặn»). Câu lỗi bắt đầu «CẢNH BÁO: » để màn duyệt hỏi lại rồi gửi ChoPhep. */
        DECLARE @ChoPhep BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.ChoPhep') AS BIT), 0), @CbG NVARCHAR(600) = NULL;
        DECLARE @NsCu UNIQUEIDENTIFIER, @TenCu NVARCHAR(200), @MaCu NVARCHAR(100), @MsgG NVARCHAR(600);
        SELECT TOP 1 @NsCu = Id, @TenCu = HoTen, @MaCu = MaNhanSu FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(CCCD) = @CC ORDER BY NgayTao;
        IF @NsCu IS NOT NULL AND REPLACE(REPLACE(REPLACE(@TenCu, N'đ', N'd'), N'Đ', N'D'), N' ', N'') COLLATE Latin1_General_CI_AI <> REPLACE(REPLACE(REPLACE(@HT, N'đ', N'd'), N'Đ', N'D'), N' ', N'') COLLATE Latin1_General_CI_AI
        SET @CbG = N'CCCD thuộc hồ sơ ' + ISNULL(@MaCu, N'') + N' «' + ISNULL(@TenCu, N'') + N'», khác họ tên đăng ký «' + @HT + N'» — duyệt sẽ ghép ngày công vào hồ sơ đó';
        SELECT TOP 1 @CbG = ISNULL(@CbG + N'; ', N'') + N'số điện thoại đang thuộc hồ sơ ' + ISNULL(MaNhanSu, N'') + N' «' + ISNULL(HoTen, N'') + N'» (CCCD khác hoặc chưa có) — nếu là một người thì nên bổ sung CCCD cho hồ sơ đó trước, nếu không sẽ có hai hồ sơ'
        FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SD AND (@NsCu IS NULL OR Id <> @NsCu);
        /* DANGKY-LECH-1612: hồ sơ có sẵn ghi SĐT khác SĐT người lao động khai → hỏi người duyệt rồi sửa SĐT hồ sơ (không sửa thì lần sau «Xác nhận hồ sơ» vẫn không khớp).
           Nhân viên có tài khoản công ty hoặc SĐT đang thuộc hồ sơ khác: giữ nguyên. Ghi HR_NHANSU_SUANHANH_LS → xem lại / phục hồi ở «Quản lý nhanh». */
        DECLARE @SdCu NVARCHAR(100) = NULL, @DoiSd BIT = 0;
        IF @NsCu IS NOT NULL AND dbo.fn_CL_CHAMNHANH_TkCongTy(@NsCu) IS NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND Id <> @NsCu AND dbo.fn_CL_CHAMNHANH_SoDT(SoDienThoai) = @SD)
        BEGIN
            SELECT @SdCu = SoDienThoai FROM dbo.THONGTINNHANSU WHERE Id = @NsCu;
            IF ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(@SdCu), '') <> @SD SET @DoiSd = 1;
            IF @DoiSd = 1 AND ISNULL(dbo.fn_CL_CHAMNHANH_SoDT(@SdCu), '') <> ''
                SET @CbG = ISNULL(@CbG + N'; ', N'') + N'hồ sơ ' + ISNULL(@MaCu, N'') + N' ghi số điện thoại ' + @SdCu + N', người đăng ký khai ' + @SD + N' — duyệt sẽ sửa hồ sơ thành ' + @SD;
        END
        IF @CbG IS NOT NULL AND @ChoPhep = 0 BEGIN SET @MsgG = LEFT(N'CẢNH BÁO: ' + @CbG + N'.', 600); ROLLBACK; THROW 51364, @MsgG, 1; END
        IF @NsCu IS NOT NULL AND dbo.fn_CL_NhanLuc_LyDoNghi(@DuAnId, @NsCu, @HomNay) IS NOT NULL
        BEGIN SET @MsgG = ISNULL(@MaCu, N'') + N' «' + ISNULL(@TenCu, N'') + N'» đang bị khoá «Nghỉ» ở dự án này — mở lại ở «Người nghỉ» trước rồi duyệt.'; ROLLBACK; THROW 51364, @MsgG, 1; END
        DECLARE @NsMoi UNIQUEIDENTIFIER = ISNULL(@NsCu, NEWID()), @ToMoi UNIQUEIDENTIFIER, @DvMoi UNIQUEIDENTIFIER;
        SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @TTr AND ISNULL(IsDeleted, 0) = 0;
        IF @ToMoi IS NULL SELECT TOP 1 @ToMoi = PhongBanId FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NOT NULL GROUP BY PhongBanId ORDER BY COUNT(*) DESC;
        SELECT @DvMoi = DonViId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        IF @NsCu IS NULL   -- GHEP-HOSO-1612: đã có hồ sơ thì không thêm (giữ nguyên số liệu hồ sơ)
        INSERT dbo.THONGTINNHANSU (Id, MaNhanSu, HoTen, CCCD, SoDienThoai, LoaiNhanVienId, PhongBanId, DonViId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
        VALUES (@NsMoi, dbo.fn_HR_MaNhanSu_Moi(@HT, 9, NULL) /* 11/12/2026 mã theo quy cách NS04_<đuôi> (trước: 'CTV-' + CCCD) */, @HT, @CC, @SD, 9, @ToMoi, @DvMoi, GETDATE(), @u, GETDATE(), @u, 1, 0);
        IF @NsCu IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.NHANSUCHINHLY WHERE DuAnId = @DuAnId AND NhanSuId = @NsCu AND ISNULL(IsDeleted, 0) = 0)
        INSERT dbo.NHANSUCHINHLY (Id, DuAnId, PhongBanId, NhanSuId, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted) VALUES (NEWID(), @DuAnId, @ToMoi, @NsMoi, GETDATE(), @u, GETDATE(), @u, 0);
        IF @NsCu IS NOT NULL
        BEGIN   -- GHEP-HOSO-1612
            IF @DoiSd = 1   -- DANGKY-LECH-1612
            BEGIN
                UPDATE dbo.THONGTINNHANSU SET SoDienThoai = @SD, NguoiSua = LEFT(@u, 100), NgaySua = GETDATE() WHERE Id = @NsCu;
                INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua, NgaySua, DaPhucHoi)
                VALUES (NEWID(), @NsCu, 'SoDienThoai', @SdCu, @SD, N'Duyệt đăng ký chấm công: SĐT theo người lao động tự khai', LEFT(@u, 256), GETDATE(), 0);
            END
            -- mỗi người một thẻ điện thoại: giữ thẻ dùng gần nhất
            ;WITH t AS (SELECT *, ROW_NUMBER() OVER (ORDER BY ISNULL(LanDungCuoi, NgayCap) DESC, NgayCap DESC) AS rn FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'THIETBI' AND TrangThai = 1 AND (NhanSuId = @NsCu OR DangKyId = @DkId))
            UPDATE t SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = LEFT(@u, 100), LyDoThuHoi = N'Ghép đăng ký vào hồ sơ có sẵn — giữ thẻ điện thoại dùng gần nhất' WHERE rn > 1;
            -- hồ sơ đã có bản chấm cùng ngày → giữ bản đó, bản đăng ký chuyển «Từ chối» kèm lý do; bản giữ lại còn chờ duyệt thì gắn cờ để so
            UPDATE c SET CanhBao = LEFT(ISNULL(c.CanhBao + N' · ', N'') + N'Bản đăng ký cùng ngày: vào ' + ISNULL(CONVERT(VARCHAR(5), g.GioVao, 108), N'—') + N' ra ' + ISNULL(CONVERT(VARCHAR(5), g.GioRa, 108), N'—'), 500), NgaySua = GETDATE()
            FROM dbo.CL_CHAMNHANH_NGAY c JOIN dbo.CL_CHAMNHANH_NGAY g ON g.DangKyId = @DkId AND g.TrangThai = 2 AND g.Ngay = c.Ngay AND g.DuAnId = c.DuAnId WHERE c.NhanSuId = @NsCu AND c.TrangThai IN (0, 2);
            UPDATE g SET TrangThai = 9, NguoiDuyet = @u, NgayDuyet = GETDATE(), LyDo = N'Ghép vào hồ sơ ' + ISNULL(@MaCu, N'') + N': ngày này hồ sơ đã có bản chấm khác'
            FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = @DkId AND g.TrangThai = 2 AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_NGAY c WHERE c.NhanSuId = @NsCu AND c.DuAnId = g.DuAnId AND c.Ngay = g.Ngay);
            -- quản lý đã nhập số ngày đó trên bảng công → KHÔNG tự duyệt (cộng chồng giờ), để lại chờ người quản lý xem
            UPDATE g SET CanhBao = LEFT(ISNULL(g.CanhBao + N' · ', N'') + N'Bảng công đã có số quản lý nhập', 500), NgaySua = GETDATE()
            FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DangKyId = @DkId AND g.TrangThai = 2
              AND EXISTS (SELECT 1 FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                          WHERE c.NhanSuId = @NsCu AND c.DuAnId = g.DuAnId AND CAST(c.NgayChamCong AS DATE) = g.Ngay AND ISNULL(c.IsDeleted, 0) = 0
                            AND (ISNULL(v.TGian, 0) <> 0 OR ISNULL(v.OT_TGian, 0) <> 0 OR ISNULL(v.KLuong, 0) <> 0 OR ISNULL(v.OT_KLuong, 0) <> 0));
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', LEFT(N'Duyệt đăng ký: ghép vào hồ sơ có sẵn ' + ISNULL(@MaCu, N'') + N' «' + ISNULL(@TenCu, N'') + N'» (trùng CCCD)', 300), @NsCu, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        IF @CbG IS NOT NULL
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, Ngay, NguoiCham, IP, ThietBi)
            VALUES ('HO', 'OK', LEFT(N'Duyệt đăng ký dù có cảnh báo: ' + @CbG, 300), @NsMoi, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NhanSuId = @NsMoi, HoTen = @HT, SDT = @SD, CCCD = @CC, NguoiDuyet = @u, NgayDuyet = GETDATE() WHERE Id = @DkId;
        UPDATE dbo.CL_CHAMNHANH_THE SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_ANH SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        UPDATE dbo.CL_CHAMNHANH_LOG SET NhanSuId = @NsMoi WHERE DangKyId = @DkId;
        -- công / sản lượng tạm tính → hợp lệ (ghi bảng công)
        DECLARE @NgG TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);   -- GHEP-HOSO-1612
        UPDATE dbo.CL_CHAMNHANH_NGAY SET NhanSuId = @NsMoi, DangKyId = NULL, TrangThai = 0 OUTPUT inserted.Id INTO @NgG WHERE DangKyId = @DkId AND TrangThai = 2;
        DECLARE @nd UNIQUEIDENTIFIER, @SoNgayDuyet INT = 0;
        DECLARE cg CURSOR LOCAL STATIC FORWARD_ONLY FOR SELECT Id FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsMoi AND DuAnId = @DuAnId AND TrangThai = 0
            AND NOT (Ngay = CAST(GETDATE() AS DATE) AND GioVao IS NOT NULL AND GioRa IS NULL)   /* 10/12/2026 dkduyet_giuca */ -- ngày đang dở để người lao động còn tự khai, quản lý duyệt sau
            -- GHEP-HOSO-1612: thiếu giờ ra mà chưa khai giờ / sản lượng → giữ «chờ kiểm tra» (trước: duyệt lặng lẽ thành 0 công, không ai thấy để bổ sung)
            AND NOT (GioVao IS NOT NULL AND GioRa IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = CL_CHAMNHANH_NGAY.Id AND (ISNULL(x.TGian, 0) > 0 OR ISNULL(x.OT_TGian, 0) > 0 OR ISNULL(x.KLuong, 0) > 0 OR ISNULL(x.OT_KLuong, 0) > 0)))
            AND ISNULL(CanhBao, N'') NOT LIKE N'%Bảng công đã có số quản lý nhập%'
            AND Id IN (SELECT Id FROM @NgG);   -- ghép: chỉ tự duyệt ngày của bản đăng ký, không đụng ngày chờ sẵn của hồ sơ
        OPEN cg; FETCH NEXT FROM cg INTO @nd;
        WHILE @@FETCH_STATUS = 0 BEGIN EXEC dbo.sp_CL_CHAMNHANH_DuyetNgay @nd, @u; SET @SoNgayDuyet = @SoNgayDuyet + 1; FETCH NEXT FROM cg INTO @nd; END
        CLOSE cg; DEALLOCATE cg;
        COMMIT;
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @DuAnId, NULL, @u;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @DuAnId, @Ngay, @u;   -- chi phí thời gian thực → Ghi nhận chi phí thực tế dự án
        SELECT (SELECT 1 AS Duyet, CAST(@NsMoi AS VARCHAR(36)) AS NhanSuId, @HT AS HoTen, @SoNgayDuyet AS SoNgay, CASE WHEN @NsCu IS NOT NULL THEN @MaCu END AS GhepVao,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY WHERE NhanSuId = @NsMoi AND DuAnId = @DuAnId AND TrangThai = 0) AS SoNgayCho FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'tb-go'   -- gỡ khoá điện thoại để người đó kích hoạt lại trên máy mới
    BEGIN
        UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Gỡ khoá điện thoại'
        FROM dbo.CL_CHAMNHANH_THE x
        WHERE x.Loai = 'THIETBI' AND x.TrangThai = 1 AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@j, '$.NhanSuIds'))
          AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        SELECT (SELECT @@ROWCOUNT AS SoGo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: ĐÌNH CHỈ / ĐUỔI VIỆC người lao động ĐÃ DUYỆT (TrangThai 1→8) + MỞ LẠI (8→1) ---------- */
    IF @iLenh IN ('dk-dinhchi', 'dk-mo')
    BEGIN
        DECLARE @dcDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @dcNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        IF @dcDk IS NULL AND @dcNs IS NOT NULL
            SELECT TOP 1 @dcDk = Id FROM dbo.CL_CHAMNHANH_DANGKY WHERE DuAnId = @DuAnId AND NhanSuId = @dcNs ORDER BY NgayDuyet DESC;
        IF @dcDk IS NULL THROW 51365, N'Thiếu người lao động cần đình chỉ / mở lại.', 1;
        IF @dcNs IS NULL SELECT @dcNs = NhanSuId FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId;
        IF @iLenh = 'dk-dinhchi'
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 1) THROW 51366, N'Chỉ đình chỉ người đã duyệt chính thức.', 1;
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 8, NgayDinhChi = GETDATE(), NguoiDinhChi = @u, LyDoDinhChi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đình chỉ / đuổi việc'), 300) WHERE Id = @dcDk;
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE DangKyId = @dcDk AND TrangThai = 1;
            IF @dcNs IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = N'Đình chỉ' WHERE NhanSuId = @dcNs AND DuAnId = @DuAnId AND TrangThai = 1;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', LEFT(N'Đình chỉ: ' + ISNULL(JSON_VALUE(@j, '$.LyDo'), N''), 300), @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        ELSE
        BEGIN
            UPDATE dbo.CL_CHAMNHANH_DANGKY SET TrangThai = 1, NgayDinhChi = NULL, NguoiDinhChi = NULL, LyDoDinhChi = NULL WHERE Id = @dcDk AND DuAnId = @DuAnId AND TrangThai = 8;
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, Ngay, NguoiCham, IP, ThietBi) VALUES ('HO', 'OK', N'Mở lại sau đình chỉ', @dcNs, @dcDk, @DuAnId, @HomNay, @u, @iIP, @iThietBi);
        END
        SELECT (SELECT 1 AS Ok, CASE WHEN @iLenh = 'dk-dinhchi' THEN 8 ELSE 1 END AS TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: PHẢN HỒI 2 CHIỀU quản lý ↔ người lao động (theo người / phiếu đăng ký của dự án) ---------- */
    IF @iLenh IN ('ph-ds', 'ph-gui')
    BEGIN
        DECLARE @phNs UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId'));
        DECLARE @phDk UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DangKyId'));
        IF @phNs IS NULL AND @phDk IS NULL THROW 51367, N'Chọn người lao động để xem / gửi phản hồi.', 1;
        IF @iLenh = 'ph-gui'
        BEGIN
            DECLARE @phNd NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.NoiDung'))), N'');
            IF @phNd IS NULL THROW 51368, N'Nhập nội dung phản hồi.', 1;
            INSERT dbo.CL_CHAMNHANH_PHANHOI (DuAnId, NhanSuId, DangKyId, VaiTro, Nguoi, NoiDung, DaDocQL) VALUES (@DuAnId, @phNs, @phDk, 'QL', @u, LEFT(@phNd, 1000), 1);
        END
        UPDATE dbo.CL_CHAMNHANH_PHANHOI SET DaDocQL = 1 WHERE DuAnId = @DuAnId AND VaiTro = 'NL' AND DaDocQL = 0 AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk));
        SELECT (SELECT CAST(Id AS VARCHAR(36)) AS Id, VaiTro, Nguoi, NoiDung, CONVERT(VARCHAR(16), NgayGui, 120) AS NgayGui
                FROM dbo.CL_CHAMNHANH_PHANHOI WHERE DuAnId = @DuAnId AND ((@phNs IS NOT NULL AND NhanSuId = @phNs) OR (@phDk IS NOT NULL AND DangKyId = @phDk))
                ORDER BY NgayGui FOR JSON PATH) AS Json; RETURN;
    END

    /* ---------- đặt vị trí dự án (điểm chấm công tại hiện trường) ---------- */
    IF @iLenh = 'vitri'
    BEGIN
        DECLARE @BKm INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKm < 50 SET @BKm = 50; IF @BKm > 5000 SET @BKm = 5000;
        IF EXISTS (SELECT 1 FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @DuAnId)
            UPDATE dbo.HT_VITRI_MACDINH SET LAT = @Lat, LON = @Lon, BanKinhM = @BKm, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Loai = 'DUAN' AND RefId = @DuAnId;
        ELSE
            INSERT dbo.HT_VITRI_MACDINH (Id, Loai, RefId, Ten, LAT, LON, BanKinhM, NgaySua, NguoiSua)
            SELECT NEWID(), 'DUAN', @DuAnId, LEFT(TenDuAn, 200), @Lat, @Lon, @BKm, GETDATE(), LEFT(@u, 256) FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId;
        SELECT (SELECT @Lat AS Lat, @Lon AS Lon, @BKm AS BanKinhM FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 08/12: NHIỀU ĐIỂM THI CÔNG của dự án (điểm phụ, ngoài điểm mặc định) — linh hoạt, chỉ để cảnh báo bán kính ---------- */
    IF @iLenh = 'vitri-ds'
    BEGIN
        SELECT (SELECT q.Id, q.Ten, q.Lat, q.Lon, q.BanKinhM, q.GhiChu, q.MacDinh FROM (
                    SELECT CAST(v.Id AS VARCHAR(36)) AS Id, v.Ten, v.LAT AS Lat, v.LON AS Lon, ISNULL(v.BanKinhM, 300) AS BanKinhM, CAST(NULL AS NVARCHAR(400)) AS GhiChu, 1 AS MacDinh, 0 AS Uu
                    FROM dbo.HT_VITRI_MACDINH v WHERE v.Loai = 'DUAN' AND v.RefId = @DuAnId
                    UNION ALL
                    SELECT CAST(p.Id AS VARCHAR(36)), p.Ten, p.LAT, p.LON, ISNULL(p.BanKinhM, 300), p.GhiChu, 0, 1
                    FROM dbo.CL_DUAN_DIEMTHICONG p WHERE p.DuAnId = @DuAnId AND ISNULL(p.IsDeleted, 0) = 0
                    ) q ORDER BY q.Uu, q.Ten FOR JSON PATH) AS Json;
        RETURN;
    END
    IF @iLenh = 'vitri-them'   -- thêm / sửa một điểm phụ (có Id = sửa); Ten bắt buộc, toạ độ bắt buộc
    BEGIN
        DECLARE @vtpId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        DECLARE @TenD NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), N'');
        DECLARE @BKmD INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.BanKinhM')), 300);
        DECLARE @GcD NVARCHAR(400) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), N'');
        IF @TenD IS NULL THROW 51360, N'Nhập tên điểm thi công.', 1;
        IF @Lat IS NULL THROW 51315, N'Chưa lấy được toạ độ.', 1;
        IF @BKmD < 50 SET @BKmD = 50; IF @BKmD > 5000 SET @BKmD = 5000;
        IF @vtpId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_DUAN_DIEMTHICONG WHERE Id = @vtpId AND DuAnId = @DuAnId)
            UPDATE dbo.CL_DUAN_DIEMTHICONG SET Ten = @TenD, LAT = @Lat, LON = @Lon, BanKinhM = @BKmD, GhiChu = @GcD, IsDeleted = 0, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @vtpId AND DuAnId = @DuAnId;
        ELSE
            INSERT dbo.CL_DUAN_DIEMTHICONG (Id, DuAnId, Ten, LAT, LON, BanKinhM, GhiChu, NguoiSua) VALUES (ISNULL(@vtpId, NEWID()), @DuAnId, @TenD, @Lat, @Lon, @BKmD, @GcD, LEFT(@u, 256));
        SELECT (SELECT 1 AS Ok, N'Đã lưu điểm thi công.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END
    IF @iLenh = 'vitri-xoa'   -- xoá mềm điểm phụ (phục hồi được); không xoá điểm mặc định ở đây
    BEGIN
        DECLARE @XoaId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.Id'));
        IF @XoaId IS NULL THROW 51361, N'Thiếu điểm cần xoá.', 1;
        UPDATE dbo.CL_DUAN_DIEMTHICONG SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = LEFT(@u, 256) WHERE Id = @XoaId AND DuAnId = @DuAnId;
        SELECT (SELECT @@ROWCOUNT AS SoXoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- QR điểm chấm công của dự án (in dán tại công trường) ---------- */
    IF @iLenh = 'diem-the'
    BEGIN
        -- 06/12 THỜI HẠN: mã mới giữ hạn của mã cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @DtCu TABLE (Id UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @DtCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @DtTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @DtDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @DtCoHan = 1 AND @DtDen < @DtTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0) = 1
            UPDATE dbo.CL_CHAMNHANH_THE SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Đổi mã (bảo mật)'), 300)
            OUTPUT deleted.Id, deleted.HieuLucTu, deleted.HetHan INTO @DtCu
            WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1)
        BEGIN
            DECLARE @DtMoi UNIQUEIDENTIFIER = NEWID(), @DtCuTu DATE, @DtCuDen DATE;
            SELECT TOP 1 @DtCuTu = HieuLucTu, @DtCuDen = HetHan FROM @DtCu;
            IF @DtCoHan = 0 AND @DtCuDen < @HomNay SELECT @DtCuTu = NULL, @DtCuDen = NULL;   -- mã cũ đã hết hạn: mã mới không giới hạn (đặt hạn bằng «Gia hạn»)
            INSERT dbo.CL_CHAMNHANH_THE (Id, Loai, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            VALUES (@DtMoi, 'DIEM', @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                    CASE WHEN @DtCoHan = 1 THEN @DtTu ELSE @DtCuTu END, CASE WHEN @DtCoHan = 1 THEN @DtDen ELSE @DtCuDen END);
            IF @DtCoHan = 1 OR EXISTS (SELECT 1 FROM @DtCu)
                INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
                SELECT @DtMoi, 'DIEM', @DuAnId, CASE WHEN EXISTS (SELECT 1 FROM @DtCu) THEN N'CAPLAI' ELSE N'CAPMOI' END, (SELECT TOP 1 HieuLucTu FROM @DtCu), (SELECT TOP 1 HetHan FROM @DtCu),
                       x.HieuLucTu, x.HetHan, LEFT(ISNULL(NULLIF(JSON_VALUE(@j, '$.LyDo'), N''), N'Cấp mã điểm'), 300), @u
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Id = @DtMoi;
        END
        SELECT (SELECT TOP 1 x.Token, CONVERT(VARCHAR(10), x.NgayCap, 23) AS NgayCap, x.NguoiCap, CONVERT(VARCHAR(10), x.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), x.HetHan, 23) AS HetHan,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.Loai = 'THIETBI' AND z.TrangThai = 1 AND z.DuAnId = @DuAnId) AS SoThietBi
                FROM dbo.CL_CHAMNHANH_THE x WHERE x.Loai = 'DIEM' AND x.DuAnId = @DuAnId AND x.TrangThai = 1 ORDER BY x.NgayCap DESC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- thẻ QR cá nhân: danh sách (kèm token để in) ---------- */
    IF @iLenh = 'the-ds'
    BEGIN
        SET @kq = (
            SELECT CAST(t.Id AS VARCHAR(36)) AS NhanSuId, t.HoTen, nl.VaiTro, nl.Khoi, RIGHT(NULLIF(LTRIM(RTRIM(t.CCCD)), N''), 4) AS CCCD4,
                   CASE WHEN @u NOT LIKE N'ns:%' THEN dbo.fn_CL_CHAMNHANH_SoDT(t.SoDienThoai) END AS SDT,   -- 06/12: SĐT đầy đủ cho nút «Zalo» (chỉ tài khoản quản lý, không trả cho trang QR công khai)
                   th.Token, CONVERT(VARCHAR(10), th.NgayCap, 23) AS NgayCap, th.NguoiCap, CONVERT(VARCHAR(16), th.LanDungCuoi, 120) AS LanDungCuoi, th.SoLanDung,
                   CONVERT(VARCHAR(10), th.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), th.HetHan, 23) AS HetHan,
                   (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 0 AND z.Loai = 'CANHAN') AS SoTheDaThuHoi,
                   (SELECT TOP 1 CONVERT(VARCHAR(10), z.NgayCap, 23) FROM dbo.CL_CHAMNHANH_THE z WHERE z.NhanSuId = t.Id AND z.TrangThai = 1 AND z.Loai = 'THIETBI') AS DienThoaiTu
            FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay) nl
            JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
            OUTER APPLY (SELECT TOP 1 x.Token, x.NgayCap, x.NguoiCap, x.LanDungCuoi, x.SoLanDung, x.HieuLucTu, x.HetHan FROM dbo.CL_CHAMNHANH_THE x
                         WHERE x.NhanSuId = t.Id AND x.TrangThai = 1 AND x.Loai = 'CANHAN' ORDER BY x.NgayCap DESC) th
            ORDER BY t.HoTen FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    /* ---------- thẻ QR cá nhân: phát / cấp lại / thu hồi ---------- */
    IF @iLenh IN ('the-cap', 'the-thuhoi')
    BEGIN
        DECLARE @CapLai BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CapLai')), 0), @LyDoTH NVARCHAR(300) = LEFT(JSON_VALUE(@j, '$.LyDo'), 300);
        DECLARE @ds TABLE (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @ds SELECT DISTINCT x.NhanSuId FROM OPENJSON(@j, '$.NhanSuIds') o
            CROSS APPLY (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) AS NhanSuId) x
            WHERE x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @ds) THROW 51316, N'Chưa chọn người thuộc nhân lực dự án.', 1;
        DECLARE @SoThuHoi INT = 0, @SoCap INT = 0;
        -- 06/12 THỜI HẠN: thẻ cấp lại giữ hạn thẻ cũ nếu còn hiệu lực; gửi kèm HieuLucTu / HetHan (CoHan = 1) thì dùng hạn gửi kèm
        DECLARE @TcCu TABLE (NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE); DECLARE @TcMoi TABLE (Id UNIQUEIDENTIFIER, NhanSuId UNIQUEIDENTIFIER, HieuLucTu DATE, HetHan DATE);
        DECLARE @TcCoHan BIT = ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.CoHan')), 0), @TcTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @TcDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan'));
        IF @TcCoHan = 1 AND @TcDen < @TcTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        BEGIN TRAN;
        IF @iLenh = 'the-thuhoi' OR @CapLai = 1
        BEGIN
            UPDATE x SET TrangThai = 0, NgayThuHoi = GETDATE(), NguoiThuHoi = @u, LyDoThuHoi = ISNULL(@LyDoTH, CASE WHEN @CapLai = 1 THEN N'Cấp lại thẻ' ELSE N'Thu hồi' END)
            OUTPUT deleted.NhanSuId, deleted.HieuLucTu, deleted.HetHan INTO @TcCu
            FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN';
            SET @SoThuHoi = @@ROWCOUNT;
        END
        IF @iLenh = 'the-cap'
        BEGIN
            INSERT dbo.CL_CHAMNHANH_THE (Loai, NhanSuId, DuAnId, Token, NguoiCap, HieuLucTu, HetHan)
            OUTPUT inserted.Id, inserted.NhanSuId, inserted.HieuLucTu, inserted.HetHan INTO @TcMoi
            SELECT 'CANHAN', d.NhanSuId, @DuAnId, LOWER(CONVERT(VARCHAR(40), CRYPT_GEN_RANDOM(20), 2)), @u,
                   CASE WHEN @TcCoHan = 1 THEN @TcTu WHEN c.HetHan >= @HomNay THEN c.HieuLucTu END, CASE WHEN @TcCoHan = 1 THEN @TcDen WHEN c.HetHan >= @HomNay THEN c.HetHan END
            FROM @ds d OUTER APPLY (SELECT TOP 1 HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = d.NhanSuId) c
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_THE x WHERE x.NhanSuId = d.NhanSuId AND x.TrangThai = 1 AND x.Loai = 'CANHAN');
            SET @SoCap = @@ROWCOUNT;
            INSERT dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
            SELECT m.Id, 'CANHAN', @DuAnId, m.NhanSuId, CASE WHEN c.NhanSuId IS NOT NULL THEN N'CAPLAI' ELSE N'CAPMOI' END, c.HieuLucTu, c.HetHan, m.HieuLucTu, m.HetHan,
                   LEFT(ISNULL(@LyDoTH, CASE WHEN c.NhanSuId IS NOT NULL THEN N'Cấp lại thẻ' ELSE N'Cấp thẻ có hạn' END), 300), @u
            FROM @TcMoi m OUTER APPLY (SELECT TOP 1 NhanSuId, HieuLucTu, HetHan FROM @TcCu z WHERE z.NhanSuId = m.NhanSuId) c
            WHERE c.NhanSuId IS NOT NULL OR @TcCoHan = 1;
            UPDATE x SET DuAnId = @DuAnId FROM dbo.CL_CHAMNHANH_THE x JOIN @ds d ON d.NhanSuId = x.NhanSuId WHERE x.TrangThai = 1 AND x.Loai = 'CANHAN' AND ISNULL(x.DuAnId, '00000000-0000-0000-0000-000000000000') <> @DuAnId;
        END
        COMMIT;
        SELECT (SELECT @SoCap AS SoCap, @SoThuHoi AS SoThuHoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- 06/12 THỜI HẠN QR: gia hạn / đặt / bỏ hạn mã điểm (Loai = DIEM) hoặc thẻ riêng (Loai = CANHAN + NhanSuIds); {Xem:1} = lịch sử ---------- */
    IF @iLenh = 'the-han'
    BEGIN
        DECLARE @HnLoai VARCHAR(10) = UPPER(ISNULL(JSON_VALUE(@j, '$.Loai'), 'DIEM'));
        IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@j, '$.Xem')), 0) = 1
        BEGIN
            SET @kq = (
                SELECT TOP 200 CONVERT(VARCHAR(16), l.ThoiGian, 120) AS ThoiGian, l.Loai, l.HanhDong, CAST(l.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen,
                       CONVERT(VARCHAR(10), l.HieuLucTuCu, 23) AS HieuLucTuCu, CONVERT(VARCHAR(10), l.HetHanCu, 23) AS HetHanCu,
                       CONVERT(VARCHAR(10), l.HieuLucTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), l.HetHan, 23) AS HetHan, l.LyDo, dbo.fn_CL_CHAMNHANH_TenNguoi(l.Nguoi) AS Nguoi
                FROM dbo.CL_CHAMNHANH_THE_HAN_LS l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                WHERE l.DuAnId = @DuAnId AND (JSON_VALUE(@j, '$.Loai') IS NULL OR l.Loai = @HnLoai)
                  AND (TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')) IS NULL OR l.NhanSuId = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.NhanSuId')))
                ORDER BY l.Id DESC FOR JSON PATH);
            SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
        END
        DECLARE @HnTu DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HieuLucTu')), @HnDen DATE = TRY_CONVERT(DATE, JSON_VALUE(@j, '$.HetHan')),
                @HnLyDo NVARCHAR(300) = LEFT(NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N''), 300);
        IF @HnLoai NOT IN ('DIEM', 'CANHAN') THROW 51357, N'Loại mã không hợp lệ.', 1;
        IF @HnLyDo IS NULL THROW 51357, N'Nhập lý do gia hạn / đổi thời hạn.', 1;
        IF @HnDen < @HnTu THROW 51357, N'Ngày hết hạn phải sau ngày bắt đầu hiệu lực.', 1;
        DECLARE @HnDs TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
        IF @HnLoai = 'DIEM'
            INSERT @HnDs SELECT Id FROM dbo.CL_CHAMNHANH_THE WHERE Loai = 'DIEM' AND DuAnId = @DuAnId AND TrangThai = 1;
        ELSE
            INSERT @HnDs SELECT x.Id FROM dbo.CL_CHAMNHANH_THE x
            WHERE x.Loai = 'CANHAN' AND x.TrangThai = 1
              AND x.NhanSuId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.value) FROM OPENJSON(@j, '$.NhanSuIds') o)
              AND x.NhanSuId IN (SELECT NhanSuId FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @HomNay));
        IF NOT EXISTS (SELECT 1 FROM @HnDs) THROW 51357, N'Không có mã / thẻ đang dùng để đổi thời hạn (tạo mã / thẻ trước).', 1;
        BEGIN TRAN;
        UPDATE x SET HieuLucTu = @HnTu, HetHan = @HnDen
        OUTPUT inserted.Id, inserted.Loai, ISNULL(inserted.DuAnId, @DuAnId), inserted.NhanSuId, N'GIAHAN', deleted.HieuLucTu, deleted.HetHan, inserted.HieuLucTu, inserted.HetHan, @HnLyDo, @u
        INTO dbo.CL_CHAMNHANH_THE_HAN_LS (TheId, Loai, DuAnId, NhanSuId, HanhDong, HieuLucTuCu, HetHanCu, HieuLucTu, HetHan, LyDo, Nguoi)
        FROM dbo.CL_CHAMNHANH_THE x JOIN @HnDs d ON d.Id = x.Id;
        DECLARE @HnSo INT = @@ROWCOUNT;
        COMMIT;
        SELECT (SELECT @HnSo AS SoMa, CONVERT(VARCHAR(10), @HnTu, 23) AS HieuLucTu, CONVERT(VARCHAR(10), @HnDen, 23) AS HetHan FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json; RETURN;
    END

    /* ---------- nhật ký chấm (kiểm soát gian lận) ---------- */
    IF @iLenh = 'log'
    BEGIN
        SET @kq = (
            SELECT TOP 300 l.Id, CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian, l.CachCham, l.KetQua, l.LyDo, COALESCE(t.HoTen, k.HoTen) AS HoTen, l.NhanSuId, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS GioGhi,
                   dbo.fn_CL_CHAMNHANH_TenNguoi(l.NguoiCham) + ISNULL(N' · ' + dbo.fn_CL_CHAMNHANH_UQ_NguoiCham(l.NguoiCham, l.DuAnId, l.ThoiGian), N'') AS NguoiCham, l.LAT AS Lat, l.LON AS Lon, l.DoChinhXacM, l.KhoangCachM, l.NgoaiPhamVi, l.ThietBiLech, l.IP, l.ThietBi,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_ANH a WHERE a.LogId = l.Id) THEN 1 ELSE 0 END AS CoAnh
            FROM dbo.CL_CHAMNHANH_LOG l LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = l.DangKyId
            WHERE l.DuAnId = @DuAnId AND (l.Ngay = @Ngay OR (l.Ngay IS NULL AND CAST(l.ThoiGian AS DATE) = @Ngay))
            ORDER BY l.Id DESC FOR JSON PATH);
        SELECT ISNULL(@kq, N'[]') AS Json; RETURN;
    END

    ;THROW 51319, N'Lệnh không hợp lệ.', 1;
END

GO

/* =====================================================================================
   Điểm danh «Ra» tự ghi giờ: chọn việc mặc định đúng + không đè số đã nhập (10/12/2026)
   Lỗi (demo PROD 10/12): sp_CL_CHAMNHANH_Ghi lấy việc mặc định TOP 1 ORDER BY DaGan, NgayApDung, Ma → người chưa gán đơn giá riêng
   rơi vào mã chữ cái đầu («bien» Biên mục hs mật, không giao) → ghi 0,25h + tự thêm dòng kế hoạch chi phí 0đ + khoản chi tạm tính;
   sp_CL_CHAMNHANH_GhiCong GHI ĐÈ TGian → nếu chọn trúng việc quản lý đã nhập thì đè số.
   Sửa: việc theo giờ giao riêng cho người → việc theo giờ duy nhất của dự án → không tự ghi; không ghi khi hôm đó đã có giờ / khối lượng
   ở việc khác hoặc việc này đã nhiều giờ hơn (@ChoGhi). Phần TỰ CHẤM ghi CL_CHAMNHANH_TUKHAI (chờ duyệt) giữ nguyên.
   Phục hồi: chạy _saoluu_sp_CL_CHAMNHANH_Ghi_truoc_ra_viecmacdinh_10-12.sql (bản 3910606F, DEV = PROD).
   ĐÃ CHẠY: DEV 10/12/2026 + PROD 10/12/2026 (chủ dự án «Chạy PROD») — md5 3124AFE1 khớp hai bên.
   Bản 2 (10/12): không tự ghi giờ thì thông báo Ra ca nói rõ lý do (@LyDoKhongGhi). ĐÃ CHẠY: DEV + PROD 10/12/2026 (chủ dự án «Chạy PROD») — md5 BCB12879 khớp hai bên.
   ===================================================================================== */
GO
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
    IF @oLyDo IS NULL AND @Loai = 'RA' AND @Ra IS NOT NULL AND @CachCham <> 'HO' SET @oLyDo = N'Đã ra ca lúc ' + CONVERT(VARCHAR(5), @Ra, 108) + N'.';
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

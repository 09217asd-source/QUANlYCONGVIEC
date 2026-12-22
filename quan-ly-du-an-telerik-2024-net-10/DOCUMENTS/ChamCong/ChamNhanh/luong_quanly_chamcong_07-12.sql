/* =====================================================================================
   07/12/2026 — LUỒNG NGƯỜI QUẢN LÝ CHẤM CÔNG (mục 1 «người lao động tự khai sản lượng»)
   sp_CL_CHAMNHANH_CaNhan nhánh 'khai': chặn ở máy chủ —
     · người chỉ mới tự đăng ký (chưa được duyệt vào dự án) không khai được sản lượng;
     · người chưa được gắn đầu việc nào (Nhân sự chỉnh lý → công việc / Phân bổ nhanh) không khai được;
     · việc ngoài danh sách được giao chỉ là đề xuất phát sinh, bắt buộc lý do.
   PROD 30 ngày qua: 0 dòng tự khai bị ảnh hưởng. Chạy DEV trước; PROD khi chủ dự án nói «chạy PROD».
   Trước sửa (DEV = PROD): sp_CL_CHAMNHANH_CaNhan md5 52186D1377CF28A644896F775453E35A
   Phục hồi: chạy _saoluu_luong_quanly_chamcong_truoc_07-12.sql
   ===================================================================================== */
/* GĐ2 kế hoạch nâng cấp ERP (06/12/2026) — trang QR người lao động: thẻ «Tạm tính / Đã nhận».
   Chỉ THÊM cột JSON «Tien» vào kết quả sp_CL_CHAMNHANH_CaNhan (đọc), không đổi bảng, không đổi số liệu.
   - ĐÃ chạy DEV 06/12/2026. PROD: CHỜ chủ dự án nói rõ «Chạy lên PROD» (DEV = PROD md5 trước khi sửa: 4dea0156edc94ea7e81642c28de4dd9f).
   - Phục hồi: DOCUMENTS/ChamCong/ChamNhanh/_saoluu_sp_CL_CHAMNHANH_CaNhan_truoc_06-12.sql */
/* TRẠNG THÁI CÁ NHÂN + TỰ CHẤM / TỰ KHAI (dùng chung cho thẻ QR, điện thoại đã khoá, tài khoản đăng nhập) — trả 1 dòng JSON */
/* 06/12/2026 — ảnh BẮT BUỘC MẶC ĐỊNH khi tự chấm vào / ra (fn_CL_CHAMNHANH_BatAnh: dự án chưa cấu hình = bắt buộc, quản lý tắt được từng dự án).
   Chỉ đổi lời báo lỗi 51339. Bản gốc: _saoluu_anh_batbuoc_truoc_06-12.sql. PROD: CHƯA. */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMNHANH_CaNhan
    @Mode VARCHAR(10), @Ns UNIQUEIDENTIFIER, @Dk UNIQUEIDENTIFIER, @Da UNIQUEIDENTIFIER, @TheId UNIQUEIDENTIFIER, @Cach VARCHAR(10),
    @Nguoi NVARCHAR(100), @IP VARCHAR(64), @TB NVARCHAR(400), @Json NVARCHAR(MAX), @ThietBiLech BIT = 0, @Them NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @jc NVARCHAR(MAX) = ISNULL(NULLIF(@Json, N''), N'{}'), @kqC NVARCHAR(MAX), @CaC UNIQUEIDENTIFIER;
    SELECT TOP 1 @CaC = Id FROM dbo.DM_CALAMVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 ORDER BY ThoiGianBatDau;
    DECLARE @VtLat FLOAT, @VtLon FLOAT, @BanKinh INT;
    SELECT TOP 1 @VtLat = LAT, @VtLon = LON, @BanKinh = ISNULL(BanKinhM, 300) FROM dbo.HT_VITRI_MACDINH WHERE Loai = 'DUAN' AND RefId = @Da;
    DECLARE @TtMoi TINYINT = CASE WHEN @Ns IS NULL THEN 2 ELSE 0 END;

    IF @Mode = 'cham'
    BEGIN
        DECLARE @Lat DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@jc, '$.Lat')), @Lon DECIMAL(12,8) = TRY_CONVERT(DECIMAL(12,8), JSON_VALUE(@jc, '$.Lon'));
        DECLARE @DoCX INT = TRY_CONVERT(INT, TRY_CONVERT(FLOAT, JSON_VALUE(@jc, '$.DoChinhXac')));
        IF @Lat IS NOT NULL AND (ABS(@Lat) > 90 OR ABS(@Lon) > 180 OR (@Lat = 0 AND @Lon = 0)) SELECT @Lat = NULL, @Lon = NULL;
        -- sự kiện từ điện thoại: mã duy nhất ClientEventId, giờ trên máy (lưu tạm khi mất sóng, gửi lại khi có mạng), ảnh chụp thực tế
        DECLARE @Cid VARCHAR(64) = NULLIF(LEFT(LTRIM(RTRIM(ISNULL(JSON_VALUE(@jc, '$.ClientEventId'), ''))), 64), '');
        DECLARE @TgTB DATETIME = TRY_CONVERT(DATETIME, JSON_VALUE(@jc, '$.ThoiGian'), 126), @Muon INT = 0, @GioSai BIT = 0;
        DECLARE @b64C VARCHAR(MAX) = (SELECT Anh FROM OPENJSON(@jc) WITH (Anh VARCHAR(MAX) '$.Anh'));
        DECLARE @AnhC VARBINARY(MAX) = CAST(N'' AS XML).value('xs:base64Binary(sql:variable("@b64C"))', 'VARBINARY(MAX)');
        IF DATALENGTH(@AnhC) > 1500000 THROW 51337, N'Ảnh quá lớn.', 1;
        IF DATALENGTH(@AnhC) < 3000 SET @AnhC = NULL;
        -- 06/12: MẶC ĐỊNH BẮT BUỘC chụp ảnh khi tự chấm (dự án chưa cấu hình); quản lý tắt được từng dự án (CL_CHAMNHANH_BATANH, có lịch sử)
        IF @AnhC IS NULL AND dbo.fn_CL_CHAMNHANH_BatAnh(@Ns, @Da) = 1
            THROW 51339, N'Cần chụp ảnh tại chỗ làm việc khi chấm công vào / ra — bấm lại và chụp ảnh.', 1;
        -- gửi lại cùng ClientEventId (mạng chập chờn, hàng đợi gửi lại): trả kết quả cũ, không ghi lần 2
        IF @Cid IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE ClientEventId = @Cid)
        BEGIN
            SET @kqC = (SELECT TOP 1 1 AS Ok, l.LyDo AS ThongBao, l.Loai, CONVERT(VARCHAR(5), l.GioGhi, 108) AS Gio, l.KhoangCachM, l.CanhBao, CAST(l.HopLe AS INT) AS HopLe, 1 AS DaCo
                        FROM dbo.CL_CHAMNHANH_LOG l WHERE l.ClientEventId = @Cid FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            GOTO TrangThai;
        END
        IF @TgTB IS NULL SET @TgTB = GETDATE();
        ELSE IF @TgTB > DATEADD(MINUTE, 5, GETDATE()) SELECT @TgTB = GETDATE(), @GioSai = 1;            -- giờ máy chạy nhanh: dùng giờ máy chủ, gắn cờ
        ELSE IF @TgTB < DATEADD(HOUR, -48, GETDATE()) THROW 51326, N'Bản ghi chấm công quá cũ (hơn 48 giờ) — báo tổ trưởng chấm bù.', 1;
        SET @Muon = DATEDIFF(MINUTE, @TgTB, GETDATE());
        DECLARE @NgCham DATE = CAST(@TgTB AS DATE);
        -- giới hạn tần suất: thẻ / điện thoại < 5 giây / lần (bấm liên tục; bỏ qua lượt gửi muộn từ hàng đợi); tối đa 20 lần / ngày; IP tối đa 40 lần / 10 phút
        IF @TheId IS NOT NULL AND @Muon < 2 AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian > DATEADD(SECOND, -5, GETDATE()) AND (Loai IS NOT NULL OR KetQua = 'TUCHOI'))
            THROW 51303, N'Thao tác quá nhanh, chờ vài giây rồi thử lại.', 1;
        IF @TheId IS NOT NULL AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian >= CAST(@HomNay AS DATETIME)) >= 20
            THROW 51304, N'Đã thao tác quá nhiều lần hôm nay. Liên hệ tổ trưởng.', 1;
        IF @IP IS NOT NULL AND @Cach <> 'TK' AND (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_LOG WHERE IP = @IP AND CachCham IN ('QR', 'DIEM') AND ThoiGian > DATEADD(MINUTE, -10, GETDATE())) >= 40
            THROW 51305, N'Thiết bị này thao tác quá nhiều lần. Vui lòng thử lại sau.', 1;
        /* PHÂN LOẠI (không chặn): HỢP LỆ NGAY = trong bán kính + GPS đạt chuẩn (≤ 100 m) + gửi đúng lúc (≤ 10 phút) — 04/12: KHÔNG bắt chụp ảnh, chỉ cần toạ độ vị trí;
           còn lại GẮN CỜ CHỜ DUYỆT kèm lý do: ngoài bán kính, sai số GPS cao, không có vị trí, không có ảnh, đồng bộ muộn (mất sóng), giờ máy sai.
           Bán kính công trường do người quản lý chọn («Đặt vị trí dự án»); dự án chưa đặt vị trí thì không xét khoảng cách. */
        DECLARE @Kc INT = dbo.fn_CL_CHAMNHANH_KhoangCach(@VtLat, @VtLon, @Lat, @Lon), @Npv BIT = 0, @LyDoQ NVARCHAR(300) = NULL, @CanhBao NVARCHAR(300) = NULL;
        DECLARE @co TABLE (i INT IDENTITY, t NVARCHAR(120));
        IF @Lat IS NULL INSERT @co VALUES (N'không có vị trí GPS');
        ELSE IF @DoCX > 100 INSERT @co VALUES (N'sai số GPS ±' + CAST(@DoCX AS NVARCHAR(10)) + N' m');
        IF @Kc IS NOT NULL AND @Kc > @BanKinh + CASE WHEN ISNULL(@DoCX, 0) > 100 THEN 100 ELSE ISNULL(@DoCX, 0) END
            INSERT @co VALUES (N'ngoài bán kính: cách ' + FORMAT(@Kc, 'N0', 'vi-VN') + N' m (bán kính ' + CAST(@BanKinh AS NVARCHAR(10)) + N' m)');
        IF @Muon > 10 INSERT @co VALUES (N'đồng bộ muộn ' + CASE WHEN @Muon >= 120 THEN CAST(@Muon / 60 AS NVARCHAR(10)) + N' giờ' ELSE CAST(@Muon AS NVARCHAR(10)) + N' phút' END + N' (mất sóng)');
        IF @GioSai = 1 INSERT @co VALUES (N'giờ trên máy sai');
        IF EXISTS (SELECT 1 FROM @co) SELECT @Npv = CASE WHEN EXISTS (SELECT 1 FROM @co WHERE t LIKE N'ngoài bán kính%' OR t LIKE N'không có vị trí%' OR t LIKE N'sai số GPS%') THEN 1 ELSE 0 END,
                                             @CanhBao = LEFT(STUFF((SELECT N'; ' + t FROM @co ORDER BY i FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N''), 300);
        DECLARE @KqQr VARCHAR(10), @LD NVARCHAR(300), @LoaiRa VARCHAR(5), @GioRa DATETIME, @LogId BIGINT;
        DECLARE @CoAnhB BIT = CASE WHEN @AnhC IS NULL THEN 0 ELSE 1 END;
        DECLARE @TkCty UNIQUEIDENTIFIER = dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns), @CcId UNIQUEIDENTIFIER, @CcVao DATETIME, @CcRa DATETIME;
        IF @TkCty IS NOT NULL
        BEGIN   -- NHÂN VIÊN CÔNG TY: ghi bảng chấm công công ty CHAMCONG (quy tắc như «Chấm công tại hiện trường»: lượt đầu trong ngày = vào, các lượt sau = ra)
            DECLARE @UserCty VARCHAR(100) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @TkCty), @MaDaC NVARCHAR(100) = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @Da);
            DECLARE @CaCty UNIQUEIDENTIFIER = ISNULL((SELECT Id FROM dbo.DM_CALAMVIEC WHERE Id = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26'), @CaC);
            BEGIN TRAN;
            SELECT TOP 1 @CcId = Id, @CcVao = GioVao, @CcRa = GioRa FROM dbo.CHAMCONG WITH (UPDLOCK, HOLDLOCK)
            WHERE NhanVienId = @TkCty AND CAST(NgayThang AS DATE) = @NgCham AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
            SET @LoaiRa = CASE WHEN @CcId IS NULL OR @CcVao IS NULL THEN 'VAO' ELSE 'RA' END;
            IF @LoaiRa = 'RA' AND @TgTB < DATEADD(MINUTE, 1, ISNULL(@CcRa, @CcVao)) SET @LD = N'Vừa chấm lúc ' + CONVERT(VARCHAR(5), ISNULL(@CcRa, @CcVao), 108) + N', chờ 1 phút rồi thử lại.';
            ELSE
            BEGIN
                SELECT @GioRa = @TgTB, @KqQr = 'OK';
                IF @CcId IS NULL
                BEGIN
                    SET @CcId = NEWID();
                    INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted, IsChamCongTaiHienTruong)
                    VALUES (@CcId, @TkCty, @TgTB, @CaCty, @TgTB, @Lat, @Lon, LEFT(N'Quét mã dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N' · VÀO: ' + @CanhBao ELSE N'' END, 500),
                            GETDATE(), @UserCty, GETDATE(), @UserCty, 0, 1);
                END
                ELSE IF @LoaiRa = 'VAO'
                    UPDATE dbo.CHAMCONG SET GioVao = @TgTB, LAT = @Lat, LON = @Lon, IsChamCongTaiHienTruong = 1, NgaySua = GETDATE(), NguoiSua = @UserCty WHERE Id = @CcId;
                ELSE
                    UPDATE dbo.CHAMCONG SET GioRa = @TgTB, LAT_RA = @Lat, LON_RA = @Lon, IsChamCongTaiHienTruong = 1, NgaySua = GETDATE(), NguoiSua = @UserCty,
                           GhiChu = LEFT(ISNULL(GhiChu + N' · ', N'') + N'RA: mã dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N' ⚠ ' + @CanhBao ELSE N'' END, 500)
                    WHERE Id = @CcId;
                SET @LD = CASE WHEN @LoaiRa = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioRa, 108) + N' — đã ghi Chấm công công ty';
            END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DuAnId, TheId, Ngay, Loai, GioGhi, CaId, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech,
                                         ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao, ChamCongCtyId)
            VALUES (@Cach, ISNULL(@KqQr, 'TUCHOI'), @LD, @Ns, @Da, @TheId, @NgCham, CASE WHEN @KqQr = 'OK' THEN @LoaiRa END, @GioRa, @CaCty, @Nguoi, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, NULLIF(@ThietBiLech, 0),
                    CASE WHEN @KqQr = 'OK' THEN @Cid END, @TgTB, @CoAnhB, CASE WHEN @KqQr = 'OK' THEN CASE WHEN @CanhBao IS NULL THEN 1 ELSE 0 END END, @CanhBao, CASE WHEN @KqQr = 'OK' THEN @CcId END);
            SET @LogId = SCOPE_IDENTITY();
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, LogId, Data) VALUES ('CHAM', @Ns, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
            IF @KqQr = 'OK'
            BEGIN   -- 04/12: báo trưởng phòng / người quản lý trực tiếp (nhân viên công ty chấm ở hiện trường dự án bằng quét mã)
                DECLARE @TdQl NVARCHAR(300) = LEFT((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns) + N' chấm ' + CASE WHEN @LoaiRa = 'VAO' THEN N'VÀO' ELSE N'RA' END + N' ' + CONVERT(VARCHAR(5), @GioRa, 108)
                                                + N' tại hiện trường ' + ISNULL(@MaDaC, N''), 300);
                DECLARE @NdQl NVARCHAR(600) = LEFT(N'Quét mã chấm công dự án ' + ISNULL(@MaDaC, N'') + CASE WHEN @CanhBao IS NOT NULL THEN N'. ⚠ ' + @CanhBao ELSE N'' END + N'. Đã ghi Chấm công công ty.', 600);
                DECLARE @UrlQl NVARCHAR(400) = N'/ChamCongChinhLy?chamnhanh=1&tab=log&duAnId=' + LOWER(CAST(@Da AS VARCHAR(36)));
                DECLARE @MdQl VARCHAR(10) = CASE WHEN @CanhBao IS NOT NULL THEN 'bad' ELSE 'info' END;
                EXEC dbo.sp_CL_CHAMNHANH_BaoQuanLy @TkCty, @TdQl, @NdQl, @UrlQl, @Nguoi, @MdQl, @Da;   -- + người quản lý dự án
            END
        END
        ELSE IF @Ns IS NOT NULL
        BEGIN
            BEGIN TRAN;
            EXEC dbo.sp_CL_CHAMNHANH_Ghi @Ns, @Da, @NgCham, @CaC, 'TU', @Cach, @Nguoi, @TheId, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, @KqQr OUTPUT, @LD OUTPUT, @LoaiRa OUTPUT, @GioRa OUTPUT, @ThietBiLech,
                 @TgTB, @CanhBao, @Cid, @CoAnhB, @LogId OUTPUT;
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, NhanSuId, TheId, LogId, Data) VALUES ('CHAM', @Ns, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
        END
        ELSE
        BEGIN   -- người mới đăng ký (tạm duyệt): chỉ ghi đầu ngày «tạm tính», chưa vào bảng chấm công gốc
            BEGIN TRAN;
            DECLARE @NgD UNIQUEIDENTIFIER, @VaoD DATETIME, @RaD DATETIME;
            SELECT @NgD = Id, @VaoD = GioVao, @RaD = GioRa FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK, HOLDLOCK) WHERE DuAnId = @Da AND Ngay = @NgCham AND DangKyId = @Dk AND NhanSuId IS NULL;
            SET @LoaiRa = CASE WHEN @VaoD IS NULL THEN 'VAO' ELSE 'RA' END;
            IF EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE DangKyId = @Dk AND Ngay = @NgCham AND KetQua = 'OK' AND Loai IS NOT NULL AND ABS(DATEDIFF(SECOND, GioGhi, @TgTB)) < 60) SET @LD = N'Vừa chấm xong, chờ 1 phút rồi thử lại.';
            ELSE IF @RaD IS NOT NULL SET @LD = N'Đã ra ca lúc ' + CONVERT(VARCHAR(5), @RaD, 108) + N'.';
            ELSE IF @LoaiRa = 'RA' AND @TgTB < DATEADD(MINUTE, 5, @VaoD) SET @LD = N'Mới vào ca lúc ' + CONVERT(VARCHAR(5), @VaoD, 108) + N', chưa ra ca được.';
            ELSE
            BEGIN
                SET @GioRa = @TgTB; SET @KqQr = 'OK';
                IF @NgD IS NULL INSERT dbo.CL_CHAMNHANH_NGAY (DuAnId, DangKyId, Ngay, GioVao, TrangThai, Nguon, CanhBao) VALUES (@Da, @Dk, @NgCham, @GioRa, 2, @Cach, CASE WHEN @CanhBao IS NOT NULL THEN N'VAO: ' + @CanhBao END);
                ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET GioRa = CASE WHEN @LoaiRa = 'RA' THEN @GioRa ELSE GioRa END, GioVao = CASE WHEN @LoaiRa = 'VAO' THEN @GioRa ELSE GioVao END, NgaySua = GETDATE(),
                            CanhBao = CASE WHEN @CanhBao IS NULL THEN CanhBao ELSE LEFT(ISNULL(CanhBao + N' · ', N'') + @LoaiRa + N': ' + @CanhBao, 500) END WHERE Id = @NgD;
                IF @LoaiRa = 'RA'
                BEGIN
                    DECLARE @h FLOAT = dbo.fn_CL_CHAMNHANH_SoGio(@VaoD, @GioRa);
                    IF NOT EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgD AND ISNULL(TGian, 0) > 0 AND TuDong = 0)
                    BEGIN
                        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgD AND TuDong = 1;
                        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, TuDong)
                        VALUES (@NgD, (SELECT TOP 1 CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(NULL, @Da, @NgCham) ORDER BY Ma), CASE WHEN @h > 8 THEN 8 ELSE @h END, CASE WHEN @h > 8 THEN @h - 8 END, 1);
                    END
                END
                SET @LD = CASE WHEN @LoaiRa = 'VAO' THEN N'Vào ca ' ELSE N'Ra ca ' END + CONVERT(VARCHAR(5), @GioRa, 108) + N' (tạm tính – chờ tổ trưởng duyệt hồ sơ)';
            END
            INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, DangKyId, DuAnId, TheId, Ngay, Loai, GioGhi, NguoiCham, LAT, LON, DoChinhXacM, KhoangCachM, NgoaiPhamVi, IP, ThietBi, ThietBiLech,
                                         ClientEventId, ThoiGianThietBi, CoAnh, HopLe, CanhBao)
            VALUES (@Cach, ISNULL(@KqQr, 'TUCHOI'), @LD, @Dk, @Da, @TheId, @NgCham, @LoaiRa, @GioRa, @Nguoi, @Lat, @Lon, @DoCX, @Kc, @Npv, @IP, @TB, NULLIF(@ThietBiLech, 0),
                    CASE WHEN @KqQr = 'OK' THEN @Cid END, @TgTB, CASE WHEN @AnhC IS NULL THEN 0 ELSE 1 END, CASE WHEN @KqQr = 'OK' THEN 0 END, @CanhBao);
            SET @LogId = SCOPE_IDENTITY();
            IF @KqQr = 'OK' AND @AnhC IS NOT NULL INSERT dbo.CL_CHAMNHANH_ANH (Loai, DangKyId, TheId, LogId, Data) VALUES ('CHAM', @Dk, @TheId, @LogId, @AnhC);
            IF @TheId IS NOT NULL UPDATE dbo.CL_CHAMNHANH_THE SET LanDungCuoi = GETDATE(), SoLanDung = SoLanDung + 1 WHERE Id = @TheId;
            COMMIT;
            SET @LyDoQ = @LD;
        END
        IF @KqQr = 'OK' AND @TkCty IS NULL AND @Ns IS NOT NULL EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @NgCham, @Nguoi;   -- chi phí thời gian thực
        -- báo người quản lý chỉ khi lượt chấm BỊ GẮN CỜ (hoặc người mới): lượt hợp lệ ngay không làm phiền
        IF @KqQr = 'OK' AND (@CanhBao IS NOT NULL OR @Ns IS NULL)
        BEGIN
            DECLARE @TenTB NVARCHAR(200) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @Dk));
            DECLARE @SkC NVARCHAR(300) = LEFT(@TenTB + N' ' + LOWER(LEFT(@LyDoQ, 1)) + SUBSTRING(@LyDoQ, 2, 300) + N' — ' + CASE @Cach WHEN 'QR' THEN N'thẻ QR' WHEN 'DIEM' THEN N'điện thoại' ELSE N'tài khoản' END
                                     + CASE WHEN @CanhBao IS NOT NULL THEN N' ⚠ ' + @CanhBao ELSE N'' END, 300);
            EXEC dbo.sp_CL_CHAMNHANH_ThongBao @Da, @SkC, @Nguoi;
        END
        SET @kqC = (SELECT CASE WHEN @KqQr = 'OK' THEN 1 ELSE 0 END AS Ok, @LyDoQ AS ThongBao, @LoaiRa AS Loai, CONVERT(VARCHAR(5), @GioRa, 108) AS Gio, @Kc AS KhoangCachM,
                           CASE WHEN @KqQr = 'OK' THEN @CanhBao END AS CanhBao, @Npv AS NgoaiPhamVi, CASE WHEN @KqQr = 'OK' AND @CanhBao IS NULL AND @Ns IS NOT NULL THEN 1 ELSE 0 END AS HopLe,
                           @Muon AS MuonPhut FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF @KqQr IS NULL OR @KqQr <> 'OK' THROW 51306, @LyDoQ, 1;
    END

    IF @Mode = 'khai'   -- tự khai sản lượng / giờ theo việc — hôm nay hoặc hôm qua; thay toàn bộ dòng của ngày
    BEGIN
        DECLARE @NgK DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@jc, '$.Ngay')), @HomNay);
        IF dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns) IS NOT NULL THROW 51322, N'Nhân viên công ty chỉ chấm vào / ra (ghi Chấm công công ty), không khai khối lượng thời vụ.', 1;
        IF @NgK > @HomNay OR @NgK < DATEADD(DAY, -1, @HomNay) THROW 51320, N'Chỉ tự khai cho hôm nay hoặc hôm qua.', 1;
        IF @TheId IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_LOG WHERE TheId = @TheId AND ThoiGian > DATEADD(SECOND, -5, GETDATE()) AND (Loai IS NOT NULL OR KetQua = 'TUCHOI'))
            THROW 51303, N'Thao tác quá nhanh, chờ vài giây rồi thử lại.', 1;
        -- cùng các cột form Chấm công NS chỉnh lý: thường (TGian, NoiDung, KLuong) + OT (OT_TGian, OT_NoiDung, OT_KLuong); Loại = mã công việc; Thưởng thêm do quản lý nhập
        DECLARE @dong TABLE (CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, GhiChu NVARCHAR(300), OT_NoiDung NVARCHAR(300));
        INSERT @dong
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, CongViecId), TRY_CONVERT(FLOAT, TGian), TRY_CONVERT(FLOAT, OT_TGian), TRY_CONVERT(FLOAT, KLuong), TRY_CONVERT(FLOAT, OT_KLuong),
               LEFT(NULLIF(LTRIM(RTRIM(COALESCE(NoiDung, GhiChu))), N''), 300), LEFT(NULLIF(LTRIM(RTRIM(OT_NoiDung)), N''), 300)
        FROM OPENJSON(@jc, '$.Dong') WITH (CongViecId NVARCHAR(50), TGian NVARCHAR(30), OT_TGian NVARCHAR(30), KLuong NVARCHAR(30), OT_KLuong NVARCHAR(30), GhiChu NVARCHAR(400), NoiDung NVARCHAR(400), OT_NoiDung NVARCHAR(400));
        DELETE @dong WHERE TGian IS NULL AND OT_TGian IS NULL AND KLuong IS NULL AND OT_KLuong IS NULL;
        IF EXISTS (SELECT 1 FROM @dong WHERE TGian < 0 OR TGian > 12 OR OT_TGian < 0 OR OT_TGian > 12 OR KLuong < 0 OR KLuong > 1000000 OR OT_KLuong < 0 OR OT_KLuong > 1000000)
            THROW 51321, N'Số giờ (0–12) hoặc sản lượng không hợp lệ.', 1;
        IF (SELECT ISNULL(SUM(ISNULL(TGian, 0) + ISNULL(OT_TGian, 0)), 0) FROM @dong) > 16 THROW 51322, N'Tổng giờ trong ngày vượt 16 giờ.', 1;
        IF EXISTS (SELECT 1 FROM @dong d WHERE d.CongViecId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE c.Id = d.CongViecId AND ISNULL(c.IsDeleted, 0) = 0))
            THROW 51323, N'Công việc không hợp lệ.', 1;
        -- 07/12/2026 (luồng người quản lý chấm công, mục 1): chỉ người ĐÃ được duyệt vào dự án VÀ được gắn đầu việc mới tự khai sản lượng;
        --   việc ngoài danh sách được giao chỉ gửi dạng ĐỀ XUẤT phát sinh (bắt buộc lý do) — người quản lý rà soát, nhận / không nhận.
        IF EXISTS (SELECT 1 FROM @dong)
        BEGIN
            IF @Ns IS NULL THROW 51329, N'Bạn chưa được duyệt vào dự án — chờ người quản lý duyệt đăng ký và giao việc rồi mới khai sản lượng.', 1;
            DECLARE @GiaoK TABLE (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
            INSERT @GiaoK SELECT CongViecId FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @NgK) WHERE DaGan = 1;
            IF NOT EXISTS (SELECT 1 FROM @GiaoK) THROW 51329, N'Bạn chưa được giao đầu việc nào trong dự án — liên hệ người quản lý phân công việc trước khi khai sản lượng.', 1;
            IF EXISTS (SELECT 1 FROM @dong d WHERE d.GhiChu IS NULL AND (d.CongViecId IS NULL OR d.CongViecId NOT IN (SELECT CongViecId FROM @GiaoK)))
                THROW 51329, N'Việc ngoài danh sách được giao chỉ gửi dạng đề xuất phát sinh — ghi rõ lý do phát sinh.', 1;
        END
        -- 05/12/2026: CHỨNG TỪ kèm tự khai (mua sắm, thuê mướn, phí…): $.ChungTu [{CongViecId, Ten, Loai, Data = base64}], $.ChungTuXoa [Id tệp đã gửi]
        --             lưu KT_DINHKEM RefType 'CNTK', RefId = CL_CHAMNHANH_NGAY.Id, GhiChu = CongViecId; duyệt → chép sang dòng chấm công ('CCCV')
        DECLARE @ctK TABLE (CongViecId UNIQUEIDENTIFIER, Ten NVARCHAR(255), Loai NVARCHAR(100), Data VARBINARY(MAX));
        INSERT @ctK
        SELECT TRY_CONVERT(UNIQUEIDENTIFIER, o.CongViecId), LEFT(ISNULL(NULLIF(LTRIM(RTRIM(o.Ten)), N''), N'chung-tu.jpg'), 255), LEFT(LOWER(ISNULL(o.Loai, N'')), 100),
               CAST(N'' AS XML).value('xs:base64Binary(sql:column("o.Data"))', 'VARBINARY(MAX)')
        FROM OPENJSON(@jc, '$.ChungTu') WITH (CongViecId NVARCHAR(50), Ten NVARCHAR(400), Loai NVARCHAR(200), Data VARCHAR(MAX)) o;
        DELETE @ctK WHERE Data IS NULL OR DATALENGTH(Data) = 0;
        IF (SELECT COUNT(*) FROM @ctK) > 10 THROW 51327, N'Tối đa 10 tệp chứng từ mỗi lần gửi.', 1;
        IF EXISTS (SELECT 1 FROM @ctK WHERE DATALENGTH(Data) > 6291456 OR (Loai NOT LIKE N'image/%' AND Loai <> N'application/pdf'))
            THROW 51327, N'Chứng từ chỉ nhận ảnh hoặc PDF, mỗi tệp tối đa 6 MB.', 1;
        IF EXISTS (SELECT 1 FROM @ctK c WHERE c.CongViecId IS NULL OR NOT EXISTS (SELECT 1 FROM @dong d WHERE d.CongViecId = c.CongViecId))
            THROW 51327, N'Chứng từ phải gắn với một việc có số liệu trong khai báo.', 1;
        BEGIN TRAN;
        DECLARE @NgK2 UNIQUEIDENTIFIER, @TtK TINYINT;
        SELECT @NgK2 = Id, @TtK = TrangThai FROM dbo.CL_CHAMNHANH_NGAY WITH (UPDLOCK, HOLDLOCK)
        WHERE DuAnId = @Da AND Ngay = @NgK AND ((NhanSuId = @Ns AND DangKyId IS NULL) OR (@Ns IS NULL AND NhanSuId IS NULL AND DangKyId = @Dk));
        IF @TtK = 1 BEGIN ROLLBACK; THROW 51324, N'Ngày này đã được duyệt — muốn sửa hãy báo tổ trưởng.', 1; END
        IF @TtK = 9 BEGIN ROLLBACK; THROW 51325, N'Ngày này đã bị từ chối.', 1; END
        IF @NgK2 IS NULL
        BEGIN
            SET @NgK2 = NEWID();
            INSERT dbo.CL_CHAMNHANH_NGAY (Id, DuAnId, NhanSuId, DangKyId, Ngay, TrangThai, Nguon) VALUES (@NgK2, @Da, @Ns, CASE WHEN @Ns IS NULL THEN @Dk END, @NgK, @TtMoi, @Cach);
        END
        ELSE UPDATE dbo.CL_CHAMNHANH_NGAY SET NgaySua = GETDATE() WHERE Id = @NgK2;
        DELETE dbo.CL_CHAMNHANH_TUKHAI WHERE NgayId = @NgK2 AND (TuDong = 0 OR EXISTS (SELECT 1 FROM @dong WHERE ISNULL(TGian, 0) > 0));
        INSERT dbo.CL_CHAMNHANH_TUKHAI (NgayId, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung) SELECT @NgK2, CongViecId, TGian, OT_TGian, KLuong, OT_KLuong, GhiChu, OT_NoiDung FROM @dong;
        -- 05/12/2026: chứng từ tự khai — xoá tệp đã gửi (chỉ của ngày này), thêm tệp mới, chặn khi việc «Chứng từ: Bắt buộc» chưa có tệp
        UPDATE k SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = LEFT(ISNULL(@Nguoi, N'tukhai'), 256)
        FROM dbo.KT_DINHKEM k JOIN OPENJSON(@jc, '$.ChungTuXoa') x ON TRY_CONVERT(UNIQUEIDENTIFIER, x.value) = k.Id
        WHERE k.RefType = 'CNTK' AND k.RefId = @NgK2 AND ISNULL(k.IsDeleted, 0) = 0;
        INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
        SELECT NEWID(), 'CNTK', @NgK2, Ten, Loai, DATALENGTH(Data), Data, CAST(CongViecId AS VARCHAR(36)), GETDATE(), LEFT(ISNULL(@Nguoi, N'tukhai'), 256), 0 FROM @ctK;
        DECLARE @ThieuCtK NVARCHAR(1000) = (SELECT STRING_AGG(N'«' + c.TenGoi + N'»', N', ') FROM @dong d
                                             JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = d.CongViecId AND q.ChungTu = 2 JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                                             WHERE NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM k WHERE k.RefType = 'CNTK' AND k.RefId = @NgK2 AND k.GhiChu = CAST(d.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0));
        IF @ThieuCtK IS NOT NULL
        BEGIN
            ROLLBACK;
            SET @ThieuCtK = N'Chưa đính kèm chứng từ cho khoản bắt buộc: ' + @ThieuCtK + N'. Bấm «📎 Chứng từ» ở dòng đó để chụp / chọn hoá đơn rồi gửi lại.';
            THROW 51328, @ThieuCtK, 1;
        END
        INSERT dbo.CL_CHAMNHANH_LOG (CachCham, KetQua, LyDo, NhanSuId, DangKyId, DuAnId, TheId, Ngay, NguoiCham, IP, ThietBi)
        VALUES (@Cach, 'OK', N'Tự khai ' + CAST((SELECT COUNT(*) FROM @dong) AS NVARCHAR(5)) + N' dòng việc', @Ns, @Dk, @Da, @TheId, @NgK, @Nguoi, @IP, @TB);
        COMMIT;
        DECLARE @SkK NVARCHAR(300) = COALESCE((SELECT HoTen FROM dbo.THONGTINNHANSU WHERE Id = @Ns), (SELECT HoTen FROM dbo.CL_CHAMNHANH_DANGKY WHERE Id = @Dk))
                                   + N' tự khai ' + CAST((SELECT COUNT(*) FROM @dong) AS NVARCHAR(5)) + N' việc'
                                   + ISNULL(N', sản lượng ' + FORMAT((SELECT SUM(KLuong) FROM @dong), 'N0', 'vi-VN'), N'') + N' ngày ' + CONVERT(VARCHAR(5), @NgK, 103);
        -- 06/12/2026: có việc PHÁT SINH ngoài dự kiến → ghi rõ trong thông báo người quản lý (sp_CL_CHAMNHANH_ThongBao sẵn có)
        DECLARE @PsK NVARCHAR(400) = (SELECT STRING_AGG(N'«' + ISNULL(c.TenGoi, N'?') + N'»', N', ') FROM @dong d LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = d.CongViecId
                                      CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(@Ns, @Da, @NgK, d.CongViecId, 0) ps WHERE ps.PhatSinh = 1);
        IF @PsK IS NOT NULL SET @SkK = LEFT(@SkK + N' — ĐỀ XUẤT việc phát sinh: ' + @PsK, 300);
        EXEC dbo.sp_CL_CHAMNHANH_ThongBao @Da, @SkK, @Nguoi;
        EXEC dbo.sp_CL_CHAMNHANH_DongBoGan @Da, @NgK, @Nguoi;   -- chi phí tạm tính (chờ duyệt) cập nhật ngay
        SET @kqC = (SELECT 1 AS Ok, N'Đã gửi — chờ tổ trưởng kiểm tra.' AS ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    END

    TrangThai:
    /* ----- trạng thái: hôm nay, việc được khai, 31 ngày gần nhất (đã duyệt / chờ kiểm tra / tạm tính / từ chối) ----- */
    DECLARE @Vao DATETIME, @Ra DATETIME, @cccdQ NVARCHAR(512) = (SELECT NULLIF(LTRIM(RTRIM(CCCD)), N'') FROM dbo.THONGTINNHANSU WHERE Id = @Ns);
    DECLARE @TkTT UNIQUEIDENTIFIER = dbo.fn_CL_CHAMNHANH_TkCongTy(@Ns);
    IF @TkTT IS NOT NULL
        SELECT TOP 1 @Vao = GioVao, @Ra = GioRa FROM dbo.CHAMCONG WHERE NhanVienId = @TkTT AND CAST(NgayThang AS DATE) = @HomNay AND ISNULL(IsDeleted, 0) = 0 ORDER BY NgayTao;
    ELSE IF @Ns IS NOT NULL
        SELECT TOP 1 @Vao = GioVao, @Ra = GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG
        WHERE ISNULL(IsDeleted, 0) = 0 AND CAST(Ngay AS DATE) = @HomNay AND (NhanSuId = @Ns OR (NhanSuId IS NULL AND @cccdQ IS NOT NULL AND CCCD = @cccdQ))
        ORDER BY CASE WHEN NhanSuId = @Ns THEN 0 ELSE 1 END, NgayTao;
    ELSE SELECT @Vao = GioVao, @Ra = GioRa FROM dbo.CL_CHAMNHANH_NGAY WHERE DuAnId = @Da AND Ngay = @HomNay AND DangKyId = @Dk AND NhanSuId IS NULL;
    DECLARE @Ngay31 TABLE (Ngay DATE PRIMARY KEY);
    INSERT @Ngay31 SELECT DATEADD(DAY, -v.number, @HomNay) FROM master.dbo.spt_values v WHERE v.type = 'P' AND v.number BETWEEN 0 AND 92;   -- 06/12/2026: lịch sử 3 tháng (cũ 31 ngày)
    SELECT (SELECT COALESCE(t.HoTen, k.HoTen) AS HoTen, t.MaNhanSu AS MaNV, d.TenDuAn, d.MaDuAn, CASE WHEN @Ns IS NULL THEN 1 ELSE 0 END AS TamDuyet,
                   CASE WHEN @Ns IS NULL AND k.TrangThai = 0 THEN k.MaXacNhan END AS MaXacNhan,
                   CASE WHEN @Ns IS NULL THEN k.TrangThai END AS DangKyTT, CASE WHEN @Ns IS NULL AND k.TrangThai = 3 THEN k.LyDo END AS DangKyLyDo,
                   CASE WHEN @Ns IS NULL THEN k.SDT END AS DangKySDT, CASE WHEN @Ns IS NULL THEN k.CCCD END AS DangKyCCCD, CASE WHEN @Ns IS NULL THEN CAST(k.ToTruongId AS VARCHAR(36)) END AS DangKyToTruong,
                   JSON_QUERY(CASE WHEN @Ns IS NULL THEN ISNULL((SELECT u.Id, MAX(u.HoTen) AS HoTen, MAX(u.VaiTro) AS VaiTro FROM (
                        SELECT CAST(t2.Id AS VARCHAR(36)) AS Id, t2.HoTen, nl.VaiTro FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@Da, @HomNay) nl JOIN dbo.THONGTINNHANSU t2 ON t2.Id = nl.NhanSuId
                        WHERE nl.VaiTro LIKE N'%trưởng%' OR nl.VaiTro LIKE N'%chỉ huy%' OR nl.VaiTro LIKE N'%quản lý%' OR nl.VaiTro LIKE N'%CHT%' OR nl.VaiTro LIKE N'%giám sát%'
                        UNION SELECT CAST(t2.Id AS VARCHAR(36)), t2.HoTen, N'Quản lý dự án' FROM dbo.DUAN_QUANLYDUAN dd JOIN dbo.TAIKHOAN a ON a.Id = dd.NguoiChuTriId JOIN dbo.THONGTINNHANSU t2 ON t2.Id = a.NhanSuId WHERE dd.Id = @Da
                        ) u GROUP BY u.Id ORDER BY MAX(u.HoTen) FOR JSON PATH), N'[]') END) AS ToTruong,
                   JSON_QUERY((SELECT c.TenCa, CONVERT(VARCHAR(5), c.ThoiGianBatDau, 108) AS BatDau, CONVERT(VARCHAR(5), c.ThoiGianKetThuc, 108) AS KetThuc FROM dbo.DM_CALAMVIEC c WHERE c.Id = @CaC FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS [Ca],
                   CONVERT(VARCHAR(10), @HomNay, 23) AS Ngay, CONVERT(VARCHAR(5), @Vao, 108) AS GioVao, CONVERT(VARCHAR(5), @Ra, 108) AS GioRa,
                   CASE WHEN @TkTT IS NOT NULL THEN CASE WHEN @Vao IS NULL THEN 'VAO' ELSE 'RA' END   -- công ty: các lượt sau đều là ra (cập nhật giờ ra)
                        WHEN @Vao IS NULL THEN 'VAO' WHEN @Ra IS NULL THEN 'RA' ELSE 'XONG' END AS TiepTheo,
                   CASE WHEN @TkTT IS NOT NULL THEN 1 ELSE 0 END AS CongTy, dbo.fn_CL_CHAMNHANH_BatAnh(@Ns, @Da) AS BatAnh,
                   JSON_QUERY(CASE WHEN @TkTT IS NOT NULL THEN ISNULL((SELECT CONVERT(VARCHAR(10), CAST(c.NgayThang AS DATE), 23) AS Ngay, CONVERT(VARCHAR(5), MIN(c.GioVao), 108) AS GioVao, CONVERT(VARCHAR(5), MAX(c.GioRa), 108) AS GioRa
                        FROM dbo.CHAMCONG c WHERE c.NhanVienId = @TkTT AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayThang >= DATEADD(DAY, -30, @HomNay)
                        GROUP BY CAST(c.NgayThang AS DATE) ORDER BY CAST(c.NgayThang AS DATE) DESC FOR JSON PATH), N'[]') END) AS CongTyNgay,
                   CASE WHEN @VtLat IS NOT NULL THEN 1 ELSE 0 END AS CoViTri, @BanKinh AS BanKinhM,
                   JSON_QUERY(ISNULL((SELECT CAST(cv.CongViecId AS VARCHAR(36)) AS Id, cv.TenGoi, cv.Ma, cv.LoaiChamCongId AS Loai, cv.DinhMuc AS DonViTinh, cv.DonVi AS DinhMucKL, cv.DonVi_GioCong AS GioCong, cv.DaGan, cv.DaGanDuAn, ISNULL(qdK.ChungTu, 0) AS ChungTu
                                      FROM dbo.fn_CL_CHAMNHANH_CongViec(@Ns, @Da, @HomNay) cv LEFT JOIN dbo.DM_CONGVIEC_QUYDOI qdK ON qdK.CongViecId = cv.CongViecId WHERE @TkTT IS NULL ORDER BY cv.DaGan DESC, cv.DaGanDuAn DESC, cv.TenGoi FOR JSON PATH), N'[]')) AS CongViec,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), n.Ngay, 23) AS Ngay, CONVERT(VARCHAR(5), n.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), n.GioRa, 108) AS GioRa,
                                             n.TrangThai, n.LyDo,
                                             /* 06/12/2026: kết quả xác nhận / duyệt theo thời gian — ai, khi nào */
                                             ISNULL(NULLIF(LEFT(n.NguoiKiemTraTT, CHARINDEX(N' · ', n.NguoiKiemTraTT + N' · ') - 1), N''), dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiKiemTra)) AS NguoiKiemTra, CONVERT(VARCHAR(16), n.NgayKiemTra, 120) AS NgayKiemTra,
                                             ISNULL(NULLIF(LEFT(n.NguoiDuyetTT, CHARINDEX(N' · ', n.NguoiDuyetTT + N' · ') - 1), N''), dbo.fn_CL_CHAMNHANH_TenNguoi(n.NguoiDuyet)) AS NguoiDuyet, CONVERT(VARCHAR(16), n.NgayDuyet, 120) AS NgayDuyet,
                                             JSON_QUERY(ISNULL((SELECT CAST(x.CongViecId AS VARCHAR(36)) AS CongViecId, cv.TenGoi, x.TGian, x.OT_TGian, x.KLuong, x.OT_KLuong, x.GhiChu AS NoiDung, x.OT_NoiDung, x.TuDong, ps.PhatSinh,   -- 06/12/2026: việc phát sinh ngoài dự kiến
                                                                       JSON_QUERY(ISNULL((SELECT CAST(k.Id AS VARCHAR(36)) AS Id, k.TenFile AS Ten, k.KichThuoc FROM dbo.KT_DINHKEM k
                                                                                          WHERE k.RefType = 'CNTK' AND k.RefId = n.Id AND k.GhiChu = CAST(x.CongViecId AS VARCHAR(36)) AND ISNULL(k.IsDeleted, 0) = 0 ORDER BY k.NgayTao FOR JSON PATH), N'[]')) AS ChungTu
                                                                FROM dbo.CL_CHAMNHANH_TUKHAI x LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = x.CongViecId CROSS APPLY dbo.fn_CL_CHAMNHANH_PhatSinh(n.NhanSuId, n.DuAnId, n.Ngay, x.CongViecId, x.TuDong) ps WHERE x.NgayId = n.Id FOR JSON PATH), N'[]')) AS Dong
                                      FROM dbo.CL_CHAMNHANH_NGAY n
                                      WHERE n.DuAnId = @Da AND n.Ngay >= DATEADD(DAY, -92, @HomNay)   /* 06/12/2026: 31 → 93 ngày */ AND ((n.NhanSuId = @Ns AND n.DangKyId IS NULL) OR (@Ns IS NULL AND n.NhanSuId IS NULL AND n.DangKyId = @Dk))
                                      ORDER BY n.Ngay DESC FOR JSON PATH), N'[]')) AS TuKhai,
                   JSON_QUERY(ISNULL((SELECT CONVERT(VARCHAR(10), g.Ngay, 23) AS Ngay, dl.GioVao, dl.GioRa, cg.TGian, cg.OT_TGian, cg.KLuong, cg.ThanhTien, RTRIM(dd.TrangThai) AS DiemDanh,
                                             /* 06/12/2026: sản lượng đã duyệt theo từng việc (bảng công) */
                                             JSON_QUERY(ISNULL((SELECT cv2.TenGoi, SUM(v.TGian) AS TGian, SUM(v.OT_TGian) AS OT_TGian, SUM(v.KLuong) AS KLuong, SUM(v.OT_KLuong) AS OT_KLuong, SUM(v.ThanhTien) AS ThanhTien
                                                                FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                                LEFT JOIN dbo.DM_CONGVIEC cv2 ON cv2.Id = v.CongViecId
                                                                WHERE cg.SoDong > 0 AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay
                                                                  AND (v.TGian IS NOT NULL OR v.OT_TGian IS NOT NULL OR v.KLuong IS NOT NULL OR v.OT_KLuong IS NOT NULL OR ISNULL(v.ThanhTien, 0) <> 0)
                                                                GROUP BY cv2.TenGoi ORDER BY cv2.TenGoi FOR JSON PATH), N'[]')) AS Viec
                                      FROM @Ngay31 g
                                      OUTER APPLY (SELECT TOP 1 CONVERT(VARCHAR(5), c.GioVao, 108) AS GioVao, CONVERT(VARCHAR(5), c.GioRa, 108) AS GioRa FROM dbo.CHINHLY_DULIEUCHAMCONG c
                                                   WHERE @Ns IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.Ngay AS DATE) = g.Ngay AND (c.NhanSuId = @Ns OR (c.NhanSuId IS NULL AND @cccdQ IS NOT NULL AND c.CCCD = @cccdQ))) dl
                                      OUTER APPLY (SELECT SUM(v.TGian) AS TGian, SUM(v.OT_TGian) AS OT_TGian, SUM(v.KLuong) AS KLuong, SUM(v.ThanhTien) AS ThanhTien, COUNT(*) AS SoDong
                                                   FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                                                   WHERE @Ns IS NOT NULL AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0 AND CAST(c.NgayChamCong AS DATE) = g.Ngay) cg
                                      LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @Da AND dd.Ngay = g.Ngay AND dd.NhanSuId = @Ns
                                      WHERE dl.GioVao IS NOT NULL OR dl.GioRa IS NOT NULL OR cg.SoDong > 0 OR dd.TrangThai IS NOT NULL
                                      ORDER BY g.Ngay DESC FOR JSON PATH), N'[]')) AS DaDuyet,
                   /* 06/12/2026 (GĐ2): thẻ «Tạm tính / Đã nhận» trên trang QR — cùng nguồn bảng lương chỉnh lý:
                      ThangNay = Σ thành tiền bảng công (CHAMCONGNHANSUCHINHLY_CONGVIEC) tháng này ở dự án này (đã duyệt, chưa chi);
                      ChoDuyet = số ngày tự chấm / tự khai chờ kiểm tra; DaNhan = Σ thực nhận đã chi trả (HR_THOIVU_CHITRA) của người này */
                   JSON_QUERY((SELECT MONTH(@HomNay) AS Thang,
                          (SELECT SUM(v.ThanhTien) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                            WHERE @Ns IS NOT NULL AND c.NhanSuId = @Ns AND c.DuAnId = @Da AND ISNULL(c.IsDeleted, 0) = 0
                              AND c.NgayChamCong >= DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1) AND c.NgayChamCong < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@HomNay), MONTH(@HomNay), 1))) AS ThangNay,
                          (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY n WHERE n.DuAnId = @Da AND n.TrangThai IN (0, 2)
                              AND ((n.NhanSuId = @Ns AND n.DangKyId IS NULL) OR (@Ns IS NULL AND n.NhanSuId IS NULL AND n.DangKyId = @Dk))) AS ChoDuyet,
                          (SELECT SUM(ISNULL(x.ThucNhan, x.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA x WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND ISNULL(x.IsDeleted, 0) = 0) AS DaNhan,
                          (SELECT SUM(ISNULL(x.ThucNhan, x.ThanhTien)) FROM dbo.HR_THOIVU_CHITRA x WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND x.DuAnId = @Da AND ISNULL(x.IsDeleted, 0) = 0) AS DaNhanDuAn,
                          (SELECT TOP 1 RIGHT('0' + CAST(x.Thang AS VARCHAR(2)), 2) + '/' + CAST(x.Nam AS VARCHAR(4)) FROM dbo.HR_THOIVU_CHITRA x
                            WHERE @Ns IS NOT NULL AND x.NhanSuId = @Ns AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.Nam DESC, x.Thang DESC) AS KyCuoi
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) AS Tien,
                   JSON_QUERY(@kqC) AS KetQua, JSON_QUERY(@Them) AS Them
            FROM (SELECT 1 x) z
            LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = @Ns
            LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = @Dk
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = @Da
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END

GO

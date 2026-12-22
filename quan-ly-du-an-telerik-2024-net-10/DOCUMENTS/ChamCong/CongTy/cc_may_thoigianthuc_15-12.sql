/* cc_may_thoigianthuc_15-12.sql — MÁY CHẤM CÔNG THEO THỜI GIAN THỰC, KHÔNG MẤT LƯỢT (15/12/2026, MAYTT-1512)
   Chủ dự án: «viết lại hàm lấy theo thời gian thực và quản lý để thấy được dữ liệu điểm danh qua máy chấm công kịp thời»; «test và fix các lỗi»; «nâng cấp chức năng này».
   Thay / thêm (không đụng CSDL ZKBIOTIME, không đổi dữ liệu chấm công cũ):
     CC_MAY_KETNOI               (bảng mới) trạng thái đường nhận: DOC = BE đọc thẳng CSDL BioTime, API = máy đẩy qua api/LienThongMayChamCong.
     sp_CC_May_GhiLuot           lưu lượt gốc trước, ghép sau; giữ giờ điện thoại / giờ sửa tay; tháng khoá chỉ lưu đối chiếu.
     sp_CC_May_NhanLo            nhận nhiều lượt một lần (JSON), trả kết quả từng nhóm; dùng chung cho API và BE đọc.
     sp_CC_May_ThuLai            ghép lại lượt lỗi / dở dang.
     sp_CC_May_KetNoi_Ghi        ghi trạng thái đọc + mốc IdCuoi (chỉ tiến).
     sp_CC_May_TrangThai         JSON trạng thái cho màn «Hôm nay».
     sp_CC_May_NhacImLang        chuông khi ngày làm việc mà máy không gửi lượt nào (≤ 1 lần / ngày; tắt CC_NHAC_TUDONG.BatMayImLang = false).
     sp_CC_May_DongBoZK          (job 30 phút cũ) không còn bỏ qua lượt lỗi; nhường khi BE đọc mỗi 10 giây đang chạy.
     sp_LienThongMayChamCong_CheckInOut  thêm @iSerial (mặc định NULL — BE cũ gọi như trước).
     sp_CC_CongTy_TheoDoi        vá tại chỗ: lệnh ctytd-may-tt / ctytd-may-dongbo, nguồn giờ vào / ra (MAY / DD), lượt máy trong ngày.
   Chạy lại được nhiều lần. DEV: 15/12/2026. PROD: 15/12/2026 (chủ dự án «Chạy PROD», md5 9/9 khớp).
   Phục hồi: chạy _saoluu_cc_may_truoc_15-12.sql (định nghĩa cũ của 4 thủ tục; bảng CC_MAY_KETNOI để lại không ảnh hưởng). */
SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.CC_MAY_KETNOI') IS NULL
CREATE TABLE dbo.CC_MAY_KETNOI (
    Nguon       VARCHAR(10) NOT NULL CONSTRAINT PK_CC_MAY_KETNOI PRIMARY KEY,   -- DOC / API
    TenNguon    NVARCHAR(200) NULL,
    LanCuoi     DATETIME NULL,      -- lần thử gần nhất
    ThanhCong   DATETIME NULL,      -- lần được gần nhất
    Loi         NVARCHAR(500) NULL, -- lỗi đang còn (NULL = đang tốt)
    LoiTu       DATETIME NULL,
    LuotCuoi    DATETIME NULL,      -- giờ quẹt của lượt mới nhất đường này nhận được
    NhanCuoi    DATETIME NULL,      -- lúc SmartBee nhận lượt đó
    YeuCau      DATETIME NULL       -- quản lý bấm «Đồng bộ ngay»
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CC_MAY_LUOTCHAM') AND name = 'IX_CC_MAY_LUOTCHAM_NguoiGio')
    CREATE INDEX IX_CC_MAY_LUOTCHAM_NguoiGio ON dbo.CC_MAY_LUOTCHAM (TaiKhoanId, ThoiGian);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.CC_MAY_LUOTCHAM') AND name = 'IX_CC_MAY_LUOTCHAM_ThoiGian')
    CREATE INDEX IX_CC_MAY_LUOTCHAM_ThoiGian ON dbo.CC_MAY_LUOTCHAM (ThoiGian) INCLUDE (TaiKhoanId, MaMay, NgayNhan, TrangThai);
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_GhiLuot
    @MaMay       NVARCHAR(50) = NULL,
    @ThoiGian    DATETIME = NULL,
    @Serial      NVARCHAR(100) = NULL,
    @Nguon       VARCHAR(10) = 'MAY',
    @LuotId      BIGINT = NULL,              -- áp dụng lại một lượt đã lưu (sau khi gán mã / lượt ghép lỗi)
    @CaLamViecId UNIQUEIDENTIFIER = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26',
    @oKetQua     VARCHAR(10) = NULL OUTPUT    -- GHI / TRUNG / CHUAGAN / KHOA / LOI
AS
BEGIN
    /* MAYTT-1512 (15/12/2026) — một lượt chấm của máy chấm công. Không trả tập kết quả. Bản trước: 10/12 Đợt 4 + 11/12 ràng buộc mã.
       1. LƯU LƯỢT GỐC trong giao dịch riêng (MaMay + ThoiGian trùng → bỏ). Ghép vào bảng công lỗi → lượt gốc VẪN CÒN (TrangThai LOI), sp_CC_May_ThuLai ghép lại.
       2. Tìm người: mã theo thời gian / gán tay → MaNV → mã nhân sự → UserName. Không thấy → CHUAGAN + chuông.
       3. Tháng đã chốt chi trả hoặc quá hạn xác nhận bảng công → KHOA: chỉ lưu để đối chiếu, không đổi giờ.
       4. Một dòng CHAMCONG / người / ngày, xét RIÊNG giờ vào và giờ ra: máy chỉ điền ô trống hoặc thay giờ vốn cũng của máy (vào = sớm nhất, ra = muộn nhất).
          Giờ chấm bằng điện thoại, giờ bổ sung công, giờ quản lý đã sửa tay: GIỮ NGUYÊN.
          Ngoại lệ: giờ ra điện thoại bấm TRƯỚC giờ hết ca mà sau đó máy còn ghi lượt (người đó chưa về) → giờ ra = lượt máy. */
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @MaMay = LTRIM(RTRIM(ISNULL(@MaMay, N'')));
    DECLARE @TranNgoai INT = @@TRANCOUNT;
    IF @LuotId IS NULL
    BEGIN
        IF @MaMay = N'' OR @ThoiGian IS NULL BEGIN SET @oKetQua = 'LOI'; RETURN; END
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM WITH (UPDLOCK, HOLDLOCK) WHERE MaMay = @MaMay AND ThoiGian = @ThoiGian) BEGIN SET @oKetQua = 'TRUNG'; COMMIT; RETURN; END
        INSERT dbo.CC_MAY_LUOTCHAM (MaMay, ThoiGian, Serial, Nguon) VALUES (@MaMay, @ThoiGian, NULLIF(@Serial, N''), ISNULL(@Nguon, 'MAY'));
        SET @LuotId = SCOPE_IDENTITY();
        COMMIT;   -- lượt gốc đã an toàn; phần ghép phía dưới lỗi cũng không mất
    END
    ELSE SELECT @MaMay = MaMay, @ThoiGian = ThoiGian FROM dbo.CC_MAY_LUOTCHAM WHERE Id = @LuotId;
    IF @ThoiGian IS NULL BEGIN SET @oKetQua = 'LOI'; RETURN; END

  BEGIN TRY
    BEGIN TRAN;
    DECLARE @Tk UNIQUEIDENTIFIER, @Un NVARCHAR(256);
    -- 11/12/2026 ràng buộc mã: người giữ mã máy TẠI THỜI ĐIỂM lượt chấm (CC_MAY_MA_HIEULUC, trigger tự ghi từ CC_MAY_MA)
    SELECT TOP 1 @Tk = t.Id, @Un = t.UserName FROM dbo.CC_MAY_MA_HIEULUC h JOIN dbo.TAIKHOAN t ON t.Id = h.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0
    WHERE h.MaMay = @MaMay AND h.HuyLuc IS NULL AND h.TuLuc <= @ThoiGian AND (h.DenLuc IS NULL OR @ThoiGian < h.DenLuc) ORDER BY h.TuLuc DESC;
    IF @Tk IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_MA_HIEULUC h WHERE h.MaMay = @MaMay AND h.HuyLuc IS NULL)
    SELECT TOP 1 @Tk = t.Id, @Un = t.UserName FROM dbo.CC_MAY_MA m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0 WHERE m.MaMay = @MaMay;
    IF @Tk IS NULL SELECT TOP 1 @Tk = Id, @Un = UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND MaNV = @MaMay;
    IF @Tk IS NULL SELECT TOP 1 @Tk = t.Id, @Un = t.UserName FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
                   WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND n.MaNhanSu = @MaMay;
    IF @Tk IS NULL SELECT TOP 1 @Tk = Id, @Un = UserName FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0 AND ISNULL(IsActived, 1) = 1 AND UserName = @MaMay;
    IF @Tk IS NULL
    BEGIN
        UPDATE dbo.CC_MAY_LUOTCHAM SET TrangThai = 'CHUAGAN' WHERE Id = @LuotId;
        IF ISNULL(@Nguon, 'MAY') <> 'NHATKY' AND CAST(@ThoiGian AS DATE) = CAST(GETDATE() AS DATE)
        BEGIN
            DECLARE @Td NVARCHAR(300) = N'Máy chấm công: mã «' + @MaMay + N'» chưa gắn tài khoản — lượt chấm đã lưu, gán mã để không thiếu công';
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE TieuDe = @Td AND NgayTao >= CAST(GETDATE() AS DATE))
                INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                SELECT NEWID(), '00000000-0000-0000-0000-000000000000', t.Id, 'NHAC', @Td,
                       (SELECT N'Mã ' + @MaMay + N' chấm lúc ' + CONVERT(VARCHAR(5), @ThoiGian, 108) + N' nhưng không khớp mã nhân viên (MaNV) hay mã nhân sự nào. Mở Chấm công › Hôm nay › «Gán mã».' AS Nd, 'MOTLAN' AS Kieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                       N'/Home/Index?tab=chamcong', 'warning', 0, 0, GETDATE(), N'he-thong:maychamcong', GETDATE()
                FROM dbo.TAIKHOAN t
                WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
                  AND (LOWER(t.UserName) = N'ceo' OR dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlychamcongcontroller') & 20 <> 0);
        END
        SET @oKetQua = 'CHUAGAN'; COMMIT; RETURN;
    END

    DECLARE @Ngay DATE = CAST(@ThoiGian AS DATE), @Cc UNIQUEIDENTIFIER, @V DATETIME, @R DATETIME;
    -- CA QUA ĐÊM (giờ kết thúc < giờ bắt đầu, fn_CC_CaNguoi): lượt sáng sớm (≤ hết ca + 3 giờ) là giờ RA của ca bắt đầu hôm trước khi hôm trước đã có giờ vào
    IF EXISTS (SELECT 1 FROM dbo.fn_CC_CaNguoi(@Tk, DATEADD(DAY, -1, @Ngay)) q WHERE q.Kt < q.Bd AND CAST(@ThoiGian AS TIME) <= DATEADD(HOUR, 3, q.Kt))
       AND EXISTS (SELECT 1 FROM dbo.CHAMCONG WHERE ISNULL(IsDeleted, 0) = 0 AND NhanVienId = @Tk AND CAST(NgayThang AS DATE) = DATEADD(DAY, -1, @Ngay) AND GioVao IS NOT NULL)
        SET @Ngay = DATEADD(DAY, -1, @Ngay);
    DECLARE @Lat DECIMAL(18, 8), @LatRa DECIMAL(18, 8), @Ht BIT, @Gc NVARCHAR(MAX), @CaDong UNIQUEIDENTIFIER;
    SELECT TOP 1 @Cc = Id, @V = GioVao, @R = GioRa, @Lat = LAT, @LatRa = LAT_RA, @Ht = ISNULL(IsChamCongTaiHienTruong, 0), @Gc = ISNULL(GhiChu, N''), @CaDong = CaLamViecId
    FROM dbo.CHAMCONG WITH (UPDLOCK, HOLDLOCK)
    WHERE ISNULL(IsDeleted, 0) = 0 AND NhanVienId = @Tk AND CAST(NgayThang AS DATE) = @Ngay ORDER BY GioVao;

    IF dbo.fn_HR_LUONG_KhoaChiTra(YEAR(@Ngay), MONTH(@Ngay)) = 1 OR dbo.fn_CC_BangCong_KhoaHan(@Ngay) = 1
    BEGIN
        UPDATE dbo.CC_MAY_LUOTCHAM SET TrangThai = 'KHOA', TaiKhoanId = @Tk, ChamCongId = @Cc WHERE Id = @LuotId;
        SET @oKetQua = 'KHOA'; COMMIT; RETURN;
    END

    IF @Cc IS NULL
    BEGIN
        SET @Cc = NEWID();
        SET @CaLamViecId = ISNULL((SELECT TOP 1 CaId FROM dbo.fn_CC_CaNguoi(@Tk, @Ngay)), @CaLamViecId);
        INSERT dbo.CHAMCONG (Id, NhanVienId, NgayThang, CaLamViecId, GioVao, GioRa, LAT, LON, GhiChu, NgayTao, NguoiTao, NgaySua, NguoiSua, IsDeleted)
        VALUES (@Cc, @Tk, @ThoiGian, @CaLamViecId, @ThoiGian, NULL, NULL, NULL, N'', GETDATE(), @Un, GETDATE(), @Un, 0);
    END
    ELSE
    BEGIN
        DECLARE @VMoi DATETIME = @V, @RMoi DATETIME = @R;
        DECLARE @Tay BIT = CASE WHEN @Gc LIKE N'%Bổ sung công%' OR @Gc LIKE N'%Sửa giờ%' THEN 1 ELSE 0 END;   -- dòng có can thiệp tay: giờ không khớp lượt máy nào thì không coi là của máy
        DECLARE @SuaV BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO s WHERE s.TaiKhoanId = @Tk AND s.Ngay = @Ngay AND s.Loai <> 'PHUCHOI' AND s.GioVaoMoi = @V
                                                    AND ISNULL(s.GioVaoCu, '19000101') <> ISNULL(s.GioVaoMoi, '19000101')) THEN 1 ELSE 0 END,
                @SuaR BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_CONGTY_SUAGIO s WHERE s.TaiKhoanId = @Tk AND s.Ngay = @Ngay AND s.Loai <> 'PHUCHOI' AND s.GioRaMoi = @R
                                                    AND ISNULL(s.GioRaCu, '19000101') <> ISNULL(s.GioRaMoi, '19000101')) THEN 1 ELSE 0 END;
        DECLARE @MayV BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = @Tk AND l.ThoiGian = @V) OR (@Lat IS NULL AND @Ht = 0 AND @Tay = 0) THEN 1 ELSE 0 END,
                @MayR BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM l WHERE l.TaiKhoanId = @Tk AND l.ThoiGian = @R) OR (@LatRa IS NULL AND @Ht = 0 AND @Tay = 0) THEN 1 ELSE 0 END;
        IF @V IS NULL
        BEGIN
            IF @R IS NULL OR @ThoiGian < @R SET @VMoi = @ThoiGian;
        END
        ELSE IF @ThoiGian < @V
        BEGIN
            IF @SuaV = 0 AND @MayV = 1 SELECT @VMoi = @ThoiGian, @RMoi = ISNULL(@R, @V);
        END
        ELSE IF @ThoiGian > @V AND (@R IS NULL OR @ThoiGian > @R)
        BEGIN
            IF @R IS NULL OR (@SuaR = 0 AND @MayR = 1) SET @RMoi = @ThoiGian;
            ELSE IF @SuaR = 0 AND @Tay = 0
            BEGIN
                DECLARE @Bd TIME, @Kt TIME, @HetCa DATETIME;
                SELECT TOP 1 @Bd = Bd, @Kt = Kt FROM dbo.fn_CC_CaNguoi(@Tk, @Ngay);
                IF @Kt IS NULL SELECT @Bd = CAST(ThoiGianBatDau AS TIME), @Kt = CAST(ThoiGianKetThuc AS TIME) FROM dbo.DM_CALAMVIEC WHERE Id = @CaDong;
                SET @HetCa = DATEADD(DAY, CASE WHEN @Kt < @Bd THEN 1 ELSE 0 END, CAST(@Ngay AS DATETIME)) + CAST(@Kt AS DATETIME);
                IF @HetCa IS NOT NULL AND @R < @HetCa SET @RMoi = @ThoiGian;
            END
        END
        IF ISNULL(@VMoi, '19000101') <> ISNULL(@V, '19000101') OR ISNULL(@RMoi, '19000101') <> ISNULL(@R, '19000101')
            UPDATE dbo.CHAMCONG SET GioVao = @VMoi, GioRa = @RMoi, NgaySua = GETDATE(), NguoiSua = @Un WHERE Id = @Cc;
    END
    UPDATE dbo.CC_MAY_LUOTCHAM SET TrangThai = 'GHI', TaiKhoanId = @Tk, ChamCongId = @Cc WHERE Id = @LuotId;
    SET @oKetQua = 'GHI';
    COMMIT;
  END TRY
  BEGIN CATCH
    IF @TranNgoai > 0 THROW;                 -- nơi gọi đang giữ giao dịch (gán mã) → trả lỗi cho nơi gọi
    IF @@TRANCOUNT > 0 ROLLBACK;
    UPDATE dbo.CC_MAY_LUOTCHAM SET TrangThai = 'LOI' WHERE Id = @LuotId;
    SET @oKetQua = 'LOI';
  END CATCH
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_NhanLo
    @iJson  NVARCHAR(MAX),           -- [{"Id":123,"Ma":"00079","Tg":"2026-12-15T07:58:03","Serial":"8116…"}]
    @iNguon VARCHAR(10) = 'MAY',     -- MAY (API máy đẩy) / ZK (BE đọc CSDL BioTime)
    @iKenh  VARCHAR(10) = 'API'      -- dòng CC_MAY_KETNOI cần cập nhật: API / DOC
AS
BEGIN
    /* MAYTT-1512: nhận một lô lượt. Lượt đã có → bỏ qua ngay (so theo tập hợp, gửi lại nghìn lượt vẫn nhanh). Lỗi một lượt không chặn lượt khác.
       IdLoi = Id nhỏ nhất CHƯA lưu được lượt gốc → nơi đọc chỉ được tiến mốc tới trước Id này. */
    SET NOCOUNT ON;
    CREATE TABLE #L (Stt INT IDENTITY PRIMARY KEY, Id BIGINT NULL, Ma NVARCHAR(50) COLLATE DATABASE_DEFAULT NULL, Tg DATETIME NULL, Serial NVARCHAR(100) COLLATE DATABASE_DEFAULT NULL);
    INSERT #L (Id, Ma, Tg, Serial)
    SELECT x.Id, LEFT(LTRIM(RTRIM(x.Ma)), 50), CAST(TRY_CONVERT(DATETIME2(0), x.Tg) AS DATETIME), LEFT(x.Serial, 100)
    FROM OPENJSON(@iJson) WITH (Id BIGINT '$.Id', Ma NVARCHAR(100) '$.Ma', Tg VARCHAR(30) '$.Tg', Serial NVARCHAR(200) '$.Serial') x ORDER BY x.Id, x.Tg;
    DECLARE @Tong INT = @@ROWCOUNT, @BoQua INT, @Trung INT, @Moi INT = 0, @Cg INT = 0, @Khoa INT = 0, @Loi INT = 0, @IdLoi BIGINT, @ChuaLuu INT = 0;
    DELETE #L WHERE ISNULL(Ma, N'') = N'' OR Tg IS NULL OR Tg > DATEADD(HOUR, 1, GETDATE()) OR Tg < '2000-01-01'; SET @BoQua = @@ROWCOUNT;   -- thiếu mã / giờ sai / đồng hồ máy chạy trước quá 1 giờ: không đoán giờ
    DELETE l FROM #L l WHERE EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM c WHERE c.MaMay = l.Ma AND c.ThoiGian = l.Tg); SET @Trung = @@ROWCOUNT;
    DECLARE @Id BIGINT, @Ma NVARCHAR(50), @Tg DATETIME, @Se NVARCHAR(100), @Kq VARCHAR(10);
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Id, Ma, Tg, Serial FROM #L ORDER BY Stt;
    OPEN c; FETCH NEXT FROM c INTO @Id, @Ma, @Tg, @Se;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Kq = NULL;
        BEGIN TRY EXEC dbo.sp_CC_May_GhiLuot @MaMay = @Ma, @ThoiGian = @Tg, @Serial = @Se, @Nguon = @iNguon, @oKetQua = @Kq OUTPUT; END TRY
        BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; SET @Kq = 'LOI'; END CATCH
        IF @Kq = 'GHI' SET @Moi += 1; ELSE IF @Kq = 'TRUNG' SET @Trung += 1; ELSE IF @Kq = 'CHUAGAN' SET @Cg += 1; ELSE IF @Kq = 'KHOA' SET @Khoa += 1;
        ELSE
        BEGIN
            SET @Loi += 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM WHERE MaMay = @Ma AND ThoiGian = @Tg)
                SELECT @ChuaLuu += 1, @IdLoi = CASE WHEN @IdLoi IS NULL OR @Id < @IdLoi THEN @Id ELSE @IdLoi END;
        END
        FETCH NEXT FROM c INTO @Id, @Ma, @Tg, @Se;
    END
    CLOSE c; DEALLOCATE c;
    DECLARE @CuoiTg DATETIME = (SELECT MAX(Tg) FROM #L);
    UPDATE dbo.CC_MAY_KETNOI SET LanCuoi = GETDATE(), ThanhCong = GETDATE(), Loi = NULL, LoiTu = NULL,
           NhanCuoi = CASE WHEN @CuoiTg IS NULL THEN NhanCuoi ELSE GETDATE() END, LuotCuoi = CASE WHEN @CuoiTg > ISNULL(LuotCuoi, '19000101') THEN @CuoiTg ELSE LuotCuoi END WHERE Nguon = @iKenh;
    IF @@ROWCOUNT = 0
        BEGIN TRY INSERT dbo.CC_MAY_KETNOI (Nguon, LanCuoi, ThanhCong, LuotCuoi, NhanCuoi) VALUES (@iKenh, GETDATE(), GETDATE(), @CuoiTg, CASE WHEN @CuoiTg IS NULL THEN NULL ELSE GETDATE() END); END TRY
        BEGIN CATCH END CATCH   -- hai lượt đầu tiên chen nhau
    SELECT (SELECT @Tong AS Tong, @Moi AS Moi, @Trung AS Trung, @Cg AS ChuaGan, @Khoa AS Khoa, @Loi AS Loi, @ChuaLuu AS ChuaLuu, @BoQua AS BoQua, @IdLoi AS IdLoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_ThuLai
AS
BEGIN
    /* MAYTT-1512: ghép lại lượt gốc đã lưu nhưng chưa vào bảng công (LOI, hoặc MOI quá 1 phút = BE dừng giữa chừng). */
    SET NOCOUNT ON;
    DECLARE @Id BIGINT, @Kq VARCHAR(10), @So INT = 0;
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT TOP 200 Id FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'LOI' OR (TrangThai = 'MOI' AND NgayNhan < DATEADD(MINUTE, -1, GETDATE())) ORDER BY ThoiGian;
    OPEN c; FETCH NEXT FROM c INTO @Id;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Kq = NULL;
        BEGIN TRY EXEC dbo.sp_CC_May_GhiLuot @LuotId = @Id, @oKetQua = @Kq OUTPUT; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; END CATCH
        IF @Kq IN ('GHI', 'CHUAGAN', 'KHOA') SET @So += 1;
        FETCH NEXT FROM c INTO @Id;
    END
    CLOSE c; DEALLOCATE c;
    SELECT @So AS SoLuot;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_KetNoi_Ghi
    @iTen NVARCHAR(200) = NULL, @iLoi NVARCHAR(500) = NULL, @iIdCuoi BIGINT = NULL, @iXongYeuCau BIT = 0, @iDatLaiId BIT = 0
AS
BEGIN
    /* MAYTT-1512: BE báo kết quả một lần đọc CSDL BioTime. IdCuoi chỉ tiến (trừ @iDatLaiId = 1: CSDL nguồn được dựng lại, id nhỏ hơn mốc). Trả cấu hình hiện hành. */
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_MAY_ZK')
        INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
        VALUES ('CC_MAY_ZK', N'{"Bat":true,"TuNgay":"' + CONVERT(CHAR(10), DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1), 23) + N'","IdCuoi":0}',
                N'Lấy lượt chấm công từ CSDL BioTime: Bat, TuNgay (chỉ lấy từ ngày), IdCuoi (Id lượt đã đọc)', 'he-thong:maychamcong', GETDATE());
    IF @iTen IS NOT NULL OR @iLoi IS NOT NULL
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_KETNOI WHERE Nguon = 'DOC') INSERT dbo.CC_MAY_KETNOI (Nguon) VALUES ('DOC');
        UPDATE dbo.CC_MAY_KETNOI SET TenNguon = ISNULL(@iTen, TenNguon), LanCuoi = GETDATE(), ThanhCong = CASE WHEN @iLoi IS NULL THEN GETDATE() ELSE ThanhCong END,
               Loi = @iLoi, LoiTu = CASE WHEN @iLoi IS NULL THEN NULL ELSE ISNULL(LoiTu, GETDATE()) END, YeuCau = CASE WHEN @iXongYeuCau = 1 THEN NULL ELSE YeuCau END WHERE Nguon = 'DOC';
    END
    IF @iIdCuoi IS NOT NULL
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(GiaTri, '$.IdCuoi', @iIdCuoi), NgaySua = GETDATE(), NguoiSua = 'he-thong:maychamcong'
        WHERE Khoa = 'CC_MAY_ZK' AND (@iDatLaiId = 1 OR ISNULL(TRY_CAST(JSON_VALUE(GiaTri, '$.IdCuoi') AS BIGINT), 0) < @iIdCuoi);
    SELECT ISNULL(TRY_CAST(JSON_VALUE(h.GiaTri, '$.Bat') AS BIT), 1) AS Bat, ISNULL(TRY_CAST(JSON_VALUE(h.GiaTri, '$.TuNgay') AS DATE), DATEFROMPARTS(YEAR(GETDATE()), 1, 1)) AS TuNgay,
           ISNULL(TRY_CAST(JSON_VALUE(h.GiaTri, '$.IdCuoi') AS BIGINT), 0) AS IdCuoi, (SELECT YeuCau FROM dbo.CC_MAY_KETNOI WHERE Nguon = 'DOC') AS YeuCau
    FROM dbo.HT_CAUHINH_CHUNG h WHERE h.Khoa = 'CC_MAY_ZK';
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_TrangThai
AS
BEGIN
    /* MAYTT-1512: trạng thái đường nhận cho màn «Hôm nay» (gọi từ sp_CC_CongTy_TheoDoi 'ctytd-may-tt' sau khi kiểm quyền). Không có tên / giờ của ai.
       Ma: TOT · LOI (không đọc được nguồn) · IMLANG (ngày làm việc, sau 09:30, chưa có lượt nào) · CHO (chưa tới giờ / ngày nghỉ) */
    SET NOCOUNT ON;
    DECLARE @Nay DATE = CAST(GETDATE() AS DATE);
    DECLARE @SoNay INT, @LuotCuoi DATETIME, @NhanCuoi DATETIME, @HeSo DECIMAL(4, 2);
    SELECT @SoNay = COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE ThoiGian >= @Nay AND ThoiGian < DATEADD(DAY, 1, @Nay);
    SELECT TOP 1 @LuotCuoi = ThoiGian, @NhanCuoi = NgayNhan FROM dbo.CC_MAY_LUOTCHAM ORDER BY ThoiGian DESC;
    SELECT @HeSo = HeSo FROM dbo.fn_CC_CongTy_LichNgay(@Nay);
    SELECT (SELECT CASE WHEN d.Loi IS NOT NULL AND (a.ThanhCong IS NULL OR a.ThanhCong < @Nay) THEN 'LOI' WHEN @SoNay > 0 THEN 'TOT' WHEN ISNULL(@HeSo, 1) = 0 OR CAST(GETDATE() AS TIME) < '09:30' THEN 'CHO' ELSE 'IMLANG' END AS Ma,
                   @SoNay AS SoHomNay, CONVERT(VARCHAR(16), @LuotCuoi, 120) AS LuotCuoi, CONVERT(VARCHAR(19), @NhanCuoi, 120) AS NhanCuoi, DATEDIFF(SECOND, @LuotCuoi, @NhanCuoi) AS TreGiay,
                   d.TenNguon AS DocNguon, CONVERT(VARCHAR(19), d.ThanhCong, 120) AS DocLuc, d.Loi AS DocLoi, CONVERT(VARCHAR(16), d.LoiTu, 120) AS DocLoiTu, CONVERT(VARCHAR(19), d.YeuCau, 120) AS DocYeuCau,
                   CONVERT(VARCHAR(19), a.ThanhCong, 120) AS ApiLuc,
                   (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai IN ('LOI', 'MOI')) AS ChoGhep,
                   (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE TrangThai = 'KHOA' AND NgayNhan >= DATEADD(DAY, -35, @Nay)) AS ThangKhoa
            FROM (SELECT 1 AS x) x LEFT JOIN dbo.CC_MAY_KETNOI d ON d.Nguon = 'DOC' LEFT JOIN dbo.CC_MAY_KETNOI a ON a.Nguon = 'API'
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_NhacImLang
    @ThuKhong BIT = 0
AS
BEGIN
    /* MAYTT-1512: ngày làm việc, sau 09:30 mà chưa có lượt máy nào (dù 60 ngày qua có ≥ 3 người chấm bằng máy) → chuông ceo + người Sửa / Duyệt «Quản lý chấm công», 1 lần / ngày.
       (Sự cố 10–15/12/2026: máy ngừng gửi 5 ngày, không ai được báo.) Tắt: CC_NHAC_TUDONG.BatMayImLang = false. */
    SET NOCOUNT ON;
    DECLARE @Cf NVARCHAR(MAX) = (SELECT TOP 1 GiaTri FROM dbo.vw_HT_CauHinhHieuLuc WHERE Khoa = 'CC_NHAC_TUDONG');
    IF ISNULL(TRY_CONVERT(BIT, JSON_VALUE(@Cf, '$.BatMayImLang')), 1) = 0 AND @ThuKhong = 0 RETURN;
    DECLARE @Nay DATE = CAST(GETDATE() AS DATE), @Khoa NVARCHAR(40) = N'NHACMAYIM|' + CONVERT(VARCHAR(10), GETDATE(), 23);
    DECLARE @SoNay INT = (SELECT COUNT(*) FROM dbo.CC_MAY_LUOTCHAM WHERE ThoiGian >= @Nay AND ThoiGian < DATEADD(DAY, 1, @Nay)),
            @SoNguoi INT = (SELECT COUNT(DISTINCT TaiKhoanId) FROM dbo.CC_MAY_LUOTCHAM WHERE ThoiGian >= DATEADD(DAY, -60, @Nay)),
            @Cuoi DATETIME = (SELECT MAX(ThoiGian) FROM dbo.CC_MAY_LUOTCHAM), @Loi NVARCHAR(500) = (SELECT Loi FROM dbo.CC_MAY_KETNOI WHERE Nguon = 'DOC');
    DECLARE @Can BIT = CASE WHEN @SoNay = 0 AND @SoNguoi >= 3 AND CAST(GETDATE() AS TIME) >= '09:30' AND ISNULL((SELECT HeSo FROM dbo.fn_CC_CongTy_LichNgay(@Nay)), 1) > 0 THEN 1 ELSE 0 END;
    DECLARE @Da BIT = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = 'he-thong:nhac-mayim' AND NgayTao >= @Nay) THEN 1 ELSE 0 END;
    IF @ThuKhong = 1 BEGIN SELECT @SoNay AS SoNay, @SoNguoi AS SoNguoi, @Cuoi AS LuotCuoi, @Can AS Can, @Da AS DaNhac; RETURN; END
    IF @Can = 0 OR @Da = 1 RETURN;
    DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = N'Hôm nay máy chấm công chưa gửi lượt nào về phần mềm. Lượt gần nhất: ' + ISNULL(CONVERT(VARCHAR(5), @Cuoi, 108) + N' ngày ' + CONVERT(VARCHAR(10), @Cuoi, 103), N'chưa có')
                                        + N'. Kiểm tra máy, mạng và phần mềm BioTime; khi nối lại, các lượt còn lưu trên BioTime sẽ tự về đủ.' + ISNULL(N' Lỗi đọc: ' + @Loi, N''),
                                        Kieu = 'MOTLAN', Khoa = @Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', t.Id, 'NHAC', N'Máy chấm công chưa gửi dữ liệu hôm nay', @Nd, N'/Home/Index?tab=chamcong', 'warn', 0, 0, GETDATE(), 'he-thong:nhac-mayim', GETDATE()
    FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND ISNULL(t.UserName, N'') <> N''
      AND (dbo.fn_HT_LaCeoDonVi(t.UserName) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'quanlychamcongcontroller') & 20 <> 0);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CC_May_DongBoZK
    @ToiDa  INT = 5000,
    @ThuKhong BIT = 0            -- 1 = chỉ đếm (không ghi)
AS
BEGIN
    /* MAYTT-1512: đường dự phòng của job 30 phút (BE cũ / khi BE đọc 10 giây đang tắt), chỉ đọc CSDL ZKBIOTIME cùng máy chủ.
       Sửa: trước đây lượt lỗi vẫn làm mốc IdCuoi tiến qua → mất lượt. Nay chỉ tiến tới trước lượt chưa lưu được. */
    SET NOCOUNT ON;
    IF DB_ID('ZKBIOTIME') IS NULL RETURN;
    IF @ThuKhong = 0 AND EXISTS (SELECT 1 FROM dbo.CC_MAY_KETNOI WHERE Nguon = 'DOC' AND LanCuoi >= DATEADD(MINUTE, -10, GETDATE())) RETURN;   -- BE đang đọc trực tiếp
    DECLARE @Cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_MAY_ZK');
    IF ISNULL(TRY_CAST(JSON_VALUE(@Cfg, '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @TuNgay DATE = ISNULL(TRY_CAST(JSON_VALUE(@Cfg, '$.TuNgay') AS DATE), DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)),
            @IdCuoi BIGINT = ISNULL(TRY_CAST(JSON_VALUE(@Cfg, '$.IdCuoi') AS BIGINT), 0), @J NVARCHAR(MAX), @Max BIGINT, @So INT;
    BEGIN TRY
        EXEC sp_executesql N'SELECT @J = (SELECT TOP (@ToiDa) t.id AS Id, CAST(t.emp_code AS NVARCHAR(50)) AS Ma, CONVERT(VARCHAR(19), t.punch_time, 126) AS Tg, CAST(t.terminal_sn AS NVARCHAR(100)) AS Serial
                                          FROM ZKBIOTIME.dbo.iclock_transaction t WHERE t.id > @IdCuoi AND t.punch_time >= @TuNgay ORDER BY t.id FOR JSON PATH);',
            N'@ToiDa INT, @IdCuoi BIGINT, @TuNgay DATE, @J NVARCHAR(MAX) OUTPUT', @ToiDa, @IdCuoi, @TuNgay, @J OUTPUT;
    END TRY
    BEGIN CATCH RETURN; END CATCH
    SELECT @Max = MAX(Id), @So = COUNT(*) FROM OPENJSON(ISNULL(@J, N'[]')) WITH (Id BIGINT '$.Id');
    IF @ThuKhong = 1 BEGIN SELECT @So AS SoLuot, @TuNgay AS TuNgay, @IdCuoi AS IdCuoi, @Max AS IdMax; RETURN; END
    IF ISNULL(@So, 0) = 0 RETURN;
    DECLARE @K TABLE (Json NVARCHAR(MAX));
    INSERT @K EXEC dbo.sp_CC_May_NhanLo @iJson = @J, @iNguon = 'ZK', @iKenh = 'ZK30P';
    DECLARE @IdLoi BIGINT = (SELECT TOP 1 TRY_CAST(JSON_VALUE(Json, '$.IdLoi') AS BIGINT) FROM @K);
    IF @IdLoi IS NOT NULL SET @Max = @IdLoi - 1;
    IF @Max > @IdCuoi
        UPDATE dbo.HT_CAUHINH_CHUNG SET GiaTri = JSON_MODIFY(GiaTri, '$.IdCuoi', @Max), NgaySua = GETDATE(), NguoiSua = 'he-thong:maychamcong'
        WHERE Khoa = 'CC_MAY_ZK' AND ISNULL(TRY_CAST(JSON_VALUE(GiaTri, '$.IdCuoi') AS BIGINT), 0) < @Max;
END
GO
CREATE OR ALTER PROC dbo.sp_LienThongMayChamCong_CheckInOut
	@iMaNhanSu						NVARCHAR(MAX) = '',
	@iThoiGianChamCong				DATETIME = NULL,
	@oStatus						BIT OUTPUT,
	@CaLamViecId					UNIQUEIDENTIFIER = 'B8773D4F-CB6D-4D55-8BDA-7E628705AE26',
	@oMessage						NVARCHAR(MAX) OUTPUT,
	@iSerial						NVARCHAR(100) = NULL
AS
BEGIN
	/* 04/09/2025 Lê Việt Thắng; 10/12/2026 chuyển sang sp_CC_May_GhiLuot; 15/12/2026 MAYTT-1512: nhận thêm serial máy (BE cũ không truyền vẫn chạy).
	   Lượt gốc đã lưu nhưng ghép bảng công lỗi → vẫn báo thành công (sp_CC_May_ThuLai ghép lại), chỉ lỗi khi chưa lưu được lượt gốc. */
	SET NOCOUNT ON;
	SET @oStatus = 1; SET @oMessage = N'';
	BEGIN TRY
		DECLARE @Kq VARCHAR(10);
		EXEC dbo.sp_CC_May_GhiLuot @MaMay = @iMaNhanSu, @ThoiGian = @iThoiGianChamCong, @Serial = @iSerial, @Nguon = 'MAY', @CaLamViecId = @CaLamViecId, @oKetQua = @Kq OUTPUT;
		IF @Kq = 'CHUAGAN' SET @oMessage = N'Mã chấm công chưa gắn tài khoản — đã lưu lượt chấm, chờ gán mã.';
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0 ROLLBACK;
		SET @oStatus = 0;
		SET @oMessage = ERROR_MESSAGE();
	END CATCH
END
GO
-- VÁ sp_CC_CongTy_TheoDoi trên định nghĩa đang chạy (không chép nguyên 197 nghìn ký tự, không đè phần phiên khác). Mỗi điểm neo phải có đúng 1 chỗ; đã vá (MAYTT-1512) thì bỏ qua.
DECLARE @d NVARCHAR(MAX) = REPLACE(OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CC_CongTy_TheoDoi')), CHAR(13) + CHAR(10), CHAR(10));
IF @d IS NULL THROW 51901, N'Không đọc được định nghĩa sp_CC_CongTy_TheoDoi.', 1;
IF CHARINDEX('MAYTT-1512', @d) = 0
BEGIN
    DECLARE @V TABLE (Stt INT, Cu NVARCHAR(MAX), Moi NVARCHAR(MAX));
    INSERT @V VALUES (1, REPLACE(N'IF @iLenh IN (''ctytd-may-ds'', ''ctytd-may-gan'',', CHAR(13), N''), REPLACE(N'IF @iLenh IN (''ctytd-may-tt'', ''ctytd-may-dongbo'', ''ctytd-may-ds'', ''ctytd-may-gan'',', CHAR(13), N''));
    INSERT @V VALUES (2, REPLACE(N'        IF @iLenh = ''ctytd-may-gan''
', CHAR(13), N''), REPLACE(N'        IF @iLenh = ''ctytd-may-tt'' BEGIN EXEC dbo.sp_CC_May_TrangThai; RETURN; END   -- MAYTT-1512: trạng thái đường nhận dữ liệu máy
        IF @iLenh = ''ctytd-may-dongbo''   -- MAYTT-1512: «Đồng bộ ngay» — BE (MayChamCongScheduler) đọc lại 35 ngày trong ≤ 10 giây
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.CC_MAY_KETNOI WHERE Nguon = ''DOC'') INSERT dbo.CC_MAY_KETNOI (Nguon) VALUES (''DOC'');
            UPDATE dbo.CC_MAY_KETNOI SET YeuCau = GETDATE() WHERE Nguon = ''DOC'';
            EXEC dbo.sp_CC_May_TrangThai; RETURN;
        END
        IF @iLenh = ''ctytd-may-gan''
', CHAR(13), N''));
    INSERT @V VALUES (3, REPLACE(N'        DECLARE @Vxr NVARCHAR(MAX) = (
', CHAR(13), N''), REPLACE(N'        -- MAYTT-1512: lượt máy trong ngày của từng người (đối chiếu) + nguồn giờ vào / ra
        DECLARE @Lm TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, Luot NVARCHAR(400));
        INSERT @Lm SELECT l.TaiKhoanId, LEFT(STRING_AGG(CAST(CONVERT(VARCHAR(5), l.ThoiGian, 108) AS NVARCHAR(MAX)), N'', '') WITHIN GROUP (ORDER BY l.ThoiGian), 400) FROM dbo.CC_MAY_LUOTCHAM l
        WHERE l.ThoiGian >= @Ngay AND l.ThoiGian < DATEADD(DAY, 1, @Ngay) AND l.TaiKhoanId IS NOT NULL GROUP BY l.TaiKhoanId;
        DECLARE @Vxr NVARCHAR(MAX) = (
', CHAR(13), N''));
    INSERT @V VALUES (4, REPLACE(N'SELECT TOP 10 CAST(e.TkId AS VARCHAR(36)) AS TkId,', CHAR(13), N''), REPLACE(N'SELECT TOP 10 CAST(e.TkId AS VARCHAR(36)) AS TkId, CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = e.TkId AND m.ThoiGian = e.Gio) THEN 1 ELSE 0 END AS TuMay,', CHAR(13), N''));
    INSERT @V VALUES (5, REPLACE(N'l.SoMuon, l.SoVang, l.CanhBao, l.KietSuc, l.KietSucNd', CHAR(13), N''), REPLACE(N'l.SoMuon, l.SoVang, l.CanhBao, l.KietSuc, l.KietSucNd, lm.Luot AS MayLuot,
                                      CASE WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = d.TkId AND m.ThoiGian = cg.GioVao) THEN ''MAY'' WHEN cg.LAT IS NOT NULL OR ISNULL(cg.IsChamCongTaiHienTruong, 0) = 1 THEN ''DD'' END AS NguonVao,
                                      CASE WHEN cg.GioRa IS NULL THEN NULL WHEN EXISTS (SELECT 1 FROM dbo.CC_MAY_LUOTCHAM m WHERE m.TaiKhoanId = d.TkId AND m.ThoiGian = cg.GioRa) THEN ''MAY'' WHEN cg.LAT_RA IS NOT NULL OR ISNULL(cg.IsChamCongTaiHienTruong, 0) = 1 THEN ''DD'' END AS NguonRa', CHAR(13), N''));
    INSERT @V VALUES (6, REPLACE(N'LEFT JOIN @Lap l ON l.TkId = d.TkId FOR JSON PATH', CHAR(13), N''), REPLACE(N'LEFT JOIN @Lap l ON l.TkId = d.TkId LEFT JOIN @Lm lm ON lm.TkId = d.TkId LEFT JOIN dbo.CHAMCONG cg ON cg.Id = d.CcId FOR JSON PATH', CHAR(13), N''));
    DECLARE @i INT = 1, @cu NVARCHAR(MAX), @moi NVARCHAR(MAX), @p BIGINT, @tb NVARCHAR(200);
    WHILE @i <= 6
    BEGIN
        SELECT @cu = Cu, @moi = Moi FROM @V WHERE Stt = @i;
        SET @p = CHARINDEX(@cu, @d COLLATE Latin1_General_BIN2);
        IF @p = 0 OR CHARINDEX(@cu, @d COLLATE Latin1_General_BIN2, @p + 1) > 0 BEGIN SET @tb = N'Điểm neo ' + CAST(@i AS NVARCHAR(5)) + N' không khớp đúng 1 chỗ — dừng, chưa đổi gì.'; THROW 51902, @tb, 1; END
        SET @d = STUFF(@d, @p, LEN(@cu + N'.') - 1, @moi);
        SET @i += 1;
    END
    SET @p = CHARINDEX('PROCEDURE dbo.sp_CC_CongTy_TheoDoi', @d);
    DECLARE @c BIGINT = @p - CHARINDEX('ETAERC', REVERSE(LEFT(@d, @p - 1))) - 5;   -- vị trí chữ CREATE ngay trước PROCEDURE
    SET @d = STUFF(@d, @c, @p - @c, N'CREATE OR ALTER ');
    EXEC sys.sp_executesql @d;
END
GO

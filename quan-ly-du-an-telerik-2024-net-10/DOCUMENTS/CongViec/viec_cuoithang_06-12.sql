/* =====================================================================================================
   CÔNG VIỆC — VIỆC CHỐT CUỐI THÁNG THEO NGƯỜI (06/12/2026)
   Nguồn: Google Sheet vận hành, sheet «BC cuối mỗi tháng» — DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 8.
   - CV_CUOITHANG_MAU : danh mục việc mẫu theo người (chu kỳ THANG / QUY, hạn = ngày N của tháng kế tiếp hoặc cùng tháng, NULL = cuối tháng kỳ;
                        cách xử lý trễ: LOI = tính 01 lỗi (trừ thưởng 6 tháng / cuối năm — CHỈ ĐẾM, không tự trừ tiền),
                        GOM = gom sang kỳ sau, CHAN = chặn bước sau (chỉ đánh dấu đỏ, không chặn thật); liên kết màn làm việc).
   - CV_CUOITHANG_KQ  : kết quả từng kỳ (yyyy-MM = tháng được chốt) — tự sinh khi mở kỳ; lưu bản chụp nội dung + hạn lúc sinh
                        (sửa mẫu không đổi kỳ đã qua); xong / không phát sinh + minh chứng; trễ hạn tự tính lỗi; quản lý bỏ lỗi có lý do.
   - CV_CUOITHANG_LS  : lịch sử (ai / khi / bản trước).
   SP cổng JSON dbo.sp_CV_CUOITHANG @iLenh, @iJson, @iNguoi, @iQuanLy — BE api/quanlycongviec/cuoithang-{doc|ghi|ql}/{lệnh}
   (quyền màn «Quản lý công việc»: Xem → xem + đánh dấu việc CỦA MÌNH; Duyệt → @iQuanLy=1: sửa mẫu, đánh dấu hộ, bỏ lỗi). Không tạo quyền mới.
   Kỳ bắt đầu theo dõi: HT_CAUHINH_CHUNG 'CV_CUOITHANG' {KyBatDau} (mặc định 2026-12) — không sinh / không tính lỗi kỳ trước đó.
   Nạp sẵn 21 việc mẫu theo sheet khi bảng mẫu còn trống (người: theo UserName huyenttn / hoadt / vietlq; «Trâm» có 2 tài khoản,
   «Nhàn» chưa có tài khoản → để trống, ceo chọn lại).
   Nhắc: sp_CV_CUOITHANG_GuiNhac (ChuaChiScheduler) — trước hạn 2 ngày và khi quá hạn, 1 thông báo / người / ngày.
   Idempotent (IF NOT EXISTS / CREATE OR ALTER). Không đụng bảng EF ghi, không trigger.
   Đã chạy: DEV 06/12/2026, PROD 06/12/2026 (chủ dự án «Chạy lên PROD»; md5 OBJECT_DEFINITION DEV = PROD).
   ===================================================================================================== */
IF OBJECT_ID('dbo.CV_CUOITHANG_MAU') IS NULL
CREATE TABLE dbo.CV_CUOITHANG_MAU (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    NguoiId     UNIQUEIDENTIFIER NULL,               -- TAIKHOAN.Id
    TenNguoi    NVARCHAR(100) NULL,                  -- tên hiển thị khi chưa gắn tài khoản
    Stt         INT NOT NULL CONSTRAINT DF_CV_CUOITHANG_MAU_Stt DEFAULT (1),
    NoiDung     NVARCHAR(500) NOT NULL,
    ChuKy       VARCHAR(10) NOT NULL CONSTRAINT DF_CV_CUOITHANG_MAU_CK DEFAULT ('THANG'),   -- THANG | QUY
    HanNgay     TINYINT NULL,                        -- NULL = ngày cuối tháng kỳ
    HanThangSau BIT NOT NULL CONSTRAINT DF_CV_CUOITHANG_MAU_TS DEFAULT (1),
    LoaiTre     VARCHAR(10) NULL,                    -- LOI | GOM | CHAN | NULL
    XuLyTre     NVARCHAR(500) NULL,
    LienKet     NVARCHAR(300) NULL,                  -- đường dẫn màn làm việc liên quan
    DangDung    BIT NOT NULL CONSTRAINT DF_CV_CUOITHANG_MAU_DD DEFAULT (1),
    NguoiSua    NVARCHAR(100) NULL, NgaySua DATETIME NOT NULL CONSTRAINT DF_CV_CUOITHANG_MAU_NS DEFAULT (GETDATE())
);
GO
IF OBJECT_ID('dbo.CV_CUOITHANG_KQ') IS NULL
CREATE TABLE dbo.CV_CUOITHANG_KQ (
    Id          BIGINT IDENTITY(1,1) PRIMARY KEY,
    MauId       INT NOT NULL,
    Ky          CHAR(7) NOT NULL,                    -- yyyy-MM: tháng được chốt
    NguoiId     UNIQUEIDENTIFIER NULL,               -- chụp lúc sinh kỳ
    NoiDung     NVARCHAR(500) NOT NULL,
    HanChot     DATE NOT NULL,
    LoaiTre     VARCHAR(10) NULL,
    TrangThai   TINYINT NOT NULL CONSTRAINT DF_CV_CUOITHANG_KQ_TT DEFAULT (0),   -- 0 chưa · 1 xong · 3 không phát sinh
    NgayXong    DATETIME NULL,
    NguoiXong   NVARCHAR(100) NULL,
    MinhChung   NVARCHAR(500) NULL,
    GhiChu      NVARCHAR(1000) NULL,
    BoLoi       BIT NOT NULL CONSTRAINT DF_CV_CUOITHANG_KQ_BL DEFAULT (0),
    LyDoBoLoi   NVARCHAR(500) NULL,
    NguoiBoLoi  NVARCHAR(100) NULL,
    NgayBoLoi   DATETIME NULL,
    NgayTao     DATETIME NOT NULL CONSTRAINT DF_CV_CUOITHANG_KQ_NT DEFAULT (GETDATE()),
    CONSTRAINT UQ_CV_CUOITHANG_KQ UNIQUE (MauId, Ky)
);
GO
IF OBJECT_ID('dbo.CV_CUOITHANG_LS') IS NULL
CREATE TABLE dbo.CV_CUOITHANG_LS (
    Id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    Bang     VARCHAR(5) NOT NULL,                    -- MAU | KQ
    RefId    BIGINT NOT NULL,
    HanhDong VARCHAR(20) NOT NULL,                   -- THEM | SUA | XONG | MO | BOLOI | TINHLOI | NGUNG
    NoiDung  NVARCHAR(MAX) NULL,
    Nguoi    NVARCHAR(100) NULL,
    ThoiGian DATETIME NOT NULL CONSTRAINT DF_CV_CUOITHANG_LS_TG DEFAULT (GETDATE())
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_CV_CUOITHANG_LS_Ref')
    CREATE INDEX IX_CV_CUOITHANG_LS_Ref ON dbo.CV_CUOITHANG_LS (Bang, RefId, ThoiGian DESC);
GO
/* Nạp mẫu theo sheet (chỉ khi bảng mẫu trống) */
IF NOT EXISTS (SELECT 1 FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_CUOITHANG')
    INSERT dbo.HT_CAUHINH_CHUNG (Khoa, GiaTri, MoTa, NguoiSua, NgaySua)
    VALUES ('CV_CUOITHANG', N'{"KyBatDau":"2026-12"}', N'Việc chốt cuối tháng: kỳ bắt đầu theo dõi (không sinh / không tính lỗi kỳ trước đó) — 06/12/2026', 'he-thong', GETDATE());
GO
IF NOT EXISTS (SELECT 1 FROM dbo.CV_CUOITHANG_MAU)
BEGIN
    DECLARE @huyen UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'huyenttn' AND IsDeleted = 0),
            @hoa   UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'hoadt' AND IsDeleted = 0),
            @viet  UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'vietlq' AND IsDeleted = 0);
    DECLARE @loi NVARCHAR(200) = N'Cuối tháng up không đủ hồ sơ → tính 01 lỗi để trừ vào thưởng 6 tháng hoặc cuối năm';
    INSERT dbo.CV_CUOITHANG_MAU (NguoiId, TenNguoi, Stt, NoiDung, ChuKy, HanNgay, HanThangSau, LoaiTre, XuLyTre, LienKet, NguoiSua) VALUES
    (NULL,  N'Trâm',  1, N'Chốt chấm công + số giờ OT', 'THANG', 1, 1, 'GOM', N'Chỉ tính lương, OT đợi gom vào tháng kế tiếp sau', N'/QuanLyChamCong/Index', 'he-thong'),
    (NULL,  N'Trâm',  2, N'Up bảng thu – chi: chốt chi tạm ứng – thanh toán tạm ứng xong', 'THANG', 1, 1, NULL, NULL, N'/QuanLyThanhToanTamUng/Index', 'he-thong'),
    (NULL,  N'Trâm',  3, N'Up bảng thu – chi: chốt chi tạm ứng – chưa thanh toán tạm ứng', 'THANG', 1, 1, 'CHAN', N'Không cho ứng tiếp nếu chưa thanh toán đợt trước', N'/QuanLyTamUng/Index', 'he-thong'),
    (NULL,  N'Trâm',  4, N'Up bảng thu – chi: chốt các khoản chi phát sinh chưa chi (nợ)', 'THANG', 1, 1, NULL, NULL, N'/QuanLyChi/Index', 'he-thong'),
    (@huyen, N'Huyền', 1, N'Up file thông tin thu dự án, hồ sơ lưu', 'THANG', NULL, 0, 'LOI', @loi, N'/QuanLyThu/TheoDoiThu', 'he-thong'),
    (@huyen, N'Huyền', 2, N'Up bảng kê văn bản đi – đến', 'THANG', NULL, 0, 'LOI', @loi, N'/QuanLyVanBanDen/Index', 'he-thong'),
    (@huyen, N'Huyền', 3, N'Up bảng kê theo dõi tài sản, giao nhận tài sản', 'THANG', NULL, 0, 'LOI', @loi, N'/ThongTinTaiSan/MuaGiao', 'he-thong'),
    (@huyen, N'Huyền', 4, N'Up các hồ sơ còn treo nợ gửi đi hoặc cần thu hồi về', 'THANG', NULL, 0, 'LOI', @loi, N'/QuanLyThu/TheoDoiThu', 'he-thong'),
    (@huyen, N'Huyền', 5, N'Up hồ sơ lưu các nhân sự phát sinh tăng / giảm', 'THANG', NULL, 0, 'LOI', @loi, N'/ThongTinNhanSu/Index', 'he-thong'),
    (@huyen, N'Huyền', 6, N'Up % tiến độ hoàn thành các dự án so với kế hoạch triển khai', 'THANG', NULL, 0, 'LOI', @loi, N'/TienDoDuAn/Index', 'he-thong'),
    (@huyen, N'Huyền', 7, N'Hỏi các đội (Thanh, Cao) có phát sinh công CTV thì gửi bảng chấm công', 'THANG', 5, 1, 'GOM', N'Ngày 5 tháng kế tiếp chốt, chi vào tầm ngày 10 — muộn nhất 15; gửi trễ thì gom vào tháng kế tiếp sau', N'/ChamCongNhanSuChinhLy/Index', 'he-thong'),
    (@hoa,  N'Hoa',   1, N'Up bảng kê thu – chi chốt cuối tháng', 'THANG', NULL, 0, 'LOI', @loi, N'/QuanLyChi/Index', 'he-thong'),
    (@hoa,  N'Hoa',   2, N'Up đầy đủ nội dung thu, chi trong sao kê các tài khoản các công ty', 'THANG', NULL, 0, 'LOI', @loi, NULL, 'he-thong'),
    (@hoa,  N'Hoa',   3, N'Up bảng chi lương tháng', 'THANG', 4, 1, 'LOI', N'Trâm gửi ngày 1, làm lương ngày 2–3, hạn mùng 4 phải có bảng lương', N'/Luong/SoLuong', 'he-thong'),
    (@hoa,  N'Hoa',   4, N'Up bảng tính công thuê khoán tháng (bảng chấm công các bên + đủ CCCD, thông tin CTV)', 'THANG', 5, 1, 'GOM', N'Ngày 5 tháng kế tiếp chốt, chi vào tầm ngày 10 — muộn nhất 15', N'/BangLuongChinhLy/Index', 'he-thong'),
    (NULL,  N'Nhàn',  1, N'Chi mua vé máy bay: chốt công nợ, hoá đơn đã xuất – còn nợ bao nhiêu', 'THANG', NULL, 0, NULL, NULL, N'/QuanLyChi/Index', 'he-thong'),
    (NULL,  N'Nhàn',  2, N'Tải hết các tờ sao kê của tất cả tài khoản, up lên Drive', 'THANG', NULL, 0, NULL, NULL, NULL, 'he-thong'),
    (NULL,  N'Nhàn',  3, N'Up bảng kê cuối quý đã nộp: lưu Drive + up số liệu lên các bảng kê tổng hợp', 'QUY', NULL, 0, NULL, NULL, NULL, 'he-thong'),
    (NULL,  N'Nhàn',  4, N'Nhắc các bên gửi bảng kê', 'QUY', 20, 0, NULL, N'Ngày 20 tháng cuối quý', NULL, 'he-thong'),
    (NULL,  N'Nhàn',  5, N'Kê các tờ hoá đơn cần bổ sung hợp đồng + chuyển khoản đủ hay chưa', 'THANG', NULL, 0, NULL, NULL, N'/QuanLyChungTu/Index', 'he-thong'),
    (@viet, N'Việt',  1, N'Up chi phí phát sinh bên DTC', 'THANG', NULL, 0, NULL, NULL, N'/GhiNhanChiPhiThucTeDuAn/Index', 'he-thong');
    INSERT dbo.CV_CUOITHANG_LS (Bang, RefId, HanhDong, Nguoi) SELECT 'MAU', Id, 'THEM', 'he-thong' FROM dbo.CV_CUOITHANG_MAU;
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
    IF LOWER(ISNULL(@iNguoi, '')) IN ('ceo', 'admin') SET @iQuanLy = 1;
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @Ky CHAR(7) = JSON_VALUE(@iJson, '$.Ky');
    IF @Ky IS NULL OR TRY_CAST(@Ky + '-01' AS DATE) IS NULL
        SET @Ky = CONVERT(CHAR(7), CASE WHEN DAY(@HomNay) <= 20 THEN DATEADD(MONTH, -1, @HomNay) ELSE @HomNay END, 126);
    DECLARE @d1 DATE = CAST(@Ky + '-01' AS DATE);
    DECLARE @KyBatDau CHAR(7) = ISNULL((SELECT JSON_VALUE(GiaTri, '$.KyBatDau') FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CV_CUOITHANG' AND ISJSON(GiaTri) = 1), '2026-12');
    DECLARE @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT);
    DECLARE @old NVARCHAR(MAX);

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
            Ky = @Ky, LaQuanLy = @iQuanLy, KyBatDau = @KyBatDau,
            Dong = (SELECT k.Id, k.MauId, k.Ky, CAST(ISNULL(k.NguoiId, k.MauNguoiId) AS VARCHAR(36)) NguoiId,
                        COALESCE(NULLIF(LTRIM(CONCAT(t.HoLot, N' ', t.Ten)), N''), k.TenNguoi, N'(chưa gán)') TenNguoi, t.UserName,
                        k.Stt, k.NoiDung, k.ChuKy, k.HanChot, DATEDIFF(DAY, @HomNay, k.HanChot) ConNgay, k.LoaiTre, k.XuLyTre, k.LienKet,
                        k.TrangThai, k.NgayXong, k.NguoiXong, k.MinhChung, k.GhiChu, k.Tre,
                        TinhLoi = CASE WHEN k.Tre = 1 AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3 THEN 1 ELSE 0 END,
                        k.BoLoi, k.LyDoBoLoi, k.NguoiBoLoi,
                        CuaToi = CASE WHEN ISNULL(k.NguoiId, k.MauNguoiId) = @TkId THEN 1 ELSE 0 END
                    FROM k LEFT JOIN dbo.TAIKHOAN t ON t.Id = ISNULL(k.NguoiId, k.MauNguoiId)
                    WHERE k.Ky = @Ky AND (@cuaToi = 0 OR ISNULL(k.NguoiId, k.MauNguoiId) = @TkId)
                    ORDER BY COALESCE(t.Ten, k.TenNguoi), k.Stt FOR JSON PATH, INCLUDE_NULL_VALUES),
            /* tổng lỗi theo người: kỳ này, nửa năm của kỳ, cả năm (chỉ đếm — không tự trừ thưởng) */
            Loi = (SELECT CAST(ISNULL(k.NguoiId, k.MauNguoiId) AS VARCHAR(36)) NguoiId,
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
                   HAVING SUM(CASE WHEN k.Ky = @Ky THEN 1 ELSE 0 END) > 0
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
        UPDATE dbo.CV_CUOITHANG_KQ SET NguoiId = @Ng WHERE MauId = @Id AND TrangThai = 0;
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

/* Nhắc việc cuối tháng: việc chưa xong có hạn trong 2 ngày tới hoặc đã quá hạn (kỳ trong 3 tháng gần nhất).
   Người chưa gán tài khoản → ceo. 1 thông báo / người / ngày (khoá CUOITHANG|yyyymmdd). Tự sinh kỳ trước khi nhắc. */
CREATE OR ALTER PROCEDURE dbo.sp_CV_CUOITHANG_GuiNhac
    @iGioGui INT = 8
AS
BEGIN
    SET NOCOUNT ON;
    IF DATEPART(HOUR, GETDATE()) < ISNULL(@iGioGui, 8) BEGIN SELECT 0 SoNhac; RETURN; END
    DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @kyTruoc CHAR(7) = CONVERT(CHAR(7), DATEADD(MONTH, -1, @HomNay), 126), @kyNay CHAR(7) = CONVERT(CHAR(7), @HomNay, 126);
    DECLARE @j NVARCHAR(100);
    -- sinh kỳ trước + kỳ này (lệnh ds tự sinh; kết quả trả về bỏ qua)
    DECLARE @bo TABLE (J NVARCHAR(MAX));
    SET @j = CONCAT(N'{"Ky":"', @kyTruoc, N'"}'); INSERT @bo EXEC dbo.sp_CV_CUOITHANG @iLenh = 'ds', @iJson = @j, @iNguoi = N'he-thong', @iQuanLy = 1;
    SET @j = CONCAT(N'{"Ky":"', @kyNay, N'"}');   INSERT @bo EXEC dbo.sp_CV_CUOITHANG @iLenh = 'ds', @iJson = @j, @iNguoi = N'he-thong', @iQuanLy = 1;
    DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND IsDeleted = 0);
    SELECT ISNULL(ISNULL(k.NguoiId, m.NguoiId), @ceo) UserId,
           SUM(CASE WHEN k.HanChot < @HomNay THEN 1 ELSE 0 END) SoQuaHan,
           SUM(CASE WHEN k.HanChot >= @HomNay THEN 1 ELSE 0 END) SoSapHan
    INTO #g
    FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId
    WHERE k.TrangThai = 0 AND k.HanChot <= DATEADD(DAY, 2, @HomNay) AND k.Ky >= CONVERT(CHAR(7), DATEADD(MONTH, -3, @HomNay), 126)
    GROUP BY ISNULL(ISNULL(k.NguoiId, m.NguoiId), @ceo);
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC',
           LEFT(CONCAT(N'Việc chốt cuối tháng: ', g.SoQuaHan + g.SoSapHan, N' việc cần làm'), 300),
           (SELECT Nd = CONCAT_WS(N' · ', CASE WHEN g.SoQuaHan > 0 THEN CONCAT(g.SoQuaHan, N' việc quá hạn') END,
                                         CASE WHEN g.SoSapHan > 0 THEN CONCAT(g.SoSapHan, N' việc đến hạn trong 2 ngày') END),
                   Kieu = 'MOTLAN', Khoa = CONCAT('CUOITHANG|', @ngay), Gui = 'he-thong' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           '/QuanLyCongViec/ViecCuoiThang', CASE WHEN g.SoQuaHan > 0 THEN 'bad' ELSE 'warn' END, 0, 0, GETDATE(), 'he-thong', GETDATE()
    FROM #g g
    WHERE g.UserId IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = g.UserId AND n.NgayTao >= @HomNay
                        AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = CONCAT('CUOITHANG|', @ngay));
    SELECT @@ROWCOUNT SoNhac;
END
GO

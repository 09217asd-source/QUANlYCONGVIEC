/* =====================================================================
   ĐÁNH GIÁ HIỆU QUẢ — GIAI ĐOẠN 2: THU THẬP DỮ LIỆU THIẾU (27/11/2026)
   - Tab "Điểm hiệu quả" trong popup công việc: K độ khó (NV đề xuất 1 lần,
     người quyết định chốt), báo vướng, cảnh báo vàng, QL chỉnh K chất lượng ±0,10,
     xác nhận thẩm quyền, xem Hhq.
   - Màn "Hiệu quả của tôi": điểm kỳ dự kiến + bảng kê việc + phúc khảo.
   Chỉ MỞ RỘNG: bảng/cột mới chỉ trên bảng của phân hệ đánh giá
   (DUAN_CONGVIEC_DANHGIA, HR_DANHGIA_*); không sửa bảng/SP cũ, không trigger.
   Mọi thao tác ghi thêm 1 dòng [DANHGIA] vào DUAN_QUANLYCONGVIEC_LICHSU (lịch sử sẵn có).
   Chạy lại nhiều lần an toàn. Cần chạy danhgia_giaidoan1.sql trước.
   ===================================================================== */

/* ---------- 1. Cột nhập bổ sung cho đánh giá từng việc ---------- */
IF COL_LENGTH('dbo.DUAN_CONGVIEC_DANHGIA','KKhoDeXuat') IS NULL
    ALTER TABLE dbo.DUAN_CONGVIEC_DANHGIA ADD
        KKhoDeXuat       DECIMAL(4,2) NULL,      -- NV đề xuất (1 lần)
        LyDoDeXuatKKho   NVARCHAR(500) NULL,
        NgayDeXuatKKho   DATETIME NULL,
        NguoiChotKKho    UNIQUEIDENTIFIER NULL,  -- TAIKHOAN.Id
        NgayChotKKho     DATETIME NULL,
        NoiDungBaoVuong  NVARCHAR(1000) NULL,
        NguoiDieuChinhQL UNIQUEIDENTIFIER NULL,
        NgayDieuChinhQL  DATETIME NULL;
GO

/* ---------- 2. Phúc khảo ---------- */
IF OBJECT_ID('dbo.HR_DANHGIA_PHUCKHAO','U') IS NULL
CREATE TABLE dbo.HR_DANHGIA_PHUCKHAO(
    Id           UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_DANHGIA_PHUCKHAO PRIMARY KEY DEFAULT NEWID(),
    CongViecId   UNIQUEIDENTIFIER NOT NULL,
    TaiKhoanId   UNIQUEIDENTIFIER NOT NULL,      -- người gửi (người làm)
    NguoiXuLyId  UNIQUEIDENTIFIER NULL,          -- người quyết định của việc lúc gửi
    NoiDung      NVARCHAR(2000) NOT NULL,
    HhqLucGui    FLOAT NULL,
    TrangThai    TINYINT NOT NULL DEFAULT 0,     -- 0 chờ xử lý · 1 chấp nhận · 2 không chấp nhận · 3 người gửi rút
    KetLuan      NVARCHAR(2000) NULL,
    HhqSauXuLy   FLOAT NULL,
    NguoiXuLyThucTe UNIQUEIDENTIFIER NULL,
    NgayXuLy     DATETIME NULL,
    NgayTao      DATETIME NOT NULL DEFAULT GETDATE(),
    IsDeleted    BIT NOT NULL DEFAULT 0
);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_HR_DANHGIA_PHUCKHAO_CV')
    CREATE INDEX IX_HR_DANHGIA_PHUCKHAO_CV ON dbo.HR_DANHGIA_PHUCKHAO(CongViecId, TrangThai);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_HR_DANHGIA_PHUCKHAO_XL')
    CREATE INDEX IX_HR_DANHGIA_PHUCKHAO_XL ON dbo.HR_DANHGIA_PHUCKHAO(NguoiXuLyId, TrangThai);
GO

/* ---------- 3. Tham số mới trong mẫu cấu hình ---------- */
UPDATE dbo.HR_DANHGIA_CAUHINH SET ThamSoJson = JSON_MODIFY(ThamSoJson,'$.kKho', JSON_QUERY('{"min":1.00,"max":1.50}'))
WHERE JSON_QUERY(ThamSoJson,'$.kKho') IS NULL;
UPDATE dbo.HR_DANHGIA_CAUHINH SET ThamSoJson = JSON_MODIFY(ThamSoJson,'$.phucKhaoNgay', 10)
WHERE JSON_VALUE(ThamSoJson,'$.phucKhaoNgay') IS NULL;
GO

/* ---------- 4. A có phải quản lý (trực tiếp/gián tiếp ≤ 6 cấp) của B ---------- */
CREATE OR ALTER FUNCTION dbo.fn_DG_LaQuanLyCua(@iQuanLyId UNIQUEIDENTIFIER, @iNhanVienId UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    IF @iQuanLyId IS NULL OR @iNhanVienId IS NULL OR @iQuanLyId=@iNhanVienId RETURN 0;
    DECLARE @kq BIT = 0;
    WITH e AS (
        SELECT t.Id NV, t.NguoiQuanLyId QL FROM dbo.TAIKHOAN t
        WHERE t.NguoiQuanLyId IS NOT NULL AND t.NguoiQuanLyId<>t.Id AND ISNULL(t.IsDeleted,0)=0
        UNION
        SELECT n.TaiKhoanId, n.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY n
        WHERE ISNULL(n.IsDeleted,0)=0 AND n.NguoiQuanLyId<>n.TaiKhoanId
    ), ql AS (
        SELECT e.QL, 1 Cap FROM e WHERE e.NV=@iNhanVienId
        UNION ALL
        SELECT e.QL, ql.Cap+1 FROM ql JOIN e ON e.NV=ql.QL WHERE ql.Cap<6
    )
    SELECT @kq = 1 WHERE EXISTS(SELECT 1 FROM ql WHERE ql.QL=@iQuanLyId);
    RETURN @kq;
END
GO

/* ---------- 5. Cấp dưới (trực tiếp/gián tiếp ≤ 6 cấp) của một quản lý ---------- */
CREATE OR ALTER FUNCTION dbo.fn_DG_CapDuoi(@iQuanLyId UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN
WITH e AS (
    SELECT t.Id NV, t.NguoiQuanLyId QL FROM dbo.TAIKHOAN t
    WHERE t.NguoiQuanLyId IS NOT NULL AND t.NguoiQuanLyId<>t.Id AND ISNULL(t.IsDeleted,0)=0
    UNION
    SELECT n.TaiKhoanId, n.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY n
    WHERE ISNULL(n.IsDeleted,0)=0 AND n.NguoiQuanLyId<>n.TaiKhoanId
), cd AS (
    SELECT e.NV, 1 Cap FROM e WHERE e.QL=@iQuanLyId
    UNION ALL
    SELECT e.NV, cd.Cap+1 FROM cd JOIN e ON e.QL=cd.NV WHERE cd.Cap<6
)
SELECT NV TaiKhoanId, MIN(Cap) Cap FROM cd WHERE NV<>@iQuanLyId GROUP BY NV;
GO

/* ---------- 6. Chi tiết đánh giá 1 việc (tab "Điểm hiệu quả") ----------
   Vai trò người xem: NGUOILAM · QUYETDINH (người quyết định của việc, quản lý trong chuỗi
   của người làm, hoặc @iQuanTri=1) · XEM (chỉ xem).
   RS1: 1 dòng thông tin + quyền thao tác. RS2: lịch sử phúc khảo của việc. */
CREATE OR ALTER PROCEDURE dbo.sp_DG_CongViec_ChiTiet
    @iCongViecId UNIQUEIDENTIFIER,
    @iTaiKhoanId UNIQUEIDENTIFIER,
    @iQuanTri    BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @lam UNIQUEIDENTIFIER, @tt INT, @hdm FLOAT, @duAn UNIQUEIDENTIFIER, @den DATETIME, @ten NVARCHAR(MAX);
    SELECT @lam=NguoiThucHienId, @tt=TrangThaiId, @hdm=CASE WHEN GioCongDuKien>0 THEN GioCongDuKien END,
           @duAn=DuAnId, @den=DuKienDenNgay, @ten=TenCongViec
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id=@iCongViecId AND ISNULL(IsDeleted,0)=0;
    IF @lam IS NULL AND @tt IS NULL BEGIN RAISERROR(N'Không tìm thấy công việc.',16,1); RETURN; END

    DECLARE @qd UNIQUEIDENTIFIER, @nguon VARCHAR(10), @saiTQ BIT;
    SELECT @qd=NguoiDuyetHTId, @nguon=NguonDuyetHT, @saiTQ=IsSaiThamQuyen FROM dbo.fn_DG_NguoiDuyetHT(@iCongViecId);
    SELECT @qd=CASE WHEN d.NguonDuyetHT='DANHGIA' THEN d.NguoiDuyetHTId ELSE @qd END,
           @nguon=CASE WHEN d.NguonDuyetHT='DANHGIA' THEN 'DANHGIA' ELSE @nguon END
    FROM dbo.DUAN_CONGVIEC_DANHGIA d WHERE d.CongViecId=@iCongViecId;

    DECLARE @vaiTro VARCHAR(10) =
        CASE WHEN @iTaiKhoanId=@lam THEN 'NGUOILAM'
             WHEN @iTaiKhoanId=@qd OR @iQuanTri=1 OR dbo.fn_DG_LaQuanLyCua(@iTaiKhoanId,@lam)=1 THEN 'QUYETDINH'
             ELSE 'XEM' END;

    /* tham số mẫu áp cho việc */
    DECLARE @J NVARCHAR(MAX) = (
        SELECT TOP 1 c.ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH c
        OUTER APPLY (SELECT TOP 1 m.CauHinhMa FROM dbo.DUAN_QUYTHUONG_CAUHINH m
                     WHERE m.DuAnId=@duAn AND m.IsDeleted=0 AND m.HieuLucTu<=GETDATE()
                     ORDER BY m.HieuLucTu DESC, m.NgayTao DESC) pm
        WHERE c.IsDeleted=0 AND c.IsActived=1 AND c.HieuLucTu<=GETDATE() AND c.Ma IN (ISNULL(pm.CauHinhMa,'MACDINH'),'MACDINH')
        ORDER BY CASE WHEN c.Ma=ISNULL(pm.CauHinhMa,'MACDINH') THEN 0 ELSE 1 END, c.HieuLucTu DESC, c.PhienBan DESC);
    DECLARE @baoVang FLOAT = ISNULL(JSON_VALUE(@J,'$.baoVang'),0.7),
            @kMin FLOAT = ISNULL(JSON_VALUE(@J,'$.kKho.min'),1), @kMax FLOAT = ISNULL(JSON_VALUE(@J,'$.kKho.max'),1.5),
            @dcql FLOAT = ISNULL(JSON_VALUE(@J,'$.chatLuong.dieuChinhQL'),0.1),
            @w1 FLOAT = ISNULL(JSON_VALUE(@J,'$.w1'),1), @w2 FLOAT = ISNULL(JSON_VALUE(@J,'$.w2'),0),
            @pkNgay INT = ISNULL(JSON_VALUE(@J,'$.phucKhaoNgay'),10);

    DECLARE @gio FLOAT = ISNULL((SELECT SUM(ISNULL(SoGioCong,0)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId=@iCongViecId AND ISNULL(IsDeleted,0)=0),0)
                       + ISNULL((SELECT SUM(ISNULL(SoGioFix,0)) FROM dbo.DUAN_QUANLYCONGVIEC_LOI WHERE CongViecId=@iCongViecId AND ISNULL(IsDeleted,0)=0),0);

    /* điểm chính thức (chỉ việc hoàn thành) */
    CREATE TABLE #x(CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, NguoiKiemTraId UNIQUEIDENTIFIER,
        NgayHoanThanhDG DATETIME, NgayNop DATETIME, Hdm FLOAT, Htt FLOAT, GioOT FLOAT, W1 FLOAT, W2 FLOAT, HttTinh FLOAT, Base FLOAT,
        KKho DECIMAL(4,2), SoLoiNang INT, SoLoiTB INT, SoLoiNhe INT, SoLanTraVe INT, SoNgayTre INT, IsSom BIT,
        KTienDo DECIMAL(4,2), KChatLuong DECIMAL(4,2), Hhq FLOAT, CauHinhId UNIQUEIDENTIFIER, IsKhoa BIT,
        NguoiDuyetHTId UNIQUEIDENTIFIER, NguonDuyetHT VARCHAR(10), IsSaiThamQuyen BIT);
    IF @tt=6 INSERT #x EXEC dbo.sp_DG_CongViec_Tinh @iCongViecId=@iCongViecId, @iGhi=0;

    DECLARE @choPK INT = (SELECT COUNT(*) FROM dbo.HR_DANHGIA_PHUCKHAO WHERE CongViecId=@iCongViecId AND IsDeleted=0 AND TrangThai=0);

    SELECT @iCongViecId CongViecId, @ten TenCongViec, @tt TrangThaiId, CAST(CASE WHEN @tt=6 THEN 1 ELSE 0 END AS BIT) IsHoanThanh,
           @lam NguoiLamId, LTRIM(ISNULL(tl.HoLot,'')+' '+ISNULL(tl.Ten,'')) NguoiLam,
           @qd NguoiQuyetDinhId, LTRIM(ISNULL(tq.HoLot,'')+' '+ISNULL(tq.Ten,'')) NguoiQuyetDinh, @nguon NguonQuyetDinh,
           @vaiTro VaiTro,
           @hdm Hdm, ROUND(@gio,2) GioDaDung,
           CASE WHEN @hdm>0 THEN ROUND(@gio/@hdm,3) END TyLeDung, @baoVang NguongVang,
           CAST(CASE WHEN @tt<>6 AND @hdm>0 AND @gio>=@baoVang*@hdm THEN 1 ELSE 0 END AS BIT) IsCanhBaoVang,
           @den DuKienDenNgay,
           d.KKho, d.KKhoDeXuat, d.LyDoDeXuatKKho, d.NgayDeXuatKKho,
           LTRIM(ISNULL(tc.HoLot,'')+' '+ISNULL(tc.Ten,'')) NguoiChotKKho, d.NgayChotKKho,
           CAST(ISNULL(d.IsBaoVuong,0) AS BIT) IsBaoVuong, d.NoiDungBaoVuong, d.NgayBaoVuong,
           d.DieuChinhQL, d.LyDoDieuChinh, LTRIM(ISNULL(td.HoLot,'')+' '+ISNULL(td.Ten,'')) NguoiDieuChinhQL, d.NgayDieuChinhQL,
           CAST(ISNULL(d.IsKhoa,0) AS BIT) IsKhoa,
           CAST(COALESCE(x.IsSaiThamQuyen, @saiTQ, 0) AS BIT) IsSaiThamQuyen, CAST(ISNULL(d.IsXacNhanThamQuyen,0) AS BIT) IsXacNhanThamQuyen,
           @kMin KKhoMin, @kMax KKhoMax, @dcql DieuChinhMax,
           x.NgayHoanThanhDG, x.NgayNop, x.SoNgayTre, x.IsSom, x.W1, x.W2, x.HttTinh, x.Base,
           x.SoLoiNang, x.SoLoiTB, x.SoLoiNhe, x.SoLanTraVe, x.KTienDo, x.KChatLuong, x.Hhq,
           /* dự kiến cho việc chưa xong: tiến độ & chất lượng tạm = 1 */
           CASE WHEN @tt<>6 THEN ROUND((CASE WHEN @hdm IS NULL THEN @gio ELSE @w1*@hdm + @w2*@gio END) * ISNULL(d.KKho,1),2) END HhqDuKien,
           @choPK SoPhucKhaoCho,
           /* quyền thao tác */
           CAST(CASE WHEN @vaiTro='NGUOILAM' AND d.KKhoDeXuat IS NULL AND d.NgayChotKKho IS NULL AND @tt<>6 THEN 1 ELSE 0 END AS BIT) CoTheDeXuatKKho,
           CAST(CASE WHEN @vaiTro='QUYETDINH' AND ISNULL(d.IsKhoa,0)=0 THEN 1 ELSE 0 END AS BIT) CoTheChotKKho,
           CAST(CASE WHEN @vaiTro='NGUOILAM' AND @tt<>6 AND ISNULL(d.IsBaoVuong,0)=0 THEN 1 ELSE 0 END AS BIT) CoTheBaoVuong,
           CAST(CASE WHEN @vaiTro='QUYETDINH' AND @tt=6 AND ISNULL(d.IsKhoa,0)=0 THEN 1 ELSE 0 END AS BIT) CoTheDieuChinh,
           CAST(CASE WHEN @vaiTro='QUYETDINH' AND @tt=6 AND ISNULL(d.IsKhoa,0)=0 AND COALESCE(x.IsSaiThamQuyen,@saiTQ,0)=1 AND ISNULL(d.IsXacNhanThamQuyen,0)=0 THEN 1 ELSE 0 END AS BIT) CoTheXacNhanTQ,
           CAST(CASE WHEN @vaiTro='NGUOILAM' AND @tt=6 AND ISNULL(d.IsKhoa,0)=0 AND @choPK=0
                      AND DATEDIFF(DAY, x.NgayHoanThanhDG, GETDATE()) <= @pkNgay THEN 1 ELSE 0 END AS BIT) CoThePhucKhao,
           @pkNgay SoNgayPhucKhao
    FROM (SELECT 1 a) z
    LEFT JOIN dbo.DUAN_CONGVIEC_DANHGIA d ON d.CongViecId=@iCongViecId
    LEFT JOIN #x x ON x.CongViecId=@iCongViecId
    LEFT JOIN dbo.TAIKHOAN tl ON tl.Id=@lam
    LEFT JOIN dbo.TAIKHOAN tq ON tq.Id=@qd
    LEFT JOIN dbo.TAIKHOAN tc ON tc.Id=d.NguoiChotKKho
    LEFT JOIN dbo.TAIKHOAN td ON td.Id=d.NguoiDieuChinhQL;

    SELECT p.Id, p.NoiDung, p.TrangThai, p.KetLuan, p.HhqLucGui, p.HhqSauXuLy, p.NgayTao, p.NgayXuLy,
           LTRIM(ISNULL(g.HoLot,'')+' '+ISNULL(g.Ten,'')) NguoiGui, LTRIM(ISNULL(x.HoLot,'')+' '+ISNULL(x.Ten,'')) NguoiXuLy,
           CAST(CASE WHEN p.TrangThai=0 AND @vaiTro='QUYETDINH' THEN 1 ELSE 0 END AS BIT) CoTheXuLy,
           CAST(CASE WHEN p.TrangThai=0 AND p.TaiKhoanId=@iTaiKhoanId THEN 1 ELSE 0 END AS BIT) CoTheRut
    FROM dbo.HR_DANHGIA_PHUCKHAO p
    LEFT JOIN dbo.TAIKHOAN g ON g.Id=p.TaiKhoanId
    LEFT JOIN dbo.TAIKHOAN x ON x.Id=ISNULL(p.NguoiXuLyThucTe,p.NguoiXuLyId)
    WHERE p.CongViecId=@iCongViecId AND p.IsDeleted=0
    ORDER BY p.NgayTao DESC;
END
GO

/* ---------- 7. Lưu thao tác đánh giá trên 1 việc ----------
   @iHanhDong: DEXUAT_KKHO (người làm, 1 lần, trước HT) · CHOT_KKHO (người quyết định)
               BAOVUONG (người làm, trước HT) · DIEUCHINH (người quyết định, sau HT, ±dieuChinhQL, bắt buộc lý do)
               XACNHAN_TQ (người quyết định xác nhận việc tự hoàn thành / sai thẩm quyền)
               PHUCKHAO_GUI (người làm, sau HT, trong phucKhaoNgay) · PHUCKHAO_RUT (người gửi)
               PHUCKHAO_XULY (người quyết định: @iGiaTri = 1 chấp nhận / 2 không; khi chấp nhận
                              có thể kèm @iKKho, @iDieuChinh để sửa luôn)
   Việc đã khóa → từ chối. Việc hoàn thành → tính lại & lưu Hhq ngay (sp_DG_CongViec_Tinh @iGhi=1). */
CREATE OR ALTER PROCEDURE dbo.sp_DG_CongViec_Luu
    @iCongViecId  UNIQUEIDENTIFIER,
    @iTaiKhoanId  UNIQUEIDENTIFIER,
    @iUserName    VARCHAR(50) = NULL,
    @iQuanTri     BIT = 0,
    @iHanhDong    VARCHAR(20),
    @iGiaTri      DECIMAL(6,2) = NULL,
    @iKKho        DECIMAL(4,2) = NULL,
    @iDieuChinh   DECIMAL(4,2) = NULL,
    @iNoiDung     NVARCHAR(2000) = NULL,
    @iPhucKhaoId  UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @lam UNIQUEIDENTIFIER, @tt INT, @duAn UNIQUEIDENTIFIER;
    SELECT @lam=NguoiThucHienId, @tt=TrangThaiId, @duAn=DuAnId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id=@iCongViecId AND ISNULL(IsDeleted,0)=0;
    IF @tt IS NULL BEGIN RAISERROR(N'Không tìm thấy công việc.',16,1); RETURN; END
    SET @iNoiDung = NULLIF(LTRIM(RTRIM(@iNoiDung)),'');

    DECLARE @qd UNIQUEIDENTIFIER;
    SELECT @qd=NguoiDuyetHTId FROM dbo.fn_DG_NguoiDuyetHT(@iCongViecId);
    SELECT @qd=CASE WHEN NguonDuyetHT='DANHGIA' THEN NguoiDuyetHTId ELSE @qd END FROM dbo.DUAN_CONGVIEC_DANHGIA WHERE CongViecId=@iCongViecId;
    DECLARE @laLam BIT = CASE WHEN @iTaiKhoanId=@lam THEN 1 ELSE 0 END;
    DECLARE @laQD BIT = CASE WHEN @laLam=0 AND (@iTaiKhoanId=@qd OR @iQuanTri=1 OR dbo.fn_DG_LaQuanLyCua(@iTaiKhoanId,@lam)=1) THEN 1 ELSE 0 END;

    DECLARE @J NVARCHAR(MAX) = (SELECT TOP 1 ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma='MACDINH' AND IsDeleted=0 AND IsActived=1 ORDER BY HieuLucTu DESC, PhienBan DESC);
    DECLARE @kMin FLOAT = ISNULL(JSON_VALUE(@J,'$.kKho.min'),1), @kMax FLOAT = ISNULL(JSON_VALUE(@J,'$.kKho.max'),1.5),
            @dcql FLOAT = ISNULL(JSON_VALUE(@J,'$.chatLuong.dieuChinhQL'),0.1), @pkNgay INT = ISNULL(JSON_VALUE(@J,'$.phucKhaoNgay'),10);

    IF EXISTS(SELECT 1 FROM dbo.DUAN_CONGVIEC_DANHGIA WHERE CongViecId=@iCongViecId AND IsKhoa=1) AND @iHanhDong<>'PHUCKHAO_RUT'
    BEGIN RAISERROR(N'Điểm của việc này đã khóa (kỳ đã chốt), không sửa được.',16,1); RETURN; END

    DECLARE @msg NVARCHAR(400), @ls NVARCHAR(MAX), @hhq FLOAT;

    IF @iHanhDong='DEXUAT_KKHO'
    BEGIN
        IF @laLam=0 BEGIN RAISERROR(N'Chỉ người thực hiện được đề xuất hệ số độ khó.',16,1); RETURN; END
        IF @tt=6 BEGIN RAISERROR(N'Việc đã hoàn thành, không đề xuất độ khó nữa.',16,1); RETURN; END
        IF @iGiaTri IS NULL OR @iGiaTri<@kMin OR @iGiaTri>@kMax
        BEGIN SET @msg=FORMATMESSAGE(N'Hệ số độ khó phải trong khoảng %s – %s.', CONVERT(VARCHAR(10),@kMin), CONVERT(VARCHAR(10),@kMax)); RAISERROR(@msg,16,1); RETURN; END
        IF EXISTS(SELECT 1 FROM dbo.DUAN_CONGVIEC_DANHGIA WHERE CongViecId=@iCongViecId AND (KKhoDeXuat IS NOT NULL OR NgayChotKKho IS NOT NULL))
        BEGIN RAISERROR(N'Mỗi việc chỉ đề xuất độ khó 1 lần (hoặc đã được chốt).',16,1); RETURN; END
    END
    ELSE IF @iHanhDong='CHOT_KKHO'
    BEGIN
        IF @laQD=0 BEGIN RAISERROR(N'Chỉ người quyết định / quản lý của người làm được chốt độ khó.',16,1); RETURN; END
        IF @iGiaTri IS NULL OR @iGiaTri<@kMin OR @iGiaTri>@kMax
        BEGIN SET @msg=FORMATMESSAGE(N'Hệ số độ khó phải trong khoảng %s – %s.', CONVERT(VARCHAR(10),@kMin), CONVERT(VARCHAR(10),@kMax)); RAISERROR(@msg,16,1); RETURN; END
    END
    ELSE IF @iHanhDong='BAOVUONG'
    BEGIN
        IF @laLam=0 BEGIN RAISERROR(N'Chỉ người thực hiện được báo vướng.',16,1); RETURN; END
        IF @tt=6 BEGIN RAISERROR(N'Việc đã hoàn thành.',16,1); RETURN; END
        IF @iNoiDung IS NULL BEGIN RAISERROR(N'Cần ghi nội dung vướng mắc.',16,1); RETURN; END
    END
    ELSE IF @iHanhDong='DIEUCHINH'
    BEGIN
        IF @laQD=0 BEGIN RAISERROR(N'Chỉ người quyết định / quản lý của người làm được điều chỉnh.',16,1); RETURN; END
        IF @tt<>6 BEGIN RAISERROR(N'Chỉ điều chỉnh chất lượng sau khi việc hoàn thành.',16,1); RETURN; END
        IF @iGiaTri IS NULL OR ABS(@iGiaTri)>@dcql + 0.0001
        BEGIN SET @msg=FORMATMESSAGE(N'Mức điều chỉnh chất lượng trong khoảng ±%s.', CONVERT(VARCHAR(10),@dcql)); RAISERROR(@msg,16,1); RETURN; END
        IF @iNoiDung IS NULL AND @iGiaTri<>0 BEGIN RAISERROR(N'Cần ghi lý do điều chỉnh.',16,1); RETURN; END
    END
    ELSE IF @iHanhDong='XACNHAN_TQ'
    BEGIN
        IF @laQD=0 BEGIN RAISERROR(N'Chỉ người quyết định / quản lý của người làm được xác nhận.',16,1); RETURN; END
        IF @tt<>6 BEGIN RAISERROR(N'Việc chưa hoàn thành.',16,1); RETURN; END
    END
    ELSE IF @iHanhDong='PHUCKHAO_GUI'
    BEGIN
        IF @laLam=0 BEGIN RAISERROR(N'Chỉ người thực hiện được phúc khảo điểm của mình.',16,1); RETURN; END
        IF @tt<>6 BEGIN RAISERROR(N'Chỉ phúc khảo việc đã hoàn thành.',16,1); RETURN; END
        IF @iNoiDung IS NULL BEGIN RAISERROR(N'Cần ghi nội dung phúc khảo.',16,1); RETURN; END
        IF EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_PHUCKHAO WHERE CongViecId=@iCongViecId AND IsDeleted=0 AND TrangThai=0)
        BEGIN RAISERROR(N'Việc này đang có phúc khảo chờ xử lý.',16,1); RETURN; END
    END
    ELSE IF @iHanhDong='PHUCKHAO_RUT'
    BEGIN
        IF NOT EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_PHUCKHAO WHERE Id=@iPhucKhaoId AND CongViecId=@iCongViecId AND TaiKhoanId=@iTaiKhoanId AND TrangThai=0 AND IsDeleted=0)
        BEGIN RAISERROR(N'Không tìm thấy phúc khảo đang chờ của bạn.',16,1); RETURN; END
    END
    ELSE IF @iHanhDong='PHUCKHAO_XULY'
    BEGIN
        IF @laQD=0 BEGIN RAISERROR(N'Chỉ người quyết định / quản lý của người làm được xử lý phúc khảo.',16,1); RETURN; END
        IF NOT EXISTS(SELECT 1 FROM dbo.HR_DANHGIA_PHUCKHAO WHERE Id=@iPhucKhaoId AND CongViecId=@iCongViecId AND TrangThai=0 AND IsDeleted=0)
        BEGIN RAISERROR(N'Phúc khảo không còn ở trạng thái chờ.',16,1); RETURN; END
        IF @iGiaTri NOT IN (1,2) BEGIN RAISERROR(N'Kết quả xử lý không hợp lệ.',16,1); RETURN; END
        IF @iNoiDung IS NULL BEGIN RAISERROR(N'Cần ghi kết luận phúc khảo.',16,1); RETURN; END
        IF @iGiaTri=1 AND @iKKho IS NOT NULL AND (@iKKho<@kMin OR @iKKho>@kMax)
        BEGIN SET @msg=FORMATMESSAGE(N'Hệ số độ khó phải trong khoảng %s – %s.', CONVERT(VARCHAR(10),@kMin), CONVERT(VARCHAR(10),@kMax)); RAISERROR(@msg,16,1); RETURN; END
        IF @iGiaTri=1 AND @iDieuChinh IS NOT NULL AND ABS(@iDieuChinh)>@dcql + 0.0001
        BEGIN SET @msg=FORMATMESSAGE(N'Mức điều chỉnh chất lượng trong khoảng ±%s.', CONVERT(VARCHAR(10),@dcql)); RAISERROR(@msg,16,1); RETURN; END
    END
    ELSE BEGIN RAISERROR(N'Thao tác không hợp lệ.',16,1); RETURN; END

    /* điểm hiện tại (để lưu vào phúc khảo) */
    CREATE TABLE #x(CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, NguoiKiemTraId UNIQUEIDENTIFIER,
        NgayHoanThanhDG DATETIME, NgayNop DATETIME, Hdm FLOAT, Htt FLOAT, GioOT FLOAT, W1 FLOAT, W2 FLOAT, HttTinh FLOAT, Base FLOAT,
        KKho DECIMAL(4,2), SoLoiNang INT, SoLoiTB INT, SoLoiNhe INT, SoLanTraVe INT, SoNgayTre INT, IsSom BIT,
        KTienDo DECIMAL(4,2), KChatLuong DECIMAL(4,2), Hhq FLOAT, CauHinhId UNIQUEIDENTIFIER, IsKhoa BIT,
        NguoiDuyetHTId UNIQUEIDENTIFIER, NguonDuyetHT VARCHAR(10), IsSaiThamQuyen BIT);
    IF @tt=6
    BEGIN
        INSERT #x EXEC dbo.sp_DG_CongViec_Tinh @iCongViecId=@iCongViecId, @iGhi=0;
        SELECT @hhq=Hhq FROM #x;
        IF @iHanhDong='PHUCKHAO_GUI'
           AND DATEDIFF(DAY,(SELECT NgayHoanThanhDG FROM #x),GETDATE()) > @pkNgay
        BEGIN SET @msg=FORMATMESSAGE(N'Đã quá %d ngày kể từ khi hoàn thành, không phúc khảo được.', @pkNgay); RAISERROR(@msg,16,1); RETURN; END
    END

    BEGIN TRAN;
    IF NOT EXISTS(SELECT 1 FROM dbo.DUAN_CONGVIEC_DANHGIA WHERE CongViecId=@iCongViecId)
        INSERT dbo.DUAN_CONGVIEC_DANHGIA(CongViecId, DuAnId, TaiKhoanId) VALUES(@iCongViecId, @duAn, @lam);

    IF @iHanhDong='DEXUAT_KKHO'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET KKhoDeXuat=@iGiaTri, LyDoDeXuatKKho=@iNoiDung, NgayDeXuatKKho=GETDATE() WHERE CongViecId=@iCongViecId;
        SET @ls = N'Đề xuất hệ số độ khó ' + CONVERT(VARCHAR(10),@iGiaTri) + ISNULL(N' — ' + @iNoiDung, N'');
    END
    ELSE IF @iHanhDong='CHOT_KKHO'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET KKho=@iGiaTri, NguoiChotKKho=@iTaiKhoanId, NgayChotKKho=GETDATE() WHERE CongViecId=@iCongViecId;
        SET @ls = N'Chốt hệ số độ khó ' + CONVERT(VARCHAR(10),@iGiaTri) + ISNULL(N' — ' + @iNoiDung, N'');
    END
    ELSE IF @iHanhDong='BAOVUONG'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET IsBaoVuong=1, NgayBaoVuong=GETDATE(), NoiDungBaoVuong=@iNoiDung WHERE CongViecId=@iCongViecId;
        SET @ls = N'Báo vướng: ' + @iNoiDung;
    END
    ELSE IF @iHanhDong='DIEUCHINH'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET DieuChinhQL=NULLIF(@iGiaTri,0), LyDoDieuChinh=@iNoiDung, NguoiDieuChinhQL=@iTaiKhoanId, NgayDieuChinhQL=GETDATE() WHERE CongViecId=@iCongViecId;
        SET @ls = N'Điều chỉnh K chất lượng ' + CASE WHEN @iGiaTri>0 THEN '+' ELSE '' END + CONVERT(VARCHAR(10),@iGiaTri) + ISNULL(N' — ' + @iNoiDung, N'');
    END
    ELSE IF @iHanhDong='XACNHAN_TQ'
    BEGIN
        UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET IsXacNhanThamQuyen=1, NguoiXacNhanTQ=@iUserName, NgayXacNhanTQ=GETDATE() WHERE CongViecId=@iCongViecId;
        SET @ls = N'Xác nhận thẩm quyền hoàn thành' + ISNULL(N' — ' + @iNoiDung, N'');
    END
    ELSE IF @iHanhDong='PHUCKHAO_GUI'
    BEGIN
        INSERT dbo.HR_DANHGIA_PHUCKHAO(CongViecId,TaiKhoanId,NguoiXuLyId,NoiDung,HhqLucGui) VALUES(@iCongViecId,@iTaiKhoanId,@qd,@iNoiDung,@hhq);
        SET @ls = N'Gửi phúc khảo: ' + @iNoiDung;
    END
    ELSE IF @iHanhDong='PHUCKHAO_RUT'
    BEGIN
        UPDATE dbo.HR_DANHGIA_PHUCKHAO SET TrangThai=3, NgayXuLy=GETDATE(), NguoiXuLyThucTe=@iTaiKhoanId WHERE Id=@iPhucKhaoId;
        SET @ls = N'Rút phúc khảo';
    END
    ELSE IF @iHanhDong='PHUCKHAO_XULY'
    BEGIN
        IF @iGiaTri=1 AND @iKKho IS NOT NULL
            UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET KKho=@iKKho, NguoiChotKKho=@iTaiKhoanId, NgayChotKKho=GETDATE() WHERE CongViecId=@iCongViecId;
        IF @iGiaTri=1 AND @iDieuChinh IS NOT NULL
            UPDATE dbo.DUAN_CONGVIEC_DANHGIA SET DieuChinhQL=NULLIF(@iDieuChinh,0), LyDoDieuChinh=N'Phúc khảo: ' + @iNoiDung, NguoiDieuChinhQL=@iTaiKhoanId, NgayDieuChinhQL=GETDATE() WHERE CongViecId=@iCongViecId;
        UPDATE dbo.HR_DANHGIA_PHUCKHAO SET TrangThai=CAST(@iGiaTri AS TINYINT), KetLuan=@iNoiDung, NguoiXuLyThucTe=@iTaiKhoanId, NgayXuLy=GETDATE() WHERE Id=@iPhucKhaoId;
        SET @ls = CASE WHEN @iGiaTri=1 THEN N'Chấp nhận phúc khảo' ELSE N'Không chấp nhận phúc khảo' END
                + ISNULL(N' (K khó ' + CONVERT(VARCHAR(10),@iKKho) + N')', N'')
                + ISNULL(N' (điều chỉnh CL ' + CONVERT(VARCHAR(10),@iDieuChinh) + N')', N'')
                + N' — ' + @iNoiDung;
    END

    INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU(Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy, CreatedDate)
    VALUES(NEWID(), @iCongViecId, @tt, @tt, @lam, LEFT(N'[DANHGIA] ' + @ls, 4000), @iTaiKhoanId, GETDATE());
    COMMIT;

    /* việc hoàn thành: tính lại & lưu Hhq ngay */
    IF @tt=6
    BEGIN
        DELETE #x;
        INSERT #x EXEC dbo.sp_DG_CongViec_Tinh @iCongViecId=@iCongViecId, @iGhi=1, @iNguoiTinh=@iUserName;
        IF @iHanhDong='PHUCKHAO_XULY'
            UPDATE dbo.HR_DANHGIA_PHUCKHAO SET HhqSauXuLy=(SELECT Hhq FROM #x) WHERE Id=@iPhucKhaoId;
    END

    EXEC dbo.sp_DG_CongViec_ChiTiet @iCongViecId=@iCongViecId, @iTaiKhoanId=@iTaiKhoanId, @iQuanTri=@iQuanTri;
END
GO

/* ---------- 8. Màn "Hiệu quả của tôi" ----------
   Xem được: chính mình · cấp dưới trong chuỗi quản lý · mọi người nếu @iQuanTri=1.
   RS1: danh sách người được xem. RS2: bảng kê việc hoàn thành trong kỳ của người được xem.
   RS3: việc đang làm của người đó kèm cảnh báo vàng. RS4: phúc khảo chờ NGƯỜI XEM xử lý.
   Điểm kỳ (HS, xếp loại) do service gọi tiếp sp_DG_Ky_Tinh @iGhi=0 @iTaiKhoanId. */
CREATE OR ALTER PROCEDURE dbo.sp_DG_CaNhan_GetDashboard
    @iTaiKhoanId    UNIQUEIDENTIFIER,
    @iXemTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iTuNgay        DATE,
    @iDenNgay       DATE,
    @iQuanTri       BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET @iXemTaiKhoanId = ISNULL(@iXemTaiKhoanId, @iTaiKhoanId);
    IF @iXemTaiKhoanId<>@iTaiKhoanId AND @iQuanTri=0 AND dbo.fn_DG_LaQuanLyCua(@iTaiKhoanId,@iXemTaiKhoanId)=0
    BEGIN RAISERROR(N'Bạn chỉ xem được kết quả của mình và nhân viên mình quản lý.',16,1); RETURN; END

    /* RS1 */
    SELECT t.Id TaiKhoanId, LTRIM(ISNULL(t.HoLot,'')+' '+ISNULL(t.Ten,'')) HoTen, t.UserName,
           CAST(CASE WHEN t.Id=@iTaiKhoanId THEN 1 ELSE 0 END AS BIT) LaToi, ISNULL(c.Cap,0) Cap
    FROM dbo.TAIKHOAN t
    LEFT JOIN dbo.fn_DG_CapDuoi(@iTaiKhoanId) c ON c.TaiKhoanId=t.Id
    WHERE ISNULL(t.IsDeleted,0)=0
      AND (t.Id=@iTaiKhoanId OR c.TaiKhoanId IS NOT NULL
           OR (@iQuanTri=1 AND ISNULL(t.IsActived,1)=1
               AND EXISTS(SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.NguoiThucHienId=t.Id AND ISNULL(v.IsDeleted,0)=0)))
    ORDER BY CASE WHEN t.Id=@iTaiKhoanId THEN 0 ELSE 1 END, ISNULL(c.Cap,9), t.Ten, t.HoLot;

    /* RS2 */
    CREATE TABLE #x(CongViecId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, NguoiKiemTraId UNIQUEIDENTIFIER,
        NgayHoanThanhDG DATETIME, NgayNop DATETIME, Hdm FLOAT, Htt FLOAT, GioOT FLOAT, W1 FLOAT, W2 FLOAT, HttTinh FLOAT, Base FLOAT,
        KKho DECIMAL(4,2), SoLoiNang INT, SoLoiTB INT, SoLoiNhe INT, SoLanTraVe INT, SoNgayTre INT, IsSom BIT,
        KTienDo DECIMAL(4,2), KChatLuong DECIMAL(4,2), Hhq FLOAT, CauHinhId UNIQUEIDENTIFIER, IsKhoa BIT,
        NguoiDuyetHTId UNIQUEIDENTIFIER, NguonDuyetHT VARCHAR(10), IsSaiThamQuyen BIT);
    INSERT #x EXEC dbo.sp_DG_CongViec_Tinh @iTuNgay=@iTuNgay, @iDenNgay=@iDenNgay, @iGhi=0;

    SELECT x.CongViecId, v.TenCongViec, da.MaDuAn, da.TenDuAn, x.NgayHoanThanhDG, x.NgayNop, v.DuKienDenNgay,
           x.Hdm, x.Htt, x.GioOT, x.KKho, x.SoNgayTre, x.IsSom, x.SoLoiNang+x.SoLoiTB+x.SoLoiNhe SoLoi, x.SoLanTraVe,
           x.KTienDo, x.KChatLuong, x.Hhq, x.IsKhoa, x.IsSaiThamQuyen, x.NguonDuyetHT,
           LTRIM(ISNULL(q.HoLot,'')+' '+ISNULL(q.Ten,'')) NguoiQuyetDinh,
           CAST(ISNULL(d.IsBaoVuong,0) AS BIT) IsBaoVuong, d.DieuChinhQL,
           pk.TrangThai PhucKhaoTrangThai
    FROM #x x
    JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id=x.CongViecId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id=x.DuAnId
    LEFT JOIN dbo.TAIKHOAN q ON q.Id=x.NguoiDuyetHTId
    LEFT JOIN dbo.DUAN_CONGVIEC_DANHGIA d ON d.CongViecId=x.CongViecId
    OUTER APPLY (SELECT TOP 1 p.TrangThai FROM dbo.HR_DANHGIA_PHUCKHAO p WHERE p.CongViecId=x.CongViecId AND p.IsDeleted=0 ORDER BY p.NgayTao DESC) pk
    WHERE x.TaiKhoanId=@iXemTaiKhoanId
    ORDER BY x.NgayHoanThanhDG DESC;

    /* RS3 */
    DECLARE @J NVARCHAR(MAX) = (SELECT TOP 1 ThamSoJson FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma='MACDINH' AND IsDeleted=0 AND IsActived=1 ORDER BY HieuLucTu DESC, PhienBan DESC);
    DECLARE @baoVang FLOAT = ISNULL(JSON_VALUE(@J,'$.baoVang'),0.7);
    SELECT v.Id CongViecId, v.TenCongViec, da.MaDuAn, v.TrangThaiId, v.DuKienDenNgay,
           CASE WHEN v.GioCongDuKien>0 THEN v.GioCongDuKien END Hdm, ROUND(g.Gio,2) GioDaDung,
           CASE WHEN v.GioCongDuKien>0 THEN ROUND(g.Gio/v.GioCongDuKien,3) END TyLeDung,
           CAST(CASE WHEN v.GioCongDuKien>0 AND g.Gio>=@baoVang*v.GioCongDuKien THEN 1 ELSE 0 END AS BIT) IsCanhBaoVang,
           CAST(CASE WHEN v.DuKienDenNgay IS NOT NULL AND CAST(v.DuKienDenNgay AS DATE)<CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END AS BIT) IsQuaHan,
           d.KKho, d.KKhoDeXuat, CAST(ISNULL(d.IsBaoVuong,0) AS BIT) IsBaoVuong
    FROM dbo.DUAN_QUANLYCONGVIEC v
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id=v.DuAnId
    LEFT JOIN dbo.DUAN_CONGVIEC_DANHGIA d ON d.CongViecId=v.Id
    CROSS APPLY (SELECT ISNULL((SELECT SUM(ISNULL(c.SoGioCong,0)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId=v.Id AND ISNULL(c.IsDeleted,0)=0),0)
                      + ISNULL((SELECT SUM(ISNULL(l.SoGioFix,0)) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId=v.Id AND ISNULL(l.IsDeleted,0)=0),0) Gio) g
    WHERE ISNULL(v.IsDeleted,0)=0 AND v.NguoiThucHienId=@iXemTaiKhoanId AND v.TrangThaiId IN (2,3,4,5) AND ISNULL(v.IsXacNhan,0)=1
    ORDER BY CASE WHEN v.GioCongDuKien>0 AND g.Gio>=@baoVang*v.GioCongDuKien THEN 0 ELSE 1 END, v.DuKienDenNgay;

    /* RS4 */
    SELECT p.Id PhucKhaoId, p.CongViecId, v.TenCongViec, da.MaDuAn, p.NoiDung, p.HhqLucGui, p.NgayTao,
           LTRIM(ISNULL(g.HoLot,'')+' '+ISNULL(g.Ten,'')) NguoiGui
    FROM dbo.HR_DANHGIA_PHUCKHAO p
    JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id=p.CongViecId
    LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id=v.DuAnId
    LEFT JOIN dbo.TAIKHOAN g ON g.Id=p.TaiKhoanId
    WHERE p.IsDeleted=0 AND p.TrangThai=0
      AND (p.NguoiXuLyId=@iTaiKhoanId OR dbo.fn_DG_LaQuanLyCua(@iTaiKhoanId,p.TaiKhoanId)=1)
    ORDER BY p.NgayTao;
END
GO

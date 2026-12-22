/* ===== ĐÃ CHẠY PROD 30/11/2026 (phiên chính) — PROD giống hệt DEV, KHÔNG chạy lại ===== */
/* =====================================================================
   GAP #2 — Phép tồn luỹ kế (số dư phép có mang sang năm sau).
   Hệ thống hiện chỉ tính phép CÒN LẠI trong NĂM (sp_NS_NGHIPHEP_GetThoiGianNghiPhepConLai),
   chưa có "tồn đầu kỳ" mang sang. Bổ sung: bảng tồn đầu kỳ + SP danh sách luỹ kế + lưu + kết chuyển năm.
   Đơn vị: GIỜ (như NS_NGHIPHEP.GioHuongLuong + GioKhongHuongLuong; 1 ngày = 8 giờ).
   UserId = TAIKHOAN.Id (NS_NGHIPHEP.UserId). TAIKHOAN.NhanSuId → THONGTINNHANSU.Id.
   Tạo DEV trước; PROD *** CHỜ DUYỆT ***. 30/11/2026.
   ===================================================================== */

IF OBJECT_ID('dbo.HR_PHEP_TONDAUKY','U') IS NULL
BEGIN
  CREATE TABLE dbo.HR_PHEP_TONDAUKY (
    Id          UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_PHEP_TONDAUKY PRIMARY KEY DEFAULT NEWID(),
    UserId      UNIQUEIDENTIFIER NOT NULL,   -- = TAIKHOAN.Id
    Nam         INT NOT NULL,
    LoaiPhepId  UNIQUEIDENTIFIER NOT NULL,
    SoDauKy     FLOAT NOT NULL DEFAULT(0),    -- giờ phép tồn mang sang đầu năm
    GhiChu      NVARCHAR(500) NULL,
    NgayTao     DATETIME NOT NULL DEFAULT(GETDATE()),
    NguoiTao    NVARCHAR(256) NULL,
    NgaySua     DATETIME NULL,
    NguoiSua    NVARCHAR(256) NULL,
    IsDeleted   BIT NOT NULL DEFAULT(0)
  );
  CREATE UNIQUE INDEX UX_HR_PHEP_TONDAUKY ON dbo.HR_PHEP_TONDAUKY(UserId,Nam,LoaiPhepId) WHERE IsDeleted=0;
END
GO

/* Danh sách phép luỹ kế: tồn đầu kỳ + mức năm - đã nghỉ - đang xử lý = còn lại.
   1 dòng / (nhân sự × loại phép). Lọc năm/loại phép/đơn vị/phòng ban/từ khoá, phân trang. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_PhepTon_DanhSach
    @Nam INT,
    @LoaiPhepId UNIQUEIDENTIFIER = NULL,
    @DonViId UNIQUEIDENTIFIER = NULL,
    @PhongBanId UNIQUEIDENTIFIER = NULL,
    @Keyword NVARCHAR(256) = NULL,
    @PageIndex INT = 1,
    @PageSize INT = 20
AS
BEGIN
  SET NOCOUNT ON;
  IF @PageIndex < 1 SET @PageIndex = 1;
  IF @PageSize < 1 SET @PageSize = 20;

  ;WITH NS AS (
    -- Nghỉ phép gắn theo TAIKHOAN (NS_NGHIPHEP.UserId = TAIKHOAN.Id); tên lấy từ HoLot + Ten
    SELECT tk.Id AS UserId, tk.MaNV AS MaNhanSu,
           LTRIM(RTRIM(ISNULL(tk.HoLot,N'')+N' '+ISNULL(tk.Ten,N''))) AS HoTen,
           tk.PhongBanId, tk.DonViId
    FROM dbo.TAIKHOAN tk
    WHERE ISNULL(tk.IsDeleted,0)=0 AND ISNULL(tk.IsActived,1)=1
      AND (@DonViId IS NULL OR tk.DonViId=@DonViId)
      AND (@PhongBanId IS NULL OR tk.PhongBanId=@PhongBanId)
      AND (@Keyword IS NULL OR (ISNULL(tk.HoLot,N'')+N' '+ISNULL(tk.Ten,N'')) LIKE N'%'+@Keyword+N'%' OR tk.MaNV LIKE N'%'+@Keyword+N'%')
  ),
  DaNghi AS (
    SELECT np.UserId, np.LoaiPhepId,
           SUM(CASE WHEN np.TrangThaiDuyetId=2 THEN np.GioHuongLuong+np.GioKhongHuongLuong ELSE 0 END) AS DaNghi,
           SUM(CASE WHEN np.TrangThaiDuyetId IN (0,1) THEN np.GioHuongLuong+np.GioKhongHuongLuong ELSE 0 END) AS DangXuLy
    FROM dbo.NS_NGHIPHEP np
    WHERE np.IsDeleted=0 AND np.TrangThaiDuyetId<>3 AND YEAR(np.TuNgay)=@Nam
    GROUP BY np.UserId, np.LoaiPhepId
  ),
  KQ AS (
    SELECT NS.UserId, NS.MaNhanSu, NS.HoTen, NS.PhongBanId, NS.DonViId,
           LP.Id AS LoaiPhepId, LP.TenGoi AS TenLoaiPhep, LP.ThoiGianNghiToiDa1Nam AS MucNam,
           ISNULL(tk.SoDauKy,0) AS TonDauKy,
           ISNULL(dn.DaNghi,0) AS DaNghi, ISNULL(dn.DangXuLy,0) AS DangXuLy,
           (ISNULL(tk.SoDauKy,0) + LP.ThoiGianNghiToiDa1Nam - ISNULL(dn.DaNghi,0) - ISNULL(dn.DangXuLy,0)) AS ConLai
    FROM NS
    CROSS JOIN dbo.DM_LOAIPHEP LP
    LEFT JOIN dbo.HR_PHEP_TONDAUKY tk ON tk.UserId=NS.UserId AND tk.Nam=@Nam AND tk.LoaiPhepId=LP.Id AND tk.IsDeleted=0
    LEFT JOIN DaNghi dn ON dn.UserId=NS.UserId AND dn.LoaiPhepId=LP.Id
    WHERE LP.IsDeleted=0 AND LP.IsActived=1
      AND (@LoaiPhepId IS NULL OR LP.Id=@LoaiPhepId)
  )
  SELECT *, (SELECT COUNT(*) FROM KQ) AS TongSo
  FROM KQ
  ORDER BY HoTen, TenLoaiPhep
  OFFSET (@PageIndex-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* Lưu (set/sửa) tồn đầu kỳ cho 1 nhân sự · năm · loại phép */
CREATE OR ALTER PROCEDURE dbo.sp_HR_PhepTon_Save
    @UserId UNIQUEIDENTIFIER, @Nam INT, @LoaiPhepId UNIQUEIDENTIFIER,
    @SoDauKy FLOAT, @GhiChu NVARCHAR(500)=NULL, @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  BEGIN TRY
    IF EXISTS (SELECT 1 FROM dbo.HR_PHEP_TONDAUKY WHERE UserId=@UserId AND Nam=@Nam AND LoaiPhepId=@LoaiPhepId AND IsDeleted=0)
      UPDATE dbo.HR_PHEP_TONDAUKY SET SoDauKy=@SoDauKy, GhiChu=@GhiChu, NgaySua=GETDATE(), NguoiSua=@NguoiThaoTac
        WHERE UserId=@UserId AND Nam=@Nam AND LoaiPhepId=@LoaiPhepId AND IsDeleted=0;
    ELSE
      INSERT dbo.HR_PHEP_TONDAUKY (Id,UserId,Nam,LoaiPhepId,SoDauKy,GhiChu,NgayTao,NguoiTao,IsDeleted)
      VALUES (NEWID(),@UserId,@Nam,@LoaiPhepId,@SoDauKy,@GhiChu,GETDATE(),@NguoiThaoTac,0);
    SELECT 1 AS Success, N'Đã lưu tồn đầu kỳ' AS [Message];
  END TRY
  BEGIN CATCH SELECT 0 AS Success, ERROR_MESSAGE() AS [Message]; END CATCH
END
GO

/* Kết chuyển cuối năm: lấy số CÒN LẠI của @NamNguon (tồn đầu kỳ + mức năm - đã nghỉ duyệt)
   làm TỒN ĐẦU KỲ của @NamDich. Chỉ kết chuyển loại phép năm (vd "Có phép"); không âm. */
CREATE OR ALTER PROCEDURE dbo.sp_HR_PhepTon_KetChuyen
    @NamNguon INT, @NamDich INT, @LoaiPhepId UNIQUEIDENTIFIER = NULL, @NguoiThaoTac NVARCHAR(256)=N'system'
AS
BEGIN
  SET NOCOUNT ON;
  BEGIN TRY
    ;WITH DaNghi AS (
      SELECT np.UserId, np.LoaiPhepId,
             SUM(CASE WHEN np.TrangThaiDuyetId=2 THEN np.GioHuongLuong+np.GioKhongHuongLuong ELSE 0 END) AS DaNghi
      FROM dbo.NS_NGHIPHEP np WHERE np.IsDeleted=0 AND np.TrangThaiDuyetId<>3 AND YEAR(np.TuNgay)=@NamNguon
      GROUP BY np.UserId, np.LoaiPhepId
    ),
    ConLai AS (
      SELECT tk.Id AS UserId, LP.Id AS LoaiPhepId,
             CASE WHEN (ISNULL(dk.SoDauKy,0)+LP.ThoiGianNghiToiDa1Nam-ISNULL(dn.DaNghi,0)) < 0 THEN 0
                  ELSE (ISNULL(dk.SoDauKy,0)+LP.ThoiGianNghiToiDa1Nam-ISNULL(dn.DaNghi,0)) END AS ConLai
      FROM dbo.TAIKHOAN tk
      CROSS JOIN dbo.DM_LOAIPHEP LP
      LEFT JOIN dbo.HR_PHEP_TONDAUKY dk ON dk.UserId=tk.Id AND dk.Nam=@NamNguon AND dk.LoaiPhepId=LP.Id AND dk.IsDeleted=0
      LEFT JOIN DaNghi dn ON dn.UserId=tk.Id AND dn.LoaiPhepId=LP.Id
      WHERE ISNULL(tk.IsDeleted,0)=0 AND ISNULL(tk.IsActived,1)=1 AND LP.IsDeleted=0 AND LP.IsActived=1
        AND (@LoaiPhepId IS NULL OR LP.Id=@LoaiPhepId)
    )
    MERGE dbo.HR_PHEP_TONDAUKY AS t
    USING (SELECT UserId, LoaiPhepId, ConLai FROM ConLai WHERE ConLai > 0) AS s
      ON t.UserId=s.UserId AND t.Nam=@NamDich AND t.LoaiPhepId=s.LoaiPhepId AND t.IsDeleted=0
    WHEN MATCHED THEN UPDATE SET SoDauKy=s.ConLai, GhiChu=N'Kết chuyển từ năm '+CAST(@NamNguon AS NVARCHAR(4)), NgaySua=GETDATE(), NguoiSua=@NguoiThaoTac
    WHEN NOT MATCHED THEN INSERT (Id,UserId,Nam,LoaiPhepId,SoDauKy,GhiChu,NgayTao,NguoiTao,IsDeleted)
      VALUES (NEWID(),s.UserId,@NamDich,s.LoaiPhepId,s.ConLai,N'Kết chuyển từ năm '+CAST(@NamNguon AS NVARCHAR(4)),GETDATE(),@NguoiThaoTac,0);
    SELECT 1 AS Success, CONCAT(N'Đã kết chuyển ', @@ROWCOUNT, N' dòng từ năm ', @NamNguon, N' sang ', @NamDich) AS [Message];
  END TRY
  BEGIN CATCH SELECT 0 AS Success, ERROR_MESSAGE() AS [Message]; END CATCH
END
GO

/* =====================================================================================================
   KIỂM TRA UỶ QUYỀN SAU DEPLOY (06/12/2026) — CHỈ ĐỌC, chạy được trên DEV hoặc PROD, không ghi gì.
   Thiết kế: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md (mục 9 «Kịch bản thử sau deploy»).
   Cách dùng: làm từng bước thử trên giao diện rồi chạy khối tương ứng; đặt @A = UserName người uỷ quyền,
   @B = UserName người nhận.
   ===================================================================================================== */
SET NOCOUNT ON;
DECLARE @A NVARCHAR(100) = N'ceo';      -- người uỷ quyền
DECLARE @B NVARCHAR(100) = N'';         -- người nhận (điền UserName thật)
DECLARE @IdA UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @A);
DECLARE @IdB UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @B);

/* 1. Uỷ quyền A → B (mới nhất trước) + tình trạng hiệu lực hôm nay */
SELECT CAST(U.Id AS VARCHAR(36)) AS Id, U.ToanBo, U.ChoLamThay, U.TuNgay, U.DenNgay, U.TrangThai, U.LyDo,
       CASE WHEN U.TrangThai = 0 THEN N'Đã thu hồi'
            WHEN CAST(GETDATE() AS DATE) < U.TuNgay THEN N'Chưa đến ngày'
            WHEN U.DenNgay IS NOT NULL AND CAST(GETDATE() AS DATE) > U.DenNgay THEN N'Hết hạn'
            ELSE N'Đang hiệu lực' END AS TinhTrang,
       (SELECT COUNT(*) FROM dbo.HT_UYQUYEN_PHAMVI P WHERE P.UyQuyenId = U.Id) AS SoManPhamVi, U.NgayTao
FROM dbo.HT_UYQUYEN U
WHERE U.NguoiUyQuyenId = @IdA AND U.NguoiNhanId = @IdB AND U.IsDeleted = 0
ORDER BY U.NgayTao DESC;

/* 2. Lịch sử uỷ quyền (TAO / SUA / THUHOI / TRALAI) */
SELECT L.HanhDong, L.NguoiThucHien, L.ThoiGian, CAST(L.UyQuyenId AS VARCHAR(36)) AS UyQuyenId
FROM dbo.HT_UYQUYEN_LICHSU L
JOIN dbo.HT_UYQUYEN U ON U.Id = L.UyQuyenId
WHERE U.NguoiUyQuyenId = @IdA AND U.NguoiNhanId = @IdB
ORDER BY L.ThoiGian DESC;

/* 3. Quyền của B: số màn theo vai trò riêng + số màn NHẬN QUA UỶ QUYỀN đang hiệu lực (sau khi uỷ quyền phải > 0; thu hồi/hết hạn → 0) */
SELECT N'Vai trò riêng' AS Nguon, COUNT(*) AS SoMan FROM dbo.fn_HT_UYQUYEN_QuyenVaiTro(@IdB)
UNION ALL
SELECT N'Nhận qua uỷ quyền (đang hiệu lực)', COUNT(*) FROM dbo.fn_HT_UYQUYEN_QuyenNhan(@IdB, NULL);

/* 4. Nhật ký «làm thay» của B (BATDAU / THAOTAC / TUCHOI / KETTHUC): người thật + người được làm thay + đường dẫn */
SELECT TOP 100 N.ThoiGian, N.HanhDong, N.NguoiThucHien AS NguoiThat, N.LamThayCho, N.DuongDan, N.PhanHe, N.IP
FROM dbo.HT_UYQUYEN_NHATKY N
WHERE N.NguoiThucHienId = @IdB
ORDER BY N.ThoiGian DESC;

/* 5. Thông báo chuông gửi cho B về uỷ quyền */
SELECT TOP 20 T.NgayTao, T.TieuDe, T.Url, T.DaDoc
FROM dbo.DUAN_THONGBAO_NHACVIEC T
WHERE T.UserId = @IdB AND T.NoiDung LIKE N'%UYQUYEN|%'
ORDER BY T.NgayTao DESC;

/* 6. An toàn: không ai nhận uỷ quyền các màn quản trị (phải 0 dòng) */
SELECT CAST(P.UyQuyenId AS VARCHAR(36)) AS UyQuyenId, P.ControllerName
FROM dbo.HT_UYQUYEN_PHAMVI P
WHERE EXISTS (SELECT 1 FROM dbo.fn_HT_UYQUYEN_LoaiTru() X WHERE X.ControllerName = P.ControllerName);

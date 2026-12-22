/* =====================================================================================
   14/12/2026 — Rà chậm QLCV (P2-A tiếp): sp_QCV_DUYET_GioCuaToi (dải «Giờ chờ tôi duyệt» ở Xử lý nhanh / Việc của tôi)
   Trước: gọi hàm vô hướng dbo.fn_QCV_DuocDuyetGio HAI lần mỗi dòng (mỗi lần đọc lại CHITIET + CV + DA + TAIKHOAN) → PROD hieutc 1,8 s, sontc 0,8 s.
   Sau: cùng điều kiện quyền viết thẳng trong truy vấn (một lần mỗi dòng, dạng tập hợp). Hàm fn_QCV_DuocDuyetGio GIỮ NGUYÊN (nơi khác còn dùng).
   Điều kiện quyền y hệt hàm: ceo → 1 · người ghi = tôi → 0 · chủ trì dự án / người kiểm tra việc / quản lý trực tiếp / quản lý ngoài phòng → 1.
   Kiểm: so kết quả bản cũ (bản sao _CU) và bản mới cho mọi tài khoản trước khi thay.
   Đã chạy: DEV + PROD 14/12/2026 (chủ dự án «Chạy PROD»; PROD so trước bằng truy vấn đọc: 40 TK, 924 dòng, lệch 0; md5 khớp)
   PHỤC HỒI: chạy lại định nghĩa cũ lưu ở DOCUMENTS/CongViec/P2A_TocDo/sp_QCV_DUYET_GioCuaToi_truoc_14-12.sql
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_DUYET_GioCuaToi @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @u varchar(256) = (SELECT UserName FROM dbo.TAIKHOAN WHERE Id = @me AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @Ceo bit = CASE WHEN LOWER(LTRIM(RTRIM(@u))) = 'ceo' THEN 1 ELSE 0 END;
    SELECT TOP (500) CT.Id, CT.NgayHoanThanh Ngay, CT.NguoiTao UserName, LTRIM(RTRIM(ISNULL(NG.HoLot, '') + N' ' + ISNULL(NG.Ten, ''))) HoTen,
           CV.DuAnId, DA.MaDuAn, DA.TenDuAn, CV.Id CongViecId, CV.TenCongViec, CT.TenCongViecCon,
           CAST(ISNULL(CT.SoGioCong, 0) AS float) SoGioCong, CAST(ISNULL(CT.IsOT, 0) AS bit) IsOT, CAST(ISNULL(CT.DuyetGio, 0) AS int) DuyetGio,
           CAST(Q.Duoc AS bit) DuocDuyet,
           CASE WHEN Q.Duoc = 0 THEN N'Bạn là người xử lý (AssignTo) nhưng không có quyền duyệt giờ của người này' END ChuaSanSang
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    LEFT JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
    CROSS APPLY (SELECT CASE WHEN @u IS NULL THEN 0
                             WHEN @Ceo = 1 THEN 1
                             WHEN CT.NguoiTao = @u THEN 0
                             WHEN DA.NguoiChuTriId = @me OR CV.NguoiKiemTraId = @me OR NG.NguoiQuanLyId = @me
                               OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = @me AND q.TaiKhoanId = NG.Id AND ISNULL(q.IsDeleted, 0) = 0) THEN 1
                             ELSE 0 END AS Duoc) Q
    WHERE @me IS NOT NULL AND CV.AssignTo = @me AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
      AND ISNULL(CT.DuyetGio, 0) = 0 AND CT.NguoiTao <> @iUserName
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0)
    ORDER BY HoTen, CT.NgayHoanThanh;
END
GO

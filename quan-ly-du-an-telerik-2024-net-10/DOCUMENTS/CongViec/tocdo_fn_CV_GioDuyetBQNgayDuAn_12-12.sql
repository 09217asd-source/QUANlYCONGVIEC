/* ĐÃ CHẠY DEV + PROD 12/12/2026 tối (md5 trước PROD BA09B23B → sau 85AEC2C5 = DEV; sp_QCV_TongQuan_CongTy PROD 43 s → 0,6 s). 12/12/2026 tối — chủ dự án: «/Home/DashboardTong load rất lâu» (khối Nhân sự / Doanh thu / Chi phí báo Execution Timeout).
   Nguyên nhân: sp_QCV_TongQuan_CongTy → fn_QCV_GioDuyetChiaNgay → dbo.fn_CV_GioDuyetBQNgayDuAn là hàm INLINE, CTE «ct» bị tính lại ~6 lần
   (kèm vị từ RLS đa đơn vị trên 4 bảng) → PROD cả năm 2026 29 s, năm 2025 80 s; SP tổng 43 s > 30 s timeout.
   Sửa: đổi sang hàm NHIỀU LỆNH — tính «ct» và «a» MỘT LẦN vào biến bảng; cùng tên, cùng cột, cùng logic (không đổi số KPI / điểm tích luỹ).
   Đối chiếu chỉ đọc trên PROD trước khi chạy: 2026 805/805 dòng, 12/2026 7/7, 2025 2.376/2.376 — lệch 0 (EXCEPT hai chiều); 0,3 s / 0,4 s.
   Phục hồi: _saoluu_fn_CV_GioDuyetBQNgayDuAn_truoc_tocdo_12-12.sql (DROP rồi tạo lại bản inline).
   Người dùng: fn_QCV_GioDuyetChiaNgay (Dashboard 6 SP sp_QCV_TongQuan_*), sp_DIEMTHANG_Tinh (KPI gioDuyet100). */
IF OBJECT_ID('dbo.fn_CV_GioDuyetBQNgayDuAn') IS NOT NULL AND OBJECTPROPERTY(OBJECT_ID('dbo.fn_CV_GioDuyetBQNgayDuAn'),'IsInlineFunction')=1
    DROP FUNCTION dbo.fn_CV_GioDuyetBQNgayDuAn;
GO
CREATE OR ALTER FUNCTION dbo.fn_CV_GioDuyetBQNgayDuAn (@Tu DATE, @Den DATE)
RETURNS @kq TABLE (TaiKhoanId uniqueidentifier, Ngay date, DuAnId uniqueidentifier, GioBQ float, SoViec int)
AS
/* 12/12 bản nhiều lệnh (tăng tốc, cùng kết quả bản inline 11/12 — như dbo.fn_CV_GioDuyetBQNgay2 tách theo dự án; dùng cho $.tichLuy.gioDuyet100 + Dashboard). */
BEGIN
    DECLARE @ct TABLE (Id uniqueidentifier PRIMARY KEY, Ngay date, Gio float, DuyetGio tinyint, NguoiDuyetGio varchar(256), NguoiTao varchar(256), CongViecId uniqueidentifier, ParentId uniqueidentifier, NguoiThucHienId uniqueidentifier, DuAnId uniqueidentifier);
    DECLARE @a TABLE (CtId uniqueidentifier, NguoiDuyetId uniqueidentifier, PRIMARY KEY (CtId, NguoiDuyetId));
    INSERT @ct
    SELECT CT.Id, CAST(CT.NgayHoanThanh AS DATE), CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT), CT.DuyetGio, CT.NguoiDuyetGio, CT.NguoiTao, CV.Id, CV.ParentId, CV.NguoiThucHienId, CV.DuAnId
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CT.IsOT = 0 AND ISNULL(CT.SoGioCong, 0) > 0 AND CV.NguoiThucHienId IS NOT NULL
      AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = CV.Id AND ISNULL(k.IsDeleted, 0) = 0);
    INSERT @a
    SELECT ct.Id, A.Id FROM @ct ct JOIN dbo.TAIKHOAN A ON A.UserName = ct.NguoiDuyetGio AND A.IsDeleted = 0 WHERE ct.DuyetGio = 1
    UNION
    SELECT ct.Id, H.NguoiDuyetThucTeId FROM @ct ct JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT H ON H.CongViecId = ct.CongViecId
    WHERE H.NgayDuyet IS NOT NULL AND H.NguoiDuyetThucTeId IS NOT NULL
    UNION
    SELECT ct.Id, H.NguoiDuyetThucTeId FROM @ct ct JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT H ON H.CongViecId = ct.ParentId
    WHERE ct.ParentId IS NOT NULL AND H.NgayDuyet IS NOT NULL AND H.NguoiDuyetThucTeId IS NOT NULL AND ISNULL(ct.DuyetGio, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT H2 WHERE H2.CongViecId = ct.CongViecId AND H2.NgayDuyet IS NOT NULL AND H2.NguoiDuyetThucTeId IS NOT NULL);
    
    INSERT @kq
    SELECT a.NguoiDuyetId, ct.Ngay, ct.DuAnId, CAST(SUM(ct.Gio / n.SoNguoi) AS FLOAT), COUNT(DISTINCT ct.CongViecId)
    FROM @ct ct JOIN @a a ON a.CtId = ct.Id
    JOIN (SELECT CtId, COUNT(*) SoNguoi FROM @a GROUP BY CtId) n ON n.CtId = ct.Id
    WHERE a.NguoiDuyetId <> ct.NguoiThucHienId
      AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = a.NguoiDuyetId AND t.UserName = ct.NguoiTao)
    GROUP BY a.NguoiDuyetId, ct.Ngay, ct.DuAnId;
    RETURN;
END
GO

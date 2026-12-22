/* 11/12/2026 tối — Kết quả tích luỹ (/QuanLyCongViec/KetQuaTichLuy): CEO quản lý các trường hợp loại trừ / chỉ định ẩn.
   Chủ dự án: «tôi muốn quản lý các trường hợp loại trừ hoặc chỉ định tài khoản hay nhân sự để ẩn luôn» + «việc này chỉ do ceo có quyền».
   - Bảng QCV_THONGKE_LOAITRU: chỉ định theo TÀI KHOẢN hoặc theo NHÂN SỰ (mọi tài khoản gắn nhân sự đó).
       Loai = 'AN'   → luôn ẩn khỏi Kết quả tích luỹ / Thống kê công việc.
       Loai = 'HIEN' → luôn hiện, gỡ loại trừ tự động (nghỉ việc / không lương / Ban Giám Đốc / tài khoản khoá);
                       vẫn phải có trả lương + chấm công trong tháng như trước.
     Xoá = xoá mềm (giữ người xoá, ngày xoá) → lịch sử + phục hồi (thêm lại).
   - sp_QCV_ThongKe_LoaiTru: 'ds' (danh sách + ứng viên + lịch sử), 'them', 'xoa' — CHỈ ceo (dbo.fn_HT_LaCeo), kiểm ở SP.
   - sp_QCV_GioDuyetChia_TheoNguoi (bản 5, tệp thongke_giocong_duyetchia_11-12.sql) đọc bảng này để tính BoQua → chạy tệp NÀY TRƯỚC.
   Idempotent. ĐÃ CHẠY: DEV ✓ 11/12 tối (bản gộp một tập kết quả, cột Nhom DS/CHON/LS) · PROD ✓ 11/12 tối (chủ dự án «Chạy PROD»; bảng mới 0 dòng, md5 sp_QCV_ThongKe_LoaiTru DEV = PROD A3886110)
   Phục hồi: DROP PROCEDURE dbo.sp_QCV_ThongKe_LoaiTru; (giữ bảng để không mất lịch sử) — chạy lại sp_QCV_GioDuyetChia_TheoNguoi bản 4 nếu cần. */
IF OBJECT_ID('dbo.QCV_THONGKE_LOAITRU') IS NULL
CREATE TABLE dbo.QCV_THONGKE_LOAITRU (
    Id uniqueidentifier NOT NULL CONSTRAINT PK_QCV_THONGKE_LOAITRU PRIMARY KEY DEFAULT NEWID(),
    TaiKhoanId uniqueidentifier NULL,
    NhanSuId uniqueidentifier NULL,
    Loai varchar(10) NOT NULL,
    LyDo nvarchar(500) NULL,
    NguoiTao nvarchar(256) NOT NULL,
    NgayTao datetime NOT NULL DEFAULT GETDATE(),
    IsDeleted bit NOT NULL DEFAULT 0,
    NguoiXoa nvarchar(256) NULL,
    NgayXoa datetime NULL,
    CONSTRAINT CK_QCV_THONGKE_LOAITRU_Loai CHECK (Loai IN ('AN', 'HIEN')),
    CONSTRAINT CK_QCV_THONGKE_LOAITRU_DoiTuong CHECK (TaiKhoanId IS NOT NULL OR NhanSuId IS NOT NULL)
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_ThongKe_LoaiTru
    @iUserName nvarchar(256),
    @iLenh varchar(10) = 'ds',
    @iId uniqueidentifier = NULL,
    @iTaiKhoanId uniqueidentifier = NULL,
    @iNhanSuId uniqueidentifier = NULL,
    @iLoai varchar(10) = NULL,
    @iLyDo nvarchar(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0
        THROW 51301, N'Chỉ CEO được quản lý danh sách loại trừ của Kết quả tích luỹ.', 1;

    IF @iLenh = 'them'
    BEGIN
        IF @iTaiKhoanId IS NULL AND @iNhanSuId IS NULL THROW 51302, N'Chọn tài khoản hoặc nhân sự.', 1;
        IF ISNULL(@iLoai, '') NOT IN ('AN', 'HIEN') THROW 51303, N'Loại phải là «Luôn ẩn» hoặc «Luôn hiện».', 1;
        IF @iTaiKhoanId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId) THROW 51304, N'Không tìm thấy tài khoản.', 1;
        IF @iNhanSuId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @iNhanSuId) THROW 51305, N'Không tìm thấy nhân sự.', 1;
        -- một đối tượng chỉ một dòng hiệu lực: dòng cũ xoá mềm (giữ lịch sử)
        UPDATE dbo.QCV_THONGKE_LOAITRU SET IsDeleted = 1, NguoiXoa = @iUserName, NgayXoa = GETDATE()
        WHERE IsDeleted = 0 AND ((@iTaiKhoanId IS NOT NULL AND TaiKhoanId = @iTaiKhoanId) OR (@iTaiKhoanId IS NULL AND TaiKhoanId IS NULL AND NhanSuId = @iNhanSuId));
        INSERT dbo.QCV_THONGKE_LOAITRU (TaiKhoanId, NhanSuId, Loai, LyDo, NguoiTao)
        VALUES (@iTaiKhoanId, CASE WHEN @iTaiKhoanId IS NULL THEN @iNhanSuId END, @iLoai, NULLIF(LTRIM(RTRIM(@iLyDo)), N''), @iUserName);
    END
    ELSE IF @iLenh = 'xoa'
    BEGIN
        UPDATE dbo.QCV_THONGKE_LOAITRU SET IsDeleted = 1, NguoiXoa = @iUserName, NgayXoa = GETDATE() WHERE Id = @iId AND IsDeleted = 0;
        IF @@ROWCOUNT = 0 THROW 51306, N'Dòng đã bị xoá hoặc không tồn tại.', 1;
    END
    ELSE IF @iLenh <> 'ds' THROW 51307, N'Lệnh không hợp lệ.', 1;

    -- Một tập kết quả, cột Nhom: 'DS' danh sách đang áp dụng · 'CHON' ứng viên để chọn (kèm lý do loại trừ tự động hiện tại) · 'LS' lịch sử 100 dòng gần nhất
    SELECT x.* FROM (
    SELECT 'DS' Nhom, CAST(l.Id AS varchar(36)) Id, l.Loai, CASE WHEN l.TaiKhoanId IS NOT NULL THEN 'TK' ELSE 'NS' END Theo,
           CAST(COALESCE(l.TaiKhoanId, l.NhanSuId) AS varchar(36)) DoiTuongId,
           COALESCE(n.HoTen, n2.HoTen, t.UserName) HoTen, t.UserName, COALESCE(n.MaNhanSu, n2.MaNhanSu) MaNhanSu,
           COALESCE(p.TenGoi, p2.TenGoi) PhongBan, l.LyDo GhiChu, l.NguoiTao, l.NgayTao, l.NguoiXoa, l.NgayXoa
    FROM dbo.QCV_THONGKE_LOAITRU l
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    LEFT JOIN dbo.THONGTINNHANSU n2 ON n2.Id = l.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN p2 ON p2.Id = n2.PhongBanId
    WHERE l.IsDeleted = 0
    UNION ALL
    SELECT 'CHON', NULL, NULL, 'TK', CAST(t.Id AS varchar(36)), ISNULL(n.HoTen, t.UserName), t.UserName, n.MaNhanSu, p.TenGoi,
           CASE WHEN ISNULL(t.IsActived, 1) = 0 THEN N'Tự động ẩn: tài khoản khoá'
                WHEN ISNULL(n.LoaiNhanVienId, 0) = 6 THEN N'Tự động ẩn: không lương'
                WHEN p.TenGoi LIKE N'%Ban Giám Đốc%' THEN N'Tự động ẩn: Ban Giám Đốc'
                WHEN n.Id IS NULL THEN N'Chưa gắn hồ sơ nhân sự' END, NULL, NULL, NULL, NULL
    FROM dbo.TAIKHOAN t
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.UserName, '') <> ''
    UNION ALL
    SELECT 'CHON', NULL, NULL, 'NS', CAST(n.Id AS varchar(36)), n.HoTen, NULL, n.MaNhanSu, p.TenGoi, N'Không có tài khoản (đã tự động ẩn)', NULL, NULL, NULL, NULL
    FROM dbo.THONGTINNHANSU n
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = n.PhongBanId
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0)
    UNION ALL
    SELECT TOP 100 'LS', CAST(l.Id AS varchar(36)), l.Loai, CASE WHEN l.TaiKhoanId IS NOT NULL THEN 'TK' ELSE 'NS' END,
           CAST(COALESCE(l.TaiKhoanId, l.NhanSuId) AS varchar(36)), COALESCE(n.HoTen, n2.HoTen, t.UserName), t.UserName,
           COALESCE(n.MaNhanSu, n2.MaNhanSu), NULL, l.LyDo, l.NguoiTao, l.NgayTao, l.NguoiXoa, l.NgayXoa
    FROM dbo.QCV_THONGKE_LOAITRU l
    LEFT JOIN dbo.TAIKHOAN t ON t.Id = l.TaiKhoanId
    LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = t.NhanSuId
    LEFT JOIN dbo.THONGTINNHANSU n2 ON n2.Id = l.NhanSuId
    WHERE l.IsDeleted = 1
    ORDER BY l.NgayXoa DESC
    ) x
    ORDER BY CASE x.Nhom WHEN 'DS' THEN 0 WHEN 'CHON' THEN 1 ELSE 2 END, CASE WHEN x.Nhom = 'LS' THEN x.NgayXoa END DESC, x.HoTen;
END
GO

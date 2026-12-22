/* =====================================================================================================================
   03/12/2026 — NHÂN SỰ: TAB «QUẢN LÝ NHANH» (10.000+ người) + SỬA NHANH ~70 TRƯỜNG HỒ SƠ + SIẾT TỔ CHỨC (đơn vị / phòng ban)
   - HR_NHANSU_TRUONG: danh mục trường hồ sơ (nhãn, nhóm, kiểu, nguồn chọn, được sửa nhanh, bắt buộc) — tìm trường theo tên.
     Trường lương / hợp đồng / loại NV / trạng thái công tác CHỈ XEM ở đây (sửa qua quá trình lương, hợp đồng, đợt làm việc để giữ lịch sử theo ngày).
   - HR_NHANSU_SUANHANH_LS: nhật ký từng ô sửa (giá trị cũ → mới, lô sửa hàng loạt) + phục hồi theo dòng hoặc cả lô.
   - fn_HR_NSN_DanhMuc: giá trị chọn cho mọi trường «chon» (phòng ban kèm DonViId để lọc theo đơn vị).
   - sp_HR_NSN_DanhSach: danh sách phân trang máy chủ (tìm không dấu mã/tên/CCCD/SĐT/email, lọc đơn vị → phòng ban, trạng thái,
     loại NV, «thiếu trường X», lỗi tổ chức) + độ đầy đủ hồ sơ; sp_HR_NSN_Doc: mọi trường của 1 người (1 dòng/trường).
   - sp_HR_NSN_Luu: sửa 1 trường cho 1 hoặc NHIỀU người (≤ 2000) — kiểm kiểu, kiểm danh mục, phòng ban phải thuộc đơn vị,
     đổi đơn vị thì bỏ phòng ban không thuộc đơn vị mới, mã NS không trùng; ghi nhật ký. sp_HR_NSN_LichSu / sp_HR_NSN_PhucHoi.
   - Tổ chức: sp_HT_ToChuc_KiemTra (thiếu đơn vị / phòng ban, phòng ban lệch đơn vị, tài khoản lệch hồ sơ, phòng ban ngừng còn người,
     đơn vị/phòng ban rỗng); chỉ mục DUY NHẤT phòng ban (đơn vị + tên, đơn vị + mã) và đơn vị (tên) cho bản ghi còn dùng.
   CREATE OR ALTER / IF NOT EXISTS — chạy y hệt PROD + DEV. Không trigger trên bảng EF.
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_NHANSU_TRUONG') IS NULL
CREATE TABLE dbo.HR_NHANSU_TRUONG (
    Cot SYSNAME NOT NULL CONSTRAINT PK_HR_NHANSU_TRUONG PRIMARY KEY,
    Nhan NVARCHAR(200) NOT NULL, Nhom NVARCHAR(100) NOT NULL, Kieu VARCHAR(10) NOT NULL, Nguon VARCHAR(30) NULL,
    ChoSua BIT NOT NULL DEFAULT 1, BatBuoc BIT NOT NULL DEFAULT 0, ThuTu INT NOT NULL DEFAULT 0
);
GO
MERGE dbo.HR_NHANSU_TRUONG AS d
USING (VALUES
(N'MaNhanSu',N'Mã nhân sự',N'1|Định danh',N'text',NULL,1,1,1),
(N'HoTen',N'Họ và tên',N'1|Định danh',N'text',NULL,1,1,2),
(N'TenGoiKhac',N'Tên gọi khác',N'1|Định danh',N'text',NULL,1,0,3),
(N'GioiTinhId',N'Giới tính',N'1|Định danh',N'chon',N'GIOITINH',1,1,4),
(N'NgaySinh',N'Ngày sinh',N'1|Định danh',N'date',NULL,1,1,5),
(N'NoiSinh',N'Nơi sinh',N'1|Định danh',N'text',NULL,1,0,6),
(N'NoiDangKyKhaiSinh',N'Nơi đăng ký khai sinh',N'1|Định danh',N'text',NULL,1,0,7),
(N'QueQuan',N'Quê quán',N'1|Định danh',N'text',NULL,1,0,8),
(N'NguyenQuan',N'Nguyên quán',N'1|Định danh',N'text',NULL,1,0,9),
(N'QuocTichId',N'Quốc tịch',N'1|Định danh',N'chon',N'QUOCTICH',1,0,10),
(N'DanTocId',N'Dân tộc',N'1|Định danh',N'chon',N'DANTOC',1,0,11),
(N'TonGiaoId',N'Tôn giáo',N'1|Định danh',N'chon',N'TONGIAO',1,0,12),
(N'TinhTrangHonNhan',N'Tình trạng hôn nhân',N'1|Định danh',N'chon',N'HONNHAN',1,0,13),
(N'NhomMau',N'Nhóm máu',N'1|Định danh',N'chon',N'NHOMMAU',1,0,14),
(N'CCCD',N'Số CCCD',N'2|Giấy tờ',N'text',NULL,1,1,15),
(N'NgayCap',N'Ngày cấp CCCD',N'2|Giấy tờ',N'date',NULL,1,0,16),
(N'NoiCap',N'Nơi cấp CCCD',N'2|Giấy tờ',N'text',NULL,1,0,17),
(N'MaSoThueCaNhan',N'Mã số thuế cá nhân',N'2|Giấy tờ',N'text',NULL,1,0,18),
(N'MaSoBHXH',N'Mã số BHXH',N'2|Giấy tờ',N'text',NULL,1,0,19),
(N'NgayCapSoBHXH',N'Ngày cấp sổ BHXH',N'2|Giấy tờ',N'date',NULL,1,0,20),
(N'SoDienThoai',N'Số điện thoại',N'3|Liên hệ & cư trú',N'text',NULL,1,1,21),
(N'Email',N'Email',N'3|Liên hệ & cư trú',N'text',NULL,1,0,22),
(N'ThuongTru',N'Thường trú',N'3|Liên hệ & cư trú',N'dai',NULL,1,0,23),
(N'NoiTamTru',N'Nơi tạm trú',N'3|Liên hệ & cư trú',N'dai',NULL,1,0,24),
(N'NoiOHienTai',N'Nơi ở hiện tại',N'3|Liên hệ & cư trú',N'dai',NULL,1,0,25),
(N'DonViId',N'Đơn vị (công ty)',N'4|Tổ chức & công việc',N'chon',N'DONVI',1,1,26),
(N'PhongBanId',N'Phòng ban',N'4|Tổ chức & công việc',N'chon',N'PHONGBAN',1,1,27),
(N'ChucVuId',N'Chức vụ quản lý',N'4|Tổ chức & công việc',N'chon',N'CHUCVU',1,0,28),
(N'ChucDanhId',N'Chức danh chuyên môn',N'4|Tổ chức & công việc',N'chon',N'CHUCDANH',1,0,29),
(N'CongViecChinhDuocGiao',N'Công việc chính được giao',N'4|Tổ chức & công việc',N'dai',NULL,1,0,30),
(N'SoTruongCongTac',N'Sở trường công tác',N'4|Tổ chức & công việc',N'text',NULL,1,0,31),
(N'NgayVaoCty',N'Ngày vào công ty',N'4|Tổ chức & công việc',N'date',NULL,1,0,32),
(N'IsChamCong',N'Có chấm công',N'4|Tổ chức & công việc',N'bit',NULL,1,0,33),
(N'ThuTu',N'Thứ tự hiển thị',N'4|Tổ chức & công việc',N'so',NULL,1,0,34),
(N'IsActived',N'Trạng thái công tác',N'4|Tổ chức & công việc',N'chon',N'TRANGTHAI',0,0,35),
(N'LoaiHopDongId',N'Loại hợp đồng',N'5|Hợp đồng',N'chon',N'LOAIHD',0,0,36),
(N'NgayKyHopDong',N'Ngày ký hợp đồng',N'5|Hợp đồng',N'date',NULL,0,0,37),
(N'NgayKetThucHopDong',N'Ngày kết thúc HĐ',N'5|Hợp đồng',N'date',NULL,0,0,38),
(N'LoaiNhanVienId',N'Loại nhân viên',N'6|Lương & ngân hàng',N'chon',N'LOAINV',0,0,39),
(N'NgachLuongId',N'Ngạch lương',N'6|Lương & ngân hàng',N'chon',N'NGACH',0,0,40),
(N'HeSoLuong',N'Hệ số lương',N'6|Lương & ngân hàng',N'so',NULL,0,0,41),
(N'BacLuong',N'Bậc lương',N'6|Lương & ngân hàng',N'so',NULL,0,0,42),
(N'MucLuong',N'Mức lương thoả thuận',N'6|Lương & ngân hàng',N'so',NULL,0,0,43),
(N'PhuCapId',N'Phụ cấp',N'6|Lương & ngân hàng',N'chon',N'PHUCAP',0,0,44),
(N'HinhThucTraLuong',N'Hình thức trả lương',N'6|Lương & ngân hàng',N'chon',N'HTTL',1,0,45),
(N'SoTaiKhoan',N'Số tài khoản',N'6|Lương & ngân hàng',N'text',NULL,1,0,46),
(N'NganHang',N'Ngân hàng',N'6|Lương & ngân hàng',N'text',NULL,1,0,47),
(N'ChiNhanh',N'Chi nhánh',N'6|Lương & ngân hàng',N'text',NULL,1,0,48),
(N'ChuTaiKhoan',N'Chủ tài khoản',N'6|Lương & ngân hàng',N'text',NULL,1,0,49),
(N'TrinhDoHocVanId',N'Trình độ học vấn',N'7|Trình độ',N'chon',N'TRINHDO',1,0,50),
(N'TrinhDoChuyenMonId',N'Trình độ chuyên môn',N'7|Trình độ',N'chon',N'TRINHDO',1,0,51),
(N'TrinhDoChuyenMonKhac',N'Trình độ chuyên môn khác',N'7|Trình độ',N'text',NULL,1,0,52),
(N'ChuyenMonNghiepVu',N'Chuyên môn nghiệp vụ',N'7|Trình độ',N'text',NULL,1,0,53),
(N'BacTho',N'Bậc thợ',N'7|Trình độ',N'text',NULL,1,0,54),
(N'LyLuanChinhTri',N'Lý luận chính trị',N'7|Trình độ',N'text',NULL,1,0,55),
(N'QuanLyNhaNuocId',N'Quản lý nhà nước',N'7|Trình độ',N'chon',N'NHANUOC',1,0,56),
(N'NgoaiNgu',N'Ngoại ngữ',N'7|Trình độ',N'text',NULL,1,0,57),
(N'TinHoc',N'Tin học',N'7|Trình độ',N'text',NULL,1,0,58),
(N'IsDangVien',N'Đảng viên',N'8|Chính trị – xã hội',N'bit',NULL,1,0,59),
(N'NgayThamGiaTCCTXH',N'Ngày tham gia tổ chức CT-XH',N'8|Chính trị – xã hội',N'text',NULL,1,0,60),
(N'ToChucXaHoiKhac',N'Tổ chức xã hội khác',N'8|Chính trị – xã hội',N'text',NULL,1,0,61),
(N'NgayNhapNgu',N'Ngày nhập ngũ',N'8|Chính trị – xã hội',N'date',NULL,1,0,62),
(N'NgayXuatNgu',N'Ngày xuất ngũ',N'8|Chính trị – xã hội',N'date',NULL,1,0,63),
(N'ThuongBinhLoai',N'Thương binh loại',N'8|Chính trị – xã hội',N'text',NULL,1,0,64),
(N'GiaDinhLietSi',N'Gia đình liệt sĩ',N'8|Chính trị – xã hội',N'text',NULL,1,0,65),
(N'GiaDinhCoCong',N'Gia đình có công',N'8|Chính trị – xã hội',N'text',NULL,1,0,66),
(N'TinhTrangSucKhoe',N'Tình trạng sức khoẻ',N'9|Sức khoẻ',N'text',NULL,1,0,67),
(N'ChieuCao',N'Chiều cao',N'9|Sức khoẻ',N'text',NULL,1,0,68),
(N'CanNang',N'Cân nặng (kg)',N'9|Sức khoẻ',N'so',NULL,1,0,69)
) AS s (Cot, Nhan, Nhom, Kieu, Nguon, ChoSua, BatBuoc, ThuTu) ON d.Cot = s.Cot
WHEN MATCHED THEN UPDATE SET Nhan = s.Nhan, Nhom = s.Nhom, Kieu = s.Kieu, Nguon = s.Nguon, ChoSua = s.ChoSua, BatBuoc = s.BatBuoc, ThuTu = s.ThuTu
WHEN NOT MATCHED THEN INSERT (Cot, Nhan, Nhom, Kieu, Nguon, ChoSua, BatBuoc, ThuTu) VALUES (s.Cot, s.Nhan, s.Nhom, s.Kieu, s.Nguon, s.ChoSua, s.BatBuoc, s.ThuTu);
GO
IF OBJECT_ID('dbo.HR_NHANSU_SUANHANH_LS') IS NULL
CREATE TABLE dbo.HR_NHANSU_SUANHANH_LS (
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_NHANSU_SUANHANH_LS PRIMARY KEY,
    LoId UNIQUEIDENTIFIER NOT NULL, NhanSuId UNIQUEIDENTIFIER NOT NULL, Cot SYSNAME NOT NULL,
    GiaTriCu NVARCHAR(MAX) NULL, GiaTriMoi NVARCHAR(MAX) NULL, GhiChu NVARCHAR(500) NULL,
    NguoiSua VARCHAR(256) NOT NULL, NgaySua DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL DEFAULT 0, NguoiPhucHoi VARCHAR(256) NULL, NgayPhucHoi DATETIME NULL
);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_SUANHANH_LS_NS' AND object_id = OBJECT_ID('dbo.HR_NHANSU_SUANHANH_LS'))
    CREATE INDEX IX_HR_NHANSU_SUANHANH_LS_NS ON dbo.HR_NHANSU_SUANHANH_LS (NhanSuId, NgaySua DESC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_HR_NHANSU_SUANHANH_LS_Lo' AND object_id = OBJECT_ID('dbo.HR_NHANSU_SUANHANH_LS'))
    CREATE INDEX IX_HR_NHANSU_SUANHANH_LS_Lo ON dbo.HR_NHANSU_SUANHANH_LS (LoId);
GO

/* ---------- Giá trị chọn cho các trường «chon» ---------- */
CREATE OR ALTER FUNCTION dbo.fn_HR_NSN_DanhMuc()
RETURNS TABLE
AS RETURN
(
    SELECT 'DONVI' Nguon, CAST(Id AS VARCHAR(36)) Value, TenGoi Text, CAST(NULL AS VARCHAR(36)) ChaId FROM dbo.DM_DONVI WHERE IsDeleted = 0 AND IsActived = 1
    UNION ALL SELECT 'PHONGBAN', CAST(Id AS VARCHAR(36)), TenGoi + ISNULL(N' (' + NULLIF(Ma, '') + N')', N''), CAST(DonViId AS VARCHAR(36)) FROM dbo.DM_PHONGBAN WHERE IsDeleted = 0 AND IsActived = 1
    UNION ALL SELECT 'CHUCVU', CAST(Id AS VARCHAR(36)), TenChucVu, NULL FROM dbo.DM_CHUCVU WHERE IsDeleted = 0 AND IsActived = 1
    UNION ALL SELECT 'CHUCDANH', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.DM_CHUCDANH WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT 'DANTOC', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.DM_DANTOC WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT 'TONGIAO', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.DM_TONGIAO WHERE ISNULL(IsDeleted, 0) = 0
    UNION ALL SELECT 'QUOCTICH', CAST(Id AS VARCHAR(36)), ISNULL(NULLIF(TenNuoc_TiengViet, N''), TenGoi), NULL FROM dbo.DM_QUOCTICH
    UNION ALL SELECT 'NGACH', CAST(Id AS VARCHAR(36)), TenNgach, NULL FROM dbo.DM_NGACHLUONG WHERE IsDeleted = 0
    UNION ALL SELECT 'PHUCAP', CAST(Id AS VARCHAR(36)), TenPhuCap, NULL FROM dbo.HR_DM_PHUCAP WHERE IsDeleted = 0
    UNION ALL SELECT 'HONNHAN', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.SYS_NHANSU_TINHTRANGHONNHAN WHERE IsDeleted = 0
    UNION ALL SELECT 'TRINHDO', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.SYS_NHANSU_TRINHDOCHUYENMON WHERE IsDeleted = 0
    UNION ALL SELECT 'NHANUOC', CAST(Id AS VARCHAR(36)), TenGoi, NULL FROM dbo.SYS_NHANSU_QUANLYNHANUOC WHERE IsDeleted = 0
    UNION ALL SELECT x.Nguon, x.Value, x.Text, NULL FROM (VALUES
        ('GIOITINH', '0', N'Nam'), ('GIOITINH', '1', N'Nữ'), ('GIOITINH', '2', N'Khác'),
        ('LOAIHD', '1', N'Thử việc'), ('LOAIHD', '2', N'Xác định thời hạn'), ('LOAIHD', '3', N'Không xác định thời hạn'),
        ('HTTL', '1', N'Chuyển khoản'), ('HTTL', '2', N'Tiền mặt'),
        ('LOAINV', '1', N'Chính thức'), ('LOAINV', '2', N'Thử việc'), ('LOAINV', '3', N'Cộng tác viên'), ('LOAINV', '4', N'Tập sự'),
        ('LOAINV', '5', N'Thực tập tại Công ty'), ('LOAINV', '6', N'Không trả lương'), ('LOAINV', '7', N'Trả lương theo ngày'),
        ('LOAINV', '8', N'Trả lương khoán theo tháng'), ('LOAINV', '9', N'Thời vụ (số hoá…)'),
        ('NHOMMAU', 'A', N'A'), ('NHOMMAU', 'B', N'B'), ('NHOMMAU', 'AB', N'AB'), ('NHOMMAU', 'O', N'O'),
        ('TRANGTHAI', '1', N'Đang làm việc'), ('TRANGTHAI', '0', N'Đã nghỉ')
    ) x (Nguon, Value, Text)
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DanhMuc
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Cot, Nhan, Nhom, Kieu, Nguon, ChoSua, BatBuoc, ThuTu FROM dbo.HR_NHANSU_TRUONG ORDER BY ThuTu;
    SELECT Nguon, Value, Text, ChaId FROM dbo.fn_HR_NSN_DanhMuc() ORDER BY Nguon, Text;
END
GO

/* ---------- Danh sách phân trang máy chủ (10.000+ người) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_DanhSach
    @iUserName VARCHAR(256), @iTim NVARCHAR(200) = NULL, @iDonViId UNIQUEIDENTIFIER = NULL, @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iTrangThai INT = 1, @iLoaiNV INT = NULL, @iThieuCot SYSNAME = NULL, @iLoi VARCHAR(20) = NULL,
    @iSapXep VARCHAR(20) = 'ten', @iTrang INT = 1, @iSoDong INT = 100
AS
BEGIN
    SET NOCOUNT ON;
    IF @iSoDong NOT BETWEEN 1 AND 500 SET @iSoDong = 100; IF ISNULL(@iTrang, 0) < 1 SET @iTrang = 1;
    DECLARE @tim NVARCHAR(210) = N'%' + NULLIF(LTRIM(RTRIM(@iTim)), N'') + N'%';
    IF @iThieuCot IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HR_NHANSU_TRUONG WHERE Cot = @iThieuCot) SET @iThieuCot = NULL;

    -- tập lọc (khoá chính) — điều kiện «thiếu trường X» kiểm bằng SQL động trên đúng 1 cột trong danh mục trường
    CREATE TABLE #ds (Id UNIQUEIDENTIFIER PRIMARY KEY);
    DECLARE @sql NVARCHAR(MAX) = N'
    INSERT #ds (Id)
    SELECT t.Id FROM dbo.THONGTINNHANSU t
    LEFT JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
    WHERE ISNULL(t.IsDeleted, 0) = 0
      AND (@trangThai IS NULL OR t.IsActived = @trangThai)
      AND (@donVi IS NULL OR t.DonViId = @donVi)
      AND (@phong IS NULL OR t.PhongBanId = @phong)
      AND (@loaiNV IS NULL OR t.LoaiNhanVienId = @loaiNV)
      AND (@tim IS NULL OR t.HoTen COLLATE Vietnamese_CI_AI LIKE @tim OR t.MaNhanSu COLLATE Vietnamese_CI_AI LIKE @tim
           OR t.CCCD LIKE @tim OR t.SoDienThoai LIKE @tim OR t.Email LIKE @tim OR t.TenGoiKhac COLLATE Vietnamese_CI_AI LIKE @tim)
      AND (@loi IS NULL
           OR (@loi = ''THIEU_DV'' AND t.DonViId IS NULL)
           OR (@loi = ''THIEU_PB'' AND t.PhongBanId IS NULL)
           OR (@loi = ''PB_LECH'' AND p.DonViId <> t.DonViId)
           OR (@loi = ''PB_NGUNG'' AND (p.IsActived = 0 OR p.IsDeleted = 1))
           OR (@loi = ''TK_LECH'' AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0
                    AND (ISNULL(CAST(k.DonViId AS VARCHAR(36)), '''') <> ISNULL(CAST(t.DonViId AS VARCHAR(36)), '''')
                      OR ISNULL(CAST(k.PhongBanId AS VARCHAR(36)), '''') <> ISNULL(CAST(t.PhongBanId AS VARCHAR(36)), '''')))))'
        + CASE WHEN @iThieuCot IS NULL THEN N'' ELSE N'
      AND NULLIF(LTRIM(RTRIM(CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iThieuCot) + N'))), N'''') IS NULL' END;
    EXEC sp_executesql @sql, N'@trangThai INT, @donVi UNIQUEIDENTIFIER, @phong UNIQUEIDENTIFIER, @loaiNV INT, @tim NVARCHAR(210), @loi VARCHAR(20)',
        @iTrangThai, @iDonViId, @iPhongBanId, @iLoaiNV, @tim, @iLoi;

    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen, t.NgaySinh, t.GioiTinhId, t.CCCD, t.SoDienThoai, t.Email,
           CAST(t.DonViId AS VARCHAR(36)) DonViId, dv.TenGoi DonVi, CAST(t.PhongBanId AS VARCHAR(36)) PhongBanId, pb.TenGoi PhongBan,
           cv.TenChucVu ChucVu, t.LoaiNhanVienId, t.IsActived, t.NgayVaoCty, t.HinhAnh, t.NgaySua,
           -- độ đầy đủ: số trường BẮT BUỘC đã có / tổng
           dd.Co SoCo, dd.Tong SoBatBuoc
    FROM #ds x JOIN dbo.THONGTINNHANSU t ON t.Id = x.Id
    LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuId
    CROSS APPLY (SELECT COUNT(*) Tong, SUM(CASE WHEN v IS NOT NULL THEN 1 ELSE 0 END) Co FROM (VALUES
        (NULLIF(t.MaNhanSu, N'')), (NULLIF(t.HoTen, N'')), (CAST(t.GioiTinhId AS NVARCHAR(10))), (CONVERT(NVARCHAR(10), t.NgaySinh, 23)),
        (NULLIF(t.CCCD, N'')), (NULLIF(t.SoDienThoai, N'')), (CAST(t.DonViId AS NVARCHAR(36))), (CAST(t.PhongBanId AS NVARCHAR(36)))) b (v)) dd
    ORDER BY CASE WHEN @iSapXep = 'ma' THEN t.MaNhanSu END, CASE WHEN @iSapXep = 'moi' THEN t.NgaySua END DESC,
             CASE WHEN @iSapXep = 'dodu' THEN dd.Co END, t.HoTen, t.MaNhanSu
    OFFSET (@iTrang - 1) * @iSoDong ROWS FETCH NEXT @iSoDong ROWS ONLY;

    SELECT COUNT(*) Tong FROM #ds;
END
GO

/* ---------- Toàn bộ trường của 1 người (1 dòng / trường) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Doc
    @iId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaNhanSu, t.HoTen, t.HinhAnh, t.IsActived, dv.TenGoi DonVi, pb.TenGoi PhongBan, t.NgaySua, t.NguoiSua,
           (SELECT TOP 1 CAST(k.Id AS VARCHAR(36)) FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0) TaiKhoanId,
           (SELECT TOP 1 k.UserName FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0) UserName
    FROM dbo.THONGTINNHANSU t LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
    WHERE t.Id = @iId;

    SELECT f.Cot, f.Nhan, f.Nhom, f.Kieu, f.Nguon, f.ChoSua, f.BatBuoc, f.ThuTu, NULLIF(LTRIM(RTRIM(v.GiaTri)), N'') GiaTri,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS l WHERE l.NhanSuId = @iId AND l.Cot = f.Cot) SoLanSua
    FROM dbo.THONGTINNHANSU t
    CROSS APPLY (VALUES
            ('MaNhanSu', CONVERT(NVARCHAR(MAX), t.[MaNhanSu])),
            ('HoTen', CONVERT(NVARCHAR(MAX), t.[HoTen])),
            ('TenGoiKhac', CONVERT(NVARCHAR(MAX), t.[TenGoiKhac])),
            ('GioiTinhId', CONVERT(NVARCHAR(MAX), t.[GioiTinhId])),
            ('NgaySinh', CONVERT(VARCHAR(10), t.[NgaySinh], 23)),
            ('NoiSinh', CONVERT(NVARCHAR(MAX), t.[NoiSinh])),
            ('NoiDangKyKhaiSinh', CONVERT(NVARCHAR(MAX), t.[NoiDangKyKhaiSinh])),
            ('QueQuan', CONVERT(NVARCHAR(MAX), t.[QueQuan])),
            ('NguyenQuan', CONVERT(NVARCHAR(MAX), t.[NguyenQuan])),
            ('QuocTichId', CONVERT(NVARCHAR(MAX), t.[QuocTichId])),
            ('DanTocId', CONVERT(NVARCHAR(MAX), t.[DanTocId])),
            ('TonGiaoId', CONVERT(NVARCHAR(MAX), t.[TonGiaoId])),
            ('TinhTrangHonNhan', CONVERT(NVARCHAR(MAX), t.[TinhTrangHonNhan])),
            ('NhomMau', CONVERT(NVARCHAR(MAX), t.[NhomMau])),
            ('CCCD', CONVERT(NVARCHAR(MAX), t.[CCCD])),
            ('NgayCap', CONVERT(VARCHAR(10), t.[NgayCap], 23)),
            ('NoiCap', CONVERT(NVARCHAR(MAX), t.[NoiCap])),
            ('MaSoThueCaNhan', CONVERT(NVARCHAR(MAX), t.[MaSoThueCaNhan])),
            ('MaSoBHXH', CONVERT(NVARCHAR(MAX), t.[MaSoBHXH])),
            ('NgayCapSoBHXH', CONVERT(VARCHAR(10), t.[NgayCapSoBHXH], 23)),
            ('SoDienThoai', CONVERT(NVARCHAR(MAX), t.[SoDienThoai])),
            ('Email', CONVERT(NVARCHAR(MAX), t.[Email])),
            ('ThuongTru', CONVERT(NVARCHAR(MAX), t.[ThuongTru])),
            ('NoiTamTru', CONVERT(NVARCHAR(MAX), t.[NoiTamTru])),
            ('NoiOHienTai', CONVERT(NVARCHAR(MAX), t.[NoiOHienTai])),
            ('DonViId', CONVERT(NVARCHAR(MAX), t.[DonViId])),
            ('PhongBanId', CONVERT(NVARCHAR(MAX), t.[PhongBanId])),
            ('ChucVuId', CONVERT(NVARCHAR(MAX), t.[ChucVuId])),
            ('ChucDanhId', CONVERT(NVARCHAR(MAX), t.[ChucDanhId])),
            ('CongViecChinhDuocGiao', CONVERT(NVARCHAR(MAX), t.[CongViecChinhDuocGiao])),
            ('SoTruongCongTac', CONVERT(NVARCHAR(MAX), t.[SoTruongCongTac])),
            ('NgayVaoCty', CONVERT(VARCHAR(10), t.[NgayVaoCty], 23)),
            ('IsChamCong', CONVERT(NVARCHAR(MAX), t.[IsChamCong])),
            ('ThuTu', CONVERT(NVARCHAR(50), CAST(t.[ThuTu] AS DECIMAL(19,4)))),
            ('IsActived', CONVERT(NVARCHAR(MAX), t.[IsActived])),
            ('LoaiHopDongId', CONVERT(NVARCHAR(MAX), t.[LoaiHopDongId])),
            ('NgayKyHopDong', CONVERT(VARCHAR(10), t.[NgayKyHopDong], 23)),
            ('NgayKetThucHopDong', CONVERT(VARCHAR(10), t.[NgayKetThucHopDong], 23)),
            ('LoaiNhanVienId', CONVERT(NVARCHAR(MAX), t.[LoaiNhanVienId])),
            ('NgachLuongId', CONVERT(NVARCHAR(MAX), t.[NgachLuongId])),
            ('HeSoLuong', CONVERT(NVARCHAR(50), CAST(t.[HeSoLuong] AS DECIMAL(19,4)))),
            ('BacLuong', CONVERT(NVARCHAR(50), CAST(t.[BacLuong] AS DECIMAL(19,4)))),
            ('MucLuong', CONVERT(NVARCHAR(50), CAST(t.[MucLuong] AS DECIMAL(19,4)))),
            ('PhuCapId', CONVERT(NVARCHAR(MAX), t.[PhuCapId])),
            ('HinhThucTraLuong', CONVERT(NVARCHAR(MAX), t.[HinhThucTraLuong])),
            ('SoTaiKhoan', CONVERT(NVARCHAR(MAX), t.[SoTaiKhoan])),
            ('NganHang', CONVERT(NVARCHAR(MAX), t.[NganHang])),
            ('ChiNhanh', CONVERT(NVARCHAR(MAX), t.[ChiNhanh])),
            ('ChuTaiKhoan', CONVERT(NVARCHAR(MAX), t.[ChuTaiKhoan])),
            ('TrinhDoHocVanId', CONVERT(NVARCHAR(MAX), t.[TrinhDoHocVanId])),
            ('TrinhDoChuyenMonId', CONVERT(NVARCHAR(MAX), t.[TrinhDoChuyenMonId])),
            ('TrinhDoChuyenMonKhac', CONVERT(NVARCHAR(MAX), t.[TrinhDoChuyenMonKhac])),
            ('ChuyenMonNghiepVu', CONVERT(NVARCHAR(MAX), t.[ChuyenMonNghiepVu])),
            ('BacTho', CONVERT(NVARCHAR(MAX), t.[BacTho])),
            ('LyLuanChinhTri', CONVERT(NVARCHAR(MAX), t.[LyLuanChinhTri])),
            ('QuanLyNhaNuocId', CONVERT(NVARCHAR(MAX), t.[QuanLyNhaNuocId])),
            ('NgoaiNgu', CONVERT(NVARCHAR(MAX), t.[NgoaiNgu])),
            ('TinHoc', CONVERT(NVARCHAR(MAX), t.[TinHoc])),
            ('IsDangVien', CONVERT(NVARCHAR(MAX), t.[IsDangVien])),
            ('NgayThamGiaTCCTXH', CONVERT(NVARCHAR(MAX), t.[NgayThamGiaTCCTXH])),
            ('ToChucXaHoiKhac', CONVERT(NVARCHAR(MAX), t.[ToChucXaHoiKhac])),
            ('NgayNhapNgu', CONVERT(VARCHAR(10), t.[NgayNhapNgu], 23)),
            ('NgayXuatNgu', CONVERT(VARCHAR(10), t.[NgayXuatNgu], 23)),
            ('ThuongBinhLoai', CONVERT(NVARCHAR(MAX), t.[ThuongBinhLoai])),
            ('GiaDinhLietSi', CONVERT(NVARCHAR(MAX), t.[GiaDinhLietSi])),
            ('GiaDinhCoCong', CONVERT(NVARCHAR(MAX), t.[GiaDinhCoCong])),
            ('TinhTrangSucKhoe', CONVERT(NVARCHAR(MAX), t.[TinhTrangSucKhoe])),
            ('ChieuCao', CONVERT(NVARCHAR(MAX), t.[ChieuCao])),
            ('CanNang', CONVERT(NVARCHAR(50), CAST(t.[CanNang] AS DECIMAL(19,4))))
        ) v (Cot, GiaTri)
    JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = v.Cot
    WHERE t.Id = @iId
    ORDER BY f.ThuTu;
END
GO

/* ---------- Sửa 1 trường cho 1 hoặc nhiều người ---------- */
IF TYPE_ID('dbo.HR_NSN_DS') IS NULL CREATE TYPE dbo.HR_NSN_DS AS TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_Luu
    @iUserName VARCHAR(256), @iIds NVARCHAR(MAX), @iCot SYSNAME, @iGiaTri NVARCHAR(MAX) = NULL, @iGhiChu NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @kieu VARCHAR(10), @nguon VARCHAR(30), @choSua BIT, @nhan NVARCHAR(200), @bb BIT;
    SELECT @kieu = Kieu, @nguon = Nguon, @choSua = ChoSua, @nhan = Nhan, @bb = BatBuoc FROM dbo.HR_NHANSU_TRUONG WHERE Cot = @iCot;
    IF @kieu IS NULL THROW 52101, N'Trường không có trong danh mục sửa nhanh.', 1;
    IF @choSua = 0 THROW 52102, N'Trường này chỉ xem ở đây — sửa ở quá trình lương / hợp đồng / đợt làm việc để giữ lịch sử theo ngày.', 1;

    DECLARE @ds TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ds SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) FROM STRING_SPLIT(@iIds, ',') WHERE TRY_CAST(LTRIM(RTRIM(value)) AS UNIQUEIDENTIFIER) IS NOT NULL;
    DELETE d FROM @ds d WHERE NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE t.Id = d.Id AND ISNULL(t.IsDeleted, 0) = 0);
    DECLARE @n INT = (SELECT COUNT(*) FROM @ds);
    IF @n = 0 THROW 52103, N'Chưa chọn nhân sự.', 1;
    IF @n > 2000 THROW 52104, N'Mỗi lần sửa hàng loạt tối đa 2.000 người.', 1;

    DECLARE @v NVARCHAR(MAX) = NULLIF(LTRIM(RTRIM(@iGiaTri)), N'');
    IF @v IS NULL AND @bb = 1 THROW 52105, N'Trường bắt buộc — không được để trống.', 1;
    -- kiểm kiểu
    IF @v IS NOT NULL AND @kieu = 'date' AND TRY_CONVERT(DATE, @v, 23) IS NULL AND TRY_CONVERT(DATE, @v, 103) IS NULL THROW 52106, N'Ngày không hợp lệ (dd/MM/yyyy).', 1;
    IF @v IS NOT NULL AND @kieu = 'date' SET @v = CONVERT(VARCHAR(10), ISNULL(TRY_CONVERT(DATE, @v, 23), TRY_CONVERT(DATE, @v, 103)), 23);
    IF @v IS NOT NULL AND @kieu = 'so' AND TRY_CONVERT(FLOAT, REPLACE(@v, ',', '.')) IS NULL THROW 52107, N'Giá trị phải là số.', 1;
    IF @v IS NOT NULL AND @kieu = 'so' SET @v = CONVERT(NVARCHAR(50), CAST(TRY_CONVERT(FLOAT, REPLACE(@v, ',', '.')) AS DECIMAL(19,4)));
    IF @v IS NOT NULL AND @kieu = 'bit' AND @v NOT IN ('0', '1') THROW 52108, N'Giá trị chỉ là Có / Không.', 1;
    IF @v IS NOT NULL AND @kieu = 'chon' AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_NSN_DanhMuc() WHERE Nguon = @nguon AND Value = @v)
        THROW 52109, N'Giá trị không có trong danh mục (hoặc đã ngừng dùng).', 1;
    -- ràng buộc riêng
    IF @iCot = 'MaNhanSu' AND @n > 1 THROW 52110, N'Mã nhân sự chỉ sửa từng người.', 1;
    IF @iCot = 'MaNhanSu' AND EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.MaNhanSu = @v AND t.Id NOT IN (SELECT Id FROM @ds))
        THROW 52111, N'Mã nhân sự đã có người dùng.', 1;
    IF @iCot = 'CCCD' AND @n > 1 THROW 52112, N'Số CCCD chỉ sửa từng người.', 1;
    IF @iCot = 'PhongBanId' AND @v IS NOT NULL AND EXISTS (SELECT 1 FROM @ds d JOIN dbo.THONGTINNHANSU t ON t.Id = d.Id JOIN dbo.DM_PHONGBAN p ON p.Id = CAST(@v AS UNIQUEIDENTIFIER)
                                                          WHERE t.DonViId IS NULL OR t.DonViId <> p.DonViId)
        THROW 52113, N'Phòng ban phải thuộc đơn vị của nhân sự — đổi đơn vị trước (hoặc chọn phòng ban đúng đơn vị).', 1;

    DECLARE @lo UNIQUEIDENTIFIER = NEWID(), @boPB INT = 0, @c NVARCHAR(MAX);
    DECLARE @kieuSql NVARCHAR(100) = (SELECT CASE ty.name WHEN 'nvarchar' THEN 'NVARCHAR(MAX)' WHEN 'varchar' THEN 'VARCHAR(MAX)' WHEN 'datetime' THEN 'DATETIME'
                                                        WHEN 'date' THEN 'DATE' WHEN 'decimal' THEN 'DECIMAL(' + CAST(c.precision AS VARCHAR) + ',' + CAST(c.scale AS VARCHAR) + ')'
                                                        ELSE ty.name END
                                      FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
                                      WHERE c.object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND c.name = @iCot);
    IF @kieuSql IS NULL THROW 52114, N'Không tìm thấy cột.', 1;

    BEGIN TRAN;
        -- nhật ký giá trị cũ → mới (chỉ người thật sự đổi)
        SET @c = N'
        INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
        SELECT @lo, t.Id, @cot, NULLIF(LTRIM(RTRIM(' + CASE WHEN @kieu = 'date' THEN N'CONVERT(VARCHAR(10), t.' + QUOTENAME(@iCot) + N', 23)' WHEN @kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(t.' + QUOTENAME(@iCot) + N' AS DECIMAL(19,4)))' ELSE N'CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iCot) + N')' END + N')), N''''), @v, @gc, @u
        FROM dbo.THONGTINNHANSU t JOIN @ids d ON d.Id = t.Id
        WHERE ISNULL(' + CASE WHEN @kieu = 'date' THEN N'CONVERT(VARCHAR(10), t.' + QUOTENAME(@iCot) + N', 23)' WHEN @kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(t.' + QUOTENAME(@iCot) + N' AS DECIMAL(19,4)))' ELSE N'CONVERT(NVARCHAR(MAX), t.' + QUOTENAME(@iCot) + N')' END + N', N''\x01'') <> ISNULL('
            + CASE WHEN @kieu = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(@v AS DECIMAL(19,4)))' ELSE N'@v' END + N', N''\x01'');
        UPDATE t SET ' + QUOTENAME(@iCot) + N' = ' + CASE WHEN @kieu = 'date' THEN N'CAST(CONVERT(DATE, @v, 23) AS ' + @kieuSql + N')' ELSE N'CAST(@v AS ' + @kieuSql + N')' END + N', NgaySua = GETDATE(), NguoiSua = @u
        FROM dbo.THONGTINNHANSU t JOIN dbo.HR_NHANSU_SUANHANH_LS l ON l.NhanSuId = t.Id AND l.LoId = @lo;';
        DECLARE @ids dbo.HR_NSN_DS;
        INSERT @ids SELECT Id FROM @ds;
        EXEC sp_executesql @c, N'@lo UNIQUEIDENTIFIER, @cot SYSNAME, @v NVARCHAR(MAX), @gc NVARCHAR(500), @u VARCHAR(256), @ids dbo.HR_NSN_DS READONLY',
            @lo, @iCot, @v, @iGhiChu, @iUserName, @ids;

        -- đổi đơn vị: phòng ban cũ không thuộc đơn vị mới thì bỏ (ghi nhật ký cùng lô)
        IF @iCot = 'DonViId'
        BEGIN
            INSERT dbo.HR_NHANSU_SUANHANH_LS (LoId, NhanSuId, Cot, GiaTriCu, GiaTriMoi, GhiChu, NguoiSua)
            SELECT @lo, t.Id, 'PhongBanId', CAST(t.PhongBanId AS VARCHAR(36)), NULL, N'Tự bỏ: phòng ban không thuộc đơn vị mới', @iUserName
            FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
            WHERE t.DonViId IS NULL OR p.DonViId <> t.DonViId;
            SET @boPB = @@ROWCOUNT;
            UPDATE t SET PhongBanId = NULL FROM dbo.THONGTINNHANSU t JOIN @ds d ON d.Id = t.Id JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId
            WHERE t.DonViId IS NULL OR p.DonViId <> t.DonViId;
        END
    COMMIT;

    SELECT CAST(@lo AS VARCHAR(36)) LoId, @n SoChon,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS WHERE LoId = @lo AND Cot = @iCot) SoDoi, @boPB SoBoPhongBan, @nhan Truong;
END
GO

/* ---------- Nhật ký + phục hồi ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_LichSu
    @iNhanSuId UNIQUEIDENTIFIER = NULL, @iLoId UNIQUEIDENTIFIER = NULL, @iSoDong INT = 200
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (ISNULL(@iSoDong, 200)) l.Id, CAST(l.LoId AS VARCHAR(36)) LoId, CAST(l.NhanSuId AS VARCHAR(36)) NhanSuId, t.MaNhanSu, t.HoTen,
           l.Cot, f.Nhan, f.Kieu, f.Nguon, l.GiaTriCu, l.GiaTriMoi, l.GhiChu, l.NguoiSua, l.NgaySua, l.DaPhucHoi, l.NguoiPhucHoi, l.NgayPhucHoi,
           (SELECT COUNT(*) FROM dbo.HR_NHANSU_SUANHANH_LS x WHERE x.LoId = l.LoId) SoTrongLo
    FROM dbo.HR_NHANSU_SUANHANH_LS l
    LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId LEFT JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = l.Cot
    WHERE (@iNhanSuId IS NULL OR l.NhanSuId = @iNhanSuId) AND (@iLoId IS NULL OR l.LoId = @iLoId)
    ORDER BY l.NgaySua DESC, l.Id DESC;
END
GO

-- Phục hồi 1 dòng (@iId) hoặc cả lô (@iLoId): chỉ khi giá trị hiện tại vẫn là giá trị đã sửa (không đè thay đổi sau đó)
CREATE OR ALTER PROCEDURE dbo.sp_HR_NSN_PhucHoi
    @iUserName VARCHAR(256), @iId BIGINT = NULL, @iLoId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iId IS NULL AND @iLoId IS NULL THROW 52121, N'Chưa chọn dòng nhật ký.', 1;
    DECLARE @ds TABLE (Id BIGINT, NhanSuId UNIQUEIDENTIFIER, Cot SYSNAME, Cu NVARCHAR(MAX), Moi NVARCHAR(MAX), Kieu VARCHAR(10));
    INSERT @ds SELECT l.Id, l.NhanSuId, l.Cot, l.GiaTriCu, l.GiaTriMoi, f.Kieu FROM dbo.HR_NHANSU_SUANHANH_LS l JOIN dbo.HR_NHANSU_TRUONG f ON f.Cot = l.Cot
    WHERE l.DaPhucHoi = 0 AND ((@iId IS NOT NULL AND l.Id = @iId) OR (@iLoId IS NOT NULL AND l.LoId = @iLoId));
    DECLARE @lam INT = 0, @bo INT = 0, @id BIGINT, @ns UNIQUEIDENTIFIER, @cot SYSNAME, @cu NVARCHAR(MAX), @moi NVARCHAR(MAX), @k VARCHAR(10), @sql NVARCHAR(MAX), @hien NVARCHAR(MAX), @kieuSql NVARCHAR(100);
    -- phục hồi theo thứ tự ngược (PhongBanId tự bỏ phục hồi sau DonViId)
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT Id, NhanSuId, Cot, Cu, Moi, Kieu FROM @ds ORDER BY Id DESC;
    BEGIN TRAN;
    OPEN cur; FETCH NEXT FROM cur INTO @id, @ns, @cot, @cu, @moi, @k;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'SELECT @h = NULLIF(LTRIM(RTRIM(' + CASE WHEN @k = 'date' THEN N'CONVERT(VARCHAR(10), ' + QUOTENAME(@cot) + N', 23)' WHEN @k = 'so' THEN N'CONVERT(NVARCHAR(50), CAST(' + QUOTENAME(@cot) + N' AS DECIMAL(19,4)))' ELSE N'CONVERT(NVARCHAR(MAX), ' + QUOTENAME(@cot) + N')' END + N')), N'''') FROM dbo.THONGTINNHANSU WHERE Id = @ns';
        EXEC sp_executesql @sql, N'@h NVARCHAR(MAX) OUTPUT, @ns UNIQUEIDENTIFIER', @hien OUTPUT, @ns;
        IF ISNULL(@hien, N'\x01') = ISNULL(@moi, N'\x01') OR (@k = 'so' AND TRY_CONVERT(FLOAT, @hien) = TRY_CONVERT(FLOAT, @moi))
        BEGIN
            SET @kieuSql = (SELECT CASE ty.name WHEN 'nvarchar' THEN 'NVARCHAR(MAX)' WHEN 'varchar' THEN 'VARCHAR(MAX)' WHEN 'decimal' THEN 'DECIMAL(' + CAST(c.precision AS VARCHAR) + ',' + CAST(c.scale AS VARCHAR) + ')' ELSE ty.name END
                            FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id WHERE c.object_id = OBJECT_ID('dbo.THONGTINNHANSU') AND c.name = @cot);
            SET @sql = N'UPDATE dbo.THONGTINNHANSU SET ' + QUOTENAME(@cot) + N' = ' + CASE WHEN @k = 'date' THEN N'CAST(CONVERT(DATE, @cu, 23) AS ' + @kieuSql + N')' ELSE N'CAST(@cu AS ' + @kieuSql + N')' END + N', NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @ns';
            EXEC sp_executesql @sql, N'@cu NVARCHAR(MAX), @u VARCHAR(256), @ns UNIQUEIDENTIFIER', @cu, @iUserName, @ns;
            UPDATE dbo.HR_NHANSU_SUANHANH_LS SET DaPhucHoi = 1, NguoiPhucHoi = @iUserName, NgayPhucHoi = GETDATE() WHERE Id = @id;
            SET @lam += 1;
        END
        ELSE SET @bo += 1;
        FETCH NEXT FROM cur INTO @id, @ns, @cot, @cu, @moi, @k;
    END
    CLOSE cur; DEALLOCATE cur;
    COMMIT;
    SELECT @lam SoPhucHoi, @bo SoBoQua;   -- bỏ qua: đã có thay đổi khác sau lần sửa này
END
GO

/* ---------- TỔ CHỨC: kiểm tra chặt đơn vị / phòng ban ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_HT_ToChuc_KiemTra
    @iUserName VARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- 1) tổng hợp lỗi (Ma = khoá lọc @iLoi của sp_HR_NSN_DanhSach khi lọc được danh sách nhân sự)
    SELECT Ma, Ten, MoTa, SoLuong, MucDo FROM (
        SELECT 'THIEU_DV' Ma, N'Nhân sự chưa gắn đơn vị' Ten, N'Mỗi nhân sự phải thuộc 1 đơn vị (công ty).' MoTa,
               (SELECT COUNT(*) FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND DonViId IS NULL) SoLuong, 'bad' MucDo
        UNION ALL SELECT 'THIEU_PB', N'Nhân sự chưa gắn phòng ban', N'Chọn phòng ban thuộc đúng đơn vị của người đó.',
               (SELECT COUNT(*) FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted, 0) = 0 AND PhongBanId IS NULL), 'warn'
        UNION ALL SELECT 'PB_LECH', N'Phòng ban không thuộc đơn vị của nhân sự', N'Phòng ban phải nằm trong đơn vị đã gắn.',
               (SELECT COUNT(*) FROM dbo.THONGTINNHANSU t JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId WHERE ISNULL(t.IsDeleted, 0) = 0 AND p.DonViId <> t.DonViId), 'bad'
        UNION ALL SELECT 'PB_NGUNG', N'Nhân sự ở phòng ban đã ngừng / đã xoá', N'Chuyển sang phòng ban đang hoạt động.',
               (SELECT COUNT(*) FROM dbo.THONGTINNHANSU t JOIN dbo.DM_PHONGBAN p ON p.Id = t.PhongBanId WHERE ISNULL(t.IsDeleted, 0) = 0 AND (p.IsActived = 0 OR p.IsDeleted = 1)), 'bad'
        UNION ALL SELECT 'TK_LECH', N'Tài khoản lệch đơn vị / phòng ban với hồ sơ', N'Tài khoản đăng nhập phải cùng đơn vị, phòng ban với hồ sơ nhân sự (quyền, lọc dữ liệu theo đơn vị).',
               (SELECT COUNT(*) FROM dbo.THONGTINNHANSU t WHERE ISNULL(t.IsDeleted, 0) = 0 AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN k WHERE k.NhanSuId = t.Id AND ISNULL(k.IsDeleted, 0) = 0
                    AND (ISNULL(CAST(k.DonViId AS VARCHAR(36)), '') <> ISNULL(CAST(t.DonViId AS VARCHAR(36)), '') OR ISNULL(CAST(k.PhongBanId AS VARCHAR(36)), '') <> ISNULL(CAST(t.PhongBanId AS VARCHAR(36)), '')))), 'warn'
        UNION ALL SELECT 'DV_RONG', N'Đơn vị không có nhân sự / tài khoản / phòng ban', N'Kiểm tra lại: ngừng dùng nếu không còn hoạt động.',
               (SELECT COUNT(*) FROM dbo.DM_DONVI d WHERE d.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.DonViId = d.Id AND ISNULL(n.IsDeleted, 0) = 0)
                    AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN n WHERE n.DonViId = d.Id AND ISNULL(n.IsDeleted, 0) = 0) AND NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN p WHERE p.DonViId = d.Id AND p.IsDeleted = 0)), 'info'
        UNION ALL SELECT 'PB_RONG', N'Phòng ban chưa có nhân sự', N'Phòng ban mới lập hoặc đã giải thể — ngừng dùng nếu không còn hoạt động.',
               (SELECT COUNT(*) FROM dbo.DM_PHONGBAN p WHERE p.IsDeleted = 0 AND p.IsActived = 1 AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU n WHERE n.PhongBanId = p.Id AND ISNULL(n.IsDeleted, 0) = 0)), 'info'
    ) x;
    -- 2) cơ cấu: đơn vị → phòng ban kèm số nhân sự đang làm / tổng, định biên
    SELECT CAST(d.Id AS VARCHAR(36)) DonViId, d.TenGoi DonVi, d.MaSoThue, d.IsActived DonViHoatDong,
           CAST(p.Id AS VARCHAR(36)) PhongBanId, p.Ma, p.TenGoi PhongBan, p.IsActived PhongHoatDong, p.SoLuongDinhBien,
           (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.PhongBanId = p.Id AND ISNULL(n.IsDeleted, 0) = 0 AND n.IsActived = 1) DangLam,
           (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.PhongBanId = p.Id AND ISNULL(n.IsDeleted, 0) = 0) TongNS,
           (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.DonViId = d.Id AND n.PhongBanId IS NULL AND ISNULL(n.IsDeleted, 0) = 0) DonViThieuPB
    FROM dbo.DM_DONVI d LEFT JOIN dbo.DM_PHONGBAN p ON p.DonViId = d.Id AND p.IsDeleted = 0
    WHERE d.IsDeleted = 0
    ORDER BY d.TenGoi, p.TenGoi;
END
GO

-- Chỉ mục DUY NHẤT cho bản ghi còn dùng: phòng ban (đơn vị + tên), (đơn vị + mã); đơn vị (tên). Dữ liệu PROD 03/12: 0 trùng.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DM_PHONGBAN_DonVi_Ten') AND COL_LENGTH('dbo.DM_PHONGBAN', 'TenGoi') BETWEEN 1 AND 800
   AND NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE IsDeleted = 0 GROUP BY DonViId, TenGoi HAVING COUNT(*) > 1)
    CREATE UNIQUE INDEX UX_DM_PHONGBAN_DonVi_Ten ON dbo.DM_PHONGBAN (DonViId, TenGoi) WHERE IsDeleted = 0;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DM_PHONGBAN_DonVi_Ma') AND COL_LENGTH('dbo.DM_PHONGBAN', 'Ma') BETWEEN 1 AND 800
   AND NOT EXISTS (SELECT 1 FROM dbo.DM_PHONGBAN WHERE IsDeleted = 0 AND Ma IS NOT NULL GROUP BY DonViId, Ma HAVING COUNT(*) > 1)
    CREATE UNIQUE INDEX UX_DM_PHONGBAN_DonVi_Ma ON dbo.DM_PHONGBAN (DonViId, Ma) WHERE IsDeleted = 0 AND Ma IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_DM_DONVI_Ten') AND COL_LENGTH('dbo.DM_DONVI', 'TenGoi') BETWEEN 1 AND 800
   AND NOT EXISTS (SELECT 1 FROM dbo.DM_DONVI WHERE IsDeleted = 0 GROUP BY TenGoi HAVING COUNT(*) > 1)
    CREATE UNIQUE INDEX UX_DM_DONVI_Ten ON dbo.DM_DONVI (TenGoi) WHERE IsDeleted = 0;
GO

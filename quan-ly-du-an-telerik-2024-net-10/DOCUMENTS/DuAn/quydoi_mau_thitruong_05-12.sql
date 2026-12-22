/* =====================================================================================================
   ĐỊNH NGHĨA MẪU THEO THỊ TRƯỜNG cho «Thiết lập công việc Dự Án» (CongViecController) — 05/12/2026
   Chạy SAU quydoi_congviec_05-12.sql. Thêm các cách trả công / khoản chi phí phổ biến hiện nay (lao động thời vụ, dịch vụ, số hoá – chỉnh lý,
   xây lắp nhỏ, sự kiện…) vào DM_CONGVIEC + DM_CONGVIEC_QUYDOI để dự án chỉ việc chọn / phân bổ:
   - Mức công / đơn giá để TRỐNG: chỉ là định nghĩa cách quy đổi; mỗi dự án đặt đơn giá theo thời điểm ở Phân bổ nhanh (đơn giá danh mục chỉ tham khảo).
   - Khoản chi phí giá thay đổi từng lần (phí, lệ phí, cầu đường, xăng xe…) để trống đơn giá → người nhập ghi thẳng SỐ TIỀN ở ô sản lượng.
   - «Chi phí khác — tự ghi»: người lao động tự nhập khoản chưa có định nghĩa (nội dung + số tiền) khi nhập chi phí dự án hằng ngày;
     quản lý xem «Gợi ý định nghĩa» (Quy đổi chi phí – nhân công) để tạo định nghĩa chính thức.
   - Không đổi / không xoá công việc đã có (khớp theo Mã, bỏ khoảng trắng); công việc đã có thì KHÔNG đè cách quy đổi đã khai báo.
   Dòng thêm: DM_CONGVIEC.NguoiTao = 'mau-thitruong'. Idempotent.
   PHỤC HỒI: DELETE dbo.DM_CONGVIEC_QUYDOI WHERE NguoiSua = 'mau-thitruong';
             UPDATE dbo.DM_CONGVIEC SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = 'phuc-hoi' WHERE NguoiTao = 'mau-thitruong';
   Đã chạy: (xem cuối tệp)
   ===================================================================================================== */
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @M TABLE (Ma NVARCHAR(50), TenGoi NVARCHAR(200), DinhMuc NVARCHAR(50), DonVi INT, MucCong FLOAT, Cach VARCHAR(20), GioCong FLOAT, NgayChuan FLOAT, TenKy NVARCHAR(30),
                  ChiaTheo VARCHAR(10), BacThang NVARCHAR(MAX), TraNguoiLD BIT, ChungTu TINYINT, GhiChu NVARCHAR(500), YeuCau NVARCHAR(500));
INSERT @M VALUES
-- ---------- NHÂN CÔNG ----------
 (N'congnhat',      N'Công nhật (theo ngày công)',            N'Ngày',  NULL, NULL, 'GIO',       8,  NULL, NULL,    NULL, NULL, 1, 0, N'Phổ thông, thời vụ: trả theo ngày 8 giờ; OT × hệ số.', NULL),
 (N'theogio',       N'Làm theo giờ (bán thời gian)',          N'Giờ',   NULL, NULL, 'GIO',       8,  NULL, NULL,    NULL, NULL, 1, 0, N'Sinh viên, part-time: mức công nhập theo ngày 8 giờ.', NULL),
 (N'trucca12',      N'Trực / bảo vệ theo ca 12 giờ',          N'Ca',    NULL, NULL, 'GIO',       12, NULL, NULL,    NULL, NULL, 1, 0, N'Ca 12 giờ = 1 công.', NULL),
 (N'khoanthang',    N'Khoán lương tháng',                     N'Tháng', NULL, NULL, 'KY',        8,  26,   N'tháng', NULL, NULL, 1, 0, N'Mức khoán / tháng chia 26 ngày công chuẩn — làm thiếu ngày quy đổi theo ngày thực làm.', NULL),
 (N'khoantuan',     N'Khoán theo tuần',                       N'Tuần',  NULL, NULL, 'KY',        8,  6,    N'tuần',  NULL, NULL, 1, 0, N'Mức khoán / tuần chia 6 ngày.', NULL),
 (N'khoandot',      N'Khoán theo đợt / chiến dịch',           N'Đợt',   NULL, NULL, 'KY',        8,  10,   N'đợt',   NULL, NULL, 1, 0, N'Sửa số ngày chuẩn của đợt cho từng dự án.', NULL),
 (N'khoangoi',      N'Khoán trọn gói / người',                N'Gói (trọn gói)', 1, NULL, 'GOI', 8, NULL, NULL,    NULL, NULL, 1, 1, N'Khi chưa hình dung được định mức: tiền = số gói × tiền khoán 1 gói.', N'Biên bản giao khoán / nghiệm thu gói.'),
 (N'khoanduan',     N'Khoán gọn cả dự án (chia theo giờ)',    N'Giờ',   NULL, NULL, 'KHOANDUAN', 8,  NULL, NULL,    'GIO', NULL, 1, 1, N'Tổng tiền khoán của dự án chia cho người lao động theo giờ làm (OT × hệ số).', N'Hợp đồng / biên bản giao khoán.'),
 (N'khoanduansl',   N'Khoán gọn cả dự án (chia theo sản lượng)', N'Sản phẩm', NULL, NULL, 'KHOANDUAN', 8, NULL, NULL, 'SANLUONG', NULL, 1, 1, N'Tổng tiền khoán chia theo sản lượng mỗi người.', N'Hợp đồng / biên bản giao khoán.'),
 (N'sanpham',       N'Lương sản phẩm (theo định mức)',        N'Sản phẩm', NULL, NULL, 'SANLUONG', 8, NULL, NULL,   NULL, NULL, 1, 0, N'Tiền = sản lượng ÷ định mức × mức công.', NULL),
 (N'sanphamluytien',N'Lương sản phẩm lũy tiến',               N'Sản phẩm', 3000, NULL, 'BACTHANG', 8, NULL, NULL,   NULL, N'[{"Tu":0,"HeSo":1},{"Tu":3000,"HeSo":1.2},{"Tu":4000,"HeSo":1.5}]', 1, 0, N'Vượt định mức 3.000 → ×1,2; vượt 4.000 → ×1,5 (sửa mốc theo dự án).', NULL),
 (N'hoahong',       N'Hoa hồng / % doanh thu',                N'đồng',  NULL, NULL, 'TYLE',      8,  NULL, NULL,    NULL, NULL, 1, 1, N'Sản lượng = doanh thu (đ); mức công = tỷ lệ %.', N'Hợp đồng / hoá đơn bán hàng.'),
 (N'nghiemthupt',   N'Theo % giá trị nghiệm thu',             N'đồng',  NULL, NULL, 'TYLE',      8,  NULL, NULL,    NULL, NULL, 1, 1, N'Sản lượng = giá trị khối lượng nghiệm thu (đ); mức công = tỷ lệ % được hưởng.', N'Biên bản nghiệm thu khối lượng.'),
-- ---------- KHOẢN CHI PHÍ (ghi khi chấm công / nhập chi phí hằng ngày) ----------
 (N'cp-muasam',     N'Mua sắm vật tư, dụng cụ',               N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 2, N'Ghi số tiền; ghi rõ mặt hàng ở nội dung.', N'Hoá đơn / phiếu mua hàng.'),
 (N'cp-thuethietbi',N'Thuê máy móc, thiết bị',                N'Ngày',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 2, N'Có đơn giá thuê / ngày thì nhập ở Phân bổ nhanh; trống thì ghi số tiền.', N'Hợp đồng / phiếu thuê.'),
 (N'cp-thuenha',    N'Thuê nhà, kho bãi, mặt bằng',           N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 0, 2, N'Thường công ty chi trực tiếp.', N'Hợp đồng thuê + phiếu thu.'),
 (N'cp-thuenhancong',N'Thuê nhân công ngoài / dịch vụ',       N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 2, N'Thuê khoán người ngoài danh sách.', N'Hợp đồng / giấy biên nhận.'),
 (N'cp-vanchuyen',  N'Vận chuyển, bốc xếp',                   N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Phiếu / hoá đơn vận chuyển.'),
 (N'cp-xangxe',     N'Xăng xe, đi lại',                       N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Hoá đơn xăng / vé.'),
 (N'cp-cauduong',   N'Phí cầu đường, BOT, gửi xe',            N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Vé / biên lai.'),
 (N'cp-phi',        N'Phí, lệ phí (hành chính, công chứng…)', N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 2, NULL, N'Biên lai thu phí, lệ phí.'),
 (N'cp-luutru',     N'Lưu trú, nhà nghỉ',                     N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 2, NULL, N'Hoá đơn lưu trú.'),
 (N'cp-anuong',     N'Ăn uống, nước uống tại hiện trường',    N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Hoá đơn / phiếu.'),
 (N'cp-congtac',    N'Phụ cấp công tác',                      N'Ngày',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 0, N'Đặt đơn giá / ngày theo quy chế ở Phân bổ nhanh.', NULL),
 (N'cp-inan',       N'In ấn, photo, văn phòng phẩm',          N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Hoá đơn.'),
 (N'cp-buuchinh',   N'Bưu chính, chuyển phát',                N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Biên lai gửi.'),
 (N'cp-vienthong',  N'Điện thoại, internet',                  N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Hoá đơn cước.'),
 (N'cp-baoho',      N'Bảo hộ lao động',                       N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, NULL, N'Hoá đơn.'),
 (N'cp-suachua',    N'Sửa chữa, bảo dưỡng',                   N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 2, NULL, N'Hoá đơn / biên bản sửa chữa.'),
 (N'cp-khac',       N'Chi phí khác — tự ghi',                 N'đồng',  NULL, NULL, 'CHIPHI', NULL, NULL, NULL,    NULL, NULL, 1, 1, N'Khoản chưa có định nghĩa: người lao động tự ghi nội dung + số tiền khi nhập chi phí hằng ngày; quản lý xem «Gợi ý định nghĩa» để tạo định nghĩa chính thức.', N'Chứng từ nếu có.');

-- 1) công việc chưa có (theo Mã, bỏ khoảng trắng) → thêm
INSERT dbo.DM_CONGVIEC (Id, Ma, TenGoi, DinhMuc, DonVi, MucCongMin, YeuCauSp, LoaiChamCongId, NgayTao, NguoiTao, IsDeleted)
SELECT NEWID(), m.Ma, m.TenGoi, m.DinhMuc, m.DonVi, m.MucCong, m.YeuCau,
       CASE WHEN m.Cach IN ('SANLUONG', 'GOI', 'BACTHANG', 'TYLE', 'CHIPHI') OR (m.Cach = 'KHOANDUAN' AND m.ChiaTheo = 'SANLUONG') THEN 2 ELSE 1 END,
       GETDATE(), 'mau-thitruong', 0
FROM @M m WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(c.Ma))) = LOWER(m.Ma));
PRINT N'Thêm định nghĩa: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

-- 2) cách quy đổi cho các công việc trên (chưa khai báo mới thêm — không đè)
INSERT dbo.DM_CONGVIEC_QUYDOI (CongViecId, Cach, GioCong, NgayChuan, TenKy, ChiaTheo, BacThang, GhiChu, TraNguoiLD, ChungTu, NguoiSua)
SELECT c.Id, m.Cach, m.GioCong, m.NgayChuan, m.TenKy, m.ChiaTheo, m.BacThang, m.GhiChu, m.TraNguoiLD, m.ChungTu, 'mau-thitruong'
FROM @M m
CROSS APPLY (SELECT TOP 1 c.Id FROM dbo.DM_CONGVIEC c WHERE ISNULL(c.IsDeleted, 0) = 0 AND LOWER(LTRIM(RTRIM(c.Ma))) = LOWER(m.Ma) ORDER BY c.NgayTao DESC) c
WHERE NOT EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = c.Id);
PRINT N'Khai báo cách quy đổi: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));
COMMIT;
GO

/* ===== ĐÃ CHẠY DEV + PROD 05/12/2026 (thứ tự: ChamCong/BM12/giocong_linhhoat_05-12.sql → DuAn/quydoi_congviec_05-12.sql → DuAn/quydoi_mau_thitruong_05-12.sql)
   Sao lưu định nghĩa PROD trước khi chạy: DuAn/_saoluu_PROD_truoc_giocong_quydoi_05-12.sql
   Kiểm PROD: 507 dòng chấm công tổng 98.874.062,5 không đổi; fn_CL_QuyDoi khớp 507/507; đầu ra sp_BANGLUONGCHINHLY_GetListPaging + _GIAODICH 18 bộ (dự án × nơi làm × tháng) trùng trước/sau;
   mẫu thị trường: +30 công việc (13 nhân công + 17 khoản chi phí, NguoiTao mau-thitruong), trang QR thấy 17 khoản cp-*.
   md5 OBJECT_DEFINITION DEV = PROD (12/12):
   fn_CL_ThanhTienCong 92D50AD8E4D74C6D2B3BB22ACEEB4FA4 · fn_CL_CHAMNHANH_ThanhTien E58CCEAD0B9871B68EFCB0DA404146F9 · fn_CL_QuyDoi 7215919394F0FDF45EC80C88E54AF6C0
   fn_CL_QuyDoi_Tien 3427B5EF0AD30C579F77F2DD54F82BDD · sp_CL_QuyDoi_KhoanDuAn A8319DF1239FF31998231184DF66C091 · sp_DM_CONGVIEC_QUYDOI 66E807C5607D9DE9699DD414E7EBB216
   sp_CL_DongBoThanhTien E14EA47BFB15535AC8DC766CB35F64DA · sp_BANGLUONGCHINHLY_GetListPaging BF5DCDDBB1208BB772A99DE853933123 · sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging 14A32960C26E0D322FE76437B7F20C72
   sp_CL_CHAMNHANH_GhiCong FE57BEC05EB062EF21B664FB79D9B4BC · sp_CL_CHAMNHANH_DongBoChiPhi 9EE02713489189E2A0FF0E3A1F3CBA9A · sp_DUAN_PHANBO_CONGVIEC CEEB66BEF3B7AEFF4C0CA7CCA7038584
   (Ghi chú «PROD: CHƯA» bên trong định nghĩa fn_CL_ThanhTienCong là chữ cũ — giữ nguyên để md5 khớp.) ===== */

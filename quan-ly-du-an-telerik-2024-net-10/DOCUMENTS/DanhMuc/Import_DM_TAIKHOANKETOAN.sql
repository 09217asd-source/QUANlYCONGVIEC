-- ==========================================================================
-- SCRIPT IMPORT HỆ THỐNG TÀI KHOẢN KẾ TOÁN (THÔNG TƯ 99/2025/TT-BTC)
-- BẢNG DÍCH: [dbo].[DM_TAIKHOANKETOAN]
-- ==========================================================================

SET NOCOUNT ON;
BEGIN TRANSACTION;
BEGIN TRY

    -- 1. Tạo bảng tạm để chứa dữ liệu từ file Excel
    IF OBJECT_ID('tempdb..#TmpTaiKhoan') IS NOT NULL DROP TABLE #TmpTaiKhoan;
    CREATE TABLE #TmpTaiKhoan (
        MaTaiKhoan VARCHAR(20),
        TenTaiKhoan NVARCHAR(256),
        MaTaiKhoanCha VARCHAR(20) NULL
    );

    -- 2. Chèn dữ liệu Tài khoản Cấp 1 (71 tài khoản)
    INSERT INTO #TmpTaiKhoan (MaTaiKhoan, TenTaiKhoan, MaTaiKhoanCha) VALUES
        ('111', N'Tiền mặt', NULL),
        ('112', N'Tiền gửi không kỳ hạn', NULL),
        ('113', N'Tiền đang chuyển', NULL),
        ('121', N'Chứng khoán kinh doanh', NULL),
        ('128', N'Đầu tư nắm giữ đến ngày đáo hạn', NULL),
        ('131', N'Phải thu của khách hàng', NULL),
        ('133', N'Thuế GTGT được khấu trừ', NULL),
        ('136', N'Phải thu nội bộ', NULL),
        ('138', N'Phải thu khác', NULL),
        ('141', N'Tạm ứng', NULL),
        ('151', N'Hàng mua đang đi đường', NULL),
        ('152', N'Nguyên liệu, vật liệu', NULL),
        ('153', N'Công cụ, dụng cụ', NULL),
        ('154', N'Chi phí sản xuất, kinh doanh dở dang', NULL),
        ('155', N'Sản phẩm', NULL),
        ('156', N'Hàng hóa', NULL),
        ('157', N'Hàng gửi đi bán', NULL),
        ('158', N'Nguyên liệu, vật tư tại kho bảo thuế', NULL),
        ('171', N'Giao dịch mua, bán lại trái phiếu chính phủ', NULL),
        ('211', N'Tài sản cố định hữu hình', NULL),
        ('212', N'Tài sản cố định thuê tài chính', NULL),
        ('213', N'Tài sản cố định vô hình', NULL),
        ('214', N'Hao mòn tài sản cố định', NULL),
        ('215', N'Tài sản sinh học', NULL),
        ('217', N'Bất động sản đầu tư', NULL),
        ('221', N'Đầu tư vào công ty con', NULL),
        ('222', N'Đầu tư vào công ty liên doanh, liên kết', NULL),
        ('228', N'Đầu tư khác', NULL),
        ('229', N'Dự phòng tổn thất tài sản', NULL),
        ('241', N'Xây dựng cơ bản dở dang', NULL),
        ('242', N'Chi phí chờ phân bổ', NULL),
        ('243', N'Tài sản thuế thu nhập hoãn lại', NULL),
        ('244', N'Ký quỹ, ký cược', NULL),
        ('331', N'Phải trả cho người bán', NULL),
        ('332', N'Phải trả cổ tức, lợi nhuận', NULL),
        ('333', N'Thuế và các khoản phải nộp Nhà nước', NULL),
        ('334', N'Phải trả người lao động', NULL),
        ('335', N'Chi phí phải trả', NULL),
        ('336', N'Phải trả nội bộ', NULL),
        ('337', N'Thanh toán theo tiến độ hợp đồng xây dựng', NULL),
        ('338', N'Phải trả, phải nộp khác', NULL),
        ('341', N'Vay và nợ thuê tài chính', NULL),
        ('343', N'Trái phiếu phát hành', NULL),
        ('344', N'Nhận ký quỹ, ký cược', NULL),
        ('347', N'Thuế thu nhập hoãn lại phải trả', NULL),
        ('352', N'Dự phòng phải trả', NULL),
        ('353', N'Quỹ khen thưởng, phúc lợi', NULL),
        ('356', N'Quỹ phát triển khoa học và công nghệ', NULL),
        ('357', N'Quỹ bình ổn giá', NULL),
        ('411', N'Vốn đầu tư của chủ sở hữu', NULL),
        ('412', N'Chênh lệch đánh giá lại tài sản', NULL),
        ('413', N'Chênh lệch tỷ giá hối đoái', NULL),
        ('414', N'Quỹ đầu tư phát triển', NULL),
        ('418', N'Các quỹ khác thuộc vốn chủ sở hữu', NULL),
        ('419', N'Cổ phiếu mua lại của chính mình', NULL),
        ('421', N'Lợi nhuận sau thuế chưa phân phối', NULL),
        ('511', N'Doanh thu bán hàng và cung cấp dịch vụ', NULL),
        ('515', N'Doanh thu hoạt động tài chính', NULL),
        ('521', N'Các khoản giảm trừ doanh thu', NULL),
        ('621', N'Chi phí nguyên liệu, vật liệu trực tiếp', NULL),
        ('622', N'Chi phí nhân công trực tiếp', NULL),
        ('623', N'Chi phí sử dụng máy thi công', NULL),
        ('627', N'Chi phí sản xuất chung', NULL),
        ('632', N'Giá vốn hàng bán', NULL),
        ('635', N'Chi phí tài chính', NULL),
        ('641', N'Chi phí bán hàng', NULL),
        ('642', N'Chi phí quản lý doanh nghiệp', NULL),
        ('711', N'Thu nhập khác', NULL),
        ('811', N'Chi phí khác', NULL),
        ('821', N'Chi phí thuế thu nhập doanh nghiệp', NULL),
        ('911', N'Xác định kết quả kinh doanh', NULL);

    -- 3. Chèn dữ liệu Tài khoản Cấp 2 (117 tài khoản con)
    INSERT INTO #TmpTaiKhoan (MaTaiKhoan, TenTaiKhoan, MaTaiKhoanCha) VALUES
        ('1111', N'Tiền mặt', '111'),
        ('1112', N'Ngoại tệ', '111'),
        ('1121', N'Tiền gửi ngân hàng', '112'),
        ('1122', N'Tiền gửi ngân hàng (Ngoại tệ)', '112'),
        ('1281', N'Tiền gửi có kỳ hạn', '128'),
        ('1282', N'Trái phiếu', '128'),
        ('1283', N'Cho vay', '128'),
        ('1288', N'Các khoản đầu tư khác nắm giữ đến ngày đáo hạn', '128'),
        ('1331', N'Thuế GTGT được khấu trừ của hàng hóa, dịch vụ', '133'),
        ('1332', N'Thuế GTGT được khấu trừ của TSCĐ', '133'),
        ('1361', N'Vốn kinh doanh ở đơn vị trực thuộc', '136'),
        ('1362', N'Phải thu nội bộ về chênh lệch tỷ giá', '136'),
        ('1363', N'Phải thu nội bộ về chi phí đi vay đủ điều kiện được vốn hoá', '136'),
        ('1368', N'Phải thu nội bộ khác', '136'),
        ('1381', N'Tài sản thiếu chờ xử lý', '138'),
        ('1383', N'Thuế TTĐB của hàng nhập khẩu', '138'),
        ('1388', N'Phải thu khác', '138'),
        ('2141', N'Hao mòn TSCĐ hữu hình', '214'),
        ('2142', N'Hao mòn TSCĐ thuê tài chính', '214'),
        ('2143', N'Hao mòn TSCĐ vô hình', '214'),
        ('2147', N'Hao mòn BĐSĐT', '214'),
        ('2151', N'Súc vật nuôi cho sản phẩm định kỳ', '215'),
        ('21511', N'Súc vật nuôi cho sản phẩm định kỳ chưa đạt đến giai đoạn trưởng thành', '215'),
        ('21512', N'Súc vật nuôi cho sản phẩm định kỳ đạt đến giai đoạn trưởng thành', '215'),
        ('215121', N'Nguyên giá', '215'),
        ('215122', N'Giá trị khấu hao lũy kế', '215'),
        ('2152', N'Súc vật nuôi lấy sản phẩm một lần', '215'),
        ('2153', N'Cây trồng theo mùa vụ hoặc lấy sản phẩm một làn', '215'),
        ('2281', N'Đầu tư góp vốn vào đơn vị khác', '228'),
        ('2288', N'Đầu tư khác', '228'),
        ('2291', N'Dự phòng giảm giá chứng khoán kinh doanh', '229'),
        ('2292', N'Dự phòng tổn thất đầu tư vào đơn vị khác', '229'),
        ('2293', N'Dự phòng phải thu khó đòi', '229'),
        ('2294', N'Dự phòng giảm giá hàng tồn kho', '229'),
        ('2295', N'Dự phòng tổn thất tài sản sinh học', '229'),
        ('2411', N'Mua sắm TSCĐ', '241'),
        ('2412', N'Xây dựng cơ bản', '241'),
        ('2413', N'Sửa chữa, bảo dưỡng định kỳ TSCĐ', '241'),
        ('2414', N'Nâng cấp, cải tạo TSCĐ', '241'),
        ('3331', N'Thuế giá trị gia tăng phải nộp', '333'),
        ('33311', N'Thuế GTGT đầu ra', '333'),
        ('33312', N'Thuế GTGT hàng nhập khẩu', '333'),
        ('3332', N'Thuế tiêu thụ đặc biệt', '333'),
        ('3333', N'Thuế xuất, nhập khẩu', '333'),
        ('3334', N'Thuế thu nhập doanh nghiệp', '333'),
        ('3335', N'Thuế thu nhập cá nhân', '333'),
        ('3336', N'Thuế tài nguyên', '333'),
        ('3337', N'Thuế nhà đất, tiền thuê đất', '333'),
        ('3338', N'Thuế bảo vệ môi trường và các loại thuế khác', '333'),
        ('33381', N'Thuế bảo vệ môi trường', '333'),
        ('33382', N'Các loại thuế khác', '333'),
        ('3339', N'Phí, lệ phí và các khoản phải nộp khác', '333'),
        ('3361', N'Phải trả nội bộ về vốn kinh doanh', '336'),
        ('3362', N'Phải trả nội bộ về chênh lệch tỷ giá', '336'),
        ('3363', N'Phải trả nội bộ về chi phí đi vay đủ điều kiện được vốn hoá', '336'),
        ('3368', N'Phải trả nội bộ khác', '336'),
        ('3381', N'Tài sản thừa chờ giải quyết', '338'),
        ('3382', N'Kinh phí công đoàn', '338'),
        ('3383', N'Bảo hiểm xã hội', '338'),
        ('3384', N'Bảo hiểm y tế', '338'),
        ('3386', N'Bảo hiểm thất nghiệp', '338'),
        ('3387', N'Doanh thu chờ phân bổ', '338'),
        ('3388', N'Phải trả, phải nộp khác', '338'),
        ('3411', N'Các khoản đi vay', '341'),
        ('3412', N'Nợ thuê tài chính', '341'),
        ('3431', N'Trái phiếu thường', '343'),
        ('3432', N'Trái phiếu chuyển đổi', '343'),
        ('3521', N'Dự phòng bảo hành sản phẩm, hàng hóa', '352'),
        ('3522', N'Dự phòng bảo hành công trình xây dựng', '352'),
        ('3523', N'Dự phòng tái cơ cấu doanh nghiệp', '352'),
        ('3525', N'Dự phòng phải trả khác', '352'),
        ('3531', N'Quỹ khen thưởng', '353'),
        ('3532', N'Quỹ phúc lợi', '353'),
        ('3533', N'Quỹ phúc lợi đã hình thành TSCĐ', '353'),
        ('3534', N'Quỹ thưởng ban quản lý điều hành công ty', '353'),
        ('3561', N'Quỹ phát triển khoa học và công nghệ', '356'),
        ('3562', N'Quỹ phát triển khoa học và công nghệ đã hình thành tài sản', '356'),
        ('4111', N'Vốn góp của chủ sở hữu', '411'),
        ('41111', N'Cổ phiếu phổ thông có quyền biểu quyết', '411'),
        ('41112', N'Cổ phiếu ưu đãi', '411'),
        ('4112', N'Thặng dư vốn', '411'),
        ('4113', N'Quyền chọn chuyển đổi trái phiếu', '411'),
        ('4118', N'Vốn khác', '411'),
        ('4211', N'Lợi nhuận sau thuế chưa phân phối lũy kế đến cuối năm trước', '421'),
        ('4212', N'Lợi nhuận sau thuế chưa phân phối năm nay', '421'),
        ('6231', N'Chi phí nhân công', '623'),
        ('6232', N'Chi phí vật liệu', '623'),
        ('6233', N'Chi phí dụng cụ sản xuất', '623'),
        ('6234', N'Chi phí khấu hao máy thi công', '623'),
        ('6237', N'Chi phí dịch vụ mua ngoài', '623'),
        ('6238', N'Chi phí bằng tiền khác', '623'),
        ('6271', N'Chi phí nhân viên phân xưởng', '627'),
        ('6272', N'Chi phí vật liệu', '627'),
        ('6273', N'Chi phí dụng cụ sản xuất', '627'),
        ('6274', N'Chi phí khấu hao TSCĐ', '627'),
        ('6275', N'Thuế, phí, lệ phí', '627'),
        ('6277', N'Chi phí dịch vụ mua ngoài', '627'),
        ('6278', N'Chi phí bằng tiền khác', '627'),
        ('6411', N'Chi phí nhân viên', '641'),
        ('6412', N'Chi phí vật liệu, bao bì', '641'),
        ('6413', N'Chi phí dụng cụ, đồ dùng', '641'),
        ('6414', N'Chi phí khấu hao TSCĐ', '641'),
        ('6415', N'Thuế, phí, lệ phí', '641'),
        ('6417', N'Chi phí dịch vụ mua ngoài', '641'),
        ('6418', N'Chi phí bằng tiền khác', '641'),
        ('6421', N'Chi phí nhân viên quản lý', '642'),
        ('6422', N'Chi phí vật liệu quản lý', '642'),
        ('6423', N'Chi phí đồ dùng văn phòng', '642'),
        ('6424', N'Chi phí khấu hao TSCĐ', '642'),
        ('6425', N'Thuế, phí và lệ phí', '642'),
        ('6426', N'Chi phí dự phòng', '642'),
        ('6427', N'Chi phí dịch vụ mua ngoài', '642'),
        ('6428', N'Chi phí bằng tiền khác', '642'),
        ('8211', N'Chi phí thuế TNDN hiện hành', '821'),
        ('82111', N'Chi phí thuế thu nhập doanh nghiệp hiện hành theo quy định của Luật thuế thu nhập doanh nghiệp', '821'),
        ('82112', N'Chi phí thuế thu nhập doanh nghiệp bổ sung theo quy định về thuế tối thiểu toàn cầu', '821'),
        ('8212', N'Chi phí thuế TNDN hoãn lại', '821');

    -- 4. INSERT Cấp 1 vào bảng DM_TAIKHOANKETOAN (ParentId = NULL)
    INSERT INTO [dbo].[DM_TAIKHOANKETOAN] (
        [Id], [MaTaiKhoan], [TenTaiKhoan], [ParentId], [NgayTao], [NguoiTao], [NgaySua], [NguoiSua], [IsActived], [IsDeleted]
    )
    SELECT
        NEWID(), t.MaTaiKhoan, t.TenTaiKhoan, NULL, GETDATE(), 'admin', GETDATE(), 'admin', 1, 0
    FROM #TmpTaiKhoan t
    WHERE t.MaTaiKhoanCha IS NULL
      AND NOT EXISTS (
          SELECT 1 FROM [dbo].[DM_TAIKHOANKETOAN] x 
          WHERE x.MaTaiKhoan = t.MaTaiKhoan AND x.IsDeleted = 0
      );

    -- 5. INSERT Cấp 2 vào bảng DM_TAIKHOANKETOAN (Map với ParentId của tài khoản cha)
    INSERT INTO [dbo].[DM_TAIKHOANKETOAN] (
        [Id], [MaTaiKhoan], [TenTaiKhoan], [ParentId], [NgayTao], [NguoiTao], [NgaySua], [NguoiSua], [IsActived], [IsDeleted]
    )
    SELECT
        NEWID(), t.MaTaiKhoan, t.TenTaiKhoan, p.Id, GETDATE(), 'admin', GETDATE(), 'admin', 1, 0
    FROM #TmpTaiKhoan t
    INNER JOIN [dbo].[DM_TAIKHOANKETOAN] p ON p.MaTaiKhoan = t.MaTaiKhoanCha AND p.IsDeleted = 0
    WHERE t.MaTaiKhoanCha IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM [dbo].[DM_TAIKHOANKETOAN] x 
          WHERE x.MaTaiKhoan = t.MaTaiKhoan AND x.IsDeleted = 0
      );

    DROP TABLE #TmpTaiKhoan;
    COMMIT TRANSACTION;
    PRINT N'>>> ĐÃ IMPORT THÀNH CÔNG HỆ THỐNG TÀI KHOẢN KẾ TOÁN VÀO DM_TAIKHOANKETOAN! <<<';
END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
    RAISERROR(N'Lỗi khi import dữ liệu: %s', 16, 1, @ErrMsg);
END CATCH;
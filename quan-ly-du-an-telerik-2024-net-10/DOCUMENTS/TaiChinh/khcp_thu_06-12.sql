/* =====================================================================================================
   KẾ HOẠCH THU DỰ ÁN ↔ THỰC THU ↔ HỒ SƠ THANH TOÁN — đưa phía THU vào kế hoạch chi phí (06/12/2026)
   Chủ dự án: «Cập nhật thêm quản lý thu dự án và đưa vào kế hoạch luôn». Đặc tả: ~/Documents/mau/Nghiep vu cap nhat.md mục 5.1.

   KHÔNG tạo bảng mới — liên kết dữ liệu thu sẵn có (một nguồn):
     · Kế hoạch thu theo đợt  = DUAN_QUANLYDUAN_DOTTHANHTOAN (đợt thanh toán HĐ, QLDA 360 / Điều hành tài chính / Theo dõi thu)
                                 + 2 cột mới: LoaiDot (1 tạm ứng · 2 thanh toán theo nghiệm thu · 3 phụ lục tăng KL · 4 quyết toán/bảo hành · 9 khác)
                                              PhuLucId → DUAN_QUANLYDUAN_PHULUCHD (đợt tạm ứng/thanh toán bổ sung của phụ lục)
                                 (bảng có entity EF nhưng 2 cột NULL không bị EF đọc/ghi → an toàn, không cần deploy BE trước)
     · Hợp đồng / phụ lục       = DUAN_QUANLYDUAN_HOPDONG / _PHULUCHD
     · Thực thu                 = phiếu thu TAICHINH_QUANLYTHU (theo dự án) + đợt đánh dấu đã thu mà chưa gắn phiếu thu
                                  (cùng quy tắc sp_DUAN_DieuHanhTaiChinh / sp_DUAN_KHCP_TheoDoi). Phiếu thu ↔ HĐ (dòng THU) ↔ đợt (dòng CANTRU) ở KT_HOPDONG_THUTRUOC
     · Hồ sơ thanh toán         = TC_THU_THEODOI (Theo dõi thu & hồ sơ lưu, gắn DotThanhToanId) + tệp KT_DINHKEM RefType 'TCTHU'
     · Kế hoạch chi             = DUAN_KEHOACH_CHIPHI (phiên bản mới nhất) → lãi dự kiến = kế hoạch thu − kế hoạch chi
     · Lịch sử sửa đợt          = DUAN_DIEUHANH_LS (Bang 'DOTTT', chung với sheet Điều hành) → phục hồi theo lần.

   SP cổng dbo.sp_DUAN_KHCP_Thu @iLenh:
     DS       danh sách dự án: kế hoạch thu / đã thu / còn phải thu / đợt quá hạn / cảnh báo hồ sơ / lần thu kế tiếp
     DUAN     một dự án: 1 tổng · 2 đợt (trạng thái tiền + hồ sơ + «Cần làm gì?») · 3 thực thu · 4 theo tháng · 5 hợp đồng · 6 phụ lục
     LUU      thêm/sửa nhiều đợt (@iDanhSach = [{Id?,DuAnId,TenDot,LoaiDot,SoTien|TyLePhanTram,NgayDuKien,MocDieuKien,…}])
     XOA      xoá mềm đợt (@iDanhSach = {"Id":".."}) — đợt đã gắn phiếu thu thì không xoá
     HOSO     cập nhật hồ sơ thanh toán của đợt vào TC_THU_THEODOI (tạo nếu chưa có) + lịch sử TC_THU_THEODOI_LS
     GANPHIEU gắn phiếu thu (cùng dự án) vào đợt = sp_KT_THUTRUOC_GanPhieuThu (phiếu → HĐ) + sp_KT_THUTRUOC_CanTru (→ đợt)
     LS       lịch sử sửa đợt của dự án · PHUCHOI phục hồi một lần sửa (@iDanhSach = {"LanId":".."})
   Quyền do BE kiểm (quyền «Quản lý chi phí dự án»: XEM đọc, CAPNHAT ghi; mức xem tiền như khcp-*).
   Idempotent (IF COL_LENGTH / CREATE OR ALTER). Không trigger, không sửa dữ liệu cũ.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án «Chạy PROD»; md5 sp_DUAN_KHCP_Thu 5D2C14A7… khớp DEV). Phục hồi: DROP PROCEDURE dbo.sp_DUAN_KHCP_Thu; DROP INDEX IX_DUAN_DOTTT_DuAn; DROP 2 cột LoaiDot/PhuLucId (đều NULL khi chưa dùng).
   ===================================================================================================== */
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN', 'LoaiDot') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN ADD LoaiDot TINYINT NULL;
GO
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN', 'PhuLucId') IS NULL
    ALTER TABLE dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN ADD PhuLucId UNIQUEIDENTIFIER NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DUAN_DOTTT_DuAn' AND object_id = OBJECT_ID('dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN'))
    CREATE INDEX IX_DUAN_DOTTT_DuAn ON dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (DuAnId, IsDeleted) INCLUDE (SoTien, NgayDuKien, NgayThucTe, DaThanhToan);
GO

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_Thu
    @iLenh                VARCHAR(20) = 'DS',
    @iDuAnId              UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId          UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem              INT = 1,               -- 0: không xem tiền → từ chối
    @iUserName            VARCHAR(256) = NULL,
    @iDanhSach            NVARCHAR(MAX) = NULL,
    @iLyDo                NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @lenh VARCHAR(20) = UPPER(LTRIM(RTRIM(ISNULL(@iLenh, 'DS'))));
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    IF ISNULL(@iMucXem, 0) < 1 THROW 51901, N'Cần quyền xem chi phí / doanh thu dự án.', 1;
    IF @iDanhSach IS NOT NULL AND ISJSON(@iDanhSach) <> 1 THROW 51902, N'Dữ liệu gửi lên không hợp lệ.', 1;

    /* ===================================== GHI ===================================== */
    IF @lenh IN ('LUU', 'XOA', 'PHUCHOI')
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0) THROW 51903, N'Không xác định được người sửa.', 1;
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        CREATE TABLE #in (Stt INT, Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Moi BIT);
        CREATE TABLE #s (Stt INT IDENTITY(1, 1), Id UNIQUEIDENTIFIER, Truong VARCHAR(40), GiaTri NVARCHAR(1000));
        DECLARE @lanGoc UNIQUEIDENTIFIER;

        IF @lenh = 'LUU'
        BEGIN
            DECLARE @arr NVARCHAR(MAX) = CASE WHEN LEFT(LTRIM(@iDanhSach), 1) = '[' THEN @iDanhSach ELSE N'[' + @iDanhSach + N']' END;
            INSERT #in (Stt, Id, DuAnId, Moi)
            SELECT CAST(j.[key] AS INT), TRY_CAST(JSON_VALUE(j.value, '$.Id') AS UNIQUEIDENTIFIER), TRY_CAST(JSON_VALUE(j.value, '$.DuAnId') AS UNIQUEIDENTIFIER), 0
            FROM OPENJSON(@arr) j;
            UPDATE i SET Moi = 1, Id = ISNULL(i.Id, NEWID()) FROM #in i
            WHERE i.Id IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = i.Id);
            UPDATE i SET DuAnId = x.DuAnId FROM #in i JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = i.Id WHERE i.Moi = 0;
            IF EXISTS (SELECT 1 FROM #in WHERE DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = #in.DuAnId AND d.IsDeleted = 0))
                THROW 51904, N'Đợt thu chưa gắn dự án hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM #in i JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = i.Id WHERE i.Moi = 0 AND ISNULL(x.IsDeleted, 0) = 1)
                THROW 51905, N'Đợt thu đã bị xoá — phục hồi trước khi sửa.', 1;
            INSERT #s (Id, Truong, GiaTri)
            SELECT i.Id, k.[key], NULLIF(LTRIM(RTRIM(k.value)), N'')
            FROM OPENJSON(@arr) j JOIN #in i ON i.Stt = CAST(j.[key] AS INT)
            CROSS APPLY OPENJSON(j.value) k
            WHERE k.[key] IN ('TenDot', 'SoDot', 'LoaiDot', 'HopDongId', 'PhuLucId', 'MocDieuKien', 'TyLePhanTram', 'SoTien', 'NgayDuKien',
                              'NgayNghiemThu', 'NgayXuatHoaDon', 'SoHoaDon', 'NgayThucTe', 'DaThanhToan', 'GhiChu');
            -- có tỷ lệ mà không có số tiền → số tiền = tỷ lệ × (phụ lục nếu đợt phụ lục, ngược lại giá trị hợp đồng / giá trị HĐ dự án)
            INSERT #s (Id, Truong, GiaTri)
            SELECT i.Id, 'SoTien', CONVERT(NVARCHAR(50), CAST(ROUND(TRY_CAST(t.GiaTri AS FLOAT) / 100.0 *
                       COALESCE(pl.GiaTriThayDoi, NULLIF(h.GiaTriHopDong, 0), NULLIF(da.GiaTriHD, 0), 0), 0) AS DECIMAL(18, 0)))
            FROM #in i JOIN #s t ON t.Id = i.Id AND t.Truong = 'TyLePhanTram' AND t.GiaTri IS NOT NULL
            LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = i.Id
            OUTER APPLY (SELECT TOP 1 TRY_CAST(GiaTri AS UNIQUEIDENTIFIER) v FROM #s s WHERE s.Id = i.Id AND s.Truong = 'PhuLucId') sp
            OUTER APPLY (SELECT TOP 1 TRY_CAST(GiaTri AS UNIQUEIDENTIFIER) v FROM #s s WHERE s.Id = i.Id AND s.Truong = 'HopDongId') sh
            LEFT JOIN dbo.DUAN_QUANLYDUAN_PHULUCHD pl ON pl.Id = COALESCE(sp.v, x.PhuLucId) AND ISNULL(pl.IsDeleted, 0) = 0
            OUTER APPLY (SELECT TOP 1 hh.GiaTriHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG hh WHERE ISNULL(hh.IsDeleted, 0) = 0
                         AND (hh.Id = COALESCE(sh.v, x.HopDongId) OR (COALESCE(sh.v, x.HopDongId) IS NULL AND hh.DuAnId = i.DuAnId)) ORDER BY hh.NgayTao) h
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = i.DuAnId
            WHERE NOT EXISTS (SELECT 1 FROM #s s WHERE s.Id = i.Id AND s.Truong = 'SoTien' AND s.GiaTri IS NOT NULL);
            -- nhập ngày tiền về mà không nói «đã thanh toán» → ghi kèm (để nhật ký / phục hồi đủ)
            INSERT #s (Id, Truong, GiaTri)
            SELECT t.Id, 'DaThanhToan', CASE WHEN t.GiaTri IS NOT NULL THEN N'1' ELSE N'0' END FROM #s t
            WHERE t.Truong = 'NgayThucTe' AND NOT EXISTS (SELECT 1 FROM #s d WHERE d.Id = t.Id AND d.Truong = 'DaThanhToan');
            DELETE s FROM #s s WHERE s.Truong = 'SoTien' AND s.GiaTri IS NULL AND EXISTS (SELECT 1 FROM #s t WHERE t.Id = s.Id AND t.Truong = 'SoTien' AND t.GiaTri IS NOT NULL);
        END
        ELSE IF @lenh = 'XOA'
        BEGIN
            DECLARE @xId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.Id') AS UNIQUEIDENTIFIER);
            INSERT #in SELECT 1, x.Id, x.DuAnId, 0 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @xId AND ISNULL(x.IsDeleted, 0) = 0;
            IF NOT EXISTS (SELECT 1 FROM #in) THROW 51906, N'Không tìm thấy đợt thu.', 1;
            IF EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = @xId AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU')
                THROW 51907, N'Đợt đã được cấn trừ tiền thu — huỷ cấn trừ (Hợp đồng › Thu trước) trước khi xoá.', 1;
            INSERT #s (Id, Truong, GiaTri) VALUES (@xId, '_XOA', N'1');
        END
        ELSE    -- PHUCHOI: đảo một lần sửa đợt thu (chung nhật ký với sheet Điều hành)
        BEGIN
            SET @lanGoc = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LanId') AS UNIQUEIDENTIFIER);
            IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_DIEUHANH_LS WHERE LanId = @lanGoc AND Bang = 'DOTTT' AND ISNULL(DaPhucHoi, 0) = 0)
                THROW 51908, N'Không tìm thấy lần sửa (hoặc đã phục hồi).', 1;
            INSERT #in SELECT DISTINCT 1, l.BanGhiId, l.DuAnId, 0 FROM dbo.DUAN_DIEUHANH_LS l WHERE l.LanId = @lanGoc AND l.Bang = 'DOTTT';
            INSERT #s (Id, Truong, GiaTri)
            SELECT l.BanGhiId, CASE l.Truong WHEN '_THEM' THEN '_XOA' WHEN '_XOA' THEN '_KHOIPHUC' ELSE l.Truong END,
                   CASE WHEN l.Truong IN ('_THEM', '_XOA') THEN N'1' ELSE l.GiaTriCu END
            FROM dbo.DUAN_DIEUHANH_LS l WHERE l.LanId = @lanGoc AND l.Bang = 'DOTTT'
              AND l.Truong IN ('_THEM', '_XOA', 'TenDot', 'SoDot', 'LoaiDot', 'HopDongId', 'PhuLucId', 'MocDieuKien', 'TyLePhanTram', 'SoTien',
                               'NgayDuKien', 'NgayNghiemThu', 'NgayXuatHoaDon', 'SoHoaDon', 'NgayThucTe', 'DaThanhToan', 'GhiChu');
            SET @iLyDo = ISNULL(@iLyDo, N'Phục hồi lần sửa đợt thu');
        END

        -- dự án được phân công
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND EXISTS (SELECT 1 FROM #in i JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = i.DuAnId
              WHERE NOT (da.NguoiChuTriId = @iTaiKhoanId OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
            THROW 51909, N'Bạn không được phân công dự án này.', 1;
        -- kiểm dữ liệu
        IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('SoDot', 'LoaiDot') AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS INT) IS NULL)
           OR EXISTS (SELECT 1 FROM #s WHERE Truong IN ('SoTien', 'TyLePhanTram') AND GiaTri IS NOT NULL AND TRY_CAST(REPLACE(GiaTri, ',', '') AS FLOAT) IS NULL)
            THROW 51910, N'Giá trị số không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('SoTien', 'TyLePhanTram') AND TRY_CAST(REPLACE(GiaTri, ',', '') AS FLOAT) < 0)
            THROW 51911, N'Số tiền / tỷ lệ không được âm.', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong LIKE 'Ngay%' AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS DATE) IS NULL)
            THROW 51912, N'Ngày không hợp lệ (định dạng yyyy-MM-dd).', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('HopDongId', 'PhuLucId') AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS UNIQUEIDENTIFIER) IS NULL)
            THROW 51913, N'Mã hợp đồng / phụ lục không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM #s s JOIN #in i ON i.Id = s.Id WHERE s.Truong = 'HopDongId' AND s.GiaTri IS NOT NULL
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.Id = TRY_CAST(s.GiaTri AS UNIQUEIDENTIFIER) AND h.DuAnId = i.DuAnId AND ISNULL(h.IsDeleted, 0) = 0))
            THROW 51914, N'Hợp đồng không thuộc dự án.', 1;
        IF EXISTS (SELECT 1 FROM #s s JOIN #in i ON i.Id = s.Id WHERE s.Truong = 'PhuLucId' AND s.GiaTri IS NOT NULL
                   AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.Id = TRY_CAST(s.GiaTri AS UNIQUEIDENTIFIER) AND p.DuAnId = i.DuAnId AND ISNULL(p.IsDeleted, 0) = 0))
            THROW 51915, N'Phụ lục không thuộc dự án.', 1;
        IF EXISTS (SELECT 1 FROM #s WHERE Truong = 'TenDot' AND GiaTri IS NULL AND @lenh = 'LUU')
            THROW 51916, N'Tên đợt không được để trống.', 1;
        IF NOT EXISTS (SELECT 1 FROM #s) AND NOT EXISTS (SELECT 1 FROM #in WHERE Moi = 1) THROW 51917, N'Không có gì để lưu.', 1;

        BEGIN TRAN;
        /* thêm đợt mới: dự án chưa có hợp đồng → tạo «hợp đồng chính» (như sheet Điều hành tài chính) */
        IF EXISTS (SELECT 1 FROM #in WHERE Moi = 1)
        BEGIN
            INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
            SELECT NEWID(), da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
                   ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi lập kế hoạch thu (Chi phí dự án)', GETDATE(), @iUserName, 1, 0
            FROM dbo.DUAN_QUANLYDUAN da
            WHERE da.Id IN (SELECT DuAnId FROM #in i WHERE i.Moi = 1
                            AND NOT EXISTS (SELECT 1 FROM #s s WHERE s.Id = i.Id AND s.Truong = 'HopDongId' AND s.GiaTri IS NOT NULL))
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = da.Id AND ISNULL(h.IsDeleted, 0) = 0);
            INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
            SELECT i.Id, (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = i.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao),
                   i.DuAnId, ISNULL((SELECT MAX(x.SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = i.DuAnId AND ISNULL(x.IsDeleted, 0) = 0), 0)
                     + ROW_NUMBER() OVER (PARTITION BY i.DuAnId ORDER BY i.Stt),
                   N'Đợt mới', 0, 0, GETDATE(), @iUserName, GETDATE(), @iUserName, 1, 0
            FROM #in i WHERE i.Moi = 1;
            INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
            SELECT @lan, 'DOTTT', i.Id, i.DuAnId, '_THEM', NULL, N'Thêm đợt thu', ISNULL(@iLyDo, N'Kế hoạch thu'), @iUserName FROM #in i WHERE i.Moi = 1;
        END
        /* nhật ký từng ô (giá trị cũ ≠ mới) */
        INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
        SELECT @lan, 'DOTTT', x.Id, x.DuAnId, s.Truong, v.Cu,
               CASE s.Truong WHEN '_XOA' THEN N'Xoá đợt thu' WHEN '_KHOIPHUC' THEN N'Khôi phục đợt thu' ELSE s.GiaTri END,
               ISNULL(@iLyDo, N'Kế hoạch thu'), @iUserName
        FROM #s s JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = s.Id
        JOIN #in i ON i.Id = s.Id AND i.Moi = 0
        CROSS APPLY (SELECT CASE s.Truong
                WHEN 'TenDot' THEN x.TenDot WHEN 'SoDot' THEN CONVERT(NVARCHAR(20), x.SoDot) WHEN 'LoaiDot' THEN CONVERT(NVARCHAR(5), x.LoaiDot)
                WHEN 'HopDongId' THEN CONVERT(NVARCHAR(36), x.HopDongId) WHEN 'PhuLucId' THEN CONVERT(NVARCHAR(36), x.PhuLucId)
                WHEN 'MocDieuKien' THEN x.MocDieuKien WHEN 'TyLePhanTram' THEN CONVERT(NVARCHAR(30), x.TyLePhanTram)
                WHEN 'SoTien' THEN CONVERT(NVARCHAR(50), CAST(x.SoTien AS DECIMAL(18, 0)))
                WHEN 'NgayDuKien' THEN CONVERT(NVARCHAR(10), x.NgayDuKien, 23) WHEN 'NgayNghiemThu' THEN CONVERT(NVARCHAR(10), x.NgayNghiemThu, 23)
                WHEN 'NgayXuatHoaDon' THEN CONVERT(NVARCHAR(10), x.NgayXuatHoaDon, 23) WHEN 'SoHoaDon' THEN x.SoHoaDon
                WHEN 'NgayThucTe' THEN CONVERT(NVARCHAR(10), x.NgayThucTe, 23) WHEN 'DaThanhToan' THEN CONVERT(NVARCHAR(5), CAST(x.DaThanhToan AS INT))
                WHEN 'GhiChu' THEN x.GhiChu WHEN '_XOA' THEN N'(có)' WHEN '_KHOIPHUC' THEN N'(đã xoá)' END Cu) v
        WHERE ISNULL(v.Cu, N'') <> ISNULL(CASE WHEN s.Truong IN ('_XOA', '_KHOIPHUC') THEN N'#' ELSE s.GiaTri END, N'')
          AND NOT ISNULL(CASE WHEN s.Truong = 'SoTien' THEN CASE WHEN TRY_CAST(v.Cu AS DECIMAL(18, 0)) = TRY_CAST(ROUND(TRY_CAST(REPLACE(s.GiaTri, ',', '') AS FLOAT), 0) AS DECIMAL(18, 0)) THEN 1 END
                                 WHEN s.Truong LIKE 'Ngay%' THEN CASE WHEN TRY_CAST(v.Cu AS DATE) = TRY_CAST(s.GiaTri AS DATE) THEN 1 END
                                 WHEN s.Truong IN ('HopDongId', 'PhuLucId') THEN CASE WHEN TRY_CAST(v.Cu AS UNIQUEIDENTIFIER) = TRY_CAST(s.GiaTri AS UNIQUEIDENTIFIER) THEN 1 END
                                 WHEN s.Truong = 'DaThanhToan' THEN CASE WHEN v.Cu = CASE WHEN s.GiaTri IN ('1', 'true', N'có') THEN N'1' ELSE N'0' END THEN 1 END END, 0) = 1;
        /* gom theo dòng rồi cập nhật 1 lần (UPDATE…FROM JOIN nhiều ô cùng dòng chỉ áp 1) */
        SELECT Id,
            MAX(CASE WHEN Truong = 'TenDot' THEN 1 ELSE 0 END) cTen, MAX(CASE WHEN Truong = 'TenDot' THEN GiaTri END) vTen,
            MAX(CASE WHEN Truong = 'SoDot' THEN 1 ELSE 0 END) cSo, MAX(CASE WHEN Truong = 'SoDot' THEN GiaTri END) vSo,
            MAX(CASE WHEN Truong = 'LoaiDot' THEN 1 ELSE 0 END) cLoai, MAX(CASE WHEN Truong = 'LoaiDot' THEN GiaTri END) vLoai,
            MAX(CASE WHEN Truong = 'HopDongId' THEN 1 ELSE 0 END) cHdId, MAX(CASE WHEN Truong = 'HopDongId' THEN GiaTri END) vHdId,
            MAX(CASE WHEN Truong = 'PhuLucId' THEN 1 ELSE 0 END) cPl, MAX(CASE WHEN Truong = 'PhuLucId' THEN GiaTri END) vPl,
            MAX(CASE WHEN Truong = 'MocDieuKien' THEN 1 ELSE 0 END) cMoc, MAX(CASE WHEN Truong = 'MocDieuKien' THEN GiaTri END) vMoc,
            MAX(CASE WHEN Truong = 'TyLePhanTram' THEN 1 ELSE 0 END) cTl, MAX(CASE WHEN Truong = 'TyLePhanTram' THEN GiaTri END) vTl,
            MAX(CASE WHEN Truong = 'SoTien' THEN 1 ELSE 0 END) cTien, MAX(CASE WHEN Truong = 'SoTien' THEN GiaTri END) vTien,
            MAX(CASE WHEN Truong = 'NgayDuKien' THEN 1 ELSE 0 END) cDk, MAX(CASE WHEN Truong = 'NgayDuKien' THEN GiaTri END) vDk,
            MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN 1 ELSE 0 END) cNt, MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN GiaTri END) vNt,
            MAX(CASE WHEN Truong = 'NgayXuatHoaDon' THEN 1 ELSE 0 END) cXhd, MAX(CASE WHEN Truong = 'NgayXuatHoaDon' THEN GiaTri END) vXhd,
            MAX(CASE WHEN Truong = 'SoHoaDon' THEN 1 ELSE 0 END) cHd, MAX(CASE WHEN Truong = 'SoHoaDon' THEN GiaTri END) vHd,
            MAX(CASE WHEN Truong = 'NgayThucTe' THEN 1 ELSE 0 END) cTt, MAX(CASE WHEN Truong = 'NgayThucTe' THEN GiaTri END) vTt,
            MAX(CASE WHEN Truong = 'DaThanhToan' THEN 1 ELSE 0 END) cDa, MAX(CASE WHEN Truong = 'DaThanhToan' THEN GiaTri END) vDa,
            MAX(CASE WHEN Truong = 'GhiChu' THEN 1 ELSE 0 END) cGc, MAX(CASE WHEN Truong = 'GhiChu' THEN GiaTri END) vGc,
            MAX(CASE WHEN Truong = '_XOA' THEN 1 ELSE 0 END) cXoa, MAX(CASE WHEN Truong = '_KHOIPHUC' THEN 1 ELSE 0 END) cKp
        INTO #st FROM #s WHERE Id IS NOT NULL GROUP BY Id;
        UPDATE x SET
            TenDot = CASE WHEN s.cTen = 1 THEN s.vTen ELSE x.TenDot END,
            SoDot = CASE WHEN s.cSo = 1 THEN TRY_CAST(s.vSo AS INT) ELSE x.SoDot END,
            LoaiDot = CASE WHEN s.cLoai = 1 THEN TRY_CAST(s.vLoai AS TINYINT) ELSE x.LoaiDot END,
            HopDongId = CASE WHEN s.cHdId = 1 AND s.vHdId IS NOT NULL THEN TRY_CAST(s.vHdId AS UNIQUEIDENTIFIER) ELSE x.HopDongId END,
            PhuLucId = CASE WHEN s.cPl = 1 THEN TRY_CAST(s.vPl AS UNIQUEIDENTIFIER) ELSE x.PhuLucId END,
            MocDieuKien = CASE WHEN s.cMoc = 1 THEN s.vMoc ELSE x.MocDieuKien END,
            TyLePhanTram = CASE WHEN s.cTl = 1 THEN TRY_CAST(s.vTl AS FLOAT) ELSE x.TyLePhanTram END,
            SoTien = CASE WHEN s.cTien = 1 THEN ISNULL(ROUND(TRY_CAST(REPLACE(s.vTien, ',', '') AS FLOAT), 0), 0) ELSE x.SoTien END,
            NgayDuKien = CASE WHEN s.cDk = 1 THEN TRY_CAST(s.vDk AS DATE) ELSE x.NgayDuKien END,
            NgayNghiemThu = CASE WHEN s.cNt = 1 THEN TRY_CAST(s.vNt AS DATE) ELSE x.NgayNghiemThu END,
            NgayXuatHoaDon = CASE WHEN s.cXhd = 1 THEN TRY_CAST(s.vXhd AS DATE) ELSE x.NgayXuatHoaDon END,
            SoHoaDon = CASE WHEN s.cHd = 1 THEN s.vHd ELSE x.SoHoaDon END,
            NgayThucTe = CASE WHEN s.cTt = 1 THEN TRY_CAST(s.vTt AS DATE) ELSE x.NgayThucTe END,
            DaThanhToan = CASE WHEN s.cDa = 1 THEN CASE WHEN s.vDa IN ('1', 'true', N'có') THEN 1 ELSE 0 END
                               WHEN s.cTt = 1 THEN CASE WHEN s.vTt IS NOT NULL THEN 1 ELSE 0 END ELSE x.DaThanhToan END,  -- có ngày tiền về = đã thu
            GhiChu = CASE WHEN s.cGc = 1 THEN s.vGc ELSE x.GhiChu END,
            IsDeleted = CASE WHEN s.cXoa = 1 THEN 1 WHEN s.cKp = 1 THEN 0 ELSE x.IsDeleted END,
            NgayXoa = CASE WHEN s.cXoa = 1 THEN GETDATE() WHEN s.cKp = 1 THEN NULL ELSE x.NgayXoa END,
            NguoiXoa = CASE WHEN s.cXoa = 1 THEN @iUserName WHEN s.cKp = 1 THEN NULL ELSE x.NguoiXoa END,
            NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #st s ON s.Id = x.Id;
        IF @lenh = 'PHUCHOI'
            UPDATE dbo.DUAN_DIEUHANH_LS SET DaPhucHoi = 1 WHERE LanId = @lanGoc AND Bang = 'DOTTT';
        COMMIT;
        SELECT CAST(@lan AS VARCHAR(36)) LanId, (SELECT COUNT(*) FROM #in) SoDot,
               (SELECT CAST(Id AS VARCHAR(36)) Id FROM #in FOR JSON PATH) DsId;
        RETURN;
    END

    IF @lenh = 'HOSO'   -- hồ sơ thanh toán của đợt → TC_THU_THEODOI (một nguồn với màn Theo dõi thu)
    BEGIN
        DECLARE @dot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DotId') AS UNIQUEIDENTIFIER);
        DECLARE @dDuAn UNIQUEIDENTIFIER, @dTen NVARCHAR(500);
        SELECT @dDuAn = x.DuAnId, @dTen = CONCAT(N'Đợt ', x.SoDot, N' · ', x.TenDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @dot AND ISNULL(x.IsDeleted, 0) = 0;
        IF @dDuAn IS NULL THROW 51906, N'Không tìm thấy đợt thu.', 1;
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @dDuAn AND (da.NguoiChuTriId = @iTaiKhoanId
              OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
            THROW 51909, N'Bạn không được phân công dự án này.', 1;
        SELECT [key] k, NULLIF(LTRIM(RTRIM(value)), N'') v INTO #h FROM OPENJSON(@iDanhSach)
        WHERE [key] IN ('NgayGuiHoSo', 'BanLuu', 'NgayThuHoiBanLuu', 'ViecCanLam', 'HanXuLy', 'NguoiPhuTrachId', 'BaoLanh', 'GhiChu');
        IF EXISTS (SELECT 1 FROM #h WHERE k IN ('NgayGuiHoSo', 'NgayThuHoiBanLuu', 'HanXuLy') AND v IS NOT NULL AND TRY_CAST(v AS DATE) IS NULL)
            THROW 51912, N'Ngày không hợp lệ (định dạng yyyy-MM-dd).', 1;
        IF EXISTS (SELECT 1 FROM #h WHERE k = 'BanLuu' AND ISNULL(TRY_CAST(v AS INT), -1) NOT IN (0, 1, 2)) THROW 51918, N'Trạng thái bản lưu không hợp lệ.', 1;
        DECLARE @tdId UNIQUEIDENTIFIER = (SELECT TOP 1 t.Id FROM dbo.TC_THU_THEODOI t WHERE t.DotThanhToanId = @dot AND t.IsDeleted = 0 ORDER BY ISNULL(t.NgaySua, t.NgayTao) DESC);
        DECLARE @pt UNIQUEIDENTIFIER = TRY_CAST((SELECT v FROM #h WHERE k = 'NguoiPhuTrachId') AS UNIQUEIDENTIFIER);
        BEGIN TRAN;
        IF @tdId IS NULL
        BEGIN
            SET @tdId = NEWID();
            INSERT dbo.TC_THU_THEODOI (Id, DuAnId, DotThanhToanId, NoiDung, NguoiPhuTrachId, NguoiPhuTrachTen, BanLuu, NguoiTao, NgayTao)
            SELECT @tdId, @dDuAn, @dot, @dTen, @pt, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @pt), 1, @iUserName, GETDATE();
            INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi) VALUES (@tdId, 'THEM', N'Tạo từ Kế hoạch thu (Chi phí dự án)', @iUserName);
        END
        ELSE
            INSERT dbo.TC_THU_THEODOI_LS (RefId, HanhDong, NoiDung, Nguoi)
            SELECT @tdId, 'SUA', (SELECT t.* FROM dbo.TC_THU_THEODOI t WHERE t.Id = @tdId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName;
        UPDATE t SET
            NgayGuiHoSo = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NgayGuiHoSo') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'NgayGuiHoSo') AS DATE) ELSE t.NgayGuiHoSo END,
            BanLuu = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'BanLuu') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'BanLuu') AS TINYINT) ELSE t.BanLuu END,
            NgayThuHoiBanLuu = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NgayThuHoiBanLuu') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'NgayThuHoiBanLuu') AS DATE)
                                    WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'BanLuu' AND v = '2') AND t.NgayThuHoiBanLuu IS NULL THEN @homNay ELSE t.NgayThuHoiBanLuu END,
            ViecCanLam = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'ViecCanLam') THEN (SELECT v FROM #h WHERE k = 'ViecCanLam') ELSE t.ViecCanLam END,
            HanXuLy = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'HanXuLy') THEN TRY_CAST((SELECT v FROM #h WHERE k = 'HanXuLy') AS DATE) ELSE t.HanXuLy END,
            BaoLanh = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'BaoLanh') THEN (SELECT v FROM #h WHERE k = 'BaoLanh') ELSE t.BaoLanh END,
            GhiChu = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'GhiChu') THEN (SELECT v FROM #h WHERE k = 'GhiChu') ELSE t.GhiChu END,
            NguoiPhuTrachId = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NguoiPhuTrachId') THEN @pt ELSE t.NguoiPhuTrachId END,
            NguoiPhuTrachTen = CASE WHEN EXISTS (SELECT 1 FROM #h WHERE k = 'NguoiPhuTrachId') THEN (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @pt) ELSE t.NguoiPhuTrachTen END,
            NguoiSua = @iUserName, NgaySua = GETDATE()
        FROM dbo.TC_THU_THEODOI t WHERE t.Id = @tdId;
        COMMIT;
        SELECT CAST(@tdId AS VARCHAR(36)) TheoDoiId;
        RETURN;
    END

    IF @lenh = 'GANPHIEU'   -- gắn phiếu thu sẵn có vào đợt (không nhập lại tiền)
    BEGIN
        DECLARE @gDot UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DotId') AS UNIQUEIDENTIFIER),
                @gPt UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.PhieuThuId') AS UNIQUEIDENTIFIER),
                @gTien DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoTien') AS DECIMAL(18, 2));
        DECLARE @gHd UNIQUEIDENTIFIER, @gDa UNIQUEIDENTIFIER;
        SELECT @gHd = x.HopDongId, @gDa = x.DuAnId FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @gDot AND ISNULL(x.IsDeleted, 0) = 0;
        IF @gDa IS NULL THROW 51906, N'Không tìm thấy đợt thu.', 1;
        IF ISNULL(@iChiDuAnDuocPhanCong, 0) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN da WHERE da.Id = @gDa AND (da.NguoiChuTriId = @iTaiKhoanId
              OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId)))
            THROW 51909, N'Bạn không được phân công dự án này.', 1;
        IF @gHd IS NULL THROW 51920, N'Đợt chưa gắn hợp đồng.', 1;
        /* mô hình sẵn có (Hợp đồng › Thu trước): phiếu thu → hợp đồng (dòng THU), rồi cấn trừ vào đợt (dòng CANTRU, đủ thì đợt «đã thu»).
           Gọi lại 2 SP sẵn có, không tự ghi bảng. PhieuThuId trống = chỉ cấn trừ từ số dư thu trước của hợp đồng. */
        DECLARE @gCon DECIMAL(18, 2) = ISNULL((SELECT ISNULL(x.SoTien, 0) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = @gDot), 0)
              - ISNULL((SELECT SUM(SoTien) FROM dbo.KT_HOPDONG_THUTRUOC WHERE DotThanhToanId = @gDot AND Loai = 'CANTRU' AND IsDeleted = 0), 0);
        IF @gCon <= 0 THROW 51615, N'Đợt này đã được cấn trừ đủ.', 1;
        IF @gPt IS NOT NULL
        BEGIN
            DECLARE @gTong DECIMAL(18, 2), @gPtDa UNIQUEIDENTIFIER;
            SELECT @gTong = CAST(TongThu AS DECIMAL(18, 2)), @gPtDa = DuAnId FROM dbo.TAICHINH_QUANLYTHU WHERE Id = @gPt AND ISNULL(IsDeleted, 0) = 0;
            IF @gTong IS NULL THROW 51602, N'Không tìm thấy phiếu thu.', 1;
            IF @gPtDa IS NULL OR @gPtDa <> @gDa THROW 51603, N'Phiếu thu không thuộc dự án của đợt.', 1;
            DECLARE @gConPt DECIMAL(18, 2) = @gTong - (SELECT ISNULL(SUM(SoTien), 0) FROM dbo.KT_HOPDONG_THUTRUOC WHERE PhieuThuId = @gPt AND IsDeleted = 0);
            IF @gConPt <= 0 THROW 51604, N'Phiếu thu đã được gắn hết.', 1;
            IF @gTien IS NULL SET @gTien = CASE WHEN @gConPt < @gCon THEN @gConPt ELSE @gCon END;
            IF @gTien > @gConPt THROW 51605, N'Số tiền vượt phần còn lại của phiếu thu.', 1;
        END
        IF @gTien IS NOT NULL AND @gTien > @gCon THROW 51617, N'Số tiền vượt phần còn phải thu của đợt.', 1;
        DECLARE @r1 TABLE (SoTien DECIMAL(18, 2));
        DECLARE @r2 TABLE (SoTien DECIMAL(18, 2), SoDot INT, SoDuConLai DECIMAL(18, 2));
        BEGIN TRAN;
        IF @gPt IS NOT NULL
            INSERT @r1 EXEC dbo.sp_KT_THUTRUOC_GanPhieuThu @HopDongId = @gHd, @PhieuThuId = @gPt, @SoTien = @gTien, @GhiChu = N'Gắn từ Kế hoạch thu', @Nguoi = @iUserName;
        INSERT @r2 EXEC dbo.sp_KT_THUTRUOC_CanTru @HopDongId = @gHd, @DotThanhToanId = @gDot, @SoTien = @gTien, @GhiChu = N'Cấn trừ từ Kế hoạch thu', @Nguoi = @iUserName;
        COMMIT;
        SELECT SoTien, SoDuConLai FROM @r2;
        RETURN;
    END

    /* ===================================== ĐỌC ===================================== */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, ISNULL(da.GiaTriHD, 0) GiaTriHD
    INTO #da FROM dbo.DUAN_QUANLYDUAN da
    WHERE da.IsDeleted = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (ISNULL(@iChiDuAnDuocPhanCong, 0) = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND p.IsDeleted = 0 AND p.NhanSuId = @iTaiKhoanId));
    IF @lenh IN ('DUAN', 'LS') AND @iDuAnId IS NULL THROW 51919, N'Chọn một dự án.', 1;
    IF @lenh IN ('DUAN', 'LS') AND NOT EXISTS (SELECT 1 FROM #da) THROW 51909, N'Bạn không được xem dự án này.', 1;

    IF @lenh = 'LS'
    BEGIN
        SELECT TOP 300 CAST(l.LanId AS VARCHAR(36)) LanId, CAST(l.BanGhiId AS VARCHAR(36)) DotId, x.SoDot, x.TenDot, l.Truong, l.GiaTriCu, l.GiaTriMoi,
               l.LyDo, l.NguoiSua, l.NgaySua, ISNULL(l.DaPhucHoi, 0) DaPhucHoi
        FROM dbo.DUAN_DIEUHANH_LS l LEFT JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = l.BanGhiId
        WHERE l.Bang = 'DOTTT' AND l.DuAnId = @iDuAnId
        ORDER BY l.NgaySua DESC;
        RETURN;
    END

    /* đợt thu (kế hoạch) — quy đổi VND như Điều hành tài chính */
    SELECT x.Id, x.DuAnId, x.HopDongId, x.PhuLucId, x.SoDot, x.TenDot, x.LoaiDot, x.MocDieuKien, x.TyLePhanTram,
           CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)) SoTien,
           CAST(x.NgayDuKien AS DATE) NgayDuKien, x.NgayNghiemThu, x.NgayXuatHoaDon, x.SoHoaDon, CAST(x.NgayThucTe AS DATE) NgayThucTe,
           CAST(ISNULL(x.DaThanhToan, 0) AS BIT) DaThanhToan, x.GhiChu, h.SoHopDong
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
    LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
    WHERE ISNULL(x.IsDeleted, 0) = 0;
    /* đợt đã được trả bằng phiếu thu (cấn trừ thu trước của hợp đồng — KT_HOPDONG_THUTRUOC dòng CANTRU) */
    SELECT t.DotThanhToanId DotId, SUM(t.SoTien) DaThuPhieu, COUNT(*) SoPhieu, MAX(t.Ngay) NgayPhieu
    INTO #gan FROM dbo.KT_HOPDONG_THUTRUOC t JOIN #dot o ON o.Id = t.DotThanhToanId
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU' GROUP BY t.DotThanhToanId;
    /* hồ sơ thanh toán (Theo dõi thu) — bản mới nhất mỗi đợt */
    ;WITH r AS (SELECT t.*, ROW_NUMBER() OVER (PARTITION BY t.DotThanhToanId ORDER BY ISNULL(t.NgaySua, t.NgayTao) DESC) rn
                FROM dbo.TC_THU_THEODOI t JOIN #dot o ON o.Id = t.DotThanhToanId WHERE t.IsDeleted = 0)
    SELECT r.Id TheoDoiId, r.DotThanhToanId DotId, r.NgayGuiHoSo, r.NgayXuatHoaDon, r.NgayThuTien, r.BanLuu, r.NgayThuHoiBanLuu, r.ViecCanLam, r.HanXuLy,
           r.NguoiPhuTrachId, r.NguoiPhuTrachTen, r.TrangThai,
           (SELECT COUNT(*) FROM dbo.KT_DINHKEM k WHERE k.RefType = 'TCTHU' AND k.RefId = r.Id AND ISNULL(k.IsDeleted, 0) = 0) SoTep
    INTO #hs FROM r WHERE r.rn = 1;

    SELECT o.*, ISNULL(g.DaThuPhieu, 0) DaThuPhieu, ISNULL(g.SoPhieu, 0) SoPhieu,
           CAST(CASE WHEN g.DotId IS NOT NULL THEN g.DaThuPhieu WHEN o.DaThanhToan = 1 OR o.NgayThucTe IS NOT NULL THEN o.SoTien ELSE 0 END AS DECIMAL(18, 0)) DaThu,
           COALESCE(o.NgayThucTe, g.NgayPhieu) NgayTienVe,
           hs.TheoDoiId, hs.NgayGuiHoSo, COALESCE(o.NgayXuatHoaDon, hs.NgayXuatHoaDon) NgayXuatHD, ISNULL(CAST(hs.BanLuu AS INT), -1) BanLuu, hs.NgayThuHoiBanLuu,
           hs.ViecCanLam, hs.HanXuLy, hs.NguoiPhuTrachTen, ISNULL(hs.SoTep, 0) SoTep
    INTO #d2 FROM #dot o LEFT JOIN #gan g ON g.DotId = o.Id LEFT JOIN #hs hs ON hs.DotId = o.Id;
    /* trạng thái tiền + hồ sơ + «Cần làm gì?» (mục 5.1: kiểm soát chéo tiền ↔ hồ sơ) */
    SELECT d.*,
           CASE WHEN d.DaThu >= d.SoTien AND d.SoTien > 0 OR (d.DaThu > 0 AND d.SoTien = 0) THEN 'DATHU'
                WHEN d.DaThu > 0 THEN 'MOTPHAN'
                WHEN d.NgayDuKien < @homNay THEN 'QUAHAN'
                WHEN d.NgayDuKien < DATEADD(DAY, 8, @homNay) THEN 'DENHAN'
                ELSE 'CHUA' END TrangThaiTien,
           CASE WHEN d.BanLuu = 2 THEN 'DATHUHOI'
                WHEN d.NgayGuiHoSo IS NOT NULL OR d.NgayXuatHD IS NOT NULL THEN CASE WHEN d.BanLuu = 0 THEN 'KHONGCAN' ELSE 'CHOTHUHOI' END
                ELSE 'CHUAGUI' END TrangThaiHoSo
    INTO #d3 FROM #d2 d;
    SELECT d.*,
           CASE WHEN NULLIF(d.ViecCanLam, N'') IS NOT NULL THEN d.ViecCanLam
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHOTHUHOI' AND d.SoTep > 0 THEN N'Đã có tiền + bản scan — thu hồi bản cứng lưu kho'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHOTHUHOI' THEN N'Đã thu tiền — thu hồi bộ hồ sơ gốc'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHUAGUI' AND d.TheoDoiId IS NULL THEN N'Đã thu — cập nhật hồ sơ thanh toán'
                WHEN d.TrangThaiTien = 'DATHU' THEN N'Hoàn tất'
                WHEN d.TrangThaiTien = 'MOTPHAN' THEN N'Đôn đốc thu phần còn lại'
                WHEN d.TrangThaiHoSo IN ('CHOTHUHOI', 'KHONGCAN', 'DATHUHOI') AND d.TrangThaiTien = 'QUAHAN' THEN N'Đã gửi hồ sơ — đôn đốc thu tiền (quá hạn)'
                WHEN d.TrangThaiHoSo IN ('CHOTHUHOI', 'KHONGCAN', 'DATHUHOI') THEN N'Đã gửi hồ sơ — chờ tiền về'
                WHEN d.TrangThaiTien IN ('QUAHAN', 'DENHAN') OR d.NgayNghiemThu IS NOT NULL THEN N'Xuất hoá đơn & gửi hồ sơ thanh toán'
                ELSE N'Chờ ' + ISNULL(NULLIF(d.MocDieuKien, N''), N'đến hạn') END CanLam,
           CASE WHEN d.TrangThaiTien = 'QUAHAN' THEN 'bad'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo IN ('DATHUHOI', 'KHONGCAN') THEN 'ok'
                WHEN d.TrangThaiTien = 'DATHU' AND d.TrangThaiHoSo = 'CHUAGUI' AND d.TheoDoiId IS NULL THEN 'mute'
                WHEN d.TrangThaiTien IN ('DENHAN', 'MOTPHAN') OR d.TrangThaiHoSo = 'CHOTHUHOI' THEN 'warn'
                ELSE 'mute' END MucDo,
           CASE WHEN d.TrangThaiTien = 'QUAHAN' THEN DATEDIFF(DAY, d.NgayDuKien, @homNay) END TreNgay
    INTO #d4 FROM #d3 d;

    /* thực thu = phiếu thu của dự án + đợt đã thu chưa gắn phiếu thu */
    SELECT q.Id, q.DuAnId, CAST(COALESCE(q.NgayChungTu, q.NgayTao) AS DATE) Ngay, CAST(ISNULL(q.TongThu, 0) AS DECIMAL(18, 0)) SoTien,
           q.SoPhieu, LEFT(ISNULL(q.NoiDungThu, q.LyDo), 500) NoiDung,
           (SELECT ISNULL(SUM(t.SoTien), 0) FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.PhieuThuId = q.Id AND t.Loai = 'THU' AND ISNULL(t.IsDeleted, 0) = 0) DaGan
    INTO #pt FROM dbo.TAICHINH_QUANLYTHU q JOIN #da d ON d.Id = q.DuAnId WHERE ISNULL(q.IsDeleted, 0) = 0;
    SELECT DuAnId, Ngay, SoTien, 'PHIEUTHU' Nguon, Id NguonId INTO #thu FROM #pt;
    INSERT #thu SELECT o.DuAnId, CAST(COALESCE(o.NgayThucTe, o.NgayNghiemThu, o.NgayDuKien, @homNay) AS DATE), o.SoTien, 'DOT', o.Id
    FROM #d4 o WHERE (o.DaThanhToan = 1 OR o.NgayThucTe IS NOT NULL) AND o.SoPhieu = 0;

    /* kế hoạch chi (phiên bản mới nhất) */
    ;WITH r AS (SELECT kh.DuAnId, ISNULL(kh.TongChiPhiKeHoach, 0) TongKeHoach, ROW_NUMBER() OVER (PARTITION BY kh.DuAnId ORDER BY kh.PhienBan DESC, kh.NgaySua DESC) rn
                FROM dbo.DUAN_KEHOACH_CHIPHI kh JOIN #da d ON d.Id = kh.DuAnId WHERE ISNULL(kh.IsDeleted, 0) = 0)
    SELECT DuAnId, TongKeHoach INTO #khc FROM r WHERE rn = 1;

    IF @lenh = 'DS'
    BEGIN
        SELECT CAST(d.Id AS VARCHAR(36)) DuAnId,
               ISNULL(o.KeHoachThu, 0) KeHoachThu, ISNULL(t.ThucThu, 0) DaThu,
               CASE WHEN ISNULL(o.KeHoachThu, 0) > ISNULL(t.ThucThu, 0) THEN ISNULL(o.KeHoachThu, 0) - ISNULL(t.ThucThu, 0) ELSE 0 END ConPhaiThu,
               ISNULL(o.SoDot, 0) SoDot, ISNULL(o.SoQuaHan, 0) SoQuaHan, ISNULL(o.TienQuaHan, 0) TienQuaHan, ISNULL(o.SoCanhBaoHoSo, 0) SoCanhBaoHoSo,
               o.NgayThuKeTiep, ISNULL(k.TongKeHoach, 0) KeHoachChi
        FROM #da d
        LEFT JOIN (SELECT DuAnId, SUM(SoTien) KeHoachThu, COUNT(*) SoDot,
                          SUM(CASE WHEN TrangThaiTien = 'QUAHAN' THEN 1 ELSE 0 END) SoQuaHan,
                          SUM(CASE WHEN TrangThaiTien = 'QUAHAN' THEN SoTien - DaThu ELSE 0 END) TienQuaHan,
                          SUM(CASE WHEN TrangThaiTien = 'DATHU' AND TrangThaiHoSo = 'CHOTHUHOI' THEN 1 ELSE 0 END) SoCanhBaoHoSo,
                          MIN(CASE WHEN TrangThaiTien NOT IN ('DATHU') THEN NgayDuKien END) NgayThuKeTiep
                   FROM #d4 GROUP BY DuAnId) o ON o.DuAnId = d.Id
        LEFT JOIN (SELECT DuAnId, SUM(SoTien) ThucThu FROM #thu GROUP BY DuAnId) t ON t.DuAnId = d.Id
        LEFT JOIN #khc k ON k.DuAnId = d.Id
        WHERE o.DuAnId IS NOT NULL OR t.DuAnId IS NOT NULL;
        RETURN;
    END

    /* ---------- DUAN ---------- */
    DECLARE @hd DECIMAL(18, 0) = (SELECT SUM(ISNULL(h.GiaTriHopDong, 0)) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0);
    DECLARE @pl DECIMAL(18, 0) = (SELECT SUM(ISNULL(p.GiaTriThayDoi, 0)) FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.DuAnId = @iDuAnId AND ISNULL(p.IsDeleted, 0) = 0);
    DECLARE @gtDa DECIMAL(18, 0) = (SELECT GiaTriHD FROM #da);
    DECLARE @gt DECIMAL(18, 0) = COALESCE(NULLIF(@hd, 0), @gtDa, 0) + ISNULL(@pl, 0);
    DECLARE @khThu DECIMAL(18, 0) = ISNULL((SELECT SUM(SoTien) FROM #d4), 0);
    DECLARE @daThu DECIMAL(18, 0) = ISNULL((SELECT SUM(SoTien) FROM #thu), 0);
    DECLARE @khChi DECIMAL(18, 0) = ISNULL((SELECT TongKeHoach FROM #khc), 0);
    -- 1 tổng
    SELECT CAST(@iDuAnId AS VARCHAR(36)) DuAnId, @gtDa GiaTriHDDuAn, ISNULL(@hd, 0) TongHopDong, ISNULL(@pl, 0) PhuLucTang, @gt GiaTriSauPhuLuc,
           @khThu KeHoachThu, @daThu DaThu, CASE WHEN @khThu > @daThu THEN @khThu - @daThu ELSE 0 END ConPhaiThu,
           CASE WHEN @gt > @khThu THEN @gt - @khThu ELSE 0 END ChuaChiaDot,
           @khChi KeHoachChi, (CASE WHEN @gt > @khThu THEN @gt ELSE @khThu END) - @khChi LaiKeHoach,
           (SELECT COUNT(*) FROM #d4) SoDot, (SELECT COUNT(*) FROM #d4 WHERE TrangThaiTien = 'QUAHAN') SoQuaHan,
           (SELECT COUNT(*) FROM #d4 WHERE TrangThaiTien = 'DATHU' AND TrangThaiHoSo = 'CHOTHUHOI') SoCanhBaoHoSo,
           ISNULL((SELECT SUM(SoTien - DaGan) FROM #pt WHERE SoTien > DaGan), 0) ThuChuaGanDot,
           ISNULL((SELECT SUM(CASE WHEN t.Loai = 'THU' THEN t.SoTien ELSE -t.SoTien END) FROM dbo.KT_HOPDONG_THUTRUOC t
                   JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = t.HopDongId WHERE h.DuAnId = @iDuAnId AND ISNULL(t.IsDeleted, 0) = 0), 0) SoDuThuTruoc;
    -- 2 đợt
    SELECT CAST(Id AS VARCHAR(36)) Id, CAST(HopDongId AS VARCHAR(36)) HopDongId, CAST(PhuLucId AS VARCHAR(36)) PhuLucId, SoHopDong,
           SoDot, TenDot, LoaiDot, MocDieuKien, TyLePhanTram, SoTien, NgayDuKien, NgayNghiemThu, NgayXuatHD, SoHoaDon, NgayThucTe, DaThanhToan,
           DaThu, SoPhieu, NgayTienVe, GhiChu, CAST(TheoDoiId AS VARCHAR(36)) TheoDoiId, NgayGuiHoSo, BanLuu, ViecCanLam, NgayThuHoiBanLuu, HanXuLy, NguoiPhuTrachTen, SoTep,
           TrangThaiTien, TrangThaiHoSo, CanLam, MucDo, TreNgay
    FROM #d4 ORDER BY ISNULL(SoDot, 999), NgayDuKien;
    -- 3 thực thu
    SELECT x.Nguon, CAST(x.NguonId AS VARCHAR(36)) NguonId, x.Ngay, x.SoTien,
           CASE WHEN x.Nguon = 'PHIEUTHU' THEN p.SoPhieu END SoPhieu,
           CASE WHEN x.Nguon = 'PHIEUTHU' THEN p.NoiDung ELSE CONCAT(N'Đợt ', o.SoDot, N' · ', o.TenDot, N' (đánh dấu đã thu, chưa có phiếu thu)') END NoiDung,
           CASE WHEN x.Nguon = 'PHIEUTHU' THEN p.SoTien - p.DaGan END ChuaGan,
           (SELECT STRING_AGG(h.SoHopDong, N', ') FROM dbo.KT_HOPDONG_THUTRUOC t JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = t.HopDongId
             WHERE t.PhieuThuId = x.NguonId AND t.Loai = 'THU' AND ISNULL(t.IsDeleted, 0) = 0) GanHopDong
    FROM #thu x LEFT JOIN #pt p ON p.Id = x.NguonId AND x.Nguon = 'PHIEUTHU' LEFT JOIN #d4 o ON o.Id = x.NguonId AND x.Nguon = 'DOT'
    ORDER BY x.Ngay DESC;
    -- 4 theo tháng: thu kế hoạch (theo ngày dự kiến, đợt chưa thu) · thực thu
    SELECT Nam, Thang, SUM(KeHoach) ThuKeHoach, SUM(ThucThu) ThucThu FROM (
        SELECT YEAR(NgayDuKien) Nam, MONTH(NgayDuKien) Thang, SoTien KeHoach, CAST(0 AS DECIMAL(18, 0)) ThucThu FROM #d4 WHERE NgayDuKien IS NOT NULL
        UNION ALL SELECT YEAR(Ngay), MONTH(Ngay), 0, SoTien FROM #thu
    ) z GROUP BY Nam, Thang ORDER BY Nam, Thang;
    -- 5 hợp đồng · 6 phụ lục (chọn khi thêm đợt)
    SELECT CAST(h.Id AS VARCHAR(36)) Id, h.SoHopDong, h.TenHopDong, CAST(ISNULL(h.GiaTriHopDong, 0) AS DECIMAL(18, 0)) GiaTriHopDong, CAST(h.NgayKy AS DATE) NgayKy
    FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = @iDuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao;
    SELECT CAST(p.Id AS VARCHAR(36)) Id, CAST(p.HopDongId AS VARCHAR(36)) HopDongId, p.SoPhuLuc, p.NoiDung, CAST(ISNULL(p.GiaTriThayDoi, 0) AS DECIMAL(18, 0)) GiaTriThayDoi, CAST(p.NgayKy AS DATE) NgayKy
    FROM dbo.DUAN_QUANLYDUAN_PHULUCHD p WHERE p.DuAnId = @iDuAnId AND ISNULL(p.IsDeleted, 0) = 0 ORDER BY p.NgayKy;
    -- 7 phiếu thu còn phần chưa gắn (để gắn vào đợt)
    SELECT CAST(Id AS VARCHAR(36)) Id, SoPhieu, Ngay, SoTien, SoTien - DaGan ConLai, NoiDung FROM #pt WHERE SoTien > DaGan ORDER BY Ngay DESC;
END
GO

/* phase33c — 05/12/2026: quản lý PHIÊN BẢN biểu mẫu nghiệp vụ (NGHIEPVU_HOSOMAU_BIEUMAU).
   - Mỗi lần thay tệp / bỏ tệp / khôi phục ở «Hồ sơ mẫu chung», bản đang dùng được LƯU LẠI thành một phiên bản cũ
     (tệp chép sang Files/HOSOMAU_BIEUMAU/{BieuMauId}/v{n}/…, một dòng ở bảng này) thay vì xoá hẳn như trước.
   - Phiên bản hiện tại = số bản cũ + 1 (v1 khi chưa thay lần nào). Id biểu mẫu không đổi → liên kết «Dùng mẫu»
     (HT_HOSO_LIENKET Nguon='BIEUMAU') luôn trỏ bản mới nhất; muốn dùng bản cũ thì tải từ lịch sử hoặc khôi phục.
   - Không xoá dòng phiên bản (khôi phục cũng tạo thêm phiên bản) → đủ lịch sử ai/khi/lý do.
   - Bảng KHÔNG thuộc EF (BE đọc/ghi bằng ADO trong HoSoTepDbService) → không cần deploy BE trước khi tạo.
     BE thấy chưa có bảng (PROD chưa chạy) thì giữ cách cũ (thay tệp = xoá bản cũ), không lỗi.
   Trạng thái: ĐÃ CHẠY DEV + PROD 05/12 (PROD theo lệnh «Chạy lên PROD»); md5 OBJECT_DEFINITION view DEV = PROD 106ef330…, cấu trúc bảng phiên bản khớp.
   Phục hồi (bỏ tính năng): DROP TABLE dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN; (tệp bản cũ ở thư mục v{n} có thể giữ hoặc xoá tay). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN (
        Id         uniqueidentifier NOT NULL CONSTRAINT PK_NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN PRIMARY KEY CONSTRAINT DF_NV_BMPB_Id DEFAULT NEWID(),
        BieuMauId  uniqueidentifier NOT NULL,          -- NGHIEPVU_HOSOMAU_BIEUMAU.Id
        PhienBan   int              NOT NULL,          -- số phiên bản của bản cũ này (1, 2, …)
        TenFile    nvarchar(1000)   NULL,
        TenMoRong  varchar(20)      NULL,
        DoLon      float            NULL,
        Url        nvarchar(2000)   NOT NULL,          -- Files/HOSOMAU_BIEUMAU/{BieuMauId}/v{n}/{tệp}
        TenBieuMau nvarchar(1000)   NULL,              -- tên giấy tờ lúc đó
        LyDo       nvarchar(500)    NULL,              -- «Thay tệp», «Bỏ tệp», «Khôi phục v2»…
        NgayTao    datetime         NOT NULL CONSTRAINT DF_NV_BMPB_NgayTao DEFAULT GETDATE(),   -- lúc bản này bị thay
        NguoiTao   nvarchar(256)    NULL                                                        -- người thay
    );
    CREATE UNIQUE INDEX UX_NV_BMPB_BieuMau_PhienBan ON dbo.NGHIEPVU_HOSOMAU_BIEUMAU_PHIENBAN (BieuMauId, PhienBan);
END
GO

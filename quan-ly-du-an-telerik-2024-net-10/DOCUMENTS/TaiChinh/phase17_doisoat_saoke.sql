/* =====================================================================
   Phase 17 (30/11/2026) — ĐỐI SOÁT SAO KÊ NGÂN HÀNG (tiền vào) → PHIẾU THU NHÁP
   ---------------------------------------------------------------------
   Người dùng dán sao kê (copy từ Excel của ngân hàng) vào màn Kế toán › Đối soát sao kê.
   BE khớp nội dung chuyển khoản với mã VietQR đã in ("TT HD <số HĐ>" / "TT <số hợp đồng> DOT <n>") hoặc theo số tiền,
   rồi tạo PHIẾU THU NHÁP qua QUANLYTHUService.Insert (giữ nguyên nghiệp vụ phiếu thu: kế toán duyệt → sp_KT_TuDongHachToan
   ghi Nợ 112 / Có 131). Khớp đợt thanh toán → gắn phiếu làm thu của hợp đồng + cấn trừ đợt (phase 16).
   Bảng dưới lưu từng giao dịch đã xử lý để KHÔNG nhập trùng (KhoaTrung = SHA-256 ngày|số tiền|số GD|nội dung).
   Chạy được nhiều lần. PROD tạo gì thì DEV tạo nấy.
   ===================================================================== */

IF OBJECT_ID('dbo.KT_SAOKE_GIAODICH') IS NULL
BEGIN
    CREATE TABLE dbo.KT_SAOKE_GIAODICH (
        Id               uniqueidentifier NOT NULL CONSTRAINT PK_KT_SAOKE_GIAODICH PRIMARY KEY DEFAULT NEWID(),
        KhoaTrung        char(64)         NOT NULL,
        NgayGiaoDich     date             NOT NULL,
        SoTien           decimal(18,2)    NOT NULL,
        NoiDung          nvarchar(500)    NULL,
        SoGiaoDich       nvarchar(100)    NULL,
        TaiKhoanChuyenId uniqueidentifier NULL CONSTRAINT FK_KT_SKGD_TK REFERENCES dbo.DM_TAIKHOANCHUYEN(Id),
        TrangThai        varchar(10)      NOT NULL,   -- THU (đã tạo phiếu thu) | BOQUA (đánh dấu không phải tiền thu khách)
        PhieuThuId       uniqueidentifier NULL CONSTRAINT FK_KT_SKGD_PT REFERENCES dbo.TAICHINH_QUANLYTHU(Id),
        DuAnId           uniqueidentifier NULL,
        HoaDonId         uniqueidentifier NULL CONSTRAINT FK_KT_SKGD_HD REFERENCES dbo.KT_HOADON(Id),
        HopDongId        uniqueidentifier NULL CONSTRAINT FK_KT_SKGD_HOPDONG REFERENCES dbo.DUAN_QUANLYDUAN_HOPDONG(Id),
        DotThanhToanId   uniqueidentifier NULL CONSTRAINT FK_KT_SKGD_DOT REFERENCES dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN(Id),
        GhiChu           nvarchar(500)    NULL,
        NguoiTao         nvarchar(256)    NULL,
        NgayTao          datetime         NOT NULL DEFAULT GETDATE(),
        CONSTRAINT CK_KT_SKGD_TT CHECK (TrangThai IN ('THU','BOQUA')),
        CONSTRAINT CK_KT_SKGD_TIEN CHECK (SoTien > 0)
    );
    CREATE UNIQUE INDEX UX_KT_SKGD_KhoaTrung ON dbo.KT_SAOKE_GIAODICH(KhoaTrung);
    CREATE INDEX IX_KT_SKGD_Ngay ON dbo.KT_SAOKE_GIAODICH(NgayGiaoDich);
END
GO

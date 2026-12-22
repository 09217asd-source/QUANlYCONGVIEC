-- ============================================================================
-- Phase 4 Kế toán — TSCĐ/CCDC + khấu hao (KT_TSCD) + nền BCTC.
--   BCTC (CĐKT/KQKD/LCTT) và Giá thành KHÔNG cần bảng mới: lập từ số dư tài khoản
--   trên KT_BUTTOAN / KT_BUTTOAN_CHITIET (Phase 2) — xem SQL tham chiếu cuối file.
-- Idempotent. Tạo trên DEV (QUANLYDUAN_2024_DEV). PROD: chờ phê duyệt.
-- KHÔNG chứa chuỗi kết nối / mật khẩu.
-- ============================================================================

IF OBJECT_ID('dbo.KT_TSCD','U') IS NULL
CREATE TABLE dbo.KT_TSCD(
  Id uniqueidentifier NOT NULL CONSTRAINT PK_KT_TSCD PRIMARY KEY DEFAULT NEWID(),
  Ma nvarchar(30) NULL,
  Ten nvarchar(300) NOT NULL,
  Loai varchar(10) NOT NULL CONSTRAINT DF_TSCD_Loai DEFAULT 'TSCD',    -- TSCD | CCDC
  NhomTS nvarchar(100) NULL,                                           -- Nhà cửa / Máy móc / Phương tiện / Thiết bị VP…
  NguyenGia decimal(18,2) NOT NULL CONSTRAINT DF_TSCD_NG DEFAULT 0,
  NgaySuDung date NULL,
  SoKyKhauHao int NOT NULL CONSTRAINT DF_TSCD_SK DEFAULT 12,           -- số tháng phân bổ / khấu hao
  PhuongPhap nvarchar(30) NOT NULL CONSTRAINT DF_TSCD_PP DEFAULT N'Đường thẳng',
  GiaTriDaKH decimal(18,2) NOT NULL CONSTRAINT DF_TSCD_DKH DEFAULT 0,  -- hao mòn luỹ kế
  TaiKhoanTS varchar(10) NULL,                                         -- 211 / 213 / 153 / 242
  TaiKhoanKH varchar(10) NULL,                                         -- 214 / 242
  TaiKhoanChiPhi varchar(10) NULL,                                     -- 627 / 641 / 642 / 154
  DuAnId uniqueidentifier NULL,                                        -- TRỤC liên kết dự án (phân bổ giá thành)
  TaiSanGocId uniqueidentifier NULL,                                   -- ĐỒNG BỘ: khoá tới THONGTINTAISAN.Id (phân hệ Quản lý tài sản)
  Nguon varchar(20) NULL,                                              -- 'TAISAN' (đồng bộ) | 'KT' (nhập tay)
  BoPhan nvarchar(150) NULL,
  TrangThai nvarchar(30) NOT NULL CONSTRAINT DF_TSCD_TT DEFAULT N'Đang dùng', -- Đang dùng / Đã thanh lý / Hết khấu hao
  CheDo varchar(10) NULL,                                              -- TT200 | TT133
  IsDeleted bit NOT NULL CONSTRAINT DF_TSCD_Del DEFAULT 0,
  NguoiTao nvarchar(100) NULL,
  NgayTao datetime NOT NULL CONSTRAINT DF_TSCD_Ngay DEFAULT GETDATE()
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KT_TSCD_DUAN')
  ALTER TABLE dbo.KT_TSCD WITH NOCHECK ADD CONSTRAINT FK_KT_TSCD_DUAN
    FOREIGN KEY(DuAnId) REFERENCES dbo.DUAN_QUANLYDUAN(Id);
GO
-- ĐỒNG BỘ với phân hệ Quản lý tài sản (bảng THONGTINTAISAN): bổ sung cột liên kết (idempotent)
IF COL_LENGTH('dbo.KT_TSCD','TaiSanGocId') IS NULL ALTER TABLE dbo.KT_TSCD ADD TaiSanGocId uniqueidentifier NULL;
IF COL_LENGTH('dbo.KT_TSCD','Nguon') IS NULL ALTER TABLE dbo.KT_TSCD ADD Nguon varchar(20) NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KT_TSCD_THONGTINTAISAN') AND OBJECT_ID('dbo.THONGTINTAISAN','U') IS NOT NULL
  ALTER TABLE dbo.KT_TSCD WITH NOCHECK ADD CONSTRAINT FK_KT_TSCD_THONGTINTAISAN
    FOREIGN KEY(TaiSanGocId) REFERENCES dbo.THONGTINTAISAN(Id);
GO
-- Đồng bộ: với mỗi THONGTINTAISAN (NguyenGia>0) chưa có trong KT_TSCD (theo TaiSanGocId) -> tạo bản ghi khấu hao;
--   Loai = IsCongCuDungCu ? CCDC : TSCD; SoKyKhauHao(tháng) = ROUND(1200/TyLeKhauHao) [TyLeKhauHao là %/năm],
--   mặc định TK: TSCĐ 211/214, CCDC 153/242, chi phí 642; GiaTriDaKH tính đường thẳng đến cuối tháng hiện tại.
--   Endpoint: KeToan/KtTscdSync -> ketoan/tscd-sync (mock real_p4). Nút "Đồng bộ từ Quản lý tài sản" trên màn Khấu hao.

-- Khấu hao đường thẳng (mức/tháng) = NguyenGia / SoKyKhauHao.
-- Hao mòn luỹ kế đến <ngày> = mức/tháng × số tháng đã dùng (chặn trần = SoKyKhauHao).
-- Giá trị còn lại = NguyenGia − GiaTriDaKH.
-- (FE tự tính mức/tháng & còn lại từ cột lưu; GiaTriDaKH cập nhật theo kỳ khi chạy khấu hao.)

-- ---------------------------------------------------------------------------
-- SQL THAM CHIẾU BCTC — lập từ số dư tài khoản (đã kiểm chứng cân đối trên DEV)
-- ---------------------------------------------------------------------------
-- Số dư từng TK = SUM(PS Nợ) − SUM(PS Có), lấy theo CheDo, luỹ kế đến @den:
--   WITH ps AS (
--     SELECT ct.TaiKhoanNo tk, ct.SoTien no, 0 co FROM KT_BUTTOAN b JOIN KT_BUTTOAN_CHITIET ct ON ct.ButToanId=b.Id
--       WHERE ISNULL(b.IsDeleted,0)=0 AND b.CheDo=@cd AND b.NgayHachToan<=@den
--     UNION ALL
--     SELECT ct.TaiKhoanCo, 0, ct.SoTien FROM KT_BUTTOAN b JOIN KT_BUTTOAN_CHITIET ct ON ct.ButToanId=b.Id
--       WHERE ISNULL(b.IsDeleted,0)=0 AND b.CheDo=@cd AND b.NgayHachToan<=@den )
--   SELECT ps.tk, tk.Ten, tk.LoaiTK, SUM(no)-SUM(co) du
--     FROM ps LEFT JOIN KT_TAIKHOAN tk ON tk.SoHieu=ps.tk AND tk.CheDo=@cd
--     GROUP BY ps.tk, tk.Ten, tk.LoaiTK;
--
-- • CĐKT: TÀI SẢN = dư các TK LoaiTK='Tài sản' (giữ dấu; 214 âm = contra-asset).
--          NGUỒN VỐN = −dư các TK LoaiTK IN ('Nợ phải trả','Vốn chủ sở hữu')
--                      + dòng tổng hợp "421 Lợi nhuận chưa phân phối kỳ này" = ΣDoanh thu − ΣChi phí.
--          => TÀI SẢN = NGUỒN VỐN (mô hình rút gọn, chưa kết chuyển 911→421).
-- • KQKD: Doanh thu = −dư TK LoaiTK='Doanh thu'; Chi phí = dư TK LoaiTK='Chi phí';
--          LN trước thuế = DT − CP; Thuế TNDN tạm tính 20%; LN sau thuế.
-- • LCTT (trực tiếp): dòng tiền = biến động 111/112; phân loại theo TK đối ứng
--          Đầu tư (21x/24x/153), Tài chính (411/34x/421), còn lại = Kinh doanh.
--          Lưu chuyển thuần = Σ = biến động số dư 111+112 trong kỳ.
-- • Giá thành theo dự án: tổng chi phí 621/622/623/627/154/632 GROUP BY DuAnId.

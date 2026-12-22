/* CHỈ DEV — đưa thang điểm DIEMTHANG 2026 của DEV về giống PROD (11/12/2026, phiên huongdan-kpi; chủ dự án «Sửa thang điểm DEV cho giống PROD»).
   Trước: DEV T1–T11 dùng v7 (giam-apluc), T12 dùng v12 (truongphong, hiệu lực 01/12, vẫn trừ chuyên cần −1 + ân hạn 2 giờ, có congVanHanh);
          PROD dùng một bản v11 (hiệu lực 01/01/2026) cho cả năm.
   Làm: (1) thêm bản DEV mới = chép NGUYÊN ThamSoJson + Ten của bản PROD đang hiệu lực (đọc QUANLYDUAN_2024, chỉ đọc), hiệu lực 01/01/2026, PhienBan = max + 1,
        NguoiTao 'claude:dev-giong-prod-1112'; (2) TẮT (IsActived = 0, không xoá) các bản DEV 2026 hiệu lực sau 01/01/2026 đang che bản mới.
   Bản 2025 không đụng. Không sửa SP (sp_DIEMTHANG_Tinh DEV ≠ PROD là bình thường — DEV có gioHieuSuat).
   Idempotent: bản hiệu lực DEV đã trùng JSON PROD thì bỏ qua.
   Sao lưu: _bk_HR_DANHGIA_CAUHINH_devgiongprod_20261211 (mọi dòng DIEMTHANG DEV trước khi sửa).
   Phục hồi: UPDATE c SET IsActived = b.IsActived FROM dbo.HR_DANHGIA_CAUHINH c JOIN dbo._bk_HR_DANHGIA_CAUHINH_devgiongprod_20261211 b ON b.Id = c.Id;
             UPDATE dbo.HR_DANHGIA_CAUHINH SET IsDeleted = 1 WHERE NguoiTao = 'claude:dev-giong-prod-1112';
   Tình trạng: dòng cuối tệp. */
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME() <> 'QUANLYDUAN_2024_DEV' THROW 51999, N'Tệp này chỉ chạy DEV.', 1;
DECLARE @js nvarchar(max), @ten nvarchar(500), @pbProd int;
SELECT TOP 1 @js = ThamSoJson, @ten = Ten, @pbProd = PhienBan FROM QUANLYDUAN_2024.dbo.HR_DANHGIA_CAUHINH
WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted,0) = 0 AND ISNULL(IsActived,1) = 1 AND HieuLucTu <= '20261231' ORDER BY HieuLucTu DESC, PhienBan DESC;
IF @js IS NULL THROW 51998, N'Không đọc được thang điểm PROD.', 1;
IF (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh('20260601')) = @js AND (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh('20261231')) = @js
BEGIN SELECT N'Bỏ qua: thang điểm DEV 2026 đã giống PROD.' KetQua; RETURN; END
BEGIN TRAN;
IF OBJECT_ID('dbo._bk_HR_DANHGIA_CAUHINH_devgiongprod_20261211') IS NULL
    SELECT * INTO dbo._bk_HR_DANHGIA_CAUHINH_devgiongprod_20261211 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG';
DECLARE @pb int = (SELECT MAX(PhienBan) FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG') + 1;
INSERT dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
VALUES (NEWID(), 'DIEMTHANG', @ten, @pb, '20260101', @js, N'Chép nguyên thang điểm PROD phiên bản ' + CAST(@pbProd AS nvarchar(10)) + N' (11/12/2026) để DEV giống PROD', 1, 0, GETDATE(), 'claude:dev-giong-prod-1112');
UPDATE dbo.HR_DANHGIA_CAUHINH SET IsActived = 0
WHERE Ma = 'DIEMTHANG' AND ISNULL(IsDeleted,0) = 0 AND ISNULL(IsActived,1) = 1 AND HieuLucTu > '20260101' AND HieuLucTu < '20270101';
COMMIT;
SELECT N'2026-06' Thang, PhienBan, CONVERT(varchar(32), HASHBYTES('MD5', ThamSoJson), 2) Md5 FROM dbo.fn_DIEMTHANG_CauHinh('20260601')
UNION ALL SELECT N'2026-12', PhienBan, CONVERT(varchar(32), HASHBYTES('MD5', ThamSoJson), 2) FROM dbo.fn_DIEMTHANG_CauHinh('20261231')
UNION ALL SELECT N'PROD', @pbProd, CONVERT(varchar(32), HASHBYTES('MD5', @js), 2);
-- DEV ✓ 11/12 (v13 = PROD v11, md5 F80E2C7B cả T6 + T12; tắt 5 bản DEV hiệu lực 01/12 (4, 6, 8, 10, 12); lần 2 bỏ qua; sp_DIEMTHANG_Tinh xem trước T6 + T12 không lỗi). Không chạy PROD.

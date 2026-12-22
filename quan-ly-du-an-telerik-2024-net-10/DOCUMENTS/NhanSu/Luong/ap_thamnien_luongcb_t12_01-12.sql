/* 01/12/2026 — ÁP «ÁP THÂM NIÊN 2026» VÀO LƯƠNG CB (E) TỪ 01/12/2026 (người dùng xác nhận «Áp dụng từ T12»).
   Mỗi nhân viên có quá trình nạp từ sheet (HR_QUATRINH_BACLUONG, NguoiTao 'apthamnien-2026' hoặc nhập từ Sổ lương):
     E mới = ROUND(hệ số của dòng quá trình mới nhất có từ ngày ≤ 01/12/2026 × mức lương cơ sở hiệu lực tại 01/12/2026 [HR_DM_MUCLUONG_COSO], 0)
   Ghi dòng HR_LUONG_THAMSO_NHANSU TuNgay = 2026-12-01 (cơm, % xăng giữ theo dòng trước) — các tháng trước không đổi (point-in-time).
   Sao lưu _bk_thamso_apthamnien_20261201. Chạy lại được (cập nhật dòng 01/12 nếu đã có). PROD + DEV. */
IF OBJECT_ID('dbo._bk_thamso_apthamnien_20261201') IS NULL SELECT * INTO dbo._bk_thamso_apthamnien_20261201 FROM dbo.HR_LUONG_THAMSO_NHANSU;
GO
DECLARE @Ngay DATE = '2026-12-01';
DECLARE @Lmin DECIMAL(18,2) = (SELECT TOP 1 MucLuongCoSo FROM dbo.HR_DM_MUCLUONG_COSO WHERE ISNULL(IsDeleted, 0) = 0 AND TuNgay <= @Ngay AND (DenNgay IS NULL OR DenNgay >= @Ngay) ORDER BY TuNgay DESC);
SELECT n.Id AS NhanSuId, n.HoTen, E = ROUND(x.HeSoLuong * @Lmin, 0), x.HeSoLuong, ts.LuongCB AS E_cu, ts.MucComTruaNgay, ts.TyLeXangXe, ts.TuNgay AS TsTu, ts.Id AS TsId
INTO #ap
FROM dbo.THONGTINNHANSU n
CROSS APPLY (SELECT TOP 1 q.HeSoLuong FROM dbo.HR_QUATRINH_BACLUONG q WHERE q.NhanSuId = n.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.TuNgay <= @Ngay
             AND q.LyDo LIKE N'Theo sheet ÁP THÂM NIÊN 2026%' ORDER BY q.TuNgay DESC, q.NgayTao DESC) x
OUTER APPLY (SELECT TOP 1 t.* FROM dbo.HR_LUONG_THAMSO_NHANSU t WHERE t.NhanSuId = n.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.TuNgay <= @Ngay ORDER BY t.TuNgay DESC) ts
WHERE ISNULL(n.IsDeleted, 0) = 0 AND x.HeSoLuong > 0;
UPDATE t SET LuongCB = a.E, GhiChu = N'ÁP THÂM NIÊN 2026 từ 01/12/2026: hệ số ' + CAST(a.HeSoLuong AS NVARCHAR(20)) + N' × ' + FORMAT(@Lmin, 'N0', 'vi-VN'), Nguon = N'apthamnien-2026', NgaySua = GETDATE(), NguoiSua = 'apthamnien-2026'
FROM dbo.HR_LUONG_THAMSO_NHANSU t JOIN #ap a ON a.TsId = t.Id WHERE a.TsTu = @Ngay;
INSERT dbo.HR_LUONG_THAMSO_NHANSU (Id, NhanSuId, TuNgay, LuongCB, MucComTruaNgay, TyLeXangXe, GhiChu, Nguon, NgayTao, NguoiTao, IsDeleted)
SELECT NEWID(), a.NhanSuId, @Ngay, a.E, a.MucComTruaNgay, a.TyLeXangXe,
       N'ÁP THÂM NIÊN 2026 từ 01/12/2026: hệ số ' + CAST(a.HeSoLuong AS NVARCHAR(20)) + N' × ' + FORMAT(@Lmin, 'N0', 'vi-VN'), N'apthamnien-2026', GETDATE(), 'apthamnien-2026', 0
FROM #ap a WHERE a.TsTu IS NULL OR a.TsTu < @Ngay;
SELECT HoTen, E_cu, E, Chenh = E - ISNULL(E_cu, 0) FROM #ap ORDER BY HoTen;
DROP TABLE #ap;
GO

/* Bổ sung 01/12/2026: ẩn dòng chế độ 01/12/2026 của người đã nghỉ trước ngày hiệu lực (Lưu Tấn Tài, nghỉ 31/07/2026) — nhật ký HR_NHATKY_THAMSO_LUONG ghi lại.
   UPDATE t SET IsDeleted = 1 FROM dbo.HR_LUONG_THAMSO_NHANSU t CROSS APPLY dbo.fn_HR_NhanSu_LamTrongKy(t.NhanSuId, t.TuNgay, t.TuNgay) lk
   WHERE t.Nguon = 'apthamnien-2026' AND lk.CoLam = 0; */

/* 11/12/2026 — chủ dự án «Đổi _AppVersion sang b21»: bản nháp «Có gì mới» v2026.12.10-b3 → v2026.12.06-b21 (khớp _AppVersion.cshtml).
   Chỉ đổi Ma / TieuDe / MoTa, GIỮ NGUYÊN NoiDung từng bên (DEV 32 mục ≠ PROD 15 mục: 17 mục DEV là chức năng của phiên khác,
   SQL có phần chưa lên PROD — không chép DEV → PROD, chủ dự án chọn «Để PROD 15 mục» 11/12; khi các mảng đó chạy PROD thì ghi lại vào b21 PROD bằng sp_HT_PhienBan_GhiThayDoi).
   Đã chạy: DEV + PROD 11/12 (sao lưu _bk_HETHONG_HUONGDAN_b21_20261211 mỗi bên 1 dòng).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b21_20261211 b ON b.Id=h.Id;    SAU ĐÓ 11/12: chủ dự án «Chép đủ 32 mục» → NoiDung PROD = DEV (md5 8DD7A0CE, 35 mục), sao lưu PROD _bk_HETHONG_HUONGDAN_b21chep_20261211;
   phục hồi: UPDATE h SET NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b21chep_20261211 b ON b.Id=h.Id;    ĐỐI CHIẾU LẠI 11/12 (chủ dự án «Đồng ý, sửa PROD»): b21 PROD = DEV md5 8DD7A0CE 35 mục; nháp PROD v2026.12.11-b1 (1 mục, đã có trong b21) xoá mềm;
   sao lưu _bk_HETHONG_HUONGDAN_b21doichieu_20261211 (2 dòng) — phục hồi: UPDATE h SET NoiDung=b.NoiDung, IsDeleted=b.IsDeleted FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b21doichieu_20261211 b ON b.Id=h.Id; */
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b21' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b21 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-10-b3' AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp v2026.12.10-b3.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b21_20261211') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b21_20261211 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-10-b3' AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b21', TieuDe = N'Phiên bản v2026.12.06-b21', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b21.',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b21-1112'
 WHERE Ma = 'phien-ban-v2026-12-10-b3' AND IsDeleted = 0;
SELECT @@ROWCOUNT AS SoDongDoi;

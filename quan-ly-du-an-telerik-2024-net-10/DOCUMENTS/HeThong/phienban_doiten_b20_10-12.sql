/* 10/12/2026 — chủ dự án «Đổi _AppVersion sang b20»: bản nháp «Có gì mới» v2026.12.10-b2 → v2026.12.06-b20 (khớp _AppVersion.cshtml).
   Bổ sung chéo trước khi đổi tên: PROD có thêm mục «Tăng ca trong điểm tích luỹ» (gộp vào nhóm Điểm & KPI); thêm 2 mục chưa ghi
   (Bảng công tháng hiện giờ vào/ra + sửa giờ, cột Người duyệt báo cáo tăng ca). Nội dung DEV = PROD.
   Đã chạy: DEV + PROD 10/12 (md5 NoiDung DEV = PROD 373B2FD2, 6 mục; sao lưu _bk_HETHONG_HUONGDAN_b20_20261210 mỗi bên 1 dòng).
   Phục hồi: UPDATE h SET Ma=b.Ma, TieuDe=b.TieuDe, MoTa=b.MoTa, NoiDung=b.NoiDung FROM dbo.HETHONG_HUONGDAN h JOIN dbo._bk_HETHONG_HUONGDAN_b20_20261210 b ON b.Id=h.Id; */
IF EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-06-b20' AND IsDeleted = 0)
    THROW 50010, N'Đã có ghi chú b20 — dừng, không ghi đè.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0)
    THROW 50011, N'Không thấy bản nháp v2026.12.10-b2.', 1;
IF OBJECT_ID('dbo._bk_HETHONG_HUONGDAN_b20_20261210') IS NULL
    SELECT * INTO dbo._bk_HETHONG_HUONGDAN_b20_20261210 FROM dbo.HETHONG_HUONGDAN WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0;
UPDATE dbo.HETHONG_HUONGDAN
   SET Ma = 'phien-ban-v2026-12-06-b20', TieuDe = N'Phiên bản v2026.12.06-b20', MoTa = N'Các thay đổi trong phiên bản v2026.12.06-b20.',
       NoiDung = N'## Điểm & KPI

- **Điểm tích luỹ**: chỉ tính giờ / điểm ở việc cấp lá (việc chính đã có việc con thì tính ở việc con) từ 01/01/2026; duyệt hoàn thành việc chính chia giờ các việc con chưa duyệt cho người duyệt; phần giờ duyệt không tính giờ người duyệt tự làm; Cấu hình chung thêm «Giờ chuẩn ngày chỉ duyệt việc (quản lý)» — [/?tab=diem](/?tab=diem)
- **Ghi giờ công việc**: việc chính đã chia công việc con hiện cảnh báo «giờ ghi ở việc chính không tính điểm tích luỹ — nên ghi ở công việc con» (vẫn lưu bình thường) — [/QuanLyCongViec](/QuanLyCongViec)
- **Tăng ca trong điểm tích luỹ** (từ tháng 12/2026): giờ tăng ca chỉ cộng tích luỹ khi ngày đó có chấm công, tối đa 40 giờ/tháng, tăng ca ngày nghỉ / lễ ×1,2. Lương tăng ca và điểm cộng «Nhận việc gấp / OT» giữ nguyên — [/ThongTinNhanSu/DiemDanhGia](/ThongTinNhanSu/DiemDanhGia)

## Chấm công

- **Điểm danh – bấm Ra**: tự ghi giờ vào việc theo giờ đã giao cho người (hoặc việc theo giờ duy nhất của dự án); không còn ghi vào việc không giao và không đè giờ / sản lượng quản lý đã nhập — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)
- **Bảng công chi tiết**: sheet nhập liệu đứng đầu (Nhập sản lượng, Chấm công ngày, Người & công việc…), vạch «Chỉ xem» trước sheet chỉ xem; ô không nhập được có sọc — [/ChamCongNhanSuDuAn](/ChamCongNhanSuDuAn)
- **Bảng công tháng (công ty)**: mỗi ô hiện luôn giờ vào / ra (ngày làm thiếu giờ chấm hiện giờ ca mặc định 8:00–17:15, chữ nghiêng); người quản lý bấm ô → «Sửa giờ vào / ra» (ghi lý do, lưu lịch sử, phục hồi được) — [/Home/Index?tab=congtoi](/Home/Index?tab=congtoi)
- **Báo cáo «Tăng ca & nghỉ bù»**: thêm cột «Người duyệt» (duyệt việc con / duyệt hoàn thành, phần còn chờ ai duyệt), xuất Excel kèm người duyệt — [/Home/Index?tab=congtoi](/Home/Index?tab=congtoi)',
       NgaySua = GETDATE(), NguoiSua = 'claude:doiten-b20-1012'
 WHERE Ma = 'phien-ban-v2026-12-10-b2' AND IsDeleted = 0;
SELECT @@ROWCOUNT AS SoDongDoi;

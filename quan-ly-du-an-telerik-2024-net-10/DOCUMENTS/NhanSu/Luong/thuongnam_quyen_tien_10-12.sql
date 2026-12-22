/* =====================================================================================================================
   10/12/2026 — CÔNG KHAI ĐIỂM TÍCH LUỸ KPI, TIỀN THƯỞNG CUỐI NĂM THEO QUYỀN (chủ dự án «tôi muốn công khai điểm tích luỹ KPI,
   còn tiền thì chỉ để ceo (hoặc phân quyền cho người khác) để tham khảo quyết định chi»).
   - Tab «Thưởng cuối năm» (Điểm đánh giá & KPI): mọi tài khoản xem bảng điểm tích luỹ năm (không tiền); tiền / tính / chốt / tỷ lệ trích
     = ceo hoặc quyền DUYỆT màn «Điểm đánh giá & KPI» (thongtinnhansu_diemdanhgiacontroller) — BE DiemThangService.XemTien().
   - Màn này trước chỉ có cột Xem → bật CoDuyet để admin tick «Duyệt» ở Phân quyền (vai trò / nhóm / riêng từng người). Không cấp cho ai.
   Đã chạy: DEV 10/12/2026 ✓. PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD»; trước CoDuyet = 0, chưa ai có quyền Duyệt màn này).
   Phục hồi: UPDATE dbo.SYS_MENU SET CoDuyet = 0 WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller';
   ===================================================================================================================== */
UPDATE dbo.SYS_MENU SET CoDuyet = 1 WHERE ControllerName = 'thongtinnhansu_diemdanhgiacontroller' AND ISNULL(CoDuyet, 0) = 0;
GO

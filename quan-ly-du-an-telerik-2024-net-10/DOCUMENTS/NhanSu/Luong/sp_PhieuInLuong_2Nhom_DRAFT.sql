/* =====================================================================
   DRAFT — Phân nhánh 2 nhóm lương cho sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG
   Ngày: 25/11/2026. Căn cứ: Huong_dan_cach_tinh_luong_phieu_luong.docx + THIETKE_BangLuong_2Nhom.md
   ⚠️ CHƯA KIỂM THỬ. Áp vào SP thật trên DB rồi đối chiếu với file mẫu
      "5. lương HNV T5.2026 - TRÂM 2.xlsx" trước khi dùng. SP tính TIỀN LƯƠNG — sai là rủi ro cao.

   Phân nhóm theo THONGTINNHANSU.LoaiNhanVienId (đã duyệt mặc định):
     - Nhóm A (Lương CB): 1 Chính thức, 2 Thử việc, 4 Tập sự, 5 Thực tập  -> tính theo LCB tháng
     - Nhóm B:            3 Cộng tác viên, 7 Trả lương theo ngày, 8 Khoán theo tháng
     - 6 Không trả lương: loại khỏi bảng lương (WHERE LoaiNhanVienId <> 6)
   ===================================================================== */

-- 1) KHAI BÁO: lấy loại NV + tỷ lệ thử việc (thêm vào phần biến/CTE đầu SP)
--    @iLoaiNhanVien  = THONGTINNHANSU.LoaiNhanVienId của nhân sự
--    @TyLeThuViec    = ISNULL(HR_CAUHINH_LUONG.TyLeThuViec, 0.85)   -- SP hiện chưa SELECT, cần bổ sung
--    @IsNhomB        = CASE WHEN @iLoaiNhanVien IN (3,7,8) THEN 1 ELSE 0 END
--    @IsThuViec      = CASE WHEN @iLoaiNhanVien = 2 THEN 1 ELSE 0 END
--    @IsTheoNgay     = CASE WHEN @iLoaiNhanVien = 7 THEN 1 ELSE 0 END
--    @IsKhoanThang   = CASE WHEN @iLoaiNhanVien = 8 THEN 1 ELSE 0 END

-- 2) LƯƠNG CƠ BẢN ĐẦU VÀO (thay cho ISNULL(LCB_VAL.LuongCoBan,0) ở các phép tính)
--    Nhóm A thường:        LCB = LCB_VAL.LuongCoBan (như hiện tại)
--    Thử việc (2):         LCB = ROUND(LCB_thoaThuan * @TyLeThuViec, 0)   -- nhân 85% MỘT lần
--                          (LCB_thoaThuan = LCB_VAL.LuongCoBan nếu lưu là lương chính thức)
--    Theo ngày (7):        KHÔNG dùng LCB tháng -> xem mục 4
--    Khoán tháng (8)/CTV:  xem mục 4/5
--    => Định nghĩa 1 biểu thức dùng lại:
--       @LCB_TINH = CASE WHEN @IsThuViec = 1 THEN ROUND(ISNULL(LCB_VAL.LuongCoBan,0) * @TyLeThuViec, 0)
--                        ELSE ISNULL(LCB_VAL.LuongCoBan,0) END
--    Thay mọi chỗ "ISNULL(LCB_VAL.LuongCoBan,0)" trong tính BH/OT/thực lĩnh của NHÓM A bằng @LCB_TINH.

-- 3) BẢO HIỂM (giữ công thức, chỉ đổi nguồn LCB + giữ miễn cho nhóm B không CB)
--    TienBhNld = CASE WHEN @IsNhomB = 1 THEN 0
--                     ELSE ROUND(@LCB_TINH * (ISNULL(CHL.TyLeBhNld,10.5)/100.0), 0) END
--    (SP hiện đã miễn BH khi IsCongTacVien=1; mở rộng điều kiện miễn cho cả 7,8 qua @IsNhomB.
--     Thử việc (2) VẪN trừ BH theo mặc định đã duyệt -> nằm nhóm A nên @IsNhomB=0, vẫn trừ.)

-- 4) THỰC LĨNH THEO NHÓM
--    Nhóm A (1,2,4,5):
--      ThucLinh = ROUND(@LCB_TINH + PC_TheoLuong + PC_NgoaiLuong + TongOT
--                       - TienBhNld - GiamTru_ThieuGio - GiamTru_NghiKL - TamUngLuong, 0)
--      (nguyên văn công thức hiện tại, chỉ thay LCB -> @LCB_TINH)
--
--    Trả lương theo ngày (7):   ThucLinh = ROUND(ISNULL(NS.MucLuong,0) * SoNgayLamViec, 0)
--      (MucLuong hiểu là ĐƠN GIÁ/NGÀY; SoNgayLamViec từ fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong)
--      Mặc định đã duyệt: KHÔNG phụ cấp, KHÔNG BH, có thể cộng OT nếu chính sách sau này cần.
--
--    Khoán theo tháng (8):      Lấy từ module lương khoán sẵn có
--      (API ThongTinNhanSu/luongkhoan-tinhluong / bảng NHANSU_LUONGKHOAN).
--      Đề xuất: JOIN giá trị khoán kỳ @iThangNam; ThucLinh = ISNULL(GiaTriKhoan, 0). Không BH, không phụ cấp.
--
--    Cộng tác viên (3):         Giữ nhánh hiện có (không BH); nếu CTV cũng trả theo công thì xử lý như (7).

-- 5) BẢNG LƯƠNG HÀNG LOẠT (mới) sp_NHANSU_BANGLUONG_GetListPaging(@Thang,@Nam,@DonViId,@LoaiNhanVien?)
--    - Lặp logic trên cho MỌI nhân sự có HĐ hiệu lực trong kỳ, LoaiNhanVienId <> 6.
--    - Sắp theo Bộ phận (bộ phận -> nhóm A/B) để khớp mẫu "BẢNG THANH TOÁN TIỀN LƯƠNG" (TỔNG I, II…).
--    - Trả đúng cột mẫu (mục 4 file thiết kế .md).

-- 6) TỰ ĐỘNG PHÁT SINH HÀNG THÁNG
--    - Job SQL Agent đầu tháng HOẶC action BE PhatSinhBangLuong(@Thang,@Nam): gọi SP (5),
--      ghi NHANSU_BANGLUONG trạng thái 'Nháp' cho kế toán rà soát. Idempotent theo (NhanSuId,Thang,Nam).

/* Checklist kiểm thử sau khi áp (DB thật):
   [ ] Chính thức: khớp ví dụ guide (LCB 10tr -> thực lĩnh 11.418.182 với PC/OT mẫu).
   [ ] Thử việc: LCB 10tr*85% = 8.5tr, BH 892.500, thực lĩnh 9.797.273 (theo SP hiện tại có trừ BH).
   [ ] Theo ngày: MucLuong 400.000/ngày * 22 công = 8.800.000, không BH/PC.
   [ ] Khoán tháng: đúng giá trị từ module luongkhoan.
   [ ] LoaiNhanVienId = 6 không xuất hiện trong bảng lương.
*/

using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 04/12/2026 — CHẤM CÔNG NHANH trên điện thoại cho nhân sự thời vụ dự án SỐ HOÁ – CHỈNH LÝ, ghi vào dữ liệu chấm công lao động (CHINHLY_DULIEUCHAMCONG).
    //  - api/chamcongnhanvien/chamnhanh-{lệnh}: chấm HỘ / phát – thu hồi thẻ QR / đặt vị trí dự án / nhật ký — cần đăng nhập;
    //    quyền xét trong SQL theo dự án (ceo, quyền CẬP NHẬT «Chấm công lao động», quản lý / chỉ huy dự án) nên chỉ huy hiện trường
    //    không có quyền màn vẫn chấm hộ được người trong dự án của mình.
    //  - api/chamcongnhanvien/chamnhanhcong-{qr-*|diem-*}: [AllowAnonymous] — chỉ dùng token thẻ QR (160 bit ngẫu nhiên), SQL kiểm chặt
    //    (token, thu hồi, tần suất theo thẻ + IP, GPS so vị trí dự án, không chấm trùng).
    // Một SP cổng JSON dbo.sp_CL_CHAMNHANH (DOCUMENTS/ChamCong/ChamNhanh/chamnhanh_thoivu_04-12.sql — DEV + PROD).
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _chamNhanhLenh = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "cham", "vitri", "the-ds", "the-cap", "the-thuhoi", "the-han", "log", "the-ma",   // 06/12: the-han = gia hạn / lịch sử thời hạn QR · 07/12: the-ma = thẻ QR riêng theo danh sách người (chỉ đọc, SBChamNhanh.qrNguoi)
            "toi", "toi-cham", "toi-khai", "toi-dx", "toi-dx-ds", "toi-dx-huy", "dx-ds", "dx-duyet", "dx-tuchoi", "diem-the", "dd-ds", "dd-luu", "dd-anh", "tk-ds", "tk-ct", "tk-duyet", "tk-tuchoi", "dk-ds", "dk-anh", "dk-ma", "tq", "ma-ds", "anh-ngay", "anh-log", "anh-bat", "hau-kiem", "dk-duyet", "dk-tuchoi", "tb-go",
            "pq-ds", "pq-tim", "pq-cap", "pq-thuhoi", "chot-ds", "chot-duyet", "chot-huy", "theo-doi", "cty-duan", "cty-cham", "hn-tongquan", "hn-nhac", "hn-bosung", "hn-bosung-duyet", "ct-thang", "ct-bosung", "ct-bosung-huy", "bc-thang", "bc-sua", "bc-chot", "bc-mokhoa", "bc-chiphi",
            "vh-cauhinh", "vh-cpc-ds", "vh-cpc-luu", "vh-cpc-xoa", "vh-cpc-chep", "vh-dt-ds", "vh-dt-luu", "vh-ls", "vh-phuchoi",
            "vh-lailo", "vh-xuhuong", "vh-baocao-cauhinh", "vh-baocao-gui",
            "uq-ds", "uq-tim", "uq-cap", "uq-thuhoi",   // 06/12: uỷ quyền chấm công nhiều cấp (uq_chamcong_nhieucap_06-12.sql)
            "dk-dinhchi", "dk-mo", "ph-ds", "ph-gui", "vitri-ds", "vitri-them", "vitri-xoa",   // 10/12: lệnh 08/12 (đình chỉ / phản hồi thời vụ, nhiều điểm thi công) FE đã có, BE thiếu → «Chức năng không hợp lệ»
            "ctytd-tongquan", "ctytd-ghi", "ctytd-congkhai", "ctytd-suagio", "ctytd-lichsu", "ctytd-phuchoi", "ctytd-tonghop", "ctytd-anh", "ctytd-may-ds", "ctytd-may-gan", "ctytd-may-nhatky", "ctytd-may-tt", "ctytd-may-dongbo", "ctytd-may-ra", "ctytd-may-khongdung", "ctytd-cuatoi", "ctytd-bs-anh", "ctytd-bs-anh-them", "ctytd-bs-anh-xoa", "ctytd-bs-anh-dem", "ctytd-doica-ds", "ctytd-doica-gui", "ctytd-doica-dt", "ctytd-doica-duyet", "ctytd-doica-huy", "ctytd-ot-lech", "ctytd-phep-toi", /* 10/12 Đợt 9: nghỉ bù · giờ sai · lịch ca tuần · lượt chấm */ "ctytd-nghibu-ds", "ctytd-nghibu-chon", "ctytd-nghibu-huy", "ctytd-giosai", "ctytd-lichca", "ctytd-luot", "ctytd-nhatkygoc", /* 10/12 Đợt 10 */ "ctytd-bc-otnb", /* 10/12 Đợt 8: đổi ca, OT theo duyệt QLCV, phép năm */ "ctytd-ca-ds", "ctytd-ca-gan", "ctytd-ca-xoa", "ctytd-ca-thang", "ctytd-bc-toi", "ctytd-bc-xacnhan", "ctytd-bc-kn-xl",   /* 10/12 Đợt 7: ca theo người + nhân viên xác nhận bảng công */   // 10/12 Đợt 2: bảng công khai + sửa giờ (ctytd-nhactudong KHÔNG mở — chỉ job) · theo dõi chấm công tại công ty — dbo.sp_CC_CongTy_TheoDoi (DOCUMENTS/ChamCong/CongTy/cc_congty_theodoi_dot1_10-12.sql)
            "ddhn-quyen", "ddhn-tongquan", "ddhn-uq-ds", "ddhn-uq-tim", "ddhn-uq-luu", "ddhn-uq-thuhoi",   // 11/12: «Điểm danh hôm nay» toàn công ty + mọi dự án cho ceo / người ceo uỷ quyền → dbo.sp_CC_DiemDanh_HomNay (DOCUMENTS/ChamCong/CongTy/cc_diemdanh_homnay_ceo_11-12.sql; ddhn-nhac chỉ job)
            "tcda-co", "tcda-ds", "tcda-ct", "tcda-moc-ds", "tcda-moc-luu", "tcda-nghi-luu", "tcda-ls",   // 11/12: quản lý chấm công dự án thiếu chấm công → trừ điểm tháng, mốc chấm công + ngày nghỉ dự án → dbo.sp_CL_ThieuCCDuAn (thieu_cc_duan_tru_diem_11-12.sql)
            "tcda-tt-ds", "tcda-tt-ls", "tcda-chinh-luu",   // 12/12: tuân thủ chấm công dự án — bảng xếp hạng + huy hiệu, lịch sử cấu hình CC_DUAN_TUANTHU, chọn người phụ trách chính (DOCUMENTS/ChamCong/ChamNhanh/tuanthu_quanly_chamcong_12-12.sql)
            "vdq-tn", "vdq-nl-ds", "vdq-nl-han", "vdq-gan-ds", "vdq-gan-luu", "vdq-dx", "vdq-lt-ds", "vdq-lt",   // 12/12 P2 vòng đời quyền (chỉ quản trị hệ thống) → dbo.sp_HT_VongDoiQuyen (DOCUMENTS/HeThong/vongdoi_quyen_p2_12-12.sql)
            "rsq-dot", "rsq-ds", "rsq-xn", "rsq-tao", "rsq-ap", "rsq-dong",   // 12/12: rà soát quyền theo quý (người quản lý xác nhận, admin áp dụng) → dbo.sp_HT_RaSoatQuyen (DOCUMENTS/HeThong/rasoat_quyen_quy_12-12.sql)
            "gn-ds", "gn-tim", "gn-tang", "gn-xoa",   // 14/12 Workforce Đợt H: ghi nhận đồng nghiệp + chuỗi đúng hạn + xếp hạng → dbo.sp_HR_GhiNhan (DOCUMENTS/NhanSu/DiemThang/ghinhan_dongnghiep_dotH_14-12.sql)
            "ttn-xem", "ttn-ds",   // 14/12 tóm tắt từng người (điểm danh + sản lượng) → dbo.sp_CC_TomTatNguoi
            "ai-trung-ds", "ai-trung-xl", "ai-tt-ds", "ai-thongke", "ai-quet", "ai-homnay", "ai-homnay-ls", "ai-tuongtu", "ai-khoa-doc", "ai-khoa-luu", "ai-khoa-xoa", "ai-khoa-thu",   // 14/12: Claude hỗ trợ — cảnh báo khai trùng + tóm tắt tuần gửi trưởng phòng → dbo.sp_AI_CongViec (DOCUMENTS/CongViec/ai_congviec_trung_tomtat_14-12.sql); lệnh máy chủ không mở qua API
            "tn-toi", "tn-nop", "tn-cho", "tn-ct", "tn-duyet", "tn-tralai", "dtc-dm", "dtc-dm-luu", "dtc-goiy", "dtc-ds", "dtc-gan", "dtc-phuchoi", "dtc-phu", "dtc-duan-tim", "dtc-toi", "dtc-viec", "pbt-thang", "pbt-nam", "pbt-chot", "pbt-mo", "dtd-ds", "dtd-tn-luu", "dtd-tn-xoa", "dtd-sp-luu", "dtd-sp-gan", "dtd-sp-viec", "dtk-ds", "dtk-mau-ap", "ttt-nguoi", "ttt-nhom", "ttt-gui", "ttt-cc", "dbcv-tong", "dbcv-uocgio",   /* 15/12 dự báo công việc sắp tới → dbo.sp_QCV_DuBao (DOCUMENTS/CongViec/qcv_dubao_congviec_15-12.sql) */   /* 13/12 Đợt E mẫu ngành + khởi tạo → dbo.sp_DUAN_DoiTuongCP_E (duan_doituong_chiphi_dotE_13-12.sql) */   /* 13/12 Đợt D dự án tiềm năng + sản phẩm → dbo.sp_DUAN_DoiTuongCP_D (duan_doituong_chiphi_dotD_13-12.sql) */   /* 13/12 Đợt C phân bổ cuối tháng → dbo.sp_DUAN_PhanBoTT (duan_doituong_chiphi_dotC_13-12.sql) */   /* 13/12 Đợt B → dbo.sp_DUAN_DoiTuongCP_CaNhan (duan_doituong_chiphi_dotB_13-12.sql) */   /* 13/12 Đối tượng chi phí Đợt A → dbo.sp_DUAN_DoiTuongCP (DOCUMENTS/DuAn/duan_doituong_chiphi_dotA_13-12.sql) */   /* 13/12 P1-A nộp tuần · duyệt tuần → dbo.sp_CV_TuanNop (DOCUMENTS/CongViec/qcv_nop_duyet_tuan_13-12.sql) */ "bgt-ds", "bgt-ct", "nl-toi", "nl-phong", "nl-xl", "nl-phuchoi", "nl-quet", "nl-thephong", "nl-dong",   // 12/12 Đợt 3: gợi ý xem lại / ngoại lệ giờ công → dbo.sp_CV_NgoaiLe (DOCUMENTS/DuAn/ngoaile_giocong_dot3_12-12.sql) · 12/12: Bảng giờ công tuần + đối soát chấm công (chỉ đọc) → dbo.sp_CV_BangGioTuan (DOCUMENTS/DuAn/bang_gio_tuan_doisoat_12-12.sql)
            "bcxn-ds", "bcxn-tudong",   // 10/12: thiếu chấm công tại công ty → trừ điểm tháng, trưởng phòng xác nhận / tự xác nhận → dbo.sp_HR_CongThang_XacNhan (thieu_chamcong_tru_diem_10-12.sql)
            "lh-ds", "lh-luu", "lh-ls",   // 07/12: bổ sung CCCD / SĐT người lao động tại chỗ → dbo.sp_CL_NS_LienHe (ns_lienhe_bosung_07-12.sql)
            "dact-ds", "dact-nld", "dact-sl", "dact-ms", "dact-vitri", "dact-quyen", "dact-tdhd", "dact-bctd", "dact-themnld", "dact-gio", "dact-suagio", "dact-cn-ds", "dact-cn-luu", "dact-cn-nhom", "dact-cn-theonhom", "dact-tongquan", "dact-tomtat", "dact-chuoi" };   // 09/12: dact-tomtat = thẻ tóm tắt dự án → dbo.sp_CL_DUAN_TomTat (DOCUMENTS/DuAn/duan_tomtat_the_09-12.sql)   // 07/12: «Dự án của tôi» → dbo.sp_CL_DUAN_CuaToi
        // người quản lý KHÔNG tài khoản (CEO phân công, quét mã chung): kiểm tra điểm danh / khối lượng, không duyệt cuối — SQL kiểm theo mã + điện thoại đã khoá
        private static readonly HashSet<string> _chamNhanhQl = new(StringComparer.OrdinalIgnoreCase) { "duan", "tq", "dd-ds", "dd-luu", "dd-anh", "dx-ds", "dx-duyet", "dx-tuchoi", "ds", "cham", "tk-ds", "tk-ct", "tk-duyet", "dk-ds", "dk-anh", "anh-ngay", "anh-log", "anh-bat", "log", "chot-ds",
            "uq-ds", "uq-tim", "uq-cap", "uq-thuhoi" };   // 06/12: người quản lý / được uỷ quyền KHÔNG tài khoản uỷ quyền tiếp qua quét mã (1 người lao động của dự án)
        // lệnh công khai (trang quét QR): chỉ bằng token thẻ / mã điểm / điện thoại đã khoá — SQL kiểm chặt
        private static readonly HashSet<string> _chamNhanhCong = new(StringComparer.OrdinalIgnoreCase) { "qr-xem", "qr-cham", "qr-khai", "qr-dx", "qr-dx-ds", "qr-dx-huy", "diem-dx", "diem-dx-ds", "diem-dx-huy", "diem-xem", "diem-tim", "diem-kichhoat", "diem-dangky", "diem-sua", "diem-cham", "diem-khai", "qr-ph-xem", "qr-ph-noi" };   // 10/12: phản hồi người lao động qua thẻ QR (FE gửi ph-xem / ph-noi) — BE thiếu

        private IActionResult ChamNhanhSp(string lenh, System.Text.Json.JsonElement? thamSo, string? nguoi)
        {
            try
            {
                // IP / thiết bị: FE gửi kèm (_ip, _tb) vì BE chỉ thấy địa chỉ của máy chủ FE; không có thì lấy từ kết nối
                string? ip = null, tb = null;
                var json = "{}";
                if (thamSo.HasValue && thamSo.Value.ValueKind == System.Text.Json.JsonValueKind.Object)
                {
                    if (thamSo.Value.TryGetProperty("_ip", out var a) && a.ValueKind == System.Text.Json.JsonValueKind.String) ip = a.GetString();
                    if (thamSo.Value.TryGetProperty("_tb", out var b) && b.ValueKind == System.Text.Json.JsonValueKind.String) tb = b.GetString();
                    json = thamSo.Value.GetRawText();
                }
                if (string.Equals(lenh, "ctytd-may-nhatky", StringComparison.OrdinalIgnoreCase)) json = DocNhatKyMayChamCong(json);
                // 14/12/2026: khoá Claude khai báo trong phần mềm — mã hoá NGAY ở BE, khoá thật không xuống SQL / nhật ký, không trả về (BE/Helper/AiKhoa.cs)
                if (lenh.StartsWith("ai-khoa-", StringComparison.OrdinalIgnoreCase))
                {
                    var vao = System.Text.Json.Nodes.JsonNode.Parse(json) as System.Text.Json.Nodes.JsonObject ?? new System.Text.Json.Nodes.JsonObject();
                    var khoaRo = vao["Khoa"]?.GetValue<string>()?.Trim(); vao.Remove("Khoa");
                    var ncc = vao["Ncc"]?.GetValue<string>(); if (ncc != "google" && ncc != "openai") { ncc = null; vao.Remove("Ncc"); }   // 14/12: khoá riêng từng hãng
                    vao["IP"] = HttpContext.Connection.RemoteIpAddress?.ToString();
                    if (string.Equals(lenh, "ai-khoa-luu", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrEmpty(khoaRo))
                    {
                        var loi = BE.Helper.AiKhoa.LoiDangNcc(ncc, khoaRo);
                        if (loi != null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, loi));
                        vao["KhoaMaHoa"] = BE.Helper.AiKhoa.MaHoa(khoaRo); vao["Cuoi4"] = "…" + khoaRo[^4..];
                    }
                    json = vao.ToJsonString(); khoaRo = null;
                    if (string.Equals(lenh, "ai-khoa-thu", StringComparison.OrdinalIgnoreCase)) return KiemTraKhoaAi(json, nguoi);
                    BE.Helper.AiKhoa.XoaNho();
                }   // 10/12 Đợt 4: lượt máy chấm công từ tệp nhật ký
                ip ??= HttpContext.Connection.RemoteIpAddress?.ToString();
                tb ??= Request.Headers.UserAgent.ToString();
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                // 07/12: lệnh lh-* (bổ sung CCCD / SĐT) đi SP riêng dbo.sp_CL_NS_LienHe — chỉ 3 tham số
                // 07/12: lệnh dact-* («Dự án của tôi» — tổng hợp chỉ đọc) đi SP riêng dbo.sp_CL_DUAN_CuaToi — cũng 3 tham số (duan_cuatoi_07-12.sql)
                var laCuaToi = lenh.StartsWith("dact-", StringComparison.OrdinalIgnoreCase);
                var laCtyTd = lenh.StartsWith("ctytd-", StringComparison.OrdinalIgnoreCase);   // 10/12: theo dõi chấm công tại công ty — SP riêng, 3 tham số
                var laBcXn = lenh.StartsWith("bcxn-", StringComparison.OrdinalIgnoreCase);   // 10/12: xác nhận thiếu chấm công → trừ điểm tháng — SP riêng, 3 tham số
                var laTcda = lenh.StartsWith("tcda-", StringComparison.OrdinalIgnoreCase);
                var laDdhn = lenh.StartsWith("ddhn-", StringComparison.OrdinalIgnoreCase);   // 11/12: điểm danh hôm nay (ceo / uỷ quyền) — SP riêng, 3 tham số   // 11/12: thiếu chấm công dự án → trừ điểm quản lý — SP riêng, 3 tham số
                var laBgt = lenh.StartsWith("bgt-", StringComparison.OrdinalIgnoreCase);
                var laAi = lenh.StartsWith("ai-", StringComparison.OrdinalIgnoreCase);
                var laTtn = lenh.StartsWith("ttn-", StringComparison.OrdinalIgnoreCase);   // 14/12 tóm tắt từng người — SP riêng, 3 tham số, SP tự kiểm phạm vi   // 14/12 Claude hỗ trợ công việc → dbo.sp_AI_CongViec (3 tham số, SP tự kiểm phạm vi)
                var laTtt = lenh.StartsWith("ttt-", StringComparison.OrdinalIgnoreCase);
                var laDbcv = lenh.StartsWith("dbcv-", StringComparison.OrdinalIgnoreCase);   // 15/12 dự báo khối lượng + rủi ro trễ hạn, SP tự kiểm quyền + phạm vi   // 13/12 QLCV P2-B — tóm tắt tuần + dự báo trễ hạn, SP tự kiểm phạm vi
                var laDtk = lenh.StartsWith("dtk-", StringComparison.OrdinalIgnoreCase);   // 13/12 Đợt E — mẫu ngành + khởi tạo, SP tự kiểm quyền
                var laDtd = lenh.StartsWith("dtd-", StringComparison.OrdinalIgnoreCase);   // 13/12 Đợt D — dự án tiềm năng + sản phẩm, SP tự kiểm quyền
                var laPbt = lenh.StartsWith("pbt-", StringComparison.OrdinalIgnoreCase);   // 13/12 Đối tượng chi phí Đợt C — phân bổ cuối tháng, SP tự kiểm quyền (Định mức chi phí / Đối tượng chi phí)
                var laDtc = lenh.StartsWith("dtc-", StringComparison.OrdinalIgnoreCase);   // 13/12 Đối tượng chi phí Đợt A — SP riêng, 3 tham số, SP tự kiểm quyền (chức năng duan_doituongchiphicontroller / định mức chi phí / người khai / quản lý trực tiếp)
                var laTn = lenh.StartsWith("tn-", StringComparison.OrdinalIgnoreCase);   // 13/12 P1-A: nộp tuần · duyệt tuần — SP riêng, 3 tham số, SP tự kiểm quyền duyệt từng dòng   // 12/12: bảng giờ công tuần — SP riêng, 3 tham số
                var laRsq = lenh.StartsWith("rsq-", StringComparison.OrdinalIgnoreCase);
                var laVdq = lenh.StartsWith("vdq-", StringComparison.OrdinalIgnoreCase);   // 12/12 P2: vòng đời quyền — SP riêng, 3 tham số, SP tự kiểm quản trị
                var laNl = lenh.StartsWith("nl-", StringComparison.OrdinalIgnoreCase);   // 12/12 Đợt 3: gợi ý / ngoại lệ giờ công — SP riêng, 3 tham số, SP tự kiểm ai làm gì   // 12/12: rà soát quyền theo quý — SP riêng, 3 tham số, SP tự kiểm ai làm gì
                var laGn = lenh.StartsWith("gn-", StringComparison.OrdinalIgnoreCase);   // 14/12 Workforce Đợt H — SP riêng, 3 tham số, SP tự kiểm quyền
                var laLienHe = laGn || laAi || laTtn || laTtt || laDbcv || laDtk || laDtd || laPbt || laDtc || laTn || laVdq || laNl || laRsq || laBgt || laCuaToi || laCtyTd || laBcXn || laTcda || laDdhn || lenh.StartsWith("lh-", StringComparison.OrdinalIgnoreCase);
                using var cmd = new SqlCommand((string.Equals(lenh, "dact-tomtat", StringComparison.OrdinalIgnoreCase) || string.Equals(lenh, "dact-chuoi", StringComparison.OrdinalIgnoreCase)) ? "dbo.sp_CL_DUAN_TomTat" : laGn ? "dbo.sp_HR_GhiNhan" : laNl ? "dbo.sp_CV_NgoaiLe" : laRsq ? "dbo.sp_HT_RaSoatQuyen" : laVdq ? "dbo.sp_HT_VongDoiQuyen" : laAi ? "dbo.sp_AI_CongViec" : laTtn ? "dbo.sp_CC_TomTatNguoi" : laTtt ? "dbo.sp_QCV_TomTatTuan" : laDbcv ? "dbo.sp_QCV_DuBao" : laDtk ? "dbo.sp_DUAN_DoiTuongCP_E" : laDtd ? "dbo.sp_DUAN_DoiTuongCP_D" : laPbt ? "dbo.sp_DUAN_PhanBoTT" : laDtc ? (lenh.Equals("dtc-toi", StringComparison.OrdinalIgnoreCase) || lenh.Equals("dtc-viec", StringComparison.OrdinalIgnoreCase) ? "dbo.sp_DUAN_DoiTuongCP_CaNhan" : "dbo.sp_DUAN_DoiTuongCP") : laTn ? "dbo.sp_CV_TuanNop" : laBgt ? "dbo.sp_CV_BangGioTuan" : laDdhn ? "dbo.sp_CC_DiemDanh_HomNay" : laCtyTd ? "dbo.sp_CC_CongTy_TheoDoi" : laBcXn ? "dbo.sp_HR_CongThang_XacNhan" : laTcda ? "dbo.sp_CL_ThieuCCDuAn" : laCuaToi ? "dbo.sp_CL_DUAN_CuaToi" : laLienHe ? "dbo.sp_CL_NS_LienHe" : "dbo.sp_CL_CHAMNHANH", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                if (string.Equals(lenh, "ctytd-may-nhatky", StringComparison.OrdinalIgnoreCase)) cmd.CommandTimeout = 600;
                cmd.Parameters.AddWithValue("@iLenh", lenh);
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)nguoi ?? DBNull.Value;
                if (!laLienHe)
                {
                cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = (object?)(ip?.Length > 64 ? ip[..64] : ip) ?? DBNull.Value;
                cmd.Parameters.Add("@iThietBi", SqlDbType.NVarChar, 400).Value = (object?)(tb?.Length > 400 ? tb[..400] : tb) ?? DBNull.Value;
                }
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var kq = sb.Length == 0 ? "null" : sb.ToString();
                if (string.Equals(lenh, "ai-khoa-doc", StringComparison.OrdinalIgnoreCase)) kq = ThemDuPhong(kq);   // 14/12: trạng thái Claude → Google → hàm sẵn có
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi chamnhanh-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi chấm công nhanh: " + ex.Message));
            }
        }

        /* 14/12/2026: trạng thái dự phòng Claude → Google → hàm sẵn có, gắn vào kết quả ai-khoa-doc / ai-khoa-thu (chỉ quản trị gọi được — SP đã kiểm). */
        private string ThemDuPhong(string d)
        {
            try
            {
                var o = System.Text.Json.Nodes.JsonNode.Parse(d) as System.Text.Json.Nodes.JsonObject; if (o == null) return d;
                var sp = HttpContext.RequestServices;
                BE.Helper.AiKhoa.Lay(sp);
                var c = BE.Helper.AiKhoa.TranToken(sp); var g = BE.Helper.AiKhoa.TranGoogle(sp); var oa = BE.Helper.AiKhoa.TranNcc(sp, "openai");
                o["DuPhong"] = System.Text.Json.JsonSerializer.SerializeToNode(new
                {
                    ThuTu = BE.Helper.AiKhoa.ThuTu(sp),
                    Claude = new { CoKhoa = BE.Helper.AiKhoa.Lay(sp) != null, DangNgung = BE.Helper.AiKhoa.DangNgung, Dung = c.dung, Tran = c.tran, Het = c.het },
                    Google = new { CoKhoa = BE.Helper.AiGoogle.Khoa != null, MoHinh = BE.Helper.AiGoogle.MoHinh, DangNgung = BE.Helper.AiGoogle.DangNgung, Dung = g.dung, Tran = g.tran, Bat = g.bat },
                    OpenAI = new { CoKhoa = BE.Helper.AiOpenAi.Khoa != null, MoHinh = BE.Helper.AiOpenAi.MoHinh, DangNgung = BE.Helper.AiOpenAi.DangNgung, Dung = oa.dung, Tran = oa.tran, Bat = oa.bat },
                });
                return o.ToJsonString();
            }
            catch { return d; }
        }

        /* 14/12/2026: «Thử khoá» Claude — SP kiểm quyền quản trị (ai-khoa-doc), rồi gọi Claude MỘT câu rất ngắn (≈ 20 token), ghi kết quả, trả trạng thái (không có khoá). */
        private IActionResult KiemTraKhoaAi(string json, string? nguoi)
        {
            string Goi(string l, string j)
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_AI_CongViec", cn) { CommandType = CommandType.StoredProcedure };
                cmd.Parameters.AddWithValue("@iLenh", l);
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = j;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 256).Value = (object?)nguoi ?? DBNull.Value;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                return sb.ToString();
            }
            try
            {
                Goi("ai-khoa-doc", json);   // chỉ quản trị — SP báo lỗi nếu không phải
                BE.Helper.AiKhoa.XoaNho();
                var client = BE.Helper.AiKhoa.Client(HttpContext.RequestServices, boQuaHet: true);   // «Thử kết nối»: XoaNho đã bỏ tạm ngưng; thử thật kể cả khi chạm trần
                string kq;
                if (client == null) kq = "Chưa có khoá hoặc Claude đang tắt.";
                else
                {
                    try
                    {
                        var r = client.Messages.Create(new Anthropic.Models.Messages.MessageCreateParams
                        {
                            Model = BE.Helper.AiKhoa.MoHinhMacDinh(), MaxTokens = 16,
                            OutputConfig = new Anthropic.Models.Messages.OutputConfig { Effort = Anthropic.Models.Messages.Effort.Low },
                            Messages = [new Anthropic.Models.Messages.UserMessageParam { Content = "Chỉ trả lời: OK" }],
                        }).GetAwaiter().GetResult();
                        kq = "Kết nối được (" + r.Model + ", " + (r.Usage.InputTokens + r.Usage.OutputTokens) + " token).";
                    }
                    catch (Anthropic.Exceptions.AnthropicApiException ex) { kq = "Claude từ chối: " + (ex.Message.Length > 200 ? ex.Message[..200] : ex.Message); }
                    catch (Exception ex) { kq = "Không kết nối được: " + (ex.Message.Length > 200 ? ex.Message[..200] : ex.Message); }
                }
                var kqClaude = kq;   // lưu vào dòng Claude; Google / ChatGPT lưu dòng riêng
                // 14/12: thử luôn tầng Google (nếu máy chủ có SB_GEMINI_KEY) — XoaNho đã bỏ tạm ngưng Claude, ở đây bỏ tạm ngưng Google
                if (BE.Helper.AiGoogle.Khoa != null)
                {
                    BE.Helper.AiGoogle.BoNgung();
                    var g = BE.Helper.AiGoogle.Hoi("Trả JSON {\"ok\":1}", "thử", 16, HttpContext.RequestAborted).GetAwaiter().GetResult();
                    var kqg = g.text != null ? "Kết nối được (" + BE.Helper.AiGoogle.MoHinh + ")." : g.loi ?? "Lỗi";
                    Goi("ai-khoa-kq", System.Text.Json.JsonSerializer.Serialize(new { Ncc = "google", Kq = kqg }));
                    kq += " · Google: " + kqg;
                }
                if (BE.Helper.AiOpenAi.Khoa != null)
                {
                    BE.Helper.AiOpenAi.BoNgung();
                    var oa = BE.Helper.AiOpenAi.Hoi("Trả JSON {\"ok\":1}", "thử", 16, HttpContext.RequestAborted).GetAwaiter().GetResult();
                    var kqo = oa.text != null ? "Kết nối được (" + BE.Helper.AiOpenAi.MoHinh + ")." : oa.loi ?? "Lỗi";
                    Goi("ai-khoa-kq", System.Text.Json.JsonSerializer.Serialize(new { Ncc = "openai", Kq = kqo }));
                    kq += " · ChatGPT: " + kqo;
                }
                var d = Goi("ai-khoa-kq", System.Text.Json.JsonSerializer.Serialize(new { Kq = kqClaude.Length > 290 ? kqClaude[..290] : kqClaude }));
                if (kq != kqClaude) { var o2 = System.Text.Json.Nodes.JsonNode.Parse(d) as System.Text.Json.Nodes.JsonObject; if (o2 != null) { o2["ThuTatCa"] = "Claude: " + kq; d = o2.ToJsonString(); } }
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(ThemDuPhong(d))));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
        }

        /* 10/12/2026 (chấm công công ty Đợt 4 — «có chức năng nào gọi dữ liệu từ máy chấm công thì đồng bộ luôn, tránh chấm thiếu»):
           máy chấm công tự đẩy từng lượt vào api/LienThongMayChamCong/check-in(-get); mỗi lượt BE ghi một tệp nhật ký
           wwwroot/Files/Temp/Log/MayChamCong/Log_yyyy-MM-dd_HH-mm-ss.txt có dòng «Request: {MaNhanVien, ThoiGianChamCong, SerialMayChamCong…}».
           Đọc các tệp trong khoảng ngày (mặc định 35 ngày, tối đa 400) → Luot cho dbo.sp_CC_CongTy_TheoDoi 'ctytd-may-nhatky' ghi lại lượt còn thiếu
           (SP kiểm quyền; lượt trùng tự bỏ). Thời gian chấm trống → lấy giờ tạo tệp (như BE lúc nhận). */
        private string DocNhatKyMayChamCong(string json)
        {
            DateTime den = DateTime.Today, tu = den.AddDays(-35);
            try
            {
                using var d = System.Text.Json.JsonDocument.Parse(json);
                if (d.RootElement.TryGetProperty("TuNgay", out var a) && a.ValueKind == System.Text.Json.JsonValueKind.String && DateTime.TryParse(a.GetString(), out var x)) tu = x.Date;
                if (d.RootElement.TryGetProperty("DenNgay", out var b) && b.ValueKind == System.Text.Json.JsonValueKind.String && DateTime.TryParse(b.GetString(), out var y)) den = y.Date;
            }
            catch { }
            if (den > DateTime.Today) den = DateTime.Today;
            if (tu > den) tu = den;
            if ((den - tu).TotalDays > 400) tu = den.AddDays(-400);
            var env = HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>();
            var thuMuc = Path.Combine(env.ContentRootPath, "wwwroot", "Files", "Temp", "Log", "MayChamCong");
            var luot = new List<object>(); int soTep = 0;
            var coThuMuc = Directory.Exists(thuMuc);
            var thuMucMoi = REPONSITORY.HETHONG.MayChamCongNhan.ThuMuc(env.ContentRootPath);   // 15/12/2026: nhật ký mới, một tệp mỗi ngày, ngoài wwwroot
            var cacTep = (coThuMuc ? Directory.EnumerateFiles(thuMuc, "Log_*.txt") : Enumerable.Empty<string>()).Concat(Directory.Exists(thuMucMoi) ? Directory.EnumerateFiles(thuMucMoi, "Log_*.txt") : Enumerable.Empty<string>());
            coThuMuc = coThuMuc || Directory.Exists(thuMucMoi);
            if (coThuMuc)
                foreach (var f in cacTep)
                {
                    var ten = Path.GetFileNameWithoutExtension(f);
                    if (ten.Length < 23 || !DateTime.TryParseExact(ten.Substring(4, 19), "yyyy-MM-dd_HH-mm-ss", System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var tgTep)) continue;
                    if (tgTep.Date < tu || tgTep.Date > den) continue;
                    soTep++;
                    try
                    {
                        foreach (var dong in System.IO.File.ReadLines(f))
                        {
                            if (!dong.StartsWith("Request: ", StringComparison.Ordinal)) continue;
                            try
                            {
                                using var r = System.Text.Json.JsonDocument.Parse(dong.Substring(9));
                                var e = r.RootElement;
                                string? Doc(string k) => e.TryGetProperty(k, out var v) ? (v.ValueKind == System.Text.Json.JsonValueKind.String ? v.GetString() : v.ValueKind == System.Text.Json.JsonValueKind.Number ? v.GetRawText() : null) : null;
                                var ma = Doc("MaNhanVien")?.Trim();
                                var tg = Doc("ThoiGianChamCong")?.Trim();
                                if (string.IsNullOrEmpty(tg) || tg.Length != 14) tg = tgTep.ToString("yyyyMMddHHmmss");
                                if (!string.IsNullOrEmpty(ma)) luot.Add(new { Ma = ma, Tg = tg, Serial = Doc("SerialMayChamCong") });
                            }
                            catch { }
                        }
                    }
                    catch (IOException) { }
                }
            return System.Text.Json.JsonSerializer.Serialize(new { TuNgay = tu.ToString("yyyy-MM-dd"), DenNgay = den.ToString("yyyy-MM-dd"), SoTep = soTep, CoThuMuc = coThuMuc, Luot = luot });
        }

        [HttpPost, Route("chamnhanh-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChamNhanh(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_chamNhanhLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            return ChamNhanhSp(lenh.ToLowerInvariant(), r, nguoi);
        }

        // Trang công khai quét QR (thẻ cá nhân / điểm chấm công dự án) — không cần tài khoản; đang đăng nhập thì ghi kèm tên tài khoản vào nhật ký
        [HttpPost, Route("chamnhanhcong-{lenh}")]
        [AllowAnonymous]
        [RequestSizeLimit(8 * 1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChamNhanhCong(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            var laQl = lenh != null && lenh.StartsWith("ql-", StringComparison.OrdinalIgnoreCase) && _chamNhanhQl.Contains(lenh[3..]);
            if (string.IsNullOrWhiteSpace(lenh) || (!laQl && !_chamNhanhCong.Contains(lenh)))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return ChamNhanhSp(lenh!.ToLowerInvariant(), r, laQl ? null : (User?.Identity?.IsAuthenticated == true ? User.Identity.Name : null));
        }
    }
}

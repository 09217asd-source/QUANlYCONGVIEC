using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 04/12/2026 — CHẤM CÔNG NHANH cho nhân sự thời vụ dự án số hoá – chỉnh lý (ghi vào «Dữ liệu chấm công lao động»). Không thêm controller / màn hình:
    //  - POST /ChamCongNhanVien/ChamNhanhApi/{lệnh}: popup chấm HỘ + phát / in / thu hồi thẻ QR (wwwroot/js/sb-chamnhanh.js) — cần đăng nhập;
    //    quyền theo dự án do BE + SQL xét (ceo, quyền cập nhật Chấm công lao động, quản lý / chỉ huy dự án).
    //  - GET /ChamCongNhanVien/Qr?t={token}: trang CÔNG KHAI siêu nhẹ mở khi quét thẻ QR — không cần tài khoản ([AllowAnonymous] có sẵn của ASP.NET Core);
    //    đang đăng nhập thì ghi kèm tài khoản. POST /ChamCongNhanVien/QrApi/{xem|cham}: chỉ chuyển token + GPS, kiểm chặt ở SQL.
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _chamNhanhLenh = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "cham", "vitri", "the-ds", "the-cap", "the-thuhoi", "the-han", "log", "the-ma",   // 06/12: the-han = gia hạn / lịch sử thời hạn QR · 07/12: the-ma = thẻ QR riêng theo danh sách người (chỉ đọc, SBChamNhanh.qrNguoi)
            "toi", "toi-cham", "toi-khai", "toi-dx", "toi-dx-ds", "toi-dx-huy", "dx-ds", "dx-duyet", "dx-tuchoi", "diem-the", "dd-ds", "dd-luu", "dd-anh", "tk-ds", "tk-ct", "tk-duyet", "tk-tuchoi", "dk-ds", "dk-anh", "dk-ma", "tq", "ma-ds", "anh-ngay", "anh-log", "anh-bat", "hau-kiem", "dk-duyet", "dk-tuchoi", "dk-dinhchi", "dk-mo", "ph-ds", "ph-gui", "vitri-ds", "vitri-them", "vitri-xoa", "tb-go",   // 08/12: đình chỉ/mở lại · phản hồi 2 chiều (quản lý) · nhiều điểm thi công
            "pq-ds", "pq-tim", "pq-cap", "pq-thuhoi", "chot-ds", "chot-duyet", "chot-huy", "theo-doi", "cty-duan", "cty-cham", "hn-tongquan", "hn-nhac", "hn-bosung", "hn-bosung-duyet", "ct-thang", "ct-bosung", "ct-bosung-huy", "bc-thang", "bc-sua", "bc-chot", "bc-mokhoa", "bc-chiphi",
            "vh-cauhinh", "vh-cpc-ds", "vh-cpc-luu", "vh-cpc-xoa", "vh-cpc-chep", "vh-dt-ds", "vh-dt-luu", "vh-ls", "vh-phuchoi",
            "vh-lailo", "vh-xuhuong", "vh-baocao-cauhinh", "vh-baocao-gui",
            "uq-ds", "uq-tim", "uq-cap", "uq-thuhoi",   // 06/12: uỷ quyền chấm công nhiều cấp (uq_chamcong_nhieucap_06-12.sql)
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
            "dact-ds", "dact-nld", "dact-sl", "dact-ms", "dact-vitri", "dact-quyen", "dact-tdhd", "dact-bctd", "dact-themnld", "dact-gio", "dact-suagio", "dact-cn-ds", "dact-cn-luu", "dact-cn-nhom", "dact-cn-theonhom", "dact-tongquan", "dact-tomtat", "dact-chuoi" };   // 09/12: dact-tomtat = thẻ tóm tắt dự án → dbo.sp_CL_DUAN_TomTat (DOCUMENTS/DuAn/duan_tomtat_the_09-12.sql)   // 07/12: «Dự án của tôi» (sb-duan-cuatoi.js)
        // người quản lý KHÔNG tài khoản (CEO phân công, quét mã chung): kiểm tra điểm danh / khối lượng, không duyệt cuối — SQL kiểm theo mã + điện thoại đã khoá
        private static readonly HashSet<string> _chamNhanhQl = new(StringComparer.OrdinalIgnoreCase) { "duan", "tq", "dd-ds", "dd-luu", "dd-anh", "dx-ds", "dx-duyet", "dx-tuchoi", "ds", "cham", "tk-ds", "tk-ct", "tk-duyet", "dk-ds", "dk-anh", "anh-ngay", "anh-log", "anh-bat", "log", "chot-ds",
            "uq-ds", "uq-tim", "uq-cap", "uq-thuhoi" };   // 06/12: người quản lý / được uỷ quyền KHÔNG tài khoản uỷ quyền tiếp qua quét mã (1 người lao động của dự án)
        private static readonly HashSet<string> _chamNhanhCong = new(StringComparer.OrdinalIgnoreCase) { "xem", "cham", "khai", "dx", "dx-ds", "dx-huy", "diem-dx", "diem-dx-ds", "diem-dx-huy", "diem-xem", "diem-tim", "diem-kichhoat", "diem-dangky", "diem-sua", "diem-cham", "diem-khai", "ph-xem", "ph-noi" };   // 08/12: ph-xem/ph-noi = phản hồi 2 chiều phía người lao động

        /// <summary>IP thật của máy người dùng (sau proxy / IIS thì lấy địa chỉ đầu của X-Forwarded-For) + thiết bị</summary>
        private (string ip, string tb) ChamNhanhNguon()
        {
            var ip = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "";
            var xff = Request.Headers["X-Forwarded-For"].ToString();
            if (!string.IsNullOrWhiteSpace(xff)) ip = xff.Split(',')[0].Trim() + (ip.Length > 0 && !xff.Contains(ip) ? " via " + ip : "");
            var tb = Request.Headers.UserAgent.ToString();
            return (ip.Length > 64 ? ip[..64] : ip, tb.Length > 400 ? tb[..400] : tb);
        }

        // đọc bằng System.Text.Json.Nodes (cùng bộ PostAsJsonAsync dùng khi gửi BE) để mảng NhanSuIds giữ nguyên; IP / thiết bị do máy chủ ghi đè
        private async Task<System.Text.Json.Nodes.JsonObject> ChamNhanhDocBody()
        {
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
            var (ip, tb) = ChamNhanhNguon();
            d["_ip"] = ip; d["_tb"] = tb;
            return d;
        }

        private IActionResult ChamNhanhTra(ResponseData r)
        {
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
        }

        [HttpPost]
        public async Task<IActionResult> ChamNhanhApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_chamNhanhLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/chamnhanh-" + id.ToLowerInvariant(), thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [AllowAnonymous]
        [HttpGet]
        public IActionResult Qr(string t, string d, int? toi, string x)
        {
            Response.Headers["Referrer-Policy"] = "no-referrer";
            Response.Headers["Cache-Control"] = "no-store";
            Response.Headers["X-Robots-Tag"] = "noindex, nofollow";
            ViewBag.Token = System.Text.RegularExpressions.Regex.IsMatch(t ?? "", "^[0-9a-fA-F]{40}$") ? t!.ToLowerInvariant() : "";
            ViewBag.Diem = System.Text.RegularExpressions.Regex.IsMatch(d ?? "", "^[0-9a-fA-F]{40}$") ? d!.ToLowerInvariant() : "";
            // «Chấm công của tôi» bằng tài khoản đăng nhập: cùng trang, dữ liệu theo hồ sơ gắn với tài khoản
            ViewBag.Toi = toi == 1 && User?.Identity?.IsAuthenticated == true;
            if (toi == 1 && !(bool)ViewBag.Toi) return Redirect("/Account?ReturnUrl=" + Uri.EscapeDataString("/ChamCongNhanVien/Qr?toi=1"));
            // mã xác nhận đăng ký: chỉ người quản lý đã đăng nhập mới mở được (quyền Duyệt do SQL kiểm)
            ViewBag.XacNhan = System.Text.RegularExpressions.Regex.IsMatch(x ?? "", "^[0-9a-fA-F]{40}$") ? x!.ToLowerInvariant() : "";
            if (((string)ViewBag.XacNhan).Length > 0 && User?.Identity?.IsAuthenticated != true)
                return Redirect("/Account?ReturnUrl=" + Uri.EscapeDataString("/ChamCongNhanVien/Qr?x=" + (string)ViewBag.XacNhan));
            return View("~/Views/ChamCongNhanVien/ChamNhanhQr.cshtml");
        }

        // Service Worker của trang chấm công: lưu sẵn trang + thư viện vẽ QR để MẤT SÓNG vẫn mở được (lượt chấm lưu tạm trên máy, tự gửi khi có mạng).
        // Đặt dưới /ChamCongNhanVien/ nên phạm vi mặc định là /ChamCongNhanVien/ (gồm trang Qr).
        [AllowAnonymous]
        [HttpGet]
        public IActionResult QrSw()
        {
            Response.Headers["Cache-Control"] = "no-cache";
            const string js = @"const CACHE = 'sbcc-v1';
self.addEventListener('install', e => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  const r = e.request; if (r.method !== 'GET') return;
  const u = new URL(r.url), p = u.pathname.toLowerCase();
  if (u.origin !== location.origin) return;
  if (!(p === '/chamcongnhanvien/qr' || p === '/chamcongchinhly/qr' || p.startsWith('/lib/jquery/') || p.startsWith('/lib/kendo/js/'))) return;
  e.respondWith(fetch(r).then(res => { if (res.ok) { const c = res.clone(); caches.open(CACHE).then(ca => ca.put(r, c)); } return res; })
    .catch(() => caches.match(r).then(m => m || caches.match(r, { ignoreSearch: true }))));
});";
            return Content(js, "application/javascript; charset=utf-8");
        }

        [AllowAnonymous]
        [HttpPost]
        [RequestSizeLimit(8 * 1024 * 1024)]
        public async Task<IActionResult> QrApi(string id)
        {
            try
            {
                var thamSo = await ChamNhanhDocBody();
                if (id != null && id.StartsWith("toi", StringComparison.OrdinalIgnoreCase))
                {   // chế độ tài khoản: toi | toi-cham | toi-khai
                    if (User?.Identity?.IsAuthenticated != true) throw new Exception("Phiên đăng nhập đã hết, vui lòng đăng nhập lại.");
                    if (id != "toi" && id != "toi-cham" && id != "toi-khai" && id != "toi-dx" && id != "toi-dx-ds" && id != "toi-dx-huy") throw new Exception("Chức năng không hợp lệ.");
                    return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/chamnhanh-" + id, thamSo));
                }
                var laQl = id != null && id.StartsWith("ql-", StringComparison.OrdinalIgnoreCase) && _chamNhanhQl.Contains(id[3..]);
                if (string.IsNullOrWhiteSpace(id) || (!laQl && !_chamNhanhCong.Contains(id))) throw new Exception("Chức năng không hợp lệ.");
                var lenh = "chamcongnhanvien/chamnhanhcong-" + (laQl || id!.StartsWith("diem-") ? id : "qr-" + id);
                if (laQl) { var rq = LoginAPI(lenh, thamSo); Response.Headers["Cache-Control"] = "no-store"; return ChamNhanhTra(rq); }   // quản lý không tài khoản: luôn theo mã + điện thoại
                var r = User?.Identity?.IsAuthenticated == true ? await PostAPIAsync(lenh, thamSo) : LoginAPI(lenh, thamSo);
                // phiên đăng nhập trên máy đã hết hạn (BE trả 401) thì chấm như người không đăng nhập — token thẻ / điện thoại vẫn là căn cứ
                if (!r.Status && (r.Message ?? "").Contains("Unauthorized")) r = LoginAPI(lenh, thamSo);
                Response.Headers["Cache-Control"] = "no-store";
                return ChamNhanhTra(r);
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}

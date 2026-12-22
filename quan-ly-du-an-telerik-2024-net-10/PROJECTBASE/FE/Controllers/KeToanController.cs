using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using Newtonsoft.Json;

namespace FE.Controllers
{
    // Phân hệ KẾ TOÁN (như MISA) — module ĐỘC LẬP (không nằm trong DashBoardTaiChinh).
    // Phase 1: tổng quan; Phase 2: hệ thống tài khoản + bút toán + sổ cái. Liên kết dữ liệu tài chính sẵn có + khóa DuAnId.
    public partial class KeToanController : BaseController<KeToanController>
    {
        // Tổng quan phân hệ kế toán (trung tâm, liên kết các chức năng tài chính sẵn có)
        // Tong quan tai chinh (view ke toan rieng, khac DashBoardTaiChinh lon)
        public IActionResult TongQuanTaiChinh()
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true;
            return View("~/Views/KeToan/TongQuanTaiChinh.cshtml", quyen);
        }

        public IActionResult Index()
        {
            // Phân quyền người dùng: GetPhanQuyen() nạp role/menu vào cache + trả quyền của controller KeToan.
            // Người KHÔNG có quyền xem -> model IsXem=false -> view hiện thông báo "chưa được cấp quyền" (không lỗi null).
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            return View("~/Views/KeToan/Index.cshtml", quyen);
        }

        // Hệ thống tài khoản (TT200 + TT133)
        public IActionResult HeThongTaiKhoan()
        {
            return View("~/Views/KeToan/HeThongTaiKhoan.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen { IsXem = true });
        }

        // Nhập bút toán + Nhật ký chung + Sổ cái
        public IActionResult ButToan()
        {
            return View("~/Views/KeToan/ButToan.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen { IsXem = true });
        }

        // Phase 4: TSCĐ/CCDC + khấu hao (đường thẳng, phân bổ dự án)
        public IActionResult TaiSanKhauHao()
        {
            return View("~/Views/KeToan/TaiSanKhauHao.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen { IsXem = true });
        }

        // Phase 4: Báo cáo tài chính (CĐKT/KQKD/LCTT) + giá thành theo dự án
        public IActionResult BaoCaoTaiChinh()
        {
            return View("~/Views/KeToan/BaoCaoTaiChinh.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen { IsXem = true });
        }

        // ===== VIEW NHÚNG RIÊNG cho module ở controller khác (thiết kế lại cho cửa sổ Kế toán; GIỮ NGUYÊN view gốc) =====
        private IActionResult EmbedLuoi(string tieuDe, string icon, string readUrl, string fullUrl, bool docGet = false)
        {
            ViewBag.TieuDe = tieuDe; ViewBag.Icon = icon; ViewBag.ReadUrl = readUrl; ViewBag.FullUrl = fullUrl; ViewBag.DocGet = docGet;
            // Màn gốc có đủ Thêm/Sửa/Xóa (xét quyền theo chức năng gốc; ceo toàn quyền) → mở thẳng màn gốc trong cửa sổ phân hệ
            // thay cho lưới chỉ-xem. Giữ query (sbembed=1). docGet = màn tra cứu chỉ đọc → vẫn dùng lưới.
            if (!docGet && !string.IsNullOrWhiteSpace(fullUrl) && Url.IsLocalUrl(fullUrl))
                return Redirect(fullUrl + (Request.QueryString.HasValue ? (fullUrl.Contains('?') ? "&" + Request.QueryString.Value!.TrimStart('?') : Request.QueryString.Value) : ""));
            return View("~/Views/KeToan/Embed/Luoi.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        // ===== MÀN CỦA CONTROLLER KHÁC ĐẶT TRONG PHÂN HỆ KẾ TOÁN: view riêng ở Views/KeToan/PhanHe (khung _Khung.cshtml nạp view gốc) =====
        // Dữ liệu dùng chung (endpoint của controller gốc); quyền xét theo phân hệ Kế toán: luôn chạy trong ngữ cảnh sbph=ketoan
        // (Common.ControllerXetQuyen + header X-SB-PH do _Layout gắn cho mọi AJAX) → phân quyền một lần cho cả phân hệ.
        private IActionResult ManPhanHe(string view)
        {
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "ketoan"));
            return View("~/Views/KeToan/PhanHe/" + view + ".cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        public IActionResult QuyTienMat() => ManPhanHe("QuyTienMat");
        public IActionResult ThuChi() => ManPhanHe("ThuChi");   // 04/12: Sổ thu chi — phiếu thu + phiếu chi một danh sách (mẫu QuanLyTamUng)
        public IActionResult MuaHang() { ViewBag.QuyenLuong = GetPhanQuyen("payrollcontroller"); return ManPhanHe("MuaHang"); }
        public IActionResult DeNghiThanhToan() { ViewBag.IsPartialView = false; return ManPhanHe("DeNghiThanhToan"); }
        public IActionResult TamUng() { ViewBag.IsPartialView = false; return ManPhanHe("TamUng"); }
        public IActionResult TaiSan() { ViewBag.Admin = FE.Helpers.Common.LaToanQuyen(GetUserName()); return ManPhanHe("TaiSan"); }
        public IActionResult BangLuong() => ManPhanHe("BangLuong");
        // 01/12/2026: Sổ lương — tất cả sheet của bảng lương (theo bộ mẫu Excel công ty) trong một màn, thanh sheet kiểu Excel
        public IActionResult SoLuong() => ManPhanHe("SoLuong");
        // 02/12/2026: người duyệt lương / mở khoá lương (quy trình duyệt) — dùng chung view Quản lý nhân sự
        public IActionResult NguoiDuyetLuong() => Redirect("/ThongTinNhanSu/Index?tab=nguoiduyet" + (Request.Query.ContainsKey("sbembed") ? "&sbembed=1" : ""));   // [02/12/2026] đã thành tab (chỉ ceo) trong Thông tin nhân sự
        public IActionResult PhieuLuong() => ManPhanHe("PhieuLuong");
        public IActionResult ThueTNCN() => ManPhanHe("ThueTNCN");
        public IActionResult KhenThuong() => ManPhanHe("KhenThuong");
        // tab = data-url của tab trong Payroll/Index: /Luong/LuongCoBan, /Luong/PCChiaMuc, /Luong/TangCaThang, /Luong/GioCong,
        // /Luong/BaoHiem, /Luong/TamUng, /LuongKhoan/Index (Payroll/Index đọc ?tab để mở thẳng)
        public IActionResult TienLuong(string tab) { ViewBag.KtTab = tab; return ManPhanHe("TienLuong"); }
        // Hóa đơn điện tử thuộc phân hệ Kế toán: màn đầy đủ (lập/sửa/xóa đầu ra · đầu vào · bảng kê thuế GTGT), xét quyền theo Kế toán.
        // tab: ra | vao | thue. Dữ liệu vẫn qua các proxy sẵn có của HoaDonDienTuController (HdList/HdSave/HdDelete/HdThueKe).
        public IActionResult HoaDonDienTu(string tab)
        {
            ViewBag.MoTab = tab;
            return View("~/Views/HoaDonDienTu/Index.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        public IActionResult HoaDon() => EmbedLuoi("Hóa đơn điện tử", "fa-file-invoice", "/HoaDonDienTu/HdList", "/HoaDonDienTu/Index", true);
        public IActionResult Luong() => EmbedLuoi("Lương & các khoản trích", "fa-coins", "", "/Luong/QuanLyLuong");
        public IActionResult TongQuanTC() => EmbedLuoi("Tổng quan tài chính", "fa-chart-line", "", "/DashBoardTaiChinh/Index");

        // ===== JSON proxy sang BE (demo: mock demo.py đọc/ghi KT_* trên DEV) =====
        [HttpGet]
        public IActionResult KtTaiKhoan(string cheDo)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_TAIKHOAN_LIST, new { cheDo });
                if (!response.Status) throw new Exception(response.Message);
                // Giữ nguyên cấu trúc JSON từ BE (serialize bằng Newtonsoft) để tránh JToken bị bộ serialize mặc định làm hỏng
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        [HttpGet]
        public IActionResult KtButToanList(string cheDo, DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_BUTTOAN_LIST, new { cheDo, tuNgay, denNgay });
                if (!response.Status) throw new Exception(response.Message);
                // Giữ nguyên cấu trúc JSON từ BE (serialize bằng Newtonsoft) để tránh JToken bị bộ serialize mặc định làm hỏng
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // Nhận JSON qua field form 'payload' (binding form ổn định hơn [FromBody] JObject) rồi parse bằng Newtonsoft
        [HttpPost]
        public IActionResult KtButToanSave(string payload)
        {
            try
            {
                // PostAPI gửi bằng PostAsJsonAsync (System.Text.Json) → KHÔNG hiểu JObject Newtonsoft (rơi trường, cả mảng ChiTiet).
                // Dùng Dictionary<string,object> (giá trị JsonElement) để STJ serialize đúng.
                var data = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, object>>(string.IsNullOrWhiteSpace(payload) ? "{}" : payload);
                ResponseData response = this.PostAPI(URL_API.KT_BUTTOAN_SAVE, data);
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        [HttpPost]
        public IActionResult KtButToanDelete(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_BUTTOAN_DELETE, new { id });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "" });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [HttpGet]
        public IActionResult KtSoCai(string cheDo, string taiKhoan, DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_SOCAI, new { cheDo, taiKhoan, tuNgay, denNgay });
                if (!response.Status) throw new Exception(response.Message);
                // Giữ nguyên cấu trúc JSON từ BE (serialize bằng Newtonsoft) để tránh JToken bị bộ serialize mặc định làm hỏng
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // ===== Phase 4: TSCĐ/CCDC + khấu hao =====
        [HttpGet]
        public IActionResult KtTscdList(string loai)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_TSCD_LIST, new { loai });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // Nhận JSON qua field form 'payload' (STJ serialize Dictionary đúng, tránh [FromBody] JObject rơi trường)
        [HttpPost]
        public IActionResult KtTscdSave(string payload)
        {
            try
            {
                var data = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, object>>(string.IsNullOrWhiteSpace(payload) ? "{}" : payload);
                ResponseData response = this.PostAPI(URL_API.KT_TSCD_SAVE, data);
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // Phase 4: Đồng bộ TSCĐ/CCDC từ phân hệ Quản lý tài sản sẵn có (bảng TAISAN) -> KT_TSCD (khoá TaiSanGocId)
        [HttpPost]
        public IActionResult KtTscdSync(string cheDo)
        {
            try
            {
                if (!GetPhanQuyen().IsThem) throw new Exception("Bạn không có quyền đồng bộ.");
                ResponseData response = this.PostAPI(URL_API.KT_TSCD_SYNC, new { cheDo });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        [HttpPost]
        public IActionResult KtTscdDelete(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_TSCD_DELETE, new { id });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "" });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // ===== Phase 4: Giá thành theo dự án (tổng hợp chi phí 621/622/623/627/154/632 theo DuAnId) =====
        [HttpGet]
        public IActionResult KtGiaThanh(string cheDo, DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_GIATHANH, new { cheDo, tuNgay, denNgay });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // ===== Phase 4: Báo cáo tài chính — loai = CDKT | KQKD | LCTT =====
        [HttpGet]
        public IActionResult KtBaoCao(string loai, string cheDo, DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_BCTC, new { loai, cheDo, tuNgay, denNgay });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // ===== Phase 4: Sinh bút toán khấu hao kỳ (Nợ 627/641/642 / Có 214) cho 1 tháng =====
        [HttpPost]
        public IActionResult KtKhauHaoGhiSo(int thang, int nam, string cheDo)
        {
            try
            {
                if (!GetPhanQuyen().IsThem) throw new Exception("Bạn không có quyền ghi sổ.");
                ResponseData response = this.PostAPI(URL_API.KT_KHAUHAO_GHISO, new { thang, nam, cheDo });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // ===== Phase 15: Danh mục nhóm doanh thu (TK 511x theo chế độ + thuế GTGT gợi ý / KCT) — dùng màn danh mục gọn chung =====
        public IActionResult NhomDoanhThu() => View("~/Views/KeToan/NhomDoanhThu.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        private IActionResult NdtProxy(string url, object p)
        {
            try
            {
                ResponseData r = this.PostAPI(url, p);
                if (!r.Status) return Json(new { IsSuccess = false, Message = r.Message });
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Data = r.Data == null ? null : Newtonsoft.Json.Linq.JToken.Parse(r.Data.ToString()!) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpGet] public IActionResult NhomDtDanhSach() => NdtProxy(URL_API.KT_NHOMDT_LIST, new { });
        [HttpPost]
        public IActionResult NhomDtLuu()
        {
            var q = GetPhanQuyen(); if (q == null || !(q.IsThem || q.IsCapNhat)) return Json(new { IsSuccess = false, Message = "Bạn không có quyền sửa danh mục." });
            var f = Request.Form;
            decimal? ts = decimal.TryParse(f["ThueSuatMacDinh"], System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var t) ? t : null;
            return NdtProxy(URL_API.KT_NHOMDT_LUU, new
            {
                Id = Guid.TryParse(f["Id"], out var id) ? id : Guid.Empty, Ma = (string?)f["Ma"], Ten = (string?)f["Ten"], TaiKhoanTT200 = (string?)f["TaiKhoanTT200"], TaiKhoanTT133 = (string?)f["TaiKhoanTT133"],
                ThueSuatMacDinh = ts, KhongChiuThue = f["KhongChiuThue"] == "true", MoTa = (string?)f["MoTa"], ThuTu = int.TryParse(f["ThuTu"], out var tt) ? tt : 100, IsActived = f["IsActived"] == "true"
            });
        }
        [HttpPost]
        public IActionResult NhomDtXoa(Guid id)
        {
            var q = GetPhanQuyen(); if (q == null || !q.IsXoa) return Json(new { IsSuccess = false, Message = "Bạn không có quyền xóa." });
            return NdtProxy(URL_API.KT_NHOMDT_XOA, new { Id = id });
        }

        // ===== Phase 17: Đối soát sao kê ngân hàng → phiếu thu nháp (khớp nội dung VietQR / số tiền) =====
        public IActionResult DoiSoatNganHang() => View("~/Views/KeToan/DoiSoatNganHang.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        [HttpGet] public IActionResult DsTaiKhoanNhan() => NdtProxy(URL_API.TT_TAIKHOAN_NHAN, new { });
        [HttpPost]
        public async System.Threading.Tasks.Task<IActionResult> DsApi(string id)
        {
            try
            {
                var ghi = string.Equals(id, "ghi", StringComparison.OrdinalIgnoreCase);
                if (!ghi && !string.Equals(id, "goi-y", StringComparison.OrdinalIgnoreCase)) throw new Exception("Chức năng không hợp lệ.");
                if (ghi) { var q = GetPhanQuyen(); if (q == null || !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền tạo phiếu thu từ sao kê."); }
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                // PostAPI gửi bằng System.Text.Json → chuyển nguyên JsonElement (JObject của Newtonsoft sẽ bị tuần tự hóa sai)
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                return NdtProxy(ghi ? URL_API.DS_GHI : URL_API.DS_GOIY, thamSo);
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // ===== Phase 14: Kế toán quản trị — doanh thu / chi phí theo khách hàng, theo nhóm doanh thu =====
        public IActionResult QuanTri() => View("~/Views/KeToan/QuanTri.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        [HttpGet]
        public IActionResult KtQuanTri(string loai, string cheDo, DateTime? tuNgay, DateTime? denNgay)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.KT_QUANTRI, new { loai, cheDo, tuNgay, denNgay });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // ===== Phase 4: Kết chuyển cuối kỳ (5/7 & 6/8 -> 911 -> 421) đến hết denNgay =====
        [HttpPost]
        public IActionResult KtKetChuyen(DateTime denNgay, string cheDo)
        {
            try
            {
                if (!GetPhanQuyen().IsThem) throw new Exception("Bạn không có quyền kết chuyển.");
                ResponseData response = this.PostAPI(URL_API.KT_KETCHUYEN, new { denNgay, cheDo });
                if (!response.Status) throw new Exception(response.Message);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }
    }
}

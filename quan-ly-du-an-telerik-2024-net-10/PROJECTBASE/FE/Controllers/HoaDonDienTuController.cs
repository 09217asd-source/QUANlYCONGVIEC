using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using Newtonsoft.Json;

namespace FE.Controllers
{
    // Phân hệ HÓA ĐƠN ĐIỆN TỬ (NĐ123/2020 + TT78/2021) — module ĐỘC LẬP.
    // Phase 3: hóa đơn đầu ra/vào (KT_HOADON) + bảng kê thuế GTGT; liên kết DuAnId, phiếu thu/chi.
    public class HoaDonDienTuController : BaseController<HoaDonDienTuController>
    {
        public IActionResult Index()
        {
            return View("~/Views/HoaDonDienTu/Index.cshtml", GetPhanQuyen());
        }

        // Trả nguyên JSON từ BE (serialize Newtonsoft) để không bị bộ serialize mặc định làm hỏng JToken
        private IActionResult Pass(ResponseData response)
        {
            if (!response.Status) throw new Exception(response.Message);
            return Content(JsonConvert.SerializeObject(new { IsSuccess = true, Message = "", Data = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString()) }), "application/json; charset=utf-8");
        }

        [HttpGet]
        public IActionResult HdList(string loai, DateTime? tuNgay, DateTime? denNgay)
        {
            try { return Pass(this.PostAPI(URL_API.HD_LIST, new { loai, tuNgay, denNgay })); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // Nhận JSON qua field form 'payload' (binding form ổn định hơn [FromBody] JObject) rồi parse bằng Newtonsoft
        [HttpPost]
        public IActionResult HdSave(string payload)
        {
            try
            {
                // PostAPI gửi bằng PostAsJsonAsync (System.Text.Json) → KHÔNG hiểu JObject của Newtonsoft (rơi trường).
                // Dùng Dictionary<string,object> (giá trị là JsonElement) để STJ serialize đúng.
                var data = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, object>>(string.IsNullOrWhiteSpace(payload) ? "{}" : payload);
                return Pass(this.PostAPI(URL_API.HD_SAVE, data));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        [HttpPost]
        public IActionResult HdDelete(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HD_DELETE, new { id });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "" });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // Bảng kê thuế GTGT (nguồn mẫu 01/GTGT)
        [HttpGet]
        public IActionResult HdThueKe(DateTime? tuNgay, DateTime? denNgay)
        {
            try { return Pass(this.PostAPI(URL_API.HD_THUEKE, new { tuNgay, denNgay })); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // Phase 21: danh mục khách hàng dùng chung + dự án (ô chọn khách tự điền MST; chọn dự án tự điền khách)
        [HttpGet]
        public IActionResult HdKhachHang()
        {
            try { return Pass(this.PostAPI(URL_API.HD_KHACHHANG, new { })); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // VietQR: tài khoản nhận tiền (Danh mục › Tài khoản chuyển) — mã QR tạo tại trình duyệt (sb-vietqr.js)
        [HttpGet]
        public IActionResult HdTaiKhoanNhan()
        {
            try { return Pass(this.PostAPI(URL_API.TT_TAIKHOAN_NHAN, new { })); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        // Phase 14: ghi sổ kế toán các hóa đơn đã lập trong kỳ (Nợ 131/Có 5111|5113 + 33311; Nợ 642|6422 + 1331/Có 331)
        [HttpPost]
        public IActionResult HdGhiSo(DateTime? tuNgay, DateTime? denNgay, string? cheDo, string? ids = null)
        {
            try
            {
                var q = GetPhanQuyen();
                if (q == null || !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền ghi sổ.");
                return Pass(this.PostAPI(URL_API.KT_GHISO_HOADON, new { tuNgay, denNgay, cheDo = string.IsNullOrWhiteSpace(cheDo) ? "TT200" : cheDo, Ids = ids }));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }
    }
}

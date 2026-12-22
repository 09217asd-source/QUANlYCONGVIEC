using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;

namespace FE.Controllers
{
    // Phân hệ LƯƠNG — module ĐỘC LẬP, gom các chức năng tiền lương sẵn có vào 1 cửa sổ tiện dụng (giống phân hệ Kế toán).
    // KHÔNG đụng các controller/view gốc (BangLuong, PhieuInLuong, BacLuong, NgachLuong, HeSoLuong, MucLuongCoSo,
    // LuongKhoan, QuaTrinhLuong, BangLuongChinhLy...): chỉ NHÚNG/mở lại chúng. View nhúng dùng chung ~/Views/KeToan/Embed/Luoi.cshtml.
    public partial class LuongController : BaseController<LuongController>
    {
        // Tổng quan phân hệ lương (hub). Module mới chưa chắc có bản ghi phân quyền -> mặc định cho XEM để hub không chết.
        public IActionResult Index()
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true; // vo phan he luon mo; du lieu that do endpoint goc gac quyen
            return View("~/Views/Luong/Index.cshtml", quyen);
        }

        // ===== VIEW NHÚNG (thiết kế lại cho cửa sổ Lương; GIỮ NGUYÊN view gốc) =====
        private IActionResult EmbedLuoi(string tieuDe, string icon, string readUrl, string fullUrl, bool docGet = false)
        {
            ViewBag.TieuDe = tieuDe; ViewBag.Icon = icon; ViewBag.ReadUrl = readUrl; ViewBag.FullUrl = fullUrl; ViewBag.DocGet = docGet;
            // Màn gốc có đủ Thêm/Sửa/Xóa (xét quyền theo chức năng gốc; ceo toàn quyền) → mở thẳng màn gốc trong cửa sổ phân hệ
            // thay cho lưới chỉ-xem. Giữ query (sbembed=1). docGet = màn tra cứu chỉ đọc → vẫn dùng lưới.
            if (!docGet && !string.IsNullOrWhiteSpace(fullUrl) && Url.IsLocalUrl(fullUrl))
                return Redirect(fullUrl + (Request.QueryString.HasValue ? (fullUrl.Contains('?') ? "&" + Request.QueryString.Value!.TrimStart('?') : Request.QueryString.Value) : ""));
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true; // vo phan he luon mo; du lieu that do endpoint goc gac quyen
            return View("~/Views/KeToan/Embed/Luoi.cshtml", quyen);
        }

        // --- Tính lương ---
        public IActionResult BangLuongThang() => EmbedLuoi("Bảng thanh toán tiền lương", "fa-file-invoice-dollar", "", "/BangLuong/Index");
        public IActionResult BangLuongTongHop() => EmbedLuoi("Tổng hợp thanh toán lương", "fa-table", "", "/BangLuongTongHop/Index");
        public IActionResult BangLuongChinhLy()
        {
            // Man dieu chinh truc tiep (sua tren luoi + theo doi + phuc hoi) -> dung view day du, khong nhung Luoi read-only
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true;
            return View("~/Views/NhanSuDuAn/BangLuong/Index.cshtml", quyen);
        }
        // 04/12/2026: /LuongKhoan/Index là PartialView (không layout) → chuyển hướng sang đó làm màn trong phân hệ mất CSS/jQuery. Bọc layout như các tab Payroll.
        public IActionResult LuongKhoan() { ViewBag.CcTnTab = "tiencong"; return WrapTab("~/Views/QuanLyNhanSu/LuongKhoan/Index.cshtml"); }   // 11/12: tab «Tiền công» của Chấm công – Thu nhập
        public IActionResult PhieuLuong() => EmbedLuoi("Phiếu lương", "fa-receipt", "", "/PhieuInLuong/Index");
        // 02/12/2026: SỔ LƯƠNG (bảng tính lương tháng — mọi sheet, trình/duyệt, chứng từ, xuất Excel theo mẫu) dùng chung view với phân hệ Kế toán, mở trong phân hệ Lương (sbph=luong)
        public IActionResult SoLuong()
        {
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "luong"));
            ViewBag.CcTnTab = "tienluong";   // 11/12: tab «Tiền lương» của Chấm công – Thu nhập (chỉ khi mở trong phân hệ Lương)
            return View("~/Views/KeToan/PhanHe/SoLuong.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        // 02/12/2026: người duyệt lương (quy trình trình / duyệt / mở khoá) — view chung Quản lý nhân sự
        public IActionResult NguoiDuyetLuong() => Redirect("/ThongTinNhanSu/Index?tab=nguoiduyet" + (Request.Query.ContainsKey("sbembed") ? "&sbembed=1" : ""));   // [02/12/2026] đã thành tab (chỉ ceo) trong Thông tin nhân sự

        // --- Thang bảng lương · Cấu hình ---
        // 04/12/2026: 3 danh mục cũ Ngạch / Bậc / Hệ số lương ĐÃ ẨN (không còn dùng để tính lương) → chuyển về «Thang bảng lương cá nhân».
        // Controller / view gốc /NgachLuong, /BacLuong, /HeSoLuong giữ nguyên (dữ liệu cũ vẫn còn), chỉ bỏ lối vào trong phân hệ.
        public IActionResult NgachLuong() => Redirect("/Luong/ThangLuongCaNhan" + Request.QueryString.Value);
        public IActionResult BacLuong() => Redirect("/Luong/ThangLuongCaNhan" + Request.QueryString.Value);
        public IActionResult HeSoLuong() => Redirect("/Luong/ThangLuongCaNhan" + Request.QueryString.Value);
        // Thang bảng lương cá nhân: từng người ở thang · bậc · hệ số + «Đổi bậc» dùng chung luồng Lương (quyền dữ liệu kiểm ở /Luong/TncnApi)
        public IActionResult ThangLuongCaNhan()
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true;
            return View("~/Views/Luong/ThangLuongCaNhan.cshtml", quyen);
        }
        public IActionResult MucLuongCoSo() => EmbedLuoi("Mức lương cơ sở", "fa-money-bill-wave", "/MucLuongCoSo/GetListPaging", "/MucLuongCoSo/Index");
        public IActionResult QuaTrinhLuong() => EmbedLuoi("Quá trình lương", "fa-history", "/QuaTrinhLuong/GetListPaging", "/QuaTrinhLuong/Index");

        // --- Tab con cua "Bang luong thang": boc partial Payroll vao LAYOUT day du de nhung iframe (sbembed).
        //     KHONG doi PayrollController/partial goc; chi render lai cho cua so Luong. ---
        private IActionResult WrapTab(string viewPath)
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true;
            ViewBag.LoaiNhanVienId = null; // cac partial GioCong/TamUng doc ViewBag nay (nullable)
            return View(viewPath, quyen);
        }
        public IActionResult PBaoHiem()    { var chan = ChanTheoDong("luong_pbaohiemcontroller"); if (chan != null) return chan; ViewBag.CcTnTab = "baohiem"; return WrapTab("~/Views/QuanLyNhanSu/Payroll/BaoHiem.cshtml"); }   // 11/12: tab «Bảo hiểm» · 13/12: chức năng SYS_MENU riêng (nhóm Chấm công – Thu nhập), CSDL chưa có dòng thì không chặn
        public IActionResult PLuongCoBan() => WrapTab("~/Views/QuanLyNhanSu/Payroll/LuongCoBan.cshtml");
        public IActionResult PPCChiaMuc()  => WrapTab("~/Views/QuanLyNhanSu/Payroll/PCChiaMuc.cshtml");
        public IActionResult PThemGio()    => WrapTab("~/Views/QuanLyNhanSu/Payroll/TangCaThang.cshtml");
        public IActionResult PTamUng()     => WrapTab("~/Views/QuanLyNhanSu/Payroll/TamUng.cshtml");
        public IActionResult PGioCong()    => WrapTab("~/Views/QuanLyNhanSu/Payroll/GioCong.cshtml");

        // ===== Chi lương tháng (30/11/2026): nhập file chuyển khoản → danh sách người được trả lương (HR_TRALUONG_THANG) =====
        // POST /Luong/ClApi/{id} → BE api/chiluong/{id}. Quyền (ceo/quản trị) kiểm ở BE.
        private static readonly System.Collections.Generic.HashSet<string> _clApi = new(System.StringComparer.OrdinalIgnoreCase)
        { "danh-sach", "nhan-su", "nhap", "gan", "xoa-lo", "khoa", "canh-bao", "ap-dung" };
        public IActionResult ChiLuongThang()
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true;
            return View("~/Views/Luong/ChiLuongThang.cshtml", quyen);
        }
        [HttpPost]
        [RequestSizeLimit(8_000_000)]
        public async System.Threading.Tasks.Task<IActionResult> ClApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_clApi.Contains(id)) throw new System.Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("chiluong/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (System.Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}

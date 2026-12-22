using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.CAYDUAN.Dtos;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    // ===== PHÂN HỆ QUẢN LÝ DỰ ÁN — view riêng cho màn của controller khác (giống KeToanController.ManPhanHe) =====
    // - Mỗi action trả Views/DuAn/QuanLyDuAn/PhanHe/<view>.cshtml: thanh tiêu đề mảnh + chú thích nghiệp vụ (partial dùng chung
    //   ~/Views/KeToan/PhanHe/_Khung.cshtml) rồi nạp NGUYÊN view gốc → mọi lệnh đọc/ghi vẫn qua endpoint sẵn có (dùng chung dữ liệu).
    // - Quyền: luôn trong ngữ cảnh sbph=duan → GetPhanQuyen() của QuanLyDuAnController = quyền phân hệ Dự án.
    // - ViewBag mà view gốc cần được dựng y như action gốc (CayDuAn: cây; KeHoach: UserId; TheoDoi: quyền xem chi phí/việc).
    public partial class QuanLyDuAnController
    {
        private IActionResult ManDuAn(string view)
        {
            if (!string.Equals(Request.Query["sbph"].FirstOrDefault(), "duan", StringComparison.OrdinalIgnoreCase))
            {
                var qs = Request.QueryString.HasValue ? Request.QueryString.Value + "&" : "?";
                return Redirect(Request.Path + qs + "sbph=duan");
            }
            ViewBag.KtPhanHe = "Quản lý dự án";
            return View("~/Views/DuAn/QuanLyDuAn/PhanHe/" + view + ".cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }

        // ① Khởi tạo · Kế hoạch
        [HttpGet]
        public IActionResult CayDuAn(Guid? DuAnId)
        {
            var data = new List<MODELCayDuAn>();
            ResponseData response = this.PostAPI(URL_API.CAYDUAN_GETLISTDUAN, new { });
            if (response.Status && response.Data != null) data = JsonConvert.DeserializeObject<List<MODELCayDuAn>>(response.Data.ToString()) ?? data;
            else ViewBag.KtLoi = response.Message;
            ViewBag.Data = data;
            ViewBag.DuAnId = DuAnId;
            ViewBag.IsPartialView = false;
            return ManDuAn("CayDuAn");
        }

        [HttpGet]
        public IActionResult KeHoach()
        {
            // Giống KeHoachController.Index: Quản trị xem toàn bộ, người khác chỉ kế hoạch của mình
            ViewBag.UserId = "";
            ResponseData r = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = _contextAccessor.HttpContext?.User?.Identity?.Name });
            if (r.Status && r.Data != null)
            {
                var tk = JsonConvert.DeserializeObject<MODELTaiKhoan>(r.Data.ToString());
                if (tk != null && tk.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) ViewBag.UserId = tk.Id;
            }
            return ManDuAn("KeHoach");
        }

        [HttpGet] public IActionResult PhanCong() => ManDuAn("PhanCong");
        [HttpGet] public IActionResult KeHoachChiPhi() => ManDuAn("KeHoachChiPhi");

        // ② Đấu thầu · Hợp đồng
        [HttpGet] public IActionResult HoSoDuAn() => ManDuAn("HoSoDuAn");
        [HttpGet] public IActionResult HoSoKyThuat() => ManDuAn("HoSoKyThuat");
        [HttpGet] public IActionResult QuanLyGoiThau() => ManDuAn("QuanLyGoiThau");   // 04/12: danh sách gói thầu mọi dự án (mẫu QuanLyTamUng; thêm/sửa cùng endpoint DauThau_GoiThau_*)
        [HttpGet] public IActionResult QuanLyHopDong() => ManDuAn("QuanLyHopDong");   // 04/12: danh sách hợp đồng mọi dự án (mẫu QuanLyTamUng; sửa qua SBDauThauApp)
        [HttpGet] public IActionResult HoSoQuyetToan() => ManDuAn("HoSoQuyetToan");   // 03/12: phiếu giao nhận hồ sơ quyết toán (dữ liệu /HoSoDuAn/QtApi)

        // ③ Triển khai · Theo dõi
        [HttpGet]
        public IActionResult TheoDoi(Guid? id)
        {
            ViewBag.GiaiDoanId = id ?? Guid.Empty;
            // Cùng điều kiện với TheoDoiDuAnController.XemChiPhi (và BE)
            ViewBag.XemChiPhi = GetPhanQuyen("dashboardtaichinhcontroller").IsXem
                || (GetPhanQuyen("quanlychicontroller").IsXem && GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("payrollcontroller").IsXem);
            ViewBag.XemViec = GetPhanQuyen("quanlycongvieccontroller").IsXem;
            return ManDuAn("TheoDoi");
        }

        [HttpGet] public IActionResult TienDo() { ViewBag.IsPartialView = false; return ManDuAn("TienDo"); }
        [HttpGet] public IActionResult ThongKe() => ManDuAn("ThongKe");

        // ④ Tài chính · Hiệu quả
        [HttpGet] public IActionResult ChiPhi() => ManDuAn("ChiPhi");
        [HttpGet] public IActionResult ChiPhiThucTe() => ManDuAn("ChiPhiThucTe");
    }
}

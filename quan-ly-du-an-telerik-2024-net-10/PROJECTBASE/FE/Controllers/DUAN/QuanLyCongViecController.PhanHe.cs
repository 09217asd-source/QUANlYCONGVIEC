using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    // ===== PHÂN HỆ CÔNG VIỆC — màn của controller khác đặt trong phân hệ (mẫu KeToanController.ManPhanHe) =====
    // Chỉ thêm partial + view bọc Views/DuAn/QuanLyCongViec/PhanHe/*.cshtml (KHÔNG sửa view QLCV gốc); view gốc nạp nguyên qua _Khung
    // → dùng chung action + BE API sẵn có. Ngữ cảnh ?sbph=congviec → quyền theo phân hệ Công việc (Common._phanHe["congviec"]).
    public partial class QuanLyCongViecController
    {
        private const string PH_CV = "congviec", TEN_CV = "Công việc", V_CV = "~/Views/DuAn/QuanLyCongViec/PhanHe/";

        // ViewBag như QuanLyCongViecProController.Index (cùng BE API taikhoan/get-by-username, taikhoan/is-truongphong)
        private void ViewBagKanban(Guid? duAnId, Guid? congViecId)
        {
            var user = _contextAccessor.HttpContext?.User?.Identity?.Name;
            ViewBag.DuAnId = duAnId;
            ViewBag.CongViecId = congViecId;
            ResponseData ru = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            var tk = ru.Status && ru.Data != null ? JsonConvert.DeserializeObject<MODELTaiKhoan>(ru.Data.ToString()) : new MODELTaiKhoan();
            ResponseData rtp = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());
            ViewBag.IsTruongPhong = rtp.Data;
            ViewBag.UserId = tk?.Id;
            ViewBag.UserName = user;
            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1
        }

        [HttpGet] public IActionResult KanbanPro(Guid? duAnId = null, Guid? congViecId = null) { ViewBagKanban(duAnId, congViecId); return ManPhanHeKhung(PH_CV, TEN_CV, V_CV + "KanbanPro.cshtml"); }

        // Trạng thái công việc (gốc TrangThaiCongViecController.Index): cùng view Kanban Pro + thanh tab kết quả tuần/tháng/năm
        [HttpGet]
        public IActionResult TrangThai(Guid? duAnId = null, Guid? congViecId = null)
        {
            ViewData["tabs"] = new List<MODELS.HETHONG.TAB.Tab>
            {
                new MODELS.HETHONG.TAB.Tab { Id = "TrangThaiCongViecIndexTab", Name = "Trạng thái công việc", ControllerName = "TrangThaiCongViec", ActionName = "IndexTab" },
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecIndexTabT", Name = "Kết quả Tuần", ControllerName = "ThongKeKetQuaCongViec", ActionName = "IndexTabT" },
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecIndexTab", Name = "Kết quả tháng", ControllerName = "ThongKeKetQuaCongViec", ActionName = "IndexTab" },
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecIndexTabY", Name = "Kết quả năm", ControllerName = "ThongKeKetQuaCongViec", ActionName = "IndexTabY" },
            };
            ViewBagKanban(duAnId, congViecId);
            return ManPhanHeKhung(PH_CV, TEN_CV, V_CV + "TrangThai.cshtml");
        }

        [HttpGet] public IActionResult TongQuan() => ManPhanHeKhung(PH_CV, TEN_CV, V_CV + "TongQuan.cshtml");        // DashBoardCongViec
        [HttpGet] public IActionResult LichCongTac() => ManPhanHeKhung(PH_CV, TEN_CV, V_CV + "LichCongTac.cshtml");  // DangKyLichCongTac
    }
}

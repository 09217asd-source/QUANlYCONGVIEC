using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using Newtonsoft.Json;

namespace FE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    // ===== PHÂN HỆ CHẤM CÔNG — màn của controller khác đặt trong phân hệ (mẫu KeToanController.ManPhanHe) =====
    // View bọc Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PhanHe/*.cshtml nạp NGUYÊN view gốc qua _Khung → dùng chung action + BE API sẵn có.
    // Ngữ cảnh ?sbph=chamcong → quyền theo phân hệ Chấm công (Common._phanHe["chamcong"]).
    public partial class QuanLyChamCongController
    {
        private const string PH_CC = "chamcong", TEN_CC = "Chấm công", V_CC = "~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PhanHe/";

        // Chấm công tại hiện trường (gốc CHAMCONGTAIHIENTRUONGController.Index) — cùng BE API calamviec/get-all-combobox
        [HttpGet]
        public IActionResult HienTruong()
        {
            ResponseData r = PostAPI(URL_API.CALAMVIEC_GETALLFORCOMBOBOX, new { });
            ViewBag.CaLamViec = r.Status && r.Data != null ? JsonConvert.DeserializeObject<List<MODELCombobox>>(r.Data.ToString()) : new List<MODELCombobox>();
            return ManPhanHeKhung(PH_CC, TEN_CC, V_CC + "HienTruong.cshtml");
        }

        // Dữ liệu chấm công (gốc DuLieuChamCongController.Index)
        [HttpGet] public IActionResult DuLieu() { ViewBag.User = GetUser(); return ManPhanHeKhung(PH_CC, TEN_CC, V_CC + "DuLieu.cshtml"); }
    }
}

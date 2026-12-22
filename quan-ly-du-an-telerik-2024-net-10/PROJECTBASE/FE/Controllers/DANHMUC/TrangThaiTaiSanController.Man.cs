using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    // 11/12/2026 — màn «Trạng thái tài sản» («03. Danh mục dùng chung»; trước đây chỉ có ô chọn). Cùng view/JS với Địa giới hành chính.
    public partial class TrangThaiTaiSanController
    {
        public IActionResult Index()
        {
            var p = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            ViewBag.DgCheDo = "tts";
            ViewBag.DgQuyen = JsonConvert.SerializeObject(new { tts = new { xem = p.IsXem, them = p.IsThem, sua = p.IsCapNhat, xoa = p.IsXoa } });
            ViewBag.DgUrl = "/TrangThaiTaiSan/DiaGioi/";
            return View("~/Views/DanhMuc/_DiaGioi.cshtml", p);
        }

        [HttpPost]
        public Task<IActionResult> DiaGioi(string id, [FromBody] System.Text.Json.JsonElement thamSo) => DiaGioiApi.Goi(this, id, thamSo);
    }
}

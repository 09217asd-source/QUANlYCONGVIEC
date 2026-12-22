using FE.Constants;
using FE.Controllers.DANHMUC;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System;
using System.Linq;

namespace FE.Controllers.TAICHINH;

// 11/12/2026 — 📎 Phiếu chi: popup chỉ xem tệp của đúng phiếu (như Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán),
// không mở Hồ sơ dùng chung. Dòng chi tiết phiếu chi không có tệp → chỉ đọc tệp đầu phiếu. Quyền Xem màn (BE get-by-post tự kiểm).
public partial class QuanLyChiController
{
    [HttpGet]
    public JsonResult TepPhieu(Guid id) => TepPhieuDoc.Doc(this, URL_API.QUANLYCHI_GETBYPOST, "", null!, "PHIEUCHI",
        s => { var p = JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELQuanLyChi>(s); return (string.Join(" – ", new[] { p?.SoPhieu, p?.NoiDungChi ?? p?.LyDo }.Where(x => !string.IsNullOrWhiteSpace(x))), p?.ListTepDinhKem); }, null, id);
}

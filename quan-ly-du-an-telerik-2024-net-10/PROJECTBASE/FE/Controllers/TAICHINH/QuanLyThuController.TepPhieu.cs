using FE.Constants;
using FE.Controllers.DANHMUC;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System;
using System.Linq;

namespace FE.Controllers.TAICHINH;

// 11/12/2026 — 📎 Phiếu thu: popup chỉ xem tệp của đúng phiếu (như Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán),
// không mở Hồ sơ dùng chung. Dòng chi tiết phiếu thu không có tệp → chỉ đọc tệp đầu phiếu. Quyền Xem màn (BE get-by-post tự kiểm).
public partial class QuanLyThuController
{
    [HttpGet]
    public JsonResult TepPhieu(Guid id) => TepPhieuDoc.Doc(this, URL_API.QUANLYTHU_GETBYPOST, "", null!, "PHIEUTHU",
        s => { var p = JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYTHU.Dtos.MODELQuanLyThu>(s); return (string.Join(" – ", new[] { p?.SoPhieu, p?.NoiDungThu ?? p?.LyDo }.Where(x => !string.IsNullOrWhiteSpace(x))), p?.ListTepDinhKem); }, null, id);
}

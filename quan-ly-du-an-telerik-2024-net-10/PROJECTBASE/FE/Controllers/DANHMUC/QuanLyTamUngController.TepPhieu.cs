using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System;

namespace FE.Controllers.DANHMUC
{
    // 11/12/2026 — 📎 / «Xem tất cả tệp»: popup chỉ xem tệp của đúng phiếu tạm ứng; xem TepPhieuDoc (QuanLyThanhToanTamUngController.TepPhieu.cs)
    public partial class QuanLyTamUngController
    {
        [HttpGet]
        public JsonResult TepPhieu(Guid id) => TepPhieuDoc.Doc(this, URL_API.QUANLYTAMUNG_GETBYPOST, "", new { }, "TAMUNG",
            s => { var p = JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYTAMUNG.Requests.PostQuanLyTamUngRequest>(s); return (p?.LyDo, p?.ListTepDinhKem); }, null, id);
    }
}

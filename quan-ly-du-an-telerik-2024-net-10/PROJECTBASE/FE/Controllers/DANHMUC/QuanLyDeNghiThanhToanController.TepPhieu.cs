using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;

namespace FE.Controllers.DANHMUC
{
    // 11/12/2026 — 📎 / «Xem tất cả tệp»: popup chỉ xem tệp của đúng đề nghị thanh toán (đầu phiếu + chi tiết); xem TepPhieuDoc (QuanLyThanhToanTamUngController.TepPhieu.cs)
    public partial class QuanLyDeNghiThanhToanController
    {
        [HttpGet]
        public JsonResult TepPhieu(Guid id) => TepPhieuDoc.Doc(this, URL_API.QUANLYDENGHITHANHTOAN_GETBYPOST, URL_API.QUANLYDENGHITHANHTOAN_CHITIET_GETLIST,
            new MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests.PostDeNghiThanhToanChiTietGetListPagingRequest { QuanLyTamUngId = id, PageIndex = 0, RowPerPage = 1000, TextSearch = "" }, "DENGHI",
            s => { var p = JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests.PostQuanLyDeNghiThanhToanRequest>(s); return (p?.LyDo, p?.ListTepDinhKem); },
            s => (JsonConvert.DeserializeObject<List<MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Dtos.MODELDeNghiThanhToanChiTiet>>(s) ?? new()).Select(x => (x.NoiDung, x.ListTepDinhKem)), id);
    }
}

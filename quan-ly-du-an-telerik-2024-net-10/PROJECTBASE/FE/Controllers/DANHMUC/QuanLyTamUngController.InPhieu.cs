using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;

namespace FE.Controllers.DANHMUC
{
    // 16/12/2026 — dữ liệu in phiếu tạm ứng / hoàn ứng / đề nghị thanh toán (JS: sb-tc-in.js).
    // Cùng nguồn + cùng quyền với popup Xem (get-by-post và chi tiết get-list-paging của BE tự kiểm), không thêm quyền.
    public static class InPhieuDoc
    {
        public static object Dong(string? noiDung, string? dvt, int? soLuong, double? donGia, double? thanhTien, string? ghiChu)
            => new { NoiDung = noiDung, DonViTinh = dvt, SoLuong = soLuong, DonGia = donGia, ThanhTien = thanhTien, GhiChu = ghiChu };

        public static JsonResult Doc<TController>(BaseController<TController> c, Guid id, string urlPhieu, Func<string, object> phieu, string? urlChiTiet = null, object? thamSo = null, Func<string, IEnumerable<object>>? dong = null)
        {
            try
            {
                if (id == Guid.Empty) throw new Exception("Thiếu mã phiếu.");
                ResponseData r = c.PostAPI(urlPhieu, new { Id = id });
                if (!r.Status || r.Data == null) throw new Exception(string.IsNullOrEmpty(r.Message) ? "Không đọc được phiếu (có thể bạn chưa có quyền xem)." : r.Message);
                var dau = phieu(r.Data.ToString()!);
                var ds = new List<object>();
                if (urlChiTiet != null && dong != null)
                {
                    // thiếu dòng chi tiết thì báo lỗi, không in phiếu thiếu
                    ResponseData rc = c.PostAPI(urlChiTiet, thamSo!);
                    if (!rc.Status || rc.Data == null) throw new Exception("Chưa đọc được các dòng chi tiết, hãy thử lại.");
                    ds.AddRange(dong(JsonConvert.DeserializeObject<GetListPagingResponse>(rc.Data.ToString()!)?.Data?.ToString() ?? "[]"));
                }
                return c.Json(new { IsSuccess = true, Data = new { Phieu = dau, Dong = ds } });
            }
            catch (Exception ex) { return c.Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }

    public partial class QuanLyTamUngController
    {
        [HttpGet]
        public JsonResult InPhieu(Guid id) => InPhieuDoc.Doc(this, id, URL_API.QUANLYTAMUNG_GETBYPOST, s =>
        {
            var p = JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYTAMUNG.Requests.PostQuanLyTamUngRequest>(s)!;
            return new
            {
                So = p.SoTamUng, Ngay = p.NgayTamUng, p.LyDo, p.GhiChu, SoTien = p.SoTienTamUng, SoTep = p.ListTepDinhKem?.Count ?? 0,
                Dong = (p.listTamUngChiTiet ?? new()).Select(x => InPhieuDoc.Dong(x.NoiDung, x.DonViTinh, x.SoLuong, x.DonGia, x.ThanhTien, x.GhiChu))
            };
        });
    }

    public partial class QuanLyThanhToanTamUngController
    {
        [HttpGet]
        public JsonResult InPhieu(Guid id) => InPhieuDoc.Doc(this, id, URL_API.QUANLYTHANHTOANTAMUNG_GETBYPOST, s =>
        {
            var p = JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests.PostQuanLyThanhToanTamUngRequest>(s)!;
            return new
            {
                So = p.SoThanhToanTamUng, Ngay = p.NgayThanhToanTamUng, p.LyDo, p.GhiChu, SoTien = p.SoTienThanhToanTamUng, DaUng = p.SoTienTamUngKyTruoc,
                SoTep = p.ListTepDinhKem?.Count ?? 0
            };
        }, URL_API.QUANLYTHANHTOANTAMUNG_CHITIET_GETLIST,
            new MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests.PostThanhToanTamUngChiTietGetListPagingRequest { ThanhToanTamUngId = id, PageIndex = 0, RowPerPage = 1000, TextSearch = "" },
            s => (JsonConvert.DeserializeObject<List<MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Dtos.MODELThanhToanTamUngChiTiet>>(s) ?? new())
                .Select(x => InPhieuDoc.Dong(x.NoiDung, x.DonViTinh, x.SoLan, x.DonGia, x.ThanhTien, x.GhiChu)));
    }

    public partial class QuanLyDeNghiThanhToanController
    {
        [HttpGet]
        public JsonResult InPhieu(Guid id) => InPhieuDoc.Doc(this, id, URL_API.QUANLYDENGHITHANHTOAN_GETBYPOST, s =>
        {
            var p = JsonConvert.DeserializeObject<MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests.PostQuanLyDeNghiThanhToanRequest>(s)!;
            return new { So = (string?)null, Ngay = (DateTime?)null, p.LyDo, p.GhiChu, SoTien = p.SoTienThanhToan, SoTep = p.ListTepDinhKem?.Count ?? 0 };
        }, URL_API.QUANLYDENGHITHANHTOAN_CHITIET_GETLIST,
            new MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests.PostDeNghiThanhToanChiTietGetListPagingRequest { QuanLyTamUngId = id, PageIndex = 0, RowPerPage = 1000, TextSearch = "" },
            s => (JsonConvert.DeserializeObject<List<MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Dtos.MODELDeNghiThanhToanChiTiet>>(s) ?? new())
                .Select(x => InPhieuDoc.Dong(x.NoiDung, x.DonViTinh, x.SoLuong, x.DonGia, x.ThanhTien, x.GhiChu)));
    }
}

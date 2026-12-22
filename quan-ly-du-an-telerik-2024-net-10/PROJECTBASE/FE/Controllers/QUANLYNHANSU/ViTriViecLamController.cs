using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Dtos;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.QUANLYNHANSU
{
    public partial class ViTriViecLamController : BaseController<ViTriViecLamController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/ViTriViecLam/Index.cshtml", GetPhanQuyen());
        }

        private JsonResult CallList<T>(string url, object param)
        {
            try
            {
                ResponseData response = this.PostAPI(url, param);
                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = new List<T>() });
                }
                var data = DocDanhSach<T>(response.Data);
                return Json(new { IsSuccess = true, Message = "", Data = data });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi tải dữ liệu: " + ex.Message, Data = new List<T>() });
            }
        }

        // Đọc danh sách CHỊU LỖI: BE/SP có thể trả JSON array, một object đơn (vd 0 dòng → object), hoặc rỗng.
        // Luôn ra List<T>, KHÔNG ném (trước đây DeserializeObject&lt;List&gt; ném khi nhận object → "Cannot deserialize ... into List").
        private static List<T> DocDanhSach<T>(object? raw)
        {
            var s = raw?.ToString();
            if (string.IsNullOrWhiteSpace(s)) return new List<T>();
            try
            {
                var tok = Newtonsoft.Json.Linq.JToken.Parse(s);
                if (tok.Type == Newtonsoft.Json.Linq.JTokenType.Array)
                    return tok.ToObject<List<T>>() ?? new List<T>();
                if (tok.Type == Newtonsoft.Json.Linq.JTokenType.Object && tok.HasValues)
                {
                    var item = tok.ToObject<T>();
                    return item == null ? new List<T>() : new List<T> { item };
                }
                return new List<T>();
            }
            catch { return new List<T>(); }
        }

        [HttpPost]
        public JsonResult GetTree()
        {
            return CallList<MODELViTriViecLamTree>(URL_API.VITRIVIECLAM_GETTREE, new { });
        }

        [HttpPost]
        public JsonResult GetNhanSu(GetViTriViecLamRequest param)
        {
            return CallList<MODELViTriViecLamNhanSu>(URL_API.VITRIVIECLAM_GETNHANSU, param ?? new GetViTriViecLamRequest());
        }

        [HttpPost]
        public JsonResult GetHopDong(GetViTriViecLamRequest param)
        {
            return CallList<MODELViTriViecLamHopDong>(URL_API.VITRIVIECLAM_GETHOPDONG, param ?? new GetViTriViecLamRequest());
        }

        [HttpPost]
        public JsonResult GetDuAn(GetViTriViecLamRequest param)
        {
            return CallList<MODELViTriViecLamDuAn>(URL_API.VITRIVIECLAM_GETDUAN, param ?? new GetViTriViecLamRequest());
        }

        // Popup phân công: nạp vào khung modal chung của layout qua showModal()
        public ActionResult ShowPhanCongPopup(Guid phongBanId, Guid chucVuId, string? tenViTri, string? tenPhongBan)
        {
            ViewBag.TenViTri = tenViTri ?? "";
            ViewBag.TenPhongBan = tenPhongBan ?? "";
            var model = new PostPhanCongViTriViecLamRequest { PhongBanId = phongBanId, ChucVuId = chucVuId };
            return PartialView("~/Views/QuanLyNhanSu/ViTriViecLam/PopupPhanCong.cshtml", model);
        }

        [HttpPost]
        public JsonResult PhanCong(PostPhanCongViTriViecLamRequest param)
        {
            try
            {
                if (param == null || !ModelState.IsValid)
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                ResponseData response = this.PostAPI(URL_API.VITRIVIECLAM_PHANCONG, param);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Status ? response.Data : null });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi phân công nhân sự: " + ex.Message, Data = "" });
            }
        }
    }
}

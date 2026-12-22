using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.DUAN
{
    public class KeHoachChiPhiController : BaseController<KeHoachChiPhiController>
    {
        public IActionResult Index()
        {
            var chan = ChanTrangCon("kehoachchiphicontroller"); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo chưa được cấp quyền (trước là trang trắng)
            ViewBag.PhanCapCp = PhanCapChiPhiJson();   // 12/12/2026 — phân cấp chi phí theo dự án
            return View("~/Views/DuAn/KeHoachChiPhi/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListKeHoachRequest param)
        {
            try
            {
                var result = new List<MODELKeHoachChiPhiGetList>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELKeHoachChiPhiGetList>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public ActionResult ShowInsertPopup()
        {
            try
            {
                var obj = new PostKeHoachChiPhiRequest();
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKeHoachChiPhiRequest>(response.Data.ToString());
                }
                ViewBag.CanDuyet = GetPhanQuyen().IsDuyet;   // 12/12: nhãn nút Lưu (người duyệt: lưu = duyệt; người khác: lưu & gửi duyệt) — BE vẫn tự quyết theo dự án

                // Code cũ:
                // return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupDetail.cshtml", obj);
                return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id)
        {
            try
            {
                var obj = new PostKeHoachChiPhiRequest();
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKeHoachChiPhiRequest>(response.Data.ToString());
                }

                var phanQuyen = GetPhanQuyen();
                ViewBag.CanDuyet = QuyenChiPhiDuAn("Duyet", phanQuyen.IsDuyet, obj.DuAnId);   // 12/12: phân cấp chi phí theo dự án

                // Code cũ: nếu đã duyệt thì mở PopupTongHop chỉ xem/điều chỉnh phiên bản
                // if (obj.TrangThai == 2)
                // {
                //     return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupTongHop.cshtml", obj);
                // }

                // Code cũ:
                // return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupDetail.cshtml", obj);
                return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupDetailNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                var obj = new MODELKeHoachChiPhi();
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETBYID, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELKeHoachChiPhi>(response.Data.ToString());
                }

                var listPhienBan = new List<MODELKeHoachChiPhi>();
                ResponseData pbResponse = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETLIST_PHIENBAN, new { Id = obj.DuAnId });
                if (pbResponse.Status && pbResponse.Data != null)
                {
                    listPhienBan = JsonConvert.DeserializeObject<List<MODELKeHoachChiPhi>>(pbResponse.Data.ToString());
                }

                var latest = listPhienBan.OrderByDescending(x => x.PhienBan).FirstOrDefault();
                if (latest != null && latest.Id != obj.Id)
                {
                    ViewBag.IsHistoryMode = true;
                    ViewBag.LatestId = latest.Id;
                    ViewBag.LatestPhienBan = latest.PhienBan;
                }
                else
                {
                    ViewBag.IsHistoryMode = false;
                    ViewBag.LatestId = obj.Id;
                    ViewBag.LatestPhienBan = obj.PhienBan;
                }

                var phanQuyen = GetPhanQuyen();
                ViewBag.CanDuyet = QuyenChiPhiDuAn("Duyet", phanQuyen.IsDuyet, obj.DuAnId);   // 12/12: phân cấp chi phí theo dự án
                ViewBag.CanSua = QuyenChiPhiDuAn("CapNhat", phanQuyen.IsCapNhat, obj.DuAnId);   // 07/12: nút «Sửa kế hoạch» trong popup Xem

                return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowHistoryPopup(Guid duAnId, Guid? currentId = null)
        {
            try
            {
                var list = new List<MODELKeHoachChiPhi>();
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETLIST_PHIENBAN, new { Id = duAnId });
                if (response.Status)
                {
                    list = JsonConvert.DeserializeObject<List<MODELKeHoachChiPhi>>(response.Data.ToString());
                }

                ViewBag.CurrentId = currentId ?? (list.Any() ? list.FirstOrDefault()?.Id : null);
                return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupHistory.cshtml", list);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([FromBody] PostKeHoachChiPhiRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    // 12/12: BE tự quyết trạng thái (2 đã duyệt / 1 chờ duyệt + đã báo người duyệt) → FE báo đúng kết quả
                    int? trangThai = null;
                    try { trangThai = Newtonsoft.Json.Linq.JObject.Parse(response.Data?.ToString() ?? "{}").Value<int?>("TrangThai"); } catch { }
                    return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit, TrangThai = trangThai });
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi cập nhật thông tin: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_DELETELIST, new { Ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult GuiDuyet(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GUIDUYET, new { Ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi gửi duyệt: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult DeNghiDieuChinh(Guid id, string? lyDoDieuChinh = null)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_DENGHI_DIEUCHINH, new { Id = id, LyDoDieuChinh = lyDoDieuChinh });
                if (response.Status)
                {
                    var data = JsonConvert.DeserializeObject<MODELKeHoachChiPhi>(response.Data.ToString());
                    return Json(new { IsSuccess = true, Message = "Tạo phiên bản điều chỉnh thành công", Data = data.Id });
                }
                return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi đề nghị điều chỉnh: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Duyet([FromBody] DuyetKeHoachChiPhiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_DUYET, request);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xét duyệt: " + ex.Message, Data = "" });
            }
        }

        public ActionResult GetComboboxDuAnChuaCoKeHoach(Guid? id)
        {
            ResponseData response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_GETCOMBOBOX_DUAN_CHUACO_KEHOACH, new { Id = id });
            var result = response.Status && response.Data != null
                ? JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString())
                : new List<MODELCombobox>();
            return Json(result);
        }

        public IActionResult ShowPopupKhongDuyet()
        {
            return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupKhongDuyet.cshtml", new PostKeHoachChiPhiRequest());
        }

        public IActionResult ShowPopupDieuChinh(Guid id)
        {
            ViewBag.KeHoachId = id;
            return PartialView("~/Views/DuAn/KeHoachChiPhi/PopupDieuChinh.cshtml");
        }

        [HttpPost]
        public IActionResult ExportExcel(GetByIdRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.DUAN_KEHOACH_CHIPHI_EXPORT, param);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result != null && result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                else
                {
                    response.Status = false;
                    response.Message = result?.Message ?? "Không thể xuất file";
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "Lỗi không xuất được file: " + ex.Message;
            }

            return Json(response);
        }
    }
}

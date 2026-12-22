using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.HANGHOA.Dtos;
using MODELS.DUAN.ChiPhiDuAn.Dtos;
using MODELS.DUAN.ChiPhiDuAn.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Requests;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public partial class ChiPhiDuAnController : BaseController<ChiPhiDuAnController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DuAn/ChiPhiDuAn/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult IndexNew()
        {
            ViewBag.PhanCapCp = PhanCapChiPhiJson();   // 12/12/2026 — phân cấp chi phí theo dự án
            ViewBag.XemThuongTK = XemThuongTietKiem();   // 16/12: nút «Thưởng tiết kiệm»
            return View("~/Views/DuAn/ChiPhiDuAn/IndexNew.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListChiPhiDuAnRequest param)
        {
            try
            {
                var result = new List<ModelChiPhiDuAnGetList>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListChiPhiDuAnResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<ModelChiPhiDuAnGetList>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;

                    return Json(new
                    {
                        Total = dataSourceResult.Total,
                        Data = dataSourceResult.Data,
                        TongTienThanhToan = dataResult.TongTienThanhToan,
                        TongSoPhieu = dataResult.TongSoPhieu
                    });
                }
                else
                {
                    throw new Exception(response.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public ActionResult GetDuAnById(Guid id)
        {
            try
            {
                ModelGetDuAnById obj = new ModelGetDuAnById();

                if (id != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_GETDUANBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<ModelGetDuAnById>(response.Data.ToString());
                    }
                    else
                    {
                        throw new Exception(response.Message);
                    }
                }

                return Json(new { IsSuccess = true, Data = obj });
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message });
            }
        }

        public ActionResult GetDuAnByIdNew(GetDuAnByIdNewRequest param)
        {
            try
            {
                ModelGetDuAnByIdNew obj = new ModelGetDuAnByIdNew();

                if (param != null && param.Id.HasValue && param.Id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_GETDUANBYID_NEW, param);

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<ModelGetDuAnByIdNew>(response.Data.ToString());
                    }
                    else
                    {
                        throw new Exception(response.Message);
                    }
                }

                return Json(new { IsSuccess = true, Data = obj });
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message });
            }
        }

        public ActionResult GetComboBoxDuAnCoKeHoachDaDuyet(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_GETCOMBOBOX_DADUYET, param ?? new GetAllRequest());
            if (response != null && response.Status && response.Data != null)
            {
                var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
                return Json(result);
            }
            return Json(new List<MODELCombobox>());
        }

        public ActionResult ExportNew(GetDuAnByIdNewRequest param)
        {
            try
            {
                if (param == null || !param.Id.HasValue || param.Id.Value == Guid.Empty)
                {
                    return BadRequest("Vui lòng chọn dự án trước khi xuất báo cáo");
                }

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_EXPORT_NEW, param);

                if (!response.Status)
                {
                    return BadRequest(response.Message);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result == null || !result.Status || result.Data == null)
                {
                    return BadRequest(result?.Message ?? "Lỗi xử lý file báo cáo");
                }

                var bytes = CommonFunc.ConvertBase64ToFile(result.Data);

                return File(
                    bytes,
                    "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                    "ChiPhiDuAn.docx"
                );
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy dữ liệu xuất báo cáo: " + ex.Message;
                return BadRequest(message);
            }
        }

        [HttpPost]
        public JsonResult Post(PostChiPhiDuAnRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_CAPNHAT, param);

                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState) });
                }
                return Json(new { IsSuccess = true });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message });
            }
        }

        #region TỰ CHI DỰ ÁN
        public IActionResult GetListTuChi([DataSourceRequest] DataSourceRequest request, GetListTuChiRequest param)
        {
            try
            {
                var result = new List<ModelTuChiGetList>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_TUCHI_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListTuChiResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<ModelTuChiGetList>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;

                    return Json(new
                    {
                        Total = dataSourceResult.Total,
                        Data = dataSourceResult.Data,
                        TongTien = dataResult.TongTien
                    });
                }
                else
                {
                    throw new Exception(response.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách tự chi: " + ex.Message
                });
            }
        }

        public ActionResult ShowInsertTuChiPopup(Guid duAnId)
        {
            try
            {
                var obj = new PostTuChiRequest();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_TUCHI_GETBYPOST, new GetByIdRequest { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTuChiRequest>(response.Data.ToString());
                }
                obj.DuAnId = duAnId;
                obj.NgayChi = DateTime.Now;
                return PartialView("~/Views/DuAn/ChiPhiDuAn/PopupDetailTuChi.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdateTuChiPopup(Guid id)
        {
            try
            {
                var obj = new PostTuChiRequest();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_TUCHI_GETBYPOST, new GetByIdRequest { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTuChiRequest>(response.Data.ToString());
                }
                return PartialView("~/Views/DuAn/ChiPhiDuAn/PopupDetailTuChi.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult PostTuChi(PostTuChiRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = param.IsEdit
                        ? this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_TUCHI_UPDATE, param)
                        : this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_TUCHI_INSERT, param);

                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message });
                    }
                    return Json(new { IsSuccess = true });
                }
                return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi lưu khoản tự chi: " + ex.Message });
            }
        }

        [HttpPost]
        public JsonResult DeleteTuChi(List<Guid> ids)
        {
            try
            {
                if (ids == null || !ids.Any())
                {
                    return Json(new { IsSuccess = false, Message = "Vui lòng chọn ít nhất 1 bản ghi để xóa!" });
                }
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_CHIPHIDUAN_TUCHI_DELETE, new DeleteListRequest { Ids = ids });
                if (response.Status)
                {
                    return Json(new { IsSuccess = true });
                }
                return Json(new { IsSuccess = false, Message = response.Message });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa khoản tự chi: " + ex.Message });
            }
        }
        #endregion
    }
}

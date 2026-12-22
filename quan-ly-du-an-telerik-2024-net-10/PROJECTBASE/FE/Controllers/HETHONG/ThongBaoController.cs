using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.HETHONG.HETHONGTHONGBAO.Dtos;
using MODELS.HETHONG.HETHONGTHONGBAO.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG
{
    public class ThongBaoController : BaseController<ThongBaoController>
    {
        public IActionResult Index()
        {
            return View("~/Views/HeThong/ThongBao/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELThongBao>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGBAO_GETLISTPAGING, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELThongBao>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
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
                PostThongBaoRequest obj = new PostThongBaoRequest();

                ResponseData response = this.PostAPI(URL_API.THONGBAO_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongBaoRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/HeThong/ThongBao/PopupDetail.cshtml", obj);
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
                PostThongBaoRequest obj = new PostThongBaoRequest();

                ResponseData response = this.PostAPI(URL_API.THONGBAO_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongBaoRequest>(response.Data.ToString());
                }


                return PartialView("~/Views/HeThong/ThongBao/PopupView.cshtml", obj);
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
                PostThongBaoRequest obj = new PostThongBaoRequest();

                ResponseData response = this.PostAPI(URL_API.THONGBAO_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongBaoRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/HeThong/ThongBao/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostThongBaoRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.THONGBAO_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.THONGBAO_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGBAO_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpGet]
        public JsonResult SoLuongThongBao()
        {
            try
            {
                ResponseData response = this.GetAPI(URL_API.THONGBAO_SOLUONGTHONGBAOCHUAXEM);
                if (response.Status)
                {
                    return Json(new { IsSuccess = true, Message = "", Data = response.Data });
                }
                return Json(new { IsSuccess = false, Message = response.Message, Data = "" });

            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #region Cảnh báo công việc, nhắc việc
        // CHỊU LỖI toàn bộ endpoint ThongBao (chạy ở thanh chat/thông báo mọi trang): BE/mock trả 500,
        // null, hoặc dữ liệu không khớp kiểu T không còn làm action ném → 500, mà trả IsSuccess:false gọn.
        private JsonResult DocJson<T>(string url, object? thamSo = null)
        {
            try
            {
                ResponseData response = this.PostAPI(url, thamSo ?? new { });
                T? data = default;
                var s = response?.Data?.ToString();
                if (response != null && response.Status && !string.IsNullOrWhiteSpace(s))
                {
                    try { data = JsonConvert.DeserializeObject<T>(s); } catch { data = default; }
                }
                return Json(new { IsSuccess = response?.Status ?? false, Message = response?.Message, Data = data });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = default(T) });
            }
        }

        private JsonResult GhiJson(string url, object thamSo)
        {
            if (thamSo == null) return Json(new { IsSuccess = false, Message = "Dữ liệu không hợp lệ" });
            try
            {
                ResponseData response = this.PostAPI(url, thamSo);
                return Json(new { IsSuccess = response?.Status ?? false, Message = (response?.Status ?? false) ? response.Data?.ToString() : response?.Message });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [HttpGet]
        public IActionResult CanhBaoViec() => DocJson<MODELCanhBaoViec>(URL_API.THONGBAO_CANHBAOVIEC);

        [HttpGet]
        public IActionResult NgayLe() => DocJson<List<MODELNgayLe>>(URL_API.THONGBAO_NGAYLE);

        [HttpGet]
        public IActionResult TongKetViec(TongKetViecRequest request) => DocJson<MODELTongKetViec>(URL_API.THONGBAO_TONGKETVIEC, request);

        [HttpGet]
        public IActionResult NhacCuaToi() => DocJson<List<MODELNhac>>(URL_API.THONGBAO_NHACCUATOI);

        // Bảng tin gộp: số lượng thông báo + nhắc việc/tin nhắn trong một lời gọi
        [HttpGet]
        public IActionResult BangTin() => DocJson<MODELBangTin>(URL_API.THONGBAO_BANGTIN);

        [HttpGet]
        public IActionResult DoiTuongNhan(string loai, Guid id) => DocJson<MODELDoiTuongNhan>(URL_API.THONGBAO_DOITUONGNHAN, new DoiTuongNhanRequest { Loai = loai, Id = id });

        [HttpPost]
        public JsonResult GuiTinNhan([FromBody] GuiTinNhanRequest param) => GhiJson(URL_API.THONGBAO_GUITINNHAN, param);

        // Nhắn tin nội bộ
        [HttpPost]
        public IActionResult Chat([FromBody] ChatRequest param) => DocJson<MODELChat>(URL_API.THONGBAO_CHAT, param);

        // Ghi chú cá nhân
        [HttpGet]
        public IActionResult GhiChu() => DocJson<List<MODELGhiChu>>(URL_API.THONGBAO_GHICHU);

        [HttpPost]
        public IActionResult LuuGhiChu([FromBody] MODELGhiChu param) => DocJson<MODELGhiChu>(URL_API.THONGBAO_LUUGHICHU, param);

        [HttpPost]
        public IActionResult HenGhiChu([FromBody] HenGhiChuRequest param) => DocJson<MODELGhiChu>(URL_API.THONGBAO_HENGHICHU, param);

        [HttpPost]
        public JsonResult ThuGhiChu(Guid id) => GhiJson(URL_API.THONGBAO_THUGHICHU, new { Id = id });

        [HttpGet]
        public IActionResult GmailCuaToi()
        {
            ResponseData response = this.PostAPI(URL_API.THONGBAO_GMAILCUATOI, new { });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Data?.ToString() });
        }

        [HttpGet]
        public IActionResult LichLamViec(DateTime tu, DateTime den, string? nguoi) => DocJson<MODELLichLamViec>(URL_API.THONGBAO_LICHLAMVIEC, new LichLamViecRequest { Tu = tu, Den = den, Nguoi = (nguoi ?? "").Split(',').Select(x => Guid.TryParse(x, out var g) ? g : Guid.Empty).Where(x => x != Guid.Empty).Take(20).ToList() });

        [HttpGet]
        public IActionResult ChiaSeLich() => DocJson<MODELChiaSeLich>(URL_API.THONGBAO_CHIASELICH);

        [HttpPost]
        public JsonResult LuuChiaSeLich([FromBody] ChiaSeLichRequest param) => GhiJson(URL_API.THONGBAO_LUUCHIASELICH, param);

        [HttpGet]
        public IActionResult DriveCuaToi() => DocJson<List<MODELDrive>>(URL_API.THONGBAO_DRIVECUATOI);

        [HttpPost]
        public JsonResult LuuDrive([FromBody] MODELDrive param) => GhiJson(URL_API.THONGBAO_LUUDRIVE, param);

        [HttpPost]
        public JsonResult KetNoiLich([FromBody] LichLamViecRequest param) => GhiJson(URL_API.THONGBAO_KETNOILICH, param);

        [HttpPost]
        public JsonResult XoaGhiChu(Guid id) => GhiJson(URL_API.THONGBAO_XOAGHICHU, new { Id = id });

        [HttpGet]
        public IActionResult CanXem() => DocJson<List<MODELCanXem>>(URL_API.THONGBAO_CANXEM);

        [HttpGet]
        public IActionResult TruyCap(string ky) => DocJson<MODELTruyCap>(URL_API.THONGBAO_TRUYCAP, new TruyCapRequest { Ky = ky });

        [HttpGet]
        public IActionResult NhacLichSu() => DocJson<MODELNhacLichSu>(URL_API.THONGBAO_NHACLICHSU);

        [HttpPost]
        public JsonResult GuiNhac([FromBody] GuiNhacRequest param) => GhiJson(URL_API.THONGBAO_GUINHAC, param);

        [HttpPost]
        public JsonResult XuLyNhac([FromBody] XuLyNhacRequest param) => GhiJson(URL_API.THONGBAO_XULYNHAC, param);

        [HttpPost]
        public JsonResult NhacTaiChinh() => GhiJson(URL_API.THONGBAO_NHACTAICHINH, new { });
        #endregion
    }
}

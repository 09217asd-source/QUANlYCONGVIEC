using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 09/12/2026 — tên «dự án» tổng quát (DOCUMENTS/ClaudeMemory/nguyentac-ten-duan-tongquat-0912.md): mọi tên trong code là ChamCongNhanSuDuAn
    //   (lớp, URL, view, model, service). CHỈ khoá quyền giữ «chamcongnhansuchinhlycontroller» vì là DỮ LIỆU DB (PHANQUYEN, SYS_MENU.ControllerName,
    //   SP fn_CL_SL_Quyen / fn_CL_CHAMNHANH_Quyen / sp_CL_SANLUONG_NHANH…) — không đổi DB.
    [KhoaQuyenCu("chamcongnhansuchinhly")]
    public partial class ChamCongNhanSuDuAnController : BaseController<ChamCongNhanSuDuAnController>
    {
        public IActionResult Index()
        {
            return View("~/Views/ChamCongNhanSuDuAn/IndexNew.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetThongTinChamCongRequest param)
        {
            try
            {
                var result = new List<MODELChamCongNhanSuDuAn>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = int.MaxValue;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELChamCongNhanSuDuAn>>(dataResult.Data.ToString());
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
        public IActionResult GetListChamCongNew([DataSourceRequest] DataSourceRequest request, GetThongTinChamCongRequest param)
        {
            try
            {
                param.PageIndex = 0;
                param.RowPerPage = int.MaxValue;

                ResponseData response = this.PostAPI(
                    URL_API.CHAMCONGNHANSUDUAN_NEW_GETLIST,
                    param
                );

                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(
                    response.Data.ToString()
                );

                var result = JsonConvert.DeserializeObject<List<MODELChamCongNhanSuDuAn_Grid>>(
                    dataResult.Data.ToString()
                ) ?? new List<MODELChamCongNhanSuDuAn_Grid>();

                // 08/12: lọc tới 1 người khi bấm ở cột «Nhân sự» (dữ liệu đã lấy hết từ API → lọc tại đây, không đổi SP)
                if (param.NhanSuId.HasValue)
                {
                    result = result.Where(x => x.NhanSuId == param.NhanSuId).ToList();
                }

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);

                // Gán tổng số bản ghi từ API
                dataSourceResult.Total = param.NhanSuId.HasValue ? result.Count : dataResult.TotalRow;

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
        public ActionResult ShowUpdatePopup(GetThongTinChamCongPost param)
        {
            try
            {
                var obj = new PostChamCongNhanSuDuAnRequest();
                ResponseData response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_GETBYPOST, param);
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChamCongNhanSuDuAnRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/ChamCongNhanSuDuAn/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public ActionResult ShowViewPopup(GetThongTinChamCongPost param)
        {
            try
            {
                var obj = new PostChamCongNhanSuDuAnRequest();
                ResponseData response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_GETBYPOST, param);
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChamCongNhanSuDuAnRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/ChamCongNhanSuDuAn/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpPost]
        public JsonResult Post(PostChamCongNhanSuDuAnRequest param)
        {
            try
            {
                param.CongViecs = JsonConvert.DeserializeObject<List<PostChamCongNhanSuDuAn_CongViecRequest>>(param.DataCongViecs);
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_INSERTORUPDATE, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = true });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi cập nhật thông tin: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete([FromBody] List<GetThongTinChamCongPost> param)
        {
            try
            {
                ResponseData response = this.PostAPI(
                    URL_API.CHAMCONGNHANSUDUAN_DELETELIST,
                    param
                );

                return Json(new
                {
                    IsSuccess = response.Status,
                    Message = response.Message,
                    Data = ""
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi xóa thông tin: " + ex.Message,
                    Data = ""
                });
            }
        }

        [HttpPost]
        public JsonResult Delete_ChamCong([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_CHAMCONG_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public IActionResult BangChamCongExportExcel(GetThongTinChamCongRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                param.PageIndex = 0;
                param.RowPerPage = int.MaxValue;

                response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_BANGCHAMCONG_EXPORT, param);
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


        [HttpPost]
        public JsonResult UpdateChamCongGrid([FromBody] MODELChamCongNhanSuDuAn_Grid dataGrid)
        {
            try
            {
                if (dataGrid == null)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Dữ liệu chấm công không hợp lệ!",
                        Data = false
                    });
                }

                if (dataGrid.ChamCongId == null ||
                    (Guid)dataGrid.ChamCongId == Guid.Empty)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Không tìm thấy thông tin chấm công!",
                        Data = false
                    });
                }

                if (!ModelState.IsValid)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = CommonFunc.GetModelState(ModelState),
                        Data = false
                    });
                }

                PostChamCongNhanSuDuAnRequest param = new PostChamCongNhanSuDuAnRequest();

                param.Id = (Guid)dataGrid.ChamCongId;
                param.DuAnId = dataGrid.DuAnId;
                param.DuAn = dataGrid.DuAn;

                param.NhanSuId = dataGrid.NhanSuId;
                param.MaNhanSu = dataGrid.MaNhanSu;
                param.HoTen = dataGrid.HoTen;

                param.NoiLamViecId = dataGrid.NoiLamViecId;
                param.NoiLamViec = dataGrid.NoiLamViec;
                param.NgayChamCong = dataGrid.NgayChamCong;
                param.XoaKemChungTu = dataGrid.XoaKemChungTu;   // 06/12/2026 — đã xác nhận xoá số kèm chứng từ
                param.LyDoSauChi = dataGrid.LyDoSauChi;         // 07/12/2026 — lý do sửa tháng đã chốt / chi

                param.CongViecs = new List<PostChamCongNhanSuDuAn_CongViecRequest>
                {
                    new PostChamCongNhanSuDuAn_CongViecRequest
                    {
                        Id = dataGrid.Id,
                        ChamCongId = dataGrid.ChamCongId,

                        CongViecId = dataGrid.CongViecId,
                        CongViec = dataGrid.CongViec,

                        TGian = dataGrid.TGian,
                        Loai = dataGrid.Loai,
                        NoiDung = dataGrid.NoiDung,
                        KLuong = dataGrid.KLuong,

                        OT_TGian = dataGrid.OT_TGian,
                        OT_Loai = dataGrid.OT_Loai,
                        OT_NoiDung = dataGrid.OT_NoiDung,
                        OT_KLuong = dataGrid.OT_KLuong,

                        DinhMuc = dataGrid.DinhMuc,
                        DonVi = dataGrid.DonVi,
                        DonVi_GioCong = dataGrid.DonVi_GioCong,

                        TienThuongThem = dataGrid.TienThuongThem,
                        MucCong = dataGrid.MucCong
                    }
                };

                ResponseData response = this.PostAPI(
                    URL_API.CHAMCONGNHANSUDUAN_INSERTORUPDATE,
                    param
                );

                if (response == null || !response.Status)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = response?.Message ?? "Lưu chấm công thất bại!",
                        Data = false
                    });
                }

                return Json(new
                {
                    IsSuccess = true,
                    Message = "Cập nhật chấm công thành công!",
                    Data = true
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi cập nhật thông tin: " + ex.Message,
                    Data = false
                });
            }
        }


        // 12/12/2026 (chủ dự án «Làm Đợt 4»): bỏ GetListChamCongGrid (dữ liệu giả, không nơi nào gọi) + view cũ Views/ChamCongNhanSuDuAn/Index.cshtml (Index trả IndexNew).

        public ActionResult GetListDuAnByNhanSuChinhLyId_Combobox(GetAllRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_DUANBYALLNHANSUCHINHLY_GETFORCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetListNoiLamViecByDuAnId_Combobox(GetByIdRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.CHAMCONGNHANSUDUAN_NOILAMVIECBYDUAN_GETFORCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}

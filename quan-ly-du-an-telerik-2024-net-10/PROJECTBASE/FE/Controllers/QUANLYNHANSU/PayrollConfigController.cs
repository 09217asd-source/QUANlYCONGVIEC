using FE.Constants;
using FE.Models;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.PAYROLL.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class PayrollConfigController : BaseController<PayrollConfigController>
    {
        // 03/12/2026: màn «Cấu hình lương» không dùng riêng nữa — chức năng chuyển vào Sổ lương, sheet «Cấu hình lương tháng» (cùng dữ liệu, cùng hộp thoại sửa).
        // Các hàm dữ liệu (GetListPaging, SaveConfig, Delete, PayrollConfigDialog…) GIỮ NGUYÊN để sheet mới dùng.
        public IActionResult Index()
        {
            return Redirect("/KeToan/SoLuong?sheet=chl");
        }
        public IActionResult IndexCu()
        {
            var model = new PayrollConfigModel
            {
                Nam = DateTime.Now.Year,
                Thang = DateTime.Now.Month,
                SoNgayCongChuan = 26,
                TyLeBhxhNld = 0.08m,
                TyLeBhytNld = 0.015m,
                TyLeBhtnNld = 0.01m,
                TyLeBhxhDv = 0.175m,
                TyLeBhytDv = 0.03m,
                TyLeBhtnDv = 0.01m,
                TyLeKpcdDv = 0.02m,
                HeSoOtNgayThuong = 1.5m,
                HeSoOtNgayNghi = 2.0m,
                HeSoOtNgayLe = 3.0m,
                GiamTruBanThan = 11000000,
                GiamTruNguoiPhuThuoc = 4400000,
                TyLeThuViec = 0.85m,
                ChuyenCanMacDinh = 500000
            };
            return View("~/Views/QuanLyNhanSu/PayrollConfig/Index.cshtml", model);
        }
        [HttpPost]
        public IActionResult GetListPaging([DataSourceRequest] DataSourceRequest request, PostPayrollGetListPagingRequest param)
        {
            try
            {
                param.PageIndex = request.Page <= 0 ? 1 : request.Page;
                param.RowPerPage = request.PageSize <= 0 ? 20 : request.PageSize;
                param.Keyword = string.IsNullOrWhiteSpace(param.Keyword) ? string.Empty : param.Keyword.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_GETLISTCONFIG, param);

                if (response != null && response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    var result = JsonConvert.DeserializeObject<List<PayrollConfigModel>>(dataResult.Data.ToString());

                    return Json(new DataSourceResult
                    {
                        Data = result,
                        Total = dataResult.TotalRow
                    });
                }

                return Json(new DataSourceResult
                {
                    Data = new List<PayrollConfigModel>(),
                    Total = 0
                });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Data = new List<PayrollConfigModel>(),
                    Total = 0,
                    Errors = ex.Message
                });
            }
        }
        [HttpGet]
        public IActionResult GetById(Guid id)
        {
            PayrollConfigModel obj = new PayrollConfigModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_GETCONFIGBYID, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PayrollConfigModel>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }

            return Json(obj);

        }

        [HttpPost]
        public IActionResult SaveConfig([FromBody] PostPayrollConfigRequest request)
        {
            try
            {
                if (request == null)
                {
                    return Json(new
                    {
                        success = false,
                        error = true,
                        message = "Dữ liệu gửi lên không hợp lệ.",
                        data = (object)null
                    });
                }

                if (request.Nam <= 0)
                {
                    return Json(new
                    {
                        success = false,
                        error = true,
                        message = "Năm không hợp lệ.",
                        data = (object)null
                    });
                }

                if (request.Thang < 1 || request.Thang > 12)
                {
                    return Json(new
                    {
                        success = false,
                        error = true,
                        message = "Tháng phải từ 1 đến 12.",
                        data = (object)null
                    });
                }

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_SAVECONFIG, request);

                if (response == null)
                {
                    return Json(new
                    {
                        success = false,
                        error = true,
                        message = "Không nhận được phản hồi từ hệ thống.",
                        data = (object)null
                    });
                }

                if (response.Status)
                {
                    object data = null;

                    if (response.Data != null)
                    {
                        try
                        {
                            var raw = response.Data.ToString();
                            data = string.IsNullOrWhiteSpace(raw)
                                ? response.Data
                                : JsonConvert.DeserializeObject<object>(raw);
                        }
                        catch
                        {
                            data = response.Data;
                        }
                    }

                    return Json(new
                    {
                        success = true,
                        error = false,
                        message = string.IsNullOrWhiteSpace(response.Message)
                            ? "Lưu dữ liệu thành công."
                            : response.Message,
                        data = data
                    });
                }

                return Json(new
                {
                    success = false,
                    error = true,
                    message = string.IsNullOrWhiteSpace(response.Message)
                        ? "Không lưu được dữ liệu."
                        : response.Message,
                    data = (object)null
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    success = false,
                    error = true,
                    message = ex.Message,
                    data = (object)null
                });
            }
        }
        [HttpPost]
        public IActionResult Delete(Guid id)
        {
            object obj = new object();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_DELETECONFIG, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<object>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj);
        }

        [HttpGet]
        public IActionResult GetFactors(Guid cauHinhLuongId)
        {
            List<PayrollConfigFactorModel> obj = new List<PayrollConfigFactorModel>();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_GETFACTORS, new GetByIdRequest { Id = cauHinhLuongId });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<List<PayrollConfigFactorModel>>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj);
        }

        [HttpPost]
        public IActionResult SaveFactor(PayrollConfigFactorModel request)
        {
            object obj = new object();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_SAVEFACTOR, request);

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<object>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj);
        }

        [HttpPost]
        public IActionResult DeleteFactor(Guid id)
        {

            object obj = new object();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLL_DELETEFACTOR, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<object>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj);

        }
        [HttpGet]
        public IActionResult PayrollConfigDialog(Guid? id, int? nam, int? thang)
        {
            PayrollConfigModel obj = new PayrollConfigModel();

            try
            {
                if (id.HasValue && id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(
                        URL_API.THONGTINNHANSU_PAYROLL_GETCONFIGBYID,
                        new GetByIdRequest { Id = id }
                    );

                    if (response != null && response.Status && response.Data != null)
                    {
                        obj = JsonConvert.DeserializeObject<PayrollConfigModel>(response.Data.ToString());
                    }
                }
                else
                {
                    obj.Nam = nam ?? DateTime.Now.Year;
                    obj.Thang = thang ?? DateTime.Now.Month;
                }
            }
            catch (Exception ex)
            {
                // nên log nếu có logger
                obj.Nam = nam ?? DateTime.Now.Year;
                obj.Thang = thang ?? DateTime.Now.Month;
            }

            ViewBag.ViewId = Guid.NewGuid().ToString("N");
            return PartialView("~/Views/QuanLyNhanSu/PayrollConfig/_PayrollConfigFormDialog.cshtml", obj);
        }


    }
}

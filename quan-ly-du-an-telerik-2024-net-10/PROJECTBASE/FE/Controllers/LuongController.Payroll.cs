using FE.Constants;
using FE.Helpers;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.HETHONG;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers
{
    public partial class LuongController
    {

        // 13/12/2026 — hướng B: mã nguồn PayrollController dời vào LuongController (phân hệ Lương). Đường dẫn cũ /Luong/* chuyển tiếp ở PayrollController.cs.
        // Màn cũ /Luong/QuanLyLuong (Quản lý lương) → /Luong/QuanLyLuong. Quyền dữ liệu lương: QuyenDuLieuLuong() (LuongController.Payroll.Quyen.cs).
        ICacheService _cacheService = new InMemoryCache();

        // Màn cũ «Quản lý lương» (trước là /Luong/QuanLyLuong, còn nhúng ở phân hệ Kế toán «Lương & các khoản trích», đọc ?tab=) — giữ nguyên view.
        public IActionResult QuanLyLuong()
        {
            return View("~/Views/QuanLyNhanSu/Payroll/Index.cshtml", QuyenDuLieuLuong());
        }
        public IActionResult Luong()
        {

            return PartialView("~/Views/QuanLyNhanSu/Payroll/Luong.cshtml", QuyenDuLieuLuong());
        }
        public IActionResult TongHop()
        {

            return PartialView("~/Views/QuanLyNhanSu/Payroll/TongHop.cshtml", QuyenDuLieuLuong());
        }
        public IActionResult PCChiaMuc()
        {

            return PartialView("~/Views/QuanLyNhanSu/Payroll/PCChiaMuc.cshtml", QuyenDuLieuLuong());
        }
        public IActionResult BaoHiem()
        {

            return PartialView("~/Views/QuanLyNhanSu/Payroll/BaoHiem.cshtml", QuyenDuLieuLuong());
        }

        // Thuế TNCN: trang đầy đủ (dùng chung dữ liệu lương GetListPaging), tính thuế luỹ tiến client-side.
        public IActionResult ThueTNCN()
        {
            return View("~/Views/QuanLyNhanSu/Payroll/ThueTNCN.cshtml", QuyenDuLieuLuong());
        }

        #region Qua trinh tang luong
        public IActionResult QuaTrinhTangLuong()
        {

            return PartialView("~/Views/QuanLyNhanSu/Payroll/QuaTrinhTangLuong.cshtml", QuyenDuLieuLuong());
        }
        [HttpPost]
        public IActionResult GetSalaryScaleSheet(
    [FromBody] PostSalaryScaleRequest request)
        {
            try
            {
                request ??= new PostSalaryScaleRequest();

                if (!request.NgayApDung.HasValue)
                {
                    request.NgayApDung = DateTime.Today;
                }

                ResponseData response = this.PostAPI(
                    URL_API.THONGTINNHANSU_THANGBANGLUONG_SHEET,
                    request
                );

                if (response == null)
                {
                    return Json(new BaseResponse<SalaryScaleSheetVm>
                    {
                        Error = true,
                        Message = "Không nhận được phản hồi từ API.",
                        Data = CreateEmptySalaryScaleSheet(
                            request.NgayApDung
                        )
                    });
                }

                if (response.Data == null)
                {
                    return Json(new BaseResponse<SalaryScaleSheetVm>
                    {
                        Error = true,
                        Message =
                            string.IsNullOrWhiteSpace(response.Message)
                                ? "API không trả về dữ liệu thang bảng lương."
                                : response.Message,

                        Data = CreateEmptySalaryScaleSheet(
                            request.NgayApDung
                        )
                    });
                }

                SalaryScaleSheetVm data =
                    DeserializeSalaryScaleSheet(
                        response.Data,
                        request.NgayApDung
                    );

                if (data.Header == null)
                {
                    data.Header = new SalaryScaleHeaderModel
                    {
                        NgayApDung = request.NgayApDung
                    };
                }

                if (!data.Header.NgayApDung.HasValue)
                {
                    data.Header.NgayApDung =
                        request.NgayApDung;
                }

                data.Rows ??=
                    new List<SalaryScaleRowModel>();

                return Json(new BaseResponse<SalaryScaleSheetVm>
                {
                    Error = false,
                    Message =
                        data.Rows.Count > 0
                            ? "Lấy dữ liệu thang bảng lương thành công."
                            : (
                                string.IsNullOrWhiteSpace(response.Message)
                                    ? "Không tìm thấy thang bảng lương tại thời điểm đã chọn."
                                    : response.Message
                            ),

                    Data = data
                });
            }
            catch (Exception ex)
            {
                return Json(new BaseResponse<SalaryScaleSheetVm>
                {
                    Error = true,
                    Message =
                        "Lỗi xử lý dữ liệu thang bảng lương: " +
                        ex.Message,

                    Data = CreateEmptySalaryScaleSheet(
                        request?.NgayApDung
                    )
                });
            }
        }
        private static SalaryScaleSheetVm CreateEmptySalaryScaleSheet(
    DateTime? ngayApDung)
        {
            return new SalaryScaleSheetVm
            {
                Header = new SalaryScaleHeaderModel
                {
                    NgayApDung =
                        ngayApDung?.Date ??
                        DateTime.Today
                },

                Rows = new List<SalaryScaleRowModel>()
            };
        }
        private static SalaryScaleSheetVm DeserializeSalaryScaleSheet(
    object responseData,
    DateTime? ngayApDung)
        {
            if (responseData == null)
            {
                return CreateEmptySalaryScaleSheet(
                    ngayApDung
                );
            }

            /*
             * PostAPI thường trả Data dưới dạng:
             * - JObject/JToken;
             * - chuỗi JSON;
             * - hoặc object đã deserialize.
             */
            var json = responseData is string stringData
                ? stringData
                : JsonConvert.SerializeObject(responseData);

            if (string.IsNullOrWhiteSpace(json))
            {
                return CreateEmptySalaryScaleSheet(
                    ngayApDung
                );
            }

            /*
             * Trường hợp Data là chuỗi JSON bị serialize thêm một lớp:
             * "\"{\\\"Header\\\":...,\\\"Rows\\\":...}\""
             */
            if (
                json.StartsWith("\"") &&
                json.EndsWith("\"")
            )
            {
                try
                {
                    json =
                        JsonConvert.DeserializeObject<string>(json)
                        ?? json;
                }
                catch
                {
                    // Giữ nguyên JSON để xử lý tiếp.
                }
            }

            /*
             * Trường hợp API trả trực tiếp SalaryScaleSheetVm.
             */
            var directData =
                JsonConvert.DeserializeObject<SalaryScaleSheetVm>(
                    json
                );

            if (
                directData?.Header != null ||
                directData?.Rows != null
            )
            {
                directData.Rows ??=
                    new List<SalaryScaleRowModel>();

                return directData;
            }

            /*
             * Trường hợp API trả BaseResponse<SalaryScaleSheetVm>:
             * {
             *     "Error": false,
             *     "Message": "...",
             *     "Data": {
             *         "Header": {},
             *         "Rows": []
             *     }
             * }
             */
            var wrappedData =
                JsonConvert.DeserializeObject<
                    BaseResponse<SalaryScaleSheetVm>
                >(json);

            if (wrappedData?.Data != null)
            {
                wrappedData.Data.Rows ??=
                    new List<SalaryScaleRowModel>();

                return wrappedData.Data;
            }

            return CreateEmptySalaryScaleSheet(
                ngayApDung
            );
        }
        ////public IActionResult GetReportQTTL([FromBody] PostPayrollGetListPagingRequest request)
        ////{
        ////    ResponseData response =
        ////       this.PostAPI(URL_API.THONGTINNHANSU_TANGLUONG_GETREPORT, request);
        ////    var data = JsonConvert.DeserializeObject<List<QuaTrinhTangLuongReportModel>>(
        ////      response.Data.ToString()) ?? new List<QuaTrinhTangLuongReportModel>();
        ////    return Json(data);
        ////}

        [HttpPost]
        public IActionResult GetReportQTTL(
    [FromBody] PostPayrollGetListPagingRequest request
)
        {
            try
            {
                request ??= new PostPayrollGetListPagingRequest
                {
                    PageIndex = 1,
                    RowPerPage = 1000
                };

                ResponseData response = this.PostAPI(
                    URL_API.THONGTINNHANSU_TANGLUONG_GETREPORT,
                    request
                );

                if (response == null)
                {
                    return Json(new
                    {
                        error = true,
                        message = "Không nhận được phản hồi từ API.",
                        data = new List<QuaTrinhTangLuongReportModel>()
                    });
                }

                if (!response.Status)
                {
                    return Json(new
                    {
                        error = true,
                        message = string.IsNullOrWhiteSpace(response.Message)
                            ? "API không tải được quá trình tăng lương."
                            : response.Message,
                        data = new List<QuaTrinhTangLuongReportModel>()
                    });
                }

                var data = DeserializeReportRows(
                    response.Data
                );

                return Json(new
                {
                    error = false,
                    message = data.Count > 0
                        ? $"Đã tải {data.Count} dòng quá trình lương."
                        : "Không có dữ liệu phù hợp.",
                    data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    error = true,
                    message =
                        "Lỗi tải quá trình tăng lương: " +
                        ex.Message,
                    data = new List<QuaTrinhTangLuongReportModel>()
                });
            }
        }

        private static List<QuaTrinhTangLuongReportModel>
            DeserializeReportRows(object responseData)
        {
            if (responseData == null)
            {
                return new List<QuaTrinhTangLuongReportModel>();
            }

            var json = responseData is string text
                ? text
                : JsonConvert.SerializeObject(responseData);

            if (string.IsNullOrWhiteSpace(json))
            {
                return new List<QuaTrinhTangLuongReportModel>();
            }

            if (
                json.StartsWith("\"") &&
                json.EndsWith("\"")
            )
            {
                try
                {
                    json =
                        JsonConvert.DeserializeObject<string>(json)
                        ?? json;
                }
                catch
                {
                    // Tiếp tục xử lý JSON gốc.
                }
            }

            var directRows =
                JsonConvert.DeserializeObject<
                    List<QuaTrinhTangLuongReportModel>
                >(json);

            if (directRows != null)
            {
                return directRows;
            }

            var wrapped =
                JsonConvert.DeserializeObject<
                    BaseResponse<
                        List<QuaTrinhTangLuongReportModel>
                    >
                >(json);

            return wrapped?.Data
                ?? new List<QuaTrinhTangLuongReportModel>();
        }
        public IActionResult GetNhanSuLuongInfo(Guid nhanSuId)
        {
            ResponseData response =
               this.PostAPI(URL_API.THONGTINNHANSU_TANGLUONG_INFO, new { Id = nhanSuId });
            var data = JsonConvert.DeserializeObject<NhanSuLuongInfoModel>(
              response.Data.ToString()) ?? new NhanSuLuongInfoModel();
            return Json(data);
        }
        [HttpGet]
        public IActionResult GetQTTLDetail(Guid id)
        {
            ResponseData response =
             this.PostAPI(URL_API.THONGTINNHANSU_TANGLUONG_GETBYID, new { Id = id });
            var data = JsonConvert.DeserializeObject<QuaTrinhBacLuongModel>(
              response.Data.ToString()) ?? new QuaTrinhBacLuongModel();
            return Json(data);

        }
        public IActionResult PopupQTTL(Guid? id, Guid? nhanSuId)
        {
            var model = new QuaTrinhBacLuongModel();

            if (id.HasValue && id.Value != Guid.Empty)
            {
                ResponseData response =
              this.PostAPI(URL_API.THONGTINNHANSU_TANGLUONG_GETBYID, new { Id = id });
                model = JsonConvert.DeserializeObject<QuaTrinhBacLuongModel>(
                  response.Data.ToString()) ?? new QuaTrinhBacLuongModel();
            }
            else if (nhanSuId.HasValue)
            {
                model.NhanSuId = nhanSuId.Value;
                model.TuNgay = DateTime.Today;
                model.BacLuong = 1;
            }

            return PartialView("~/Views/QuanLyNhanSu/Payroll/QuaTrinhTangLuongPopup.cshtml", model);
        }


        [HttpPost]
        public JsonResult SaveQTTL([FromBody] PostQuaTrinhBacLuongSaveRequest request)
        {
            StoreResultModel obj = new StoreResultModel();
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TANGLUONG_SAVE, request);

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());

            }
            return Json(obj);
        }


        [HttpPost]
        public JsonResult DeleteQTTL([FromBody] GetByIdRequest request)
        {
            StoreResultModel obj = new StoreResultModel();
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TANGLUONG_DELETE, request);

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());

            }
            return Json(obj);
        }

        /* ==== Điều chỉnh có đánh dấu + phục hồi số liệu lương (nguyên tắc) ==== */
        [HttpPost]
        public JsonResult LuuDieuChinh([FromBody] PostLuongDieuChinhRequest request)
        {
            if (request == null)
                return Json(new { success = false, message = "Thiếu dữ liệu." });
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_DIEUCHINH_SAVE, request);
            return Json(new { success = response != null && response.Status, message = response?.Message ?? "" });
        }

        [HttpPost]
        public JsonResult PhucHoiDieuChinh([FromBody] PostLuongPhucHoiRequest request)
        {
            if (request == null)
                return Json(new { success = false, message = "Thiếu dữ liệu." });
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_DIEUCHINH_RESTORE, request);
            return Json(new { success = response != null && response.Status, message = response?.Message ?? "" });
        }

        #endregion


        #region Thang bang luong
        public IActionResult ThangBangLuong()
        {

            return PartialView("~/Views/QuanLyNhanSu/Payroll/ThangBangLuong.cshtml");
        }


        [HttpPost]
        public IActionResult ThangBangLuongPartial([FromBody] PostSalaryScaleRequest request)
        {
            ResponseData response =
               this.PostAPI(URL_API.THONGTINNHANSU_THANGBANGLUONG_SHEET, request);


            if (response == null || response.Data == null)
            {
                return PartialView(
                    "~/Views/QuanLyNhanSu/Payroll/ThangBangLuongPartial.cshtml",
                    new SalaryScaleSheetVm()
                );
            }
            var data = JsonConvert.DeserializeObject<SalaryScaleSheetVm>(
               response.Data.ToString()) ?? new SalaryScaleSheetVm();
            return PartialView(
                "~/Views/QuanLyNhanSu/Payroll/ThangBangLuongPartial.cshtml",
                data ?? new SalaryScaleSheetVm()
            );
        }


        [HttpGet]
        public IActionResult GetVTVL(Guid? id)
        {
            var model = new SalaryScaleVtvlModel
            {
                Bac1 = 1M,
                MucTangMoiBac = 0.05M,
                SoBacLuong = 7
            };

            ResponseData response = this.PostAPI(
                URL_API.THONGTINNHANSU_THANGBANGLUONG_GETBYID,
                new
                {
                    Id = id
                });

            if (response.Status && response.Data != null)
            {
                model =
                    JsonConvert.DeserializeObject<SalaryScaleVtvlModel>(
                        response.Data.ToString())
                    ?? model;
            }

            model.ChucVuIds ??= new List<Guid>();
            model.DanhSachChucVuOptions ??=
                new List<SalaryScaleChucVuOptionModel>();

            return PartialView(
                "~/Views/QuanLyNhanSu/Payroll/_CreateOrEditVTVL.cshtml",
                model);
        }
        [HttpPost]
        public JsonResult SaveVTVL(
    [FromBody] SalaryScaleVtvlModel request)
        {
            if (request == null)
            {
                return Json(new StoreResultModel
                {
                    Success = false,
                    Message = "Dữ liệu gửi lên không hợp lệ."
                });
            }

            try
            {
                ResponseData response = this.PostAPI(
                    URL_API.THONGTINNHANSU_THANGBANGLUONG_SAVE,
                    request);

                if (!response.Status || response.Data == null)
                {
                    return Json(new StoreResultModel
                    {
                        Success = false,
                        Message = string.IsNullOrWhiteSpace(response.Message)
                            ? "Không thể lưu vị trí việc làm."
                            : response.Message
                    });
                }

                /*
                 * Trường hợp API trả trực tiếp StoreResultModel.
                 */
                var result =
                    JsonConvert.DeserializeObject<StoreResultModel>(
                        response.Data.ToString());

                if (result != null)
                {
                    return Json(result);
                }

                /*
                 * Trường hợp API trả BaseResponse<StoreResultModel>.
                 */
                var apiResponse =
                    JsonConvert.DeserializeObject<
                        BaseResponse<StoreResultModel>>(
                        response.Data.ToString());

                return Json(
                    apiResponse?.Data ??
                    new StoreResultModel
                    {
                        Success = false,
                        Message = apiResponse?.Message ??
                                  "API không trả về kết quả lưu."
                    });
            }
            catch (Exception ex)
            {
                return Json(new StoreResultModel
                {
                    Success = false,
                    Message = ex.Message
                });
            }
        }

        [HttpPost]
        public JsonResult DeleteVTVL(Guid id)
        {
            StoreResultModel obj = new StoreResultModel();
            try
            {

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_THANGBANGLUONG_DELETE, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());

                    }
                }

            }
            catch (Exception ex)
            {

            }
            return Json(obj);
        }
        #endregion

        #region ca nhan dashboard
        public IActionResult DashBoardCongViec()
        {
            ReminderAdvancedDashboardVm data = new ReminderAdvancedDashboardVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync,
                new GetAllRequest()
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new ReminderAdvancedDashboardVm()
                });
            }
            string cacheInfo = InfoHienHanh(_cacheService.Get<string>(User.Identity.Name + "_info"));   // 06/12: làm thay → người được làm thay
            var userId = Guid.Empty;
            if (!string.IsNullOrEmpty(cacheInfo))
            {
                var taiKhoan = JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                userId = taiKhoan.Id;
            }
            ViewBag.UserId = userId;
            data = JsonConvert.DeserializeObject<ReminderAdvancedDashboardVm>(response.Data.ToString())
                   ?? new ReminderAdvancedDashboardVm();

            return PartialView("~/Views/DashBoard/DashBoardCongViec/Index.cshtml", data);
        }
        public IActionResult CaNhan()
        {
            return PartialView("~/Views/QuanLyNhanSu/Payroll/CaNhan.cshtml");
        }
        public IActionResult ReminderStats()
        {

            ReminderAdvancedDashboardVm data = new ReminderAdvancedDashboardVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync,
                new GetAllRequest()
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new ReminderAdvancedDashboardVm()
                });
            }

            data = JsonConvert.DeserializeObject<ReminderAdvancedDashboardVm>(response.Data.ToString())
                   ?? new ReminderAdvancedDashboardVm();

            return PartialView("~/Views/DuAn/QuanLyCongViec/Reminder/_ReminderStats.cshtml", data);
        }
        [HttpPost]
        public ActionResult GetDashboard(int? nam, int? thang)
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_CANHAN_DASHBOARD,
                new PostLuongCaNhanGetListPagingRequest
                {
                    Nam = nam,
                    Thang = thang

                });

            if (response == null || response.Data == null)
            {
                return Json(new PersonalDashboardModel()); // hoặc Json(null)
            }

            var result = JsonConvert.DeserializeObject<PersonalDashboardModel>(response.Data.ToString());
            return Json(result);
        }


        [HttpPost]
        public ActionResult GetChart(int? nam)
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_CANHAN_CHART, new PostLuongCaNhanGetListPagingRequest
            {
                Nam = nam

            });

            if (response == null || response.Data == null)
            {
                return Json(new List<PersonalDashboardChartModel>()); // hoặc Json(null)
            }

            var result = JsonConvert.DeserializeObject<List<PersonalDashboardChartModel>>(response.Data.ToString());
            return Json(result);
        }


        #endregion

        #region Luong co ban
        public IActionResult LuongCoBan()
        {
            return PartialView("~/Views/QuanLyNhanSu/Payroll/LuongCoBan.cshtml", QuyenDuLieuLuong());
        }
        [HttpPost]
        public IActionResult ReadLuongCoBan(
          [DataSourceRequest] DataSourceRequest request,
          PostCauHinhLuongNhanSuGetListRequest param)
        {
            param.PageIndex = request.Page <= 0 ? 1 : request.Page;
            param.RowPerPage = request.PageSize <= 0 ? 200 : request.PageSize;



            ResponseData response =
                this.PostAPI(URL_API.THONGTINNHANSU_LUONGCOBAN_GETLIST, param);

            if (response == null || response.Data == null)
            {
                return Json(new DataSourceResult
                {
                    Data = new List<HRCauHinhLuongNhanSuModel>(),
                    Total = 0
                });
            }

            var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(
                response.Data.ToString());

            var data = JsonConvert.DeserializeObject<List<HRCauHinhLuongNhanSuModel>>(
                paging.Data.ToString()) ?? new List<HRCauHinhLuongNhanSuModel>();

            return Json(new DataSourceResult
            {
                Data = data,
                Total = paging.TotalRow
            });
        }

        [HttpPost]
        public JsonResult UpdateCauHinhLuongNhanSu(PostCauHinhLuongNhanSuUpdateRequest param)
        {
            try
            {

                ResponseData response =
                    this.PostAPI(URL_API.THONGTINNHANSU_LUONGCOBAN_UPDATE, param);

                if (param == null || param.NhanSuId == Guid.Empty)
                {
                    return Json(new
                    {
                        Error = true,
                        Message = "Dữ liệu cập nhật không hợp lệ."
                    });
                }


                return Json(new
                {
                    IsSuccess = true,
                    Message = response.Message ?? "Dữ liệu cập nhật không hợp lệ.",
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Dữ liệu cập nhật không hợp lệ: " + ex.Message,
                    Data = ""
                });
            }
        }


        #endregion

        #region TangCaThang

        public IActionResult TangCaThang()
        {
            return PartialView("~/Views/QuanLyNhanSu/Payroll/TangCaThang.cshtml", QuyenDuLieuLuong());
        }

        [HttpPost]
        public IActionResult ReadTangCaThang(
            [DataSourceRequest] DataSourceRequest request,
            PostTangCaGetListPagingRequest param)
        {
            param.PageIndex = request.Page <= 0 ? 1 : request.Page;
            param.RowPerPage = request.PageSize <= 0 ? 200 : request.PageSize;

            if (!param.Nam.HasValue || param.Nam <= 0)
                param.Nam = DateTime.Now.Year;

            if (!param.Thang.HasValue || param.Thang <= 0)
                param.Thang = DateTime.Now.Month;

            ResponseData response =
                this.PostAPI(URL_API.THONGTINNHANSU_TANGCATHANG_GETLIST, param);

            if (response == null || response.Data == null)
            {
                return Json(new DataSourceResult
                {
                    Data = new List<TangCaThangModel>(),
                    Total = 0
                });
            }

            var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(
                response.Data.ToString());

            var data = JsonConvert.DeserializeObject<List<TangCaThangModel>>(
                paging.Data.ToString()) ?? new List<TangCaThangModel>();

            return Json(new DataSourceResult
            {
                Data = data,
                Total = paging.TotalRow
            });
        }

        [HttpPost]
        public JsonResult CalculateTangCa(PostTangCaGetListPagingRequest param)
        {
            try
            {
                if (!param.Nam.HasValue || param.Nam <= 0)
                    param.Nam = DateTime.Now.Year;

                if (!param.Thang.HasValue || param.Thang <= 0)
                    param.Thang = DateTime.Now.Month;

                ResponseData response =
                    this.PostAPI(URL_API.THONGTINNHANSU_TANGCATHANG_CACULATE, param);

                if (response == null || !response.Status)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = response?.Message ?? "Không tính được phụ cấp làm thêm giờ.",
                        Data = ""
                    });
                }

                return Json(new
                {
                    IsSuccess = true,
                    Message = response.Message ?? "Tính phụ cấp làm thêm giờ thành công.",
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi tính phụ cấp làm thêm giờ: " + ex.Message,
                    Data = ""
                });
            }
        }

        [HttpPost]
        public JsonResult ApproveTangCa(Guid? id)
        {
            try
            {
                if (!id.HasValue || id.Value == Guid.Empty)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Không xác định được dữ liệu cần duyệt.",
                        Data = ""
                    });
                }

                ResponseData response =
                    this.PostAPI(URL_API.THONGTINNHANSU_TANGCATHANG_APPROVE, new { Id = id.Value });

                if (response == null || !response.Status)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = response?.Message ?? "Không duyệt được dữ liệu.",
                        Data = ""
                    });
                }

                return Json(new
                {
                    IsSuccess = true,
                    Message = response.Message ?? "Duyệt phụ cấp làm thêm giờ thành công.",
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi duyệt phụ cấp làm thêm giờ: " + ex.Message,
                    Data = ""
                });
            }
        }

        [HttpPost]
        public JsonResult DeleteTangCa(Guid? id)
        {
            try
            {
                if (!id.HasValue || id.Value == Guid.Empty)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Không xác định được dữ liệu cần xóa.",
                        Data = ""
                    });
                }

                ResponseData response =
                    this.PostAPI(URL_API.THONGTINNHANSU_TANGCATHANG_DELETE, new { Id = id.Value });

                if (response == null || !response.Status)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = response?.Message ?? "Không xóa được dữ liệu.",
                        Data = ""
                    });
                }

                return Json(new
                {
                    IsSuccess = true,
                    Message = response.Message ?? "Xóa phụ cấp làm thêm giờ thành công.",
                    Data = response.Data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi xóa phụ cấp làm thêm giờ: " + ex.Message,
                    Data = ""
                });
            }
        }

        #endregion

        #region GioCong
        public IActionResult GioCong(int? LoaiNhanVienId)
        {
            ViewBag.LoaiNhanVienId = LoaiNhanVienId;
            return PartialView("~/Views/QuanLyNhanSu/Payroll/GioCong.cshtml", QuyenDuLieuLuong());
        }
        [HttpPost]
        public IActionResult ThongKeSoGioCong_Read(
    [DataSourceRequest] DataSourceRequest request,
    GetListThongKeSoGioCongRequest param)
        {
            param.PageIndex = request.Page;
            param.RowPerPage = request.PageSize;



            if (param.Nam.HasValue && param.Thang.HasValue)
            {
                param.TuNgay = new DateTime(
                    param.Nam.Value,
                    param.Thang.Value,
                    1);

                param.DenNgay = new DateTime(
                    param.Nam.Value,
                    param.Thang.Value,
                    DateTime.DaysInMonth(
                        param.Nam.Value,
                        param.Thang.Value));
            }
            else if (!param.TuNgay.HasValue || !param.DenNgay.HasValue)
            {
                var today = DateTime.Today;

                param.TuNgay = new DateTime(today.Year, today.Month, 1);
                param.DenNgay = new DateTime(
                    today.Year,
                    today.Month,
                    DateTime.DaysInMonth(today.Year, today.Month));
            }
            ResponseData response =
                this.PostAPI(URL_API.THONGTINNHANSU_CHAMCONG_GETLIST, param);

            if (response == null || response.Data == null)
            {
                return Json(new DataSourceResult());
            }

            var paging =
                JsonConvert.DeserializeObject<GetListPagingResponse>(
                    response.Data.ToString());

            var data =
                JsonConvert.DeserializeObject<List<MODELThongKeSoGioCong>>(
                    paging.Data.ToString());


            foreach (var item in data)
            {
                item.TongSoNgayLamViec = item.TongSoNgayCongTieuChuan ?? 0;

                item.LechNgaySoVoiMayChamCong =
                    (item.TongSoNgayCongTieuChuan ?? 0) - item.SoNgayChamCong;

                item.TongNgayHuongLuong =
                    item.TongGioHuongLuong.HasValue
                        ? Math.Round(item.TongGioHuongLuong.Value / 8, 2)
                        : 0;

                item.TongNgayKhongHuongLuong =
                    item.TongGioKhongHuongLuong.HasValue
                        ? Math.Round(item.TongGioKhongHuongLuong.Value / 8, 2)
                        : 0;
            }


            return Json(new DataSourceResult
            {
                Data = data,
                Total = paging.TotalRow
            });
        }
        #endregion

        #region Tam ung
        public IActionResult TamUng(int? LoaiNhanVienId)
        {
            ViewBag.LoaiNhanVienId = LoaiNhanVienId;
            return PartialView("~/Views/QuanLyNhanSu/Payroll/TamUng.cshtml", QuyenDuLieuLuong());
        }
        public IActionResult GetListTamUng([DataSourceRequest] DataSourceRequest request, PostChiTamUngGetListRequest param)
        {
            try
            {
                var result = new List<ChiTamUngNhanSuModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TAMUNG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<ChiTamUngNhanSuModel>>(dataResult.Data.ToString());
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
        public IActionResult TamUngPopup(Guid? id, int? nam, int? thang)
        {
            var model = new ChiTamUngNhanSuModel
            {
                Id = id ?? Guid.Empty,
                Nam = nam ?? DateTime.Now.Year,
                Thang = thang ?? DateTime.Now.Month,
                NgayChi = DateTime.Now,
                ChiTietThanhToan = $"chi tạm ứng, lương và phụ cấp tháng {(thang ?? DateTime.Now.Month):00}{(nam ?? DateTime.Now.Year)}"
            };

            if (id.HasValue && id.Value != Guid.Empty)
            {

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TAMUNG_GETID, new { Id = id });

                    if (response.Status)
                    {
                        model = JsonConvert.DeserializeObject<ChiTamUngNhanSuModel>(response.Data.ToString());

                    }
                }
            }
            return PartialView("~/Views/QuanLyNhanSu/Payroll/TamUngPopup.cshtml", model);

        }

        [HttpPost]
        public IActionResult TamUngSave([DataSourceRequest] DataSourceRequest dataSourceRequest, PostChiTamUngSaveRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TAMUNG_SAVE, param);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Approve thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public IActionResult TamUngGenerate([DataSourceRequest] DataSourceRequest dataSourceRequest, PostChiTamUngGetListRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TAMUNG_GENERATE, param);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Approve thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #endregion




        [HttpPost]
        public IActionResult GetMonthlyTracking([DataSourceRequest] DataSourceRequest request, PostPayrollTrackingRequest param)
        {

            var result = new List<PayrollMonthlyTrackingModel>();

            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_TONGHOP, param);

            if (response.Status)
            {

                result = JsonConvert.DeserializeObject<List<PayrollMonthlyTrackingModel>>(response.Data.ToString())
                    ?? new List<PayrollMonthlyTrackingModel>();
                return Json(result.ToDataSourceResult(request));
            }
            else
            {
                throw new Exception(response.Message);
            }
            return Json(new DataSourceResult
            {
                Errors = "Lỗi tải danh sách "
            });



        }

        [HttpPost]
        public IActionResult GetChartData(PostPayrollTrackingRequest param)
        {
            var result = new List<PayrollMonthlyTrackingModel>();
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_TONGHOP, param);



            result = JsonConvert.DeserializeObject<List<PayrollMonthlyTrackingModel>>(response.Data.ToString())
                    ?? new List<PayrollMonthlyTrackingModel>();


            var data = result
                .GroupBy(x => x.Thang)
                .Select(g => new
                {
                    Thang = g.Key,
                    TongLuong = g.Sum(x => x.TongLuong),
                    LuongCoBan = g.Sum(x => x.LuongCoBan),
                    PhuCap = g.Sum(x => x.PhuCap),
                    BaoHiem = g.Sum(x => x.BaoHiem),
                    LuongKhoan = g.Sum(x => x.LuongKhoan),
                    TongNhanSu = g.Select(x => x.NhanSuId).Distinct().Count()
                })
                .OrderBy(x => x.Thang)
                .ToList();

            return Json(new
            {
                Error = false,
                Data = data
            });
        }



        public IActionResult GetListBaoHiemPaging([DataSourceRequest] DataSourceRequest request, PostPayrollGetListPagingRequest param)
        {
            try
            {
                var result = new List<BaoHiemTrichNopModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_BAOHIEM, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<BaoHiemTrichNopModel>>(dataResult.Data.ToString());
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


        public IActionResult GetListPaging([DataSourceRequest] DataSourceRequest request, PostPayrollGetListPagingRequest param)
        {
            try
            {
                var result = new List<PayrollMonthModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETLISTPAYROLL, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<PayrollMonthModel>>(dataResult.Data.ToString());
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

        [HttpGet]
        public IActionResult PrintPayrollTable(PostPayrollGetListPagingRequest request)
        {
            try
            {
                request.PageIndex = 1;
                request.RowPerPage = 5000;
                request.Keyword = request.Keyword == null ? string.Empty : request.Keyword.Trim();

                var result = new List<PayrollMonthModel>();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETLISTPAYROLL, request);

                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(
                        response.Data.ToString()
                    );

                    result = JsonConvert.DeserializeObject<List<PayrollMonthModel>>(
                        dataResult.Data.ToString()
                    ) ?? new List<PayrollMonthModel>();
                }
                else
                {
                    throw new Exception(response.Message);
                }

                ViewBag.Nam = request.Nam;
                ViewBag.Thang = request.Thang;

                return View("~/Views/QuanLyNhanSu/Payroll/PrintPayrollTable.cshtml", result);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = "Lỗi tải bảng lương để in: " + ex.Message;
                return View("~/Views/QuanLyNhanSu/Payroll/PrintPayrollTable.cshtml", new List<PayrollMonthModel>());
            }
        }
        public ActionResult PhieuLuongNguoi(Guid id)   // 13/12: đổi tên (trùng /Luong/PhieuLuong)
        {
            try
            {
                PayrollMonthModel obj = new PayrollMonthModel();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETPAYROLLMONTHMODELBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PayrollMonthModel>(response.Data.ToString());

                    }
                }

                return PartialView("~/Views/QuanLyNhanSu/Payroll/_PhieuLuong.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult PrintSlip(Guid id)
        {
            try
            {
                PayrollMonthModel obj = new PayrollMonthModel();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETPAYROLLMONTHMODELBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PayrollMonthModel>(response.Data.ToString());

                    }
                }

                return View("~/Views/QuanLyNhanSu/Payroll/PrintSlip.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }


        [HttpPost]
        public JsonResult Approve([DataSourceRequest] DataSourceRequest dataSourceRequest, Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_PAYROLLAPPROVE, new { Id = id });

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Approve thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Calculate([DataSourceRequest] DataSourceRequest dataSourceRequest, PayrollCalculateRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_CALCULATE, param);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Approve thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }


        [HttpPost]
        public JsonResult CalculateAll([DataSourceRequest] DataSourceRequest dataSourceRequest, PayrollCalculateRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_CALCULATEALLL, param);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Approve thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public IActionResult CalculateOne([DataSourceRequest] DataSourceRequest dataSourceRequest, PayrollCalculateRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_CALCULATE, param);

                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }

                return Json(new { IsSuccess = true, Message = "", Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi Approve thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #region _PopupBacLuong
        public ActionResult Popup(Guid nhanSuId)
        {
            try
            {
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = nhanSuId });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                }
                PayrollGradePopupVm model = new PayrollGradePopupVm()
                {
                    NhanSuId = obj.Id,
                    MaNhanSu = obj.MaNhanSu,
                    HoTen = obj.HoTen,
                    BacLuong = obj.BacLuong,
                    HeSoLuong = obj.HeSoLuong,
                    ChucVuId = obj.ChucVuId
                };
                return PartialView("~/Views/QuanLyNhanSu/Payroll/_PopupBacLuong.cshtml", model);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion

    }
}

using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.PHUCAP.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public partial class ThongTinNhanSuController : BaseController<ThongTinNhanSuController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/ThongTinNhanSu/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostThongTinNhanSuGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELThongTinNhanSuDs>();   // 04/12: lớp con có PhongBanHienThi / NhomKhongPB / DuAnHienThi
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELThongTinNhanSuDs>>(dataResult.Data.ToString());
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
        public ActionResult GetById(Guid id)
        {
            try
            {
                MODELThongTinNhanSu obj = new MODELThongTinNhanSu();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYID, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELThongTinNhanSu>(response.Data.ToString());

                    return Json(new { IsSuccess = response.Status, Message = response.Message, Data = obj });
                }

                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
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
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                        obj.IsView = true;
                    }
                }

                return PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup()
        {
            try
            {
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopupOld()
        {
            try
            {
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/PopupDetailOld.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id, bool isChangeProfile = false)
        {
            try
            {
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                    obj.IsChangeProfile = isChangeProfile;
                }

                return PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowPopupNhanh(Guid id)
        {
            try
            {
                PostThongTinNhanSuRequest obj = new PostThongTinNhanSuRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinNhanSuRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/PopupNhanh.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostThongTinNhanSuRequest param, string? Json_ListLuongCoBan, string? Json_ListPhuCap, string? Json_ListDienBienBacLuong, string? Json_ListDienBienChucDanh, string? Json_ListHopDong, string? Json_ListQuaTrinhDaoTao, string? Json_ListQuanHeGiaDinh, string? Json_ListViTriCongTac, string? Json_ListTheoDoiCongTacNghiHuu, string? Json_ListQuaTrinhCongTac, string? Json_ListDanhHieuPhongTang, string? Json_ListLichSuPhapLuat, string? Json_ListDiNuocNgoai, string? Json_ListQuaTrinhLichSu)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListLuongCoBan))
                    {
                        param.ListLuongCoBan = JsonConvert.DeserializeObject<List<PostNhanSu_LuongCoBanRequest>>(Json_ListLuongCoBan);
                    }
                    if (!string.IsNullOrEmpty(Json_ListPhuCap))
                    {
                        param.ListPhuCap = JsonConvert.DeserializeObject<List<PostThongTinNhanSu_PhuCapRequest>>(Json_ListPhuCap);
                    }
                    if (!string.IsNullOrEmpty(Json_ListDienBienBacLuong))
                    {
                        param.ListDienBienBacLuong = JsonConvert.DeserializeObject<List<PostDienBienBacLuongRequest>>(Json_ListDienBienBacLuong);
                    }
                    if (!string.IsNullOrEmpty(Json_ListDienBienChucDanh))
                    {
                        param.ListDienBienChucDanh = JsonConvert.DeserializeObject<List<PostDienBienChucDanhRequest>>(Json_ListDienBienChucDanh);
                    }
                    if (!string.IsNullOrEmpty(Json_ListHopDong))
                    {
                        param.ListHopDong = JsonConvert.DeserializeObject<List<PostQuanLyHopDongRequest>>(Json_ListHopDong);
                    }
                    if (!string.IsNullOrEmpty(Json_ListQuaTrinhDaoTao))
                    {
                        param.ListQuaTrinhDaoTao = JsonConvert.DeserializeObject<List<PostQuaTrinhDaoTaoRequest>>(Json_ListQuaTrinhDaoTao);
                    }
                    if (!string.IsNullOrEmpty(Json_ListQuanHeGiaDinh))
                    {
                        param.ListQuanHeGiaDinh = JsonConvert.DeserializeObject<List<PostNhanSu_QuanHeGiaDinhRequest>>(Json_ListQuanHeGiaDinh);
                    }
                    if (!string.IsNullOrEmpty(Json_ListViTriCongTac))
                    {
                        param.ListViTriCongTac = JsonConvert.DeserializeObject<List<PostNhanSu_ViTriCongTacRequest>>(Json_ListViTriCongTac);
                    }
                    if (!string.IsNullOrEmpty(Json_ListTheoDoiCongTacNghiHuu))
                    {
                        param.ListTheoDoiCongTacNghiHuu = JsonConvert.DeserializeObject<List<PostNhanSu_ViTriCongTacRequest>>(Json_ListTheoDoiCongTacNghiHuu);
                    }
                    if (!string.IsNullOrEmpty(Json_ListQuaTrinhCongTac))
                    {
                        param.ListQuaTrinhCongTac = JsonConvert.DeserializeObject<List<PostNhanSu_QuaTrinh_CongTacRequest>>(Json_ListQuaTrinhCongTac);
                    }
                    if (!string.IsNullOrEmpty(Json_ListDanhHieuPhongTang))
                    {
                        param.ListDanhHieuPhongTang = JsonConvert.DeserializeObject<List<PostNhanSu_DanhHieu_PhongTangRequest>>(Json_ListDanhHieuPhongTang);
                    }
                    if (!string.IsNullOrEmpty(Json_ListLichSuPhapLuat))
                    {
                        param.ListLichSuPhapLuat = JsonConvert.DeserializeObject<List<PostNhanSu_LichSu_PhapLuatRequest>>(Json_ListLichSuPhapLuat);
                    }
                    if (!string.IsNullOrEmpty(Json_ListDiNuocNgoai))
                    {
                        param.ListDiNuocNgoai = JsonConvert.DeserializeObject<List<PostNhanSu_NuocNgoai_DaDiRequest>>(Json_ListDiNuocNgoai);
                    }
                    if (!string.IsNullOrEmpty(Json_ListQuaTrinhLichSu))
                    {
                        param.ListQuaTrinhLichSu = JsonConvert.DeserializeObject<List<PostNhanSu_QuaTrinh_LichSuRequest>>(Json_ListQuaTrinhLichSu);
                    }
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.THONGTINNHANSU_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.THONGTINNHANSU_INSERT, param);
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
        public JsonResult UpdateProfile([DataSourceRequest] DataSourceRequest dataSourceRequest, PostThongTinNhanSuRequest param, string? Json_ListQuanHeGiaDinh)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListQuanHeGiaDinh))
                    {
                        param.ListQuanHeGiaDinh = JsonConvert.DeserializeObject<List<PostNhanSu_QuanHeGiaDinhRequest>>(Json_ListQuanHeGiaDinh);
                    }
                    param.IsChangeProfile = true;
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_UPDATE_PROFILE, param);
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
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        // Combobox CHỊU LỖI: BE trả null/object/rỗng không còn ném NullReference/deserialize → 500,
        // mà trả danh sách rỗng (combobox trống thay vì vỡ màn gọi nó — tài sản, QĐ nhân sự, phụ lục HĐ...).
        private static List<MODELCombobox> DsComboAnToan(object? raw)
        {
            var s = raw?.ToString();
            if (string.IsNullOrWhiteSpace(s)) return new List<MODELCombobox>();
            try { return JsonConvert.DeserializeObject<List<MODELCombobox>>(s) ?? new List<MODELCombobox>(); }
            catch { return new List<MODELCombobox>(); }
        }

        public ActionResult GetList_Combobox()
        {
            try { ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETALLFORCOMBOBOX, new GetAllRequest()); return Json(DsComboAnToan(response?.Data)); }
            catch { return Json(new List<MODELCombobox>()); }
        }
        public ActionResult GetPhuCapCombobox()
        {
            try { ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_DOCHAI_GETPHUCAP, new GetAllRequest()); return Json(DsComboAnToan(response?.Data)); }
            catch { return Json(new List<MODELCombobox>()); }
        }

        public ActionResult GetNhanSuKhoanCombobox()
        {
            try { ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_NHANSU, new GetAllRequest()); return Json(DsComboAnToan(response?.Data)); }
            catch { return Json(new List<MODELCombobox>()); }
        }

        public ActionResult GetAllByPhongBanId(GetByIdRequest request, string? SelectedNhanSuIds)
        {
            request.Id = request.Id == null ? Guid.Empty : request.Id;
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_GETALLBYPHONGBAN, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());

            // Lọc ra những nhân sự đã được chọn
            if (!string.IsNullOrEmpty(SelectedNhanSuIds))
            {
                var selectedIds = JsonConvert.DeserializeObject<List<string>>(SelectedNhanSuIds);
                result = result.Where(item => !selectedIds.Contains(item.Value)).ToList();
            }

            return Json(result);
        }


        [HttpPost]
        public JsonResult TaoNhanhTaiKhoan(PostTaoNhanhTaiKhoanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_TAONHANHTAIKHOAN, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message });
                    }

                    var taiKhoan = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data?.ToString() ?? "{}");
                    return Json(new
                    {
                        IsSuccess = true,
                        Message = "Tạo tài khoản thành công!",
                        Data = new
                        {
                            UserName = taiKhoan?.UserName,
                            Password = (System.Environment.GetEnvironmentVariable("SMARTBEE_INITIAL_PASSWORD") ?? throw new System.InvalidOperationException("Set SMARTBEE_INITIAL_PASSWORD"))
                        }
                    });
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState) });
                }
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message });
            }
        }

        public IActionResult ShowImportPopup()
        {
            try
            {
                return PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/PopupImport.cshtml");
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public IActionResult DownloadTemplate()
        {
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_DOWNLOAD_TEMPLATE, new { });

                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                BaseResponse<byte[]> fileResponse = null;


                if (response.Data is string str)
                {
                    // KIỂM TRA NẾU LÀ DẠNG CHUỖI BASE 64 PHẢI DECODE VỀ BYTES
                    var bytes = Convert.FromBase64String(str);
                    fileResponse = new BaseResponse<byte[]>
                    {
                        Data = bytes,
                        Message = "DanhSachNhanSu_Template.xlsx"
                    };
                }
                else if (response.Data is byte[] bytes)
                {
                    // KIỂM TRA NẾU TRẢ VỀ BYTE THÌ GÁN THẲNG
                    fileResponse = new BaseResponse<byte[]>
                    {
                        Data = bytes,
                        Message = "DanhSachNhanSu_Template.xlsx"
                    };
                }

                if (fileResponse == null || fileResponse.Error)
                {
                    throw new Exception(fileResponse?.Message ?? "Không lấy được dữ liệu file.");
                }

                string fileName = string.IsNullOrEmpty(fileResponse.Message) ? "DanhSachNhanSu_Template.xlsx" : fileResponse.Message;

                byte[] fileBytes = fileResponse.Data ?? Array.Empty<byte>();

                return File(fileBytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", fileName);
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi tải file: " + ex.Message
                });
            }
        }

        [HttpPost]
        public IActionResult ImportDataExcel([FromForm] PostImportNhanSuRequest request)
        {
            try
            {
                if (!request.DonViId.HasValue || request.DonViId.Value == Guid.Empty)
                {
                    return Json(new { IsSuccess = false, Message = "Vui lòng chọn đơn vị!" });
                }

                if (!request.PhongBanId.HasValue || request.PhongBanId.Value == Guid.Empty)
                {
                    return Json(new { IsSuccess = false, Message = "Vui lòng chọn phòng ban!" });
                }

                if (request.IsTaoTaiKhoan && (!request.VaiTroId.HasValue || request.VaiTroId.Value == Guid.Empty))
                {
                    return Json(new { IsSuccess = false, Message = "Vui lòng chọn vai trò!" });
                }

                if (request.File == null || request.File.Length == 0)
                {
                    return Json(new { IsSuccess = false, Message = "Vui lòng chọn file bạn vừa nhập!" });
                }

                using (var content = new MultipartFormDataContent())
                {
                    var fileContent = new StreamContent(request.File.OpenReadStream());
                    fileContent.Headers.ContentType = new System.Net.Http.Headers.MediaTypeHeaderValue(
                        string.IsNullOrEmpty(request.File.ContentType)
                            ? "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                            : request.File.ContentType
                    );
                    content.Add(fileContent, "File", request.File.FileName);
                    content.Add(new StringContent(request.DonViId.Value.ToString()), "DonViId");
                    content.Add(new StringContent(request.PhongBanId.Value.ToString()), "PhongBanId");
                    content.Add(new StringContent(request.IsTaoTaiKhoan.ToString()), "IsTaoTaiKhoan");
                    if (request.IsTaoTaiKhoan && request.VaiTroId.HasValue)
                    {
                        content.Add(new StringContent(request.VaiTroId.Value.ToString()), "VaiTroId");
                    }

                    ResponseData response = this.PostFormDataAPI(URL_API.THONGTINNHANSU_UPLOAD_DATA, content);

                    if (response.Status == false && response.Data != null && !string.IsNullOrEmpty(response.Data.ToString()))
                    {
                        byte[] fileBytes = Convert.FromBase64String(response.Data.ToString());
                        return File(fileBytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "ChiTietLoi_Import.xlsx");
                    }

                    object accountData = null;
                    if (request.IsTaoTaiKhoan && response.Data != null)
                    {
                        var jsonStr = response.Data.ToString();
                        if (!string.IsNullOrEmpty(jsonStr))
                        {
                            accountData = JsonConvert.DeserializeObject<List<TaiKhoanImportResultDto>>(jsonStr);
                        }
                    }

                    return Json(new
                    {
                        IsSuccess = response.Status,
                        Message = !string.IsNullOrEmpty(response.Message) ? response.Message : (response.Status ? "Import dữ liệu thành công!" : "Import dữ liệu thất bại!"),
                        Data = accountData,
                        IsTaoTaiKhoan = request.IsTaoTaiKhoan
                    });
                }
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi import: " + ex.Message,
                    Data = ""
                });
            }
        }

        public ActionResult GetDataNhaNuocForCombobox(GetAllRequest request)
        {
            ResponseData response = PostAPI(URL_API.THONGTINNHANSU_GETDATA_NHANUOC_COMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetDataTrinhDoForCombobox(GetAllRequest request)
        {
            ResponseData response = PostAPI(URL_API.THONGTINNHANSU_GETDATA_TRINHDO_COMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetDataChucDanhForCombobox(GetAllRequest request)
        {
            ResponseData response = PostAPI(URL_API.THONGTINNHANSU_GETDATA_CHUCDANH_COMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetDataTinhTrangHonNhanForCombobox(GetAllRequest request)
        {
            ResponseData response = PostAPI(URL_API.THONGTINNHANSU_GETDATA_TINHTRANG_HONNHAN_COMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}

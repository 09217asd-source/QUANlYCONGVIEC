using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG
{
    public partial class TaiKhoanController : BaseController<TaiKhoanController>
    {
        #region Index
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý người dùng", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/HeThong/TaiKhoan/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingTaiKhoanRequest param)
        {
            try
            {
                var result = new List<MODELTaiKhoan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETLISTPAGING, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTaiKhoan>>(dataResult.Data.ToString());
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

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELTaiKhoan obj = new MODELTaiKhoan();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYID, new GetByIdRequest { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/HeThong/TaiKhoan/PopupView.cshtml", obj);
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
                PostTaiKhoanRequest obj = new PostTaiKhoanRequest();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYPOST, new GetByIdRequest { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTaiKhoanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/HeThong/TaiKhoan/PopupDetail.cshtml", obj);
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
                PostTaiKhoanRequest obj = new PostTaiKhoanRequest();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYPOST, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTaiKhoanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/HeThong/TaiKhoan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostTaiKhoanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    param.TinhId = CommonConst._tinhId;
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.TAIKHOAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.TAIKHOAN_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    if (param.IsEdit) FE.Controllers.HETHONG.VaiTroController.XoaNhoQuyenFe(param.UserName);   // 07/12/2026: đổi vai trò / khoá tài khoản → menu + quyền người đó đọc lại ngay
                    // 06/12/2026 — BE tự thêm số khi tên đăng nhập trùng: báo tên thật đã tạo
                    if (!param.IsEdit)
                    {
                        try
                        {
                            var tao = Newtonsoft.Json.Linq.JObject.Parse(response.Data?.ToString() ?? "{}");
                            var ten = (string?)(tao["UserName"] ?? tao["userName"]);
                            if (!string.IsNullOrEmpty(ten) && !string.Equals(ten, param.UserName, StringComparison.OrdinalIgnoreCase))
                                return Json(new { IsSuccess = true, Message = $"Đã thêm tài khoản. Tên đăng nhập «{param.UserName}» đã có nên tạo là «{ten}».", Data = param.IsEdit });
                        }
                        catch { }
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
        public JsonResult PostUserChuKy([DataSourceRequest] DataSourceRequest dataSourceRequest, PostTaiKhoanInfoRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_UPDATECHUKY, param);
                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }


                //if (param != null && ModelState.IsValid)
                //{
                //    ResponseData response = this.PostAPI(URL_API.TAIKHOAN_UPDATECHUKY, param);
                //    if (!response.Status)
                //    {
                //        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                //    }
                //}
                //else
                //{
                //    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                //}

                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        /// <summary>
        /// Thay đổi chữ ký cá nhân
        /// </summary>
        /// <returns></returns>
        public ActionResult ShowPopupChangeChuKy()
        {
            try
            {
                var userId = GetUserIdThat();
                var result = new PostTaiKhoanInfoRequest();
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETINFO, new { });

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<PostTaiKhoanInfoRequest>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                if (!string.IsNullOrEmpty(result.AnhChuKy))
                {
                    ViewBag.AnhChuKy = GetBEFileUrl() + result.AnhChuKy;
                }
                else
                {
                    ViewBag.AnhChuKy = GetBEFileUrl() + "img/no-image.jpg";
                }
                return PartialView("~/Views/Account/PopupUpdateChuKy.cshtml", result);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult PostUserInfo([DataSourceRequest] DataSourceRequest dataSourceRequest, PostTaiKhoanInfoRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.TAIKHOAN_UPDATEINFO, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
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
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult ShowPopupChangePassword()
        {
            try
            {
                var userId = GetUserIdThat();
                PostChangePasswordRequest model = new PostChangePasswordRequest
                {
                    Id = Guid.Parse(userId)
                };
                return PartialView("~/Views/Account/PopupChangePassword.cshtml", model);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult ChangePassword([DataSourceRequest] DataSourceRequest dataSourceRequest, PostChangePasswordRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.TAIKHOAN_CHANGEPASSWORD, param);
                    if (!response.Status)
                    {
                        throw new Exception(response.Message);
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi đổi mật khẩu: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        /// <summary>
        /// Thay đổi thông tin cá nhân đối với tài khoản không có nhân sự id
        /// </summary>
        /// <returns></returns>
        public ActionResult ShowPopupChangeProfile()
        {
            try
            {
                var userId = GetUserIdThat();
                var result = new PostTaiKhoanInfoRequest();
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETINFO, new { });

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<PostTaiKhoanInfoRequest>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }
                return PartialView("~/Views/Account/PopupChangeProfile.cshtml", result);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOX, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }


        public ActionResult GetList_ComboboxWithCaNhan(Guid? id)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOXWITHCANHAN, new { Id = id ?? Guid.Empty });
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetPhongBanId(Guid? id)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETPHONGBANBYID, new { Id = id ?? Guid.Empty });
            if (response == null || response.Data == null)
            {
                return Json(new MODELCombobox());
            }
            var result = JsonConvert.DeserializeObject<MODELCombobox>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetAllForComboboxDonVi(GetListPagingTaiKhoanRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOXDONVI, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetAllForComboboxTrangThai(GetListPagingTaiKhoanRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOXTRANGTHAI, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        [HttpPost]
        public ActionResult GetList_Combobox_Congviec(GetListQuanLyCongViecRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOXCONGVIEC, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetList_ComboboxAndAllUser()
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            var allUsers = new MODELCombobox
            {
                Text = "Gửi tất cả",
                Value = "0"
            };
            var orderedResult = new List<MODELCombobox> { allUsers };
            orderedResult.AddRange(result);
            return Json(orderedResult);
        }

        public ActionResult GetComboBoxNguoiQuanLy(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.TAIKHOAN_GETCOMBOBOXNGUOIQUANLY, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetComboBoxNguoThucHien()
        {
            var response = this.PostAPI(URL_API.TAIKHOAN_GETCOMBOBOXNGUOITHUCHIEN, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetAllComBoBoxHoTen()
        {
            var response = this.PostAPI(URL_API.TAIKHOAN_GETALLCOMBOBOX_HOTEN, new GetAllRequest());
            var reslut = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(reslut);
        }
        public ActionResult GetComboBoxSinhNhat()
        {
            var response = this.PostAPI(URL_API.TAIKHOAN_GETCOMBOBOXSINHNHAT, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<BirthdayItemDto>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetById(Guid id)
        {
            try
            {
                MODELTaiKhoan obj = new MODELTaiKhoan();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYID, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());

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

        public ActionResult GetAllByPhongBanId(GetByIdRequest request, string? SelectedNhanSuIds)
        {
            request.Id = request.Id == null ? Guid.Empty : request.Id;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLBYPHONGBANID, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());

            // Lọc ra những nhân sự đã được chọn
            if (!string.IsNullOrEmpty(SelectedNhanSuIds))
            {
                var selectedIds = JsonConvert.DeserializeObject<List<string>>(SelectedNhanSuIds);
                result = result.Where(item => !selectedIds.Contains(item.Value)).ToList();
            }

            return Json(result);
        }

        public ActionResult GetAllForComboboxNguoiChuTri()
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLCOMBOBOX_NGUOICHUTRI, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetAllForComboboxChuDauTu()
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLCOMBOBOX_CHUDAUTU, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public IActionResult GetListQuanLy([DataSourceRequest] DataSourceRequest request, GetListPagingTaiKhoanRequest param)
        {
            try
            {
                var result = new List<MODELTaiKhoan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETLISTPAGING_QUANLY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTaiKhoan>>(dataResult.Data.ToString());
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
        #endregion


        #region get danh sach from du an

        public ActionResult GetTaiKhoanNguoiThucHienFromDuAn(Guid? duAnId)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GetTaiKhoanNguoiThucHienFromDuAn, new { Id = duAnId ?? Guid.Empty });
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetTaiKhoanAssignToFromDuAn(Guid? duAnId)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GetTaiKhoanAssignToFromDuAn, new { Id = duAnId ?? Guid.Empty });
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetTaiKhoanNguoiKiemTraFromDuAn(Guid? duAnId)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GetTaiKhoanNguoiKiemTraFromDuAn, new { Id = duAnId ?? Guid.Empty });
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion


        #region Get danh sach tai khoan co cong viec theo khoang thoi gian
        public ActionResult GetList_Combobox_FromDate(GetListQuanLyCongViecRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOXFROMDATE, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetListTaiKhoanFromDateCV(GetListQuanLyCongViecRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETLISTTAIKHOANFROMDATE, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion


        #region GetListTaiKhoan

        public ActionResult GetListTaiKhoan(GetListQuanLyCongViecRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETLISTTAIKHOAN, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion

        #region Get TaiKhoan TaoMoi
        public ActionResult GetTaiKhoanNguoiThucHienTaoMoiFromDuAn(Guid? duAnId)
        {
            ResponseData response = this.PostAPI(
                URL_API.TAIKHOAN_GetTaiKhoanNguoiThucHienTaoMoiFromDuAn,
                new { Id = duAnId ?? Guid.Empty });

            if (response == null || response.Data == null)
                return Json(new List<MODELCombobox>());

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString())
                         ?? new List<MODELCombobox>();

            return Json(result.Select(x => new MODELCombobox
            {
                Text = x.Text,
                Value = x.Value
            }).ToList());
        }

        public ActionResult GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn(Guid? duAnId)
        {
            ResponseData response = this.PostAPI(
                URL_API.TAIKHOAN_GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn,
                new { Id = duAnId ?? Guid.Empty });

            if (response == null || response.Data == null)
                return Json(new List<MODELCombobox>());

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString())
                         ?? new List<MODELCombobox>();

            return Json(result.Select(x => new MODELCombobox
            {
                Text = x.Text,
                Value = x.Value
            }).ToList());
        }

        #endregion

        #region Uy quyen quan lý theo dõi công việc ShowUyQuyenQuanLyPopup
        public ActionResult ShowInsertUyQuyenQuanLyPopup(Guid id)
        {
            try
            {
                PostTaiKhoanRequest obj = new PostTaiKhoanRequest();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYPOST, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTaiKhoanRequest>(response.Data.ToString());
                }


                return PartialView("~/Views/HeThong/TaiKhoan/InsertPopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult DanhSachTaiKhoanUyQuyenQuanLy(Guid id)
        {
            ViewBag.Id = id;
            return PartialView("~/Views/HeThong/TaiKhoan/DanhSachPopupView.cshtml", GetPhanQuyen());
        }
        [HttpPost]
        public JsonResult PostUyQuyenQuanLy([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.TAIKHOAN_CAPNHATUYQUYENQUANLY, param);
                    return Json(new { IsSuccess = response.Data, Message = response.Message, Data = "" });

                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult DeleteUyQuyenQuanLy([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {

                    ResponseData response = this.PostAPI(URL_API.TAIKHOAN_DELETEUYQUYENQUANLY, param);
                    return Json(new { IsSuccess = response.Data, Message = response.Message, Data = "" });

                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa ủy quyền: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public IActionResult GetListDanhSachUyQuyen([DataSourceRequest] DataSourceRequest request, GetListPagingTaiKhoanRequest param)
        {
            try
            {
                var result = new List<MODELTaiKhoan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_DANHSACHTAIKHOANUYQUYENQUANLY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTaiKhoan>>(dataResult.Data.ToString());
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

        public ActionResult GetListComboboxInsertUQ(Guid? id)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLFORCOMBOBOXINSERTUQ, new { Id = id });
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            // 11/12/2026: bỏ tài khoản hệ thống (không phải người) khỏi ô chọn người quản lý
            result = result?.Where(x => x?.Text == null || !x.Text.EndsWith("[lienthongchamcong]", StringComparison.OrdinalIgnoreCase)).ToList();
            return Json(result);
        }
        #endregion


        #region GetTaiKhoanNguoiKiemTraFromChiTietCongViec
        public ActionResult GetTaiKhoanNguoiKiemTraFromChiTietCongViec(Guid? chiTietCongViecId)
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GetTaiKhoanNguoiKiemTraFromChiTietCongViec, new { Id = chiTietCongViecId });
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion

        #region NGUOI DUNG ONLINE
        // Hai action dưới đây được trình duyệt gọi ngầm liên tục nên phải [AllowAnonymous] để bỏ qua bước ping BE của
        // CustomAuthorizeAttribute: bước đó coi "BE không phản hồi" là 401 rồi chuyển sang /Account/Logout, nếu không bỏ qua
        // thì chỉ cần BE khởi động lại vài giây là mọi người đang mở trang đều bị đăng xuất.
        // Đăng nhập được tự kiểm tra trong action, quyền xem do BE kiểm tra.

        /// <summary>
        /// Nhận nhịp hiện diện từ trình duyệt (wwwroot/js/presence.js)
        /// </summary>
        [HttpPost]
        [AllowAnonymous]
        public IActionResult OnlineHeartbeat([FromBody] HeartbeatRequest? request)
        {
            // Trả 204 thay vì 401 để không kích hoạt chuyển hướng /Account/Logout
            if (request == null || User.Identity?.IsAuthenticated != true) return NoContent();

            // IP và User-Agent lấy từ kết nối thật, không tin giá trị trình duyệt gửi trong body
            request.IpAddress = HttpContext.Connection.RemoteIpAddress?.ToString();
            request.UserAgent = Request.Headers.UserAgent.ToString();

            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_ONLINEHEARTBEAT, request);
            if (!response.Status || !int.TryParse(response.Data?.ToString(), out var soOnline)) return NoContent();

            return Json(new { SoOnline = soOnline });
        }

        /// <summary>
        /// Số liệu cho popup người dùng online trên header
        /// </summary>
        [HttpPost]
        [AllowAnonymous]
        public JsonResult OnlineThongKe()
        {
            try
            {
                if (User.Identity?.IsAuthenticated != true)
                {
                    throw new Exception("Vui lòng đăng nhập");
                }

                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_ONLINETHONGKE, new GetAllRequest());
                if (!response.Status || response.Data == null)
                {
                    throw new Exception(response.Message);
                }

                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELThongKeOnline>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }
        #endregion

        #region ĐA ĐƠN VỊ
        // Dữ liệu được tách theo đơn vị ở CSDL (DOCUMENTS/HeThong/da_don_vi.sql); FE chỉ chọn/chuyển đơn vị.
        private JsonResult KetQuaDonVi(ResponseData response)
        {
            if (response == null || !response.Status) throw new Exception(response?.Message ?? "Không gọi được máy chủ");
            var data = response.Data == null ? new List<MODELTaiKhoanDonVi>() : JsonConvert.DeserializeObject<List<MODELTaiKhoanDonVi>>(response.Data.ToString());
            return Json(new { IsSuccess = true, Message = "", Data = data });
        }

        [HttpPost]
        public JsonResult GetDonViCuaToi()
        {
            try { return KetQuaDonVi(this.PostAPI(URL_API.TAIKHOAN_GETDONVICUATOI, new { })); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        [HttpPost]
        public JsonResult ChuyenDonVi(Guid donViId)
        {
            try
            {
                var kq = KetQuaDonVi(this.PostAPI(URL_API.TAIKHOAN_CHUYENDONVI, new ChuyenDonViRequest { DonViId = donViId }));
                // Quyền, menu, vai trò đổi theo đơn vị: bỏ bản nhớ của FE để trang sau đọc lại
                var ten = GetUserName()?.Trim().ToLower();
                foreach (var duoi in new[] { "_role", "_menu", "_grouprole" })
                {
                    System.Runtime.Caching.MemoryCache.Default.Remove(ten + duoi);
                    System.Runtime.Caching.MemoryCache.Default.Remove("truoc:" + ten + duoi);
                }
                // 16/12/2026: danh sách dự án chủ trì, quyền chi phí, cây đơn vị, công việc vừa xem cũng theo đơn vị → bỏ luôn, không chờ hết hạn
                foreach (var khoa in System.Runtime.Caching.MemoryCache.Default.Select(x => x.Key)
                             .Where(k => !string.IsNullOrEmpty(ten) && k.StartsWith(ten, StringComparison.OrdinalIgnoreCase)
                                         && new[] { "_chutri", "_chutrima", "_chutri_vaods", "_cppc", "_caydonvi" }.Any(d => k.IndexOf(d, StringComparison.OrdinalIgnoreCase) >= ten.Length)).ToList())
                    System.Runtime.Caching.MemoryCache.Default.Remove(khoa);
                FE.Controllers.DUAN.QuanLyCongViecController.XoaDemPhanViec();
                return kq;
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi chuyển đơn vị: " + ex.Message, Data = "" }); }
        }

        [HttpPost]
        public JsonResult GetDonViTaiKhoan(Guid id)
        {
            try { return KetQuaDonVi(this.PostAPI(URL_API.TAIKHOAN_GETDONVITAIKHOAN, new GetByIdRequest { Id = id })); }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = "" }); }
        }

        [HttpPost]
        public JsonResult LuuDonViTaiKhoan([FromBody] PostTaiKhoanDonViRequest param)
        {
            try
            {
                if (param == null || param.TaiKhoanId == Guid.Empty) throw new Exception("Chưa chọn tài khoản");
                return KetQuaDonVi(this.PostAPI(URL_API.TAIKHOAN_LUUDONVITAIKHOAN, param));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi lưu đơn vị khai thác: " + ex.Message, Data = "" }); }
        }
        #endregion
    }


}

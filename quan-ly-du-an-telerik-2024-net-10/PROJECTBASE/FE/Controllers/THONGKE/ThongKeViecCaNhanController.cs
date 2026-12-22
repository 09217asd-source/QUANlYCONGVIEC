using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using MODELS.THONGKE.THONGKEVIEC.Dtos;
using MODELS.THONGKE.THONGKEVIEC.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class ThongKeViecCaNhanController : BaseController<ThongKeViecCaNhanController>
    {
        public IActionResult Index(POSTSoGioCongNhanVienSoVoiCongTyRequest? param)
        {

            return View("~/Views/ThongKe/ThongKeViecCaNhan/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetSoGioCongViecCaNhan(PostThongKeBaoCaoCongViecCaNhangGetListRequest? param)
        {
            try
            {
                var tongSoCongViec = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCANHAN, param);
                var tongSoGioCongCaNhan = new MODELThongKeCongViecCaNhan();
                if (tongSoCongViec.Status)
                {
                    tongSoGioCongCaNhan = JsonConvert.DeserializeObject<MODELThongKeCongViecCaNhan>(tongSoCongViec.Data.ToString());
                    return Json(tongSoGioCongCaNhan);
                }
                else
                {
                    throw new Exception(tongSoCongViec.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Không xuất được dữ liệu! " + ex.Message
                });
            }
        }




        #region Số giờ công nhân viên so với công ty
        public IActionResult GetSoGioCongNhanVienSoVoiCongTyPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoGioCongNhanVienSoVoiCongTyPartialView.cshtml");
        }
        public IActionResult GetListSoGioCongNhanVienSoVoiCongTy([DataSourceRequest] DataSourceRequest request, POSTSoGioCongNhanVienSoVoiCongTyRequest param)
        {
            try
            {
                var result = new List<MODELSoGioCongNhanVienSoVoiCongTy>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_SOGIOCONGNHANVIENSOVOICONGTY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELSoGioCongNhanVienSoVoiCongTyGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELSoGioCongNhanVienSoVoiCongTy>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongGioCong = dataResult.TongGioCong
                });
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

        #region Số giờ OT cá nhân
        public IActionResult GetSoGioCongOTCaNhanPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoGioCongOTCaNhanPartialView.cshtml");
        }

        public IActionResult GetListSoGioCongOTCaNhan([DataSourceRequest] DataSourceRequest request, POSTSoGioOTCaNhanRequest param)
        {
            try
            {
                var result = new List<MODELThongKeOTCaNhan>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_THONGKESOGIOOTCANHAN, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELThongKeOTCaNhan>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                });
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

        #region Số giờ công phòng ban so với công ty
        public IActionResult GetSoGioCongPhongBanSoVoiCongTyPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoGioCongPhongBanSoVoiCongTyPartialView.cshtml");
        }

        public IActionResult GetListSoGioCongPhongBanSoVoiCongTy([DataSourceRequest] DataSourceRequest request, POSTSoGioCongPhongBanSoVoiCongTyRequest param)
        {
            try
            {
                var result = new List<MODELSoGioCongPhongBanSoVoiCongTy>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_SOGIOCONGPHONGBANSOVOICONGTY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELSoGioCongPhongBanSoVoiCongTyGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELSoGioCongPhongBanSoVoiCongTy>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongGioCong = dataResult.TongGioCong
                });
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

        #region Số giờ công phòng ban so với công ty
        public IActionResult GetSoGioCongDuAnSoVoiCongTyPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoGioCongDuAnSoVoiCongTyPartialView.cshtml");
        }

        public IActionResult GetListSoGioCongDuAnSoVoiCongTy([DataSourceRequest] DataSourceRequest request, POSTSoGioCongDuAnSoVoiCongTyRequest param)
        {
            try
            {
                var result = new List<MODELSoGioCongDuAnSoVoiCongTy>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_SOGIOCONGDUANSOVOICONGTY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELSoGioCongDuAnSoVoiCongTyGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELSoGioCongDuAnSoVoiCongTy>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongGioCong = dataResult.TongGioCong
                });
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

        #region Số giờ công phòng ban so với công ty
        public IActionResult GetSoDuAnQuaHanSoVoiCongTyPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoDuAnQuaHanSoVoiCongTyPartialView.cshtml");
        }

        public IActionResult GetListSoDuAnQuaHanSoVoiCongTy([DataSourceRequest] DataSourceRequest request, POSTSoDuAnQuaHanSoVoiCongTyRequest param)
        {
            try
            {
                var result = new List<MODELSoDuAnQuaHanSoVoiCongTy>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_SODUANQUAHANSOVOICONGTY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELSoDuAnQuaHanSoVoiCongTy>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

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

        #region Số giờ công quá hạn so với công ty
        public IActionResult GetSoGioCongQuaHanSoVoiCongTyPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoGioCongQuaHanSoVoiCongTyPartialView.cshtml");
        }

        public IActionResult GetListSoGioCongQuaHanSoVoiCongTy([DataSourceRequest] DataSourceRequest request, POSTSoGioCongQuaHanSoVoiCongTyRequest param)
        {
            try
            {
                var result = new List<MODELSoGioCongQuaHanSoVoiCongTy>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_SOGIOCONGQUAHANSOVOICONGTY, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELSoGioCongQuaHanSoVoiCongTyGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELSoGioCongQuaHanSoVoiCongTy>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongSoGio = dataResult.TongSoGio
                });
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

        #region Số giờ công quá hạn so với phòng ban
        public IActionResult GetSoGioCongQuaHanSoVoiPhongBanPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            ViewBag.PhongBanId = userInfo.PhongBanId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_SoGioCongQuaHanSoVoiPhongBanPartialView.cshtml");
        }

        public IActionResult GetListSoGioCongQuaHanSoVoiPhongBan([DataSourceRequest] DataSourceRequest request, POSTSoGioCongQuaHanSoVoiPhongBanRequest param)
        {
            try
            {
                var result = new List<MODELSoGioCongQuaHanSoVoiPhongBan>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_SOGIOCONGQUAHANSOVOIPHONGBAN, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELSoGioCongQuaHanSoVoiPhongBanGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELSoGioCongQuaHanSoVoiPhongBan>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongSoGio = dataResult.TongSoGio
                });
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

        #region Cá nhân quá hạn 2 tháng liên tiếp
        public IActionResult GetCaNhanQuaHan2ThangLienTiepPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_CaNhanQuaHan2ThangLienTiepPartialView.cshtml");
        }

        public IActionResult GetListCaNhanQuaHan2ThangLienTiep([DataSourceRequest] DataSourceRequest request, POSTCaNhanQuaHan2ThangLienTiepRequest param)
        {
            try
            {
                var result = new List<MODELCaNhanQuaHan2ThangLienTiep>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_CANHANQUAHAN2THANGLIENTIEP, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELCaNhanQuaHan2ThangLienTiep>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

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

        #region Số giờ công quá hạn so với phòng ban
        public IActionResult GetNhanVienCoSoGioVuotMucChuanPartialView()
        {
            var userInfo = GetUser();
            ViewBag.DonViId = userInfo.DonViId;
            ViewBag.PhongBanId = userInfo.PhongBanId;
            return PartialView("~/Views/ThongKe/ThongKeViecCaNhan/_NhanVienCoSoGioVuotMucChuanPartialView.cshtml");
        }

        public IActionResult GetListNhanVienCoSoGioVuotMucChuan([DataSourceRequest] DataSourceRequest request, POSTNhanVienCoSoGioVuotMucChuanRequest param)
        {
            try
            {
                var result = new List<MODELNhanVienCoSoGioVuotMucChuan>();

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKEVIEC_NHANVIENCOSOGIOVUOTMUCCHUAN, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELNhanVienCoSoGioVuotMucChuan>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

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
    }
}

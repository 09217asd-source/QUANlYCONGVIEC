using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKEVIEC.Dtos;
using MODELS.THONGKE.THONGKEVIEC.Requests;

namespace REPONSITORY.THONGKE.THONGKEVIEC
{
    [RegisterClassAsTransient]
    public class THONGKEVIECService : ITHONGKEVIECService
    {
        private readonly IUnitOfWork _unitOfWork;

        public THONGKEVIECService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public BaseResponse<MODELSoGioCongNhanVienSoVoiCongTyGetListPagingResponse> ThongKeSoGioCongNhanVienSoVoiCongTy(POSTSoGioCongNhanVienSoVoiCongTyRequest request)
        {
            var response = new BaseResponse<MODELSoGioCongNhanVienSoVoiCongTyGetListPagingResponse>();
            try
            {
                SqlParameter iTongGioCong = new()
                {
                    ParameterName = "@oTongGioCong",
                    SqlDbType = System.Data.SqlDbType.Float,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iTuNgay ",request.TuNgay),
                    new SqlParameter("@iDenNgay ",request.DenNgay),
                    iTongGioCong
                };

                var result = _unitOfWork.GetRepository<MODELSoGioCongNhanVienSoVoiCongTy>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoGioCongNhanVienSoVoiCongTy", parameters).ToList();

                var responseData = new MODELSoGioCongNhanVienSoVoiCongTyGetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                    TongGioCong = double.Parse(iTongGioCong.Value.ToString())
                };
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeSoGioOTCaNhan(POSTSoGioOTCaNhanRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId",request.PhongBanId),
                    new SqlParameter("@iTuNgay",request.TuNgay),
                    new SqlParameter("@iDenNgay",request.DenNgay)
                };

                var index = 1;
                var result = _unitOfWork.GetRepository<MODELThongKeOTCaNhan>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoGioOTCaNhan", parameters)
                    .Select(x =>
                    {
                        x.STT = index++;

                        return x;
                    })
                    .ToList();

                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                };

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELSoGioCongPhongBanSoVoiCongTyGetListPagingResponse> ThongKeSoGioCongPhongBanSoVoiCongTy(POSTSoGioCongPhongBanSoVoiCongTyRequest request)
        {
            var response = new BaseResponse<MODELSoGioCongPhongBanSoVoiCongTyGetListPagingResponse>();
            try
            {
                SqlParameter iTongGioCong = new()
                {
                    ParameterName = "@oTongGioCong",
                    SqlDbType = System.Data.SqlDbType.Float,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iTuNgay ",request.TuNgay),
                    new SqlParameter("@iDenNgay ",request.DenNgay),
                    iTongGioCong
                };

                var result = _unitOfWork.GetRepository<MODELSoGioCongPhongBanSoVoiCongTy>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoGioCongPhongBanSoVoiCongTy", parameters).ToList();

                var responseData = new MODELSoGioCongPhongBanSoVoiCongTyGetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                    TongGioCong = double.Parse(iTongGioCong.Value.ToString())
                };
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELSoGioCongDuAnSoVoiCongTyGetListPagingResponse> ThongKeSoGioCongDuAnSoVoiCongTy(POSTSoGioCongDuAnSoVoiCongTyRequest request)
        {
            var response = new BaseResponse<MODELSoGioCongDuAnSoVoiCongTyGetListPagingResponse>();
            try
            {
                SqlParameter iTongGioCong = new()
                {
                    ParameterName = "@oTongGioCong",
                    SqlDbType = System.Data.SqlDbType.Float,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iTuNgay ",request.TuNgay),
                    new SqlParameter("@iDenNgay ",request.DenNgay),
                    iTongGioCong
                };

                var result = _unitOfWork.GetRepository<MODELSoGioCongDuAnSoVoiCongTy>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoGioCongDuAnSoVoiCongTy", parameters).ToList();

                var responseData = new MODELSoGioCongDuAnSoVoiCongTyGetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                    TongGioCong = double.Parse(iTongGioCong.Value.ToString())
                };
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeSoDuAnQuaHanSoVoiCongTy(POSTSoDuAnQuaHanSoVoiCongTyRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iTuNgay",request.TuNgay),
                    new SqlParameter("@iDenNgay",request.DenNgay),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELSoDuAnQuaHanSoVoiCongTy>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoDuAnQuaHanSoVoiCongTy", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeSoGioCongQuaHanSoVoiCongTy(POSTSoGioCongQuaHanSoVoiCongTyRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTongSoGio = new()
                {
                    ParameterName = "@oTongSoGio",
                    SqlDbType = System.Data.SqlDbType.Float,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iTuNgay",request.TuNgay),
                    new SqlParameter("@iDenNgay",request.DenNgay),
                    iTongSoGio
                };

                var result = _unitOfWork.GetRepository<MODELSoGioCongQuaHanSoVoiCongTy>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoGioCongQuaHanSoVoiCongTy", parameters)
                    .ToList();

                var responseData = new MODELSoGioCongQuaHanSoVoiCongTyGetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                    TongSoGio = Convert.ToDouble(iTongSoGio.Value)
                };
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeSoGioCongQuaHanSoVoiPhongBan(POSTSoGioCongQuaHanSoVoiPhongBanRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTongSoGio = new()
                {
                    ParameterName = "@oTongSoGio",
                    SqlDbType = System.Data.SqlDbType.Float,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId),
                    new SqlParameter("@iTuNgay",request.TuNgay),
                    new SqlParameter("@iDenNgay",request.DenNgay),
                    iTongSoGio
                };

                var result = _unitOfWork.GetRepository<MODELSoGioCongQuaHanSoVoiPhongBan>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_SoGioCongQuaHanSoVoiPhongBan", parameters)
                    .ToList();

                var responseData = new MODELSoGioCongQuaHanSoVoiPhongBanGetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                    TongSoGio = Convert.ToDouble(iTongSoGio.Value)
                };
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeCaNhanQuaHan2ThangLienTiep(POSTCaNhanQuaHan2ThangLienTiepRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iTuNgay",request.TuNgay),
                    new SqlParameter("@iDenNgay",request.DenNgay)
                };

                var result = _unitOfWork.GetRepository<MODELCaNhanQuaHan2ThangLienTiep>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_CaNhanQuaHan2ThangLienTiep", parameters)
                    .ToList();

                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                };
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeNhanVienCoSoGioVuotMucChuan(POSTNhanVienCoSoGioVuotMucChuanRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId),
                    new SqlParameter("@iThoiGian",request.ThoiGian)
                };

                var result = _unitOfWork.GetRepository<MODELNhanVienCoSoGioVuotMucChuan>()
                    .ExcuteStoredProcedure("sp_THONGKE_THONGKEVIEC_NhanVienCoSoGioVuotMucChuan", parameters)
                    .ToList();

                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = result.Count,
                };

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
    }
}

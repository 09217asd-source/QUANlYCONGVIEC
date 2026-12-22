using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using MODELS.BASE;
using MODELS;
using MODELS.NGHIEPVU.KetQuaChamCong.Requests;
using Microsoft.Data.SqlClient;
using MODELS.NGHIEPVU.KetQuaChamCong.Dtos;
using REPONSITORY.NGHIEPVU.KetQuaChamCong;
using AngleSharp.Common;
using Microsoft.Identity.Client;

namespace REPONSITORY.DANHMUC.KetQuaChamCong
{
    [RegisterClassAsTransient]
    public class KetQuaChamCongService : IKetQuaChamCongService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public KetQuaChamCongService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetListPaging(GetListKetQuaChamCongRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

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
                    new SqlParameter("@iDonViId", request.DonViId.HasValue? request.DonViId.Value : DBNull.Value),
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue? request.PhongBanId.Value : DBNull.Value),
                    new SqlParameter("@iDonViVanTaiId", request.DonViVanTaiId.HasValue ? request.DonViVanTaiId.Value : DBNull.Value),
                    new SqlParameter("@iThang", request.Thang),
                    new SqlParameter("@iNam", request.Nam),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };
                // update lại store sp_ChamCong_KetQuaChamCong_GetListPaging -> sp_ChamCong_KetQuaChamCong_GetListPaging_TEST
                var result = _unitOfWork.GetRepository<MODELKetQuaChamCongGetListPaging>().ExcuteStoredProcedure("sp_ChamCong_KetQuaChamCong_GetListPaging_TEST", parameters).ToList();
                foreach(var item in result)
                {
                    int tongCong = Convert.ToInt32(item.TongCongOm) + Convert.ToInt32(item.TongCongPhep) + Convert.ToInt32(item.TongCongCa) + Convert.ToInt32(item.TongCongHocHop);
                    item.TongCong = tongCong;
                }
                
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        //GET BY ID
        public BaseResponse<MODELKetQuaChamCong> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELKetQuaChamCong>();
            try
            {
                var result = new MODELKetQuaChamCong();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllKetQuaChamCongRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_ChamCong_KetQuaChamCong_GetAllForCombobox", new[]
            {
                new SqlParameter("@iDonViId", request.DonViId),
                new SqlParameter("@iDonViVanTaiId", request.DonViVanTaiId)
            }).ToList();
            response.Data = data.ToList();

            return response;
        }
    }
}

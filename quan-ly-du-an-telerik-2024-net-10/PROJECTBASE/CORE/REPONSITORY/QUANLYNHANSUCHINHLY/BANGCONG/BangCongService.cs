using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGCONG.Request;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.BANGCONG
{
    [RegisterClassAsTransient]
    public class BangCongService: IBangCongService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public BangCongService(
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
        public BaseResponse<GetListPagingResponse> GetList(PostBangCongRequests request)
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
                    new SqlParameter("@iThang", request.Thang.HasValue ? (object)request.Thang : DBNull.Value),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay : DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId.HasValue ? request.NoiLamViecId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iNhanSuId", request.NhanSuId.HasValue ? request.NhanSuId : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBangCong>().ExcuteStoredProcedure("sp_BANGCONGCHINHLY_GetListPaging", parameters).ToList();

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
        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetListNhanSuByNoiLamViecId_Combobox(GetNhanSuComboboxRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_NHANSUBYNOILAMVIEC_GetListCombobox", new[]
            {
                new SqlParameter("@iNoiLamViecId", request.NoiLamViecId)
            }).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.Text,
                Value = x.Value,
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
    }
}

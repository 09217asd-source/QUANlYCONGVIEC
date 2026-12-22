using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.DUAN.CAYDUAN.Dtos;
using MODELS.DUAN.CAYDUAN.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.DUAN.CAYDUAN
{
    [RegisterClassAsTransient]
    public class CAYDUANService : ICAYDUANService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;

        public CAYDUANService(IUnitOfWork unitOfWork, IMapper mapper)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        //GET LIST
        public BaseResponse<List<MODELCayDuAn>> GetListDuAn(POSTCayDuAnGetListRequest request)
        {
            var response = new BaseResponse<List<MODELCayDuAn>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                };

                var result = _unitOfWork.GetRepository<MODELCayDuAn>()
                    .ExcuteStoredProcedure("sp_DUAN_CAYDUAN_GetListDuAn", parameters)
                    .Select(x =>
                    {
                        // Chuyển đổi chuỗi JSON thành danh sách Level2
                        x.Level2 = JsonConvert.DeserializeObject<List<MODELCayDuAn_GiaiDoanDuAn>>(x.Level2JSON ?? "[]")
                                    ?? new List<MODELCayDuAn_GiaiDoanDuAn>();

                        //// Lặp qua từng Level2 để chuyển đổi chuỗi JSON thành danh sách Level3
                        //if (x.Level2.Any())
                        //{
                        //    foreach (var level2 in x.Level2)
                        //    {
                        //        level2.Level3 = JsonConvert.DeserializeObject<List<MODELCayDuAn_CongViecTrongGiaiDoan>>(level2.Level3JSON ?? "[]")
                        //                        ?? new List<MODELCayDuAn_CongViecTrongGiaiDoan>();
                        //    }
                        //}

                        return x;
                    })
                    .ToList();

                response.Data = result;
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

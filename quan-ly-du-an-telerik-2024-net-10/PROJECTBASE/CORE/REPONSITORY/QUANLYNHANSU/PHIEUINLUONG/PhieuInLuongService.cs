using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;

namespace REPONSITORY.QUANLYNHANSU.PHIEUINLUONG
{
    [RegisterClassAsTransient]
    public class PhieuInLuongService : IPhieuInLuongService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public PhieuInLuongService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<ModelPhieuInLuong> GetPhieuInLuong(GetPhieuInLuongRequest request)
        {
            var response = new BaseResponse<ModelPhieuInLuong>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iNhanSuId", request.NhanSuId),
                    new SqlParameter("@iThangNam", request.ThangNam),
                };

                var data = _unitOfWork.GetRepository<ModelPhieuInLuong>().ExcuteStoredProcedureFirstOrDefault("sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG", parameters);
                if (data != null)
                {
                    if (!string.IsNullOrWhiteSpace(data.DsPhuCapNgoaiLuongJson))
                    {
                        try
                        {
                            data.DsPhuCapNgoaiLuong = Newtonsoft.Json.JsonConvert.DeserializeObject<List<ModelPhuCapNgoaiLuongGroup>>(data.DsPhuCapNgoaiLuongJson);
                        }
                        catch
                        {
                            data.DsPhuCapNgoaiLuong = new List<ModelPhuCapNgoaiLuongGroup>();
                        }
                    }
                    else
                    {
                        data.DsPhuCapNgoaiLuong = new List<ModelPhuCapNgoaiLuongGroup>();
                    }

                    if (!string.IsNullOrWhiteSpace(data.DsPhuCapJson))
                    {
                        try
                        {
                            data.DsPhuCap = Newtonsoft.Json.JsonConvert.DeserializeObject<List<ModelPhuCapGroup>>(data.DsPhuCapJson);
                        }
                        catch
                        {
                            data.DsPhuCap = new List<ModelPhuCapGroup>();
                        }
                    }
                    else
                    {
                        data.DsPhuCap = new List<ModelPhuCapGroup>();
                    }

                    if (!string.IsNullOrWhiteSpace(data.DsGiamTruJson))
                    {
                        try
                        {
                            data.DsGiamTru = Newtonsoft.Json.JsonConvert.DeserializeObject<List<ModelGiamTruGroup>>(data.DsGiamTruJson);
                        }
                        catch
                        {
                            data.DsGiamTru = new List<ModelGiamTruGroup>();
                        }
                    }
                    else
                    {
                        data.DsGiamTru = new List<ModelGiamTruGroup>();
                    }
                }

                response.Data = data;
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

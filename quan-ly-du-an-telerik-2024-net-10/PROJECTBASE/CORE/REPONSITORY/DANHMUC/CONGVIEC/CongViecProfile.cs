using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.CONGVIEC.Dtos;
using MODELS.DANHMUC.CONGVIEC.Requests;

namespace REPONSITORY.DANHMUC.CONGVIEC
{
    internal class CongViecProfile : Profile
    {
        public CongViecProfile()
        {
            CreateMap<DM_CONGVIEC, MODELCongViec>();
            CreateMap<MODELCongViec, DM_CONGVIEC>();
            CreateMap<DM_CONGVIEC, PostCongViecRequest>();
            CreateMap<PostCongViecRequest, DM_CONGVIEC>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.HANGHOA.Dtos;
using MODELS.DANHMUC.HANGHOA.Requests;

namespace REPONSITORY.DANHMUC.DONVI
{
    public class HangHoaProfile : Profile
    {
        public HangHoaProfile()
        {
            CreateMap<DM_HANGHOA, MODELHangHoa>();
            CreateMap<MODELHangHoa, DM_HANGHOA>();
            CreateMap<PostHangHoaRequest, DM_HANGHOA>();
            CreateMap<DM_HANGHOA, PostHangHoaRequest>();
        }
    }
}

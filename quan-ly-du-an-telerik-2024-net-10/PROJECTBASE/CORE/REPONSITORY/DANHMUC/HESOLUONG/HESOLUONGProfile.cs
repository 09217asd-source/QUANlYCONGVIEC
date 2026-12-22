using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.HESOLUONG.Dtos;
using MODELS.DANHMUC.HESOLUONG.Requests;

namespace REPONSITORY.DANHMUC.HESOLUONG
{
    public class HESOLUONGProfile : Profile
    {
        public HESOLUONGProfile()
        {
            CreateMap<DM_HESOLUONG, MODELHeSoLuong>();
            CreateMap<MODELHeSoLuong, DM_HESOLUONG>();
            CreateMap<PostHeSoLuongRequest, DM_HESOLUONG>();
            CreateMap<DM_HESOLUONG, PostHeSoLuongRequest>();
        }
    }
}

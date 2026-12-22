using AutoMapper;
using ENTITIES.DBContent;
using MODELS.HETHONG.CAUHINHHETHONG.Dtos;
using MODELS.HETHONG.CAUHINHHETHONG.Requests;

namespace REPONSITORY.HETHONG.CAUHINHHETHONG
{
    public class CAUHINHHETHONGProfile : Profile
    {
        public CAUHINHHETHONGProfile()
        {
            CreateMap<SYS_CONFIG, MODELCauHinhHeThong>();
            CreateMap<MODELCauHinhHeThong, SYS_CONFIG>();
            CreateMap<PostCauHinhHeThongRequest, SYS_CONFIG>();
            CreateMap<SYS_CONFIG, PostCauHinhHeThongRequest>();
        }
    }
}

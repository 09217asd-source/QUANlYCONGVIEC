using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.HETHONG.EMAIL.Dtos;
using MODELS.HETHONG.EMAIL.Requests;

namespace REPONSITORY.HETHONG.MENU
{
    public class EMAILProfile : Profile
    {
        public EMAILProfile()
        {
            CreateMap<MODELEmail, SYS_EMAIL>();
            CreateMap<SYS_EMAIL, MODELEmail>();
            CreateMap<PostEmailRequest, SYS_EMAIL>();
            CreateMap<SYS_EMAIL, PostEmailRequest>();
            CreateMap<MODELEmailConfig, SYS_CONFIG>();
            CreateMap<SYS_CONFIG, MODELEmailConfig>();
        }
    }
}

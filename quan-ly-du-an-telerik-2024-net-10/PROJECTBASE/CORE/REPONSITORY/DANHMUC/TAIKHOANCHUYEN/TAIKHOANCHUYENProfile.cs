using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Dtos;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Requests;

namespace REPONSITORY.DANHMUC.TAIKHOANCHUYEN
{
    public class TAIKHOANCHUYENProfile: Profile
    {
        public TAIKHOANCHUYENProfile() {
            CreateMap<DM_TAIKHOANCHUYEN, MODELTAIKHOANCHUYEN>();
            CreateMap<MODELTAIKHOANCHUYEN, DM_TAIKHOANCHUYEN>();
            CreateMap<DM_TAIKHOANCHUYEN, PostTAIKHOANCHUYENRequest>();
            CreateMap<PostTAIKHOANCHUYENRequest, DM_TAIKHOANCHUYEN>();
        }
    }
}

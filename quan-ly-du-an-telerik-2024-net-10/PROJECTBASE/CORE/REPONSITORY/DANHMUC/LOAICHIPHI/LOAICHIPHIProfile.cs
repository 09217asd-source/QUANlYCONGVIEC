using AutoMapper;
using MODELS.DANHMUC.LOAICHIPHI.Dtos;
using MODELS.DANHMUC.LOAICHIPHI.Requests;

namespace REPONSITORY.DANHMUC.LOAICHIPHI
{
    public class LOAICHIPHIProfile : Profile
    {
        public LOAICHIPHIProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_LOAICHIPHI, MODELLoaiChiPhi>().ReverseMap();
            CreateMap<ENTITIES.DBContent.DM_LOAICHIPHI, POSTLoaiChiPhiRequest>().ReverseMap();
        }
    }
}

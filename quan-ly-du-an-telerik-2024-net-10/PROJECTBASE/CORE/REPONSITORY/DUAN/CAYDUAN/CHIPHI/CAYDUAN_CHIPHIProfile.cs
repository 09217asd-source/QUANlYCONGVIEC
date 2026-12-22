using AutoMapper;
using MODELS.DUAN.CAYDUAN.CHIPHI.Dtos;
using MODELS.DUAN.CAYDUAN.CHIPHI.Requests;

namespace REPONSITORY.DUAN.CAYDUAN.CHIPHI
{
    public class CAYDUAN_CHIPHIProfile : Profile
    {
        public CAYDUAN_CHIPHIProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_CAYDUAN_CHIPHI, MODELCayDuAn_ChiPhi>().ReverseMap();
            CreateMap<ENTITIES.DBContent.DUAN_CAYDUAN_CHIPHI, POSTCayDuAn_ChiPhiRequest>().ReverseMap();
        }
    }
}

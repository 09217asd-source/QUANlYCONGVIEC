using AutoMapper;
using ENTITIES.DBContent;
using MODELS.HETHONG.CAIDATBAOMAT.Dtos;
using MODELS.HETHONG.CAIDATBAOMAT.Requests;

namespace REPONSITORY.HETHONG.CAUHINHHETHONG
{
    public class CAIDATBAOMATProfile : Profile
    {
        public CAIDATBAOMATProfile()
        {
            CreateMap<SYS_SERCURITYCONFIG, MODELCaiDatBaoMat>();
            CreateMap<MODELCaiDatBaoMat, SYS_SERCURITYCONFIG>();
            CreateMap<SYS_SERCURITYCONFIG, PostCaiDatBaoMatRequest>();
            CreateMap<PostCaiDatBaoMatRequest, SYS_SERCURITYCONFIG>();
        }
    }
}

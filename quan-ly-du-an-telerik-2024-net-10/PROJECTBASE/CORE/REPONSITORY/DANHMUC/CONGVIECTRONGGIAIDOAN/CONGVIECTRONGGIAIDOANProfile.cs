using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Dtos;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Requests;

namespace REPONSITORY.DANHMUC.CONGVIECTRONGGIAIDOAN;

public class CONGVIECTRONGGIAIDOANProfile : Profile
{
    public CONGVIECTRONGGIAIDOANProfile()
    {
        CreateMap<DM_CONGVIECTRONGGIAIDOAN, MODELCongViecTrongGiaiDoan>();
        CreateMap<MODELCongViecTrongGiaiDoan, DM_CONGVIECTRONGGIAIDOAN>();
        CreateMap<DM_CONGVIECTRONGGIAIDOAN, PostCongViecTrongGiaiDoanRequest>();
        CreateMap<PostCongViecTrongGiaiDoanRequest, DM_CONGVIECTRONGGIAIDOAN>();
    }
}
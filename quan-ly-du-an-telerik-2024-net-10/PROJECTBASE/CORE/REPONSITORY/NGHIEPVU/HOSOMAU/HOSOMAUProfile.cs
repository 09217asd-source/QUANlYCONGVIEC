using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.NGHIEPVU.HOSOMAU.Dtos;
using MODELS.NGHIEPVU.HOSOMAU.Requests;

namespace REPONSITORY.NGHIEPVU.HOSOMAU;

public class HOSOMAUProfile : Profile
{
    public HOSOMAUProfile()
    {
        CreateMap<NGHIEPVU_HOSOMAU, MODELHoSoMau>();
        CreateMap<MODELHoSoMau, NGHIEPVU_HOSOMAU>();
        CreateMap<PostHoSoMauRequest, NGHIEPVU_HOSOMAU>();
        CreateMap<NGHIEPVU_HOSOMAU, PostHoSoMauRequest>();
        //TepDinhKem
        CreateMap<NGHIEPVU_HOSOMAU_BIEUMAU, MODELHoSoMau_BieuMau>();
        CreateMap<MODELHoSoMau_BieuMau, NGHIEPVU_HOSOMAU_BIEUMAU>();
        CreateMap<NGHIEPVU_HOSOMAU_BIEUMAU, PostHoSoMau_BieuMauRequest>();
        CreateMap<PostHoSoMau_BieuMauRequest, NGHIEPVU_HOSOMAU_BIEUMAU>();
        CreateMap<NGHIEPVU_HOSOMAU_BIEUMAU, MODELTepDinhKem>();
        CreateMap<MODELTepDinhKem, NGHIEPVU_HOSOMAU_BIEUMAU>();
    }
}
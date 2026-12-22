using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.HOSODUAN.Dtos;
using MODELS.DUAN.HOSODUAN.Requests;

namespace REPONSITORY.DUAN.HOSODUAN;

public class HOSODUANProfile : Profile
{
    public HOSODUANProfile()
    {
        CreateMap<DUAN_HOSODUAN, MODELHoSoDuAn>();
        CreateMap<MODELHoSoDuAn, DUAN_HOSODUAN>();
        CreateMap<PostHoSoDuAnRequest, DUAN_HOSODUAN>();
        CreateMap<DUAN_HOSODUAN, PostHoSoDuAnRequest>();
        //TepDinhKem
        CreateMap<DUAN_HOSODUAN_TEPDINHKEM, MODELHoSoDuAn_TepDinhKem>();
        CreateMap<MODELHoSoDuAn_TepDinhKem, DUAN_HOSODUAN_TEPDINHKEM>();
        CreateMap<DUAN_HOSODUAN_TEPDINHKEM, PostHoSoDuAn_TepDinhKemRequest>();
        CreateMap<PostHoSoDuAn_TepDinhKemRequest, DUAN_HOSODUAN_TEPDINHKEM>();
        CreateMap<MODELHoSoDuAn_TepDinhKem_SP, MODELTepDinhKem>();
        CreateMap<MODELTepDinhKem, MODELHoSoDuAn_TepDinhKem_SP>();
        CreateMap<MODELTepDinhKem, DUAN_HOSODUAN_TEPDINHKEM>();
        CreateMap<DUAN_HOSODUAN_TEPDINHKEM, MODELTepDinhKem>();
    }
}
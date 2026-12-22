using AutoMapper;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_KEHOACHXAYDUNG
{
    public class KEHOACXAYDUNGProfile : Profile
    {
        public KEHOACXAYDUNGProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG, MODELKeHoachXayDung>();
            CreateMap<MODELKeHoachXayDung, ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG, POSTKeHoachXayDungRequest>();
            CreateMap<POSTKeHoachXayDungRequest, ENTITIES.DBContent.DUAN_QUANLYDUAN_KEHOACHXAYDUNG>();
        }
    }
}

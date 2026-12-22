using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using MODELS.QUANLYNHANSU.NGHIPHEP.Requests;

namespace REPONSITORY.QUANLYNHANSU.NGHIPHEP
{
    public class NGHIPHEPProfile : Profile
    {
        public NGHIPHEPProfile()
        {
            CreateMap<MODELNghiPhep, NS_NGHIPHEP>();
            CreateMap<NS_NGHIPHEP, MODELNghiPhep>();
            CreateMap<NS_NGHIPHEP, POSTNghiPhepRequest>();
            CreateMap<POSTNghiPhepRequest, NS_NGHIPHEP>();
        }
    }
}

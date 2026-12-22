using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests;

namespace REPONSITORY.QUANLYNHANSU.LAMVIECTAINHA
{
    public class LAMVIECTAINHAProfile : Profile
    {
        public LAMVIECTAINHAProfile()
        {
            CreateMap<NS_LAMVIECTAINHA, MODELLamViecTaiNha>();
            CreateMap<MODELLamViecTaiNha, NS_LAMVIECTAINHA>();
            CreateMap<NS_LAMVIECTAINHA, POSTLamViecTaiNhaRequest>();
            CreateMap<POSTLamViecTaiNhaRequest, NS_LAMVIECTAINHA>();
        }
    }
}

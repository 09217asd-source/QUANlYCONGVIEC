using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Dtos;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Requests;

namespace REPONSITORY.QUANLYNHANSU.PCCOMTRUA
{
    public class PCCOMTRUAProfile : Profile
    {
        public PCCOMTRUAProfile()
        {
            CreateMap<NHANSU_PHUCAP_COMTRUA, MODELPhuCapComTrua>();
            CreateMap<MODELPhuCapComTrua, NHANSU_PHUCAP_COMTRUA>();
            CreateMap<PostPhuCapComTruaRequest, NHANSU_PHUCAP_COMTRUA>();
            CreateMap<NHANSU_PHUCAP_COMTRUA, PostPhuCapComTruaRequest>();

            CreateMap<NHANSU_PHUCAP_COMTRUA_CHITIET, MODELPhuCapComTruaChiTiet>();
            CreateMap<MODELPhuCapComTruaChiTiet, NHANSU_PHUCAP_COMTRUA_CHITIET>();
            CreateMap<PostPhuCapComTruaChiTietRequest, NHANSU_PHUCAP_COMTRUA_CHITIET>();
            CreateMap<NHANSU_PHUCAP_COMTRUA_CHITIET, PostPhuCapComTruaChiTietRequest>();
            CreateMap<MODELPhuCapComTruaChiTiet, PostPhuCapComTruaChiTietRequest>();
            CreateMap<PostPhuCapComTruaChiTietRequest, MODELPhuCapComTruaChiTiet>();
        }
    }
}

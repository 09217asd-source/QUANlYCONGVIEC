using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.PCXANGXE.Dtos;
using MODELS.QUANLYNHANSU.PCXANGXE.Requests;

namespace REPONSITORY.QUANLYNHANSU.PCXANGXE
{
    public class PCXANGXEProfile : Profile
    {
        public PCXANGXEProfile()
        {
            CreateMap<NHANSU_PHUCAP_XANGXE, MODELPhuCapXangXe>();
            CreateMap<MODELPhuCapXangXe, NHANSU_PHUCAP_XANGXE>();
            CreateMap<PostPhuCapXangXeRequest, NHANSU_PHUCAP_XANGXE>();
            CreateMap<NHANSU_PHUCAP_XANGXE, PostPhuCapXangXeRequest>();

            CreateMap<NHANSU_PHUCAP_XANGXE_CHITIET, MODELPhuCapXangXeChiTiet>();
            CreateMap<MODELPhuCapXangXeChiTiet, NHANSU_PHUCAP_XANGXE_CHITIET>();
            CreateMap<PostPhuCapXangXeChiTietRequest, NHANSU_PHUCAP_XANGXE_CHITIET>();
            CreateMap<NHANSU_PHUCAP_XANGXE_CHITIET, PostPhuCapXangXeChiTietRequest>();
            CreateMap<MODELPhuCapXangXeChiTiet, PostPhuCapXangXeChiTietRequest>();
            CreateMap<PostPhuCapXangXeChiTietRequest, MODELPhuCapXangXeChiTiet>();
        }
    }
}

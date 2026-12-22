using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.PCKHAC.Dtos;
using MODELS.QUANLYNHANSU.PCKHAC.Requests;

namespace REPONSITORY.QUANLYNHANSU.PCKHAC
{
    public class PCKHACProfile : Profile
    {
        public PCKHACProfile()
        {
            CreateMap<NHANSU_PHUCAP_KHAC, MODELPhuCapKhac>();
            CreateMap<MODELPhuCapKhac, NHANSU_PHUCAP_KHAC>();
            CreateMap<PostPhuCapKhacRequest, NHANSU_PHUCAP_KHAC>();
            CreateMap<NHANSU_PHUCAP_KHAC, PostPhuCapKhacRequest>();

            CreateMap<NHANSU_PHUCAP_KHAC_CHITIET, MODELPhuCapKhacChiTiet>();
            CreateMap<MODELPhuCapKhacChiTiet, NHANSU_PHUCAP_KHAC_CHITIET>();
            CreateMap<PostPhuCapKhacChiTietRequest, NHANSU_PHUCAP_KHAC_CHITIET>();
            CreateMap<NHANSU_PHUCAP_KHAC_CHITIET, PostPhuCapKhacChiTietRequest>();
            CreateMap<MODELPhuCapKhacChiTiet, PostPhuCapKhacChiTietRequest>();
            CreateMap<PostPhuCapKhacChiTietRequest, MODELPhuCapKhacChiTiet>();
        }
    }
}

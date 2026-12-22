using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Dtos;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;

namespace REPONSITORY.QUANLYTAISAN
{
    public class ThongTinTaiSanProfile : Profile
    {
        public ThongTinTaiSanProfile()
        {
            CreateMap<ENTITIES.DBContent.THONGTINTAISAN, MODELThongTinTaiSan>();
            CreateMap<MODELThongTinTaiSan, ENTITIES.DBContent.THONGTINTAISAN>();
            CreateMap<ENTITIES.DBContent.THONGTINTAISAN, PostThongTinTaiSanRequest>();
            CreateMap<PostThongTinTaiSanRequest, ENTITIES.DBContent.THONGTINTAISAN>();

            CreateMap<THONGTINTAISAN_CHUYENGIAO, MODELChuyenGiaoTaiSan>().ReverseMap();

            CreateMap<PostLichSuSuDungTaiSanRequest, THONGTINTAISAN_LICHSUSUDUNG>();
            CreateMap<THONGTINTAISAN_LICHSUSUDUNG, PostLichSuSuDungTaiSanRequest>();
        }
    }
}

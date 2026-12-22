using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Dtos;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Requests;

namespace REPONSITORY.QUANLYTAISAN.TAISANCANXULY
{
    public class TAISANCANXULYProfile : Profile
    {
        public TAISANCANXULYProfile()
        {
            CreateMap<MODELTaiSanCanXuLy, TAISAN_TAISANCANXULY>().ReverseMap();
            CreateMap<POSTTaiSanCanXuLyRequest, TAISAN_TAISANCANXULY>().ReverseMap();
        }
    }
}

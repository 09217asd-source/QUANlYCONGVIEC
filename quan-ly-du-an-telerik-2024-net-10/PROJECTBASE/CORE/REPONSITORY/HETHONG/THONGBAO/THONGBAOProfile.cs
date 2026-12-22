using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.HETHONG.HETHONGTHONGBAO.Dtos;
using MODELS.HETHONG.HETHONGTHONGBAO.Requests;

namespace REPONSITORY.HETHONG.THONGBAO
{
    public class THONGBAOProfile : Profile
    {
        public THONGBAOProfile()
        {
            CreateMap<HETHONG_THONGBAO, MODELThongBao>();
            CreateMap<MODELThongBao, HETHONG_THONGBAO>();
            CreateMap<PostThongBaoRequest, HETHONG_THONGBAO>();
            CreateMap<HETHONG_THONGBAO, PostThongBaoRequest>();

            CreateMap<HETHONG_THONGBAO_TEPDINHKEM, MODELTepDinhKem>().ReverseMap();
        }
    }
}

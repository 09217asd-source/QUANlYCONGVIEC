using AutoMapper;
using MODELS.DUAN.QUANLYDUAN_PHANCONGNHANSU.Dtos;
using MODELS.DUAN.QUANLYDUAN_PHANCONGNHANSU.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_PhanCongNhanSu
{
    public class PHANCONGNHANSUProfile : Profile
    {
        public PHANCONGNHANSUProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU, MODELPhanCongNhanSu>();
            CreateMap<MODELPhanCongNhanSu, ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU, POSTPhanCongNhanSuRequest>();
            CreateMap<POSTPhanCongNhanSuRequest, ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>();
        }
    }
}

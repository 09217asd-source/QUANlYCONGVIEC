using AutoMapper;
using MODELS.DANHMUC.CHUDAUTU.Dtos;
using MODELS.DANHMUC.CHUDAUTU.Requests;

namespace REPONSITORY.DANHMUC.CHUDAUTU
{
    public class CHUDAUTUProfile : Profile
    {
        public CHUDAUTUProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_CHUDAUTU, MODELChuDauTu>().ReverseMap();
            CreateMap<ENTITIES.DBContent.DM_CHUDAUTU, POSTChuDauTuRequest>().ReverseMap();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.CHUCDANH.Dtos;
using MODELS.DANHMUC.CHUCDANH.Requests;

namespace REPONSITORY.DANHMUC.CHUCDANH
{
    public class CHUCDANHProfile : Profile
    {
        public CHUCDANHProfile()
        {
            CreateMap<DM_CHUCDANH, MODELChucDanh>();
            CreateMap<MODELChucDanh, DM_CHUCDANH>();
            CreateMap<PostChucDanhRequest, DM_CHUCDANH>();
            CreateMap<DM_CHUCDANH, PostChucDanhRequest>();
        }
    }
}

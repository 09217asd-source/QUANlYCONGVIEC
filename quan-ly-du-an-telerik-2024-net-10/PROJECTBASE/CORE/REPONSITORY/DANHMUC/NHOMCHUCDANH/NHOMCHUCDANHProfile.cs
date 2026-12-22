using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.NHOMCHUCDANH.Dtos;
using MODELS.DANHMUC.NHOMCHUCDANH.Requests;

namespace REPONSITORY.DANHMUC.NHOMCHUCDANH
{
    public class NHOMCHUCDANHProfile : Profile
    {
        public NHOMCHUCDANHProfile()
        {
            CreateMap<DM_NHOMCHUCDANH, MODELNhomChucDanh>();
            CreateMap<MODELNhomChucDanh, DM_NHOMCHUCDANH>();
            CreateMap<PostNhomChucDanhRequest, DM_NHOMCHUCDANH>();
            CreateMap<DM_NHOMCHUCDANH, PostNhomChucDanhRequest>();
        }
    }
}

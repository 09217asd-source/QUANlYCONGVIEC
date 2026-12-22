using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LOAICONGVIEC.Dtos;
using MODELS.DANHMUC.LOAICONGVIEC.Requests;

namespace REPONSITORY.DANHMUC.LOAICONGVIEC
{
    internal class LOAICONGVIECProfile : Profile
    {
        public LOAICONGVIECProfile()
        {
            CreateMap<DM_LOAICONGVIEC, MODELLoaiCongViec>();
            CreateMap<MODELLoaiCongViec, DM_LOAICONGVIEC>();
            CreateMap<DM_LOAICONGVIEC, PostLoaiCongViecRequest>();
            CreateMap<PostLoaiCongViecRequest, DM_LOAICONGVIEC>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LOAIHOPDONG.Dtos;
using MODELS.DANHMUC.LOAIHOPDONG.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOPDONG
{
    internal class LOAIHOPDONGProfile : Profile
    {
        public LOAIHOPDONGProfile()
        {
            CreateMap<DM_LOAIHOPDONG, MODELLoaiHopDong>();
            CreateMap<MODELLoaiHopDong, DM_LOAITAICHINH>();
            CreateMap<DM_LOAIHOPDONG, PostLoaiHopDongRequest>();
            CreateMap<PostLoaiHopDongRequest, DM_LOAIHOPDONG>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Dtos;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOPDONGLAODONG
{
    internal class LOAIHOPDONGLAODONGProfile : Profile
    {
        public LOAIHOPDONGLAODONGProfile()
        {
            CreateMap<DM_LOAIHOPDONGLAODONG, MODELLoaiHopDongLaoDong>();
            CreateMap<DM_LOAIHOPDONGLAODONG, PostLoaiHopDongLaoDongRequest>();
            CreateMap<PostLoaiHopDongLaoDongRequest, DM_LOAIHOPDONGLAODONG>()
                .ForMember(d => d.NgayTao, opt => opt.Ignore())
                .ForMember(d => d.NguoiTao, opt => opt.Ignore())
                .ForMember(d => d.NgaySua, opt => opt.Ignore())
                .ForMember(d => d.NguoiSua, opt => opt.Ignore())
                .ForMember(d => d.NgayXoa, opt => opt.Ignore())
                .ForMember(d => d.NguoiXoa, opt => opt.Ignore())
                .ForMember(d => d.IsDeleted, opt => opt.Ignore());
        }
    }
}

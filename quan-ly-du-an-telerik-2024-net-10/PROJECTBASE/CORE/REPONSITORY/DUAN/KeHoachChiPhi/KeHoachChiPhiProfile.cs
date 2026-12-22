using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;

namespace REPONSITORY.DUAN.KeHoachChiPhi
{
    public class KeHoachChiPhiProfile : Profile
    {
        public KeHoachChiPhiProfile()
        {
            CreateMap<DUAN_KEHOACH_CHIPHI, MODELKeHoachChiPhi>();
            CreateMap<DUAN_KEHOACH_CHIPHI_LICHSU, MODELKeHoachChiPhi>();
            CreateMap<DUAN_KEHOACH_CHIPHI, MODELKeHoachChiPhiGetList>();
            CreateMap<MODELKeHoachChiPhi, DUAN_KEHOACH_CHIPHI>();
            CreateMap<DUAN_KEHOACH_CHIPHI, PostKeHoachChiPhiRequest>();
            CreateMap<PostKeHoachChiPhiRequest, DUAN_KEHOACH_CHIPHI>();

            CreateMap<DUAN_KEHOACH_CHIPHI_CHITIET, MODELKeHoachChiPhi_ChiTiet>();
            CreateMap<MODELKeHoachChiPhi_ChiTiet, DUAN_KEHOACH_CHIPHI_CHITIET>();
            CreateMap<DUAN_KEHOACH_CHIPHI_CHITIET, PostKeHoachChiPhi_ChiTietRequest>();
            CreateMap<PostKeHoachChiPhi_ChiTietRequest, DUAN_KEHOACH_CHIPHI_CHITIET>();

            CreateMap<DUAN_KEHOACH_TIENDO, MODELKeHoachChiPhi_TienDo>();
            CreateMap<MODELKeHoachChiPhi_TienDo, DUAN_KEHOACH_TIENDO>();
            CreateMap<DUAN_KEHOACH_TIENDO, PostKeHoachChiPhi_TienDoRequest>();
            CreateMap<PostKeHoachChiPhi_TienDoRequest, DUAN_KEHOACH_TIENDO>();
        }
    }
}

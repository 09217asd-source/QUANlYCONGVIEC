using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests;

namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG.CHITIET
{
    public class QUANLYTHANHTOANTAMUNG_CHITIETProfile : Profile
    {
        public QUANLYTHANHTOANTAMUNG_CHITIETProfile()
        {
            CreateMap<DM_QUANLYTHANHTOANTAMUNG_CHITIET, MODELThanhToanTamUngChiTiet>();
            CreateMap<MODELThanhToanTamUngChiTiet, DM_QUANLYTHANHTOANTAMUNG_CHITIET>();
            CreateMap<DM_QUANLYTHANHTOANTAMUNG_CHITIET, PostThanhToanTamUngChiTietRequest>();
            CreateMap<PostThanhToanTamUngChiTietRequest, DM_QUANLYTHANHTOANTAMUNG_CHITIET>();

        }
    }
}

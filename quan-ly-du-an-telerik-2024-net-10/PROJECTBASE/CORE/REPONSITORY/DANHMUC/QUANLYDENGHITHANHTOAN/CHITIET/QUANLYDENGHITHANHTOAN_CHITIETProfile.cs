using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests;

namespace REPONSITORY.DANHMUC.QUANLYDENGHITHANHTOAN.CHITIET
{
    public class QUANLYDENGHITHANHTOAN_CHITIETProfile : Profile
    {
        public QUANLYDENGHITHANHTOAN_CHITIETProfile()
        {
            CreateMap<DM_QUANLYDENGHITHANHTOAN_CHITIET, MODELDeNghiThanhToanChiTiet>();
            CreateMap<MODELDeNghiThanhToanChiTiet, DM_QUANLYDENGHITHANHTOAN_CHITIET>();
            CreateMap<DM_QUANLYDENGHITHANHTOAN_CHITIET, PostDeNghiThanhToanChiTietRequest>();
            CreateMap<PostDeNghiThanhToanChiTietRequest, DM_QUANLYDENGHITHANHTOAN_CHITIET>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;

namespace REPONSITORY.DANHMUC.QUANLYTAMUNG
{
    public class QUANLYTAMUNGProfile : Profile
    {
        public QUANLYTAMUNGProfile()
        {
            CreateMap<DM_QUANLYTAMUNG, MODELQuanLyTamUng>();
            CreateMap<MODELQuanLyTamUng, DM_QUANLYTAMUNG>();
            CreateMap<DM_QUANLYTAMUNG, PostQuanLyTamUngRequest>();
            CreateMap<PostQuanLyTamUngRequest, DM_QUANLYTAMUNG>();

            CreateMap<POSTXetDuyetQuanlyTamUngRequest, PostQuanLyTamUngRequest>().ReverseMap();
        }
    }
}

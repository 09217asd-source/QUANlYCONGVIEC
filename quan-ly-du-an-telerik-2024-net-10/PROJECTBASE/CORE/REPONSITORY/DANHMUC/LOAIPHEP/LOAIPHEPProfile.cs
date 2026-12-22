using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LOAIPHEP.Dtos;
using MODELS.DANHMUC.LOAIPHEP.Requests;

namespace REPONSITORY.DANHMUC.LOAIPHEP
{
    public class LOAIPHEPProfile : Profile
    {
        public LOAIPHEPProfile()
        {
            CreateMap<DM_LOAIPHEP, MODELLoaiPhep>();
            CreateMap<MODELLoaiPhep, DM_LOAIPHEP>();
            CreateMap<DM_LOAIPHEP, POSTLoaiPhepRequest>();
            CreateMap<POSTLoaiPhepRequest, DM_LOAIPHEP>();
        }
    }
}

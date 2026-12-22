using AutoMapper;

namespace REPONSITORY.DANHMUC.LOAIHANGHOA
{
    public class LOAIHANGHOAProfile : Profile
    {
        public LOAIHANGHOAProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_LOAIHANGHOA, MODELS.DANHMUC.LOAIHANGHOA.Dtos.MODELLoaiHangHoa>();
            CreateMap<MODELS.DANHMUC.LOAIHANGHOA.Dtos.MODELLoaiHangHoa, ENTITIES.DBContent.DM_LOAIHANGHOA>();
            CreateMap<ENTITIES.DBContent.DM_LOAIHANGHOA, MODELS.DANHMUC.LOAIHANGHOA.Requests.POSTLoaiHangHoaRequest>();
            CreateMap<MODELS.DANHMUC.LOAIHANGHOA.Requests.POSTLoaiHangHoaRequest, ENTITIES.DBContent.DM_LOAIHANGHOA>();
        }
    }
}

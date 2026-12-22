using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.HINHTHUCDAOTAO.Dtos;
using MODELS.DANHMUC.HINHTHUCDAOTAO.Requests;

namespace REPONSITORY.DANHMUC.HINHTHUCDAOTAO
{
    public class HINHTHUCDAOTAOProfile : Profile
    {
        public HINHTHUCDAOTAOProfile()
        {
            CreateMap<DM_HINHTHUCDAOTAO, MODELHinhThucDaoTao>();
            CreateMap<MODELHinhThucDaoTao, DM_HINHTHUCDAOTAO>();
            CreateMap<PostHinhThucDaoTaoRequest, DM_HINHTHUCDAOTAO>();
            CreateMap<DM_HINHTHUCDAOTAO, PostHinhThucDaoTaoRequest>();
        }
    }
}

using AutoMapper;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoMapper;
using MODELS.DANHMUC.BAOCAOCONGTAC.Dtos;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;

namespace REPONSITORY.DANHMUC.BAOCAOCONGTAC
{
    public class BAOCAOCONGTACProfile : Profile
    {
        public BAOCAOCONGTACProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_BAOCAOCONGTAC, MODELBaoCaoCongTac>();
            CreateMap<MODELBaoCaoCongTac, ENTITIES.DBContent.DM_BAOCAOCONGTAC>();
            CreateMap<PostBaoCaoCongTacRequest, ENTITIES.DBContent.DM_BAOCAOCONGTAC>();
            CreateMap<ENTITIES.DBContent.DM_BAOCAOCONGTAC, PostBaoCaoCongTacRequest>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LYDO.Dtos;
using MODELS.DANHMUC.LYDO.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.LYDO
{
    public class LYDOProfile : Profile
    {
        public LYDOProfile()
        {
            CreateMap<DM_LYDO, MODELLyDo>();
            CreateMap<MODELLyDo, DM_LYDO>();
            CreateMap<DM_LYDO, PostLyDoRequest>();
            CreateMap<PostLyDoRequest, DM_LYDO>();
        }
    }
}

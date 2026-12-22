using AutoMapper;
using MODELS.DANHMUC.LOAITAISAN.Dtos;
using MODELS.DANHMUC.LOAITAISAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.LOAITAISAN
{
    public class LoaiTaiSanProfile : Profile
    {
        public LoaiTaiSanProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_LOAITAISAN, MODELLoaiTaiSan>();
            CreateMap<MODELLoaiTaiSan, ENTITIES.DBContent.DM_LOAITAISAN>();
            CreateMap<ENTITIES.DBContent.DM_LOAITAISAN, PostLoaiTaiSanRequest>();
            CreateMap<PostLoaiTaiSanRequest, ENTITIES.DBContent.DM_LOAITAISAN>();
        }
    }
}

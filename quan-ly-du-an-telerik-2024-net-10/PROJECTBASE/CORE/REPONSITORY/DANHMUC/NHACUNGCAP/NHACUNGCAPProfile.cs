using AutoMapper;
using MODELS.DANHMUC.NHACUNGCAP.Dtos;
using MODELS.DANHMUC.NHACUNGCAP.Request;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.NHACUNGCAP
{
    public class NhaCungCapProfile : Profile
    {
        public NhaCungCapProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_NHACUNGCAP, MODELNhaCungCap>();
            CreateMap<MODELNhaCungCap, ENTITIES.DBContent.DM_NHACUNGCAP>();
            CreateMap<ENTITIES.DBContent.DM_NHACUNGCAP, PostNhaCungCapRequest>();
            CreateMap<PostNhaCungCapRequest, ENTITIES.DBContent.DM_NHACUNGCAP>();
        }
    }
}

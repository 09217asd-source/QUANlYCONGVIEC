using AutoMapper;
using MODELS.BASE;
using MODELS.DUAN.NOIDUNGYEUCAU.Dtos;
using MODELS.DUAN.NOIDUNGYEUCAU.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.NOIDUNGYEUCAU
{
    public class NOIDUNGYEUCAUProfile : Profile
    {
        public NOIDUNGYEUCAUProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU, ModelNoiDungYeuCau>().ReverseMap();
            CreateMap<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU, PostNoiDungYeuCauRequest>().ReverseMap();
            CreateMap<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM, MODELTepDinhKem>().ReverseMap();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYXE.Dtos;
using MODELS.DANHMUC.QUANLYXE.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.QUANLYXE
{
    public class QUANLYXEProfile : Profile
    {
        public QUANLYXEProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_QUANLYXE, MODELQuanLyXe>();
            CreateMap<MODELQuanLyXe, ENTITIES.DBContent.DM_QUANLYXE>();
            CreateMap<PostQuanLyXeRequest, ENTITIES.DBContent.DM_QUANLYXE>();
            CreateMap<ENTITIES.DBContent.DM_QUANLYXE, PostQuanLyXeRequest>();
            //TepDinhKem
            CreateMap<DM_BAOCAOCONGTAC_TEPDINHKEM, MODELTepDinhKem>();
            CreateMap<MODELTepDinhKem, DM_BAOCAOCONGTAC_TEPDINHKEM>();
        }
    }
}

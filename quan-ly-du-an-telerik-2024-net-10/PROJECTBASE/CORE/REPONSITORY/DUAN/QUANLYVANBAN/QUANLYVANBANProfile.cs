using AutoMapper;
using ENTITIES.DBContent;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYCHUNGTU.Dtos;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;
using MODELS.DUAN.QUANLYVANBAN.Dtos;
using MODELS.DUAN.QUANLYVANBAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.QUANLYVANBAN
{
    public class QUANLYVANBANProfile : Profile
    {
        public QUANLYVANBANProfile()
        {
            CreateMap<MODELQuanLyVanBan, DUAN_QUANLYVANBAN>();
            CreateMap<MODELQuanLyVanBan, DUAN_QUANLYVANBAN>().ReverseMap();
            CreateMap<DUAN_QUANLYVANBAN, PostQuanLyVanBanRequests>();
            CreateMap<PostQuanLyVanBanRequests, DUAN_QUANLYVANBAN>();
            CreateMap<DUAN_QUANLYVANBAN_TEPDINHKEM, MODELTepDinhKem>();
            CreateMap<MODELTepDinhKem, DUAN_QUANLYVANBAN_TEPDINHKEM>();
        }
    }
}


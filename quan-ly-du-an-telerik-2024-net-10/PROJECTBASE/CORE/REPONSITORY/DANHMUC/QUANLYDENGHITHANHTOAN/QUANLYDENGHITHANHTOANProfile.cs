using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.QUANLYDENGHITHANHTOAN
{
    public class QUANLYDENGHITHANHTOANProfile : Profile
    {
        public QUANLYDENGHITHANHTOANProfile()
        {
            CreateMap<DM_QUANLYDENGHITHANHTOAN, MODELQuanLyDeNghiThanhToan>();
            CreateMap<MODELQuanLyDeNghiThanhToan, DM_QUANLYDENGHITHANHTOAN>();
            CreateMap<DM_QUANLYDENGHITHANHTOAN, PostQuanLyDeNghiThanhToanRequest>();
            CreateMap<PostQuanLyDeNghiThanhToanRequest, DM_QUANLYDENGHITHANHTOAN>();
        }
    }
}

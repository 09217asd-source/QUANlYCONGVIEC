using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG
{
    public class QUANLYTHANHTOANTAMUNGProfile : Profile
    {
        public QUANLYTHANHTOANTAMUNGProfile()
        {
            CreateMap<DM_QUANLYTHANHTOANTAMUNG, MODELQuanLyThanhToanTamUng>();
            CreateMap<MODELQuanLyThanhToanTamUng, DM_QUANLYTHANHTOANTAMUNG>();
            CreateMap<DM_QUANLYTHANHTOANTAMUNG, PostQuanLyThanhToanTamUngRequest>();
            CreateMap<PostQuanLyThanhToanTamUngRequest, DM_QUANLYTHANHTOANTAMUNG>();
            CreateMap<QUANLYTHANHTOANTAMUNG_DINHKEM, MODELTepDinhKem>();
            CreateMap<MODELTepDinhKem, QUANLYTHANHTOANTAMUNG_DINHKEM>();
        }
    }
}

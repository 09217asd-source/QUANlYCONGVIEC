using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYCHUNGTU.Dtos;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.QUANLYCHUNGTU
{
    public class QUANLYCHUNGTUProfile : Profile
    {
        public QUANLYCHUNGTUProfile()
        {
            CreateMap<DM_QUANLYCHUNGTU, MODELQuanLyChungTu>();
            CreateMap<MODELQuanLyChungTu, DM_QUANLYCHUNGTU>();
            CreateMap<DM_QUANLYCHUNGTU, PostQuanLyChungTuRequest>();
            CreateMap<PostQuanLyChungTuRequest, DM_QUANLYCHUNGTU>();
            CreateMap<DM_QUANLYCHUNGTU_TEPDINHKEM, MODELTepDinhKem>();
            CreateMap<MODELTepDinhKem, DM_QUANLYCHUNGTU_TEPDINHKEM>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC_LOI.QUANLICONGVIEC_LOI_TEST
{
    public class QUANLYCONGVIEC_LOI_TESTProfile : Profile
    {
        public QUANLYCONGVIEC_LOI_TESTProfile()
        {
            CreateMap<DUAN_QUANLYCONGVIEC_LOI, MODELQuanLyCongViecTestLoi>();
            CreateMap<MODELQuanLyCongViecTestLoi, DUAN_QUANLYCONGVIEC_LOI>();
            CreateMap<DUAN_QUANLYCONGVIEC_LOI, GetListTestLoiThongKeRequest>();
            CreateMap<GetListTestLoiThongKeRequest, DUAN_QUANLYCONGVIEC_LOI>();
            CreateMap<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM, MODELTepDinhKem>();
            CreateMap<MODELTepDinhKem, DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_QUAHAN
{
    public class QUANLYDUAN_QUAHANProfile : Profile
    {
        public QUANLYDUAN_QUAHANProfile()
        {
            CreateMap<DUAN_QUANLYDUAN, MODELQuanLyDuAn_QuaHan>();
            CreateMap<MODELQuanLyDuAn_QuaHan, DUAN_QUANLYDUAN>();
            CreateMap<DUAN_QUANLYDUAN, PostQuanLyDuAn_QuaHanRequest>();
            CreateMap<PostQuanLyDuAn_QuaHanRequest, DUAN_QUANLYDUAN>();
        }
    }

}

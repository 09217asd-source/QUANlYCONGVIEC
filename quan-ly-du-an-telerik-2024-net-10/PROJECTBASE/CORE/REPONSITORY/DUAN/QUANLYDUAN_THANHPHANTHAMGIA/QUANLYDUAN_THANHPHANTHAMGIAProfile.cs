using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_THANHPHANTHAMGIA
{
    public class QUANLYDUAN_THANHPHANTHAMGIAProfile : Profile
    {
        public QUANLYDUAN_THANHPHANTHAMGIAProfile()
        {
            CreateMap<DUAN_QUANLYDUAN_THANHPHANTHAMGIum, MODELQuanlyDuAn_ThanhPhanThamGia>();
            CreateMap<MODELQuanlyDuAn_ThanhPhanThamGia, DUAN_QUANLYDUAN_THANHPHANTHAMGIum>();
            CreateMap<DUAN_QUANLYDUAN_THANHPHANTHAMGIum, POSTQuanLyDuan_ThanhPhanThamGiaRequest>();
            CreateMap<POSTQuanLyDuan_ThanhPhanThamGiaRequest, DUAN_QUANLYDUAN_THANHPHANTHAMGIum>();
        }
    }
}

using AutoMapper;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU
{
    public class QUANLYDUAN_BIENBANNGHIEMTHUProfile : Profile
    {
        public QUANLYDUAN_BIENBANNGHIEMTHUProfile()
        {
            CreateMap<MODELQuanLyDuAn_BienBanNghiemThu, ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU, MODELQuanLyDuAn_BienBanNghiemThu>();
            CreateMap<POSTQuanLyDuAn_BienBanNghiemThuRequest, ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHU, POSTQuanLyDuAn_BienBanNghiemThuRequest>();
        }
    }
}

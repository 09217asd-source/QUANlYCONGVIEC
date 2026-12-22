using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN;
public class QUANLYCONGVIEC_LOIProfile : Profile
{
    public QUANLYCONGVIEC_LOIProfile()
    {
        CreateMap<DUAN_QUANLYCONGVIEC_LOI, MODELQuanLyCongViec_Loi>();
        CreateMap<MODELQuanLyCongViec_Loi, DUAN_QUANLYCONGVIEC_LOI>();
        CreateMap<DUAN_QUANLYCONGVIEC_LOI, PostQuanLyCongViec_LoiRequest>();
        CreateMap<PostQuanLyCongViec_LoiRequest, DUAN_QUANLYCONGVIEC_LOI>();
        CreateMap<DUAN_QUANLYCONGVIEC_LOI, PostQuanLyChiTietCongViecLoiRequest>();
        CreateMap<PostQuanLyChiTietCongViecLoiRequest, DUAN_QUANLYCONGVIEC_LOI>();
        CreateMap<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM, MODELTepDinhKem>();
        CreateMap<MODELTepDinhKem, DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();
    }
}

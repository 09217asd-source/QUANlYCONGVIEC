using AutoMapper;
using MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_NangLucNhaThau_DoiTuongKiemTra
{
    public class QUANLYDUAN_NangLucNhaThau_DoiTuongKiemTraProfile : Profile
    {
        public QUANLYDUAN_NangLucNhaThau_DoiTuongKiemTraProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA, MODELNangLucNhaThau_DoiTuongKiemTra>();
            CreateMap<MODELNangLucNhaThau_DoiTuongKiemTra, ENTITIES.DBContent.DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA, POSTNangLucNhaThau_DoiTuongKiemTraRequest>();
            CreateMap<POSTNangLucNhaThau_DoiTuongKiemTraRequest, ENTITIES.DBContent.DUAN_QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Dtos;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Requests;

namespace REPONSITORY.DANHMUC.LOAITAIKHOAN
{
    public class PHIEUNHAPProfile : Profile
    {
        public PHIEUNHAPProfile()
        {
            CreateMap<QLBH_PHIEUNHAP, MODELPhieuNhap>();
            CreateMap<MODELPhieuNhap, QLBH_PHIEUNHAP>();
            CreateMap<QLBH_PHIEUNHAP, PostPhieuNhapRequest>();
            CreateMap<PostPhieuNhapRequest, QLBH_PHIEUNHAP>();

            CreateMap<QLBH_PHIEUNHAP_CHITIET, MODELPhieuNhap_ChiTiet>();
            CreateMap<MODELPhieuNhap_ChiTiet, QLBH_PHIEUNHAP_CHITIET>();
            CreateMap<QLBH_PHIEUNHAP_CHITIET, PostPhieuNhap_ChiTietRequest>().ForMember(dest => dest.SoLuongTon, opt => opt.Ignore());
            CreateMap<PostPhieuNhap_ChiTietRequest, QLBH_PHIEUNHAP_CHITIET>().ForMember(dest => dest.SoLuongTon, opt => opt.Ignore());
        }
    }
}

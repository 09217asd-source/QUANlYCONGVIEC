using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYBANHANG.BANHANG.Dtos;
using MODELS.QUANLYBANHANG.BANHANG.Requests;

namespace REPONSITORY.DANHMUC.LOAITAIKHOAN
{
    public class BANHANGProfile : Profile
    {
        public BANHANGProfile()
        {
            CreateMap<QLBH_BANHANG, MODELBanHang>();
            CreateMap<MODELBanHang, QLBH_BANHANG>();
            CreateMap<QLBH_BANHANG, PostBanHangRequest>();
            CreateMap<PostBanHangRequest, QLBH_BANHANG>();

            CreateMap<QLBH_BANHANG_CHITIET, MODELBanHang_ChiTiet>();
            CreateMap<MODELBanHang_ChiTiet, QLBH_BANHANG_CHITIET>();
            CreateMap<QLBH_BANHANG_CHITIET, PostBanHang_ChiTietRequest>();
            CreateMap<PostBanHang_ChiTietRequest, QLBH_BANHANG_CHITIET>();
        }
    }
}

using AutoMapper;
using ENTITIES.DBContent;
using MODELS.TAICHINH.QUANLYTHU.Dtos;
using MODELS.TAICHINH.QUANLYTHU.Requests;

namespace REPONSITORY.TAICHINH.QUANLYTHU
{
	public class QUANLYTHUProfile : Profile
	{
		public QUANLYTHUProfile()
		{
			CreateMap<TAICHINH_QUANLYTHU, MODELQuanLyThu>();
			CreateMap<MODELQuanLyThu, TAICHINH_QUANLYTHU>();
			CreateMap<TAICHINH_QUANLYTHU, PostQuanLyThuRequest>();
			CreateMap<PostQuanLyThuRequest, TAICHINH_QUANLYTHU>();

            CreateMap<TAICHINH_QUANLYTHU_CHITIET, MODELQuanLyThuChiTiet>();
            CreateMap<MODELQuanLyThuChiTiet, TAICHINH_QUANLYTHU_CHITIET>();
            CreateMap<TAICHINH_QUANLYTHU_CHITIET, PostQuanLyThuChiTietRequest>();
            CreateMap<PostQuanLyThuChiTietRequest, TAICHINH_QUANLYTHU_CHITIET>();
        }
	}
}

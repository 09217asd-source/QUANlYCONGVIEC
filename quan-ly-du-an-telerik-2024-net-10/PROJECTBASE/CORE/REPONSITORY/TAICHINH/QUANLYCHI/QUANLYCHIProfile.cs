using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoMapper;
using ENTITIES.DBContent;
using MODELS.TAICHINH.QUANLYCHI.Dtos;
using MODELS.TAICHINH.QUANLYCHI.Requests;

namespace REPONSITORY.TAICHINH.QUANLYCHI
{
	public class QUANLYCHIProfile : Profile
	{
		public QUANLYCHIProfile()
		{
			CreateMap<TAICHINH_QUANLYCHI, MODELQuanLyChi>();
			CreateMap<MODELQuanLyChi, TAICHINH_QUANLYCHI>();
			CreateMap<TAICHINH_QUANLYCHI, PostQuanLyChiRequest>();
			CreateMap<PostQuanLyChiRequest, TAICHINH_QUANLYCHI>();

            CreateMap<TAICHINH_QUANLYCHI_CHITIET, MODELQuanLyChiChiTiet>();
            CreateMap<MODELQuanLyChiChiTiet, TAICHINH_QUANLYCHI_CHITIET>();
            CreateMap<TAICHINH_QUANLYCHI_CHITIET, PostQuanLyChiChiTietRequest>();
            CreateMap<PostQuanLyChiChiTietRequest, TAICHINH_QUANLYCHI_CHITIET>();

            CreateMap<TAICHINH_QUANLYCHI_DINHKHOAN, MODELQuanLyChiDinhKhoan>();
            CreateMap<MODELQuanLyChiDinhKhoan, TAICHINH_QUANLYCHI_DINHKHOAN>();
            CreateMap<TAICHINH_QUANLYCHI_DINHKHOAN, PostQuanLyChiDinhKhoanRequest>();
            CreateMap<PostQuanLyChiDinhKhoanRequest, TAICHINH_QUANLYCHI_DINHKHOAN>();
        }
	}
}

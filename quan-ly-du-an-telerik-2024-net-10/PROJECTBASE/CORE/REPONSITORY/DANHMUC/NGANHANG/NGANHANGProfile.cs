using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.NGANHANG.Dtos;
using MODELS.DANHMUC.NGANHANG.Requests;

namespace REPONSITORY.DANHMUC.NGANHANG
{
	public class NGANHANGProfile : Profile
	{
		public NGANHANGProfile()
		{
			CreateMap<DM_NGANHANG, MODELNganHang>();
			CreateMap<MODELNganHang, DM_NGANHANG>();
			CreateMap<PostNganHangRequest, DM_NGANHANG>();
			CreateMap<DM_NGANHANG, PostNganHangRequest>();
		}
	}
}

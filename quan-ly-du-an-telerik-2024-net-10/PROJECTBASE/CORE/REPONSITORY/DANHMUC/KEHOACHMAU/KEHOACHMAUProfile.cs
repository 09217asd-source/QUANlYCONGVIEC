using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.KEHOACHMAU.Dtos;
using MODELS.DANHMUC.KEHOACHMAU.Requests;

namespace REPONSITORY.DANHMUC.KEHOACHMAU
{
	public class KEHOACHMAUProfile : Profile
	{
		public KEHOACHMAUProfile()
		{
			CreateMap<DM_KEHOACHMAU, MODELKEHOACHMAU>();
			CreateMap<MODELKEHOACHMAU, DM_KEHOACHMAU>();
			CreateMap<PostKEHOACHMAURequest, DM_KEHOACHMAU>();
			CreateMap<DM_KEHOACHMAU, PostKEHOACHMAURequest>();
		}
	}
}
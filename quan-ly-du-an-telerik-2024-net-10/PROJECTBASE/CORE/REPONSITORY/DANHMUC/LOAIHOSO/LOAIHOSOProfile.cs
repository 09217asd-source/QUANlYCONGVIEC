using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LOAIHOSO.Dtos;
using MODELS.DANHMUC.LOAIHOSO.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOSO
{
	public class LOAIHOSOProfile : Profile
	{
		public LOAIHOSOProfile()
		{
			CreateMap<DM_LOAIHOSO, MODELLoaiHoSo>();
			CreateMap<MODELLoaiHoSo, DM_LOAIHOSO>();
			CreateMap<DM_LOAIHOSO, PostLoaiHoSoRequest>();
			CreateMap<PostLoaiHoSoRequest, DM_LOAIHOSO>();
		}
	}
}

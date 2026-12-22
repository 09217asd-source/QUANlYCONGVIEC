using AutoMapper;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    public class CHAMCONGProfile : Profile
    {
        public CHAMCONGProfile()
        {
            CreateMap<ENTITIES.DBContent.CHAMCONG, MODELChamCong>();
            CreateMap<MODELChamCong, ENTITIES.DBContent.CHAMCONG>();
            CreateMap<ENTITIES.DBContent.CHAMCONG, PostChamCongRequest>();
            CreateMap<PostChamCongRequest, ENTITIES.DBContent.CHAMCONG>();
            CreateMap<ENTITIES.DBContent.CHAMCONG_LICHSU, PostChamCongRequest>();
            CreateMap<PostChamCongRequest, ENTITIES.DBContent.CHAMCONG_LICHSU>();

        }
    }
}

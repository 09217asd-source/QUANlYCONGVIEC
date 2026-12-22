using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoMapper;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests;

namespace REPONSITORY.DANHMUC.DANGKYLICHCONGTAC
{
    public class DANGKYLICHCONGTACProfile : Profile
    {
        public DANGKYLICHCONGTACProfile()
        {
            CreateMap<ENTITIES.DBContent.DANGKYLICHCONGTAC, MODELDangKyLichCongTac>();
            CreateMap<MODELDangKyLichCongTac, ENTITIES.DBContent.DANGKYLICHCONGTAC>();
            CreateMap<PostDangKyLichCongTacRequest, ENTITIES.DBContent.DANGKYLICHCONGTAC>();
            CreateMap<ENTITIES.DBContent.DANGKYLICHCONGTAC, PostDangKyLichCongTacRequest>();
        }
    }
}

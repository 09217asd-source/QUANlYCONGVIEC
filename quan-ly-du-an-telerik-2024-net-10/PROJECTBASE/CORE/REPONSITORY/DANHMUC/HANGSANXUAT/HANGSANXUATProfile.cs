using AutoMapper;
using MODELS.DANHMUC.HANGSANXUAT.Dtos;
using MODELS.DANHMUC.HANGSANXUAT.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.HANGSANXUAT
{
    public class HangSanXuatProfile : Profile
    {
        public HangSanXuatProfile()
        {
            CreateMap<ENTITIES.DBContent.DM_HANGSANXUAT, MODELHangSanXuat>();
            CreateMap<MODELHangSanXuat, ENTITIES.DBContent.DM_HANGSANXUAT>();
            CreateMap<ENTITIES.DBContent.DM_HANGSANXUAT, PostHangSanXuatRequest>();
            CreateMap<PostHangSanXuatRequest, ENTITIES.DBContent.DM_HANGSANXUAT>();
        }
    }
}

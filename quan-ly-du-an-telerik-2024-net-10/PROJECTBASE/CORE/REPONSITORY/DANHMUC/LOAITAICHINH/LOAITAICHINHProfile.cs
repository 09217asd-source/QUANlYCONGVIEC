using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.LOAITAICHINH.Dtos;
using MODELS.DANHMUC.LOAITAICHINH.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.LOAITAICHINH
{
    internal class LOAITAICHINHProfile: Profile
    {
        public LOAITAICHINHProfile()
        {
            CreateMap<DM_LOAITAICHINH, MODELLoaiTaiChinh>();
            CreateMap<MODELLoaiTaiChinh, DM_LOAITAICHINH>();
            CreateMap<DM_LOAITAICHINH, PostLoaiTaiChinhRequest>();
            CreateMap<PostLoaiTaiChinhRequest, DM_LOAITAICHINH>();
        }
    }
}

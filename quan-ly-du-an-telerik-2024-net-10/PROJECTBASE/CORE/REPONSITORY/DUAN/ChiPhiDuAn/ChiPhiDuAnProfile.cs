using AutoMapper;
using MODELS.DUAN.ChiPhiDuAn.Dtos;
using MODELS.DUAN.ChiPhiDuAn.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.ChiPhiDuAn
{
    public class ChiPhiDuAnProfile : Profile
    {
        public ChiPhiDuAnProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN, ModelGetDuAnById>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN, ModelGetDuAnByIdNew>();
            CreateMap<ENTITIES.DBContent.DUAN_CHIPHI_TUCHI, PostTuChiRequest>();
            CreateMap<PostTuChiRequest, ENTITIES.DBContent.DUAN_CHIPHI_TUCHI>();
            CreateMap<ENTITIES.DBContent.DUAN_CHIPHI_TUCHI, ModelTuChiGetList>();
        }
    }
}

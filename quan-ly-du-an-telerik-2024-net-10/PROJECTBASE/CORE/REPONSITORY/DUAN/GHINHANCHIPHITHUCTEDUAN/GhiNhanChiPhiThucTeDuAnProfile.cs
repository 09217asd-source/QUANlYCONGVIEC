using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.GHINHANCHIPHITHUCTEDUAN
{
    public class GhiNhanChiPhiThucTeDuAnProfile: Profile
    {
        public GhiNhanChiPhiThucTeDuAnProfile()
        {
            CreateMap<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI, PostGhiNhanChiPhiThucTeDuAnRequest>();
            CreateMap<PostGhiNhanChiPhiThucTeDuAnRequest, DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>();

            CreateMap<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM, MODELTepDinhKem>();
            CreateMap<MODELTepDinhKem, DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>();
        }
    }
}

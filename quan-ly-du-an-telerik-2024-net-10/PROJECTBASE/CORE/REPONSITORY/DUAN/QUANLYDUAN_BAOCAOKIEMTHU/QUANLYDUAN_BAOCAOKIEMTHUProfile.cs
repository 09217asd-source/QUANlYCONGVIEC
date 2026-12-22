using AutoMapper;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BAOCAOKIEMTHU
{
    public class QUANLYDUAN_BAOCAOKIEMTHUProfile : Profile
    {
        public QUANLYDUAN_BAOCAOKIEMTHUProfile()
        {
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU, MODELQuanLyDuAn_BaoCaoKiemThu>();
            CreateMap<MODELQuanLyDuAn_BaoCaoKiemThu, ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU>();
            CreateMap<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU, POSTQuanLyDuAn_BaoCaoKiemThuRequest>();
            CreateMap<POSTQuanLyDuAn_BaoCaoKiemThuRequest, ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU>();
        }
    }
}

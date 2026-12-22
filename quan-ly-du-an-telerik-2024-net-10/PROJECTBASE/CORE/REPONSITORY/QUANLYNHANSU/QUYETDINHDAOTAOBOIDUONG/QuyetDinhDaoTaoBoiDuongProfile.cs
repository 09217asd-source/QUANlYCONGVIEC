using AutoMapper;
using ENTITIES.DBContent;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests;

namespace REPONSITORY.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG
{
    public class QuyetDinhDaoTaoBoiDuongProfile : Profile
    {
        public QuyetDinhDaoTaoBoiDuongProfile()
        {
            CreateMap<NV_QUYETDINHDAOTAOBOIDUONG, MODELQuyetDinhDaoTaoBoiDuong>().ReverseMap();
            CreateMap<NV_QUYETDINHDAOTAOBOIDUONG, POSTQuyetDinhDaoTaoBoiDuongRequest>().ReverseMap();
            CreateMap<QUYETDINHDAOTAOBOIDUONG_NHANSU, POSTQuyetDinhDaoTaoBoiDuong_NhanSuRequest>().ReverseMap();
            CreateMap<QUYETDINHDAOTAOBOIDUONG_NHANSU, MODELQuyetDinhDaoTaoBoiDuong_NhanSu>().ReverseMap();
        }
    }
}

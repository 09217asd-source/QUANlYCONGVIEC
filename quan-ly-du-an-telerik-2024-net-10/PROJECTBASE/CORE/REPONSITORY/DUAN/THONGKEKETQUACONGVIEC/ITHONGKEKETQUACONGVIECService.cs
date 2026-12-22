using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.THONGKEKETQUACONGVIEC.Dtos;

namespace REPONSITORY.DUAN.THONGKEKETQUACONGVIEC;

public interface ITHONGKEKETQUACONGVIECService
{
    BaseResponse<List<MODELThongKeKetQuaCongViec>> ThongKeKetQuaCongViec(GetByYearRequest request);
    BaseResponse<List<MODELThongKeKetQuaCongViec>> ThongKeKetQuaCongViecP(GetByYearRequest request);
    BaseResponse<List<MODELThongKeKetQuaCongViecTuan>> ThongKeKetQuaCongViecTuan(GetByThangYearRequest request);
    BaseResponse<List<MODELThongKeKetQuaCongViecTuan>> ThongKeKetQuaCongViecTuanP(GetByThangYearRequest request);

}
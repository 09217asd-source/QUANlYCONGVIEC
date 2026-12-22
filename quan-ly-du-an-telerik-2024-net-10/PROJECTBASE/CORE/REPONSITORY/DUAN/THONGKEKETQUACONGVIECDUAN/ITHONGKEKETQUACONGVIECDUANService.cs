using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.THONGKEKETQUACONGVIEC.Dtos;

namespace REPONSITORY.DUAN.THONGKEKETQUACONGVIECDUAN;

public interface ITHONGKEKETQUACONGVIECDUANService
{

    #region Thong ke Ket qua
  
    BaseResponse<List<MODELThongKeKetQuaCongViecDuAn>> ThongKeKetQuaCongViecDuan(GetByYearRequest request);
    
    #endregion

}
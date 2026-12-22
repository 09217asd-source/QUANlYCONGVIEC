using MODELS;
using MODELS.THONGKE.QUANLYCHI.Dtos;
using MODELS.THONGKE.QUANLYCHI.Requests;

namespace REPONSITORY.THONGKE.QUANLYCHI
{
    public interface ITHONGKEQUANLYCHIService
    {
        BaseResponse<List<MODELThongKeQuanLyChi>> GetDataExport(POSTThongKeQuanLyChiGetListPagingRequest request);
    }
}

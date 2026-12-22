using MODELS;
using MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Dtos;
using MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Requests;

namespace REPONSITORY.QUANLYBANHANG.XUATNHAPTONKHO
{
    public interface IXUATNHAPTONKHOService
    {
        BaseResponse<List<MODELXuatNhapTonKho>> GetList(POSTXuatNhapTonKhoRequest request);
    }
}

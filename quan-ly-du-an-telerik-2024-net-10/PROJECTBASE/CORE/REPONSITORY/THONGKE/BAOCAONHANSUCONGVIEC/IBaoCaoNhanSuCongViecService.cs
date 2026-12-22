using MODELS;
using MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Dtos;
using MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Requests;

namespace REPONSITORY.THONGKE.BAOCAONHANSUCONGVIEC
{
    public interface IBaoCaoNhanSuCongViecService
    {
        BaseResponse<List<ModelBaoCaoNhanSuCongViec>> ThongKeSoGioCongNhanVienSoVoiCongTy(GetBaoCaoNhanSuCongViecRequest request);
    }
}

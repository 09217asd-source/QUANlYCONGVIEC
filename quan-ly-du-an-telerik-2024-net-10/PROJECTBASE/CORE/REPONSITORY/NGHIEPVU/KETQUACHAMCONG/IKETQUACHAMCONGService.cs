using MODELS.BASE;
using MODELS.NGHIEPVU.KetQuaChamCong.Requests;
using MODELS;
using MODELS.NGHIEPVU.KetQuaChamCong.Dtos;

namespace REPONSITORY.NGHIEPVU.KetQuaChamCong
{
    public interface IKetQuaChamCongService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(GetListKetQuaChamCongRequest request);
        BaseResponse<MODELKetQuaChamCong> GetById(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllKetQuaChamCongRequest request);
    }
}
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.HOSODUAN.Dtos;
using MODELS.DUAN.HOSODUAN.Requests;

namespace REPONSITORY.DUAN.HOSODUAN;
public interface IHOSODUANService
{
    BaseResponse<GetListPagingResponse> GetList(PostHoSoDuAnGetListRequest request);
    BaseResponse<MODELHoSoDuAn> GetById(GetByIdRequest request);
    BaseResponse<PostHoSoDuAnRequest> GetByPost(GetByIdRequest request);
    BaseResponse<MODELHoSoDuAn> Insert(PostHoSoDuAnRequest request);
    BaseResponse<MODELHoSoDuAn> Update(PostHoSoDuAnRequest request);
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<GetListPagingResponse> GetListTepDinhKem(PostHoSoDuAn_TepDinhKemGetListRequest request);
    BaseResponse<MODELHoSoDuAn_TepDinhKem> InsertTepDinhKem(PostHoSoDuAn_TepDinhKemRequest request);
    BaseResponse<MODELHoSoDuAn_TepDinhKem> UpdateTepDinhKem(PostHoSoDuAn_TepDinhKemRequest request);
    BaseResponse<string> DeleteListTepDinhKem(DeleteListRequest request);
    BaseResponse<MODELHoSoCuaDuAn> HoSo(Guid duAnId);
    BaseResponse<Dictionary<string, int>> DemTep(string loai, List<Guid> ids, Func<string, bool> xem);
    BaseResponse<MODELTepTatCa> TepTatCa(Guid? duAnId, Guid? congViecId, Func<string, bool> xem, bool toanBo = false);
    BaseResponse<MODELHoSoTongHop> TongHop();
    BaseResponse<string> ApDung(ApDungHoSoRequest request);
    BaseResponse<string> BoHoSo(Guid id);
    BaseResponse<string> LuuTep(LuuTepHoSoRequest request);
    BaseResponse<MODELHoSoDuAn_Export> GetListExportTepDinhKem(PostHoSoDuAn_TepDinhKemGetListRequest request);
}

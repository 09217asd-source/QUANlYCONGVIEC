using Microsoft.AspNetCore.Http;
using MODELS;
using MODELS.BASE;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.CHAMCONGCHINHLY
{
    public interface IChamCongChinhLyService
    {
        BaseResponse<object> Import(IFormFile file, HashSet<Guid>? nhanSuDuocPhep = null);   // 10/12/2026: null = không giới hạn
        bool ThuocNhanSu(IEnumerable<Guid> ids, HashSet<Guid> nhanSuDuocPhep);
        BaseResponse<GetListPagingResponse> GetList(GetListChamCongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);    }
}

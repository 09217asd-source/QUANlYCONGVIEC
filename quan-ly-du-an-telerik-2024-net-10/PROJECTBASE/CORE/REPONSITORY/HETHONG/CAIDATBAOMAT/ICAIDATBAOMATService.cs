using MODELS;
using MODELS.HETHONG.CAIDATBAOMAT.Dtos;
using MODELS.HETHONG.CAIDATBAOMAT.Requests;

namespace REPONSITORY.HETHONG.CAIDATBAOMAT;
public interface ICAIDATBAOMATService
{
    BaseResponse<MODELCaiDatBaoMat> GetCaiDatBaoMat();
    BaseResponse<MODELCaiDatBaoMat> Update(PostCaiDatBaoMatRequest caiDatBaoMat);
    BaseResponse<bool> BackupDatabase();
    BaseResponse<bool> ClearLog();
    BaseResponse<List<string>> GetListBlockIP(GetAllRequest request);
    BaseResponse<string> PostBlockIP(List<string> request);
}

using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Dtos;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Requests;

namespace REPONSITORY.QUANLYNHANSU.VITRIVIECLAM
{
    public interface IVITRIVIECLAMService
    {
        BaseResponse<List<MODELViTriViecLamTree>> GetTree();
        BaseResponse<List<MODELViTriViecLamNhanSu>> GetNhanSu(GetViTriViecLamRequest request);
        BaseResponse<List<MODELViTriViecLamHopDong>> GetHopDong(GetViTriViecLamRequest request);
        BaseResponse<List<MODELViTriViecLamDuAn>> GetDuAn(GetViTriViecLamRequest request);
        BaseResponse<int> PhanCong(PostPhanCongViTriViecLamRequest request);
    }
}

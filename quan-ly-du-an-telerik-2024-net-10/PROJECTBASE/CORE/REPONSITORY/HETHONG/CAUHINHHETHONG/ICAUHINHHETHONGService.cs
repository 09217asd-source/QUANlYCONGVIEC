using MODELS;
using MODELS.BASE;
using MODELS.HETHONG.CAUHINHHETHONG.Dtos;
using MODELS.HETHONG.CAUHINHHETHONG.Requests;
using MODELS.HETHONG.HUONGDAN;

namespace REPONSITORY.HETHONG.CAUHINHHETHONG
{
    public interface ICAUHINHHETHONGService
    {
        BaseResponse<PostCauHinhHeThongRequest> GetByPost();
        BaseResponse<MODELCauHinhHeThong> Update(PostCauHinhHeThongRequest request);

        // Tài liệu hướng dẫn sử dụng (SP sp_HETHONG_HuongDan_*)
        BaseResponse<List<MODELHuongDan>> HuongDanGetList(PostHuongDanGetListRequest request);
        BaseResponse<MODELHuongDan> HuongDanGetByMa(PostHuongDanMaRequest request);
        BaseResponse<MODELHuongDan> HuongDanSave(PostHuongDanSaveRequest request);
        BaseResponse<MODELHuongDan> HuongDanDelete(PostHuongDanMaRequest request);
        BaseResponse<MODELHuongDan> HuongDanKhoiPhuc(PostHuongDanKhoiPhucRequest request);
        BaseResponse<List<MODELHuongDanPhienBan>> HuongDanPhienBan(PostHuongDanMaRequest request);
    }
}

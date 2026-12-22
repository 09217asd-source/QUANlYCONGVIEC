using MODELS;
using MODELS.BASE;
using MODELS.HETHONG.EMAIL.Dtos;
using MODELS.HETHONG.EMAIL.Requests;
using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace REPONSITORY.HETHONG.EMAIL
{
    public interface IEMAILService
    {
        BaseResponse<MODELEmailConfig> GetEmailConfig();
        BaseResponse<MODELEmail> GetCaiDatEmail();
        BaseResponse<MODELEmail> Update(PostEmailRequest request);
        BaseResponse<string> GuiMail_LayLaiMatKhau(MODELTaiKhoanQuenMatKhau request);
    }
}

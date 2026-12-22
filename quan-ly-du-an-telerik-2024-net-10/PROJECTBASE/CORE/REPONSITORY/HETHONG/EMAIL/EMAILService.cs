using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.HETHONG.EMAIL.Dtos;
using MODELS.HETHONG.EMAIL.Requests;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using System.Web;

namespace REPONSITORY.HETHONG.EMAIL
{
    public class EMAILService : IEMAILService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public EMAILService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<MODELEmailConfig> GetEmailConfig()
        {
            var response = new BaseResponse<MODELEmailConfig>();
            try
            {
                var data = _unitOfWork.GetRepository<SYS_CONFIG>().GetAll().First();
                if (data != null)
                {
                    var result = _mapper.Map<MODELEmailConfig>(data);
                    response.Data = result;
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELEmail> GetCaiDatEmail()
        {
            var response = new BaseResponse<MODELEmail>();
            try
            {
                var data = _unitOfWork.GetRepository<SYS_EMAIL>().GetAll().First();
                if (data != null)
                {
                    var result = _mapper.Map<MODELEmail>(data);
                    response.Data = result;
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELEmail> Update(PostEmailRequest request)
        {
            var response = new BaseResponse<MODELEmail>();
            try
            {
                var result = new MODELEmail();
                var data = _unitOfWork.GetRepository<SYS_EMAIL>().GetAll().First();
                if (data != null)
                {
                    _mapper.Map(request, data);
                    _unitOfWork.GetRepository<SYS_EMAIL>().Update(data);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELEmail>(data);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<string> GuiMail_LayLaiMatKhau(MODELTaiKhoanQuenMatKhau request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var template = _unitOfWork.GetRepository<SYS_EMAIL>().GetAll().First();
                var emailConfig = GetEmailConfig();

                if (template != null)
                {
                    bool checkEmail = CommonFunc.IsValidEmail(request.Email);
                    if(checkEmail == false)
                    {
                        throw new Exception("Email không hợp lệ hoặc không tồn tại");
                    }
                    // Thay thế các tag trong nội dung email
                    string subject = "Lấy lại mật khẩu";
                    string templateContent = HttpUtility.HtmlDecode(template.LayLaiMatKhau);
                    string content = templateContent
                        .Replace("[[Sender]]", template.Sender)
                        .Replace("[[NguoiNhan]]", request.UserName)
                        .Replace("[[NewPassword]]", request.NewPassword);

                    // Gửi email
                    CommonFunc.SendMail(emailConfig.Data, subject, emailConfig.Data.Email, template.Sender, request.Email, content);

                    response.Data = "Gửi email thành công";
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
    }
}

using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.Caching;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 12/12/2026 — đăng nhập Google: cùng dữ liệu trả về như Login mật khẩu (TAIKHOANService.Login), KHÔNG kiểm mật khẩu
    // (BE/Controllers/HETHONG/TaiKhoanController.Google.cs đã xác minh mã Google + liên kết + còn hoạt động trước khi gọi).
    // Chép phần «đăng nhập thành công» của Login thay vì sửa Login — luồng mật khẩu giữ nguyên từng dòng.
    public partial class TAIKHOANService
    {
        public BaseResponse<MODELTaiKhoan> DangNhapTheoTaiKhoan(Guid taiKhoanId)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var taiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == taiKhoanId && !x.IsDeleted);
                if (taiKhoan == null || !taiKhoan.IsActived) throw new Exception("Tài khoản của bạn đã bị khóa hoặc ngừng hoạt động. Vui lòng liên hệ quản trị viên.");
                var configSercutity = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>().GetAll().FirstOrDefault();

                if (taiKhoan.CountLoginFail != 0)
                {
                    taiKhoan.CountLoginFail = 0;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(taiKhoan);
                    _unitOfWork.Commit();
                }
                MemoryCache.Default.Remove(KhoaQuyen(taiKhoan.Id));
                List<string> cacheKeys = MemoryCache.Default.Select(kvp => kvp.Key).ToList();
                foreach (string cacheKey in cacheKeys)
                    if (UserCacheKey.BelongsTo(cacheKey, taiKhoan.UserName)) MemoryCache.Default.Remove(cacheKey);

                var token = Encrypt_Decrypt.GenerateJwtToken(new MODELTaiKhoan { Id = taiKhoan.Id, UserName = taiKhoan.UserName }, _config);
                var data = _mapper.Map<MODELTaiKhoan>(taiKhoan);
                var vaiTro = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == data.VaiTroId);
                data.VaiTro = vaiTro?.TenGoi;
                data.PhongBan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == taiKhoan.PhongBanId && !x.IsDeleted)?.TenGoi;
                if (!string.IsNullOrWhiteSpace(taiKhoan.MaNV))
                {
                    var nhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                        .Find(x => !x.IsDeleted && x.MaNhanSu != null && x.MaNhanSu.ToLower() == taiKhoan.MaNV.Trim().ToLower());
                    data.NhanSuId = nhanSu?.Id;
                }
                data.AnhDaiDien = string.IsNullOrWhiteSpace(taiKhoan.AnhDaiDien)
                  ? "Files/no-image.png"
                  : (taiKhoan.AnhDaiDien.StartsWith("/") ? data.AnhDaiDien : "/" + taiKhoan.AnhDaiDien.TrimStart('~', '/'));
                data.Token = token;
                // đến hạn đổi mật khẩu vẫn nhắc như đăng nhập mật khẩu (đăng nhập Google không thay được việc đổi mật khẩu đầu tiên)
                if ((taiKhoan.IsFirstLogin ?? false) || (configSercutity != null && taiKhoan.TimeChangePassword.HasValue
                    && (DateTime.Now - taiKhoan.TimeChangePassword.Value).TotalDays >= configSercutity.Password_TimeChange))
                    data.IsChangePass = true;
                response.Data = data;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}

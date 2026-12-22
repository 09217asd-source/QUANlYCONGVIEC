using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Cryptography;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // Quản trị tài khoản — TaiKhoan/Index (08/12/2026). Mọi thao tác đi qua SP sp_HT_TaiKhoan_* (xem
    // DOCUMENTS/HeThong/taikhoan_quantri_schema_08-12.sql), có nhật ký HT_TAIKHOAN_KHOA_LS.
    public partial class TAIKHOANService
    {
        private string NguoiThao() => _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "admin";

        /// <summary>Mật khẩu tạm 6 ký tự chữ+số dễ nhập (bỏ ký tự dễ nhầm 0/O/1/l/I, không ký tự đặc biệt).</summary>
        private static string SinhMatKhauDeNhap(int len = 6)
        {
            const string UP = "ABCDEFGHJKLMNPQRSTUVWXYZ", LO = "abcdefghijkmnpqrstuvwxyz", DI = "23456789";
            string all = UP + LO + DI;
            char Pick(string s) => s[RandomNumberGenerator.GetInt32(s.Length)];
            for (int thu = 0; thu < 50; thu++)
            {
                var c = new char[len];
                for (int i = 0; i < len; i++) c[i] = Pick(all);
                var pw = new string(c);
                if (pw.Any(x => UP.Contains(x)) && pw.Any(x => LO.Contains(x)) && pw.Any(x => DI.Contains(x)))
                    return pw;
            }
            // chắc chắn đủ loại
            return "" + Pick(UP) + Pick(LO) + Pick(DI) + Pick(all) + Pick(all) + Pick(all);
        }

        /// <summary>14/12/2026 (Đợt 0): mọi JWT phát trước lúc này của tài khoản bị từ chối (HT_TAIKHOAN_PHIEN.MocHuy, middleware KiemPhienTaiKhoan).
        /// Thiếu thủ tục sp_HT_TaiKhoan_HuyPhien (BE deploy trước SQL) → bỏ qua, không làm hỏng việc đổi mật khẩu.</summary>
        private void HuyPhienCu(Guid taiKhoanId, string lyDo)
        {
            try
            {
                _unitOfWork.GetRepository<MODELResetMatKhau>().ExcuteStoredProcedure("sp_HT_TaiKhoan_HuyPhien",
                    new[] { new SqlParameter("@iTaiKhoanId", taiKhoanId), new SqlParameter("@iLyDo", lyDo) });
            }
            catch { }
        }

        public BaseResponse<MODELResetMatKhau> ResetMatKhauAdmin(Guid taiKhoanId)
        {
            var response = new BaseResponse<MODELResetMatKhau>();
            try
            {
                KiemMoKhoaBanQuyen(taiKhoanId);   // 12/12/2026: sp_HT_TaiKhoan_ResetMatKhau mở khoá luôn tài khoản → tính vào giới hạn bản quyền
                var pw = SinhMatKhauDeNhap(6);
                var salt = Encrypt_Decrypt.GenerateSalt();
                var hash = MatKhauBam.Tao(pw, salt);
                var prms = new[]
                {
                    new SqlParameter("@iNguoi", NguoiThao()),
                    new SqlParameter("@iTaiKhoanId", taiKhoanId),
                    new SqlParameter("@iMatKhau", pw),
                    new SqlParameter("@iHash", hash),
                    new SqlParameter("@iSalt", salt)
                };
                _unitOfWork.GetRepository<MODELResetMatKhau>().ExcuteStoredProcedure("sp_HT_TaiKhoan_ResetMatKhau", prms);
                HuyPhienCu(taiKhoanId, "RESETMATKHAU");   // 14/12/2026 Đợt 0
                response.Data = new MODELResetMatKhau { Id = taiKhoanId, MatKhauMoi = pw };
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<MODELMatKhauTam> XemMatKhauTam(Guid taiKhoanId)
        {
            var response = new BaseResponse<MODELMatKhauTam>();
            try
            {
                var prms = new[]
                {
                    new SqlParameter("@iNguoi", NguoiThao()),
                    new SqlParameter("@iTaiKhoanId", taiKhoanId)
                };
                response.Data = _unitOfWork.GetRepository<MODELMatKhauTam>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_XemMatKhauTam", prms).FirstOrDefault()
                    ?? new MODELMatKhauTam { ConHieuLuc = false };
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<MODELKhoaMo> KhoaMo(Guid taiKhoanId, string hanhDong, string lyDo)
        {
            var response = new BaseResponse<MODELKhoaMo>();
            try
            {
                var hd = (hanhDong ?? "").Trim().ToUpper() == "MOKHOA" ? "MOKHOA" : "KHOA";
                if (hd == "MOKHOA") KiemMoKhoaBanQuyen(taiKhoanId);   // 12/12/2026: mở khoá cũng tính vào giới hạn bản quyền
                var prms = new[]
                {
                    new SqlParameter("@iNguoi", NguoiThao()),
                    new SqlParameter("@iTaiKhoanId", taiKhoanId),
                    new SqlParameter("@iHanhDong", hd),
                    new SqlParameter("@iLyDo", (object)lyDo ?? DBNull.Value)
                };
                response.Data = _unitOfWork.GetRepository<MODELKhoaMo>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_KhoaMo", prms).FirstOrDefault();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELKhoaNghi>> KhoaTheoNghi(bool chayThat)
        {
            var response = new BaseResponse<List<MODELKhoaNghi>>();
            try
            {
                var prms = new[]
                {
                    new SqlParameter("@iNguoi", NguoiThao()),
                    new SqlParameter("@iChayThat", chayThat),
                    new SqlParameter("@iLyDo", DBNull.Value)
                };
                response.Data = _unitOfWork.GetRepository<MODELKhoaNghi>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_KhoaTheoNghi", prms).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<bool> DongBoTuNS(Guid taiKhoanId)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var prms = new[]
                {
                    new SqlParameter("@iNguoi", NguoiThao()),
                    new SqlParameter("@iTaiKhoanId", taiKhoanId)
                };
                _unitOfWork.GetRepository<MODELKhoaMo>().ExcuteStoredProcedure("sp_HT_TaiKhoan_DongBoTuNS", prms);
                response.Data = true;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELRaSoatTrung>> RaSoatTrung()
        {
            var response = new BaseResponse<List<MODELRaSoatTrung>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELRaSoatTrung>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_RaSoatTrung", Array.Empty<SqlParameter>()).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELNSGoiY>> GanLaiNSGoiY(Guid taiKhoanId)
        {
            var response = new BaseResponse<List<MODELNSGoiY>>();
            try
            {
                var prms = new[] { new SqlParameter("@iTaiKhoanId", taiKhoanId) };
                response.Data = _unitOfWork.GetRepository<MODELNSGoiY>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_GanLaiNS_GoiY", prms).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<bool> GanLaiNS(Guid taiKhoanId, Guid nhanSuId)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var prms = new[]
                {
                    new SqlParameter("@iNguoi", NguoiThao()),
                    new SqlParameter("@iTaiKhoanId", taiKhoanId),
                    new SqlParameter("@iNhanSuId", nhanSuId)
                };
                _unitOfWork.GetRepository<MODELKhoaMo>().ExcuteStoredProcedure("sp_HT_TaiKhoan_GanLaiNS", prms);
                response.Data = true;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}

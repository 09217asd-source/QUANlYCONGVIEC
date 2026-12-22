using System;
using System.Collections.Generic;
using System.Linq;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 11/12/2026 — giao diện từng tài khoản: người dùng tự ghi của mình, quản trị xem danh sách ở TaiKhoan/Index.
    public partial class TAIKHOANService
    {
        private static object GiaTri(string s, int max) =>
            string.IsNullOrWhiteSpace(s) ? DBNull.Value : (object)(s.Trim().ToLowerInvariant() is var v && v.Length > max ? v.Substring(0, max) : s.Trim().ToLowerInvariant());

        public BaseResponse<bool> GiaoDienLuu(string userName, TaiKhoanGiaoDienRequest r)
        {
            var response = new BaseResponse<bool>();
            try
            {
                if (string.IsNullOrWhiteSpace(userName) || r == null) { response.Data = false; return response; }
                var prms = new[]
                {
                    new SqlParameter("@iUserName", userName),
                    new SqlParameter("@iTheme", GiaTri(r.Theme, 30)),
                    new SqlParameter("@iPhongChu", GiaTri(r.PhongChu, 20)),
                    new SqlParameter("@iCoChu", GiaTri(r.CoChu, 10)),
                    new SqlParameter("@iNen", GiaTri(r.Nen, 10)),
                    new SqlParameter("@iMatDo", GiaTri(r.MatDo, 10))
                };
                var kq = _unitOfWork.GetRepository<MODELTaiKhoanGiaoDienLuu>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_GiaoDien_Luu", prms).FirstOrDefault();
                response.Data = kq?.DaLuu ?? false;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELTaiKhoanGiaoDien>> GiaoDienDs()
        {
            var response = new BaseResponse<List<MODELTaiKhoanGiaoDien>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELTaiKhoanGiaoDien>()
                    .ExcuteStoredProcedure("sp_HT_TaiKhoan_GiaoDien_Ds", Array.Empty<SqlParameter>()).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        // 11/12/2026 — mọi cặp (tài khoản ← người quản lý uỷ quyền) còn hiệu lực, chỉ người quản lý chưa xoá; EF đọc, không SQL mới
        public BaseResponse<List<MODELTaiKhoanNguoiQuanLyNho>> NguoiQuanLyDsTatCa()
        {
            var response = new BaseResponse<List<MODELTaiKhoanNguoiQuanLyNho>>();
            try
            {
                var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().Where(x => !x.IsDeleted);
                response.Data = (from q in _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>().GetAll()
                                 join m in tk on q.NguoiQuanLyId equals m.Id
                                 where !q.IsDeleted
                                 select new MODELTaiKhoanNguoiQuanLyNho
                                 {
                                     TaiKhoanId = q.TaiKhoanId,
                                     NguoiQuanLyId = q.NguoiQuanLyId,
                                     UserName = m.UserName,
                                     HoTen = ((m.HoLot ?? "") + " " + (m.Ten ?? "")).Trim(),
                                     AnhDaiDien = m.AnhDaiDien
                                 }).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}

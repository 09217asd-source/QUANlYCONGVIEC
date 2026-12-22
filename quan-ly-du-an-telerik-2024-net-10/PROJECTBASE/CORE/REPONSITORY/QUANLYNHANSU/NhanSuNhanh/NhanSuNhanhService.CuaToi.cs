using MODELS;
using System;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.NHANSUNHANH
{
    // 07/12/2026 — «Hồ sơ của tôi»: CHÍNH CÁ NHÂN cập nhật hồ sơ nhân sự của mình (không cần quyền màn Thông tin nhân sự).
    // Người = tài khoản đăng nhập (BE truyền TaiKhoanId từ token, SP tự tìm hồ sơ) — không nhận Id hồ sơ từ client.
    // Trường được tự sửa theo HR_NHANSU_TRUONG.CaNhanSua (1 ghi thẳng · 2 chờ phòng Nhân sự duyệt); nhật ký + phục hồi dùng chung Quản lý nhanh.
    // SQL: DOCUMENTS/NhanSu/HoSoCuaToi/hoso_cuatoi_tucapnhat_07-12.sql
    public partial class NhanSuNhanhService
    {
        public BaseResponse<object> CuaToi(Guid taiKhoanId, string userName, string lenh, NhanSuNhanhRequest r)
        {
            try
            {
                r ??= new();
                var a = Goi("dbo.sp_HR_NSN_CuaToi", ("@iTaiKhoanId", taiKhoanId), ("@iUserName", userName), ("@iLenh", lenh),
                    ("@iCot", r.Cot), ("@iGiaTri", r.GiaTri), ("@iGhiChu", r.GhiChu), ("@iId", r.LsId));
                if (lenh == "doc") return Ok(new { HoSo = T(a, 0).FirstOrDefault(), Truong = T(a, 1), DanhMuc = T(a, 2) });
                if (lenh == "lichsu") return Ok(T(a, 0));
                return Ok(T(a, 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // 11/12/2026 «Mô tả smartbee» NS-2: lương tháng gần nhất · thưởng năm (đã chốt) · ngày tăng lương kế tiếp — chỉ của chính người đăng nhập
        // SQL: DOCUMENTS/NhanSu/HoSoCuaToi/hoso_cuatoi_3the_11-12.sql
        public BaseResponse<object> CuaToiLuong(Guid taiKhoanId, string userName)
        {
            try
            {
                var a = Goi("dbo.sp_HR_NSN_CuaToi_Luong", ("@iTaiKhoanId", taiKhoanId), ("@iUserName", userName));
                return Ok(T(a, 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // 13/12/2026 — dạng xem mới hồ sơ nhân sự: cùng SP «Hồ sơ của tôi» với @iNhanSuId (tiền lương thực nhận / thưởng chỉ khi người xem có quyền lương — SP tự kiểm)
        public BaseResponse<object> HoSoLuong(Guid nhanSuId)
        {
            try
            {
                var a = Goi("dbo.sp_HR_NSN_CuaToi_Luong", ("@iTaiKhoanId", (object?)null), ("@iUserName", (object?)null), ("@iNhanSuId", nhanSuId), ("@iNguoiXem", Nguoi));
                return Ok(T(a, 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TuSuaDuyet(string lenh, NhanSuNhanhRequest r)
        {
            try
            {
                r ??= new();
                var a = Goi("dbo.sp_HR_NSN_TuSua_Duyet", ("@iUserName", Nguoi), ("@iLenh", lenh), ("@iId", r.LsId), ("@iLyDo", r.GhiChu));
                return Ok(lenh == "ds" ? T(a, 0) : (object?)T(a, 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}

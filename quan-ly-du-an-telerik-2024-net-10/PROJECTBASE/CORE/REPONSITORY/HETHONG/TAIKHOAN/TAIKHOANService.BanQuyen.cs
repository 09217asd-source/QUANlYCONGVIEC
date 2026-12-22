using System;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 12/12/2026 — GIỚI HẠN SỐ TÀI KHOẢN CỦA BẢN QUYỀN (DOCUMENTS/HeThong/DeXuat_DaDonVi_ChoThue_12-12.md, lỗ hổng L12)
    //  - Trước: đếm TAIKHOAN qua EF → chịu RLS đơn vị (fn_RLS_TaiKhoan): người «xem tất cả» đếm cả hệ thống, người thường chỉ đếm đơn vị mình
    //    → cùng một bản quyền mà kết quả tuỳ người bấm. Nay đếm trên kết nối riêng KHÔNG đặt SESSION_CONTEXT (RLS cho qua) = toàn CSDL đang phục vụ.
    //  - Trước: chỉ chặn khi TẠO tài khoản. Nay chặn cả khi MỞ LẠI tài khoản đang khoá (Sửa tài khoản bật hoạt động, Khoá/Mở khoá, Đặt lại mật khẩu — SP mở khoá luôn).
    //  - Bản quyền chưa kích hoạt / chế độ bỏ qua (Development, Bypass, localhost) → GioiHanTaiKhoan trả null → không giới hạn, như cũ.
    public partial class TAIKHOANService
    {
        private int? GioiHanTaiKhoanBanQuyen()
        {
            var bqSv = _contextAccessor?.HttpContext?.RequestServices?.GetService(typeof(REPONSITORY.HETHONG.IBanQuyenService)) as REPONSITORY.HETHONG.IBanQuyenService;
            return bqSv?.GioiHanTaiKhoan(_contextAccessor?.HttpContext?.Request.Headers["X-SB-Host"].ToString());
        }

        /// <summary>Số tài khoản đang hoạt động (IsActived = 1, IsDeleted = 0) của TOÀN CSDL đang phục vụ, không lọc theo đơn vị.</summary>
        private int DemTaiKhoanHoatDongToanCsdl()
        {
            string? cs = null;
            try { if (_unitOfWork is IUnitOfWork<QUANLYDUAN_2024Context> u) cs = u.Context.Database.GetConnectionString(); } catch { cs = null; }
            if (!string.IsNullOrWhiteSpace(cs))
            {
                try
                {
                    // Kết nối mới, không qua bể kết nối của EF → chắc chắn chưa có SESSION_CONTEXT('UserId') → RLS không lọc
                    var b = new SqlConnectionStringBuilder(cs) { Pooling = false };
                    using var cn = new SqlConnection(b.ConnectionString);
                    cn.Open();
                    using var cmd = cn.CreateCommand();
                    cmd.CommandText = "SELECT COUNT(*) FROM dbo.TAIKHOAN WHERE IsDeleted = 0 AND IsActived = 1 AND SESSION_CONTEXT(N'UserId') IS NULL";
                    return Convert.ToInt32(cmd.ExecuteScalar());
                }
                catch { /* lỗi kết nối riêng → đếm như cũ bên dưới */ }
            }
            return _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived == true).Count();
        }

        /// <summary>Ném lỗi nếu thêm một tài khoản hoạt động nữa sẽ vượt số tài khoản tối đa của bản quyền.</summary>
        private void KiemGioiHanBanQuyen()
        {
            var toiDa = GioiHanTaiKhoanBanQuyen();
            if (toiDa == null) return;
            var dangHoatDong = DemTaiKhoanHoatDongToanCsdl();
            if (dangHoatDong >= toiDa.Value)
                throw new Exception($"Đã đạt số tài khoản tối đa của bản quyền ({dangHoatDong}/{toiDa.Value} tài khoản đang hoạt động). Khoá bớt tài khoản không dùng hoặc nâng gói bản quyền (Cấu hình hệ thống › Bản quyền).");
        }

        /// <summary>Trước khi mở khoá / đặt lại mật khẩu: tài khoản đang khoá thì kiểm giới hạn bản quyền.</summary>
        private void KiemMoKhoaBanQuyen(Guid taiKhoanId)
        {
            if (GioiHanTaiKhoanBanQuyen() == null) return;
            var tk = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == taiKhoanId && x.IsDeleted == false);
            if (tk != null && !tk.IsActived) KiemGioiHanBanQuyen();
        }
    }
}

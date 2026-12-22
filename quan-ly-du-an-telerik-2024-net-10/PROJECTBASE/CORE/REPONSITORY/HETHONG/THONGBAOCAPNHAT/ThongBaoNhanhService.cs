using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.HETHONG.THONGBAOCAPNHAT
{
    // ===== THÔNG BÁO NHANH (06/12/2026) =====
    // Gửi cho người / nhóm (phòng ban, vai trò, dự án) / cả công ty; người nhận lưu ở DUAN_THONGBAO_NHACVIEC (LoaiNhac TBNHANH),
    // người đang online nhận tức thời qua SignalR (controller đẩy sau khi Gui thành công). Quyền kiểm trong SP (fn_HT_TBNHANH_Quyen).
    // SQL: DOCUMENTS/HeThong/thongbao_nhanh_06-12.sql (DEV 06/12; PROD chờ chủ dự án duyệt).
    public class ThongBaoNhanhRequest
    {
        public string? TieuDe { get; set; }
        public string? NoiDung { get; set; }
        public string? MucDo { get; set; }
        public string? Url { get; set; }
        public bool CongTy { get; set; }
        public List<string>? NguoiIds { get; set; }
        public List<string>? PhongBanIds { get; set; }
        public List<string>? VaiTroIds { get; set; }
        public List<string>? DuAnIds { get; set; }
        public Guid? Id { get; set; }
        public Guid? TbId { get; set; }
        /// <summary>Phân quyền gửi (chỉ ceo): chuỗi JSON {"MacDinhGui":bool,"MacDinhCongTy":bool,"NguoiDung":{"user":{"Gui":bool,"CongTy":bool}}}</summary>
        public string? CauHinh { get; set; }
    }

    public interface IThongBaoNhanhService
    {
        BaseResponse<object> DoiTuong();
        BaseResponse<Dictionary<string, object?>> Gui(ThongBaoNhanhRequest r);
        BaseResponse<object> CuaToi();
        BaseResponse<object> DaDoc(ThongBaoNhanhRequest r);
        BaseResponse<object> DaGui(ThongBaoNhanhRequest r);
        BaseResponse<object> ThuHoi(ThongBaoNhanhRequest r);
        BaseResponse<object> QuyenLay();
        BaseResponse<object> QuyenLuu(ThongBaoNhanhRequest r);
        string NguoiDangNhap { get; }
    }

    [RegisterClassAsTransient]
    public class ThongBaoNhanhService : IThongBaoNhanhService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public ThongBaoNhanhService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        public string NguoiDangNhap => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
        private string Nguoi => string.IsNullOrEmpty(NguoiDangNhap) ? throw new Exception("Chưa đăng nhập.") : NguoiDangNhap;

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private static List<Dictionary<string, object?>> DocRd(SqlDataReader rd)
        {
            var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private List<List<Dictionary<string, object?>>> Goi(string sp, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do { all.Add(DocRd(rd)); } while (rd.NextResult());
            return all;
        }
        private static string? Ds(List<string>? ids) => ids == null ? null : string.Join(",", ids.Where(x => Guid.TryParse(x, out _)).Distinct());
        private static BaseResponse<T> Loi<T>(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static List<Dictionary<string, object?>> Bo(List<List<Dictionary<string, object?>>> kq, int i) => kq.ElementAtOrDefault(i) ?? new();

        public BaseResponse<object> DoiTuong()
        {
            try
            {
                var kq = Goi("dbo.sp_HT_TBNHANH_DoiTuong", ("@UserName", Nguoi));
                return Ok(new { Quyen = Bo(kq, 0).FirstOrDefault(), Nguoi = Bo(kq, 1), PhongBan = Bo(kq, 2), VaiTro = Bo(kq, 3), DuAn = Bo(kq, 4) });
            }
            catch (Exception ex) { return Loi<object>(ex); }
        }

        public BaseResponse<Dictionary<string, object?>> Gui(ThongBaoNhanhRequest r)
        {
            try
            {
                r ??= new();
                if ((r.TieuDe ?? "").Length > 300) throw new Exception("Tiêu đề tối đa 300 ký tự.");
                if ((r.NoiDung ?? "").Length > 4000) throw new Exception("Nội dung tối đa 4.000 ký tự.");
                var kq = Goi("dbo.sp_HT_TBNHANH_Gui", ("@UserName", Nguoi), ("@TieuDe", r.TieuDe), ("@NoiDung", r.NoiDung), ("@MucDo", r.MucDo), ("@Url", r.Url),
                    ("@CongTy", r.CongTy), ("@NguoiIds", Ds(r.NguoiIds)), ("@PhongBanIds", Ds(r.PhongBanIds)), ("@VaiTroIds", Ds(r.VaiTroIds)), ("@DuAnIds", Ds(r.DuAnIds)));
                return new() { Data = Bo(kq, 0).FirstOrDefault() ?? new() };
            }
            catch (Exception ex) { return Loi<Dictionary<string, object?>>(ex); }
        }

        public BaseResponse<object> CuaToi()
        {
            try { var kq = Goi("dbo.sp_HT_TBNHANH_CuaToi", ("@UserName", Nguoi), ("@Top", 30)); return Ok(new { TongQuan = Bo(kq, 0).FirstOrDefault(), DanhSach = Bo(kq, 1) }); }
            catch (Exception ex) { return Loi<object>(ex); }
        }

        public BaseResponse<object> DaDoc(ThongBaoNhanhRequest r)
        {
            try { var kq = Goi("dbo.sp_HT_TBNHANH_DaDoc", ("@UserName", Nguoi), ("@Id", r?.Id), ("@TbId", r?.TbId)); return Ok(Bo(kq, 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi<object>(ex); }
        }

        public BaseResponse<object> DaGui(ThongBaoNhanhRequest r)
        {
            try { var kq = Goi("dbo.sp_HT_TBNHANH_DaGui", ("@UserName", Nguoi), ("@TbId", r?.TbId), ("@Top", 50)); return Ok(Bo(kq, 0)); }
            catch (Exception ex) { return Loi<object>(ex); }
        }

        public BaseResponse<object> ThuHoi(ThongBaoNhanhRequest r)
        {
            try
            {
                if (r?.TbId == null) throw new Exception("Thiếu thông báo cần thu hồi.");
                Goi("dbo.sp_HT_TBNHANH_ThuHoi", ("@UserName", Nguoi), ("@TbId", r.TbId)); return Ok(new { Ok = true });
            }
            catch (Exception ex) { return Loi<object>(ex); }
        }

        // 06/12/2026 tối — ceo phân quyền gửi (mặc định mọi người gửi được cả công ty); SP tự chặn người không phải ceo (51918).
        public BaseResponse<object> QuyenLay()
        {
            try { var kq = Goi("dbo.sp_HT_TBNHANH_Quyen_Lay", ("@UserName", Nguoi)); return Ok(new { MacDinh = Bo(kq, 0).FirstOrDefault(), NguoiDung = Bo(kq, 1), LichSu = Bo(kq, 2) }); }
            catch (Exception ex) { return Loi<object>(ex); }
        }

        public BaseResponse<object> QuyenLuu(ThongBaoNhanhRequest r)
        {
            try
            {
                var j = (r?.CauHinh ?? "").Trim();
                if (j.Length == 0 || j.Length > 200000) throw new Exception("Cấu hình phân quyền không hợp lệ.");
                var kq = Goi("dbo.sp_HT_TBNHANH_Quyen_Luu", ("@UserName", Nguoi), ("@GiaTri", j)); return Ok(Bo(kq, 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi<object>(ex); }
        }
    }
}

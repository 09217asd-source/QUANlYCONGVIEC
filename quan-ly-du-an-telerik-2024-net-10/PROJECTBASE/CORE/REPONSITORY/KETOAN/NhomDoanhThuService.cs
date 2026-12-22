using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.KETOAN
{
    // ===== Phase 15 (30/11/2026): danh mục nhóm doanh thu (KT_NHOMDOANHTHU) =====
    public class NhomDoanhThuRow
    {
        public Guid Id { get; set; }
        public string Ma { get; set; } = "";
        public string Ten { get; set; } = "";
        public string TaiKhoanTT200 { get; set; } = "";
        public string TaiKhoanTT133 { get; set; } = "";
        public decimal? ThueSuatMacDinh { get; set; }
        public bool KhongChiuThue { get; set; }
        public string? MoTa { get; set; }
        public int ThuTu { get; set; } = 100;
        public bool IsActived { get; set; } = true;
        public int SoHoaDon { get; set; }
    }
    public interface INhomDoanhThuService
    {
        BaseResponse<List<NhomDoanhThuRow>> DanhSach();
        BaseResponse<NhomDoanhThuRow> Luu(NhomDoanhThuRow r);
        BaseResponse<string> Xoa(Guid id);
    }

    [RegisterClassAsTransient]
    public class NhomDoanhThuService : INhomDoanhThuService
    {
        private readonly IUnitOfWork _uow; private readonly IHttpContextAccessor _ctx;
        public NhomDoanhThuService(IUnitOfWork uow, IHttpContextAccessor ctx) { _uow = uow; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";

        // Tài khoản doanh thu theo nhóm + chế độ (dùng chung cho ghi sổ hóa đơn, phân bổ 3387). Không có nhóm/không khớp → 5113 → 511.
        public static string TaiKhoan(IUnitOfWork uow, ICollection<string> tkChiTiet, string? nhom, string cheDo)
        {
            var n = string.IsNullOrWhiteSpace(nhom) ? null : uow.GetRepository<KT_NHOMDOANHTHU>().Find(x => x.Ma == nhom);
            var tk = n == null ? null : (cheDo == "TT133" ? n.TaiKhoanTT133 : n.TaiKhoanTT200);
            if (!string.IsNullOrWhiteSpace(tk) && tkChiTiet.Contains(tk)) return tk!;
            return tkChiTiet.Contains("5113") ? "5113" : "511";
        }
        public static bool HopLe(IUnitOfWork uow, string? ma) => !string.IsNullOrWhiteSpace(ma) && uow.GetRepository<KT_NHOMDOANHTHU>().GetAll(x => x.Ma == ma && x.IsActived).Any();

        public BaseResponse<List<NhomDoanhThuRow>> DanhSach()
        {
            var res = new BaseResponse<List<NhomDoanhThuRow>>();
            try
            {
                var dem = _uow.GetRepository<KT_HOADON>().GetAll(x => !x.IsDeleted && x.NhomDoanhThu != null).Select(x => x.NhomDoanhThu!).ToList().GroupBy(x => x).ToDictionary(g => g.Key, g => g.Count());
                res.Data = _uow.GetRepository<KT_NHOMDOANHTHU>().GetAll(x => true).ToList().OrderBy(x => x.ThuTu).ThenBy(x => x.Ma)
                    .Select(x => new NhomDoanhThuRow { Id = x.Id, Ma = x.Ma, Ten = x.Ten, TaiKhoanTT200 = x.TaiKhoanTT200, TaiKhoanTT133 = x.TaiKhoanTT133, ThueSuatMacDinh = x.ThueSuatMacDinh,
                        KhongChiuThue = x.KhongChiuThue, MoTa = x.MoTa, ThuTu = x.ThuTu, IsActived = x.IsActived, SoHoaDon = dem.GetValueOrDefault(x.Ma) }).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<NhomDoanhThuRow> Luu(NhomDoanhThuRow r)
        {
            var res = new BaseResponse<NhomDoanhThuRow>();
            try
            {
                var ma = (r.Ma ?? "").Trim().ToUpperInvariant();
                if (ma == "" || ma.Length > 20 || !ma.All(c => char.IsLetterOrDigit(c) || c == '_')) throw new Exception("Mã nhóm chỉ gồm chữ, số, gạch dưới (tối đa 20 ký tự).");
                if (string.IsNullOrWhiteSpace(r.Ten)) throw new Exception("Nhập tên nhóm doanh thu.");
                if (r.ThueSuatMacDinh is < 0 or > 100) throw new Exception("Thuế suất không hợp lệ.");
                var tks = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted && x.SoHieu.StartsWith("511")).ToList();
                foreach (var (cd, tk) in new[] { ("TT200", (r.TaiKhoanTT200 ?? "").Trim()), ("TT133", (r.TaiKhoanTT133 ?? "").Trim()) })
                {
                    var t = tks.FirstOrDefault(x => x.CheDo == cd && x.SoHieu == tk);
                    if (t == null) throw new Exception("TK " + (tk == "" ? "(trống)" : tk) + " không phải tài khoản doanh thu 511x của " + cd + ".");
                    if (t.IsTongHop && tks.Any(x => x.CheDo == cd && x.SoHieu != tk && x.SoHieu.StartsWith(tk))) throw new Exception("TK " + tk + " (" + cd + ") là TK tổng hợp — chọn tiểu khoản.");
                }
                var repo = _uow.GetRepository<KT_NHOMDOANHTHU>();
                if (repo.GetAll(x => x.Ma == ma && x.Id != r.Id).Any()) throw new Exception("Mã nhóm đã tồn tại.");
                var e = r.Id == Guid.Empty ? null : repo.Find(x => x.Id == r.Id);
                bool moi = e == null;
                if (moi) e = new KT_NHOMDOANHTHU { Id = Guid.NewGuid(), Ma = ma, NgayTao = DateTime.Now, NguoiTao = Nguoi };
                else if (e!.Ma != ma && _uow.GetRepository<KT_HOADON>().GetAll(x => x.NhomDoanhThu == e.Ma).Any()) throw new Exception("Nhóm đã dùng trên hóa đơn — không đổi mã.");
                e!.Ma = ma; e.Ten = r.Ten!.Trim(); e.TaiKhoanTT200 = r.TaiKhoanTT200!.Trim(); e.TaiKhoanTT133 = r.TaiKhoanTT133!.Trim();
                e.ThueSuatMacDinh = r.KhongChiuThue ? null : r.ThueSuatMacDinh; e.KhongChiuThue = r.KhongChiuThue; e.MoTa = r.MoTa?.Trim(); e.ThuTu = r.ThuTu; e.IsActived = r.IsActived;
                e.NgaySua = DateTime.Now; e.NguoiSua = Nguoi;
                if (moi) repo.Add(e); else repo.Update(e);
                _uow.Commit();
                r.Id = e.Id; r.Ma = ma; res.Data = r;
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<string> Xoa(Guid id)
        {
            var res = new BaseResponse<string>();
            try
            {
                var repo = _uow.GetRepository<KT_NHOMDOANHTHU>();
                var e = repo.Find(x => x.Id == id) ?? throw new Exception("Không tìm thấy nhóm.");
                if (_uow.GetRepository<KT_HOADON>().GetAll(x => x.NhomDoanhThu == e.Ma).Any()) throw new Exception("Nhóm đã dùng trên hóa đơn — hãy bỏ chọn 'Đang dùng' thay vì xóa.");
                repo.Delete(e); _uow.Commit();
                res.Data = id.ToString();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}

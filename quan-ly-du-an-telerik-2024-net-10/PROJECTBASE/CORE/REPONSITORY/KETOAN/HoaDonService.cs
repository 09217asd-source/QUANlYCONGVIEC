using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.Json;

namespace REPONSITORY.KETOAN
{
    // ===== HÓA ĐƠN ĐIỆN TỬ (KT_HOADON) — BE thật (30/11/2026) =====
    // FE (HoaDonDienTuController) gọi api/hoadon/list|save|delete|thue-ke nhưng BE C# chưa có (chỉ mock demo) → bổ sung.
    // Nối dữ liệu: DuAnId, ChuDauTuId; ChungTuGocType/Id = 'DOTTHANHTOAN' khi lập từ đợt thanh toán hợp đồng (Xuất HĐ).
    public class HdListRequest { public string? Loai { get; set; } public DateTime? TuNgay { get; set; } public DateTime? DenNgay { get; set; } }
    public class HdXuatTuDotRequest
    {
        public Guid DotThanhToanId { get; set; }
        public decimal ThueSuat { get; set; } = 10;
        public bool DaGomThue { get; set; } = true;   // SoTien của đợt đã gồm thuế GTGT
        public DateTime? NgayLap { get; set; }
    }
    public class HdXuatThueBaoRequest
    {
        public Guid HopDongId { get; set; }
        public decimal ThueSuat { get; set; } = 10;
        public bool DaGomThue { get; set; } = true;
        public DateTime? NgayLap { get; set; }
    }
    public interface IHoaDonService
    {
        BaseResponse<object> XuatThueBao(HdXuatThueBaoRequest r);
        BaseResponse<List<object>> List(HdListRequest r);
        BaseResponse<object> Save(JsonElement p);
        BaseResponse<object> Delete(Guid id);
        BaseResponse<object> ThueKe(HdListRequest r);
        BaseResponse<object> XuatTuDot(HdXuatTuDotRequest r);
        BaseResponse<object> KhachHang();   // Phase 21: danh mục khách dùng chung + dự án (ô chọn, tự điền MST/khách)
    }

    [RegisterClassAsTransient]
    public class HoaDonService : IHoaDonService
    {
        private readonly IUnitOfWork _uow;
        private readonly IHttpContextAccessor _ctx;
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public HoaDonService(IUnitOfWork uow, IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _uow = uow; _ctx = ctx; _enc = enc; _config = config; }

        // 04/12/2026 (hình Drive «HĐ GTGT mua vào/bán ra»): mô tả khoản chi · thanh toán từ TK · người duyệt
        // lưu ở bảng phụ KT_HOADON_THEM qua dbo.sp_KT_HoaDonThem (DOCUMENTS/TaiChinh/hoadon_them_duyet_thanhtoan_04-12.sql).
        // Bảng EF KT_HOADON giữ nguyên; DB chưa có SP thì bỏ qua (không làm hỏng danh sách/lưu hoá đơn).
        private static readonly string[] TRUONG_THEM = { "MoTaKhoanChi", "TaiKhoanChuyenId", "TenTaiKhoanChuyen", "NguoiDuyetId", "TenNguoiDuyet" };
        private List<Dictionary<string, object?>> GoiThem(string thaoTac, string json)
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            using var cmd = new SqlCommand("dbo.sp_KT_HoaDonThem", cn) { CommandType = System.Data.CommandType.StoredProcedure, CommandTimeout = 60 };
            cmd.Parameters.AddWithValue("@iUserName", Nguoi); cmd.Parameters.AddWithValue("@iThaoTac", thaoTac); cmd.Parameters.AddWithValue("@iJson", json);
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private Dictionary<Guid, Dictionary<string, object?>> DocThem(List<Guid> ids)
        {
            var kq = new Dictionary<Guid, Dictionary<string, object?>>();
            if (ids.Count == 0) return kq;
            try { foreach (var d in GoiThem("DOC", JsonSerializer.Serialize(new { Ids = ids }))) if (Guid.TryParse(d["HoaDonId"]?.ToString(), out var g)) kq[g] = d; }
            catch { /* DB chưa chạy script bảng phụ → bỏ qua */ }
            return kq;
        }
        private static object? Lay(Dictionary<Guid, Dictionary<string, object?>> th, Guid id, string k) => th.TryGetValue(id, out var d) && d.TryGetValue(k, out var v) ? v : null;
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";
        private static readonly string[] DA_PHAT_HANH = { "Đã cấp mã CQT", "Đã gửi" };
        public static readonly string[] NHOM_DT = { "LICENSE", "TUVAN", "TRIENKHAI", "BAOTRI", "KHAC" };
        private static string? S(JsonElement e, string k) => e.ValueKind == JsonValueKind.Object && e.TryGetProperty(k, out var v) && v.ValueKind != JsonValueKind.Null
            ? (v.ValueKind == JsonValueKind.String ? v.GetString() : v.ToString()) : null;
        private static decimal N(JsonElement e, string k) => decimal.TryParse((S(e, k) ?? "").Replace(",", ""), NumberStyles.Any, CultureInfo.InvariantCulture, out var d) ? d : 0;

        private Guid? TimDuAn(string? text)
        {
            if (string.IsNullOrWhiteSpace(text)) return null;
            var t = text.Trim();
            if (Guid.TryParse(t, out var g)) return g;
            var ma = t.Contains(" - ") ? t.Substring(0, t.IndexOf(" - ", StringComparison.Ordinal)).Trim() : t;
            return _uow.GetRepository<DUAN_QUANLYDUAN>().Find(x => !x.IsDeleted && (x.MaDuAn == ma || x.MaDuAn == t || x.TenDuAn == t))?.Id;
        }

        private DM_CHUDAUTU? TimKhach(string? idChon, string? mst, string? ten, Guid? duAnId)
        {
            var repo = _uow.GetRepository<DM_CHUDAUTU>();
            if (Guid.TryParse(idChon, out var g) && g != Guid.Empty) { var x = repo.Find(k => k.Id == g && !k.IsDeleted); if (x != null) return x; }
            var m = (mst ?? "").Trim();
            if (m != "") { var x = repo.Find(k => !k.IsDeleted && k.MaSoThue == m); if (x != null) return x; }
            if (!string.IsNullOrWhiteSpace(ten))
            {
                var khoa = REPONSITORY.DANHMUC.CHUDAUTU.CHUDAUTUService.KhoaTen(ten);
                var x = repo.GetAll(k => !k.IsDeleted).ToList().FirstOrDefault(k => REPONSITORY.DANHMUC.CHUDAUTU.CHUDAUTUService.KhoaTen(k.TenToChuc) == khoa);
                if (x != null) return x;
            }
            if (duAnId.HasValue)
            {
                var cdt = _uow.GetRepository<DUAN_QUANLYDUAN>().Find(d => d.Id == duAnId.Value)?.ChuDauTuId;
                if (cdt.HasValue) return repo.Find(k => k.Id == cdt.Value && !k.IsDeleted);
            }
            return null;
        }

        public BaseResponse<object> KhachHang()
        {
            var res = new BaseResponse<object>();
            try
            {
                var kh = _uow.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted && x.IsActived).OrderBy(x => x.TenToChuc)
                    .Select(x => new { x.Id, Ma = x.MaToChuc, Ten = x.TenToChuc, MST = x.MaSoThue, x.DiaChi }).ToList();
                var da = _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted).OrderBy(x => x.MaDuAn)
                    .Select(x => new { x.Id, Ma = x.MaDuAn, Ten = x.TenDuAn, x.ChuDauTuId }).ToList();
                res.Data = new { Khach = kh, DuAn = da };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<List<object>> List(HdListRequest r)
        {
            var res = new BaseResponse<List<object>>();
            try
            {
                var loai = string.IsNullOrWhiteSpace(r.Loai) ? null : r.Loai.Trim().ToUpperInvariant();
                DateOnly? tu = r.TuNgay.HasValue ? DateOnly.FromDateTime(r.TuNgay.Value) : null, den = r.DenNgay.HasValue ? DateOnly.FromDateTime(r.DenNgay.Value) : null;
                var ds = _uow.GetRepository<KT_HOADON>().GetAll(x => !x.IsDeleted && (loai == null || x.Loai == loai) && (tu == null || x.NgayLap >= tu) && (den == null || x.NgayLap <= den)).ToList();
                var ids = ds.Where(x => x.DuAnId != null).Select(x => x.DuAnId!.Value).Distinct().ToList();
                var ten = ids.Count == 0 ? new Dictionary<Guid, string>() : _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => ids.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
                var th = DocThem(ds.Select(x => x.Id).ToList());
                res.Data = ds.OrderByDescending(x => x.NgayLap).ThenByDescending(x => x.SoHoaDon).Select(h => (object)new
                {
                    h.Id, h.Loai, h.MauSo, h.KyHieu, h.SoHoaDon, NgayLap = h.NgayLap?.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture), h.DoiTac, h.MST,
                    h.DuAnId, h.ChuDauTuId, TenDuAn = h.DuAnId.HasValue && ten.TryGetValue(h.DuAnId.Value, out var t) ? t : null, h.NoiDung,
                    h.TienTruocThue, h.ThueSuat, h.TienThue, h.TongThanhToan, h.TrangThai, h.MaCQT, h.ChungTuGocType, h.ChungTuGocId, h.NhomDoanhThu, h.TaiKhoanChiPhi, h.KhongChiuThue, h.ButToanId,
                    MoTaKhoanChi = Lay(th, h.Id, "MoTaKhoanChi"), TaiKhoanChuyenId = Lay(th, h.Id, "TaiKhoanChuyenId"), TenTaiKhoanChuyen = Lay(th, h.Id, "TenTaiKhoanChuyen"),
                    NguoiDuyetId = Lay(th, h.Id, "NguoiDuyetId"), TenNguoiDuyet = Lay(th, h.Id, "TenNguoiDuyet")
                }).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> Save(JsonElement p)
        {
            var res = new BaseResponse<object>();
            try
            {
                var repo = _uow.GetRepository<KT_HOADON>();
                Guid.TryParse(S(p, "Id"), out var id);
                var h = id == Guid.Empty ? null : repo.Find(x => x.Id == id && !x.IsDeleted);
                if (id != Guid.Empty && h == null) throw new Exception("Không tìm thấy hóa đơn.");
                var loai = (S(p, "Loai") ?? "RA").Trim().ToUpperInvariant();
                if (loai != "RA" && loai != "VAO") throw new Exception("Loại hóa đơn phải là RA (bán ra) hoặc VAO (mua vào).");
                var truoc = Math.Round(N(p, "TienTruocThue"), 0);
                if (truoc < 0) throw new Exception("Tiền trước thuế không hợp lệ.");
                var ts = N(p, "ThueSuat");
                if (ts < 0 || ts > 100) throw new Exception("Thuế suất không hợp lệ.");
                var trangThai = string.IsNullOrWhiteSpace(S(p, "TrangThai")) ? "Nháp" : S(p, "TrangThai")!.Trim();
                if (h != null && DA_PHAT_HANH.Contains(h.TrangThai) && DA_PHAT_HANH.Contains(trangThai) && h.TienTruocThue != truoc)
                    throw new Exception("Hóa đơn đã phát hành — không sửa số tiền; hãy lập hóa đơn điều chỉnh/thay thế.");
                var so = (S(p, "SoHoaDon") ?? "").Trim();
                if (so != "" && repo.GetAll(x => !x.IsDeleted && x.Id != id && x.Loai == loai && x.SoHoaDon == so && x.KyHieu == S(p, "KyHieu")).Any())
                    throw new Exception("Số hóa đơn " + so + " (ký hiệu " + S(p, "KyHieu") + ") đã tồn tại.");
                bool moi = h == null;
                if (moi) h = new KT_HOADON { Id = Guid.NewGuid(), NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false, TrangThai = "Nháp", Loai = loai };
                h!.Loai = loai; h.MauSo = S(p, "MauSo"); h.KyHieu = S(p, "KyHieu"); h.SoHoaDon = so == "" ? null : so;
                h.NgayLap = DateOnly.TryParse(S(p, "NgayLap"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var nl) ? nl : DateOnly.FromDateTime(DateTime.Today);
                h.DoiTac = S(p, "DoiTac"); h.MST = S(p, "MST"); h.NoiDung = S(p, "NoiDung");
                var duAn = TimDuAn(S(p, "DuAn")); if (duAn.HasValue || moi) h.DuAnId = duAn;
                // Phase 21: hoá đơn bán ra gắn khách trong danh mục dùng chung (DM_CHUDAUTU) — chọn sẵn / khớp MST / khớp tên chuẩn hoá / theo khách của dự án
                if (loai == "RA")
                {
                    var kh = TimKhach(S(p, "ChuDauTuId"), h.MST, h.DoiTac, h.DuAnId);
                    h.ChuDauTuId = kh?.Id;
                    if (kh != null)
                    {
                        if (string.IsNullOrWhiteSpace(h.MST)) h.MST = kh.MaSoThue;
                        if (string.IsNullOrWhiteSpace(h.DoiTac)) h.DoiTac = kh.TenToChuc;
                    }
                }
                else h.ChuDauTuId = null;
                // phase 14: không chịu thuế GTGT (KCT) khác thuế suất 0% → thuế = 0, ghi nhận riêng trên bảng kê
                var kct = string.Equals(S(p, "KhongChiuThue"), "true", StringComparison.OrdinalIgnoreCase);
                if (kct) ts = 0;
                h.KhongChiuThue = kct ? true : null;
                var nhom = (S(p, "NhomDoanhThu") ?? "").Trim().ToUpperInvariant();
                if (loai == "RA" && nhom != "" && !NhomDoanhThuService.HopLe(_uow, nhom)) throw new Exception("Nhóm doanh thu " + nhom + " không có / đã ngừng dùng trong danh mục.");
                h.NhomDoanhThu = loai == "RA" ? (nhom != "" ? nhom : (h.NhomDoanhThu ?? (NhomDoanhThuService.HopLe(_uow, "TRIENKHAI") ? "TRIENKHAI" : null))) : null;
                var tkcp = (S(p, "TaiKhoanChiPhi") ?? "").Trim();
                h.TaiKhoanChiPhi = loai == "VAO" ? (tkcp == "" ? h.TaiKhoanChiPhi : tkcp) : null;
                if (h.ButToanId.HasValue && (h.TienTruocThue != truoc || h.ThueSuat != ts))
                    throw new Exception("Hóa đơn đã ghi sổ kế toán — xóa bút toán " + "của hóa đơn ở Nhật ký chung trước khi sửa số tiền/thuế suất.");
                h.TienTruocThue = truoc; h.ThueSuat = ts; h.TienThue = Math.Round(truoc * ts / 100, 0); h.TongThanhToan = h.TienTruocThue + h.TienThue;
                h.TrangThai = trangThai; h.MaCQT = S(p, "MaCQT") ?? h.MaCQT; h.CheDo = S(p, "CheDo") ?? h.CheDo ?? "TT200";
                if (Guid.TryParse(S(p, "ChungTuGocId"), out var goc)) { h.ChungTuGocId = goc; h.ChungTuGocType = S(p, "ChungTuGocType"); }
                if (moi) repo.Add(h); else repo.Update(h);
                // Hóa đơn bán ra lập từ đợt thanh toán: phát hành → ghi số/ngày HĐ ngược về đợt
                if (h.ChungTuGocType == "DOTTHANHTOAN" && h.ChungTuGocId.HasValue)
                {
                    var rd = _uow.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>();
                    var dot = rd.Find(x => x.Id == h.ChungTuGocId.Value && !x.IsDeleted);
                    if (dot != null) { dot.SoHoaDon = h.SoHoaDon; dot.NgayXuatHoaDon = h.NgayLap; dot.NgaySua = DateTime.Now; dot.NguoiSua = Nguoi; rd.Update(dot); }
                }
                _uow.Commit();
                res.Data = new { h.Id, h.SoHoaDon, h.TongThanhToan };
                // mô tả khoản chi / TK thanh toán / người duyệt (chỉ khi FE gửi các trường này)
                // hoá đơn mới không nhập gì → không gọi; DB chưa có SP mà người dùng không nhập gì → không cảnh báo
                bool coGiaTri = TRUONG_THEM.Any(k => !string.IsNullOrWhiteSpace(S(p, k)));
                if (TRUONG_THEM.Any(k => p.ValueKind == JsonValueKind.Object && p.TryGetProperty(k, out _)) && (coGiaTri || !moi))
                {
                    try
                    {
                        GoiThem("LUU", JsonSerializer.Serialize(new
                        {
                            HoaDonId = h.Id, MoTaKhoanChi = S(p, "MoTaKhoanChi"), TaiKhoanChuyenId = S(p, "TaiKhoanChuyenId"), TenTaiKhoanChuyen = S(p, "TenTaiKhoanChuyen"),
                            NguoiDuyetId = S(p, "NguoiDuyetId"), TenNguoiDuyet = S(p, "TenNguoiDuyet")
                        }));
                    }
                    catch (Exception ex2) when (coGiaTri) { res.Data = new { h.Id, h.SoHoaDon, h.TongThanhToan, CanhBao = "Đã lưu hoá đơn; chưa lưu được mô tả khoản chi / TK thanh toán / người duyệt: " + ex2.Message }; }
                    catch { /* không nhập gì — bỏ qua */ }
                }
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> Delete(Guid id)
        {
            var res = new BaseResponse<object>();
            try
            {
                var repo = _uow.GetRepository<KT_HOADON>();
                var h = repo.Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy hóa đơn.");
                if (DA_PHAT_HANH.Contains(h.TrangThai)) throw new Exception("Hóa đơn đã phát hành (" + h.TrangThai + ") — không xóa; hãy lập hóa đơn hủy/thay thế.");
                h.IsDeleted = true; repo.Update(h);
                if (h.ChungTuGocType == "DOTTHANHTOAN" && h.ChungTuGocId.HasValue)
                {
                    var rd = _uow.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>();
                    var dot = rd.Find(x => x.Id == h.ChungTuGocId.Value && !x.IsDeleted);
                    if (dot != null) { dot.SoHoaDon = null; dot.NgayXuatHoaDon = null; dot.NgaySua = DateTime.Now; dot.NguoiSua = Nguoi; rd.Update(dot); }
                }
                _uow.Commit();
                res.Data = id.ToString();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> ThueKe(HdListRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                DateOnly? tu = r.TuNgay.HasValue ? DateOnly.FromDateTime(r.TuNgay.Value) : null, den = r.DenNgay.HasValue ? DateOnly.FromDateTime(r.DenNgay.Value) : null;
                var ds = _uow.GetRepository<KT_HOADON>().GetAll(x => !x.IsDeleted && x.TrangThai != "Hủy" && (tu == null || x.NgayLap >= tu) && (den == null || x.NgayLap <= den)).ToList();
                var ct = ds.GroupBy(x => new { x.Loai, x.ThueSuat }).OrderBy(g => g.Key.Loai).ThenBy(g => g.Key.ThueSuat)
                    .Select(g => new { g.Key.Loai, g.Key.ThueSuat, SoHD = g.Count(), TruocThue = g.Sum(x => x.TienTruocThue), Thue = g.Sum(x => x.TienThue), Tong = g.Sum(x => x.TongThanhToan) }).ToList();
                decimal ra = ds.Where(x => x.Loai == "RA").Sum(x => x.TienThue), vao = ds.Where(x => x.Loai == "VAO").Sum(x => x.TienThue);
                res.Data = new { ChiTiet = ct, ThueRa = ra, ThueVao = vao, PhaiNop = ra - vao };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // Xuất HĐ từ đợt thanh toán: lập hóa đơn bán ra NHÁP (người mua = chủ đầu tư dự án), nối 2 chiều. Gọi lại → trả hóa đơn đã lập.
        public BaseResponse<object> XuatTuDot(HdXuatTuDotRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var dot = _uow.GetRepository<DUAN_QUANLYDUAN_DOTTHANHTOAN>().Find(x => x.Id == r.DotThanhToanId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy đợt thanh toán.");
                var repo = _uow.GetRepository<KT_HOADON>();
                var co = repo.Find(x => !x.IsDeleted && x.ChungTuGocType == "DOTTHANHTOAN" && x.ChungTuGocId == dot.Id);
                if (co != null) { res.Data = new { co.Id, co.SoHoaDon, co.TongThanhToan, co.TrangThai, DaCo = true }; return res; }
                var tien = (decimal)(dot.SoTien ?? 0);
                if (tien <= 0) throw new Exception("Đợt thanh toán chưa có số tiền.");
                if (r.ThueSuat < 0 || r.ThueSuat > 100) throw new Exception("Thuế suất không hợp lệ.");
                var hd = _uow.GetRepository<DUAN_QUANLYDUAN_HOPDONG>().Find(x => x.Id == dot.HopDongId);
                var da = _uow.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == dot.DuAnId);
                DM_CHUDAUTU? cdt = da?.ChuDauTuId != null ? _uow.GetRepository<DM_CHUDAUTU>().Find(x => x.Id == da.ChuDauTuId) : null;
                var truoc = r.DaGomThue ? Math.Round(tien / (1 + r.ThueSuat / 100), 0) : Math.Round(tien, 0);
                var thue = r.DaGomThue ? Math.Round(tien, 0) - truoc : Math.Round(truoc * r.ThueSuat / 100, 0);
                var h = new KT_HOADON
                {
                    Id = Guid.NewGuid(), Loai = "RA", MauSo = "1", NgayLap = DateOnly.FromDateTime(r.NgayLap ?? DateTime.Today),
                    DoiTac = cdt?.TenToChuc ?? da?.ChuDauTu, MST = cdt?.MaSoThue, DuAnId = dot.DuAnId, ChuDauTuId = da?.ChuDauTuId,
                    NoiDung = "Thanh toán " + (dot.TenDot ?? ("đợt " + dot.SoDot)) + (hd != null ? " — HĐ " + (hd.SoHopDong ?? hd.TenHopDong) : ""),
                    TienTruocThue = truoc, ThueSuat = r.ThueSuat, TienThue = thue, TongThanhToan = truoc + thue,
                    TrangThai = "Nháp", ChungTuGocId = dot.Id, ChungTuGocType = "DOTTHANHTOAN", CheDo = "TT200", NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false,
                    NhomDoanhThu = hd?.LoaiTinhPhi == 4 ? "BAOTRI" : "TRIENKHAI"
                };
                repo.Add(h);
                _uow.Commit();
                res.Data = new { h.Id, h.SoHoaDon, h.TongThanhToan, h.TrangThai, DaCo = false };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    
        // Xuất HĐ kỳ thuê bao: hóa đơn bán ra NHÁP cho kỳ [NgayXuatHDKeTiep, +ChuKy) rồi dời NgayXuatHDKeTiep sang kỳ sau (không lập trùng kỳ)
        public BaseResponse<object> XuatThueBao(HdXuatThueBaoRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var rhd = _uow.GetRepository<DUAN_QUANLYDUAN_HOPDONG>();
                var hd = rhd.Find(x => x.Id == r.HopDongId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy hợp đồng.");
                var chuKy = hd.ChuKyThueBaoThang.GetValueOrDefault() > 0 ? hd.ChuKyThueBaoThang!.Value : 1;
                if (hd.LoaiTinhPhi != 4 && hd.ChuKyThueBaoThang.GetValueOrDefault() <= 0) throw new Exception("Hợp đồng không phải thuê bao định kỳ.");
                if (hd.HieuLuc_TuNgay == null) throw new Exception("Hợp đồng chưa có ngày hiệu lực.");
                if (r.ThueSuat < 0 || r.ThueSuat > 100) throw new Exception("Thuế suất không hợp lệ.");
                var tu = DateOnly.FromDateTime(hd.HieuLuc_TuNgay.Value);
                var nay = DateOnly.FromDateTime(DateTime.Today);
                var ky = hd.NgayXuatHDKeTiep ?? tu.AddMonths(chuKy * Math.Max(0, ((nay.Year - tu.Year) * 12 + nay.Month - tu.Month + chuKy - 1) / chuKy));
                if (hd.HieuLuc_DenNgay.HasValue && ky > DateOnly.FromDateTime(hd.HieuLuc_DenNgay.Value)) throw new Exception("Hợp đồng đã hết hiệu lực — không còn kỳ cần xuất.");
                var kyDen = ky.AddMonths(chuKy).AddDays(-1);
                var tangThem = _uow.GetRepository<DUAN_QUANLYDUAN_PHULUCHD>().GetAll(x => x.HopDongId == hd.Id && !x.IsDeleted && x.NgayKy != null && x.NgayKy <= kyDen.ToDateTime(TimeOnly.MinValue)).ToList().Sum(x => x.GiaTriThayDoi ?? 0);
                var tien = (decimal)(((hd.GiaTriMoiKy ?? 0) + tangThem) * (hd.TyGia ?? 1));
                if (tien <= 0) throw new Exception("Hợp đồng chưa có giá trị mỗi kỳ.");
                var da = _uow.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == hd.DuAnId);
                DM_CHUDAUTU? cdt = da?.ChuDauTuId != null ? _uow.GetRepository<DM_CHUDAUTU>().Find(x => x.Id == da.ChuDauTuId) : null;
                var truoc = r.DaGomThue ? Math.Round(tien / (1 + r.ThueSuat / 100), 0) : Math.Round(tien, 0);
                var thue = r.DaGomThue ? Math.Round(tien, 0) - truoc : Math.Round(truoc * r.ThueSuat / 100, 0);
                var h = new KT_HOADON
                {
                    Id = Guid.NewGuid(), Loai = "RA", MauSo = "1", NgayLap = DateOnly.FromDateTime(r.NgayLap ?? DateTime.Today),
                    DoiTac = cdt?.TenToChuc ?? da?.ChuDauTu ?? hd.NhaThau, MST = cdt?.MaSoThue, DuAnId = hd.DuAnId, ChuDauTuId = da?.ChuDauTuId,
                    NoiDung = "Phí thuê bao kỳ " + ky.ToString("dd/MM/yyyy") + " – " + kyDen.ToString("dd/MM/yyyy") + " — HĐ " + (hd.SoHopDong ?? hd.TenHopDong),
                    TienTruocThue = truoc, ThueSuat = r.ThueSuat, TienThue = thue, TongThanhToan = truoc + thue, TrangThai = "Nháp",
                    ChungTuGocId = hd.Id, ChungTuGocType = "THUEBAO", CheDo = "TT200", KyTu = ky, KyDen = kyDen, NhomDoanhThu = "BAOTRI", NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false
                };
                _uow.GetRepository<KT_HOADON>().Add(h);
                hd.NgayXuatHDKeTiep = ky.AddMonths(chuKy); hd.NgaySua = DateTime.Now; hd.NguoiSua = Nguoi;
                rhd.Update(hd);
                _uow.Commit();
                res.Data = new { h.Id, h.TongThanhToan, KyTu = ky.ToString("yyyy-MM-dd"), KyDen = kyDen.ToString("yyyy-MM-dd"), KyKeTiep = hd.NgayXuatHDKeTiep?.ToString("yyyy-MM-dd") };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}

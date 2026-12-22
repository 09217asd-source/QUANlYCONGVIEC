using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.KETOAN
{
    // ===== PHÂN HỆ KẾ TOÁN — SỔ TÀI SẢN CỐ ĐỊNH / CCDC (bảng KT_TSCD) =====
    // Trước đây chỉ có ở mock demo (BE C# chưa có api/ketoan/*) nên nút "Đồng bộ tài sản" không chạy trên hệ thống thật.
    // Tài sản Kế toán và Quản lý tài sản là MỘT thể thống nhất (liên kết KT_TSCD.TaiSanGocId → THONGTINTAISAN.Id, Nguon = 'TAISAN'):
    //  - Mở sổ (tscd-list) tự khớp với Quản lý tài sản trước khi trả dữ liệu → không cần nút "Đồng bộ".
    //  - Sửa trong sổ kế toán ghi ngược mã/tên/phân loại/nguyên giá/ngày về tài sản gốc; thêm mới tạo luôn tài sản gốc; xóa thì xóa cả hai.
    // Quy ước dữ liệu giữ như trên PROD: TSCĐ 211/214/642, CCDC 153/242/642, đường thẳng, TT200.
    public class KtTscdSaveRequest
    {
        public string? Id { get; set; }
        public string? Ma { get; set; }
        public string? Ten { get; set; }
        public string? Loai { get; set; }
        public string? NhomTS { get; set; }
        public decimal NguyenGia { get; set; }
        public string? NgaySuDung { get; set; }
        public int SoKyKhauHao { get; set; }
        public string? DuAn { get; set; }
        public string? BoPhan { get; set; }
        public string? TaiKhoanTS { get; set; }
        public string? TaiKhoanKH { get; set; }
        public string? TaiKhoanChiPhi { get; set; }
        public string? CheDo { get; set; }
        public string? TrangThai { get; set; }
    }
    public class KtTscdListRequest { public string? Loai { get; set; } }
    public class KtIdRequest { public Guid Id { get; set; } }
    public class KtCheDoRequest { public string? CheDo { get; set; } }

    public interface IKeToanTscdService
    {
        BaseResponse<List<object>> List(KtTscdListRequest request);
        BaseResponse<object> Save(KtTscdSaveRequest request);
        BaseResponse<object> Delete(Guid id);
        BaseResponse<object> Sync(string? cheDo);
    }

    [RegisterClassAsTransient]
    public class KeToanTscdService : IKeToanTscdService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _ctx;
        public KeToanTscdService(IUnitOfWork unitOfWork, IHttpContextAccessor ctx) { _unitOfWork = unitOfWork; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";

        public const string NGUON_QLTS = "TAISAN";
        // Số kỳ (tháng) khấu hao mặc định khi tài sản gốc chưa có tỷ lệ khấu hao
        private static int SoKyMacDinh(bool ccdc) => ccdc ? 24 : 48;
        private static int SoKyTuTyLe(double? tyLeNam, bool ccdc)
            => tyLeNam.HasValue && tyLeNam.Value > 0 ? Math.Max(1, (int)Math.Round(1200 / tyLeNam.Value)) : SoKyMacDinh(ccdc);
        // Giá trị đã khấu hao lũy kế đến hôm nay (đường thẳng, tròn tháng), không vượt nguyên giá
        private static decimal DaKhauHao(decimal ng, int soKy, DateOnly? tu)
        {
            if (ng <= 0 || soKy <= 0 || tu == null) return 0;
            var nay = DateOnly.FromDateTime(DateTime.Today);
            var thang = (nay.Year - tu.Value.Year) * 12 + nay.Month - tu.Value.Month;
            if (thang <= 0) return 0;
            return Math.Min(ng, Math.Round(ng / soKy * thang, 0));
        }

        public BaseResponse<List<object>> List(KtTscdListRequest request)
        {
            var res = new BaseResponse<List<object>>();
            try
            {
                var khop = Sync(null); // luôn khớp với Quản lý tài sản trước khi đọc
                if (khop.Error) throw new Exception("Không khớp được với Quản lý tài sản: " + khop.Message);
                var loai = string.IsNullOrWhiteSpace(request?.Loai) ? null : request!.Loai!.Trim().ToUpperInvariant();
                var ds = _unitOfWork.GetRepository<KT_TSCD>().GetAll(x => !x.IsDeleted && (loai == null || x.Loai == loai)).ToList();
                var duAnIds = ds.Where(x => x.DuAnId.HasValue).Select(x => x.DuAnId!.Value).Distinct().ToList();
                var tenDuAn = duAnIds.Count == 0 ? new Dictionary<Guid, string>()
                    : _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => duAnIds.Contains(x.Id)).ToDictionary(x => x.Id, x => x.TenDuAn);
                res.Data = ds.OrderBy(x => x.Loai).ThenBy(x => x.Ma).Select(t => (object)new
                {
                    t.Id, t.Ma, t.Ten, t.Loai, t.NhomTS, t.NguyenGia,
                    NgaySuDung = t.NgaySuDung?.ToString("yyyy-MM-dd"),
                    t.SoKyKhauHao, t.PhuongPhap, t.GiaTriDaKH, t.TaiKhoanTS, t.TaiKhoanKH, t.TaiKhoanChiPhi,
                    t.BoPhan, t.TrangThai, t.CheDo, t.Nguon, t.TaiSanGocId,
                    TenDuAn = t.DuAnId.HasValue && tenDuAn.TryGetValue(t.DuAnId.Value, out var ten) ? ten : null
                }).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        private Guid? TimDuAn(string? ten)
        {
            if (string.IsNullOrWhiteSpace(ten)) return null;
            ten = ten.Trim();
            return _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => !x.IsDeleted && (x.TenDuAn == ten || x.MaDuAn == ten))?.Id;
        }

        public BaseResponse<object> Save(KtTscdSaveRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                if (r == null || string.IsNullOrWhiteSpace(r.Ten)) throw new Exception("Nhập tên tài sản.");
                var loai = string.Equals(r.Loai, "CCDC", StringComparison.OrdinalIgnoreCase) ? "CCDC" : "TSCD";
                DateOnly? ngay = DateOnly.TryParse(r.NgaySuDung, out var d) ? d : null;
                var repo = _unitOfWork.GetRepository<KT_TSCD>();
                KT_TSCD? t = Guid.TryParse(r.Id, out var id) ? repo.Find(x => x.Id == id && !x.IsDeleted) : null;
                var moi = t == null;
                t ??= new KT_TSCD
                {
                    Id = Guid.NewGuid(), PhuongPhap = "Đường thẳng", TrangThai = "Đang dùng", NgayTao = DateTime.Now, NguoiTao = Nguoi, Nguon = "KETOAN",
                };
                t.Ma = r.Ma?.Trim(); t.Ten = r.Ten.Trim(); t.Loai = loai; t.NhomTS = r.NhomTS?.Trim();
                t.NguyenGia = Math.Max(0, r.NguyenGia); t.NgaySuDung = ngay;
                t.SoKyKhauHao = r.SoKyKhauHao > 0 ? r.SoKyKhauHao : SoKyMacDinh(loai == "CCDC");
                t.DuAnId = TimDuAn(r.DuAn) ?? (string.IsNullOrWhiteSpace(r.DuAn) ? null : t.DuAnId);
                t.BoPhan = r.BoPhan?.Trim();
                t.TaiKhoanTS = string.IsNullOrWhiteSpace(r.TaiKhoanTS) ? (loai == "CCDC" ? "153" : "211") : r.TaiKhoanTS.Trim();
                t.TaiKhoanKH = string.IsNullOrWhiteSpace(r.TaiKhoanKH) ? (loai == "CCDC" ? "242" : "214") : r.TaiKhoanKH.Trim();
                t.TaiKhoanChiPhi = string.IsNullOrWhiteSpace(r.TaiKhoanChiPhi) ? "642" : r.TaiKhoanChiPhi.Trim();
                t.CheDo = string.IsNullOrWhiteSpace(r.CheDo) ? (t.CheDo ?? "TT200") : r.CheDo.Trim();
                if (!string.IsNullOrWhiteSpace(r.TrangThai)) t.TrangThai = r.TrangThai.Trim();
                // Ghi ngược / tạo tài sản gốc bên Quản lý tài sản (một thể thống nhất)
                var repoGoc = _unitOfWork.GetRepository<THONGTINTAISAN>();
                var goc = t.TaiSanGocId.HasValue ? repoGoc.Find(x => x.Id == t.TaiSanGocId.Value) : null;
                if (goc == null)
                {
                    goc = new THONGTINTAISAN { Id = Guid.NewGuid(), NgayTao = DateTime.Now, NguoiTao = Nguoi, IsActived = true, SoLuong = 1, TrangThaiId = 1 };
                    repoGoc.Add(goc); t.TaiSanGocId = goc.Id; t.Nguon = NGUON_QLTS;
                }
                else { goc.NgaySua = DateTime.Now; goc.NguoiSua = Nguoi; }
                goc.MaTaiSan = t.Ma; goc.TenTaiSan = t.Ten; goc.IsCongCuDungCu = loai == "CCDC"; goc.NguyenGia = (double)t.NguyenGia;
                if (ngay.HasValue) goc.NgaySuDung = ngay.Value.ToDateTime(TimeOnly.MinValue);
                if (t.SoKyKhauHao > 0) goc.TyLeKhauHao = Math.Round(1200.0 / t.SoKyKhauHao, 2);
                if (!moi) repoGoc.Update(goc);
                if (moi) { t.GiaTriDaKH = 0; repo.Add(t); } else repo.Update(t);
                _unitOfWork.Commit();
                res.Data = new { t.Id };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> Delete(Guid id)
        {
            var res = new BaseResponse<object>();
            try
            {
                var repo = _unitOfWork.GetRepository<KT_TSCD>();
                var t = repo.Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy tài sản.");
                t.IsDeleted = true; repo.Update(t);
                // Xóa luôn tài sản gốc bên Quản lý tài sản (một thể thống nhất)
                if (t.TaiSanGocId.HasValue)
                {
                    var repoGoc = _unitOfWork.GetRepository<THONGTINTAISAN>();
                    var goc = repoGoc.Find(x => x.Id == t.TaiSanGocId.Value && !x.IsDeleted);
                    if (goc != null) { goc.IsDeleted = true; goc.NgayXoa = DateTime.Now; goc.NguoiXoa = Nguoi; repoGoc.Update(goc); }
                }
                _unitOfWork.Commit();
                res.Data = new { t.Id };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // Đồng bộ từ Quản lý tài sản: tạo mới tài sản chưa có trong sổ, cập nhật thông tin mô tả (mã, tên, loại TSCĐ/CCDC, nguyên giá, ngày)
        // của tài sản đã liên kết — KHÔNG đụng số kỳ / lũy kế / tài khoản kế toán đã chỉnh. Tài sản gốc bị xóa → sổ chuyển "Ngừng theo dõi".
        public BaseResponse<object> Sync(string? cheDo)
        {
            var res = new BaseResponse<object>();
            try
            {
                cheDo = string.IsNullOrWhiteSpace(cheDo) ? "TT200" : cheDo.Trim();
                var repo = _unitOfWork.GetRepository<KT_TSCD>();
                var goc = _unitOfWork.GetRepository<THONGTINTAISAN>().GetAll(x => true).ToList();
                var so = repo.GetAll(x => !x.IsDeleted && x.TaiSanGocId != null).ToList()
                    .GroupBy(x => x.TaiSanGocId!.Value).ToDictionary(g => g.Key, g => g.First());
                int them = 0, capNhat = 0, ngung = 0, chuaNG = 0;
                foreach (var s in goc)
                {
                    so.TryGetValue(s.Id, out var t);
                    if (s.IsDeleted)
                    {
                        if (t != null && t.TrangThai != "Ngừng theo dõi") { t.TrangThai = "Ngừng theo dõi"; repo.Update(t); ngung++; }
                        continue;
                    }
                    var ng = (decimal)Math.Max(0, s.NguyenGia ?? 0);
                    var ngay = s.NgaySuDung ?? s.NgayMua;
                    DateOnly? ngayD = ngay.HasValue ? DateOnly.FromDateTime(ngay.Value) : null;
                    var loai = s.IsCongCuDungCu ? "CCDC" : "TSCD";
                    if (t == null)
                    {
                        if (ng <= 0) { chuaNG++; continue; } // chưa có nguyên giá → chưa thể khấu hao, báo lại để bổ sung
                        var soKy = SoKyTuTyLe(s.TyLeKhauHao, s.IsCongCuDungCu);
                        repo.Add(new KT_TSCD
                        {
                            Id = Guid.NewGuid(), Ma = s.MaTaiSan, Ten = string.IsNullOrWhiteSpace(s.TenTaiSan) ? (s.MaTaiSan ?? "Tài sản") : s.TenTaiSan!, Loai = loai,
                            NguyenGia = ng, NgaySuDung = ngayD, SoKyKhauHao = soKy, PhuongPhap = "Đường thẳng", GiaTriDaKH = DaKhauHao(ng, soKy, ngayD),
                            TaiKhoanTS = loai == "CCDC" ? "153" : "211", TaiKhoanKH = loai == "CCDC" ? "242" : "214", TaiKhoanChiPhi = "642",
                            TaiSanGocId = s.Id, Nguon = NGUON_QLTS, TrangThai = "Đang dùng", CheDo = cheDo, NguoiTao = Nguoi, NgayTao = DateTime.Now
                        });
                        them++;
                    }
                    else
                    {
                        var doi = false;
                        void Dat<TV>(TV cu, TV moi, Action<TV> gan) { if (!EqualityComparer<TV>.Default.Equals(cu, moi)) { gan(moi); doi = true; } }
                        Dat(t.Ma, s.MaTaiSan, v => t.Ma = v);
                        if (!string.IsNullOrWhiteSpace(s.TenTaiSan)) Dat(t.Ten, s.TenTaiSan!, v => t.Ten = v);
                        Dat(t.Loai, loai, v => t.Loai = v);
                        if (ng > 0) Dat(t.NguyenGia, ng, v => t.NguyenGia = v);
                        if (ngayD.HasValue) Dat(t.NgaySuDung, ngayD, v => t.NgaySuDung = v);
                        if (t.TrangThai == "Ngừng theo dõi") { t.TrangThai = "Đang dùng"; doi = true; }
                        if (doi) { repo.Update(t); capNhat++; }
                    }
                }
                if (them + capNhat + ngung > 0) _unitOfWork.Commit();
                var tb = $"Đã đồng bộ từ Quản lý tài sản: thêm {them}, cập nhật {capNhat}" + (ngung > 0 ? $", ngừng theo dõi {ngung}" : "")
                    + (chuaNG > 0 ? $". {chuaNG} tài sản chưa có nguyên giá — bổ sung nguyên giá ở Quản lý tài sản rồi đồng bộ lại." : ".");
                res.Data = new { Message = tb, Them = them, CapNhat = capNhat, Ngung = ngung, ChuaNguyenGia = chuaNG };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}

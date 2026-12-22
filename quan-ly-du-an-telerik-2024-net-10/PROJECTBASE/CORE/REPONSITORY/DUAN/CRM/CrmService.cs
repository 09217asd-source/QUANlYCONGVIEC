using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DUAN.CRM
{
    // ===== CRM tối thiểu (30/11/2026) — cơ hội kinh doanh → dự án/hợp đồng =====
    // Kế thừa bảng sẵn có (PROD + DEV, trước chưa có màn hình): KH_COHOI, KH_COHOI_LICHSU, KH_CHAMSOC, SYS_GIAIDOANCOHOI;
    // khách hàng = DM_CHUDAUTU (chủ đầu tư), người phụ trách = TAIKHOAN, thắng → gắn DUAN_QUANLYDUAN (KH_COHOI.DuAnId).
    public class CrmCoHoiRequest
    {
        public Guid Id { get; set; }
        public string? TenCoHoi { get; set; }
        public Guid ChuDauTuId { get; set; }
        public decimal GiaTriDuKien { get; set; }
        public decimal ChiPhiDuKien { get; set; }
        public int GiaiDoanId { get; set; }
        public byte? XacSuat { get; set; }
        public string? NguonKhach { get; set; }
        public string? DoiThu { get; set; }
        public DateTime? NgayDuKienKy { get; set; }
        public Guid? NguoiPhuTrachId { get; set; }
        public string? NoiDung { get; set; }
        public Guid? DuAnId { get; set; }
    }
    public class CrmChuyenRequest { public Guid Id { get; set; } public int GiaiDoanId { get; set; } public string? GhiChu { get; set; } public Guid? DuAnId { get; set; } }
    public class CrmChamSocRequest
    {
        public Guid CoHoiId { get; set; }
        public byte LoaiId { get; set; }
        public DateTime? ThoiGian { get; set; }
        public string? TieuDe { get; set; }
        public string? NoiDung { get; set; }
        public string? KetQua { get; set; }
        public DateTime? NgayHenTiep { get; set; }
    }
    public class CrmIdRequest { public Guid Id { get; set; } }

    public interface ICrmService
    {
        BaseResponse<object> DanhMuc();
        BaseResponse<List<object>> CoHoiList();
        BaseResponse<object> CoHoiChiTiet(Guid id);
        BaseResponse<object> CoHoiSave(CrmCoHoiRequest r);
        BaseResponse<object> CoHoiChuyen(CrmChuyenRequest r);
        BaseResponse<object> CoHoiDelete(Guid id);
        BaseResponse<object> ChamSocSave(CrmChamSocRequest r);
    }

    [RegisterClassAsTransient]
    public class CrmService : ICrmService
    {
        private readonly IUnitOfWork _uow;
        private readonly IHttpContextAccessor _ctx;
        public CrmService(IUnitOfWork uow, IHttpContextAccessor ctx) { _uow = uow; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";
        private TAIKHOAN? Toi() { var u = Nguoi; return _uow.GetRepository<TAIKHOAN>().Find(x => x.UserName == u && !x.IsDeleted); }
        private static string HoTen(TAIKHOAN t) => ((t.HoLot ?? "") + " " + t.Ten).Trim();
        public static readonly Dictionary<byte, string> LOAI_CHAMSOC = new() { [1] = "Gọi điện", [2] = "Gặp mặt", [3] = "Email / tin nhắn", [4] = "Khảo sát / demo", [5] = "Gửi báo giá / hồ sơ", [6] = "Khác" };

        public BaseResponse<object> DanhMuc()
        {
            var res = new BaseResponse<object>();
            try
            {
                res.Data = new
                {
                    GiaiDoan = _uow.GetRepository<SYS_GIAIDOANCOHOI>().GetAll(x => true).OrderBy(x => x.ThuTu).Select(x => new { x.Id, x.TenGoi, x.XacSuat, x.KetQua }).ToList(),
                    ChuDauTu = _uow.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted && x.IsActived).OrderBy(x => x.TenToChuc).Select(x => new { x.Id, Ten = x.TenToChuc, x.MaSoThue }).ToList(),
                    NhanSu = _uow.GetRepository<TAIKHOAN>().GetAll(x => !x.IsDeleted && x.IsActived).ToList().Select(x => new { x.Id, Ten = HoTen(x), x.UserName }).OrderBy(x => x.Ten).ToList(),
                    DuAn = _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted).OrderBy(x => x.TenDuAn).Select(x => new { x.Id, x.MaDuAn, x.TenDuAn }).ToList(),
                    LoaiChamSoc = LOAI_CHAMSOC.Select(k => new { Id = k.Key, Ten = k.Value }).ToList(),
                    ToiId = Toi()?.Id
                };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<List<object>> CoHoiList()
        {
            var res = new BaseResponse<List<object>>();
            try
            {
                var ds = _uow.GetRepository<KH_COHOI>().GetAll(x => !x.IsDeleted).ToList();
                var cdtIds = ds.Select(x => x.ChuDauTuId).Distinct().ToList();
                var cdt = _uow.GetRepository<DM_CHUDAUTU>().GetAll(x => cdtIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
                var nsIds = ds.Select(x => x.NguoiPhuTrachId).Distinct().ToList();
                var ns = _uow.GetRepository<TAIKHOAN>().GetAll(x => nsIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, HoTen);
                var daIds = ds.Where(x => x.DuAnId != null).Select(x => x.DuAnId!.Value).Distinct().ToList();
                var da = daIds.Count == 0 ? new Dictionary<Guid, string>() : _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
                var ids = ds.Select(x => x.Id).ToList();
                var cs = _uow.GetRepository<KH_CHAMSOC>().GetAll(x => !x.IsDeleted && x.CoHoiId != null && ids.Contains(x.CoHoiId!.Value)).ToList()
                    .GroupBy(x => x.CoHoiId!.Value).ToDictionary(g => g.Key, g => new { SoLan = g.Count(), Cuoi = g.Max(x => x.ThoiGian), Hen = g.Where(x => x.NgayHenTiep != null && !x.IsHoanThanh).Select(x => x.NgayHenTiep).Min() });
                res.Data = ds.OrderByDescending(x => x.NgaySua ?? x.NgayTao).Select(x => (object)new
                {
                    x.Id, x.MaCoHoi, x.TenCoHoi, x.ChuDauTuId, TenChuDauTu = cdt.GetValueOrDefault(x.ChuDauTuId), x.GiaTriDuKien, x.ChiPhiDuKien, x.GiaiDoanId,
                    x.XacSuat, x.NguonKhach, x.DoiThu, NgayDuKienKy = x.NgayDuKienKy?.ToString("yyyy-MM-dd"), x.NguoiPhuTrachId, TenPhuTrach = ns.GetValueOrDefault(x.NguoiPhuTrachId),
                    x.NoiDung, x.NgayDong, x.LyDoThua, x.DuAnId, TenDuAn = x.DuAnId.HasValue ? da.GetValueOrDefault(x.DuAnId.Value) : null,
                    SoLanChamSoc = cs.TryGetValue(x.Id, out var c) ? c.SoLan : 0, LanCuoi = c?.Cuoi, HenTiep = c?.Hen, NgayCapNhat = x.NgaySua ?? x.NgayTao
                }).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> CoHoiChiTiet(Guid id)
        {
            var res = new BaseResponse<object>();
            try
            {
                var ls = _uow.GetRepository<KH_COHOI_LICHSU>().GetAll(x => x.CoHoiId == id).OrderByDescending(x => x.NgayTao).ToList();
                var cs = _uow.GetRepository<KH_CHAMSOC>().GetAll(x => !x.IsDeleted && x.CoHoiId == id).OrderByDescending(x => x.ThoiGian).ToList();
                var gd = _uow.GetRepository<SYS_GIAIDOANCOHOI>().GetAll(x => true).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                res.Data = new
                {
                    LichSu = ls.Select(x => new { x.NgayTao, x.NguoiTao, Tu = x.TuGiaiDoanId.HasValue ? gd.GetValueOrDefault(x.TuGiaiDoanId.Value) : null, Den = gd.GetValueOrDefault(x.DenGiaiDoanId), x.GiaTriDuKien, x.GhiChu }),
                    ChamSoc = cs.Select(x => new { x.Id, x.LoaiId, Loai = LOAI_CHAMSOC.GetValueOrDefault(x.LoaiId), x.ThoiGian, x.TieuDe, x.NoiDung, x.KetQua, x.NgayHenTiep, x.NguoiTao })
                };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> CoHoiSave(CrmCoHoiRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                if (string.IsNullOrWhiteSpace(r.TenCoHoi)) throw new Exception("Nhập tên cơ hội.");
                if (r.ChuDauTuId == Guid.Empty) throw new Exception("Chọn khách hàng (chủ đầu tư).");
                if (r.GiaTriDuKien < 0 || r.ChiPhiDuKien < 0) throw new Exception("Giá trị / chi phí không được âm.");
                if (r.XacSuat.HasValue && r.XacSuat > 100) throw new Exception("Xác suất tối đa 100%.");
                var gds = _uow.GetRepository<SYS_GIAIDOANCOHOI>().GetAll(x => true).ToList();
                var repo = _uow.GetRepository<KH_COHOI>();
                var e = r.Id == Guid.Empty ? null : repo.Find(x => x.Id == r.Id && !x.IsDeleted);
                if (r.Id != Guid.Empty && e == null) throw new Exception("Không tìm thấy cơ hội.");
                var toi = Toi();
                bool moi = e == null;
                if (moi)
                {
                    var gd0 = gds.FirstOrDefault(x => x.Id == r.GiaiDoanId)
                        ?? gds.OrderBy(x => x.ThuTu).FirstOrDefault()
                        ?? throw new InvalidOperationException("Chưa có giai đoạn cơ hội. Vui lòng cấu hình danh mục giai đoạn trước khi tạo cơ hội.");
                    var nam = DateTime.Today.Year;
                    var dem = repo.GetAll(x => x.MaCoHoi.StartsWith("CH-" + nam + "-")).Count() + 1;
                    e = new KH_COHOI { Id = Guid.NewGuid(), MaCoHoi = "CH-" + nam + "-" + dem.ToString("000"), GiaiDoanId = gd0.Id, XacSuat = r.XacSuat ?? gd0.XacSuat,
                        NgayTao = DateTime.Now, NguoiTao = Nguoi, IsActived = true, IsDeleted = false };
                }
                e!.TenCoHoi = r.TenCoHoi.Trim(); e.ChuDauTuId = r.ChuDauTuId; e.GiaTriDuKien = Math.Round(r.GiaTriDuKien, 0); e.ChiPhiDuKien = Math.Round(r.ChiPhiDuKien, 0);
                if (!moi && r.XacSuat.HasValue) e.XacSuat = r.XacSuat;
                e.NguonKhach = r.NguonKhach?.Trim(); e.DoiThu = r.DoiThu?.Trim(); e.NoiDung = r.NoiDung;
                e.NgayDuKienKy = r.NgayDuKienKy.HasValue ? DateOnly.FromDateTime(r.NgayDuKienKy.Value) : null;
                e.NguoiPhuTrachId = r.NguoiPhuTrachId ?? (moi ? (toi?.Id ?? throw new Exception("Chọn người phụ trách.")) : e.NguoiPhuTrachId);
                if (r.DuAnId.HasValue) e.DuAnId = r.DuAnId;
                e.NgaySua = DateTime.Now; e.NguoiSua = Nguoi;
                if (moi)
                {
                    repo.Add(e);
                    _uow.GetRepository<KH_COHOI_LICHSU>().Add(new KH_COHOI_LICHSU { Id = Guid.NewGuid(), CoHoiId = e.Id, TuGiaiDoanId = null, DenGiaiDoanId = e.GiaiDoanId, GiaTriDuKien = e.GiaTriDuKien, NgayTao = DateTime.Now, NguoiTao = Nguoi, GhiChu = "Tạo cơ hội" });
                }
                else repo.Update(e);
                _uow.Commit();
                res.Data = new { e.Id, e.MaCoHoi };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // Chuyển giai đoạn (kéo thẻ trên pipeline): ghi lịch sử; Thắng (KetQua=1) / Thua (KetQua=2) → đóng cơ hội
        public BaseResponse<object> CoHoiChuyen(CrmChuyenRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var repo = _uow.GetRepository<KH_COHOI>();
                var e = repo.Find(x => x.Id == r.Id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy cơ hội.");
                var gd = _uow.GetRepository<SYS_GIAIDOANCOHOI>().Find(x => x.Id == r.GiaiDoanId) ?? throw new Exception("Giai đoạn không hợp lệ.");
                if (gd.KetQua == 2 && string.IsNullOrWhiteSpace(r.GhiChu)) throw new Exception("Ghi lý do không thành để rút kinh nghiệm.");
                if (e.GiaiDoanId == gd.Id && r.DuAnId == null) { res.Data = new { e.Id, e.GiaiDoanId }; return res; }
                var tu = e.GiaiDoanId;
                e.GiaiDoanId = gd.Id; e.XacSuat = gd.XacSuat;
                e.NgayDong = gd.KetQua == 0 ? null : DateTime.Now;
                e.LyDoThua = gd.KetQua == 2 ? r.GhiChu!.Trim() : null;
                if (r.DuAnId.HasValue) e.DuAnId = r.DuAnId;
                e.NgaySua = DateTime.Now; e.NguoiSua = Nguoi;
                repo.Update(e);
                if (tu != gd.Id)
                    _uow.GetRepository<KH_COHOI_LICHSU>().Add(new KH_COHOI_LICHSU { Id = Guid.NewGuid(), CoHoiId = e.Id, TuGiaiDoanId = tu, DenGiaiDoanId = gd.Id, GiaTriDuKien = e.GiaTriDuKien, NgayTao = DateTime.Now, NguoiTao = Nguoi, GhiChu = r.GhiChu });
                _uow.Commit();
                res.Data = new { e.Id, e.GiaiDoanId, e.XacSuat };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> CoHoiDelete(Guid id)
        {
            var res = new BaseResponse<object>();
            try
            {
                var repo = _uow.GetRepository<KH_COHOI>();
                var e = repo.Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy cơ hội.");
                e.IsDeleted = true; e.NgayXoa = DateTime.Now; e.NguoiXoa = Nguoi;
                repo.Update(e); _uow.Commit();
                res.Data = id.ToString();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> ChamSocSave(CrmChamSocRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var ch = _uow.GetRepository<KH_COHOI>().Find(x => x.Id == r.CoHoiId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy cơ hội.");
                if (!LOAI_CHAMSOC.ContainsKey(r.LoaiId)) throw new Exception("Chọn hình thức chăm sóc.");
                var toi = Toi() ?? throw new Exception("Không xác định được người dùng.");
                // Lần chăm sóc mới hoàn thành các lịch hẹn trước của cơ hội
                var rcs = _uow.GetRepository<KH_CHAMSOC>();
                foreach (var cu in rcs.GetAll(x => !x.IsDeleted && x.CoHoiId == ch.Id && !x.IsHoanThanh && x.NgayHenTiep != null).ToList()) { cu.IsHoanThanh = true; rcs.Update(cu); }
                var e = new KH_CHAMSOC
                {
                    Id = Guid.NewGuid(), ChuDauTuId = ch.ChuDauTuId, CoHoiId = ch.Id, DuAnId = ch.DuAnId, LoaiId = r.LoaiId, ThoiGian = r.ThoiGian ?? DateTime.Now,
                    TieuDe = string.IsNullOrWhiteSpace(r.TieuDe) ? LOAI_CHAMSOC[r.LoaiId] : r.TieuDe.Trim(), NoiDung = r.NoiDung, KetQua = r.KetQua, NgayHenTiep = r.NgayHenTiep,
                    NguoiPhuTrachId = toi.Id, IsHoanThanh = r.NgayHenTiep == null, NgayTao = DateTime.Now, NguoiTao = Nguoi, IsActived = true, IsDeleted = false
                };
                rcs.Add(e);
                ch.NgaySua = DateTime.Now; ch.NguoiSua = Nguoi; _uow.GetRepository<KH_COHOI>().Update(ch);
                _uow.Commit();
                res.Data = new { e.Id };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}

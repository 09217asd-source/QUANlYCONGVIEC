using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.DMDON;

namespace REPONSITORY.DANHMUC.DMDON
{
    // 07/12/2026 — màn sửa tại chỗ cho danh mục Dân tộc (DM_DANTOC) / Tôn giáo (DM_TONGIAO) / Quốc tịch (DM_QUOCTICH)
    //   + Mối quan hệ gia đình (SYS_MOIQUANHE — bảng chỉ có Id/tên, không xoá mềm: xoá hẳn khi chưa có quan hệ gia đình nào dùng, kể cả dòng đã xoá)
    //   + Nơi làm việc chỉnh lý (DM_NOILAMVIECCHINHLY — đếm dùng ở NSCL nơi làm việc, chấm công lao động, bảng lương CL, lịch sử tài sản).
    //   + Đơn vị tính (DM_DONVITINH — đếm tài sản chưa xoá dùng DonViTinhId; nơi khác lưu đơn vị dạng chữ nên không ảnh hưởng).
    //   + Loại dự án (DM_LOAIDUAN — đã có trên menu nhưng thiếu màn; đếm dự án + cơ hội kinh doanh chưa xoá; quyền theo phân hệ Dự án).
    // Toàn vẹn: trùng tên chặn; xoá = xoá mềm (IsDeleted + người/ngày xoá) và PHỤC HỒI được; mục đang gắn hồ sơ nhân sự (THONGTINNHANSU chưa xoá) không cho xoá.
    // Quyền kiểm ở BE controller (dantoc / tongiao / quoctich — PHANQUYEN chép theo Thông tin nhân sự).
    public interface IDMDONService
    {
        BaseResponse<object> DanhSach(string loai, DMDonRequest r);
        BaseResponse<object> Luu(string loai, DMDonRequest r);
        BaseResponse<object> Xoa(string loai, DMDonRequest r, bool phucHoi);
    }

    [RegisterClassAsTransient]
    public class DMDONService : IDMDONService
    {
        private readonly IUnitOfWork _uow;
        private readonly IHttpContextAccessor _http;
        public DMDONService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor) { _uow = unitOfWork; _http = contextAccessor; }

        private string Nguoi => _http.HttpContext?.User?.Identity?.Name ?? "system";
        private static string Gon(string? s) => (s ?? "").Trim();
        private static BaseResponse<object> Loi(string m) => new BaseResponse<object> { Error = true, Message = m };
        private static BaseResponse<object> Ok(object d) => new BaseResponse<object> { Data = d };

        // số hồ sơ nhân sự (chưa xoá) đang dùng từng mục
        private Dictionary<string, int> DemNguoi(string loai)
        {
            var ns = _uow.GetRepository<THONGTINNHANSU>().GetAll(x => !x.IsDeleted);
            return loai switch
            {
                "dantoc" => ns.Where(x => x.DanTocId != null).GroupBy(x => x.DanTocId).Select(g => new { K = g.Key, N = g.Count() }).ToList().ToDictionary(x => x.K.ToString()!.ToLowerInvariant(), x => x.N),
                "tongiao" => ns.Where(x => x.TonGiaoId != null).GroupBy(x => x.TonGiaoId).Select(g => new { K = g.Key, N = g.Count() }).ToList().ToDictionary(x => x.K.ToString()!.ToLowerInvariant(), x => x.N),
                "moiquanhe" => _uow.GetRepository<NHANSU_QUANHEGIADINH>().GetAll(x => x.MoiQuanHeId != null).GroupBy(x => x.MoiQuanHeId).Select(g => new { K = g.Key, N = g.Count() }).ToList().ToDictionary(x => x.K.ToString()!, x => x.N),
                "noilamviecchinhly" => DemNoiLamViec(),
                "donvitinh" => _uow.GetRepository<THONGTINTAISAN>().GetAll(x => !x.IsDeleted && x.DonViTinhId != null).GroupBy(x => x.DonViTinhId).Select(g => new { K = g.Key, N = g.Count() }).ToList().ToDictionary(x => x.K!.Value.ToString().ToLowerInvariant(), x => x.N),
                "loaiduan" => _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && x.LoaiDuAnId != null).GroupBy(x => x.LoaiDuAnId).Select(g => new { K = g.Key, N = g.Count() }).ToList()
                    .Concat(_uow.GetRepository<KH_COHOI>().GetAll(x => !x.IsDeleted && x.LoaiDuAnId != null).GroupBy(x => x.LoaiDuAnId).Select(g => new { K = g.Key, N = g.Count() }).ToList())
                    .GroupBy(x => x.K!.Value.ToString().ToLowerInvariant()).ToDictionary(g => g.Key, g => g.Sum(x => x.N)),
                _ => ns.Where(x => x.QuocTichId != null).GroupBy(x => x.QuocTichId).Select(g => new { K = g.Key, N = g.Count() }).ToList().ToDictionary(x => x.K.ToString()!, x => x.N),
            };
        }

        // Nơi làm việc chỉnh lý: số lượt đang dùng (NSCL nơi làm việc + chấm công lao động chưa xoá; bảng lương CL + lịch sử tài sản giữ lịch sử nên tính hết)
        private Dictionary<string, int> DemNoiLamViec()
        {
            var kq = new Dictionary<string, int>();
            void Cong(IEnumerable<(Guid? K, int N)> ds) { foreach (var (k, n) in ds) { if (k == null) continue; var s = k.Value.ToString().ToLowerInvariant(); kq[s] = (kq.TryGetValue(s, out var c) ? c : 0) + n; } }
            Cong(_uow.GetRepository<NHANSUCHINHLY_NOILAMVIEC>().GetAll(x => !x.IsDeleted && x.NoiLamViecId != null).GroupBy(x => x.NoiLamViecId).Select(g => new { K = g.Key, N = g.Count() }).ToList().Select(x => (x.K, x.N)));
            Cong(_uow.GetRepository<CHAMCONGNHANSUCHINHLY>().GetAll(x => !x.IsDeleted && x.NoiLamViecId != null).GroupBy(x => x.NoiLamViecId).Select(g => new { K = g.Key, N = g.Count() }).ToList().Select(x => (x.K, x.N)));
            Cong(_uow.GetRepository<BANGLUONGCHINHLY>().GetAll(x => x.NoiLamViecId != null).GroupBy(x => x.NoiLamViecId).Select(g => new { K = g.Key, N = g.Count() }).ToList().Select(x => (x.K, x.N)));
            Cong(_uow.GetRepository<THONGTINTAISAN_LICHSUSUDUNG>().GetAll(x => x.NoiLamViecId != null).GroupBy(x => x.NoiLamViecId).Select(g => new { K = g.Key, N = g.Count() }).ToList().Select(x => (x.K, x.N)));
            return kq;
        }

        public BaseResponse<object> DanhSach(string loai, DMDonRequest r)
        {
            var dem = DemNguoi(loai);
            int N(string k) => dem.TryGetValue(k, out var n) ? n : 0;
            switch (loai)
            {
                case "dantoc":
                    return Ok(_uow.GetRepository<DM_DANTOC>().GetAll(x => x.IsDeleted == r.DaXoa).ToList()
                        .OrderBy(x => x.ThuTuUuTien ?? int.MaxValue).ThenBy(x => x.TenGoi)
                        .Select(x => new { Id = x.Id.ToString(), x.TenGoi, x.MoTa, x.GhiChu, ThuTu = x.ThuTuUuTien, SoNguoi = N(x.Id.ToString().ToLowerInvariant()), Sua = x.NguoiSua ?? x.NguoiTao, NgaySua = x.NgaySua ?? x.NgayTao, x.NguoiXoa, x.NgayXoa }).ToList());
                case "tongiao":
                    return Ok(_uow.GetRepository<DM_TONGIAO>().GetAll(x => x.IsDeleted == r.DaXoa).ToList()
                        .OrderBy(x => x.ThuTuUuTien ?? int.MaxValue).ThenBy(x => x.TenGoi)
                        .Select(x => new { Id = x.Id.ToString(), x.TenGoi, x.MoTa, x.GhiChu, ThuTu = x.ThuTuUuTien, SoNguoi = N(x.Id.ToString().ToLowerInvariant()), Sua = x.NguoiSua ?? x.NguoiTao, NgaySua = x.NgaySua ?? x.NgayTao, x.NguoiXoa, x.NgayXoa }).ToList());
                case "quoctich":
                    return Ok(_uow.GetRepository<DM_QUOCTICH>().GetAll(x => x.IsDeleted == r.DaXoa).ToList()
                        .OrderByDescending(x => x.IsDefault == true).ThenBy(x => x.IntOrder ?? int.MaxValue).ThenBy(x => x.TenNuoc_TiengViet)
                        .Select(x => new { Id = x.Id.ToString(), TenTiengViet = Gon(x.TenNuoc_TiengViet), x.TenGoi, TenTiengAnh = x.TenNuoc_TiengAnh, x.KhuVuc, x.GhiChu, ThuTu = x.IntOrder, DangDung = x.IsActived, MacDinh = x.IsDefault == true, SoNguoi = N(x.Id.ToString()), Sua = x.NguoiSua ?? x.NguoiTao, NgaySua = x.NgaySua ?? x.NgayTao, x.NguoiXoa, x.NgayXoa }).ToList());
                case "moiquanhe":
                    if (r.DaXoa) return Ok(new List<object>());   // bảng không có xoá mềm
                    return Ok(_uow.GetRepository<SYS_MOIQUANHE>().GetAll().ToList().OrderBy(x => x.Id)
                        .Select(x => new { Id = x.Id.ToString(), TenGoi = Gon(x.MoiQuanHe), SoNguoi = N(x.Id.ToString()) }).ToList());
                case "donvitinh":
                    return Ok(_uow.GetRepository<DM_DONVITINH>().GetAll(x => x.IsDeleted == r.DaXoa).ToList()
                        .OrderByDescending(x => x.IsActived).ThenBy(x => x.TenGoi)
                        .Select(x => new { Id = x.Id.ToString(), x.Ma, x.TenGoi, x.MoTa, DangDung = x.IsActived, SoNguoi = N(x.Id.ToString().ToLowerInvariant()), Sua = x.NguoiSua ?? x.NguoiTao, NgaySua = x.NgaySua ?? x.NgayTao, x.NguoiXoa, x.NgayXoa }).ToList());
                case "loaiduan":
                    return Ok(_uow.GetRepository<DM_LOAIDUAN>().GetAll(x => x.IsDeleted == r.DaXoa).ToList()
                        .OrderByDescending(x => x.IsActived).ThenBy(x => x.TenGoi)
                        .Select(x => new { Id = x.Id.ToString(), x.Ma, x.TenGoi, DangDung = x.IsActived, SoNguoi = N(x.Id.ToString().ToLowerInvariant()), Sua = x.NguoiSua ?? x.NguoiTao, NgaySua = x.NgaySua ?? x.NgayTao, x.NguoiXoa, x.NgayXoa }).ToList());
                case "noilamviecchinhly":
                    return Ok(_uow.GetRepository<DM_NOILAMVIECCHINHLY>().GetAll(x => x.IsDeleted == r.DaXoa).ToList()
                        .OrderBy(x => x.Sort ?? int.MaxValue).ThenBy(x => x.TenGoi)
                        .Select(x => new { Id = x.Id.ToString(), x.Ma, x.TenGoi, x.DiaChi, x.MoTa, x.GhiChu, ThuTu = x.Sort, SoNguoi = N(x.Id.ToString().ToLowerInvariant()), Sua = x.NguoiSua ?? x.NguoiTao, NgaySua = x.NgaySua ?? x.NgayTao, x.NguoiXoa, x.NgayXoa }).ToList());
            }
            return Loi("Danh mục không hợp lệ.");
        }

        public BaseResponse<object> Luu(string loai, DMDonRequest r)
        {
            var ten = Gon(loai == "quoctich" ? r.TenTiengViet : r.TenGoi);
            if (ten.Length == 0) return Loi(loai == "quoctich" ? "Chưa nhập tên nước." : "Chưa nhập tên.");
            if (ten.Length > 250) return Loi("Tên quá dài (tối đa 250 ký tự).");
            var nay = DateTime.Now;
            switch (loai)
            {
                case "dantoc":
                {
                    var repo = _uow.GetRepository<DM_DANTOC>();
                    Guid.TryParse(r.Id, out var id);
                    if (repo.GetAll(x => !x.IsDeleted && x.TenGoi == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    var e = id == Guid.Empty ? null : repo.Find(x => x.Id == id);
                    if (e == null) { e = new DM_DANTOC { Id = Guid.NewGuid(), NgayTao = nay, NguoiTao = Nguoi }; repo.Add(e); }
                    else if (e.IsDeleted) return Loi("Mục đã xoá — phục hồi trước khi sửa.");
                    else { e.NgaySua = nay; e.NguoiSua = Nguoi; repo.Update(e); }
                    e.TenGoi = ten; e.MoTa = Gon(r.MoTa).NullNeuRong(); e.GhiChu = Gon(r.GhiChu).NullNeuRong(); e.ThuTuUuTien = r.ThuTu;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
                case "tongiao":
                {
                    var repo = _uow.GetRepository<DM_TONGIAO>();
                    Guid.TryParse(r.Id, out var id);
                    if (repo.GetAll(x => !x.IsDeleted && x.TenGoi == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    var e = id == Guid.Empty ? null : repo.Find(x => x.Id == id);
                    if (e == null) { e = new DM_TONGIAO { Id = Guid.NewGuid(), NgayTao = nay, NguoiTao = Nguoi }; repo.Add(e); }
                    else if (e.IsDeleted) return Loi("Mục đã xoá — phục hồi trước khi sửa.");
                    else { e.NgaySua = nay; e.NguoiSua = Nguoi; repo.Update(e); }
                    e.TenGoi = ten; e.MoTa = Gon(r.MoTa).NullNeuRong(); e.GhiChu = Gon(r.GhiChu).NullNeuRong(); e.ThuTuUuTien = r.ThuTu;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
                case "quoctich":
                {
                    var repo = _uow.GetRepository<DM_QUOCTICH>();
                    int.TryParse(r.Id, out var id);
                    var tenQt = Gon(r.TenGoi); if (tenQt.Length == 0) tenQt = ten;
                    if (repo.GetAll(x => !x.IsDeleted && x.TenNuoc_TiengViet.Trim() == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    var e = id == 0 ? null : repo.Find(x => x.Id == id);
                    if (e == null)
                    {
                        // Id không tự tăng: lấy số kế tiếp (kể cả dòng đã xoá mềm)
                        var moi = (repo.GetAll().Select(x => (int?)x.Id).Max() ?? 0) + 1;
                        e = new DM_QUOCTICH { Id = moi, NgayTao = nay, NguoiTao = Nguoi, IsActived = true }; repo.Add(e);
                    }
                    else if (e.IsDeleted) return Loi("Mục đã xoá — phục hồi trước khi sửa.");
                    else { e.NgaySua = nay; e.NguoiSua = Nguoi; repo.Update(e); }
                    e.TenNuoc_TiengViet = ten; e.TenGoi = tenQt; e.TenNuoc_TiengAnh = Gon(r.TenTiengAnh).Length > 0 ? Gon(r.TenTiengAnh) : tenQt;
                    e.KhuVuc = Gon(r.KhuVuc); e.GhiChu = Gon(r.GhiChu).NullNeuRong(); e.IntOrder = r.ThuTu;
                    if (r.DangDung.HasValue) e.IsActived = r.DangDung.Value;
                    if (r.MacDinh == true)
                    {
                        foreach (var k in repo.GetAll(x => x.IsDefault == true && x.Id != e.Id).ToList()) { k.IsDefault = false; k.NgaySua = nay; k.NguoiSua = Nguoi; repo.Update(k); }
                        e.IsDefault = true; e.IsActived = true;
                    }
                    else if (r.MacDinh == false) e.IsDefault = false;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
                case "moiquanhe":
                {
                    var repo = _uow.GetRepository<SYS_MOIQUANHE>();
                    int.TryParse(r.Id, out var id);
                    if (repo.GetAll(x => x.MoiQuanHe != null && x.MoiQuanHe.Trim() == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    var e = id == 0 ? null : repo.Find(x => x.Id == id);
                    if (e == null)
                    {
                        if (id != 0) return Loi("Mục không còn — tải lại trang.");
                        var moi = (repo.GetAll().Select(x => (int?)x.Id).Max() ?? 0) + 1;   // Id không tự tăng
                        e = new SYS_MOIQUANHE { Id = moi }; repo.Add(e);
                    }
                    else repo.Update(e);
                    e.MoiQuanHe = ten;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
                case "donvitinh":
                {
                    var repo = _uow.GetRepository<DM_DONVITINH>();
                    Guid.TryParse(r.Id, out var id);
                    var ma = Gon(r.Ma); if (ma.Length == 0) ma = ten;   // Ma NOT NULL: chưa nhập thì lấy theo tên
                    if (repo.GetAll(x => !x.IsDeleted && x.TenGoi == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    if (repo.GetAll(x => !x.IsDeleted && x.Ma == ma && x.Id != id).Any()) return Loi($"Mã «{ma}» đã dùng cho đơn vị khác.");
                    var e = id == Guid.Empty ? null : repo.Find(x => x.Id == id);
                    if (e == null) { e = new DM_DONVITINH { Id = Guid.NewGuid(), NgayTao = nay, NguoiTao = Nguoi, IsActived = true }; repo.Add(e); }
                    else if (e.IsDeleted) return Loi("Mục đã xoá — phục hồi trước khi sửa.");
                    else { e.NgaySua = nay; e.NguoiSua = Nguoi; repo.Update(e); }
                    e.Ma = ma; e.TenGoi = ten; e.MoTa = Gon(r.MoTa).NullNeuRong();
                    if (r.DangDung.HasValue) e.IsActived = r.DangDung.Value;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
                case "loaiduan":
                {
                    var repo = _uow.GetRepository<DM_LOAIDUAN>();
                    Guid.TryParse(r.Id, out var id);
                    var ma = Gon(r.Ma);
                    if (repo.GetAll(x => !x.IsDeleted && x.TenGoi == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    if (ma.Length > 0 && repo.GetAll(x => !x.IsDeleted && x.Ma == ma && x.Id != id).Any()) return Loi($"Mã «{ma}» đã dùng cho loại dự án khác.");
                    var e = id == Guid.Empty ? null : repo.Find(x => x.Id == id);
                    if (e == null) { e = new DM_LOAIDUAN { Id = Guid.NewGuid(), NgayTao = nay, NguoiTao = Nguoi, IsActived = true }; repo.Add(e); }
                    else if (e.IsDeleted) return Loi("Mục đã xoá — phục hồi trước khi sửa.");
                    else { e.NgaySua = nay; e.NguoiSua = Nguoi; repo.Update(e); }
                    e.Ma = ma.NullNeuRong(); e.TenGoi = ten;
                    if (r.DangDung.HasValue) e.IsActived = r.DangDung.Value;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
                case "noilamviecchinhly":
                {
                    var repo = _uow.GetRepository<DM_NOILAMVIECCHINHLY>();
                    Guid.TryParse(r.Id, out var id);
                    var ma = Gon(r.Ma);
                    if (repo.GetAll(x => !x.IsDeleted && x.TenGoi == ten && x.Id != id).Any()) return Loi($"«{ten}» đã có trong danh mục.");
                    if (ma.Length > 0 && repo.GetAll(x => !x.IsDeleted && x.Ma == ma && x.Id != id).Any()) return Loi($"Mã «{ma}» đã dùng cho nơi làm việc khác.");
                    var e = id == Guid.Empty ? null : repo.Find(x => x.Id == id);
                    if (e == null) { e = new DM_NOILAMVIECCHINHLY { Id = Guid.NewGuid(), NgayTao = nay, NguoiTao = Nguoi }; repo.Add(e); }
                    else if (e.IsDeleted) return Loi("Mục đã xoá — phục hồi trước khi sửa.");
                    else { e.NgaySua = nay; e.NguoiSua = Nguoi; repo.Update(e); }
                    e.Ma = ma.NullNeuRong(); e.TenGoi = ten; e.DiaChi = Gon(r.DiaChi).NullNeuRong(); e.MoTa = Gon(r.MoTa).NullNeuRong(); e.GhiChu = Gon(r.GhiChu).NullNeuRong(); e.Sort = r.ThuTu;
                    _uow.Commit(); return Ok(new { Id = e.Id.ToString() });
                }
            }
            return Loi("Danh mục không hợp lệ.");
        }

        public BaseResponse<object> Xoa(string loai, DMDonRequest r, bool phucHoi)
        {
            var ids = (r.Ids ?? new List<string>()).Select(x => (x ?? "").Trim().ToLowerInvariant()).Where(x => x.Length > 0).Distinct().ToList();
            if (ids.Count == 0) return Loi("Chưa chọn mục.");
            if (!phucHoi)
            {
                var dem = DemNguoi(loai);
                var dangDung = ids.Where(k => dem.TryGetValue(k, out var n) && n > 0).ToList();
                if (dangDung.Count > 0) return Loi(loai == "donvitinh"
                    ? $"Không xoá được {dangDung.Count} đơn vị đang dùng cho tài sản ({string.Join(", ", dangDung.Select(k => dem[k]))} tài sản). Tắt «Đang dùng» hoặc sửa tên thay vì xoá."
                    : loai == "loaiduan"
                    ? $"Không xoá được {dangDung.Count} loại đang gắn với dự án / cơ hội kinh doanh ({string.Join(", ", dangDung.Select(k => dem[k]))} mục). Tắt «Đang dùng» hoặc sửa tên thay vì xoá."
                    : loai == "noilamviecchinhly"
                    ? $"Không xoá được {dangDung.Count} mục đang dùng ở nhân sự / chấm công / bảng lương chỉnh lý ({string.Join(", ", dangDung.Select(k => dem[k]))} lượt). Sửa tên thay vì xoá."
                    : $"Không xoá được {dangDung.Count} mục đang gắn với hồ sơ nhân sự ({string.Join(", ", dangDung.Select(k => dem[k]))} {(loai == "moiquanhe" ? "quan hệ gia đình" : "người")}). Đổi ở hồ sơ trước, hoặc sửa tên thay vì xoá.");
            }
            var nay = DateTime.Now; int so = 0;
            void Dat(dynamic e) { e.IsDeleted = !phucHoi; e.NgayXoa = phucHoi ? (DateTime?)null : nay; e.NguoiXoa = phucHoi ? null : Nguoi; e.NgaySua = nay; e.NguoiSua = Nguoi; so++; }
            switch (loai)
            {
                case "dantoc":
                {
                    var g = ids.Select(x => Guid.TryParse(x, out var v) ? v : Guid.Empty).ToList(); var repo = _uow.GetRepository<DM_DANTOC>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id) && x.IsDeleted == phucHoi).ToList()) { Dat(e); repo.Update(e); }
                    break;
                }
                case "tongiao":
                {
                    var g = ids.Select(x => Guid.TryParse(x, out var v) ? v : Guid.Empty).ToList(); var repo = _uow.GetRepository<DM_TONGIAO>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id) && x.IsDeleted == phucHoi).ToList()) { Dat(e); repo.Update(e); }
                    break;
                }
                case "quoctich":
                {
                    var g = ids.Select(x => int.TryParse(x, out var v) ? v : 0).ToList(); var repo = _uow.GetRepository<DM_QUOCTICH>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id) && x.IsDeleted == phucHoi).ToList()) { Dat(e); if (!phucHoi) e.IsDefault = false; repo.Update(e); }
                    break;
                }
                case "moiquanhe":
                {
                    if (phucHoi) return Loi("Mối quan hệ không có xoá mềm nên không phục hồi được.");
                    var g = ids.Select(x => int.TryParse(x, out var v) ? v : 0).ToList(); var repo = _uow.GetRepository<SYS_MOIQUANHE>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id)).ToList()) { repo.Delete(e); so++; }   // đã chặn mục đang dùng ở trên
                    break;
                }
                case "donvitinh":
                {
                    var g = ids.Select(x => Guid.TryParse(x, out var v) ? v : Guid.Empty).ToList(); var repo = _uow.GetRepository<DM_DONVITINH>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id) && x.IsDeleted == phucHoi).ToList()) { Dat(e); repo.Update(e); }
                    break;
                }
                case "loaiduan":
                {
                    var g = ids.Select(x => Guid.TryParse(x, out var v) ? v : Guid.Empty).ToList(); var repo = _uow.GetRepository<DM_LOAIDUAN>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id) && x.IsDeleted == phucHoi).ToList()) { Dat(e); repo.Update(e); }
                    break;
                }
                case "noilamviecchinhly":
                {
                    var g = ids.Select(x => Guid.TryParse(x, out var v) ? v : Guid.Empty).ToList(); var repo = _uow.GetRepository<DM_NOILAMVIECCHINHLY>();
                    foreach (var e in repo.GetAll(x => g.Contains(x.Id) && x.IsDeleted == phucHoi).ToList()) { Dat(e); repo.Update(e); }
                    break;
                }
                default: return Loi("Danh mục không hợp lệ.");
            }
            _uow.Commit();
            return Ok(new { So = so });
        }
    }

    internal static class DMDonChuoi
    {
        public static string? NullNeuRong(this string s) => string.IsNullOrEmpty(s) ? null : s;
    }
}

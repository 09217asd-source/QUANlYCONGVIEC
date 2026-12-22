using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENCRYPT;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;

namespace REPONSITORY.KETOAN
{
    // ===== TIỆN ÍCH CHUNG PHÂN HỆ KẾ TOÁN (30/11/2026) — như phần mềm kế toán chuyên nghiệp =====
    // 1) Đính kèm chứng từ gốc cho mọi đối tượng kế toán (bảng KT_DINHKEM, RefType/RefId; nội dung tệp base64 ↔ varbinary).
    // 2) Thêm / sửa / xóa tài khoản chi tiết trong hệ thống tài khoản (KT_TAIKHOAN).
    // 3) Nhập Excel theo mẫu cho Tài khoản, Bút toán, Hóa đơn, TSCĐ/CCDC — ghi qua ĐÚNG hàm lưu sẵn có (giữ toàn bộ kiểm tra nghiệp vụ),
    //    trả về số dòng thành công + danh sách lỗi theo dòng; dòng trùng (số chứng từ / mã tài sản đã có) bỏ qua, không ghi đè.
    public class KtTienIchRequest
    {
        public string? RefType { get; set; }
        public Guid? RefId { get; set; }
        public Guid? Id { get; set; }
        public List<Guid>? Ids { get; set; }
        public string? TenFile { get; set; }
        public string? LoaiFile { get; set; }
        public string? NoiDungBase64 { get; set; }
        public string? GhiChu { get; set; }
        public string? Loai { get; set; }
        public string? CheDo { get; set; }
        // Tài khoản
        public string? SoHieu { get; set; }
        public string? Ten { get; set; }
        public string? SoHieuCha { get; set; }
        public string? LoaiTK { get; set; }
        public string? TinhChat { get; set; }
    }

    public interface IKeToanTienIchService
    {
        BaseResponse<object> DinhKemDanhSach(KtTienIchRequest r);
        BaseResponse<object> DinhKemDem(KtTienIchRequest r);
        BaseResponse<object> DinhKemLuu(KtTienIchRequest r);
        BaseResponse<object> DinhKemTai(KtTienIchRequest r);
        BaseResponse<object> DinhKemXoa(KtTienIchRequest r);
        BaseResponse<object> DinhKemDaXoa(KtTienIchRequest r);
        BaseResponse<object> DinhKemPhucHoi(KtTienIchRequest r);
        BaseResponse<object> TaiKhoanLuu(KtTienIchRequest r);
        BaseResponse<object> TaiKhoanXoa(KtTienIchRequest r);
        BaseResponse<object> NhapExcel(KtTienIchRequest r);
        BaseResponse<object> DocTep(KtTienIchRequest r);
    }

    [RegisterClassAsTransient]
    public class KeToanTienIchService : IKeToanTienIchService
    {
        private static readonly HashSet<string> REF = new(StringComparer.OrdinalIgnoreCase) { "BUTTOAN", "HOADON", "TSCD", "TAIKHOAN", "SAOKE", "NHOMDT", "MAULUONG", "DONVI", "HSQT", "QTBL", "BCTD", "KBT", "HDDA", "BMKEM", "DXMH", "CCCV", "HDLD", "PLHD", "KTKL", "QDDT", "LCTGM", "LCTBB", "TUTH", "KHNL" };   // [16/12] TUTH: hoá đơn / biên lai một lần thu hồi tạm ứng (RefId = TC_TAMUNG_THUHOI.Id; chỉ qua api/quanlytamung/thuhoi-tep)   // [07/12] LCTGM: giấy mời / tài liệu, LCTBB: biên bản họp của LỊCH CÔNG TÁC (RefId = DANGKYLICHCONGTAC_THANHPHAN.Id; cầu nối /DangKyLichCongTac_ThanhPhan/LctDinhKem quyền Lịch công tác)
        //   // [06/12] QDDT: quyết định đào tạo bồi dưỡng (RefId = NV_QUYETDINHDAOTAOBOIDUONG.Id; cầu nối /QuyetDinhDaoTaoBoiDuong/QddtDinhKem). KTKL: quyết định khen thưởng / kỷ luật (RefId = NHANSU_QUANLYKHENTHUONGKYLUAT.Id; cầu nối /KhenThuongKyLuat/KtklDinhKem quyền Khen thưởng kỷ luật). HDLD: bản scan hợp đồng lao động (RefId = NHANSU_QUANLYHOPDONG.Id); PLHD: phụ lục HĐ lao động (RefId = Id phụ lục; cầu nối /ThongTinNhanSu/HdldDinhKem kiểm quyền Thông tin nhân sự)
          // [05/12] CCCV: chứng từ minh chứng dòng chấm công (mua sắm / thuê mướn / sản lượng; cầu nối /ChamCongNhanSuDuAn/CcDinhKem kiểm quyền chấm công)   // [05/12] DXMH: tệp kèm / bản scan Đề xuất mua hàng (sb-dxmh-ocr.js + nút Đính kèm; cùng quyền phân hệ Kế toán qua /KeToan/KtTienIch) — trước thiếu nên lưu tệp kèm bị từ chối   // [05/12] BMKEM: tệp kèm giấy tờ Hồ sơ mẫu (cầu nối /TheoDoiDuAn/BmDinhKem kiểm quyền hồ sơ mẫu)   // [04/12] HDDA: hồ sơ hợp đồng dự án (cầu nối /QuanLyDuAn/HdDinhKem kiểm quyền Dự án)   // [04/12 Drive] BCTD: báo cáo tiến độ tuần · KBT: kịch bản test (cầu nối /TienDoDuAn/BctdDinhKem, /KeHoach/KbtDinhKem)   // [04/12] QTBL: quyết định / hợp đồng của dòng Quá trình thâm niên (mẫu 18; cầu nối /Payroll/QtDinhKem kiểm quyền Lương)   // [03/12] DONVI: GPKD · điều lệ (Khai báo tổ chức); HSQT: văn bản phiếu giao nhận hồ sơ quyết toán   // [02/12] MAULUONG: file mẫu import lương — mỗi lần tải lên = 1 phiên bản (mới nhất = hiện hành)
        private const long TOI_DA = 20L * 1024 * 1024;

        private readonly IUnitOfWork _uow; private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        private readonly IKeToanSoSachService _ss; private readonly IHoaDonService _hd; private readonly IKeToanTscdService _tscd;
        public KeToanTienIchService(IUnitOfWork uow, IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config,
            IKeToanSoSachService ss, IHoaDonService hd, IKeToanTscdService tscd)
        { _uow = uow; _ctx = ctx; _enc = enc; _config = config; _ss = ss; _hd = hd; _tscd = tscd; }

        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static string CD(string? cd) => string.Equals(cd?.Trim(), "TT133", StringComparison.OrdinalIgnoreCase) ? "TT133" : "TT200";

        #region SQL trực tiếp cho KT_DINHKEM (varbinary — không qua EF để không nạp nội dung tệp khi liệt kê)
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader();
            var l = new List<Dictionary<string, object?>>();
            while (rd.Read())
            {
                var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
                for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                l.Add(d);
            }
            return l;
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p)
            {
                if (g is byte[] b) cmd.Parameters.Add(t, SqlDbType.VarBinary, -1).Value = b;
                else cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            }
            return cmd.ExecuteNonQuery();
        }
        private static string LoaiRef(string? t)
        {
            var x = (t ?? "").Trim().ToUpperInvariant();
            if (!REF.Contains(x)) throw new Exception("Loại chứng từ đính kèm không hợp lệ.");
            return x;
        }
        #endregion

        // ===================== ĐÍNH KÈM =====================
        public BaseResponse<object> DinhKemDanhSach(KtTienIchRequest r)
        {
            try
            {
                if (r.RefId == null) return Loi("Thiếu chứng từ.");
                var rows = Doc(@"SELECT Id, TenFile, LoaiFile, KichThuoc, GhiChu, NgayTao, NguoiTao FROM dbo.KT_DINHKEM
                                 WHERE RefType = @t AND RefId = @id AND IsDeleted = 0 ORDER BY NgayTao DESC",
                               ("@t", LoaiRef(r.RefType)), ("@id", r.RefId));
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Số tệp theo từng chứng từ (để hiện huy hiệu 📎 n trên lưới)
        public BaseResponse<object> DinhKemDem(KtTienIchRequest r)
        {
            try
            {
                var ids = (r.Ids ?? new List<Guid>()).Distinct().Take(2000).ToList();
                if (ids.Count == 0) return Ok(new Dictionary<string, int>());
                var t = LoaiRef(r.RefType);
                var kq = new Dictionary<string, int>();
                foreach (var lo in ids.Chunk(500))
                {
                    var ts = lo.Select((g, i) => ("@i" + i, (object?)g)).ToList();
                    ts.Add(("@t", t));
                    var sql = "SELECT RefId, COUNT(*) SoTep FROM dbo.KT_DINHKEM WHERE RefType = @t AND IsDeleted = 0 AND RefId IN (" +
                              string.Join(",", lo.Select((_, i) => "@i" + i)) + ") GROUP BY RefId";
                    foreach (var row in Doc(sql, ts.ToArray())) kq[row["RefId"]!.ToString()!.ToLowerInvariant()] = Convert.ToInt32(row["SoTep"]);
                }
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DinhKemLuu(KtTienIchRequest r)
        {
            try
            {
                if (r.RefId == null || r.RefId == Guid.Empty) return Loi("Hãy lưu chứng từ trước khi đính kèm tệp.");
                var t = LoaiRef(r.RefType);
                if (string.IsNullOrWhiteSpace(r.NoiDungBase64)) return Loi("Nội dung tệp rỗng.");
                var b64 = r.NoiDungBase64; var phay = b64.IndexOf(','); if (b64.StartsWith("data:", StringComparison.OrdinalIgnoreCase) && phay > 0) b64 = b64[(phay + 1)..];
                byte[] data;
                try { data = Convert.FromBase64String(b64); } catch { return Loi("Nội dung tệp không hợp lệ."); }
                if (data.Length == 0) return Loi("Tệp rỗng.");
                if (data.Length > TOI_DA) return Loi("Tệp vượt quá 20MB.");
                var ten = Path.GetFileName((r.TenFile ?? "").Trim()); if (ten == "") ten = "tep-dinh-kem";
                if (ten.Length > 500) ten = ten[^500..];
                var id = Guid.NewGuid();
                Ghi(@"INSERT dbo.KT_DINHKEM (Id, RefType, RefId, TenFile, LoaiFile, KichThuoc, NoiDung, GhiChu, NgayTao, NguoiTao, IsDeleted)
                      VALUES (@id, @t, @ref, @ten, @loai, @kt, @nd, @gc, GETDATE(), @ng, 0)",
                    ("@id", id), ("@t", t), ("@ref", r.RefId), ("@ten", ten), ("@loai", string.IsNullOrWhiteSpace(r.LoaiFile) ? null : r.LoaiFile!.Trim()),
                    ("@kt", (long)data.Length), ("@nd", data), ("@gc", string.IsNullOrWhiteSpace(r.GhiChu) ? null : r.GhiChu!.Trim()), ("@ng", Nguoi));
                return Ok(new { Id = id, TenFile = ten, KichThuoc = data.Length });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DinhKemTai(KtTienIchRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã tệp.");
                // [04/12] có RefType (cầu nối /Payroll/QtDinhKem ép 'QTBL') → chỉ tệp đúng loại; không có (Kế toán) → như cũ
                var row = string.IsNullOrWhiteSpace(r.RefType)
                    ? Doc("SELECT TenFile, LoaiFile, NoiDung FROM dbo.KT_DINHKEM WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault()
                    : Doc("SELECT TenFile, LoaiFile, NoiDung FROM dbo.KT_DINHKEM WHERE Id = @id AND IsDeleted = 0 AND RefType = @t", ("@id", r.Id), ("@t", LoaiRef(r.RefType))).FirstOrDefault();
                if (row == null) return Loi("Không tìm thấy tệp.");
                return Ok(new
                {
                    TenFile = row["TenFile"]?.ToString(),
                    LoaiFile = row["LoaiFile"]?.ToString() ?? "application/octet-stream",
                    NoiDungBase64 = row["NoiDung"] is byte[] b ? Convert.ToBase64String(b) : ""
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DinhKemXoa(KtTienIchRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã tệp.");
                // [06/12] Chứng từ BẮT BUỘC (DM_CONGVIEC_QUYDOI.ChungTu = 2) của dòng chấm công (CCCV) còn số (giờ / OT / SL) → không cho xoá TỆP CUỐI CÙNG
                // (kiểm theo RefType lưu trong kho, áp cả khi gọi không kèm RefType). Muốn xoá: đính tệp thay trước, hoặc xoá số của dòng trước.
                var chan = Doc(@"SELECT TOP 1 c.TenGoi FROM dbo.KT_DINHKEM k
JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = k.RefId AND ISNULL(v.IsDeleted, 0) <> 1
JOIN dbo.DM_CONGVIEC_QUYDOI q ON q.CongViecId = v.CongViecId AND q.ChungTu = 2
LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
WHERE k.Id = @id AND k.RefType = 'CCCV' AND ISNULL(k.IsDeleted, 0) = 0
  AND (ISNULL(v.TGian, 0) > 0 OR ISNULL(v.OT_TGian, 0) > 0 OR ISNULL(v.KLuong, 0) > 0 OR ISNULL(v.OT_KLuong, 0) > 0)
  AND NOT EXISTS (SELECT 1 FROM dbo.KT_DINHKEM k2 WHERE k2.RefType = 'CCCV' AND k2.RefId = k.RefId AND k2.Id <> k.Id AND ISNULL(k2.IsDeleted, 0) = 0)", ("@id", r.Id));
                if (chan.Count > 0)
                    return Loi("Không xoá được: «" + (chan[0]["TenGoi"]?.ToString() ?? "khoản này") + "» bắt buộc có chứng từ và đây là tệp cuối cùng của dòng. Đính kèm tệp thay thế trước, hoặc xoá số của dòng rồi mới xoá tệp.");
                var n = string.IsNullOrWhiteSpace(r.RefType)
                    ? Ghi("UPDATE dbo.KT_DINHKEM SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @ng WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id), ("@ng", Nguoi))
                    : Ghi("UPDATE dbo.KT_DINHKEM SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @ng WHERE Id = @id AND IsDeleted = 0 AND RefType = @t", ("@id", r.Id), ("@ng", Nguoi), ("@t", LoaiRef(r.RefType)));
                return n == 0 ? Loi("Không tìm thấy tệp.") : Ok(new { Message = "Đã xóa tệp." });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // [06/12] Tệp ĐÃ XOÁ (xoá mềm) của một chứng từ + PHỤC HỒI — dùng ở hộp 📎 (hiện bật cho CCCV qua cầu nối /ChamCongNhanSuDuAn/CcDinhKem)
        public BaseResponse<object> DinhKemDaXoa(KtTienIchRequest r)
        {
            try
            {
                if (r.RefId == null) return Loi("Thiếu chứng từ.");
                return Ok(Doc(@"SELECT TOP 200 Id, TenFile, LoaiFile, KichThuoc, NgayTao, NguoiTao, NgayXoa, NguoiXoa FROM dbo.KT_DINHKEM
                                WHERE RefType = @t AND RefId = @id AND IsDeleted = 1 ORDER BY NgayXoa DESC",
                              ("@t", LoaiRef(r.RefType)), ("@id", r.RefId)));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DinhKemPhucHoi(KtTienIchRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã tệp.");
                var n = Ghi("UPDATE dbo.KT_DINHKEM SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL WHERE Id = @id AND IsDeleted = 1 AND RefType = @t",
                            ("@id", r.Id), ("@t", LoaiRef(r.RefType)));
                return n == 0 ? Loi("Không tìm thấy tệp đã xoá.") : Ok(new { Message = "Đã phục hồi tệp." });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ===================== HỆ THỐNG TÀI KHOẢN =====================
        private static readonly string[] TINH_CHAT = { "Dư Nợ", "Dư Có", "Lưỡng tính", "Không có số dư" };
        public BaseResponse<object> TaiKhoanLuu(KtTienIchRequest r)
        {
            try
            {
                var cd = CD(r.CheDo);
                var sh = (r.SoHieu ?? "").Trim();
                var ten = (r.Ten ?? "").Trim();
                if (sh == "" || !sh.All(char.IsLetterOrDigit) || sh.Length > 20) return Loi("Số hiệu tài khoản chỉ gồm chữ/số, tối đa 20 ký tự.");
                if (ten == "") return Loi("Nhập tên tài khoản.");
                var repo = _uow.GetRepository<KT_TAIKHOAN>();
                var ds = repo.GetAll(x => !x.IsDeleted && x.CheDo == cd).ToList();
                var tk = ds.FirstOrDefault(x => x.SoHieu == sh);
                var chaSh = (r.SoHieuCha ?? "").Trim();
                if (chaSh == "" && tk == null)
                    chaSh = ds.Where(x => sh.Length > x.SoHieu.Length && sh.StartsWith(x.SoHieu, StringComparison.Ordinal))
                              .OrderByDescending(x => x.SoHieu.Length).Select(x => x.SoHieu).FirstOrDefault() ?? "";
                KT_TAIKHOAN? cha = null;
                if (chaSh != "")
                {
                    cha = ds.FirstOrDefault(x => x.SoHieu == chaSh) ?? throw new Exception("Không có tài khoản cha " + chaSh + " trong chế độ " + cd + ".");
                    if (!sh.StartsWith(chaSh, StringComparison.Ordinal) || sh == chaSh) throw new Exception("Số hiệu tài khoản con phải bắt đầu bằng số hiệu tài khoản cha (" + chaSh + ").");
                }
                var tc = (r.TinhChat ?? "").Trim();
                if (tc != "" && !TINH_CHAT.Contains(tc)) return Loi("Tính chất phải là: " + string.Join(", ", TINH_CHAT) + ".");
                if (tk == null)
                {
                    if (cha == null && sh.Length > 3) return Loi("Tài khoản cấp 1 có 3 chữ số; tài khoản chi tiết phải có tài khoản cha.");
                    tk = new KT_TAIKHOAN
                    {
                        Id = Guid.NewGuid(), CheDo = cd, SoHieu = sh, Ten = ten, CapTK = cha == null ? 1 : cha.CapTK + 1, SoHieuCha = cha?.SoHieu,
                        LoaiTK = string.IsNullOrWhiteSpace(r.LoaiTK) ? cha?.LoaiTK : r.LoaiTK!.Trim(), TinhChat = tc != "" ? tc : (cha?.TinhChat ?? "Lưỡng tính"),
                        IsTongHop = false, GhiChu = r.GhiChu, NgayTao = DateTime.Now, NguoiTao = Nguoi, IsDeleted = false
                    };
                    repo.Add(tk);
                    if (cha != null && !cha.IsTongHop) { cha.IsTongHop = true; repo.Update(cha); }
                }
                else
                {
                    tk.Ten = ten;
                    if (!string.IsNullOrWhiteSpace(r.LoaiTK)) tk.LoaiTK = r.LoaiTK!.Trim();
                    if (tc != "") tk.TinhChat = tc;
                    if (r.GhiChu != null) tk.GhiChu = r.GhiChu;
                    repo.Update(tk);
                }
                _uow.Commit();
                return Ok(new { tk.Id, tk.SoHieu, tk.Ten, tk.CapTK });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TaiKhoanXoa(KtTienIchRequest r)
        {
            try
            {
                var cd = CD(r.CheDo); var sh = (r.SoHieu ?? "").Trim();
                var repo = _uow.GetRepository<KT_TAIKHOAN>();
                var ds = repo.GetAll(x => !x.IsDeleted && x.CheDo == cd).ToList();
                var tk = ds.FirstOrDefault(x => x.SoHieu == sh) ?? throw new Exception("Không tìm thấy tài khoản " + sh + ".");
                if (ds.Any(x => x.SoHieuCha == sh)) return Loi("Tài khoản " + sh + " đang có tài khoản con — xóa tài khoản con trước.");
                if (tk.CapTK <= 1) return Loi("Không xóa tài khoản cấp 1 theo chế độ kế toán; chỉ xóa được tài khoản chi tiết do đơn vị mở thêm.");
                var dangDung = Doc(@"SELECT TOP 1 1 X FROM dbo.KT_BUTTOAN_CHITIET c JOIN dbo.KT_BUTTOAN b ON b.Id = c.ButToanId
                                     WHERE b.IsDeleted = 0 AND ISNULL(b.CheDo,'TT200') = @cd AND (c.TaiKhoanNo = @sh OR c.TaiKhoanCo = @sh)", ("@cd", cd), ("@sh", sh)).Any();
                if (dangDung) return Loi("Tài khoản " + sh + " đã phát sinh bút toán — không xóa được.");
                tk.IsDeleted = true; repo.Update(tk);
                var cha = tk.SoHieuCha == null ? null : ds.FirstOrDefault(x => x.SoHieu == tk.SoHieuCha);
                if (cha != null && !ds.Any(x => x.SoHieuCha == cha.SoHieu && x.SoHieu != sh)) { cha.IsTongHop = false; repo.Update(cha); }
                _uow.Commit();
                return Ok(new { Message = "Đã xóa tài khoản " + sh + "." });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ===================== NHẬP EXCEL =====================
        // Cột mẫu theo loại: khóa nội bộ → tiêu đề trên file mẫu (FE sb-kt-congcu.js dùng cùng danh sách)
        private static readonly Dictionary<string, (string Khoa, string TieuDe)[]> COT = new(StringComparer.OrdinalIgnoreCase)
        {
            ["TAIKHOAN"] = new[] { ("SoHieu", "Số hiệu"), ("Ten", "Tên tài khoản"), ("SoHieuCha", "TK cha"), ("TinhChat", "Tính chất"), ("LoaiTK", "Loại TK") },
            ["BUTTOAN"] = new[] { ("SoChungTu", "Số chứng từ"), ("NgayChungTu", "Ngày chứng từ"), ("DienGiai", "Diễn giải"), ("TaiKhoanNo", "TK Nợ"), ("TaiKhoanCo", "TK Có"),
                                  ("SoTien", "Số tiền"), ("DuAn", "Dự án"), ("DienGiaiDong", "Diễn giải dòng") },
            ["HOADON"] = new[] { ("Loai", "Loại (RA/VAO)"), ("MauSo", "Mẫu số"), ("KyHieu", "Ký hiệu"), ("SoHoaDon", "Số hóa đơn"), ("NgayLap", "Ngày lập"), ("DoiTac", "Đối tác"),
                                 ("MST", "MST"), ("NoiDung", "Nội dung"), ("TienTruocThue", "Tiền trước thuế"), ("ThueSuat", "Thuế suất (%)"), ("DuAn", "Dự án"),
                                 ("NhomDoanhThu", "Nhóm doanh thu"), ("TaiKhoanChiPhi", "TK chi phí"), ("TrangThai", "Trạng thái") },
            ["TSCD"] = new[] { ("Ma", "Mã tài sản"), ("Ten", "Tên tài sản"), ("Loai", "Loại (TSCD/CCDC)"), ("NhomTS", "Nhóm"), ("NguyenGia", "Nguyên giá"), ("NgaySuDung", "Ngày sử dụng"),
                               ("SoKyKhauHao", "Số kỳ khấu hao (tháng)"), ("DuAn", "Dự án"), ("BoPhan", "Bộ phận"), ("TaiKhoanTS", "TK tài sản"), ("TaiKhoanKH", "TK khấu hao"),
                               ("TaiKhoanChiPhi", "TK chi phí"), ("TrangThai", "Trạng thái") },
        };
        private static readonly HashSet<string> COT_NGAY = new(StringComparer.OrdinalIgnoreCase) { "NgayChungTu", "NgayLap", "NgaySuDung" };
        private static readonly HashSet<string> COT_SO = new(StringComparer.OrdinalIgnoreCase) { "SoTien", "TienTruocThue", "ThueSuat", "NguyenGia", "SoKyKhauHao" };

        private static string BoDau(string s)
        {
            var n = (s ?? "").Trim().ToLowerInvariant().Replace('đ', 'd').Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder();
            foreach (var c in n) if (CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark && char.IsLetterOrDigit(c)) sb.Append(c);
            return sb.ToString();
        }

        // Đọc bảng tính (xlsx/xls/csv) → danh sách (số dòng Excel, khóa → giá trị chuỗi)
        private static List<(int Dong, Dictionary<string, string> Gt)> DocBang(byte[] data, string tenFile, (string Khoa, string TieuDe)[] cot)
        {
            var map = new Dictionary<string, string>();
            foreach (var (k, t) in cot) { map[BoDau(k)] = k; map[BoDau(t)] = k; }
            var kq = new List<(int, Dictionary<string, string>)>();
            using var ms = new MemoryStream(data);
            var csv = tenFile.EndsWith(".csv", StringComparison.OrdinalIgnoreCase);
            var wb = csv ? new Aspose.Cells.Workbook(ms, new Aspose.Cells.LoadOptions(Aspose.Cells.LoadFormat.Csv)) : new Aspose.Cells.Workbook(ms);
            var cells = wb.Worksheets[0].Cells;
            int maxR = cells.MaxDataRow, maxC = cells.MaxDataColumn;
            if (maxR < 1) return kq;
            // Dòng tiêu đề = dòng đầu tiên (trong 10 dòng đầu) khớp ≥ 2 cột mẫu
            int hdr = -1; var cotIdx = new Dictionary<int, string>();
            for (int r = 0; r <= Math.Min(9, maxR) && hdr < 0; r++)
            {
                var tam = new Dictionary<int, string>();
                for (int c = 0; c <= maxC; c++) { var v = BoDau(cells[r, c].StringValue); if (v != "" && map.TryGetValue(v, out var k) && !tam.ContainsValue(k)) tam[c] = k; }
                if (tam.Count >= 2) { hdr = r; cotIdx = tam; }
            }
            if (hdr < 0) throw new Exception("Không thấy dòng tiêu đề khớp file mẫu (cần các cột: " + string.Join(", ", cot.Select(x => x.TieuDe)) + ").");
            for (int r = hdr + 1; r <= maxR; r++)
            {
                var gt = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
                foreach (var (c, k) in cotIdx)
                {
                    var o = cells[r, c];
                    string s;
                    if (COT_NGAY.Contains(k) && o.Type == Aspose.Cells.CellValueType.IsDateTime) s = o.DateTimeValue.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                    else if (COT_NGAY.Contains(k) && o.Type == Aspose.Cells.CellValueType.IsNumeric) s = DateTime.FromOADate(o.DoubleValue).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                    else if (COT_NGAY.Contains(k)) s = Ngay(o.StringValue);
                    else if (o.Type == Aspose.Cells.CellValueType.IsNumeric) s = o.DoubleValue.ToString("0.####", CultureInfo.InvariantCulture);
                    else s = (o.StringValue ?? "").Trim();
                    if (COT_SO.Contains(k) && o.Type != Aspose.Cells.CellValueType.IsNumeric) s = So(s);
                    gt[k] = s;
                }
                if (gt.Values.All(string.IsNullOrWhiteSpace)) continue;
                kq.Add((r + 1, gt));
            }
            return kq;
        }
        private static string Ngay(string? s)
        {
            s = (s ?? "").Trim(); if (s == "") return "";
            string[] f = { "dd/MM/yyyy", "d/M/yyyy", "dd-MM-yyyy", "d-M-yyyy", "yyyy-MM-dd", "dd.MM.yyyy" };
            return DateTime.TryParseExact(s, f, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d) ? d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : s;
        }
        // "1.250.000" / "1,250,000" / "1 250 000,5" → "1250000.5"
        private static string So(string s)
        {
            s = (s ?? "").Replace(" ", "").Replace(" ", "").Replace("%", "").Trim(); if (s == "") return "";
            int dot = s.Count(c => c == '.'), com = s.Count(c => c == ',');
            if (dot > 0 && com > 0) { if (s.LastIndexOf(',') > s.LastIndexOf('.')) s = s.Replace(".", "").Replace(',', '.'); else s = s.Replace(",", ""); }
            else if (com > 1 || (com == 1 && s.Length - s.IndexOf(',') == 4)) s = s.Replace(",", "");
            else if (com == 1) s = s.Replace(',', '.');
            else if (dot > 1 || (dot == 1 && s.Length - s.IndexOf('.') == 4)) s = s.Replace(".", "");
            return s;
        }
        private static string G(Dictionary<string, string> d, string k) => d.TryGetValue(k, out var v) ? (v ?? "").Trim() : "";
        private static JsonElement Json(object o) => JsonSerializer.SerializeToElement(o);

        public BaseResponse<object> NhapExcel(KtTienIchRequest r)
        {
            try
            {
                var loai = (r.Loai ?? "").Trim().ToUpperInvariant();
                if (!COT.TryGetValue(loai, out var cot)) return Loi("Loại dữ liệu nhập không hợp lệ.");
                if (string.IsNullOrWhiteSpace(r.NoiDungBase64)) return Loi("Chưa chọn tệp Excel.");
                var b64 = r.NoiDungBase64; var phay = b64.IndexOf(','); if (b64.StartsWith("data:", StringComparison.OrdinalIgnoreCase) && phay > 0) b64 = b64[(phay + 1)..];
                byte[] data; try { data = Convert.FromBase64String(b64); } catch { return Loi("Tệp không hợp lệ."); }
                if (data.Length > TOI_DA) return Loi("Tệp vượt quá 20MB.");
                var rows = DocBang(data, r.TenFile ?? "", cot);
                if (rows.Count == 0) return Loi("Tệp không có dòng dữ liệu nào dưới dòng tiêu đề.");
                if (rows.Count > 5000) return Loi("Mỗi lần nhập tối đa 5.000 dòng.");
                var cd = CD(r.CheDo);
                var loi = new List<object>(); int ok = 0, boQua = 0;
                void Loi1(int dong, string m) => loi.Add(new { Dong = dong, Loi = m });

                switch (loai)
                {
                    case "TAIKHOAN":
                        foreach (var (dong, g) in rows.OrderBy(x => G(x.Gt, "SoHieu").Length).ThenBy(x => G(x.Gt, "SoHieu"), StringComparer.Ordinal))
                        {
                            var kq = TaiKhoanLuu(new KtTienIchRequest { CheDo = cd, SoHieu = G(g, "SoHieu"), Ten = G(g, "Ten"), SoHieuCha = G(g, "SoHieuCha"), TinhChat = G(g, "TinhChat"), LoaiTK = G(g, "LoaiTK") });
                            if (kq.Error) Loi1(dong, kq.Message); else ok++;
                        }
                        break;

                    case "BUTTOAN":
                        {
                            var daCo = new HashSet<string>(_uow.GetRepository<KT_BUTTOAN>().GetAll(x => !x.IsDeleted && x.SoChungTu != null).Select(x => x.SoChungTu!).ToList(), StringComparer.OrdinalIgnoreCase);
                            // Gom dòng cùng số chứng từ thành 1 bút toán nhiều dòng định khoản; dòng không có số CT = 1 bút toán riêng
                            var nhom = rows.Select((x, i) => (x.Dong, x.Gt, Khoa: G(x.Gt, "SoChungTu") == "" ? "#" + i : G(x.Gt, "SoChungTu"))).GroupBy(x => x.Khoa);
                            foreach (var n in nhom)
                            {
                                var dau = n.First();
                                var soCT = G(dau.Gt, "SoChungTu");
                                if (soCT != "" && daCo.Contains(soCT)) { boQua++; Loi1(dau.Dong, "Số chứng từ " + soCT + " đã có — bỏ qua (không ghi đè)."); continue; }
                                var p = Json(new
                                {
                                    CheDo = cd, SoChungTu = soCT, NgayChungTu = G(dau.Gt, "NgayChungTu"), DienGiai = G(dau.Gt, "DienGiai"), DuAn = G(dau.Gt, "DuAn"),
                                    ChungTuGocType = "NHAPEXCEL",
                                    ChiTiet = n.Select(x => new { TaiKhoanNo = G(x.Gt, "TaiKhoanNo"), TaiKhoanCo = G(x.Gt, "TaiKhoanCo"), SoTien = G(x.Gt, "SoTien"), DienGiai = G(x.Gt, "DienGiaiDong") }).ToList()
                                });
                                var kq = _ss.ButToanSave(p);
                                if (kq.Error) Loi1(dau.Dong, kq.Message); else { ok++; if (soCT != "") daCo.Add(soCT); }
                            }
                        }
                        break;

                    case "HOADON":
                        foreach (var (dong, g) in rows)
                        {
                            var l = G(g, "Loai").ToUpperInvariant(); l = l.StartsWith("V") || l.Contains("MUA") ? "VAO" : "RA";
                            // Ô Excel định dạng % lưu 10% thành 0.1 → đổi về 10
                            var tsS = G(g, "ThueSuat");
                            if (decimal.TryParse(tsS, NumberStyles.Any, CultureInfo.InvariantCulture, out var tsN) && tsN > 0 && tsN < 1) g["ThueSuat"] = (tsN * 100).ToString("0.##", CultureInfo.InvariantCulture);
                            var p = Json(new
                            {
                                Loai = l, MauSo = G(g, "MauSo"), KyHieu = G(g, "KyHieu"), SoHoaDon = G(g, "SoHoaDon"), NgayLap = G(g, "NgayLap"), DoiTac = G(g, "DoiTac"),
                                MST = G(g, "MST"), NoiDung = G(g, "NoiDung"), TienTruocThue = G(g, "TienTruocThue"), ThueSuat = G(g, "ThueSuat"), DuAn = G(g, "DuAn"),
                                NhomDoanhThu = G(g, "NhomDoanhThu"), TaiKhoanChiPhi = G(g, "TaiKhoanChiPhi"), TrangThai = G(g, "TrangThai"), CheDo = cd
                            });
                            var kq = _hd.Save(p);
                            if (kq.Error) { if (kq.Message?.Contains("đã tồn tại") == true) boQua++; Loi1(dong, kq.Message ?? "Lỗi"); } else ok++;
                        }
                        break;

                    case "TSCD":
                        {
                            var daCo = new HashSet<string>(_uow.GetRepository<KT_TSCD>().GetAll(x => !x.IsDeleted && x.Ma != null).Select(x => x.Ma!).ToList(), StringComparer.OrdinalIgnoreCase);
                            foreach (var (dong, g) in rows)
                            {
                                var ma = G(g, "Ma");
                                if (ma != "" && daCo.Contains(ma)) { boQua++; Loi1(dong, "Mã tài sản " + ma + " đã có — bỏ qua (không ghi đè)."); continue; }
                                decimal.TryParse(G(g, "NguyenGia"), NumberStyles.Any, CultureInfo.InvariantCulture, out var ng);
                                int.TryParse(G(g, "SoKyKhauHao").Split('.')[0], out var ky);
                                var kq = _tscd.Save(new KtTscdSaveRequest
                                {
                                    Ma = ma, Ten = G(g, "Ten"), Loai = G(g, "Loai"), NhomTS = G(g, "NhomTS"), NguyenGia = ng, NgaySuDung = G(g, "NgaySuDung"), SoKyKhauHao = ky,
                                    DuAn = G(g, "DuAn"), BoPhan = G(g, "BoPhan"), TaiKhoanTS = G(g, "TaiKhoanTS"), TaiKhoanKH = G(g, "TaiKhoanKH"),
                                    TaiKhoanChiPhi = G(g, "TaiKhoanChiPhi"), TrangThai = G(g, "TrangThai"), CheDo = cd
                                });
                                if (kq.Error) Loi1(dong, kq.Message); else { ok++; if (ma != "") daCo.Add(ma); }
                            }
                        }
                        break;
                }
                return Ok(new { TongDong = rows.Count, ThanhCong = ok, BoQua = boQua, SoLoi = loi.Count - boQua, Loi = loi });
            }
            catch (Exception ex) { return Loi(ex); }
        }
            // Đọc sheet đầu của tệp Excel/CSV thành văn bản tách tab (dùng cho Đối soát sao kê: mở thẳng tệp sao kê ngân hàng thay vì copy-dán)
        public BaseResponse<object> DocTep(KtTienIchRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.NoiDungBase64)) return Loi("Chưa chọn tệp.");
                var b64 = r.NoiDungBase64; var phay = b64.IndexOf(','); if (b64.StartsWith("data:", StringComparison.OrdinalIgnoreCase) && phay > 0) b64 = b64[(phay + 1)..];
                byte[] data; try { data = Convert.FromBase64String(b64); } catch { return Loi("Tệp không hợp lệ."); }
                if (data.Length > TOI_DA) return Loi("Tệp vượt quá 20MB.");
                using var ms = new MemoryStream(data);
                var ten = r.TenFile ?? "";
                var wb = ten.EndsWith(".csv", StringComparison.OrdinalIgnoreCase) ? new Aspose.Cells.Workbook(ms, new Aspose.Cells.LoadOptions(Aspose.Cells.LoadFormat.Csv)) : new Aspose.Cells.Workbook(ms);
                var cells = wb.Worksheets[0].Cells;
                var sb = new StringBuilder();
                int maxR = Math.Min(cells.MaxDataRow, 20000), maxC = Math.Min(cells.MaxDataColumn, 60);
                for (int i = 0; i <= maxR; i++)
                {
                    var o = new List<string>();
                    for (int c = 0; c <= maxC; c++)
                    {
                        var cel = cells[i, c];
                        string v = cel.Type == Aspose.Cells.CellValueType.IsDateTime ? cel.DateTimeValue.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture)
                                 : cel.Type == Aspose.Cells.CellValueType.IsNumeric ? cel.DoubleValue.ToString("0.##", CultureInfo.InvariantCulture)
                                 : (cel.StringValue ?? "");
                        o.Add(v.Replace("\t", " ").Replace("\r", " ").Replace("\n", " ").Trim());
                    }
                    while (o.Count > 0 && o[^1] == "") o.RemoveAt(o.Count - 1);
                    if (o.Count > 0) sb.Append(string.Join("\t", o)).Append('\n');
                }
                return Ok(new { VanBan = sb.ToString(), SoDong = maxR + 1 });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}

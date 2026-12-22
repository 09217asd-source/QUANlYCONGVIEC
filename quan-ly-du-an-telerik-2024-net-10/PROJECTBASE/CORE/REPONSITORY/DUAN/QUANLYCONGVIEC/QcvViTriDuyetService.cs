using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC
{
    // ===== Phase 22 (30/11/2026): Quản lý công việc — vị trí chọn nhanh + người duyệt hoàn thành =====
    // (A) Vị trí: Công ty (HT_VITRI_MACDINH theo đơn vị) / Hiện trường (chấm công hôm nay) / Nhà (theo tài khoản) / Hiện tại (GPS trình duyệt).
    // (B) Người duyệt hoàn thành việc chính: bảng phụ DUAN_QUANLYCONGVIEC_DUYETHT; mặc định = quản lý trực tiếp → quản lý ngoài phòng → trưởng phòng.
    //     Duyệt hoàn thành → sp_QCV_DUYETHT_GhiGio tạo việc con "Duyệt hoàn thành: …" (giờ của người duyệt, trạng thái Hoàn thành).
    public class ViTriLuuReq { public Guid? RefId { get; set; } public bool Xoa { get; set; } public Guid? DuAnId { get; set; } public string? Tim { get; set; } public string? Loai { get; set; } public decimal? Lat { get; set; } public decimal? Lon { get; set; } public string? Ten { get; set; } public string? DiaChi { get; set; } public int? BanKinhM { get; set; } }
    public class BinhLuanKq { public int SoNhac { get; set; } public int SoTheoDoi { get; set; } public List<string> NguoiNhan { get; set; } = new(); }
    // 06/12/2026: chấm sao — ThaoTac CHAM / DEXUAT / PHUCHOI; DoKho/KetQua 1–5 (0 = xoá, null = giữ)
    public class NhanDienReq { public string? Lenh { get; set; } public string? Ids { get; set; } public Guid? CongViecId { get; set; } public byte? Muc { get; set; } }
    public class SaoReq { public Guid CongViecId { get; set; } public string? ThaoTac { get; set; } public byte? DoKho { get; set; } public byte? KetQua { get; set; } public string? NhanXet { get; set; } public string? LyDo { get; set; } public long? LichSuId { get; set; } }
    public class DuyetHtReq { public string? ThaoTac { get; set; } public string? Ids { get; set; } public byte Duyet { get; set; } public Guid CongViecId { get; set; } public Guid? NguoiDuyetId { get; set; } public decimal? SoGio { get; set; } public string? NoiDung { get; set; } public decimal? Lat { get; set; } public decimal? Lon { get; set; }
        public DateTime? NgayHoanThanh { get; set; }   // 11/12/2026: duyệt hoàn thành — người duyệt xác nhận / sửa ngày hoàn thành
    }

    // 11/12/2026: trưởng phòng / người duyệt điều chỉnh ngày hoàn thành việc đã xong (chỉ ngày, lý do bắt buộc, tháng chưa chi lương) — sp_QCV_SuaNgayHoanThanh
    public class SuaNgayHtReq { public Guid CongViecId { get; set; } public DateTime? Ngay { get; set; } public string? LyDo { get; set; } public bool ChiKiem { get; set; } }

    // 01/12/2026: Xử lý công việc — thao tác nhanh (dời hạn, đổi người, ghi giờ)
    public class XlReq { public Guid CongViecId { get; set; } public DateTime? TuNgay { get; set; } public DateTime? DenNgay { get; set; } public Guid? NguoiThucHienId { get; set; } public Guid? AssignTo { get; set; } public bool BoAssign { get; set; } public double? SoGio { get; set; } public DateTime? Ngay { get; set; } public string? NoiDung { get; set; } public bool IsOT { get; set; } public bool Xong { get; set; } public int? TrangThaiId { get; set; } public double? Weight { get; set; } public int? Priority { get; set; } public bool Dung { get; set; } public string? LyDoOT { get; set; } public decimal? Lat { get; set; } public decimal? Lon { get; set; } public Guid? ChiTietId { get; set; } }

    // 01/12/2026: Phân việc — số trên các ô LỌC NHANH (kế thừa tab + bộ lọc chung), sp_QCV_PhanViec_DemNhanh
    public class PvDemReq { public Guid? PhongBanId { get; set; } public Guid? DuAnId { get; set; } public Guid? GiaiDoanId { get; set; } public Guid? CongViecTrongGiaiDoanId { get; set; } public int? TrangThaiId { get; set; } public DateTime? TuNgay { get; set; } public DateTime? DenNgay { get; set; } public Guid? NguoiThucHienId { get; set; } public Guid? NguoiKiemTraId { get; set; } public Guid? AssignTo { get; set; } public string? TextSearch { get; set; } public bool? ChuaXacDinh { get; set; } public string? Tab { get; set; } public string? TrangThai { get; set; } public string? NhomTheo { get; set; } public Guid? TinhThanhId { get; set; } }

    // 03/12/2026: bộ lọc đã lưu dùng chung (HT_BOLOC_LUU) — phạm vi 0 riêng tôi · 1 phòng ban · 2 toàn công ty
    public class BoLocReq { public Guid? Id { get; set; } public string? ManHinh { get; set; } public string? Ten { get; set; } public string? DuLieu { get; set; } public int PhamVi { get; set; } }

    // 11/12/2026: khối lượng công việc + báo cáo tiến độ / vướng mắc / hoàn thành (sp_QCV_KHOILUONG, quyền trong SP)
    public class KlReq { public string? Lenh { get; set; } public Guid? CongViecId { get; set; } public string? DuLieu { get; set; } }

    public interface IQcvViTriDuyetService
    {
        BaseResponse<object> ViecConDaXoa(KlReq r);   // 15/12/2026 dòng giờ đã xoá trong popup: ds / phuchoi (sp_QCV_ViecCon_DaXoa)
        BaseResponse<object> KhoiLuong(KlReq r);
        BaseResponse<object> ThuVien(KlReq r, bool quanTri);   // 11/12/2026 Thư viện công việc chuẩn (sp_DUAN_CongViecMau)
        BaseResponse<object> ChotKy(KlReq r);   // 11/12/2026 chốt việc định kỳ theo hạng mục kế hoạch
        BaseResponse<object> ConLai(KlReq r);   // 13/12/2026 «Còn bao nhiêu việc» + «Chép hôm qua» (sp_QCV_ConLai, chỉ đọc)
        BaseResponse<object> DonViec(KlReq r, bool quyen);   // 14/12/2026 «Dọn việc tồn» (sp_QCV_DonViec; quyen = chức năng quanlycongviec_donvieccontroller)
        BaseResponse<object> TongQuanCaNhan(DateTime? thang, string? userName = null);   // 11/12/2026 tab «Của tôi» Dashboard công việc; 12/12 khuya userName = người được chọn (BE đã kiểm quyền)
        BaseResponse<object> TongQuanCaNhanDsNguoi(DateTime? thang);   // 12/12/2026 khuya: danh sách nhân viên có lương + có tài khoản để chọn
        BaseResponse<object> TongQuanDonVi(DateTime? thang, string? phamVi, Guid? ma, bool toanCongTy);   // 11/12/2026 tab «Việc đơn vị» (theo vai)
        BaseResponse<object> TongQuanDuAn(Guid duAnId, DateTime? tuNgay, DateTime? denNgay, bool toanCongTy);   // 11/12/2026 hình 1.1.2 Leader dự án
        BaseResponse<object> TongQuanPhong(DateTime? tuNgay, DateTime? denNgay, Guid? duAnId);   // 11/12/2026 hình 1.1.4 Trưởng phòng
        BaseResponse<object> TongQuanCongTy(DateTime? tuNgay, DateTime? denNgay, bool toanCongTy);   // 11/12/2026 hình 1.1.5 Ban Giám đốc
        BaseResponse<object> TongQuanQLDA(DateTime? tuNgay, DateTime? denNgay, bool toanCongTy, Guid? loaiDuAnId, Guid? duAnId, Guid? leaderId);   // 11/12/2026 hình 1.1.3 QLDA
        BaseResponse<object> QldaTongQuan(int? nam, bool toanBo, bool xemTien, Guid? loaiDuAnId, string? trangThai, Guid? phongBanId, string? phamVi = null);   // 11/12/2026 hình 19 QLDA › 01. Tổng quan
        BaseResponse<object> QldaDanhSach(DateTime? tuNgay, DateTime? denNgay, bool toanBo, bool xemTien, string? tuKhoa, Guid? phongBanId, Guid? nguoiPhuTrachId);   // 11/12/2026 hình 20
        BaseResponse<object> QldaBaoCaoThongKe(string? lenh, Guid? duAnId, DateTime? tuNgay, DateTime? denNgay, string? loai, string? trangThai, string? tuKhoa, bool toanBo, bool xemTien, bool xemBaoCao);   // 11/12/2026 hình 26–29
        BaseResponse<object> QldaThongTinThem(string lenh, Guid duAnId, string? dichVu, Guid? phongBanId);   // 11/12/2026 hình 21
        BaseResponse<object> BoLocDanhSach(string? manHinh);
        BaseResponse<object> BoLocLuu(BoLocReq r);
        BaseResponse<object> BoLocXoa(Guid id);
        BaseResponse<object> PhanViecDemNhanh(PvDemReq r);
        BaseResponse<object> PhanViecDemNhom(PvDemReq r);
        BaseResponse<object> DatUuTien(Guid congViecId, int muc);
        BaseResponse<object> BanTinNhan(bool? nhan);
        BaseResponse<object> ViTriGoiY(Guid? duAnId = null);
        BaseResponse<object> ViTriDanhSach(string? loai, string? tim);
        BaseResponse<object> ViTriLuuMuc(ViTriLuuReq r);
        BaseResponse<object> ViTriLuu(ViTriLuuReq r);
        BaseResponse<object> DuyetLay(Guid congViecId);
        BaseResponse<object> DuyetGan(DuyetHtReq r);
        BaseResponse<object> DuyetGhiGio(DuyetHtReq r);
        BaseResponse<object> DuyetCuaToi();
        bool LaNguoiDuyet(Guid congViecId);
        BaseResponse<object> DuyetNhanh(DuyetHtReq r);
        BaseResponse<object> TraLai(DuyetHtReq r);
        BaseResponse<object> SuaNgayHT(SuaNgayHtReq r);   // 11/12/2026
        BaseResponse<object> DuyetMoiCuaToi();
        BaseResponse<object> DuyetChiTiet(Guid congViecId);
        BaseResponse<object> GioCuaToi();
        BaseResponse<object> TestCuaToi();
        BaseResponse<object> DemCuaToi();
        BaseResponse<object> TestXuLy(DuyetHtReq r);
        BaseResponse<object> GioNhanh(DuyetHtReq r);
        BaseResponse<object> DuyetMoi(DuyetHtReq r);
        BaseResponse<BinhLuanKq> BinhLuanThongBao(DuyetHtReq r);
        // 01/12/2026: người duyệt hoàn thành cho danh sách việc (cột "Người duyệt HT" màn Phân việc)
        Dictionary<Guid, (string? Ten, bool SuyRa)> NguoiDuyetHT(IEnumerable<Guid> congViecIds);
        HashSet<Guid> CoQuyenDuyet(IEnumerable<Guid> congViecIds);
        (HashSet<Guid> Quyen, HashSet<Guid> SanSangHT, HashSet<Guid> SanSangXN) CoQuyenVaSanSang(IEnumerable<Guid> congViecIds);   // 03/12/2026: thêm cờ xác nhận nhanh   // 02/12/2026: thêm cờ đủ điều kiện duyệt hoàn thành nhanh
        // 01/12/2026: vị trí công ty (dùng chung theo đơn vị) — mặc định cho công việc chưa lưu vị trí
        (string Ten, decimal Lat, decimal Lon)? ViTriCongTyMacDinh();
        BaseResponse<object> XlChiTiet(Guid congViecId);
        BaseResponse<object> XlCapNhat(XlReq r);
        BaseResponse<object> XlGhiGio(XlReq r);
        BaseResponse<object> XlThemChiTiet(XlReq r);   // 02/12/2026: thêm chi tiết trên danh sách (chỉ AssignTo)
        BaseResponse<object> XlTrinhDuyet(XlReq r);    // 02/12/2026: người thực hiện trình duyệt hoàn thành (chỉ AssignTo)
        BaseResponse<object> XlDoiTrangThai(XlReq r);  // 02/12/2026: chọn trạng thái 2↔3 trên danh sách (chỉ AssignTo)
        BaseResponse<object> XlXoaChiTiet(XlReq r);    // 02/12/2026: xoá mềm việc con (chỉ AssignTo)
        BaseResponse<object> XlKetQua(XlReq r);        // 02/12/2026: sửa kết quả công việc (chỉ AssignTo)
        BaseResponse<object> XlDinhKem(XlReq r);       // 02/12/2026: đính kèm tệp (NoiDung = thư mục tạm đã upload) (chỉ AssignTo)
        // 06/12/2026: chấm sao công việc — Độ khó + Kết quả (sp_QCV_SAO_Lay / _Luu; quyền kiểm trong SP)
        BaseResponse<object> SaoLay(Guid congViecId);
        // 15/12/2026: nhận diện nhanh — Độ ưu tiên · Độ khó + điểm ước tính · Mức tác động (sp_QCV_NhanDien; quyền kiểm trong SP)
        BaseResponse<object> NhanDien(NhanDienReq r);
        BaseResponse<object> SaoLuu(SaoReq r);
    }

    [RegisterClassAsTransient]
    public class QcvViTriDuyetService : IQcvViTriDuyetService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx; private readonly IWebHostEnvironment _env;
        public QcvViTriDuyetService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx, IWebHostEnvironment env) { _enc = enc; _config = config; _ctx = ctx; _env = env; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        // Đọc mọi tập kết quả của SP
        private List<List<Dictionary<string, object?>>> Sp(string ten, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
            foreach (var (t, g) in p) if (t != null) cmd.Parameters.AddWithValue(t, Db(g));   // 06/12/2026: tên null = bỏ qua tham số (tham số tuỳ chọn chỉ gửi khi có giá trị)
            using var rd = cmd.ExecuteReader(); var tap = new List<List<Dictionary<string, object?>>>();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
                tap.Add(ds);
            } while (rd.NextResult());
            return tap;
        }
        // 06/12/2026: lọc tỉnh/thành — CHỈ gửi @iTinhThanhId khi có chọn tỉnh (SP chưa có tham số này vẫn chạy như cũ khi không lọc tỉnh)
        private static (string, object?) TinhThanh(PvDemReq r) => r.TinhThanhId is Guid g && g != Guid.Empty ? ("@iTinhThanhId", g) : (null!, null);
        private static BaseResponse<object> Bat(Func<object?> f)
        {
            try { return new BaseResponse<object> { Data = f() }; }
            catch (Exception ex) { return new BaseResponse<object> { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message }; }
        }
        // 10/12/2026: kiểm người gọi cho lệnh ghi mà SP không tự kiểm (đọc riêng, không ghi)
        private bool LaQuanTriQcv()
        {
            try { using var cn = Mo(); using var cmd = new SqlCommand("SELECT CAST(dbo.fn_QCV_LaQuanTri(@u) AS int)", cn) { CommandTimeout = 15 }; cmd.Parameters.AddWithValue("@u", Nguoi); return Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1; }
            catch { return false; }
        }
        public static string SqlDuocSuaViec => @"SELECT CASE WHEN dbo.fn_QCV_LaQuanTri(@u) = 1 OR CV.NguoiTao = @u OR DA.NguoiChuTriId = ME.Id OR NTH.NguoiQuanLyId = ME.Id
                    OR CV.NguoiThucHienId = ME.Id OR CV.AssignTo = ME.Id
                    OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q WHERE Q.NguoiQuanLyId = ME.Id AND Q.TaiKhoanId = CV.NguoiThucHienId AND ISNULL(Q.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
                FROM dbo.DUAN_QUANLYCONGVIEC CV
                JOIN dbo.TAIKHOAN ME ON ME.UserName = @u AND ISNULL(ME.IsDeleted, 0) = 0
                LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
                LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId
                WHERE CV.Id = @cv AND ISNULL(CV.IsDeleted, 0) = 0";
        private bool DuocSuaViec(Guid congViecId)
        {
            try
            {
                using var cn = Mo(); using var cmd = new SqlCommand(SqlDuocSuaViec, cn) { CommandTimeout = 15 };
                cmd.Parameters.AddWithValue("@u", Nguoi); cmd.Parameters.AddWithValue("@cv", congViecId);
                return Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1;
            }
            catch { return false; }
        }
        private object GoiY(List<List<Dictionary<string, object?>>> t) => new { DiaDiem = t.ElementAtOrDefault(0), LaQuanTri = t.ElementAtOrDefault(1)?.FirstOrDefault()?["LaQuanTri"] };

        public BaseResponse<object> ViTriGoiY(Guid? duAnId = null) => Bat(() => GoiY(Sp("sp_VITRI_GoiY", ("@iUserName", Nguoi), ("@iDuAnId", duAnId is Guid g && g != Guid.Empty ? g : null))));
        // Danh mục vị trí bản đồ (công ty/khách hàng/dự án/nhà) — trang QLCV › Vị trí bản đồ
        public BaseResponse<object> ViTriDanhSach(string? loai, string? tim) => Bat(() => { var t = Sp("sp_VITRI_DanhSach", ("@iUserName", Nguoi), ("@iLoai", loai), ("@iTim", tim)); return new { DiaDiem = t.ElementAtOrDefault(0), LaQuanTri = t.ElementAtOrDefault(1)?.FirstOrDefault()?["LaQuanTri"] }; });
        // 10/12/2026: vị trí CÔNG TY của một đơn vị bất kỳ (RefId = DM_DONVI.Id) chỉ quản trị (fn_QCV_LaQuanTri: ceo / vai trò quản trị) —
        // SP chỉ chặn xoá; vị trí công ty của CHÍNH đơn vị mình vẫn cập nhật qua vitri-luu như quyết định 01/12. Khách hàng / dự án: controller kiểm quyền màn.
        public BaseResponse<object> ViTriLuuMuc(ViTriLuuReq r) => string.Equals(r.Loai?.Trim(), "CONGTY", StringComparison.OrdinalIgnoreCase) && !LaQuanTriQcv()
            ? new BaseResponse<object> { Error = true, Message = "Chỉ CEO hoặc quản trị được đặt vị trí công ty cho đơn vị (vị trí công ty của đơn vị bạn: dùng «Đặt vị trí công ty» ở màn công việc)." }
            : Bat(() => Sp("sp_VITRI_LuuMuc", ("@iUserName", Nguoi), ("@iLoai", r.Loai), ("@iRefId", r.RefId), ("@iLAT", r.Lat), ("@iLON", r.Lon), ("@iDiaChi", r.DiaChi), ("@iBanKinhM", r.BanKinhM), ("@iXoa", r.Xoa))[0].FirstOrDefault());
        public BaseResponse<object> ViTriLuu(ViTriLuuReq r) => Bat(() => GoiY(Sp("sp_VITRI_Luu", ("@iUserName", Nguoi), ("@iLoai", r.Loai), ("@iLAT", r.Lat), ("@iLON", r.Lon), ("@iTen", r.Ten), ("@iDiaChi", r.DiaChi), ("@iBanKinhM", r.BanKinhM))));
        public BaseResponse<object> DuyetLay(Guid congViecId) => Bat(() => Sp("sp_QCV_DUYETHT_Lay", ("@iCongViecId", congViecId), ("@iUserName", Nguoi))[0].FirstOrDefault());
        // 10/12/2026: đổi người duyệt hoàn thành — trước đây SP không kiểm người gọi (ai cũng gán được, kể cả tự gán mình làm người duyệt rồi duyệt nhanh).
        // Nay chỉ người liên quan việc, cùng tập với sp_QCV_DatUuTien: quản trị (fn_QCV_LaQuanTri) · người tạo · người thực hiện · người được chuyển xử lý ·
        // chủ trì dự án · quản lý trực tiếp / quản lý được uỷ quyền của người thực hiện.
        public BaseResponse<object> DuyetGan(DuyetHtReq r) => !DuocSuaViec(r.CongViecId)
            ? new BaseResponse<object> { Error = true, Message = "Bạn không có quyền đổi người duyệt hoàn thành của việc này (chỉ người giao việc, người thực hiện, người được chuyển xử lý, quản lý hoặc chủ trì dự án)." }
            : Bat(() => Sp("sp_QCV_DUYETHT_Gan", ("@iCongViecId", r.CongViecId), ("@iNguoiDuyetId", r.NguoiDuyetId is Guid g && g != Guid.Empty ? g : null), ("@iUserName", Nguoi))[0].FirstOrDefault());
        public BaseResponse<object> DuyetGhiGio(DuyetHtReq r) => Bat(() => Sp("sp_QCV_DUYETHT_GhiGio", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi), ("@iSoGio", r.SoGio ?? 0m), ("@iNoiDung", r.NoiDung), ("@iLAT", r.Lat), ("@iLON", r.Lon))[0].FirstOrDefault());
        // Người đăng nhập là người duyệt hoàn thành (được chọn hoặc mặc định) của việc — dùng trong QUANLYCONGVIECService (quyền chuyển Hoàn thành)
        // 01/12/2026: đọc qua SqlConnection riêng (KHÔNG qua thư viện DATABASECONNECT — thư viện đó lỗi khi SP danh sách trả thêm cột này)
        public Dictionary<Guid, (string? Ten, bool SuyRa)> NguoiDuyetHT(IEnumerable<Guid> congViecIds)
        {
            var kq = new Dictionary<Guid, (string? Ten, bool SuyRa)>();
            var ids = congViecIds?.Distinct().ToList() ?? new List<Guid>();
            if (ids.Count == 0) return kq;
            foreach (var d in Sp("sp_QCV_NguoiDuyetHT_TheoDs", ("@iIds", string.Join(",", ids)))[0])
                if (d.TryGetValue("CongViecId", out var id) && id is Guid g)
                    kq[g] = (d.TryGetValue("NguoiDuyetHT", out var ten) ? ten as string : null, d.TryGetValue("IsDuyetHTSuyRa", out var s) && s is bool b && b);
            return kq;
        }
        // 02/12/2026: các việc (chưa hoàn thành) mà người đăng nhập có quyền duyệt — fn_QCV_CoQuyenDuyet, đọc riêng như NguoiDuyetHT
        public HashSet<Guid> CoQuyenDuyet(IEnumerable<Guid> congViecIds) => CoQuyenVaSanSang(congViecIds).Quyen;
        // 02/12/2026: cùng SP, thêm SanSangHT = đủ điều kiện như sp_QCV_DUYETHT_DuyetNhanh (AssignTo = tôi, có quyền, đã sẵn sàng)
        public (HashSet<Guid> Quyen, HashSet<Guid> SanSangHT, HashSet<Guid> SanSangXN) CoQuyenVaSanSang(IEnumerable<Guid> congViecIds)
        {
            var quyen = new HashSet<Guid>(); var san = new HashSet<Guid>(); var xn = new HashSet<Guid>();
            var ids0 = congViecIds?.Distinct().ToList() ?? new List<Guid>();
            if (ids0.Count == 0) return (quyen, san, xn);
            foreach (var d in Sp("sp_QCV_CoQuyenDuyet_TheoDs", ("@iIds", string.Join(",", ids0)), ("@iUserName", Nguoi))[0])
            {
                if (!(d.TryGetValue("CongViecId", out var id) && id is Guid g)) continue;
                if (d.TryGetValue("CoQuyenDuyet", out var q) && q is bool b && b) quyen.Add(g);
                if (d.TryGetValue("SanSangHT", out var s) && s is bool b2 && b2) san.Add(g);
                if (d.TryGetValue("SanSangXN", out var x) && x is bool b3 && b3) xn.Add(g);   // 03/12/2026
            }
            return (quyen, san, xn);
        }
        private HashSet<Guid> CoQuyenDuyetCu(IEnumerable<Guid> congViecIds)
        {
            var kq = new HashSet<Guid>();
            var ids = congViecIds?.Distinct().ToList() ?? new List<Guid>();
            if (ids.Count == 0) return kq;
            foreach (var d in Sp("sp_QCV_CoQuyenDuyet_TheoDs", ("@iIds", string.Join(",", ids)), ("@iUserName", Nguoi))[0])
                if (d.TryGetValue("CongViecId", out var id) && id is Guid g && d.TryGetValue("CoQuyenDuyet", out var q) && q is bool b && b) kq.Add(g);
            return kq;
        }
        // 01/12/2026: vị trí CÔNG TY (HT_VITRI_MACDINH, Loai = CONGTY) — ưu tiên đơn vị của người đăng nhập; chưa đặt thì null
        public (string Ten, decimal Lat, decimal Lon)? ViTriCongTyMacDinh()
        {
            try
            {
                using var cn = Mo();
                // Chỉ ĐƠN VỊ của người đăng nhập (TAIKHOAN.DonViId; trống thì đơn vị của phòng ban) — không lấy vị trí đơn vị khác
                using var cmd = new SqlCommand(@"DECLARE @dv uniqueidentifier = (SELECT TOP (1) COALESCE(t.DonViId, pb.DonViId) FROM dbo.TAIKHOAN t
                        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0);
                    SELECT TOP (1) Ten, LAT, LON FROM dbo.HT_VITRI_MACDINH
                    WHERE Loai = 'CONGTY' AND LAT IS NOT NULL AND LON IS NOT NULL AND (DonViId = @dv OR (@dv IS NULL AND DonViId IS NULL))
                    ORDER BY NgaySua DESC", cn) { CommandTimeout = 15 };
                cmd.Parameters.AddWithValue("@u", Nguoi);
                using var rd = cmd.ExecuteReader();
                if (!rd.Read()) return null;
                return (rd.IsDBNull(0) ? "Công ty" : rd.GetString(0), rd.GetDecimal(1), rd.GetDecimal(2));
            }
            catch { return null; }
        }
        // ===== 01/12/2026: Xử lý công việc — thao tác nhanh (sp_QCV_XL_*) =====
        public BaseResponse<object> PhanViecDemNhanh(PvDemReq r) => Bat(() => Sp("sp_QCV_PhanViec_DemNhanh", ("@iUserName", Nguoi),
            ("@iPhongBanId", r.PhongBanId), ("@iDuAnId", r.DuAnId), ("@iGiaiDoanId", r.GiaiDoanId), ("@iCongViecTrongGiaiDoanId", r.CongViecTrongGiaiDoanId),
            ("@iTrangThaiId", r.TrangThaiId ?? 0), ("@iTuNgay", r.TuNgay), ("@iDenNgay", r.DenNgay), ("@iNguoiThucHienId", r.NguoiThucHienId), ("@iNguoiKiemTraId", r.NguoiKiemTraId),
            ("@iAssignTo", r.AssignTo), ("@iTextSearch", string.IsNullOrWhiteSpace(r.TextSearch) ? null : r.TextSearch.Trim()), ("@iChuaXacDinh", r.ChuaXacDinh),
            ("@iTab", string.IsNullOrWhiteSpace(r.Tab) ? null : r.Tab.Trim().ToLowerInvariant()), TinhThanh(r))[0].FirstOrDefault());
        // 01/12/2026: mức ưu tiên công việc (1 Thấp, 2 Trung bình, 3 Cao, 4 Khẩn cấp) — sp_QCV_DatUuTien kiểm quyền, ghi lịch sử [UUTIEN]
        // 03/12/2026: tổng số việc từng nhóm (Nhóm theo dự án / người / trạng thái / hạn) trên toàn bộ danh sách đã lọc — sp_QCV_PhanViec_DemNhom
        public BaseResponse<object> PhanViecDemNhom(PvDemReq r) => Bat(() => Sp("sp_QCV_PhanViec_DemNhom", ("@iUserName", Nguoi),
            ("@iPhongBanId", r.PhongBanId), ("@iDuAnId", r.DuAnId), ("@iGiaiDoanId", r.GiaiDoanId), ("@iCongViecTrongGiaiDoanId", r.CongViecTrongGiaiDoanId),
            ("@iTrangThaiId", r.TrangThaiId ?? 0), ("@iTuNgay", r.TuNgay), ("@iDenNgay", r.DenNgay), ("@iNguoiThucHienId", r.NguoiThucHienId), ("@iNguoiKiemTraId", r.NguoiKiemTraId),
            ("@iAssignTo", r.AssignTo), ("@iTextSearch", string.IsNullOrWhiteSpace(r.TextSearch) ? null : r.TextSearch.Trim()), ("@iChuaXacDinh", r.ChuaXacDinh),
            ("@iTab", string.IsNullOrWhiteSpace(r.Tab) ? null : r.Tab.Trim().ToLowerInvariant()), ("@iTrangThai", string.IsNullOrWhiteSpace(r.TrangThai) ? null : r.TrangThai.Trim()),
            ("@iNhomTheo", string.IsNullOrWhiteSpace(r.NhomTheo) ? null : r.NhomTheo.Trim().ToLowerInvariant()), TinhThanh(r))[0]);
        public BaseResponse<object> DatUuTien(Guid congViecId, int muc) => Bat(() => Sp("sp_QCV_DatUuTien", ("@iUserName", Nguoi), ("@iCongViecId", congViecId), ("@iMuc", (byte)Math.Max(0, Math.Min(255, muc))))[0].FirstOrDefault());
        // 01/12/2026: bật / tắt nhận bản tin việc 8h sáng của chính mình (nhan = null: chỉ đọc)
        public BaseResponse<object> BanTinNhan(bool? nhan) => Bat(() => Sp("sp_QCV_BanTin8h_DatNhan", ("@iUserName", Nguoi), ("@iNhan", nhan))[0].FirstOrDefault());
        public BaseResponse<object> BoLocDanhSach(string? manHinh) => Bat(() => { var t = Sp("sp_BOLOC_DanhSach", ("@iUserName", Nguoi), ("@iManHinh", manHinh)); var q = t.ElementAtOrDefault(1)?.FirstOrDefault(); return new { DanhSach = t.ElementAtOrDefault(0), LaQuanTri = q?["LaQuanTri"], CoPhongBan = q?["CoPhongBan"] }; });
        public BaseResponse<object> BoLocLuu(BoLocReq r) => Bat(() => Sp("sp_BOLOC_Luu", ("@iUserName", Nguoi), ("@iId", r.Id is Guid g && g != Guid.Empty ? g : null), ("@iManHinh", r.ManHinh), ("@iTen", r.Ten), ("@iDuLieu", r.DuLieu), ("@iPhamVi", (byte)Math.Max(0, Math.Min(2, r.PhamVi))))[0].FirstOrDefault());
        public BaseResponse<object> BoLocXoa(Guid id) => Bat(() => Sp("sp_BOLOC_Xoa", ("@iUserName", Nguoi), ("@iId", id))[0].FirstOrDefault());
        public BaseResponse<object> XlChiTiet(Guid congViecId) => Bat(() => { var t = Sp("sp_QCV_XL_ChiTiet", ("@iUserName", Nguoi), ("@iCongViecId", congViecId)); return new { Quyen = t.ElementAtOrDefault(0)?.FirstOrDefault(), BinhLuan = t.ElementAtOrDefault(1), GioCuaToi = t.ElementAtOrDefault(2) }; });
        public BaseResponse<object> XlCapNhat(XlReq r) => Bat(() => Sp("sp_QCV_XL_CapNhatNhanh", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iDenNgay", r.DenNgay?.Date), ("@iNguoiThucHienId", r.NguoiThucHienId is Guid a && a != Guid.Empty ? a : null), ("@iAssignTo", r.AssignTo is Guid b && b != Guid.Empty ? b : null), ("@iBoAssign", r.BoAssign), ("@iTuNgay", r.TuNgay?.Date))[0].FirstOrDefault());
        public BaseResponse<object> XlThemChiTiet(XlReq r) => Bat(() => Sp("sp_QCV_XL_ThemChiTiet", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iTen", r.NoiDung), ("@iSoGio", r.SoGio), ("@iNgay", r.Ngay?.Date), ("@iXong", r.Xong), ("@iWeight", r.Weight), ("@iPriority", r.Priority), ("@iDung", r.Dung), ("@iIsOT", r.IsOT), ("@iLyDoOT", r.LyDoOT), ("@iLat", r.Lat), ("@iLon", r.Lon))[0].FirstOrDefault());
        public BaseResponse<object> XlTrinhDuyet(XlReq r) => Bat(() => Sp("sp_QCV_XL_TrinhDuyet", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iKetQua", r.NoiDung))[0].FirstOrDefault());
        public BaseResponse<object> ViecConDaXoa(KlReq r) => Bat(() =>
        {
            var lenh = (r.Lenh ?? "ds").Trim().ToLowerInvariant();
            if (lenh != "ds" && lenh != "phuchoi") throw new Exception("Lệnh không hợp lệ.");   // «luu» chỉ gọi nội bộ lúc xoá
            return (object?)Sp("sp_QCV_ViecCon_DaXoa", ("@iUserName", Nguoi), ("@iLenh", lenh), ("@iCongViecId", r.CongViecId), ("@iIds", r.DuLieu)).FirstOrDefault();
        });
        public BaseResponse<object> XlXoaChiTiet(XlReq r) => Bat(() => Sp("sp_QCV_XL_XoaChiTiet", ("@iUserName", Nguoi), ("@iChiTietId", r.ChiTietId))[0].FirstOrDefault());
        public BaseResponse<object> XlKetQua(XlReq r) => Bat(() => Sp("sp_QCV_XL_KetQua", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iKetQua", r.NoiDung))[0].FirstOrDefault());
        public BaseResponse<object> XlDoiTrangThai(XlReq r) => Bat(() => Sp("sp_QCV_XL_DoiTrangThai", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iTrangThaiId", r.TrangThaiId))[0].FirstOrDefault());
        // Đính kèm: kiểm quyền (SP, @iTep NULL) → chuyển tệp từ Files/Temp/UploadFile/{thư mục} sang Files/QUANLYCONGVIEC/{Id} (như PopupDetail) → ghi dòng tệp (SP)
        public BaseResponse<object> XlDinhKem(XlReq r) => Bat(() =>
        {
            if (!Guid.TryParse(r.NoiDung, out var thuMuc)) throw new Exception("Thư mục tải lên không hợp lệ.");   // chỉ nhận GUID → không đi ra ngoài thư mục tạm
            Sp("sp_QCV_XL_DinhKem", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iTep", null));
            var tep = MODELS.COMMON.CommonFunc.UploadData(r.CongViecId, _env.WebRootPath, "QUANLYCONGVIEC", r.NoiDung!.Trim()) ?? new List<MODELS.BASE.MODELTepDinhKem>();
            if (tep.Count == 0) throw new Exception("Không nhận được tệp nào.");
            var json = System.Text.Json.JsonSerializer.Serialize(tep.Select(t => new { t.Id, t.TenFile, t.TenMoRong, DoLon = t.DoLon ?? 0, t.Url }));
            var kq = Sp("sp_QCV_XL_DinhKem", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iTep", json))[0].FirstOrDefault();
            return new { SoTep = kq?["SoTep"], Tep = tep.Select(t => new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url }) };
        });
        public BaseResponse<object> TongQuanCaNhan(DateTime? thang, string? userName = null) => Bat(() => (object)Sp("sp_QCV_TongQuan_CaNhan", ("@iUserName", string.IsNullOrWhiteSpace(userName) ? Nguoi : userName.Trim()), ("@iThang", thang?.Date)));
        // 12/12/2026 khuya — SQL DOCUMENTS/CongViec/qcv_tongquan_canhan_dsnguoi_12-12.sql (chỉ đọc)
        public BaseResponse<object> TongQuanCaNhanDsNguoi(DateTime? thang) => Bat(() => (object)Sp("sp_QCV_TongQuan_CaNhan_DsNguoi", ("@iThang", thang?.Date)));
        // 11/12/2026 — «Mô tả smartbee» 1.1 tab «Việc đơn vị»: phạm vi CONGTY (toanCongTy do BE tính) / PHONG (nhân viên quản lý trực tiếp) / DUAN (chủ trì, quản lý chấm công). SQL DOCUMENTS/CongViec/qcv_tongquan_donvi_11-12.sql
        // 11/12/2026 hình mẫu 1.1.2 «Tổng quan – Leader dự án» (SQL DOCUMENTS/CongViec/qcv_tongquan_duan_11-12.sql)
        // 11/12/2026 hình mẫu 1.1.3 «Tổng quan – Quản lý dự án» (SQL DOCUMENTS/CongViec/qcv_tongquan_qlda_11-12.sql)
        // 11/12/2026 hình mẫu 1.1.4 «Tổng quan – Trưởng phòng» (SQL DOCUMENTS/CongViec/qcv_tongquan_phong_11-12.sql)
        public BaseResponse<object> TongQuanPhong(DateTime? tuNgay, DateTime? denNgay, Guid? duAnId) => Bat(() => (object)Sp("sp_QCV_TongQuan_Phong", ("@iUserName", Nguoi), ("@iTuNgay", tuNgay?.Date), ("@iDenNgay", denNgay?.Date), ("@iDuAnId", duAnId)));
        // 11/12/2026 hình mẫu 1.1.5 «Tổng quan – Toàn công ty (Ban Giám đốc)» (SQL DOCUMENTS/CongViec/qcv_tongquan_congty_11-12.sql)
        public BaseResponse<object> TongQuanCongTy(DateTime? tuNgay, DateTime? denNgay, bool toanCongTy) => Bat(() => (object)Sp("sp_QCV_TongQuan_CongTy", ("@iUserName", Nguoi), ("@iTuNgay", tuNgay?.Date), ("@iDenNgay", denNgay?.Date), ("@iToanCongTy", toanCongTy)));
        public BaseResponse<object> TongQuanQLDA(DateTime? tuNgay, DateTime? denNgay, bool toanCongTy, Guid? loaiDuAnId, Guid? duAnId, Guid? leaderId) => Bat(() => (object)Sp("sp_QCV_TongQuan_QLDA", ("@iUserName", Nguoi), ("@iTuNgay", tuNgay?.Date), ("@iDenNgay", denNgay?.Date), ("@iToanCongTy", toanCongTy), ("@iLoaiDuAnId", loaiDuAnId), ("@iDuAnId", duAnId), ("@iLeaderId", leaderId)));
        public BaseResponse<object> TongQuanDuAn(Guid duAnId, DateTime? tuNgay, DateTime? denNgay, bool toanCongTy) => Bat(() => (object)Sp("sp_QCV_TongQuan_DuAn", ("@iUserName", Nguoi), ("@iDuAnId", duAnId), ("@iTuNgay", tuNgay?.Date), ("@iDenNgay", denNgay?.Date), ("@iToanCongTy", toanCongTy)));
        public BaseResponse<object> TongQuanDonVi(DateTime? thang, string? phamVi, Guid? ma, bool toanCongTy) => Bat(() => (object)Sp("sp_QCV_TongQuan_DonVi", ("@iUserName", Nguoi), ("@iThang", thang?.Date), ("@iPhamVi", phamVi), ("@iMa", ma), ("@iToanCongTy", toanCongTy)));
        public BaseResponse<object> QldaTongQuan(int? nam, bool toanBo, bool xemTien, Guid? loaiDuAnId, string? trangThai, Guid? phongBanId, string? phamVi = null) => Bat(() => (object)Sp("sp_QLDA_TongQuan", ("@iUserName", Nguoi), ("@iNam", nam), ("@iToanBo", toanBo), ("@iXemTien", xemTien), ("@iLoaiDuAnId", loaiDuAnId), ("@iTrangThai", trangThai), ("@iPhongBanId", phongBanId), ("@iPhamVi", string.IsNullOrWhiteSpace(phamVi) ? null : phamVi)));   // 11/12 khuya: «Xem theo»
        public BaseResponse<object> QldaDanhSach(DateTime? tuNgay, DateTime? denNgay, bool toanBo, bool xemTien, string? tuKhoa, Guid? phongBanId, Guid? nguoiPhuTrachId) => Bat(() => (object)Sp("sp_QLDA_DanhSach", ("@iUserName", Nguoi), ("@iTuNgay", tuNgay), ("@iDenNgay", denNgay), ("@iToanBo", toanBo), ("@iXemTien", xemTien), ("@iTuKhoa", tuKhoa), ("@iPhongBanId", phongBanId), ("@iNguoiPhuTrachId", nguoiPhuTrachId)));
        public BaseResponse<object> QldaBaoCaoThongKe(string? lenh, Guid? duAnId, DateTime? tuNgay, DateTime? denNgay, string? loai, string? trangThai, string? tuKhoa, bool toanBo, bool xemTien, bool xemBaoCao)
        {
            lenh = (lenh ?? "").ToLowerInvariant(); if (lenh != "baocao" && lenh != "thongke") lenh = "tonghop";
            return Bat(() => (object)Sp("sp_QLDA_BaoCaoThongKe", ("@iUserName", Nguoi), ("@iLenh", lenh), ("@iToanBo", toanBo), ("@iXemTien", xemTien), ("@iXemBaoCao", xemBaoCao),
                ("@iDuAnId", duAnId is Guid g && g != Guid.Empty ? g : null), ("@iTuNgay", tuNgay), ("@iDenNgay", denNgay),
                ("@iLoai", string.IsNullOrWhiteSpace(loai) ? null : loai), ("@iTrangThai", string.IsNullOrWhiteSpace(trangThai) ? null : trangThai), ("@iTuKhoa", tuKhoa)));
        }
        public BaseResponse<object> QldaThongTinThem(string lenh, Guid duAnId, string? dichVu, Guid? phongBanId) => Bat(() => (object)Sp("sp_QLDA_ThongTinThem", ("@iUserName", Nguoi), ("@iLenh", lenh == "luu" ? "luu" : "doc"), ("@iDuAnId", duAnId), ("@iDichVu", dichVu), ("@iPhongBanId", phongBanId)));
        public BaseResponse<object> ChotKy(KlReq r) => Bat(() => (object)Sp("sp_QCV_CHOTKY", ("@iUserName", Nguoi), ("@iLenh", r.Lenh), ("@iDuLieu", r.DuLieu)));
        public BaseResponse<object> DonViec(KlReq r, bool quyen) => Bat(() => (object)Sp("sp_QCV_DonViec", ("@iUserName", Nguoi), ("@iLenh", r.Lenh), ("@iQuyen", quyen), ("@iDuLieu", r.DuLieu)));   // 14/12/2026: ds · xoa · nhac · lo · phuchoi — phạm vi kiểm trong SP
        public BaseResponse<object> ConLai(KlReq r) => Bat(() => (object)Sp("sp_QCV_ConLai", ("@iUserName", Nguoi), ("@iLenh", r.Lenh), ("@iDuLieu", r.DuLieu)));   // 13/12/2026: toi · nhom · ds · homqua — phạm vi kiểm trong SP
        public BaseResponse<object> ThuVien(KlReq r, bool quanTri) => Bat(() => (object)Sp("sp_DUAN_CongViecMau", ("@iUserName", Nguoi), ("@iLenh", r.Lenh), ("@iQuanTri", quanTri), ("@iCongViecId", r.CongViecId), ("@iDuLieu", r.DuLieu)));
        public BaseResponse<object> KhoiLuong(KlReq r) => Bat(() => (object)Sp("sp_QCV_KHOILUONG", ("@iUserName", Nguoi), ("@iLenh", r.Lenh), ("@iCongViecId", r.CongViecId), ("@iDuLieu", r.DuLieu)));
        public BaseResponse<object> XlGhiGio(XlReq r) => Bat(() => Sp("sp_QCV_XL_GhiGio", ("@iUserName", Nguoi), ("@iCongViecId", r.CongViecId), ("@iSoGio", r.SoGio), ("@iNgay", r.Ngay?.Date), ("@iNoiDung", r.NoiDung), ("@iIsOT", r.IsOT))[0].FirstOrDefault());
        public bool LaNguoiDuyet(Guid congViecId)
        {
            try { var d = Sp("sp_QCV_DUYETHT_Lay", ("@iCongViecId", congViecId), ("@iUserName", Nguoi))[0].FirstOrDefault(); return d != null && d["LaNguoiDuyet"] is bool b && b; }
            catch { return false; }   // bảng phụ chưa có (chưa chạy phase22) → giữ quy tắc cũ
        }
        // Duyệt nhanh không mở chi tiết: sp kiểm đủ điều kiện (quyền, chi tiết xong, kiểm thử đạt) rồi chuyển Hoàn thành + ghi giờ người duyệt
        // 06/12/2026: chấm sao công việc (tập 1 = sao + quyền + bảng quy đổi, tập 2 = lịch sử)
        private static object SaoKq(List<List<Dictionary<string, object?>>> t) => new { Sao = t.ElementAtOrDefault(0)?.FirstOrDefault(), LichSu = t.ElementAtOrDefault(1) ?? new() };
        // SP lồng nhau có thể trả nhiều tập → tập CUỐI là danh sách nhận diện
        public BaseResponse<object> NhanDien(NhanDienReq r) => Bat(() => Sp("sp_QCV_NhanDien", ("@iUserName", Nguoi), ("@iThaoTac", r.Lenh), ("@iIds", r.Ids), ("@iCongViecId", r.CongViecId), ("@iMuc", r.Muc)).LastOrDefault() ?? new());
        public BaseResponse<object> SaoLay(Guid congViecId) => Bat(() => SaoKq(Sp("sp_QCV_SAO_Lay", ("@iCongViecId", congViecId), ("@iUserName", Nguoi))));
        public BaseResponse<object> SaoLuu(SaoReq r) => Bat(() => SaoKq(Sp("sp_QCV_SAO_Luu", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi), ("@iThaoTac", r.ThaoTac),
            ("@iDoKho", r.DoKho), ("@iKetQua", r.KetQua), ("@iNhanXet", r.NhanXet), ("@iLyDo", r.LyDo), ("@iLichSuId", r.LichSuId))));
        public BaseResponse<object> DuyetNhanh(DuyetHtReq r) => Bat(() => Sp("sp_QCV_DUYETHT_DuyetNhanh", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi), ("@iSoGio", r.SoGio), ("@iNoiDung", r.NoiDung), ("@iLAT", r.Lat), ("@iLON", r.Lon),
            (r.NgayHoanThanh.HasValue ? "@iNgayHoanThanh" : null, r.NgayHoanThanh?.Date))[0].FirstOrDefault());   // 11/12/2026: chỉ gửi khi có (SP cũ vẫn chạy)
        public BaseResponse<object> SuaNgayHT(SuaNgayHtReq r) => Bat(() => Sp("sp_QCV_SuaNgayHoanThanh", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi), ("@iNgay", r.Ngay?.Date), ("@iLyDo", r.LyDo), ("@iChiKiem", r.ChiKiem))[0].FirstOrDefault());   // 11/12/2026
        public BaseResponse<object> TraLai(DuyetHtReq r) => Bat(() => Sp("sp_QCV_DUYETHT_TraLai", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi), ("@iLyDo", r.NoiDung))[0].FirstOrDefault());
        // Hộp duyệt › Duyệt mới: xác nhận công việc mới giao (cùng quy tắc Update của QUANLYCONGVIECService)
        public BaseResponse<object> DuyetMoiCuaToi() => Bat(() => Sp("sp_QCV_DUYET_MoiCuaToi", ("@iUserName", Nguoi))[0]);
        public BaseResponse<object> DuyetMoi(DuyetHtReq r) => Bat(() => Sp("sp_QCV_DUYET_Moi", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi))[0].FirstOrDefault());
        // Chi tiết bên trong việc chính (Hộp duyệt › mở rộng dòng): dòng chi tiết + việc con
        public BaseResponse<object> DuyetChiTiet(Guid congViecId) => Bat(() => Sp("sp_QCV_DUYETHT_ChiTiet", ("@iCongViecId", congViecId), ("@iUserName", Nguoi))[0]);
        // Giờ việc chi tiết — chỉ việc đang chuyển xử lý (AssignTo) cho tôi; duyệt qua sp_DUAN_GIOCONG_Duyet sẵn có
        public BaseResponse<object> GioCuaToi() => Bat(() => Sp("sp_QCV_DUYET_GioCuaToi", ("@iUserName", Nguoi))[0]);
        public BaseResponse<object> GioNhanh(DuyetHtReq r) => Bat(() => Sp("sp_QCV_DUYET_GioNhanh", ("@iUserName", Nguoi), ("@iIds", r.Ids), ("@iDuyet", r.Duyet), ("@iLyDo", r.NoiDung))[0].FirstOrDefault());
        // Kiểm thử · lỗi (Hộp duyệt): theo chuỗi TrangThaiXuLyId sẵn có; bước xử lý gọi nguyên SP gốc (PassTest/TraLoiTest/CapNhatFix/GuiLaiTest)
        public BaseResponse<object> TestCuaToi() => Bat(() => Sp("sp_QCV_DUYET_TestCuaToi", ("@iUserName", Nguoi))[0]);
        public BaseResponse<object> TestXuLy(DuyetHtReq r) => Bat(() => Sp("sp_QCV_DUYET_TestXuLy", ("@iLoiId", r.CongViecId), ("@iUserName", Nguoi), ("@iThaoTac", r.ThaoTac), ("@iNoiDung", r.NoiDung), ("@iSoGio", r.SoGio.HasValue ? (double?)Convert.ToDouble(r.SoGio.Value) : null))[0].FirstOrDefault());
        // Đếm 4 ngăn hộp duyệt cho badge trên tab "Chờ tôi duyệt"
        public BaseResponse<object> DemCuaToi() => Bat(() => Sp("sp_QCV_DUYET_DemCuaToi", ("@iUserName", Nguoi))[0].FirstOrDefault());
        // @nhắc tên trong bình luận: Ids = Id tài khoản được nhắc (phẩy), NoiDung = chữ thuần → thông báo chuông (sp_QCV_BinhLuan_ThongBao, phase24)
        // Tập 2 (phase24c) = UserName người nhận → controller đẩy SignalR cho khung Nhắc việc hiện ngay. SP cũ chưa có tập 2 thì chỉ không đẩy.
        public BaseResponse<BinhLuanKq> BinhLuanThongBao(DuyetHtReq r)
        {
            var res = new BaseResponse<BinhLuanKq>();
            try
            {
                var t = Sp("sp_QCV_BinhLuan_ThongBao", ("@iCongViecId", r.CongViecId), ("@iUserName", Nguoi), ("@iDsNhac", r.Ids), ("@iNoiDung", r.NoiDung));
                var d = t.ElementAtOrDefault(0)?.FirstOrDefault();
                res.Data = new BinhLuanKq
                {
                    SoNhac = d != null && d.TryGetValue("SoNhac", out var a) ? Convert.ToInt32(a ?? 0) : 0,
                    SoTheoDoi = d != null && d.TryGetValue("SoTheoDoi", out var b) ? Convert.ToInt32(b ?? 0) : 0,
                    NguoiNhan = (t.ElementAtOrDefault(1) ?? new()).Select(x => x.TryGetValue("UserName", out var u) ? u?.ToString() : null)
                        .Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x!).Distinct(StringComparer.OrdinalIgnoreCase).ToList()
                };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
        public BaseResponse<object> DuyetCuaToi() => Bat(() => Sp("sp_QCV_DUYETHT_CuaToi", ("@iUserName", Nguoi))[0]);
    }
}

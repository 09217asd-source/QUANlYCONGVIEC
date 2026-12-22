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

namespace REPONSITORY.DUAN.BAOCAOMAU
{
    // 04/12/2026 — màn bổ sung theo hình mẫu thư mục Drive «Smartbee» (DOCUMENTS/RaSoat_HinhDrive_04-12.md).
    // SQL: DOCUMENTS/DuAn/baocao_mau_hinhdrive_04-12.sql (DEV + PROD giống hệt). Quyền màn kiểm ở controller có sẵn;
    // SP kiểm thêm: sửa/xoá chỉ người lập hoặc quản trị (fn_QCV_LaQuanTri); báo cáo cá nhân mặc định là chính mình.
    public class BaoCaoMauRequest
    {
        public string? ThaoTac { get; set; }
        public string? Json { get; set; }
    }

    public interface IBaoCaoMauService
    {
        BaseResponse<object> KichBanTest(BaoCaoMauRequest r);
        BaseResponse<object> BaoCaoTienDo(BaoCaoMauRequest r);
        BaseResponse<object> BaoCaoCaNhan(BaoCaoMauRequest r);
        BaseResponse<object> DuAnCuaToi(BaoCaoMauRequest r);
        BaseResponse<object> TheoDoiPhanCong(BaoCaoMauRequest r);
        BaseResponse<object> TinhTrangPhongBan(BaoCaoMauRequest r);
        BaseResponse<object> DienBienViec(BaoCaoMauRequest r);
        BaseResponse<object> ChiTietNhomViec(BaoCaoMauRequest r);
        BaseResponse<object> DsNguoiChon();
        BaseResponse<object> BanLamViecTongHop(BaoCaoMauRequest r);
        BaseResponse<object> BanLamViecDashboard(BaoCaoMauRequest r);
        BaseResponse<object> HoSoChung(BaoCaoMauRequest r);
        BaseResponse<object> ViecTheoDuAn(BaoCaoMauRequest r);
        BaseResponse<object> TheoHan(BaoCaoMauRequest r);
        BaseResponse<object> LuuTru(BaoCaoMauRequest r, bool ghi);
        BaseResponse<object> HoSoHan(BaoCaoMauRequest r, bool ghi);   // 11/12: hạn sử dụng hồ sơ (Mô tả smartbee 2.4) — sp_DUAN_HoSo_Han
        BaseResponse<object> HoSoTheoDoi(BaoCaoMauRequest r, bool ghi);   // 07/12: theo dõi hồ sơ dự án + khối lượng lưu trữ theo địa bàn (hình Drive tab «Hồ sơ»)
        BaseResponse<object> DuTruCongTac(BaoCaoMauRequest r);
        BaseResponse<object> TongThuPhieuThu(MODELS.TAICHINH.QUANLYTHU.Requests.PostQuanLyThuGetListPaging r);
        BaseResponse<object> SoQuy(BaoCaoMauRequest r);   // 04/12 lượt 22: Sổ quỹ tiền mặt / ngân hàng (hình Drive «sỗ quỹ»)
        BaseResponse<object> VaiTroDuAn(BaoCaoMauRequest r, bool ghi);   // 05/12 lượt 23: Tester / Code phối hợp / Test phối hợp (hình Drive «DA MỚI»)
        BaseResponse<object> VaiTroDanhMuc(BaoCaoMauRequest r, string thaoTac);   // 09/12: danh mục Vai trò dự án (nhánh con Vị trí việc làm) — sp_DM_DuanVaiTro
        BaseResponse<object> DongGopThem(BaoCaoMauRequest r);   // 05/12 lượt 24: Tổng hợp chi thưởng đóng góp thêm (hình «CN- THUONG»)
    }

    [RegisterClassAsTransient]
    public class BaoCaoMauService : IBaoCaoMauService
    {
        private static readonly HashSet<string> _kbt = new(StringComparer.OrdinalIgnoreCase) { "DS", "CN", "LUU", "KQ", "XOA", "TAOTUCN", "GANTESTER" };
        private static readonly HashSet<string> _bctd = new(StringComparer.OrdinalIgnoreCase) { "DS", "LUU", "XOA", "XEM", "KLCC", "LS" };   // [06/12] XEM: đánh dấu đã xem; KLCC: khối lượng từ chấm công; LS: lịch sử khối lượng (Báo cáo dự án)
        // Đăng ký công tác › dự trù chi phí + người duyệt — SQL DOCUMENTS/DuAn/congtac_dutru_nguoiduyet_04-12.sql
        private static readonly HashSet<string> _dutru = new(StringComparer.OrdinalIgnoreCase) { "DS", "LAY", "LUU", "DUYET" };

        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public BaoCaoMauService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        private List<List<Dictionary<string, object?>>> Goi(string ten, params (string, object?)[] p)
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            using var cmd = new SqlCommand(ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
                all.Add(ds);
            } while (rd.NextResult());
            return all;
        }
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static string ThaoTac(BaoCaoMauRequest r, HashSet<string> hop)
        {
            var t = (r.ThaoTac ?? "DS").Trim().ToUpperInvariant();
            if (!hop.Contains(t)) throw new Exception("Thao tác không hợp lệ.");
            return t;
        }

        public BaseResponse<object> KichBanTest(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_DUAN_KichBanTest", ("@iUserName", Nguoi), ("@iThaoTac", ThaoTac(r, _kbt)), ("@iJson", r.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> BaoCaoTienDo(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_DUAN_BaoCaoTienDo", ("@iUserName", Nguoi), ("@iThaoTac", ThaoTac(r, _bctd)), ("@iJson", r.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> BaoCaoCaNhan(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_BaoCaoCaNhanMau", ("@iUserName", Nguoi), ("@iJson", r.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // «Dự án của tôi» (hình Drive BC cá nhân-3): chủ trì · tham gia · duy trì — SQL DOCUMENTS/DuAn/duan_cuatoi_04-12.sql (chỉ đọc)
        public BaseResponse<object> DuAnCuaToi(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_DuAnCuaToi", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // «Theo dõi phân công» (hình Drive #180): dự án × tháng, R&D, coder chính — SQL DOCUMENTS/DuAn/theodoi_phancong_04-12.sql (chỉ đọc)
        public BaseResponse<object> TheoDoiPhanCong(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_TheoDoiPhanCong", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // «Tình trạng công việc theo phòng ban» (hình Drive NV 1 tong hop / ban CN) — SQL DOCUMENTS/DuAn/tinhtrang_phongban_04-12.sql (chỉ đọc)
        public BaseResponse<object> TinhTrangPhongBan(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_TinhTrangPhongBan", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // «Diễn biến công việc» (hình Drive ban CN / ban TP-QL-GĐ) — SQL DOCUMENTS/DuAn/dienbien_congviec_04-12.sql (chỉ đọc)
        public BaseResponse<object> DienBienViec(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_DienBienViec", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // «Chi tiết công việc theo nhóm việc» (hình Drive NV 2 chi tiet / NV-CN chi tiet) — SQL DOCUMENTS/DuAn/chitiet_nhomviec_04-12.sql (chỉ đọc)
        public BaseResponse<object> ChiTietNhomViec(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_ChiTietNhomViec", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Danh sách người cho ô chọn (họ tên + phòng ban + đơn vị) — SQL DOCUMENTS/HeThong/ds_nguoi_chon_04-12.sql (chỉ đọc)
        public BaseResponse<object> DsNguoiChon()
        {
            try { return Ok(new { B = Goi("dbo.sp_HT_DsNguoiChon", ("@iUserName", Nguoi), ("@iJson", "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Bàn làm việc › thẻ tổng hợp theo hình Drive (chi theo khoản mục, công việc / giải ngân / thu theo quý, việc đang thực hiện, lịch tháng)
        // SQL DOCUMENTS/HeThong/banlamviec_tonghop_04-12.sql (chỉ đọc; số liệu tài chính chỉ trả cho quản trị)
        public BaseResponse<object> BanLamViecTongHop(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_HT_BanLamViec_TongHop", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 05/12/2026 — Bàn làm việc › «Tổng quan công ty» theo hình Drive Dashboard (nhóm 16): ô số có % so với kỳ trước, chi phí 12 tháng
        // theo 3 nhóm, nhân sự nam/nữ. SQL DOCUMENTS/HeThong/banlamviec_dashboard_05-12.sql (chỉ đọc; chỉ quản trị có số)
        public BaseResponse<object> BanLamViecDashboard(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_HT_BanLamViec_Dashboard", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Kho lưu trữ — SQL DOCUMENTS/DuAn/kho_luutru_04-12.sql. Đọc / ghi tách whitelist để BE gắn đúng quyền XEM / CAPNHAT.
        private static readonly HashSet<string> _ltDoc = new(StringComparer.OrdinalIgnoreCase) { "TONG", "HOSO", "PHIEU", "NGUON" };
        private static readonly HashSet<string> _ltGhi = new(StringComparer.OrdinalIgnoreCase) { "KHO_LUU", "KHO_XOA", "PHONG_LUU", "PHONG_XOA", "HOSO_LUU", "HOSO_XOA", "GIAONOP", "HUY", "MUON", "TRA" };
        // 11/12/2026 — «Mô tả smartbee» 2.4: hạn sử dụng hồ sơ dự án (bảng riêng DUAN_HOSO_HAN + lịch sử / phục hồi). SQL DOCUMENTS/DuAn/hoso_hansudung_11-12.sql
        private static readonly HashSet<string> _hanDoc = new(StringComparer.OrdinalIgnoreCase) { "DS", "LS" };
        private static readonly HashSet<string> _hanGhi = new(StringComparer.OrdinalIgnoreCase) { "LUU", "PHUCHOI" };
        public BaseResponse<object> HoSoHan(BaoCaoMauRequest r, bool ghi)
        {
            try { return Ok(new { B = Goi("dbo.sp_DUAN_HoSo_Han", ("@iUserName", Nguoi), ("@iThaoTac", ThaoTac(r ?? new BaoCaoMauRequest(), ghi ? _hanGhi : _hanDoc)), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LuuTru(BaoCaoMauRequest r, bool ghi)
        {
            try { return Ok(new { B = Goi("dbo.sp_HT_LuuTru", ("@iUserName", Nguoi), ("@iThaoTac", ThaoTac(r, ghi ? _ltGhi : _ltDoc)), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 07/12/2026 — Theo dõi hồ sơ dự án (người thực hiện / hạn / trạng thái, lịch sử + phục hồi) + khối lượng lưu trữ theo địa bàn.
        // SQL DOCUMENTS/DuAn/hoso_theodoi_khoiluong_07-12.sql; quyền xét ở BE (HoSoDuAnController.TheoDoi.cs).
        private static readonly HashSet<string> _hstdDoc = new(StringComparer.OrdinalIgnoreCase) { "DS", "LS", "KL-LS", "KL-CV" };   // 07/12: KL-CV mẫu chung «Khối lượng thi công dự án» theo công việc   // 07/12: KL-LS lịch sử bảng khối lượng
        private static readonly HashSet<string> _hstdGhi = new(StringComparer.OrdinalIgnoreCase) { "LUU", "PHUCHOI", "KL-LUU", "KL-PHUCHOI" };
        public BaseResponse<object> HoSoTheoDoi(BaoCaoMauRequest r, bool ghi)
        {
            try { return Ok(new { B = Goi("dbo.sp_DUAN_HoSo_TheoDoi", ("@iUserName", Nguoi), ("@iThaoTac", ThaoTac(r, ghi ? _hstdGhi : _hstdDoc)), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Công việc theo dự án (Tháng/Quý/Năm · Việc của tôi / Tôi chủ trì / Việc cả phòng) — SQL DOCUMENTS/DuAn/baocao_viec_theo_duan_04-12.sql (chỉ đọc)
        public BaseResponse<object> ViecTheoDuAn(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_BaoCaoViecTheoDuAn", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Theo hạn: dự án đang thực hiện / việc đang mở — trễ · sắp tới · còn hạn, so với phòng — SQL DOCUMENTS/DuAn/theohan_duan_viec_04-12.sql (chỉ đọc)
        public BaseResponse<object> TheoHan(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_TheoHan", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Hồ sơ chung 5 tab — SQL DOCUMENTS/DuAn/hoso_chung_5tab_04-12.sql (chỉ đọc)
        public BaseResponse<object> HoSoChung(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_DUAN_HoSoChung", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuTruCongTac(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_DANGKYLICHCONGTAC_DuTru", ("@iUserName", Nguoi), ("@iThaoTac", ThaoTac(r, _dutru)), ("@iJson", r.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Danh sách phiếu thu › dòng «Tổng thu» (hình Drive #72/#155): cùng bộ lọc sp_TAICHINH_QUANLYTHU_GetListPaging, tách TM/CK.
        // SQL DOCUMENTS/TaiChinh/quanlythu_tongthu_04-12.sql (chỉ đọc).
        // Sổ quỹ (hình Drive «sỗ quỹ»): quỹ 1111 / từng TK 1121, tồn luỹ kế — SQL DOCUMENTS/TaiChinh/soquy_tienmat_nganhang_04-12.sql (chỉ đọc)
        public BaseResponse<object> SoQuy(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_TAICHINH_SoQuy", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Dự án › Tester / Code phối hợp / Test phối hợp (hình Drive «DA MỚI») — SQL DOCUMENTS/DuAn/duan_vaitro_tester_phoihop_05-12.sql
        // DOC chỉ đọc; LUU: SP tự kiểm quản trị / người chủ trì / người tạo dự án.
        public BaseResponse<object> VaiTroDuAn(BaoCaoMauRequest r, bool ghi)
        {
            try { return Ok(new { B = Goi("dbo.sp_DUAN_VaiTro", ("@iUserName", Nguoi), ("@iThaoTac", ghi ? "LUU" : "DOC"), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // Danh mục Vai trò dự án (nhánh con Vị trí việc làm) — sp_DM_DuanVaiTro; LUU/XOA tự kiểm quản trị trong SP.
        public BaseResponse<object> VaiTroDanhMuc(BaoCaoMauRequest r, string thaoTac)
        {
            try { return Ok(new { B = Goi("dbo.sp_DM_DuanVaiTro", ("@iUserName", Nguoi), ("@iThaoTac", (thaoTac ?? "DOC").ToUpper()), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // «Tổng hợp chi thưởng đóng góp thêm» theo nhân sự (hình Drive «CN- THUONG») — SQL DOCUMENTS/DuAn/donggop_them_nhansu_05-12.sql (chỉ đọc)
        public BaseResponse<object> DongGopThem(BaoCaoMauRequest r)
        {
            try { return Ok(new { B = Goi("dbo.sp_QCV_DongGopThem", ("@iUserName", Nguoi), ("@iJson", r?.Json ?? "{}")) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TongThuPhieuThu(MODELS.TAICHINH.QUANLYTHU.Requests.PostQuanLyThuGetListPaging r)
        {
            try
            {
                r ??= new();
                var kq = Goi("dbo.sp_TAICHINH_QUANLYTHU_TongThu", ("@iDuAnId", r.DuAnId == Guid.Empty ? null : r.DuAnId), ("@iPhuongThucThanhToan", r.PhuongThucThanhToan),
                    ("@iTuNgay", r.TuNgay), ("@iDenNgay", r.DenNgay), ("@iTextSearch", (r.TextSearch ?? "").Trim()));
                return Ok(kq.FirstOrDefault()?.FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}

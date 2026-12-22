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
using System.Text.Json;

namespace REPONSITORY.QUANLYNHANSU.THUETNCN
{
    // ===== CỔNG JSON CỦA LƯƠNG: Thuế TNCN đầy đủ (30/11/2026, thuetncn_daydu.sql) + Danh sách chuyển khoản (01/12/2026, chuyenkhoan_danhsach.sql) =====
    // Mỗi thao tác = 1 SP sp_HR_TNCN_* nhận @ThamSo (JSON) + @Nguoi, trả 1 cột JSON. Chỉ gọi SP trong danh sách cho phép.
    public interface IThueTncnService
    {
        BaseResponse<object> Goi(string thaoTac, JsonElement thamSo);
    }

    [RegisterClassAsTransient]
    public class ThueTncnService : IThueTncnService
    {
        // thao tác (route) → SP
        private static readonly Dictionary<string, string> SP = new(StringComparer.OrdinalIgnoreCase)
        {
            ["du-lieu"] = "dbo.sp_HR_TNCN_DuLieu",
            ["tinh"] = "dbo.sp_HR_TNCN_Tinh",
            ["sua-dong"] = "dbo.sp_HR_TNCN_SuaDong",
            ["chot"] = "dbo.sp_HR_TNCN_Chot",
            ["mo-chot"] = "dbo.sp_HR_TNCN_MoChot",
            ["npt-danh-sach"] = "dbo.sp_HR_TNCN_NPT_DanhSach",
            ["npt-luu"] = "dbo.sp_HR_TNCN_NPT_Luu",
            ["npt-xoa"] = "dbo.sp_HR_TNCN_NPT_Xoa",
            ["doi-tuong-luu"] = "dbo.sp_HR_TNCN_DoiTuong_Luu",
            ["to-khai"] = "dbo.sp_HR_TNCN_ToKhai",
            ["quyet-toan"] = "dbo.sp_HR_TNCN_QuyetToan",
            // Danh sách chuyển khoản lương / khoản khác theo mẫu ngân hàng (DOCUMENTS/NhanSu/Luong/chuyenkhoan_danhsach.sql) — cùng cổng JSON của Lương
            ["ck-danh-sach"] = "dbo.sp_HR_CHUYENKHOAN_DanhSach",
            ["ck-luu"] = "dbo.sp_HR_CHUYENKHOAN_Luu",
            ["ck-lo"] = "dbo.sp_HR_CHUYENKHOAN_Lo",
            ["ck-xoa"] = "dbo.sp_HR_CHUYENKHOAN_Xoa",
            // Bảng lương gộp theo mẫu (sheet MERGE LUONG) + chi phí nhân sự theo phòng (sheet tong NS theo phong) — bangluong_tonghop_chiphi.sql
            ["bl-tonghop"] = "dbo.sp_HR_BANGLUONG_TongHop",
            ["bt-ds"] = "dbo.sp_HR_LUONG_BatThuong_Doc",   // [05/12] tự động đánh dấu số lương bất thường: DS / LS (đọc) — luong_batthuong_tudong_05-12.sql
            ["bt"] = "dbo.sp_HR_LUONG_BatThuong",           // XACNHAN (số thực tế, ghi lý do) / BOXACNHAN — không đổi số bảng lương
            ["bl-chiphi"] = "dbo.sp_HR_CHIPHI_NhanSuTheoPhong",
            // 06/12/2026 Lương → chi phí dự án (ước tính / tạm tính / đã chi, lịch sử, phục hồi) — DOCUMENTS/DuAn/luong_duan_ghinhan_noisuy_06-12.sql
            ["cpda-ds"] = "dbo.sp_HR_LUONG_ChiPhiDuAn",   // chỉ đọc: DS / CT / THU / LS (kiểm ở Goi)
            ["cpda"] = "dbo.sp_HR_LUONG_ChiPhiDuAn",      // GHI / TUDONG / PHUCHOI / CAUHINH
            // 06/12/2026 Lương đã chi → tự động cảnh báo chi sai (số đã chuyển ≠ phải trả, sửa sau chi, sai công thức / bất thường, trả người đã nghỉ)
            // — DOCUMENTS/NhanSu/Luong/luong_chisai_canhbao_06-12.sql
            ["cs-ds"] = "dbo.sp_HR_LUONG_ChiSai",          // chỉ đọc: DS (kiểm ngay một tháng) / DEM / LS (kiểm ở Goi)
            ["cs"] = "dbo.sp_HR_LUONG_ChiSai",             // XACNHAN / BOXACNHAN / TUDONG — không đổi số bảng lương
            ["tt-ds"] = "dbo.sp_HR_TruyThu_CuoiNam",      // truy thu cuối năm theo trừ điểm KPI — chỉ đọc: DS / LS (kiểm ở Goi)
            ["tt"] = "dbo.sp_HR_TruyThu_CuoiNam",         // GOIY / SUA / DUYET / BO / TRALAI / PHUCHOI — SP tự kiểm kế toán (Duyệt Lương) / ceo
            ["ot-ds"] = "dbo.sp_HR_OT_DanhSach",   // 11/12/2026 Tiền lương › Nhập giờ công OT (chỉ đọc; giờ OT theo luồng Quản lý công việc) — DOCUMENTS/NhanSu/Luong/luong_giocong_ot_11-12.sql
            ["tong-thu-nhap"] = "dbo.sp_HR_Luong_TongThuNhap",   // 06/12/2026 Chấm công – Thu nhập › Tổng thu nhập (chỉ đọc) — DOCUMENTS/NhanSu/Luong/luong_tongthunhap_06-12.sql
            // Sổ lương: sửa ô có đánh dấu + phục hồi — DOCUMENTS/NhanSu/Luong/soluong_dieuchinh_01-12.sql
            ["sl-dc-ds"] = "dbo.sp_HR_SOLUONG_DieuChinh_DS",
            ["sl-dc-luu"] = "dbo.sp_HR_SOLUONG_DieuChinh_Luu",
            ["sl-dc-phuchoi"] = "dbo.sp_HR_SOLUONG_DieuChinh_PhucHoi",
            // Thông tin nhân sự & chế độ lương xem/sửa ngay trên Sổ lương — luong_congthuc_dauvao_01-12.sql
            ["sl-chedo"] = "dbo.sp_HR_SOLUONG_CheDo",
            ["sl-chedo-luu"] = "dbo.sp_HR_SOLUONG_CheDo_Luu",
            // Vết hồ sơ nhân sự cho lương (tab «Lương hằng tháng») — vet_nhansu_01-12.sql
            ["ns-vet"] = "dbo.sp_HR_NhanSu_VetLuong",
            // Sửa giờ công trên trang Thống kê giờ công / làm thêm giờ, có lịch sử + số gốc — giocong_dieuchinh_01-12.sql
            ["gc-dc-ds"] = "dbo.sp_HR_GioCong_DieuChinh_DS",
            ["gc-dc-ls"] = "dbo.sp_HR_GioCong_DieuChinh_LichSu",
            ["gc-dc-luu"] = "dbo.sp_HR_GioCong_DieuChinh_Luu",
            ["gc-dc-ct"] = "dbo.sp_HR_GioCong_DieuChinh_ChiTiet",
            // Bảng chung «Xếp lương theo thang bậc» — bangxepluong_thangbac_01-12.sql
            ["xl-thangbac"] = "dbo.sp_HR_BangXepLuong_ThangBac",
            ["qt-thamnien"] = "dbo.sp_HR_QuaTrinhThamNien",        // bảng chung Quá trình thâm niên — quatrinh_thamnien_01-12.sql
            ["qt-nhap"] = "dbo.sp_HR_QuaTrinhThamNien_Nhap",
            ["qt-chucvu"] = "dbo.sp_HR_QuaTrinhThamNien_ChucVu",
            ["gc-tk"] = "dbo.sp_HR_SOLUONG_GioCong",
            ["sl-dc-ls"] = "dbo.sp_HR_SOLUONG_DieuChinh_LichSu",
            ["lk-ds"] = "dbo.sp_HR_SOLUONG_LuongKhoan",
            ["ns-chitra"] = "dbo.sp_HR_LuongDonViChiTra",
            ["bd-thang"] = "dbo.sp_HR_BienDong_NhanSu",              // biến động nhân sự + sửa tham số trong kỳ — biendong_taingay_01-12.sql
            ["ns-taingay"] = "dbo.sp_HR_NhanSu_TaiNgay",              // tham số tính lương của 1 người tại ngày bất kỳ            // đơn vị chi trả khác theo tháng — donvi_chitra_01-12.sql
            ["ns-chitra-luu"] = "dbo.sp_HR_LuongDonViChiTra",             // lương khoán đã lưu cho Sổ lương — soluong_luongkhoan_ds_01-12.sql      // lịch sử từng lần sửa ô + comment — soluong_dieuchinh_lichsu_01-12.sql
            ["ns-dot"] = "dbo.sp_HR_NhanSu_DotLamViec",               // đợt làm việc (nghỉ / vào lại) — DOCUMENTS/NhanSu/dotlamviec_nghi_vaolai_01-12.sql
            ["ns-dot-luu"] = "dbo.sp_HR_NhanSu_DotLamViec",                 // giờ công / OT = sp_ThongKe_SoGioCongNhanVien — soluong_giocong_sp_01-12.sql
            ["tbl-cv"] = "dbo.sp_HR_ThangBangLuong_ChucVu",          // thang ↔ nhiều chức vụ — thangbangluong_chucvu_01-12.sql
            ["tbl-cv-luu"] = "dbo.sp_HR_ThangBangLuong_ChucVu",   // gắn chức vụ dòng quá trình với DM_CHUCVU       // nhập sheet ÁP THÂM NIÊN 2026 (Ghi 0 = xem trước)
            ["mlcs-luu"] = "dbo.sp_HR_MucLuongCoSo_Luu",
            ["ns-donvi"] = "dbo.sp_HR_SOLUONG_DonVi",
            ["tbl-luu"] = "dbo.sp_HR_ThangBangLuong_CapNhat",
            ["tbl-ad"] = "dbo.sp_HR_ThangBangLuong_ApDung",    // sửa thang → lan quá trình bậc / tham số / bảng lương (Ghi 0 xem trước, 1 lưu) — thangbangluong_apdung_landoi_01-12.sql
            ["tbl-ls"] = "dbo.sp_HR_ThangBangLuong_LichSu",
            ["tbl-ph"] = "dbo.sp_HR_ThangBangLuong_PhucHoi",
            ["qt-luongcb"] = "dbo.sp_HR_QuaTrinhThamNien_LuongCB",   // Lương CB (E) theo giai đoạn Quá trình thâm niên ↔ Mức lương sheet Lương chính thức (lưu vết + phục hồi) — quatrinh_luongcb_lienket_01-12.sql
            ["sl-ghibl"] = "dbo.sp_HR_SOLUONG_GhiBangLuong",
            ["sl-chitra-ds"] = "dbo.sp_HR_LUONG_KyChiTra",   // kỳ lương đã chi trả: xem trạng thái (đọc) — luong_ky_chitra_khoa_01-12.sql
            ["sl-chitra"] = "dbo.sp_HR_LUONG_KyChiTra",
            ["qt-dongbo"] = "dbo.sp_HR_LUONG_DongBoQuaTrinh",
            ["ns-taikhoan-ds"] = "dbo.sp_HR_NHANSU_TaiKhoanNH_Doc",   // tài khoản ngân hàng nhận lương: DS / LS (đọc) — nhansu_taikhoan_nganhang_02-12.sql
            ["ns-taikhoan"] = "dbo.sp_HR_NHANSU_TaiKhoanNH",
            ["qt-them-goiy"] = "dbo.sp_HR_QuaTrinhThamNien_Them_Doc",   // thêm dòng Quá trình thâm niên: GOIY / XEM / DS (đọc) — quatrinh_themdong_02-12.sql
            ["qt-them"] = "dbo.sp_HR_QuaTrinhThamNien_Them",            // GHI / PHUCHOI
            ["qt-ns"] = "dbo.sp_HR_QuaTrinhBac_TheoNguoi",             // 03/12: quá trình bậc lương 1 người — tab «Bậc lương & đãi ngộ» ThongTinNhanSu (đọc) — quatrinh_bac_theonguoi_ttns_03-12.sql
            ["tbl-dn-goiy"] = "dbo.sp_HR_ThangBangLuong_DinhNghia_Doc",   // định nghĩa thang: GOIY / DS (đọc) — thangbangluong_dinhnghia_02-12.sql
            ["tbl-dn"] = "dbo.sp_HR_ThangBangLuong_DinhNghia",            // LUU / XOA / PHUCHOI
            ["sl-ghilk-ds"] = "dbo.sp_HR_SOLUONG_GhiLuongKhoan_Doc",   // sửa sheet Lương CTV → lương khoán: DS (đọc) — soluong_ghiluongkhoan_02-12.sql
            ["sl-ghilk"] = "dbo.sp_HR_SOLUONG_GhiLuongKhoan",
            ["nk-luong"] = "dbo.sp_HR_LUONG_NhatKy",                  // nhật ký thay đổi lương chung (đọc) — luong_nhatky_chung_02-12.sql
            ["ns-luong-ds"] = "dbo.sp_HR_NHANSU_Luong_Doc",            // sheet Nhân sự: DS / LS (đọc) — nhansu_luong_sheet_02-12.sql
            ["ns-luong"] = "dbo.sp_HR_NHANSU_Luong",
            ["tlbh-ds"] = "dbo.sp_HR_LUONG_TyLeBH_Doc",               // tỷ lệ trích nộp BH: DS / TAINGAY / LS (đọc) — luong_tyle_baohiem_02-12.sql
            ["tlbh"] = "dbo.sp_HR_LUONG_TyLeBH",                      // LUU / XOA / PHUCHOI                   // NHOM / NGHI / LAMLAI / THEM / PHUCHOI          // GHI / PHUCHOI (+ Quá trình thâm niên, hồ sơ)      // GHI / PHUCHOI → THONGTINNHANSU + HR_NHANSU_DONGBO_LOG   // đồng bộ Quá trình thâm niên ↔ lương khoán ↔ hồ sơ: xem / ghi / phục hồi — luong_dongbo_quatrinh_01-12.sql
            ["tep-ds"] = "dbo.sp_HR_LUONG_TepChiTra_Doc",              // tệp chứng từ đã chi trả: DS / LS / TAI (đọc) — luong_tep_chitra_02-12.sql
            ["tep"] = "dbo.sp_HR_LUONG_TepChiTra",                     // LUU (liên kết Drive / tải lên) / XOA / PHUCHOI / NAP
            ["tv-ds"] = "dbo.sp_HR_THOIVU_ChiTra_Doc",                // chi trả thời vụ: DS / LS / IMPORT·KETHUA xem trước (đọc) — luong_thoivu_chitra_02-12.sql
            ["tv"] = "dbo.sp_HR_THOIVU_ChiTra",                       // LUU / XOA / PHUCHOI / IMPORT·KETHUA ghi / DONGBO_CP (chi phí dự án)
            ["tu-md"] = "dbo.sp_HR_LUONG_TamUngDuAn_MacDinh",       // tạm ứng dự án mặc định tháng chưa chi theo 3 tháng đã chi (đọc) — luong_tamungduan_macdinh_02-12.sql
            ["ld-ds"] = "dbo.sp_HR_LUONG_TrinhDuyet_Doc",             // quy trình duyệt lương: trạng thái tháng, người duyệt, lịch sử (đọc) — luong_trinhduyet_02-12.sql
            ["th-ds"] = "dbo.sp_HR_LUONG_TinhHuong",                  // [02/12] lịch sử tình huống thực tế đã chi: DS (đọc) — luong_tinhhuong_bang_02-12.sql
            ["th"] = "dbo.sp_HR_LUONG_TinhHuong",                     // THEM / XOA / RASOAT (không sửa số đã chi)
            ["pl-ds"] = "dbo.sp_HR_PHIEULUONG",                       // [02/12] phiếu lương gửi từng người: DS trạng thái tháng (người làm lương) — luong_phieuluong_gui_02-12.sql
            ["pl"] = "dbo.sp_HR_PHIEULUONG",                          // GUI (chỉ tháng đã chốt)
            ["pl-toi"] = "dbo.sp_HR_PHIEULUONG_Toi",                  // tự xem: TOI / CT / XEM / AN / HIEN — SP lọc theo @Nguoi (tài khoản đăng nhập)
            // 12/12/2026 đa đơn vị B4 (chỉ đọc) — dadonvi_B4_tonghop_donvi_12-12.sql: lương của tôi theo từng đơn vị (TOI, SP tự lấy chính tài khoản) ·
            // thuế TNCN nhiều nơi (THUE, chỉ «xem tất cả») · đếm người theo đơn vị (DEM)
            ["pl-donvi"] = "dbo.sp_HR_NhanSu_DaDonVi_TongHop",
            ["tncn-donvi"] = "dbo.sp_HR_NhanSu_DaDonVi_TongHop",
            ["ns-dem-donvi"] = "dbo.sp_HR_NhanSu_DaDonVi_TongHop",
            ["ld"] = "dbo.sp_HR_LUONG_TrinhDuyet",                    // TRINH / MOKHOA / DUYET / TRALAI / HUY / ND_LUU / ND_XOA / ND_PHUCHOI / CH_LUU (+ gửi thư)
            ["tbl-gd"] = "dbo.sp_HR_ThangBangLuong_GiaiDoan",      // giai đoạn thang bảng lương: danh sách (đọc) — thangbangluong_giaidoan_01-12.sql
            ["tbl-gd-luu"] = "dbo.sp_HR_ThangBangLuong_GiaiDoan",  // sao chép giai đoạn sang ngày áp dụng mới / gỡ giai đoạn      // xác nhận chi trả / mở khoá sửa (chỉ ceo, SP kiểm @Nguoi) / khoá lại   // khắc phục: ghi số liên kết (công thức khớp) vào bảng lương + lưu bản gốc / phục hồi — soluong_khacphuc_ghibangluong_01-12.sql   // phục hồi dữ liệu ban đầu của một lần đổi thang (ghi người + ngày phục hồi)    // lịch sử lần đổi thang + dấu ô bảng lương   // thang bảng lương theo thời điểm — thangbangluong_theothoidiem_01-12.sql
            ["tbl-pb"] = "dbo.sp_HR_ThangBangLuong_PhienBan",   // Sổ lương lọc theo đơn vị — soluong_donvi_01-12.sql   // mức lương cơ sở: thêm / sửa trên sheet — mucluongcoso_chuan_01-12.sql
        };
        public static bool HopLe(string? thaoTac) => !string.IsNullOrWhiteSpace(thaoTac) && SP.ContainsKey(thaoTac);

        private readonly IEncryptDecrypt _enc;
        private readonly IConfiguration _config;
        private readonly IHttpContextAccessor _ctx;
        public ThueTncnService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }

        public BaseResponse<object> Goi(string thaoTac, JsonElement thamSo)
        {
            try
            {
                if (!SP.TryGetValue(thaoTac ?? "", out var sp)) throw new Exception("Thao tác không hợp lệ.");
                var json = thamSo.ValueKind == JsonValueKind.Undefined || thamSo.ValueKind == JsonValueKind.Null ? "{}" : thamSo.GetRawText();
                // 06/12/2026: cpda-ds (quyền xem) chỉ được các hành động đọc của sp_HR_LUONG_ChiPhiDuAn
                if (string.Equals(thaoTac, "cpda-ds", StringComparison.OrdinalIgnoreCase))
                {
                    var hd = thamSo.ValueKind == JsonValueKind.Object && thamSo.TryGetProperty("HanhDong", out var h) ? (h.GetString() ?? "DS").ToUpperInvariant() : "DS";
                    if (hd is not ("DS" or "CT" or "THU" or "LS")) throw new Exception("Thao tác không hợp lệ.");
                }
                // 06/12/2026: cs-ds (quyền xem) chỉ được DS / DEM / LS của sp_HR_LUONG_ChiSai
                if (string.Equals(thaoTac, "cs-ds", StringComparison.OrdinalIgnoreCase))
                {
                    var hd = thamSo.ValueKind == JsonValueKind.Object && thamSo.TryGetProperty("HanhDong", out var h) ? (h.GetString() ?? "DS").ToUpperInvariant() : "DS";
                    if (hd is not ("DS" or "DEM" or "LS")) throw new Exception("Thao tác không hợp lệ.");
                }
                // 10/12/2026: tt-ds (quyền xem) chỉ được DS / LS của sp_HR_TruyThu_CuoiNam
                if (string.Equals(thaoTac, "tt-ds", StringComparison.OrdinalIgnoreCase))
                {
                    var hd = thamSo.ValueKind == JsonValueKind.Object && thamSo.TryGetProperty("HanhDong", out var h) ? (h.GetString() ?? "DS").ToUpperInvariant() : "DS";
                    if (hd is not ("DS" or "LS")) throw new Exception("Thao tác không hợp lệ.");
                }
                // 12/12/2026 B4: mỗi lệnh chỉ được đúng một hành động của sp_HR_NhanSu_DaDonVi_TongHop (pl-donvi chỉ cần đăng nhập → chỉ TOI)
                var b4 = string.Equals(thaoTac, "pl-donvi", StringComparison.OrdinalIgnoreCase) ? "TOI" : string.Equals(thaoTac, "tncn-donvi", StringComparison.OrdinalIgnoreCase) ? "THUE"
                       : string.Equals(thaoTac, "ns-dem-donvi", StringComparison.OrdinalIgnoreCase) ? "DEM" : null;
                if (b4 != null)
                {
                    var d = new Dictionary<string, object?> { ["HanhDong"] = b4 };
                    if (thamSo.ValueKind == JsonValueKind.Object)
                    {
                        if (thamSo.TryGetProperty("Nam", out var nam) && nam.ValueKind == JsonValueKind.Number) d["Nam"] = nam.GetInt32();
                        if (thamSo.TryGetProperty("Ngay", out var ngay) && ngay.ValueKind == JsonValueKind.String) d["Ngay"] = ngay.GetString();
                    }
                    json = JsonSerializer.Serialize(d);
                }
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 180 };
                cmd.Parameters.Add("@ThamSo", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@Nguoi", SqlDbType.NVarChar, 100).Value = (object?)_ctx.HttpContext?.User?.Identity?.Name ?? DBNull.Value;
                string? kq = null;
                using (var rd = cmd.ExecuteReader())
                {
                    // SP có thể trả nhiều tập (SP con); lấy cột Json của tập cuối
                    do { while (rd.Read()) if (rd.FieldCount > 0 && rd.GetName(0) == "Json" && !rd.IsDBNull(0)) kq = rd.GetString(0); } while (rd.NextResult());
                }
                if (string.IsNullOrWhiteSpace(kq)) return new() { Data = null };
                using var doc = JsonDocument.Parse(kq);
                if (string.Equals(thaoTac, "ld", StringComparison.OrdinalIgnoreCase)) GuiThuDuyet(cn, doc.RootElement);
                return new() { Data = doc.RootElement.Clone() };
            }
            catch (Exception ex)
            {
                return new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
            }
        }

        // [02/12] quy trình duyệt lương: gửi các thư SP vừa xếp («Thu»), nút trong thư trỏ về đúng địa chỉ trang đang dùng; ghi kết quả từng thư (THUKQ).
        // Lỗi gửi (chưa cấu hình máy chủ thư…) chỉ ghi vào HR_LUONG_THUGUI, không làm hỏng thao tác duyệt.
        private void GuiThuDuyet(SqlConnection cn, JsonElement kq)
        {
            if (!kq.TryGetProperty("Thu", out var ds) || ds.ValueKind != JsonValueKind.Array || ds.GetArrayLength() == 0) return;
            var req = _ctx.HttpContext?.Request; var goc = req == null ? "" : req.Scheme + "://" + req.Host.Value + req.PathBase.Value;
            MODELS.BASE.MODELEmailConfig? ch = null; string? loiCh = null;
            try
            {
                using var c2 = new SqlCommand("SELECT TOP 1 Email, Password, Host, Port FROM dbo.SYS_CONFIG", cn);
                using var rd = c2.ExecuteReader();
                if (rd.Read() && !rd.IsDBNull(0) && !rd.IsDBNull(2)) ch = new() { Email = rd.GetString(0), Password = rd.IsDBNull(1) ? "" : rd.GetString(1), Host = rd.GetString(2), Port = rd.IsDBNull(3) ? 587 : Convert.ToInt32(rd.GetValue(3)) };
                else loiCh = "Chưa cấu hình máy chủ thư (SYS_CONFIG).";
            }
            catch (Exception ex) { loiCh = "Không đọc được cấu hình thư: " + ex.Message; }
            var kqGui = new List<object>();
            foreach (var t in ds.EnumerateArray())
            {
                var id = t.GetProperty("Id").GetInt64(); string? loi = loiCh;
                if (loi == null)
                    try { MODELS.COMMON.CommonFunc.SendMail(ch!, t.GetProperty("TieuDe").GetString() ?? "", ch!.Email, "SmartBee - Lương", t.GetProperty("Den").GetString() ?? "", (t.GetProperty("Html").GetString() ?? "").Replace("[[GOC]]", goc)); }
                    catch (Exception ex) { loi = ex.Message; }
                kqGui.Add(new { Id = id, Loi = loi });
            }
            try
            {
                using var c3 = new SqlCommand("dbo.sp_HR_LUONG_TrinhDuyet", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                c3.Parameters.Add("@ThamSo", SqlDbType.NVarChar, -1).Value = JsonSerializer.Serialize(new { HanhDong = "THUKQ", Thu = kqGui });
                c3.Parameters.Add("@Nguoi", SqlDbType.NVarChar, 100).Value = (object?)_ctx.HttpContext?.User?.Identity?.Name ?? DBNull.Value;
                c3.ExecuteNonQuery();
            }
            catch { /* ghi kết quả thư lỗi: không chặn thao tác */ }
        }
    }
}

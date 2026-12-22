using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using System.Data;
using System.Text.Json.Nodes;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 07/12/2026 — ĐỐI TÁC THAM GIA DỰ ÁN (người ngoài: góp vốn / đối tác / liên quan bên ngoài, KHÔNG tài khoản) quét QR xem tổng hợp
    /// kế hoạch kinh phí ↔ chi phí ghi nhận ↔ thu của ĐÚNG dự án được gán. Một SP cổng dbo.sp_DUAN_DOITAC (DOCUMENTS/DuAn/doitac_xem_duan_qr_07-12.sql).
    ///  - api/chiphiduan/doitac-{ds|tim|gan|huy|caplai|han|log|tongquan|huy-nhieu|han-nhieu|khoa|mokhoa|theodoi}: quản lý — cần đăng nhập; quyền DÙNG CHUNG xét trong SQL
    ///    (ceo / chủ trì dự án / Xem–Cập nhật «Quản lý dự án» hoặc «Phân công dự án») — không tạo quyền mới.
    ///  - api/chiphiduan/doitaccong-{mo|xacminh|ds|xem|ngay|thoat}: [AllowAnonymous] — chỉ token QR CÁ NHÂN (160 bit, một người một mã cho mọi dự án
    ///    được gán) + phiên sau xác minh SĐT + 4 số cuối CCCD. «ds»: các dự án còn hạn của người đó. «ngay» {k, Thang}: chấm công · «bangcong» {k, Thang}: bảng điểm danh người × ngày + sản lượng từng người × ngày × công việc (SQL cong-bangcong, 07/12 bản 8, không tiền từng người) ·
    ///    sản lượng theo ngày × công việc (SQL cong-ngay, cùng nguồn TIENDO, không tên / thu nhập từng người).
    ///    «xem» {k = dòng gán}: SQL chỉ nhận dòng của CHÍNH người của mã, trả DuAnId (không nhận DuAnId từ người gọi) → lấy số bằng service SẴN CÓ (sp_DUAN_KHCP_TheoDoi DS/NGUON/CV,
    ///    sp_DUAN_KHCP_NhomChi CT, sp_DUAN_KHCP_Thu DUAN, sp_DUAN_KHCP_TamUng THONGKE — đã nhận tạm ứng + dẫn chứng từ, sp_DUAN_KHCP_DuTru TIENDO — chấm công · sản lượng so với dự trù, gom theo công việc,
    ///    KHÔNG tên / tiền từng người lao động) ở mức xem 1 = không lương cá nhân, bỏ đường dẫn / Id nội bộ. Mỗi lần xem ghi nhật ký.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private static readonly HashSet<string> _doiTacLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "tim", "gan", "huy", "caplai", "han", "log", "tongquan", "huy-nhieu", "han-nhieu", "khoa", "mokhoa", "theodoi" };
        private static readonly HashSet<string> _doiTacCong = new(StringComparer.OrdinalIgnoreCase) { "mo", "xacminh", "ds", "xem", "ngay", "bangcong", "thoat" };

        private (bool ok, string json) DoiTacSp(string lenh, System.Text.Json.JsonElement? thamSo, string? nguoi)
        {
            string? ip = null, tb = null; var json = "{}";
            if (thamSo.HasValue && thamSo.Value.ValueKind == System.Text.Json.JsonValueKind.Object)
            {
                if (thamSo.Value.TryGetProperty("_ip", out var a) && a.ValueKind == System.Text.Json.JsonValueKind.String) ip = a.GetString();
                if (thamSo.Value.TryGetProperty("_tb", out var b) && b.ValueKind == System.Text.Json.JsonValueKind.String) tb = b.GetString();
                json = thamSo.Value.GetRawText();
            }
            ip ??= HttpContext.Connection.RemoteIpAddress?.ToString();
            tb ??= Request.Headers.UserAgent.ToString();
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_DUAN_DOITAC", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            cmd.Parameters.AddWithValue("@iLenh", lenh);
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)nguoi ?? DBNull.Value;
            cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = (object?)(ip?.Length > 64 ? ip[..64] : ip) ?? DBNull.Value;
            cmd.Parameters.Add("@iThietBi", SqlDbType.NVarChar, 400).Value = (object?)(tb?.Length > 400 ? tb[..400] : tb) ?? DBNull.Value;
            var sb = new System.Text.StringBuilder();
            using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
            return (true, sb.Length == 0 ? "null" : sb.ToString());
        }

        private IActionResult DoiTacLoi(Exception ex, string lenh)
        {
            if (ex is SqlException se) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, se.Errors.Count > 0 ? se.Errors[0].Message : se.Message));
            LogError($"{HttpContext.User.Identity?.Name} / Lỗi doitac-{lenh}", ex);
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi đối tác dự án: " + ex.Message));
        }

        [HttpPost, Route("doitac-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]   // quyền theo dự án xét trong SQL (quyền dùng chung)
        public IActionResult DoiTac(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_doiTacLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try { return Ok(new ApiOkResponse(JsonNode.Parse(DoiTacSp(lenh.ToLowerInvariant(), r, nguoi).json))); }
            catch (Exception ex) { return DoiTacLoi(ex, lenh); }
        }

        [HttpPost, Route("doitaccong-{lenh}")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DoiTacCong(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_doiTacCong.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            lenh = lenh.ToLowerInvariant();
            // 07/12 (bản 3): FE gửi kèm JWT khi người mở link ĐÃ ĐĂNG NHẬP → SQL xét quyền dùng chung (ceo / chủ trì / Xem QLDA · Phân công dự án)
            // của tài khoản với dự án của mã: có quyền thì xem thẳng không xác minh SĐT / CCCD; không quyền / ẩn danh thì như người ngoài.
            var nguoiNb = User?.Identity?.IsAuthenticated == true ? (User.Identity!.Name ?? "").Trim() : "";
            string? nb = nguoiNb.Length == 0 ? null : nguoiNb;
            try
            {
                if (lenh != "xem") return Ok(new ApiOkResponse(JsonNode.Parse(DoiTacSp("cong-" + lenh, r, nb).json)));

                // 1) SQL kiểm token + phiên + ghi nhật ký XEM → trả dự án CỦA MÃ
                var kiem = JsonNode.Parse(DoiTacSp("cong-kiem", r, nb).json) as JsonObject
                           ?? throw new Exception("Không xác định được dự án.");
                // 07/12 (bản 5): SQL vừa tạo Thông báo nhanh «đối tác đang xem» → đẩy tức thời cho người đang online (offline thấy ở chuông khi đăng nhập)
                var baoNhan = kiem["_BaoNhan"]?.ToString(); var baoTb = kiem["_BaoTbId"]?.ToString();
                if (!string.IsNullOrEmpty(baoNhan) && !string.IsNullOrEmpty(baoTb))
                    try { _ = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.INotificationHub>().SendMessage(new MODELS.BASE.MODELNotification { NguoiNhan = baoNhan, NguoiGui = "he-thong", Action = "TBNHANH", Message = baoTb }); }
                    catch { /* không đẩy được: người nhận vẫn thấy ở chuông */ }
                var duAnId = Guid.Parse(kiem["DuAnId"]!.GetValue<string>());
                var rq = new LaiLoDuAnRequest { DuAnId = duAnId };
                const int MUC = 1;   // không lương cá nhân

                JsonNode? Lay(MODELS.BaseResponse<object> kq) => kq.Error ? throw new Exception(kq.Message) : System.Text.Json.JsonSerializer.SerializeToNode(kq.Data);
                var ds = Lay(LaiLo.KhcpDanhSach(rq, MUC, null, false));
                var tong = (ds?["DuAn"] as JsonArray)?.FirstOrDefault(x => string.Equals(x?["DuAnId"]?.ToString(), duAnId.ToString(), StringComparison.OrdinalIgnoreCase))?.DeepClone();
                var nguon = Lay(LaiLo.KhcpNguon(rq, MUC, null, false));
                if (nguon?["Khoan"] is JsonArray kh && kh.Count > 300) { var gon = new JsonArray(); foreach (var x in kh.Take(300)) gon.Add(x?.DeepClone()); nguon["Khoan"] = gon; nguon["KhoanBot"] = kh.Count - 300; }
                var nhom = Lay(LaiLo.KhcpNhomChi("CT", rq, MUC, null, false));
                var cv = Lay(LaiLo.KhcpCongViec(rq, null, false));
                var thu = Lay(LaiLo.KhcpThu("DUAN", rq, MUC, null, false, null));
                // chấm công · sản lượng (sổ dự án) + so với kế hoạch dự trù — một nguồn sp_DUAN_KHCP_DuTru, gom theo CÔNG VIỆC
                var td = Lay(LaiLo.KhcpDuTru("TIENDO", rq, MUC, null, false, null));
                // ĐÃ NHẬN TẠM ỨNG TỪ CÔNG TY: số tiền từ sp_DUAN_KHCP_TamUng THONGKE (một nguồn với kế hoạch chi phí), dẫn chứng từ từ SQL cong-kiem
                var tu = Lay(LaiLo.KhcpTamUng(rq, MUC, null, false));
                var ctMap = new Dictionary<string, JsonNode?>(StringComparer.OrdinalIgnoreCase);
                if (kiem["ChungTuTamUng"] is JsonArray cta) foreach (var x in cta) { var id = x?["Id"]?.ToString(); if (!string.IsNullOrEmpty(id)) ctMap[id] = x; }
                var tuPhieu = new JsonArray();
                if (tu?["Phieu"] is JsonArray pa)
                    foreach (var x in pa)
                    {
                        var m = Chi(x, "SoTamUng", "Ngay", "NguoiYeuCau", "LyDo", "TamUng", "DaChi", "TrangThai", "DaQuyetToan", "ChiThem", "ThuHoi", "ChiPhi") as JsonObject ?? new JsonObject();
                        if (ctMap.TryGetValue(x?["Id"]?.ToString() ?? "", out var c) && c is JsonObject co)
                        { m["PhieuChi"] = co["PhieuChi"]?.DeepClone(); m["QuyetToan"] = co["QuyetToan"]?.DeepClone(); m["Tep"] = co["Tep"]?.DeepClone(); }
                        tuPhieu.Add(m);
                    }
                // dự trù theo công việc có sẵn trong TIENDO (KlDuTru / TienDuTru / NguoiDuTru — DUAN_KEHOACH_CHIPHI_DUTRU) → không tính lại
                var cvTh = Chi(td?["Dong"], "Ma", "TenGoi", "DVT", "Cach", "Nhap", "DinhMucNgay", "KlDaCham", "TienDaCham", "KlDaChot", "TienDaChot", "KlDaChi", "TienDaChi",
                               "SoNguoi", "SoNgay", "TuNgay", "DenNgay", "KlDuTru", "TienDuTru", "NguoiDuTru");

                // CHỈ giữ trường cần cho người ngoài (danh sách trắng) — không Id / đường dẫn nội bộ / người phụ trách
                JsonNode? Chi(JsonNode? n, params string[] giu)
                {
                    if (n is JsonArray a) { var r2 = new JsonArray(); foreach (var x in a) r2.Add(Chi(x, giu)); return r2; }
                    if (n is not JsonObject o) return n?.DeepClone();
                    var m = new JsonObject(); foreach (var k in giu) if (o.ContainsKey(k)) m[k] = o[k]?.DeepClone(); return m;
                }
                var kq = new JsonObject
                {
                    ["Nguoi"] = Chi(kiem, "HoTen", "SoDuAn", "VaiTro", "HetHan", "MaDuAn", "TenDuAn", "ThoiGianBatDau", "ThoiGianKetThuc"),
                    ["Tong"] = Chi(tong, "NgayBatDau", "ThoiGianKetThuc", "GiaTriHD", "TrangThaiKH", "TrangThaiKHText", "PhienBan", "NgayKeHoach", "KeHoach", "DaChi", "DuKienChi",
                                   "NhanCongThoiVu", "TongThucTe", "TyLeDung", "TinhTrang", "DoanhThu", "ThucThu", "NgayChiCuoi", "PhaiTraNCC", "PhaiThuKH"),
                    ["NhomChi"] = Chi(nhom, "SlDaChi", "SlTamTinh", "KhacDaChi", "KhacDuKien", "Nguon", "Thang"),
                    ["Nguon"] = Chi(nguon?["Nguon"], "Nguon", "TenNguon", "DaChi", "DuKien", "SoKhoan"),
                    ["ChiThang"] = Chi(nguon?["Thang"], "Nam", "Thang", "DaChi", "DuKien"),
                    ["Khoan"] = Chi(nguon?["Khoan"], "Nguon", "Ngay", "SoTien", "NoiDung", "TrangThai", "DuKien"),
                    ["KhoanBot"] = nguon?["KhoanBot"]?.DeepClone(),
                    ["CongViec"] = Chi(cv?["Dong"], "NoiDungChi", "TenCongViec", "DVT", "DonViCongViec", "KhoiLuongKH", "ThanhTienKH", "KhoiLuongTT", "ThanhTienTT", "SoNguoi", "TuNgay", "DenNgay"),
                    ["ThuTong"] = Chi(thu?["Tong"], "GiaTriHDDuAn", "TongHopDong", "PhuLucTang", "GiaTriSauPhuLuc", "KeHoachThu", "DaThu", "ConPhaiThu", "ChuaChiaDot", "KeHoachChi", "LaiKeHoach", "SoDot", "SoQuaHan"),
                    ["ThuDot"] = Chi(thu?["Dot"], "SoDot", "TenDot", "SoTien", "NgayDuKien", "NgayTienVe", "DaThu", "TrangThaiTien", "SoHopDong"),
                    ["ThuThang"] = Chi(thu?["Thang"], "Nam", "Thang", "ThuKeHoach", "ThucThu"),
                    ["TamUng"] = tuPhieu,
                    ["TamUngTong"] = Chi(tu?["Tong"], "SoPhieu", "DaTamUng", "ChiThem", "ThuHoi", "ChiPhi", "ChuaQuyetToan", "ChuaChi"),
                    ["TienDo"] = Chi(td?["DuAn"], "ChuDauTu", "SoHopDong", "KyNgay", "GiaTriHD", "TongDuToan", "BatDau", "HanKetThuc", "ConNgay", "TienDo"),
                    ["SoNgayDuAn"] = td?["SoNgayDuAn"]?.DeepClone(),
                    ["SoNguoiDuAn"] = td?["SoNguoiDuAn"]?.DeepClone(),
                    ["CongThang"] = Chi(td?["Thang"], "Thang", "TrangThai", "TienChamCong", "TienChiTra", "SoNguoi"),
                    ["CongViecTH"] = cvTh,
                    ["LuocLuc"] = DateTime.Now.ToString("yyyy-MM-ddTHH:mm:ss")
                };
                return Ok(new ApiOkResponse(kq));
            }
            catch (Exception ex) { return DoiTacLoi(ex, "cong-" + lenh); }
        }
    }
}

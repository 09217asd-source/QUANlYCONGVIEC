using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 13/12/2026 — «Tổng quan phân bổ – phòng mình» (hình 3 «Trưởng phòng / leader»; DOCUMENTS/TaiChinh/DeXuat_MenuTaiChinh_TongQuanPhanBo_13-12.md).
    /// Tính Ở MÁY CHỦ từ đúng 2 nguồn của màn Tổng quan tài chính (sp_TC_TongQuan DOC + sp_DUAN_DieuHanhTaiChinh — cùng công thức sb-tc-tongquan.js tinhSo / tinhPhanBo),
    /// rồi chỉ trả: % đạt kế hoạch thu / chi / lợi nhuận công ty (KHÔNG số tiền), bảng tỷ lệ chia mọi phòng (quy chế công khai), tỷ lệ chia giữa các phòng,
    /// số tiền CHỈ của phòng người xem (phòng = TAIKHOAN.NhanSuId → THONGTINNHANSU.PhongBanId). Không trả dữ liệu thô nào xuống trình duyệt.
    /// Quyền: BE route tc-tong-quan-phong kiểm dòng SYS_MENU chiphiduan_tongquanphongcontroller (admin bật ở /VaiTro).
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> TaiChinhTongQuanPhong(LaiLoDuAnRequest r, Guid? taiKhoanId, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        private static double SoJ(JsonNode? n)
        {
            if (n == null) return 0;
            try
            {
                if (n is JsonValue v)
                {
                    if (v.TryGetValue<double>(out var d)) return double.IsFinite(d) ? d : 0;
                    if (v.TryGetValue<decimal>(out var m)) return (double)m;
                    if (v.TryGetValue<string>(out var s) && double.TryParse(s, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var x)) return x;
                }
            }
            catch { }
            return 0;
        }
        private static string ChuJ(JsonNode? n) { try { return n?.GetValue<string>() ?? ""; } catch { return n?.ToString() ?? ""; } }
        private static double? PhanTram(double thuc, double keHoach) => keHoach > 0 ? Math.Round(thuc * 100 / keHoach, 1) : null;

        public BaseResponse<object> TaiChinhTongQuanPhong(LaiLoDuAnRequest r, Guid? taiKhoanId, string? nguoi)
        {
            try
            {
                CanCo(!string.IsNullOrWhiteSpace(nguoi), "Vui lòng đăng nhập.");
                var nam = r.Nam is >= 2000 and <= 2100 ? r.Nam!.Value : DateTime.Now.Year;
                var ky = (r.Ky ?? "NAM").Trim().ToUpperInvariant();
                if (ky != "THANG" && ky != "QUY") ky = "NAM";
                var so = ky == "NAM" ? 0 : (r.Thang ?? 0);
                if (ky == "QUY" && so is < 1 or > 4) so = (DateTime.Now.Month + 2) / 3;
                if (ky == "THANG" && so is < 1 or > 12) so = DateTime.Now.Month;
                DateTime tu, den; double heSo; string tenKy;
                if (ky == "THANG") { tu = new DateTime(nam, so, 1); den = tu.AddMonths(1).AddDays(-1); heSo = 1.0 / 12; tenKy = $"tháng {so}/{nam}"; }
                else if (ky == "QUY") { tu = new DateTime(nam, (so - 1) * 3 + 1, 1); den = tu.AddMonths(3).AddDays(-1); heSo = 0.25; tenKy = $"quý {so}/{nam}"; }
                else { tu = new DateTime(nam, 1, 1); den = new DateTime(nam, 12, 31); heSo = 1; tenKy = $"năm {nam}"; }

                // phòng của người xem
                var p = Sql(@"SELECT TOP 1 CAST(ns.PhongBanId AS VARCHAR(36)) Id, LTRIM(RTRIM(pb.TenGoi)) Ten
                              FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
                              LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = ns.PhongBanId
                              WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0", ("@u", nguoi)).FirstOrDefault();
                var phongId = (p?["Id"]?.ToString() ?? "").ToLowerInvariant();
                var phongTen = p?["Ten"]?.ToString() ?? "";

                // 2 nguồn (mức xem 2 chỉ dùng trong máy chủ — không trả ra)
                var kc = TaiChinhTongQuan("DOC", new LaiLoDuAnRequest { Nam = nam, Ky = ky, Thang = so }, 2, false, nguoi);
                if (kc.Error) return kc;
                var kd = DieuHanh(new LaiLoDuAnRequest { TuNgay = tu, DenNgay = den }, 2, taiKhoanId, false);
                if (kd.Error) return kd;
                var c = kc.Data as JsonNode ?? new JsonObject();
                var d = JsonSerializer.SerializeToNode(kd.Data) ?? new JsonObject();
                // 13/12 (chủ dự án chọn «Dự án phòng tham gia»): lọc Dự án chỉ trong dự án có người của phòng được phân công / giao việc
                var daPhong = new HashSet<string>();
                if (phongId.Length > 0)
                    foreach (var x in Sql(@"SELECT DISTINCT CAST(x.DuAnId AS VARCHAR(36)) Id FROM (
                                              SELECT pc.DuAnId, pc.NhanSuId TK FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU pc WHERE ISNULL(pc.IsDeleted, 0) = 0
                                              UNION SELECT cv.DuAnId, cv.NguoiThucHienId FROM dbo.DUAN_QUANLYCONGVIEC cv WHERE ISNULL(cv.IsDeleted, 0) = 0 AND cv.DuAnId IS NOT NULL) x
                                            JOIN dbo.TAIKHOAN t ON t.Id = x.TK JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
                                            WHERE ns.PhongBanId = @p", ("@p", Guid.Parse(phongId))))
                        if (x?["Id"] != null) daPhong.Add(x["Id"]!.ToString().ToLowerInvariant());
                var duAn = r.DuAnId.HasValue ? r.DuAnId.Value.ToString().ToLowerInvariant() : "";
                return Ok(TinhTongQuanPhong(c, d, heSo, phongId, phongTen, nam, ky, so, tenKy, daPhong, duAn));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>Phần tính thuần (không đọc CSDL) — cùng công thức sb-tc-tongquan.js tinhSo / tinhPhanBo; tách riêng để thử bằng dữ liệu thật.</summary>
        internal static JsonObject TinhTongQuanPhong(JsonNode c, JsonNode d, double heSo, string phongId, string phongTen, int nam, string ky, int so, string tenKy,
            HashSet<string>? daPhong = null, string duAn = "")
        {
            // danh sách chọn: dự án phòng tham gia CÓ phát sinh trong kỳ (như ô Dự án màn Ban Giám đốc); dự án ngoài danh sách → bỏ lọc
            var dsDa = new List<(string Id, string Ten)>();
            foreach (var x in (d["DuAn"] as JsonArray) ?? new JsonArray())
            {
                if (x == null) continue;
                var id = ChuJ(x["DuAnId"]).ToLowerInvariant();
                if (daPhong == null || !daPhong.Contains(id)) continue;
                if (SoJ(x["DoanhThuKy"]) == 0 && SoJ(x["NhanCongKy"]) == 0 && SoJ(x["DinhKyKy"]) == 0 && SoJ(x["CTVKy"]) == 0
                    && SoJ(x["DeNghiTTKy"]) == 0 && SoJ(x["CongTacPhiKy"]) == 0 && SoJ(x["PhieuChiKy"]) == 0) continue;
                var ma = ChuJ(x["MaDuAn"]);
                dsDa.Add((id, (ma.Length > 0 ? ma + " — " : "") + ChuJ(x["TenDuAn"])));
            }
            dsDa.Sort((a, b) => string.Compare(a.Ten, b.Ten, StringComparison.CurrentCulture));
            if (duAn.Length > 0 && !dsDa.Any(x => x.Id == duAn)) duAn = "";
            var dp = SoJ(c["DuPhongThue"]) / 100;
            var kh = c["CauHinh"]?["KeHoach"];
            var loai = new Dictionary<string, (string Ma, string Ten, double Ln)>();
            foreach (var l in (c["Loai"] as JsonArray) ?? new JsonArray())
                if (l != null) loai[ChuJ(l["Id"]).ToLowerInvariant()] = (ChuJ(l["Ma"]), ChuJ(l["Ten"]), 0);
            var map = new Dictionary<string, string>();
            foreach (var x in (c["DuAn"] as JsonArray) ?? new JsonArray())
                if (x != null) map[ChuJ(x["Id"]).ToLowerInvariant()] = ChuJ(x["L"]).ToLowerInvariant();
            double thu = 0, chi = 0;
            foreach (var x in (d["DuAn"] as JsonArray) ?? new JsonArray())
            {
                if (x == null) continue;
                if (duAn.Length > 0 && ChuJ(x["DuAnId"]).ToLowerInvariant() != duAn) continue;   // 13/12: lọc một dự án
                double dt = SoJ(x["DoanhThuKy"]);
                double cp = SoJ(x["NhanCongKy"]) + SoJ(x["DinhKyKy"]) + SoJ(x["CTVKy"]) + SoJ(x["DeNghiTTKy"]) + SoJ(x["CongTacPhiKy"]) + SoJ(x["PhieuChiKy"]);
                thu += dt; chi += cp;
                if (map.TryGetValue(ChuJ(x["DuAnId"]).ToLowerInvariant(), out var lid) && loai.TryGetValue(lid, out var g))
                    loai[lid] = (g.Ma, g.Ten, g.Ln + dt - cp - dt * dp);
            }
            var ln = thu - chi - thu * dp;

            // bảng phân bổ (Σ max(0, LN loại) × % phòng) — như tinhPhanBo
            var pb = c["PhanBo"];
            var phong = new List<(string Id, string Ten)>();
            foreach (var x in (pb?["Phong"] as JsonArray) ?? new JsonArray())
                if (x != null) phong.Add((ChuJ(x["Id"]).ToLowerInvariant(), ChuJ(x["Ten"])));
            var tienPhong = phong.ToDictionary(x => x.Id, _ => 0.0);
            var dong = new JsonArray();
            foreach (var g in loai.Values.OrderBy(v => v.Ten, StringComparer.CurrentCulture))
            {
                var tl = pb?["TyLe"]?[g.Ma] as JsonObject;
                var pt = new JsonObject(); double tong = 0, toi = 0;
                if (tl != null)
                    foreach (var kv in tl)
                    {
                        var id = kv.Key.ToLowerInvariant(); var v = SoJ(kv.Value);
                        if (!tienPhong.ContainsKey(id) || v == 0) continue;
                        pt[id] = v; tong += v; tienPhong[id] += Math.Max(0, g.Ln) * v / 100;
                        if (id == phongId) toi = v;
                    }
                dong.Add(new JsonObject
                {
                    ["Ma"] = g.Ma, ["Ten"] = g.Ten, ["Pt"] = pt, ["Tong"] = Math.Round(tong, 2),
                    ["TienToi"] = toi > 0 ? Math.Round(Math.Max(0, g.Ln) * toi / 100) : 0,
                    ["GhiChu"] = ChuJ(pb?["GhiChu"]?[g.Ma])
                });
            }
            // phương án đã trình / duyệt / chốt → số phòng theo bản chụp (như màn Ban Giám đốc)
            var pa = c["PhuongAn"]; var tt = ChuJ(pa?["TrangThai"]);
            // lọc một dự án: bản chụp là số cả công ty → không dùng, tính theo dự án
            var chup = (tt.Length > 0 && tt != "NHAP" && duAn.Length == 0) ? pa?["SoLieu"]?["PhanBoPhong"] as JsonArray : null;
            if (chup != null)
                foreach (var x in chup)
                    if (x != null) { var id = ChuJ(x["PhongBanId"]).ToLowerInvariant(); if (tienPhong.ContainsKey(id)) tienPhong[id] = SoJ(x["SoTien"]); }
            var tongTien = tienPhong.Values.Sum();
            var dsPhong = new JsonArray();
            foreach (var x in phong)
                dsPhong.Add(new JsonObject
                {
                    ["Id"] = x.Id, ["Ten"] = x.Ten, ["LaToi"] = x.Id == phongId,
                    ["TyLe"] = tongTien > 0 ? Math.Round(tienPhong[x.Id] * 100 / tongTien, 2) : 0,
                    ["Tien"] = x.Id == phongId ? (JsonNode?)Math.Round(tienPhong[x.Id]) : null
                });
            var coPhong = phongId.Length > 0 && tienPhong.ContainsKey(phongId);

            return new JsonObject
            {
                ["Nam"] = nam, ["Ky"] = ky, ["So"] = so, ["KyTen"] = tenKy,
                ["Phong"] = phongId.Length > 0 ? new JsonObject { ["Id"] = phongId, ["Ten"] = phongTen } : null,
                ["Kpi"] = new JsonObject
                {
                    ["Thu"] = PhanTram(thu, SoJ(kh?["Thu"]) * heSo),
                    ["Chi"] = PhanTram(chi, SoJ(kh?["Chi"]) * heSo),
                    ["LoiNhuan"] = PhanTram(ln, SoJ(kh?["LN"]) * heSo)
                },
                ["PhanBo"] = new JsonObject
                {
                    ["Phong"] = dsPhong, ["Dong"] = dong,
                    ["CoPhongToi"] = coPhong,
                    ["TienToi"] = coPhong ? Math.Round(tienPhong[phongId]) : 0,
                    ["TyLeToi"] = coPhong && tongTien > 0 ? Math.Round(tienPhong[phongId] * 100 / tongTien, 2) : 0,
                    ["KeThua"] = c["PhanBoKeThua"]?.DeepClone()
                },
                ["PhuongAn"] = tt.Length > 0 ? tt : null,
                ["DuAn"] = new JsonArray(dsDa.Select(x => (JsonNode)new JsonObject { ["Id"] = x.Id, ["Ten"] = x.Ten }).ToArray()),
                ["DuAnId"] = duAn.Length > 0 ? duAn : null
            };
        }
    }
}

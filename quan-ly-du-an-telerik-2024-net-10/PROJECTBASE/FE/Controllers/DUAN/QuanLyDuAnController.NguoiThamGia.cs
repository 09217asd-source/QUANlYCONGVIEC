using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using FE.Constants;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;

namespace FE.Controllers.DUAN
{
    // 09/12/2026 — Màn Quản lý dự án (Index 2 cột): cột phải quản lý NGƯỜI THAM GIA ngay trong view, không mở popup.
    //   NguoiThamGiaDoc  (GET/POST {id})            → JSON { IsSuccess, ChuTriId, ThanhVien:[{Id,Ten}] } đọc từ quanlyduan/get-by-post.
    //   NguoiThamGiaLuu  (POST {id, ds:[Guid,...]})  → đọc lại dự án đầy đủ (hợp lệ validator), gán PhanCongNhanSu = ds, gọi BE update-nhan-su-du-an.
    // Tester / Code phối hợp / Test phối hợp đã có sẵn ở VaiTroApi (QuanLyDuAnController.VaiTro.cs). Quyền dùng chung màn Quản lý dự án, BE tự kiểm.
    public partial class QuanLyDuAnController
    {
        [HttpPost]
        public IActionResult NguoiThamGiaDoc(Guid id)
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = id, Gon = true });
                if (response == null || !response.Status || response.Data == null)
                    return Json(new { IsSuccess = false, Message = response?.Message ?? "Không đọc được dự án." });

                var obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
                // Danh sách thành viên (Id/Ten) từ get-by-post — dùng làm phương án dự phòng nếu chi tiết chưa deploy
                var tvGon = (obj?.PhanCongNhanSuCombobox ?? new List<MODELCombobox>())
                    .Where(c => !string.IsNullOrWhiteSpace(c.Value))
                    .Select(c => new NguoiThamGiaItem { Id = c.Value, Ten = c.Text }).ToList();

                // Chi tiết người tham gia (phòng ban/SĐT/CCCD/@tài khoản) + Quản lý chấm công — sp_DUAN_NguoiThamGia_ChiTiet
                List<NguoiThamGiaItem> thanhVien = tvGon, quanLyCC = new List<NguoiThamGiaItem>();
                string ngayTao = null, nguoiTao = null;
                try
                {
                    var ct = this.PostAPI(URL_API.QUANLYDUAN_NGUOITHAMGIA_CHITIET, new { Id = id });
                    if (ct != null && ct.Status && ct.Data != null)
                    {
                        var chiTiet = JsonConvert.DeserializeObject<NguoiThamGiaChiTiet>(ct.Data.ToString());
                        if (chiTiet != null)
                        {
                            if (chiTiet.ThanhVien != null && chiTiet.ThanhVien.Count > 0) thanhVien = chiTiet.ThanhVien;
                            if (chiTiet.QuanLyCC != null) quanLyCC = chiTiet.QuanLyCC;
                            ngayTao = chiTiet.NgayTao;
                            nguoiTao = chiTiet.NguoiTao;
                        }
                    }
                }
                catch { /* chi tiết lỗi/chưa deploy → giữ danh sách gọn, nhóm chấm công rỗng */ }
                var tv = thanhVien;

                // Thông tin chung mở rộng (cho khung chi tiết đỡ trống): mô tả, ghi chú, ngày tạo, số thành viên…
                string Goz(string s)
                {
                    if (string.IsNullOrWhiteSpace(s)) return "";
                    var t = System.Text.RegularExpressions.Regex.Replace(s, "<[^>]+>", " ");
                    t = System.Net.WebUtility.HtmlDecode(t);
                    t = System.Text.RegularExpressions.Regex.Replace(t, "\\s+", " ").Trim();
                    return t.Length > 260 ? t.Substring(0, 260) + "…" : t;
                }
                var thongTin = new
                {
                    ChuDauTu = obj?.ChuDauTu,
                    MoTa = Goz(obj?.MucDichYeuCau),
                    KienNghi = Goz(obj?.KienNghi),
                    GhiChu = Goz(obj?.GhiChu),
                    NgayTao = ngayTao,
                    NguoiTao = nguoiTao,
                    SoThanhVien = tv.Count
                };

                return Json(new { IsSuccess = true, ChuTriId = obj?.NguoiChuTriId, ThanhVien = tv, QuanLyCC = quanLyCC, ThongTin = thongTin });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // Người tham gia (thành viên / quản lý chấm công) kèm phòng ban · SĐT · CCCD · @tài khoản
        public class NguoiThamGiaItem
        {
            public string Id { get; set; }
            public string Ten { get; set; }
            public string PhongBan { get; set; }
            public string Sdt { get; set; }
            public string Cccd { get; set; }
            public string TaiKhoan { get; set; }
        }
        public class NguoiThamGiaChiTiet
        {
            public List<NguoiThamGiaItem> ThanhVien { get; set; }
            public List<NguoiThamGiaItem> QuanLyCC { get; set; }
            public string NgayTao { get; set; }
            public string NguoiTao { get; set; }
        }

        [HttpPost]
        public IActionResult NguoiThamGiaLuu(Guid id, List<Guid> ds)
        {
            try
            {
                // Đọc dự án đầy đủ để giữ nguyên validator (Mã dự án, Người chủ trì… bắt buộc) — chỉ thay danh sách thành viên.
                var doc = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = id, Gon = true });
                if (doc == null || !doc.Status || doc.Data == null)
                    return Json(new { IsSuccess = false, Message = doc?.Message ?? "Không đọc được dự án." });

                var obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(doc.Data.ToString());
                if (obj == null) return Json(new { IsSuccess = false, Message = "Không đọc được dự án." });
                obj.IsEdit = true;
                obj.PhanCongNhanSu = (ds ?? new List<Guid>()).Distinct().ToList();
                obj.TruongGui = new List<string> { nameof(obj.PhanCongNhanSu) };

                var response = this.PostAPI(URL_API.QUANLYDUAN_UpdateNhanSuDuAn, obj);
                return Json(new { IsSuccess = response.Status, Message = response.Status ? "" : response.Message });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi lưu người tham gia: " + ex.Message }); }
        }
    }
}

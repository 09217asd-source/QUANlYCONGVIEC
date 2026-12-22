using FE.Helpers;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYTAISAN
{
    // 06/12/2026 — Theo Google Sheet vận hành (DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 3, 4):
    //  - /ThongTinTaiSan/GiaoNhanXe : sổ giao / trả xe + giấy tờ xe có hạn (📎 KT_DINHKEM RefType XEGT / XEGN) + nhắc hạn.
    //  - /ThongTinTaiSan/MuaGiao    : mua thiết bị (hoá đơn, serial, có/không HĐ) → giao theo người nhận / dự án / điểm thi công.
    // Cầu nối POST /ThongTinTaiSan/GiaoNhanApi/{lệnh} → BE api/thongtintaisan/gn-{doc|ghi|xoa}/{lệnh} (BE kiểm quyền lần nữa);
    // POST /ThongTinTaiSan/GiaoNhanDinhKem/{id} → BE ketoan-tienich (ép RefType XEGT | XEGN). Quyền «Thông tin tài sản», không tạo quyền mới.
    public partial class ThongTinTaiSanController
    {
        private static readonly HashSet<string> _gnDoc = new(StringComparer.OrdinalIgnoreCase) { "chon", "xe-ds", "gn-ds", "gt-ds", "mua-ds", "mua-tonghop", "ls" };
        private static readonly HashSet<string> _gnGhi = new(StringComparer.OrdinalIgnoreCase) { "gn-luu", "gt-luu", "mua-luu", "pb-luu" };
        private static readonly HashSet<string> _gnXoa = new(StringComparer.OrdinalIgnoreCase) { "gn-xoa", "gt-xoa", "mua-xoa", "pb-xoa" };
        private static readonly HashSet<string> _gnDkXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };
        private static readonly HashSet<string> _gnDkGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _gnDkXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        public IActionResult GiaoNhanXe() => ChanTrangCon("thongtintaisan_giaonhanxecontroller") ?? View("~/Views/QuanLyTaiSan/ThongTinTaiSan/GiaoNhanXe.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        public IActionResult MuaGiao() => View("~/Views/QuanLyTaiSan/ThongTinTaiSan/MuaGiao.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> GiaoNhanApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                string nhom = _gnDoc.Contains(id) ? "gn-doc" : _gnGhi.Contains(id) ? "gn-ghi" : _gnXoa.Contains(id) ? "gn-xoa" : throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền phân hệ Tài sản.");
                if (nhom == "gn-ghi" && !q.IsCapNhat) throw new Exception("Bạn không có quyền cập nhật tài sản.");
                if (nhom == "gn-xoa" && !q.IsXoa) throw new Exception("Bạn không có quyền xoá.");
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("thongtintaisan/" + nhom + "/" + id, SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> GiaoNhanDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_gnDkXem.Contains(id) && !_gnDkGhi.Contains(id) && !_gnDkXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền phân hệ Tài sản.");
                if (_gnDkGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền đính kèm tệp.");
                if (_gnDkXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                var o = await SbCauNoiJson.DocBody(Request);
                var loai = (o["RefType"]?.ToString() ?? "").Trim().ToUpperInvariant();
                bool khongLoai = loai.Length == 0;
                o["RefType"] = loai == "XEGN" ? "XEGN" : "XEGT";   // ép loại — không đọc/ghi chứng từ khác
                var r = await PostAPIAsync("ketoan-tienich/" + id, SbCauNoiJson.ThanhJson(o));
                if (!r.Status && khongLoai && (id == "dinh-kem-tai" || id == "dinh-kem-xoa"))
                {
                    o["RefType"] = "XEGN";
                    var r2 = await PostAPIAsync("ketoan-tienich/" + id, SbCauNoiJson.ThanhJson(o));
                    if (r2.Status) r = r2;
                }
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}

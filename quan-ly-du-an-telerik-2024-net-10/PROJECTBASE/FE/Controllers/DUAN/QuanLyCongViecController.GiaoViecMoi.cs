using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using System;

namespace FE.Controllers.DUAN
{
    // 12/12/2026 — popup «Giao việc mới» (Mô tả smartbee 1.3, wwwroot/js/sb-giaoviec-moi.js, SBGiaoViecMoi.mo({...})).
    // Đọc: dùng chung /QuanLyCongViec/KhoiLuong (lệnh gvm-khoitao · gvm-nhansu · kh · khanang của sp_QCV_KHOILUONG).
    // Lưu: (1) gvm-quyen — SP kiểm thẩm quyền lãnh đạo / quản lý (fn_QCV_GiaoViecMoi_CoQuyen);
    //      (2) API thêm công việc SẴN CÓ quanlycongviec/insert (như «Đăng ký việc mới», AssignTo = người thực hiện → thông báo + nhắc giao việc của CORE);
    //      (3) gvm-sau — gắn khối lượng kế hoạch (DUAN_CONGVIEC_KHOILUONG), mức ưu tiên, XÁC NHẬN ngay + lịch sử [XACNHAN].
    public partial class QuanLyCongViecController
    {
        public class GiaoViecMoiReq
        {
            public Guid? DuAnId { get; set; }
            public Guid? NguoiId { get; set; }
            public string? TenCongViec { get; set; }
            public Guid? DmCongViecId { get; set; }
            public Guid? LoaiCongViecId { get; set; }
            public string? DonVi { get; set; }
            public decimal? KhoiLuong { get; set; }
            public decimal? GioMoiDonVi { get; set; }
            public DateTime? TuNgay { get; set; }
            public DateTime? DenNgay { get; set; }
            public byte? MucUuTien { get; set; }
            public string? KetQuaCanDat { get; set; }
            public string? ThuMucTep { get; set; }
        }

        private static string? LoiGvm(ResponseData? r) => r == null ? "Không kết nối được máy chủ." : (r.Status ? null : (string.IsNullOrWhiteSpace(r.Message) ? "Lỗi máy chủ." : r.Message));

        [HttpPost]
        public IActionResult GiaoViecMoiLuu([FromBody] GiaoViecMoiReq p)
        {
            try
            {
                if (p == null) return Json(new { IsSuccess = false, Message = "Thiếu dữ liệu." });
                var ten = (p.TenCongViec ?? "").Trim();
                var kq = (p.KetQuaCanDat ?? "").Trim();
                if (p.DuAnId == null || p.DuAnId == Guid.Empty) return Json(new { IsSuccess = false, Message = "Chọn dự án." });
                if (p.NguoiId == null || p.NguoiId == Guid.Empty) return Json(new { IsSuccess = false, Message = "Chọn nhân sự thực hiện." });
                if (ten.Length == 0) return Json(new { IsSuccess = false, Message = "Nhập tên công việc." });
                if (p.TuNgay == null || p.DenNgay == null) return Json(new { IsSuccess = false, Message = "Chọn ngày bắt đầu và hạn hoàn thành." });
                if (p.DenNgay.Value.Date < p.TuNgay.Value.Date) return Json(new { IsSuccess = false, Message = "Hạn hoàn thành phải từ ngày bắt đầu trở đi." });
                if (kq.Length == 0) return Json(new { IsSuccess = false, Message = "Nhập kết quả cần đạt." });
                if (p.KhoiLuong.HasValue && p.KhoiLuong <= 0) return Json(new { IsSuccess = false, Message = "Số lượng giao phải lớn hơn 0." });

                var chung = new { p.DuAnId, NguoiId = p.NguoiId, TenCongViec = ten, p.DmCongViecId, p.DonVi, KhoiLuong = p.KhoiLuong, GioMoiDonVi = p.GioMoiDonVi, MucUuTien = p.MucUuTien };
                var duLieu = JsonConvert.SerializeObject(chung);

                // (1) thẩm quyền — chặn trước khi tạo việc
                var q = this.PostAPI(URL_API.QCV_KHOILUONG, new { Lenh = "gvm-quyen", CongViecId = (Guid?)null, DuLieu = duLieu });
                var loi = LoiGvm(q); if (loi != null) return Json(new { IsSuccess = false, Message = loi });

                // (2) thêm công việc qua API sẵn có
                double? gio = p.KhoiLuong.HasValue && p.GioMoiDonVi.HasValue ? Math.Round((double)(p.KhoiLuong.Value * p.GioMoiDonVi.Value), 2) : (double?)null;
                var me = GetUserId();
                var req = new MODELS.DUAN.QUANLYCONGVIEC.Requests.PostQuanLyCongViecRequest
                {
                    IsEdit = false,
                    TenCongViec = ten,
                    DuAnId = p.DuAnId,
                    LoaiCongViecId = p.LoaiCongViecId,
                    NguoiThucHienId = p.NguoiId,
                    AssignTo = p.NguoiId,
                    NguoiKiemTraId = Guid.TryParse(me?.ToString(), out var meId) ? meId : (Guid?)null,
                    TrangThaiId = 2,
                    DuKienTuNgay = p.TuNgay.Value.Date,
                    DuKienDenNgay = p.DenNgay.Value.Date,
                    GioCongDuKien = gio,
                    GhiChu = "Kết quả cần đạt: " + kq,
                    TepDinhKemIDs = "[]",
                    FolderUpload = string.IsNullOrWhiteSpace(p.ThuMucTep) ? Guid.NewGuid().ToString() : p.ThuMucTep.Trim(),
                };
                var them = this.PostAPI(URL_API.QUANLYCONGVIEC_INSERT, req);
                loi = LoiGvm(them); if (loi != null) return Json(new { IsSuccess = false, Message = loi });
                Guid? cvId = null;
                string? ngayLui = null;
                try
                {
                    var jo = Newtonsoft.Json.Linq.JToken.Parse(them.Data?.ToString() ?? "{}");
                    var v = jo is Newtonsoft.Json.Linq.JObject o ? (o["Id"] ?? o["id"]) : null;
                    if (v != null && Guid.TryParse(v.ToString(), out var g) && g != Guid.Empty) cvId = g;
                    // 14/12/2026 — P0-C (chủ dự án 13/12): ngày bắt đầu sớm hơn mức cho phép máy chủ VẪN lùi nhưng phải báo rõ (như popup công việc)
                    var tu = jo is Newtonsoft.Json.Linq.JObject o2 ? (o2["DuKienTuNgay"] ?? o2["duKienTuNgay"]) : null;
                    if (tu != null && tu.Type != Newtonsoft.Json.Linq.JTokenType.Null && DateTime.TryParse(tu.ToString(), out var tuLuu) && tuLuu.Date != p.TuNgay.Value.Date)
                        ngayLui = p.TuNgay.Value.ToString("dd/MM/yyyy") + " → " + tuLuu.ToString("dd/MM/yyyy");
                }
                catch { }

                // (3) gắn kế hoạch + mức ưu tiên + xác nhận
                var sau = this.PostAPI(URL_API.QCV_KHOILUONG, new { Lenh = "gvm-sau", CongViecId = cvId, DuLieu = duLieu });
                loi = LoiGvm(sau);
                if (loi != null) return Json(new { IsSuccess = true, CanhBao = "Đã tạo công việc nhưng chưa gắn được kế hoạch / xác nhận: " + loi, CongViecId = cvId, NgayLui = ngayLui });
                object? data = null;
                try { data = sau.Data == null ? null : Newtonsoft.Json.Linq.JToken.Parse(sau.Data.ToString()!); } catch { }
                return Content(JsonConvert.SerializeObject(new { IsSuccess = true, CongViecId = cvId, Data = data, NgayLui = ngayLui }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}

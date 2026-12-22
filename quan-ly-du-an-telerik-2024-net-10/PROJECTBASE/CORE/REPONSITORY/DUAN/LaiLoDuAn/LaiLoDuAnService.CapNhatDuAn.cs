using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 12/12/2026 — «Cập nhật / Thêm dự án» 3 tab (tệp mô tả «Cập nhật dư an.docx»): DOCUMENTS/DuAn/duan_capnhat_3tab_12-12.sql.
    ///   Tab 2 «Giá trị hợp đồng»   sp_DUAN_HopDongGiaTri   (chỉ người xem được hợp đồng — BE truyền xemHD)
    ///   Tab 3 «Kế hoạch thực hiện» sp_DUAN_KeHoachThucHien (lưới riêng, khi lưu đồng bộ vào kế hoạch chi phí sẵn có DUAN_KEHOACH_CHIPHI)
    ///   Văn bản «Kế hoạch triển khai» sp_DUAN_KHTK_VanBan (chỉ đọc, không tiền) để BE dựng Word / PDF theo mẫu.
    /// SP trả một cột Json → trả nguyên cây JSON.
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        /// <param name="lenh">DOC | LICHSU (đọc) · LUU | PHUCHOI (ghi)</param>
        BaseResponse<object> HopDongGiaTri(string lenh, LaiLoDuAnRequest r, bool xemHD, string? nguoi);
        BaseResponse<object> HopDongThoiHan(string lenh, LaiLoDuAnRequest r, string? nguoi);
        /// <param name="lenh">DOC | LICHSU (đọc) · LUU | PHUCHOI (ghi)</param>
        BaseResponse<object> KeHoachThucHien(string lenh, LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi);
        // 15/12: phiên bản kế hoạch (dự toán trước HĐ → kế hoạch gốc → điều chỉnh) — sp_DUAN_KHTH_PhienBan
        BaseResponse<object> KeHoachPhienBan(string lenh, LaiLoDuAnRequest r, string? nguoi);
        BaseResponse<object> KeHoachMauDs(Guid? duAnId, string? nguoi, bool tatCa, string? tim);   // 15/12 chép kế hoạch từ dự án khác
        BaseResponse<System.Text.Json.Nodes.JsonNode> KhtkVanBan(Guid? duAnId, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong);
    }

    public partial class LaiLoDuAnService
    {
        public BaseResponse<object> HopDongGiaTri(string lenh, LaiLoDuAnRequest r, bool xemHD, string? nguoi)
        {
            try
            {
                CanCo(xemHD, "Chỉ CEO / người toàn quyền Quản lý dự án / Kế toán xem và sửa giá trị hợp đồng.");
                CanCo(r.DuAnId.HasValue, "Lưu Thông tin chung của dự án trước.");
                var bo = Chay("sp_DUAN_HopDongGiaTri", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi), ("@iXemHD", xemHD));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>14/12 tối: tab 01 «Hợp đồng và mốc thời gian» — ngày BLTHHĐ, thời gian thực hiện → hạn chót tự tính (sp_DUAN_HopDong_ThoiHan; BE kiểm quyền sửa dự án)</summary>
        public BaseResponse<object> HopDongThoiHan(string lenh, LaiLoDuAnRequest r, string? nguoi)
        {
            try
            {
                CanCo(r.DuAnId.HasValue || lenh == "DOC", "Lưu Thông tin chung của dự án trước.");   // 14/12 tối: DOC không mã dự án = chỉ ngày lễ
                var bo = Chay("sp_DUAN_HopDong_ThoiHan", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 15/12: phiên bản kế hoạch — DS (đọc) · CHUP · XOA · THAMSO (ghi); ảnh chụp bất biến, chỉ huỷ mềm có lý do
        public BaseResponse<object> KeHoachPhienBan(string lenh, LaiLoDuAnRequest r, string? nguoi)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Lưu Thông tin chung của dự án trước.");
                var bo = Chay("sp_DUAN_KHTH_PhienBan", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iId", r.Id), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 15/12: danh sách dự án khác đã có kế hoạch thực hiện để chép làm mẫu (chỉ đọc; tatCa do BE quyết theo XemToanBoDuAn)
        public BaseResponse<object> KeHoachMauDs(Guid? duAnId, string? nguoi, bool tatCa, string? tim)
        {
            try
            {
                var bo = Chay("sp_DUAN_KHTH_MauDs", CommandType.StoredProcedure,
                    ("@iDuAnId", duAnId), ("@iNguoi", nguoi), ("@iTatCa", tatCa), ("@iTim", tim));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? new System.Text.Json.Nodes.JsonArray() : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KeHoachThucHien(string lenh, LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnDuocPhanCong, string? nguoi)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Lưu Thông tin chung của dự án trước.");
                var bo = Chay("sp_DUAN_KeHoachThucHien", CommandType.StoredProcedure,
                    ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<System.Text.Json.Nodes.JsonNode> KhtkVanBan(Guid? duAnId, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            var kq = new BaseResponse<System.Text.Json.Nodes.JsonNode>();
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                CanCo(duAnId.HasValue, "Chọn một dự án.");
                var bo = Chay("sp_DUAN_KHTK_VanBan", CommandType.StoredProcedure,
                    ("@iDuAnId", duAnId), ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iMucXem", mucXem));
                var json = string.Concat((bo.FirstOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                CanCo(!string.IsNullOrWhiteSpace(json), "Không đọc được dữ liệu kế hoạch triển khai của dự án.");
                kq.Data = System.Text.Json.Nodes.JsonNode.Parse(json)!;
            }
            catch (Exception ex) { kq.Error = true; kq.Message = ex.Message; }
            return kq;
        }
    }
}

using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    // 12/12/2026 — BỘ MÁY DANH MỤC CHUNG: danh mục đơn giản mở bằng một lưới chuẩn ngay trong «Danh mục dùng chung»
    // (js/sb-dm-chung.js) thay vì nhúng màn cũ. POST /DanhMucDungChung/Chung/{dm|ds|chon|luu|xoa|phuchoi|ngung|ls} → BE api/danhmucchung/*
    // (BE kiểm quyền theo controller của từng danh mục). Màn cũ + đường dẫn cũ vẫn giữ (nút «Mở trang riêng»).
    // Danh sách dưới đây phải khớp DM_CHUNG_CAUHINH (SQL danhmuc_chung_bomay_dot1_12-12.sql) — thêm danh mục: thêm dòng cấu hình SQL + tên ở đây.
    public partial class DanhMucDungChungController
    {
        public static readonly HashSet<string> BO_MAY = new(StringComparer.OrdinalIgnoreCase)
        {
            "LoaiPhep", "LyDo", "DanToc", "TonGiao", "NganHang", "DonViTinh", "LoaiHopDong", "LoaiHopDongLaoDong",
            "HinhThucDaoTao", "HinhThucKhenThuong", "DanhHieuKhenThuong", "LoaiHangHoa", "HangSanXuat",
            "LoaiCongViec", "LoaiTaiChinh", "LoaiDuAn", "LoaiHoSo",
            // đợt 2 (danhmuc_chung_bomay_dot2_12-12.sql): danh mục có dòng cha + Ca làm việc (ô giờ). Đơn vị KHÔNG ở đây (chỉ làm nguồn ô chọn, giữ màn riêng)
            "PhongBan", "ChucVu", "ChucDanh", "NhomChucDanh", "LoaiTaiKhoan", "CaLamViec", "GiaiDoanDuAn",
            "LoaiChiPhi", "PHANLOAITHUCHI", "ChungLoaiTaiSan", "LoaiTaiSan",
            // đợt 3 (danhmuc_chung_bomay_dot3_12-12.sql): khoá số (Quốc tịch, Mối quan hệ — xoá hẳn khi chưa dùng, phục hồi từ nhật ký) + Nhà cung cấp,
            // Tài khoản chuyển (theo ngân hàng), Công việc trong giai đoạn (theo giai đoạn)
            "QuocTich", "MoiQuanHe", "NhaCungCap", "TAIKHOANCHUYEN", "CongViecTrongGiaiDoan",
            // đợt 4 (danhmuc_chung_bomay_dot4_12-12.sql): Hàng hoá (theo đơn vị, mã không trùng toàn bảng), Trạng thái tài sản (khoá tự tăng)
            "HangHoa", "TrangThaiTaiSan",
            // đợt 5 (danhmuc_chung_bomay_dot5_12-12.sql): Xe (ô ngày, người quản lý = tài khoản), Hệ số lương (theo chức danh)
            "QuanLyXe", "HeSoLuong",
            // đợt 6 (danhmuc_chung_bomay_dot6_12-12.sql): Khách hàng (chống trùng tên chuẩn hoá + MST, đổi tên đồng bộ dự án; gộp / logo ở màn riêng),
            // 3 danh mục nhân sự hệ thống (quyền theo Thông tin nhân sự — QUYEN_THEO)
            "ChuDauTu", "TrinhDoChuyenMon", "TinhTrangHonNhan", "QuanLyNhaNuoc",
            // đợt 7 (danhmuc_chung_bomay_dot7_12-12.sql): Kỹ năng, Loại văn bản, Nơi làm việc dự án, Giai đoạn cơ hội, Loại xử lý tài sản,
            // Tài khoản kế toán (cây cha – con), Tỷ giá (một tiền tệ một tỷ giá mỗi ngày), Nguồn chi
            "KyNang", "LoaiVanBan", "NoiLamViecChinhLy", "GiaiDoanCoHoi", "LoaiXuLy", "TaiKhoanKeToan", "TyGia", "NguonChi",
            // đợt 8 (danhmuc_chung_bomay_dot8_12-12.sql): Phụ cấp (mã khoá khi sửa), Ngạch lương, Ngày nghỉ lễ (tháng lương đã chi khoá),
            // Độ ưu tiên / Tình trạng yêu cầu / Loại luân chuyển (chỉ sửa)
            "PayrollAllowance", "NgachLuong", "NgayNghiLe", "DoUuTienYeuCau", "TinhTrangYeuCau", "LoaiLuanChuyen",
            // đợt 9 (danhmuc_chung_bomay_dot9_12-12.sql): Vai trò dự án (dòng hệ thống không xoá, mã khoá khi sửa), Chính sách ngày công,
            // Trạng thái dự án / công việc, Loại phiếu tài chính, Vai trò duyệt phiếu, Loại chứng từ (chỉ sửa tên)
            "DuAnVaiTro", "ChinhSachNgayCong", "TrangThaiDuAn", "TrangThaiCongViec", "LoaiPhieuTaiChinh", "VaiTroDuyetPhieu", "LoaiChungTu",
            // đợt 10 (danhmuc_chung_bomay_dot10_12-12.sql): Mức lương cơ sở — khép mức trước, chặn chồng ngày, giữ số tháng lương đã chi
            "MucLuongCoSo",
            // 13/12 quản trị chi phí Đợt 3 (duan_quantri_chiphi_dot3_13-12.sql): Lý do vượt giờ dự án (mã khoá khi sửa)
            "LyDoVuotGio"
        };

        [HttpPost]
        public async Task<IActionResult> Chung(string id, [FromBody] System.Text.Json.JsonElement thamSo)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id is not ("dm" or "ds" or "chon" or "luu" or "xoa" or "phuchoi" or "ngung" or "ls" or "nhap"))   // đợt 10: nhap = Nhập Excel / Sửa hàng loạt
                    throw new Exception("Chức năng không hợp lệ.");
                var r = await PostAPIAsync("danhmucchung/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}

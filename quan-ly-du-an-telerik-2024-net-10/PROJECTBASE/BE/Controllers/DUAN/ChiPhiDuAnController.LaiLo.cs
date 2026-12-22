using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// P&amp;L dự án · nguồn lực · nhắc hóa đơn · Server/License (màn sb-pl.js).
    /// Đặt trong ChiPhiDuAnController để dùng quyền "Quản lý chi phí dự án" sẵn có.
    /// Mức xem do BE tự suy ra:
    ///   2 = có quyền xem "Lương hàng tháng" (payrollcontroller) → thấy lương phân bổ, lãi/lỗ, biên LN, lương từng người
    ///   1 = chỉ có quyền chi phí dự án → thấy doanh thu, chi phí ngoài lương
    /// Không có quyền xem "Danh sách chi tiết" dự án (quanlyduancontroller) và không ở mức 2 → chỉ thấy dự án được phân công / chủ trì.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private ILaiLoDuAnService LaiLo => HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();

        private Guid? TaiKhoanHienTai()
        {
            var id = HttpContext.User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
            return Guid.TryParse(id, out var g) ? g : null;
        }

        private string NguoiHienTai() => HttpContext.User.Identity?.Name ?? "system";

        /// <summary>(mức xem, chỉ dự án được phân công) theo phân quyền của tài khoản đăng nhập</summary>
        private (int MucXem, bool ChiDuAnDuocPhanCong) QuyenLaiLo()
        {
            var tk = TaiKhoanHienTai();
            if (tk == null) return (0, true);
            var tkService = HttpContext.RequestServices.GetRequiredService<ITAIKHOANService>();
            var pq = tkService.GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = tk.Value });
            if (pq.Error || pq.Data == null) return (0, true);
            bool Xem(string c) => pq.Data.Any(x => x.IsXem && string.Equals(x.ControllerName, c, StringComparison.OrdinalIgnoreCase));
            int muc = Xem("payrollcontroller") ? 2 : (Xem("chiphiduancontroller") ? 1 : 0);
            // 07/12/2026 — «Dự án của tôi»: lệnh đã qua ngoại lệ hẹp BE/Helper/DaCuaToiQuyen.cs (DuAnId thân = header, người được phân công chấm công dự án)
            // → xem chi phí của CHÍNH dự án đó ở mức 1 (không lương); không lọc theo «chủ trì» vì phạm vi đã khoá đúng một dự án.
            if (muc == 0 && HttpContext.Items[BE.Helper.DaCuaToiQuyen.KHOA] is Guid) return (1, false);
            bool chiPhanCong = muc < 2 && !Xem("quanlyduancontroller");
            // 12/12/2026 — phân cấp chi phí: không có «Chi phí dự án · Xem mọi dự án» → mọi danh sách chỉ dự án được phân công (BE/Helper/ChiPhiPhanCap.cs)
            if (!chiPhanCong && !BE.Helper.ChiPhiPhanCap.MoiDuAnAnToan(HttpContext)) chiPhanCong = true;
            // …trừ khi lệnh khoá đúng một DuAnId đã được xác minh thuộc phạm vi (gồm người quản lý chấm công — SQL chỉ hiểu chủ trì + phân công nhân sự)
            if (chiPhanCong && HttpContext.Items[BE.Helper.ChiPhiPhanCap.KHOA_DA_KIEM] is true) chiPhanCong = false;
            return (muc, chiPhanCong);
        }

        private IActionResult Tra(BaseResponse<object> kq, string viec)
        {
            if (!kq.Error) return Ok(new ApiOkResponse(kq.Data));
            LogError(string.Format("{0} / Lỗi {1}", HttpContext.User.Identity?.Name, viec), new Exception(kq.Message));
            return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
        }

        // 03/12/2026: Đối chiếu chi phí (nguồn dùng chung) — quyền xem «Quản lý chi phí dự án»
        [HttpPost, Route("doi-chieu-chi-phi")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DoiChieuChiPhi(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.DoiChieuChiPhi(request, muc, chiPhanCong), "DoiChieuChiPhi");
        }

        [HttpPost, Route("lailo-get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoGetList(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.LaiLoGetList(request, muc, TaiKhoanHienTai(), chiPhanCong), "LaiLoGetList");
        }

        [HttpPost, Route("lailo-phanbo-trang-thai")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoPhanBoTrangThai(LaiLoDuAnRequest request) => Tra(LaiLo.PhanBoTrangThai(), "PhanBoTrangThai");

        [HttpPost, Route("lailo-phanbo-tinh")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoPhanBoTinh(LaiLoDuAnRequest request) => Tra(LaiLo.PhanBoTinh(request, QuyenLaiLo().MucXem >= 2), "PhanBoTinh");

        // Chốt / khóa: ghi dữ liệu lương phân bổ → cần quyền duyệt chi phí dự án VÀ quyền xem lương
        [HttpPost, Route("lailo-phanbo-chot")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult LaiLoPhanBoChot(LaiLoDuAnRequest request)
        {
            if (QuyenLaiLo().MucXem < 2) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Cần quyền xem lương để chốt phân bổ."));
            return Tra(LaiLo.PhanBoChot(request, NguoiHienTai()), "PhanBoChot");
        }

        [HttpPost, Route("lailo-phanbo-mo-khoa")]
        [AttributePermission(Action = ActionType.DUYET)]
        public IActionResult LaiLoPhanBoMoKhoa(LaiLoDuAnRequest request)
        {
            if (QuyenLaiLo().MucXem < 2) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Cần quyền xem lương để mở khóa phân bổ."));
            return Tra(LaiLo.PhanBoMoKhoa(request), "PhanBoMoKhoa");
        }

        [HttpPost, Route("lailo-nguon-luc")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoNguonLuc(LaiLoDuAnRequest request) => Tra(LaiLo.NguonLuc(request), "NguonLuc");

        [HttpPost, Route("lailo-nhac-hoa-don")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoNhacHoaDon(LaiLoDuAnRequest request) => Tra(LaiLo.NhacHoaDon(request), "NhacHoaDon");

        [HttpPost, Route("lailo-hoa-don-xac-nhan")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult LaiLoXacNhanHoaDon(LaiLoDuAnRequest request) => Tra(LaiLo.XacNhanHoaDon(request, NguoiHienTai()), "XacNhanHoaDon");

        [HttpPost, Route("lailo-hop-dong-lich")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoHopDongLich(LaiLoDuAnRequest request) => Tra(LaiLo.HopDongLichList(), "HopDongLichList");

        [HttpPost, Route("lailo-hop-dong-lich-save")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult LaiLoHopDongLichSave(LaiLoDuAnRequest request) => Tra(LaiLo.HopDongLichSave(request, NguoiHienTai()), "HopDongLichSave");

        [HttpPost, Route("lailo-chi-phi-dinh-ky")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult LaiLoChiPhiDinhKy(LaiLoDuAnRequest request) => Tra(LaiLo.ChiPhiDinhKyList(request), "ChiPhiDinhKyList");

        [HttpPost, Route("lailo-chi-phi-dinh-ky-save")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult LaiLoChiPhiDinhKySave(LaiLoDuAnRequest request) => Tra(LaiLo.ChiPhiDinhKySave(request, NguoiHienTai()), "ChiPhiDinhKySave");

        [HttpPost, Route("lailo-chi-phi-dinh-ky-delete")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult LaiLoChiPhiDinhKyDelete(LaiLoDuAnRequest request) => Tra(LaiLo.ChiPhiDinhKyDelete(request, NguoiHienTai()), "ChiPhiDinhKyDelete");

        [HttpPost, Route("lailo-ty-gia-save")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult LaiLoTyGiaSave(LaiLoDuAnRequest request) => Tra(LaiLo.TyGiaSave(request, NguoiHienTai()), "TyGiaSave");

        /* ---------- 03/12/2026: Điều hành tài chính dự án (tab «Điều hành» Dashboard tài chính · sb-dieuhanh-tc.js) ---------- */
        [HttpPost, Route("dieuhanh-tong-hop")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DieuHanhTongHop(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.DieuHanh(request, muc, TaiKhoanHienTai(), chiPhanCong), "DieuHanh");
        }

        // gửi nhắc: người nhận do SP xác định (người duyệt, kế toán, người tạm ứng, chủ trì dự án, ceo)
        [HttpPost, Route("dieuhanh-gui-nhac")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DieuHanhGuiNhac(LaiLoDuAnRequest request) => Tra(LaiLo.DieuHanhGuiNhac(request, NguoiHienTai()), "DieuHanhGuiNhac");

        // sửa ô trên sheet (danh sách trắng trong SP, có nhật ký + phục hồi)
        [HttpPost, Route("dieuhanh-sua")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult DieuHanhSua(LaiLoDuAnRequest request) => Tra(LaiLo.DieuHanhSua(request, NguoiHienTai()), "DieuHanhSua");

        [HttpPost, Route("dieuhanh-lich-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DieuHanhLichSu(LaiLoDuAnRequest request) => Tra(LaiLo.DieuHanhLichSu(request), "DieuHanhLichSu");

        [HttpPost, Route("dieuhanh-phuc-hoi")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult DieuHanhPhucHoi(LaiLoDuAnRequest request) => Tra(LaiLo.DieuHanhPhucHoi(request, NguoiHienTai()), "DieuHanhPhucHoi");

        /* ---------- 03/12/2026: Tài chính dự án (chi thưởng / phân bổ) · Tài chính cá nhân — quyền: xem lương = tất cả; không thì dự án mình chủ trì; cá nhân = chính mình ---------- */
        [HttpPost, Route("chithuong-danh-sach")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ChiThuongDanhSach(LaiLoDuAnRequest request) => Tra(LaiLo.ChiThuongDanhSach(request, TaiKhoanHienTai(), QuyenLaiLo().MucXem < 2), "ChiThuongDanhSach");

        [HttpPost, Route("chithuong-chi-tiet")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ChiThuongChiTiet(LaiLoDuAnRequest request) => Tra(LaiLo.ChiThuongChiTiet(request, TaiKhoanHienTai(), QuyenLaiLo().MucXem < 2), "ChiThuongChiTiet");

        [HttpPost, Route("chithuong-luu")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ChiThuongLuu(LaiLoDuAnRequest request) => Tra(LaiLo.ChiThuongLuu(request, NguoiHienTai(), TaiKhoanHienTai(), QuyenLaiLo().MucXem >= 2), "ChiThuongLuu");

        [HttpPost, Route("chithuong-lich-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ChiThuongLichSu(LaiLoDuAnRequest request) => Tra(LaiLo.ChiThuongLichSu(request), "ChiThuongLichSu");

        // 08/12/2026 — Điều phối theo điểm đóng góp (chủ trì/quyền lương); công khai chỉ CEO hoặc người có quyền lương (MucXem>=2)
        [HttpPost, Route("chithuong-phan-bo")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ChiThuongPhanBo(LaiLoDuAnRequest request) => Tra(LaiLo.ChiThuongPhanBo(request, NguoiHienTai(), TaiKhoanHienTai(), QuyenLaiLo().MucXem >= 2), "ChiThuongPhanBo");

        [HttpPost, Route("chithuong-cong-khai")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ChiThuongCongKhai(LaiLoDuAnRequest request) => Tra(LaiLo.ChiThuongCongKhai(request, NguoiHienTai(), QuyenLaiLo().MucXem >= 2), "ChiThuongCongKhai");

        // tài chính cá nhân: ai cũng xem được của mình (không cần quyền màn), xem người khác cần quyền xem lương
        [HttpPost, Route("taichinh-ca-nhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TaiChinhCaNhan(LaiLoDuAnRequest request)
        {
            var toi = TaiKhoanHienTai();
            if (toi == null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chưa đăng nhập."));
            var xem = request.TaiKhoanXemId ?? toi.Value;
            if (xem != toi.Value && QuyenLaiLo().MucXem < 2) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chỉ xem được tài chính của chính bạn."));
            return Tra(LaiLo.TaiChinhCaNhan(request, xem), "TaiChinhCaNhan");
        }

        // 04/12/2026 — «Phòng quản lý»: ai cũng xem số việc của phòng mình; thu nhập người khác chỉ khi có quyền xem tài chính người khác
        [HttpPost, Route("taichinh-phong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TaiChinhPhong(LaiLoDuAnRequest request)
        {
            var toi = TaiKhoanHienTai();
            if (toi == null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chưa đăng nhập."));
            return Tra(LaiLo.TaiChinhPhong(request, toi.Value, QuyenLaiLo().MucXem >= 2), "TaiChinhPhong");
        }
    }
}

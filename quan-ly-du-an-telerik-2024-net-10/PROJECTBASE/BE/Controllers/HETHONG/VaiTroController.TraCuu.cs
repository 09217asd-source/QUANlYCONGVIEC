using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.PHANQUYENTRACUU;

namespace BE.Controllers.HETHONG
{
    // 03/12/2026 — api/vaitro/tracuu-*: tra cứu phân quyền hai chiều. Dùng chung quyền XEM của trang Vai trò.
    public partial class VaiTroController
    {
        private IActionResult TcBat(System.Func<IPhanQuyenTraCuuService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IPhanQuyenTraCuuService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("tracuu-danhmuc")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuDanhMuc() => TcBat(s => s.DanhMuc());
        [HttpPost, Route("tracuu-nguoi")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuNguoi(PhanQuyenTraCuuRequest r) => TcBat(s => s.TheoNguoi(r ?? new()));
        // 12/12/2026: «Ai đang có quyền» một chức năng (màn /Menu) — Xem trang Vai trò
        [HttpPost, Route("tracuu-aicoquyen")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuAiCoQuyen(PhanQuyenTraCuuRequest r) => TcBat(s => s.AiCoQuyen(r ?? new()));
        [HttpPost, Route("tracuu-taikhoan")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuTaiKhoan(PhanQuyenTraCuuRequest r) => TcBat(s => s.CuaTaiKhoan(r ?? new()));
        // 06/12/2026: sao chép quyền A → B, C… (gán cùng vai trò của A) — Cập nhật trang Vai trò; lịch sử: Xem
        private string NguoiGoi => (User?.Identity?.Name ?? "").Trim();
        [HttpPost, Route("tracuu-chepquyen")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult ChepQuyen(ChepQuyenRequest r) => TcBat(s => s.ChepQuyen(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-chepquyen-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult ChepQuyenPhucHoi(ChepQuyenRequest r) => TcBat(s => s.ChepQuyenPhucHoi(NguoiGoi, r ?? new()));
        // 06/12/2026: sơ đồ phân quyền — thêm / bỏ người khỏi vai trò (Cập nhật trang Vai trò; phục hồi = tracuu-chepquyen-phuchoi theo Lo)
        [HttpPost, Route("tracuu-ganvaitro")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult GanVaiTro(ChepQuyenRequest r) => TcBat(s => s.GanVaiTro(NguoiGoi, r ?? new()));
        // 07/12/2026: quyền riêng từng người (thu hẹp) — đọc: Xem; lưu / phục hồi: Cập nhật trang Vai trò
        [HttpPost, Route("tracuu-quyenrieng")][AttributePermission(Action = ActionType.XEM)] public IActionResult QuyenRieng(QuyenRiengRequest r) => TcBat(s => s.QuyenRiengDoc(r ?? new()));
        [HttpPost, Route("tracuu-quyenrieng-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult QuyenRiengLuu(QuyenRiengRequest r) => TcBat(s => s.QuyenRiengLuu(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-quyenrieng-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult QuyenRiengPhucHoi(QuyenRiengRequest r) => TcBat(s => s.QuyenRiengPhucHoi(NguoiGoi, r ?? new()));
        // 07/12/2026: rà soát + sửa nhóm quyền (vai trò) — đọc: Xem; sửa / phục hồi: Cập nhật trang Vai trò + chỉ ceo/admin (SP chặn 52150/52155)
        // 07/12/2026 lượt 4 — màn «Phân quyền từng người» (/VaiTro): đọc = Xem; ghi = Cập nhật + chỉ admin (SP chặn 52160/52167)
        [HttpPost, Route("tracuu-quyenrieng-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult QuyenRiengDanhSach() => TcBat(s => s.QuyenRiengDanhSach());
        [HttpPost, Route("tracuu-nhomquyen-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NhomQuyenLuu(NhomQuyenRequest r) => TcBat(s => s.NhomQuyenLuu(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-nhomquyen-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NhomQuyenPhucHoi(NhomQuyenRequest r) => TcBat(s => s.NhomQuyenPhucHoi(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-nhomquyen-ls")][AttributePermission(Action = ActionType.XEM)] public IActionResult NhomQuyenLichSu(NhomQuyenRequest r) => TcBat(s => s.NhomQuyenLichSu(r ?? new()));
        // 11/12/2026: bộ quyền mặc định của vai trò — đọc: Xem; đặt lại / phục hồi / lưu mặc định: Cập nhật + chỉ admin (SP chặn 52402)
        [HttpPost, Route("tracuu-macdinh")][AttributePermission(Action = ActionType.XEM)] public IActionResult MacDinhDoc(VaiTroMacDinhRequest r) => TcBat(s => s.VaiTroMacDinh(NguoiGoi, new VaiTroMacDinhRequest { Lenh = "DOC", VaiTroId = r?.VaiTroId }));
        [HttpPost, Route("tracuu-macdinh-ghi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult MacDinhGhi(VaiTroMacDinhRequest r) => TcBat(s => s.VaiTroMacDinh(NguoiGoi, r ?? new()));
        // 07/12/2026: mẫu vị trí — danh sách (Xem) + áp cho nhiều người (Cập nhật; SP chỉ cho admin)
        [HttpPost, Route("tracuu-mauvitri-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult MauViTriDanhSach() => TcBat(s => s.MauViTriDanhSach());
        [HttpPost, Route("tracuu-mauvitri-ap")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult MauViTriAp(NhomQuyenRequest r) => TcBat(s => s.MauViTriAp(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-rasoat")][AttributePermission(Action = ActionType.XEM)] public IActionResult RaSoatVaiTro() => TcBat(s => s.RaSoatVaiTro());
        [HttpPost, Route("tracuu-rasoat-sua")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult SuaVaiTro(SuaVaiTroRequest r) => TcBat(s => s.SuaVaiTro(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-rasoat-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult SuaVaiTroPhucHoi(SuaVaiTroRequest r) => TcBat(s => s.SuaVaiTroPhucHoi(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-chepquyen-ls")][AttributePermission(Action = ActionType.XEM)] public IActionResult ChepQuyenLichSu(ChepQuyenRequest r) => TcBat(s => s.ChepQuyenLichSu(r ?? new()));
        // 06/12/2026: bảng quyền theo người — ai có quyền gì, chức năng gì (Xem)
        [HttpPost, Route("tracuu-matran")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuMaTran(PhanQuyenTraCuuRequest r) => TcBat(s => s.MaTran(r ?? new()));
        [HttpPost, Route("tracuu-quyen")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuQuyen(PhanQuyenTraCuuRequest r) => TcBat(s => s.TheoQuyen(r ?? new()));
        // 09/12/2026: sắp xếp / di dời chức năng vào nhóm quyền (đọc: Xem; ghi: Cập nhật + SP chỉ cho admin) + phát hiện quyền trùng của một người (Xem)
        [HttpPost, Route("tracuu-sapxep-doc")][AttributePermission(Action = ActionType.XEM)] public IActionResult SapXepDoc() => TcBat(s => s.SapXepNhomDoc());
        [HttpPost, Route("tracuu-sapxep-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult SapXepLuu(SapXepNhomRequest r) => TcBat(s => s.SapXepNhomLuu(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-sapxep-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult SapXepPhucHoi(SapXepNhomRequest r) => TcBat(s => s.SapXepNhomPhucHoi(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-sapxep-nhom")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult SapXepNhom(SapXepNhomRequest r) => TcBat(s => s.SapXepNhomLuuNhom(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-trunglap")][AttributePermission(Action = ActionType.XEM)] public IActionResult TraCuuTrungLap(PhanQuyenTraCuuRequest r) => TcBat(s => s.PhanQuyenTrungLap(r ?? new()));
        // 13/12/2026 R2: ma trận quyền lưu một lần + số tài khoản theo vai trò (SP chặn lần nữa: admin hoặc Sửa «Vai trò»)
        [HttpPost, Route("tracuu-luulo")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult PhanQuyenLuuLo(PhanQuyenLuuLoRequest r) => TcBat(s => s.PhanQuyenLuuLo(NguoiGoi, r ?? new()));
        [HttpPost, Route("tracuu-taikhoan-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult TaiKhoanQuyenDs(TaiKhoanQuyenDsRequest r) => TcBat(s => s.TaiKhoanQuyenDs(r ?? new()));   // 13/12 R3
        [HttpPost, Route("tracuu-nhatky")][AttributePermission(Action = ActionType.XEM)] public IActionResult PhanQuyenNhatKy(PhanQuyenNhatKyRequest r) => TcBat(s => s.PhanQuyenNhatKy(NguoiGoi, r ?? new()));   // 13/12 R4 (SP chặn lần nữa 52410)
        [HttpPost, Route("tracuu-sysmenu-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult SysMenuDanhSach() => TcBat(s => s.SysMenuDanhSach());   // 13/12 R4
        [HttpPost, Route("tracuu-demtk")][AttributePermission(Action = ActionType.XEM)] public IActionResult VaiTroDemTaiKhoan() => TcBat(s => s.VaiTroDemTaiKhoan());
        [HttpPost, Route("tracuu-nhommau")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NhomMau(PhanQuyenTraCuuRequest r) => TcBat(s => s.NhomMauTuNguoi(NguoiGoi, r ?? new()));
    }
}

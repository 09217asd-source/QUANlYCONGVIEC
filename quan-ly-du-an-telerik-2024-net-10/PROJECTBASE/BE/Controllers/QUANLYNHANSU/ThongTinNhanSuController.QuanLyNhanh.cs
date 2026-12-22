using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.NHANSUNHANH;

namespace BE.Controllers.QUANLYNHANSU
{
    // 03/12/2026 — Nhân sự › tab «Quản lý nhanh»: api/thongtinnhansu/nsn-*. DÙNG CHUNG quyền màn «Thông tin nhân sự»
    // (xem = XEM, sửa / phục hồi = CAPNHAT) — không tạo quyền mới. SQL: DOCUMENTS/NhanSu/QuanLyNhanh/nhansu_quanlynhanh_tochuc_03-12.sql
    public partial class ThongTinNhanSuController
    {
        private IActionResult NsnBat(System.Func<INhanSuNhanhService, MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<INhanSuNhanhService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "thongtinnhansu/" + ten + ": " + ex.Message)); }
        }
        [HttpPost, Route("nsn-danhmuc")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDanhMuc() => NsnBat(s => s.DanhMuc(), "nsn-danhmuc");
        [HttpPost, Route("nsn-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDanhSach(NhanSuNhanhRequest r) => NsnBat(s => s.DanhSach(r ?? new()), "nsn-ds");
        // 13/12/2026 dạng xem mới hồ sơ nhân sự: lương / quá trình / hợp đồng / phụ lục / người phụ thuộc / tệp của một người (Id) — quyền Xem TTNS; tiền thực nhận + thưởng SP tự ẩn khi không có quyền lương
        [HttpPost, Route("nsn-hoso-luong")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnHoSoLuong(NhanSuNhanhRequest r) => NsnBat(s => r?.Id is System.Guid g && g != System.Guid.Empty ? s.HoSoLuong(g) : new MODELS.BaseResponse<object> { Error = true, Message = "Thiếu hồ sơ nhân sự." }, "nsn-hoso-luong");
        [HttpPost, Route("nsn-doc")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDoc(NhanSuNhanhRequest r) => NsnBat(s => s.Doc(r ?? new()), "nsn-doc");
        [HttpPost, Route("nsn-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnLuu(NhanSuNhanhRequest r) => NsnBat(s => s.Luu(r ?? new()), "nsn-luu");
        [HttpPost, Route("nsn-lichsu")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnLichSu(NhanSuNhanhRequest r) => NsnBat(s => s.LichSu(r ?? new()), "nsn-lichsu");
        [HttpPost, Route("nsn-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnPhucHoi(NhanSuNhanhRequest r) => NsnBat(s => s.PhucHoi(r ?? new()), "nsn-phuchoi");
        [HttpPost, Route("nsn-kiemtra")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnKiemTra(NhanSuNhanhRequest r) => NsnBat(s => s.KiemTraToChuc(r ?? new()), "nsn-kiemtra");
        // 03/12: tách bạch khối trả lương / thời vụ (chỉ đọc)
        [HttpPost, Route("nsn-khoi")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnKhoi(NhanSuNhanhRequest r) => NsnBat(s => s.KhoiDem(r?.DonViId), "nsn-khoi");
        // 03/12: gắn hồ sơ ↔ dự án trực tiếp
        [HttpPost, Route("nsn-duan-gan")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDuAnGan(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnGan(r ?? new()), "nsn-duan-gan");
        [HttpPost, Route("nsn-duan-bo")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDuAnBo(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnBo(r ?? new()), "nsn-duan-bo");
        [HttpPost, Route("nsn-duan")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDuAn(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnCuaNguoi(r ?? new()), "nsn-duan");
        [HttpPost, Route("nsn-canhbao")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnCanhBao(NhanSuNhanhRequest r) => NsnBat(s => s.CanhBao(r ?? new()), "nsn-canhbao");
        [HttpPost, Route("nsn-chuyenlo")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnChuyenLo() => NsnBat(s => s.ChuyenLo(), "nsn-chuyenlo");
        [HttpPost, Route("nsn-chuyenphong")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnChuyenPhong(NhanSuNhanhRequest r) => NsnBat(s => s.ChuyenPhong(r ?? new()), "nsn-chuyenphong");
        // 03/12: quản lý 3 nhóm — chuyển nhóm · lịch sử 360° · nhân lực dự án · biến động (xem trước = cùng quyền ghi)
        [HttpPost, Route("nsn-chuyennhom")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnChuyenNhom(NhanSuNhanhRequest r) => NsnBat(s => s.ChuyenNhom(r ?? new()), "nsn-chuyennhom");
        [HttpPost, Route("nsn-chuyennhom-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnChuyenNhomDs(NhanSuNhanhRequest r) => NsnBat(s => s.ChuyenNhomDs(r ?? new()), "nsn-chuyennhom-ds");
        [HttpPost, Route("nsn-chuyennhom-hoantac")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnChuyenNhomHoanTac(NhanSuNhanhRequest r) => NsnBat(s => s.ChuyenNhomHoanTac(r ?? new()), "nsn-chuyennhom-hoantac");
        // 11/12: điều chỉnh lịch sử (từng làm phòng nào / người quản lý nào…) — SP chỉ cho admin / ceo ghi
        [HttpPost, Route("nsn-ls-dc")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnLsDc(NhanSuNhanhRequest r) => NsnBat(s => s.LichSuDieuChinh(r ?? new()), "nsn-ls-dc");
        [HttpPost, Route("nsn-360")][AttributePermission(Action = ActionType.XEM)] public IActionResult Nsn360(NhanSuNhanhRequest r) => NsnBat(s => s.LichSu360(r ?? new()), "nsn-360");
        [HttpPost, Route("nsn-da-nhanluc")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDaNhanLuc(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnNhanLuc(r ?? new()), "nsn-da-nhanluc");
        [HttpPost, Route("nsn-da-tim")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDaTim(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnTim(r ?? new()), "nsn-da-tim");
        [HttpPost, Route("nsn-da-vao")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDaVao(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnNhanVao(r ?? new()), "nsn-da-vao");
        [HttpPost, Route("nsn-da-ra")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDaRa(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnChoRa(r ?? new()), "nsn-da-ra");
        [HttpPost, Route("nsn-da-lo")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDaLo(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnLo(r ?? new()), "nsn-da-lo");
        [HttpPost, Route("nsn-da-hoantac")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDaHoanTac(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnHoanTac(r ?? new()), "nsn-da-hoantac");
        [HttpPost, Route("nsn-biendong")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnBienDong(NhanSuNhanhRequest r) => NsnBat(s => s.BienDong(r ?? new()), "nsn-biendong");
        [HttpPost, Route("nsn-luingay")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnLuiNgay(NhanSuNhanhRequest r) => NsnBat(s => s.LuiNgayVao(r ?? new()), "nsn-luingay");
        [HttpPost, Route("nsn-luingay-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnLuiNgayDs() => NsnBat(s => s.LuiNgayVaoDs(), "nsn-luingay-ds");
        [HttpPost, Route("nsn-luingay-hoantac")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnLuiNgayHoanTac(NhanSuNhanhRequest r) => NsnBat(s => s.LuiNgayVaoHoanTac(r ?? new()), "nsn-luingay-hoantac");
        [HttpPost, Route("nsn-dongdot")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDongDot(NhanSuNhanhRequest r) => NsnBat(s => s.DongDotMo(r ?? new()), "nsn-dongdot");
        [HttpPost, Route("nsn-dongdot-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnDongDotDs() => NsnBat(s => s.DongDotMoDs(), "nsn-dongdot-ds");
        [HttpPost, Route("nsn-dongdot-hoantac")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDongDotHoanTac(NhanSuNhanhRequest r) => NsnBat(s => s.DongDotMoHoanTac(r ?? new()), "nsn-dongdot-hoantac");
        [HttpPost, Route("nsn-da-ganchitra")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnDaGanChiTra(NhanSuNhanhRequest r) => NsnBat(s => s.DuAnGanTheoChiTra(r ?? new()), "nsn-da-ganchitra");
        // 03/12: xuất / nhập Excel (nhập: xem trước = cùng quyền ghi)
        [HttpPost, Route("nsn-xuat")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnXuat(NhanSuNhanhRequest r) => NsnBat(s => s.XuatCot(r ?? new()), "nsn-xuat");
        [HttpPost, Route("nsn-nhap")][AttributePermission(Action = ActionType.CAPNHAT)][RequestSizeLimit(30_000_000)] public IActionResult NsnNhap(NhanSuNhanhRequest r) => NsnBat(s => s.NhapExcel(r ?? new()), "nsn-nhap");
        [HttpPost, Route("nsn-nhap-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnNhapDs() => NsnBat(s => s.NhapExcelDs(), "nsn-nhap-ds");
        [HttpPost, Route("nsn-nhap-hoantac")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnNhapHoanTac(NhanSuNhanhRequest r) => NsnBat(s => s.NhapExcelHoanTac(r ?? new()), "nsn-nhap-hoantac");
        [HttpPost, Route("nsn-themdot")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnThemDot(NhanSuNhanhRequest r) => NsnBat(s => s.ThemDot(r ?? new()), "nsn-themdot");
        [HttpPost, Route("nsn-themdot-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnThemDotDs() => NsnBat(s => s.ThemDotDs(), "nsn-themdot-ds");
        [HttpPost, Route("nsn-themdot-hoantac")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnThemDotHoanTac(NhanSuNhanhRequest r) => NsnBat(s => s.ThemDotHoanTac(r ?? new()), "nsn-themdot-hoantac");
        // 14/12/2026 — tên Telegram trong hồ sơ (popup Thêm / Sửa): đọc = Xem, lưu = Cập nhật (hồ sơ mới = Thêm)
        [HttpPost, Route("nsn-tg-doc")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnTgDoc(NhanSuNhanhRequest r) => NsnBat(s => s.Telegram("DOC", r ?? new()), "nsn-tg-doc");
        [HttpPost, Route("nsn-tg-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnTgLuu(NhanSuNhanhRequest r) => NsnBat(s => s.Telegram("LUU", r ?? new()), "nsn-tg-luu");
        [HttpPost, Route("nsn-tg-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnTgDs(NhanSuNhanhRequest r) => NsnBat(s => s.TelegramDs("DS", r ?? new()), "nsn-tg-ds");   // 14/12 tab Telegram
        [HttpPost, Route("nsn-tg-tralai")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult NsnTgTraLai(NhanSuNhanhRequest r) => NsnBat(s => s.TelegramDs("TRALAI", r ?? new()), "nsn-tg-tralai");
        [HttpPost, Route("nsn-tg-them")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult NsnTgThem(NhanSuNhanhRequest r) => NsnBat(s => s.Telegram("LUU", r ?? new()), "nsn-tg-them");
        [HttpPost, Route("nsn-thoivu")][AttributePermission(Action = ActionType.XEM)] public IActionResult NsnThoiVu(NhanSuNhanhRequest r) => NsnBat(s => s.ThoiVuChiTra(r ?? new()), "nsn-thoivu");
    }
}

using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.DIEMTHANG;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/diemthang/* — Điểm đánh giá tháng · điểm tích luỹ · thưởng cuối năm (Phase 20, 30/11/2026). Quyền kiểm trong service/SP.
    [Route("api/diemthang")]
    [ApiController]
    public partial class DiemThangController : BaseController<DiemThangController>
    {
        private readonly IDiemThangService _svc;
        public DiemThangController(IDiemThangService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("diemthang/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("cua-toi")][AttributePermission(Action = ActionType.NONE)] public IActionResult CuaToi(DiemThangRequest r) => Bat(() => _svc.CuaToi(r ?? new()), "cua-toi");
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(DiemThangRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("tinh")][AttributePermission(Action = ActionType.NONE)] public IActionResult Tinh(DiemThangRequest r) => Bat(() => _svc.Tinh(r ?? new()), "tinh");
        [HttpPost, Route("chot")][AttributePermission(Action = ActionType.NONE)] public IActionResult Chot(DiemThangRequest r) => Bat(() => _svc.Chot(r ?? new()), "chot");
        [HttpPost, Route("cham")][AttributePermission(Action = ActionType.NONE)] public IActionResult Cham(DiemThangRequest r) => Bat(() => _svc.ChamTay(r ?? new()), "cham");
        [HttpPost, Route("cham-ds")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChamDs(DiemThangRequest r) => Bat(() => _svc.ChamTayDs(r ?? new()), "cham-ds");
        [HttpPost, Route("cham-xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChamXoa(DiemThangRequest r) => Bat(() => _svc.ChamTayXoa(r ?? new()), "cham-xoa");
        [HttpPost, Route("khieu-nai")][AttributePermission(Action = ActionType.NONE)] public IActionResult KhieuNai(DiemThangRequest r) => Bat(() => _svc.KhieuNai(r ?? new()), "khieu-nai");
        [HttpPost, Route("thang-diem")][AttributePermission(Action = ActionType.NONE)] public IActionResult ThangDiem(DiemThangRequest r) => Bat(() => _svc.ThangDiem(r ?? new()), "thang-diem");
        [HttpPost, Route("thang-diem-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult ThangDiemLuu(DiemThangRequest r) => Bat(() => _svc.ThangDiemLuu(r ?? new()), "thang-diem-luu");
        [HttpPost, Route("thuong-nam")][AttributePermission(Action = ActionType.NONE)] public IActionResult ThuongNam(DiemThangRequest r) => Bat(() => _svc.ThuongNam(r ?? new()), "thuong-nam");
        [HttpPost, Route("dieu-chinh")][AttributePermission(Action = ActionType.NONE)] public IActionResult DieuChinh(DiemThangRequest r) => Bat(() => _svc.DieuChinh(r ?? new()), "dieu-chinh");
        [HttpPost, Route("so-sanh")][AttributePermission(Action = ActionType.NONE)] public IActionResult SoSanh(DiemThangRequest r) => Bat(() => _svc.SoSanh(r ?? new()), "so-sanh");
        [HttpPost, Route("tong-cong-ty")][AttributePermission(Action = ActionType.NONE)] public IActionResult TongCongTy(DiemThangRequest r) => Bat(() => _svc.TongCongTy(r ?? new()), "tong-cong-ty");   // 10/12/2026
        [HttpPost, Route("ly-do-tru")][AttributePermission(Action = ActionType.NONE)] public IActionResult LyDoTru(DiemThangRequest r) => Bat(() => _svc.LyDoTru(r ?? new()), "ly-do-tru");   // 11/12/2026
        // Bước 1 (08/12): tham số cấu hình KPI / thưởng hiện hành cho TRANG QUY CHẾ công khai (chỉ đọc, mọi tài khoản đăng nhập)
        [HttpPost, Route("quy-che")][AttributePermission(Action = ActionType.NONE)] public IActionResult QuyChe(DiemThangRequest r) => Bat(() => _svc.QuyChe(r ?? new()), "quy-che");
        [HttpPost, Route("quy-thuong-toi")][AttributePermission(Action = ActionType.NONE)] public IActionResult QuyThuongToi(DiemThangRequest r) => Bat(() => _svc.ChiThuongCuaToi(r ?? new()), "quy-thuong-toi");
        [HttpPost, Route("quy-thuong-nhanvien")][AttributePermission(Action = ActionType.NONE)] public IActionResult QuyThuongNhanVien(DiemThangRequest r) => Bat(() => _svc.ChiThuongCuaNhanVienToi(r ?? new()), "quy-thuong-nhanvien");
        [HttpPost, Route("vinh-danh")][AttributePermission(Action = ActionType.NONE)] public IActionResult VinhDanh(DiemThangRequest r) => Bat(() => _svc.VinhDanh(r ?? new()), "vinh-danh");   // 15/12/2026 bảng vinh danh
        [HttpPost, Route("hieu-suat")][AttributePermission(Action = ActionType.NONE)] public IActionResult HieuSuat(DiemThangRequest r) => Bat(() => _svc.HieuSuat(r ?? new()), "hieu-suat");   // 15/12/2026 hiệu suất theo thời gian (quyền trong SP)
        [HttpPost, Route("ty-le-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult TyLeLuu(DiemThangRequest r) => Bat(() => _svc.TyLeTrichLuu(r ?? new()), "ty-le-luu");
    }
}

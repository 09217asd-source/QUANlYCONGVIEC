using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.KETOAN
{
    // api/ketoan-tienich/* (30/11/2026) — tiện ích chung phân hệ Kế toán: đính kèm chứng từ, thêm/sửa/xóa tài khoản, nhập Excel theo mẫu.
    // FE gọi qua /KeToan/KtTienIch/{id} (KeToanController.TienIch.cs) — FE kiểm quyền Thêm/Sửa/Xóa của phân hệ Kế toán trước khi chuyển tiếp,
    // giống các route api/ketoan/* khác (Action = NONE ở BE).
    // 07/12/2026 — BỊT LỖ HỔNG: BE tự xét quyền. dinh-kem-* theo quyền MÀN quản lý RefType (BE/Helper/DinhKemQuyen.cs — kho KT_DINHKEM dùng chung
    // nhiều màn: Kế toán, Lương, Dự án, Nhân sự, Chấm công…); taikhoan-* / nhap-excel / doc-tep theo quyền Kế toán (Controller = "ketoan"). Không quyền mới.
    [Route("api/ketoan-tienich")]
    [ApiController]
    public class KeToanTienIchController : BaseController<KeToanTienIchController>
    {
        private readonly IKeToanTienIchService _svc;
        public KeToanTienIchController(IKeToanTienIchService svc) { _svc = svc; }

        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("ketoan-tienich/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("dinh-kem-list")][QuyenDinhKem(Loai = DinhKemQuyen.XEM)]
        public IActionResult DinhKemList(KtTienIchRequest r) => Bat(() => _svc.DinhKemDanhSach(r ?? new()), "dinh-kem-list");
        [HttpPost, Route("dinh-kem-dem")][QuyenDinhKem(Loai = DinhKemQuyen.XEM)]
        public IActionResult DinhKemDem(KtTienIchRequest r) => Bat(() => _svc.DinhKemDem(r ?? new()), "dinh-kem-dem");
        [HttpPost, Route("dinh-kem-luu")][QuyenDinhKem(Loai = DinhKemQuyen.GHI)][RequestSizeLimit(40_000_000)]
        public IActionResult DinhKemLuu(KtTienIchRequest r) => Bat(() => _svc.DinhKemLuu(r ?? new()), "dinh-kem-luu");
        [HttpPost, Route("dinh-kem-tai")][QuyenDinhKem(Loai = DinhKemQuyen.XEM)]
        public IActionResult DinhKemTai(KtTienIchRequest r) => Bat(() => _svc.DinhKemTai(r ?? new()), "dinh-kem-tai");
        [HttpPost, Route("dinh-kem-xoa")][QuyenDinhKem(Loai = DinhKemQuyen.XOA)]
        public IActionResult DinhKemXoa(KtTienIchRequest r) => Bat(() => _svc.DinhKemXoa(r ?? new()), "dinh-kem-xoa");
        [HttpPost, Route("dinh-kem-daxoa")][QuyenDinhKem(Loai = DinhKemQuyen.XEM)]   // [06/12] tệp đã xoá mềm + phục hồi
        public IActionResult DinhKemDaXoa(KtTienIchRequest r) => Bat(() => _svc.DinhKemDaXoa(r ?? new()), "dinh-kem-daxoa");
        [HttpPost, Route("dinh-kem-phuchoi")][QuyenDinhKem(Loai = DinhKemQuyen.GHI)]
        public IActionResult DinhKemPhucHoi(KtTienIchRequest r) => Bat(() => _svc.DinhKemPhucHoi(r ?? new()), "dinh-kem-phuchoi");

        [HttpPost, Route("taikhoan-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]
        public IActionResult TaiKhoanLuu(KtTienIchRequest r) => Bat(() => _svc.TaiKhoanLuu(r ?? new()), "taikhoan-luu");
        [HttpPost, Route("taikhoan-xoa")][AttributePermission(Action = ActionType.XOA, Controller = "ketoan")]
        public IActionResult TaiKhoanXoa(KtTienIchRequest r) => Bat(() => _svc.TaiKhoanXoa(r ?? new()), "taikhoan-xoa");

        [HttpPost, Route("nhap-excel")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")][RequestSizeLimit(40_000_000)]
        public IActionResult NhapExcel(KtTienIchRequest r) => Bat(() => _svc.NhapExcel(r ?? new()), "nhap-excel");
        [HttpPost, Route("doc-tep")][AttributePermission(Action = ActionType.XEM, Controller = "ketoan")][RequestSizeLimit(40_000_000)]
        public IActionResult DocTep(KtTienIchRequest r) => Bat(() => _svc.DocTep(r ?? new()), "doc-tep");
    }
}

using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.HOPDONGPHULUC;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/hopdongphuluc/* — Phụ lục hợp đồng lao động: gia hạn / điều chỉnh lương / khác; có hiệu lực tự áp vào hợp đồng (30/11/2026).
    // 11/12/2026: xét quyền theo màn gốc «Phụ lục hợp đồng lao động» (SYS_MENU thongtinnhansu_phuluchopdongcontroller) — trước đây tên controller BE
    // «hopdongphuluc» không có dòng PHANQUYEN nào → chỉ ceo/admin mở được (kiểm 100 màn với hienltt 11/12). Không tạo quyền mới.
    [Route("api/hopdongphuluc")]
    [ApiController]
    public class HopDongPhuLucController : BaseController<HopDongPhuLucController>
    {
        private readonly IHopDongPhuLucService _svc;
        public HopDongPhuLucController(IHopDongPhuLucService svc) { _svc = svc; }

        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("hopdongphuluc/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.XEM, Controller = "thongtinnhansu_phuluchopdong")] public IActionResult DanhSach(HopDongPhuLucRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("hop-dong-nhan-su")][AttributePermission(Action = ActionType.XEM, Controller = "thongtinnhansu_phuluchopdong")] public IActionResult HopDongNhanSu(HopDongPhuLucRequest r) => Bat(() => _svc.HopDongCuaNhanSu(r ?? new()), "hop-dong-nhan-su");
        [HttpPost, Route("chi-tiet")][AttributePermission(Action = ActionType.XEM, Controller = "thongtinnhansu_phuluchopdong")] public IActionResult ChiTiet(HopDongPhuLucRequest r) => Bat(() => _svc.ChiTiet(r ?? new()), "chi-tiet");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.THEMMOI, Controller = "thongtinnhansu_phuluchopdong")] public IActionResult Luu(HopDongPhuLucRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.XOA, Controller = "thongtinnhansu_phuluchopdong")] public IActionResult Xoa(HopDongPhuLucRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");
    }
}

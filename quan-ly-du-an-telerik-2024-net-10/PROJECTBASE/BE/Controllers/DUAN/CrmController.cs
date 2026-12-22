using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN.CRM;

namespace BE.Controllers.DUAN
{
    // api/crm/* — CRM tối thiểu (30/11/2026): cơ hội kinh doanh, chăm sóc khách hàng (bảng KH_* sẵn có).
    // 10/12/2026: lệnh ghi xét quyền màn Quản lý dự án (khoá FE GetPhanQuyen của /QuanLyDuAn/CoHoi) — đọc giữ NONE như cũ.
    [Route("api/crm")]
    [ApiController]
    public class CrmController : BaseController<CrmController>
    {
        private readonly ICrmService _svc; private readonly IBaoGiaService _bg;
        public CrmController(ICrmService svc, IBaoGiaService bg) { _svc = svc; _bg = bg; }
        private IActionResult Bat<TD>(System.Func<MODELS.BaseResponse<TD>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("crm/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("danh-muc")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DanhMuc() => Bat(() => _svc.DanhMuc(), "danh-muc");
        [HttpPost, Route("cohoi-list")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult CoHoiList() => Bat(() => _svc.CoHoiList(), "cohoi-list");
        [HttpPost, Route("cohoi-chitiet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult CoHoiChiTiet(CrmIdRequest r) => Bat(() => _svc.CoHoiChiTiet(r?.Id ?? System.Guid.Empty), "cohoi-chitiet");
        [HttpPost, Route("cohoi-save")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult CoHoiSave(CrmCoHoiRequest r) => Bat(() => _svc.CoHoiSave(r), "cohoi-save");
        [HttpPost, Route("cohoi-chuyen")][AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult CoHoiChuyen(CrmChuyenRequest r) => Bat(() => _svc.CoHoiChuyen(r), "cohoi-chuyen");
        [HttpPost, Route("cohoi-delete")][AttributePermission(Action = ActionType.XOA, Controller = "quanlyduan")]
        public IActionResult CoHoiDelete(CrmIdRequest r) => Bat(() => _svc.CoHoiDelete(r?.Id ?? System.Guid.Empty), "cohoi-delete");
        [HttpPost, Route("chamsoc-save")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult ChamSocSave(CrmChamSocRequest r) => Bat(() => _svc.ChamSocSave(r), "chamsoc-save");
        // Báo giá (phase 13)
        [HttpPost, Route("baogia-list")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BgList(BgRequest r) => Bat(() => _bg.List(r?.CoHoiId, r?.DuAnId), "baogia-list");
        [HttpPost, Route("baogia-chitiet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BgChiTiet(BgRequest r) => Bat(() => _bg.ChiTiet(r?.Id ?? System.Guid.Empty), "baogia-chitiet");
        [HttpPost, Route("baogia-save")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult BgSave([FromBody] System.Text.Json.JsonElement p) => Bat(() => _bg.Save(p), "baogia-save");
        [HttpPost, Route("baogia-trangthai")][AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult BgTrangThai(BgRequest r) => Bat(() => _bg.DoiTrangThai(r.Id, r.TrangThai), "baogia-trangthai");
        [HttpPost, Route("baogia-chapnhan")][AttributePermission(Action = ActionType.THEMMOI, Controller = "quanlyduan")]
        public IActionResult BgChapNhan(BgRequest r) => Bat(() => _bg.ChapNhan(r.Id, r.KeHoachMauId, r.MaDuAn), "baogia-chapnhan");
        // Phase 18: mẫu báo giá tự động
        [HttpPost, Route("baogia-donvi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BgDonVi() => Bat(() => _bg.DonViList(), "baogia-donvi");
        [HttpPost, Route("baogia-in-luu")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult BgInLuu([FromBody] System.Text.Json.JsonElement p) => Bat(() => _bg.LuuIn(p), "baogia-in-luu");
        [HttpPost, Route("baogia-donvi-luu")][AttributePermission(Action = ActionType.THEMMOI, HoacAction = ActionType.CAPNHAT, Controller = "quanlyduan")]
        public IActionResult BgDonViLuu([FromBody] System.Text.Json.JsonElement p)
        {
            // 10/12/2026: thông tin đơn vị (DM_DONVI) là danh mục dùng chung — chỉ admin/ceo hoặc người có quyền Cập nhật màn Đơn vị
            if (!(AttributePermission.LaAdminCeoThat(HttpContext) || AttributePermission.CoQuyen(HttpContext, "donvi", ActionType.CAPNHAT)))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chỉ quản trị (admin/ceo) hoặc người có quyền sửa danh mục Đơn vị được sửa thông tin đơn vị trên mẫu báo giá."));
            return Bat(() => _bg.LuuDonVi(p), "baogia-donvi-luu");
        }
        [HttpPost, Route("baogia-tu-duan")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BgTuDuAn(BgRequest r) => Bat(() => _bg.GoiYTuDuAn(r?.DuAnId ?? System.Guid.Empty), "baogia-tu-duan");
        [HttpPost, Route("kehoachmau")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult KeHoachMau() => Bat(() => _bg.KeHoachMau(), "kehoachmau");
    }
}

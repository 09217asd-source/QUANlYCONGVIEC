using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DANHMUC.DMDON;
using REPONSITORY.DANHMUC.DMDON;

namespace BE.Helper
{
    // 07/12/2026 — API dùng chung màn sửa tại chỗ Dân tộc / Tôn giáo / Quốc tịch (route api/<controller>/dm-ds|dm-luu|dm-xoa|dm-phuchoi).
    // Quyền theo chính controller danh mục (PHANQUYEN chép từ «Thông tin nhân sự», phân hệ nhansu): ds = Xem; lưu = Thêm (mới) / Cập nhật (sửa);
    // xoá = Xoá; phục hồi = Xoá hoặc Cập nhật. Xét như AttributePermission (phân hệ + hạn chế riêng).
    public static class DanhMucDonApi
    {
        public static IActionResult Chay(HttpContext http, string loai, string thaoTac, DMDonRequest? r, IDMDONService dm)
        {
            try
            {
                r ??= new DMDonRequest();
                thaoTac = (thaoTac ?? "").Trim().ToLowerInvariant();
                bool Co(params ActionType[] a) => AttributePermission.CoQuyen(http, loai, a);
                MODELS.BaseResponse<object> kq;
                switch (thaoTac)
                {
                    case "ds":
                        if (!Co(ActionType.XEM)) return new OkObjectResult(new ApiResponse(false, 403, "Bạn chưa có quyền xem danh mục này."));
                        kq = dm.DanhSach(loai, r); break;
                    case "luu":
                        var moi = string.IsNullOrWhiteSpace(r.Id);
                        if (!Co(moi ? ActionType.THEMMOI : ActionType.CAPNHAT)) return new OkObjectResult(new ApiResponse(false, 403, moi ? "Bạn chưa có quyền thêm." : "Bạn chưa có quyền sửa."));
                        kq = dm.Luu(loai, r); break;
                    case "xoa":
                        if (!Co(ActionType.XOA)) return new OkObjectResult(new ApiResponse(false, 403, "Bạn chưa có quyền xoá."));
                        kq = dm.Xoa(loai, r, false); break;
                    case "phuchoi":
                        if (!Co(ActionType.XOA, ActionType.CAPNHAT)) return new OkObjectResult(new ApiResponse(false, 403, "Bạn chưa có quyền phục hồi."));
                        kq = dm.Xoa(loai, r, true); break;
                    default:
                        return new OkObjectResult(new ApiResponse(false, 400, "Chức năng không hợp lệ."));
                }
                return new OkObjectResult(kq.Error ? new ApiResponse(false, 400, kq.Message) : new ApiOkResponse(kq.Data));
            }
            catch (Exception ex)
            {
                return new OkObjectResult(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}

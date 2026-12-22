using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.BOCUC;
using System;
using System.Collections.Generic;

namespace BE.Controllers.QUANLYNHANSU
{
    // 07/12/2026 — MẪU BỐ CỤC GIAO DIỆN THEO VỊ TRÍ VIỆC LÀM (sp_HT_BoCuc, DOCUMENTS/HeThong/mau_bocuc_vitri_07-12.sql).
    // Quyền dùng chung màn «Vị trí việc làm & nhân sự» — không tạo quyền mới:
    //   bocuc-cuatoi : mọi người đăng nhập — đọc mẫu của CHÍNH MÌNH + ghi/xoá bố cục riêng của chính mình (SP lấy người từ danh tính)
    //   bocuc-doc    : XEM  — danh sách mẫu / gán / lịch sử / xem thử mẫu của tài khoản khác
    //   bocuc-ghi    : CẬP NHẬT — lưu / xoá mẫu, gán theo vị trí – chức vụ – phòng ban – loại NV – chung, phục hồi (SP kiểm lại quyền)
    public partial class ViTriViecLamController
    {
        private static readonly HashSet<string> _bcCuaToi = new(StringComparer.OrdinalIgnoreCase) { "CUATOI", "RIENG_LUU", "RIENG_XOA" };
        private static readonly HashSet<string> _bcDoc = new(StringComparer.OrdinalIgnoreCase) { "DS", "LS", "XEMTHU" };
        private static readonly HashSet<string> _bcGhi = new(StringComparer.OrdinalIgnoreCase) { "LUU_MAU", "XOA_MAU", "GAN", "PHUCHOI" };

        private IActionResult BoCucBat(BoCucRequest r, HashSet<string> hop, string ten)
        {
            try
            {
                var kq = HttpContext.RequestServices.GetRequiredService<IBoCucService>().Goi(r ?? new(), hop);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (Exception ex)
            {
                LogError(HttpContext.User.Identity?.Name + " / " + ten, ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bocuc-cuatoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BoCucCuaToi(BoCucRequest r) => BoCucBat(r, _bcCuaToi, "bocuc-cuatoi");

        [HttpPost, Route("bocuc-doc")][AttributePermission(Action = ActionType.XEM)]
        public IActionResult BoCucDoc(BoCucRequest r) => BoCucBat(r, _bcDoc, "bocuc-doc");

        [HttpPost, Route("bocuc-ghi")][AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult BoCucGhi(BoCucRequest r) => BoCucBat(r, _bcGhi, "bocuc-ghi");
    }
}

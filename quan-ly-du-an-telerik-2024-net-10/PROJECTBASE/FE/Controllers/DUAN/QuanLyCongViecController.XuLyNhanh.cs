using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.PHANHOI.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using System;

namespace FE.Controllers.DUAN
{
    // 06/12/2026 — Thao tác nhanh của màn Xử lý công việc (/XuLyCongViec) chuyển từ QuanLyCongViecProController sang đây
    // (chủ dự án bỏ dùng màn QuanLyCongViecPro). Cùng API BE, cùng dạng JSON trả về như bản Pro → JS không phải đổi cách đọc.
    // Lợi thêm: POST trong QuanLyCongViecController tự xoá bộ đệm 20 giây của GetListPhanViec (OnActionExecuting) → danh sách luôn mới sau thao tác.
    // Xác nhận nhanh dùng action có sẵn QuanLyCongViecController.XacNhanNhanh (trả IsSuccess).
    public partial class QuanLyCongViecController
    {
        // Đổi trạng thái (vd Bắt đầu = 3) — BE kiểm quyền
        [HttpPost]
        public IActionResult MoveStatus(Guid id, int trangThaiId, Guid? assignTo, string? mode, string? itemType)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_MOVESTATUS, new PostMoveStatus
                {
                    Id = id,
                    ItemType = itemType,
                    TrangThaiId = trangThaiId,
                    AssignTo = assignTo,
                    Mode = mode
                });
                return Json(new { Success = response.Status, Data = response.Data, Message = response.Status ? response.Data : response.Message });
            }
            catch (Exception ex)
            {
                return Json(new { Success = false, Message = "Lỗi đổi trạng thái công việc: " + ex.Message, Data = "false" });
            }
        }

        // Hoàn thành / duyệt hoàn thành việc chính theo quy trình — BE kiểm quyền
        [HttpPost]
        public IActionResult HoanThanhViecChinh(Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_HOANTHANHVIECCHINH, new { Id = id });
                return Json(new { Success = response.Status, Data = response.Data, Message = response.Status ? response.Data : response.Message });
            }
            catch (Exception ex)
            {
                return Json(new { Success = false, Message = "Lỗi hoàn thành công việc: " + ex.Message, Data = "false" });
            }
        }

        // Bình luận công việc (BE làm sạch HTML + gửi thông báo @nhắc)
        [HttpPost]
        public IActionResult SavePhanHoi(PostPhanHoiRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_SavePhanHoiAsync, request);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi lưu bình luận: " + ex.Message, Data = "" });
            }
        }
    }
}

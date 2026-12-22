using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using System;

namespace FE.Controllers.DUAN
{
    // 06/12/2026: chấm sao công việc — Độ khó (hệ số giờ tích luỹ) + Kết quả (cộng/trừ điểm tháng).
    // Người duyệt hoàn thành / quản lý / lãnh đạo / ceo chấm; người thực hiện đề xuất độ khó khi trình duyệt. Quyền kiểm trong SP (sp_QCV_SAO_*).
    public partial class QuanLyCongViecController
    {
        // 15/12/2026: huy hiệu ưu tiên / độ khó / tác động (sb-cv-nhandien.js)
        [HttpPost] public IActionResult NhanDien(string lenh, string? ids, Guid? congViecId, byte? muc) => GctdProxy(URL_API.QCV_NHANDIEN, new { Lenh = lenh, Ids = ids, CongViecId = congViecId, Muc = muc });
        [HttpGet] public IActionResult SaoLay(Guid congViecId) => GctdProxy(URL_API.QCV_SAO_LAY, new { CongViecId = congViecId });
        [HttpPost]
        public IActionResult SaoLuu(Guid congViecId, string thaoTac, byte? doKho, byte? ketQua, string? nhanXet, string? lyDo, long? lichSuId)
            => GctdProxy(URL_API.QCV_SAO_LUU, new { CongViecId = congViecId, ThaoTac = thaoTac, DoKho = doKho, KetQua = ketQua, NhanXet = nhanXet, LyDo = lyDo, LichSuId = lichSuId });
    }
}

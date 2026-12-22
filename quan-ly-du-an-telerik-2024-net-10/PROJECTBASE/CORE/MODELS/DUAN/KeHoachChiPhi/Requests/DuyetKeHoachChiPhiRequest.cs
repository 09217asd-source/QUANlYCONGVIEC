using FluentValidation;
using MODELS.BASE;
using System;
using System.Collections.Generic;

namespace MODELS.DUAN.KeHoachChiPhi.Requests
{
    public class DuyetKeHoachChiPhiRequest : BaseRequest
    {
        public Guid Id { get; set; }
        /// <summary>
        /// 2: Đã duyệt, 3: Từ chối / Không duyệt
        /// </summary>
        public int TrangThai { get; set; }
        public string? LyDoKhongDuyet { get; set; }
        public DateTime? NgayKeHoach { get; set; }
        public double? ChiPhiTrienKhai { get; set; }
        public double? PhanTramThuong { get; set; }
        public double? ChiPhiThuong { get; set; }
        public double? TongChiPhiKeHoach { get; set; }
        public List<PostKeHoachChiPhi_ChiTietRequest>? ChiTiet { get; set; }
        public List<PostKeHoachChiPhi_TienDoRequest>? TienDo { get; set; }
    }
}

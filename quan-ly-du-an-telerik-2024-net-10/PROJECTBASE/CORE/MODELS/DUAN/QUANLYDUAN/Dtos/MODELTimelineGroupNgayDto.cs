namespace MODELS.DUAN.QUANLYDUAN.Dtos
{
    using System;
    using System.Collections.Generic;

    using System.Text.Json.Serialization;

    public class MODELTimelineGroupNgayDto
    {
        // ====== CORE ======
        public DateTime NgayHoanThanh { get; set; }
        public Guid? CongViecId { get; set; }
        public Guid? Id { get; set; }

        public string TenCongViec { get; set; } = string.Empty;
        public string? NhomCongViec { get; set; }
        public string? MaDuAn { get; set; }

        // done hours
        public double? SoGioCong { get; set; }

        // ✅ plan hours (để ra 180h/720h như hình)
        public double? TongSoGioCongKeHoach { get; set; }

        // ====== ROLE IDs ======
        public Guid? NguoiThucHienId { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public Guid? AssignTo { get; set; }

        // ====== ROLE names + avatar (fallback) ======
        public string NguoiThucHien { get; set; } = string.Empty;

        public string? AnhDaiDienNguoiThucHien { get; set; }
        public string? AnhDaiDienNguoiKiemTra { get; set; }
        public string? AnhDaiDienAssignTo { get; set; }

        public string? UserNameNguoiThucHien { get; set; }
        public string? UserNameNguoiKiemTra { get; set; }
        public string? UserNameAssignTo { get; set; }

        // ====== STATUS / UI ======
        public int? TrangThaiId { get; set; } = 0;
        public string? TrangThai { get; set; }
        public string? TrangThaiColor { get; set; }
        public string? TrangThaiTextColor { get; set; }

        public int? StatusCode { get; set; } = 0;

        public string? BtnEdit { get; set; }
        public string? BtnDelete { get; set; }
        public string? BtnAdd { get; set; }

        // ====== TIME / PLAN ======
        public DateTime? ThucTeTuNgay { get; set; }
        public DateTime? ThucTeDenNgay { get; set; }
        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }

        // ====== RESULT ======
        public string? KetQuaCongViec { get; set; }

        // ====== STATS ======
        public int TongTask { get; set; }
        public int TongLoi { get; set; }
        public int HoSoDinhKem { get; set; }

        // ====== KE HOACH MAU ======
        public Guid? DuAn_KeHoachMauId { get; set; }
        public string? TenKeHoachMau { get; set; }

        // ====== USERS JSON ======
        public string? DanhSachUserJson { get; set; }

        [JsonIgnore]
        public List<MODELUserMiniDto> DanhSachUser { get; set; } = new();
    }

    public class MODELUserMiniDto
    {
        public string UserName { get; set; } = string.Empty;
        public string? Avatar { get; set; }
    }



}
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos
{
  public class MODELThongKeSoGioCongTheoDuAn
    {
        public string? STT { get; set; }
        public string? TenDuAn { get; set; }
        public double? TongSoGioCong { get; set; }
        public double? TongSoGioTest { get; set; }
        public double? TongSoGioFix { get; set; }

        //tong 
        public double? TongSoGioCuaDuAn { get; set; }
        public double? GioCongDuKien { get; set; }
        public string? TrangThai { get; set; }
    }

    /// <summary>Giờ công đã dùng của một hợp đồng (dự án) so với quỹ giờ đã ký.</summary>
    public class MODELTheoDoiGioCongHopDong
    {
        public Guid DuAnId { get; set; }
        public string? MaDuAn { get; set; }
        public string? TenDuAn { get; set; }
        public string? SoHopDong { get; set; }
        public string? ChuDauTu { get; set; }
        public DateTime? KyNgay { get; set; }
        public DateTime? Deadline { get; set; }
        public string? NguoiChuTri { get; set; }

        /// <summary>Quỹ giờ: quỹ thời gian của dự án, chưa khai báo thì lấy tổng giờ dự kiến các việc.</summary>
        public double HanMuc { get; set; }
        public bool HanMucTuDuKien { get; set; }
        public double GioDuKien { get; set; }
        public double GioThucHien { get; set; }
        public double GioKiemThu { get; set; }
        /// <summary>Tổng giờ đã dùng (thực hiện, kiểm thử, sửa lỗi).</summary>
        public double DaDung { get; set; }
        /// <summary>Đã dùng cộng phần giờ dự kiến còn lại của các việc chưa xong.</summary>
        public double DuBao { get; set; }
        public int SoViec { get; set; }
        public int SoViecDangLam { get; set; }
        public int SoViecVuot { get; set; }

        public double TyLe => HanMuc > 0 ? Math.Round(DaDung * 100 / HanMuc, 1) : 0;
        public double Vuot => HanMuc > 0 ? Math.Round(Math.Max(DaDung - HanMuc, 0), 1) : 0;
        /// <summary>VUOT | SAPVUOT | TRONGHAN | CHUAKHAI</summary>
        public string MucDo => HanMuc <= 0 ? "CHUAKHAI" : DaDung > HanMuc ? "VUOT" : DaDung >= HanMuc * 0.8 || DuBao > HanMuc ? "SAPVUOT" : "TRONGHAN";
    }

    /// <summary>Một việc có giờ đã dùng, phục vụ xem chi tiết vì sao hợp đồng vượt giờ.</summary>
    public class MODELTheoDoiGioCongHopDong_Viec
    {
        public Guid Id { get; set; }
        public string? TenCongViec { get; set; }
        public string? NguoiThucHien { get; set; }
        public int TrangThaiId { get; set; }
        public double GioDuKien { get; set; }
        public double DaDung { get; set; }
        public double Vuot => GioDuKien > 0 ? Math.Round(Math.Max(DaDung - GioDuKien, 0), 1) : 0;
    }
}

using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos
{
    public class MODELChamCongNhanSuDuAn_Grid
    {
        /// <summary>06/12/2026 — xác nhận xoá số kèm xoá mềm chứng từ (CCCV) của dòng.</summary>
        public bool XoaKemChungTu { get; set; }
        /// <summary>07/12/2026 — lý do sửa khi tháng đã chốt / chi (bắt buộc ở BE nếu tháng đã chốt; số tiền đã chi giữ nguyên).</summary>
        public string? LyDoSauChi { get; set; }
        /// <summary>07/12/2026 — tháng (dự án · nơi làm việc) đã chốt / chi: cho sửa công kèm lý do, không đổi số tiền (BE GetListNew gán).</summary>
        public bool DaChi { get; set; }
        public string? LyDoChot { get; set; }
        /// <summary>07/12/2026 — dòng đã có lần sửa sau chi (CL_CHAMCONG_O_LS.SauChi = 1) → tô đỏ.</summary>
        public bool SuaSauChi { get; set; }
        // Thông tin chung
        public Guid? DuAnId { get; set; }
        public string? DuAn { get; set; } = string.Empty;
        public Guid? NoiLamViecId { get; set; }
        public string? NoiLamViec { get; set; } = string.Empty;
        public DateTime? NgayChamCong { get; set; }

        // Thông tin nhân sự
        public Guid? NhanSuId { get; set; }
        public string? MaNhanSu { get; set; } = string.Empty;
        public string? HoTen { get; set; } = string.Empty;

        // Thông tin chấm công
        public Guid Id { get; set; }
        public Guid? ChamCongId { get; set; }
        public Guid? CongViecId { get; set; }
        public string? CongViec { get; set; } = string.Empty;

        // Định mức
        public string? DinhMuc { get; set; } = string.Empty;
        public double? DonVi { get; set; }
        public double? DonVi_GioCong { get; set; }

        // Thời gian thường
        [UIHint("Double")]
        public double? TGian { get; set; }
        public string? Loai { get; set; } = string.Empty;
        [UIHint("TextArea")]
        public string? NoiDung { get; set; } = string.Empty;
        [UIHint("Double")]
        public double? KLuong { get; set; }

        // Thời gian OT
        [UIHint("Double")]
        public double? OT_TGian { get; set; }
        public string? OT_Loai { get; set; } = string.Empty;
        [UIHint("TextArea")]
        public string? OT_NoiDung { get; set; } = string.Empty;
        [UIHint("Double")]
        public double? OT_KLuong { get; set; }

        // Thưởng
        [UIHint("Double")]
        public double? TienThuongThem { get; set; }

        // 06/12/2026: tiền tạm tính của dòng (ThanhTien đã đồng bộ — cùng nguồn Bảng công / Bảng lương CL); chỉ hiển thị
        public double? ThanhTien { get; set; }

        public string NhanSuHienThi { get; set; } = string.Empty;
        public bool IsHienThiXoa { get; set; } = false;
        // 08/12/2026: người chưa gán nơi làm việc nào — chỉ CẢNH BÁO cho người quản lý theo dõi/quyết định (không bắt buộc)
        public bool IsThieuNoiLamViec { get; set; } = false;
        public double? MucCong { get; set; }

        public string? Ten { get; set; }
        public bool IsDieuChinh { get; set; } = true;
    }
}

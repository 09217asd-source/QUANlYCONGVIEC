using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class public_BaseResponse_MODELDangKyLichCongTac_ThanhPhan__Insert_PostDangKyLichCongTac_ThanhPhanRequest_request_
{
    public Guid Id { get; set; }

    public Guid DuAnId { get; set; }

    public DateTime? ThoiGianDi { get; set; }

    public DateTime? ThoiGianVe { get; set; }

    public DateTime NgayTao { get; set; }

    public string NguoiTao { get; set; } = null!;

    public DateTime? NgaySua { get; set; }

    public string? NguoiSua { get; set; }

    public DateTime? NgayXoa { get; set; }

    public string? NguoXoa { get; set; }

    public bool IsActived { get; set; }

    public bool IsDeleted { get; set; }

    public Guid? PhuongTienId { get; set; }

    public string? DiaDiem { get; set; }

    public Guid? NguoiTaoId { get; set; }

    public virtual DUAN_QUANLYDUAN DuAn { get; set; } = null!;

    public virtual TAIKHOAN? NguoiTaoNavigation { get; set; }


}

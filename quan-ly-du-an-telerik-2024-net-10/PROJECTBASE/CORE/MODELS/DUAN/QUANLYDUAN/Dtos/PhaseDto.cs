namespace MODELS.DUAN.QUANLYDUAN.Dtos;
public class BoardRowDb
{
    public string ItemKey { get; set; } = "";
    public string LoaiNguon { get; set; } = "";

    public Guid DuAnId { get; set; }
    public Guid CongViecId { get; set; }
    public Guid? ChiTietId { get; set; }
    public Guid? LoiId { get; set; }

    public Guid? GiaiDoanId { get; set; }
    public int GiaiDoanSort { get; set; }
    public string? GiaiDoanTen { get; set; }

    public Guid? NhomCongViecId { get; set; }
    public int NhomSort { get; set; }
    public string? NhomTen { get; set; }

    public string Name { get; set; } = "";
    public DateTime? NgayThucHien { get; set; }
    public string? UserName { get; set; }

    public Guid? UserId { get; set; }
    public string? FullName { get; set; }
    public string? AnhDaiDien { get; set; }

    public int Priority { get; set; }
    public double Weight { get; set; }
    public bool IsOT { get; set; }
}
public class PhaseDto
{
    public Guid GiaiDoanId { get; set; }
    public string TenGoi { get; set; } = "";
    public int Sort { get; set; }
    public int TotalItems { get; set; }
    public DateTime? MinNgay { get; set; }
    public DateTime? MaxNgay { get; set; }
}

public class GroupDto
{
    public Guid NhomCongViecId { get; set; }
    public Guid GiaiDoanId { get; set; }
    public string TenGoi { get; set; } = "";
    public int Sort { get; set; }
    public int TotalItems { get; set; }
}

public class ItemDto
{
    public string ItemKey { get; set; } = "";
    public string LoaiNguon { get; set; } = "";

    public Guid DuAnId { get; set; }
    public Guid CongViecId { get; set; }
    public Guid? ChiTietId { get; set; }
    public Guid? LoiId { get; set; }

    public Guid? GiaiDoanId { get; set; }
    public int GiaiDoanSort { get; set; }
    public string? GiaiDoan { get; set; }

    public Guid? NhomCongViecId { get; set; }
    public int NhomSort { get; set; }
    public string? NhomCongViec { get; set; }

    public string Name { get; set; } = "";
    public DateTime? NgayThucHien { get; set; }
    public string? UserName { get; set; }

    public Guid? UserId { get; set; }
    public string? FullName { get; set; }
    public string? AnhDaiDien { get; set; }

    public int Priority { get; set; }
    public double Weight { get; set; }
    public bool IsOT { get; set; }
}

public class BoardResponse
{
    public List<PhaseDto> phases { get; set; } = new();
    public List<GroupDto> groups { get; set; } = new();
    public List<ItemDto> items { get; set; } = new();
    public string Name { get; set; } = "";
    public string MaDuAn { get; set; } = "";
}

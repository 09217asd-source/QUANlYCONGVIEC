namespace MODELS.DUAN.QUANLYDUAN.Dtos;
public class ProjectCardDto
{
    public Guid Id { get; set; }
    public int? TrangThaiDuAnId { get; set; }
    public string Name { get; set; } = "";
    public string StatusText { get; set; } = "Đang thực hiện";
    public string StatusCode { get; set; } = "green"; // green | orange | red | purple

    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }

    public int TaskCount { get; set; }
    public int UserCount { get; set; }

    public int ProgressDone { get; set; }   // 180
    public int ProgressTotal { get; set; }  // 720
    public int ProgressPercent { get; set; } // 0..100

    public List<MemberDto> Members { get; set; } = new();
}
public class ProjectCardDtoDb
{
    public Guid Id { get; set; }
    public int? TrangThaiDuAnId { get; set; }
    public string Name { get; set; } = "";
    public string StatusText { get; set; } = "";
    public string StatusCode { get; set; } = "";

    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }

    public int TaskCount { get; set; }
    public int UserCount { get; set; }

    public int ProgressDone { get; set; }
    public int ProgressTotal { get; set; }
    public int ProgressPercent { get; set; }

    // quan trọng: cột Members từ SP là JSON
    public string? Members { get; set; } // JSON text
}
public class ProjectCardCountsDto
{
    public int all { get; set; }
    public int doing { get; set; }
    public int hoso { get; set; }
    public int baohanh { get; set; }
    public int duytri { get; set; }
    public int quahan { get; set; }
    public int done { get; set; }
    public int unknown { get; set; }
}
public class MemberDto
{
    public string Name { get; set; } = "";
    public string AvatarUrl { get; set; } = "/images/no-image.png";
}
namespace MODELS.THONGKE.THONGKESOGIOCONG.Requests
{
    public class GetListThongKeSoGioCongRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public int? Nam { get; set; }
        public int? Thang { get; set; }
    }

    public class GetThongKeSoGioCongRequest : GetListPagingRequest
    {
        public Guid userId { get; set; } = Guid.Empty;
        public Guid PhongBanId { get; set; } = Guid.Empty;
        public DateTime from { get; set; } = DateTime.Now;
        public DateTime to { get; set; } = DateTime.Now;
        public DateTime now { get; set; } = DateTime.Now;
        public int limit { get; set; }
        public bool? IsManager { get; set; } = false;
        public int days { get; set; }
        public List<Guid> teamUserIds { get; set; } = new List<Guid>();
        public List<Guid> userIds { get; set; } = new List<Guid>();
    }

    public class EmployeeDashboardSummaryDto
    {
        public int TodayTasks { get; set; }
        public int DueIn24h { get; set; }
        public int Overdue { get; set; }
        public decimal OnTimeRate { get; set; }
        public decimal ProductivityScore { get; set; }
        public int OnTimeStreakDays { get; set; }
        public decimal ReworkRate { get; set; }
    }


    public class PriorityTaskDto
    {
        public Guid Id { get; set; }
        public string Title { get; set; } = string.Empty;
        public string Status { get; set; } = string.Empty;
        public int Priority { get; set; }
        public decimal Weight { get; set; }
        public DateTime? DueDate { get; set; }
        public bool IsOverdue { get; set; }
        public bool DueIn24h { get; set; }
        public bool Blocked { get; set; }

        public PriorityTaskDto() { }

        public PriorityTaskDto(
            Guid id,
            string title,
            string status,
            int priority,
            decimal weight,
            DateTime? dueDate,
            bool isOverdue,
            bool dueIn24h,
            bool blocked)
        {
            Id = id;
            Title = title ?? string.Empty;
            Status = status ?? string.Empty;
            Priority = priority;
            Weight = weight;
            DueDate = dueDate;
            IsOverdue = isOverdue;
            DueIn24h = dueIn24h;
            Blocked = blocked;
        }
    }

    public record TrendPointDto(string Date, decimal DoneWeight, decimal Hours);

    public record RankingRowDto(Guid UserId, string DisplayName, decimal Score, int DoneCount, decimal DoneWeight);

    public class ManagerSummaryDto
    {
        public int OpenTasks { get; set; }
        public decimal OverdueRate { get; set; }
        public int RiskProjects { get; set; }
        public int OverloadedPeople { get; set; }
        public decimal TeamVelocityWeight { get; set; }
        public decimal ReturnRate { get; set; }

        public ManagerSummaryDto() { }

        public ManagerSummaryDto(
            int openTasks,
            decimal overdueRate,
            int riskProjects,
            int overloadedPeople,
            decimal teamVelocityWeight,
            decimal returnRate)
        {
            OpenTasks = openTasks;
            OverdueRate = overdueRate;
            RiskProjects = riskProjects;
            OverloadedPeople = overloadedPeople;
            TeamVelocityWeight = teamVelocityWeight;
            ReturnRate = returnRate;
        }
    }

    public record ProjectHealthRowDto(
        Guid ProjectId,
        string ProjectName,
        decimal DoneWeight,
        decimal TotalWeight,
        decimal Progress,
        int OverdueTasks,
        decimal Spi
    );

    public record WorkloadRowDto(Guid UserId, string DisplayName, decimal OpenWeight, decimal CapacityHours, decimal WorkloadIndex);

    public record AlertDto(string Code, string Message, string Severity);

}

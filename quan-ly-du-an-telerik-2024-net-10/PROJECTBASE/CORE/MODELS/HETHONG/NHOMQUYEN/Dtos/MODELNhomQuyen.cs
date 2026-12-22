using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace MODELS.HETHONG.VAITRO.Dtos
{
    public class MODELNhomQuyen : MODELBase
    {
        public Guid Id { get; set; }
        public string TenGoi { get; set; }
        public string Icon { get; set; }
        public int? Sort { get; set; }
        public Guid? ParentId { get; set; }
        public string? Parent { get; set; }
    }

    public class LeftMenuViewModel
    {
        public List<MODELMenu> MenuItems { get; set; } = new();
        public List<MODELNhomQuyen> MenuHeaders { get; set; } = new();
        public bool IsAdministrator { get; set; }
    }
}

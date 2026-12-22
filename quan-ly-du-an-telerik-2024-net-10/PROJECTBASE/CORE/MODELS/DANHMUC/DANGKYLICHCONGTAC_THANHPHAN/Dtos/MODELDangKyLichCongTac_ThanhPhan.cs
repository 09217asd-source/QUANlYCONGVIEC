using MODELS.BASE;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos
{
    public class MODELDangKyLichCongTac_ThanhPhan : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }
        public List<Guid>? ThanhPhanId { get; set; } = new List<Guid>();
        public string TenDuAn { get; set; }
        public string? TenGoi { get; set; }
        public string? ThanhPhan { get; set; }
        public int? QuanTriDuyetId { get; set; }


        public string? NoiDung { get; set; }

        public DateTime? ThoiGianDi { get; set; }

        public DateTime? ThoiGianVe { get; set; }

        public Guid? PhuongTienId { get; set; }

        public string? DiaDiem { get; set; }

        //tệp đính kèm
        public string? FolderTemp { get; set; }
        public string? TepDinhKemIDs { get; set; }
        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
        public List<PostBaoCaoCongTacRequest>? BaoCaoCongTac { get; set; } = new List<PostBaoCaoCongTacRequest>();
        public bool? IsThuyetTrinh { get; set; } = true;
    }
}

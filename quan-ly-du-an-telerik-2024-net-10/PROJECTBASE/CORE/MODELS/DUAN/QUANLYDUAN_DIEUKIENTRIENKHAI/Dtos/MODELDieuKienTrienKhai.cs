using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Dtos
{
    public class MODELDieuKienTrienKhai : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        [Required(AllowEmptyStrings = false, ErrorMessage = "Điều kiện triển khai không được để trống")]
        public string DieuKienTrienKhai { get; set; } = null!;
    }
}

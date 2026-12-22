using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos
{
    public class MODELGridLichSuSuDungTaiSan
    {
        public string? GridName { get; set; } = "gridDataLichSuSuDungTaiSan";
        public List<PostLichSuSuDungTaiSanRequest> ListData { get; set; } = new List<PostLichSuSuDungTaiSanRequest>();

        public bool IsAllowEdit { get; set; } = true;
    }
}

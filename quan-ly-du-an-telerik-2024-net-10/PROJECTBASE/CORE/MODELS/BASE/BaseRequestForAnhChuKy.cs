using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.BASE
{
    public class BaseRequestForAnhChuKy
    {
        public string FolderUpload { get; set; } = Guid.NewGuid().ToString();
        public string FolderUploadChuKy { get; set; } = Guid.NewGuid().ToString();
        public bool IsActived { get; set; } = true;
        public bool IsEdit { get; set; } = false;
        public int? Sort { get; set; } = 0;
    }
}

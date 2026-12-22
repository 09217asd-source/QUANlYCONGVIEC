using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.BASE
{
    public class RequestRemoveFileUpload
    {
        public List<MODELTepDinhKem> ListTepDinhKem { get; set; } = new List<MODELTepDinhKem>();
        public string FolderUpload { get; set; } = string.Empty;
    }
}

using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace MODELS.DANHMUC.QUANLYXE.Requests
{
   public class PostQuanLyXeGetListPagingRequest:GetListPagingRequest
    {
        public Guid? Id { get; set; } 
        public Guid? QuanLyId { get; set; } 
    }
}

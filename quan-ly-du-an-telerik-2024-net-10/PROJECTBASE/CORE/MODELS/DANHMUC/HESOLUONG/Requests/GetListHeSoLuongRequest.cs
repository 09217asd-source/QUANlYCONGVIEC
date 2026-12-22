using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.HESOLUONG.Requests
{
    public class GetListHeSoLuongRequest : GetListPagingRequest
    {
        public Guid? ChucDanhId { get; set; }
    }
}

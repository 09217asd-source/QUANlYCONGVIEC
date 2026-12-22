using MODELS.BASE;
using System;

namespace MODELS.DANHMUC.CHUCDANH.Requests
{
    public class GetListChucDanhRequest : GetListPagingRequest
    {
        public Guid? NhomChucDanhId { get; set; }
    }
}

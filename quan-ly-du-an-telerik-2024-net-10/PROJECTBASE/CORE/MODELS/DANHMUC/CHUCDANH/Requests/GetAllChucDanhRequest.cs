using System;

namespace MODELS.DANHMUC.CHUCDANH.Requests
{
    public class GetAllChucDanhRequest : GetAllRequest
    {
        public Guid? NhomChucDanhId { get; set; }
    }
}

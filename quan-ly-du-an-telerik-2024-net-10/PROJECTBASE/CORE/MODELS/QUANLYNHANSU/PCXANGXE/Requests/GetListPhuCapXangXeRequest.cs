using MODELS;
using System;

namespace MODELS.QUANLYNHANSU.PCXANGXE.Requests
{
    public class GetListPhuCapXangXeRequest : GetListPagingRequest
    {
        public bool? IsActived { get; set; }
    }
}

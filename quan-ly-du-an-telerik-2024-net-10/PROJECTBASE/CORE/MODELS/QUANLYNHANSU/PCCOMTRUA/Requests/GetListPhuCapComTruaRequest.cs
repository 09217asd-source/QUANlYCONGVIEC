using MODELS;
using System;

namespace MODELS.QUANLYNHANSU.PCCOMTRUA.Requests
{
    public class GetListPhuCapComTruaRequest : GetListPagingRequest
    {
        public bool? IsActived { get; set; }
    }
}

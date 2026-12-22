using MODELS;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSU.PHIEUINLUONG
{
    public interface IPhieuInLuongService
    {
        BaseResponse<ModelPhieuInLuong> GetPhieuInLuong(GetPhieuInLuongRequest request);
    }
}

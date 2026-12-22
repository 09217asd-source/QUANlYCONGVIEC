using Azure;
using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.BASE;
using MODELS.DANHMUC.CALAMVIEC.Dtos;
using MODELS.DANHMUC.CALAMVIEC.Request;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.CALAMVIEC
{
    public interface ICALAMVIECService
    {
       
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllCaLamViecRequest request);
        BaseResponse<List<DMCaLamViecRow>> DanhSach();
        BaseResponse<DMCaLamViecRow> Luu(DMCaLamViecRow request);
        BaseResponse<string> Xoa(DeleteRequest request);
    }
}

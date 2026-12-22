using MODELS;
using MODELS.DANHMUC.DANHMUCNHANH;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.CHUNGLOAITAISAN
{
    public interface IChungLoaiTaiSanService
    {
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<List<DMChungLoaiTaiSanRow>> DanhSach();
        BaseResponse<DMChungLoaiTaiSanRow> Luu(DMChungLoaiTaiSanRow request);
        BaseResponse<string> Xoa(DeleteRequest request);
    }
}

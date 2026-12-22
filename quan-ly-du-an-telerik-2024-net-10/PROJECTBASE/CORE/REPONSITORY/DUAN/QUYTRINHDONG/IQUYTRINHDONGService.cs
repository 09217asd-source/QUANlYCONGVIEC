using MODELS;
using MODELS.DUAN.QUYTRINHDONG.Requests;

namespace REPONSITORY.DUAN.QUYTRINHDONG;

public interface IQUYTRINHDONGService
{
    BaseResponse<object> GetList(string ten, bool lapBan = false);
    BaseResponse<object> GetNguoi(string ten);
    BaseResponse<object> Insert(string ten, PostQuyTrinhDongRequest r);
    BaseResponse<object> XuLy(string ten, LenhQuyTrinhDongRequest r, string lenh);
}

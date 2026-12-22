using MODELS.BASE;
using MODELS.DANHMUC.BAOCAOCONGTAC.Dtos;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.BAOCAOCONGTAC
{
    public interface IBAOCAOCONGTACService
    {

        BaseResponse<MODELBaoCaoCongTac> GetById(GetByIdRequest request);
        BaseResponse<PostBaoCaoCongTacRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELBaoCaoCongTac> Insert(PostBaoCaoCongTacRequest request);
        BaseResponse<MODELBaoCaoCongTac> Update(PostBaoCaoCongTacRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<GetListPagingResponse> GetList(PostBaoCaoCongTacGetListRequest request);

    }
}

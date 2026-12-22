using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU
{
    [RegisterClassAsTransient]
    public class BAOCAOKIEMTHU_PHAMVIKIEMTHUService : IBAOCAOKIEMTHU_PHAMVIKIEMTHUService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public BAOCAOKIEMTHU_PHAMVIKIEMTHUService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<GetListPagingResponse> GetListPaging(POSTBaoCaoKiemThu_PhamViKiemThuGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBaoCaoKiemThu_PhamViKiemThu>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.IsEdit = true;
                        return x;
                    })
                    .ToList();

                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };
                response.Data = responseData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELBaoCaoKiemThu_PhamViKiemThu> Insert(POSTBaoCaoKiemThu_PhamViKiemThuRequest request)
        {
            var response = new BaseResponse<MODELBaoCaoKiemThu_PhamViKiemThu>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELBaoCaoKiemThu_PhamViKiemThu>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELBaoCaoKiemThu_PhamViKiemThu> Update(POSTBaoCaoKiemThu_PhamViKiemThuRequest request)
        {
            var response = new BaseResponse<MODELBaoCaoKiemThu_PhamViKiemThu>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELBaoCaoKiemThu_PhamViKiemThu>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
    }
}

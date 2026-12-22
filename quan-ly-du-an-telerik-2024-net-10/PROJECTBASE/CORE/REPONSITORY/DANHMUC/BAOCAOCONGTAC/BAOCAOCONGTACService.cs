using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.BAOCAOCONGTAC.Dtos;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;
using MODELS.DANHMUC.Dtos;
using MODELS.DANHMUC.Requests;
using Microsoft.AspNetCore.Mvc;
using REPONSITORY.DANHMUC.BAOCAOCONGTAC;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests;

using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using Microsoft.AspNetCore.Hosting;



namespace REPONSITORY.DANHMUC.BAOCAOCONGTAC
{

    [RegisterClassAsTransient]
    public class BAOCAOCONGTACService : IBAOCAOCONGTACService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public BAOCAOCONGTACService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
           IMapper mapper,

           IWebHostEnvironment webHostEnvironment

            )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }
        public BaseResponse<GetListPagingResponse> GetList(PostBaoCaoCongTacGetListRequest request)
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
                new SqlParameter("@iLienKetId", request.LienKetId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELBaoCaoCongTac>().ExcuteStoredProcedure("sp_DM_BAOCAOCONGTAC_GetListPaging", parameters).ToList();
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
        //GET BY ID
        public BaseResponse<MODELBaoCaoCongTac> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELBaoCaoCongTac>();
            try
            {
                var result = new MODELBaoCaoCongTac();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELBaoCaoCongTac>(data);
                }
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostBaoCaoCongTacRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostBaoCaoCongTacRequest>();
            try
            {
                var result = new PostBaoCaoCongTacRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostBaoCaoCongTacRequest>(data);
                    result.IsEdit = true;
                }
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //INSERT
        public BaseResponse<MODELBaoCaoCongTac> Insert(PostBaoCaoCongTacRequest request)
        {
            var response = new BaseResponse<MODELBaoCaoCongTac>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DM_BAOCAOCONGTAC>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELBaoCaoCongTac>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELBaoCaoCongTac> Update(PostBaoCaoCongTacRequest request)
        {
            var response = new BaseResponse<MODELBaoCaoCongTac>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELBaoCaoCongTac>(update);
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
        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Update(delete);

                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                _unitOfWork.Commit();
                response.Data = request.Id.ToString();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_BAOCAOCONGTAC>().Update(delete);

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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            throw new NotImplementedException();
        }

    }
}

using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIPHEP.Dtos;
using MODELS.DANHMUC.LOAIPHEP.Requests;

namespace REPONSITORY.DANHMUC.LOAIPHEP
{
    [RegisterClassAsTransient]
    public class LOAIPHEPService : ILOAIPHEPService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public LOAIPHEPService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELLoaiPhep>().ExcuteStoredProcedure("sp_DM_LOAIPHEP_GetListPaging", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY ID
        public BaseResponse<MODELLoaiPhep> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLoaiPhep>();
            try
            {
                var result = new MODELLoaiPhep();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELLoaiPhep>(data);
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
        public BaseResponse<POSTLoaiPhepRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTLoaiPhepRequest>();
            try
            {
                var result = new POSTLoaiPhepRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTLoaiPhepRequest>(data);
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
        public BaseResponse<MODELLoaiPhep> Insert(POSTLoaiPhepRequest request)
        {
            var response = new BaseResponse<MODELLoaiPhep>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>()
                    .Find(x => !x.IsDeleted && x.TenGoi.ToLower() == request.TenGoi.ToLower());

                if (checkExist != null)
                    throw new Exception("Tên loại phép đã tồn tại");

                var add = _mapper.Map<ENTITIES.DBContent.DM_LOAIPHEP>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLoaiPhep>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELLoaiPhep> Update(POSTLoaiPhepRequest request)
        {
            var response = new BaseResponse<MODELLoaiPhep>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>()
                    .Find(x => !x.IsDeleted && x.TenGoi.ToLower() == request.TenGoi.ToLower() && x.Id != request.Id);

                if (checkExist != null)
                    throw new Exception("Tên loại phép đã tồn tại");

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELLoaiPhep>(update);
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
        //DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().Update(delete);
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

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAIPHEP>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
    }
}

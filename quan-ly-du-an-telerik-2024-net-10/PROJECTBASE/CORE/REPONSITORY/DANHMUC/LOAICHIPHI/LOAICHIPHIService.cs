using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAICHIPHI.Dtos;
using MODELS.DANHMUC.LOAICHIPHI.Requests;

namespace REPONSITORY.DANHMUC.LOAICHIPHI
{
    [RegisterClassAsTransient]
    public class LOAICHIPHIService : ILOAICHIPHIService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public LOAICHIPHIService(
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
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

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

                var result = _unitOfWork.GetRepository<MODELLoaiChiPhi>()
                    .ExcuteStoredProcedure("sp_DM_LOAICHIPHI_GetListPaging", parameters)
                    .ToList();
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
        public BaseResponse<MODELLoaiChiPhi> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLoaiChiPhi>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }

                var result = _mapper.Map<MODELLoaiChiPhi>(data);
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
        public BaseResponse<POSTLoaiChiPhiRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTLoaiChiPhiRequest>();
            try
            {
                var result = new POSTLoaiChiPhiRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTLoaiChiPhiRequest>(data);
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
        public BaseResponse<MODELLoaiChiPhi> Insert(POSTLoaiChiPhiRequest request)
        {
            var response = new BaseResponse<MODELLoaiChiPhi>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>()
                    .GetAll(x => (x.MaChiPhi == request.MaChiPhi || x.TenGoi == request.TenGoi) && !x.IsDeleted);

                if (checkExist.Any())
                {
                    throw new Exception("Dữ liệu đã tồn tại");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DM_LOAICHIPHI>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLoaiChiPhi>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        //UPDATE
        public BaseResponse<MODELLoaiChiPhi> Update(POSTLoaiChiPhiRequest request)
        {
            var response = new BaseResponse<MODELLoaiChiPhi>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>()
                    .Find(x => (
                        x.MaChiPhi == request.MaChiPhi
                        || x.TenGoi == request.TenGoi)
                        && !x.IsDeleted
                        && x.Id != request.Id);

                if (checkExist != null)
                {
                    throw new Exception("Dữ liệu đã tồn tại");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Find(x => x.Id == request.Id);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLoaiChiPhi>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Find(x => x.Id == id);
                    if (delete == null)
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }

                    delete.IsDeleted = true;
                    delete.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>().Update(delete);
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
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_LOAICHIPHI>()
                .GetAll(x => !x.IsDeleted && x.IsActived).ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.MaChiPhi + " - " + x.TenGoi,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
    }
}

using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Dtos;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOPDONGLAODONG
{
    [RegisterClassAsTransient]
    public class LOAIHOPDONGLAODONGService : ILOAIHOPDONGLAODONGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public LOAIHOPDONGLAODONGService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        // Lấy danh sách phân trang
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
                    new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELLoaiHopDongLaoDong>()
                    .ExcuteStoredProcedure("sp_DM_LOAIHOPDONGLAODONG_GetListPaging", parameters).ToList();

                response.Data = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Lấy thông tin theo id
        public BaseResponse<MODELLoaiHopDongLaoDong> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELLoaiHopDongLaoDong>();
            try
            {
                var data = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                response.Data = _mapper.Map<MODELLoaiHopDongLaoDong>(data);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Lấy dữ liệu cho form thêm / sửa
        public BaseResponse<PostLoaiHopDongLaoDongRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostLoaiHopDongLaoDongRequest>();
            try
            {
                var result = new PostLoaiHopDongLaoDongRequest();
                var data = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostLoaiHopDongLaoDongRequest>(data);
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

        // Thêm mới
        public BaseResponse<MODELLoaiHopDongLaoDong> Insert(PostLoaiHopDongLaoDongRequest request)
        {
            var response = new BaseResponse<MODELLoaiHopDongLaoDong>();
            try
            {
                var ma = request.Ma.Trim().ToLower();
                var tenGoi = request.TenGoi.Trim().ToLower();

                var checkIn = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>()
                    .Find(p => !p.IsDeleted && (p.Ma.ToLower() == ma || p.TenGoi.ToLower() == tenGoi));
                if (checkIn is not null)
                {
                    throw new Exception("Mã hoặc tên loại hợp đồng lao động đã tồn tại, vui lòng nhập lại!!");
                }

                var add = _mapper.Map<DM_LOAIHOPDONGLAODONG>(request);
                add.Ma = request.Ma.Trim();
                add.TenGoi = request.TenGoi.Trim();
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgaySua = DateTime.Now;
                add.IsDeleted = false;

                _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLoaiHopDongLaoDong>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Cập nhật
        public BaseResponse<MODELLoaiHopDongLaoDong> Update(PostLoaiHopDongLaoDongRequest request)
        {
            var response = new BaseResponse<MODELLoaiHopDongLaoDong>();
            try
            {
                var update = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                var ma = request.Ma.Trim().ToLower();
                var tenGoi = request.TenGoi.Trim().ToLower();

                var checkInUpdate = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>()
                    .Find(p => p.Id != request.Id && !p.IsDeleted && (p.Ma.ToLower() == ma || p.TenGoi.ToLower() == tenGoi));
                if (checkInUpdate is not null)
                {
                    throw new Exception("Mã hoặc tên loại hợp đồng lao động đã tồn tại, vui lòng nhập lại!!");
                }

                _mapper.Map(request, update);
                update.Ma = request.Ma.Trim();
                update.TenGoi = request.TenGoi.Trim();
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELLoaiHopDongLaoDong>(update);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // Xóa (một hoặc nhiều bản ghi)
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Find(x => x.Id == id && !x.IsDeleted);
                    if (delete == null)
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }

                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>().Update(delete);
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

        // Lấy danh sách cho combobox
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var data = _unitOfWork.GetRepository<DM_LOAIHOPDONGLAODONG>()
                    .GetAll(x => !x.IsDeleted && x.IsActived).ToList();

                response.Data = data
                    .OrderBy(x => x.Ma)
                    .Select(x => new MODELCombobox
                    {
                        Text = x.TenGoi,
                        Value = x.Id.ToString(),
                    }).ToList();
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

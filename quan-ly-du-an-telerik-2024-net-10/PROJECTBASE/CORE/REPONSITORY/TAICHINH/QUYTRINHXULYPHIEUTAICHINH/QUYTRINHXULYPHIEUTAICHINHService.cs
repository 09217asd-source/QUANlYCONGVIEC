using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Dtos;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Requests;

namespace REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH
{
    [RegisterClassAsTransient]
    public class QUYTRINHXULYPHIEUTAICHINHService : IQUYTRINHXULYPHIEUTAICHINHService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public QUYTRINHXULYPHIEUTAICHINHService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(POSTQuyTrinhXuLyPhieuTaiChinhGetListPagingRequest request)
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
                    new SqlParameter("@iLoaiPhieuTaiChinhId", request.LoaiPhieuTaiChinhId),
                    new SqlParameter("@iTrangThai", request.TrangThai),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuyTrinhXuLyPhieuTaiChinh>()
                    .ExcuteStoredProcedure("sp_TAICHINH_QUYTRINHXULYPHIEUTAICHINH_GetListPaging", parameters)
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
        public BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh>();
            try
            {
                var result = new MODELQuyTrinhXuLyPhieuTaiChinh();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .Find(x => x.Id == request.Id);

                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELQuyTrinhXuLyPhieuTaiChinh>(data);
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
        public BaseResponse<POSTQuyTrinhXuLyPhieuTaiChinhRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTQuyTrinhXuLyPhieuTaiChinhRequest>();
            try
            {
                var result = new POSTQuyTrinhXuLyPhieuTaiChinhRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTQuyTrinhXuLyPhieuTaiChinhRequest>(data);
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
        public BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh> Insert(POSTQuyTrinhXuLyPhieuTaiChinhRequest request)
        {
            var response = new BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh>();
            try
            {
                var checkExits = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .Find(x => x.LoaiPhieuTaiChinhId == request.LoaiPhieuTaiChinhId
                                && !x.IsDeleted
                                && x.IsActived
                    );

                if (checkExits != null)
                    throw new Exception("Đã tồn tại quy trình xử lý phiếu tài chính với loại phiếu tài chính này");

                var add = _mapper.Map<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>().Add(add);

                // Kiểm tra quy trình vận hành đã đủ các vai trò tham gia chưa
                var checkThanhPhanThamGia = KiemTraDuThanhPhanThamGia(new GetByIdRequest { Id = add.Id });
                if (checkThanhPhanThamGia.Error)
                {
                    throw new Exception(checkThanhPhanThamGia.Message);
                }

                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuyTrinhXuLyPhieuTaiChinh>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh> Update(POSTQuyTrinhXuLyPhieuTaiChinhRequest request)
        {
            var response = new BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh>();
            try
            {
                var checkExits = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .Find(x => x.LoaiPhieuTaiChinhId == request.LoaiPhieuTaiChinhId
                                && !x.IsDeleted
                                && x.IsActived
                                && x.Id != request.Id
                    );

                if (checkExits != null)
                    throw new Exception("Đã tồn tại quy trình xử lý phiếu tài chính với loại phiếu tài chính này");

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>().Update(update);

                    // Kiểm tra quy trình vận hành đã đủ các vai trò tham gia chưa
                    var checkThanhPhanThamGia = KiemTraDuThanhPhanThamGia(new GetByIdRequest { Id = update.Id });
                    if (checkThanhPhanThamGia.Error)
                    {
                        throw new Exception(checkThanhPhanThamGia.Message);
                    }

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuyTrinhXuLyPhieuTaiChinh>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>().Update(delete);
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

        //CHECK DU THANH PHAN THAM GIA
        public BaseResponse<string> KiemTraDuThanhPhanThamGia(GetByIdRequest request)
        {
            var response = new BaseResponse<string>();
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
                    new SqlParameter("@iQuyTrinhId", request.Id)
                };

                var result = _unitOfWork.GetRepository<Error>()
                    .ExcuteStoredProcedure("sp_TAICHINH_QUYTRINHXULYPHIEUTAICHINH_KiemTraDuThanhPhanThamGia", parameters)
                    .FirstOrDefault();

                if (result != null)
                {
                    throw new Exception(result.ErrorMessage);
                }

                response.Data = "";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        //=== COMBOBOX ===//
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxLoaiPhieuTaiChinh(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_LOAIPHIEUTAICHINH>()
                .GetAll()
                .OrderBy(x => x.Id)
                .Select(x => new MODELCombobox
                {
                    Text = x.TenGoi,
                    Value = x.Id.ToString()
                })
                .ToList();

            response.Data = data;

            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetAllForComboboxVaiTro(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_VAITROTHANHPHANTHAMGIAPHIEUTAICHINH>()
                .GetAll()
                .OrderBy(x => x.Id)
                .Select(x => new MODELCombobox
                {
                    Text = x.TenGoi,
                    Value = x.Id.ToString()
                })
                .ToList();

            response.Data = data;

            return response;
        }
    }

    public class Error
    {
        public string ErrorMessage { get; set; } = string.Empty;
    }
}

using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG
{
    [RegisterClassAsTransient]
    public class KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONGService : IKICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONGService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<GetListPagingResponse> GetListPaging(POSTKichBanVanHanhThuNghiem_KeHoachHopDongGetListPagingRequest request)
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

                var result = _unitOfWork.GetRepository<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG_GetListPaging", parameters)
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

        public BaseResponse<MODELKichBanVanHanhThuNghiem_KeHoachHopDong> Insert(POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequest request)
        {
            var response = new BaseResponse<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>();
            try
            {
                var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>()
                    .Find(p => !p.IsDeleted && p.DuAnId == request.DuAnId
                    && p.KeHoachHopDong.ToLower() == request.KeHoachHopDong.ToLower());

                if (checkIn is not null)
                {
                    throw new Exception("Dữ liệu bị trùng lặp, vui lòng nhập lại!!");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELKichBanVanHanhThuNghiem_KeHoachHopDong> Update(POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequest request)
        {
            var response = new BaseResponse<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>();
            try
            {
                var checkInUpdate = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>()
                    .Find(p => !p.IsDeleted && p.Id != request.Id && p.DuAnId == request.DuAnId
                    && (
                        p.KeHoachHopDong.ToLower() == request.KeHoachHopDong.ToLower()
                    ));

                if (checkInUpdate is not null)
                {
                    throw new Exception("Dữ liệu cập nhật bị trùng lặp, vui lòng nhập lại!!");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG>().Update(delete);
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

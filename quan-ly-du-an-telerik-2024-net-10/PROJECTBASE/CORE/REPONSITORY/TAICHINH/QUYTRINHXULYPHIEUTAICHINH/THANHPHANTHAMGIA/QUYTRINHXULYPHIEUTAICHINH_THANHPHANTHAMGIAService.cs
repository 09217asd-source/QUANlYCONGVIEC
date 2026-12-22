using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Dtos;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Requests;

namespace REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.THANHPHANTHAMGIA
{
    [RegisterClassAsTransient]
    public class QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIAService : IQUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IConfiguration _configuration;

        public QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIAService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IConfiguration configuration)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _configuration = configuration;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(POSTQuyTrinhXuLy_ThanhPhanThamGiaGetListPagingRequest request)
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
                    new SqlParameter("@iQuyTrinhId", request.QuyTrinhId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuyTrinhXuLy_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.ClientUser = new MODELCombobox
                        {
                            Text = x.UserName,
                            Value = x.UserId.ToString()
                        };

                        x.ClientVaiTro = new MODELCombobox
                        {
                            Text = x.VaiTro,
                            Value = x.VaiTroId.ToString()
                        };

                        return x;
                    })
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

        //INSERT
        public BaseResponse<MODELQuyTrinhXuLy_ThanhPhanThamGia> Insert(POSTQuyTrinhXuLy_ThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELQuyTrinhXuLy_ThanhPhanThamGia>();
            try
            {
                var checkExits = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .Find(x => x.QuyTrinhId == request.QuyTrinhId
                                && !x.IsDeleted
                                && x.UserId == request.UserId
                                && (x.Level == request.Level || x.VaiTroId == request.VaiTroId)
                    );

                if (checkExits != null)
                    throw new Exception("Đã tồn tại người dùng này ở Level hoặc vai trò");

                var add = _mapper.Map<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>(request);
                add.Id = (add.Id == null || add.Id == Guid.Empty) ? Guid.NewGuid() : add.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuyTrinhXuLy_ThanhPhanThamGia>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELQuyTrinhXuLy_ThanhPhanThamGia> Update(POSTQuyTrinhXuLy_ThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELQuyTrinhXuLy_ThanhPhanThamGia>();
            try
            {
                var checkExits = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .Find(x => x.QuyTrinhId == request.QuyTrinhId
                                && !x.IsDeleted
                                && x.UserId == request.UserId
                                && (x.Level == request.Level || x.VaiTroId == request.VaiTroId)
                                && x.Id != request.Id
                    );

                if (checkExits != null)
                    throw new Exception("Đã tồn tại người dùng này ở Level hoặc vai trò");

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .Find(x => x.Id == request.Id);
                if (update != null)
                {
                    var nguoiThamGiaId = update.UserId;
                    var level = update.Level;

                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>().Update(update);

                    #region Điều chuyển các phiếu
                    /*
                        Nếu luồng hiện tại là tự động, level vẫn giữ nguyên nhưng người tham gia thay đổi
                        thì sẽ đưa tất cả các phiếu của người hiện tại qua cho người mới xử lý
                     */

                    string mySetting = _configuration["Config:PhieuTaiChinhTuDong"] ?? bool.FalseString;

                    if (bool.Parse(mySetting) && nguoiThamGiaId != update.UserId && level == update.Level)
                    {
                        var quyTrinh = _unitOfWork.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH>().Find(x => x.Id == update.QuyTrinhId && !x.IsDeleted && x.IsActived);
                        if (quyTrinh != null)
                        {
                            switch (quyTrinh.LoaiPhieuTaiChinhId)
                            {
                                case (int)(MODELS.COMMON.LoaiPhieuTaiChinh.TamUng):
                                    var tamUngs = _unitOfWork.GetRepository<DM_QUANLYTAMUNG>().GetAll(x => !x.isDeleted && x.NguoiXacNhanId == nguoiThamGiaId && x.Level == level);

                                    foreach (var item in tamUngs)
                                    {
                                        // Cập nhật người nhận tiếp theo và Level hiện tại của phiếu tạm ứng
                                        item.NguoiXacNhanId = update.UserId;
                                        item.NgaySua = DateTime.Now;
                                        item.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTAMUNG>().Update(item);

                                        // Lưu vào bảng lịch sử
                                        var lichSu = new ENTITIES.DBContent.DM_QUANLYTAMUNG_LICHSU
                                        {
                                            Id = Guid.NewGuid(),
                                            QuanLyTamUngId = item.Id,
                                            NguoiNhanId = update.UserId,
                                            NgayTao = DateTime.Now,
                                            Action = "Gửi",
                                            NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                        };
                                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTAMUNG_LICHSU>().Add(lichSu);
                                    }
                                    break;
                                case (int)(MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng):
                                    var thanhToanTamUngs = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => !x.isDeleted && x.NguoiXacNhanId == nguoiThamGiaId && x.Level == level);

                                    foreach (var item in thanhToanTamUngs)
                                    {
                                        // Cập nhật người nhận tiếp theo và Level hiện tại của phiếu tạm ứng
                                        item.NguoiXacNhanId = update.UserId;
                                        item.NgaySua = DateTime.Now;
                                        item.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(item);

                                        // Lưu vào bảng lịch sử
                                        var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                        {
                                            Id = Guid.NewGuid(),
                                            QuanLyThanhToanTamUngId = item.Id,
                                            NguoiNhanId = update.UserId,
                                            NgayTao = DateTime.Now,
                                            Action = "Gửi",
                                            NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                        };
                                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                                    }
                                    break;
                                case (int)(MODELS.COMMON.LoaiPhieuTaiChinh.DeNghiThanhToan):
                                    var deNghiThanhToans = _unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().GetAll(x => !x.isDeleted && x.NguoiXacNhanId == nguoiThamGiaId && x.Level == level);

                                    foreach (var item in deNghiThanhToans)
                                    {
                                        // Cập nhật người nhận tiếp theo và Level hiện tại của phiếu tạm ứng
                                        item.NguoiXacNhanId = update.UserId;
                                        item.NgaySua = DateTime.Now;
                                        item.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN>().Update(item);

                                        // Lưu vào bảng lịch sử
                                        var lichSu = new ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_LICHSU
                                        {
                                            Id = Guid.NewGuid(),
                                            QuanLyDeNghiThanhToanId = item.Id,
                                            NguoiNhanId = update.UserId,
                                            NgayTao = DateTime.Now,
                                            Action = "Gửi",
                                            NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                        };
                                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYDENGHITHANHTOAN_LICHSU>().Add(lichSu);
                                    }
                                    break;
                            }
                        }
                    }
                    #endregion

                    _unitOfWork.Commit();
                    response.Data = _mapper.Map<MODELQuyTrinhXuLy_ThanhPhanThamGia>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>().Update(delete);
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

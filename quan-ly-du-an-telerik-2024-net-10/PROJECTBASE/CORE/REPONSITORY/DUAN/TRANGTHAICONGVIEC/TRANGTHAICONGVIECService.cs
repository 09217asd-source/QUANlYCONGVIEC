using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;

namespace REPONSITORY.DUAN.TRANGTHAICONGVIEC
{
    [RegisterClassAsTransient]
    public class TRANGTHAICONGVIECService : ITRANGTHAICONGVIECService
    {
        private IUnitOfWork _unitOfWork;
        private IHttpContextAccessor _contextAccessor;
        private IMapper _mapper;

        public TRANGTHAICONGVIECService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor, IMapper mapper)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
            _mapper = mapper;

        }

        public BaseResponse<GetListPagingResponse> GetListCongViec(PostTrangThaiCongViecGetListPagingRequest request)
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
                    new SqlParameter("@iDuAnId",
                        request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iGiaiDoanId",
                        request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                    new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                    new SqlParameter("@iCongViecTrongGiaiDoanId",
                        request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                    new SqlParameter("@iCurrentUser",_contextAccessor.HttpContext.User.Identity.Name),
                    new SqlParameter("@iNguoiThucHienId",
                        request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                    new SqlParameter("@iNguoiKiemTraId",
                        request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                    new SqlParameter("@iAssignTo",
                        request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iTuNgay",
                        request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };
                var result = _unitOfWork.GetRepository<MODELCongViec>().ExcuteStoredProcedure("sp_QUANLYCONGVIECBYTRANGTHAICONGVIEC", parameters).ToList();
                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };
                response.Data = responseData;
            }
            catch (Exception e)
            {
                response.Error = true;
                response.Message = e.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELTrangThaiCongViec>> GetListTrangThaiCongViec(PostTrangThaiCongViecGetListPagingRequest request)
        {
            var response = new BaseResponse<List<MODELTrangThaiCongViec>>();
            try
            {
                var userName = _contextAccessor.HttpContext.User.Identity.Name;
                var parameter = new[]
                {
                    new SqlParameter("@iTenNguoiDung", userName),

                };
                var result = _unitOfWork.GetRepository<MODELTrangThaiCongViec>().ExcuteStoredProcedure("sp_TRANGTHAICONGVIECBYUSERNAME", parameter).ToList();

                response.Data = result;
            }
            catch (Exception e)
            {
                response.Error = true;
                response.Message = e.Message;
            }
            return response;
        }

        public BaseResponse<MODELCongViec> UpdateTrangThaiCongViec(PostTrangThaiCongViecRequest request)
        {
            var response = new BaseResponse<MODELCongViec>();
            try
            {
                var isExists = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);

                if (isExists == null)
                {
                    throw new Exception("Không tồn tại dữ liệu");
                }
                else
                {
                    //
                    // CHỈ CÓ TRƯỞNG PHÒNG VÀ CEO MỚI CÓ QUYỀN CẬP NHẬT TRẠNG THÁI CÔNG VIỆC
                    //
                    var userName = _contextAccessor.HttpContext.User.Identity.Name;
                    var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
                    if (me == null)
                    {
                        throw new Exception("Không tồn tại dữ liệu");
                    }

                    if (isExists.NguoiThucHienId.HasValue)
                    {
                        var isExistsTruongPhong = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.NguoiQuanLyId == me.Id && x.Id == isExists.NguoiThucHienId);
                        if (isExistsTruongPhong == null)
                        {
                            if (userName.ToLower() != "ceo")
                            {
                                return new BaseResponse<MODELCongViec>()
                                {
                                    Error = true,
                                    Message = "Chỉ có trưởng phòng mới có thể cập nhật trạng thái công việc"
                                };
                            }
                        }
                    }
                    else if (userName.ToLower() != "ceo")
                    {
                        return new BaseResponse<MODELCongViec>()
                        {
                            Error = true,
                            Message = "Vui lòng cập nhật thông tin của người kiểm tra việc, người thực hiện !"
                        };
                    }

                    #region Lấy các dữ liệu cần thiết
                    SqlParameter checkUpdate = new SqlParameter()
                    {
                        ParameterName = "@oCheckUpdate",
                        SqlDbType = System.Data.SqlDbType.Bit,
                        Direction = System.Data.ParameterDirection.Output
                    };
                    var parameters = new[]
                    {
                        new SqlParameter("@congViecId", request.Id),
                        new SqlParameter("@TrangThaiId", request.TrangThaiId),
                        new SqlParameter("@iUserName", userName),
                        checkUpdate
                    };
                    _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_CHECKUPDATETRANGTHAIDUYET", parameters);
                    bool checkKq = bool.Parse(checkUpdate.Value.ToString());
                    if (checkKq == false)
                    {
                        throw new Exception("Không thể cập nhật trạng thái công việc");
                    }
                    #endregion

                    #region CẬP NHẬT ASSIGN TO
                    if (request.TrangThaiId.Value == 2)
                    {
                        if (!isExists.NguoiThucHienId.HasValue || isExists.NguoiThucHienId.Value == Guid.Empty)
                        {
                            return new BaseResponse<MODELCongViec>()
                            {
                                Error = true,
                                Message = "Chưa có người thực hiện"
                            };
                        }
                        isExists.AssignTo = isExists.NguoiThucHienId;
                    }
                    if (request.TrangThaiId.Value == 3)
                    {
                        if (!isExists.NguoiThucHienId.HasValue || isExists.NguoiThucHienId.Value == Guid.Empty)
                        {
                            return new BaseResponse<MODELCongViec>()
                            {
                                Error = true,
                                Message = "Chưa có người thực hiện"
                            };
                        }
                        isExists.AssignTo = isExists.NguoiThucHienId;
                    }

                    if (request.TrangThaiId.Value == 4)
                    {
                        if (!isExists.NguoiKiemTraId.HasValue || isExists.NguoiKiemTraId.Value == Guid.Empty)
                        {
                            return new BaseResponse<MODELCongViec>()
                            {
                                Error = true,
                                Message = "Chưa có người kiểm tra"
                            };

                        }
                        isExists.AssignTo = isExists.NguoiKiemTraId;
                    }

                    if (request.TrangThaiId.Value == 5)
                    {
                        isExists.AssignTo = isExists.NguoiThucHienId;
                    }

                    if (request.TrangThaiId.Value == 3)
                    {
                        isExists.AssignTo = isExists.NguoiThucHienId;
                    }
                    if (request.TrangThaiId.Value == 6)
                    {
                        isExists.AssignTo = isExists.NguoiThucHienId;
                    }
                    #endregion

                    int trangthai = request.TrangThaiId.Value;
                    //if (isExists.TrangThaiId == 6)
                    //{
                    //    if (isExists.NguoiThucHienId.HasValue && isExists.NguoiKiemTraId.HasValue)
                    //    {

                    //        if (userName.ToLower() != "ceo")
                    //        {
                    //            if (me.Id != isExists.NguoiThucHienId.Value && me.Id != isExists.NguoiKiemTraId.Value)
                    //            {

                    //                return new BaseResponse<MODELCongViec>()
                    //                {
                    //                    Error = true,
                    //                    Message = "Bạn không thể thao tác được!"
                    //                };
                    //            }
                    //        }

                    //    }
                    //}
                    //else
                    //{
                    //    if (isExists.NguoiThucHienId.HasValue && isExists.NguoiKiemTraId.HasValue)
                    //    {
                    //        if (isExists.NguoiKiemTraId.Value == isExists.NguoiThucHienId.Value)
                    //        {
                    //            if (userName.ToLower() != "ceo")
                    //            {

                    //                return new BaseResponse<MODELCongViec>()
                    //                {
                    //                    Error = true,
                    //                    Message = "Người kiểm tra công việc này phải khác với người thực hiện, vui lòng cập nhật lại !"
                    //                };
                    //            }
                    //        }
                    //        else
                    //        {
                    //            if (me.Id == isExists.NguoiThucHienId.Value)
                    //            {
                    //                if (isExists.NguoiKiemTraId.Value == isExists.NguoiThucHienId.Value)
                    //                {
                    //                    if (userName.ToLower() != "ceo")
                    //                    {
                    //                        return new BaseResponse<MODELCongViec>()
                    //                        {
                    //                            Error = true,
                    //                            Message = "Người kiểm tra việc phải khác người thực hiện, vui lòng cập nhật lại !"
                    //                        };
                    //                    }
                    //                }
                    //                else
                    //                {

                    //                    var isExistsTruongPhong = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.NguoiQuanLyId == isExists.NguoiKiemTraId.Value
                    //                 && x.Id == isExists.NguoiThucHienId.Value);
                    //                    if (isExistsTruongPhong == null)
                    //                    {
                    //                        if (userName.ToLower() == "ceo")
                    //                        {
                    //                            if (request.TrangThaiId.Value == 6)
                    //                            {
                    //                                trangthai = 4;
                    //                            }
                    //                        }
                    //                        else
                    //                        {
                    //                            return new BaseResponse<MODELCongViec>()
                    //                            {
                    //                                Error = true,
                    //                                Message = "Người kiểm tra việc của công việc này không đúng, vui lòng cập nhật lại !"
                    //                            };
                    //                        }
                    //                    }
                    //                    else
                    //                    {
                    //                        if (request.TrangThaiId.Value == 6)
                    //                        {
                    //                            trangthai = 4;

                    //                        }
                    //                    }
                    //                }
                    //            }
                    //            else if (me.Id == isExists.NguoiKiemTraId.Value)
                    //            {
                    //                var isExistsTruongPhong = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.NguoiQuanLyId == isExists.NguoiKiemTraId.Value
                    //                 && x.Id == isExists.NguoiThucHienId.Value);
                    //                if (isExistsTruongPhong == null)
                    //                {
                    //                    if (userName.ToLower() == "ceo")
                    //                    {

                    //                    }
                    //                    else
                    //                    {
                    //                        return new BaseResponse<MODELCongViec>()
                    //                        {
                    //                            Error = true,
                    //                            Message = "Bạn không phải là người kiểm tra việc này"
                    //                        };
                    //                    }
                    //                }



                    //            }
                    //        }
                    //    }
                    //    else
                    //    {
                    //        if (isExists.NguoiThucHienId.HasValue)
                    //        {
                    //            var isExistsTruongPhong = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.NguoiQuanLyId == Guid.Parse(currentUser) && x.Id == isExists.NguoiThucHienId);
                    //            if (isExistsTruongPhong == null)
                    //            {
                    //                if (userName.ToLower() != "ceo")
                    //                {
                    //                    return new BaseResponse<MODELCongViec>()
                    //                    {
                    //                        Error = true,
                    //                        Message = "Chỉ có trưởng phòng mới có thể cập nhật trạng thái công việc"
                    //                    };
                    //                }
                    //            }
                    //        }
                    //        else
                    //        {
                    //            if (userName.ToLower() != "ceo")
                    //            {
                    //                return new BaseResponse<MODELCongViec>()
                    //                {
                    //                    Error = true,
                    //                    Message = "Vui lòng cập nhật thông tin của người kiểm tra việc, người thực hiện !"
                    //                };
                    //            }
                    //        }
                    //    }

                    //    //if (!isExists.DuKienDenNgay.HasValue || !isExists.DuKienTuNgay.HasValue)
                    //    //{
                    //    //    if (userName.ToLower() != "ceo")
                    //    //    {
                    //    //        return new BaseResponse<MODELCongViec>()
                    //    //        {
                    //    //            Error = true,
                    //    //            Message = "Vui lòng cập nhật ngày thực hiện !"
                    //    //        };
                    //    //    }
                    //    //}

                    //    if (isExists.SoGioCong == 0)
                    //    {
                    //        if (userName.ToLower() != "ceo")
                    //        {
                    //            return new BaseResponse<MODELCongViec>()
                    //            {
                    //                Error = true,
                    //                Message = "Vui lòng cập nhật giờ công dự kiến thực hiện !"
                    //            };
                    //        }
                    //    }
                    //    if (isExists.SoGioThucTe == 0)
                    //    {
                    //        if (userName.ToLower() != "ceo")
                    //        {
                    //            return new BaseResponse<MODELCongViec>()
                    //            {
                    //                Error = true,
                    //                Message = "Vui lòng cập nhật giờ công thực tế thực hiện !"
                    //            };
                    //        }
                    //    }

                    //    //if (isExists.KetQuaCongViec == null || isExists.KetQuaCongViec == "")
                    //    //{
                    //    //    if (userName.ToLower() != "ceo")
                    //    //    {
                    //    //        return new BaseResponse<MODELCongViec>()
                    //    //        {
                    //    //            Error = true,
                    //    //            Message = "Vui lòng cập nhật thông tin kết quả công việc !"
                    //    //        };
                    //    //    }
                    //    //}
                    //}

                    var trangThaiCuLS = isExists.TrangThaiId;   // lịch sử xác nhận/trạng thái (đánh giá Hhq)
                    var daXacNhanTruocLS = isExists.IsXacNhan;
                    isExists.IsXacNhan = true;
                    isExists.TrangThaiId = trangthai;
                    isExists.NgaySua = DateTime.Now;
                    isExists.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Update(isExists);
                    try
                    {
                        var userNameLS = _contextAccessor?.HttpContext?.User?.Identity?.Name;
                        var meLS = string.IsNullOrWhiteSpace(userNameLS) ? null : _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userNameLS);
                        if (!daXacNhanTruocLS)
                            _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LICHSU>().Add(new DUAN_QUANLYCONGVIEC_LICHSU
                            {
                                Id = Guid.NewGuid(), CongViecId = isExists.Id, TrangThaiCu = trangThaiCuLS, TrangThaiMoi = trangthai,
                                NguoiThucHienId = isExists.NguoiThucHienId, NguoiKiemTraId = isExists.NguoiKiemTraId,
                                NoiDung = $"[XACNHAN] Xác nhận công việc (Đổi trạng thái) bởi {userNameLS}.", CreatedBy = meLS?.Id, CreatedDate = DateTime.Now
                            });
                        if (trangThaiCuLS != trangthai)
                            _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LICHSU>().Add(new DUAN_QUANLYCONGVIEC_LICHSU
                            {
                                Id = Guid.NewGuid(), CongViecId = isExists.Id, TrangThaiCu = trangThaiCuLS, TrangThaiMoi = trangthai,
                                NguoiThucHienId = isExists.NguoiThucHienId, NguoiKiemTraId = isExists.NguoiKiemTraId,
                                NoiDung = $"[TRANGTHAI] Chuyển trạng thái {trangThaiCuLS} → {trangthai} (Đổi trạng thái) bởi {userNameLS}.", CreatedBy = meLS?.Id, CreatedDate = DateTime.Now
                            });
                    }
                    catch { /* không chặn thao tác lưu */ }

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELCongViec>(isExists);
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<MODELCongViec> UpdateCongViecByTrangThai(PostCongViecByTrangThaiRequest request)
        {
            var response = new BaseResponse<MODELCongViec>();
            try
            {

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);

                if (update is not null)
                {
                    _mapper.Map(request, update);
                    update.TienDo /= 100;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);
                    response.Data = _mapper.Map<MODELCongViec>(update);
                    _unitOfWork.Commit();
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
        public BaseResponse<MODELCheckPhanQuyen> CheckRoleUser()
        {
            var response = new BaseResponse<MODELCheckPhanQuyen>();
            try
            {
                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var data = new MODELCheckPhanQuyen();
                SqlParameter checkAdmin = new SqlParameter
                {
                    ParameterName = "@oCheckAdmin",
                    SqlDbType = System.Data.SqlDbType.Bit,
                    Direction = System.Data.ParameterDirection.Output
                };
                var parameters = new[]
                {
                    new SqlParameter("@iUsername", username),
                    checkAdmin
                };
                _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_CHECKROLEUPDATE", parameters);
                bool check = bool.Parse(checkAdmin.Value.ToString());
                if (check == false)
                {
                    data.IsQuanTri = false;
                }
                else
                {
                    data.IsQuanTri = true;
                }
                response.Data = data;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELQuanLyCongViec> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuanLyCongViec>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iCongViecId", request.Id)
                };

                var isExists = _unitOfWork.GetRepository<MODELQuanLyCongViec>()
                    .ExcuteStoredProcedure("sp_DUANCONGVIECBYTRANGTHAI_GETLIST", parameters);
                var data = new MODELQuanLyCongViec();
                foreach (var item in isExists)
                {
                    data = item;
                }
                if (isExists == null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }
                else
                {
                    data.TienDo = data.TienDo * 100;
                    data.ListTepDinhKem = GetListTepDinhKem(data.Id);
                    response.Data = data;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
            var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
            mappedResult.ForEach(x =>
            {
                x.TenTapTinFull = x.TenFile + x.TenMoRong;
            });
            return mappedResult;
        }
    }
}

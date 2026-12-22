using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.LIENTHONG.Dtos;
using MODELS.LIENTHONG.Requests;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.LIENTHONG.MAYCHAMCONG
{
    [RegisterClassAsTransient]
    public class LIENTHONGMAYCHAMCONGService : ILIENTHONGMAYCHAMCONGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        private readonly Microsoft.Extensions.Configuration.IConfiguration _config;
        private readonly ENCRYPT.IEncryptDecrypt _enc;

        public LIENTHONGMAYCHAMCONGService
        (
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment,
            Microsoft.Extensions.Configuration.IConfiguration config,
            ENCRYPT.IEncryptDecrypt enc
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
            _config = config;
            _enc = enc;
        }

        
        /// <summary>15/12/2026 (MAYTT-1512): ghi qua MayChamCongNhan (lưu lượt gốc trước, CSDL lỗi thì cất tệp chờ). Giờ sai định dạng → báo lỗi, không lấy giờ hiện tại thay như trước.</summary>
        public BaseResponse<MODELDataChamCong> CheckIn(PostDataThongTinChamCongRequest request)
        {
            BaseResponse<MODELDataChamCong> response = new BaseResponse<MODELDataChamCong>();
            var lo = CheckInLo(new List<PostDataThongTinChamCongRequest> { request });
            if (lo.Error || lo.Data.BoQua > 0)
            {
                response.Error = true;
                response.Message = lo.Error ? lo.Message : "Thiếu mã nhân viên hoặc thời gian chấm công không hợp lệ (yyyyMMddHHmmss).";
                return response;
            }
            response.Data = new MODELDataChamCong()
            {
                MaNhanVien = request.MaNhanVien,
                SerialMayChamCong = request.SerialMayChamCong,
                ThoiGianChamCong = request.ThoiGianChamCong
            };
            return response;
        }

        public BaseResponse<REPONSITORY.HETHONG.KetQuaLuotMay> CheckInLo(List<PostDataThongTinChamCongRequest> request)
        {
            var response = new BaseResponse<REPONSITORY.HETHONG.KetQuaLuotMay>();
            try
            {
                var ds = request.Select(x => new REPONSITORY.HETHONG.LuotMay
                {
                    Ma = (x.MaNhanVien ?? "").Trim(),
                    Tg = REPONSITORY.HETHONG.MayChamCongNhan.DocGio(x.ThoiGianChamCong)?.ToString("yyyy-MM-ddTHH:mm:ss") ?? "",
                    Serial = x.SerialMayChamCong
                }).ToList();
                var hopLe = ds.Where(x => x.Ma != "" && x.Tg != "").ToList();
                var kq = hopLe.Count == 0 ? new REPONSITORY.HETHONG.KetQuaLuotMay()
                    : REPONSITORY.HETHONG.MayChamCongNhan.Nhan(_webHostEnvironment.ContentRootPath, () => REPONSITORY.HETHONG.MayChamCongNhan.ChuoiSmartBee(_config, _enc), hopLe);
                kq.Tong = ds.Count; kq.BoQua += ds.Count - hopLe.Count;
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> GetListCongViec(GetListCongViecFromChamCongRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                DateTime thoiGianChamCong = DateTime.Now;

                if (DateTime.TryParseExact(request.ThoiGianChamCong, "yyyyMMddHHmmss", null, System.Globalization.DateTimeStyles.None, out DateTime parseResult))
                {
                    thoiGianChamCong = parseResult;
                }

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iMaNhanSu", request.MaNhanVien),
                    new SqlParameter("@iThoiGianChamCong", thoiGianChamCong),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELDataChamCong_CongViec>().ExcuteStoredProcedure("sp_LienThongMayChamCong_GetListCongViec", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex; 
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>
        /// Xác nhận công việc (theo điều kiện lọc danh sách)
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<bool> XacNhanCongViecForAll(XacNhanCongViecFromChamCongForAllRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                SqlParameter oStatus = new SqlParameter()
                {
                    ParameterName = "@oStatus",
                    SqlDbType = System.Data.SqlDbType.Bit,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter oMessage = new SqlParameter()
                {
                    ParameterName = "@oMessage",
                    SqlDbType = System.Data.SqlDbType.NVarChar,
                    Size = int.MaxValue,
                    Direction = System.Data.ParameterDirection.Output
                };

                var listDuLieuResponse = GetListCongViec(new GetListCongViecFromChamCongRequest()
                {
                    MaNhanVien = request.MaNhanVien,
                    ThoiGianChamCong = request.ThoiGianChamCong,
                    PageIndex = 0,
                    RowPerPage = int.MaxValue
                });

                var listDuLieu = listDuLieuResponse.Data.Data as List<MODELDataChamCong_CongViec>;
                if (listDuLieu == null || listDuLieu.Count() == 0)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                var danhSachCongViec = string.Join(";", listDuLieu.Select(x => string.Format("{0}|{1}", x.ThucHienId, x.LoaiLenh)).ToList());

                var parameters = new[]
                {
                    new SqlParameter("@iMaNhanSu", request.MaNhanVien),
                    new SqlParameter("@iDanhSachCongViec", danhSachCongViec),
                    oStatus,
                    oMessage
                };

                _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_LienThongMayChamCong_XacNhanCongViec", parameters);
                if (!Convert.ToBoolean(oStatus.Value))
                {
                    throw new Exception(oMessage.Value.ToString());
                }

                response.Data = Convert.ToBoolean(oStatus.Value);
                response.Message = oMessage.Value.ToString();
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

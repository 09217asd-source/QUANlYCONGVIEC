using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.QUANLYNHANSUCHINHLY.BANGLUONG
{
    [RegisterClassAsTransient]
    public class BangLuongChinhLyService: IBangLuongChinhLyService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public BangLuongChinhLyService(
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
        public BaseResponse<GetListPagingResponse> GetList(PostBangLuongChinhLyRequest request)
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
                    new SqlParameter("@iThang", request.Thang.HasValue ? request.Thang : DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId.HasValue ? request.NoiLamViecId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBangLuongChinhLy>().ExcuteStoredProcedure("sp_BANGLUONGCHINHLY_GetListPaging", parameters).ToList();

                int stt = 1;
                foreach (var item in result)
                {
                    item.STT = stt.ToString();
                    stt++;
                }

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
        public BaseResponse<GetListPagingResponse> GiaoDich_GetList(PostBangLuongChinhLyRequest request)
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
                    new SqlParameter("@iThang", request.Thang.HasValue ? request.Thang : DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", request.NoiLamViecId.HasValue ? request.NoiLamViecId : DBNull.Value),
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELBangLuongChinhLy_GiaoDich>().ExcuteStoredProcedure("sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging", parameters).ToList();

                int stt = 1;
                foreach (var item in result)
                {
                    item.STT = stt.ToString();
                    stt++;
                }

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

        public BaseResponse<string> ChotBangLuong(PostBangLuongChinhLyRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (!request.Thang.HasValue)
                {
                    throw new Exception("Vui lòng chọn tháng cần chốt bảng lương");
                }
                if (request.BangLuongChinhLis == null || request.BangLuongChinhLis.Count == 0)
                {
                    throw new Exception("Không có dữ liệu bảng lương để chốt");
                }

                var thang = request.Thang.Value;

                var tuNgay = new DateTime(thang.Year, thang.Month, 1);
                var denNgay = tuNgay.AddMonths(1);

                var checkData = _unitOfWork.GetRepository<BANGLUONGCHINHLY>()
                    .GetAll(x =>
                        x.DuAnId == request.DuAnId &&
                        x.NoiLamViecId == request.NoiLamViecId &&
                        x.Thang >= tuNgay &&
                        x.Thang < denNgay
                    );
                if (checkData.Any())
                {
                    throw new Exception("Bảng lương đã được chốt trước đó!");
                }

                foreach (var item in request.BangLuongChinhLis)
                {
                    BANGLUONGCHINHLY add = new BANGLUONGCHINHLY();

                    add.Id = Guid.NewGuid();
                    add.DuAnId = request.DuAnId;
                    add.NoiLamViecId = request.NoiLamViecId;
                    add.Thang = request.Thang;
                    add.HoTen = item.HoTen;
                    add.TongGioCongThuong = item.TongGioCongThuong;
                    add.TongGioCongOT = item.TongGioCongOT;
                    add.TongGioCong = item.TongGioCong;
                    add.DonGiaTrungBinh = item.DonGiaTrungBinh;
                    add.ThanhTien = item.ThanhTien;
                    add.GhiChu = item.GhiChu;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.BANGLUONGCHINHLY>()
                        .Add(add);
                }

                _unitOfWork.Commit();

                response.Data = "Đã chốt " + request.BangLuongChinhLis.Count + " dòng bảng lương";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // ===== 09/12: ĐIỀU CHỈNH TAY «Thành tiền» trên Bảng tiền công dự án =====
        // Giữ bản gốc + lịch sử + phục hồi ở CL_BANGLUONG_DIEUCHINH; SP chặn khi tháng đã chốt.
        private string NguoiHienTai() => _contextAccessor?.HttpContext?.User?.Identity?.Name;

        // 09/12: mở khoá (gỡ chốt) bảng tiền công dự án — lưu ảnh chụp + lịch sử rồi xoá chốt tháng (sp_CL_BangLuong_MoKhoa).
        public BaseResponse<string> MoKhoaBangLuong(PostBangLuongChinhLyRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (request == null || !request.Thang.HasValue) throw new Exception("Vui lòng chọn tháng cần mở khoá");
                if (!request.DuAnId.HasValue) throw new Exception("Thiếu dự án");
                var prm = new SqlParameter[]
                {
                    new SqlParameter("@iDuAnId", (object)request.DuAnId ?? DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", (object)request.NoiLamViecId ?? DBNull.Value),
                    new SqlParameter("@iThang", request.Thang.Value),
                    new SqlParameter("@iLyDo", DBNull.Value),
                    new SqlParameter("@iNguoi", (object)NguoiHienTai() ?? DBNull.Value),
                };
                _unitOfWork.GetRepository<MODELLuongDieuChinh>().ExcuteStoredProcedure("sp_CL_BangLuong_MoKhoa", prm);
                response.Data = "OK";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> LuuDieuChinh(LuongDieuChinhRequest req)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (req == null || !req.NhanSuId.HasValue) throw new Exception("Thiếu nhân sự cần điều chỉnh");
                if (!req.DuAnId.HasValue) throw new Exception("Thiếu dự án");
                var prm = new SqlParameter[]
                {
                    new SqlParameter("@iDuAnId", (object)req.DuAnId ?? DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", (object)req.NoiLamViecId ?? DBNull.Value),
                    new SqlParameter("@iNhanSuId", (object)req.NhanSuId ?? DBNull.Value),
                    new SqlParameter("@iNam", req.Nam),
                    new SqlParameter("@iThang", req.Thang),
                    new SqlParameter("@iTenChiTieu", (object)(string.IsNullOrWhiteSpace(req.TenChiTieu) ? "ThanhTien" : req.TenChiTieu)),
                    new SqlParameter("@iGiaTriGoc", (object)req.GiaTriGoc ?? DBNull.Value),
                    new SqlParameter("@iGiaTriMoi", (object)req.GiaTriDieuChinh ?? DBNull.Value),
                    new SqlParameter("@iLyDo", (object)req.LyDo ?? DBNull.Value),
                    new SqlParameter("@iNguoi", (object)NguoiHienTai() ?? DBNull.Value),
                };
                _unitOfWork.GetRepository<MODELLuongDieuChinh>().ExcuteStoredProcedure("sp_CL_BangLuong_DieuChinh_Luu", prm);
                response.Data = "OK";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<string> PhucHoiDieuChinh(LuongDieuChinhRequest req)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (req == null || !req.NhanSuId.HasValue) throw new Exception("Thiếu nhân sự cần phục hồi");
                if (!req.DuAnId.HasValue) throw new Exception("Thiếu dự án");
                var prm = new SqlParameter[]
                {
                    new SqlParameter("@iDuAnId", (object)req.DuAnId ?? DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", (object)req.NoiLamViecId ?? DBNull.Value),
                    new SqlParameter("@iNhanSuId", (object)req.NhanSuId ?? DBNull.Value),
                    new SqlParameter("@iNam", req.Nam),
                    new SqlParameter("@iThang", req.Thang),
                    new SqlParameter("@iTenChiTieu", (object)(string.IsNullOrWhiteSpace(req.TenChiTieu) ? "ThanhTien" : req.TenChiTieu)),
                    new SqlParameter("@iNguoi", (object)NguoiHienTai() ?? DBNull.Value),
                };
                _unitOfWork.GetRepository<MODELLuongDieuChinh>().ExcuteStoredProcedure("sp_CL_BangLuong_DieuChinh_PhucHoi", prm);
                response.Data = "OK";
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELLuongDieuChinh>> DSDieuChinh(LuongDieuChinhRequest req)
        {
            var response = new BaseResponse<List<MODELLuongDieuChinh>>();
            try
            {
                var prm = new SqlParameter[]
                {
                    new SqlParameter("@iDuAnId", (object)req.DuAnId ?? DBNull.Value),
                    new SqlParameter("@iNoiLamViecId", (object)req.NoiLamViecId ?? DBNull.Value),
                    new SqlParameter("@iNam", req.Nam),
                    new SqlParameter("@iThang", req.Thang),
                    new SqlParameter("@iTenChiTieu", (object)(string.IsNullOrWhiteSpace(req.TenChiTieu) ? "ThanhTien" : req.TenChiTieu)),
                };
                response.Data = _unitOfWork.GetRepository<MODELLuongDieuChinh>().ExcuteStoredProcedure("sp_CL_BangLuong_DieuChinh_DS", prm).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<int> ImportDieuChinh(LuongDieuChinhImportRequest req)
        {
            var response = new BaseResponse<int>();
            try
            {
                if (req == null || req.Rows == null || req.Rows.Count == 0) throw new Exception("Không có dòng để import");
                if (!req.DuAnId.HasValue || !req.Thang.HasValue) throw new Exception("Thiếu dự án hoặc tháng");
                int nam = req.Thang.Value.Year, thang = req.Thang.Value.Month;
                var nguoi = NguoiHienTai();
                int count = 0;
                foreach (var r in req.Rows)
                {
                    if (r == null || string.IsNullOrWhiteSpace(r.MaNhanSu) || !r.GiaTri.HasValue) continue;
                    var ns = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => x.MaNhanSu == r.MaNhanSu && !x.IsDeleted).FirstOrDefault();
                    if (ns == null)
                    {
                        // [11/12/2026] file cũ còn mã trước khi đổi theo quy cách (00020, TV-123…) → tra mã cũ HR_NHANSU_MACU
                        var idCu = _unitOfWork.GetRepository<NsTheoMaCu>().ExcuteStoredProcedure("sp_HR_NhanSu_TheoMa", new SqlParameter[] { new SqlParameter("@Ma", r.MaNhanSu.Trim()) }).FirstOrDefault()?.Id;
                        if (idCu.HasValue) ns = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => x.Id == idCu.Value).FirstOrDefault();
                    }
                    if (ns == null) continue;
                    var prm = new SqlParameter[]
                    {
                        new SqlParameter("@iDuAnId", (object)req.DuAnId ?? DBNull.Value),
                        new SqlParameter("@iNoiLamViecId", (object)req.NoiLamViecId ?? DBNull.Value),
                        new SqlParameter("@iNhanSuId", ns.Id),
                        new SqlParameter("@iNam", nam),
                        new SqlParameter("@iThang", thang),
                        new SqlParameter("@iTenChiTieu", "ThanhTien"),
                        new SqlParameter("@iGiaTriGoc", DBNull.Value),
                        new SqlParameter("@iGiaTriMoi", Convert.ToDecimal(r.GiaTri.Value)),
                        new SqlParameter("@iLyDo", (object)(r.LyDo ?? "Import điều chỉnh") ?? DBNull.Value),
                        new SqlParameter("@iNguoi", (object)nguoi ?? DBNull.Value),
                    };
                    _unitOfWork.GetRepository<MODELLuongDieuChinh>().ExcuteStoredProcedure("sp_CL_BangLuong_DieuChinh_Luu", prm);
                    count++;
                }
                response.Data = count;
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
    public class NsTheoMaCu { public Guid? Id { get; set; } }   // [11/12/2026] kết quả sp_HR_NhanSu_TheoMa
}

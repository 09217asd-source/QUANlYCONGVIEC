using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.ChiPhiDuAn.Dtos;
using MODELS.DUAN.ChiPhiDuAn.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN.ChiPhiDuAn
{
    [RegisterClassAsTransient]
    public class ChiPhiDuAnService : IChiPhiDuAnService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public ChiPhiDuAnService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        #region Index cũ
        public BaseResponse<ModelGetDuAnById> GetDuAnById(GetByIdRequest request)
        {
            var response = new BaseResponse<ModelGetDuAnById>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (data is null)
                {
                    throw new Exception("Không tìm thấy thông tin");
                }

                var result = _mapper.Map<ModelGetDuAnById>(data);

                #region Lấy các text dữ liệu
                // Chủ đầu tư
                if ((string.IsNullOrEmpty(result.ChuDauTu) || string.IsNullOrWhiteSpace(result.ChuDauTu)) && result.ChuDauTuId.HasValue && result.ChuDauTuId != Guid.Empty)
                {
                    var chuDauTu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Find(x => x.Id == result.ChuDauTuId);
                    if (chuDauTu is not null)
                    {
                        result.ChuDauTu = chuDauTu.TenToChuc;
                    }
                }

                // Loại hợp đồng
                if (result.LoaiHopDongId.HasValue && result.LoaiHopDongId != Guid.Empty)
                {
                    var loaiHopDong = _unitOfWork.GetRepository<DM_LOAIHOPDONG>().Find(x => x.Id == result.LoaiHopDongId);
                    if (loaiHopDong is not null)
                    {
                        result.LoaiHopDong = loaiHopDong.TenGoi;
                    }
                }

                // Tỉnh thành
                if (result.TinhThanhId.HasValue && result.TinhThanhId != Guid.Empty)
                {
                    var tinhThanh = _unitOfWork.GetRepository<SYS_TINHTHANH>().Find(x => x.Id == result.TinhThanhId);
                    if (tinhThanh is not null)
                    {
                        result.TinhThanh = tinhThanh.Ten;
                    }
                }

                // Hình thức
                if (result.LoaiDuAn.HasValue)
                {
                    var loaiDuAn = CommonConst.LOAIDUAN.Find(x => x.Value == result.LoaiDuAn.ToString());
                    if (loaiDuAn is not null)
                    {
                        result.LoaiDuAnString = loaiDuAn.Text;
                    }
                }

                // Phân loại
                if (result.LoaiDuAnId.HasValue && result.LoaiDuAnId != Guid.Empty)
                {
                    var loaiDuAn = _unitOfWork.GetRepository<DM_LOAIDUAN>().Find(x => x.Id == result.LoaiDuAnId);
                    if (loaiDuAn is not null)
                    {
                        result.DM_LoaiDuAn = loaiDuAn.TenGoi;
                    }
                }

                // Trạng thái dự án
                var trangThai = CommonConst.TRANG_THAI_DUAN.Find(x => x.Value == result.IsActived.ToString());
                if (trangThai is not null)
                {
                    result.TrangThai = trangThai.Text;
                }

                result.ThoiGianThucHien = CalculateDateProgress(result.ThoiGianBatDau, result.ThoiGianKetThuc);
                result.TuNgayDenNgayThucHien = FormatDateRange(result.ThoiGianBatDau, result.ThoiGianKetThuc);
                #endregion

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListChiPhiDuAnResponse> GetList(GetListChiPhiDuAnRequest request)
        {
            var response = new BaseResponse<GetListChiPhiDuAnResponse>();
            try
            {
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTienThanhToan = new SqlParameter()
                {
                    ParameterName = "@oTongTienThanhToan",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iAllRow = new()
                {
                    ParameterName = "@oAllRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iLoaiPhieu", request.LoaiPhieu),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow, iTongTienThanhToan, iAllRow
                };

                var result = _unitOfWork.GetRepository<ModelChiPhiDuAnGetList>().ExcuteStoredProcedure("sp_DUAN_CHIPHIDUAN_GetListPaging", parameters).ToList();

                var responseData = new GetListChiPhiDuAnResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value),
                    TongTienThanhToan = iTongTienThanhToan.Value.ToString(),
                    TongSoPhieu = Convert.ToInt32(iAllRow.Value),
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

            // 14/12/2026 NGUYÊN TẮC CHUNG (chủ dự án): Giá trị HĐ dự án = tổng các hợp đồng trong Bảng giá hợp đồng (DOCUMENTS/DuAn/duan_giatrihd_tong_hopdong_14-12.sql).
        // Gọi sau mọi lần ghi hợp đồng / giá trị dự án; dự án chưa có hợp đồng có giá trị thì giữ số nhập tay. Lỗi đồng bộ không chặn việc lưu.
            private void DongBoGiaTriHD(Guid? duAnId)
        {
            if (duAnId == null || duAnId == Guid.Empty) return;
            try { _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().ExcuteStoredProcedure("sp_DUAN_GiaTriHD_DongBo", new Microsoft.Data.SqlClient.SqlParameter("@iDuAnId", duAnId.Value)); } catch { }
        }
        public BaseResponse<MODELQuanLyDuAn> CapNhatChiPhi(PostChiPhiDuAnRequest request)
        {
            var response = new BaseResponse<MODELQuanLyDuAn>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.DuAnId);
                if (update is null)
                {
                    throw new Exception("Dự án không tồn tại");
                }
                update.GiaTriHD = request.GiaTriHopDong;
                update.TongDuToan = request.TongDuToan;
                update.ChiPhiHoSo = request.ChiPhiHoSo;
                update.ChiPhiTrienKhai = request.ChiPhiTrienKhai;
                update.ChiPhiCode = request.ChiPhiCode;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Update(update);
                _unitOfWork.Commit();
                DongBoGiaTriHD(update.Id);   // 14/12: dự án đã có hợp đồng → Giá trị HĐ = tổng hợp đồng

                response.Data = _mapper.Map<MODELQuanLyDuAn>(update);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private int CalculateDateProgress(DateTime startDate, DateTime? endDate = null)
        {
            DateTime today = DateTime.Now;

            // If endDate is null, return whole elapsed days
            if (!endDate.HasValue)
            {
                return (today - startDate).Days;
            }

            if (endDate.Value <= startDate)
            {
                return 0;
            }

            double totalTime = (endDate.Value - startDate).TotalSeconds;
            double elapsedTime = (today - startDate).TotalSeconds;

            // Round to the nearest integer (use (int) instead of Math.Round to floor/truncate)
            int progress = (int)Math.Round((elapsedTime / totalTime) * 100);

            return Math.Clamp(progress, 0, 100);
        }

        public string FormatDateRange(DateTime startDate, DateTime? endDate = null)
        {
            // Force CultureInfo.InvariantCulture to prevent system locale settings
            // from replacing "/" with "-" or "."
            string formattedStart = startDate.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);

            if (endDate.HasValue)
            {
                string formattedEnd = endDate.Value.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);
                return $"{formattedStart} - {formattedEnd}";
            }

            return $"Từ {formattedStart}";
        }
        #endregion

        #region TỰ CHI DỰ ÁN
        public BaseResponse<GetListTuChiResponse> GetListTuChi(GetListTuChiRequest request)
        {
            var response = new BaseResponse<GetListTuChiResponse>();
            try
            {
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTien = new()
                {
                    ParameterName = "@oTongTien",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow, iTongTien
                };

                var result = _unitOfWork.GetRepository<ModelTuChiGetList>()
                    .ExcuteStoredProcedure("sp_DUAN_CHIPHI_TUCHI_GetListPaging", parameters)
                    .ToList();

                response.Data = new GetListTuChiResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value),
                    TongTien = iTongTien.Value?.ToString() ?? "0"
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<PostTuChiRequest> GetTuChiByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostTuChiRequest>();
            try
            {
                var result = new PostTuChiRequest();
                var data = _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.NgayChi = DateTime.Now;
                    result.IsEdit = false;
                    var userId = _contextAccessor.HttpContext?.User?.Claims?.FirstOrDefault(x => x.Type == "name")?.Value;
                    if(!string.IsNullOrEmpty(userId) && !string.IsNullOrWhiteSpace(userId))
                    {
                        result.NguoiChiId = Guid.Parse(userId);
                    }
                }
                else
                {
                    result = _mapper.Map<PostTuChiRequest>(data);
                    result.ListTepDinhKem = GetListTepDinhKemTuChi(result.Id);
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

        public BaseResponse<ModelTuChiGetList> InsertTuChi(PostTuChiRequest request)
        {
            var response = new BaseResponse<ModelTuChiGetList>();
            try
            {
                var add = _mapper.Map<DUAN_CHIPHI_TUCHI>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                add.NgaySua = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                add.IsActived = true;
                add.IsDeleted = false;

                _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().Add(add);

                #region TỆP ĐÍNH KÈM
                if (!string.IsNullOrEmpty(request.FolderUpload))
                {
                    var lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "DUAN_CHIPHI_TUCHI", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new DUAN_CHIPHI_TUCHI_DINHKEM
                        {
                            Id = attachment.Id,
                            LienKetId = add.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon ?? 0,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI_DINHKEM>().Add(tepDinhKem);
                    }
                }
                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<ModelTuChiGetList>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<ModelTuChiGetList> UpdateTuChi(PostTuChiRequest request)
        {
            var response = new BaseResponse<ModelTuChiGetList>();
            try
            {
                var update = _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update == null)
                    throw new Exception("Không tìm thấy dữ liệu khoản tự chi");

                update.NguoiChiId = request.NguoiChiId;
                update.NgayChi = request.NgayChi;
                update.SoTien = request.SoTien;
                update.NoiDungChi = request.NoiDungChi;
                update.HinhThucThanhToan = request.HinhThucThanhToan;
                update.GhiChu = request.GhiChu;
                update.NgaySua = DateTime.Now;
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().Update(update);

                #region TỆP ĐÍNH KÈM
                var dinhKemIds = !string.IsNullOrEmpty(request.TepDinhKemIDs)
                    ? JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs)
                    : new List<Guid>();

                var listDinhKemCanXoa = _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI_DINHKEM>()
                    .GetAll(x => x.LienKetId == update.Id && !dinhKemIds.Contains(x.Id))
                    .ToList();

                foreach (var attachment in listDinhKemCanXoa)
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url.TrimStart('/'));
                    if (File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                }
                _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI_DINHKEM>().DeleteRange(listDinhKemCanXoa);

                if (!string.IsNullOrEmpty(request.FolderUpload))
                {
                    var lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "DUAN_CHIPHI_TUCHI", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new DUAN_CHIPHI_TUCHI_DINHKEM
                        {
                            Id = attachment.Id,
                            LienKetId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon ?? 0,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI_DINHKEM>().Add(tepDinhKem);
                    }
                }
                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<ModelTuChiGetList>(update);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<string> DeleteListTuChi(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (request?.Ids == null || !request.Ids.Any())
                    throw new Exception("Vui lòng chọn ít nhất 1 bản ghi để xóa");

                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.NgayXoa = DateTime.Now;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        delete.IsDeleted = true;
                        _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().Update(delete);
                    }
                }
                _unitOfWork.Commit();

                response.Data = string.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private List<MODELTepDinhKem> GetListTepDinhKemTuChi(Guid id)
        {
            return _unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI_DINHKEM>()
                .GetAll(x => x.LienKetId == id)
                .Select(x => new MODELTepDinhKem
                {
                    Id = x.Id,
                    DoLon = x.DoLon,
                    LienKetId = x.LienKetId,
                    TenFile = x.TenFile,
                    TenMoRong = x.TenMoRong,
                    Url = x.Url,
                    TenTapTinFull = x.TenFile + x.TenMoRong
                })
                .ToList();
        }
        #endregion

        #region Index mới
        public BaseResponse<ModelGetDuAnByIdNew> GetDuAnByIdNew(GetDuAnByIdNewRequest request)
        {
            var response = new BaseResponse<ModelGetDuAnByIdNew>();
            try
            {
                var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (duAn is null)
                {
                    throw new Exception("Không tìm thấy thông tin dự án");
                }

                var result = _mapper.Map<ModelGetDuAnByIdNew>(duAn);

                #region 1. Kế hoạch lấy từ DUAN_KEHOACH_CHIPHI
                var keHoach = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .GetAll(x => x.DuAnId == request.Id && !x.IsDeleted)
                    .OrderByDescending(x => x.PhienBan)
                    .FirstOrDefault();

                var chiTietKeHoach = new List<DUAN_KEHOACH_CHIPHI_CHITIET>();
                if (keHoach != null)
                {
                    result.KeHoachId = keHoach.Id;
                    result.ChiPhiKeHoach = keHoach.ChiPhiTrienKhai ?? 0;
                    result.TrangThaiKeHoach = keHoach.TrangThai;
                    result.TrangThaiKeHoachText = GetTrangThaiKeHoachText(keHoach.TrangThai);

                    chiTietKeHoach = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                        .GetAll(x => x.KeHoachId == keHoach.Id && !x.IsDeleted)
                        .ToList();
                }
                else
                {
                    result.ChiPhiKeHoach = result.TongDuToan ?? 0;
                }
                #endregion

                #region 2. Khối lượng kế hoạch lấy từ TongTrangQuyDoi và danh sách chi tiết đầu ra (IsDauRa = true)
                var dictDauRa = chiTietKeHoach.Where(x => x.IsDauRa).ToDictionary(x => x.Id);
                result.KhoiLuongKeHoach = keHoach?.TongTrangQuyDoi ?? 0;
                #endregion

                #region 3. Thực hiện và chi phí phát sinh lấy từ DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI
                var thucTeList = new List<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>();
                if (keHoach != null)
                {
                    var query = _unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>()
                        .GetAll(x => x.KeHoachId == keHoach.Id);

                    if (request.TuNgay.HasValue)
                    {
                        var fromDate = request.TuNgay.Value.Date;
                        query = query.Where(x => x.NgayChi >= fromDate);
                    }
                    if (request.DenNgay.HasValue)
                    {
                        var toDate = request.DenNgay.Value.Date.AddDays(1);
                        query = query.Where(x => x.NgayChi < toDate);
                    }

                    thucTeList = query.ToList();
                }

                // Chi phí thực tế tổng cộng (khoản đã chi TrangThaiId = 1)
                result.ChiPhiThucTe = thucTeList.Where(x => x.TrangThaiId == 1).Sum(x => x.ThanhTienThucTe ?? 0);
                // Khoản chờ duyệt (TrangThaiId = 0)
                result.ChiPhiChoDuyet = thucTeList.Where(x => x.TrangThaiId == 0).Sum(x => x.ThanhTienThucTe ?? 0);

                // Chi phí phát sinh đã chi (NguonId = 2 và TrangThaiId = 1)
                var danhSachPhatSinh = thucTeList.Where(x => x.NguonId == 2 && x.TrangThaiId == 1).OrderByDescending(x => x.NgayChi).ToList();
                result.ChiPhiPhatSinh = danhSachPhatSinh.Sum(x => x.ThanhTienThucTe ?? 0);
                result.TyLePhatSinh = result.ChiPhiThucTe > 0
                    ? Math.Round((result.ChiPhiPhatSinh / result.ChiPhiThucTe) * 100, 2)
                    : 0;

                result.KhoanChiPhatSinhs = danhSachPhatSinh.Select(x => new ModelKhoanChiPhatSinhDuAn
                {
                    Id = x.Id,
                    NgayChi = x.NgayChi,
                    NoiDungChi = x.NoiDungChi,
                    SoTien = x.ThanhTienThucTe ?? 0,
                    GhiChu = x.GhiChu
                }).ToList();

                // Khối lượng hoàn thành thực tế: tổng (Số lượng * Hệ số quy đổi) của các khoản chi đã chi thuộc dòng kế hoạch có IsDauRa = true
                double tongKlHoanThanh = thucTeList
                    .Where(x => x.TrangThaiId == 1 && x.DongKeHoachId.HasValue && dictDauRa.ContainsKey(x.DongKeHoachId.Value))
                    .Sum(x =>
                    {
                        var dongKH = dictDauRa[x.DongKeHoachId!.Value];
                        var heSo = dongKH.HeSoQuyDoi > 0 ? dongKH.HeSoQuyDoi : 1;
                        return (x.SoLuong ?? 0) * heSo;
                    });
                result.KhoiLuongHoanThanh = tongKlHoanThanh;
                result.TyLeKhoiLuong = result.KhoiLuongKeHoach > 0
                    ? Math.Round((result.KhoiLuongHoanThanh / result.KhoiLuongKeHoach) * 100, 2)
                    : 0;

                // Tỷ lệ sử dụng chi phí & còn khả dụng
                result.TyLeSuDungChiPhi = result.ChiPhiKeHoach > 0
                    ? Math.Round((result.ChiPhiThucTe / result.ChiPhiKeHoach) * 100, 2)
                    : 0;
                result.ConKhaDung = result.ChiPhiKeHoach - result.ChiPhiThucTe;
                #endregion

                #region 4. Phân rã theo nhóm việc
                var nhomViecIds = chiTietKeHoach.Select(x => x.NhomViecId)
                    .Union(thucTeList.Where(x => x.NhomViecId.HasValue && x.NhomViecId.Value != Guid.Empty).Select(x => x.NhomViecId!.Value))
                    .Distinct()
                    .ToList();

                var congViecs = _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>()
                    .GetAll(x => nhomViecIds.Contains(x.Id))
                    .ToDictionary(x => x.Id);
                var loaiCongViecs = _unitOfWork.GetRepository<DM_LOAICONGVIEC>()
                    .GetAll(x => nhomViecIds.Contains(x.Id))
                    .ToDictionary(x => x.Id);

                foreach (var nId in nhomViecIds)
                {
                    string tenNhom = "Nhóm việc";
                    if (congViecs.TryGetValue(nId, out var cv)) tenNhom = cv.TenGoi;
                    else if (loaiCongViecs.TryGetValue(nId, out var lcv)) tenNhom = lcv.TenGoi;
                    else
                    {
                        var fallback = thucTeList.FirstOrDefault(x => x.NhomViecId == nId)?.TenNhomViec;
                        if (!string.IsNullOrEmpty(fallback)) tenNhom = fallback;
                    }

                    var detailsNhom = chiTietKeHoach.Where(x => x.NhomViecId == nId).ToList();
                    var thucTeNhom = thucTeList.Where(x => x.NhomViecId == nId && x.TrangThaiId == 1).ToList();

                    double keHoachTien = detailsNhom.Sum(x => x.ThanhTien);
                    double thucTeTien = thucTeNhom.Sum(x => x.ThanhTienThucTe ?? 0);
                    double conLaiTien = keHoachTien - thucTeTien;

                    double tyLeSuDungChiPhi = keHoachTien > 0
                        ? Math.Round((thucTeTien / keHoachTien) * 100, 2)
                        : 0;

                    var dauRaNhom = detailsNhom.Where(x => x.IsDauRa).ToList();
                    var dictDauRaNhom = dauRaNhom.ToDictionary(x => x.Id);
                    double? klKeHoach = dauRaNhom.Any()
                        ? dauRaNhom.Sum(x => (x.SoLuong ?? 0) * (x.HeSoQuyDoi > 0 ? x.HeSoQuyDoi : 1))
                        : null;
                    double? klThucTe = dauRaNhom.Any()
                        ? thucTeNhom
                            .Where(x => x.DongKeHoachId.HasValue && dictDauRaNhom.ContainsKey(x.DongKeHoachId.Value))
                            .Sum(x =>
                            {
                                var dongKH = dictDauRaNhom[x.DongKeHoachId!.Value];
                                var heSo = dongKH.HeSoQuyDoi > 0 ? dongKH.HeSoQuyDoi : 1;
                                return (x.SoLuong ?? 0) * heSo;
                            })
                        : null;

                    double tyLeTienDo = 0;
                    if (klKeHoach.HasValue && klKeHoach.Value > 0)
                    {
                        tyLeTienDo = Math.Round(((klThucTe ?? 0) / klKeHoach.Value) * 100, 2);
                    }
                    else if (keHoachTien > 0)
                    {
                        tyLeTienDo = tyLeSuDungChiPhi;
                    }

                    bool isDangThucHien = thucTeTien > 0 || (klThucTe.HasValue && klThucTe.Value > 0);

                    result.NhomViecs.Add(new ModelChiTietNhomViecDuAn
                    {
                        NhomViecId = nId,
                        TenNhomViec = tenNhom,
                        ChiPhiKeHoach = keHoachTien,
                        ChiPhiThucTe = thucTeTien,
                        ConLai = conLaiTien,
                        KhoiLuongKeHoach = klKeHoach,
                        KhoiLuongHoanThanh = klThucTe,
                        TyLeTienDo = tyLeTienDo,
                        TyLeSuDungChiPhi = tyLeSuDungChiPhi,
                        IsDangThucHien = isDangThucHien,
                        TrangThai = isDangThucHien ? "Đang thực hiện" : "Chưa bắt đầu"
                    });
                }

                // Nhóm các khoản chi phát sinh không gắn với nhóm việc cụ thể (Guid.Empty hoặc null, đã chi TrangThaiId = 1)
                var phatSinhKhac = thucTeList.Where(x => (!x.NhomViecId.HasValue || x.NhomViecId.Value == Guid.Empty) && x.TrangThaiId == 1).ToList();
                if (phatSinhKhac.Any())
                {
                    double thucTePhatSinh = phatSinhKhac.Sum(x => x.ThanhTienThucTe ?? 0);
                    result.NhomViecs.Add(new ModelChiTietNhomViecDuAn
                    {
                        NhomViecId = Guid.Empty,
                        TenNhomViec = "Phát sinh",
                        ChiPhiKeHoach = 0,
                        ChiPhiThucTe = thucTePhatSinh,
                        ConLai = -thucTePhatSinh,
                        KhoiLuongKeHoach = null,
                        KhoiLuongHoanThanh = null,
                        TyLeTienDo = 0,
                        TyLeSuDungChiPhi = 0,
                        IsDangThucHien = thucTePhatSinh > 0,
                        TrangThai = thucTePhatSinh > 0 ? "Đang thực hiện" : "Chưa bắt đầu"
                    });
                }
                #endregion

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private static string GetTrangThaiKeHoachText(int trangThai)
        {
            return trangThai switch
            {
                0 => "Chưa gửi",
                1 => "Chờ duyệt",
                2 => "Đã duyệt",
                3 => "Từ chối",
                _ => "Không xác định"
            };
        }

        /// <summary>
        /// Chỉ lấy các dự án có kế hoạch chi phí đã được duyệt (TrangThai = 2) cho dropdown
        /// </summary>
        public BaseResponse<List<MODELCombobox>> GetComboBoxDuAnCoKeHoachDaDuyet(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var duAnIds = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .GetAll(x => x.TrangThai == 2 && !x.IsDeleted)
                    .Select(x => x.DuAnId)
                    .Distinct()
                    .ToList();

                var projects = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .GetAll(x => duAnIds.Contains(x.Id) && !x.IsDeleted)
                    .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.IsActived })
                    .ToList()
                    .OrderBy(x => x.TenDuAn)
                    .ThenByDescending(x => x.IsActived)
                    .ToList();

                response.Data = projects
                    .Select(x => new MODELCombobox
                    {
                        Text = (!string.IsNullOrEmpty(x.MaDuAn) ? x.MaDuAn + " – " : "") + x.TenDuAn,
                        Value = x.Id.ToString()
                    })
                    .ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>
        /// Lấy dữ liệu xuất báo cáo từ stored procedure sp_DUAN_CHIPHIDUAN_GetDataExport
        /// </summary>
        public BaseResponse<ModelChiPhiDuAnExport> GetDataExport(GetDuAnByIdNewRequest request)
        {
            var response = new BaseResponse<ModelChiPhiDuAnExport>();
            try
            {
                if (!request.Id.HasValue || request.Id.Value == Guid.Empty)
                {
                    throw new Exception("Vui lòng chọn dự án để xuất báo cáo");
                }

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.Id.Value),
                    new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
                    new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value)
                };

                var result = _unitOfWork.GetRepository<ModelChiPhiDuAnExport>()
                    .ExcuteStoredProcedure("sp_DUAN_CHIPHIDUAN_GetDataExport", parameters)
                    .Select(x =>
                    {
                        if (!string.IsNullOrEmpty(x.JsonBangChiTiet))
                        {
                            x.BangChiTiet = JsonConvert.DeserializeObject<List<ModelChiPhiDuAnExportBangChiTiet>>(x.JsonBangChiTiet);
                        }
                        if (!string.IsNullOrEmpty(x.JsonKhoanChiPhatSinh))
                        {
                            x.KhoanPhatSinhs = JsonConvert.DeserializeObject<List<ModelChiPhiDuAnExportKhoanPhatSinh>>(x.JsonKhoanChiPhatSinh);
                        }
                        return x;
                    })
                    .FirstOrDefault();

                if (result == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu báo cáo");
                }

                var currentUserName = _contextAccessor.HttpContext?.User?.Identity?.Name;
                if (!string.IsNullOrEmpty(currentUserName))
                {
                    var acc = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == currentUserName && !x.IsDeleted);
                    result.NguoiLap = acc != null
                        ? (string.IsNullOrEmpty(acc.HoLot) ? acc.Ten : $"{acc.HoLot} {acc.Ten}".Trim())
                        : currentUserName;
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
        #endregion
    }
}

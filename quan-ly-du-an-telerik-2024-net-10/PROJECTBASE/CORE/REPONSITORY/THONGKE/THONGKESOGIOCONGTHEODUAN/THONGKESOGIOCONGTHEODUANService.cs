using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests;
using REPONSITORY.THONGKE.THONGKESOGIOCONGTHEODUAN;

namespace REPONSITORY.THONGKE.THONGKEGIOCONG
{
    public class THONGKESOGIOCONGTHEODUANService : ITHONGKESOGIOCONGTHEODUANService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        IHttpContextAccessor _contextAccessor;

        public THONGKESOGIOCONGTHEODUANService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }
        public BaseResponse<GetListPagingResponse> THONGKESOGIOCONGTHEODuAn(GetListThongKeSoGioCongTheoDuAnRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            var parameters = new[]
            {
                    new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),

            };

            var result = _unitOfWork.GetRepository<MODELThongKeSoGioCongTheoDuAn>().ExcuteStoredProcedure("sp_ThongKe_SoGioCongTheoDuAn", parameters).ToList();
            GetListPagingResponse resposeData = new GetListPagingResponse();
            resposeData.PageIndex = request.PageIndex;
            resposeData.Data = result;
            response.Data = resposeData;
            return response;
        }

        public BaseResponse<List<MODELSoGioCongNhanVienSoVoiDuAn>> SoGioCongNhanVienSoVoiDuAn(POSTSoGioCongNhanVienSoVoiDuAnRequest request)
        {
            BaseResponse<List<MODELSoGioCongNhanVienSoVoiDuAn>> response = new BaseResponse<List<MODELSoGioCongNhanVienSoVoiDuAn>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
                    new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
                    new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value)
                };

                int index = 0;
                var result = _unitOfWork.GetRepository<MODELSoGioCongNhanVienSoVoiDuAn>()
                    .ExcuteStoredProcedure("sp_THONGKE_ThongKeSoGioCongNhanVienSoVoiDuAn", parameters)
                    .Select(x =>
                    {
                        x.STT = ++index;

                        return x;
                    })
                    .ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // THEO DÕI HỢP ĐỒNG VƯỢT GIỜ CÔNG
        public BaseResponse<List<MODELTheoDoiGioCongHopDong>> TheoDoiGioCongHopDong()
        {
            var response = new BaseResponse<List<MODELTheoDoiGioCongHopDong>>();
            try
            {
                response.Data = TinhGioCongHopDong(_unitOfWork);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELTheoDoiGioCongHopDong_Viec>> TheoDoiGioCongHopDong_Viec(GetListThongKeSoGioCongTheoDuAnRequest request)
        {
            var response = new BaseResponse<List<MODELTheoDoiGioCongHopDong_Viec>>();
            try
            {
                if (!request.DuAnId.HasValue) throw new Exception("Chưa chọn dự án");
                var duAnId = request.DuAnId.Value;
                var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>()
                    .GetAll(x => !x.IsDeleted && x.DuAnId == duAnId)
                    .Select(x => new { x.Id, x.TenCongViec, x.NguoiThucHienId, x.TrangThaiId, x.GioCongDuKien, x.SoGioThucTe, x.ThoiGianTest, x.TongThoiGianThucHien })
                    .ToList();
                var ten = TenNguoi(_unitOfWork, viec.Select(x => x.NguoiThucHienId));

                response.Data = viec
                    .Select(x => new MODELTheoDoiGioCongHopDong_Viec
                    {
                        Id = x.Id,
                        TenCongViec = x.TenCongViec,
                        NguoiThucHien = x.NguoiThucHienId.HasValue ? ten.GetValueOrDefault(x.NguoiThucHienId.Value) : null,
                        TrangThaiId = x.TrangThaiId,
                        GioDuKien = Math.Round(x.GioCongDuKien ?? 0, 1),
                        DaDung = Math.Round(GioDaDung(x.TongThoiGianThucHien, x.SoGioThucTe, x.ThoiGianTest), 1)
                    })
                    .Where(x => x.DaDung > 0)
                    .OrderByDescending(x => x.Vuot).ThenByDescending(x => x.DaDung)
                    .ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Dùng chung cho màn hình theo dõi và cảnh báo trên header
        public static List<MODELTheoDoiGioCongHopDong> TinhGioCongHopDong(IUnitOfWork unitOfWork)
        {
            var duAn = unitOfWork.GetRepository<DUAN_QUANLYDUAN>()
                .GetAll(x => !x.IsDeleted)
                .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.SoHopDong, x.HopDongSo, x.ChuDauTu, x.KyNgay, x.DieuKienTrienKhai_KetThuc, x.QuyThoiGianThucHien, x.NguoiChuTriId })
                .ToList();
            var xong = (int)TrangThaiCongViec.HOANTHANH;
            // Cộng ngay ở CSDL: cảnh báo trên header gọi hàm này nhiều lần
            var viecTheoDuAn = unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>()
                .GetAll(x => !x.IsDeleted)
                .Select(x => new
                {
                    x.DuAnId,
                    Xong = x.TrangThaiId == xong,
                    DuKien = x.GioCongDuKien ?? 0,
                    ThucHien = x.SoGioThucTe ?? 0,
                    KiemThu = x.ThoiGianTest ?? 0,
                    // như GioDaDung, viết lại để dịch được sang SQL
                    DaDung = (x.TongThoiGianThucHien ?? 0) > (x.SoGioThucTe ?? 0) + (x.ThoiGianTest ?? 0)
                        ? (x.TongThoiGianThucHien ?? 0) : (x.SoGioThucTe ?? 0) + (x.ThoiGianTest ?? 0)
                })
                .GroupBy(x => x.DuAnId)
                .Select(g => new
                {
                    DuAnId = g.Key,
                    DuKien = g.Sum(v => v.DuKien),
                    ThucHien = g.Sum(v => v.ThucHien),
                    KiemThu = g.Sum(v => v.KiemThu),
                    DaDung = g.Sum(v => v.DaDung),
                    ConLai = g.Sum(v => !v.Xong && v.DuKien > v.DaDung ? v.DuKien - v.DaDung : 0),
                    SoViec = g.Count(),
                    SoViecDangLam = g.Sum(v => v.Xong ? 0 : 1),
                    SoViecVuot = g.Sum(v => v.DuKien > 0 && v.DaDung > v.DuKien ? 1 : 0)
                })
                .ToList()
                .ToDictionary(x => x.DuAnId);
            var ten = TenNguoi(unitOfWork, duAn.Select(x => x.NguoiChuTriId));

            return duAn.Where(x => viecTheoDuAn.ContainsKey(x.Id)).Select(x =>
                {
                    var viec = viecTheoDuAn[x.Id];
                    var quy = x.QuyThoiGianThucHien ?? 0;
                    return new MODELTheoDoiGioCongHopDong
                    {
                        DuAnId = x.Id,
                        MaDuAn = x.MaDuAn,
                        TenDuAn = x.TenDuAn,
                        SoHopDong = string.IsNullOrWhiteSpace(x.HopDongSo) ? x.SoHopDong : x.HopDongSo,
                        ChuDauTu = x.ChuDauTu,
                        KyNgay = x.KyNgay,
                        Deadline = x.DieuKienTrienKhai_KetThuc,
                        NguoiChuTri = x.NguoiChuTriId.HasValue ? ten.GetValueOrDefault(x.NguoiChuTriId.Value) : null,
                        HanMuc = Math.Round(quy > 0 ? quy : viec.DuKien, 1),
                        HanMucTuDuKien = quy <= 0,
                        GioDuKien = Math.Round(viec.DuKien, 1),
                        GioThucHien = Math.Round(viec.ThucHien, 1),
                        GioKiemThu = Math.Round(viec.KiemThu, 1),
                        DaDung = Math.Round(viec.DaDung, 1),
                        DuBao = Math.Round(viec.DaDung + viec.ConLai, 1),
                        SoViec = viec.SoViec,
                        SoViecDangLam = viec.SoViecDangLam,
                        SoViecVuot = viec.SoViecVuot
                    };
                })
                .OrderByDescending(x => x.MucDo == "VUOT").ThenByDescending(x => x.MucDo == "SAPVUOT").ThenByDescending(x => x.TyLe)
                .ToList();
        }

        // Tổng thời gian chỉ được ghi khi chốt việc; việc đang làm thì cộng giờ thực hiện và kiểm thử
        private static double GioDaDung(double? tong, double? thucTe, double? kiemThu) =>
            Math.Max(tong ?? 0, (thucTe ?? 0) + (kiemThu ?? 0));

        private static Dictionary<Guid, string> TenNguoi(IUnitOfWork unitOfWork, IEnumerable<Guid?> ids)
        {
            var ds = ids.Where(x => x.HasValue).Select(x => x!.Value).Distinct().ToList();
            return unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => ds.Contains(x.Id))
                .Select(x => new { x.Id, x.HoLot, x.Ten }).ToList()
                .ToDictionary(x => x.Id, x => $"{x.HoLot} {x.Ten}".Trim());
        }
    }
}

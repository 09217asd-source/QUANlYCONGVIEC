using Aspose.Words;
using Aspose.Words.Tables;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Dtos;
using REPONSITORY.DUAN.HOSOKYTHUAT;
using REPONSITORY.DUAN.QUANLYDUAN;
using REPONSITORY.DUAN.QUANLYDUAN_THANHPHANTHAMGIA;
using System.Drawing;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class HoSoKyThuatController : BaseController<HoSoKyThuatController>
    {
        IWebHostEnvironment _webHostEnvironment;
        IHOSOKYTHUATService _service;
        IQUANLYDUANService _quanLyDuAnService;
        IQUANLYDUAN_THANHPHANTHAMGIAService _quanLyDuAn_ThanhPhanThamGiaService;

        public HoSoKyThuatController(IHOSOKYTHUATService service, IWebHostEnvironment webHostEnvironment, IQUANLYDUANService quanLyDuAnService, IQUANLYDUAN_THANHPHANTHAMGIAService quanLyDuAn_ThanhPhanThamGiaService)
        {
            _service = service;
            _webHostEnvironment = webHostEnvironment;
            _quanLyDuAnService = quanLyDuAnService;
            _quanLyDuAn_ThanhPhanThamGiaService = quanLyDuAn_ThanhPhanThamGiaService;
        }

        [HttpPost, Route("export-zip")]
        [AttributePermission(Action = ActionType.THONGKE)]
        public async Task<IActionResult> Export(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                // Lấy thông tin dự án
                var result = _quanLyDuAnService.GetById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }

                // Lấy thành phần tham gia
                var resultThanhPhanThamGia = _quanLyDuAn_ThanhPhanThamGiaService.GetAllByDuAnId(request);
                if (resultThanhPhanThamGia.Error)
                {
                    throw new Exception(resultThanhPhanThamGia.Message);
                }

                if (resultThanhPhanThamGia.Data == null || resultThanhPhanThamGia.Data.Count == 0 ||
                    resultThanhPhanThamGia.Data.Any(x => x == null || string.IsNullOrWhiteSpace(x.DaiDienDonViText)
                        || string.IsNullOrWhiteSpace(x.ChucVu) || string.IsNullOrWhiteSpace(x.HoVaTen)))
                    throw new Exception("Vui lòng bổ sung họ tên, chức vụ và đại diện đơn vị trong thành phần tham gia dự án trước khi xuất hồ sơ.");

                // Tạo thư mục lưu trữ tạm thời
                string exportPath = @"Files\Temp\DuAn\HoSoKyThuat\";
                string exportPathMap = Path.Combine(
                    _webHostEnvironment.ContentRootPath,
                    String.Format(@"wwwroot\Files\Temp\DuAn\HoSoKyThuat\{0}", Guid.NewGuid().ToString("N")
                ));
                if (!Directory.Exists(exportPathMap))
                {
                    Directory.CreateDirectory(exportPathMap);
                }

                // Thực hiện xuất file
                await Task.WhenAll(
                    Export1_KHTK(result.Data, exportPathMap),
                    Export2_BIEN_BAN_KIEM_TRA_DIEU_KIEN_TRIEN_KHAI(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export3_NANG_LUC_NHA_THAU(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export4_VATTU_THIETBI_PHANMEM(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export5_BCKT(result.Data, exportPathMap),
                    Export6_CV_DE_NGHI_TRIEN_KHAI_KIEM_THU(result.Data, exportPathMap),
                    Export7_BB_KIEM_PHAN_MEM(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export8_1_VAN_HANH_THU_NGHIEM(result.Data, exportPathMap),
                    Export8_2_KICH_BAN_VAN_HANH_THU_NGHIEM(result.Data, exportPathMap),
                    Export8_3_BAO_CAO_KIEM_THU(result.Data, exportPathMap),
                    Export9_BIEN_BAN_NGHIEM_THU(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export10_BIEN_BAN_NGHIEM_THU_CAI_DAT(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export11_KE_HOACH_TRIEN_KHAI_TAP_HUAN(result.Data, exportPathMap),
                    Export12_BIEN_BAN_XAC_NHAN_HDSD(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export13_BIEN_BAN_BAN_GIAO_MA_NGUON(result.Data, resultThanhPhanThamGia.Data, exportPathMap),
                    Export14_BAO_CAO_HOAN_THANH_THUC_HIEN_HOP_DONG(result.Data, exportPathMap)
                );

                // Thực hiện Zip file
                string zipFileName = Path.GetFileName(exportPathMap) + ".zip";
                string zipFilePath = Path.Combine(Path.GetDirectoryName(exportPathMap), zipFileName);
                System.IO.Compression.ZipFile.CreateFromDirectory(exportPathMap, zipFilePath);
                Directory.Delete(exportPathMap, true);
                System.GC.Collect();

                return Ok(new ApiOkResponse(new
                {
                    Status = true,
                    Data = exportPath + zipFileName,
                    Message = "Xuất dữ liệu thành công"
                }));
            }
            catch (FileNotFoundException ex)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError,
                    "Thiếu tệp mẫu hồ sơ kỹ thuật " + Path.GetFileName(ex.FileName) + ". Vui lòng liên hệ quản trị viên."));
            }
            catch (DirectoryNotFoundException)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError,
                    "Không tìm thấy thư mục mẫu hoặc thư mục xuất hồ sơ kỹ thuật."));
            }
            catch (Exception ex)
            {
                //SysLog
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        Task Export1_KHTK(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "1_KHTK.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\1_KHTK.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        ///DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = { "TenDuAn", "NgayBatDau", "NgayBanGiao", "PhanCongNhanSuThucHien" };
                        object[] fieldValues = { data.TenDuAn, data.NgayBatDau?.ToString("dd/MM/yyyy"), data.NgayBanGiao?.ToString("dd/MM/yyyy"), data.PhanCongNhanSuThucHien };
                        #endregion

                        ///XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;
                        ///XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)

                        //THÊM DỮ LIỆU THEO FIELDNAMES
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;

                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 1: " + ex.Message);
                }
            });
        }

        Task Export2_BIEN_BAN_KIEM_TRA_DIEU_KIEN_TRIEN_KHAI(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "2_BIEN_BAN_KIEM_TRA_DIEU_KIEN_TRIEN_KHAI.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\2_BIEN_BAN_KIEM_TRA_DIEU_KIEN_TRIEN_KHAI.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn", "HopDongSo", "KyNgay"
                        };
                        object[] fieldValues = {
                            data.TenDuAn, data.HopDongSo, data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia, "2");

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 2: " + ex.Message);
                }
            });
        }

        Task Export3_NANG_LUC_NHA_THAU(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {

                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "3_BIEN _BAN_KIEM_TRA_SU_PHU_HOP_VE_NANG_LUC.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\3_BIEN _BAN_KIEM_TRA_SU_PHU_HOP_VE_NANG_LUC.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn", "HopDongSo", "KyNgay"
                        };

                        object[] fieldValues = {
                            data.TenDuAn, data.HopDongSo, data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia, "3");

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 3: " + ex.Message);
                }
            });
        }

        Task Export4_VATTU_THIETBI_PHANMEM(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "4_BIEN_BAN_KIEM_TRA_VAT_TU_THIET_BI_PHAN_MEM_PHUC_VU_CONG_TAC_TRIEN_KHAI.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\4_BIEN_BAN_KIEM_TRA_VAT_TU_THIET_BI_PHAN_MEM_PHUC_VU_CONG_TAC_TRIEN_KHAI.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn"
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia, "4");

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 4: " + ex.Message);
                }
            });
        }

        Task Export5_BCKT(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        var fileNames = new List<string>
                        {
                            "5.1_BCKT_BAO_MAT.docx", "5.2_BCKT_HIEU_NANG.docx", "5.3_BCKT_CHUC_NANG.docx"
                        };
                        foreach (var item in fileNames)
                        {
                            // Lấy file mẫu và chuẩn bị builder
                            string exportFullPath = Path.Combine(pathExport, item);
                            string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\" + item);
                            System.IO.File.Copy(templateFullPath, exportFullPath, true);
                            Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                            Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                            #region MAP THÔNG TIN 
                            // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                            string[] fieldNames = {
                                "TenPhanMem",
                                "PhienBan",
                                "HopDongSo",
                                "KyNgay",
                                "TenDuAn"
                            };

                            object[] fieldValues = {
                                data.TenPhanMem,
                                data.PhienBan,
                                data.HopDongSo,
                                data.KyNgay?.ToString("dd/MM/yyyy"),
                                data.TenDuAn
                            };
                            #endregion

                            // XÓA KHOẢNG TRẮNG
                            doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                            // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                            doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                            doc.MailMerge.Execute(fieldNames, fieldValues);

                            // Lưu file
                            doc.Save(exportFullPath);
                        }
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 5: " + ex.Message);
                }
            });
        }

        Task Export6_CV_DE_NGHI_TRIEN_KHAI_KIEM_THU(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "6_CV_ĐE_NGHỊ_TRIEN_KHAI_KIEM_THU.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\" + "6_CV_ĐE_NGHỊ_TRIEN_KHAI_KIEM_THU.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                                "TenPhanMem",
                                "TenDuAn",
                                "HopDongSo",
                                "KyNgay",
                            };

                        object[] fieldValues = {
                                data.TenPhanMem,
                                data.TenDuAn,
                                data.HopDongSo,
                                data.KyNgay?.ToString("dd/MM/yyyy")
                            };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 6: " + ex.Message);
                }
            });
        }

        Task Export7_BB_KIEM_PHAN_MEM(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "7_BB_KT_VAT TU_THIET_BI_PHAN_MEM_TRUOC_KHI_LAP_DAT_CAI_DAT.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\7_BB_KT_VAT TU_THIET_BI_PHAN_MEM_TRUOC_KHI_LAP_DAT_CAI_DAT.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn", "HopDongSo", "KyNgay"
                        };

                        object[] fieldValues = {
                            data.TenDuAn, data.HopDongSo, data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia, "7");

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 7: " + ex.Message);
                }
            });
        }

        Task Export8_1_VAN_HANH_THU_NGHIEM(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "8.1_VAN_HANH_THU_NGHIEM.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\8.1_VAN_HANH_THU_NGHIEM.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn", "TenPhanMem"
                        };

                        object[] fieldValues = {
                            data.TenDuAn, data.TenPhanMem
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 8.1: " + ex.Message);
                }
            });
        }

        Task Export8_2_KICH_BAN_VAN_HANH_THU_NGHIEM(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "8.2_KICH_BAN_VAN_HANH_THU_NGHIEM.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\8.2_KICH_BAN_VAN_HANH_THU_NGHIEM.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn", "HopDongSo", "KyNgay"
                        };

                        object[] fieldValues = {
                           data.TenDuAn, data.HopDongSo, data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 8.2: " + ex.Message);
                }
            });
        }

        Task Export8_3_BAO_CAO_KIEM_THU(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "8.3_BAO_CAO_KET_QUA_VAN_HANH_THU_NGHIEM.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\8.3_BAO_CAO_KET_QUA_VAN_HANH_THU_NGHIEM.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn",
                            "TenPhanMem",
                            "PhienBan",
                            "HopDongSo",
                            "KyNgay"
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                            data.TenPhanMem,
                            data.PhienBan,
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 8.3: " + ex.Message);
                }
            });
        }

        Task Export9_BIEN_BAN_NGHIEM_THU(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "9_BIEN_BAN_NGHIEM_THU_KIEM_THU.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\9_BIEN_BAN_NGHIEM_THU_KIEM_THU.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn",
                            "TenPhanMem",
                            "HopDongSo",
                            "KyNgay",
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                            data.TenPhanMem,
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 9: " + ex.Message);
                }
            });
        }

        Task Export10_BIEN_BAN_NGHIEM_THU_CAI_DAT(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "10_BIEN_BAN_NGHIEM_THU_CAI_DAT.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\10_BIEN_BAN_NGHIEM_THU_CAI_DAT.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn",
                            "HopDongSo",
                            "KyNgay",
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 10: " + ex.Message);
                }
            });
        }

        Task Export11_KE_HOACH_TRIEN_KHAI_TAP_HUAN(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "11_CV_DE_XUAT_KE_HOACH_TRIEN_KHAI_TAP_HUAN.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\11_CV_DE_XUAT_KE_HOACH_TRIEN_KHAI_TAP_HUAN.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "HopDongSo",
                            "KyNgay",
                            "TenDuAn",
                            "TenPhanMem"
                        };

                        object[] fieldValues = {
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy"),
                            data.TenDuAn,
                            data.TenPhanMem
                        }
                    ;
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 11: " + ex.Message);
                }
            });
        }

        Task Export12_BIEN_BAN_XAC_NHAN_HDSD(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "12_BIEN_BAN_XAC_NHAN_HDSD.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\12_BIEN_BAN_XAC_NHAN_HDSD.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn",
                            "HopDongSo",
                            "KyNgay",
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 12: " + ex.Message);
                }
            });
        }

        Task Export13_BIEN_BAN_BAN_GIAO_MA_NGUON(MODELQuanLyDuAn data, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "13_BIEN_BAN_BAN_GIAO_MA_NGUON_TAI_LIEU_DU_AN.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\13_BIEN_BAN_BAN_GIAO_MA_NGUON_TAI_LIEU_DU_AN.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn",
                            "HopDongSo",
                            "KyNgay",
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Thêm thành phần tham gia và ký tên
                        ThemThanhPhanThamGiaVaKyTen(doc, thanhPhanThamGia);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 13: " + ex.Message);
                }
            });
        }

        Task Export14_BAO_CAO_HOAN_THANH_THUC_HIEN_HOP_DONG(MODELQuanLyDuAn data, string pathExport)
        {
            return Task.Run(() =>
            {
                try
                {
                    if (data == null)
                    {
                        throw new Exception("Dự án không được để trống");
                    }
                    else
                    {
                        // Lấy file mẫu và chuẩn bị builder
                        string exportFullPath = Path.Combine(pathExport, "14_BAO_CAO_HOAN_THANH_THUC_HIEN_HOP_DONG.docx");
                        string templateFullPath = Path.Combine(_webHostEnvironment.ContentRootPath, @"Template\HoSoKyThuat\TEMP\14_BAO_CAO_HOAN_THANH_THUC_HIEN_HOP_DONG.docx");
                        System.IO.File.Copy(templateFullPath, exportFullPath, true);
                        Aspose.Words.Document doc = new Aspose.Words.Document(exportFullPath);
                        Aspose.Words.DocumentBuilder builder = new Aspose.Words.DocumentBuilder(doc);

                        #region MAP THÔNG TIN 
                        // DÙNG TÊN THUỘC TÍNH TƯƠNG ỨNG VỚI TÊN FIELD TRONG FILE MẪU
                        string[] fieldNames = {
                            "TenDuAn",
                            "HopDongSo",
                            "KyNgay",
                        };

                        object[] fieldValues = {
                            data.TenDuAn,
                            data.HopDongSo,
                            data.KyNgay?.ToString("dd/MM/yyyy")
                        };
                        #endregion

                        // XÓA KHOẢNG TRẮNG
                        doc.MailMerge.CleanupOptions = Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveEmptyParagraphs;

                        // XÓA KHOẢNG TRẮNG | XÓA REGION RỖNG (THIẾT LẬP TRƯỚC KHI CHẠY LỆNH THỰC THI CUỐI CÙNG)
                        doc.MailMerge.CleanupOptions |= Aspose.Words.MailMerging.MailMergeCleanupOptions.RemoveUnusedRegions;
                        doc.MailMerge.Execute(fieldNames, fieldValues);

                        // Lưu file
                        doc.Save(exportFullPath);
                    }
                }
                catch (Exception ex)
                {
                    throw new Exception("Error Export 14: " + ex.Message);
                }
            });
        }

        #region Helpers Function
        void RemoveNextEmptyParagraph(DocumentBuilder builder)
        {
            Paragraph currentParagraph = builder.CurrentParagraph;
            if (currentParagraph != null && string.IsNullOrWhiteSpace(currentParagraph.GetText().Trim()))
            {
                currentParagraph.Remove();
            }
        }

        private void ThemThanhPhanThamGiaVaKyTen(Document doc, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia, string File = "")
        {
            //1           Đại diện Chủ đầu tư
            //2           Đại diện đơn vị Tư vấn Quản lý dự án
            //3           Đại diện đơn vị Tư vấn Giám sát công tác triển khai
            //4           Nhà thầu triển khai
            switch (File)
            {
                // 3, 4
                case "2":
                case "3":
                case "4":
                case "7":
                    {
                        // Chuẩn bị dữ liệu
                        var builder = new DocumentBuilder(doc);
                        var data = thanhPhanThamGia.Where(x => x.DaiDienDonViId == 3 || x.DaiDienDonViId == 4).ToList();

                        // Thành phần tham gia
                        InsertThanhPhanThamGia(builder, data);

                        // Ký tên
                        InsertKyTen(doc, data);
                        break;
                    }
                // Hiển thị hết
                default:
                    {
                        // Chuẩn bị dữ liệu
                        var builder = new DocumentBuilder(doc);
                        // Thành phần tham gia
                        InsertThanhPhanThamGia(builder, thanhPhanThamGia);

                        // Ký tên
                        InsertKyTen(doc, thanhPhanThamGia);
                        break;
                    }
            }
        }

        private void InsertThanhPhanThamGia(DocumentBuilder builder, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia)
        {
            builder.MoveToMergeField("ThanhPhanThamGia", true, true);
            int index = 1;
            foreach (var item in thanhPhanThamGia)
            {
                builder.Font.Bold = true;
                builder.Writeln($"{index++}. {item.DaiDienDonViText}: {item.TenDonVi}");
                builder.Font.Bold = false;
                builder.Writeln($"- {item.CachGoiText}: {item.HoVaTen}\tChức vụ: {item.ChucVu}");
            }
            RemoveNextEmptyParagraph(builder);
        }

        private void InsertKyTen(Document doc, List<MODELQuanlyDuAn_ThanhPhanThamGia> thanhPhanThamGia)
        {
            var builder = new DocumentBuilder(doc);
            builder.MoveToMergeField("KyTen", true, true);
            // Ký tên
            int columns = 2;
            double pageWidth = doc.FirstSection.PageSetup.PageWidth;
            double leftMargin = doc.FirstSection.PageSetup.LeftMargin;
            double rightMargin = doc.FirstSection.PageSetup.RightMargin;

            // Chiều rộng usable của trang
            double usableWidth = pageWidth - leftMargin - rightMargin;
            double tableWidth = usableWidth * 1.14;
            double cellWidth = tableWidth / 2;

            Table table = builder.StartTable();
            var countThanhPhanThamGia = thanhPhanThamGia.Count;
            for (int i = 0; i < countThanhPhanThamGia; i++)
            {
                builder.InsertCell();
                builder.CellFormat.Width = cellWidth;
                builder.ParagraphFormat.Alignment = ParagraphAlignment.Center;

                builder.Font.Bold = true;
                builder.Font.Size = 14;

                builder.Write($"{thanhPhanThamGia[i].DaiDienDonViText.ToUpper()}\n{thanhPhanThamGia[i].ChucVu.ToUpper()}\n\n\n\n");

                builder.InsertParagraph();
                builder.InsertParagraph();

                builder.Writeln(thanhPhanThamGia[i].HoVaTen);

                if (i % columns == columns - 1)
                    builder.EndRow();
                else if (i == countThanhPhanThamGia - 1)
                {
                    builder.InsertCell();
                    builder.EndRow();
                }
            }
            builder.EndTable();

            table.LeftIndent = -28.35;
            table.PreferredWidth = PreferredWidth.FromPoints(tableWidth);
            table.SetBorders(LineStyle.None, 0.5, Color.White);
        }
        #endregion
    }
}

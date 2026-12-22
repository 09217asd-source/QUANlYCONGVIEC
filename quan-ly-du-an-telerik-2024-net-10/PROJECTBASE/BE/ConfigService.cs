using AutoDependencyRegistration;
using AutoMapper;
using BE.Helper;
using DATABASECONNECT.Infrastructure;
using ENCRYPT;
using ENTITIES.DBContent;
using FluentValidation.AspNetCore;
using Microsoft.EntityFrameworkCore;
using log4net;
using log4net.Appender;
using log4net.Repository.Hierarchy;
using MODELS.HETHONG.TAIKHOAN.Requests;
using REPONSITORY.THONGKE.BAOCAOCONGVIECCANHAN;
using REPONSITORY.THONGKE.QUANLYCONGVIEC;
using REPONSITORY.THONGKE.THONGKEGIOCONG;
using REPONSITORY.THONGKE.THONGKESOGIOCONGTHEODUAN;
using REPONSITORY.THONGKE.THONGKECONGVIECOT;
using System.Reflection;

namespace BE
{
    public static class ConfigService
    {
        public static void Config(this IServiceCollection services, IConfiguration configuration)
        {
            #region THONGKE
            services.AddTransient<ITHONGKESOGIOCONGService,THONGKESOGIOCONGService>();
            services.AddTransient<ITHONGKECONGVIECService, THONGKECONGVIECService>();
            services.AddTransient<ITHONGKECONGVIECCANHANService, THONGKECONGVIECCANHANService>();
            services.AddTransient<ITHONGKESOGIOCONGTHEODUANService, THONGKESOGIOCONGTHEODUANService>();
            services.AddTransient<IThongKeCongViecOTService, ThongKeCongViecOTService>();
            #endregion

            //SYSTEM
            MODELS.COMMON.SysRuntime.Load(configuration);
            services.AddSingleton(configuration);
            services.AddHttpContextAccessor();
            services.AddSingleton<IHttpContextAccessor, HttpContextAccessor>();
            //KẾT NỐI CSDL
            // 06/12/2026: bỏ license cũ (ENCRYPT.License / License:Lic) — bản quyền kiểm qua Google Apps Script (BanQuyenService).
            // 06/12/2026 (Phương án B): bỏ Libs/DATABASECONNECT.dll; ENCRYPT.dll + License:Key chỉ còn để đọc chuỗi kết nối dạng cũ. Giải mã chuỗi kết nối bằng
            // CORE/REPONSITORY/KETNOIDB/MaHoaKetNoi.cs (chuỗi «sb1:…» AES-GCM, khoá = biến môi trường SB_DB_KEY hoặc khoá nhúng sẵn; hoặc chuỗi thường).
            services.AddSingleton<IEncryptDecrypt>(new EncryptDecrypt(null, configuration["License:Key"]));   // thứ tự: chuỗi thường → «sb1:» → dạng cũ ENCRYPT.dll (License:Key)
            //MAPPER
            var allREPONSITORY = Assembly.GetEntryAssembly()
            .GetReferencedAssemblies()
            .Select(Assembly.Load)
            .Where(x => x.FullName.Contains("REPONSITORY"));
            var mappigConfig = new MapperConfiguration(mc =>
            {
                mc.AddMaps(allREPONSITORY);
                mc.CreateMap<DateOnly?, DateTime?>().ConvertUsing(new DateTimeTypeConverter());
                mc.CreateMap<DateTime?, DateOnly?>().ConvertUsing(new DateOnlyTypeConverter());
            });
            IMapper mapper = mappigConfig.CreateMapper();
            services.AddSingleton(mapper);
            //FLUENT
            services.AddMvc(config => { config.Filters.Add<SercurityFilter>(); config.Filters.Add<GioCongTuDongFilter>(); /* phase 19: tự ghi giờ công khi nhập liệu */ })
                .AddFluentValidation(config =>
                {
                    config.ImplicitlyValidateChildProperties = true;
                    config.DisableDataAnnotationsValidation = true;
                    config.RegisterValidatorsFromAssemblyContaining<LoginRequestValidator>();
                })
                .AddJsonOptions(options =>
                {
                    options.JsonSerializerOptions.PropertyNamingPolicy = null;
                    // Chữ Việt giữ nguyên, không đổi sang \\uXXXX: dữ liệu nhỏ hơn
                    options.JsonSerializerOptions.Encoder = System.Text.Encodings.Web.JavaScriptEncoder.Create(System.Text.Unicode.UnicodeRanges.All);
                });

            var sp = services.BuildServiceProvider();
            //SQL SERVER
            #region Publish
            //services.AddDbContext<QUANLYDUAN_2024Context>(DATABASECONNECT.Utils.ConfigService.GetDBContextOption(sp.GetService<IEncryptDecrypt>(), configuration));
            //services.AddTransient<IUnitOfWork, UnitOfWork<QUANLYDUAN_2024Context>>();
            #endregion
            #region DEV
            // Đa đơn vị: gắn DonViSessionInterceptor để CSDL lọc dữ liệu theo đơn vị của người gọi
            // Giải mã một lần lúc khởi động — sai khoá / chuỗi dạng cũ thì BE dừng ngay với lời báo rõ (không đợi lệnh đầu tiên)
            // 06/12/2026 — DỰ PHÒNG: thiếu / để trống ConnectionStrings:DatabaseContext → tự dùng DatabaseContext1 (rồi 2, 3…) làm mặc định
            var (tenMacDinh, giaTriMacDinh) = ENCRYPT.KetNoiDong.ChonMacDinh(configuration.GetSection("ConnectionStrings").GetChildren().Select(c => (c.Key, c.Value)));
            if (giaTriMacDinh == null) throw new InvalidOperationException("appsettings.json thiếu chuỗi kết nối: cần ConnectionStrings:DatabaseContext (hoặc DatabaseContext1, DatabaseContext2…).");
            var chuoiKetNoi = sp.GetRequiredService<IEncryptDecrypt>().DecryptText(giaTriMacDinh);
            if (tenMacDinh != "DatabaseContext") ENCRYPT.KetNoiDong.MacDinhKhiThieu = chuoiKetNoi;   // ~59 chỗ enc.DecryptText(GetConnectionString("DatabaseContext")) nhận null → trả chuỗi này
            Console.WriteLine("Chuỗi kết nối mặc định: ConnectionStrings:" + tenMacDinh);
            // 06/12/2026 — CHUỖI KẾT NỐI RIÊNG THEO TÊN MIỀN từ Google Apps Script bản quyền (cột KetNoi «sb1:…» trên Sheet, ENCRYPT.KetNoiDong):
            // tên miền có chuỗi riêng → DbContext + mọi chỗ enc.DecryptText(chuỗi appsettings) dùng chuỗi đó; không có → appsettings.
            ENCRYPT.KetNoiDong.ChuoiGoc = giaTriMacDinh.Trim();
            var truyCapHttp = new HttpContextAccessor();   // AsyncLocal dùng chung — cùng HttpContext với accessor đã đăng ký
            ENCRYPT.KetNoiDong.LayBound = () => REPONSITORY.HETHONG.BanQuyenService.BoundDangPhucVu(truyCapHttp.HttpContext?.Request.Headers["X-SB-Host"].ToString());
            var daHoiGoogle = new System.Collections.Concurrent.ConcurrentDictionary<string, bool>(StringComparer.OrdinalIgnoreCase);
            Action<IServiceProvider, Microsoft.EntityFrameworkCore.DbContextOptionsBuilder> tuyChonDb = (spDb, o) =>
            {
                string? rieng = null;
                try
                {
                    var hdr = truyCapHttp.HttpContext?.Request.Headers["X-SB-Host"].ToString();
                    var bound = REPONSITORY.HETHONG.BanQuyenService.BoundDangPhucVu(hdr);
                    // tên miền mới thấy lần đầu từ khi BE khởi động: hỏi Google ngay (một lần) để lệnh đầu tiên đã đúng CSDL; sau đó Google được hỏi lại qua SercurityFilter / FE
                    if (!string.IsNullOrEmpty(hdr) && bound != null && daHoiGoogle.TryAdd(bound, true))
                        spDb.GetService<REPONSITORY.HETHONG.IBanQuyenService>()?.DanhGia(hdr);
                    rieng = ENCRYPT.KetNoiDong.Lay(bound);
                }
                catch { }
                o.UseSqlServer(rieng ?? chuoiKetNoi, s => s.CommandTimeout(300));
            };
            services.AddSingleton<DonViSessionInterceptor>();
            services.AddSingleton<TepDaXoaInterceptor>();   // 06/12/2026: nhật ký tệp đính kèm bị xoá (HT_TEP_DAXOA) → phục hồi ở Hồ sơ chung › Thùng rác
            services.AddDbContext<QUANLYDUAN_2024Context>((spDb, o) => { tuyChonDb(spDb, o); o.AddInterceptors(spDb.GetRequiredService<DonViSessionInterceptor>(), spDb.GetRequiredService<TepDaXoaInterceptor>()); });
            services.AddTransient<IUnitOfWork, UnitOfWork<QUANLYDUAN_2024Context>>();
            #endregion


            //LOG4NET
            Hierarchy hierarchy = LogManager.GetRepository() as Hierarchy;
            if (hierarchy != null && hierarchy.Configured)
            {
                foreach (IAppender appender in hierarchy.GetAppenders())
                {
                    if (appender is AdoNetAppender)
                    {
                        var adoNetAppender = (AdoNetAppender)appender;
                        adoNetAppender.ConnectionString = chuoiKetNoi;   // thay DATABASECONNECT.Utils.ConfigService.UpdateLogAppender
                        adoNetAppender.ActivateOptions();
                    }
                }
            }
            //ALL SERVICE
            services.AutoRegisterDependencies();
            //RUN JOB
            //services.AddHostedService<SchedulerService>();
            // 10/12/2026: SB_TAT_JOB=1 (biến môi trường) → KHÔNG chạy job nền — dùng cho BE thử nối CSDL thật (tránh job tự tính lương / gửi nhắc ghi vào PROD). Mặc định vẫn chạy.
            if (Environment.GetEnvironmentVariable("SB_TAT_JOB") != "1") {
            services.AddHostedService<REPONSITORY.HETHONG.PayrollSchedulerService>();
            services.AddHostedService<REPONSITORY.DUAN.CongViecLapLaiScheduler>();
            services.AddHostedService<REPONSITORY.DUAN.BanTinViecScheduler>();
            services.AddHostedService<REPONSITORY.HETHONG.NhacChamCongScheduler>();   // 14/12/2026 Workforce Đợt B: nhắc chấm công tại công ty mỗi 5 phút (sp_CC_CongTy_NhacTuDong; tắt "NhacChamCong:Bat": false)
            services.AddHostedService<REPONSITORY.HETHONG.MayChamCongScheduler>();   // 15/12/2026: lấy lượt máy chấm công từ CSDL BioTime mỗi 3 giây + ghi lại lượt chờ + chuông máy im lặng (tắt "MayChamCong:Bat": "false")
            services.AddHostedService<BE.Helper.SanLuongLienThongScheduler>();   // 16/12/2026: đồng bộ sản lượng từ hệ thống số hoá khác (sp_CL_SLLT_*; mặc định không kết nối nào bật; tắt trên một máy: "LienThongSanLuong:Bat": false)
            services.AddHostedService<REPONSITORY.DUAN.ChuaChiScheduler>();   // 04/12/2026: tổng hợp chưa chi cho người được CEO uỷ quyền (chuông + email ngày; sp_TC_ChuaChi_GuiNhac)   // 01/12/2026: bản tin việc 8h sáng (sp_QCV_BanTin8h)   // 01/12/2026: sinh công việc lặp lại đến hạn mỗi giờ
            services.AddHostedService<REPONSITORY.DUAN.VanHanhBaoCaoScheduler>();   // 05/12/2026: báo cáo lời lãi vận hành định kỳ (tháng / tuần) — chuông + email (sp_TC_VanHanh_BaoCao_Gui)
            services.AddHostedService<REPONSITORY.HETHONG.SaoLuuScheduler>();   // 14/12/2026 Đợt 0: sao lưu CSDL tự động (sp_HT_SaoLuu: đầy đủ hằng ngày + log 15 phút) + chép tệp đính kèm sang "SaoLuu:ThuMucTep"; tắt "SaoLuu:Bat": false
            services.AddHostedService<REPONSITORY.HETHONG.ZaloScheduler>();   // 06/12/2026: Zalo OA — xử lý webhook, gửi thông báo qua Zalo, làm mới token mỗi giờ (tắt: "Zalo:Bat": false)
            services.AddSingleton<BE.Helper.TelegramKetNoi>();   // 13/12/2026: thông báo cá nhân → Telegram 1-1 (phiên WTelegram dùng chung, đăng nhập từng bước)
            services.AddHostedService<BE.Helper.TelegramMessageQueueService>();   // 13/12/2026: hàng đợi gửi Telegram (tắt trên một máy: "Telegram:Bat": false)
            }
        }
    }

    public class DateTimeTypeConverter : ITypeConverter<DateOnly?, DateTime?>
    {
        public DateTime? Convert(DateOnly? source, DateTime? destination, ResolutionContext context)
        {
            return source.HasValue ? source.Value.ToDateTime(TimeOnly.Parse("00:00:00")) : null;
        }
    }

    public class DateOnlyTypeConverter : ITypeConverter<DateTime?, DateOnly?>
    {
        public DateOnly? Convert(DateTime? source, DateOnly? destination, ResolutionContext context)
        {
            return source.HasValue ? DateOnly.FromDateTime(source.Value) : null;
        }
    }
}
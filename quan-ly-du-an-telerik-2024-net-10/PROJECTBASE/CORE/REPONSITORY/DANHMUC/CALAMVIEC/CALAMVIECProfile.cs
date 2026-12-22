using AutoMapper;
using ENTITIES.DBContent;
using MODELS.BASE;
using MODELS.DANHMUC.CALAMVIEC.Dtos;
using MODELS.DANHMUC.CALAMVIEC.Request;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.CALAMVIEC
{
    public class CALAMVIECProfile : Profile
    {
        public CALAMVIECProfile()
        {
            // Request -> Entity
            CreateMap<PostCaLamViecRequest, DM_CALAMVIEC>()
                .ForMember(dest => dest.TenCa, opt => opt.MapFrom(src => src.TenCa))
                .ForMember(dest => dest.GhiChu, opt => opt.MapFrom(src => src.Mota))
                .ForMember(dest => dest.ThoiGianBatDau,
                    opt => opt.MapFrom(src => src.ThoiGianBatDau.HasValue ? TimeOnly.FromTimeSpan(src.ThoiGianBatDau.Value) : (TimeOnly?)null))
                .ForMember(dest => dest.ThoiGianKetThuc,
                    opt => opt.MapFrom(src => src.ThoiGianKetThuc.HasValue ? TimeOnly.FromTimeSpan(src.ThoiGianKetThuc.Value) : (TimeOnly?)null));
            // Entity -> Request
            CreateMap<DM_CALAMVIEC, PostCaLamViecRequest>()
                .ForMember(dest => dest.TenCa, opt => opt.MapFrom(src => src.TenCa))
                .ForMember(dest => dest.Mota, opt => opt.MapFrom(src => src.GhiChu))
                .ForMember(dest => dest.ThoiGianBatDau,
                    opt => opt.MapFrom(src => src.ThoiGianBatDau.HasValue ? (TimeSpan?)src.ThoiGianBatDau.Value.ToTimeSpan() : null))
                .ForMember(dest => dest.ThoiGianKetThuc,
                    opt => opt.MapFrom(src => src.ThoiGianKetThuc.HasValue ? (TimeSpan?)src.ThoiGianKetThuc.Value.ToTimeSpan() : null));
            // Entity -> DTO
            CreateMap<DM_CALAMVIEC, MODELCaLamViec>()
                .ForMember(dest => dest.Ma, opt => opt.Ignore())
                .ForMember(dest => dest.TenCa, opt => opt.MapFrom(src => src.TenCa))
                .ForMember(dest => dest.GhiChu, opt => opt.MapFrom(src => src.GhiChu))
                .ForMember(dest => dest.ThoiGianBatDau,
                    opt => opt.MapFrom(src => src.ThoiGianBatDau.HasValue ? (TimeSpan?)src.ThoiGianBatDau.Value.ToTimeSpan() : null))
                .ForMember(dest => dest.ThoiGianKetThuc,
                    opt => opt.MapFrom(src => src.ThoiGianKetThuc.HasValue ? (TimeSpan?)src.ThoiGianKetThuc.Value.ToTimeSpan() : null));
            // DTO -> Request
            CreateMap<MODELCaLamViec, PostCaLamViecRequest>()
                .ForMember(dest => dest.TenCa, opt => opt.MapFrom(src => src.TenCa))
                .ForMember(dest => dest.Mota, opt => opt.MapFrom(src => src.GhiChu))
                .ForMember(dest => dest.ThoiGianBatDau, opt => opt.MapFrom(src => src.ThoiGianBatDau))
                .ForMember(dest => dest.ThoiGianKetThuc, opt => opt.MapFrom(src => src.ThoiGianKetThuc));



        }
    }
}

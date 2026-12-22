using AutoMapper;
using ENTITIES.DBContent;
using MODELS.DANHMUC.PHANLOAITHUCHI.Dtos;
using MODELS.DANHMUC.PHANLOAITHUCHI.Requests;

namespace REPONSITORY.DANHMUC.PHANLOAITHUCHI
{
    public class PHANLOAITHUCHIProfile: Profile
    {
        public PHANLOAITHUCHIProfile() {
            CreateMap<DM_PHANLOAITHUCHI, MODELPHANLOAITHUCHI>();
            CreateMap<MODELPHANLOAITHUCHI, DM_PHANLOAITHUCHI>();
            CreateMap<DM_PHANLOAITHUCHI, PostPHANLOAITHUCHIRequest>();
            CreateMap<PostPHANLOAITHUCHIRequest, DM_PHANLOAITHUCHI>();
        }
    }
}

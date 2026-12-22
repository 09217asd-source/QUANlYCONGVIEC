using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using MODELS;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.QUOCTICH
{
    [RegisterClassAsTransient]
    public class QUOCTICHService: IQUOCTICHService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public QUOCTICHService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }
        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUOCTICH>()
                .GetAll(x => x.IsActived && !x.IsDeleted)
                .OrderBy(x => x.IntOrder)
                .ThenBy(x => x.TenNuoc_TiengViet.Trim())
                .ToList();

            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.TenNuoc_TiengViet,
                Value = x.Id.ToString(),
            }).ToList();

            return response;
        }
    }
}

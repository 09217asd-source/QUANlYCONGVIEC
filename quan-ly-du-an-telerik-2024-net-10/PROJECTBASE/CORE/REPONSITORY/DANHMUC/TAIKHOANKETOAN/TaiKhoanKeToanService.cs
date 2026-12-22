using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Dtos;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.DANHMUC.TAIKHOANKETOAN
{
    [RegisterClassAsTransient]
    public class TaiKhoanKeToanService : ITaiKhoanKeToanService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;

        public TaiKhoanKeToanService(
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_DM_TAIKHOANKETOAN_GetAllCombobox", new { })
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
    }
}

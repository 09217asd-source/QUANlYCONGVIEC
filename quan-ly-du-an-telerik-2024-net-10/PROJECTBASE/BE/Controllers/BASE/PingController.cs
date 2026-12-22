using BE.Helper;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.BASE
{
    [Route("api/[controller]")]
    [ApiController]
    [Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
    public class PingController : ControllerBase
    {
        [HttpPost]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Post()
        {
            return Ok(new ApiOkResponse("OK"));
        }
    }
}

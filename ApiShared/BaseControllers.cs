#nullable enable
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace version3.Controllers.Base
{
    [ApiController]
    public abstract class MainBaseController : ControllerBase
    {
        protected int CurrentUserId =>
            int.TryParse(User.FindFirstValue("MaNguoiDung"), out var id) ? id : 0;

        protected string CurrentUserEmail =>
            User.FindFirstValue(ClaimTypes.Name) ?? string.Empty;

        protected string CurrentUserRole =>
            User.FindFirstValue("Role") ?? string.Empty;
    }

    [Authorize(Roles = "Admin")]
    [Route("api/admin/[controller]")]
    public abstract class AdminBaseController : MainBaseController { }

    [Authorize(Roles = "NhanVien")]
    [Route("api/nhanvien/[controller]")]
    public abstract class NhanVienBaseController : MainBaseController { }

    [Authorize(Roles = "NguoiDung")]
    [Route("api/nguoidung/[controller]")]
    public abstract class NguoiDungBaseController : MainBaseController { }
}

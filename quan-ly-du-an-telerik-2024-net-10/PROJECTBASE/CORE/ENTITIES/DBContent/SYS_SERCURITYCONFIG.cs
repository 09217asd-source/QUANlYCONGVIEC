using System;
using System.Collections.Generic;

namespace ENTITIES.DBContent;

public partial class SYS_SERCURITYCONFIG
{
    public int Id { get; set; }

    public int Password_MinLength { get; set; }

    public bool Password_HasUpperChar { get; set; }

    public bool Password_HasSpecialChar { get; set; }

    public bool Password_HasNumberChar { get; set; }

    /// <summary>
    /// Thời gian cần đổi mật khẩu (theo ngày)
    /// </summary>
    public int Password_TimeChange { get; set; }

    /// <summary>
    /// Số lần đăng nhập ko thành công
    /// </summary>
    public int Login_TimeFail { get; set; }

    /// <summary>
    /// Thời gian chờ phiên làm việc (theo phút)
    /// </summary>
    public int TimeOutSession { get; set; }

    /// <summary>
    /// Thời gian sao lưu cơ sở dữ liệu (theo ngày)
    /// </summary>
    public int BackupTime { get; set; }

    public string? BackupPath { get; set; }

    /// <summary>
    /// Thời gian lưu nhật ký (theo ngày)
    /// </summary>
    public int LogTime { get; set; }
}

#nullable enable
using System.Data;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using BLL;
using DAL;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.Data.SqlClient;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using model;
using QuanLyDuLichAPI.DAL;
using Swashbuckle.AspNetCore.SwaggerGen;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddCors(options =>
    options.AddPolicy("AllowAll", b => b.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader()));

builder.Services.AddHttpContextAccessor();
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();

var secretKey = builder.Configuration["Jwt:Key"]
    ?? "MotChuoiBaoMatCucKyDaiVaPhucTapChoQuanLyDuLich2026!!";
var secretKeyBytes = Encoding.UTF8.GetBytes(secretKey);

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.RequireHttpsMetadata = false;
        options.SaveToken = true;
        options.Events = new JwtBearerEvents
        {
            OnTokenValidated = async context =>
            {
                var token = context.Request.Headers.Authorization.ToString()["Bearer ".Length..].Trim();
                if (RevokedSessions.Contains(token) ||
                    !int.TryParse(context.Principal?.FindFirst("MaNguoiDung")?.Value, out var id))
                {
                    context.Fail("Phiên không hợp lệ.");
                    return;
                }
                var users = context.HttpContext.RequestServices.GetRequiredService<INguoiDungBLL>();
                var user = await users.GetByIdAsync(id);
                var expectedRole = user?.MaVaiTro switch
                {
                    1 => "Admin", 2 => "NhanVien", 3 => "NguoiDung", _ => null
                };
                if (user?.TrangThai != true || expectedRole == null ||
                    context.Principal?.IsInRole(expectedRole) != true)
                    context.Fail("Tài khoản hoặc vai trò không còn hiệu lực.");
            }
        };
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = false,
            ValidateAudience = false,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(secretKeyBytes),
            RoleClaimType = ClaimTypes.Role,
            NameClaimType = ClaimTypes.Name,
            ClockSkew = TimeSpan.FromMinutes(1)
        };
    });

builder.Services.AddAuthorization();

var (segment, role, title) = builder.Environment.ApplicationName switch
{
    "APIAdmin" => ("admin", "Admin", "Quản trị viên"),
    "APINhanVien" => ("nhanvien", "NhanVien", "Nhân viên"),
    "APIKhachHang" => ("nguoidung", "NguoiDung", "Khách hàng"),
    _ => throw new InvalidOperationException("Tên API chưa được cấu hình")
};
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new OpenApiInfo { Title = "Du lịch · " + title, Version = "v1" });
    c.CustomSchemaIds(type => type.FullName!.Replace('+', '.'));
});
// 1. CẤU HÌNH CHUỖI KẾT NỐI SQL SERVER
string connectionString = builder.Configuration.GetConnectionString("DefaultConnection")
    ?? throw new InvalidOperationException("Thiếu ConnectionStrings:DefaultConnection");
builder.Services.AddTransient<IDbConnection>(sp => new SqlConnection(connectionString));

// 2. ĐĂNG KÝ TẦNG DAL
builder.Services.AddScoped<IVaiTroDAL, VaiTroDAL>();
builder.Services.AddScoped<INguoiDungDAL, NguoiDungDAL>();
builder.Services.AddScoped<IDiaDiemDAL, DiaDiemDAL>();
builder.Services.AddScoped<ITourDAL, TourDAL>();
builder.Services.AddScoped<ILichTrinhDAL, LichTrinhDAL>();
builder.Services.AddScoped<ILichKhoiHanhDAL, LichKhoiHanhDAL>();
builder.Services.AddScoped<IPhieuDatTourDAL, PhieuDatTourDAL>();
builder.Services.AddScoped<IHoaDonDAL, HoaDonDAL>();
builder.Services.AddScoped<IDanhGiaDAL, DanhGiaDAL>();

// 3. ĐĂNG KÝ TẦNG BLL
builder.Services.AddScoped<IVaiTroBLL, VaiTroBLL>();
builder.Services.AddScoped<INguoiDungBLL, NguoiDungBLL>();
builder.Services.AddScoped<IDiaDiemBLL, DiaDiemBLL>();
builder.Services.AddScoped<ITourBLL, TourBLL>();
builder.Services.AddScoped<ILichTrinhBLL, LichTrinhBLL>();
builder.Services.AddScoped<ILichKhoiHanhBLL, LichKhoiHanhBLL>();
builder.Services.AddScoped<IPhieuDatTourBLL, PhieuDatTourBLL>();
builder.Services.AddScoped<IHoaDonBLL, HoaDonBLL>();
builder.Services.AddScoped<IDanhGiaBLL, DanhGiaBLL>();

var app = builder.Build();

app.UseCors("AllowAll");
app.UseAuthentication();
app.UseAuthorization();

if (app.Environment.IsDevelopment())
{
    app.Use(async (ctx, next) =>
    {
        if (ctx.Request.Path.StartsWithSegments($"/api/{segment}/docs"))
        {
            ctx.Response.Headers.CacheControl = "no-store";
            if (!ctx.User.IsInRole(role))
            {
                ctx.Response.StatusCode = ctx.User.Identity?.IsAuthenticated == true ? 403 : 401;
                return;
            }
        }
        await next();
    });
    app.UseSwagger(options =>
    {
        options.RouteTemplate = $"api/{segment}/docs/{{documentName}}/swagger.json";
        options.PreSerializeFilters.Add((doc, _) =>
        {
            var paths = new OpenApiPaths();
            foreach (var entry in doc.Paths)
                paths.Add(entry.Key.Replace("/api/", "/gateway/"), entry.Value);
            doc.Paths = paths;
        });
    });
}
app.MapControllers();
app.Run();



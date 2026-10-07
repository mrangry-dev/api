using BLL;
using BLL.Interfaces; // Thêm thư viện này để dùng được Interface
using DAL;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// ĐĂNG KÝ CÁC LỚP
builder.Services.AddSingleton<DatabaseHelper>();

// 1. Đăng ký cho Tour
builder.Services.AddScoped<ITourRepository, TourRepository>();
builder.Services.AddScoped<ITourBusiness, TourBusiness>();

// 2. THÊM 2 DÒNG ĐĂNG KÝ CHO BOOKING Ở ĐÂY:
builder.Services.AddScoped<IBookingRepository, BookingRepository>();
builder.Services.AddScoped<IBookingBusiness, BookingBusiness>();
//
builder.Services.AddScoped<IPaymentRepository, PaymentRepository>();
builder.Services.AddScoped<IPaymentBusiness, PaymentBusiness>();
//
builder.Services.AddScoped<ICancellationRepository, CancellationRepository>();
builder.Services.AddScoped<ICancellationBusiness, CancellationBusiness>();
var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseHttpsRedirection();
app.UseAuthorization();
app.MapControllers();
app.Run();
/* =====================================================================
   BTL #19 - QUẢN LÝ DU LỊCH & ĐẶT TOUR  (BẢN GỘP 1 DATABASE DUY NHẤT)
   - Tất cả dữ liệu, View, Stored Procedure đều nằm trong TourBookingDB.
   - Đã bổ sung ĐẦY ĐỦ Ràng buộc khóa ngoại (FOREIGN KEY).
   - Dữ liệu mẫu 100% KHÔNG cắt bớt so với bản gốc.
===================================================================== */

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE master;
GO

/* ---- BƯỚC 0: TẠO DATABASE ---- */
IF DB_ID('TourBookingDB') IS NOT NULL
BEGIN
    ALTER DATABASE TourBookingDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE TourBookingDB;
END
GO
CREATE DATABASE TourBookingDB;
GO
USE TourBookingDB;
GO

/* ===================================================================== */
/* ==================== 1. TẠO BẢNG & KHÓA NGOẠI ======================= */
/* ===================================================================== */

-- 1. IDENTITY
CREATE TABLE users (
    id            INT IDENTITY(1,1) PRIMARY KEY,
    email         NVARCHAR(150) NOT NULL UNIQUE,
    password_hash NVARCHAR(255) NOT NULL,
    full_name     NVARCHAR(150) NOT NULL,
    phone         VARCHAR(20)   NULL,
    role          VARCHAR(20)   NOT NULL CHECK (role IN ('Admin','Staff','Customer')),
    is_active     BIT           NOT NULL DEFAULT 1,
    is_deleted    BIT           NOT NULL DEFAULT 0,
    last_login_at DATETIME2     NULL,
    created_at    DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    updated_at    DATETIME2     NULL
);

CREATE TABLE customers (
    id            INT IDENTITY(1,1) PRIMARY KEY,
    user_id       INT           NULL,
    full_name     NVARCHAR(150) NOT NULL,
    email         NVARCHAR(150) NULL,
    phone         VARCHAR(20)   NULL,
    address       NVARCHAR(255) NULL,
    date_of_birth DATE          NULL,
    gender        VARCHAR(10)   NULL CHECK (gender IN ('Male','Female','Other')),
    id_number     VARCHAR(20)   NULL,
    note          NVARCHAR(500) NULL,
    is_deleted    BIT           NOT NULL DEFAULT 0,
    created_at    DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    updated_at    DATETIME2     NULL,
    CONSTRAINT fk_customers_users FOREIGN KEY (user_id) REFERENCES users(id)
);
CREATE INDEX ix_customers_phone ON customers(phone);
CREATE INDEX ix_customers_email ON customers(email);
CREATE UNIQUE INDEX ux_customers_user ON customers(user_id) WHERE user_id IS NOT NULL;

CREATE TABLE refresh_tokens (
    id         INT IDENTITY(1,1) PRIMARY KEY,
    user_id    INT          NOT NULL,
    token_hash VARCHAR(128) NOT NULL UNIQUE,
    expires_at DATETIME2    NOT NULL,
    revoked_at DATETIME2    NULL,
    created_at DATETIME2    NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT fk_rt_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 2. TOUR
CREATE TABLE tour_categories (
    id          INT IDENTITY(1,1) PRIMARY KEY,
    name        NVARCHAR(100) NOT NULL UNIQUE,
    description NVARCHAR(300) NULL,
    sort_order  INT           NOT NULL DEFAULT 0,
    is_active   BIT           NOT NULL DEFAULT 1
);

CREATE TABLE tours (
    id             INT IDENTITY(1,1) PRIMARY KEY,
    code           VARCHAR(20)   NOT NULL UNIQUE,
    name           NVARCHAR(200) NOT NULL,
    description    NVARCHAR(MAX) NULL,
    category_id    INT           NULL,
    is_template    BIT           NOT NULL DEFAULT 0,
    template_id    INT           NULL,
    region         VARCHAR(10)   NULL CHECK (region IN ('North','Central','South')),
    destination    NVARCHAR(150) NOT NULL,
    departure_from NVARCHAR(150) NULL,
    transport      NVARCHAR(50)  NULL,
    duration_days  INT           NOT NULL CHECK (duration_days > 0),
    price_adult    DECIMAL(18,2) NOT NULL CHECK (price_adult >= 0),
    price_child    DECIMAL(18,2) NOT NULL CHECK (price_child >= 0),
    price_infant   DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (price_infant >= 0),
    includes_text  NVARCHAR(MAX) NULL,
    excludes_text  NVARCHAR(MAX) NULL,
    thumbnail_url  NVARCHAR(500) NULL,
    is_featured    BIT           NOT NULL DEFAULT 0,
    status         VARCHAR(20)   NOT NULL DEFAULT 'Active' CHECK (status IN ('Draft','Active','Inactive')),
    rating_avg     DECIMAL(3,2)  NOT NULL DEFAULT 0,
    rating_count   INT           NOT NULL DEFAULT 0,
    is_deleted     BIT           NOT NULL DEFAULT 0,
    created_by     INT           NULL,
    created_at     DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    updated_at     DATETIME2     NULL,
    CONSTRAINT fk_tours_category FOREIGN KEY (category_id) REFERENCES tour_categories(id),
    CONSTRAINT fk_tours_template FOREIGN KEY (template_id) REFERENCES tours(id),
    CONSTRAINT fk_tours_users FOREIGN KEY (created_by) REFERENCES users(id)
);
CREATE INDEX ix_tours_search   ON tours(status, destination) INCLUDE (price_adult, duration_days, rating_avg);
CREATE INDEX ix_tours_price    ON tours(price_adult);
CREATE INDEX ix_tours_category ON tours(category_id);

CREATE TABLE tour_images (
    id         INT IDENTITY(1,1) PRIMARY KEY,
    tour_id    INT           NOT NULL,
    url        NVARCHAR(500) NOT NULL,
    caption    NVARCHAR(200) NULL,
    sort_order INT           NOT NULL DEFAULT 0,
    is_cover   BIT           NOT NULL DEFAULT 0,
    CONSTRAINT fk_img_tour FOREIGN KEY (tour_id) REFERENCES tours(id) ON DELETE CASCADE
);

CREATE TABLE tour_departures (
    id                INT IDENTITY(1,1) PRIMARY KEY,
    tour_id           INT           NOT NULL,
    departure_date    DATE          NOT NULL,
    return_date       DATE          NOT NULL,
    capacity          INT           NOT NULL CHECK (capacity > 0),
    booked_seats      INT           NOT NULL DEFAULT 0,
    price_adult       DECIMAL(18,2) NULL,
    price_child       DECIMAL(18,2) NULL,
    guide_name        NVARCHAR(100) NULL,
    meeting_point     NVARCHAR(300) NULL,
    meeting_time      TIME          NULL,
    meeting_latitude  DECIMAL(9,6)  NULL,
    meeting_longitude DECIMAL(9,6)  NULL,
    status            VARCHAR(20)   NOT NULL DEFAULT 'Open' CHECK (status IN ('Open','Full','Closed','Cancelled')),
    created_at        DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    row_version       ROWVERSION,
    CONSTRAINT fk_dep_tour  FOREIGN KEY (tour_id) REFERENCES tours(id),
    CONSTRAINT ck_dep_dates CHECK (return_date >= departure_date),
    CONSTRAINT ck_dep_seats CHECK (booked_seats BETWEEN 0 AND capacity)
);
CREATE INDEX ix_dep_tour_date  ON tour_departures(tour_id, departure_date);
CREATE INDEX ix_dep_date_status ON tour_departures(departure_date, status);

CREATE TABLE itineraries (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    tour_id         INT           NOT NULL,
    day_number      INT           NOT NULL CHECK (day_number > 0),
    sort_order      INT           NOT NULL DEFAULT 1,
    title           NVARCHAR(200) NOT NULL,
    description     NVARCHAR(MAX) NULL,
    location_name   NVARCHAR(200) NULL,
    address         NVARCHAR(300) NULL,
    latitude        DECIMAL(9,6)  NULL,
    longitude       DECIMAL(9,6)  NULL,
    google_place_id VARCHAR(255)  NULL,
    meals           NVARCHAR(100) NULL,
    accommodation   NVARCHAR(200) NULL,
    CONSTRAINT fk_itin_tour FOREIGN KEY (tour_id) REFERENCES tours(id) ON DELETE CASCADE,
    CONSTRAINT uq_itin UNIQUE (tour_id, day_number, sort_order)
);

CREATE TABLE refund_policies (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    name            NVARCHAR(100) NULL,
    tour_id         INT           NULL,
    min_days_before INT           NOT NULL,
    refund_percent  DECIMAL(5,2)  NOT NULL CHECK (refund_percent BETWEEN 0 AND 100),
    description     NVARCHAR(200) NULL,
    is_active       BIT           NOT NULL DEFAULT 1,
    CONSTRAINT fk_rp_tour FOREIGN KEY (tour_id) REFERENCES tours(id)
);

-- 3. BOOKING
CREATE SEQUENCE seq_booking_no AS INT START WITH 1000 INCREMENT BY 1;
CREATE TABLE bookings (
    id                   INT IDENTITY(1,1) PRIMARY KEY,
    booking_code         VARCHAR(20)   NOT NULL UNIQUE,
    customer_id          INT           NOT NULL,
    tour_id              INT           NOT NULL,
    departure_id         INT           NOT NULL,
    tour_name            NVARCHAR(200) NOT NULL,
    departure_date       DATE          NOT NULL,
    return_date          DATE          NULL,
    meeting_point        NVARCHAR(300) NULL,
    num_adults           INT           NOT NULL CHECK (num_adults >= 1),
    num_children         INT           NOT NULL DEFAULT 0 CHECK (num_children >= 0),
    price_adult_snapshot DECIMAL(18,2) NULL,
    price_child_snapshot DECIMAL(18,2) NULL,
    total_amount         DECIMAL(18,2) NOT NULL CHECK (total_amount >= 0),
    status               VARCHAR(20)   NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending','Confirmed','Cancelled','Completed')),
    payment_status       VARCHAR(20)   NOT NULL DEFAULT 'Unpaid' CHECK (payment_status IN ('Unpaid','Paid','Refunded','PartiallyRefunded')),
    booking_source       VARCHAR(10)   NOT NULL DEFAULT 'Web' CHECK (booking_source IN ('Web','Mobile','Counter')),
    contact_name         NVARCHAR(150) NULL,
    contact_phone        VARCHAR(20)   NULL,
    contact_email        NVARCHAR(150) NULL,
    note                 NVARCHAR(500) NULL,
    created_by           INT           NULL,
    created_at           DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    expires_at           DATETIME2     NULL,
    confirmed_at         DATETIME2     NULL,
    cancelled_at         DATETIME2     NULL,
    cancel_reason        NVARCHAR(500) NULL,
    refund_percent       DECIMAL(5,2)  NULL,
    row_version          ROWVERSION,
    CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id) REFERENCES customers(id),
    CONSTRAINT fk_bookings_tour FOREIGN KEY (tour_id) REFERENCES tours(id),
    CONSTRAINT fk_bookings_dep FOREIGN KEY (departure_id) REFERENCES tour_departures(id),
    CONSTRAINT fk_bookings_user FOREIGN KEY (created_by) REFERENCES users(id)
);
CREATE INDEX ix_bookings_customer  ON bookings(customer_id);
CREATE INDEX ix_bookings_departure ON bookings(departure_id);
CREATE INDEX ix_bookings_created   ON bookings(created_at);
CREATE INDEX ix_bookings_status    ON bookings(status, payment_status);
CREATE INDEX ix_bookings_expires   ON bookings(expires_at) WHERE status = 'Pending';

CREATE TABLE booking_passengers (
    id             INT IDENTITY(1,1) PRIMARY KEY,
    booking_id     INT           NOT NULL,
    full_name      NVARCHAR(150) NOT NULL,
    passenger_type VARCHAR(10)   NOT NULL CHECK (passenger_type IN ('Adult','Child')),
    gender         VARCHAR(10)   NULL CHECK (gender IN ('Male','Female','Other')),
    date_of_birth  DATE          NULL,
    id_number      VARCHAR(20)   NULL,
    CONSTRAINT fk_pass_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE
);

CREATE TABLE cancellation_requests (
    id                    INT IDENTITY(1,1) PRIMARY KEY,
    booking_id            INT           NOT NULL,
    requested_by          INT           NULL,
    reason                NVARCHAR(500) NULL,
    days_before_departure INT           NULL,
    refund_percent        DECIMAL(5,2)  NULL,
    refund_amount         DECIMAL(18,2) NULL,
    status                VARCHAR(15)   NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending','Approved','Rejected','Completed')),
    handled_by            INT           NULL,
    handler_note          NVARCHAR(500) NULL,
    created_at            DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    handled_at            DATETIME2     NULL,
    CONSTRAINT fk_cr_booking FOREIGN KEY (booking_id) REFERENCES bookings(id),
    CONSTRAINT fk_cr_req_user FOREIGN KEY (requested_by) REFERENCES users(id),
    CONSTRAINT fk_cr_han_user FOREIGN KEY (handled_by) REFERENCES users(id)
);

CREATE TABLE vouchers (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    booking_id      INT           NOT NULL UNIQUE,
    voucher_code    VARCHAR(30)   NOT NULL UNIQUE,
    qr_payload      NVARCHAR(300) NULL,
    pdf_path        NVARCHAR(500) NULL,
    status          VARCHAR(10)   NOT NULL DEFAULT 'Active' CHECK (status IN ('Active','Used','Cancelled')),
    issued_at       DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    print_count     INT           NOT NULL DEFAULT 0,
    last_printed_at DATETIME2     NULL,
    CONSTRAINT fk_vch_booking FOREIGN KEY (booking_id) REFERENCES bookings(id)
);

CREATE TABLE booking_status_history (
    id         INT IDENTITY(1,1) PRIMARY KEY,
    booking_id INT           NOT NULL,
    old_status VARCHAR(20)   NULL,
    new_status VARCHAR(20)   NOT NULL,
    changed_by INT           NULL,
    note       NVARCHAR(300) NULL,
    changed_at DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT fk_hist_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE,
    CONSTRAINT fk_hist_user FOREIGN KEY (changed_by) REFERENCES users(id)
);

-- 4. PAYMENT
CREATE SEQUENCE seq_invoice_no AS INT START WITH 1000 INCREMENT BY 1;
CREATE TABLE invoices (
    id          INT IDENTITY(1,1) PRIMARY KEY,
    invoice_no  VARCHAR(20)   NOT NULL UNIQUE,
    booking_id  INT           NOT NULL,
    customer_id INT           NOT NULL,
    amount      DECIMAL(18,2) NOT NULL CHECK (amount >= 0),
    status      VARCHAR(20)   NOT NULL DEFAULT 'Unpaid' CHECK (status IN ('Unpaid','Paid','Cancelled','Refunded')),
    issued_at   DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    due_at      DATETIME2     NULL,
    row_version ROWVERSION,
    CONSTRAINT fk_inv_booking FOREIGN KEY (booking_id) REFERENCES bookings(id),
    CONSTRAINT fk_inv_customer FOREIGN KEY (customer_id) REFERENCES customers(id)
);

CREATE TABLE payments (
    id               INT IDENTITY(1,1) PRIMARY KEY,
    invoice_id       INT           NOT NULL,
    method           VARCHAR(20)   NOT NULL CHECK (method IN ('Cash','BankTransfer','Card','Momo','VNPay')),
    amount           DECIMAL(18,2) NOT NULL CHECK (amount > 0),
    transaction_ref  VARCHAR(100)  NULL,
    gateway_response NVARCHAR(MAX) NULL,
    status           VARCHAR(20)   NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending','Success','Failed')),
    received_by      INT           NULL,
    created_at       DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    paid_at          DATETIME2     NULL,
    CONSTRAINT fk_pay_invoice FOREIGN KEY (invoice_id) REFERENCES invoices(id),
    CONSTRAINT fk_pay_user FOREIGN KEY (received_by) REFERENCES users(id)
);
CREATE UNIQUE INDEX ux_payments_txn ON payments(method, transaction_ref) WHERE transaction_ref IS NOT NULL;

CREATE TABLE refunds (
    id                     INT IDENTITY(1,1) PRIMARY KEY,
    payment_id             INT           NOT NULL,
    booking_id             INT           NOT NULL,
    amount                 DECIMAL(18,2) NOT NULL CHECK (amount > 0),
    reason                 NVARCHAR(500) NULL,
    refund_method          VARCHAR(20)   NULL CHECK (refund_method IN ('Cash','BankTransfer','Card','Momo','VNPay')),
    refund_transaction_ref VARCHAR(100)  NULL,
    status                 VARCHAR(20)   NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending','Approved','Completed','Rejected')),
    processed_by           INT           NULL,
    requested_at           DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    processed_at           DATETIME2     NULL,
    CONSTRAINT fk_ref_payment FOREIGN KEY (payment_id) REFERENCES payments(id),
    CONSTRAINT fk_ref_booking FOREIGN KEY (booking_id) REFERENCES bookings(id),
    CONSTRAINT fk_ref_user FOREIGN KEY (processed_by) REFERENCES users(id)
);

-- 5. REVIEW
CREATE TABLE reviews (
    id            INT IDENTITY(1,1) PRIMARY KEY,
    tour_id       INT            NOT NULL,
    booking_id    INT            NOT NULL UNIQUE,
    customer_id   INT            NOT NULL,
    rating        TINYINT        NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment       NVARCHAR(1000) NULL,
    status        VARCHAR(20)    NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending','Approved','Hidden')),
    hidden_reason NVARCHAR(300)  NULL,
    moderated_by  INT            NULL,
    moderated_at  DATETIME2      NULL,
    reply         NVARCHAR(1000) NULL,
    replied_by    INT            NULL,
    replied_at    DATETIME2      NULL,
    is_deleted    BIT            NOT NULL DEFAULT 0,
    created_at    DATETIME2      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT fk_rv_tour FOREIGN KEY (tour_id) REFERENCES tours(id),
    CONSTRAINT fk_rv_booking FOREIGN KEY (booking_id) REFERENCES bookings(id),
    CONSTRAINT fk_rv_customer FOREIGN KEY (customer_id) REFERENCES customers(id),
    CONSTRAINT fk_rv_mod_user FOREIGN KEY (moderated_by) REFERENCES users(id),
    CONSTRAINT fk_rv_rep_user FOREIGN KEY (replied_by) REFERENCES users(id)
);

-- 6. REPORT
CREATE TABLE fact_bookings (
    booking_id     INT           PRIMARY KEY,
    booking_code   VARCHAR(20)   NOT NULL,
    tour_id        INT           NOT NULL,
    tour_name      NVARCHAR(200) NOT NULL,
    destination    NVARCHAR(150) NULL,
    customer_id    INT           NOT NULL,
    booked_date    DATE          NOT NULL,
    departure_date DATE          NOT NULL,
    total_guests   INT           NOT NULL,
    total_amount   DECIMAL(18,2) NOT NULL,
    paid_amount    DECIMAL(18,2) NOT NULL DEFAULT 0,
    refund_amount  DECIMAL(18,2) NOT NULL DEFAULT 0,
    net_revenue    AS (paid_amount - refund_amount) PERSISTED,
    status         VARCHAR(20)   NOT NULL,
    payment_status VARCHAR(20)   NOT NULL,
    synced_at      DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT fk_fact_booking FOREIGN KEY (booking_id) REFERENCES bookings(id)
);
GO

/* ===================================================================== */
/* =========================== 2. VIEWS ================================ */
/* ===================================================================== */

CREATE VIEW vw_tour_list AS
SELECT t.id, t.code, t.name, t.destination, t.region, t.transport, t.duration_days,
       t.price_adult, t.price_child, t.thumbnail_url, t.rating_avg, t.rating_count,
       t.is_featured, t.status, t.category_id, c.name AS category_name,
       nd.next_departure_date, nd.available_seats
FROM tours t
LEFT JOIN tour_categories c ON c.id = t.category_id
OUTER APPLY (SELECT TOP 1 d.departure_date AS next_departure_date,
                          d.capacity - d.booked_seats AS available_seats
             FROM tour_departures d
             WHERE d.tour_id = t.id AND d.status = 'Open'
               AND d.departure_date >= CAST(SYSDATETIME() AS DATE)
             ORDER BY d.departure_date) nd
WHERE t.is_deleted = 0 AND t.is_template = 0;
GO

CREATE VIEW vw_departure_availability AS
SELECT d.id AS departure_id, d.tour_id, t.code AS tour_code, t.name AS tour_name, t.destination,
       d.departure_date, d.return_date, d.capacity, d.booked_seats,
       d.capacity - d.booked_seats AS available_seats,
       COALESCE(d.price_adult, t.price_adult) AS price_adult,
       COALESCE(d.price_child, t.price_child) AS price_child,
       t.price_infant, d.status, d.guide_name, d.meeting_point, d.meeting_time,
       d.meeting_latitude, d.meeting_longitude
FROM tour_departures d
JOIN tours t ON t.id = d.tour_id
WHERE t.is_deleted = 0;
GO

CREATE VIEW vw_voucher_data AS
SELECT v.voucher_code, v.qr_payload, v.status AS voucher_status, v.issued_at, v.pdf_path, v.print_count,
       b.id AS booking_id, b.booking_code, b.tour_name, b.departure_date, b.return_date, b.meeting_point,
       b.num_adults, b.num_children, b.total_amount, b.payment_status,
       b.contact_name, b.contact_phone, b.contact_email, b.note
FROM vouchers v JOIN bookings b ON b.id = v.booking_id;
GO

CREATE VIEW vw_booking_summary AS
SELECT b.id, b.booking_code, b.customer_id, b.tour_id, b.tour_name, b.departure_id, b.departure_date,
       b.num_adults, b.num_children, b.total_amount, b.status, b.payment_status, b.booking_source,
       b.expires_at, b.created_at,
       CASE WHEN EXISTS (SELECT 1 FROM cancellation_requests c WHERE c.booking_id = b.id AND c.status = 'Pending') THEN 1 ELSE 0 END AS has_pending_cancellation,
       DATEDIFF(DAY, CAST(SYSDATETIME() AS DATE), b.departure_date) AS days_until_departure
FROM bookings b;
GO

CREATE VIEW vw_invoice_balance AS
SELECT i.id AS invoice_id, i.invoice_no, i.booking_id, i.customer_id, i.amount, i.status, i.issued_at, i.due_at,
       ISNULL(pa.paid, 0)     AS paid_amount,
       ISNULL(rf.refunded, 0) AS refunded_amount,
       i.amount - ISNULL(pa.paid, 0) AS balance_due
FROM invoices i
OUTER APPLY (SELECT SUM(p.amount) AS paid FROM payments p WHERE p.invoice_id = i.id AND p.status = 'Success') pa
OUTER APPLY (SELECT SUM(r1.amount) AS refunded FROM refunds r1 JOIN payments p1 ON p1.id = r1.payment_id WHERE p1.invoice_id = i.id AND r1.status = 'Completed') rf;
GO

CREATE VIEW vw_cashflow_by_month AS
SELECT y, m, SUM(collected) AS collected, SUM(refunded) AS refunded, SUM(collected) - SUM(refunded) AS net_cash
FROM (
    SELECT YEAR(paid_at) AS y, MONTH(paid_at) AS m, amount AS collected, CAST(0 AS DECIMAL(18,2)) AS refunded FROM payments WHERE status = 'Success'
    UNION ALL
    SELECT YEAR(processed_at), MONTH(processed_at), CAST(0 AS DECIMAL(18,2)), amount FROM refunds WHERE status = 'Completed'
) t
GROUP BY y, m;
GO

CREATE VIEW vw_payment_by_method AS
SELECT method, COUNT(*) AS so_giao_dich, SUM(amount) AS tong_tien FROM payments WHERE status = 'Success' GROUP BY method;
GO

CREATE VIEW vw_tour_rating AS
SELECT tour_id, COUNT(*) AS rating_count, CAST(AVG(CAST(rating AS DECIMAL(4,2))) AS DECIMAL(3,2)) AS rating_avg
FROM reviews WHERE status = 'Approved' AND is_deleted = 0
GROUP BY tour_id;
GO

CREATE VIEW vw_dashboard_kpi AS
SELECT COUNT(*) AS total_bookings,
       SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_bookings,
       SUM(CASE WHEN status IN ('Confirmed','Completed') THEN total_guests ELSE 0 END) AS total_guests,
       ISNULL(SUM(paid_amount), 0)   AS total_paid,
       ISNULL(SUM(refund_amount), 0) AS total_refund,
       ISNULL(SUM(net_revenue), 0)   AS net_revenue
FROM fact_bookings;
GO

CREATE VIEW vw_revenue_by_month AS
SELECT YEAR(booked_date) AS y, MONTH(booked_date) AS m, COUNT(*) AS bookings,
       SUM(CASE WHEN status IN ('Confirmed','Completed') THEN total_guests ELSE 0 END) AS guests,
       SUM(paid_amount) AS paid, SUM(refund_amount) AS refunded, SUM(net_revenue) AS net_revenue
FROM fact_bookings GROUP BY YEAR(booked_date), MONTH(booked_date);
GO

CREATE VIEW vw_revenue_by_tour AS
SELECT tour_id, tour_name, destination, COUNT(*) AS bookings,
       SUM(CASE WHEN status IN ('Confirmed','Completed') THEN total_guests ELSE 0 END) AS guests,
       SUM(net_revenue) AS net_revenue
FROM fact_bookings GROUP BY tour_id, tour_name, destination;
GO

CREATE VIEW vw_guests_by_destination AS
SELECT destination,
       SUM(CASE WHEN status IN ('Confirmed','Completed') THEN total_guests ELSE 0 END) AS guests,
       SUM(net_revenue) AS net_revenue
FROM fact_bookings GROUP BY destination;
GO

CREATE VIEW vw_booking_status_summary AS
SELECT status, payment_status, COUNT(*) AS bookings, SUM(total_amount) AS total_amount
FROM fact_bookings GROUP BY status, payment_status;
GO

/* ===================================================================== */
/* ==================== 3. STORED PROCEDURES =========================== */
/* ===================================================================== */

CREATE PROCEDURE sp_search_tours
    @destination NVARCHAR(150) = NULL, @min_price DECIMAL(18,2) = NULL, @max_price DECIMAL(18,2) = NULL,
    @category_id INT = NULL, @from_date DATE = NULL, @to_date DATE = NULL, @guests INT = 1,
    @sort VARCHAR(20) = 'newest', @page INT = 1, @page_size INT = 12
AS
BEGIN
    SET NOCOUNT ON;
    IF @page < 1 SET @page = 1; IF @page_size < 1 SET @page_size = 12;

    SELECT t.id, t.code, t.name, t.destination, t.duration_days, t.price_adult, t.price_child,
           t.thumbnail_url, t.rating_avg, t.rating_count, t.category_id,
           nd.next_departure_date, nd.available_seats, COUNT(*) OVER () AS total_count
    FROM tours t
    OUTER APPLY (SELECT TOP 1 d.departure_date AS next_departure_date, d.capacity - d.booked_seats AS available_seats
                 FROM tour_departures d WHERE d.tour_id = t.id AND d.status = 'Open' AND d.capacity - d.booked_seats >= @guests
                   AND d.departure_date >= ISNULL(@from_date, CAST(SYSDATETIME() AS DATE)) AND d.departure_date <= ISNULL(@to_date, '9999-12-31')
                 ORDER BY d.departure_date) nd
    WHERE t.status = 'Active' AND t.is_deleted = 0 AND t.is_template = 0 AND nd.next_departure_date IS NOT NULL
      AND (@destination IS NULL OR t.destination LIKE N'%' + @destination + N'%' OR t.name LIKE N'%' + @destination + N'%')
      AND (@min_price IS NULL OR t.price_adult >= @min_price)
      AND (@max_price IS NULL OR t.price_adult <= @max_price)
      AND (@category_id IS NULL OR t.category_id = @category_id)
    ORDER BY CASE WHEN @sort = 'price_asc'  THEN t.price_adult END ASC,
             CASE WHEN @sort = 'price_desc' THEN t.price_adult END DESC,
             CASE WHEN @sort = 'rating'     THEN t.rating_avg  END DESC,
             t.created_at DESC
    OFFSET (@page - 1) * @page_size ROWS FETCH NEXT @page_size ROWS ONLY;
END;
GO

CREATE PROCEDURE sp_hold_seats @departure_id INT, @seats INT, @ok BIT = 0 OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE tour_departures
       SET booked_seats = booked_seats + @seats, status = CASE WHEN booked_seats + @seats >= capacity THEN 'Full' ELSE status END
     WHERE id = @departure_id AND status = 'Open' AND booked_seats + @seats <= capacity AND departure_date > CAST(SYSDATETIME() AS DATE);
    SET @ok = CASE WHEN @@ROWCOUNT = 1 THEN 1 ELSE 0 END;
    SELECT @ok AS success;
END;
GO

CREATE PROCEDURE sp_release_seats @departure_id INT, @seats INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE tour_departures
       SET booked_seats = CASE WHEN booked_seats - @seats < 0 THEN 0 ELSE booked_seats - @seats END,
           status = CASE WHEN status = 'Full' THEN 'Open' ELSE status END
     WHERE id = @departure_id;
END;
GO

CREATE PROCEDURE sp_update_tour_rating @tour_id INT, @rating_avg DECIMAL(3,2), @rating_count INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE tours SET rating_avg = @rating_avg, rating_count = @rating_count, updated_at = SYSDATETIME() WHERE id = @tour_id;
END;
GO

CREATE PROCEDURE sp_clone_tour_from_template
    @template_id INT, @new_code VARCHAR(20), @new_name NVARCHAR(200), @created_by INT = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM tours WHERE id = @template_id AND is_template = 1 AND is_deleted = 0)
            THROW 50100, N'Không tìm thấy tour mẫu.', 1;
        DECLARE @new_id INT;
        BEGIN TRAN;
        INSERT INTO tours(code, name, description, category_id, is_template, template_id, region, destination, departure_from, transport, duration_days, price_adult, price_child, price_infant, includes_text, excludes_text, thumbnail_url, status, created_by)
        SELECT @new_code, @new_name, description, category_id, 0, id, region, destination, departure_from, transport, duration_days, price_adult, price_child, price_infant, includes_text, excludes_text, thumbnail_url, 'Draft', @created_by
          FROM tours WHERE id = @template_id;
        SET @new_id = SCOPE_IDENTITY();
        INSERT INTO itineraries(tour_id, day_number, sort_order, title, description, location_name, address, latitude, longitude, google_place_id, meals, accommodation)
        SELECT @new_id, day_number, sort_order, title, description, location_name, address, latitude, longitude, google_place_id, meals, accommodation
          FROM itineraries WHERE tour_id = @template_id;
        COMMIT;
        SELECT @new_id AS new_tour_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_create_booking
    @customer_id INT, @tour_id INT, @departure_id INT, @tour_name NVARCHAR(200),
    @departure_date DATE, @return_date DATE = NULL, @meeting_point NVARCHAR(300) = NULL,
    @num_adults INT, @num_children INT = 0, @price_adult DECIMAL(18,2), @price_child DECIMAL(18,2),
    @contact_name NVARCHAR(150) = NULL, @contact_phone VARCHAR(20) = NULL, @contact_email NVARCHAR(150) = NULL,
    @booking_source VARCHAR(10) = 'Web', @note NVARCHAR(500) = NULL, @created_by INT = NULL, @hold_minutes INT = 30
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF @num_adults < 1 THROW 50001, N'Phải có ít nhất 1 người lớn.', 1;
        DECLARE @total DECIMAL(18,2) = @num_adults * @price_adult + @num_children * @price_child;
        DECLARE @n INT = NEXT VALUE FOR seq_booking_no;
        DECLARE @code VARCHAR(20) = 'BK' + FORMAT(SYSDATETIME(), 'yyyyMMdd') + '-' + FORMAT(@n, '0000');
        DECLARE @expires DATETIME2 = DATEADD(MINUTE, @hold_minutes, SYSDATETIME());
        DECLARE @id INT;

        BEGIN TRAN;
        INSERT INTO bookings(booking_code, customer_id, tour_id, departure_id, tour_name, departure_date, return_date, meeting_point, num_adults, num_children, price_adult_snapshot, price_child_snapshot, total_amount, booking_source, contact_name, contact_phone, contact_email, note, created_by, expires_at)
        VALUES (@code, @customer_id, @tour_id, @departure_id, @tour_name, @departure_date, @return_date, @meeting_point, @num_adults, @num_children, @price_adult, @price_child, @total, @booking_source, @contact_name, @contact_phone, @contact_email, @note, @created_by, @expires);
        SET @id = SCOPE_IDENTITY();
        INSERT INTO booking_status_history(booking_id, new_status, changed_by, note) VALUES (@id, 'Pending', @created_by, N'Tạo booking');
        COMMIT;
        SELECT @id AS booking_id, @code AS booking_code, @total AS total_amount, @expires AS expires_at;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_confirm_booking @booking_id INT, @changed_by INT = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @st VARCHAR(20), @pay VARCHAR(20), @code VARCHAR(20);
        BEGIN TRAN;
        SELECT @st = status, @pay = payment_status, @code = booking_code FROM bookings WITH (UPDLOCK) WHERE id = @booking_id;
        IF @st IS NULL THROW 50030, N'Không tìm thấy booking.', 1;
        IF NOT (@st = 'Confirmed' AND @pay = 'Paid') 
        BEGIN
            IF @st <> 'Pending' THROW 50031, N'Booking không ở trạng thái chờ thanh toán.', 1;
            UPDATE bookings SET status = 'Confirmed', payment_status = 'Paid', confirmed_at = SYSDATETIME() WHERE id = @booking_id;
            INSERT INTO booking_status_history(booking_id, old_status, new_status, changed_by, note) VALUES (@booking_id, 'Pending', 'Confirmed', @changed_by, N'Đã thanh toán');
            IF NOT EXISTS (SELECT 1 FROM vouchers WHERE booking_id = @booking_id)
                INSERT INTO vouchers(booking_id, voucher_code, qr_payload) VALUES (@booking_id, 'VC-' + SUBSTRING(@code, 3, 50), @code);
        END
        COMMIT;
        SELECT voucher_code, qr_payload, status FROM vouchers WHERE booking_id = @booking_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_request_cancellation @booking_id INT, @requested_by INT = NULL, @reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @status VARCHAR(20), @pay VARCHAR(20), @tour INT, @dep DATE, @total DECIMAL(18,2);
    SELECT @status = status, @pay = payment_status, @tour = tour_id, @dep = departure_date, @total = total_amount FROM bookings WHERE id = @booking_id;
    IF @status IS NULL THROW 50010, N'Không tìm thấy booking.', 1;
    IF @status NOT IN ('Pending','Confirmed') THROW 50011, N'Booking không thể huỷ ở trạng thái hiện tại.', 1;
    IF EXISTS (SELECT 1 FROM cancellation_requests WHERE booking_id = @booking_id AND status = 'Pending') THROW 50012, N'Đã có yêu cầu huỷ.', 1;
    
    DECLARE @days INT = DATEDIFF(DAY, CAST(SYSDATETIME() AS DATE), @dep), @pct DECIMAL(5,2);
    SELECT TOP 1 @pct = refund_percent FROM refund_policies WHERE is_active = 1 AND (tour_id IS NULL OR tour_id = @tour) AND min_days_before <= @days ORDER BY CASE WHEN tour_id IS NULL THEN 1 ELSE 0 END, min_days_before DESC;
    SET @pct = ISNULL(@pct, 0);
    DECLARE @amt DECIMAL(18,2) = CASE WHEN @pay = 'Paid' THEN ROUND(@total * @pct / 100, 0) ELSE 0 END;

    INSERT INTO cancellation_requests(booking_id, requested_by, reason, days_before_departure, refund_percent, refund_amount)
    VALUES (@booking_id, @requested_by, @reason, @days, @pct, @amt);
    SELECT SCOPE_IDENTITY() AS request_id, @days AS days_before_departure, @pct AS refund_percent, @amt AS refund_amount;
END;
GO

CREATE PROCEDURE sp_handle_cancellation @request_id INT, @handled_by INT, @approve BIT, @note NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @bid INT, @st VARCHAR(15), @pct DECIMAL(5,2), @amt DECIMAL(18,2), @reason NVARCHAR(500);
        DECLARE @old VARCHAR(20), @dep INT, @seats INT;
        BEGIN TRAN;
        SELECT @bid = booking_id, @st = status, @pct = refund_percent, @amt = refund_amount, @reason = reason FROM cancellation_requests WITH (UPDLOCK) WHERE id = @request_id;
        IF @st IS NULL THROW 50020, N'Không tìm thấy yêu cầu.', 1;
        IF @st <> 'Pending' THROW 50021, N'Đã được xử lý.', 1;

        IF @approve = 1
        BEGIN
            SELECT @old = status, @dep = departure_id, @seats = num_adults + num_children FROM bookings WHERE id = @bid;
            UPDATE cancellation_requests SET status = 'Approved', handled_by = @handled_by, handler_note = @note, handled_at = SYSDATETIME() WHERE id = @request_id;
            UPDATE bookings SET status = 'Cancelled', cancelled_at = SYSDATETIME(), cancel_reason = @reason, refund_percent = @pct WHERE id = @bid;
            UPDATE vouchers SET status = 'Cancelled' WHERE booking_id = @bid AND status = 'Active';
            INSERT INTO booking_status_history(booking_id, old_status, new_status, changed_by, note) VALUES (@bid, @old, 'Cancelled', @handled_by, @reason);
            COMMIT;
            SELECT 'Approved' AS result, @bid AS booking_id, @dep AS departure_id, @seats AS seats, @pct AS refund_percent, @amt AS refund_amount;
        END
        ELSE
        BEGIN
            UPDATE cancellation_requests SET status = 'Rejected', handled_by = @handled_by, handler_note = @note, handled_at = SYSDATETIME() WHERE id = @request_id;
            COMMIT;
            SELECT 'Rejected' AS result, @bid AS booking_id;
        END
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_expire_pending_bookings
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @t TABLE (id INT, departure_id INT, seats INT);
    BEGIN TRAN;
    UPDATE bookings SET status = 'Cancelled', cancelled_at = SYSDATETIME(), cancel_reason = N'Hết hạn giữ chỗ'
    OUTPUT inserted.id, inserted.departure_id, inserted.num_adults + inserted.num_children INTO @t
    WHERE status = 'Pending' AND payment_status = 'Unpaid' AND expires_at < SYSDATETIME();
    INSERT INTO booking_status_history(booking_id, old_status, new_status, note)
    SELECT id, 'Pending', 'Cancelled', N'Hết hạn giữ chỗ' FROM @t;
    COMMIT;
    SELECT id AS booking_id, departure_id, seats FROM @t;
END;
GO

CREATE PROCEDURE sp_set_payment_status @booking_id INT, @payment_status VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE bookings SET payment_status = @payment_status WHERE id = @booking_id;
END;
GO

CREATE PROCEDURE sp_mark_voucher_printed @booking_id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE vouchers SET print_count = print_count + 1, last_printed_at = SYSDATETIME() WHERE booking_id = @booking_id;
END;
GO

CREATE PROCEDURE sp_create_invoice @booking_id INT, @customer_id INT, @amount DECIMAL(18,2), @due_minutes INT = 30
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id INT = (SELECT TOP 1 id FROM invoices WHERE booking_id = @booking_id AND status = 'Unpaid' ORDER BY id DESC);
    IF @id IS NULL
    BEGIN
        DECLARE @n INT = NEXT VALUE FOR seq_invoice_no;
        INSERT INTO invoices(invoice_no, booking_id, customer_id, amount, due_at)
        VALUES ('INV' + FORMAT(SYSDATETIME(), 'yyyyMMdd') + '-' + FORMAT(@n, '0000'), @booking_id, @customer_id, @amount, DATEADD(MINUTE, @due_minutes, SYSDATETIME()));
        SET @id = SCOPE_IDENTITY();
    END
    SELECT id AS invoice_id, invoice_no, amount, status, due_at FROM invoices WHERE id = @id;
END;
GO

CREATE PROCEDURE sp_record_payment
    @invoice_id INT, @method VARCHAR(20), @amount DECIMAL(18,2), @transaction_ref VARCHAR(100) = NULL, @success BIT = 1, @received_by INT = NULL, @gateway_response NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @st VARCHAR(20), @inv_amt DECIMAL(18,2), @pid INT;
        BEGIN TRAN;
        IF @transaction_ref IS NOT NULL SELECT @pid = id FROM payments WHERE method = @method AND transaction_ref = @transaction_ref;
        IF @pid IS NULL
        BEGIN
            SELECT @st = status, @inv_amt = amount FROM invoices WITH (UPDLOCK) WHERE id = @invoice_id;
            INSERT INTO payments(invoice_id, method, amount, transaction_ref, gateway_response, status, received_by, paid_at)
            VALUES (@invoice_id, @method, @amount, @transaction_ref, @gateway_response, CASE WHEN @success = 1 THEN 'Success' ELSE 'Failed' END, @received_by, CASE WHEN @success = 1 THEN SYSDATETIME() ELSE NULL END);
            SET @pid = SCOPE_IDENTITY();
            IF @success = 1 AND (SELECT SUM(amount) FROM payments WHERE invoice_id = @invoice_id AND status = 'Success') >= @inv_amt
                UPDATE invoices SET status = 'Paid' WHERE id = @invoice_id;
        END
        COMMIT;
        SELECT p.id AS payment_id, p.status AS payment_status, i.status AS invoice_status, i.booking_id, i.customer_id FROM payments p JOIN invoices i ON i.id = p.invoice_id WHERE p.id = @pid;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_create_refund @booking_id INT, @amount DECIMAL(18,2), @reason NVARCHAR(500) = NULL, @refund_method VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @pay INT, @inv INT;
    SELECT TOP 1 @pay = p.id, @inv = i.id FROM payments p JOIN invoices i ON i.id = p.invoice_id WHERE i.booking_id = @booking_id AND p.status = 'Success' ORDER BY p.paid_at DESC;
    IF @pay IS NULL THROW 50050, N'Chưa có thanh toán thành công.', 1;

    DECLARE @paid DECIMAL(18,2) = (SELECT ISNULL(SUM(amount), 0) FROM payments WHERE invoice_id = @inv AND status = 'Success');
    DECLARE @refunded DECIMAL(18,2) = (SELECT ISNULL(SUM(r.amount), 0) FROM refunds r JOIN payments p ON p.id = r.payment_id WHERE p.invoice_id = @inv AND r.status IN ('Pending','Approved','Completed'));
    IF @amount <= 0 OR @amount > @paid - @refunded THROW 50051, N'Số tiền hoàn không hợp lệ.', 1;

    INSERT INTO refunds(payment_id, booking_id, amount, reason, refund_method) VALUES (@pay, @booking_id, @amount, @reason, @refund_method);
    SELECT SCOPE_IDENTITY() AS refund_id;
END;
GO

CREATE PROCEDURE sp_complete_refund
    @refund_id INT, @processed_by INT, @refund_transaction_ref VARCHAR(100) = NULL, @refund_method VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @st VARCHAR(20), @pay INT, @booking INT, @amt DECIMAL(18,2), @inv INT, @full BIT = 0;
        BEGIN TRAN;
        SELECT @st = status, @pay = payment_id, @booking = booking_id, @amt = amount FROM refunds WITH (UPDLOCK) WHERE id = @refund_id;
        IF @st NOT IN ('Pending','Approved') THROW 50043, N'Đã xử lý.', 1;

        UPDATE refunds SET status = 'Completed', processed_by = @processed_by, processed_at = SYSDATETIME(), refund_transaction_ref = COALESCE(@refund_transaction_ref, refund_transaction_ref), refund_method = COALESCE(@refund_method, refund_method) WHERE id = @refund_id;
        SELECT @inv = invoice_id FROM payments WHERE id = @pay;
        IF (SELECT ISNULL(SUM(r.amount), 0) FROM refunds r JOIN payments p ON p.id = r.payment_id WHERE p.invoice_id = @inv AND r.status = 'Completed') >= (SELECT ISNULL(SUM(amount), 0) FROM payments WHERE invoice_id = @inv AND status = 'Success')
        BEGIN
            SET @full = 1; UPDATE invoices SET status = 'Refunded' WHERE id = @inv;
        END
        COMMIT;
        SELECT @booking AS booking_id, @amt AS amount, @full AS full_refund;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE sp_moderate_review @review_id INT, @status VARCHAR(10), @moderated_by INT, @hidden_reason NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE reviews SET status = @status, moderated_by = @moderated_by, moderated_at = SYSDATETIME(), hidden_reason = CASE WHEN @status = 'Hidden' THEN @hidden_reason ELSE NULL END WHERE id = @review_id;
    DECLARE @tour INT = (SELECT tour_id FROM reviews WHERE id = @review_id);
    SELECT @tour AS tour_id, ISNULL((SELECT rating_avg FROM vw_tour_rating WHERE tour_id = @tour), 0) AS rating_avg, ISNULL((SELECT rating_count FROM vw_tour_rating WHERE tour_id = @tour), 0) AS rating_count;
END;
GO

CREATE PROCEDURE sp_sync_fact_bookings AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM fact_bookings;
    INSERT INTO fact_bookings(booking_id, booking_code, tour_id, tour_name, destination, customer_id, booked_date, departure_date, total_guests, total_amount, paid_amount, refund_amount, status, payment_status)
    SELECT b.id, b.booking_code, b.tour_id, b.tour_name, t.destination, b.customer_id, CAST(b.created_at AS DATE), b.departure_date, b.num_adults + b.num_children, b.total_amount, ISNULL(p.amt, 0), ISNULL(r.amt, 0), b.status, b.payment_status
    FROM bookings b
    LEFT JOIN tours t ON t.id = b.tour_id
    LEFT JOIN (SELECT i.booking_id, SUM(py.amount) AS amt FROM invoices i JOIN payments py ON py.invoice_id = i.id AND py.status = 'Success' GROUP BY i.booking_id) p ON p.booking_id = b.id
    LEFT JOIN (SELECT booking_id, SUM(amount) AS amt FROM refunds WHERE status = 'Completed' GROUP BY booking_id) r ON r.booking_id = b.id;
END;
GO

CREATE PROCEDURE sp_revenue_report @from DATE, @to DATE, @granularity VARCHAR(5) = 'month'
AS
BEGIN
    SET NOCOUNT ON;
    SELECT x.period, COUNT(*) AS bookings, SUM(CASE WHEN f.status IN ('Confirmed','Completed') THEN f.total_guests ELSE 0 END) AS guests, SUM(f.paid_amount) AS paid, SUM(f.refund_amount) AS refunded, SUM(f.net_revenue) AS net_revenue
    FROM fact_bookings f
    CROSS APPLY (SELECT CASE WHEN @granularity = 'day' THEN CONVERT(VARCHAR(10), f.booked_date, 23) ELSE FORMAT(f.booked_date, 'yyyy-MM') END AS period) x
    WHERE f.booked_date BETWEEN @from AND @to
    GROUP BY x.period ORDER BY x.period;
END;
GO

CREATE PROCEDURE sp_top_tours @from DATE, @to DATE, @top INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@top) tour_id, tour_name, destination, SUM(CASE WHEN status IN ('Confirmed','Completed') THEN total_guests ELSE 0 END) AS guests, SUM(net_revenue) AS net_revenue
    FROM fact_bookings WHERE booked_date BETWEEN @from AND @to GROUP BY tour_id, tour_name, destination ORDER BY SUM(net_revenue) DESC;
END;
GO

/* ===================================================================== */
/* ==================== 4. DỮ LIỆU MẪU ĐẦY ĐỦ 100% ===================== */
/* ===================================================================== */

-- IDENTITY
INSERT INTO users(email, password_hash, full_name, phone, role) VALUES
 ('admin@tour.vn',    'HASH_ADMIN',  N'Quản trị viên',     '0900000001', 'Admin'),
 ('staff1@tour.vn',   'HASH_STAFF1', N'Nguyễn Văn Nhân',   '0900000002', 'Staff'),
 ('khach1@gmail.com', 'HASH_CUS1',   N'Trần Thị Lan',      '0900000003', 'Customer'),
 ('staff2@tour.vn',   'HASH_STAFF2', N'Lê Thu Hà',         '0900000004', 'Staff'),
 ('khach2@gmail.com', 'HASH_CUS2',   N'Phạm Minh Tuấn',    '0912000005', 'Customer'),
 ('khach3@gmail.com', 'HASH_CUS3',   N'Lê Hoàng Nam',      '0912000006', 'Customer'),
 ('khach4@gmail.com', 'HASH_CUS4',   N'Nguyễn Thị Hoa',    '0912000007', 'Customer'),
 ('khach5@gmail.com', 'HASH_CUS5',   N'Vũ Đức Anh',        '0912000008', 'Customer'),
 ('khach6@gmail.com', 'HASH_CUS6',   N'Đỗ Thu Trang',      '0912000009', 'Customer'),
 ('khach7@gmail.com', 'HASH_CUS7',   N'Hoàng Văn Long',    '0912000010', 'Customer');

INSERT INTO customers(user_id, full_name, email, phone, address, date_of_birth, gender, id_number) VALUES
 (3,    N'Trần Thị Lan',    'khach1@gmail.com', '0900000003', N'Hưng Yên',  '1989-02-14', 'Female', '033089000000'),
 (5,    N'Phạm Minh Tuấn',  'khach2@gmail.com', '0912000005', N'Hải Phòng', '1990-03-12', 'Male',   '031090000001'),
 (6,    N'Lê Hoàng Nam',    'khach3@gmail.com', '0912000006', N'Hà Nội',    '1988-07-25', 'Male',   '001088000002'),
 (7,    N'Nguyễn Thị Hoa',  'khach4@gmail.com', '0912000007', N'Hưng Yên',  '1992-11-02', 'Female', '033092000003'),
 (8,    N'Vũ Đức Anh',      'khach5@gmail.com', '0912000008', N'Bắc Ninh',  '1995-01-18', 'Male',   '027095000004'),
 (9,    N'Đỗ Thu Trang',    'khach6@gmail.com', '0912000009', N'Đà Nẵng',   '1993-09-30', 'Female', '048093000005'),
 (10,   N'Hoàng Văn Long',  'khach7@gmail.com', '0912000010', N'Nam Định',  '1985-05-08', 'Male',   '036085000006'),
 (NULL, N'Bùi Văn Hải',     NULL,               '0987000011', N'Thái Bình', '1979-12-21', 'Male',   '034079000007');

-- TOUR
INSERT INTO tour_categories(name, description, sort_order) VALUES
 (N'Biển đảo',             N'Tour nghỉ dưỡng và khám phá biển đảo', 1),
 (N'Núi - Thiên nhiên',    N'Tour khám phá núi rừng, cao nguyên',   2),
 (N'Văn hoá - Lịch sử',    N'Tour di sản, phố cổ, tâm linh',        3),
 (N'Nghỉ dưỡng',           N'Tour resort cao cấp',                  4),
 (N'Khám phá - Mạo hiểm',  N'Tour trekking, phượt',                 5),
 (N'Đoàn - Team building', N'Tour cho công ty, gia đình đông người',6);

INSERT INTO tours(code, name, description, category_id, is_template, region, destination, departure_from, transport, duration_days, price_adult, price_child, status, created_by) VALUES
 ('DN-001',  N'Đà Nẵng - Hội An - Bà Nà 4N3Đ',      N'Khám phá Đà Nẵng, phố cổ Hội An',                  3, 0, 'Central', N'Đà Nẵng',       N'Hà Nội', N'Máy bay',     4, 5990000, 4200000, 'Active',   1),
 ('PQ-001',  N'Phú Quốc nghỉ dưỡng 3N2Đ',           N'Biển đảo Phú Quốc',                                1, 0, 'South',   N'Phú Quốc',      N'Hà Nội', N'Máy bay',     3, 6490000, 4500000, 'Active',   1),
 ('HL-001',  N'Hạ Long - Yên Tử 3N2Đ',              N'Du thuyền vịnh Hạ Long, hành hương Yên Tử',        2, 0, 'North',   N'Quảng Ninh',    N'Hà Nội', N'Xe du lịch',  3, 3990000, 2800000, 'Active',   1),
 ('SP-001',  N'Sa Pa - Fansipan 3N2Đ',              N'Chinh phục Fansipan, bản Cát Cát',                 2, 0, 'North',   N'Lào Cai',       N'Hà Nội', N'Xe giường nằm',3, 4290000, 3000000, 'Active',   1),
 ('NT-001',  N'Nha Trang - Vinpearl 4N3Đ',          N'Biển Nha Trang, vui chơi Vinpearl',                1, 0, 'Central', N'Khánh Hoà',     N'Hà Nội', N'Máy bay',     4, 5490000, 3800000, 'Active',   1),
 ('DL-001',  N'Đà Lạt lãng mạn 3N2Đ',               N'Săn mây, Langbiang, thung lũng Tình Yêu',          4, 0, 'South',   N'Lâm Đồng',      N'Hà Nội', N'Máy bay',     3, 4790000, 3300000, 'Active',   1),
 ('HG-001',  N'Hà Giang - Cao nguyên đá 4N3Đ',      N'Cột cờ Lũng Cú, đèo Mã Pí Lèng, phố cổ Đồng Văn',  5, 0, 'North',   N'Hà Giang',      N'Hà Nội', N'Xe limousine',4, 5190000, 3600000, 'Active',   1),
 ('TPL-001', N'[Mẫu] Tour biển 3N2Đ',               N'Tour mẫu để nhân bản khi tạo tour biển mới',       1, 1, NULL,      N'Tuỳ chỉnh',     N'Hà Nội', N'Máy bay',     3, 4500000, 3000000, 'Draft',    1),
 ('HUE-001', N'Huế - Phong Nha 4N3Đ',               N'Tour tạm ngừng bán',                               3, 0, 'Central', N'Thừa Thiên Huế',N'Hà Nội', N'Xe du lịch',  4, 5290000, 3700000, 'Inactive', 1);

UPDATE tours SET is_featured = 1 WHERE id IN (1, 2, 5);
UPDATE tours SET includes_text = N'Vé máy bay/xe theo chương trình, khách sạn, các bữa ăn, hướng dẫn viên.', excludes_text = N'Chi phí cá nhân, đồ uống ngoài chương trình, tiền tip.';

INSERT INTO tour_departures(tour_id, departure_date, return_date, capacity) VALUES
 (1, '2026-11-10', '2026-11-13', 30), (1, '2026-12-05', '2026-12-08', 30), (2, '2026-11-20', '2026-11-22', 25), (1, '2026-12-20', '2026-12-23', 30), (2, '2026-12-10', '2026-12-12', 25), (3, '2026-11-05', '2026-11-07', 35), (3, '2026-11-26', '2026-11-28', 35), (4, '2026-11-14', '2026-11-16', 20), (4, '2026-12-12', '2026-12-14', 20), (5, '2026-11-18', '2026-11-21', 30), (6, '2026-11-28', '2026-11-30', 25), (7, '2026-12-03', '2026-12-06', 15), (1, '2026-08-10', '2026-08-13', 30), (3, '2026-09-05', '2026-09-07', 35), (4, '2026-09-19', '2026-09-21', 20), (3, '2026-10-12', '2026-10-14', 35);

UPDATE d SET meeting_point = CASE WHEN t.transport = N'Máy bay' THEN N'Sân bay Nội Bài' ELSE N'Nhà hát Lớn' END, meeting_time = CASE WHEN t.transport = N'Máy bay' THEN '05:30' ELSE '06:30' END, meeting_latitude = CASE WHEN t.transport = N'Máy bay' THEN 21.218700 ELSE 21.024500 END, meeting_longitude = CASE WHEN t.transport = N'Máy bay' THEN 105.804200 ELSE 105.857400 END, guide_name = CHOOSE(d.id % 3 + 1, N'Trần Quang Huy', N'Lê Thị Mai', N'Phạm Đức Thành') FROM tour_departures d JOIN tours t ON t.id = d.tour_id;

INSERT INTO itineraries(tour_id, day_number, sort_order, title, description, location_name, latitude, longitude, meals, accommodation) VALUES
 (1,1,1,N'Hà Nội - Đà Nẵng',    N'Bay vào Đà Nẵng, nhận phòng, dạo biển Mỹ Khê',   N'Sân bay Đà Nẵng',      16.043900,108.199400,N'Trưa, Tối',       N'Khách sạn 4 sao'),
 (1,2,1,N'Bà Nà Hills',         N'Cáp treo Bà Nà, Cầu Vàng, Làng Pháp',            N'Bà Nà Hills',          15.997600,107.988000,N'Sáng, Trưa, Tối', N'Khách sạn 4 sao'),
 (1,3,1,N'Phố cổ Hội An',       N'Tham quan phố cổ, thả đèn hoa đăng',             N'Phố cổ Hội An',        15.880100,108.338000,N'Sáng, Trưa',      N'Khách sạn 4 sao'),
 (1,4,1,N'Đà Nẵng - Hà Nội',    N'Check-out, mua đặc sản, ra sân bay',             N'Cầu Rồng',             16.061100,108.227400,N'Sáng',            NULL),
 (2,1,1,N'Hà Nội - Phú Quốc',   N'Bay vào Phú Quốc, nhận phòng, tắm biển',         N'Bãi Sao',              10.056000,104.038000,N'Tối',             N'Resort 4 sao'),
 (2,2,1,N'Khám phá đảo',        N'Dinh Cậu, vui chơi VinWonders',                  N'VinWonders Phú Quốc',  10.337000,103.857000,N'Sáng, Trưa',      N'Resort 4 sao'),
 (2,3,1,N'Phú Quốc - Hà Nội',   N'Mua đặc sản, ra sân bay',                        N'Dinh Cậu',             10.219000,103.959000,N'Sáng',            NULL),
 (3,1,1,N'Hà Nội - Hạ Long',    N'Di chuyển đến Hạ Long, nhận phòng',              N'Bãi Cháy',             20.960000,107.045000,N'Trưa, Tối',       N'Khách sạn 4 sao'),
 (3,2,1,N'Du thuyền vịnh',      N'Du thuyền, thăm hang Sửng Sốt',                  N'Vịnh Hạ Long',         20.910000,107.184000,N'Sáng, Trưa, Tối', N'Khách sạn 4 sao'),
 (3,3,1,N'Yên Tử - Hà Nội',     N'Lên chùa Đồng Yên Tử, về Hà Nội',                N'Chùa Yên Tử',          21.146000,106.721000,N'Sáng, Trưa',      NULL),
 (4,1,1,N'Hà Nội - Sa Pa',      N'Xe giường nằm lên Sa Pa, dạo thị trấn',          N'Thị trấn Sa Pa',       22.336000,103.844000,N'Trưa, Tối',       N'Khách sạn 3 sao'),
 (4,2,1,N'Chinh phục Fansipan', N'Cáp treo lên đỉnh Fansipan',                     N'Fansipan',             22.303000,103.775000,N'Sáng, Trưa, Tối', N'Khách sạn 3 sao'),
 (4,3,1,N'Bản Cát Cát - về HN', N'Thăm bản Cát Cát, về Hà Nội',                    N'Bản Cát Cát',          22.329000,103.830000,N'Sáng, Trưa',      NULL),
 (5,1,1,N'Hà Nội - Nha Trang',  N'Bay vào Nha Trang, tự do tắm biển',              N'Biển Nha Trang',       12.239000,109.197000,N'Tối',             N'Khách sạn 4 sao'),
 (5,2,1,N'Vinpearl',            N'Cả ngày vui chơi tại Vinpearl',                  N'Vinpearl Nha Trang',   12.220000,109.230000,N'Sáng, Trưa, Tối', N'Khách sạn 4 sao'),
 (5,3,1,N'Tháp Bà - tắm bùn',   N'Tháp Bà Ponagar, tắm bùn khoáng',                N'Tháp Bà Ponagar',      12.266000,109.195000,N'Sáng, Trưa',      N'Khách sạn 4 sao'),
 (5,4,1,N'Nha Trang - Hà Nội',  N'Mua quà, ra sân bay',                            N'Chợ Đầm',              12.247000,109.191000,N'Sáng',            NULL),
 (6,1,1,N'Hà Nội - Đà Lạt',     N'Bay đến Đà Lạt, dạo hồ Xuân Hương',              N'Hồ Xuân Hương',        11.943000,108.442000,N'Tối',             N'Khách sạn 3 sao'),
 (6,2,1,N'Langbiang',           N'Núi Langbiang, thung lũng Tình Yêu',             N'Langbiang',            12.048000,108.440000,N'Sáng, Trưa',      N'Khách sạn 3 sao'),
 (6,3,1,N'Đà Lạt - Hà Nội',     N'Săn mây buổi sáng, ra sân bay',                  N'Thung lũng Tình Yêu',  11.977000,108.451000,N'Sáng',            NULL),
 (7,1,1,N'Hà Nội - Hà Giang',   N'Di chuyển lên Hà Giang',                         N'Thành phố Hà Giang',   22.823000,104.984000,N'Trưa, Tối',       N'Homestay'),
 (7,2,1,N'Cột cờ Lũng Cú',      N'Chinh phục cực Bắc Tổ quốc',                     N'Cột cờ Lũng Cú',       23.363000,105.315000,N'Sáng, Trưa, Tối', N'Homestay'),
 (7,3,1,N'Mã Pí Lèng',          N'Đèo Mã Pí Lèng, phố cổ Đồng Văn',                N'Đèo Mã Pí Lèng',       23.248000,105.417000,N'Sáng, Trưa, Tối', N'Homestay'),
 (7,4,1,N'Hà Giang - Hà Nội',   N'Về Hà Nội',                                      N'Phố cổ Đồng Văn',      23.279000,105.363000,N'Sáng',            NULL),
 (8,1,1,N'Di chuyển - nhận phòng',N'Di chuyển đến điểm đến, nhận phòng',           NULL,                    NULL,     NULL,      N'Tối',             N'Khách sạn 4 sao'),
 (8,2,1,N'Tham quan - tắm biển', N'Tham quan các điểm nổi bật',                    NULL,                    NULL,     NULL,      N'Sáng, Trưa, Tối', N'Khách sạn 4 sao'),
 (8,3,1,N'Mua sắm - trở về',    N'Mua đặc sản, ra sân bay',                        NULL,                    NULL,     NULL,      N'Sáng',            NULL);

-- BOOKING
INSERT INTO refund_policies(name, min_days_before, refund_percent, description) VALUES
 (N'Huỷ sớm',        15, 100, N'Huỷ trước 15 ngày: hoàn 100%'),
 (N'Huỷ trung bình',  7,  70, N'Huỷ trước 7-14 ngày: hoàn 70%'),
 (N'Huỷ sát ngày',    3,  30, N'Huỷ trước 3-6 ngày: hoàn 30%'),
 (N'Huỷ sát giờ',     0,   0, N'Huỷ trong vòng 2 ngày: không hoàn');

INSERT INTO bookings(booking_code, customer_id, tour_id, departure_id, tour_name, departure_date, num_adults, num_children, total_amount, status, payment_status, booking_source, note, created_by, created_at, expires_at, cancelled_at, cancel_reason, refund_percent) VALUES
 ('BK20260720-0001',2,1,13,N'Đà Nẵng - Hội An - Bà Nà 4N3Đ','2026-08-10',2,1,16180000,'Completed','Paid',            'Web',    NULL,            5,  '2026-07-20T09:30:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260815-0002',3,3,14,N'Hạ Long - Yên Tử 3N2Đ',         '2026-09-05',2,0, 7980000,'Completed','Paid',            'Web',    NULL,            6,  '2026-08-15T14:10:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260828-0003',4,4,15,N'Sa Pa - Fansipan 3N2Đ',         '2026-09-19',3,1,15870000,'Completed','Paid',            'Web',    NULL,            7,  '2026-08-28T08:45:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260915-0004',5,1, 1,N'Đà Nẵng - Hội An - Bà Nà 4N3Đ','2026-11-10',2,0,11980000,'Confirmed','Paid',            'Web',    NULL,            8,  '2026-09-15T10:00:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260918-0005',1,1, 1,N'Đà Nẵng - Hội An - Bà Nà 4N3Đ','2026-11-10',2,2,20380000,'Confirmed','Paid',            'Web',    N'Đi cùng 2 bé', 3,  '2026-09-18T19:20:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260920-0006',6,2, 3,N'Phú Quốc nghỉ dưỡng 3N2Đ',      '2026-11-20',2,1,17480000,'Confirmed','Paid',            'Web',    NULL,            9,  '2026-09-20T11:05:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260922-0007',7,3, 6,N'Hạ Long - Yên Tử 3N2Đ',         '2026-11-05',4,0,15960000,'Confirmed','Paid',            'Web',    N'Đoàn công ty', 10, '2026-09-22T16:40:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260930-0008',1,5,10,N'Nha Trang - Vinpearl 4N3Đ',     '2026-11-18',2,0,10980000,'Pending',  'Unpaid',          'Web',    NULL,            3,  '2026-09-30T21:15:00','2026-10-02T21:15:00',NULL,                NULL,                          NULL),
 ('BK20260925-0009',8,6,11,N'Đà Lạt lãng mạn 3N2Đ',          '2026-11-28',2,1,12880000,'Confirmed','Paid',            'Counter',N'Đặt tại quầy', 2,  '2026-09-25T09:00:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260910-0010',3,4, 8,N'Sa Pa - Fansipan 3N2Đ',         '2026-11-14',2,0, 8580000,'Cancelled','Refunded',        'Web',    NULL,            6,  '2026-09-10T13:30:00',NULL,                '2026-09-28T10:15:00',N'Thay đổi kế hoạch công việc',100),
 ('BK20260905-0011',4,3,16,N'Hạ Long - Yên Tử 3N2Đ',         '2026-10-12',2,0, 7980000,'Cancelled','PartiallyRefunded','Web',   NULL,            7,  '2026-09-05T15:50:00',NULL,                '2026-09-30T14:20:00',N'Có việc đột xuất của gia đình', 70),
 ('BK20261001-0012',6,2, 5,N'Phú Quốc nghỉ dưỡng 3N2Đ',      '2026-12-10',3,0,19470000,'Pending',  'Unpaid',          'Web',    NULL,            9,  '2026-10-01T08:10:00','2026-10-03T08:10:00',NULL,                NULL,                          NULL),
 ('BK20260927-0013',7,7,12,N'Hà Giang - Cao nguyên đá 4N3Đ', '2026-12-03',2,0,10380000,'Confirmed','Paid',            'Web',    NULL,            10, '2026-09-27T20:00:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260725-0014',5,1,13,N'Đà Nẵng - Hội An - Bà Nà 4N3Đ','2026-08-10',2,0,11980000,'Completed','Paid',            'Web',    NULL,            8,  '2026-07-25T12:00:00',NULL,                NULL,                 NULL,                          NULL),
 ('BK20260820-0015',6,3,14,N'Hạ Long - Yên Tử 3N2Đ',         '2026-09-05',3,1,14770000,'Completed','Paid',            'Web',    NULL,            9,  '2026-08-20T17:25:00',NULL,                NULL,                 NULL,                          NULL);

UPDATE b SET price_adult_snapshot = t.price_adult, price_child_snapshot = t.price_child FROM bookings b JOIN tours t ON t.id = b.tour_id;
UPDATE b SET return_date = d.return_date, meeting_point = d.meeting_point FROM bookings b JOIN tour_departures d ON d.id = b.departure_id;
UPDATE b SET contact_name = c.full_name, contact_phone = c.phone, contact_email = c.email FROM bookings b JOIN customers c ON c.id = b.customer_id;
UPDATE bookings SET confirmed_at = DATEADD(MINUTE, 5, created_at) WHERE payment_status <> 'Unpaid';

INSERT INTO booking_passengers(booking_id, full_name, passenger_type, gender, date_of_birth) VALUES
 (1, N'Phạm Minh Tuấn',   'Adult', 'Male',   '1990-03-12'), (1, N'Nguyễn Thu Thảo',  'Adult', 'Female', '1991-06-20'), (1, N'Phạm Gia Bảo',     'Child', 'Male',   '2018-04-09'),
 (4, N'Vũ Đức Anh',       'Adult', 'Male',   '1995-01-18'), (4, N'Trần Mai Linh',    'Adult', 'Female', '1996-08-03'),
 (5, N'Trần Thị Lan',     'Adult', 'Female', '1989-02-14'), (5, N'Nguyễn Văn Bình',  'Adult', 'Male',   '1987-10-29'), (5, N'Nguyễn Bảo An',    'Child', 'Female', '2017-05-11'), (5, N'Nguyễn Bảo Khang', 'Child', 'Male',   '2020-09-23'),
 (6, N'Đỗ Thu Trang',     'Adult', 'Female', '1993-09-30'), (6, N'Lê Quốc Việt',     'Adult', 'Male',   '1992-12-01'), (6, N'Lê Gia Hân',       'Child', 'Female', '2019-03-17');

INSERT INTO vouchers(booking_id, voucher_code, qr_payload, pdf_path, status, issued_at, print_count)
SELECT id, 'VC-' + SUBSTRING(booking_code, 3, 50), booking_code, N'/vouchers/VC-' + SUBSTRING(booking_code, 3, 50) + N'.pdf', CASE status WHEN 'Completed' THEN 'Used' WHEN 'Cancelled' THEN 'Cancelled' ELSE 'Active' END, DATEADD(MINUTE, 5, created_at), CASE WHEN status = 'Completed' THEN 1 ELSE 0 END FROM bookings WHERE payment_status <> 'Unpaid';

INSERT INTO booking_status_history(booking_id, old_status, new_status, changed_by, changed_at) VALUES
 (1,  NULL,       'Pending',   5, '2026-07-20T09:30:00'), (1,  'Pending',  'Confirmed', 5, '2026-07-20T09:36:00'), (1,  'Confirmed','Completed', 2, '2026-08-13T18:00:00'),
 (10, NULL,       'Pending',   6, '2026-09-10T13:30:00'), (10, 'Pending',  'Confirmed', 6, '2026-09-10T13:35:00'), (10, 'Confirmed','Cancelled', 2, '2026-09-29T09:00:00'),
 (11, NULL,       'Pending',   7, '2026-09-05T15:50:00'), (11, 'Pending',  'Confirmed', 7, '2026-09-05T15:55:00'), (11, 'Confirmed','Cancelled', 4, '2026-10-01T08:30:00'),
 (8,  NULL,       'Pending',   3, '2026-09-30T21:15:00');

INSERT INTO cancellation_requests(booking_id, requested_by, reason, days_before_departure, refund_percent, refund_amount, status, handled_by, handler_note, created_at, handled_at) VALUES
 (10, 6, N'Thay đổi kế hoạch công việc',  47, 100, 8580000, 'Completed', 2, N'Hoàn 100% theo chính sách', '2026-09-28T10:15:00', '2026-09-29T09:00:00'),
 (11, 7, N'Có việc đột xuất của gia đình', 12,  70, 5586000, 'Completed', 4, N'Hoàn 70% theo chính sách',  '2026-09-30T14:20:00', '2026-10-01T08:30:00');

-- PAYMENT
INSERT INTO invoices(invoice_no, booking_id, customer_id, amount, status, issued_at, due_at) VALUES
 ('INV20260720-0001', 1, 2, 16180000, 'Paid',     '2026-07-20T09:30:00', '2026-07-21T09:30:00'),
 ('INV20260815-0002', 2, 3,  7980000, 'Paid',     '2026-08-15T14:10:00', '2026-08-16T14:10:00'),
 ('INV20260828-0003', 3, 4, 15870000, 'Paid',     '2026-08-28T08:45:00', '2026-08-29T08:45:00'),
 ('INV20260915-0004', 4, 5, 11980000, 'Paid',     '2026-09-15T10:00:00', '2026-09-16T10:00:00'),
 ('INV20260918-0005', 5, 1, 20380000, 'Paid',     '2026-09-18T19:20:00', '2026-09-19T19:20:00'),
 ('INV20260920-0006', 6, 6, 17480000, 'Paid',     '2026-09-20T11:05:00', '2026-09-21T11:05:00'),
 ('INV20260922-0007', 7, 7, 15960000, 'Paid',     '2026-09-22T16:40:00', '2026-09-23T16:40:00'),
 ('INV20260930-0008', 8, 1, 10980000, 'Unpaid',   '2026-09-30T21:15:00', '2026-10-02T21:15:00'),
 ('INV20260925-0009', 9, 8, 12880000, 'Paid',     '2026-09-25T09:00:00', '2026-09-26T09:00:00'),
 ('INV20260910-0010',10, 3,  8580000, 'Refunded', '2026-09-10T13:30:00', '2026-09-11T13:30:00'),
 ('INV20260905-0011',11, 4,  7980000, 'Paid',     '2026-09-05T15:50:00', '2026-09-06T15:50:00'),
 ('INV20261001-0012',12, 6, 19470000, 'Unpaid',   '2026-10-01T08:10:00', '2026-10-03T08:10:00'),
 ('INV20260927-0013',13, 7, 10380000, 'Paid',     '2026-09-27T20:00:00', '2026-09-28T20:00:00'),
 ('INV20260725-0014',14, 5, 11980000, 'Paid',     '2026-07-25T12:00:00', '2026-07-26T12:00:00'),
 ('INV20260820-0015',15, 6, 14770000, 'Paid',     '2026-08-20T17:25:00', '2026-08-21T17:25:00');

INSERT INTO payments(invoice_id, method, amount, transaction_ref, status, received_by, paid_at) VALUES
 ( 1,'BankTransfer', 16180000,'FT26072000123', 'Success', NULL,'2026-07-20T09:34:00'),
 ( 2,'VNPay',         7980000,'VNP14938201',   'Success', NULL,'2026-08-15T14:12:00'),
 ( 3,'Momo',         15870000,'MM88120331',    'Success', NULL,'2026-08-28T08:50:00'),
 ( 4,'VNPay',        11980000,'VNP15511872',   'Success', NULL,'2026-09-15T10:03:00'),
 ( 5,'Card',         20380000,'CARD7731002',   'Success', NULL,'2026-09-18T19:25:00'),
 ( 6,'BankTransfer', 17480000,'FT26092000456', 'Success', NULL,'2026-09-20T11:30:00'),
 ( 7,'VNPay',        15960000,'VNP15702994',   'Success', NULL,'2026-09-22T16:45:00'),
 ( 9,'Cash',         12880000,NULL,            'Success', 2,   '2026-09-25T09:10:00'),
 (10,'VNPay',         8580000,'VNP15330128',   'Success', NULL,'2026-09-10T13:33:00'),
 (11,'Momo',          7980000,'MM88415520',    'Success', NULL,'2026-09-05T15:54:00'),
 (13,'Momo',         10380000,'MM88790014',    'Success', NULL,'2026-09-27T20:04:00'),
 ( 8,'VNPay',        10980000,'VNP15801777',   'Failed',  NULL, NULL),
 (14,'Card',         11980000,'CARD7612345',   'Success', NULL,'2026-07-25T12:05:00'),
 (15,'BankTransfer', 14770000,'FT26082000789', 'Success', NULL,'2026-08-20T17:30:00');

INSERT INTO refunds(payment_id, booking_id, amount, reason, refund_method, refund_transaction_ref, status, processed_by, requested_at, processed_at) VALUES
 (9,  10, 8580000, N'Huỷ trước 47 ngày - hoàn 100%', 'VNPay', 'RF-VNP-0001', 'Completed', 2, '2026-09-28T10:15:00', '2026-09-29T09:00:00'),
 (10, 11, 5586000, N'Huỷ trước 12 ngày - hoàn 70%',  'Momo',  'RF-MM-0002',  'Completed', 4, '2026-09-30T14:20:00', '2026-10-01T08:30:00');

-- REVIEW
INSERT INTO reviews(tour_id, booking_id, customer_id, rating, comment, status, reply, replied_by, replied_at, created_at) VALUES
 (1, 1,  2, 5, N'Lịch trình hợp lý, hướng dẫn viên nhiệt tình, Bà Nà rất đẹp.',   'Approved', N'Cảm ơn anh đã tin tưởng!', 2, '2026-08-15T09:00:00', '2026-08-14T20:10:00'),
 (3, 2,  3, 4, N'Du thuyền đẹp, đồ ăn ngon nhưng lịch Yên Tử hơi gấp.',            'Approved', N'Cảm ơn góp ý của chị.',    4, '2026-09-09T10:30:00', '2026-09-08T18:00:00'),
 (4, 3,  4, 5, N'Cáp treo Fansipan view tuyệt vời, khách sạn sạch sẽ.',            'Approved', NULL,                         NULL, NULL,                 '2026-09-23T21:45:00'),
 (1, 14, 5, 3, N'Tour ổn nhưng khách sạn hơi xa trung tâm Đà Nẵng.',               'Approved', N'Bên em sẽ lưu ý đổi chỗ.', 2, '2026-08-16T09:15:00', '2026-08-15T22:00:00'),
 (3, 15, 6, 2, N'Xe đón trễ gần một tiếng, mong công ty cải thiện.',               'Pending',  NULL,                         NULL, NULL,                 '2026-09-09T07:30:00');

-- ĐỒNG BỘ CUỐI CÙNG
UPDATE d SET booked_seats = ISNULL(s.seats, 0) FROM tour_departures d LEFT JOIN (SELECT departure_id, SUM(num_adults + num_children) AS seats FROM bookings WHERE status IN ('Pending','Confirmed','Completed') GROUP BY departure_id) s ON s.departure_id = d.id;
UPDATE tour_departures SET status = 'Closed' WHERE id IN (13, 14, 15);
UPDATE t SET rating_avg = r.rating_avg, rating_count = r.rating_count FROM tours t JOIN vw_tour_rating r ON r.tour_id = t.id;

EXEC sp_sync_fact_bookings;
GO


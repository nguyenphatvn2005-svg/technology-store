/* ==========================================================
   TECHNOVA DATABASE - CLEAN DEMO DATA
   Chỉ nhập 1 sản phẩm: iPhone 17e
   Dạng dữ liệu tương ứng với object JS đã làm sạch:
   - products: thông tin chung
   - product_storages: phiên bản bộ nhớ / RAM / giá
   - product_colors: màu sắc + ảnh đại diện theo màu
   - product_color_images: gallery ảnh theo từng màu
   - product_spec_groups + product_spec_items: thông số kỹ thuật động
   - product_reviews: đánh giá sản phẩm
   ========================================================== */

IF DB_ID(N'Technova') IS NOT NULL
BEGIN
    ALTER DATABASE Technova SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Technova;
END;
GO

CREATE DATABASE Technova;
GO

USE Technova;
GO

/* ==========================================================
   1. BẢNG SẢN PHẨM CHÍNH
   ========================================================== */

CREATE TABLE products (
    id INT PRIMARY KEY IDENTITY(1,1),

    name NVARCHAR(255) NOT NULL,
    category NVARCHAR(50) NOT NULL,
    brand NVARCHAR(100) NOT NULL,
    description NVARCHAR(MAX),

    default_storage_order INT DEFAULT 1,
    default_color_order INT DEFAULT 1,

    old_price_text NVARCHAR(50),
    old_price_number INT,
    discount NVARCHAR(20),
    has_discount BIT DEFAULT 0,

    rating DECIMAL(2,1) DEFAULT 0,
    sold INT DEFAULT 0,

    is_flash_sale BIT DEFAULT 0,
    is_featured BIT DEFAULT 0,
    is_new BIT DEFAULT 0,

    technical_image NVARCHAR(500),

    created_at DATETIME DEFAULT GETDATE(),
    updated_at DATETIME NULL
);
GO

/* ==========================================================
   2. PHIÊN BẢN DUNG LƯỢNG / RAM / GIÁ
   ========================================================== */

CREATE TABLE product_storages (
    id INT PRIMARY KEY IDENTITY(1,1),

    product_id INT NOT NULL,
    storage NVARCHAR(50) NOT NULL,
    ram NVARCHAR(50),

    price_text NVARCHAR(50) NOT NULL,
    price_number INT NOT NULL,

    display_order INT DEFAULT 1,

    CONSTRAINT fk_storage_product
        FOREIGN KEY (product_id) REFERENCES products(id)
        ON DELETE CASCADE,

    CONSTRAINT uq_product_storage
        UNIQUE (product_id, storage)
);
GO

/* ==========================================================
   3. MÀU SẮC
   ========================================================== */

CREATE TABLE product_colors (
    id INT PRIMARY KEY IDENTITY(1,1),

    product_id INT NOT NULL,
    color_name NVARCHAR(100) NOT NULL,
    color_code NVARCHAR(20) NOT NULL,
    main_image NVARCHAR(500) NOT NULL,

    display_order INT DEFAULT 1,

    CONSTRAINT fk_color_product
        FOREIGN KEY (product_id) REFERENCES products(id)
        ON DELETE CASCADE,

    CONSTRAINT uq_product_color
        UNIQUE (product_id, color_name)
);
GO

/* ==========================================================
   4. GALLERY ẢNH THEO MÀU
   ========================================================== */

CREATE TABLE product_color_images (
    id INT PRIMARY KEY IDENTITY(1,1),

    product_id INT NOT NULL,
    color_id INT NOT NULL,

    image_url NVARCHAR(500) NOT NULL,
    display_order INT DEFAULT 1,

    CONSTRAINT fk_color_image_product
        FOREIGN KEY (product_id) REFERENCES products(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_color_image_color
        FOREIGN KEY (color_id) REFERENCES product_colors(id)
);
GO

/* ==========================================================
   5. NHÓM THÔNG SỐ KỸ THUẬT
   ========================================================== */

CREATE TABLE product_spec_groups (
    id INT PRIMARY KEY IDENTITY(1,1),

    product_id INT NOT NULL,
    title NVARCHAR(255) NOT NULL,
    display_order INT DEFAULT 1,

    CONSTRAINT fk_spec_group_product
        FOREIGN KEY (product_id) REFERENCES products(id)
        ON DELETE CASCADE
);
GO

/* ==========================================================
   6. DÒNG THÔNG SỐ KỸ THUẬT
   value có thể chứa {ram}, {storage} để thay động theo phiên bản
   ========================================================== */

CREATE TABLE product_spec_items (
    id INT PRIMARY KEY IDENTITY(1,1),

    group_id INT NOT NULL,
    label NVARCHAR(255) NOT NULL,
    value NVARCHAR(MAX) NOT NULL,
    display_order INT DEFAULT 1,

    CONSTRAINT fk_spec_item_group
        FOREIGN KEY (group_id) REFERENCES product_spec_groups(id)
        ON DELETE CASCADE
);
GO

/* ==========================================================
   7. ĐÁNH GIÁ SẢN PHẨM
   Bản demo dùng reviewer_name, chưa bắt buộc phải có accounts.
   Sau này có đăng nhập thì thêm account_id sau.
   ========================================================== */

CREATE TABLE product_reviews (
    id INT PRIMARY KEY IDENTITY(1,1),

    product_id INT NOT NULL,
    reviewer_name NVARCHAR(255) NOT NULL,
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment NVARCHAR(MAX),
    created_at DATETIME DEFAULT GETDATE(),

    CONSTRAINT fk_review_product
        FOREIGN KEY (product_id) REFERENCES products(id)
        ON DELETE CASCADE
);
GO

/* ==========================================================
   8. VIEW GỢI Ý CHO API HIỂN THỊ CARD
   Lấy giá, ảnh, specs mặc định từ storage/màu đầu tiên.
   ========================================================== */

USE Technova;
GO

CREATE OR ALTER VIEW v_product_cards AS
SELECT
    p.id,
    p.name,
    p.category,
    p.brand,
    p.description,

    s.price_text AS price,
    s.price_number AS priceNumber,

    p.old_price_text AS oldPrice,
    p.discount,
    p.has_discount AS hasDiscount,

    c.main_image AS image,

    CONCAT(
        REPLACE(s.storage, ' ', ''),
        N', ',
        s.ram,
        N' RAM'
    ) AS specs,

    p.rating,
    p.sold,

    p.is_flash_sale AS isFlashSale,
    p.is_featured AS isFeatured,
    p.is_new AS isNew
FROM products p
LEFT JOIN product_storages s
    ON p.id = s.product_id
    AND s.display_order = p.default_storage_order
LEFT JOIN product_colors c
    ON p.id = c.product_id
    AND c.display_order = p.default_color_order;
GO
/* ==========================================================
   9. INSERT 1 SẢN PHẨM: iPhone 17e
   ========================================================== */

DECLARE @ProductId INT;
DECLARE @ColorPinkId INT;
DECLARE @ColorBlackId INT;
DECLARE @ColorWhiteId INT;
DECLARE @GroupId INT;

INSERT INTO products (
    name,
    category,
    brand,
    description,
    default_storage_order,
    default_color_order,
    old_price_text,
    old_price_number,
    discount,
    has_discount,
    rating,
    sold,
    is_flash_sale,
    is_featured,
    is_new,
    technical_image
)
VALUES (
    N'iPhone 17e',
    N'phone',
    N'Apple',
    N'Pro đỉnh cao.',
    1,
    1,
    N'39.000.000 đ',
    39000000,
    N'-10%',
    1,
    4.9,
    371,
    1,
    1,
    1,
    N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/342692/iphone-17e-pink-1-639095328411069989-750x500.jpg'
);

SET @ProductId = SCOPE_IDENTITY();

/* Phiên bản */

INSERT INTO product_storages (
    product_id,
    storage,
    ram,
    price_text,
    price_number,
    display_order
)
VALUES
    (@ProductId, N'256 GB', N'8 GB', N'34.990.000 đ', 34990000, 1),
    (@ProductId, N'512 GB', N'8 GB', N'39.990.000 đ', 39990000, 2),
    (@ProductId, N'1 TB',   N'8 GB', N'45.990.000 đ', 45990000, 3);

/* Màu sắc */

INSERT INTO product_colors (
    product_id,
    color_name,
    color_code,
    main_image,
    display_order
)
VALUES (
    @ProductId,
    N'Hồng',
    N'#ffc2e9',
    N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/342692/iphone-17e-pink-1-639095328411069989-750x500.jpg',
    1
);
SET @ColorPinkId = SCOPE_IDENTITY();

INSERT INTO product_colors (
    product_id,
    color_name,
    color_code,
    main_image,
    display_order
)
VALUES (
    @ProductId,
    N'Đen',
    N'#000000',
    N'images/iPhone_17e-2_2.webp',
    2
);
SET @ColorBlackId = SCOPE_IDENTITY();

INSERT INTO product_colors (
    product_id,
    color_name,
    color_code,
    main_image,
    display_order
)
VALUES (
    @ProductId,
    N'Trắng',
    N'#ffffff',
    N'images/iPhone_17e-2-2_2.webp',
    3
);
SET @ColorWhiteId = SCOPE_IDENTITY();

/* Gallery màu 1 */

INSERT INTO product_color_images (
    product_id,
    color_id,
    image_url,
    display_order
)
VALUES
    (@ProductId, @ColorPinkId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/342692/iphone-17e-pink-1-639095328411069989-750x500.jpg', 1),
    (@ProductId, @ColorPinkId, N'images/iphone-17e-pink1.jpg', 2),
    (@ProductId, @ColorPinkId, N'images/iphone-17e-pink2.jpg', 3),
    (@ProductId, @ColorPinkId, N'images/iphone-17e-pink3.jpg', 4);

/* Gallery màu 2 */

INSERT INTO product_color_images (
    product_id,
    color_id,
    image_url,
    display_order
)
VALUES
    (@ProductId, @ColorBlackId, N'images/iPhone_17e-2_2.webp', 1),
    (@ProductId, @ColorBlackId, N'images/iphone-17e-black-2-639081454471266575-750x500.jpg', 2),
    (@ProductId, @ColorBlackId, N'images/iphone-17e-black-3-639081454477150583-750x500.jpg', 3),
    (@ProductId, @ColorBlackId, N'images/iphone-17e-black1.jpg', 4);

/* Gallery màu 3 */

INSERT INTO product_color_images (
    product_id,
    color_id,
    image_url,
    display_order
)
VALUES
    (@ProductId, @ColorWhiteId, N'images/iPhone_17e-2-2_2.webp', 1);

/* ==========================================================
   THÔNG SỐ KỸ THUẬT
   ========================================================== */

/* Màn hình */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Màn hình', 1);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Kích thước màn hình', N'6.1 inch', 1),
    (@GroupId, N'Công nghệ màn hình', N'Super Retina XDR OLED', 2),
    (@GroupId, N'Độ phân giải', N'2532 x 1170 pixels', 3),
    (@GroupId, N'Tính năng màn hình', N'HDR10, Dolby Vision, Always-on display', 4),
    (@GroupId, N'Tần số quét', N'120Hz', 5),
    (@GroupId, N'Kiểu màn hình', N'IPS LCD', 6);

/* Camera */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Camera', 2);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Camera sau', N'12MP, chống rung quang học OIS', 1),
    (@GroupId, N'Camera trước', N'12MP, khẩu độ f/1.9', 2),
    (@GroupId, N'Quay video', N'4K@30fps, Full HD 1080p', 3),
    (@GroupId, N'Tính năng camera', N'HDR, lấy nét tự động, panorama, chống rung điện tử', 4);

/* Vi xử lý & đồ họa */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Vi xử lý & đồ họa', 3);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Chipset', N'Apple A15 Bionic', 1),
    (@GroupId, N'GPU', N'Apple GPU', 2);

/* Giao tiếp & kết nối */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Giao tiếp & kết nối', 4);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Công nghệ NFC', N'Không', 1),
    (@GroupId, N'Thẻ SIM', N'1 Nano-SIM', 2),
    (@GroupId, N'GPS', N'A-GPS, GLONASS', 3);

/* RAM & Bộ nhớ */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'RAM & Bộ nhớ', 5);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'RAM', N'{ram}', 1),
    (@GroupId, N'Bộ nhớ trong', N'{storage}', 2);

/* Hệ điều hành */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Hệ điều hành', 6);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Hệ điều hành', N'iOS 10', 1);

/* Kích thước & trọng lượng */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Kích thước & trọng lượng', 7);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Kích thước', N'138.3 x 67.1 x 7.1 mm', 1),
    (@GroupId, N'Trọng lượng', N'138 g', 2);

/* Kháng nước */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Kháng nước', 8);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Chỉ số kháng nước', N'IP68', 1);

/* Pin & sạc */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Pin & sạc', 9);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Dung lượng pin', N'5960 mAh', 1),
    (@GroupId, N'Công nghệ sạc', N'Sạc tiêu chuẩn 100W', 2);

/* Cảm biến & tính năng đặc biệt */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Cảm biến & tính năng đặc biệt', 10);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Cảm biến', N'Cảm biến vân tay, cảm biến gia tốc, cảm biến tiệm cận, cảm biến ánh sáng, la bàn, con quay hồi chuyển', 1),
    (@GroupId, N'Tính năng đặc biệt', N'Mở khóa nhanh, quay video 4K, chống rung quang học, thiết kế nhỏ gọn, kháng nước kháng bụi', 2),
    (@GroupId, N'Cổng sạc', N'Lightning', 3);

/* Kết nối */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Kết nối', 11);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Tương thích mạng', N'4G LTE', 1),
    (@GroupId, N'Công nghệ Wifi', N'Wi-Fi 5', 2),
    (@GroupId, N'Bluetooth', N'Bluetooth 4.2', 3),
    (@GroupId, N'Thẻ nhớ', N'Không hỗ trợ', 4);

/* Thiết kế & hoàn thiện */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Thiết kế & hoàn thiện', 12);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Vật liệu khung', N'Khung nhôm nguyên khối', 1),
    (@GroupId, N'Mặt lưng', N'Nhôm', 2);

/* Thông tin chung */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Thông tin chung', 13);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Thời điểm ra mắt', N'2016-09-16', 1);

/* Đánh giá */

INSERT INTO product_reviews (
    product_id,
    reviewer_name,
    rating,
    comment
)
VALUES
    (@ProductId, N'Phúc Nguyễn', 1, N'Máy chơi game chưa ổn định, đôi lúc bị drop FPS.'),
    (@ProductId, N'Cường Văn Nguyễn', 5, N'Máy dùng khá mượt, thiết kế đẹp, đáng mua.'),
    (@ProductId, N'Luân Hồng', 5, N'Giao diện đẹp, chức năng ổn, trải nghiệm tốt.'),
    (@ProductId, N'Nguyễn Phát', 5, N'Sản phẩm tốt, phù hợp với nhu cầu sử dụng hằng ngày.');
GO


/* ==========================================================
   SẢN PHẨM 2: Samsung Galaxy S26 Ultra
   ========================================================== */

DECLARE @ProductId INT;
DECLARE @ColorBlackId INT;
DECLARE @ColorBlueId INT;
DECLARE @ColorPurpleId INT;
DECLARE @GroupId INT;

INSERT INTO products (
    name,
    category,
    brand,
    description,
    default_storage_order,
    default_color_order,
    old_price_text,
    old_price_number,
    discount,
    has_discount,
    rating,
    sold,
    is_flash_sale,
    is_featured,
    is_new,
    technical_image
)
VALUES (
    N'Samsung Galaxy S26 Ultra',
    N'phone',
    N'Samsung',
    N'Camera đẳng cấp, AI thông minh.',
    1,
    1,
    N'34.990.000 đ',
    34990000,
    N'-14%',
    1,
    4.8,
    245,
    0,
    1,
    1,
    N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-black-1-639077237590341810-750x500.jpg'
);

SET @ProductId = SCOPE_IDENTITY();


/* Phiên bản */

INSERT INTO product_storages (
    product_id,
    storage,
    ram,
    price_text,
    price_number,
    display_order
)
VALUES
    (@ProductId, N'256 GB', N'12 GB', N'29.990.000 đ', 29990000, 1),
    (@ProductId, N'512 GB', N'12 GB', N'34.990.000 đ', 34990000, 2),
    (@ProductId, N'1 TB',   N'12 GB', N'39.990.000 đ', 39990000, 3);


/* Màu sắc */

INSERT INTO product_colors (
    product_id,
    color_name,
    color_code,
    main_image,
    display_order
)
VALUES (
    @ProductId,
    N'Đen',
    N'#000000',
    N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-black-1-639077237590341810-750x500.jpg',
    1
);
SET @ColorBlackId = SCOPE_IDENTITY();

INSERT INTO product_colors (
    product_id,
    color_name,
    color_code,
    main_image,
    display_order
)
VALUES (
    @ProductId,
    N'Xanh Dương',
    N'#037dff',
    N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-blue-1-639088370570898166-750x500.jpg',
    2
);
SET @ColorBlueId = SCOPE_IDENTITY();

INSERT INTO product_colors (
    product_id,
    color_name,
    color_code,
    main_image,
    display_order
)
VALUES (
    @ProductId,
    N'Tím',
    N'#91008a',
    N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-purple-1-639077237804750607-750x500.jpg',
    3
);
SET @ColorPurpleId = SCOPE_IDENTITY();


/* Gallery màu Đen */

INSERT INTO product_color_images (
    product_id,
    color_id,
    image_url,
    display_order
)
VALUES
    (@ProductId, @ColorBlackId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-black-1-639077237590341810-750x500.jpg', 1),
    (@ProductId, @ColorBlackId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-black-2-639077237596234058-750x500.jpg', 2),
    (@ProductId, @ColorBlackId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-black-4-639077237610396757-750x500.jpg', 3);


/* Gallery màu Xanh */

INSERT INTO product_color_images (
    product_id,
    color_id,
    image_url,
    display_order
)
VALUES
    (@ProductId, @ColorBlueId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-blue-1-639088370570898166-750x500.jpg', 1),
    (@ProductId, @ColorBlueId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-blue-2-639088370576908374-750x500.jpg', 2),
    (@ProductId, @ColorBlueId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-blue-3-639088370583450228-750x500.jpg', 3);


/* Gallery màu Tím */

INSERT INTO product_color_images (
    product_id,
    color_id,
    image_url,
    display_order
)
VALUES
    (@ProductId, @ColorPurpleId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-purple-1-639077237804750607-750x500.jpg', 1),
    (@ProductId, @ColorPurpleId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-purple-2-639077237814121787-750x500.jpg', 2),
    (@ProductId, @ColorPurpleId, N'https://cdnv2.tgdd.vn/mwg-static/tgdd/Products/Images/42/361951/samsung-galaxy-s26-ultra-purple-4-639077237827349172-750x500.jpg', 3);


/* ==========================================================
   THÔNG SỐ KỸ THUẬT
   ========================================================== */

/* Màn hình */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Màn hình', 1);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Kích thước màn hình', N'6.9 inch', 1),
    (@GroupId, N'Công nghệ màn hình', N'Dynamic AMOLED 2X', 2),
    (@GroupId, N'Độ phân giải', N'3120 x 1440 pixels', 3),
    (@GroupId, N'Tần số quét', N'120Hz', 4);


/* Camera */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Camera', 2);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Camera sau', N'200MP + 50MP + 12MP', 1),
    (@GroupId, N'Camera trước', N'12MP', 2),
    (@GroupId, N'Quay video', N'8K, 4K, Full HD', 3);


/* Vi xử lý & đồ họa */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Vi xử lý & đồ họa', 3);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Chipset', N'Snapdragon 8 Elite', 1),
    (@GroupId, N'GPU', N'Adreno GPU', 2);


/* RAM & Bộ nhớ */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'RAM & Bộ nhớ', 4);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'RAM', N'{ram}', 1),
    (@GroupId, N'Bộ nhớ trong', N'{storage}', 2);


/* Pin & sạc */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Pin & sạc', 5);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Dung lượng pin', N'5000 mAh', 1),
    (@GroupId, N'Công nghệ sạc', N'Sạc nhanh 45W', 2);


/* Kết nối */
INSERT INTO product_spec_groups (product_id, title, display_order)
VALUES (@ProductId, N'Kết nối', 6);
SET @GroupId = SCOPE_IDENTITY();

INSERT INTO product_spec_items (group_id, label, value, display_order)
VALUES
    (@GroupId, N'Tương thích mạng', N'5G', 1),
    (@GroupId, N'Công nghệ Wifi', N'Wi-Fi 7', 2),
    (@GroupId, N'Bluetooth', N'Bluetooth 5.4', 3);


/* Đánh giá */

INSERT INTO product_reviews (
    product_id,
    reviewer_name,
    rating,
    comment
)
VALUES
    (@ProductId, N'Minh Khang', 5, N'Máy đẹp, màn hình sắc nét, hiệu năng mạnh.'),
    (@ProductId, N'Thanh Tùng', 4, N'Camera tốt, pin ổn, giá hơi cao.'),
    (@ProductId, N'Hoàng Nam', 5, N'Dùng rất mượt, đáng tiền.');

GO
/* ==========================================================
   10. KIỂM TRA DỮ LIỆU
   ========================================================== */

SELECT * FROM products;
SELECT * FROM product_storages;
SELECT * FROM product_colors;
SELECT * FROM product_color_images;
SELECT * FROM product_spec_groups;
SELECT * FROM product_spec_items;
SELECT * FROM product_reviews;
SELECT * FROM v_product_cards;
GO
SELECT @@SERVERNAME AS server_name;
SELECT name
FROM sys.databases;
SELECT id, name, category, brand, is_flash_sale
FROM products;
DELETE FROM product_reviews;
DELETE FROM product_spec_items;
DELETE FROM product_spec_groups;
DELETE FROM product_color_images;
DELETE FROM product_colors;
DELETE FROM product_storages;
DELETE FROM products;

USE Technova;
GO

SELECT id, name, brand, category
FROM products
ORDER BY id;
SELECT id, name FROM products;

USE Technova;
GO

DROP VIEW IF EXISTS v_product_cards;
GO

SELECT id, name, brand
FROM products;

SELECT product_id, storage, price_text
FROM product_storages;

SELECT product_id, color_name, main_image
FROM product_colors;

SELECT *
FROM v_product_cards;

USE master;
GO

ALTER DATABASE Technova SET MULTI_USER WITH ROLLBACK IMMEDIATE;
GO
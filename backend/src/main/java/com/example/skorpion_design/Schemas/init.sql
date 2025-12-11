-- ==========================================
-- 1. USERS & IDENTITY MODULE
-- ==========================================

CREATE TABLE IF NOT EXISTS users (
    id BIGSERIAL PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    username VARCHAR(50),
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'USER', -- 'USER', 'ADMIN', 'ARTIST'
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ==========================================
-- 2. UNIFIED CATALOG MODULE (2D & 3D Support)
-- ==========================================

CREATE TABLE IF NOT EXISTS categories (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    parent_id BIGINT REFERENCES categories(id) -- Supports "Men > T-Shirts"
);

CREATE TABLE IF NOT EXISTS products (
    id BIGSERIAL PRIMARY KEY,
    category_id BIGINT REFERENCES categories(id),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    base_price DECIMAL(10, 2) NOT NULL,
    
    -- CONFIGURATION FLAGS
    is_customizable BOOLEAN DEFAULT FALSE, 

    -- 3D VIEWER SUPPORT
    -- If NULL, product is treated as 2D (Poster/Sticker).
    -- If SET (e.g., "tshirt.glb"), frontend loads the 3D Viewer.
    model_url VARCHAR(255), 
    
    -- PRINTING BOUNDARIES (For both 2D Canvas and 3D Calculation)
    printable_area_width_mm INT,
    printable_area_height_mm INT,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS product_variants (
    id BIGSERIAL PRIMARY KEY,
    product_id BIGINT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    sku VARCHAR(100) UNIQUE, 
    price DECIMAL(10, 2) NOT NULL,
    
    -- DISPLAY IMAGES
    -- For 2D items: The blank background (e.g., White Paper).
    -- For Ready-Made: The final product image.
    image_url VARCHAR(255),
    
    -- ATTRIBUTES (Size, Color, Material, Finish)
    -- Example: {"size": "L", "color": "#FF0000", "finish": "Matte"}
    attributes JSONB NOT NULL DEFAULT '{}'
);

-- ==========================================
-- 3. DESIGN ASSETS (The "Ink")
-- ==========================================

CREATE TABLE IF NOT EXISTS user_designs (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    image_url VARCHAR(255) NOT NULL, -- S3/Cloudinary URL
    name VARCHAR(100),
    is_public BOOLEAN DEFAULT FALSE, -- Private upload vs Marketplace item
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ==========================================
-- 4. INVENTORY MODULE
-- ==========================================

CREATE TABLE IF NOT EXISTS warehouses (
    id BIGSERIAL PRIMARY KEY,
    location_name VARCHAR(100) NOT NULL,
    address TEXT
);

CREATE TABLE IF NOT EXISTS stocks (
    id BIGSERIAL PRIMARY KEY,
    warehouse_id BIGINT NOT NULL REFERENCES warehouses(id),
    product_variant_id BIGINT NOT NULL REFERENCES product_variants(id),
    quantity INT NOT NULL DEFAULT 0,
    
    UNIQUE(warehouse_id, product_variant_id) -- Prevent duplicates
);

-- ==========================================
-- 5. SHOPPING CART (With Mockup Config)
-- ==========================================

CREATE TABLE IF NOT EXISTS carts (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cart_items (
    id BIGSERIAL PRIMARY KEY,
    cart_id BIGINT NOT NULL REFERENCES carts(id) ON DELETE CASCADE,
    
    -- The physical base item (e.g., "Red T-Shirt, Size L")
    product_variant_id BIGINT NOT NULL REFERENCES product_variants(id),
    
    -- The applied design (Optional. Null for ready-made items)
    user_design_id BIGINT REFERENCES user_designs(id),
    
    -- THE MOCKUP CONFIGURATION (2D Coordinates or 3D UVs)
    -- 2D Ex: {"type": "2D", "x": 100, "y": 50, "scale": 1.0}
    -- 3D Ex: {"type": "3D", "mesh": "front", "uv": {"u": 0.5, "v": 0.3}}
    print_configuration JSONB,
    
    quantity INT NOT NULL DEFAULT 1
);

-- ==========================================
-- 6. ORDERS (Finalized Data)
-- ==========================================

CREATE TABLE IF NOT EXISTS orders (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES users(id),
    total_amount DECIMAL(10, 2) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    shipping_address TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS order_items (
    id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    
    product_variant_id BIGINT NOT NULL REFERENCES product_variants(id),
    user_design_id BIGINT REFERENCES user_designs(id),
    print_configuration JSONB,
    
    quantity INT NOT NULL,
    price_at_purchase DECIMAL(10, 2) NOT NULL
);

-- ==========================================
-- 7. SUPPORT CHAT MODULE
-- ==========================================

CREATE TABLE IF NOT EXISTS support_tickets (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES users(id), -- Null if guest (identified by session/email)
    subject VARCHAR(255), -- "Problem with Order #123"
    status VARCHAR(50) NOT NULL DEFAULT 'OPEN', -- OPEN, IN_PROGRESS, CLOSED
    priority VARCHAR(20) DEFAULT 'LOW', -- LOW, HIGH
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS ticket_messages (
    id BIGSERIAL PRIMARY KEY,
    ticket_id BIGINT NOT NULL REFERENCES support_tickets(id) ON DELETE CASCADE,
    
    -- Who sent this specific message?
    -- If sender_id match ticket user_id -> It's the Customer
    -- If sender_id has ROLE_ADMIN -> It's Support Staff
    sender_id BIGINT REFERENCES users(id), 
    
    message_text TEXT NOT NULL,
    
    -- Useful for features like "File Upload" in chat
    attachment_url VARCHAR(255),
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ================================================================
-- BƯỚC 1: LÀM SẠCH DATABASE (XÓA CŨ TẠO MỚI)
-- ================================================================
DROP SCHEMA public CASCADE;
CREATE SCHEMA public;

-- Bật PostGIS (Nếu máy bạn không cài PostGIS, script sẽ báo lỗi ở các dòng GEOMETRY bên dưới)
CREATE EXTENSION IF NOT EXISTS postgis;

-- ================================================================
-- BƯỚC 2: TẠO CẤU TRÚC 15 BẢNG (THEO ĐÚNG PDF)
-- ================================================================

-- 1. Bảng Tòa nhà
CREATE TABLE buildings (
    building_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    total_floors INT DEFAULT 18,
    base_shape GEOMETRY(POLYGON, 4326) 
);

-- 2. Bảng Tầng
CREATE TABLE floors (
    floor_id SERIAL PRIMARY KEY,
    building_id INT REFERENCES buildings(building_id),
    floor_name VARCHAR(50),
    floor_number INT,
    base_elevation FLOAT, 
    ceiling_height FLOAT DEFAULT 3.2
);

-- 3. Bảng Căn hộ
CREATE TABLE apartments (
    apt_id SERIAL PRIMARY KEY,
    floor_id INT REFERENCES floors(floor_id),
    apt_code VARCHAR(20) UNIQUE,
    area FLOAT,
    type VARCHAR(20),
    price DECIMAL(15,2),
    status INT DEFAULT 0,
    beds INT,
    direction VARCHAR(50),
    image_url TEXT,
    shape GEOMETRY(POLYGON, 4326),
    extrude_h FLOAT DEFAULT 3.2,
    block_name VARCHAR(5)
);

-- 4. Bảng Tiện ích
CREATE TABLE amenities (
    amenity_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    shape GEOMETRY,
    elevation FLOAT,
    building_id INT REFERENCES buildings(building_id)
);

-- 5. Bảng Khu vực xe máy
CREATE TABLE parking_zones (
    zone_id SERIAL PRIMARY KEY,
    zone_name VARCHAR(50),
    capacity INT,
    current_count INT DEFAULT 0,
    shape GEOMETRY(POLYGON, 4326),
    building_id INT REFERENCES buildings(building_id)
);

-- 6. Bảng Ô đậu xe ô tô
CREATE TABLE parking_slots (
    slot_id SERIAL PRIMARY KEY,
    slot_code VARCHAR(20),
    status INT DEFAULT 0,
    shape GEOMETRY(POLYGON, 4326),
    zone_id INT REFERENCES parking_zones(zone_id)
);

-- 7. Bảng Phương tiện
CREATE TABLE vehicles (
    vehicle_id SERIAL PRIMARY KEY,
    license_plate VARCHAR(20),
    type VARCHAR(20),
    apt_id INT REFERENCES apartments(apt_id),
    slot_id INT REFERENCES parking_slots(slot_id)
);

-- 8. Bảng Cư dân
CREATE TABLE residents (
    res_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    identity_card VARCHAR(20),
    email VARCHAR(100)
);

-- 9. Bảng Hợp đồng
CREATE TABLE contracts (
    contract_id SERIAL PRIMARY KEY,
    apt_id INT REFERENCES apartments(apt_id),
    res_id INT REFERENCES residents(res_id),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20) DEFAULT 'Active'
);

-- 10. Bảng Tài khoản (QUAN TRỌNG ĐỂ LOGIN)
CREATE TABLE accounts (
    account_id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(50) NOT NULL,
    role VARCHAR(20), 
    res_id INT REFERENCES residents(res_id)
);

-- 11. Bảng Dịch vụ
CREATE TABLE services (
    service_id SERIAL PRIMARY KEY,
    name VARCHAR(50),
    unit_price DECIMAL(10,2)
);

-- 12. Bảng Hóa đơn
CREATE TABLE invoices (
    invoice_id SERIAL PRIMARY KEY,
    contract_id INT REFERENCES contracts(contract_id),
    month VARCHAR(10),
    total_amount DECIMAL(15,2),
    is_paid BOOLEAN DEFAULT FALSE
);

-- 13. Chi tiết hóa đơn
CREATE TABLE invoice_details (
    detail_id SERIAL PRIMARY KEY,
    invoice_id INT REFERENCES invoices(invoice_id),
    service_id INT REFERENCES services(service_id),
    usage_amount FLOAT,
    sub_total DECIMAL(15,2)
);

-- 14. Bảng Yêu cầu / Sự cố
CREATE TABLE requests (
    request_id SERIAL PRIMARY KEY,
    apt_id INT REFERENCES apartments(apt_id),
    content TEXT,
    location GEOMETRY(POINT, 4326),
    status VARCHAR(50) DEFAULT 'New'
);

-- 15. Bảng Nội thất
CREATE TABLE furniture (
    item_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    condition VARCHAR(50),
    apt_id INT REFERENCES apartments(apt_id)
);

-- ================================================================
-- BƯỚC 3: NẠP DỮ LIỆU MẪU (SEEDING)
-- ================================================================

-- 1. Tạo Tòa nhà
INSERT INTO buildings (name) VALUES ('Block A'), ('Block B');

-- 2. Tạo Tầng & Căn hộ
DO $$
DECLARE 
    b INT; f INT; floor_id_new INT; floor_name_text VARCHAR;
    i INT; status_val INT; block_char VARCHAR;
BEGIN
    FOR b IN 1..2 LOOP 
        block_char := CASE WHEN b=1 THEN 'A' ELSE 'B' END;
        
        FOR f IN 1..18 LOOP
            IF f <> 13 THEN
                -- Tạo Tầng
                floor_name_text := CASE WHEN f=1 THEN 'Trệt' ELSE 'Tầng ' || f END;
                INSERT INTO floors (building_id, floor_name, floor_number, base_elevation) 
                VALUES (b, floor_name_text, f, (f-1)*3.2)
                RETURNING floor_id INTO floor_id_new;

                -- Tạo Căn hộ
                FOR i IN 1..8 LOOP
                    status_val := floor(random()*2); 
                    
                    INSERT INTO apartments (floor_id, apt_code, area, type, price, status, beds, direction, image_url, block_name)
                    VALUES (
                        floor_id_new,
                        CONCAT(block_char, '.', f, '.', LPAD(i::text, 2, '0')), -- VD: A.5.01
                        60.0, 'Apartment', 7000000, status_val, 2, 'Đông Nam', './images/can-ho-2pn.jpg', block_char
                    );
                END LOOP;
            END IF;
        END LOOP;
    END LOOP;
END $$;

-- 3. Tạo Dữ liệu Đăng nhập (QUAN TRỌNG)
-- Admin
INSERT INTO accounts (username, password, role) VALUES ('admin', '123', 'admin');

-- Cư dân mẫu: Nguyễn Văn A
INSERT INTO residents (full_name, phone, identity_card, email) 
VALUES ('Nguyễn Văn A', '0909000111', '079123456789', 'a@gmail.com');

INSERT INTO accounts (username, password, role, res_id) 
VALUES ('cudana', '123', 'resident', 1);

-- Link cư dân với căn A.5.01
INSERT INTO contracts (apt_id, res_id, start_date, end_date, status)
VALUES (
    (SELECT apt_id FROM apartments WHERE apt_code='A.5.01'),
    1, '2024-01-01', '2025-01-01', 'Active'
);
-- Set căn A.5.01 thành Đã thuê
UPDATE apartments SET status = 1 WHERE apt_code='A.5.01';

-- Hóa đơn mẫu
INSERT INTO invoices (contract_id, month, total_amount, is_paid)
VALUES (1, '05/2024', 1500000, FALSE);

-- Kiểm tra kết quả
SELECT * FROM accounts;
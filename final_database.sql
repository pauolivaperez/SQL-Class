
-------------------------------------------------------------------------------
-- CORE TABLES
-------------------------------------------------------------------------------

CREATE TABLE borough (
    borough_id SMALLINT PRIMARY KEY,
    borough_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE neighborhood (
    neighborhood_id SERIAL PRIMARY KEY,
    borough_id SMALLINT NOT NULL,
    nta_code VARCHAR(10) NOT NULL UNIQUE,
    neighborhood_name VARCHAR(100) NOT NULL,
    CONSTRAINT neighborhood_borough_name_unique
        UNIQUE (borough_id, neighborhood_name),
    CONSTRAINT fk_neighborhood_borough
        FOREIGN KEY (borough_id)
        REFERENCES borough (borough_id)
);

CREATE TABLE property (
    property_id SERIAL PRIMARY KEY,
    borough_id SMALLINT NOT NULL,
    neighborhood_id INT NOT NULL,
    block INT NOT NULL,
    lot INT NOT NULL,
    address VARCHAR(200),
    zip_code VARCHAR(10),
    building_class_category VARCHAR(100) NOT NULL,
    tax_class_current VARCHAR(10) NOT NULL,
    building_class_current VARCHAR(10) NOT NULL,
    residential_units INT,
    commercial_units INT,
    total_units INT,
    land_square_feet NUMERIC(12,2),
    gross_square_feet NUMERIC(12,2),
    year_built SMALLINT,
    CONSTRAINT property_bbl_address_unique
        UNIQUE (borough_id, block, lot, address),
    CONSTRAINT fk_property_borough
        FOREIGN KEY (borough_id)
        REFERENCES borough (borough_id),
    CONSTRAINT fk_property_neighborhood
        FOREIGN KEY (neighborhood_id)
        REFERENCES neighborhood (neighborhood_id)
);

CREATE TABLE sale (
    sale_id SERIAL PRIMARY KEY,
    property_id INT NOT NULL,
    unique_key BIGINT NOT NULL UNIQUE,
    sale_date DATE NOT NULL,
    sale_price NUMERIC(14,2) NOT NULL,
    tax_class_at_sale VARCHAR(10) NOT NULL,
    building_class_at_sale VARCHAR(10) NOT NULL,
    CONSTRAINT fk_sale_property
        FOREIGN KEY (property_id)
        REFERENCES property (property_id)
        ON DELETE CASCADE
);

CREATE TABLE neighborhood_demographics (
    neighborhood_id INT NOT NULL,
    census_year SMALLINT NOT NULL,
    total_population INT NOT NULL,
    household_population INT NOT NULL,
    group_quarters_population INT NOT NULL,
    institutional_group_quarters_population INT NOT NULL,
    average_household_size NUMERIC(5,2),
    population_under_18 INT NOT NULL,
    hispanic_population INT NOT NULL,
    white_non_hispanic_population INT NOT NULL,
    black_non_hispanic_population INT NOT NULL,
    asian_non_hispanic_population INT NOT NULL,
    other_non_hispanic_population INT NOT NULL,
    two_or_more_non_hispanic_population INT NOT NULL,
    total_housing_units INT NOT NULL,
    occupied_housing_units INT NOT NULL,
    vacant_housing_units INT NOT NULL,
    PRIMARY KEY (neighborhood_id, census_year),
    CONSTRAINT fk_demographics_neighborhood
        FOREIGN KEY (neighborhood_id)
        REFERENCES neighborhood (neighborhood_id)
);

-------------------------------------------------------------------------------
-- DATA-QUALITY TABLE AND TRIGGERS
-------------------------------------------------------------------------------

CREATE TABLE flagged_sales (
    id SERIAL PRIMARY KEY,
    unique_key BIGINT NOT NULL,
    reason VARCHAR(200) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_flagged_sales_sale
        FOREIGN KEY (unique_key)
        REFERENCES sale (unique_key)
        ON DELETE CASCADE
);

CREATE OR REPLACE FUNCTION check_total_units()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.total_units IS NOT NULL
       AND NEW.residential_units IS NOT NULL
       AND NEW.commercial_units IS NOT NULL
       AND NEW.total_units <> NEW.residential_units + NEW.commercial_units THEN
        RAISE EXCEPTION
            'Total units must equal residential units plus commercial units';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_total_units
BEFORE INSERT OR UPDATE
ON property
FOR EACH ROW
EXECUTE FUNCTION check_total_units();

CREATE OR REPLACE FUNCTION review_sale_price()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.sale_price > 0 AND NEW.sale_price < 10000 THEN
        INSERT INTO flagged_sales (unique_key, reason)
        VALUES (
            NEW.unique_key,
            'Suspicious sale price: $' || NEW.sale_price
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER review_sale_price_trigger
AFTER INSERT OR UPDATE OF sale_price
ON sale
FOR EACH ROW
EXECUTE FUNCTION review_sale_price();

-------------------------------------------------------------------------------
-- GREEN SPACE
-------------------------------------------------------------------------------

CREATE TABLE green_space (
    green_space_id SERIAL PRIMARY KEY,
    borough_id SMALLINT NOT NULL,
    park_property_number VARCHAR(20) NOT NULL,
    park_name VARCHAR(200),
    acres NUMERIC(12,4),
    park_type VARCHAR(100),
    park_subcategory VARCHAR(100),
    waterfront VARCHAR(20),
    acquisition_date DATE,
    CONSTRAINT fk_green_space_borough
        FOREIGN KEY (borough_id)
        REFERENCES borough (borough_id),
    CONSTRAINT green_space_property_unique
        UNIQUE (park_property_number)
);

-------------------------------------------------------------------------------
-- SUBWAY STATIONS / COMPLEXES
-------------------------------------------------------------------------------

CREATE TABLE subway_station (
    station_complex_id INTEGER PRIMARY KEY,
    borough_id SMALLINT NOT NULL,
    station_name VARCHAR(200) NOT NULL,
    stations_in_complex SMALLINT,
    subway_lines VARCHAR(100),
    structure_type VARCHAR(100),
    latitude NUMERIC(9,6),
    longitude NUMERIC(9,6),
    ada_accessible SMALLINT,
    CONSTRAINT fk_subway_station_borough
        FOREIGN KEY (borough_id)
        REFERENCES borough (borough_id),
    CONSTRAINT chk_subway_ada
        CHECK (ada_accessible IN (0, 1, 2))
);







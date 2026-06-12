from flask import Flask, jsonify
from flask_cors import CORS
import pyodbc

app = Flask(__name__)
CORS(app)


# =========================
# SQL SERVER CONFIG
# =========================

DB_CONFIG = {
    "server": r"DESKTOP-THU75VC\SQLEXPRESS",
    "database": "Technova",
    "driver": "{ODBC Driver 17 for SQL Server}"
}


def get_connection():
    connection_string = (
        f"DRIVER={DB_CONFIG['driver']};"
        f"SERVER={DB_CONFIG['server']};"
        f"DATABASE={DB_CONFIG['database']};"
        "Trusted_Connection=yes;"
    )

    return pyodbc.connect(connection_string)


def format_price(price):
    return f"{int(price):,}".replace(",", ".") + " đ"


# =========================
# HOME TEST
# =========================

@app.route("/")
def home():
    return "Flask API Technova đang chạy!"
@app.route("/api/check-db")
def check_db():
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute("SELECT DB_NAME() AS database_name")
        row = cursor.fetchone()

        conn.close()

        return jsonify({
            "connected": True,
            "database": row.database_name
        })

    except Exception as error:
        return jsonify({
            "connected": False,
            "error": str(error)
        }), 500

# =========================
# GET ALL PRODUCTS
# =========================

@app.route("/api/products")
def get_products():
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute("""
            SELECT
                id,
                name,
                category,
                brand,
                description,
                old_price_text,
                old_price_number,
                discount,
                has_discount,
                rating,
                sold,
                technical_image,
                default_storage_order,
                default_color_order,
                is_flash_sale,
                is_featured,
                is_new
            FROM products
            ORDER BY id
        """)

        product_rows = cursor.fetchall()

        print("Số sản phẩm SQL trả về:", len(product_rows), flush=True)

        for row in product_rows:
            print(row.id, row.name, flush=True)

        products = []

        for row in product_rows:
            product_id = row.id

            # =========================
            # STORAGES
            # =========================

            cursor.execute("""
                SELECT
                    storage,
                    ram,
                    price_text,
                    price_number
                FROM product_storages
                WHERE product_id = ?
                ORDER BY display_order
            """, product_id)

            storage_rows = cursor.fetchall()

            storages = [
                {
                    "storage": storage.storage,
                    "ram": storage.ram,
                    "price": storage.price_text,
                    "priceNumber": int(storage.price_number)
                }
                for storage in storage_rows
            ]

            # =========================
            # COLORS + GALLERY
            # =========================

            cursor.execute("""
                SELECT
                    id,
                    color_name,
                    color_code,
                    main_image AS image
                FROM product_colors
                WHERE product_id = ?
                ORDER BY display_order
            """, product_id)

            color_rows = cursor.fetchall()
            colors = []

            for color in color_rows:
                cursor.execute("""
                    SELECT image_url AS image
                    FROM product_color_images
                    WHERE color_id = ?
                    ORDER BY display_order
                """, color.id)

                gallery_rows = cursor.fetchall()

                colors.append({
                    "name": color.color_name,
                    "code": color.color_code,
                    "image": color.image,
                    "gallery": [
                        gallery.image
                        for gallery in gallery_rows
                    ]
                })

            # =========================
            # FULL SPECIFICATIONS
            # =========================

            cursor.execute("""
                SELECT
                    id,
                    title
                FROM product_spec_groups
                WHERE product_id = ?
                ORDER BY display_order
            """, product_id)

            group_rows = cursor.fetchall()
            full_specifications = []

            for group in group_rows:
                cursor.execute("""
                    SELECT
                        label,
                        value
                    FROM product_spec_items
                    WHERE group_id = ?
                    ORDER BY display_order
                """, group.id)

                item_rows = cursor.fetchall()

                full_specifications.append({
                    "title": group.title,
                    "items": [
                        {
                            "label": item.label,
                            "value": item.value
                        }
                        for item in item_rows
                    ]
                })

            # =========================
            # REVIEWS
            # =========================

            cursor.execute("""
                SELECT
                    reviewer_name,
                    rating,
                    comment
                FROM product_reviews
                WHERE product_id = ?
                ORDER BY id
            """, product_id)

            review_rows = cursor.fetchall()

            reviews = [
                {
                    "user": review.reviewer_name,
                    "rating": review.rating,
                    "comment": review.comment
                }
                for review in review_rows
            ]

            # =========================
            # DEFAULT DATA
            # =========================

            default_storage_index = (row.default_storage_order or 1) - 1
            default_color_index = (row.default_color_order or 1) - 1

            default_storage = (
                storages[default_storage_index]
                if len(storages) > default_storage_index
                else None
            )

            default_color = (
                colors[default_color_index]
                if len(colors) > default_color_index
                else None
            )

            price = default_storage["price"] if default_storage else ""
            price_number = default_storage["priceNumber"] if default_storage else 0

            image = default_color["image"] if default_color else ""

            specs = []

            if default_storage:
                specs.append(default_storage["storage"].replace(" ", ""))

                if default_storage.get("ram"):
                    specs.append(default_storage["ram"] + " RAM")

            product = {
                "id": row.id,
                "name": row.name,
                "category": row.category,
                "brand": row.brand,
                "desc": row.description,

                "price": price,
                "priceNumber": price_number,
                "oldPrice": row.old_price_text or "",
                "discount": row.discount,
                "hasDiscount": bool(row.has_discount),

                "storages": storages,
                "colors": colors,
                "specs": specs,
                "fullSpecifications": full_specifications,

                "image": image,
                "technicalImage": row.technical_image,

                "rating": float(row.rating),
                "sold": row.sold,

                "reviews": reviews,

                "isFlashSale": bool(row.is_flash_sale),
                "isFeatured": bool(row.is_featured),
                "isNew": bool(row.is_new)
            }

            products.append(product)

        conn.close()

        return jsonify(products)

    except Exception as error:
        print("Lỗi API:", error, flush=True)

        return jsonify({
            "message": "Không thể lấy dữ liệu sản phẩm",
            "error": str(error)
        }), 500


# =========================
# START APP
# =========================

if __name__ == "__main__":
    app.run(debug=True)
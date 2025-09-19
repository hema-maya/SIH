import os
import hashlib
import numpy as np
from flask import Flask, request, jsonify
from flask_sqlalchemy import SQLAlchemy
from flask_cors import CORS
import tensorflow as tf
from werkzeug.utils import secure_filename
from PIL import Image
import PIL.ExifTags
import cv2  # ✅ OpenCV for leaf cropping

# ---------------- Flask Setup ----------------
app = Flask(__name__)
CORS(app)

app.config["SQLALCHEMY_DATABASE_URI"] = "sqlite:///ayush.db"
app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False
app.config["UPLOAD_FOLDER"] = "uploads"
os.makedirs(app.config["UPLOAD_FOLDER"], exist_ok=True)

db = SQLAlchemy(app)

# ---------------- Models ----------------
class User(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(120), unique=True, nullable=False)
    password = db.Column(db.String(120), nullable=False)
    role = db.Column(db.String(50), default="Farmer")

class HerbVerification(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey("user.id"), nullable=False)
    herb_label = db.Column(db.String(120))
    confidence = db.Column(db.Float)
    image_hash = db.Column(db.String(64), unique=True)
    image_path = db.Column(db.String(200))

class LabResult(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    lab_id = db.Column(db.Integer, db.ForeignKey("user.id"), nullable=False)
    herb_id = db.Column(db.Integer, db.ForeignKey("herb_verification.id"))
    outcome = db.Column(db.String(50))

class WarehouseEntry(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    warehouse_id = db.Column(db.Integer, db.ForeignKey("user.id"))
    product_name = db.Column(db.String(120))

class ManufacturerEntry(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    manufacturer_id = db.Column(db.Integer, db.ForeignKey("user.id"))
    product_used = db.Column(db.String(120))

class RetailEntry(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    retail_id = db.Column(db.Integer, db.ForeignKey("user.id"))
    product_name = db.Column(db.String(120))

class ConsumerPurchase(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    consumer_id = db.Column(db.Integer, db.ForeignKey("user.id"))
    product_name = db.Column(db.String(120))

# ---------------- Load AI Model ----------------
MODEL_PATH = "medicinal_plants_model.tflite"
LABELS_PATH = "labels.txt"

interpreter = tf.lite.Interpreter(model_path=MODEL_PATH)
interpreter.allocate_tensors()

with open(LABELS_PATH, "r") as f:
    labels = [line.strip() for line in f.readlines()]

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

# ---------------- Helpers ----------------
def preprocess_leaf(file_path):
    """Detect and crop leaf region before feeding to TFLite"""
    img = cv2.imread(file_path)

    if img is None:
        return file_path  # fallback if OpenCV can't read

    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    mask = cv2.inRange(hsv, (25, 40, 40), (85, 255, 255))  # green mask

    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if contours:
        x, y, w, h = cv2.boundingRect(max(contours, key=cv2.contourArea))
        cropped = img[y:y+h, x:x+w]
        cropped_path = file_path  # overwrite same file
        cv2.imwrite(cropped_path, cropped)
        return cropped_path

    return file_path

def preprocess_image(file_path):
    img = tf.keras.preprocessing.image.load_img(file_path, target_size=(224, 224))
    img_array = tf.keras.preprocessing.image.img_to_array(img) / 255.0
    return np.expand_dims(img_array, axis=0).astype(np.float32)

def predict_image(file_path):
    # Crop to leaf first
    file_path = preprocess_leaf(file_path)

    input_data = preprocess_image(file_path)
    interpreter.set_tensor(input_details[0]["index"], input_data)
    interpreter.invoke()
    output_data = interpreter.get_tensor(output_details[0]["index"])
    pred_idx = np.argmax(output_data)
    confidence = float(output_data[0][pred_idx])
    return labels[pred_idx], confidence

def compute_hash(file_path):
    with open(file_path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()

def is_suspicious(image_path):
    """Check if image looks AI-generated instead of camera photo"""
    try:
        img = Image.open(image_path)
        exif_data = img._getexif()

        camera_tags = ['Make', 'Model', 'DateTimeOriginal', 'FNumber', 'ExposureTime']
        if exif_data:
            exif_tags = {PIL.ExifTags.TAGS.get(tag, tag): value for tag, value in exif_data.items()}
            found_tags = [tag for tag in camera_tags if tag in exif_tags]
            if len(found_tags) >= 1:
                return False  # Likely real photo

        size = os.path.getsize(image_path)
        width, height = img.size
        if size < 100e3 or width > 10000 or height > 10000:
            return True

        return False
    except Exception as e:
        print(f"Suspicion check error: {e}")
        return True

# ---------------- Routes ----------------
@app.route("/signup", methods=["POST"])
def signup():
    data = request.json
    username, password, role = data.get("username"), data.get("password"), data.get("role", "Farmer")

    if not username or not password:
        return jsonify({"status": "fail", "message": "Missing username or password"}), 400

    if User.query.filter_by(username=username).first():
        return jsonify({"status": "fail", "message": "User already exists"}), 400

    user = User(username=username, password=password, role=role)
    db.session.add(user)
    db.session.commit()

    return jsonify({"status": "success", "user_id": user.id, "role": role, "message": "User registered"})

@app.route("/login", methods=["POST"])
def login():
    data = request.json
    username, password = data.get("username"), data.get("password")
    user = User.query.filter_by(username=username, password=password).first()
    if not user:
        return jsonify({"status": "fail", "message": "Invalid credentials"}), 401
    return jsonify({"status": "success", "user_id": user.id, "role": user.role, "message": "Login successful"})

# -------- FARMER Upload --------
@app.route("/verify", methods=["POST"])
def verify():
    user_id = request.form.get("user_id")
    if "file" not in request.files:
        return jsonify({"error": "No file uploaded"}), 400

    file = request.files["file"]
    filename = secure_filename(file.filename)
    file_path = os.path.join(app.config["UPLOAD_FOLDER"], filename)
    file.save(file_path)

    # Step 1: Prevent duplicate uploads
    img_hash = compute_hash(file_path)
    if HerbVerification.query.filter_by(image_hash=img_hash).first():
        return jsonify({"status": "fail", "message": "Duplicate image detected"}), 400

    # Step 2: Detect suspicious (AI-generated)
    if is_suspicious(file_path):
        return jsonify({"status": "fail", "message": "Image looks suspicious (likely AI-generated). Rejected."}), 400

    # Step 3: Run AI classifier
    label, confidence = predict_image(file_path)

    if confidence * 100 >= 80.0:
        record = HerbVerification(user_id=user_id, herb_label=label,
                                  confidence=confidence, image_hash=img_hash,
                                  image_path=file_path)
        db.session.add(record)
        db.session.commit()
        return jsonify({"status": "success", "label": label, "confidence": confidence,
                        "hash": img_hash, "farmer_id": user_id, "message": "Stored in DB"})

    return jsonify({"status": "fail", "label": label, "confidence": confidence,
                    "message": "Confidence too low, not stored"})

# -------- COLLECTOR --------
@app.route("/collector/requests", methods=["GET"])
def collector_requests():
    records = HerbVerification.query.all()
    return jsonify([
        {"id": r.id, "farmer_id": r.user_id, "label": r.herb_label,
         "confidence": r.confidence, "hash": r.image_hash, "image": r.image_path}
        for r in records
    ])

# -------- LAB --------
@app.route("/lab/verify", methods=["POST"])
def lab_verify():
    data = request.json
    lab_id, herb_id, outcome = data.get("lab_id"), data.get("herb_id"), data.get("outcome")
    record = LabResult(lab_id=lab_id, herb_id=herb_id, outcome=outcome)
    db.session.add(record)
    db.session.commit()
    return jsonify({"status": "success", "message": f"Herb marked as {outcome}"})

# -------- WAREHOUSE --------
@app.route("/warehouse/store", methods=["POST"])
def warehouse_store():
    data = request.json
    w = WarehouseEntry(warehouse_id=data.get("warehouse_id"), product_name=data.get("product_name"))
    db.session.add(w)
    db.session.commit()
    return jsonify({"status": "success", "message": "Product stored in warehouse"})

# -------- MANUFACTURER --------
@app.route("/manufacturer/use", methods=["POST"])
def manufacturer_use():
    data = request.json
    m = ManufacturerEntry(manufacturer_id=data.get("manufacturer_id"), product_used=data.get("product_used"))
    db.session.add(m)
    db.session.commit()
    return jsonify({"status": "success", "message": "Manufacturer used herb for production"})

# -------- RETAIL --------
@app.route("/retail/list", methods=["POST"])
def retail_list():
    data = request.json
    r = RetailEntry(retail_id=data.get("retail_id"), product_name=data.get("product_name"))
    db.session.add(r)
    db.session.commit()
    return jsonify({"status": "success", "message": "Product listed in retail"})

# -------- CONSUMER --------
@app.route("/consumer/buy", methods=["POST"])
def consumer_buy():
    data = request.json
    c = ConsumerPurchase(consumer_id=data.get("consumer_id"), product_name=data.get("product_name"))
    db.session.add(c)
    db.session.commit()
    return jsonify({"status": "success", "message": "Consumer purchased product"})

# ---------------- Run ----------------
if __name__ == "__main__":
    with app.app_context():
        db.create_all()
    app.run(debug=True, host="0.0.0.0", port=3000)

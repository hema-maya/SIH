from PIL import Image
import PIL.ExifTags
import os

def is_suspicious(image_path):
    try:
        img = Image.open(image_path)
        exif_data = img._getexif()

        # --- Check 1: EXIF Metadata (Relaxed) ---
        # Only require 1 camera-related tag (not all)
        camera_tags = ['Make', 'Model', 'DateTimeOriginal', 'FNumber', 'ExposureTime']
        if exif_data:
            exif_tags = {PIL.ExifTags.TAGS.get(tag, tag): value for tag, value in exif_data.items()}
            found_tags = [tag for tag in camera_tags if tag in exif_tags]
            if len(found_tags) >= 1:  # At least 1 camera tag = likely real
                return False

        # --- Check 2: File Properties (Adjusted) ---
        size = os.path.getsize(image_path)  # File size in bytes
        width, height = img.size

        # Flag only extreme cases (e.g., tiny files or impossible dimensions)
        if size < 100e3:  # <100KB is suspicious (too small for a real photo)
            return True
        if width > 10000 or height > 10000:  # Impossible dimensions
            return True

        # --- Check 3: JPEG Artifacts (Optional) ---
        # AI images often lack JPEG compression artifacts
        if img.format == "JPG":
            # Simple check: AI images may have perfect compression
            # (This is a placeholder; advanced checks require OpenCV)
            pass

        # --- Fallback: If no metadata but file looks normal, accept ---
        return False

    except Exception as e:
        print(f"Error: {e}")
        return True  # Assume suspicious if error occurs

# Example usage
image_path = "10.jpg"
if is_suspicious(image_path):
    print("❌ Image is suspicious (likely AI-generated). Rejected.")
else:
    print("✅ Image seems real. Accepted.")

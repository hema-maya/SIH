import tensorflow as tf
import numpy as np
import os

# Path to dataset folder
data_dir = "Medicinal Leaf dataset"  # change to your dataset path

# Parameters
img_height, img_width = 224, 224
batch_size = 32

# Train/Validation Split (80% train, 20% validation)
train_ds = tf.keras.utils.image_dataset_from_directory(
    data_dir,
    validation_split=0.2,
    subset="training",
    seed=123,
    image_size=(img_height, img_width),
    batch_size=batch_size
)

val_ds = tf.keras.utils.image_dataset_from_directory(
    data_dir,
    validation_split=0.2,
    subset="validation",
    seed=123,
    image_size=(img_height, img_width),
    batch_size=batch_size
)

# ✅ Save class names before mapping
class_names = train_ds.class_names
print("✅ Found Classes:", class_names)

# Normalization Layer
normalization_layer = tf.keras.layers.Rescaling(1./255)

train_ds = train_ds.map(lambda x, y: (normalization_layer(x), y))
val_ds = val_ds.map(lambda x, y: (normalization_layer(x), y))

# Model (MobileNetV2 transfer learning)
base_model = tf.keras.applications.MobileNetV2(
    input_shape=(img_height, img_width, 3),
    include_top=False,
    weights="imagenet"
)
base_model.trainable = False  # freeze feature extractor

model = tf.keras.Sequential([
    base_model,
    tf.keras.layers.GlobalAveragePooling2D(),
    tf.keras.layers.Dense(len(class_names), activation="softmax")
])

model.compile(optimizer="adam",
              loss="sparse_categorical_crossentropy",
              metrics=["accuracy"])

# Train the model
history = model.fit(
    train_ds,
    validation_data=val_ds,
    epochs=10
)

# Save Keras Model
model.save("medicinal_plants_model.h5")

# Convert to TFLite
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()
with open("medicinal_plants_model.tflite", "wb") as f:
    f.write(tflite_model)

# Save Labels
with open("labels.txt", "w") as f:
    for label in class_names:
        f.write(label + "\n")

print("🎉 Training complete! Files saved:")
print("- medicinal_plants_model.h5")
print("- medicinal_plants_model.tflite")
print("- labels.txt")

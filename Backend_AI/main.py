# -*- coding: utf-8 -*-
"""
FastAPI Service cho nhận diện khuôn mặt (Face Recognition AI Backend).

Endpoints:
  POST /enroll     - Trích xuất face encoding từ ảnh sinh viên
  POST /recognize  - Nhận diện khuôn mặt trong ảnh lớp học

Author: Smart Attendance System
"""

import io
import json
import logging
import sys
from typing import List

# pyrefly: ignore [missing-import]
import numpy as np
# pyrefly: ignore [missing-import]
import uvicorn
# pyrefly: ignore [missing-import]
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
# pyrefly: ignore [missing-import]
from fastapi.middleware.cors import CORSMiddleware
# pyrefly: ignore [missing-import]
from fastapi.responses import JSONResponse
# pyrefly: ignore [missing-import]
from PIL import Image, ImageOps

# ─────────────────────────────────────────────────────────────────
# Import face_recognition từ module nội bộ (Backend_AI/api.py)
# ─────────────────────────────────────────────────────────────────
try:
    from Backend_AI import (
        compare_faces,
        face_distance,
        face_encodings,
        face_locations,
        load_image_file,
    )
except ImportError:
    # Fallback nếu chạy trực tiếp từ thư mục gốc
    from api import (  # type: ignore
        compare_faces,
        face_distance,
        face_encodings,
        face_locations,
        load_image_file,
    )

# ─────────────────────────────────────────────────────────────────
# Cấu hình logging
# ─────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    handlers=[logging.StreamHandler(sys.stdout)],
)
logger = logging.getLogger("face_recognition_api")

# ─────────────────────────────────────────────────────────────────
# Khởi tạo FastAPI app
# ─────────────────────────────────────────────────────────────────
app = FastAPI(
    title="Smart Attendance — Face Recognition AI",
    description=(
        "Dịch vụ AI nhận diện khuôn mặt cho hệ thống điểm danh thông minh.\n\n"
        "- **POST /enroll**: Trích xuất 128d face encoding từ ảnh sinh viên.\n"
        "- **POST /recognize**: Nhận diện tất cả khuôn mặt trong ảnh lớp học."
    ),
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

# ─────────────────────────────────────────────────────────────────
# CORS — Cho phép ASP.NET Core backend, Flutter Web (localhost) và
#         ngrok tunnels gọi sang AI service.
#
# PHÁT TRIỂN / DEMO:
#   - allow_origin_regex chấp nhận mọi subdomain ngrok (*.ngrok-free.app,
#     *.ngrok.io, *.ngrok.app) — phù hợp khi URL ngrok thay đổi mỗi lần restart.
#
# PRODUCTION:
#   - Xoá allow_origin_regex, giữ lại allow_origins với domain cụ thể của server.
#   - Ví dụ: "https://attendance.dainam.edu.vn"
# ─────────────────────────────────────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5000",
        "https://localhost:5001",
        "http://localhost:5275",
        "https://localhost:7275",
        "http://localhost:3000",   # Flutter Web / React frontend
        "http://localhost:8080",
    ],
    # Cho phép tất cả ngrok tunnel domains (dùng khi demo/KLTN)
    allow_origin_regex=r"https?://.*\.(ngrok-free\.app|ngrok\.io|ngrok\.app)(:\d+)?$",
    allow_credentials=True,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["*"],
)

# ─────────────────────────────────────────────────────────────────
# Constants
# ─────────────────────────────────────────────────────────────────
ALLOWED_MIME_TYPES = {"image/jpeg", "image/jpg", "image/png", "image/webp"}
MAX_FILE_SIZE_MB = 10
FACE_MATCH_TOLERANCE = 0.55  # Ngưỡng nhận diện: càng nhỏ càng nghiêm ngặt (0.6 là mặc định tiêu chuẩn, 0.45 khắt khe hơn)


# ─────────────────────────────────────────────────────────────────
# Helper: đọc UploadFile thành numpy array, KHÔNG ghi xuống đĩa
# ─────────────────────────────────────────────────────────────────
async def read_image_to_numpy(upload_file: UploadFile) -> np.ndarray:
    """
    Đọc UploadFile trực tiếp trên bộ nhớ tạm qua io.BytesIO + PIL.Image,
    chuyển đổi sang numpy array RGB cho dlib xử lý.

    Raises:
        HTTPException 400: Nếu file không hợp lệ hoặc quá lớn.
    """
    # Validate MIME type
    if upload_file.content_type not in ALLOWED_MIME_TYPES:
        raise HTTPException(
            status_code=400,
            detail=f"Định dạng file không hợp lệ. Chỉ chấp nhận: JPEG, PNG, WebP. "
                   f"Nhận được: '{upload_file.content_type}'.",
        )

    # Đọc nội dung file vào bộ nhớ
    raw_bytes = await upload_file.read()

    # Validate kích thước
    size_mb = len(raw_bytes) / (1024 * 1024)
    if size_mb > MAX_FILE_SIZE_MB:
        raise HTTPException(
            status_code=400,
            detail=f"File quá lớn ({size_mb:.1f} MB). Giới hạn tối đa: {MAX_FILE_SIZE_MB} MB.",
        )

    try:
        # Đọc ảnh từ bộ nhớ tạm (io.BytesIO), không cần ghi xuống đĩa
        buffer = io.BytesIO(raw_bytes)
        pil_image = Image.open(buffer)
        
        # SỬA LỖI ĐÂY: Android/iOS thường lưu ảnh gốc bị lật ngang và kèm theo thẻ EXIF Orientation
        # Pillow mặc định không tự xoay ảnh theo thẻ này, khiến dlib thấy ảnh bị nằm ngang -> không nhận diện được.
        # Ta cần dùng ImageOps.exif_transpose để xoay lại cho đúng chiều.
        pil_image = ImageOps.exif_transpose(pil_image)
        
        pil_image = pil_image.convert("RGB")
        image_array = np.array(pil_image)
        return image_array
    except Exception as e:
        logger.error(f"Lỗi khi xử lý file ảnh '{upload_file.filename}': {e}")
        raise HTTPException(
            status_code=400,
            detail=f"Không thể đọc file ảnh. Đảm bảo file không bị hỏng. Chi tiết: {str(e)}",
        )


# ─────────────────────────────────────────────────────────────────
# Root health check
# ─────────────────────────────────────────────────────────────────
@app.get("/", tags=["Health"])
async def root():
    """Kiểm tra trạng thái dịch vụ AI."""
    return {"status": "ok", "service": "Smart Attendance Face Recognition AI", "version": "1.0.0"}


# ─────────────────────────────────────────────────────────────────
# API 1: POST /enroll
# ─────────────────────────────────────────────────────────────────
@app.post(
    "/enroll",
    tags=["Face Recognition"],
    summary="Trích xuất face encoding từ ảnh sinh viên",
    response_description="128-dimensional face encoding vector",
)
async def enroll(
    file: UploadFile = File(..., description="Ảnh khuôn mặt sinh viên (JPEG/PNG/WebP). Chỉ nên có 1 khuôn mặt."),
):
    """
    **Trích xuất face encoding (vector 128 chiều)** từ ảnh sinh viên.

    - Đọc file ảnh hoàn toàn trong bộ nhớ, không ghi xuống đĩa.
    - Phát hiện khuôn mặt bằng mô hình HOG của dlib.
    - Trích xuất 128d face encoding bằng deep neural network.
    - Nếu không tìm thấy khuôn mặt → trả về **400 Bad Request**.
    - Nếu tìm thấy nhiều khuôn mặt → chỉ xử lý khuôn mặt **đầu tiên** (khuyến nghị ảnh 1 người).

    **Returns:** `{"success": true, "encoding": [128 giá trị float...]}`
    """
    logger.info(f"[/enroll] Nhận file: '{upload_file_name(file)}' ({file.content_type})")

    # Đọc ảnh vào RAM
    image_array = await read_image_to_numpy(file)

    # Phát hiện vị trí khuôn mặt
    detected_locations = face_locations(image_array, model="hog")

    if not detected_locations:
        logger.warning(f"[/enroll] Không tìm thấy khuôn mặt trong ảnh '{upload_file_name(file)}'")
        raise HTTPException(
            status_code=400,
            detail="Không tìm thấy khuôn mặt nào trong ảnh. "
                   "Hãy đảm bảo ảnh chụp rõ nét, đủ ánh sáng và khuôn mặt không bị che khuất.",
        )

    if len(detected_locations) > 1:
        logger.info(
            f"[/enroll] Tìm thấy {len(detected_locations)} khuôn mặt trong ảnh — chỉ xử lý khuôn mặt đầu tiên."
        )

    # Trích xuất encoding (chỉ lấy khuôn mặt đầu tiên)
    encodings = face_encodings(image_array, known_face_locations=[detected_locations[0]], num_jitters=1)

    if not encodings:
        raise HTTPException(
            status_code=500,
            detail="Phát hiện được khuôn mặt nhưng không thể tính toán encoding. Hãy thử lại với ảnh khác.",
        )

    encoding_list: List[float] = encodings[0].tolist()

    logger.info(f"[/enroll] Trích xuất encoding thành công (128d vector) từ '{upload_file_name(file)}'")

    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "encoding": encoding_list,
            "faces_detected": len(detected_locations),
            "message": "Trích xuất face encoding thành công.",
        },
    )


# ─────────────────────────────────────────────────────────────────
# API 2: POST /recognize
# ─────────────────────────────────────────────────────────────────
@app.post(
    "/recognize",
    tags=["Face Recognition"],
    summary="Nhận diện khuôn mặt trong ảnh lớp học",
    response_description="Danh sách sinh viên được nhận diện trong ảnh",
)
async def recognize(
    file: UploadFile = File(..., description="Ảnh chụp lớp học (JPEG/PNG/WebP)."),
    known_encodings: str = Form(
        ...,
        description=(
            "JSON string chứa danh sách known encodings. "
            "Định dạng: [{\"id\": \"guid-hoặc-maSV\", \"encoding\": [128 float...]}, ...]"
        ),
    ),
    tolerance: float = Form(
        default=FACE_MATCH_TOLERANCE,
        description=f"Ngưỡng nhận diện (0.0 - 1.0). Mặc định: {FACE_MATCH_TOLERANCE}. Càng nhỏ càng nghiêm ngặt.",
    ),
):
    """
    **Nhận diện tất cả khuôn mặt** trong ảnh chụp lớp học và khớp với danh sách sinh viên biết trước.

    **Input:**
    - `file`: Ảnh chụp toàn bộ lớp học.
    - `known_encodings`: JSON string dạng `[{"id": "...", "encoding": [128 số...]}, ...]`
    - `tolerance`: Ngưỡng khoảng cách Euclidean để coi là khớp (mặc định: 0.5).

    **Returns:**
    ```json
    {
      "success": true,
      "total_faces_detected": 5,
      "total_matched": 3,
      "matched_ids": ["SV001", "SV003", "SV005"],
      "unmatched_faces": 2,
      "details": [
        { "face_index": 0, "matched": true, "matched_id": "SV001", "distance": 0.38 },
        ...
      ]
    }
    ```
    """
    logger.info(f"[/recognize] Nhận file: '{upload_file_name(file)}' ({file.content_type})")

    # ── 1. Parse known_encodings từ JSON string ──────────────────
    try:
        known_list = json.loads(known_encodings)
        if not isinstance(known_list, list):
            raise ValueError("known_encodings phải là JSON array.")
    except (json.JSONDecodeError, ValueError) as e:
        raise HTTPException(
            status_code=400,
            detail=f"Định dạng known_encodings không hợp lệ. Cần JSON array. Chi tiết: {str(e)}",
        )

    if not known_list:
        raise HTTPException(
            status_code=400,
            detail="Danh sách known_encodings rỗng. Cần ít nhất 1 sinh viên để nhận diện.",
        )

    # Validate và convert sang numpy arrays
    try:
        known_ids: List[str] = []
        known_np_encodings: List[np.ndarray] = []

        for idx, item in enumerate(known_list):
            if "id" not in item or "encoding" not in item:
                raise ValueError(f"Phần tử [{idx}] thiếu trường 'id' hoặc 'encoding'.")
            enc = np.array(item["encoding"], dtype=np.float64)
            if enc.shape != (128,):
                raise ValueError(f"Encoding của '{item['id']}' phải có đúng 128 phần tử, nhận được {enc.shape[0]}.")
            known_ids.append(str(item["id"]))
            known_np_encodings.append(enc)

    except (ValueError, TypeError, KeyError) as e:
        raise HTTPException(status_code=400, detail=f"Dữ liệu encoding không hợp lệ: {str(e)}")

    # Validate tolerance
    if not (0.0 < tolerance <= 1.0):
        raise HTTPException(
            status_code=400,
            detail=f"Giá trị tolerance không hợp lệ ({tolerance}). Phải trong khoảng (0.0, 1.0].",
        )

    # ── 2. Đọc ảnh lớp học vào RAM ───────────────────────────────
    image_array = await read_image_to_numpy(file)

    # ── 3. Phát hiện tất cả khuôn mặt trong ảnh ─────────────────
    detected_locations = face_locations(image_array, number_of_times_to_upsample=2, model="hog")
    
    # ── Lọc khuôn mặt bị mờ hoặc chất lượng kém ──────────────────
    # pyrefly: ignore [missing-import]
    from scipy.ndimage import laplace
    valid_locations = []
    for loc in detected_locations:
        top, right, bottom, left = loc
        face_crop = image_array[top:bottom, left:right]
        if face_crop.size == 0:
            continue
        
        # Chuyển đổi sang ảnh xám
        if len(face_crop.shape) == 3:
            gray_face = np.dot(face_crop[..., :3], [0.2989, 0.5870, 0.1140])
        else:
            gray_face = face_crop
            
        lap_var = float(laplace(gray_face).var())
        if lap_var < 5.0:
            logger.warning(f"Bỏ qua khuôn mặt tại vị trí {loc} do quá mờ (lap_var = {lap_var:.2f})")
            continue
            
        valid_locations.append(loc)
        
    total_detected = len(valid_locations)
    logger.info(f"[/recognize] Phát hiện {len(detected_locations)} khuôn mặt ban đầu, còn {total_detected} khuôn mặt sau khi lọc mờ.")

    if total_detected == 0:
        return JSONResponse(
            status_code=200,
            content={
                "success": True,
                "total_faces_detected": 0,
                "total_matched": 0,
                "matched_ids": [],
                "unmatched_faces": 0,
                "details": [],
                "message": "Không phát hiện khuôn mặt nào đủ rõ nét trong ảnh lớp học.",
            },
        )

    # ── 4. Tính encoding cho từng khuôn mặt phát hiện được ───────
    detected_encodings = face_encodings(image_array, known_face_locations=valid_locations, num_jitters=1)

    # ── 5. So sánh từng khuôn mặt với danh sách biết trước ───────
    matched_ids: List[str] = []
    details = []

    for face_idx, detected_enc in enumerate(detected_encodings):
        distances = face_distance(known_np_encodings, detected_enc)
        matches = list(distances <= tolerance)

        # Tọa độ khuôn mặt (top, right, bottom, left)
        loc = valid_locations[face_idx]
        face_location = {"top": loc[0], "right": loc[1], "bottom": loc[2], "left": loc[3]}

        if True in matches:
            # Lấy index của khoảng cách nhỏ nhất (khớp tốt nhất)
            best_match_idx = int(np.argmin(distances))
            best_distance = float(distances[best_match_idx])
            matched_id = known_ids[best_match_idx]

            # Tránh nhận diện 1 sinh viên nhiều lần (1 khuôn mặt → 1 sinh viên)
            if matched_id not in matched_ids:
                matched_ids.append(matched_id)

            details.append({
                "face_index": face_idx,
                "matched": True,
                "matched_id": matched_id,
                "distance": round(best_distance, 4),
                "location": face_location,
            })
        else:
            best_distance = float(np.min(distances)) if len(distances) > 0 else -1.0
            details.append({
                "face_index": face_idx,
                "matched": False,
                "matched_id": None,
                "distance": round(best_distance, 4),
                "location": face_location,
            })

    total_matched = len(matched_ids)
    unmatched = total_detected - total_matched

    logger.info(
        f"[/recognize] Kết quả: {total_detected} khuôn mặt phát hiện, "
        f"{total_matched} khớp, {unmatched} không khớp."
    )

    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "total_faces_detected": total_detected,
            "total_matched": total_matched,
            "matched_ids": matched_ids,
            "unmatched_faces": unmatched,
            "details": details,
            "message": f"Nhận diện hoàn tất: {total_matched}/{total_detected} khuôn mặt được xác định.",
        },
    )


# ─────────────────────────────────────────────────────────────────
# Helper
# ─────────────────────────────────────────────────────────────────
def upload_file_name(f: UploadFile) -> str:
    """Lấy tên file an toàn (không có path traversal)."""
    return f.filename or "unknown"


# ─────────────────────────────────────────────────────────────────
# Entry point
# ─────────────────────────────────────────────────────────────────
if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info",
    )

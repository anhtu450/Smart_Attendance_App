# -*- coding: utf-8 -*-
"""
webcam_test.py - Test nhan dien khuon mat thoi gian thuc qua API.

Luong hoat dong:
  1. Mo webcam bang OpenCV.
  2. Chup frame moi FRAME_INTERVAL giay de tranh qua tai API.
  3. Nen frame thanh JPEG trong RAM (cv2.imencode) va gui len:
       POST http://localhost:5275/api/diemdanh/recognize
  4. Doc response JSON, ve bounding box + ten + % do tu tin len man hinh.

Cai dat thu vien can thiet (neu chua co):
  pip install opencv-python requests

Cach chay:
  python webcam_test.py
"""

import time
import threading
# pyrefly: ignore [missing-import]
import cv2
import requests
# pyrefly: ignore [missing-import]
import numpy as np

# ─────────────────────────────────────────────────────────────────────────────
# Cau hinh
# ─────────────────────────────────────────────────────────────────────────────
API_URL        = "http://localhost:5275/api/diemdanh/recognize"
CAMERA_INDEX   = 0        # 0 = webcam tich hop; doi thanh 1 neu dung camera ngoai
FRAME_INTERVAL = 2.0      # Gui anh len API moi 2 giay
REQUEST_TIMEOUT = 15      # Timeout cho moi request (giay)

COLOR_MATCHED  = (0, 230, 0)
COLOR_UNKNOWN  = (0, 60, 255)
COLOR_BG       = (20, 20, 20)
FONT           = cv2.FONT_HERSHEY_DUPLEX
FONT_SCALE     = 0.65
FONT_THICKNESS = 1

# State chia se giua thread capture va thread API
latest_results = []
latest_unmatched = []
api_status     = "Dang cho..."
lock           = threading.Lock()


def call_api(frame):
    global latest_results, latest_unmatched, api_status

    ok, buffer = cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, 85])
    if not ok:
        return

    jpg_bytes = buffer.tobytes()

    try:
        with lock:
            api_status = "Dang nhan dien..."

        response = requests.post(
            API_URL,
            files={"file": ("frame.jpg", jpg_bytes, "image/jpeg")},
            timeout=REQUEST_TIMEOUT,
        )

        if response.status_code == 200:
            data          = response.json()
            matched       = data.get("matchedStudents", [])
            unmatched     = data.get("unmatchedFaces", [])
            matched_count = data.get("matchedCount", 0)
            with lock:
                latest_results = matched
                latest_unmatched = unmatched
                api_status = (
                    f"Khop {matched_count} / {len(matched) + len(unmatched)} khuon mat"
                )
        else:
            with lock:
                latest_results = []
                latest_unmatched = []
                api_status = f"API loi {response.status_code}"

    except requests.exceptions.ConnectionError:
        with lock:
            latest_results = []
            latest_unmatched = []
            api_status = "Khong ket noi duoc API (localhost:5275)"
    except requests.exceptions.Timeout:
        with lock:
            latest_results = []
            latest_unmatched = []
            api_status = "Request API bi timeout"
    except Exception as e:
        with lock:
            latest_results = []
            latest_unmatched = []
            api_status = f"Loi: {e}"


def draw_overlay(frame, results, unmatched, status):
    h, w = frame.shape[:2]

    # 1. Vẽ khuôn mặt khớp (xanh lá)
    for student in results:
        loc        = student.get("location")
        name       = student.get("hoTen", "Khong ro")
        masv       = student.get("maSV", "")
        confidence = student.get("confidence", 0.0)

        if not loc:
            continue

        top    = max(0, loc.get("top", 0))
        left   = max(0, loc.get("left", 0))
        bottom = min(h, loc.get("bottom", 0))
        right  = min(w, loc.get("right", 0))

        cv2.rectangle(frame, (left, top), (right, bottom), COLOR_MATCHED, 2)

        label = f"{name} ({masv}) - {confidence:.1f}%"
        (text_w, text_h), baseline = cv2.getTextSize(label, FONT, FONT_SCALE, FONT_THICKNESS)

        text_top = max(top - text_h - baseline - 6, 0)
        cv2.rectangle(
            frame,
            (left, text_top),
            (left + text_w + 4, text_top + text_h + baseline + 6),
            COLOR_MATCHED, cv2.FILLED
        )
        cv2.putText(
            frame, label,
            (left + 2, text_top + text_h + 2),
            FONT, FONT_SCALE, (255, 255, 255), FONT_THICKNESS, cv2.LINE_AA
        )

    # 2. Vẽ khuôn mặt KHÔNG khớp (đỏ)
    for face in unmatched:
        loc = face.get("location")
        if not loc:
            continue

        top    = max(0, loc.get("top", 0))
        left   = max(0, loc.get("left", 0))
        bottom = min(h, loc.get("bottom", 0))
        right  = min(w, loc.get("right", 0))

        cv2.rectangle(frame, (left, top), (right, bottom), COLOR_UNKNOWN, 2)

        label = "Unknown"
        (text_w, text_h), baseline = cv2.getTextSize(label, FONT, FONT_SCALE, FONT_THICKNESS)

        text_top = max(top - text_h - baseline - 6, 0)
        cv2.rectangle(
            frame,
            (left, text_top),
            (left + text_w + 4, text_top + text_h + baseline + 6),
            COLOR_UNKNOWN, cv2.FILLED
        )
        cv2.putText(
            frame, label,
            (left + 2, text_top + text_h + 2),
            FONT, FONT_SCALE, (255, 255, 255), FONT_THICKNESS, cv2.LINE_AA
        )

    # Thanh trang thai phia duoi
    bar_h = 32
    cv2.rectangle(frame, (0, h - bar_h), (w, h), COLOR_BG, cv2.FILLED)
    cv2.putText(frame, status, (8, h - 8),
                FONT, 0.55, (200, 200, 200), 1, cv2.LINE_AA)

    # Tieu de goc tren trai
    cv2.putText(frame, "Smart Attendance  |  Real-time Recognition",
                (8, 24), FONT, 0.55, (180, 180, 255), 1, cv2.LINE_AA)

    return frame


def main():
    cap = cv2.VideoCapture(CAMERA_INDEX)
    if not cap.isOpened():
        print(f"[ERROR] Khong the mo camera (index={CAMERA_INDEX}). Kiem tra lai CAMERA_INDEX.")
        return

    print("[INFO] Nhan 'Q' hoac dong cua so de thoat.")
    print(f"[INFO] Dang gui anh len API moi {FRAME_INTERVAL:.1f} giay: {API_URL}")

    last_api_call = 0.0
    api_thread    = None

    while True:
        ret, frame = cap.read()
        if not ret:
            print("[WARN] Khong doc duoc frame tu camera.")
            break

        now = time.time()

        if now - last_api_call >= FRAME_INTERVAL:
            if api_thread is None or not api_thread.is_alive():
                api_thread = threading.Thread(target=call_api, args=(frame.copy(),), daemon=True)
                api_thread.start()
                last_api_call = now

        with lock:
            current_results = list(latest_results)
            current_unmatched = list(latest_unmatched)
            current_status  = api_status

        display_frame = draw_overlay(frame, current_results, current_unmatched, current_status)
        cv2.imshow("Smart Attendance - Real-time Recognition", display_frame)

        if cv2.waitKey(1) & 0xFF in (ord("q"), ord("Q")):
            break
        if cv2.getWindowProperty("Smart Attendance - Real-time Recognition", cv2.WND_PROP_VISIBLE) < 1:
            break

    cap.release()
    cv2.destroyAllWindows()
    print("[INFO] Da dung webcam test.")


if __name__ == "__main__":
    main()

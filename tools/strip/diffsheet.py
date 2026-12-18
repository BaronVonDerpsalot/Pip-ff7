"""Contact sheet of what strip.py changed: diffsheet.py before_dir after_dir out_prefix names... ; per scene the AFTER painting with the changed pixels outlined in red, 2 columns x 4 rows per sheet."""
import sys, numpy as np, cv2
from PIL import Image
b, a, o = sys.argv[1:4]; names = sys.argv[4:]; W, H = 560, 315
for k in range(0, len(names), 8):
    sheet = np.zeros((H * 4, W * 2, 3), np.uint8)
    for i, n in enumerate(names[k:k + 8]):
        x = np.asarray(Image.open(f"{b}/{n}.png").convert("RGB")).astype(int); y = np.asarray(Image.open(f"{a}/{n}.png").convert("RGB")); d = (np.abs(x - y.astype(int)).sum(2) > 24).astype(np.uint8)
        d = cv2.dilate(d, np.ones((5, 5), np.uint8)); cs, _ = cv2.findContours(d, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        v = y.copy(); cv2.drawContours(v, cs, -1, (255, 0, 0), 3); v = cv2.resize(v, (W, H), interpolation=cv2.INTER_AREA)
        cv2.putText(v, n[:34], (6, 18), cv2.FONT_HERSHEY_SIMPLEX, .55, (255, 255, 0), 2)
        sheet[(i // 2) * H:(i // 2 + 1) * H, (i % 2) * W:(i % 2 + 1) * W] = v
    Image.fromarray(sheet).save(f"{o}{k // 8}.jpg", quality=84)

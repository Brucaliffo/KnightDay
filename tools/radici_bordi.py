"""Le radici della clip "radici" (il cavaliere avvolto dalle radici del cornuto) arrivano fino al bordo
del video di Kling e lì finiscono tagliate dritte: qui si sfumano verso i bordi della tela, solo in
basso (sul terreno), così finiscono a punta. In alto non si tocca niente (la spada arriva al bordo).

    python3 -P tools/radici_bordi.py

Va rifatto dopo ogni nuova esportazione con tools/video_to_sprites.py (--name radici), una volta
sola: rilanciato su fotogrammi già sfumati sfuma di nuovo.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
# cartella, larghezza della sfumatura (share della larghezza della tela), da quale riga in giù (share dell'altezza)
SETS = [("assets/characters/knight_sprites/radici", 0.16, 0.72),
        ("assets/characters/knight_spada/radici", 0.18, 0.72)]


def main():
    for folder, share, below in SETS:
        files = sorted((ROOT / folder).glob("*.png"))
        for f in files:
            a = np.array(Image.open(f).convert("RGBA")).astype(np.float32)
            h, w = a.shape[:2]
            fade = max(1.0, w * share)
            x = np.arange(w, dtype=np.float32)
            edge = np.clip(np.minimum(x, w - 1 - x) / fade, 0.0, 1.0)
            edge = edge * edge * (3.0 - 2.0 * edge)                      # smoothstep
            y = np.arange(h, dtype=np.float32)[:, None]
            low = np.clip((y - h * below) / (h * 0.06), 0.0, 1.0)        # dolce anche in verticale
            keep = 1.0 - low * (1.0 - edge[None, :])
            a[..., 3] *= keep
            Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(f)
        print(f"{len(files)} fotogrammi sfumati in {folder}")


if __name__ == "__main__":
    main()

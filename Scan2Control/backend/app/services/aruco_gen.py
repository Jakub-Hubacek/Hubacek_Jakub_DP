# Generátor STL ArUco markerov (typicky 5x5).
#
# BEST režim (default s --optimized): generuje iba vonkajší povrch (bez vnútorných stien),
# takže výsledný STL je výrazne ľahší pre slicer a "maľovanie".
#
# Závislosti: OpenCV (s aruco modulom) + numpy. Nepotrebuješ numpy-stl.

import argparse
from email import parser
import struct
from pathlib import Path

import cv2
import numpy as np


def _write_binary_stl(vertices: np.ndarray, faces: np.ndarray, output_file: str, header: str = "aruco") -> None:
    """
    Zapíše binárny STL bez externých knižníc.
    vertices: (N,3) float32/float64
    faces: (M,3) int
    """
    vertices = np.asarray(vertices, dtype=np.float32)
    faces = np.asarray(faces, dtype=np.int32)

    with open(output_file, "wb") as f:
        hdr = (header[:80]).encode("ascii", errors="ignore")
        hdr = hdr.ljust(80, b" ")
        f.write(hdr)
        f.write(struct.pack("<I", faces.shape[0]))

        for tri in faces:
            v0 = vertices[tri[0]]
            v1 = vertices[tri[1]]
            v2 = vertices[tri[2]]

            n = np.cross(v1 - v0, v2 - v0)
            norm = float(np.linalg.norm(n))
            if norm > 1e-12:
                n = n / norm
            else:
                n = np.array([0.0, 0.0, 0.0], dtype=np.float32)

            f.write(struct.pack("<3f", float(n[0]), float(n[1]), float(n[2])))
            f.write(struct.pack("<3f", float(v0[0]), float(v0[1]), float(v0[2])))
            f.write(struct.pack("<3f", float(v1[0]), float(v1[1]), float(v1[2])))
            f.write(struct.pack("<3f", float(v2[0]), float(v2[1]), float(v2[2])))
            f.write(struct.pack("<H", 0))


def _get_aruco_dict(dictionary: str):
    if not hasattr(cv2, "aruco"):
        raise RuntimeError("Tvoja OpenCV inštalácia nemá cv2.aruco (potrebuješ opencv-contrib-python).")
    if not hasattr(cv2.aruco, dictionary):
        raise ValueError(f"Neznámy dictionary: {dictionary}. Skús napr. DICT_5X5_100.")
    dict_type = getattr(cv2.aruco, dictionary)
    return cv2.aruco.getPredefinedDictionary(dict_type)


def _height_map_from_extended(
    extended_img: np.ndarray,
    base_height_mm: float,
    white_height_mm: float,
    border_height_offset_mm: float,
) -> np.ndarray:
    """Prevod extended_img (0/255 + 64 rám) -> height_map v mm."""
    res = extended_img.shape[0]
    height_map = np.zeros((res, res), dtype=np.float32)
    border_h = base_height_mm + border_height_offset_mm

    # prahy sú rovnaké ako v tvojom pôvodnom kóde
    for y in range(res):
        for x in range(res):
            v = int(extended_img[y, x])
            if v > 200:
                height_map[y, x] = base_height_mm + white_height_mm
            elif v > 32:
                height_map[y, x] = border_h
            else:
                height_map[y, x] = base_height_mm

    return height_map


class ArucoSTLGeneratorVoxel:
    """Pôvodná (ťažká) verzia: každá bunka = samostatný kváder (veľa trojuholníkov)."""

    def __init__(self, marker_id: int, dictionary: str = "DICT_5X5_100"):
        self.marker_id = marker_id
        self.aruco_dict = _get_aruco_dict(dictionary)

    def generate_marker_image(self, size_pixels: int = 200) -> np.ndarray:
        return cv2.aruco.generateImageMarker(self.aruco_dict, self.marker_id, size_pixels)

    def create_voxel_stl(
        self,
        marker_size_mm: float = 100.0,
        border_width_mm: float = 4.0,
        base_height_mm: float = 1.0,
        white_height_mm: float = 2.0,
        border_height_offset_mm: float = 0.09,
        voxel_size_mm: float = 0.5,
        output_file: str = "aruco_voxel.stl",
        save_preview: bool = True,
        preview_scale: int = 1,
    ) -> str:
        """
        Vytvorí STL z voxelov - každý voxel je perfektný kváder.
        Toto je najpresnejšie pre "pixelové" maľovanie, ale najťažšie pre slicer.
        """
        total_size_mm = marker_size_mm + 2 * border_width_mm
        resolution = int(total_size_mm / voxel_size_mm)

        border_voxels = int(border_width_mm / voxel_size_mm)
        marker_voxels = resolution - 2 * border_voxels
        if marker_voxels <= 0:
            raise ValueError("Zlé parametre: marker_voxels <= 0. Skontroluj marker_size/border_width/voxel_size.")

        marker_img = self.generate_marker_image(200)
        marker_resized = cv2.resize(marker_img, (marker_voxels, marker_voxels), interpolation=cv2.INTER_NEAREST)
        # kľúčové: zrkadlenie aby sedela orientácia v STL
        marker_resized = cv2.flip(marker_resized, 0)

        extended_img = np.zeros((resolution, resolution), dtype=np.uint8)
        extended_img[
            border_voxels : border_voxels + marker_voxels,
            border_voxels : border_voxels + marker_voxels,
        ] = marker_resized

        # rám (špeciálna hodnota)
        extended_img[0:border_voxels, :] = 64
        extended_img[resolution - border_voxels :, :] = 64
        extended_img[:, 0:border_voxels] = 64
        extended_img[:, resolution - border_voxels :] = 64

        if save_preview:
            preview = extended_img.copy()
            preview[preview == 64] = 128
            if preview_scale and preview_scale > 1:
                preview = cv2.resize(
                    preview,
                    (preview.shape[1] * preview_scale, preview.shape[0] * preview_scale),
                    interpolation=cv2.INTER_NEAREST,
                )
            cv2.imwrite(f"marker_preview_voxel_id_{self.marker_id}.png", preview)

        height_map = _height_map_from_extended(
            extended_img,
            base_height_mm=base_height_mm,
            white_height_mm=white_height_mm,
            border_height_offset_mm=border_height_offset_mm,
        )

        vertices, faces = self._create_voxels(height_map, voxel_size_mm, resolution)
        _write_binary_stl(vertices, faces, output_file, header=f"aruco_voxels_id_{self.marker_id}")
        return output_file

    def _create_voxels(self, height_map: np.ndarray, voxel_size: float, resolution: int):
        vertices = []
        faces = []
        for y in range(resolution):
            for x in range(resolution):
                h = float(height_map[y, x])
                x0 = x * voxel_size
                y0 = y * voxel_size
                x1 = (x + 1) * voxel_size
                y1 = (y + 1) * voxel_size
                z0 = 0.0
                z1 = h

                base_idx = len(vertices)
                vertices.extend(
                    [
                        [x0, y0, z0],
                        [x1, y0, z0],
                        [x1, y1, z0],
                        [x0, y1, z0],
                        [x0, y0, z1],
                        [x1, y0, z1],
                        [x1, y1, z1],
                        [x0, y1, z1],
                    ]
                )

                block_faces = [
                    [0, 2, 1],
                    [0, 3, 2],
                    [4, 5, 6],
                    [4, 6, 7],
                    [0, 1, 5],
                    [0, 5, 4],
                    [2, 3, 7],
                    [2, 7, 6],
                    [0, 4, 7],
                    [0, 7, 3],
                    [1, 2, 6],
                    [1, 6, 5],
                ]
                for f in block_faces:
                    faces.append([base_idx + i for i in f])

        return np.array(vertices, dtype=np.float32), np.array(faces, dtype=np.int32)


class ArucoSTLGeneratorVoxelOptimized:
    """
    Odporúčaná verzia: uzavretý manifold model iba z vonkajších plôch.
    - bottom (1 plocha)
    - top (buď po "pixeloch" alebo zlučované obdĺžniky)
    - steny iba tam, kde sa mení výška
    """

    def __init__(self, marker_id: int, dictionary: str = "DICT_5X5_100"):
        self.marker_id = marker_id
        self.aruco_dict = _get_aruco_dict(dictionary)

    def generate_marker_image(self, size_pixels: int = 200) -> np.ndarray:
        return cv2.aruco.generateImageMarker(self.aruco_dict, self.marker_id, size_pixels)

    def create_optimized_stl(
        self,
        marker_size_mm: float = 100.0,
        border_width_mm: float = 4.0,
        base_height_mm: float = 1.0,
        white_height_mm: float = 2.0,
        border_height_offset_mm: float = 0.09,
        voxel_size_mm: float = 1.0,
        output_file: str = "aruco_surface.stl",
        merge_top: bool = False,
        merge_walls: bool = False,
        save_preview: bool = True,
        preview_scale: int = 1,
    ) -> str:
        total_size_mm = marker_size_mm + 2 * border_width_mm
        resolution = int(total_size_mm / voxel_size_mm)

        border_voxels = int(border_width_mm / voxel_size_mm)
        marker_voxels = resolution - 2 * border_voxels
        if marker_voxels <= 0:
            raise ValueError("Zlé parametre: marker_voxels <= 0. Skontroluj marker_size/border_width/voxel_size.")

        marker_img = self.generate_marker_image(200)
        marker_resized = cv2.resize(marker_img, (marker_voxels, marker_voxels), interpolation=cv2.INTER_NEAREST)
        marker_resized = cv2.flip(marker_resized, 0)

        extended_img = np.zeros((resolution, resolution), dtype=np.uint8)
        extended_img[
            border_voxels : border_voxels + marker_voxels,
            border_voxels : border_voxels + marker_voxels,
        ] = marker_resized

        extended_img[0:border_voxels, :] = 64
        extended_img[resolution - border_voxels :, :] = 64
        extended_img[:, 0:border_voxels] = 64
        extended_img[:, resolution - border_voxels :] = 64

        if save_preview:
            preview = extended_img.copy()
            preview[preview == 64] = 255
            if preview_scale and preview_scale > 1:
                preview = cv2.resize(
                    preview,
                    (preview.shape[1] * preview_scale, preview.shape[0] * preview_scale),
                    interpolation=cv2.INTER_NEAREST,
                )
            cv2.imwrite(f"marker_preview_voxel_id_{self.marker_id}.png", preview)

        height_map = _height_map_from_extended(
            extended_img,
            base_height_mm=base_height_mm,
            white_height_mm=white_height_mm,
            border_height_offset_mm=border_height_offset_mm,
        )

        vertices, faces = self._create_surface_mesh(
            height_map=height_map,
            voxel_size=voxel_size_mm,
            resolution=resolution,
            merge_top=merge_top,
            merge_walls=merge_walls,
        )

        _write_binary_stl(vertices, faces, output_file, header=f"aruco_surface_id_{self.marker_id}")
        return output_file

    @staticmethod
    def _greedy_rectangles(mask: np.ndarray):
        """Greedy zlučovanie True buniek do obdĺžnikov (2D)."""
        res = mask.shape[0]
        proc = np.zeros_like(mask, dtype=bool)
        rects = []

        for y in range(res):
            for x in range(res):
                if proc[y, x] or not mask[y, x]:
                    continue

                w = 1
                while x + w < res and (not proc[y, x + w]) and mask[y, x + w]:
                    w += 1

                h = 1
                can = True
                while can and y + h < res:
                    for dx in range(w):
                        if proc[y + h, x + dx] or not mask[y + h, x + dx]:
                            can = False
                            break
                    if can:
                        h += 1

                proc[y : y + h, x : x + w] = True
                rects.append((x, y, w, h))

        return rects

    def _create_surface_mesh(
    self,
    height_map: np.ndarray,
    voxel_size: float,
    resolution: int,
    merge_top: bool,
    merge_walls: bool,
    eps: float = 1e-6,
    ):
        vertices = []
        faces = []
        vmap = {}

        def add_v(p):
            key = (round(p[0], 7), round(p[1], 7), round(p[2], 7))
            idx = vmap.get(key)
            if idx is None:
                idx = len(vertices)
                vertices.append([float(p[0]), float(p[1]), float(p[2])])
                vmap[key] = idx
            return idx

        def add_quad(p0, p1, p2, p3):
            # p0..p3 musia ísť CCW pri pohľade zvonku (outward)
            i0, i1, i2, i3 = map(add_v, (p0, p1, p2, p3))
            faces.append([i0, i1, i2])
            faces.append([i0, i2, i3])

        x0, y0, z0 = 0.0, 0.0, 0.0
        x1, y1 = resolution * voxel_size, resolution * voxel_size
        # CCW pri pohľade "zdola" => normála -Z
        add_quad((x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0))

        if merge_top:
            for h in np.unique(height_map):
                mask = np.abs(height_map - h) < eps
                for x, y, w, hh in self._greedy_rectangles(mask):
                    X0 = x * voxel_size
                    X1 = (x + w) * voxel_size
                    Y0 = y * voxel_size
                    Y1 = (y + hh) * voxel_size
                    Z = float(h)
                    # CCW pri pohľade "zhora" => normála +Z
                    add_quad((X0, Y0, Z), (X1, Y0, Z), (X1, Y1, Z), (X0, Y1, Z))
        else:
            for y in range(resolution):
                Y0 = y * voxel_size
                Y1 = (y + 1) * voxel_size
                for x in range(resolution):
                    X0 = x * voxel_size
                    X1 = (x + 1) * voxel_size
                    Z = float(height_map[y, x])
                    add_quad((X0, Y0, Z), (X1, Y0, Z), (X1, Y1, Z), (X0, Y1, Z))

        def wall_x(x_plane, y0_, y1_, z_low, z_high, normal_sign):
            if abs(z_high - z_low) < eps:
                return
            if normal_sign > 0:
                add_quad(
                    (x_plane, y0_, z_low),
                    (x_plane, y1_, z_low),
                    (x_plane, y1_, z_high),
                    (x_plane, y0_, z_high),
                )
            else:
                add_quad(
                    (x_plane, y0_, z_low),
                    (x_plane, y0_, z_high),
                    (x_plane, y1_, z_high),
                    (x_plane, y1_, z_low),
                )

        def wall_y(y_plane, x0_, x1_, z_low, z_high, normal_sign):
            if abs(z_high - z_low) < eps:
                return
            if normal_sign > 0:
                add_quad(
                    (x0_, y_plane, z_low),
                    (x0_, y_plane, z_high),
                    (x1_, y_plane, z_high),
                    (x1_, y_plane, z_low),
                )
            else:
                add_quad(
                    (x0_, y_plane, z_low),
                    (x1_, y_plane, z_low),
                    (x1_, y_plane, z_high),
                    (x0_, y_plane, z_high),
                )

        # X boundaries (medzi (bx-1) a bx)
        for bx in range(resolution + 1):
            x_plane = bx * voxel_size
            y = 0
            while y < resolution:
                hl = float(height_map[y, bx - 1]) if 0 <= bx - 1 < resolution else 0.0
                hr = float(height_map[y, bx]) if 0 <= bx < resolution else 0.0
                if abs(hl - hr) < eps:
                    y += 1
                    continue

                z_low, z_high = (hr, hl) if hl > hr else (hl, hr)
                normal_sign = +1 if hl > hr else -1  # vyššie je naľavo => von je napravo (+X)

                y_start = y
                y += 1

                if merge_walls:
                    while y < resolution:
                        hl2 = float(height_map[y, bx - 1]) if 0 <= bx - 1 < resolution else 0.0
                        hr2 = float(height_map[y, bx]) if 0 <= bx < resolution else 0.0
                        if abs(hl2 - hr2) < eps:
                            break
                        z_low2, z_high2 = (hr2, hl2) if hl2 > hr2 else (hl2, hr2)
                        normal_sign2 = +1 if hl2 > hr2 else -1
                        if (
                            abs(z_low2 - z_low) > eps
                            or abs(z_high2 - z_high) > eps
                            or normal_sign2 != normal_sign
                        ):
                            break
                        y += 1

                wall_x(x_plane, y_start * voxel_size, y * voxel_size, z_low, z_high, normal_sign)

        # Y boundaries (medzi (by-1) a by)
        for by in range(resolution + 1):
            y_plane = by * voxel_size
            x = 0
            while x < resolution:
                ha = float(height_map[by - 1, x]) if 0 <= by - 1 < resolution else 0.0
                hb = float(height_map[by, x]) if 0 <= by < resolution else 0.0
                if abs(ha - hb) < eps:
                    x += 1
                    continue

                z_low, z_high = (hb, ha) if ha > hb else (ha, hb)
                normal_sign = +1 if ha > hb else -1  # vyššie je "hore" => von je "dole" (+Y)

                x_start = x
                x += 1

                if merge_walls:
                    while x < resolution:
                        ha2 = float(height_map[by - 1, x]) if 0 <= by - 1 < resolution else 0.0
                        hb2 = float(height_map[by, x]) if 0 <= by < resolution else 0.0
                        if abs(ha2 - hb2) < eps:
                            break
                        z_low2, z_high2 = (hb2, ha2) if ha2 > hb2 else (ha2, hb2)
                        normal_sign2 = +1 if ha2 > hb2 else -1
                        if (
                            abs(z_low2 - z_low) > eps
                            or abs(z_high2 - z_high) > eps
                            or normal_sign2 != normal_sign
                        ):
                            break
                        x += 1

                wall_y(y_plane, x_start * voxel_size, x * voxel_size, z_low, z_high, normal_sign)

        return np.array(vertices, dtype=np.float32), np.array(faces, dtype=np.int32)



def main():
    parser = argparse.ArgumentParser(description="Aruco STL generátor (povrchový / voxelový)")
    parser.add_argument("--id", type=int, help="Marker ID")
    parser.add_argument("--batch", action="store_true", help="Všetky markery (0-4)")
    parser.add_argument("--voxel-size", type=float, default=1.0, help="Veľkosť 'pixela' v mm (menšie = jemnejšie)")
    parser.add_argument("--optimized", action="store_true", help="Odporúčané: povrchový model (bez vnútorných stien)")
    parser.add_argument("--merge-top", action="store_true", help="Zlučiť top plochy (menej trojuholníkov, horšie maľovanie)")
    parser.add_argument("--merge-walls", action="store_true", help="Zlučovať steny (default: vypnuté)")
    parser.add_argument("--border-offset", type=float, default=0.09, help="Výškový offset rámu (mm)")
    parser.add_argument("--output", type=str, help="Výstupný STL súbor (pri --batch môžeš použiť {id})")
    parser.add_argument("--marker-size", type=float, default=100.0, help="Veľkosť markera bez rámu (mm)")
    parser.add_argument("--border-width", type=float, default=4.0, help="Šírka rámu (mm)")
    parser.add_argument("--base-height", type=float, default=1.0, help="Základná výška čiernej (mm)")
    parser.add_argument("--white-height", type=float, default=2.0, help="Pridaná výška bielej oproti čiernej (mm)")
    parser.add_argument("--dict", type=str, default="DICT_5X5_100", help="OpenCV ArUco dictionary (napr. DICT_5X5_100)")
    parser.add_argument("--no-preview", action="store_true", help="Nesaveovať PNG preview")
    parser.add_argument("--preview-scale", type=int, default=10, help="Scale factor for PNG preview (nearest-neighbor)")

    args = parser.parse_args()

    if not args.batch and args.id is None:
        parser.print_help()
        return

    common = dict(
        marker_size_mm=args.marker_size,
        border_width_mm=args.border_width,
        base_height_mm=args.base_height,
        white_height_mm=args.white_height,
        border_height_offset_mm=args.border_offset,
        voxel_size_mm=args.voxel_size,
        save_preview=(not args.no_preview),
        preview_scale=args.preview_scale,
    )

    if args.optimized:
        gen_cls = ArucoSTLGeneratorVoxelOptimized
        method = "create_optimized_stl"
        extra = dict(merge_top=args.merge_top, merge_walls=args.merge_walls)

        suffix = "surface"
    else:
        gen_cls = ArucoSTLGeneratorVoxel
        method = "create_voxel_stl"
        extra = {}
        suffix = "voxels"

    def out_name(mid: int) -> str:
        if args.output:
            return args.output.replace("{id}", str(mid))
        return f"aruco_{suffix}_id_{mid}.stl"

    if args.batch:
        for mid in range(5):
            g = gen_cls(marker_id=mid, dictionary=args.dict)
            fn = out_name(mid)
            getattr(g, method)(output_file=fn, **common, **extra)
            print(f"✅ {fn}")
    else:
        g = gen_cls(marker_id=args.id, dictionary=args.dict)
        fn = out_name(args.id)
        getattr(g, method)(output_file=fn, **common, **extra)
        print(f"✅ {fn}")


if __name__ == "__main__":
    import sys

    # demo bez argumentov
    if len(sys.argv) == 1:
        print("DEMO: Povrchová (odľahčená) verzia")
        ArucoSTLGeneratorVoxelOptimized(marker_id=0).create_optimized_stl(
            voxel_size_mm=1.0,
            output_file="aruco_surface_demo.stl",
            merge_top=False,
            merge_walls=True,
            save_preview=False,
        )
        print("✅ aruco_surface_demo.stl")
    else:
        main()

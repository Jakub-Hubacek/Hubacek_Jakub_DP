"""
ArUco Router - Endpointy pre generovanie ArUco markerov (PNG a STL)
"""

from fastapi import APIRouter, HTTPException, Query, Depends
from fastapi.responses import FileResponse, StreamingResponse
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pathlib import Path
import tempfile
import os
import io

from ..database import get_db
from ..models import PLCDevice

router = APIRouter(prefix="/aruco", tags=["ArUco"])


@router.get("/next-id")
async def get_next_available_id(db: AsyncSession = Depends(get_db)):
    """Vráti najnižšie voľné ArUco ID (0-249), ktoré ešte nie je priradené žiadnemu zariadeniu."""
    result = await db.execute(select(PLCDevice.aruco_id))
    used_ids = set(result.scalars().all())
    for i in range(250):
        if i not in used_ids:
            return {"id": i}
    raise HTTPException(status_code=409, detail="All ArUco IDs (0-249) are already in use")


def get_generator(aruco_id: int, dictionary: str = "DICT_5X5_250"):
    """Získaj ArUco generátor"""
    from ..services.aruco_gen import ArucoSTLGeneratorVoxelOptimized

    if not 0 <= aruco_id <= 249:
        raise HTTPException(
            status_code=400,
            detail="ArUco ID musí byť v rozsahu 0-249 (5x5 dictionary)"
        )

    return ArucoSTLGeneratorVoxelOptimized(marker_id=aruco_id, dictionary=dictionary)


@router.get("/png/{aruco_id}")
async def generate_png(
    aruco_id: int,
    size: int = Query(default=200, ge=50, le=1000, description="Veľkosť obrázka v pixeloch"),
    border: bool = Query(default=True, description="Pridať biely rám okolo identifikátora")
):
    """
    Generuje PNG obrázok ArUco identifikátora.

    - **aruco_id**: ID identifikátora (0-249 pre 5x5 dictionary)
    - **size**: Veľkosť výstupného obrázka v pixeloch
    - **border**: Či pridať biely rám okolo identifikátora
    """
    import cv2
    import numpy as np

    if not 0 <= aruco_id <= 249:
        raise HTTPException(status_code=400, detail="ArUco ID musí byť v rozsahu 0-249")

    try:
        # Získaj ArUco dictionary
        aruco_dict = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_5X5_250)

        # Generuj identifikátor
        marker_img = cv2.aruco.generateImageMarker(aruco_dict, aruco_id, size)

        if border:
            # Pridaj biely rám (10% veľkosti)
            border_size = max(size // 10, 10)
            bordered = np.ones((size + 2 * border_size, size + 2 * border_size), dtype=np.uint8) * 255
            bordered[border_size:border_size + size, border_size:border_size + size] = marker_img
            marker_img = bordered

        # Encode do PNG
        success, buffer = cv2.imencode('.png', marker_img)
        if not success:
            raise HTTPException(status_code=500, detail="Chyba pri generovaní PNG")

        return StreamingResponse(
            io.BytesIO(buffer.tobytes()),
            media_type="image/png",
            headers={
                "Content-Disposition": f"attachment; filename=aruco_{aruco_id}.png"
            }
        )

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Chyba pri generovaní: {str(e)}")


@router.get("/stl/{aruco_id}")
async def generate_stl(
    aruco_id: int,
    marker_size: float = Query(default=50.0, ge=10.0, le=200.0, description="Veľkosť identifikátora v mm"),
    border_width: float = Query(default=4.0, ge=1.0, le=20.0, description="Šírka rámu v mm"),
    base_height: float = Query(default=1.0, ge=0.5, le=5.0, description="Výška základne (čierna) v mm"),
    white_height: float = Query(default=0.6, ge=0.3, le=3.0, description="Pridaná výška bielej v mm"),
    voxel_size: float = Query(default=0.5, ge=0.25, le=2.0, description="Rozlíšenie v mm (menšie = jemnejšie)"),
):
    """
    Generuje STL súbor ArUco identifikátora pre 3D tlač.

    - **aruco_id**: ID identifikátora (0-249 pre 5x5 dictionary)
    - **marker_size**: Veľkosť samotného identifikátora v mm (bez rámu)
    - **border_width**: Šírka bieleho rámu v mm
    - **base_height**: Výška čiernej časti v mm
    - **white_height**: O koľko je biela časť vyššia ako čierna (v mm)
    - **voxel_size**: Rozlíšenie geometrie (menšie = viac detailov, väčší súbor)

    Pre tlač: čiernu časť tlačte čiernym filamentom, bielu (vyvýšenú) bielym.
    """
    if not 0 <= aruco_id <= 249:
        raise HTTPException(status_code=400, detail="ArUco ID musí byť v rozsahu 0-249")

    try:
        generator = get_generator(aruco_id)

        # Vytvor dočasný súbor
        with tempfile.NamedTemporaryFile(suffix=".stl", delete=False) as tmp:
            output_path = tmp.name

        # Generuj STL
        generator.create_optimized_stl(
            marker_size_mm=marker_size,
            border_width_mm=border_width,
            base_height_mm=base_height,
            white_height_mm=white_height,
            border_height_offset_mm=0.05,
            voxel_size_mm=voxel_size,
            output_file=output_path,
            merge_top=False,
            merge_walls=False,
            save_preview=False,
        )

        # Načítaj súbor a vráť ako response
        with open(output_path, 'rb') as f:
            stl_data = f.read()

        # Vymaž dočasný súbor
        os.unlink(output_path)

        return StreamingResponse(
            io.BytesIO(stl_data),
            media_type="application/octet-stream",
            headers={
                "Content-Disposition": f"attachment; filename=aruco_{aruco_id}.stl"
            }
        )

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Chyba pri generovaní STL: {str(e)}")


@router.get("/preview/{aruco_id}")
async def preview_marker(
    aruco_id: int,
    size: int = Query(default=300, ge=100, le=800, description="Veľkosť obrázka")
):
    """
    Vráti PNG preview identifikátora pre zobrazenie v UI (inline, nie download).
    """
    import cv2
    import numpy as np

    if not 0 <= aruco_id <= 249:
        raise HTTPException(status_code=400, detail="ArUco ID musí byť v rozsahu 0-249")

    try:
        aruco_dict = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_5X5_250)
        marker_img = cv2.aruco.generateImageMarker(aruco_dict, aruco_id, size)

        # Pridaj biely rám
        border_size = size // 8
        bordered = np.ones((size + 2 * border_size, size + 2 * border_size), dtype=np.uint8) * 255
        bordered[border_size:border_size + size, border_size:border_size + size] = marker_img

        success, buffer = cv2.imencode('.png', bordered)
        if not success:
            raise HTTPException(status_code=500, detail="Chyba pri generovaní PNG")

        return StreamingResponse(
            io.BytesIO(buffer.tobytes()),
            media_type="image/png"
        )

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Chyba: {str(e)}")

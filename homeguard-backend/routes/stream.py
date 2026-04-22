from fastapi import APIRouter, Response
from fastapi.responses import StreamingResponse
from services.stream_service import stream_service
import asyncio

router = APIRouter(prefix="/stream", tags=["stream"])


async def _mjpeg_generator():
    """Async generator yielding MJPEG multipart frames."""
    boundary = b"--frame"
    while True:
        jpeg = stream_service.get_frame()
        if jpeg:
            yield (
                boundary + b"\r\n"
                b"Content-Type: image/jpeg\r\n"
                b"Content-Length: " + str(len(jpeg)).encode() + b"\r\n\r\n"
                + jpeg + b"\r\n"
            )
        await asyncio.sleep(0.033)  # ~30fps cap


@router.get("/feed")
async def stream_feed():
    """
    MJPEG stream relay from IP Webcam / ngrok.
    Open in browser or Flutter Image.network() for live feed.
    """
    return StreamingResponse(
        _mjpeg_generator(),
        media_type="multipart/x-mixed-replace; boundary=frame",
        headers={"Cache-Control": "no-cache", "Access-Control-Allow-Origin": "*"},
    )


@router.get("/status")
async def stream_status():
    """Returns current stream connection info."""
    return stream_service.status


@router.post("/configure")
async def configure_stream(body: dict):
    """
    Update the IP Webcam source URL.
    Body: { "source_url": "https://xxxx.ngrok.io/video" }
    After setting, restart the stream service.
    """
    url = body.get("source_url", "").strip()
    if not url:
        return {"error": "source_url is required"}
    stream_service.configure(url)
    return {"success": True, "source_url": url}

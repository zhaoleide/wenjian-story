"""Embed all front and back poses, inputs and icons in a single offline page."""

import argparse
from base64 import b64encode
from pathlib import Path
import json
import subprocess
from tempfile import TemporaryDirectory

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parents[2]
ART = ROOT / "native/songfeng/art"


def embed(file):
    blob = file.read_bytes()
    if blob[:4] != b"RIFF" or blob[8:12] != b"WEBP":
        raise ValueError(file)
    return "data:image/webp;base64," + b64encode(blob).decode()


def record_clips(movie):
    """Cut the 24 fps MovieMaker AVI from showcase.gd, not a user save or external media."""
    if not movie:
        return []
    details = json.loads(
        subprocess.check_output(
            [
                "ffprobe",
                "-v",
                "error",
                "-show_entries",
                "stream=codec_name,r_frame_rate,nb_frames",
                "-of",
                "json",
                movie,
            ]
        )
    )["streams"]
    video = details[0]
    if (
        video["codec_name"] != "mjpeg"
        or video["r_frame_rate"] != "24/1"
        or int(video.get("nb_frames", 0)) < 366
        or len(details) < 2
    ):
        raise ValueError("Expected an untrimmed 24 fps showcase.gd AVI with game audio")
    videos = []
    with TemporaryDirectory() as work:
        for i in range(4):
            # The intro and the base robe take 46 + 32 frames. Leave two
            # frames on either side of each 72-frame pose for a clean loop.
            first = 46 + 32 + i * 72 + 2
            count = 68
            path = Path(work) / f"{i}.mp4"
            subprocess.run(
                [
                    "ffmpeg",
                    "-nostdin",
                    "-loglevel",
                    "error",
                    "-threads",
                    "1",
                    "-ss",
                    f"{first/24:.8f}",
                    "-i",
                    movie,
                    "-t",
                    f"{count/24:.8f}",
                    "-vf",
                    "scale=1024:640:in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p",
                    "-c:v",
                    "libx264",
                    "-threads",
                    "2",
                    "-crf",
                    "19",
                    "-profile:v",
                    "high",
                    "-color_primaries",
                    "bt709",
                    "-color_trc",
                    "bt709",
                    "-colorspace",
                    "bt709",
                    "-af",
                    "afade=in:d=0.055,afade=out:st=2.69:d=0.13",
                    "-c:a",
                    "aac",
                    "-b:a",
                    "112k",
                    "-movflags",
                    "+faststart",
                    path,
                ],
                check=True,
            )
            videos.append("data:video/mp4;base64," + b64encode(path.read_bytes()).decode())
    if len(set(videos)) != 4:
        raise ValueError("Repeated promotion clip")
    return videos


def build(frames, output, movie=None):
    data = json.loads((frames / "index.json").read_text())
    poses = {}
    for view in ["front", "rear"]:
        poses[view] = [
            [embed(frames / f"{view}-{realm}-{tier}.webp") for tier in range(6)] for realm in range(5)
        ]
    if len({pose for entries in poses.values() for row in entries for pose in row}) != 60:
        raise ValueError("One or more views are duplicates.")
    template = (TOOLS / "page.html").read_text()
    for key, value in {
        "LOGO": embed(ART / "logo.webp"),
        "SPELLS": embed(ART / "arts.webp"),
        "BOOK": json.dumps(data, ensure_ascii=False).replace("<", r"\u003c"),
        "IMAGES": json.dumps(poses, separators=(",", ":")),
        "VIDEOS": json.dumps(record_clips(movie), separators=(",", ":")),
    }.items():
        template = template.replace("__" + key + "__", value)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(template)
    print(output, output.stat().st_size, "bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("frames", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--movie", type=Path, help="Include four promotion clips from showcase.gd")
    argv = parser.parse_args()
    build(argv.frames, argv.output, argv.movie)

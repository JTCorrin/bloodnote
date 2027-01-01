#!/usr/bin/env bash
# Sync, verify, preview stills, parallel-render, and QA the Bloodnote launch clip via Bloodshot.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BS_DIR="${BLOODSHOT_DIR:-$ROOT/.tools/bloodshot}"
if [ -d "$ROOT/promo/bloodnote_launch" ]; then
    SRC_DIR="$ROOT/promo/bloodnote_launch"
    ASSETS_DIR="$ROOT/promo/assets"
    OUT_DIR="$ROOT/promo/out"
else
    SRC_DIR="$ROOT/bloodnote_launch"
    ASSETS_DIR="$ROOT/assets"
    OUT_DIR="$ROOT/renders"
fi
DST_DIR="$BS_DIR/src/examples/flagship/bloodnote_launch"
BS_ASSETS="$BS_DIR/target/bloodnote_assets"
FILM="bloodnote_launch"

export PATH="$ROOT/.tools/llvm/bin:$PATH"
if [ -x "$ROOT/.tools/llvm/bin/clang" ]; then
    export BLOOD_CC="${BLOOD_CC:-$ROOT/.tools/llvm/bin/clang}"
fi
export BLOODSHOT_TRACE="${BLOODSHOT_TRACE:-cpu}"

ensure_bloodshot() {
    if [ ! -d "$BS_DIR/.git" ]; then
        echo "Cloning anomalyco/bloodshot into $BS_DIR..."
        git clone --depth 1 https://github.com/anomalyco/bloodshot.git "$BS_DIR"
    fi
    if [ ! -d "$BS_DIR/.toolchain" ]; then
        (cd "$BS_DIR" && ./scripts/bloodshot setup)
    fi
}

sync_film() {
    ensure_bloodshot
    mkdir -p "$DST_DIR" "$OUT_DIR" "$BS_ASSETS"
    rm -f "$DST_DIR"/*.blood
    cp "$SRC_DIR"/*.blood "$DST_DIR/"
    if [ -d "$ASSETS_DIR" ]; then
        cp -f "$ASSETS_DIR"/* "$BS_ASSETS/" 2>/dev/null || true
    fi
}

render_parallel() {
    local out_mp4="${1:-$OUT_DIR/bloodnote-launch-v2.mp4}"
    local fps="${FPS:-30}"
    local spp="${BLOODSHOT_SPP:-6}"
    local chunks_dir="$OUT_DIR/.chunks-${fps}fps"
    local wav_file="${out_mp4%.mp4}.wav"

    sync_film
    echo "[1/4] Building and verifying $FILM (36.0s / 2,160 frames @ 60fps)..."
    (cd "$BS_DIR" && ./scripts/bloodshot verify "$FILM")

    echo "[2/4] Exporting mastered 48 kHz soundtrack..."
    (cd "$BS_DIR" && "./target/$FILM" --audio-out "$wav_file" --no-verify)

    rm -rf "$chunks_dir"
    mkdir -p "$chunks_dir"

    # Exact act boundaries for 36.0s v2 film:
    # Act 1 (2D + Clip1): 0.0s..7.2s, Act 2a (3D): 7.2s..9.7s, Acts 2b..5 (2D + Clips 2,3): 9.7s..36.0s
    local total=$((36 * fps))
    local f_3d_start=$(( (72 * fps) / 10 ))
    local f_3d_end=$(( (97 * fps) / 10 ))

    local -a ranges=()
    # Pre-3D (2 chunks)
    local mid1=$((f_3d_start / 2))
    ranges+=("0 $mid1 0")
    ranges+=("$mid1 $f_3d_start 0")
    # 3D grimoire Act 2a (4 chunks)
    local span3d=$((f_3d_end - f_3d_start))
    local q3d=$((span3d / 4))
    ranges+=("$f_3d_start $((f_3d_start + q3d)) 1")
    ranges+=("$((f_3d_start + q3d)) $((f_3d_start + 2 * q3d)) 1")
    ranges+=("$((f_3d_start + 2 * q3d)) $((f_3d_start + 3 * q3d)) 1")
    ranges+=("$((f_3d_start + 3 * q3d)) $f_3d_end 1")
    # Post-3D (6 chunks)
    local span2=$((total - f_3d_end))
    local step2=$((span2 / 6))
    for k in 0 1 2 3 4 5; do
        local s=$((f_3d_end + k * step2))
        local e=$((k == 5 ? total : f_3d_end + (k + 1) * step2))
        ranges+=("$s $e 0")
    done

    echo "[3/4] Rendering 1920x1080 @ ${fps}fps (${total} frames, 3D SPP=${spp}) with memory-safe worker pools..."
    local max_2d="${MAX_2D_JOBS:-2}"
    local max_3d="${MAX_3D_JOBS:-1}"

    run_pool() {
        local want_3d="$1"
        local max_jobs="$2"
        local -a pids=()
        local idx=0
        for spec in "${ranges[@]}"; do
            read -r s e is3d <<< "$spec"
            local cfile
            cfile=$(printf "%s/chunk_%02d.mp4" "$chunks_dir" "$idx")
            if [ "$is3d" = "$want_3d" ]; then
                while [ "${#pids[@]}" -ge "$max_jobs" ]; do
                    wait -n
                    local -a alive=()
                    for p in "${pids[@]}"; do
                        if kill -0 "$p" 2>/dev/null; then alive+=("$p"); fi
                    done
                    pids=("${alive[@]}")
                done
                (
                    cd "$BS_DIR"
                    BLOODSHOT_SPP="$spp" "./target/$FILM" -o "$cfile" --fps "$fps" --from "f$s" --to "f$e" \
                        --preset print --shutter-samples 1 --no-audio --no-verify \
                        > "$chunks_dir/log_${idx}.txt" 2>&1
                ) &
                pids+=("$!")
            fi
            idx=$((idx + 1))
        done
        for pid in "${pids[@]}"; do wait "$pid"; done
    }

    run_pool 0 "$max_2d"
    echo "  -> Wave A (all 2D + composited anime clips) complete."

    if [ -n "${REUSE_3D_FROM:-}" ] && [ -f "$REUSE_3D_FROM" ]; then
        local reuse_start="${REUSE_3D_START:-5.5}"
        local reuse_dur="${REUSE_3D_DUR:-2.5}"
        echo "  -> Wave B: reusing identical 3D grimoire segment from $REUSE_3D_FROM (${reuse_start}s + ${reuse_dur}s)..."
        local full3d="$chunks_dir/reuse_3d.mp4"
        ffmpeg -y -hide_banner -loglevel error \
            -ss "$reuse_start" -t "$reuse_dur" -i "$REUSE_3D_FROM" \
            -an -r "$fps" -c:v libx264 -profile:v high -preset slow -crf 14 \
            -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
            -video_track_timescale 30000 "$full3d"
        # Replace the 4 3D chunk placeholders with the single reused 3D segment
        local -a merged_chunks=()
        local idx=0
        local inserted=0
        for spec in "${ranges[@]}"; do
            read -r _ _ is3d <<< "$spec"
            if [ "$is3d" = "1" ]; then
                if [ "$inserted" = "0" ]; then
                    merged_chunks+=("$full3d")
                    inserted=1
                fi
            else
                merged_chunks+=("$(printf "%s/chunk_%02d.mp4" "$chunks_dir" "$idx")")
            fi
            idx=$((idx + 1))
        done
        echo "[4/4] Stitching video chunks and muxing mastered audio..."
        local list_file="$chunks_dir/concat.txt"
        : > "$list_file"
        for cf in "${merged_chunks[@]}"; do
            printf "file '%s'\n" "$cf" >> "$list_file"
        done
    else
        run_pool 1 "$max_3d"
        echo "  -> Wave B (3D path-traced grimoire) complete."
        echo "[4/4] Stitching video chunks and muxing mastered audio..."
        local list_file="$chunks_dir/concat.txt"
        : > "$list_file"
        local idx=0
        for _ in "${ranges[@]}"; do
            printf "file '%s/chunk_%02d.mp4'\n" "$chunks_dir" "$idx" >> "$list_file"
            idx=$((idx + 1))
        done
    fi

    ffmpeg -y -hide_banner -loglevel error \
        -f concat -safe 0 -i "$list_file" \
        -i "$wav_file" \
        -map 0:v:0 -map 1:a:0 \
        -c:v copy -c:a aac -b:a 256k -ar 48000 \
        -movflags +faststart -shortest \
        "$out_mp4"

    local web_mp4="${out_mp4%.mp4}-web.mp4"
    ffmpeg -y -hide_banner -loglevel error \
        -i "$out_mp4" \
        -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p \
        -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
        -c:a copy -movflags +faststart \
        "$web_mp4"

    rm -rf "$chunks_dir"
    echo "Rendered master + web:"
    ls -lh "$out_mp4" "$web_mp4" "$wav_file"
}

cmd="${1:-help}"
shift || true

case "$cmd" in
    setup)
        ensure_bloodshot
        ;;
    sync)
        sync_film
        echo "Synced $SRC_DIR -> $DST_DIR"
        ;;
    build)
        sync_film
        (cd "$BS_DIR" && ./scripts/bloodshot build "$FILM" "$@")
        ;;
    verify)
        sync_film
        (cd "$BS_DIR" && ./scripts/bloodshot verify "$FILM" "$@")
        ;;
    params)
        sync_film
        (cd "$BS_DIR" && ./scripts/bloodshot params "$FILM" "$@")
        ;;
    beats)
        sync_film
        mkdir -p "$OUT_DIR/beats"
        (cd "$BS_DIR" && ./scripts/bloodshot beats "$FILM" "$@")
        cp -f "$BS_DIR"/target/beats/"$FILM"*.png "$OUT_DIR/beats/" 2>/dev/null || true
        echo "Beat stills saved under $OUT_DIR/beats/"
        ;;
    stills)
        sync_film
        (cd "$BS_DIR" && ./scripts/bloodshot build "$FILM")
        mkdir -p "$OUT_DIR/stills"
        (cd "$BS_DIR" && "./target/$FILM" --stills "$OUT_DIR/stills" "$@")
        ;;
    render)
        render_parallel "${1:-$OUT_DIR/bloodnote-launch-v2.mp4}"
        ;;
    qa)
        TARGET="${1:-$OUT_DIR/bloodnote-launch-v2.mp4}"
        shift || true
        QA_TMP="$OUT_DIR/.qa-frames"
        rm -rf "$QA_TMP" && mkdir -p "$QA_TMP"
        ffmpeg -y -hide_banner -loglevel error -i "$TARGET" -vf scale=640:360 "$QA_TMP/%04d.png"
        FPS_DETECT="$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$TARGET" | awk -F/ '{if ($2>0) printf "%.0f", $1/$2; else print $1}')"
        WAV_TMP="$QA_TMP/decoded.wav"
        ffmpeg -y -hide_banner -loglevel error -i "$TARGET" -vn -acodec pcm_s16le -ar 48000 -ac 2 "$WAV_TMP"
        (cd "$BS_DIR" && ./scripts/bloodshot qa --frames "$QA_TMP" --fps "${FPS_DETECT:-30}" --hold 34.6..36.0 --audio "$WAV_TMP" "$@")
        rm -rf "$QA_TMP"
        ;;
    *)
        cat <<EOF
Usage: ./scripts/render-promo.sh <command> [args...]

Commands:
  setup                 Clone Bloodshot into .tools/bloodshot and install its toolchain
  sync                  Copy bloodnote_launch/*.blood and assets into Bloodshot
  build                 Compile the film binary
  verify                Run Bloodshot CPU verifier across all 2,160 frames
  params                List live --set iteration parameters
  beats                 Render 1080p PNG stills at every story beat
  stills --at f0,...    Render specific frames (supports --set key=val)
  render [out.mp4]      Parallel 1920x1080 render + compact web MP4 (env: FPS=30|60 BLOODSHOT_SPP=6|12)
  qa [file.mp4]         Run Bloodshot automated WCAG flash, picture, and decoded audio QA
EOF
        ;;
esac

#!/bin/bash

# X11 VNC startup script using Xvfb (Virtual Framebuffer) and x11vnc
# This is the tried-and-true method that actually works reliably for headless VNC

set -euo pipefail
export TERM=xterm-256color

# Configuration
BASE_VNC_PORT="5901"
LOG_FILE="$HOME/.vnc/lxqt-vnc.log"
# Allow resolution override via environment variable VNC_RESOLUTION, default to 1920x1080 for modern displays
RESOLUTION="${VNC_RESOLUTION:-1920x1080}"
DEPTH="24"

# Function to find available display number
find_available_display() {
    local display_num
    for display_num in {10..99}; do
        # Check if display is not in use (no lock file and no socket)
        if [ ! -f "/tmp/.X${display_num}-lock" ] && [ ! -S "/tmp/.X11-unix/X${display_num}" ]; then
            echo ":${display_num}"
            return 0
        fi
    done
    echo ":99"  # Fallback
}

# Find available display and set VNC port accordingly
DISPLAY_NUM=$(find_available_display)
DISPLAY_NUMBER=${DISPLAY_NUM#:}  # Remove the colon
VNC_PORT=$((BASE_VNC_PORT + DISPLAY_NUMBER - 10))  # Port 5901 for :10, 5902 for :11, etc.

# Create log directory
mkdir -p "$HOME/.vnc"

# Function to log with timestamps
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Function to cleanup existing processes
cleanup_existing() {
    log "Cleaning up existing VNC and X server processes..."
    
    # Kill any x11vnc processes owned by this user
    pkill -u "$(id -u)" -f "x11vnc" 2>/dev/null || true
    
    # Kill any Xvfb processes owned by this user
    pkill -u "$(id -u)" -f "Xvfb" 2>/dev/null || true
    
    # Kill window manager processes (i3 or openbox) owned by this user
    pkill -u "$(id -u)" -f "i3" 2>/dev/null || true
    pkill -u "$(id -u)" -f "openbox" 2>/dev/null || true
    
    # Clean up any stale lock files and sockets owned by this user
    for display in {10..99}; do
        local lock_file="/tmp/.X${display}-lock"
        local socket_file="/tmp/.X11-unix/X${display}"
        
        # Remove lock file if owned by this user
        if [ -f "$lock_file" ] && [ "$(stat -c '%U' "$lock_file" 2>/dev/null)" = "$(whoami)" ]; then
            rm -f "$lock_file" 2>/dev/null || true
        fi
        
        # Remove socket if owned by this user  
        if [ -S "$socket_file" ] && [ "$(stat -c '%U' "$socket_file" 2>/dev/null)" = "$(whoami)" ]; then
            rm -f "$socket_file" 2>/dev/null || true
        fi
    done
    
    sleep 3
}

# Function to start Xvfb
start_xvfb() {
    log "Starting Xvfb virtual framebuffer on display $DISPLAY_NUM..."
    
    if ! command -v Xvfb >/dev/null 2>&1; then
        log "ERROR: Xvfb not found. Please install it: sudo pacman -S xorg-server-xvfb"
        exit 1
    fi
    
    # Start Xvfb
    Xvfb "$DISPLAY_NUM" \
        -screen 0 "${RESOLUTION}x${DEPTH}" \
        -ac \
        -nolisten tcp \
        -dpi 96 \
        > "$HOME/.vnc/xvfb.log" 2>&1 &
    
    XVFB_PID=$!
    echo $XVFB_PID > "$HOME/.vnc/xvfb.pid"
    
    # Wait for X server to start
    log "Waiting for X server to initialize..."
    sleep 2
    
    # Check if Xvfb is still running
    if ! kill -0 $XVFB_PID 2>/dev/null; then
        log "ERROR: Xvfb failed to start. Check logs:"
        tail -10 "$HOME/.vnc/xvfb.log" | tee -a "$LOG_FILE"
        exit 1
    fi
    
    log "Xvfb started successfully with PID $XVFB_PID"
}

# Function to start window manager and desktop
start_desktop() {
    log "Starting i3 window manager (fallback to Openbox if unavailable) and desktop components..."
    
    export DISPLAY="$DISPLAY_NUM"
    
    # Start window manager: prefer i3, fallback to openbox
    if command -v i3 >/dev/null 2>&1; then
        log "Launching i3 window manager..."
        i3 > "$HOME/.vnc/i3.log" 2>&1 &
        WM_PID=$!
        echo $WM_PID > "$HOME/.vnc/wm.pid"
        log "Started i3 with PID $WM_PID"
    elif command -v openbox >/dev/null 2>&1; then
        log "i3 not found; falling back to openbox"
        openbox-session > "$HOME/.vnc/openbox.log" 2>&1 &
        WM_PID=$!
        echo $WM_PID > "$HOME/.vnc/wm.pid"
        log "Started openbox (fallback) with PID $WM_PID"
    else
        log "WARNING: Neither i3 nor openbox found; running without window manager"
    fi
    
    # Start panel with application launcher
    # if command -v tint2 >/dev/null 2>&1; then
    #     sleep 2  # Wait for window manager to initialize
    #     tint2 > "$HOME/.vnc/tint2.log" 2>&1 &
    #     PANEL_PID=$!
    #     echo $PANEL_PID > "$HOME/.vnc/tint2.pid"
    #     log "Started tint2 panel with launcher icons (PID $PANEL_PID)"
    # fi
    
    # Start file manager in the background (for desktop icons)
    # if command -v pcmanfm >/dev/null 2>&1; then
    #     sleep 1
    #     pcmanfm --desktop > "$HOME/.vnc/pcmanfm.log" 2>&1 &
    #     PCMANFM_PID=$!
    #     echo $PCMANFM_PID > "$HOME/.vnc/pcmanfm.pid"
    #     log "Started pcmanfm desktop with PID $PCMANFM_PID"
    # fi

    # Set a nicer default cursor (avoid ugly X root cursor)
    if command -v xsetroot >/dev/null 2>&1; then
        xsetroot -cursor_name left_ptr 2>/dev/null || true
        log "Set default cursor to left_ptr"
    else
        log "xsetroot not found; install with: sudo pacman -S xorg-xsetroot (part of xorg-apps)"
    fi

    # Apply cursor theme if provided
    if [ -n "${XCURSOR_THEME:-}" ]; then
        export XCURSOR_THEME
        export XCURSOR_SIZE="${XCURSOR_SIZE:-24}"
        log "Cursor theme set: $XCURSOR_THEME (size ${XCURSOR_SIZE})"
    fi
}

# Function to start x11vnc
start_x11vnc() {
    log "Starting x11vnc server on port $VNC_PORT..."
    
    if ! command -v x11vnc >/dev/null 2>&1; then
        log "ERROR: x11vnc not found. Please install it: sudo pacman -S x11vnc"
        exit 1
    fi
    
    export DISPLAY="$DISPLAY_NUM"
    
    # Start x11vnc
    x11vnc \
        -display "$DISPLAY_NUM" \
        -rfbport "$VNC_PORT" \
        -listen 0.0.0.0 \
        -noxdamage \
        -noxfixes \
        -noxrecord \
        -noshm \
        -nobell \
        -nopw \
        -shared \
        -forever \
        -bg \
        -o "$HOME/.vnc/x11vnc.log"
    
    # x11vnc runs in background mode (-bg), so we need to find its PID
    sleep 2
    X11VNC_PID=$(pgrep -f "x11vnc.*$DISPLAY_NUM" || true)
    if [ -n "$X11VNC_PID" ]; then
        echo $X11VNC_PID > "$HOME/.vnc/x11vnc.pid"
        log "x11vnc started successfully with PID $X11VNC_PID"
    else
        log "ERROR: x11vnc failed to start. Check logs:"
        tail -20 "$HOME/.vnc/x11vnc.log" | tee -a "$LOG_FILE"
        exit 1
    fi
}

# Main execution
main() {
    log "=== Starting X11 VNC service setup ==="
    log "User: $(whoami)"
    log "Home: $HOME"
    log "Display: $DISPLAY_NUM"
    log "Resolution: $RESOLUTION"
    if [ "$RESOLUTION" = "1024x768" ]; then
        log "WARNING: Resolution fell back to 1024x768 (set VNC_RESOLUTION env var to change)"
    fi
    log "VNC Port: $VNC_PORT"
    
    # Cleanup any existing processes
    cleanup_existing
    
    # Start Xvfb virtual framebuffer
    start_xvfb
    
    # Start desktop environment
    start_desktop
    
    # Start VNC server
    start_x11vnc
    
    log "=== VNC service started successfully ==="
    log "VNC server listening on port $VNC_PORT"
    log "Connect using: vnc://$(hostname -I | awk '{print $1}'):$VNC_PORT"
    log "Local connection: vnc://localhost:$VNC_PORT"
    log "Logs available at: $LOG_FILE"
    
    # Keep script running to maintain the session
    log "Service running. Use stop-lxqt-vnc.sh to stop."
    
    # Wait for all background processes
    wait 2>/dev/null || true
}

# Handle cleanup on exit
trap 'log "Shutting down VNC service..."; $HOME/bin/stop-lxqt-vnc.sh 2>/dev/null || true' EXIT INT TERM

# Run main function
main "$@"
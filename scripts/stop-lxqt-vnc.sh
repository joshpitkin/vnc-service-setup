#!/bin/bash

echo "Stopping X11 VNC session for user $(whoami)"

# Function to safely stop process by PID file
stop_process_by_pidfile() {
    local pidfile="$1"
    local process_name="$2"
    
    if [ -f "$pidfile" ]; then
        local pid=$(cat "$pidfile")
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            echo "Stopping $process_name (PID: $pid)..."
            kill "$pid" 2>/dev/null
            sleep 2
            # Force kill if still running
            if kill -0 "$pid" 2>/dev/null; then
                kill -9 "$pid" 2>/dev/null || true
            fi
        fi
        rm -f "$pidfile"
    fi
}

# Stop processes using PID files
stop_process_by_pidfile "$HOME/.vnc/x11vnc.pid" "x11vnc"
stop_process_by_pidfile "$HOME/.vnc/xvfb.pid" "Xvfb"
stop_process_by_pidfile "$HOME/.vnc/openbox.pid" "openbox"
stop_process_by_pidfile "$HOME/.vnc/tint2.pid" "tint2"
stop_process_by_pidfile "$HOME/.vnc/pcmanfm.pid" "pcmanfm"

# Kill any remaining X11 VNC processes owned by this user
for process in "x11vnc.*:1" "Xvfb.*:1" openbox tint2 pcmanfm; do
    if pgrep -u "$(id -u)" -f "$process" >/dev/null; then
        echo "Killing remaining $process processes..."
        pkill -u "$(id -u)" -f "$process" 2>/dev/null || true
        sleep 1
    fi
done

# Clean up X11 lock files
rm -f /tmp/.X1-lock 2>/dev/null || true
rm -f /tmp/.X11-unix/X1 2>/dev/null || true

# Clean up log files
rm -f "$HOME/.vnc/"*.log 2>/dev/null || true

echo "X11 VNC session cleanup complete"
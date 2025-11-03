#!/bin/bash

echo "=== X11 VNC Troubleshooting Information ==="
echo

echo "1. Checking required X11 VNC tools:"
echo "x11vnc:"
which x11vnc 2>/dev/null && x11vnc -version 2>&1 | head -2 || echo "x11vnc NOT found! Install with: sudo pacman -S x11vnc"
echo "Xvfb:"
which Xvfb 2>/dev/null && Xvfb -help 2>&1 | head -2 || echo "Xvfb NOT found! Install with: sudo pacman -S xorg-server-xvfb"
echo

echo "2. Checking window manager:"
which openbox 2>/dev/null && openbox --version || echo "openbox NOT found! Install with: sudo pacman -S openbox"
echo

echo "3. Checking for running VNC/X11 processes:"
echo "x11vnc processes:"
pgrep -af x11vnc || echo "No x11vnc processes running"
echo "Xvfb processes:"
pgrep -af Xvfb || echo "No Xvfb processes running"
echo "openbox processes:"
pgrep -af openbox || echo "No openbox processes running"
echo

echo "4. Checking listening VNC ports:"
netstat -tlnp 2>/dev/null | grep 590 || ss -tlnp 2>/dev/null | grep 590 || echo "No VNC ports listening"
echo

echo "5. Checking VNC directory and logs:"
if [ -d "$HOME/.vnc" ]; then
    echo "VNC directory contents:"
    ls -la "$HOME/.vnc/"
    echo
    echo "Recent log files:"
    for log in "$HOME/.vnc/"*.log; do
        if [ -f "$log" ]; then
            echo "=== $log ==="
            tail -15 "$log"
            echo
        fi
    done
else
    echo "No VNC directory found at $HOME/.vnc"
fi

echo "6. Checking X11 display locks:"
echo "X11 lock files:"
ls -la /tmp/.X*-lock 2>/dev/null || echo "No X11 lock files"
echo "X11 sockets:"
ls -la /tmp/.X11-unix/ 2>/dev/null || echo "No X11 sockets directory"
echo

echo "7. Testing X11 virtual framebuffer:"
echo "Current DISPLAY: ${DISPLAY:-not set}"
echo "Testing Xvfb startup:"
timeout 5 Xvfb :99 -screen 0 800x600x24 -nolisten tcp &
sleep 2
if pgrep -f "Xvfb.*:99" >/dev/null; then
    echo "Xvfb test successful"
    pkill -f "Xvfb.*:99"
else
    echo "Xvfb test failed"
fi
echo

echo "8. Systemd service status:"
echo "Service status:"
systemctl --user status lxqt-vnc.service 2>/dev/null || echo "Service not found or not running"
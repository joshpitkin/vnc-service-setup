# Headless VNC Service Setup

This project provides a simple setup for running a lightweight desktop environment (Openbox + tint2 + pcmanfm) in a headless VNC server on Arch Linux. It uses `x11vnc` with `Xvfb` (virtual framebuffer) for maximum compatibility and reliability. A dedicated user account (`joshvnc`) isolates the session from your main login.

## Project Structure

Key files and directories:

- `systemd/user/lxqt-vnc.service` – User systemd unit that launches the headless X11 (Xvfb) + Openbox + x11vnc stack.
- `scripts/start-lxqt-vnc.sh` – Main startup script: finds a free display, launches Xvfb at requested resolution, starts Openbox/tint2/pcmanfm, then x11vnc.
- `scripts/stop-lxqt-vnc.sh` – Clean shutdown of all related processes.
- `scripts/troubleshoot-vnc.sh` – Diagnostics helper (logs, processes, ports).
- `config/xstartup` – Legacy starter kept for reference; Openbox is started directly by the script now.
- `config/menu.xml` – Custom Openbox right‑click menu.
- `install.sh` – Installs service for user and enables lingering.

Removed/obsolete (Wayland/LXQt artifacts) have been purged.

## Prerequisites

## Prerequisites

Before running the installation, make sure you have the required packages installed:

### Essential Packages
```bash
# X11 VNC server and virtual framebuffer
sudo pacman -S x11vnc xorg-server-xvfb

# Lightweight window manager and applications
sudo pacman -S openbox tint2 pcmanfm lxterminal

# Basic fonts
sudo pacman -S ttf-dejavu

# Optional: Application launcher
sudo pacman -S dmenu
```

**Note**: This setup uses the proven `x11vnc` + `Xvfb` combination for reliable headless VNC operation.

### Resolution Override

By default the virtual display starts at `1920x1080`. You can change this by setting the environment variable `VNC_RESOLUTION` in the systemd unit or before manual script execution.

Examples:
```bash
# Temporary manual run at 2560x1440
VNC_RESOLUTION=2560x1440 /home/joshvnc/vnc-service-setup/scripts/start-lxqt-vnc.sh

# Persistent (edit user unit):
systemctl --user edit lxqt-vnc.service
# Add under [Service]:
# Environment=VNC_RESOLUTION=2560x1440
systemctl --user daemon-reload
systemctl --user restart lxqt-vnc.service
```

Valid formats: WIDTHxHEIGHT (e.g. 1920x1080, 2560x1440, 3840x2160). Depth is fixed at 24‑bit.

### Cursor Appearance

By default the root window cursor is set to a modern `left_ptr` instead of the X11 "X". You can customize cursor theme and size via environment variables in the systemd unit:

```ini
Environment=XCURSOR_THEME=Adwaita
Environment=XCURSOR_SIZE=24
```

Popular themes (install first if missing):
- Adwaita (default GNOME) – package usually included
- breeze – `sudo pacman -S breeze-icons`
- capitaine-cursors – `sudo pacman -S capitaine-cursors`

Example changing to Breeze at 32px:
```bash
systemctl --user edit lxqt-vnc.service
# Add or modify:
# Environment=XCURSOR_THEME=breeze
# Environment=XCURSOR_SIZE=32
systemctl --user daemon-reload
systemctl --user restart lxqt-vnc.service
```

If the cursor does not change, ensure the theme exists under `/usr/share/icons/<theme>/cursors/` and that `xsetroot` is installed (`sudo pacman -S xorg-xsetroot`).

### Create VNC User
```bash
sudo useradd -m -s /bin/bash joshvnc
sudo passwd joshvnc
```

## Installation Instructions

1. **Clone the Repository**: Clone this repository to your local machine.

2. **Make Installation Script Executable**: 
   ```bash
   chmod +x install.sh
   ```

3. **Run the Installation Script**: Execute the `install.sh` script with sudo to set up the VNC service and copy the necessary configuration files.

   ```bash
   sudo ./install.sh
   ```

4. **No VNC password needed**: x11vnc will start without authentication by default (you can configure authentication later if needed).

5. **Start the VNC Service**: The installation script automatically enables the service. To start it:

   ```bash
   # Method 1: Using machinectl (recommended)
   sudo machinectl shell joshvnc@ /bin/systemctl --user start lxqt-vnc.service
   
   # Method 2: Direct script execution (if systemd issues persist)
   sudo -u joshvnc /home/joshvnc/vnc-service-setup/scripts/start-lxqt-vnc.sh &
   ```

6. **Connect to the VNC Server**: Use a VNC client to connect to the server. The default display is usually `:1`, which corresponds to port `5901`.

## Usage

After setting up the VNC service, you can connect to the Openbox desktop environment using your preferred VNC client. The service automatically finds an available display number starting from :10 and uses the corresponding port (5901 for :10, 5902 for :11, etc.).

## Connection Details

To find the current VNC connection details:

```bash
# Check what display and port VNC is using
sudo -u joshvnc pgrep -af x11vnc

# Example output: x11vnc -display :11 -rfbport 5902 ...
# This means connect to localhost:5902

# Quick connection test
telnet localhost [PORT_NUMBER]
```

**Example VNC client connections:**
- **RealVNC Viewer**: `localhost:5902` (adjust port as needed)
- **TightVNC**: `localhost::5902` 
- **Remmina**: `vnc://localhost:5902`

## Troubleshooting

- **Check service status**: 
  ```bash
  sudo machinectl shell joshvnc@ /bin/systemctl --user status lxqt-vnc.service
  ```

- **View service logs**:
  ```bash
  sudo machinectl shell joshvnc@ /bin/journalctl --user -u lxqt-vnc.service
  ```

- **Run diagnostic script**:
  ```bash
  sudo machinectl shell joshvnc@ /bin/bash /home/joshvnc/vnc-service-setup/scripts/troubleshoot-vnc.sh
  ```

- **If the service fails to start**:
  - Ensure all required packages are installed (`x11vnc`, `xorg-server-xvfb`, `openbox`)
  - Verify the `joshvnc` user exists and has a home directory
  - Check for port conflicts: `ss -tlnp | grep 5901`

- **Connection issues**:
  - Make sure no firewall is blocking VNC ports (5901-5999)
  - Find the active VNC port: `sudo -u joshvnc pgrep -af x11vnc` (look for -rfbport)
  - Verify x11vnc is running: `sudo -u joshvnc pgrep -af x11vnc`
  - Check Xvfb is running: `sudo -u joshvnc pgrep -af Xvfb`  
  - Check logs: `sudo -u joshvnc tail -f /home/joshvnc/.vnc/*.log`
  - Verify port is listening: `ss -tlnp | grep 590`

## Quick Test

Before running the full installation, you can test if the X11 VNC approach works on your system:

```bash
# Install required packages first
sudo pacman -S x11vnc xorg-server-xvfb openbox

# Test basic functionality
Xvfb :99 -screen 0 1024x768x24 -nolisten tcp &
export DISPLAY=:99
openbox &
x11vnc -display :99 -nopw -listen localhost -rfbport 5999 -bg

# Test connection (from another terminal)
# Connect with any VNC client to localhost:5999

# Cleanup
pkill -f "Xvfb.*:99"
pkill -f "x11vnc.*:99" 
pkill openbox
```

## Summary

This setup provides a complete headless VNC service that starts automatically on boot, running with a dedicated user account for security isolation. The service uses x11vnc with Xvfb (virtual framebuffer) - this is the tried-and-true method that actually works reliably for headless VNC, unlike the problematic modern wayvnc approach that fails due to compositor issues.

## License

This project is licensed under the MIT License. See the LICENSE file for more details.
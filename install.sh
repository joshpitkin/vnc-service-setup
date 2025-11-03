#!/bin/bash

# This script automates the installation and setup process for the VNC service.

# Define variables
USER="joshvnc"
USER_SYSTEMD_DIR="/home/$USER/.config/systemd/user"

# Check if joshvnc user exists
if ! id "$USER" &>/dev/null; then
    echo "Error: User '$USER' does not exist. Please create it first with:"
    echo "sudo useradd -m -s /bin/bash $USER"
    echo "sudo passwd $USER"
    exit 1
fi

# Create systemd user directory for joshvnc
echo "Creating systemd user directory..."
sudo mkdir -p "$USER_SYSTEMD_DIR"

# Copy the systemd service file to the user's systemd directory
echo "Installing systemd service..."
sudo cp ./systemd/user/lxqt-vnc.service "$USER_SYSTEMD_DIR/"

# Set correct ownership
sudo chown -R $USER:$USER "/home/$USER/.config"

# Copy configuration files to user directory
echo "Setting up configuration files..."
sudo mkdir -p "/home/$USER/.vnc"
if [ -f "./config/xstartup" ]; then
    sudo cp "./config/xstartup" "/home/$USER/.vnc/"
    sudo chmod +x "/home/$USER/.vnc/xstartup"
fi

# Create project directory in joshvnc home and copy scripts
echo "Copying scripts to $USER home directory..."
sudo mkdir -p "/home/$USER/vnc-service-setup/scripts"
sudo cp -r ./scripts/* "/home/$USER/vnc-service-setup/scripts/"
sudo chown -R $USER:$USER "/home/$USER/vnc-service-setup"
sudo chmod +x "/home/$USER/vnc-service-setup/scripts/"*.sh

# Enable lingering for the user so services can run without being logged in
echo "Enabling lingering for user $USER..."
sudo loginctl enable-linger $USER

# Enable lingering for the user so services can run without being logged in
echo "Enabling lingering for user $USER..."
sudo loginctl enable-linger $USER

# Wait for user runtime directory to be created
sleep 2

# Configure systemd service as user
echo "Configuring systemd service as user $USER..."
sudo machinectl shell $USER@ /bin/systemctl --user daemon-reload
sudo machinectl shell $USER@ /bin/systemctl --user enable lxqt-vnc.service

echo ""
echo "Installation and setup complete!"
echo ""
echo "To start the VNC server:"
echo "sudo machinectl shell $USER@ /bin/systemctl --user start lxqt-vnc.service"
echo ""
echo "To check service status:"
echo "sudo machinectl shell $USER@ /bin/systemctl --user status lxqt-vnc.service"
echo ""
echo "VNC server will be available on display :1 (port 5901)"
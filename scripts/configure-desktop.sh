#!/bin/bash

# Add keyboard shortcuts to Openbox configuration for application launcher and terminal
# This script modifies the rc.xml file to add useful keybindings

CONFIG_FILE="/home/joshvnc/.config/openbox/rc.xml"

# Create backup
cp "$CONFIG_FILE" "$CONFIG_FILE.backup"

# Add dmenu and terminal keybindings before the closing </keyboard> tag
sed -i '/<\/keyboard>/i \
  <!-- Application launcher with dmenu -->\
  <keybind key="A-F2">\
    <action name="Execute">\
      <startupnotify>\
        <enabled>true</enabled>\
        <name>dmenu</name>\
      </startupnotify>\
      <command>dmenu_run</command>\
    </action>\
  </keybind>\
  <keybind key="A-F1">\
    <action name="Execute">\
      <startupnotify>\
        <enabled>true</enabled>\
        <name>dmenu</name>\
      </startupnotify>\
      <command>dmenu_run</command>\
    </action>\
  </keybind>\
\
  <!-- Terminal launcher -->\
  <keybind key="C-A-t">\
    <action name="Execute">\
      <startupnotify>\
        <enabled>true</enabled>\
        <name>Terminal</name>\
      </startupnotify>\
      <command>lxterminal</command>\
    </action>\
  </keybind>\
\
  <!-- File manager -->\
  <keybind key="C-A-f">\
    <action name="Execute">\
      <startupnotify>\
        <enabled>true</enabled>\
        <name>File Manager</name>\
      </startupnotify>\
      <command>pcmanfm</command>\
    </action>\
  </keybind>' "$CONFIG_FILE"

echo "Added keyboard shortcuts to Openbox configuration:"
echo "- Alt+F1 or Alt+F2: Application launcher (dmenu)"
echo "- Ctrl+Alt+T: Terminal" 
echo "- Ctrl+Alt+F: File Manager"
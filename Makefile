# Use .local/bin as the standard destination for user-level executables
PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
SCRIPT_NAME = bing-wallpaper
SCRIPT_FILE = bing_wallpaper.sh

SDDM_HELPER_SRC = sddm_update.sh
SDDM_HELPER_DEST = /usr/local/sbin/bing-wallpaper-sddm-update
SUDOERS_FILE = /etc/sudoers.d/bing-wallpaper-sddm

AUTOSTART_DIR = $(HOME)/.config/autostart
DESKTOP_FILE = $(AUTOSTART_DIR)/bing-wallpaper.desktop

.PHONY: install uninstall install-with-sddm setup-sudo

install:
	@# Check for dependencies. KDE needs qdbus.
	@echo "Checking dependencies..."
	@for cmd in curl jq; do \
		if ! command -v $$cmd >/dev/null 2>&1; then \
			echo "Error: Missing dependency '$$cmd'. Please install it and try again."; \
			exit 1; \
		fi; \
	done
	@echo "Dependencies found."

	@echo "Installing script to $(BINDIR)/$(SCRIPT_NAME)..."
	mkdir -p $(BINDIR)
	install -m 755 $(SCRIPT_FILE) $(BINDIR)/$(SCRIPT_NAME)

	@echo "Creating autostart entry at $(DESKTOP_FILE)..."
	mkdir -p $(AUTOSTART_DIR)
	@# Create the .desktop file dynamically
	@echo "[Desktop Entry]" > $(DESKTOP_FILE)
	@echo "Type=Application" >> $(DESKTOP_FILE)
	@echo "Name=Bing Wallpaper Daemon" >> $(DESKTOP_FILE)
	@echo "Exec=$(BINDIR)/$(SCRIPT_NAME)" >> $(DESKTOP_FILE)
	@echo "Comment=Fetches Bing daily wallpaper and runs in the background." >> $(DESKTOP_FILE)
	@echo "Icon=preferences-desktop-wallpaper" >> $(DESKTOP_FILE)
	@echo "Terminal=false" >> $(DESKTOP_FILE)
	@echo "X-GNOME-Autostart-enabled=true" >> $(DESKTOP_FILE)
	@echo "X-KDE-autostart-after=plasma-workspace" >> $(DESKTOP_FILE)

	@echo "\n✅ Installation complete."
	@echo "The Bing Wallpaper daemon will start automatically the next time you log in."
	@echo "To start it now without logging out, run: 'pkill -f $(SCRIPT_NAME) && nohup $(BINDIR)/$(SCRIPT_NAME) &'"
	@echo ""
	@echo "Note: SDDM login screen wallpaper updates are enabled by default but require sudo privileges."
	@echo "If you don't want SDDM updates, run the script with --no-sddm flag."
	@echo "To set up passwordless sudo for SDDM updates, run: make setup-sudo"

install-with-sddm: install setup-sudo
	@echo "\n✅ Installation with SDDM support complete."
	@echo "The script can now update both desktop and login screen wallpapers."

setup-sudo:
	@echo "Installing SDDM update helper to $(SDDM_HELPER_DEST)..."
	sudo install -m 755 -o root -g root $(SDDM_HELPER_SRC) $(SDDM_HELPER_DEST)
	@echo "Writing sudoers rule for the helper..."
	@# Stage the rule in a tempfile, validate with visudo, then move it into place.
	@# A malformed sudoers.d entry would silently disable the rule (and warn on every sudo call).
	@tmp=$$(mktemp) && \
		printf '# Allow %s to run the bing-wallpaper SDDM helper without password.\n%s ALL=(root) NOPASSWD: %s\n' "$(USER)" "$(USER)" "$(SDDM_HELPER_DEST)" > $$tmp && \
		sudo visudo -cf $$tmp && \
		sudo install -m 440 -o root -g root $$tmp $(SUDOERS_FILE) && \
		rm -f $$tmp
	@echo "✅ Sudo configuration added. SDDM wallpaper updates will now work without password prompts."

uninstall:
	@echo "Stopping running background process..."
	pkill -f $(SCRIPT_NAME) || echo "Process was not running."

	@echo "Removing installed files..."
	rm -f $(BINDIR)/$(SCRIPT_NAME)
	rm -f $(DESKTOP_FILE)

	@echo "Removing sudo configuration and SDDM helper (if present)..."
	sudo rm -f $(SUDOERS_FILE) $(SDDM_HELPER_DEST) || true

	@echo "\n✅ Uninstallation complete."
	@echo "The script and its autostart entry have been removed."

help:
	@echo "Bing Wallpaper Script Makefile"
	@echo ""
	@echo "Available targets:"
	@echo "  install           - Install the script (basic installation)"
	@echo "  install-with-sddm - Install with SDDM support (includes sudo setup)"
	@echo "  setup-sudo        - Configure passwordless sudo for SDDM updates"
	@echo "  uninstall         - Remove the script and all configurations"
	@echo "  help              - Show this help message"
	@echo ""
	@echo "Usage examples:"
	@echo "  make install                    # Basic installation"
	@echo "  make install-with-sddm          # Install with login screen support"
	@echo "  make uninstall                  # Remove everything"

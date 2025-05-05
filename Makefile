PREFIX ?= $(HOME)
BINDIR ?= $(PREFIX)/bin
SCRIPT = bing_wallpaper.sh

SYSTEMD_USER_DIR = $(HOME)/.config/systemd/user
SYSTEMD_SYSTEM_DIR = /etc/systemd/system

install:
	mkdir -p $(BINDIR)
	install -m 755 $(SCRIPT) $(BINDIR)/bing-wallpaper

	# Install user systemd service
	mkdir -p $(SYSTEMD_USER_DIR)
	install -m 644 bing-wallpaper.service $(SYSTEMD_USER_DIR)/bing-wallpaper.service

	# Install system-wide unlock trigger
	sudo install -m 644 bing-wallpaper-unlock.service $(SYSTEMD_SYSTEM_DIR)/bing-wallpaper-unlock.service

	# Enable services
	systemctl --user daemon-reload
	systemctl --user enable bing-wallpaper.service
	sudo systemctl daemon-reload
	sudo systemctl enable bing-wallpaper-unlock.service

uninstall:
	rm -f $(BINDIR)/bing-wallpaper
	rm -f $(SYSTEMD_USER_DIR)/bing-wallpaper.service
	sudo rm -f $(SYSTEMD_SYSTEM_DIR)/bing-wallpaper-unlock.service

	# Disable services
	systemctl --user disable bing-wallpaper.service
	sudo systemctl disable bing-wallpaper-unlock.service

	systemctl --user daemon-reload
	sudo systemctl daemon-reload

.PHONY: install uninstall


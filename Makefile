PREFIX ?= $(HOME)
BINDIR ?= $(PREFIX)/bin
SCRIPT = bing_wallpaper.sh

install:
	mkdir -p $(BINDIR)
	install -m 755 $(SCRIPT) $(BINDIR)/bing-wallpaper

uninstall:
	rm -f $(BINDIR)/bing-wallpaper

.PHONY: install uninstall

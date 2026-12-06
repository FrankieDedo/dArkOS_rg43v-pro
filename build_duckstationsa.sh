#!/bin/bash

# Build and install DuckStation standalone emulator (AppImage on rk3562/rk3566,
# legacy nogui build from core_builds elsewhere).
#
# As of DuckStation 0.1-10xxx, upstream removed the NoGUI/SDL frontend the old
# recipe compiled (rk3562_core_builds pins the 2022 commit 5ab5070d7). Modern
# DuckStation ships a self-contained AppImage with a built-in fullscreen ImGui
# UI and native Vulkan, so we mirror christianhaitian/dArkOS and install the
# prebuilt AppImage instead of compiling from rk3562_core_builds.
#
# The AppImage self-mounts a squashfs via FUSE (CONFIG_FUSE_FS=y in our kernel,
# libfuse2 in needed_packages.txt). Config lives at the XDG path
# ~/.local/share/duckstation/. Portrait rotation for the RG52 Mini is handled by
# [Display] Rotation = Rotate90 in settings.ini.rg52mini (no source patch, unlike
# flycast) — the AppImage bundles its own SDL3, so our SDL2 RGA rotation does not
# apply to it.


if [ "$CHIPSET" == "rk3566" ] || [ "$CHIPSET" == "rk3562" ]; then
	DUCKSTATION_APPIMAGE="duckstation/duckstation-sa-0.1-10495.AppImage"
	sudo mkdir -p Arkbuild/opt/duckstation
	sudo mkdir -p Arkbuild/home/ark/.local/share/duckstation
	sudo cp "${DUCKSTATION_APPIMAGE}" Arkbuild/opt/duckstation/duckstationsa
	sudo cp duckstation/scripts/standalone-duckstation Arkbuild/usr/local/bin/
	sudo cp duckstation/configs/settings.ini.${UNIT} Arkbuild/home/ark/.local/share/duckstation/settings.ini
	# Install our controller DB to DuckStation's data root (EmuFolders::DataRoot,
	# read in preference to the AppImage's bundled gamecontrollerdb.txt) so SDL3
	# recognizes the built-in rk3562-joystick as a gamepad. vendor/product=0 means
	# SDL derives a name-based GUID. NOTE: DuckStation bundles SDL3, which enumerates this pad's
	# raw buttons differently than SDL2, so it needs the SDL3-order entry (a:b0,b:b1). Use the
	# DuckStation-specific db -- NOT inttools/ (which carries the SDL2 order for gptokeyb et al,
	# and would swap A/B here).
	if [ "$CHIPSET" == "rk3562" ]; then
	  sudo cp duckstation/configs/gamecontrollerdb.txt Arkbuild/home/ark/.local/share/duckstation/gamecontrollerdb.txt
	fi
	call_chroot "chown -R ark:ark /opt/"
	call_chroot "chown -R ark:ark /home/ark/"
	sudo chmod 777 Arkbuild/opt/duckstation/duckstationsa
	sudo chmod 777 Arkbuild/usr/local/bin/standalone-duckstation
else
	if [ -f "Arkbuild_package_cache/${CHIPSET}/duckstationsa.tar.gz" ]; then
		sudo tar -xvzpf Arkbuild_package_cache/${CHIPSET}/duckstationsa.tar.gz
	else
		call_chroot "cd /home/ark &&
		  cd ${CHIPSET}_core_builds &&
		  chmod 777 builds-alt.sh &&
		  eatmydata ./builds-alt.sh duckstationsa
		  "
		sudo mkdir -p Arkbuild/opt/duckstation
		sudo mkdir -p Arkbuild/home/ark/.config/duckstation
		sudo cp -Ra Arkbuild/home/ark/${CHIPSET}_core_builds/duckstationsa-64/duckstation-nogui* Arkbuild/opt/duckstation/.
		sudo cp -Ra Arkbuild/home/ark/${CHIPSET}_core_builds/duckstation/data/database Arkbuild/home/ark/.config/duckstation/
		sudo cp -Ra Arkbuild/home/ark/${CHIPSET}_core_builds/duckstation/data/inputprofiles Arkbuild/home/ark/.config/duckstation/
		sudo cp -Ra Arkbuild/home/ark/${CHIPSET}_core_builds/duckstation/data/resources Arkbuild/home/ark/.config/duckstation/
		sudo cp -Ra Arkbuild/home/ark/${CHIPSET}_core_builds/duckstation/data/shaders Arkbuild/home/ark/.config/duckstation/
		if [ -f "Arkbuild_package_cache/${CHIPSET}/duckstationsa.tar.gz" ]; then
		  sudo rm -f Arkbuild_package_cache/${CHIPSET}/duckstationsa.tar.gz
		fi
		sudo tar -czpf Arkbuild_package_cache/${CHIPSET}/duckstationsa.tar.gz Arkbuild/opt/duckstation/ Arkbuild/home/ark/.config/duckstation/
	fi
	if [ "$UNIT" == "rgb10" ]; then
	  sudo cp -Ra Arkbuild/opt/duckstation/duckstation-nogui.chirgb10 Arkbuild/opt/duckstation/duckstation-nogui
	fi
	sudo rm -fv Arkbuild/opt/duckstation/duckstation-nogui.chirgb10
	sudo cp duckstation/scripts/standalone-duckstation-old Arkbuild/usr/local/bin/standalone-duckstation
	sudo cp duckstation/configs/settings.ini.${UNIT} Arkbuild/home/ark/.config/duckstation/settings.ini
	call_chroot "chown -R ark:ark /opt/"
	call_chroot "chown -R ark:ark /home/ark/"
	sudo chmod 777 Arkbuild/opt/duckstation/duckstation-nogui
	sudo chmod 777 Arkbuild/usr/local/bin/standalone-duckstation
fi
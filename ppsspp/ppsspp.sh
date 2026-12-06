#!/bin/bash

opt_config_directory_std="/opt/ppsspp/backupforromsfolder/ppsspp"
opt_config_directory_2021="/opt/ppsspp-2021/backupforromsfolder/ppsspp"

directory=$(dirname "$2" | cut -d "/" -f2)
roms_config_directory_std="/$directory/psp/ppsspp"
roms_config_directory_2021="/$directory/psp/ppsspp-2021"

directory=$(dirname "$2" | cut -d "/" -f2)

rm /home/ark/.config/ppsspp

# RK3562 devices (RG43H/RG43V Pro, RG52 Mini...): the PPSSPP build is tuned for the
# Vulkan backend, so "standalone"/"standalone-2021" run their Vulkan variants there.
if tr -d '\0' < /proc/device-tree/compatible 2>/dev/null | grep -q "rk3562"; then
  if [[ $1 == "standalone" ]]; then
    set -- "standalone-vulkan" "${@:2}"
  elif [[ $1 == "standalone-2021" ]]; then
    set -- "standalone-2021-vulkan" "${@:2}"
  fi
fi

if [[ $1 == "standalone" ]] || [[ $1 == "standalone-vulkan" ]]; then
  ln -sf $roms_config_directory_std/ /home/ark/.config/ppsspp
  if [[ ! -d "$roms_config_directory_std" ]]; then
    cp -rf $opt_config_directory_std/ $roms_config_directory_std/
  fi
  if [[ ! -f "$roms_config_directory_std/PSP/SYSTEM/controls.ini" ]]; then
    cp -rf $opt_config_directory_std/PSP/SYSTEM/controls.ini $roms_config_directory_std/PSP/SYSTEM/controls.ini
  fi
  if [[ ! -f "$roms_config_directory_std/PSP/SYSTEM/ppsspp.ini.sdl" ]]; then
    cp -rf $opt_config_directory_std/PSP/SYSTEM/ppsspp.ini.sdl $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini.sdl
  fi
  # Seed any new per-game configs (e.g. UCUS98653_ppsspp.ini) without overwriting user-modified ones.
  for f in $opt_config_directory_std/PSP/SYSTEM/*_ppsspp.ini; do
    if [[ -f "$f" ]] && [[ ! -f "$roms_config_directory_std/PSP/SYSTEM/${f##*/}" ]]; then
      cp "$f" "$roms_config_directory_std/PSP/SYSTEM/"
    fi
  done
  echo "VAR=PPSSPPSDL" > /home/ark/.config/KILLIT
  sudo systemctl restart killer_daemon.service
  # PPSSPP tracks instance count via shm at /dev/shm/PPSSPP_ID and refuses to
  # save its config when not the first instance; killer_daemon's SIGTERM can leave
  # it stale, silently dropping settings changes.  Wipe it pre-launch.
  sudo rm -f /dev/shm/PPSSPP_ID
  cp -f $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini.sdl $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini
  if [[ $1 == "standalone-vulkan" ]]; then
   sed -i '/^GraphicsBackend =/c\GraphicsBackend = 3 (VULKAN)' $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini
   if [[ "$(free -m | awk '/^Mem:/{print $2}')" -lt "1900" ]]; then
     if [[ -z "$(zramctl)" ]]; then
       printf "Enabling zram.  Please wait...\n" >> /dev/tty1
       sudo modprobe zram num_devices=1
       echo lz4 | sudo tee /sys/block/zram0/comp_algorithm
       echo 1G | sudo tee /sys/block/zram0/disksize
       sudo mkswap /dev/zram0
       sudo swapon /dev/zram0 -p 5
       printf "Launching ppsspp emulation now" >> /dev/tty1
     fi
   fi
  else
   sed -i '/^GraphicsBackend =/c\GraphicsBackend = 0 (OPENGL)' $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini
  fi
  /opt/ppsspp/PPSSPPSDL --fullscreen "$2"
  cp -f $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini $roms_config_directory_std/PSP/SYSTEM/ppsspp.ini.sdl
  sudo systemctl stop killer_daemon.service
elif [[ $1 == "standalone-2021" ]] || [[ $1 == "standalone-2021-vulkan" ]]; then
  ln -sf $roms_config_directory_2021/ /home/ark/.config/ppsspp
  if [[ ! -d "$roms_config_directory_2021" ]]; then
    cp -rf $opt_config_directory_2021/ $roms_config_directory_2021/
  fi
  if [[ ! -f "$roms_config_directory_2021/PSP/SYSTEM/controls.ini" ]]; then
    cp -rf $opt_config_directory_2021/PSP/SYSTEM/controls.ini $roms_config_directory_2021/PSP/SYSTEM/controls.ini
  fi
  if [[ ! -f "$roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini.sdl" ]]; then
    cp -rf $opt_config_directory_2021/PSP/SYSTEM/ppsspp.ini.sdl $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini.sdl
  fi
  export SDL_AUDIODRIVER=alsa
  echo "VAR=PPSSPPSDL" > /home/ark/.config/KILLIT
  sudo systemctl restart killer_daemon.service
  sudo rm -f /dev/shm/PPSSPP_ID
  cp -f $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini.sdl $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini
  if [[ $1 == "standalone-2021-vulkan" ]]; then
   sed -i '/^GraphicsBackend =/c\GraphicsBackend = 3 (VULKAN)' $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini
  else
   sed -i '/^GraphicsBackend =/c\GraphicsBackend = 0 (OPENGL)' $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini
  fi
  /opt/ppsspp-2021/PPSSPPSDL --fullscreen "$2"
  cp -f $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini $roms_config_directory_2021/PSP/SYSTEM/ppsspp.ini.sdl
  sudo systemctl stop killer_daemon.service
  unset SDL_AUDIODRIVER
else
  if [[ ! -d "/$directory/psp/PSP" ]]; then
    mkdir /$directory/psp/PSP
  fi
  if [[ ! -d "/$directory/psp/PSP/SAVEDATA" ]]; then
    mkdir /$directory/psp/PSP/SAVEDATA
  fi
  if [[ ! -d "/$directory/psp/SAVEDATA" ]]; then
    mkdir /$directory/psp/SAVEDATA
  fi
  /usr/local/bin/watchpsp.sh $directory &
  /usr/local/bin/retroarch -L /home/ark/.config/retroarch/cores/ppsspp_libretro.so "$2"
  sudo kill -9 $(pidof watchpsp.sh)
fi

# Restore RK817 codec state after emulator exit (RK3562 devices only) --
# PPSSPP can leave the audio path in a bad state.
if [ "$(cat /home/ark/.config/.DEVICE)" == "RG56PRO" ] || [ "$(cat /home/ark/.config/.DEVICE)" == "RG43H" ]; then
  amixer -q sset 'Playback Path' HP 2>/dev/null
  amixer -q sset 'Resume Path' ON 2>/dev/null
fi

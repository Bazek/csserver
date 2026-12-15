#!/bin/bash -e

# LinuxGSM
wget -O linuxgsm.sh https://linuxgsm.sh && chmod +x linuxgsm.sh
./linuxgsm.sh csserver && yes | ./csserver install

# Metamod 1.21.1-am
mkdir -p serverfiles/cstrike/addons/metamod/dlls
wget https://www.amxmodx.org/release/metamod-1.21.1-am.zip
unzip metamod-1.21.1-am.zip addons/metamod/dlls/metamod.so -d serverfiles/cstrike
rm metamod-1.21.1-am.zip
sed -iE 's~gamedll_linux .*~gamedll_linux "addons/metamod/dlls/metamod.so"~' serverfiles/cstrike/liblist.gam

# AMXModX 1.10.0.5491
wget https://github.com/alliedmodders/amxmodx/releases/download/1.10.0.5491/amxmodx-1.10.0-git5491-base-linux.tar.gz
tar -zxvf amxmodx-1.10.0-git5491-base-linux.tar.gz -C serverfiles/cstrike
rm amxmodx-1.10.0-git5491-base-linux.tar.gz
wget https://github.com/alliedmodders/amxmodx/releases/download/1.10.0.5491/amxmodx-1.10.0-git5491-cstrike-linux.tar.gz
tar -zxvf amxmodx-1.10.0-git5491-cstrike-linux.tar.gz -C serverfiles/cstrike
rm amxmodx-1.10.0-git5491-cstrike-linux.tar.gz
echo "linux addons/amxmodx/dlls/amxmodx_mm_i386.so" >> serverfiles/cstrike/addons/metamod/plugins.ini

# PODbot V3B24 (APGRoboCop)
wget https://github.com/APGRoboCop/podbot_mm/releases/download/V3B24-APG/podbot_full_V3B24.zip
unzip podbot_full_V3B24.zip -d serverfiles/cstrike/addons
rm podbot_full_V3B24.zip
echo "linux addons/podbot/podbot_mm.so" >> serverfiles/cstrike/addons/metamod/plugins.ini

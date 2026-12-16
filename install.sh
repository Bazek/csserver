#!/bin/bash -e

# LinuxGSM
wget -O linuxgsm.sh https://linuxgsm.sh && chmod +x linuxgsm.sh
./linuxgsm.sh csserver
# ReHLDS requires the pre-anniversary HLDS files.
mkdir -p lgsm/config-lgsm/csserver
echo 'branch="steam_legacy"' >> lgsm/config-lgsm/csserver/common.cfg
yes | ./csserver install

# ReHLDS 3.15.0.896
wget https://github.com/rehlds/ReHLDS/releases/download/3.15.0.896/rehlds-bin-3.15.0.896.zip
echo "997baeb7ef3842dab3e034d82dc651ebfe560c23b158adce660a6b97976b4e2b  rehlds-bin-3.15.0.896.zip" | sha256sum -c -
unzip -o -j rehlds-bin-3.15.0.896.zip bin/linux32/engine_i486.so bin/linux32/hlds_linux bin/linux32/filesystem_stdio.so -d serverfiles
chmod +x serverfiles/hlds_linux
rm rehlds-bin-3.15.0.896.zip

# Metamod 1.21.1-am
mkdir -p serverfiles/cstrike/addons/metamod/dlls
wget https://www.amxmodx.org/release/metamod-1.21.1-am.zip
unzip metamod-1.21.1-am.zip addons/metamod/dlls/metamod.so -d serverfiles/cstrike
rm metamod-1.21.1-am.zip
sed -iE 's~gamedll_linux .*~gamedll_linux "addons/metamod/dlls/metamod.so"~' serverfiles/cstrike/liblist.gam

# Reunion must load before AMX Mod X and other Metamod plugins.
mkdir -p serverfiles/cstrike/addons/reunion
wget https://github.com/rehlds/ReUnion/releases/download/0.2.0.25/reunion-0.2.0.25.zip
echo "0f238276719274216bd169c578eac2db4e041946b8b9f0e407e41ef9d85efdf5  reunion-0.2.0.25.zip" | sha256sum -c -
unzip -j reunion-0.2.0.25.zip bin/Linux/reunion_mm_i386.so -d serverfiles/cstrike/addons/reunion
rm reunion-0.2.0.25.zip
echo "linux addons/reunion/reunion_mm_i386.so" > serverfiles/cstrike/addons/metamod/plugins.ini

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

#!/bin/bash -e

# Reunion disables hashing for salts starting with 0 and truncates beyond 63 characters.
if [[ ! "${REUNION_SALT:-}" =~ ^[A-Za-z1-9_-][A-Za-z0-9_-]{15,62}$ ]]; then
    echo "REUNION_SALT must be 16-63 ASCII letters, digits, '_' or '-', and must not start with '0'." >&2
    exit 1
fi
chmod 600 serverfiles/reunion.cfg
sed -i "s/__REUNION_SALT__/$REUNION_SALT/g" serverfiles/reunion.cfg

# Public IP
MY_PUBLIC_IP=$(dig +short myip.opendns.com @resolver1.opendns.com)
sed s/__MY_PUBLIC_IP__/$MY_PUBLIC_IP/g -i serverfiles/cstrike/motd.txt serverfiles/cstrike/csserver.cfg

# Maps
bash ./generate-maplists.sh serverfiles/cstrike
{
    echo "// maplist: all"
    sed '/^;/d' serverfiles/cstrike/addons/amxmodx/configs/maplists/all.ini
} > serverfiles/cstrike/mapcycle.txt
# Stock mapchooser and mapsmenu fall back to mapcyclefile when maps.ini is absent.
rm -f serverfiles/cstrike/addons/amxmodx/configs/maps.ini

# Plugins
cd serverfiles/cstrike/addons/amxmodx/scripting
for plugin in AntiSpawnKill afk_manager_1-8-3 automatic_knife_duel gungame killer_view maplists psd rememberthescore round_startmoney spec_hud_info ; do
    ./amxxpc $plugin.sma -o../plugins/$plugin.amxx
    echo $plugin.amxx >> ../configs/plugins.ini
done
cd -

# CSDM 2.1.2
wget https://www.bailopan.net/csdm/files/csdm-2.1.2.zip
unzip csdm-2.1.2.zip -d serverfiles/cstrike
# GunGame only uses the spawn presets; keep CSDM plugins disabled.
mv serverfiles/cstrike/addons/amxmodx/configs/plugins-csdm.ini serverfiles/cstrike/addons/amxmodx/configs/disabled-csdm.ini
rm csdm-2.1.2.zip

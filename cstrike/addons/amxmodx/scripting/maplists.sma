#include <amxmodx>
#include <amxmisc>

#define PROFILE_LENGTH 63
#define MAP_LENGTH 31

new const ACTIVE_FILE[] = "mapcycle.txt";
new const HEADER[] = "// maplist: ";

new g_configs[PLATFORM_MAX_PATH];
new g_profiles[PLATFORM_MAX_PATH];
new g_pending[PLATFORM_MAX_PATH];
new g_temporary[PLATFORM_MAX_PATH];
new g_error[256];

public plugin_precache()
{
    get_configsdir(g_configs, charsmax(g_configs));
    formatex(g_profiles, charsmax(g_profiles), "%s/maplists", g_configs);
    formatex(g_pending, charsmax(g_pending), "%s/maplist.pending", g_configs);
    formatex(g_temporary, charsmax(g_temporary), "%s/maplist.tmp", g_configs);

    if (!check_conflicts())
    {
        set_fail_state(g_error);
        return;
    }
    set_cvar_string("mapcyclefile", ACTIVE_FILE);

    if (!file_exists(g_pending))
        return;

    new profile[PROFILE_LENGTH + 1];
    new Array:maps = ArrayCreate(MAP_LENGTH + 1);
    new bool:valid = read_snapshot_name(g_pending, profile, charsmax(profile))
        && load_maps(g_pending, maps);
    ArrayDestroy(maps);

    if (!valid)
    {
        log_amx("Pending maplist was not activated: %s", g_error);
        return;
    }
    if (!rename_file(g_pending, ACTIVE_FILE, 1))
    {
        log_amx("Cannot activate %s: renaming %s to %s failed; previous cycle retained.",
            profile, g_pending, ACTIVE_FILE);
        return;
    }

    // NextMap reads this position during plugin_init, after all plugin_precache calls.
    set_localinfo("lastmapcycle", "");
    log_amx("Activated maplist: %s", profile);
}

public plugin_init()
{
    register_plugin("Map Lists", "1.0", "csserver");
    register_dictionary("common.txt");
    register_concmd("amx_maplist", "cmd_maplist", ADMIN_MAP,
        "[profile] - list profiles or select one for the next map");
}

public cmd_maplist(id, level, cid)
{
    if (!cmd_access(id, level, cid, 1))
        return PLUGIN_HANDLED;

    if (read_argc() == 1)
    {
        show_profiles(id);
        return PLUGIN_HANDLED;
    }
    if (read_argc() != 2)
    {
        report_error(id, "Usage: amx_maplist [profile]");
        return PLUGIN_HANDLED;
    }

    new profile[PROFILE_LENGTH + 2];
    read_argv(1, profile, charsmax(profile));
    if (strlen(profile) > PROFILE_LENGTH || !valid_name(profile))
    {
        report_error(id, "Invalid profile name: use 1-63 letters, digits, '_' or '-'; no paths.");
        return PLUGIN_HANDLED;
    }
    if (!check_conflicts())
    {
        report_error(id, g_error);
        return PLUGIN_HANDLED;
    }

    new path[PLATFORM_MAX_PATH];
    formatex(path, charsmax(path), "%s/%s.ini", g_profiles, profile);
    new Array:maps = ArrayCreate(MAP_LENGTH + 1);
    new bool:success = load_maps(path, maps) && save_pending(profile, maps);
    new count = ArraySize(maps);
    ArrayDestroy(maps);

    if (!success)
    {
        report_error(id, g_error);
        return PLUGIN_HANDLED;
    }

    new name[MAX_NAME_LENGTH];
    if (id)
        get_user_name(id, name, charsmax(name));
    else
        copy(name, charsmax(name), "server/RCON");
    log_amx("%s queued maplist %s (%d maps).", name, profile, count);
    console_print(id, "[Map Lists] Queued %s (%d maps) for the next map start; current vote and nextmap unchanged.",
        profile, count);
    return PLUGIN_HANDLED;
}

bool:valid_name(const name[])
{
    if (!name[0])
        return false;
    for (new i = 0; name[i]; i++)
    {
        if (!(name[i] >= 'a' && name[i] <= 'z')
            && !(name[i] >= 'A' && name[i] <= 'Z')
            && !(name[i] >= '0' && name[i] <= '9')
            && name[i] != '_' && name[i] != '-')
            return false;
    }
    return true;
}

bool:check_conflicts()
{
    new path[PLATFORM_MAX_PATH];
    formatex(path, charsmax(path), "%s/maps.ini", g_configs);
    if (file_exists(path))
    {
        formatex(g_error, charsmax(g_error), "Back up and remove %s: it overrides mapcyclefile.", path);
        return false;
    }

    new const gg_files[][] = { "gungame_mapcycle.cfg", "gungame_mapcycle.txt" };
    for (new i = 0; i < sizeof gg_files; i++)
    {
        formatex(path, charsmax(path), "%s/%s", g_configs, gg_files[i]);
        if (file_exists(path) || file_exists(gg_files[i]))
        {
            formatex(g_error, charsmax(g_error), "%s conflicts with shared maplists; back it up and remove it first.",
                gg_files[i]);
            return false;
        }
    }
    return true;
}

bool:load_maps(const path[], Array:maps)
{
    new file = fopen(path, "rt");
    if (!file)
    {
        formatex(g_error, charsmax(g_error), "Cannot open maplist: %s", path);
        return false;
    }

    new line[256], line_number, bool:valid = true;
    while (fgets(file, line, charsmax(line)))
    {
        line_number++;
        if (strlen(line) == charsmax(line) && line[strlen(line) - 1] != '^n')
        {
            formatex(g_error, charsmax(g_error), "Line %d is too long in %s.", line_number, path);
            valid = false;
            break;
        }
        for (new i = 0; line[i]; i++)
        {
            if (line[i] == ';' || (line[i] == '/' && line[i + 1] == '/'))
            {
                line[i] = 0;
                break;
            }
        }
        trim(line);
        if (!line[0])
            continue;
        if (strlen(line) > MAP_LENGTH || !valid_name(line) || !isalnum(line[0]) || !is_map_valid(line))
        {
            formatex(g_error, charsmax(g_error), "Invalid or missing map on line %d in %s.", line_number, path);
            valid = false;
            break;
        }
        ArrayPushString(maps, line);
    }
    if (valid && !feof(file))
    {
        formatex(g_error, charsmax(g_error), "Cannot finish reading maplist: %s", path);
        valid = false;
    }
    fclose(file);
    if (valid && !ArraySize(maps))
    {
        formatex(g_error, charsmax(g_error), "Maplist is empty: %s", path);
        valid = false;
    }
    return valid;
}

bool:read_snapshot_name(const path[], profile[], length)
{
    new file = fopen(path, "rt");
    if (!file)
    {
        formatex(g_error, charsmax(g_error), "Cannot read snapshot: %s", path);
        return false;
    }
    new line[128];
    fgets(file, line, charsmax(line));
    fclose(file);
    trim(line);
    new prefix_length = strlen(HEADER);
    if (!equal(line, HEADER, prefix_length)
        || strlen(line[prefix_length]) > length || !valid_name(line[prefix_length]))
    {
        formatex(g_error, charsmax(g_error), "Missing or invalid profile header in %s.", path);
        return false;
    }
    copy(profile, length, line[prefix_length]);
    return true;
}

bool:save_pending(const profile[], Array:maps)
{
    new file = fopen(g_temporary, "wt");
    if (!file)
    {
        formatex(g_error, charsmax(g_error), "Cannot create pending snapshot: %s", g_temporary);
        return false;
    }

    new expected = strlen(HEADER) + strlen(profile) + 1;
    new bool:written = fprintf(file, "%s%s^n", HEADER, profile) == expected;
    new map[MAP_LENGTH + 1];
    for (new i = 0; written && i < ArraySize(maps); i++)
    {
        ArrayGetString(maps, i, map, charsmax(map));
        new length = strlen(map) + 1;
        written = fprintf(file, "%s^n", map) == length;
        expected += length;
    }
    new flush_result = fflush(file);
    fclose(file);

    if (!written || flush_result != 0 || file_size(g_temporary) != expected
        || !rename_file(g_temporary, g_pending, 1))
    {
        formatex(g_error, charsmax(g_error), "Cannot save pending maplist; previous selection retained.");
        if (!delete_file(g_temporary))
            log_amx("Cannot remove temporary snapshot: %s", g_temporary);
        return false;
    }
    return true;
}

show_profiles(id)
{
    new profile[PROFILE_LENGTH + 1];
    if (read_snapshot_name(ACTIVE_FILE, profile, charsmax(profile)))
        console_print(id, "[Map Lists] Active: %s", profile);
    else
        report_error(id, g_error);

    if (file_exists(g_pending))
    {
        if (read_snapshot_name(g_pending, profile, charsmax(profile)))
            console_print(id, "[Map Lists] Pending for next map start: %s", profile);
        else
            report_error(id, g_error);
    }
    else
        console_print(id, "[Map Lists] No pending change.");

    new filename[PLATFORM_MAX_PATH];
    new directory = open_dir(g_profiles, filename, charsmax(filename));
    if (!directory)
    {
        formatex(g_error, charsmax(g_error), "Cannot list profiles in %s.", g_profiles);
        report_error(id, g_error);
        return;
    }
    console_print(id, "[Map Lists] Available profiles:");
    new count;
    do
    {
        new length = strlen(filename);
        if (length <= 4 || length > PROFILE_LENGTH + 4 || !equal(filename[length - 4], ".ini"))
            continue;
        new path[PLATFORM_MAX_PATH];
        formatex(path, charsmax(path), "%s/%s", g_profiles, filename);
        filename[length - 4] = 0;
        if (valid_name(filename) && file_exists(path) && !dir_exists(path))
        {
            console_print(id, "  %s", filename);
            count++;
        }
    }
    while (next_file(directory, filename, charsmax(filename)));
    close_dir(directory);
    if (!count)
        report_error(id, "No profile .ini files found.");
}

report_error(id, const message[])
{
    console_print(id, "[Map Lists] ERROR: %s", message);
    log_amx("%s", message);
}

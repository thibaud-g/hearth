#include "character.h"

#include <QDateTime>
#include <QJsonArray>

namespace Character {

int experienceForLevel(int level) {
    static const int table[] = {
        400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600,                  // 1-10
        8800, 10100, 11400, 12900, 14400, 16000, 17700, 19400, 21300, 23200,       // 11-20
        25200, 27300, 29400, 31700, 34000, 36400, 38900, 41400, 44300, 47400,      // 21-30
        50800, 54100, 57700, 61000, 64300, 67900, 71600, 75300, 79100, 83000,      // 31-40
        87100, 91300, 95500, 99700, 104000, 108400, 112800, 117400, 121900, 126600, // 41-50
        131300, 136100, 141000, 145900, 150900, 156000, 161100, 166300, 171600,    // 51-59
    };
    constexpr int size = sizeof(table) / sizeof(table[0]);
    return level >= 1 && level <= size ? table[level - 1] : 0;
}

QString classColor(const QString &className) {
    static const QHash<QString, QString> colors{
        {"Warrior", "#c69b6d"}, {"Paladin", "#f48cba"}, {"Hunter", "#aad372"},
        {"Rogue", "#fff468"},   {"Priest", "#ffffff"},  {"Shaman", "#0070dd"},
        {"Mage", "#3fc7eb"},    {"Warlock", "#8788ee"}, {"Druid", "#ff7c0a"},
    };
    return colors.value(className, "#ffffff");
}

QString qualityColor(const QString &type) {
    static const QHash<QString, QString> colors{
        {"POOR", "#9d9d9d"},     {"COMMON", "#ffffff"}, {"UNCOMMON", "#1eff00"},
        {"RARE", "#0070dd"},     {"EPIC", "#a335ee"},   {"LEGENDARY", "#ff8000"},
        {"ARTIFACT", "#e6cc80"}, {"HEIRLOOM", "#00ccff"},
    };
    return colors.value(type, "#ffffff");
}

static QString asset(const QJsonObject &media, const QString &key) {
    for (const auto &value : media.value("assets").toArray())
        if (value.toObject().value("key").toString() == key)
            return value.toObject().value("value").toString();
    return {};
}

QList<int> itemIds(const QJsonObject &equipment) {
    QList<int> ids;
    for (const auto &value : equipment.value("equipped_items").toArray()) {
        const int id = value.toObject().value("item").toObject().value("id").toInt();
        if (id > 0 && !ids.contains(id))
            ids.append(id);
    }
    return ids;
}

static QString rgb(const QJsonObject &color, const QString &fallback) {
    if (color.isEmpty())
        return fallback;
    return QString("#%1%2%3").arg(color.value("r").toInt(), 2, 16, QLatin1Char('0'))
        .arg(color.value("g").toInt(), 2, 16, QLatin1Char('0'))
        .arg(color.value("b").toInt(), 2, 16, QLatin1Char('0'));
}

static QVariantMap line(const QString &left, const QString &color = "#ffffff", const QString &right = {}) {
    return {{"left", left}, {"right", right}, {"color", color}};
}

// The lines of an in-game item tooltip, in the game's order and colors, from
// the fields Blizzard includes with each equipped item. The name and sell
// price are drawn separately.
QVariantList tooltipLines(const QJsonObject &item, int characterLevel) {
    static const QString white = "#ffffff", green = "#1eff00", red = "#ff2020", gold = "#ffd100";
    QVariantList lines;
    if (const QString binding = item.value("binding").toObject().value("name").toString(); !binding.isEmpty())
        lines.append(line(binding));
    const QString inventory = item.value("inventory_type").toObject().value("name").toString();
    const bool hideSubclass = item.value("is_subclass_hidden").toBool();
    const QString subclass = hideSubclass ? QString() : item.value("item_subclass").toObject().value("name").toString();
    if (!inventory.isEmpty() || !subclass.isEmpty())
        lines.append(line(inventory, white, subclass));

    const QJsonObject weapon = item.value("weapon").toObject();
    if (!weapon.isEmpty()) {
        lines.append(line(weapon.value("damage").toObject().value("display_string").toString(), white,
                          weapon.value("attack_speed").toObject().value("display_string").toString()));
        if (const QString dps = weapon.value("dps").toObject().value("display_string").toString(); !dps.isEmpty())
            lines.append(line(dps));
    }
    if (const QString armor = item.value("armor").toObject().value("display").toObject().value("display_string").toString();
        !armor.isEmpty())
        lines.append(line(armor));

    // Base stats first, then enchants, then the green equip bonuses, as in game.
    QVariantList bonuses;
    for (const auto &value : item.value("stats").toArray()) {
        const QJsonObject stat = value.toObject();
        const QJsonObject display = stat.value("display").toObject();
        const QVariantMap entry = line(display.value("display_string").toString(),
                                       rgb(display.value("color").toObject(), white));
        if (stat.value("is_equip_bonus").toBool())
            bonuses.append(entry);
        else
            lines.append(entry);
    }
    for (const auto &value : item.value("enchantments").toArray())
        lines.append(line(value.toObject().value("display_string").toString(), green));

    if (const QString durability = item.value("durability").toObject().value("display_string").toString(); !durability.isEmpty())
        lines.append(line(durability));
    const QJsonObject requirements = item.value("requirements").toObject();
    if (const QString classes = requirements.value("playable_classes").toObject().value("display_string").toString();
        !classes.isEmpty())
        lines.append(line(classes));
    if (const QJsonObject level = requirements.value("level").toObject(); !level.isEmpty())
        lines.append(line(level.value("display_string").toString(),
                          level.value("value").toInt() > characterLevel ? red : white));

    lines.append(bonuses);
    for (const auto &value : item.value("spells").toArray())
        lines.append(line(value.toObject().value("description").toString(), green));
    if (const QString description = item.value("description").toString(); !description.isEmpty())
        lines.append(line("\"" + description + "\"", gold));
    return lines;
}

static QVariantList summarizeEquipment(const QJsonObject &equipment, const QHash<int, QString> &icons, int level) {
    QVariantList items;
    for (const auto &value : equipment.value("equipped_items").toArray()) {
        const QJsonObject item = value.toObject();
        const QString quality = item.value("quality").toObject().value("type").toString();
        QString subclass = item.value("item_subclass").toObject().value("name").toString();
        // Rings, necks and trinkets are all "Miscellaneous", which says nothing.
        if (subclass == "Miscellaneous")
            subclass.clear();
        QVariantMap entry{
            {"slot", item.value("slot").toObject().value("name").toString()},
            {"slotType", item.value("slot").toObject().value("type").toString()},
            {"sellPrice", item.value("sell_price").toObject().value("value").toInt()},
            {"tooltip", tooltipLines(item, level)},
            {"name", item.value("name").toString()},
            {"quality", item.value("quality").toObject().value("name").toString()},
            {"color", qualityColor(quality)},
            {"kind", subclass},
            {"armor", item.value("armor").toObject().value("value").toInt()},
            {"durability", item.value("durability").toObject().value("display_string").toString()},
            {"icon", icons.value(item.value("item").toObject().value("id").toInt())},
        };
        items.append(entry);
    }
    return items;
}

static QVariantList summarizeProfessions(const QJsonObject &professions) {
    QVariantList list;
    for (const QString group : {"primaries", "secondaries"}) {
        for (const auto &value : professions.value(group).toArray()) {
            const QJsonObject profession = value.toObject();
            // Classic professions have one tier; take the highest one if there are several.
            int skill = profession.value("skill_points").toInt(), max = profession.value("max_skill_points").toInt();
            for (const auto &tier : profession.value("tiers").toArray()) {
                const QJsonObject t = tier.toObject();
                if (t.value("max_skill_points").toInt() >= max) {
                    skill = t.value("skill_points").toInt();
                    max = t.value("max_skill_points").toInt();
                }
            }
            list.append(QVariantMap{
                {"name", profession.value("profession").toObject().value("name").toString()},
                {"skill", skill},
                {"max", max},
                {"primary", group == "primaries"},
            });
        }
    }
    return list;
}

QVariantMap summarize(const QJsonObject &profile, const QJsonObject &equipment,
                      const QJsonObject &professions, const QJsonObject &media,
                      const QHash<int, QString> &itemIcons) {
    const int level = profile.value("level").toInt();
    const QJsonObject character = media.value("character").toObject();
    const qint64 lastLogin = qint64(profile.value("last_login_timestamp").toDouble());
    return {
        {"name", profile.value("name").toString()},
        {"surname", character.value("surname").toString(profile.value("surname").toString())},
        {"level", level},
        {"experience", profile.value("experience").toInt()},
        {"experienceToLevel", experienceForLevel(level)},
        {"race", profile.value("race").toObject().value("name").toString()},
        {"className", profile.value("character_class").toObject().value("name").toString()},
        {"classColor", classColor(profile.value("character_class").toObject().value("name").toString())},
        {"faction", profile.value("faction").toObject().value("name").toString()},
        {"ruleset", profile.value("ruleset").toObject().value("name").toString()},
        {"avatar", asset(media, "avatar")},
        {"portrait", asset(media, "main-raw")},
        {"lastLogin", lastLogin > 0 ? QDateTime::fromMSecsSinceEpoch(lastLogin) : QDateTime()},
        {"equipment", summarizeEquipment(equipment, itemIcons, level)},
        {"professions", summarizeProfessions(professions)},
    };
}

}

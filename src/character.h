#pragma once

#include <QHash>
#include <QJsonObject>
#include <QVariantList>
#include <QVariantMap>

// Turns Blizzard's profile JSON into the flat values the window shows. Kept
// free of networking so tests can feed it saved responses.
namespace Character {

// XP needed to go from `level` to the next one, as in Classic, which WoW:
// Forever follows (checked against Polestar's per-level records up to 30).
// Zero at the level cap or for unknown levels.
int experienceForLevel(int level);

// The in-game color for a class name such as "Shaman".
QString classColor(const QString &className);

// The in-game color for an item quality type such as "RARE".
QString qualityColor(const QString &qualityType);

// Everything the window binds to: name, surname, level, experience,
// experienceToLevel, race, className, classColor, faction, ruleset, avatar, portrait,
// lastLogin (QDateTime), equipment (list), professions (list).
QVariantMap summarize(const QJsonObject &profile, const QJsonObject &equipment,
                      const QJsonObject &professions, const QJsonObject &media,
                      const QHash<int, QString> &itemIcons);

// An in-game style tooltip for one equipped item: a list of
// {left, right, color} lines. Level requirements above `characterLevel` are red.
QVariantList tooltipLines(const QJsonObject &item, int characterLevel);

// Item ids whose icons are not yet known, for the backend to fetch.
QList<int> itemIds(const QJsonObject &equipment);

}

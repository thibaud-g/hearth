#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QTemporaryDir>
#include <QtTest>

#include "backend.h"
#include "character.h"
#include "config.h"
#include "theme.h"
#include "translator.h"

static const char *profileJson = R"({
  "name": "Thrall", "level": 31, "experience": 11195, "last_login_timestamp": 1796678350000,
  "race": {"name": "Orc"}, "character_class": {"name": "Shaman"}, "faction": {"name": "Horde"},
  "surname": "Doomhammer", "ruleset": {"name": "PvP", "id": 1}
})";
static const char *equipmentJson = R"({"equipped_items": [
  {"item": {"id": 7}, "slot": {"name": "Head"}, "name": "Test Hood", "quality": {"type": "RARE", "name": "Rare"},
   "item_subclass": {"name": "Leather"}, "armor": {"value": 40}},
  {"item": {"id": 9}, "slot": {"name": "Neck"}, "name": "Test Charm", "quality": {"type": "UNCOMMON", "name": "Uncommon"},
   "item_subclass": {"name": "Miscellaneous"}}
]})";
static const char *professionsJson = R"({
  "primaries": [{"profession": {"name": "Skinning"}, "tiers": [{"skill_points": 150, "max_skill_points": 150}]}],
  "secondaries": [{"profession": {"name": "Cooking"}, "tiers": [{"skill_points": 1, "max_skill_points": 75}]}]
})";
static const char *mediaJson = R"({"character": {"surname": "Doomhammer"},
  "assets": [{"key": "avatar", "value": "https://example.test/a.jpg"}, {"key": "main-raw", "value": "https://example.test/m.png"}]})";

static QJsonObject json(const char *text) { return QJsonDocument::fromJson(text).object(); }

class HearthTests : public QObject {
    Q_OBJECT

private slots:
    void experienceTableMatchesClassic()
    {
        QCOMPARE(Character::experienceForLevel(1), 400);
        QCOMPARE(Character::experienceForLevel(30), 47400);
        QCOMPARE(Character::experienceForLevel(59), 171600);
        QCOMPARE(Character::experienceForLevel(60), 0);
        QCOMPARE(Character::experienceForLevel(0), 0);
    }

    void summarizesCharacter()
    {
        const QVariantMap c = Character::summarize(json(profileJson), json(equipmentJson), json(professionsJson),
                                                   json(mediaJson), {{7, "https://example.test/7.jpg"}});
        QCOMPARE(c.value("name").toString(), QString("Thrall"));
        QCOMPARE(c.value("surname").toString(), QString("Doomhammer"));
        QCOMPARE(c.value("level").toInt(), 31);
        QCOMPARE(c.value("experienceToLevel").toInt(), 50800);
        QCOMPARE(c.value("classColor").toString(), QString("#0070dd"));
        QCOMPARE(c.value("avatar").toString(), QString("https://example.test/a.jpg"));
        QVERIFY(c.value("lastLogin").toDateTime().isValid());

        const QVariantList gear = c.value("equipment").toList();
        QCOMPARE(gear.size(), 2);
        QCOMPARE(gear[0].toMap().value("color").toString(), QString("#0070dd"));
        QCOMPARE(gear[0].toMap().value("icon").toString(), QString("https://example.test/7.jpg"));
        QCOMPARE(gear[0].toMap().value("armor").toInt(), 40);
        QCOMPARE(gear[1].toMap().value("kind").toString(), QString());
        QCOMPARE(gear[1].toMap().value("icon").toString(), QString());

        const QVariantList professions = c.value("professions").toList();
        QCOMPARE(professions.size(), 2);
        QCOMPARE(professions[0].toMap().value("skill").toInt(), 150);
        QCOMPARE(professions[1].toMap().value("max").toInt(), 75);
        QCOMPARE(professions[1].toMap().value("primary").toBool(), false);
    }

    void buildsItemTooltips()
    {
        const QJsonObject item = QJsonDocument::fromJson(R"json({
          "binding": {"name": "Binds when picked up"}, "inventory_type": {"name": "Two-Hand"},
          "item_subclass": {"name": "Mace"},
          "weapon": {"damage": {"display_string": "73 - 110 Damage"}, "attack_speed": {"display_string": "Speed 3.30"},
                     "dps": {"display_string": "(27.7 damage per second)"}},
          "stats": [{"is_equip_bonus": true, "display": {"display_string": "+32 Attack Power", "color": {"r": 0, "g": 255, "b": 0}}},
                    {"display": {"display_string": "+5 Strength", "color": {"r": 255, "g": 255, "b": 255}}}],
          "enchantments": [{"display_string": "Windfury 1"}],
          "requirements": {"level": {"value": 40, "display_string": "Requires Level 40"}},
          "description": "Heavy."
        })json").object();
        const QVariantList lines = Character::tooltipLines(item, 31);
        auto at = [&](int i) { return lines.at(i).toMap(); };
        QCOMPARE(at(0).value("left").toString(), QString("Binds when picked up"));
        QCOMPARE(at(1).value("right").toString(), QString("Mace"));
        QCOMPARE(at(2).value("right").toString(), QString("Speed 3.30"));
        // Base stats come before enchants, equip bonuses after the requirements.
        QCOMPARE(at(4).value("left").toString(), QString("+5 Strength"));
        QCOMPARE(at(5).value("color").toString(), QString("#1eff00"));
        QCOMPARE(at(6).value("color").toString(), QString("#ff2020"));
        QCOMPARE(at(7).value("left").toString(), QString("+32 Attack Power"));
        QCOMPARE(at(7).value("color").toString(), QString("#00ff00"));
        QCOMPARE(lines.last().toMap().value("left").toString(), QString("\"Heavy.\""));
    }

    void listsItemIdsOnce()
    {
        QCOMPARE(Character::itemIds(json(equipmentJson)), (QList<int>{7, 9}));
    }

    void readsConfig()
    {
        QTemporaryDir dir;
        write(dir.path() + "/credentials.env", "# keys\nBNET_CLIENT_ID=abc\nBNET_CLIENT_SECRET=\"def\"\n");
        write(dir.path() + "/hearth.conf", "NAME=Orc\nSURNAME= Chamane\nREGION=US\nRULESET=PvP\n");
        const Config config = Config::load(dir.path());
        QCOMPARE(config.clientId, QString("abc"));
        QCOMPARE(config.clientSecret, QString("def"));
        QCOMPARE(config.characterSlug(), QString("orc-chamane"));
        QCOMPARE(config.region, QString("us"));
        QCOMPARE(config.ruleset, QString("PvP"));
        QVERIFY(config.isComplete());
    }

    void reportsMissingConfig()
    {
        QTemporaryDir dir;
        QVERIFY(Config::load(dir.path()).problem().contains("API keys"));
        write(dir.path() + "/credentials.env", "BNET_CLIENT_ID=a\nBNET_CLIENT_SECRET=b\n");
        QVERIFY(!Config::load(dir.path()).isComplete());
    }

    void savesConfigPrivately()
    {
        QTemporaryDir dir;
        Config config;
        config.clientId = "id";
        config.clientSecret = "secret";
        config.name = "Gin";
        config.surname = "Mccoy";
        config.region = "eu";
        config.ruleset = "Roleplay PvP";
        QVERIFY(config.save(dir.path() + "/hearth"));

        const Config loaded = Config::load(dir.path() + "/hearth");
        QCOMPARE(loaded.clientSecret, QString("secret"));
        QCOMPARE(loaded.ruleset, QString("Roleplay PvP"));
        QCOMPARE(loaded.characterSlug(), QString("gin-mccoy"));
        const auto permissions = QFile::permissions(dir.path() + "/hearth/credentials.env");
        QVERIFY(permissions & QFile::ReadOwner);
        QVERIFY(!(permissions & (QFile::ReadGroup | QFile::ReadOther)));
    }

    void slugKeepsAccents()
    {
        Config config;
        config.name = "Dür";
        config.surname = "Nibali";
        QCOMPARE(config.characterSlug(), QString("dür-nibali"));
    }

    void checksRuleset()
    {
        QVERIFY(Backend::rulesetMismatch(json(profileJson), "PvP").isEmpty());
        QVERIFY(Backend::rulesetMismatch(json(profileJson), "pvp").isEmpty());
        QVERIFY(Backend::rulesetMismatch(json(profileJson), "").isEmpty());
        QVERIFY(Backend::rulesetMismatch(json(profileJson), "Normal").contains("plays on PvP, not Normal"));
    }

    void firstStartIsUnconfigured()
    {
        QTemporaryDir config, cache;
        Backend backend(config.path(), cache.path());
        QVERIFY(!backend.configured());
        QVERIFY(!backend.loadCache());
    }

    void setupRejectsMissingFields()
    {
        QTemporaryDir config, cache;
        Backend backend(config.path(), cache.path());
        backend.applySettings("Orc", "", "eu", "PvP", "id", "secret");
        QVERIFY(backend.setupError().contains("surname"));
        backend.applySettings("Orc", "Chamane", "eu", "PvP", "", "");
        QVERIFY(backend.setupError().contains("client ID"));
        QVERIFY(!backend.checking());
    }

    void backendShowsConfigProblem()
    {
        QTemporaryDir config, cache;
        Backend backend(config.path(), cache.path());
        backend.refresh();
        QVERIFY(backend.error().contains("API keys"));
        QVERIFY(!backend.loading());
    }

    void backendLoadsCache()
    {
        QTemporaryDir config, cache;
        write(config.path() + "/credentials.env", "BNET_CLIENT_ID=a\nBNET_CLIENT_SECRET=b\n");
        write(config.path() + "/hearth.conf", "NAME=Thrall\nSURNAME=Doomhammer\n");
        const QJsonObject root{{"profile", json(profileJson)}, {"equipment", json(equipmentJson)},
                               {"professions", json(professionsJson)}, {"media", json(mediaJson)},
                               {"icons", QJsonObject{{"7", "https://example.test/7.jpg"}}},
                               {"updated", "2026-12-07T20:00:00"}};
        write(cache.path() + "/thrall-doomhammer.json", QJsonDocument(root).toJson());

        Backend backend(config.path(), cache.path());
        QVERIFY(backend.loadCache());
        QCOMPARE(backend.character().value("name").toString(), QString("Thrall"));
        QCOMPARE(backend.character().value("ruleset").toString(), QString("PvP"));
        QVERIFY(backend.updated().isValid());
    }

    void themeFallsBack()
    {
        QTemporaryDir dir;
        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QString("#FFD60A"));
        QCOMPARE(theme.accentForeground(), QString("black"));
    }

    void themeReadsAccent()
    {
        QTemporaryDir dir;
        QDir(dir.path()).mkpath("theme");
        write(dir.path() + "/theme/colors.toml", "accent = \"#112233\"\n");
        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QString("#112233"));
        QCOMPARE(theme.accentForeground(), QString("white"));
    }

    void translatorFallsBackToEnglish()
    {
        QTemporaryDir dir;
        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("en"));
        QVERIFY(translator.translate("Main", "Refresh").isNull());
    }

    void translatorPicksPluralForms()
    {
        QTemporaryDir dir;
        write(dir.path() + "/en.json", R"({"%n days ago": {"one": "%n day ago", "other": "%n days ago"}})");
        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.translate("Main", "%n days ago", nullptr, 1), QString("%n day ago"));
        QCOMPARE(translator.translate("Main", "%n days ago", nullptr, 3), QString("%n days ago"));
    }

private:
    static void write(const QString &path, const QByteArray &contents)
    {
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(contents);
    }
};

QTEST_MAIN(HearthTests)
#include "hearth_tests.moc"

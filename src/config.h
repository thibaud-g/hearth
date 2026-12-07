#pragma once

#include <QHash>
#include <QString>
#include <QStringList>

// Settings live in plain KEY=VALUE files under ~/.config/hearth, so the API
// secret can stay in its own file that only the user can read.
//   credentials.env  BNET_CLIENT_ID, BNET_CLIENT_SECRET
//   hearth.conf      NAME, SURNAME, REGION (eu, us, kr, tw), RULESET
struct Config {
    QString clientId;
    QString clientSecret;
    QString name;
    QString surname;
    QString region = "eu";
    QString ruleset;

    // True once the setup has been completed: a character and API keys.
    bool isComplete() const { return problem().isEmpty(); }
    // Empty when the config is usable, otherwise what the user has to fix.
    QString problem() const;
    // The API's character slug, "orc-chamane" for Orc Chamane.
    QString characterSlug() const;

    // Writes both files atomically; the credentials file is private (0600).
    bool save(const QString &directory, QString *error = nullptr) const;

    static QHash<QString, QString> readKeyValues(const QString &path);
    static Config load(const QString &directory);
    static QString defaultDirectory();
    static const QStringList &regions();
    // WoW: Forever's rulesets as Battle.net names them.
    static const QStringList &rulesets();
};

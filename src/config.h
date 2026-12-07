#pragma once

#include <QHash>
#include <QString>

// Settings live in plain KEY=VALUE files under ~/.config/wow-companion, so the
// API secret can stay in its own file that only the user can read.
//   credentials.env  BNET_CLIENT_ID, BNET_CLIENT_SECRET
//   hearth.conf      CHARACTER (name-surname slug), REGION (eu, us, kr, tw)
struct Config {
    QString clientId;
    QString clientSecret;
    QString character;
    QString region = "eu";

    // Empty when the config is usable, otherwise what the user has to fix.
    QString problem() const;

    static QHash<QString, QString> readKeyValues(const QString &path);
    static Config load(const QString &directory);
    static QString defaultDirectory();
    // Turns "Orc Chamane" or "Orc-Chamane" into the API's "orc-chamane".
    static QString slug(const QString &character);
};

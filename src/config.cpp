#include "config.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QRegularExpression>

QHash<QString, QString> Config::readKeyValues(const QString &path) {
    QHash<QString, QString> values;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return values;
    for (const QString &raw : QString::fromUtf8(file.readAll()).split('\n')) {
        const QString line = raw.trimmed();
        if (line.isEmpty() || line.startsWith('#'))
            continue;
        const int equals = line.indexOf('=');
        if (equals <= 0)
            continue;
        QString value = line.mid(equals + 1).trimmed();
        // Shell-style quotes are common in .env files; they are not part of the value.
        if (value.size() >= 2 && (value.front() == '"' || value.front() == '\'') && value.back() == value.front())
            value = value.mid(1, value.size() - 2);
        values.insert(line.left(equals).trimmed(), value);
    }
    return values;
}

QString Config::slug(const QString &character) {
    QString s = character.trimmed().toLower();
    s.replace(QRegularExpression("[\\s_]+"), "-");
    return s;
}

QString Config::defaultDirectory() {
    return QDir::homePath() + "/.config/wow-companion";
}

Config Config::load(const QString &directory) {
    Config config;
    const auto credentials = readKeyValues(directory + "/credentials.env");
    const auto settings = readKeyValues(directory + "/hearth.conf");
    config.clientId = credentials.value("BNET_CLIENT_ID");
    config.clientSecret = credentials.value("BNET_CLIENT_SECRET");
    config.character = slug(settings.value("CHARACTER"));
    const QString region = settings.value("REGION").trimmed().toLower();
    if (!region.isEmpty())
        config.region = region;
    return config;
}

QString Config::problem() const {
    if (clientId.isEmpty() || clientSecret.isEmpty())
        return QCoreApplication::translate("Config", "Add BNET_CLIENT_ID and BNET_CLIENT_SECRET to %1")
            .arg(defaultDirectory() + "/credentials.env");
    if (character.isEmpty())
        return QCoreApplication::translate("Config", "Add CHARACTER=name-surname to %1")
            .arg(defaultDirectory() + "/hearth.conf");
    static const QStringList regions{"eu", "us", "kr", "tw"};
    if (!regions.contains(region))
        return QCoreApplication::translate("Config", "REGION must be eu, us, kr or tw");
    return {};
}

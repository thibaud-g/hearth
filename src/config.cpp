#include "config.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QRegularExpression>
#include <QSaveFile>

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

QString Config::defaultDirectory() {
    return QDir::homePath() + "/.config/hearth";
}

const QStringList &Config::regions() {
    static const QStringList list{"eu", "us", "kr", "tw"};
    return list;
}

const QStringList &Config::rulesets() {
    static const QStringList list{"Normal", "PvP", "Roleplay", "Roleplay PvP"};
    return list;
}

QString Config::characterSlug() const {
    QString slug = (name.trimmed() + "-" + surname.trimmed()).toLower();
    slug.replace(QRegularExpression("\\s+"), "-");
    return slug;
}

Config Config::load(const QString &directory) {
    Config config;
    const auto credentials = readKeyValues(directory + "/credentials.env");
    const auto settings = readKeyValues(directory + "/hearth.conf");
    config.clientId = credentials.value("BNET_CLIENT_ID");
    config.clientSecret = credentials.value("BNET_CLIENT_SECRET");
    config.name = settings.value("NAME");
    config.surname = settings.value("SURNAME");
    config.ruleset = settings.value("RULESET");
    const QString region = settings.value("REGION").trimmed().toLower();
    if (!region.isEmpty())
        config.region = region;
    return config;
}

static bool writeFile(const QString &path, const QByteArray &contents, QFileDevice::Permissions permissions,
                      QString *error) {
    // Written beside the target and renamed, so a crash never leaves half a file.
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly) || file.write(contents) != contents.size()
        || !file.setPermissions(permissions) || !file.commit()) {
        if (error)
            *error = QCoreApplication::translate("Config", "Could not write %1: %2").arg(path, file.errorString());
        return false;
    }
    return true;
}

bool Config::save(const QString &directory, QString *error) const {
    if (!QDir().mkpath(directory)) {
        if (error)
            *error = QCoreApplication::translate("Config", "Could not create %1").arg(directory);
        return false;
    }
    QFile::setPermissions(directory, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
    const QByteArray credentials = "BNET_CLIENT_ID=" + clientId.toUtf8() + "\nBNET_CLIENT_SECRET=" + clientSecret.toUtf8() + "\n";
    const QByteArray settings = "NAME=" + name.trimmed().toUtf8() + "\nSURNAME=" + surname.trimmed().toUtf8()
                              + "\nREGION=" + region.toUtf8() + "\nRULESET=" + ruleset.toUtf8() + "\n";
    return writeFile(directory + "/credentials.env", credentials, QFile::ReadOwner | QFile::WriteOwner, error)
        && writeFile(directory + "/hearth.conf", settings,
                     QFile::ReadOwner | QFile::WriteOwner | QFile::ReadGroup | QFile::ReadOther, error);
}

QString Config::problem() const {
    if (clientId.isEmpty() || clientSecret.isEmpty())
        return QCoreApplication::translate("Config", "Battle.net API keys are missing.");
    if (name.trimmed().isEmpty() || surname.trimmed().isEmpty())
        return QCoreApplication::translate("Config", "Choose a character.");
    if (!regions().contains(region))
        return QCoreApplication::translate("Config", "Unknown region \"%1\".").arg(region);
    return {};
}

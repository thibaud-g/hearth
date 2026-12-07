#pragma once

#include <QDateTime>
#include <QHash>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QObject>
#include <QTimer>
#include <QVariantMap>
#include <functional>

#include "config.h"

class QNetworkReply;

// Fetches one WoW: Forever character from the Battle.net API and keeps the
// last good answer on disk, so the window has something to show offline.
class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap character READ character NOTIFY characterChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
    Q_PROPERTY(QDateTime updated READ updated NOTIFY characterChanged)

    // The saved settings, for the setup dialog to start from.
    Q_PROPERTY(bool configured READ configured NOTIFY settingsChanged)
    Q_PROPERTY(QString name READ name NOTIFY settingsChanged)
    Q_PROPERTY(QString surname READ surname NOTIFY settingsChanged)
    Q_PROPERTY(QString region READ region NOTIFY settingsChanged)
    Q_PROPERTY(QString ruleset READ ruleset NOTIFY settingsChanged)
    Q_PROPERTY(QString clientId READ clientId NOTIFY settingsChanged)
    Q_PROPERTY(bool hasSecret READ hasSecret NOTIFY settingsChanged)
    Q_PROPERTY(QStringList regions READ regions CONSTANT)
    Q_PROPERTY(QStringList rulesets READ rulesets CONSTANT)

    // Checking new settings against Battle.net before they are saved.
    Q_PROPERTY(bool checking READ checking NOTIFY checkingChanged)
    Q_PROPERTY(QString setupError READ setupError NOTIFY checkingChanged)

public:
    explicit Backend(const QString &configDirectory = {}, const QString &cacheDirectory = {},
                     QObject *parent = nullptr);

    QVariantMap character() const { return m_character; }
    bool loading() const { return m_pending > 0 || m_tokenReply; }
    QString error() const { return m_error; }
    QDateTime updated() const { return m_updated; }

    bool configured() const { return m_config.isComplete(); }
    QString name() const { return m_config.name; }
    QString surname() const { return m_config.surname; }
    QString region() const { return m_config.region; }
    QString ruleset() const { return m_config.ruleset; }
    QString clientId() const { return m_config.clientId; }
    bool hasSecret() const { return !m_config.clientSecret.isEmpty(); }
    QStringList regions() const { return Config::regions(); }
    QStringList rulesets() const { return Config::rulesets(); }
    bool checking() const { return m_checkReply; }
    QString setupError() const { return m_setupError; }

    Q_INVOKABLE void refresh();
    // Checks the character exists on that ruleset with these keys, then saves
    // and shows it. An empty secret keeps the saved one.
    Q_INVOKABLE void applySettings(const QString &name, const QString &surname, const QString &region,
                                   const QString &ruleset, const QString &clientId, const QString &clientSecret);
    Q_INVOKABLE void cancelCheck();

    // Shows the cached character and starts polling; the GUI calls this, tests don't.
    void start();

    bool loadCache();
    QString cachePath() const;

    // Why a looked-up profile does not match the ruleset the user picked, or empty.
    static QString rulesetMismatch(const QJsonObject &profile, const QString &ruleset);

signals:
    void characterChanged();
    void loadingChanged();
    void errorChanged();
    void settingsChanged();
    void checkingChanged();
    void settingsApplied();

private:
    void setError(const QString &error);
    void setSetupError(const QString &error);
    void requestToken();
    void fetchProfile();
    void fetchIcons();
    void get(const QString &path, const QString &ns, std::function<void(const QJsonObject &)> done);
    void finishRound();
    void rebuild();
    void saveCache() const;
    void clearCharacter();
    QNetworkReply *postToken(const QString &clientId, const QString &clientSecret);
    QNetworkReply *getProfile(const Config &config, const QString &token, const QString &path, const QString &ns);
    QString apiHost(const QString &region) const;

    QString m_configDirectory;
    QString m_cacheDirectory;
    Config m_config;
    QNetworkAccessManager m_network;
    QNetworkReply *m_tokenReply = nullptr;
    QString m_token;
    QDateTime m_tokenExpiry;
    int m_pending = 0;
    bool m_fetchingIcons = false;
    QString m_roundError;
    // Bumped whenever the character changes, so answers for the old one are dropped.
    int m_generation = 0;
    int m_roundGeneration = 0;

    QNetworkReply *m_checkReply = nullptr;
    QString m_setupError;

    QJsonObject m_profile, m_equipment, m_professions, m_media;
    QHash<int, QString> m_icons;
    QVariantMap m_character;
    QDateTime m_updated;
    QString m_error;
    QTimer m_timer;
};

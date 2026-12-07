#pragma once

#include <QDateTime>
#include <QHash>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QObject>
#include <QTimer>
#include <QVariantMap>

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

public:
    explicit Backend(const QString &configDirectory = {}, const QString &cacheDirectory = {},
                     QObject *parent = nullptr);

    QVariantMap character() const { return m_character; }
    bool loading() const { return m_pending > 0 || m_tokenReply; }
    QString error() const { return m_error; }
    QDateTime updated() const { return m_updated; }

    Q_INVOKABLE void refresh();
    // Starts the refresh timer; the GUI calls this, tests don't.
    void start();

    bool loadCache();
    QString cachePath() const;

signals:
    void characterChanged();
    void loadingChanged();
    void errorChanged();

private:
    void setError(const QString &error);
    void requestToken();
    void fetchProfile();
    void fetchIcons();
    void get(const QString &path, const QString &ns, std::function<void(const QJsonObject &)> done);
    void finishRound();
    void rebuild();
    void saveCache() const;
    QString apiHost() const;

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

    QJsonObject m_profile, m_equipment, m_professions, m_media;
    QHash<int, QString> m_icons;
    QVariantMap m_character;
    QDateTime m_updated;
    QString m_error;
    QTimer m_timer;
};

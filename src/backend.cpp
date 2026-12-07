#include "backend.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSaveFile>
#include <QUrlQuery>

#include "character.h"

Backend::Backend(const QString &configDirectory, const QString &cacheDirectory, QObject *parent)
    : QObject(parent),
      m_configDirectory(configDirectory.isEmpty() ? Config::defaultDirectory() : configDirectory),
      m_cacheDirectory(cacheDirectory.isEmpty() ? QDir::homePath() + "/.cache/hearth" : cacheDirectory) {
    m_config = Config::load(m_configDirectory);
    // Blizzard only updates a profile when the player logs out, so polling
    // every ten minutes is plenty and stays far below the API's rate limits.
    m_timer.setInterval(10 * 60 * 1000);
    connect(&m_timer, &QTimer::timeout, this, &Backend::refresh);
}

void Backend::start() {
    loadCache();
    m_timer.start();
    refresh();
}

QString Backend::apiHost() const {
    return QString("https://%1.api.blizzard.com").arg(m_config.region);
}

QString Backend::cachePath() const {
    return m_cacheDirectory + "/" + (m_config.character.isEmpty() ? "character" : m_config.character) + ".json";
}

void Backend::setError(const QString &error) {
    if (error == m_error)
        return;
    m_error = error;
    emit errorChanged();
}

void Backend::refresh() {
    if (loading())
        return;
    // Re-read the files each time so fixing the config needs no restart.
    m_config = Config::load(m_configDirectory);
    if (const QString problem = m_config.problem(); !problem.isEmpty()) {
        setError(problem);
        return;
    }
    m_roundError.clear();
    if (m_token.isEmpty() || QDateTime::currentDateTimeUtc() >= m_tokenExpiry)
        requestToken();
    else
        fetchProfile();
}

void Backend::requestToken() {
    QNetworkRequest request(QUrl("https://oauth.battle.net/token"));
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/x-www-form-urlencoded");
    const QByteArray basic = (m_config.clientId + ":" + m_config.clientSecret).toUtf8().toBase64();
    request.setRawHeader("Authorization", "Basic " + basic);
    request.setTransferTimeout(15000);
    m_tokenReply = m_network.post(request, "grant_type=client_credentials");
    emit loadingChanged();
    connect(m_tokenReply, &QNetworkReply::finished, this, [this] {
        QNetworkReply *reply = m_tokenReply;
        m_tokenReply = nullptr;
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QJsonObject body = QJsonDocument::fromJson(reply->readAll()).object();
        if (status == 401) {
            setError(tr("Battle.net rejected the client ID or secret in %1")
                         .arg(m_configDirectory + "/credentials.env"));
        } else if (reply->error() != QNetworkReply::NoError || body.value("access_token").toString().isEmpty()) {
            setError(tr("Could not reach Battle.net: %1").arg(reply->errorString()));
        } else {
            m_token = body.value("access_token").toString();
            // Renew a minute early so a request never goes out with a stale token.
            m_tokenExpiry = QDateTime::currentDateTimeUtc().addSecs(body.value("expires_in").toInt(3600) - 60);
            fetchProfile();
        }
        emit loadingChanged();
    });
}

void Backend::get(const QString &path, const QString &ns, std::function<void(const QJsonObject &)> done) {
    QUrl url(apiHost() + path);
    QUrlQuery query;
    query.addQueryItem("namespace", ns);
    query.addQueryItem("locale", "en_GB");
    url.setQuery(query);
    QNetworkRequest request(url);
    request.setRawHeader("Authorization", "Bearer " + m_token.toUtf8());
    request.setTransferTimeout(15000);
    QNetworkReply *reply = m_network.get(request);
    ++m_pending;
    emit loadingChanged();
    connect(reply, &QNetworkReply::finished, this, [this, reply, done] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (status == 401)
            m_token.clear();
        if (status == 404 && m_roundError.isEmpty())
            m_roundError = tr("Character \"%1\" not found. Blizzard lists it only from level 10, after you log out.")
                               .arg(m_config.character);
        else if (reply->error() != QNetworkReply::NoError && m_roundError.isEmpty())
            m_roundError = tr("Battle.net request failed: %1").arg(reply->errorString());
        else if (reply->error() == QNetworkReply::NoError)
            done(QJsonDocument::fromJson(reply->readAll()).object());
        --m_pending;
        finishRound();
        emit loadingChanged();
    });
}

void Backend::fetchProfile() {
    const QString ns = "profile-forever-" + m_config.region;
    const QString base = "/profile/wow/character/" + QString::fromUtf8(QUrl::toPercentEncoding(m_config.character));
    m_fetchingIcons = false;
    get(base, ns, [this](const QJsonObject &o) { m_profile = o; });
    get(base + "/equipment", ns, [this](const QJsonObject &o) { m_equipment = o; });
    get(base + "/professions", ns, [this](const QJsonObject &o) { m_professions = o; });
    get(base + "/character-media", ns, [this](const QJsonObject &o) { m_media = o; });
}

void Backend::fetchIcons() {
    m_fetchingIcons = true;
    const QString ns = "static-forever-" + m_config.region;
    for (int id : Character::itemIds(m_equipment)) {
        if (m_icons.contains(id))
            continue;
        get(QString("/data/wow/media/item/%1").arg(id), ns, [this, id](const QJsonObject &o) {
            for (const auto &value : o.value("assets").toArray())
                if (value.toObject().value("key").toString() == "icon")
                    m_icons.insert(id, value.toObject().value("value").toString());
        });
    }
}

void Backend::finishRound() {
    if (m_pending > 0)
        return;
    if (!m_fetchingIcons) {
        if (!m_roundError.isEmpty()) {
            setError(m_roundError);
            return;
        }
        // Profile is in; fetch any icons we have not seen, then show it all.
        fetchIcons();
        if (m_pending > 0)
            return;
    }
    // A missing icon is cosmetic, so it never hides a good profile.
    m_updated = QDateTime::currentDateTime();
    setError({});
    rebuild();
    saveCache();
}

void Backend::rebuild() {
    m_character = Character::summarize(m_profile, m_equipment, m_professions, m_media, m_icons);
    emit characterChanged();
}

void Backend::saveCache() const {
    QDir().mkpath(m_cacheDirectory);
    QJsonObject icons;
    for (auto it = m_icons.begin(); it != m_icons.end(); ++it)
        icons.insert(QString::number(it.key()), it.value());
    const QJsonObject root{
        {"profile", m_profile}, {"equipment", m_equipment}, {"professions", m_professions},
        {"media", m_media},     {"icons", icons},           {"updated", m_updated.toString(Qt::ISODate)},
    };
    // Written beside the target and renamed, so a crash never leaves half a file.
    QSaveFile file(cachePath());
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(root).toJson(QJsonDocument::Compact));
        file.commit();
    }
}

bool Backend::loadCache() {
    QFile file(cachePath());
    if (!file.open(QIODevice::ReadOnly))
        return false;
    const QJsonObject root = QJsonDocument::fromJson(file.readAll()).object();
    if (root.value("profile").toObject().isEmpty())
        return false;
    m_profile = root.value("profile").toObject();
    m_equipment = root.value("equipment").toObject();
    m_professions = root.value("professions").toObject();
    m_media = root.value("media").toObject();
    const QJsonObject icons = root.value("icons").toObject();
    for (auto it = icons.begin(); it != icons.end(); ++it)
        m_icons.insert(it.key().toInt(), it.value().toString());
    m_updated = QDateTime::fromString(root.value("updated").toString(), Qt::ISODate);
    rebuild();
    return true;
}

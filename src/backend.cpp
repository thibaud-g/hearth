#include "backend.h"

#include <QDir>
#include <QFile>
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
    // Before the first setup there is nothing to fetch; the window asks instead.
    if (configured())
        refresh();
}

QString Backend::apiHost(const QString &region) const {
    return QString("https://%1.api.blizzard.com").arg(region);
}

QString Backend::cachePath() const {
    const QString slug = m_config.characterSlug();
    return m_cacheDirectory + "/" + (slug == "-" ? QString("character") : slug) + ".json";
}

void Backend::setError(const QString &error) {
    if (error == m_error)
        return;
    m_error = error;
    emit errorChanged();
}

void Backend::setSetupError(const QString &error) {
    m_setupError = error;
    emit checkingChanged();
}

QString Backend::rulesetMismatch(const QJsonObject &profile, const QString &ruleset) {
    const QString actual = profile.value("ruleset").toObject().value("name").toString();
    if (ruleset.isEmpty() || actual.isEmpty() || actual.compare(ruleset, Qt::CaseInsensitive) == 0)
        return {};
    return tr("%1 %2 plays on %3, not %4.")
        .arg(profile.value("name").toString(), profile.value("surname").toString(), actual, ruleset);
}

// ---- Refreshing the saved character ----

void Backend::refresh() {
    if (loading())
        return;
    // Re-read the files each time so editing them by hand needs no restart.
    const Config saved = Config::load(m_configDirectory);
    if (saved.clientId != m_config.clientId || saved.clientSecret != m_config.clientSecret)
        m_token.clear();
    m_config = saved;
    emit settingsChanged();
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

QNetworkReply *Backend::postToken(const QString &clientId, const QString &clientSecret) {
    QNetworkRequest request(QUrl("https://oauth.battle.net/token"));
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/x-www-form-urlencoded");
    request.setRawHeader("Authorization", "Basic " + (clientId + ":" + clientSecret).toUtf8().toBase64());
    request.setTransferTimeout(15000);
    return m_network.post(request, "grant_type=client_credentials");
}

QNetworkReply *Backend::getProfile(const Config &config, const QString &token, const QString &path, const QString &ns) {
    QUrl url(apiHost(config.region) + path);
    QUrlQuery query;
    query.addQueryItem("namespace", ns);
    query.addQueryItem("locale", "en_GB");
    url.setQuery(query);
    QNetworkRequest request(url);
    request.setRawHeader("Authorization", "Bearer " + token.toUtf8());
    request.setTransferTimeout(15000);
    return m_network.get(request);
}

void Backend::requestToken() {
    const int generation = m_generation;
    m_tokenReply = postToken(m_config.clientId, m_config.clientSecret);
    emit loadingChanged();
    connect(m_tokenReply, &QNetworkReply::finished, this, [this, generation] {
        QNetworkReply *reply = m_tokenReply;
        m_tokenReply = nullptr;
        reply->deleteLater();
        if (generation != m_generation) {
            // The settings changed while this was in flight; start over with the new ones.
            emit loadingChanged();
            refresh();
            return;
        }
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QJsonObject body = QJsonDocument::fromJson(reply->readAll()).object();
        if (status == 401) {
            setError(tr("Battle.net rejected the API keys. Check them under Change character."));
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
    const int generation = m_generation;
    QNetworkReply *reply = getProfile(m_config, m_token, path, ns);
    ++m_pending;
    emit loadingChanged();
    connect(reply, &QNetworkReply::finished, this, [this, reply, done, generation] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (generation != m_generation) {
            // An answer about the previous character; drop it.
        } else if (status == 401) {
            m_token.clear();
            if (m_roundError.isEmpty())
                m_roundError = tr("Battle.net session expired. Press R to try again.");
        } else if (status == 404 && !m_fetchingIcons) {
            if (m_roundError.isEmpty())
                m_roundError = tr("%1 %2 was not found. Blizzard lists characters from level 10, after they log out.")
                                   .arg(m_config.name, m_config.surname);
        } else if (reply->error() != QNetworkReply::NoError) {
            if (m_roundError.isEmpty() && !m_fetchingIcons)
                m_roundError = tr("Battle.net request failed: %1").arg(reply->errorString());
        } else {
            done(QJsonDocument::fromJson(reply->readAll()).object());
        }
        --m_pending;
        finishRound();
        emit loadingChanged();
    });
}

void Backend::fetchProfile() {
    const QString ns = "profile-forever-" + m_config.region;
    const QString base = "/profile/wow/character/" + QString::fromUtf8(QUrl::toPercentEncoding(m_config.characterSlug()));
    m_fetchingIcons = false;
    m_roundGeneration = m_generation;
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
    if (m_roundGeneration != m_generation) {
        // The character changed mid-round; fetch the new one instead.
        m_fetchingIcons = false;
        QMetaObject::invokeMethod(this, &Backend::refresh, Qt::QueuedConnection);
        return;
    }
    if (!m_fetchingIcons) {
        if (!m_roundError.isEmpty()) {
            setError(m_roundError);
            return;
        }
        // The profile is in; fetch icons not seen before, then show it all.
        fetchIcons();
        if (m_pending > 0)
            return;
    }
    m_fetchingIcons = false;
    // A missing icon is cosmetic, so it never hides a good profile.
    m_updated = QDateTime::currentDateTime();
    setError(rulesetMismatch(m_profile, m_config.ruleset));
    rebuild();
    saveCache();
}

void Backend::rebuild() {
    m_character = Character::summarize(m_profile, m_equipment, m_professions, m_media, m_icons);
    emit characterChanged();
}

void Backend::clearCharacter() {
    m_profile = m_equipment = m_professions = m_media = QJsonObject();
    m_updated = QDateTime();
    m_character.clear();
    emit characterChanged();
}

// ---- Setting up or changing the character ----

void Backend::cancelCheck() {
    if (m_checkReply)
        m_checkReply->abort();
}

void Backend::applySettings(const QString &name, const QString &surname, const QString &region,
                            const QString &ruleset, const QString &clientId, const QString &clientSecret) {
    if (m_checkReply)
        return;
    Config candidate = m_config;
    candidate.name = name.trimmed();
    candidate.surname = surname.trimmed();
    candidate.region = region;
    candidate.ruleset = ruleset;
    candidate.clientId = clientId.trimmed();
    if (!clientSecret.trimmed().isEmpty())
        candidate.clientSecret = clientSecret.trimmed();
    if (candidate.name.isEmpty() || candidate.surname.isEmpty()) {
        setSetupError(tr("Enter the character's name and surname."));
        return;
    }
    if (candidate.clientId.isEmpty() || candidate.clientSecret.isEmpty()) {
        setSetupError(tr("Enter your Battle.net client ID and secret."));
        return;
    }
    m_setupError.clear();

    // First the keys, then the character, so each failure says which one is wrong.
    m_checkReply = postToken(candidate.clientId, candidate.clientSecret);
    emit checkingChanged();
    connect(m_checkReply, &QNetworkReply::finished, this, [this, candidate] {
        QNetworkReply *reply = m_checkReply;
        reply->deleteLater();
        m_checkReply = nullptr;
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QJsonObject body = QJsonDocument::fromJson(reply->readAll()).object();
        const QString token = body.value("access_token").toString();
        if (reply->error() == QNetworkReply::OperationCanceledError)
            return setSetupError({});
        if (status == 401)
            return setSetupError(tr("Battle.net rejected this client ID and secret."));
        if (reply->error() != QNetworkReply::NoError || token.isEmpty())
            return setSetupError(tr("Could not reach Battle.net: %1").arg(reply->errorString()));
        const int expiresIn = body.value("expires_in").toInt(3600);

        const QString path = "/profile/wow/character/" + QString::fromUtf8(QUrl::toPercentEncoding(candidate.characterSlug()));
        m_checkReply = getProfile(candidate, token, path, "profile-forever-" + candidate.region);
        emit checkingChanged();
        connect(m_checkReply, &QNetworkReply::finished, this, [this, candidate, token, expiresIn] {
            QNetworkReply *reply = m_checkReply;
            reply->deleteLater();
            m_checkReply = nullptr;
            const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
            if (reply->error() == QNetworkReply::OperationCanceledError)
                return setSetupError({});
            if (status == 404)
                return setSetupError(tr("No character named %1 %2 in that region. Blizzard lists characters "
                                        "from level 10, after they log out.").arg(candidate.name, candidate.surname));
            if (reply->error() != QNetworkReply::NoError)
                return setSetupError(tr("Battle.net request failed: %1").arg(reply->errorString()));
            const QJsonObject profile = QJsonDocument::fromJson(reply->readAll()).object();
            if (const QString mismatch = rulesetMismatch(profile, candidate.ruleset); !mismatch.isEmpty())
                return setSetupError(mismatch);

            // Keep the capitalization Blizzard uses, which the user may not have typed.
            Config saved = candidate;
            saved.name = profile.value("name").toString(candidate.name);
            saved.surname = profile.value("surname").toString(candidate.surname);
            QString error;
            if (!saved.save(m_configDirectory, &error))
                return setSetupError(error);

            const bool sameCharacter = saved.characterSlug() == m_config.characterSlug() && saved.region == m_config.region;
            m_config = saved;
            m_token = token;
            m_tokenExpiry = QDateTime::currentDateTimeUtc().addSecs(expiresIn - 60);
            ++m_generation;
            if (!sameCharacter) {
                clearCharacter();
                loadCache();
            }
            setError({});
            setSetupError({});
            emit settingsChanged();
            emit settingsApplied();
            refresh();
        });
    });
}

// ---- Cache ----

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
    if (!configured())
        return false;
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

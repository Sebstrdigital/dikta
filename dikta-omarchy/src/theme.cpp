#include "theme.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>

Theme::Theme(QObject *parent) : QObject(parent)
{
    m_debounce.setSingleShot(true);
    m_debounce.setInterval(80);
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this] { m_debounce.start(); });
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] { m_debounce.start(); });
    connect(&m_debounce, &QTimer::timeout, this, &Theme::reload);
    reload();
}

void Theme::reload()
{
    const QString current = QDir::homePath() + "/.local/state/omarchy/current";
    const QString colors = current + "/theme/colors.toml";
    const QStringList oldPaths = m_watcher.files() + m_watcher.directories();
    if (!oldPaths.isEmpty())
        m_watcher.removePaths(oldPaths);
    QString ancestor = current;
    while (!QFileInfo::exists(ancestor) && ancestor != "/")
        ancestor = QFileInfo(ancestor).absolutePath();
    QStringList paths{ancestor, QFileInfo(ancestor).absolutePath(), current, current + "/theme", colors};
    paths.removeDuplicates();
    for (const QString &path : paths)
        if (QFileInfo::exists(path))
            m_watcher.addPath(path);

    QString text;
    QFile file(colors);
    if (file.open(QIODevice::ReadOnly))
        text = QString::fromUtf8(file.readAll());
    const auto value = [&text](const QString &key, const QString &fallback) {
        const QRegularExpression pattern(
            QStringLiteral(R"re(^\s*%1\s*=\s*["'](#[0-9a-fA-F]{6})["'])re").arg(key),
            QRegularExpression::MultilineOption);
        const auto match = pattern.match(text);
        return match.hasMatch() ? match.captured(1) : fallback;
    };
    const QString accent = value(QStringLiteral("accent"), QStringLiteral("#FFD60A"));
    const QString foreground = value(QStringLiteral("foreground"), QStringLiteral("#eeeeee"));
    const QString background = value(QStringLiteral("background"), QStringLiteral("#111113"));
    if (accent != m_accent || foreground != m_foreground || background != m_background) {
        m_accent = accent;
        m_foreground = foreground;
        m_background = background;
        emit changed();
    }
}

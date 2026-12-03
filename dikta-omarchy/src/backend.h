#pragma once

#include "audiofeedback.h"

#include <QByteArray>
#include <QElapsedTimer>
#include <QFile>
#include <QJsonObject>
#include <QObject>
#include <QProcess>
#include <QStringList>
#include <QTimer>
#include <memory>

class QTemporaryDir;

class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString status READ status NOTIFY changed)
    Q_PROPERTY(QStringList history READ history NOTIFY changed)
    Q_PROPERTY(bool recording READ recording NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(qreal level READ level NOTIFY levelChanged)
    Q_PROPERTY(bool notificationsEnabled READ notificationsEnabled WRITE setNotificationsEnabled NOTIFY changed)

public:
    explicit Backend(QObject *parent = nullptr);
    ~Backend() override;

    QString status() const { return m_status; }
    QStringList history() const { return m_history; }
    bool recording() const { return m_recording; }
    bool busy() const { return m_busy; }
    qreal level() const { return m_level; }
    bool notificationsEnabled() const { return m_notificationsEnabled; }
    void setNotificationsEnabled(bool enabled);

    Q_INVOKABLE void toggle();
    Q_INVOKABLE void copyHistory(int index);

signals:
    void changed();
    void levelChanged();

private:
    enum class Phase { Idle, InspectStart, Capture, Transcribe, SnapshotTypes, SnapshotData, Copy,
                       InspectPaste, Paste, RestoreWait, RestoreCheck, Restore };

    void startCapture();
    void beginCapture();
    void stopCapture();
    void startProcess(const QString &program, const QStringList &arguments);
    void processStarted();
    void processFinished(int exitCode, QProcess::ExitStatus exitStatus);
    void processError(QProcess::ProcessError error);
    void finish(const QString &status, const QString &outcome = QStringLiteral("failed"),
                const QString &failureStage = QString());
    void startWorker();
    void readWorkerOutput();
    void workerFailed(const QString &message, const QString &stage);
    void sendTranscription();
    void completeTranscription(const QString &text);
    void writeTiming(const QString &outcome, const QString &failureStage);
    void copyText(const QString &text, bool paste);
    void startCopy();
    void startLiveTranscription();
    void killIfStuck(QList<Phase> phases);
    void updateLevel();
    bool saveHistory();
    QString processFailure(const QString &action);
    void notify(const QString &message);
    QString activeWindowAddress();
    QString dataDirectory() const;

    QProcess m_process;
    QProcess m_worker;
    QByteArray m_workerOutput;
    QByteArray m_workerErrors;
    QString m_workerFailure;
    QString m_workerFailureStage;
    QElapsedTimer m_workerWait;
    enum class WorkerState { Starting, Ready, Failed };
    WorkerState m_workerState = WorkerState::Starting;
    bool m_workerRequestSent = false;
    bool m_liveStarted = false;
    QTimer m_levelTimer;
    QFile m_levelFile;
    qreal m_level = 0;
    QByteArray m_savedClipboard;
    QString m_savedType;
    AudioFeedback m_audioFeedback;
    std::unique_ptr<QTemporaryDir> m_temporaryDir;
    QStringList m_history;
    QString m_status = QStringLiteral("Ready");
    QString m_audioPath;
    QString m_targetWindow;
    QByteArray m_clipboardText;
    QString m_warning;
    QElapsedTimer m_timingClock;
    QJsonObject m_timing;
    qint64 m_captureStartedAt = -1;
    qint64 m_stoppedAt = -1;
    qint64 m_copyStartedAt = -1;
    qint64 m_pasteStartedAt = -1;
    bool m_dictationTiming = false;
    Phase m_phase = Phase::Idle;
    quint64 m_generation = 0;
    bool m_recording = false;
    bool m_busy = false;
    bool m_stopRequested = false;
    bool m_pasteAfterCopy = false;
    bool m_terminal = false;
    bool m_notificationsEnabled = false;
};

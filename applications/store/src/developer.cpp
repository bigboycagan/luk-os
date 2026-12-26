#include "developer.h"

using namespace Qt::StringLiterals;

Developer::Developer(QObject *parent)
    : QObject(parent)
    , m_program(qEnvironmentVariable("LUKOS_DEVELOPER", u"/usr/libexec/lukos-developer"_s))
{
    m_process.setStandardErrorFile(QProcess::nullDevice());
    connect(&m_process, &QProcess::readyReadStandardOutput, this, &Developer::readLines);
    connect(&m_process, &QProcess::finished, this, [this](int code, QProcess::ExitStatus status) {
        readLines();
        finish(status == QProcess::NormalExit && code == 0);
    });
    connect(&m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            finish(false);
        }
    });
    readInstalled();
}

// Homebrew finishes or undoes a step by itself when it is asked to stop.
Developer::~Developer()
{
    m_process.disconnect(this);
    if (m_process.state() != QProcess::NotRunning) {
        m_process.terminate();
        m_process.waitForFinished(5000);
    }
}

void Developer::add(const QString &action, const QString &name)
{
    if (m_work.contains(name)) {
        return;
    }
    setProblem({});
    m_work.insert(name, u"waiting"_s);
    Q_EMIT workChanged();
    m_jobs.append({action, name});
    if (m_jobs.size() == 1) {
        startNext();
    }
}

void Developer::startNext()
{
    const QStringList &job = m_jobs.first();
    if (job.first() == "remove"_L1) {
        m_work.insert(job.last(), u"remove"_s);
        Q_EMIT workChanged();
    }
    m_process.start(m_program, job);
}

void Developer::readLines()
{
    while (m_process.canReadLine()) {
        const QString line = QString::fromUtf8(m_process.readLine()).trimmed();
        if (line.startsWith("step "_L1)) {
            m_work.insert(m_jobs.first().last(), line.sliced(5));
            Q_EMIT workChanged();
        } else if (line.startsWith("error "_L1)) {
            setProblem(line.sliced(6));
        }
    }
}

void Developer::finish(bool succeeded)
{
    if (!succeeded && m_problem.isEmpty()) {
        setProblem(u"unknown"_s);
    }
    m_work.remove(m_jobs.takeFirst().last());
    Q_EMIT workChanged();
    readInstalled();
    if (!m_jobs.isEmpty()) {
        startNext();
    }
}

void Developer::readInstalled()
{
    QProcess list;
    list.start(m_program, {u"list"_s});
    list.waitForFinished(5000);
    m_installed = QString::fromUtf8(list.readAllStandardOutput()).split(u'\n', Qt::SkipEmptyParts);
    Q_EMIT installedChanged();
}

void Developer::open(const QString &name)
{
    QProcess::startDetached(m_program, {u"open"_s, name});
}

void Developer::setProblem(const QString &problem)
{
    if (m_problem != problem) {
        m_problem = problem;
        Q_EMIT problemChanged();
    }
}

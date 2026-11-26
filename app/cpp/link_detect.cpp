#include "link_detect.h"

#include <QRegularExpression>

namespace {

// Drop trailing characters that end the sentence rather than the URL.
qsizetype trimmedEnd(const QString &text, qsizetype start, qsizetype end)
{
    while (end > start) {
        const QChar c = text.at(end - 1);
        if (QStringView(u".,;:!?'\"").contains(c)) {
            --end;
            continue;
        }
        const QChar open = c == u')' ? u'(' : c == u']' ? u'[' : c == u'}' ? u'{' : QChar();
        if (open.isNull())
            break;
        const QStringView url = QStringView(text).mid(start, end - start);
        if (url.count(c) <= url.count(open))
            break;
        --end;
    }
    return end;
}

} // namespace

TextLink findLinkAt(const QString &text, qsizetype at)
{
    // A scheme starts a word, so "abchttps://x" isn't a link. A bare port
    // can go straight into a path, a query or a fragment.
    static const QRegularExpression re(
        QStringLiteral(R"((?<!\w)(?:https?|file)://[^\s<>"'`]+)"
                       R"(|(?<![\w.@/:-])(?:localhost|127\.0\.0\.1):\d{1,5}\b(?:[/?#][^\s<>"'`]*)?)"),
        QRegularExpression::CaseInsensitiveOption);
    if (at < 0 || at >= text.size())
        return {};
    auto matches = re.globalMatch(text);
    while (matches.hasNext()) {
        const QRegularExpressionMatch m = matches.next();
        const qsizetype start = m.capturedStart();
        if (start > at)
            break;
        const qsizetype end = trimmedEnd(text, start, m.capturedEnd());
        if (at >= end)
            continue;
        QString url = text.mid(start, end - start);
        const qsizetype scheme = url.indexOf(QStringLiteral("://"));
        if (scheme < 0)
            url.prepend(QStringLiteral("http://"));
        else if (scheme + 3 >= url.size())
            continue;
        return {start, end, url};
    }
    return {};
}

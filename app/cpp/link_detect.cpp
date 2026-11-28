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
    // can go straight into a path, a query or a fragment, and localhost
    // can end in the root's dot.
    static const QRegularExpression re(
        QStringLiteral(R"((?<scheme>(?<!\w)(?:https?|file)://)[^\s<>"'`]+)"
                       R"(|(?<![\w.@/:-])(?:localhost\.?|127\.0\.0\.1):\d{1,5}\b(?:[/?#][^\s<>"'`]*)?)"),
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
        // Which branch matched, not whether "://" shows up: a bare link's
        // query can hold a whole URL.
        const qsizetype scheme = m.capturedLength(u"scheme");
        if (scheme > 0 && end - start <= scheme)
            continue;
        QString url = text.mid(start, end - start);
        if (scheme == 0)
            url.prepend(QStringLiteral("http://"));
        return {start, end, url, m.capturedEnd()};
    }
    return {};
}

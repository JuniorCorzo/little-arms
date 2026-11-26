#pragma once

#include <QString>

// A URL found in a line of terminal text: [start, end) in UTF-16 units.
// `matchEnd` is where the match ended before trailing punctuation was
// trimmed off.
struct TextLink {
    qsizetype start = -1;
    qsizetype end = -1;
    QString url;
    qsizetype matchEnd = -1;
    bool isValid() const { return start >= 0; }
};

// The URL in `text` that covers index `at`, if there is one. It finds
// http://, https:// and file:// URLs, and a bare localhost:PORT (or
// localhost.:PORT) or 127.0.0.1:PORT, with any path, query or fragment,
// which comes back as http://. A scheme must start a word. Punctuation
// that ends a sentence, and a closing bracket with no opening one in the
// URL, are left out, so "(see https://example.com)." gives
// "https://example.com".
TextLink findLinkAt(const QString &text, qsizetype at);
